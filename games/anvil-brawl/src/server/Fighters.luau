--!strict
-- Server combat core. Everything that swings or can be hit is a Fighter: players, bot
-- allies, bot duelists, enemies, bosses and training dummies. Swings resolve on the
-- server after the wind-up (telegraph) with a reach + cone check and a soft lock-on.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Combat = require(Shared.Sim.Combat)
local Ctx = require(script.Parent.Ctx)

local Fighters = {}

export type Fighter = {
	id: number,
	kind: string, -- player | ally | duelist | mob | boss | dummy
	name: string,
	model: Model,
	root: BasePart,
	hum: Humanoid,
	side: string, -- hero | mob | A | B
	ctx: string, -- hub | pit | boss | duel
	player: Player?,
	stats: any,
	dmgMult: number,
	knockTaken: number,
	lastSwing: number,
	lastBoost: number,
	lastSpecial: number,
	stunUntil: number,
	iframeUntil: number,
	burnUntil: number,
	burnDps: number,
	lastAttacker: Fighter?,
	onDeath: ((f: Fighter, killer: Fighter?) -> ())?,
	data: { [string]: any },
	dead: boolean,
}

local all: { [Model]: Fighter } = {}
local nextId = 0
local rng = Random.new()

function Fighters.byModel(m: Instance?): Fighter?
	if m and m:IsA("Model") then
		return all[m]
	end
	return nil
end

function Fighters.list(ctx: string?): { Fighter }
	local out = {}
	for _, f in all do
		if not f.dead and (ctx == nil or f.ctx == ctx) then
			table.insert(out, f)
		end
	end
	return out
end

function Fighters.hostile(a: Fighter, b: Fighter): boolean
	return a ~= b and not b.dead and a.ctx == b.ctx and a.side ~= b.side
end

local BASIC = {
	damage = 4,
	cooldown = 0.8,
	reach = 5,
	knock = 10,
	thrust = 0,
	magnet = 0,
	arcs = 0,
	whirl = false,
	crit = 0,
	burn = 0,
	tags = {},
}
Fighters.BASIC = BASIC

type NewOpts = {
	kind: string,
	name: string,
	model: Model,
	root: BasePart,
	hum: Humanoid,
	side: string,
	ctx: string,
	player: Player?,
	stats: any?,
	dmgMult: number?,
	knockTaken: number?,
	onDeath: ((f: Fighter, killer: Fighter?) -> ())?,
	data: { [string]: any }?,
}

function Fighters.new(o: NewOpts): Fighter
	nextId += 1
	local f: Fighter = {
		id = nextId,
		kind = o.kind,
		name = o.name,
		model = o.model,
		root = o.root,
		hum = o.hum,
		side = o.side,
		ctx = o.ctx,
		player = o.player,
		stats = o.stats or BASIC,
		dmgMult = o.dmgMult or 1,
		knockTaken = o.knockTaken or 1,
		lastSwing = 0,
		lastBoost = 0,
		lastSpecial = 0,
		stunUntil = 0,
		iframeUntil = 0,
		burnUntil = 0,
		burnDps = 0,
		lastAttacker = nil,
		onDeath = o.onDeath,
		data = o.data or {},
		dead = false,
	}
	all[o.model] = f
	o.hum.Died:Connect(function()
		if f.dead then
			return
		end
		f.dead = true
		local cb = f.onDeath
		if cb then
			cb(f, f.lastAttacker)
		end
	end)
	o.model.Destroying:Connect(function()
		f.dead = true
		all[o.model] = nil
	end)
	return f
end

function Fighters.remove(f: Fighter)
	f.dead = true
	all[f.model] = nil
	if f.player == nil then
		f.model:Destroy()
	end
end

local function flat(v: Vector3): Vector3
	local h = Vector3.new(v.X, 0, v.Z)
	return if h.Magnitude > 1e-3 then h.Unit else Vector3.zAxis
end

-- Soft lock-on: aim at the nearest hostile ahead within reach + 3.
-- Swings bend onto whoever is in reach: someone in front first, but a foe at your back is still a hit.
local function aimDir(f: Fighter): (Vector3, boolean)
	local look = flat(f.root.CFrame.LookVector)
	local best, bestD = nil, math.huge
	for _, o in all do
		if Fighters.hostile(f, o) then
			local off = o.root.Position - f.root.Position
			local d = off.Magnitude - o.root.Size.X / 2
			local front = flat(off):Dot(look) > -0.2
			local score = d + (if front then 0 else 5)
			if d < f.stats.reach + 2 and (front or f.player) and score < bestD then
				best, bestD = o, score
			end
		end
	end
	if best then
		return flat(best.root.Position - f.root.Position), true
	end
	return look, false
end

local function zap(a: Vector3, b: Vector3, color: Color3)
	local fx = Ctx.World.fx
	local d = (b - a).Magnitude
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = Vector3.new(0.25, 0.25, d)
	p.CFrame = CFrame.lookAt((a + b) / 2, b)
	p.Parent = fx
	Debris:AddItem(p, 0.18)
end
Fighters.zap = zap

local function smith(f: Fighter): boolean
	return f.kind == "player" or f.kind == "duelist"
end

-- Everything one blow sets in motion: how many foes it has reached so far, by hand or by cannonball.
type Blow = { n: number }
type Cannon = { ball: Fighter, by: Fighter, from: Vector3, way: Vector3, start: number, blow: Blow }
local activeCannons: { Cannon } = {}

-- The finished foe leaves along the blow, bent onto whoever stands behind it, and bursts on the first one it
-- meets. If that one falls too, it flies on in turn.
local function cannon(ball: Fighter, by: Fighter, dir: Vector3, blow: Blow)
	local cfg = Config.Cannon
	local from = ball.root.Position
	local ahead = {}
	for _, o in all do
		if o ~= ball and Fighters.hostile(by, o) then
			table.insert(ahead, { x = o.root.Position.X - from.X, z = o.root.Position.Z - from.Z })
		end
	end
	local x, z = Combat.bowl(dir.X, dir.Z, ahead, Config)
	local way = Vector3.new(x, 0, z)
	ball.model:SetAttribute("Cannon", way * cfg.Speed)
	table.insert(activeCannons, {
		ball = ball,
		by = by,
		from = from,
		way = way,
		start = os.clock(),
		blow = blow,
	})
end

function Fighters.damage(
	target: Fighter,
	amount: number,
	attacker: Fighter?,
	dir: Vector3?,
	knock: number?,
	crit: boolean?,
	blow: Blow?
)
	if target.dead or amount <= 0 then
		return
	end
	if attacker and smith(target) and smith(attacker) then
		amount *= Config.Duel.DamageMult -- a duel is a dance, not two blows
	end
	local now = os.clock()
	if now < target.iframeUntil then
		Ctx.Net.pushAll("dmg", { p = target.root.Position + Vector3.new(0, 3, 0), n = 0, t = "DODGE" })
		return
	end
	target.lastAttacker = attacker
	if attacker and attacker.kind == "ally" and target.side == "mob" then
		amount = Ctx.Arenas.allyBlow(target, amount)
		if amount <= 0 then
			return
		end
	end
	if target.player then -- only the health it really took: the plaque must not count overkill
		Ctx.Arenas.hurt(target.player, attacker, math.min(amount, target.hum.Health))
	end
	if blow and attacker and dir and target.kind == "mob" and amount >= target.hum.Health then
		cannon(target, attacker, dir, blow)
	end
	target.hum:TakeDamage(amount)
	local pos = target.root.Position + Vector3.new(rng:NextNumber(-1, 1), 3.2, rng:NextNumber(-1, 1))
	Ctx.Net.pushAll("dmg", {
		p = pos,
		n = math.floor(amount + 0.5),
		c = crit == true,
		h = target.side == "hero",
	})
	if dir and knock and knock > 0 then
		local k = knock * target.knockTaken
		local vel = dir * math.min(k * 0.9, 140) + Vector3.new(0, math.min(12 + k * 0.25, 60), 0)
		if target.player then
			Ctx.Net.push(target.player, "knock", { v = vel })
		else
			target.stunUntil = now + 0.35
			target.root.AssemblyLinearVelocity = vel
		end
	end
	if target.player then
		Ctx.Net.push(target.player, "hurt", { n = amount })
	end
end

local function strike(f: Fighter, dir: Vector3, mult: number, whirl: boolean)
	if f.dead then
		return
	end
	local st = f.stats
	local origin = f.root.Position
	local cosHalf = math.cos(math.rad(Config.Swing.ConeDegrees / 2))
	local hits: { Fighter } = {}
	local reach = st.reach * (if whirl then 1.1 else 1)
	for _, o in all do
		if Fighters.hostile(f, o) then
			local off = o.root.Position - origin
			local d = Vector3.new(off.X, 0, off.Z).Magnitude - o.root.Size.X / 2
			if d <= reach and math.abs(off.Y) < 8 and (whirl or flat(off):Dot(dir) >= cosHalf or d < 2) then
				table.insert(hits, o)
			end
		end
	end
	local anyCrit = false
	local blow: Blow? = if f.player then { n = #hits } else nil
	for _, o in hits do
		local amount, crit = Combat.hit(st.damage * f.dmgMult * mult, st.crit or 0, rng:NextNumber(), Config)
		anyCrit = anyCrit or crit
		local now = os.clock()
		local clang = f.player ~= nil and Combat.breaks(now, o.data.landsAt, o.data.windUp, o.data.brokenAt, Config)
		if clang then
			o.data.swingId = (o.data.swingId or 0) + 1
			o.data.landsAt = nil
			o.data.brokenAt = now
			amount *= Config.Clang.Mult
			Ctx.Net.pushAll("clang", { p = o.root.Position + Vector3.new(0, 1.5, 0), m = o.model, by = f.model })
		end
		local knock = st.knock * mult + (if clang then Config.Clang.Knock else 0)
		if not clang and o.kind == "duelist" and now < (o.data.landsAt or 0) then
			knock *= Config.Clang.Brace -- a rival mid-lift stands its ground: break the blow or get out of its way
		end
		Fighters.damage(o, amount, f, flat(o.root.Position - origin), knock, crit, blow)
		if clang then
			o.stunUntil = math.max(o.stunUntil, now + Config.Clang.Stun)
		end
		if (st.burn or 0) > 0 then
			o.burnUntil = os.clock() + 3
			o.burnDps = st.burn
			o.data.burnBy = f
		end
	end
	-- Storm Coil: arcs jump from the first hit to nearby foes.
	if #hits > 0 and (st.arcs or 0) > 0 then
		local from = hits[1]
		local done: { [Fighter]: boolean } = {}
		for _, h in hits do
			done[h] = true
		end
		for _ = 1, st.arcs do
			local best, bestD = nil, 14
			for _, o in all do
				if Fighters.hostile(f, o) and not done[o] then
					local d = (o.root.Position - from.root.Position).Magnitude
					if d < bestD then
						best, bestD = o, d
					end
				end
			end
			if not best then
				break
			end
			done[best] = true
			zap(from.root.Position, best.root.Position, Color3.fromRGB(120, 220, 255))
			Fighters.damage(best, st.damage * f.dmgMult * 0.5, f, nil, nil, false)
			from = best
		end
	end
	if f.player and #hits > 0 then
		Ctx.Net.push(f.player, "hit", { n = #hits, c = anyCrit })
	end
end

function Fighters.swing(f: Fighter): boolean
	local now = os.clock()
	if f.dead or now < f.stunUntil then
		return false
	end
	-- 50 ms of slack for latency on top of the weapon cooldown.
	if now - f.lastSwing < f.stats.cooldown - 0.05 then
		return false
	end
	f.lastSwing = now
	local wind = f.data.windUp or Config.Swing.WindUp
	local id = (f.data.swingId or 0) + 1
	f.data.swingId = id
	f.data.landsAt = now + wind
	local dir, found = aimDir(f)
	Ctx.Net.pushAll("swing", {
		m = f.model,
		cd = f.stats.cooldown,
		w = wind,
		d = if found and f.player then dir else nil,
	})
	task.delay(wind, function()
		if f.data.swingId == id then -- a broken blow never lands
			strike(f, dir, 1, false)
		end
	end)
	return true
end

-- Rocket launch: fly along the look direction, clip everyone on the way, and land with a slam.
-- `charge` (0-1) is how long the button was held; the server keeps cooldown, path and damage.
local function flight(f: Fighter, charge: number)
	local start = os.clock()
	local struck: { [Fighter]: boolean } = {}
	local count = 0
	local st = f.stats
	local blow: Blow = { n = 0 }
	local function clip(radius: number, mult: number)
		for _, o in all do
			if Fighters.hostile(f, o) and not struck[o] and not o.dead then
				local off = o.root.Position - f.root.Position
				if Vector3.new(off.X, 0, off.Z).Magnitude - o.root.Size.X / 2 <= radius and math.abs(off.Y) < 12 then
					struck[o] = true
					count += 1
					blow.n += 1
					local amount, crit =
						Combat.hit(st.damage * f.dmgMult * mult, st.crit or 0, rng:NextNumber(), Config)
					Fighters.damage(o, amount, f, flat(off), 26 + 26 * charge, crit, if f.player then blow else nil)
				end
			end
		end
	end
	while not f.dead and os.clock() - start < 1.25 do
		task.wait(0.05)
		local t = os.clock() - start
		if t > 0.1 then
			clip(5, 1)
		end
		if t > 0.34 and f.hum.FloorMaterial ~= Enum.Material.Air then
			break
		end
	end
	if f.dead then
		return
	end
	local radius = Config.Swing.SlamRadius + 4 * charge
	clip(radius, 1 + charge)
	local ground = f.root.Position - Vector3.new(0, f.hum.HipHeight + f.root.Size.Y / 2 - 0.2, 0)
	Ctx.Net.pushAll("shock", { p = ground, r = radius, k = "rocket", m = f.model, n = blow.n })
	if f.player and count > 0 then
		Ctx.Net.push(f.player, "hit", { n = count, c = count >= 3 })
	end
end

function Fighters.boost(f: Fighter, held: number?): boolean
	local charge = if held and held == held then math.clamp(held, 0, 1) else 0.3
	local now = os.clock()
	if f.dead or (f.stats.thrust or 0) <= 0 or now - f.lastBoost < Config.Swing.BoostCooldown - 0.05 then
		return false
	end
	f.lastBoost = now
	f.iframeUntil = now + 0.55 + 0.25 * charge
	local speed = math.min(42 + f.stats.thrust * 0.4, 86) * (0.72 + 0.5 * charge)
	if f.player then
		Ctx.Net.push(f.player, "boost", { s = speed, c = charge })
	else
		local dir = flat(f.root.CFrame.LookVector)
		f.root.AssemblyLinearVelocity = dir * speed + Vector3.new(0, 26, 0)
	end
	Ctx.Net.pushAll("boostfx", { m = f.model, c = charge })
	task.spawn(flight, f, charge)
	return true
end

-- Special: Heavy Slam for everyone; magnets pull foes in first; gyros whirl harder.
function Fighters.special(f: Fighter): boolean
	local now = os.clock()
	if f.dead or now - f.lastSpecial < Config.Swing.SpecialCooldown - 0.05 then
		return false
	end
	f.lastSpecial = now
	local st = f.stats
	if (st.magnet or 0) > 0 then
		for _, o in all do
			if Fighters.hostile(f, o) and o.kind ~= "boss" and o.player == nil then
				local off = f.root.Position - o.root.Position
				if off.Magnitude < st.magnet and off.Magnitude > 3 then
					o.stunUntil = now + 0.6
					o.root.AssemblyLinearVelocity = flat(off) * math.min(off.Magnitude * 3.2, 70)
						+ Vector3.new(0, 10, 0)
					zap(f.root.Position, o.root.Position, Color3.fromRGB(255, 70, 70))
				end
			end
		end
		if f.player then
			Ctx.Systems.magnetLoot(f.player, st.magnet)
		end
	end
	local mult = if st.whirl then 2 else 1.5
	Ctx.Net.pushAll("special", { m = f.model, w = st.whirl, g = (st.magnet or 0) > 0 })
	task.delay(if (st.magnet or 0) > 0 then 0.45 else 0.15, strike, f, flat(f.root.CFrame.LookVector), mult, true)
	return true
end

-- Player characters become hero fighters.
local function onCharacter(player: Player, char: Model)
	local hum = char:WaitForChild("Humanoid", 10)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not (hum and hum:IsA("Humanoid") and root and root:IsA("BasePart")) then
		return
	end
	Fighters.new({
		kind = "player",
		name = player.DisplayName,
		model = char,
		root = root,
		hum = hum,
		side = "hero",
		ctx = Ctx.Arenas.ctxOf(player),
		player = player,
		onDeath = function(f)
			Ctx.Arenas.onPlayerDied(player, f)
		end,
	})
	task.defer(function()
		Ctx.Weapons.equipPlayer(player)
		Ctx.Arenas.placeOnSpawn(player, char)
	end)
end

function Fighters.playerFighter(player: Player): Fighter?
	return Fighters.byModel(player.Character)
end

function Fighters.start()
	local function hook(player: Player)
		player.CharacterAdded:Connect(function(char)
			onCharacter(player, char)
		end)
		if player.Character then
			task.spawn(onCharacter, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	-- Cannonball collision checks + burn ticks.
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		if #activeCannons > 0 then
			local cfg = Config.Cannon
			for i = #activeCannons, 1, -1 do
				local c = activeCannons[i]
				local elapsed = now - c.start
				if elapsed >= cfg.Secs or c.by.dead then
					table.remove(activeCannons, i)
					continue
				end
				local at = c.from + c.way * (cfg.Speed * elapsed)
				local hit = false
				for _, o in all do
					if o ~= c.ball and Fighters.hostile(c.by, o) then
						local p = o.root.Position
						local dy = p.Y - at.Y
						if dy > -7 and dy < 7 then
							local dx, dz = p.X - at.X, p.Z - at.Z
							local r = cfg.Radius + o.root.Size.X * 0.5
							if dx * dx + dz * dz <= r * r then
								c.blow.n += 1
								c.ball.model:SetAttribute("Burst", at)
								if c.by.player then
									Ctx.Net.push(c.by.player, "bowl", { n = c.blow.n, p = p })
								end
								table.remove(activeCannons, i)
								Fighters.damage(
									o,
									c.by.stats.damage * c.by.dmgMult * cfg.Share,
									c.by,
									c.way,
									cfg.Knock,
									false,
									c.blow
								)
								hit = true
								break
							end
						end
					end
				end
				if hit then
					continue
				end
			end
		end
		acc += dt
		if acc < 0.5 then
			return
		end
		acc = 0
		for _, f in all do
			if not f.dead and f.burnUntil > now then
				Fighters.damage(f, f.burnDps * 0.5, f.data.burnBy, nil, nil, false)
			end
		end
	end)
end

return Fighters
