--!strict
-- Where fights happen: training dummies in the hub, the co-op Wave Pit, the Boss Gate and
-- the Duel Ring. Bots fill every empty slot (squad allies, a rival duelist) and every
-- NPC runs the pure BotBrain from Sim. Only unbanked Pit loot is ever at risk.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Blueprint = require(Shared.Sim.Blueprint)
local BotBrain = require(Shared.Sim.BotBrain)
local Combat = require(Shared.Sim.Combat)
local Events = require(Shared.Sim.Events)
local Progression = require(Shared.Sim.Progression)
local Rng = require(Shared.Sim.Rng)
local Rounds = require(Shared.Sim.Rounds)
local Layout = require(Shared.Layout)
local Ctx = require(script.Parent.Ctx)

type Fighter = any

local Arenas = {}

type PState = {
	ctx: string,
	unbanked: number,
	dummyKills: number,
	hurt: { [string]: number },
	busy: boolean,
	guided: boolean,
}
local pstate: { [Player]: PState } = {}
local rng = Random.new()
local botRng = Rng.new(os.time())
local botNameIx = 0

type Brain = { f: Fighter, role: "ally" | "enemy" | "duelist", nextThink: number, strafe: number }
local brains: { Brain } = {}

type Tele = { ctx: string, pos: Vector3, r: number, untilT: number }
local teles: { Tele } = {}

local ENEMY_LOOK: { [string]: { color: Color3, horns: boolean, mat: Enum.Material } } = {
	golem = { color = Color3.fromRGB(120, 110, 100), horns = false, mat = Enum.Material.Slate },
	imp = { color = Color3.fromRGB(255, 110, 50), horns = true, mat = Enum.Material.SmoothPlastic },
	scrapling = { color = Color3.fromRGB(255, 140, 60), horns = false, mat = Enum.Material.SmoothPlastic },
	brute = { color = Color3.fromRGB(80, 86, 98), horns = true, mat = Enum.Material.DiamondPlate },
	dummy = { color = Color3.fromRGB(196, 160, 110), horns = false, mat = Enum.Material.Wood },
}

-- ── player context ─────────────────────────────────────────────────────────────

local function ps(player: Player): PState
	local s = pstate[player]
	if not s then
		s = { ctx = "hub", unbanked = 0, dummyKills = 0, hurt = {}, busy = false, guided = false }
		pstate[player] = s
	end
	return s
end

function Arenas.ctxOf(player: Player): string
	return ps(player).ctx
end

function Arenas.unbanked(player: Player): number
	return ps(player).unbanked
end

local function setCtx(player: Player, ctx: string, side: string?)
	ps(player).ctx = ctx
	local f = Ctx.Fighters.playerFighter(player)
	if f then
		f.ctx = ctx
		f.side = side or "hero"
	end
	Ctx.Store.markDirty(player)
end

local function teleport(player: Player, pos: Vector3, lookAt: Vector3?)
	local char = player.Character
	if char then
		local at = pos + Vector3.new(0, 4, 0)
		local look = lookAt or (at + Vector3.new(0, 0, -1))
		char:PivotTo(CFrame.lookAt(at, Vector3.new(look.X, at.Y, look.Z)))
	end
end

local function heal(player: Player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		hum.Health = hum.MaxHealth
	end
end

function Arenas.placeOnSpawn(player: Player, char: Model)
	if Arenas.ringside(player) then
		return
	end
	setCtx(player, "hub")
	local p = Ctx.World.Spawn + Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-2, 2))
	char:PivotTo(CFrame.lookAt(p, Vector3.new(0, p.Y, 0)))
end

local function bank(player: Player): number
	local s = ps(player)
	local n = s.unbanked
	if n > 0 then
		Ctx.Store.addScrap(player, n)
		s.unbanked = 0
	end
	return n
end

local function feverOn(): boolean
	local on = Events.fever(Ctx.Store.now(), Config, Ctx.Systems.feverForcedUntil())
	return on
end

-- ── NPC construction ───────────────────────────────────────────────────────────

local function npc(o: {
	kind: string,
	name: string,
	color: Color3,
	pos: Vector3,
	hp: number,
	speed: number,
	scale: number?,
	look: string?,
	mat: Enum.Material?,
	side: string,
	ctx: string,
	stats: any,
	dmgMult: number?,
	knockTaken: number?,
	role: "ally" | "enemy" | "duelist" | nil,
	onDeath: ((f: Fighter, killer: Fighter?) -> ())?,
	data: { [string]: any }?,
}): Fighter
	local model, root, hum = Ctx.Weapons.rig({
		name = o.name,
		color = o.color,
		scale = o.scale,
		pos = o.pos,
		hp = o.hp,
		speed = o.speed,
		material = o.mat,
		look = o.look,
		side = o.side,
	})
	model:SetAttribute("Kind", o.kind)
	model.Parent = Ctx.World.actors
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	local f = Ctx.Fighters.new({
		kind = o.kind,
		name = o.name,
		model = model,
		root = root,
		hum = hum,
		side = o.side,
		ctx = o.ctx,
		stats = o.stats,
		dmgMult = o.dmgMult,
		knockTaken = o.knockTaken,
		onDeath = function(dead, killer)
			local cb = o.onDeath
			if cb then
				cb(dead, killer)
			end
			-- Each client plays the death on its own sculpted body.
			model:SetAttribute("Dead", true)
			root.Anchored = true
			root.CanCollide = false
			task.delay(1.6, function()
				if model.Parent then
					Ctx.Fighters.remove(dead)
				end
			end)
		end,
		data = o.data,
	})
	if o.role then
		table.insert(brains, { f = f, role = o.role, nextThink = 0, strafe = 1 })
	end
	return f
end

local function nextBotName(): string
	botNameIx += 1
	local names = Config.Bots.Names
	return names[(botNameIx - 1) % #names + 1]
end

-- A bot with its own budget-valid build, like a player would forge.
local allyIx = 0
local function botFighter(
	level: number,
	day: number,
	budgetMult: number,
	pos: Vector3,
	side: string,
	ctx: string,
	role: "ally" | "duelist",
	onDeath: ((f: Fighter, killer: Fighter?) -> ())?,
	card: any? -- fight the very same smith again: name, colour and weapon
): Fighter
	local budget = Progression.budget(level, Config)
	budget = { weight = budget.weight * budgetMult, power = math.floor(budget.power * budgetMult) }
	local _, allowed = Progression.unlocked(level, day, Config)
	local bp = Blueprint.botBuild(botRng, Config, budget, allowed)
	if role == "ally" then
		allyIx += 1
		local builds = Config.Bots.AllyBuilds
		bp = { name = "Ally", parts = builds[(allyIx - 1) % #builds + 1] } :: any
	end
	local mats = { "iron", "copper", "iron" }
	local material = mats[rng:NextInteger(1, #mats)]
	local hue = rng:NextNumber()
	if card then
		bp, material, hue = card.bp, card.material, card.hue
	end
	local stats = Blueprint.stats(bp, Config, Ctx.Weapons.mods(material, "none"))
	local name = if card then card.name else nextBotName()
	local f = npc({
		kind = role,
		name = name,
		look = "smith",
		color = if side == "hero"
			then Color3.fromHSV(0.44 + hue * 0.12, 0.6, 0.78) -- friends read cool against the lava
			else Color3.fromHSV((0.97 + hue * 0.1) % 1, 0.55, 0.85),
		pos = pos,
		hp = 100 + 5 * (level - 1),
		speed = 19,
		side = side,
		ctx = ctx,
		stats = stats,
		dmgMult = if role == "ally" then Config.Bots.AllyDpsMult else 1,
		role = role,
		onDeath = onDeath,
	})
	f.data.card = { bp = bp, material = material, hue = hue, name = name }
	local weapon, grip = Ctx.Weapons.build(bp, { material = material, mutation = "none" })
	if weapon and grip then
		if role == "ally" then
			weapon:ScaleTo(0.7) -- squadmates carry smaller builds, so your own weapon stays the biggest thing in the ring
		end
		Ctx.Weapons.attach(f.model, f.root, weapon, grip, nil)
	end
	return f
end

local function mobStats(dmg: number, size: number): any
	return {
		damage = dmg,
		cooldown = 1.25,
		reach = 3 + 2.2 * size,
		knock = 16 * size,
		thrust = 0,
		magnet = 0,
		arcs = 0,
		whirl = false,
		crit = 0,
		burn = 0,
		tags = {},
	}
end

-- ── boss slam telegraph ────────────────────────────────────────────────────────

local function slam(boss: Fighter, at: Vector3, radius: number, dmg: number)
	local t = Config.BossReward.Telegraph
	local ground = Vector3.new(at.X, boss.root.Position.Y - boss.root.Size.Y / 2 - boss.hum.HipHeight + 0.2, at.Z)
	local tele: Tele = { ctx = boss.ctx, pos = ground, r = radius, untilT = os.clock() + t }
	table.insert(teles, tele)
	Ctx.Net.pushAll("telegraph", { p = ground, r = radius, t = t, m = boss.model })
	task.delay(t, function()
		local idx = table.find(teles, tele)
		if idx then
			table.remove(teles, idx)
		end
		if boss.dead then
			return
		end
		Ctx.Net.pushAll("shock", { p = ground, r = radius, k = "boss" })
		for _, o in Ctx.Fighters.list(boss.ctx) do
			if Ctx.Fighters.hostile(boss, o) then
				local off = o.root.Position - ground
				if Vector3.new(off.X, 0, off.Z).Magnitude <= radius then
					local dir = Vector3.new(off.X, 0, off.Z)
					dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.xAxis
					Ctx.Fighters.damage(o, dmg, boss, dir, 55, false)
				end
			end
		end
	end)
end

local function inDanger(f: Fighter): Tele?
	for _, t in teles do
		if t.ctx == f.ctx then
			local off = f.root.Position - t.pos
			if Vector3.new(off.X, 0, off.Z).Magnitude < t.r + 1.5 then
				return t
			end
		end
	end
	return nil
end

-- ── brains ─────────────────────────────────────────────────────────────────────

local function flat(v: Vector3): Vector3
	local h = Vector3.new(v.X, 0, v.Z)
	return if h.Magnitude > 1e-3 then h.Unit else Vector3.zAxis
end

local function nearestHostile(f: Fighter): (Fighter?, number)
	local best, bestD = nil, math.huge
	for _, o in Ctx.Fighters.list(f.ctx) do
		if Ctx.Fighters.hostile(f, o) and o.kind ~= "dummy" then
			local d = (o.root.Position - f.root.Position).Magnitude
			if d < bestD then
				best, bestD = o, d
			end
		end
	end
	return best, bestD
end

local function nearestHuman(f: Fighter): Fighter?
	local best, bestD = nil, math.huge
	for _, o in Ctx.Fighters.list(f.ctx) do
		if o.player and o.side == f.side then
			local d = (o.root.Position - f.root.Position).Magnitude
			if d < bestD then
				best, bestD = o, d
			end
		end
	end
	return best
end

-- The player a foe goes for: its assigned prey in the Pit, or whoever is nearest for a boss choosing a slam.
local function nearestPlayer(f: Fighter): Fighter?
	local best, bestD = nil, math.huge
	for _, o in Ctx.Fighters.list(f.ctx) do
		if o.player and not o.dead and Ctx.Fighters.hostile(f, o) then
			local d = (o.root.Position - f.root.Position).Magnitude
			if d < bestD then
				best, bestD = o, d
			end
		end
	end
	return best
end

local function face(f: Fighter, at: Vector3)
	local p = f.root.Position
	f.root.CFrame = CFrame.lookAt(p, Vector3.new(at.X, p.Y, at.Z))
end

local function think(b: Brain, now: number)
	local f = b.f
	if now < f.stunUntil then
		return
	end
	local target, dist = nearestHostile(f)
	if f.data.hunter then
		local prey = nearestPlayer(f)
		if prey then
			target, dist = prey, (prey.root.Position - f.root.Position).Magnitude
		end
	end
	if b.role == "ally" and target then
		-- Squadmates fight at your side instead of racing off to empty the chutes before you arrive.
		local buddy = nearestHuman(f)
		if buddy and (target.root.Position - buddy.root.Position).Magnitude > 22 then
			target, dist = nil, math.huge
		end
	end
	local tele = if f.side ~= "mob" then inDanger(f) else nil
	if f.kind == "boss" and target and now >= (f.data.nextSlam or 0) then
		f.data.nextSlam = now + Config.BossReward.SlamEvery * rng:NextNumber(0.85, 1.15)
		local at = (nearestPlayer(f) or target).root.Position
		slam(f, at, Config.BossReward.SlamRadius * (f.data.slamScale or 1), f.stats.damage * 1.4)
		if (f.data.tier or 1) >= 3 then
			local other = nearestHuman(f)
			if other then
				task.delay(0.6, slam, f, other.root.Position + Vector3.new(6, 0, 6), 9, f.stats.damage)
			end
		end
	end
	local read = false
	if b.role == "duelist" and target then
		local nextMash, nextSaw, isRead =
			Combat.rhythm(f.data.mash or 0, target.lastSwing, f.data.sawSwing or 0, target.stats.cooldown, Config)
		f.data.mash = nextMash
		f.data.sawSwing = nextSaw
		read = isRead
		-- Keep windUp and dmgMult locked while a swing is mid-lift so a read punish lands at full power.
		if now >= (f.data.landsAt or 0) then
			f.data.power = f.data.power or f.dmgMult
			local windUp, dmgMult = Combat.punishStats(f.data.power, read, Config)
			f.data.windUp = windUp
			f.dmgMult = dmgMult
		end
	end
	local ready = now - f.lastSwing >= f.stats.cooldown * (f.data.rest or 1)
	local hold = false
	if b.role == "duelist" and target and ready and dist <= f.stats.reach + target.root.Size.X then
		-- a rival does not flail: it waits for you to waste a swing, then lifts its hammer
		-- the third swing in a row is read: it answers at once, quicker and harder
		if read then
			f.data.patience = 0
		end
		f.data.eyes = f.data.eyes or now
		f.data.patience = f.data.patience
			or rng:NextNumber(Config.Clang.Patience[1], Config.Clang.Patience[2]) * (f.data.rest or 1)
		hold = not Combat.opens(now - target.lastSwing, now - f.data.eyes, f.data.patience, Config)
		ready = not hold
	end
	local action = BotBrain.decide({
		hold = hold,
		hp = f.hum.Health,
		maxHp = f.hum.MaxHealth,
		dist = if target then dist - (target.root.Size.X / 2) else nil,
		reach = f.stats.reach,
		ready = ready,
		boostReady = now - f.lastBoost >= Config.Swing.BoostCooldown,
		hasBoost = (f.stats.thrust or 0) > 0,
		danger = tele ~= nil,
		role = b.role,
		roll = rng:NextNumber(),
	})
	local pos = f.root.Position
	local friend = if b.role == "ally" then nearestHuman(f) else nil
	if friend and action ~= "dodge" and action ~= "swing" then
		-- never stand in the smith's own space: it hides them from their player
		local off = (pos - friend.root.Position) * Vector3.new(1, 0, 1)
		if off.Magnitude < 7 then
			f.hum:MoveTo(friend.root.Position + flat(off) * 11)
			return
		end
	end
	if action == "dodge" and tele then
		f.hum:MoveTo(tele.pos + flat(pos - tele.pos) * (tele.r + 5))
	elseif action == "idle" then
		if friend then
			local side = if f.id % 2 == 0 then 1 else -1
			f.hum:MoveTo(friend.root.Position + friend.root.CFrame.RightVector * 10 * side)
		end
	elseif target then
		local tpos = target.root.Position
		if action == "swing" then
			face(f, tpos)
			if read then
				Ctx.Net.pushAll("dmg", { p = f.root.Position + Vector3.new(0, 3.8, 0), n = 0, t = "READ!" })
			end
			f.data.eyes, f.data.patience, f.data.mash = nil, nil, 0
			Ctx.Fighters.swing(f)
		elseif action == "boost" then
			face(f, tpos)
			Ctx.Fighters.boost(f)
		elseif action == "retreat" then
			f.hum:MoveTo(pos + flat(pos - tpos) * 12)
		elseif action == "strafe" then
			if rng:NextNumber() < 0.2 then
				b.strafe = -b.strafe
			end
			local perp = flat(tpos - pos):Cross(Vector3.yAxis)
			f.hum:MoveTo(pos + perp * 6 * b.strafe)
		else
			-- chase: stop just inside reach so swings land.
			-- Squadmates come at a foe from the side away from their smith.
			local from = flat(pos - tpos)
			if friend then
				from = flat(from + flat(tpos - friend.root.Position) * 1.2)
			end
			f.hum:MoveTo(tpos + from * math.max(1.5, f.stats.reach * (if f.kind == "boss" then 0.92 else 0.6)))
		end
		-- Specials for bots with gear that rewards them.
		if
			b.role ~= "enemy"
			and dist < f.stats.reach + 2
			and now - f.lastSpecial > Config.Swing.SpecialCooldown + 2
			and rng:NextNumber() < 0.15
		then
			Ctx.Fighters.special(f)
		end
	end
end

-- ── hub training dummies (tutorial step 0) ─────────────────────────────────────

local function spawnDummy(i: number)
	local pos = Ctx.World.Dummies[i]
	local e = Config.Enemies.dummy
	local look = ENEMY_LOOK.dummy
	local f = npc({
		kind = "dummy",
		look = "dummy",
		name = "Training Dummy",
		color = look.color,
		pos = pos,
		hp = e.hp,
		speed = 0,
		mat = look.mat,
		side = "mob",
		ctx = "hub",
		stats = mobStats(0, 1),
		knockTaken = 0.3,
		onDeath = function(_f, killer)
			local p = killer and killer.player
			if p then
				Ctx.Store.addScrap(p, e.scrap)
				Ctx.Store.addXp(p, e.xp)
				Ctx.Net.push(p, "loot", { p = pos + Vector3.new(0, 4, 0), s = e.scrap, x = e.xp })
				local s = ps(p)
				s.dummyKills += 1
				local d = Ctx.Store.get(p)
				if d and d.tutorial == 0 and s.dummyKills >= Config.Onboarding.DummyCount then
					d.tutorial = 1
					Ctx.Net.push(p, "win", { text = "Warmed up!", sub = "Now bolt a rocket onto your hammer" })
				end
			end
			task.delay(2.5, spawnDummy, i)
		end,
	})
	f.root.Anchored = false
	f.hum.WalkSpeed = 0
	f.hum.JumpPower = 0
end

-- ── Wave Pit ───────────────────────────────────────────────────────────────────

type Pit = {
	active: boolean,
	wave: number,
	members: { [Player]: boolean },
	bots: { Fighter },
	mobs: { Fighter },
	phase: string,
	phaseUntil: number,
	queue: { string },
	nextSpawn: number,
	allyKills: number,
	heroKills: number,
}
local pit: Pit = {
	active = false,
	wave = 0,
	members = {},
	bots = {},
	mobs = {},
	phase = "idle",
	phaseUntil = 0,
	queue = {},
	nextSpawn = 0,
	allyKills = 0,
	heroKills = 0,
}

local function members(set: { [Player]: boolean }): { Player }
	local out = {}
	for p in set do
		if p.Parent then
			table.insert(out, p)
		end
	end
	return out
end

local function pitMult(): (number, number)
	local humans = #members(pit.members)
	local coop = Combat.coopMult(humans, Config)
	return coop * (if feverOn() then Config.Events.FeverScrapMult else 1), coop
end

local function pitReward(scrap: number, xp: number, at: Vector3?)
	local sm, xm = pitMult()
	for _, p in members(pit.members) do
		local s = ps(p)
		local sc = if scrap > 0 then math.max(1, math.floor(scrap * sm + 0.5)) else 0
		s.unbanked += sc
		Ctx.Store.addXp(p, xp * xm)
		if at then
			Ctx.Net.push(p, "loot", { p = at, s = sc, x = math.floor(xp * xm) })
		end
		Ctx.Store.markDirty(p)
	end
end

local function anchorLevel(): (number, number)
	local lv, day = 1, 1
	for _, p in members(pit.members) do
		lv = math.max(lv, Ctx.Store.level(p))
		day = math.max(day, Ctx.Store.day(p))
	end
	return lv, day
end

local function fillSquad()
	for i = #pit.bots, 1, -1 do
		if pit.bots[i].dead then
			table.remove(pit.bots, i)
		end
	end
	local humans = #members(pit.members)
	local want = math.max(0, Config.Waves.SquadSize - humans)
	local lv, day = anchorLevel()
	while #pit.bots < want do
		local pos = Ctx.World.Arenas.pit.center + Vector3.new((if #pit.bots == 0 then -1 else 1) * 9, 0, 6)
		table.insert(pit.bots, botFighter(lv, day, 1, pos, "hero", "pit", "ally", nil))
	end
	while #pit.bots > want do
		local b = table.remove(pit.bots) :: Fighter
		Ctx.Fighters.remove(b)
	end
	for _, b in pit.bots do
		b.hum.Health = b.hum.MaxHealth
	end
end

-- Nobody in the ring has a finished run yet.
local function firstRun(): boolean
	for _, p in members(pit.members) do
		local d = Ctx.Store.get(p)
		if d and d.pitBest > 0 then
			return false
		end
	end
	return true
end

local chute = 1
local function spawnMob(kind: string)
	local humans = #members(pit.members)
	local headcount = math.max(Config.Waves.SquadSize, humans)
	local _ = headcount
	local e = Combat.enemy(kind, pit.wave, Config)
	local def = Config.Enemies[kind]
	local look = ENEMY_LOOK[kind]
	-- They tumble out of the two slag chutes under the great anvil, so a wave always arrives as a crowd you can
	-- see coming. Later waves also climb in from the sides.
	local a = Ctx.World.Arenas.pit
	chute = -chute
	local pos = a.center + Vector3.new(chute * 12 + rng:NextNumber(-3, 3), 8, -(a.radius - 8) + rng:NextNumber(-2, 3))
	local fling = true
	if pit.wave >= 4 and rng:NextNumber() < 0.3 then
		pos = Ctx.World.arenaPoint("pit", rng, a.radius - 14)
		fling = false
	end
	local f = npc({
		kind = "mob",
		name = def.name,
		color = look.color,
		pos = pos,
		hp = e.hp,
		speed = e.speed,
		scale = e.size,
		look = if kind == "scrapling" then "imp" else kind,
		mat = look.mat,
		side = "mob",
		ctx = "pit",
		stats = mobStats(e.dmg, e.size),
		knockTaken = 1 / e.size,
		role = "enemy",
		data = { windUp = 0.45 },
		dmgMult = Combat.hunterBite(1, firstRun(), Config),
		onDeath = function(dead, killer)
			if killer and killer.kind == "ally" then
				pit.allyKills += 1
			else
				pit.heroKills += 1
			end
			pitReward(e.scrap, e.xp, dead.root.Position + Vector3.new(0, 3, 0))
		end,
	})
	table.insert(pit.mobs, f)
	if fling then
		-- Spat out of the chute in a high arc that lands in front of a player: towards the middle of the ring
		-- when they stand near its edge, otherwise on the anvil side.
		local at = a.center
		local people = members(pit.members)
		local who = people[rng:NextInteger(1, math.max(1, #people))]
		local hero = who and Ctx.Fighters.playerFighter(who)
		if hero and not hero.dead then
			at = hero.root.Position
		end
		local out = (at - a.center) * Vector3.new(1, 0, 1)
		local dir = if out.Magnitude > 13 then -out.Unit else Vector3.new(0, 0, -1)
		local to = at + CFrame.Angles(0, rng:NextNumber(-0.8, 0.8), 0) * dir * rng:NextNumber(10, 17)
		to = Vector3.new(to.X, a.center.Y, to.Z)
		local secs = 1.05
		local d = to - pos
		local v = Vector3.new(d.X / secs, d.Y / secs + workspace.Gravity * secs / 2, d.Z / secs)
		f.stunUntil = os.clock() + secs
		f.hum.PlatformStand = true
		f.root.AssemblyLinearVelocity = v
		task.delay(secs, function()
			if f.root.Parent and not f.dead then
				f.hum.PlatformStand = false
				f.root.AssemblyAngularVelocity = Vector3.zero
				f.root.CFrame = CFrame.new(f.root.Position) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
			end
		end)
	end
end

local function spawnPitBoss()
	local humans = #members(pit.members)
	local hp = Combat.pitBoss(pit.wave, math.max(1, humans), Config)
	local b = Config.Bosses[1]
	local f = npc({
		kind = "boss",
		name = "Pit Colossus",
		color = Color3.fromRGB(b.color[1], b.color[2], b.color[3]),
		pos = Ctx.World.arenaPoint("pit", rng, 20),
		hp = hp,
		speed = 10,
		scale = 2.2,
		look = "furnace",
		mat = Enum.Material.CrackedLava,
		side = "mob",
		ctx = "pit",
		stats = mobStats(b.dmg, 2.2),
		knockTaken = 0.12,
		role = "enemy",
		data = { windUp = 0.6, nextSlam = os.clock() + 3, slamScale = 0.8, tier = 1, hunter = true },
		dmgMult = Combat.hunterBite(pit.wave, firstRun(), Config),
		onDeath = function(dead)
			local sc, xp = Combat.pitBossReward(pit.wave, Config)
			pitReward(sc, xp, dead.root.Position + Vector3.new(0, 6, 0))
			for _, p in members(pit.members) do
				Ctx.Net.push(p, "win", { text = "Colossus down!", sub = "Checkpoint reached" })
			end
		end,
	})
	table.insert(pit.mobs, f)
	Ctx.Net.pushAll("bossbar", { m = f.model, name = f.name, c = "pit" })
end

local function startWave(w: number)
	pit.wave = w
	pit.phase = "fight"
	pit.allyKills, pit.heroKills = 0, 0
	pit.queue = {}
	if Combat.isBossWave(w, Config) then
		spawnPitBoss()
	else
		pit.queue = Combat.wave(w, Config.Waves.SquadSize, Config)
	end
	pit.nextSpawn = 0
	for _, p in members(pit.members) do
		Ctx.Net.push(p, "wave", { wave = w, boss = Combat.isBossWave(w, Config) })
		Ctx.Store.markDirty(p)
	end
end

function Arenas.allyBlow(target: Fighter, amount: number): number
	if target.ctx ~= "pit" then
		return amount
	end
	local h = target.hum
	return Combat.allyBlow(amount, h.Health, h.MaxHealth, pit.allyKills, pit.heroKills, target.kind == "boss", Config)
end

-- Some foes always walk past the squad and come for the players, the heavy ones first.
local function assignHunters()
	local want = Combat.hunters(pit.wave, Config) * #members(pit.members)
	local spare: { Fighter } = {}
	for _, f in pit.mobs do
		if not f.dead then
			if f.data.hunter then
				want -= 1
			else
				table.insert(spare, f)
			end
		end
	end
	if want <= 0 or #spare == 0 then
		return
	end
	table.sort(spare, function(x: Fighter, y: Fighter): boolean
		return (x.stats.damage :: number) > (y.stats.damage :: number)
	end)
	for i = 1, math.min(want, #spare) do
		spare[i].data.hunter = true
		spare[i].data.windUp = Config.Waves.HunterWindUp
		spare[i].dmgMult = Combat.hunterBite(pit.wave, firstRun(), Config)
	end
end

local function endPit()
	for _, f in pit.mobs do
		Ctx.Fighters.remove(f)
	end
	for _, f in pit.bots do
		Ctx.Fighters.remove(f)
	end
	pit.active = false
	pit.wave = 0
	pit.mobs = {}
	pit.bots = {}
	pit.queue = {}
	pit.phase = "idle"
	table.clear(pit.members)
end

local function waveCleared(now: number)
	local sc, xp = Combat.waveClear(pit.wave, Config)
	pitReward(sc, xp, nil)
	local checkpoint = pit.wave % Config.Waves.CheckpointEvery == 0
	for _, p in members(pit.members) do
		local d = Ctx.Store.get(p)
		local best = false
		if d then
			best = d.pitBest > 0 and pit.wave > math.max(d.pitBest, d.bestWave)
			d.bestWave = math.max(d.bestWave, pit.wave)
			if d.tutorial == 2 then
				d.tutorial = 3
				Ctx.Net.push(p, "win", { text = "First wave down!", sub = "The crowd knows your name" })
			end
		end
		if checkpoint then
			local n = bank(p)
			Ctx.Net.toast(p, string.format("Checkpoint! %d scrap banked safely", n), "good")
		else
			Ctx.Net.push(p, "wave", { wave = pit.wave, cleared = true, best = best, next = Config.Waves.Intermission })
		end
	end
	pit.mobs = {}
	pit.phase = "rest"
	pit.phaseUntil = now + Config.Waves.Intermission
	fillSquad()
end

local function pitStep(now: number)
	if not pit.active then
		return
	end
	for p in pit.members do
		if not p.Parent or ps(p).ctx ~= "pit" then
			pit.members[p] = nil
		end
	end
	if next(pit.members) == nil then
		endPit()
		return
	end
	if pit.phase == "rest" then
		if now >= pit.phaseUntil then
			startWave(pit.wave + 1)
		end
	elseif pit.phase == "fight" then
		local alive = 0
		local ring = Ctx.World.Arenas.pit
		for i = #pit.mobs, 1, -1 do
			local f = pit.mobs[i]
			local off = f.root.Position - ring.center
			if not f.dead and (not f.root.Parent or Combat.astray(off.X, off.Y, off.Z, ring.radius)) then
				Ctx.Fighters.remove(f) -- a foe nobody can reach must not hold up the wave
			end
			if f.dead then
				table.remove(pit.mobs, i)
			else
				alive += 1
			end
		end
		assignHunters()
		if #pit.queue > 0 and now >= pit.nextSpawn and alive < Config.Waves.MaxAlive then
			local kind = table.remove(pit.queue, 1) :: string
			spawnMob(kind)
			pit.nextSpawn = now + (if kind == "scrapling" then Config.Waves.SwarmGap else Config.Waves.SpawnGap)
		elseif #pit.queue == 0 and alive == 0 then
			waveCleared(now)
		end
	end
end

-- The plaque at the end of a run: how far, what hurt, and what it was worth.
local function pitResult(player: Player, killer: Fighter?, kept: number, lost: number)
	local d = Ctx.Store.get(player)
	if not d or pit.wave < 1 then
		return
	end
	local worst, took = Rounds.worst(ps(player).hurt)
	-- The short guided visit is not a run: the first real one sets the mark to beat.
	local guided = ps(player).guided and pit.wave <= 2
	local r = Rounds.pit(if guided then { pitBest = 0 } else d, pit.wave) :: any
	r.killer = if killer then killer.name else nil
	r.worst = worst
	r.took = took
	r.kept = kept
	r.lost = lost
	r.pay = (Combat.waveClear(r.next, Config))
	r.boss = Combat.isBossWave(r.next, Config)
	Ctx.Net.push(player, "pitResult", r)
	Ctx.Store.markDirty(player)
end

local function enterPit(player: Player)
	setCtx(player, "pit")
	ps(player).unbanked = 0
	ps(player).hurt = {}
	local rec = Ctx.Store.get(player)
	ps(player).guided = rec ~= nil and rec.pitBest == 0 and rec.tutorial <= 2
	local a = Ctx.World.Arenas.pit
	-- Nobody walks into the Pit: the fairground throws you in. The client flies its own body along the arc.
	local to = a.center + Vector3.new(rng:NextNumber(-4, 4), 0, a.radius - 32)
	Ctx.Net.push(player, "fling", { p = to, t = 1.05 })
	task.delay(2.4, function()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if ps(player).ctx == "pit" and root and root:IsA("BasePart") then
			local off = root.Position - a.center
			if Vector3.new(off.X, 0, off.Z).Magnitude > a.radius + 1 or off.Y < -4 then
				teleport(player, to, a.center)
			end
		end
	end)
	heal(player)
	pit.members[player] = true
	if not pit.active then
		pit.active = true
		pit.wave = 0
		pit.phase = "rest"
		pit.phaseUntil = os.clock() + 2.2
	end
	fillSquad()
	Ctx.Net.push(player, "arena", { id = "pit", wave = pit.wave })
end

-- ── Boss Gate ──────────────────────────────────────────────────────────────────

type BossRun = { active: boolean, tier: number, members: { [Player]: boolean }, bots: { Fighter }, boss: Fighter? }
local bossRun: BossRun = { active = false, tier = 1, members = {}, bots = {}, boss = nil }

local function endBoss()
	if bossRun.boss then
		Ctx.Fighters.remove(bossRun.boss)
	end
	for _, f in bossRun.bots do
		Ctx.Fighters.remove(f)
	end
	bossRun.active = false
	bossRun.boss = nil
	bossRun.bots = {}
	table.clear(bossRun.members)
end

local function bossDefeated(tier: number)
	local def = Config.Bosses[tier]
	local sc, xp = Combat.bossReward(tier, Config)
	local coop = Combat.coopMult(#members(bossRun.members), Config)
	local fever = if feverOn() then Config.Events.FeverScrapMult else 1
	local names = {}
	for _, p in members(bossRun.members) do
		local d = Ctx.Store.get(p)
		if d then
			Ctx.Store.addScrap(p, sc * coop * fever)
			Ctx.Store.addXp(p, xp * coop)
			local ores = 1 + (if tier >= 3 then 1 else 0)
			d.ores[def.ore] = (d.ores[def.ore] or 0) + ores
			d.bossKills[def.id] = (d.bossKills[def.id] or 0) + 1
			Ctx.Net.push(p, "win", {
				text = def.name .. " down!",
				sub = string.format("+%d scrap  +%d %s ore", math.floor(sc * coop * fever), ores, def.ore),
			})
			table.insert(names, p.DisplayName)
		end
	end
	if #names > 0 then
		Ctx.Net.announce(string.format("%s defeated the %s!", table.concat(names, " & "), def.name), "boss")
	end
	task.delay(5, function()
		for _, p in members(bossRun.members) do
			if ps(p).ctx == "boss" then
				Arenas.leave(p)
			end
		end
		endBoss()
	end)
end

local function startBoss(tier: number)
	local def = Config.Bosses[tier]
	local stats = Combat.boss(tier, 1, Config)
	local a = Ctx.World.Arenas.boss
	bossRun.active = true
	bossRun.tier = tier
	local scale = 2.4 + tier * 0.35
	local f = npc({
		kind = "boss",
		name = def.name,
		color = Color3.fromRGB(def.color[1], def.color[2], def.color[3]),
		pos = a.center + Vector3.new(0, 0, -18),
		hp = stats.hp,
		speed = 9 + tier,
		scale = scale,
		look = "furnace",
		mat = if tier >= 4 then Enum.Material.Foil else Enum.Material.CrackedLava,
		side = "mob",
		ctx = "boss",
		stats = mobStats(stats.dmg, scale * 0.8),
		knockTaken = 0.08,
		role = "enemy",
		data = { windUp = 0.6, nextSlam = os.clock() + 3.5, slamScale = 1 + tier * 0.08, tier = tier },
		onDeath = function()
			bossDefeated(tier)
		end,
	})
	bossRun.boss = f
	Ctx.Net.pushAll("bossbar", { m = f.model, name = def.name, c = "boss" })
end

local function enterBoss(player: Player, tier: number?)
	local lv, day = Ctx.Store.level(player), Ctx.Store.day(player)
	local t = tier or Progression.highestBoss(lv, day, Config)
	if not Progression.bossOpen(t, lv, day, Config) then
		Ctx.Net.toast(player, "That boss tier is still locked", "bad")
		return
	end
	if bossRun.active and bossRun.boss and bossRun.boss.dead then
		Ctx.Net.toast(player, "Boss arena is resetting, try again in a moment", "info")
		return
	end
	setCtx(player, "boss")
	local a = Ctx.World.Arenas.boss
	teleport(player, a.center + Vector3.new(rng:NextNumber(-5, 5), 0, a.radius - 12), a.center)
	heal(player)
	bossRun.members[player] = true
	if not bossRun.active then
		startBoss(t)
	elseif bossRun.boss then
		-- Late joiner: boss gains HP so co-op stays a fight.
		local h = bossRun.boss.hum
		local add = Config.Bosses[bossRun.tier].hp * 0.35
		h.MaxHealth += add
		h.Health += add
		Ctx.Net.push(player, "bossbar", { m = bossRun.boss.model, name = bossRun.boss.name })
	end
	-- Two bot allies, trimmed as humans join.
	local want = math.max(0, 2 - (#members(bossRun.members) - 1))
	while #bossRun.bots < want do
		local pos = a.center + Vector3.new(rng:NextNumber(-10, 10), 0, a.radius - 14)
		table.insert(bossRun.bots, botFighter(math.max(lv, 3), day, 1, pos, "hero", "boss", "ally", nil))
	end
	Ctx.Net.push(player, "arena", { id = "boss", tier = bossRun.tier })
end

local function bossStep()
	if not bossRun.active then
		return
	end
	for p in bossRun.members do
		if not p.Parent or ps(p).ctx ~= "boss" then
			bossRun.members[p] = nil
		end
	end
	if next(bossRun.members) == nil and not (bossRun.boss and bossRun.boss.dead) then
		endBoss()
	end
end

-- ── Duel Ring ──────────────────────────────────────────────────────────────────

type Duel = {
	phase: string, -- idle | waiting | fight | over
	a: Player?,
	b: Player?,
	bot: Fighter?,
	waitUntil: number,
	rookie: boolean,
	card: any,
	ready: { [Player]: boolean },
}
local duel: Duel =
	{ phase = "idle", a = nil, b = nil, bot = nil, waitUntil = 0, rookie = false, card = nil, ready = {} }

local function duelReset()
	if duel.bot then
		Ctx.Fighters.remove(duel.bot)
	end
	duel.phase = "idle"
	duel.a = nil
	duel.b = nil
	duel.bot = nil
	duel.card = nil
	duel.ready = {}
end

local function corner(side: string): Vector3
	return Ctx.World.Arenas.duel.center + Vector3.new(if side == "A" then -12 else 12, 0, 0)
end

-- Between rounds both fighters stay in the ring. Returns true if this player belongs there.
function Arenas.ringside(player: Player): boolean
	if duel.phase ~= "over" or (duel.a ~= player and duel.b ~= player) then
		return false
	end
	local side = if duel.a == player then "A" else "B"
	setCtx(player, "duel", side)
	teleport(player, corner(side), corner(if side == "A" then "B" else "A"))
	return true
end

local function duelResult(winner: Player?, loser: Player?, _vsBot: boolean)
	local c = Config.Duel
	local card = duel.card
	local bot = duel.bot
	local function statsFor(p: Player?): any
		if p then
			local f = Ctx.Fighters.playerFighter(p)
			return f and f.stats
		end
		return bot and bot.stats
	end
	local ws, ls = statsFor(winner), statsFor(loser)
	local edge = if ws and ls then Rounds.edge(ws, ls) else nil
	-- A beaten rival goes back to the forge and swaps in a concrete part to counter what beat them.
	local rebuilt: string? = nil
	local rebuiltPart: string? = nil
	local rebuiltVs: string? = nil
	if winner and card and bot then
		local level, day = Ctx.Store.level(winner), Ctx.Store.day(winner)
		local budget = Progression.budget(level, Config)
		local _, allowed = Progression.unlocked(level, day, Config)
		local d = Ctx.Store.get(winner)
		local mult = if d and d.duels < Config.Bots.RookieDuels then Config.Bots.RookieBudgetMult else 1
		local purse = { weight = budget.weight * mult, power = math.floor(budget.power * mult) }
		local edgeKey = if edge then edge.key else "skill"
		local counter = Blueprint.counterRebuild(card.bp, edgeKey, purse, Config, allowed)
		card.bp = counter.bp
		if counter.partName ~= "" then
			rebuilt = counter.counterKey
			rebuiltPart = counter.partName
			rebuiltVs = edgeKey
		end
	end
	local function pay(p: Player, won: boolean, foe: string)
		local d = Ctx.Store.get(p)
		if not d then
			return
		end
		d.duels += 1
		if won then
			d.duelWins += 1
		end
		local scrap = if won then c.WinScrap else c.LoseScrap
		Ctx.Store.addScrap(p, scrap)
		Ctx.Store.addXp(p, if won then c.WinXp else c.LoseXp)
		local score = Rounds.duel(d.rivals, foe, won)
		Ctx.Net.push(p, "duelResult", {
			won = won,
			foe = foe,
			w = score.w,
			l = score.l,
			edge = edge,
			scrap = scrap,
			pay = c.WinScrap,
			bot = card ~= nil,
			rebuilt = rebuilt,
			rebuiltPart = rebuiltPart,
			rebuiltVs = rebuiltVs,
		})
	end
	local botName = if card then card.name else "Rival"
	if winner then
		pay(winner, true, if loser then loser.DisplayName else botName)
	end
	if loser then
		pay(loser, false, if winner then winner.DisplayName else botName)
	end
	duel.phase = "over"
	duel.ready = {}
	duel.waitUntil = os.clock() + 40
	local mine = duel.a
	-- both back on their feet, in their corners, while the plaque is up
	task.delay(1.5, function()
		if duel.phase ~= "over" or duel.a ~= mine then
			return
		end
		for _, p in { duel.a, duel.b } do
			if p and p.Parent and ps(p).ctx == "dead" then
				task.spawn(function()
					p:LoadCharacterAsync()
				end)
			elseif p and p.Parent then
				heal(p)
			end
		end
		if card and duel.a then
			if duel.bot then
				Ctx.Fighters.remove(duel.bot)
			end
			local owner = duel.a :: Player
			local wait = botFighter(
				Ctx.Store.level(owner),
				Ctx.Store.day(owner),
				1,
				corner("B"),
				"A", -- same side: nobody can hit a smith who is catching his breath
				"duel",
				"duelist",
				nil,
				card
			)
			wait.stunUntil = math.huge
			duel.bot = wait
		end
	end)
end

local function startDuel()
	local a = Ctx.World.Arenas.duel
	local ca = a.center + Vector3.new(-12, 0, 0)
	local cb = a.center + Vector3.new(12, 0, 0)
	duel.phase = "fight"
	duel.ready = {}
	if duel.bot then
		Ctx.Fighters.remove(duel.bot)
		duel.bot = nil
	end
	local pa = duel.a :: Player
	setCtx(pa, "duel", "A")
	teleport(pa, ca, cb)
	heal(pa)
	local now = os.clock()
	local fa = Ctx.Fighters.playerFighter(pa)
	if fa then
		fa.stunUntil = now + Config.Duel.Countdown
	end
	local oppName: string
	if duel.b then
		local pb = duel.b :: Player
		setCtx(pb, "duel", "B")
		teleport(pb, cb, ca)
		heal(pb)
		local fb = Ctx.Fighters.playerFighter(pb)
		if fb then
			fb.stunUntil = now + Config.Duel.Countdown
		end
		oppName = pb.DisplayName
		Ctx.Net.push(pb, "duel", { opp = pa.DisplayName, count = Config.Duel.Countdown })
	else
		local d = Ctx.Store.get(pa)
		local rookie = d ~= nil and d.duels < Config.Bots.RookieDuels
		duel.rookie = rookie
		local lv, day = Ctx.Store.level(pa), Ctx.Store.day(pa)
		local bot = botFighter(
			lv,
			day,
			if rookie then Config.Bots.RookieBudgetMult else 1,
			cb,
			"B",
			"duel",
			"duelist",
			function()
				if duel.phase == "fight" then
					duelResult(duel.a, nil, true)
				end
			end,
			duel.card
		)
		duel.card = bot.data.card
		bot.stunUntil = now + Config.Duel.Countdown
		bot.data.windUp = Config.Clang.DuelWindUp
		if rookie then
			-- first duels are a fair fight: a rookie rival never swings much harder than your own weapon does
			local mine = if fa then fa.stats.damage * fa.dmgMult else 6
			local theirs = math.max(1, bot.stats.damage)
			-- the very first one is gentle; after a win it hits like it means it
			local fresh = d == nil or d.duelWins == 0
			bot.dmgMult = if fresh
				then math.min(0.9, math.max(7, mine * 1.3) / theirs)
				else math.min(1, math.max(9, mine * 1.6) / theirs)
			if d and d.duelWins == 0 then
				bot.data.rest = 1 + math.min(Config.Bots.RookieRestMax, d.duels * Config.Bots.RookieRest)
			end
		end
		duel.bot = bot
		oppName = bot.name
		Ctx.Net.push(pa, "bossbar", { m = bot.model, name = bot.name, c = "duel" })
	end
	Ctx.Net.push(pa, "duel", { opp = oppName, count = Config.Duel.Countdown })
end

local function enterDuel(player: Player)
	if duel.phase == "waiting" and duel.a and duel.a ~= player then
		duel.b = player
		startDuel()
		return
	end
	if duel.phase ~= "idle" then
		Ctx.Net.toast(player, "Ring is busy. The Pit has room", "info")
		return
	end
	duel.phase = "waiting"
	duel.a = player
	duel.waitUntil = os.clock() + Config.Bots.DuelWaitSeconds
	setCtx(player, "duel", "A")
	local a = Ctx.World.Arenas.duel
	teleport(player, a.center + Vector3.new(-12, 0, 0), a.center)
	heal(player)
	Ctx.Net.push(player, "arena", { id = "duel", waiting = Config.Bots.DuelWaitSeconds })
	Ctx.Net.pushAll("toast", { text = player.DisplayName .. " is looking for a duel", tone = "info" })
end

local function duelStep(now: number)
	if duel.phase == "waiting" then
		local a = duel.a
		if not a or not a.Parent or ps(a).ctx ~= "duel" then
			duelReset()
		elseif now >= duel.waitUntil then
			startDuel()
		end
	elseif duel.phase == "over" then
		if now >= duel.waitUntil then
			for _, p in { duel.a, duel.b } do
				if p and p.Parent and ps(p).ctx == "duel" then
					Arenas.leave(p)
				end
			end
			duelReset()
		end
	elseif duel.phase == "fight" then
		for _, p in { duel.a, duel.b } do
			if p and (not p.Parent or ps(p).ctx ~= "duel") then
				-- Someone left mid-fight: the other side wins.
				local other = if p == duel.a then duel.b else duel.a
				duelResult(other, if p.Parent then p else nil, duel.bot ~= nil)
				if duel.bot then
					Ctx.Fighters.remove(duel.bot)
					duel.bot = nil
				end
				return
			end
		end
	end
end

-- ── public API ─────────────────────────────────────────────────────────────────

function Arenas.enter(player: Player, mode: string, tier: number?)
	local s = ps(player)
	if s.ctx ~= "hub" then
		Ctx.Net.toast(player, "Leave this arena first", "info")
		return
	end
	local f = Ctx.Fighters.playerFighter(player)
	if not f or f.dead then
		return
	end
	if mode == "pit" then
		enterPit(player)
	elseif mode == "boss" then
		enterBoss(player, tier)
	elseif mode == "duel" then
		enterDuel(player)
	end
end

-- Cash out / leave: banks unbanked Pit loot and returns to the hub.
function Arenas.leave(player: Player)
	local s = ps(player)
	if s.ctx == "hub" then
		return
	end
	if s.ctx == "pit" then
		pitResult(player, nil, bank(player), 0)
	end
	if s.ctx == "duel" and duel.phase == "waiting" and duel.a == player then
		duelReset()
	end
	if s.ctx == "duel" and duel.phase == "over" and (duel.a == player or duel.b == player) then
		local other = if duel.a == player then duel.b else duel.a
		duelReset()
		if other and other.Parent and ps(other).ctx == "duel" then
			Ctx.Net.toast(other, player.DisplayName .. " left the ring", "info")
			Arenas.leave(other)
		end
	end
	setCtx(player, "hub")
	teleport(player, Ctx.World.Spawn + Vector3.new(rng:NextNumber(-3, 3), 0, 0), Vector3.zero)
	heal(player)
	Ctx.Net.push(player, "arena", { id = "hub" })
end

-- Straight back in from the result plaque. Never waits for the respawn clock.
function Arenas.again(player: Player, mode: string)
	local s = ps(player)
	if s.busy then
		return
	end
	s.busy = true
	if s.ctx == "dead" then
		player:LoadCharacterAsync()
		local t0 = os.clock()
		while player.Parent and ps(player).ctx == "dead" and os.clock() - t0 < 4 do
			task.wait()
		end
	end
	s.busy = false
	if not player.Parent then
		return
	end
	if mode == "duel" and duel.phase == "over" and (duel.a == player or duel.b == player) then
		duel.ready[player] = true
		local other = if duel.a == player then duel.b else duel.a
		if other and not duel.ready[other] then
			Ctx.Net.toast(player, "Waiting for " .. other.DisplayName, "info")
			return
		end
		startDuel()
	elseif mode == "bell" then
		Arenas.leave(player)
		teleport(player, Layout.BellPad, Layout.Bell)
	elseif mode == "pit" or mode == "duel" then
		Arenas.leave(player)
		Arenas.enter(player, mode)
	end
end

-- Who has been hurting this player since the run began.
function Arenas.hurt(player: Player, attacker: Fighter?, amount: number)
	if attacker then
		local h = ps(player).hurt
		h[attacker.name] = (h[attacker.name] or 0) + amount
	end
end

function Arenas.onPlayerDied(player: Player, f: Fighter)
	local s = ps(player)
	if s.ctx == "pit" then
		local lost = Combat.deathLoss(s.unbanked, Config)
		s.unbanked -= lost
		local kept = bank(player)
		pitResult(player, f.lastAttacker, kept, lost)
	elseif s.ctx == "duel" and duel.phase == "fight" then
		local other = if player == duel.a then duel.b else duel.a
		duelResult(other, player, duel.bot ~= nil)
	elseif s.ctx == "boss" then
		Ctx.Net.push(player, "lose", { text = "Knocked out", sub = "Bosses keep no loot from you. Try again!" })
	end
	s.ctx = "dead"
	Ctx.Store.markDirty(player)
end

function Arenas.state(player: Player): { [string]: any }
	local s = ps(player)
	local out: { [string]: any } = { ctx = s.ctx, unbanked = s.unbanked }
	if s.ctx == "pit" then
		out.wave = pit.wave
		out.squad = #pit.bots + #members(pit.members)
	elseif s.ctx == "boss" then
		out.tier = bossRun.tier
	end
	return out
end

-- Tester helpers.
function Arenas.spawnBots(n: number, player: Player)
	local s = ps(player)
	local lv, day = Ctx.Store.level(player), Ctx.Store.day(player)
	for _ = 1, n do
		if s.ctx == "pit" and pit.active then
			local pos = Ctx.World.arenaPoint("pit", rng, 4)
			table.insert(pit.bots, botFighter(lv, day, 1, pos, "hero", "pit", "ally", nil))
		else
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local at = if root and root:IsA("BasePart") then root.Position else Ctx.World.Spawn
			-- Hub sparring rival: a duelist on side B that only fights in the hub.
			botFighter(lv, day, 0.8, at + Vector3.new(rng:NextNumber(-12, 12), 0, -10), "B", "hub", "duelist", nil)
		end
	end
end

function Arenas.removeBots(): number
	local n = 0
	for i = #brains, 1, -1 do
		local f = brains[i].f
		if f.kind == "ally" or f.kind == "duelist" then
			Ctx.Fighters.remove(f)
			n += 1
		end
	end
	pit.bots = {}
	bossRun.bots = {}
	return n
end

function Arenas.skipWave(player: Player)
	if ps(player).ctx == "pit" and pit.active then
		for _, f in pit.mobs do
			Ctx.Fighters.remove(f)
		end
		pit.mobs = {}
		pit.queue = {}
	end
end

-- A real knockout by whoever is nearest, so the plaque can be checked in seconds.
function Arenas.knockout(player: Player)
	local f = Ctx.Fighters.playerFighter(player)
	if f and not f.dead then
		local foe = nearestHostile(f)
		Ctx.Fighters.damage(f, 1e6, foe)
	end
end

-- Ends the bout in the ring now; starts one first if the player is not in it.
function Arenas.bout(player: Player, win: boolean)
	if ps(player).ctx ~= "duel" then
		Arenas.leave(player)
		Arenas.enter(player, "duel")
		duel.waitUntil = os.clock()
	elseif duel.phase == "fight" and win and duel.bot then
		Ctx.Fighters.damage(duel.bot, 1e6, Ctx.Fighters.playerFighter(player))
	elseif duel.phase == "fight" and not win then
		local f = Ctx.Fighters.playerFighter(player)
		if f then
			Ctx.Fighters.damage(f, 1e6, duel.bot)
		end
	end
end

function Arenas.start()
	for i = 1, #Ctx.World.Dummies do
		spawnDummy(i)
	end
	Players.PlayerRemoving:Connect(function(p)
		bank(p)
		pstate[p] = nil
	end)
	-- Portal pads + return pads work by walking onto them.
	local debounce: { [Player]: number } = {}
	local function onPad(hit: BasePart, fn: (Player) -> ())
		local char = hit:FindFirstAncestorOfClass("Model")
		local p = char and Players:GetPlayerFromCharacter(char)
		if not p then
			return
		end
		local now = os.clock()
		if (debounce[p] or 0) > now then
			return
		end
		debounce[p] = now + 1.5
		fn(p)
	end
	for _, id in { "pit", "boss", "duel" } do
		local pad = Ctx.World.Stations["portal_" .. id]
		if pad then
			pad.Touched:Connect(function(hit)
				onPad(hit, function(p)
					if ps(p).ctx == "hub" then
						if id == "boss" then
							Ctx.Net.push(p, "open", { panel = "fight" })
						else
							Arenas.enter(p, id)
						end
					end
				end)
			end)
		end
		local back = Ctx.World.Stations["return_" .. id]
		if back then
			back.Touched:Connect(function(hit)
				onPad(hit, function(p)
					-- a hit that throws you over the exit must not forfeit the bout; the Leave button still does
					if ps(p).ctx == id and not (id == "duel" and duel.phase == "fight") then
						Arenas.leave(p)
					end
				end)
			end)
		end
	end
	-- One loop drives every brain and arena.
	task.spawn(function()
		local tick = 0
		while true do
			task.wait(0.1)
			tick += 1
			local now = os.clock()
			for i = #brains, 1, -1 do
				local b = brains[i]
				if b.f.dead then
					table.remove(brains, i)
				elseif now >= b.nextThink then
					b.nextThink = now + Config.Bots.ThinkInterval * rng:NextNumber(0.8, 1.2)
					local ok, err = pcall(think, b, now)
					if not ok then
						warn("[Anvil Brawl] brain error: " .. tostring(err))
						table.remove(brains, i)
					end
				end
			end
			-- The gap in the rail above the Pit is one big trigger: run at it, or get launched at it, and you drop in.
			for _, p in Players:GetPlayers() do
				local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if root and root:IsA("BasePart") and ps(p).ctx == "hub" and (debounce[p] or 0) < now then
					local at = root.Position
					if at.Z < -14 and at.Z > -40 and math.abs(at.X) < 8 then
						debounce[p] = now + 1.5
						Arenas.enter(p, "pit")
					end
				end
			end
			-- Whoever slips under an arena's floor is set back in the ring, not lost to the lake.
			for _, p in Players:GetPlayers() do
				local a = Ctx.World.Arenas[ps(p).ctx]
				local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if a and root and root:IsA("BasePart") then
					local y = root.Position.Y - a.center.Y
					if Combat.astray(0, y, 0, a.radius) then
						teleport(p, a.center + Vector3.new(0, 0, a.radius * 0.5), a.center)
					end
				end
			end
			pitStep(now)
			bossStep()
			duelStep(now)
		end
	end)
end

return Arenas
