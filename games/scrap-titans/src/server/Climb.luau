--!strict
-- THE CLIMB: one player, one foe at a time, five foes. Tear a part off, press the key, wear it.
-- Every climber has a yard of their own; nothing here touches another player.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Graft = require(ReplicatedStorage.Shared.Sim.Graft)
local Rules = require(ReplicatedStorage.Shared.Sim.Climb)

local Bots = require(script.Parent.Bots)
local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local FxBus = require(script.Parent.FxBus)
local Mechs = require(script.Parent.Mechs)
local Net = require(script.Parent.Net)
local Session = require(script.Parent.Session)
local World = require(script.Parent.World)

type Flight = { limb: Model, part: Graft.Part, lands: number }

type Rush = {
	step: string, -- "warn" | "run" | "dizzy"
	at: number,
	dir: Vector3,
	to: Vector3,
}

type Run = {
	player: Player,
	arena: World.Arena,
	zone: string,
	phase: string, -- "drop" | "fight" | "loot" | "over" | "end"
	at: number, -- when the phase began
	rung: number,
	wrecks: number,
	foe: Mechs.Mech?,
	first: boolean, -- the player's very first run waits for them
	bolted: boolean, -- at least one part has gone on in this run
	flight: Flight?,
	loose: { Model },
	height: number,
	peak: number,
	peakWorn: Graft.Worn,
	kept: { Graft.Part }, -- everything worn, best first, for the choice at the end
	clears: number,
	won: boolean,
	cards: { Graft.Part },
	startedAt: number,
	rush: Rush?,
	rushes: number, -- how often this foe has charged
	rushAt: number, -- not again before this
}

local Climb = {}
local runs: { [Player]: Run } = {}
local rng = Random.new()
local GUNS: any = Config.Blocks

-- A yard is free when nobody climbs in it.
local function freeYard(): World.Arena
	local used: { [number]: boolean } = {}
	for _, r in runs do
		used[r.arena.index] = true
	end
	local i = 1
	while used[i] do
		i += 1
	end
	return World.climbArena(i)
end

local function mine(run: Run): Mechs.Mech?
	local st = Session.get(run.player)
	local m = if st then st.mech else nil
	return if m and m.alive then m else nil
end

local function wornOf(m: Mechs.Mech): Graft.Worn
	return if m.wear then m.wear.worn else {}
end

function Climb.fitFor(worn: Graft.Worn): Mechs.Fit
	local h = Rules.height(worn)
	local limb: { [string]: number } = {}
	for s in worn do
		limb[s] = Rules.limb(h)
	end
	return { cell = Rules.cell(h), speed = Rules.speed(h), hull = Rules.hull(h), limb = limb, worn = worn }
end

-- What you climb with: your own arm, and the first part on your wall.
function Climb.outfit(player: Player): Graft.Worn
	local prof = Data.get(player)
	local worn: Graft.Worn = Rules.startWorn()
	local shelf = if prof then Graft.read(prof.climb.shelf[1]) else nil
	if shelf then
		worn.armL = shelf
	end
	return worn
end

-- One message with everything the screen shows; sent when something changes, never on a timer.
local function tell(run: Run, event: string, more: { [string]: any }?)
	local prof = Data.get(run.player)
	local payload: { [string]: any } = {
		event = event,
		rung = run.rung,
		wrecks = run.wrecks,
		height = run.height,
		best = if prof then prof.climb.best else 0,
		foe = if run.foe then run.foe.id else nil,
		first = run.first,
	}
	for k, v in more or {} do
		payload[k] = v
	end
	Net.sync(run.player, "climb", payload)
end

local function clearLoose(run: Run, keep: number)
	while #run.loose > keep do
		local old = table.remove(run.loose, 1)
		if old and old.Parent then
			old:Destroy()
		end
	end
end

-- The new size and set of parts on the live robot.
local function refit(run: Run, m: Mechs.Mech, worn: Graft.Worn, repair: boolean, now: number)
	local fit = Climb.fitFor(worn)
	Mechs.regraft(m, Graft.blocks(worn, ""), fit, repair, now)
	run.height = Rules.height(worn)
	if run.height > run.peak then
		run.peak = run.height
		run.peakWorn = Graft.copy(worn)
	end
end

local function dropFoe(run: Run, now: number)
	run.rung += 1
	run.phase, run.at = "drop", now
	run.rush, run.rushes, run.rushAt = nil, 0, 0
	local f = Rules.foe(run.rung, run.clears, rng:NextNumber())
	local worn: Graft.Worn = { armR = f.part, armL = f.side }
	local bigMult, smallMult = Rules.foeMults(f, GUNS)
	local hero = mine(run)
	-- It lands where you are looking, facing you, or as near to that as the walls allow.
	local mid = run.arena.center
	local from = if hero then hero.root.Position else mid
	local gap = 34 + f.height
	local look = if hero then hero.root.CFrame.LookVector else Vector3.zAxis
	local base = math.atan2(look.X, look.Z)
	local spot = Vector3.new(from.X, mid.Y + 0.2, from.Z)
	for i = 0, 8 do
		-- 0, then 20 degrees further out each time
		local turned = false
		for _, side in if i == 0 then { 0 } else { 1, -1 } do
			local yaw = base + side * math.rad(20 * i)
			local at = Vector3.new(from.X + math.sin(yaw) * gap, mid.Y + 0.2, from.Z + math.cos(yaw) * gap)
			if math.max(math.abs(at.X - mid.X), math.abs(at.Z - mid.Z)) < run.arena.radius - 12 then
				spot, turned = at, true
				break
			end
		end
		if turned then
			break
		end
	end
	local blocks = Graft.blocks(worn, f.paint)
	for _, b in blocks do
		if b.power then
			b.power *= if b.limb == "armR" then bigMult else smallMult
		end
		-- Only the big part comes off. The plain arm belongs to the body and is shot down with it.
		if b.limb == "armL" then
			b.limb, b.joint = nil, nil
		end
	end
	worn.armL = nil
	local m = Mechs.spawn({
		blocks = blocks,
		name = f.name,
		pilot = f.name,
		team = 2,
		zone = run.zone,
		owner = nil,
		isBot = true,
		cf = CFrame.lookAt(spot, Vector3.new(from.X, spot.Y, from.Z)),
		fit = {
			cell = Rules.cell(f.height),
			speed = f.speed,
			hull = f.hull,
			limb = { armR = f.limb },
			worn = worn,
		},
		drop = true,
		now = now,
	})
	if m == nil then
		return
	end
	m.tag = { kind = "climb", player = run.player }
	m.model:SetAttribute("Rung", run.rung)
	run.foe = m
	Bots.attach(m, "climb", {
		accuracy = f.accuracy,
		reaction = f.reaction,
		damageMult = 1,
		preferRange = f.range,
		aggression = 0.7,
		brave = true,
		lag = f.lag,
	}, run.arena.center, run.arena.radius - 14, now)
	Bots.hold(run.zone, true)
	tell(run, "foe", { name = f.name, tall = f.height, total = Rules.Rungs })
end

function Climb.start(player: Player): boolean
	local st = Session.get(player)
	local prof = Data.get(player)
	if st == nil or prof == nil then
		return false
	end
	Climb.leave(player)
	local now = Clock.now()
	local arena = freeYard()
	local worn = Climb.outfit(player)
	local height = Rules.height(worn)
	local run: Run = {
		player = player,
		arena = arena,
		zone = "climb" .. player.UserId,
		phase = "wait",
		at = now,
		rung = 0,
		wrecks = 0,
		foe = nil,
		first = prof.climb.runs == 0,
		bolted = false,
		flight = nil,
		loose = {},
		height = height,
		peak = height,
		peakWorn = Graft.copy(worn),
		kept = if worn.armL then { worn.armL :: Graft.Part } else {},
		clears = prof.climb.clears,
		won = false,
		cards = {},
		startedAt = now,
		rush = nil,
		rushes = 0,
		rushAt = 0,
	}
	runs[player] = run
	st.mode = "climb"
	st.matchId, st.raidId = nil, nil
	Session.despawn(st)
	local m = Mechs.spawn({
		blocks = Graft.blocks(worn, ""),
		name = "Climber",
		pilot = player.DisplayName,
		team = 1,
		zone = run.zone,
		owner = player,
		isBot = false,
		cf = arena.spawns[1][1],
		fit = Climb.fitFor(worn),
		now = now,
	})
	st.mech = m
	if m and m.wear then
		m.wear.floor = 0.2
	end
	Session.sendMode(st)
	tell(run, "start", { view = prof.climb.view, told = prof.climb.told })
	return true
end

function Climb.leave(player: Player)
	local run = runs[player]
	if run == nil then
		return
	end
	runs[player] = nil
	Bots.removeInZone(run.zone)
	-- A machine that falls throws its parts without telling the run, so the yard is swept, not the run's list.
	Mechs.sweep(run.zone)
end

function Climb.running(player: Player): boolean
	return runs[player] ~= nil
end

-- What a loose limb is, from the note the tear left on it.
local function readLimb(limb: Model): Graft.Part?
	local raw: { [string]: any } = {}
	for _, key in { "gun", "paint", "big", "size", "rung", "power" } do
		raw[key] = limb:GetAttribute("P_" .. key)
	end
	return Graft.read(raw)
end

-- The one key: the nearest loose limb flies over and bolts on.
function Climb.bolt(player: Player, now: number)
	local run = runs[player]
	local m = if run then mine(run) else nil
	if run == nil or m == nil or run.flight or run.phase == "over" or run.phase == "end" then
		return
	end
	local best: Model? = nil
	local gap = Rules.Reach + run.height
	for _, limb in run.loose do
		if limb.Parent and limb.PrimaryPart then
			local d = (limb:GetPivot().Position - m.root.Position).Magnitude
			if d < gap then
				best, gap = limb, d
			end
		end
	end
	local part = if best then readLimb(best) else nil
	if best == nil or part == nil then
		return
	end
	local at = table.find(run.loose, best)
	if at then
		table.remove(run.loose, at)
	end
	local socket = Graft.socketFor(wornOf(m))
	for _, p in best:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
		end
	end
	best:SetAttribute("BoltSocket", socket)
	best:SetAttribute("BoltTo", m.id)
	run.flight = { limb = best, part = part, lands = now + Rules.Fly }
	FxBus.to(player, { "boltfly", m.id, best:GetPivot().Position })
end

local function land(run: Run, m: Mechs.Mech, fl: Flight, now: number)
	run.flight = nil
	local before = run.height
	local worn, socket, old = Graft.bolt(wornOf(m), fl.part)
	if m.wear then
		m.wear.floor = 0
	end
	run.bolted = true
	refit(run, m, worn, true, now)
	fl.limb:SetAttribute("Bolted", true)
	task.delay(0.25, function()
		fl.limb:Destroy()
	end)
	if fl.part.rung > 0 and table.find(run.kept, fl.part) == nil then
		local known = false
		for _, k in run.kept do
			known = known or (k.gun == fl.part.gun and k.size == fl.part.size and k.rung == fl.part.rung)
		end
		if not known then
			table.insert(run.kept, fl.part)
		end
	end
	tell(run, "bolt", {
		socket = socket,
		part = fl.part,
		loot = Rules.loot(fl.part.rung),
		from = before,
		swapped = old ~= nil,
		back = run.height <= run.peak - 0.05 or run.height <= before + 0.05,
	})
end

Mechs.onTorn = function(victim: Mechs.Mech, socket: string, limb: Model)
	for _, run in runs do
		if victim == run.foe or victim.owner == run.player then
			table.insert(run.loose, limb)
			local own = victim.owner == run.player
			local part = readLimb(limb)
			if own then
				-- Resized on the next step: this call is still inside the damage that tore it.
				victim.tag = { kind = "climb", shrink = true }
			end
			tell(run, "torn", {
				own = own,
				socket = socket,
				rung = if part then part.rung else 0,
				loot = Rules.loot(if part then part.rung else 0),
			})
			return
		end
	end
end

local function finish(run: Run)
	run.phase, run.at = "end", Clock.now()
	local st = Session.get(run.player)
	local prof = Data.get(run.player)
	if st == nil or prof == nil then
		return
	end
	local c = prof.climb
	local newBest = run.peak > c.best + 0.04
	local was = c.best
	c.best = math.max(c.best, run.peak)
	c.runs += 1
	if run.won then
		c.clears += 1
	end
	Data.markDirty(run.player)
	table.sort(run.kept, function(a: Graft.Part, b: Graft.Part): boolean
		return a.size > b.size
	end)
	local cards: { any } = {}
	run.cards = {}
	for i = 1, math.min(3, #run.kept) do
		run.cards[i] = run.kept[i]
		table.insert(cards, { part = run.kept[i], loot = Rules.loot(run.kept[i].rung) })
	end
	st.mode = "climbend"
	Session.despawn(st)
	Bots.removeInZone(run.zone)
	Mechs.sweep(run.zone)
	Net.sync(run.player, "climbend", {
		won = run.won,
		foe = Rules.foe(math.max(1, run.rung), 0, 0).name,
		wrecks = run.wrecks,
		total = Rules.Rungs,
		height = run.peak,
		best = c.best,
		was = was,
		newBest = newBest,
		blocks = Graft.blocks(run.peakWorn, ""),
		cards = cards,
		seconds = Clock.now() - run.startedAt,
	})
	Session.sendMode(st, { at = run.arena.center })
end

-- The choice at the end: that part goes on your wall. False if there is nothing to choose now.
function Climb.keep(player: Player, index: number): boolean
	local run, prof = runs[player], Data.get(player)
	if run == nil or prof == nil or run.phase ~= "end" then
		return false
	end
	local part = run.cards[index]
	if part then
		table.insert(prof.climb.shelf, 1, table.clone(part))
		while #prof.climb.shelf > Rules.ShelfSize do
			table.remove(prof.climb.shelf)
		end
		Data.markDirty(player)
	end
	return true
end

function Climb.onDeath(victim: Mechs.Mech, now: number)
	for _, run in runs do
		if run.phase == "over" or run.phase == "end" then
			continue
		end
		if victim == run.foe then
			run.foe = nil
			run.rush = nil
			run.wrecks = run.rung
			run.phase, run.at = "loot", now
			-- The wreck has thrown its big part by now; it lies in Debris with the foe's number on it.
			for _, c in World.DebrisFolder:GetChildren() do
				if c:IsA("Model") and c:GetAttribute("Of") == victim.id and c:GetAttribute("Stay") then
					if table.find(run.loose, c) == nil then
						table.insert(run.loose, c)
					end
				end
			end
			tell(run, "wreck", { last = run.rung >= Rules.Rungs })
			return
		elseif victim.owner == run.player then
			run.phase, run.at = "over", now
			Bots.hold(run.zone, true)
			tell(run, "lost")
			return
		end
	end
end

-- Is a part worth waiting for still lying about?
local function prizeLeft(run: Run): boolean
	for _, limb in run.loose do
		if limb.Parent and ((limb:GetAttribute("P_rung") :: number?) or 0) == run.rung then
			return true
		end
	end
	return run.flight ~= nil
end

-- He stops, a line shows where he will run, he runs. Out of the way: he is dizzy and takes double.
local C = Rules.Charge
local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
local function endRush(run: Run, foe: Mechs.Mech, now: number)
	run.rush, run.rushAt = nil, now + C.Rest
	foe.rush, foe.soft = nil, nil
	foe.model:SetAttribute("Dizzy", nil)
	foe.model:SetAttribute("Lean", nil)
	Bots.hold(run.zone, false)
end
local function charge(run: Run, m: Mechs.Mech, foe: Mechs.Mech, now: number)
	local r = run.rush
	local at = foe.root.Position
	if r == nil then
		local left = Rules.charges(run.rung)[run.rushes + 1]
		if left == nil or now < run.rushAt or Mechs.health(foe) > left then
			return
		end
		if Mechs.limbLeft(foe, "armR") > 0 or prizeLeft(run) then
			return
		end
		run.rushes += 1
		local v = flat(m.root.AssemblyLinearVelocity) * C.Lead
		local aim = m.root.Position + (if v.Magnitude > C.LeadMax then v.Unit * C.LeadMax else v)
		local way = flat(aim - at)
		if way.Magnitude < 1 then
			way = flat(foe.root.CFrame.LookVector)
		end
		local dir = way.Unit
		local to = at + way + dir * C.Past
		local mid, half = run.arena.center, run.arena.radius - 14
		to = Vector3.new(
			math.clamp(to.X, mid.X - half, mid.X + half),
			at.Y,
			math.clamp(to.Z, mid.Z - half, mid.Z + half)
		)
		way = flat(to - at)
		dir = if way.Magnitude > 1 then way.Unit else dir
		run.rush = { step = "warn", at = now, dir = dir, to = to }
		Bots.hold(run.zone, true)
		Mechs.setInput(foe, 0, 0, to, false, false)
		local tall = (foe.model:GetAttribute("Cell") :: number? or 1) * Rules.HeadCells
		FxBus.emit({ "path", at, to, C.Warn, 2 * Rules.chargeReach(tall, 0), foe.id })
		foe.model:SetAttribute("Lean", -0.3)
		tell(run, "charge")
		return
	end
	if r.step == "warn" then
		if now - r.at >= C.Warn then
			r.step, r.at = "run", now
			foe.rush = C.Speed
			foe.model:SetAttribute("Lean", 0.4)
			FxBus.emit({ "dash", at, foe.id })
		end
	elseif r.step == "run" then
		Mechs.setInput(foe, r.dir.X, r.dir.Z, r.to, false, false)
		local gap = flat(m.root.Position - at)
		local tall = (foe.model:GetAttribute("Cell") :: number? or 1) * Rules.HeadCells
		if gap.Magnitude < Rules.chargeReach(tall, run.height) then
			local key = m.graph.rootKey
			local root = if key then m.graph.nodes[key] else nil
			if key and root then
				local amount = math.min(root.maxHp * C.Hit, math.max(0, root.hp - root.maxHp * C.Floor))
				local side = if gap.Magnitude > 0.5 then gap.Unit else r.dir
				m.root.AssemblyLinearVelocity = (r.dir + side) * 38 + Vector3.new(0, 16, 0)
				Mechs.damage(m, key, amount, foe, at)
				FxBus.to(run.player, { "hurt", at, math.floor(amount + 0.5) })
				FxBus.emit({ "ram", m.root.Position, foe.id })
			end
			Mechs.setInput(foe, 0, 0, nil, false, false)
			endRush(run, foe, now)
			return
		end
		local togo = flat(r.to - at):Dot(r.dir)
		if togo < 4 or now - r.at > 1.6 then
			r.step, r.at = "dizzy", now
			foe.rush, foe.soft = nil, C.Soft
			Mechs.setInput(foe, 0, 0, nil, false, false)
			foe.model:SetAttribute("Lean", nil)
			foe.model:SetAttribute("Dizzy", true)
			FxBus.emit({ "dizzy", foe.id, C.Dizzy })
			tell(run, "dizzy")
		end
	elseif now - r.at >= C.Dizzy then
		endRush(run, foe, now)
	end
end

function Climb.step(now: number)
	for player, run in runs do
		if player.Parent ~= Players then
			Climb.leave(player)
			continue
		end
		local m = mine(run)
		local age = now - run.at
		if m and m.tag and m.tag.shrink then
			m.tag = nil
			refit(run, m, wornOf(m), false, now)
			tell(run, "shrunk")
		end
		local fl = run.flight
		if fl and now >= fl.lands then
			if m then
				land(run, m, fl, now)
			else
				run.flight = nil
				fl.limb:Destroy()
			end
		end
		if run.phase == "wait" then
			if age >= Rules.FirstDrop then
				dropFoe(run, now)
			end
		elseif run.phase == "drop" then
			-- The first foe of a first run stands still until you open fire.
			local shy = run.first and run.rung == 1 and age < Rules.LearnWait + Rules.Drop
			local shot = m ~= nil and m.input.fire
			if age >= Rules.Drop + Rules.Wake and (not shy or shot) then
				run.phase, run.at = "fight", now
				Bots.hold(run.zone, false)
			end
		elseif run.phase == "fight" then
			if m and run.foe and run.foe.alive then
				charge(run, m, run.foe, now)
			end
		elseif run.phase == "loot" then
			local last = run.rung >= Rules.Rungs
			local wait = prizeLeft(run) and age < Rules.LootWait
			if age >= Rules.Gap + (if last then 1 else 0) and not wait then
				if last then
					run.won = true
					run.phase, run.at = "over", now
				else
					clearLoose(run, 3)
					dropFoe(run, now)
				end
			end
		elseif run.phase == "over" then
			if age >= (if run.won then 1.2 else Rules.Bail) then
				finish(run)
			end
		end
	end
end

-- Tester panel and lab: the same run seen from a later foe, or ended now.
function Climb.jump(player: Player, what: any)
	local run = runs[player]
	if run == nil then
		return
	end
	local m = mine(run)
	if what == "next" and run.foe then
		Mechs.kill(run.foe, m)
	elseif what == "lose" and m then
		Mechs.kill(m, run.foe)
	end
end

return Climb
