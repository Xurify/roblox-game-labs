--!strict
-- Balls: spawning, pickup, throws, flights, ping-tolerant catches, hits and special effects.
-- In flight the server part hides; clients draw a ghost from the "throw" plan and the server
-- tests contacts along the same plan every frame.
local CollectionService = game:GetService("CollectionService")

local Ctx = require(script.Parent.Ctx)
local Net = require(script.Parent.Net)
local WorldClock = require(script.Parent.WorldClock)
local Arena = require(script.Parent.Arena)
local Fighters = require(script.Parent.Fighters)

type Fighter = Ctx.Fighter
type Ball = Ctx.Ball
type Flight = Ctx.Flight

local Config = Ctx.Config
local Catch = Ctx.Sim.Catch
local Trajectory = Ctx.Sim.Trajectory
local Economy = Ctx.Sim.Economy
local F = Config.Fighter
local CC = Config.Catch
local SP = Config.Spawning

local Balls = {
	spawning = false,
	pity = 0,
}

local folder = Ctx.folder("Balls")
local nextId = 0
local specialTimer = 0
local spawnCooldown = 0

local STYLES = { straight = true, curveL = true, curveR = true, lob = true }

local function spec(kind: string): any
	return Config.Balls[kind] or Config.Balls.standard
end

local function giant(): number
	return if WorldClock.remix().id == "giant" then 1.6 else 1
end

local function ballColor(ball: Ball): Color3
	if ball.mutation then
		local m = Economy.mutation(Config, ball.mutation)
		if m then
			return Ctx.color(m.color)
		end
	end
	return Ctx.color(spec(ball.kind).color)
end

local MATERIALS: { [string]: Enum.Material } = {
	standard = Enum.Material.SmoothPlastic,
	bomb = Enum.Material.Metal,
	cage = Enum.Material.ForceField,
	gravity = Enum.Material.Glass,
	sniper = Enum.Material.Neon,
	boomerang = Enum.Material.Neon,
	cannonball = Enum.Material.ForceField,
}

local function styleBall(ball: Ball)
	local p = ball.part
	p.Color = ballColor(ball)
	p.Material = if ball.mutation then Enum.Material.Neon else (MATERIALS[ball.kind] or Enum.Material.SmoothPlastic)
	local holder = ball.holder
	if holder and ball.kind == "standard" and not ball.mutation and holder.look.skin then
		local skin = holder.look.skin
		p.Color = skin.color
		p.Material = skin.material or Enum.Material.SmoothPlastic
	end
	p:SetAttribute("Skin", if p.Color ~= ballColor(ball) then p.Color else nil)
	p:SetAttribute("Color", p.Color)
	p:SetAttribute("Material", p.Material.Name)
end

function Balls.spawn(kind: string, mutation: string?, pos: Vector3): Ball
	nextId += 1
	local p = Instance.new("Part")
	p.Name = "Ball"
	p.Shape = Enum.PartType.Ball
	local size = 2.2 * giant()
	p.Size = Vector3.new(size, size, size)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CFrame = CFrame.new(pos)
	local ball: Ball = {
		id = "k" .. nextId,
		kind = kind,
		mutation = mutation,
		part = p,
		state = "loose",
		holder = nil,
		flight = nil,
		fuseAt = nil,
		bornAt = Ctx.now(),
		lastThrower = nil,
		weld = nil,
		claimed = false,
		rally = 1,
	}
	p:SetAttribute("BallId", ball.id)
	p:SetAttribute("Kind", kind)
	p:SetAttribute("Mutation", mutation or "")
	p:SetAttribute("State", "loose")
	styleBall(ball)
	if kind == "cannonball" then
		p.Transparency = 1
	end
	CollectionService:AddTag(p, "Ball")
	p.Parent = folder
	Ctx.balls[ball.id] = ball
	if mutation then
		local m = Economy.mutation(Config, mutation)
		Net.announce(`A {m and m.name or mutation} ball spawned in the arena! Grab it to keep it.`, m and m.color)
	end
	return ball
end

function Balls.remove(ball: Ball)
	Ctx.balls[ball.id] = nil
	local h = ball.holder
	if h and h.holding == ball then
		h.holding = nil
		Fighters.syncAttributes(h)
	end
	ball.part:Destroy()
end

function Balls.clear()
	for _, b in Ctx.balls do
		local rider = b.flight and b.flight.rider
		if rider then
			Fighters.uncurl(rider, nil)
		end
		Balls.remove(b)
	end
	specialTimer = 0
end

local function unweld(ball: Ball)
	if ball.weld then
		ball.weld:Destroy()
		ball.weld = nil
	end
end

local function setLoose(ball: Ball, pos: Vector3)
	unweld(ball)
	local h = ball.holder
	if h and h.holding == ball then
		h.holding = nil
		h.humanoid.JumpPower = 45
		Fighters.syncAttributes(h)
	end
	ball.holder = nil
	ball.flight = nil
	ball.state = "loose"
	ball.bornAt = Ctx.now()
	local p = ball.part
	p.Anchored = true
	p.Transparency = 0
	p.CFrame = CFrame.new(pos)
	p:SetAttribute("State", "loose")
	styleBall(ball)
end

local function landAt(pos: Vector3, side: number?): Vector3
	local arena = Ctx.arena
	if not arena then
		return pos
	end
	return Arena.landing(arena, pos, side)
end

function Balls.pickup(f: Fighter, ball: Ball)
	unweld(ball)
	ball.state = "held"
	ball.holder = f
	ball.flight = nil
	f.holding = ball
	f.holdSince = Ctx.now()
	local p = ball.part
	p.Transparency = 0
	p.Anchored = false
	p.Massless = true
	p.CFrame = f.hand.CFrame * CFrame.new(0, -1.1, 0)
	local w = Instance.new("WeldConstraint")
	w.Part0 = f.hand
	w.Part1 = p
	w.Parent = p
	ball.weld = w
	p:SetAttribute("Holder", f.id)
	p:SetAttribute("State", "held")
	styleBall(ball)
	local s = spec(ball.kind)
	if s.fuse and not ball.fuseAt then
		ball.fuseAt = Ctx.now() + s.fuse
		p:SetAttribute("FuseAt", ball.fuseAt)
	end
	if s.holderLift then
		f.humanoid.JumpPower = 45 * (1 + s.holderLift)
	end
	if ball.mutation and not ball.claimed and f.player then
		ball.claimed = true
		if Ctx.hooks.claimMutation then
			Ctx.hooks.claimMutation(f.player, ball.kind, ball.mutation)
		end
	end
	Net.fxAll("pickup", { id = f.id, ball = ball.id, kind = ball.kind })
	Fighters.syncAttributes(f)
	task.defer(function()
		if f.isBot and p.Parent and not p.Anchored then
			pcall(function()
				p:SetNetworkOwner(nil)
			end)
		end
	end)
end

-- Spawns a ball straight into a fighter's hands (round start: act within seconds).
function Balls.give(f: Fighter, kind: string)
	if f.holding or f.carrying or f.curled then
		return
	end
	local b = Balls.spawn(kind, nil, f.root.Position)
	Balls.pickup(f, b)
end

function Balls.drop(f: Fighter)
	local ball = f.holding
	if ball then
		setLoose(
			ball,
			landAt(
				f.root.Position + Vector3.new(0, 0, 0),
				Arena.sideOf(Ctx.arena or Arena.get("yard"), f.root.Position)
			)
		)
	end
end
Ctx.hooks.dropHeld = Balls.drop

local function v(t: any): Vector3
	return Vector3.new(t.x, t.y, t.z)
end

local function flightPos(fl: Flight, now: number): Vector3
	local t = now - fl.startAt
	local d = fl.plan.duration
	if t <= d then
		return v(Trajectory.sample(fl.plan, math.max(t, 0) / d))
	end
	return v(fl.plan.p2) + fl.endVel * (t - d)
end

local function aimable(thrower: Fighter, f: Fighter): boolean
	return f.inMatch and not f.ko and not f.carriedBy and f.model.Parent ~= nil and Ctx.enemies(thrower, f)
end

-- Soft lock-on: the enemy nearest the aim direction inside a cone, else the nearest overall.
function Balls.autoTarget(f: Fighter, dir: Vector3?): Fighter?
	local best, bestScore = nil :: Fighter?, math.huge
	local origin = f.root.Position
	local aim = if dir and dir.Magnitude > 0.01 then Vector3.new(dir.X, 0, dir.Z).Unit else f.root.CFrame.LookVector
	for _, o in Ctx.fighters do
		if aimable(f, o) and not o.curled then
			local to = o.root.Position - origin
			local d = to.Magnitude
			if d <= F.LockRange and d > 0.1 then
				local flat = Vector3.new(to.X, 0, to.Z)
				local cos = if flat.Magnitude > 0 then flat.Unit:Dot(aim) else 1
				local score = d * (2 - cos) + (if cos < 0.6 then 400 else 0)
				if score < bestScore then
					best, bestScore = o, score
				end
			end
		end
	end
	return best
end

local function launch(ball: Ball, thrower: Fighter, from: Vector3, opts: { [string]: any })
	local now = Ctx.now()
	local target: Fighter? = opts.target
	local style = if STYLES[opts.style or ""] then opts.style else "straight"
	local s = spec(ball.kind)
	if s.straightOnly then
		style = "straight"
	end
	local kind = opts.kind or "throw"
	local speed = opts.speed or s.speed
	local targetPos: Vector3
	local targetVel = Vector3.zero
	if target then
		targetPos = target.root.Position
		targetVel = target.root.AssemblyLinearVelocity
	else
		local dir = opts.dir or thrower.root.CFrame.LookVector
		local flat = Vector3.new(dir.X, 0, dir.Z)
		flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
		local floorY = if Ctx.arena then Ctx.arena.floorY else from.Y - 3
		targetPos = Vector3.new(from.X, floorY + 3, from.Z) + flat * 70
	end
	local lead = if opts.lead ~= nil then opts.lead else 1
	local plan = Trajectory.plan(Config.Throw, Ctx.v3(from), Ctx.v3(targetPos), Ctx.v3(targetVel), speed, style, lead)
	ball.rally = if kind == "throw" then Ctx.Sim.Feud.rally(ball.rally, ball.caughtAt, now) else 1
	ball.caughtAt = nil
	thrower.stats.rally = math.max(thrower.stats.rally, ball.rally)
	local fl: Flight = {
		plan = plan,
		startAt = now + (opts.windup or F.WindupSeconds),
		speed = speed,
		thrower = thrower,
		target = target,
		style = style,
		kind = kind,
		soft = opts.soft == true,
		endVel = (v(plan.p2) - v(plan.p1)) * (2 / plan.duration),
		pending = nil,
		rider = opts.rider,
		ignore = {},
		charge = opts.charge or 0,
		heated = opts.heated == true,
		lesson = opts.lesson == true,
	}
	ball.flight = fl
	ball.state = "flight"
	ball.lastThrower = thrower
	unweld(ball)
	local h = ball.holder
	if h and h.holding == ball then
		h.holding = nil
		h.humanoid.JumpPower = 45
		Fighters.syncAttributes(h)
	end
	ball.holder = nil
	local p = ball.part
	p.Anchored = true
	p.Transparency = 1
	p.CFrame = CFrame.new(from)
	p:SetAttribute("State", "flight")
	Net.fxAll("throw", {
		id = ball.id,
		p0 = plan.p0,
		p1 = plan.p1,
		p2 = plan.p2,
		startAt = fl.startAt,
		duration = plan.duration,
		endVel = fl.endVel,
		color = p.Color,
		skin = p:GetAttribute("Skin"),
		material = p.Material.Name,
		size = p.Size.X,
		kind = ball.kind,
		flight = kind,
		mutation = ball.mutation,
		thrower = thrower.id,
		target = target and target.id,
		rider = fl.rider and fl.rider.id,
		soft = fl.soft,
		charge = fl.charge,
		heated = fl.heated,
		lesson = fl.lesson,
		rally = ball.rally,
	})
	if target and Ctx.hooks.incoming and (kind == "throw" or kind == "cannon") then
		Ctx.hooks.incoming(target, ball, fl.startAt + plan.duration - now, false, thrower)
	end
end

local function throwSpeed(f: Fighter, kind: string, charge: number): number
	local s = spec(kind).speed * (1 + Config.Throw.ChargeSpeedMul * math.clamp(charge, 0, 1))
	if f.perk == "sprinter" then
		s *= 0.92
	elseif f.perk == "slinger" then
		s *= 1.1
	end
	if f.charged then
		s *= CC.ChargedSpeedMul
	end
	return s
end

local function handPos(f: Fighter): Vector3
	return f.root.Position + Vector3.new(0, 1.6, 0) + f.root.CFrame.LookVector * 1.6
end

-- Throw (or pass) whatever the fighter holds. Returns true when a throw was launched.
function Balls.throw(f: Fighter, opts: { [string]: any }): boolean
	local now = Ctx.now()
	if f.ko or f.curled or not f.inMatch then
		return false
	end
	if now - f.lastThrow < F.ThrowCooldown then
		return false
	end
	local rider = f.carrying
	local ball = f.holding
	if not ball and not rider then
		return false
	end
	local target: Fighter? = opts.target
	if opts.pass then
		if not (target and target.team == f.team and target ~= f and not target.ko and target.inMatch) then
			return false
		end
	elseif target and not aimable(f, target) then
		target = nil
	end
	if not target and not opts.pass and opts.autoLock ~= false then
		target = Balls.autoTarget(f, opts.dir)
	end
	if target and (target.root.Position - f.root.Position).Magnitude > F.LockRange then
		target = nil
	end
	f.lastThrow = now
	local from = handPos(f)
	if rider then
		f.carrying = nil
		Fighters.syncAttributes(f)
		local carrier = Balls.spawn("cannonball", nil, from)
		carrier.part.Transparency = 1
		launch(carrier, f, from, {
			target = target,
			style = "straight",
			kind = "cannon",
			speed = spec("cannonball").speed,
			rider = rider,
			dir = opts.dir,
			lead = opts.lead,
		})
		Net.fxAll("cannon", { id = f.id, rider = rider.id })
		return true
	end
	local b = ball :: Ball
	local chargeNum = tonumber(opts.charge) or 0
	if opts.pass then
		launch(b, f, from, {
			target = target,
			style = "lob",
			kind = "pass",
			speed = Config.Throw.PassSpeed,
			lead = 0.8,
			windup = 0.05,
		})
	else
		launch(b, f, from, {
			target = target,
			style = opts.style,
			kind = "throw",
			speed = throwSpeed(f, b.kind, chargeNum) * (opts.speedMul or 1) * (if b.caughtAt
				then 1 + math.min(b.rally, 6) * Config.Throw.RallySpeed
				else 1),
			windup = opts.windup,
			soft = opts.soft,
			dir = opts.dir,
			lead = opts.lead,
			charge = chargeNum,
			heated = f.heated,
			lesson = opts.lesson,
		})
	end
	f.charged = false
	if f.heated then
		f.heated = false
		f.model:SetAttribute("Heated", false)
	end
	return true
end

function Balls.fake(f: Fighter, target: Fighter?): boolean
	local now = Ctx.now()
	if not f.holding or f.ko or now - f.lastFake < F.FakeCooldown or not f.inMatch then
		return false
	end
	f.lastFake = now
	local t = target
	if not (t and aimable(f, t)) then
		t = Balls.autoTarget(f, nil)
	end
	Net.fxAll("fake", { id = f.id, target = t and t.id })
	if t and Ctx.hooks.incoming then
		local d = (t.root.Position - f.root.Position).Magnitude
		Ctx.hooks.incoming(t, nil, d / spec(f.holding.kind).speed, true, f)
	end
	return true
end

-- Area effects -------------------------------------------------------------

local function enemiesNear(of: Fighter, pos: Vector3, radius: number): { Fighter }
	local out = {}
	for _, o in Ctx.fighters do
		if aimable(of, o) and not o.curled and (o.root.Position - pos).Magnitude <= radius then
			table.insert(out, o)
		end
	end
	return out
end

local function explode(ball: Ball, pos: Vector3, by: Fighter?)
	local s = spec("bomb")
	local radius = (s.blastRadius or 11) * giant()
	Net.fxAll("explode", { pos = pos, radius = radius, color = ballColor(ball) })
	for _, o in Ctx.fighters do
		if o.inMatch and not o.ko and not o.carriedBy and (o.root.Position - pos).Magnitude <= radius then
			local hurt = if by then Ctx.enemies(by, o) else true
			if not by and ball.holder == o then
				hurt = true
			end
			if hurt then
				Fighters.damage(o, 2, by, "bomb", o.root.Position - pos)
			end
		end
	end
	Balls.remove(ball)
end

local function well(ball: Ball, pos: Vector3, by: Fighter)
	local s = spec("gravity")
	local radius = (s.wellRadius or 14) * giant()
	Net.fxAll("well", { pos = pos, radius = radius })
	for _, o in enemiesNear(by, pos, radius) do
		local dir = pos - o.root.Position
		if dir.Magnitude > 0.5 then
			if o.isBot then
				o.root.AssemblyLinearVelocity = dir.Unit * 45 + Vector3.new(0, 18, 0)
			elseif o.player then
				Net.fx(o.player, "knock", { dir = dir.Unit, power = 45 })
			end
		end
		o.cagedUntil = math.max(o.cagedUntil, Ctx.now() + 0.6)
	end
	local _ = ball
end

local function releaseRider(fl: Flight, pos: Vector3)
	local rider = fl.rider
	if rider then
		fl.rider = nil
		Fighters.uncurl(rider, landAt(pos, nil))
		rider.shieldUntil = math.max(rider.shieldUntil, Ctx.now() + 0.8)
	end
end

local function returnTo(ball: Ball, pos: Vector3, owner: Fighter)
	if owner.ko or not owner.inMatch or not owner.model.Parent then
		setLoose(ball, landAt(pos, nil))
		return
	end
	launch(ball, owner, pos, {
		target = owner,
		style = "curveL",
		kind = "return",
		speed = spec(ball.kind).speed,
		lead = 0.5,
		windup = 0,
	})
end

-- Contact outcomes ------------------------------------------------------------

local function endFlight(ball: Ball, pos: Vector3, result: string)
	Net.fxAll("flightEnd", { id = ball.id, pos = pos, result = result })
end

local function caught(ball: Ball, victim: Fighter, outcome: string, pos: Vector3)
	local fl = ball.flight :: Flight
	local perfect = outcome == "perfect"
	if victim.press then
		victim.press.consumed = true
	end
	victim.stats.catches += 1
	ball.caughtAt = if fl.lesson or fl.kind ~= "throw" then nil else Ctx.now()
	if perfect then
		victim.stats.perfects += 1
	end
	Net.fxAll("catch", { id = victim.id, ball = ball.id, perfect = perfect, pos = pos, by = fl.thrower.id })
	endFlight(ball, pos, "catch")
	if ball.kind == "cannonball" then
		releaseRider(fl, victim.root.Position + victim.root.CFrame.LookVector * 6)
		Balls.remove(ball)
		return
	end
	if victim.holding or victim.carrying then
		-- parry: bat it straight back, faster
		local back = fl.thrower
		ball.flight = nil
		if aimable(victim, back) then
			launch(ball, victim, pos, {
				target = back,
				style = "straight",
				kind = "throw",
				speed = fl.speed * CC.ParrySpeedMul,
				lead = 0.9,
				windup = 0.05,
			})
			Net.fxAll("parry", { id = victim.id, pos = pos })
		else
			setLoose(ball, landAt(pos, nil))
		end
		return
	end
	Balls.pickup(victim, ball)
	victim.charged = true
	if perfect then
		victim.heated = true
		victim.model:SetAttribute("Heated", true)
	end
end

local function hit(ball: Ball, victim: Fighter, pos: Vector3)
	local fl = ball.flight :: Flight
	local thrower = fl.thrower
	local s = spec(ball.kind)
	local dir = (victim.root.Position - fl.thrower.root.Position)
	dir = Vector3.new(dir.X, 0, dir.Z)
	if dir.Magnitude < 0.1 then
		dir = Vector3.new(0, 0, 1)
	end
	endFlight(ball, pos, "hit")
	if fl.lesson then
		-- the practice lob never hurts: it bounces off and stays in reach
		Net.fxAll("bonk", { id = victim.id, pos = pos })
		setLoose(ball, landAt(victim.root.Position + victim.root.CFrame.LookVector * 4, nil))
		return
	end
	if fl.soft then
		-- warmup hand-off: a harmless lob the rookie just receives
		if not victim.holding and not victim.carrying and not victim.curled then
			victim.stats.catches += 1
			Net.fxAll("catch", { id = victim.id, ball = ball.id, perfect = false, pos = pos, by = thrower.id })
			ball.flight = nil
			Balls.pickup(victim, ball)
		else
			setLoose(ball, landAt(pos, nil))
		end
		return
	end
	if ball.kind == "bomb" then
		explode(ball, pos, thrower)
		return
	end
	local damage = s.damage
	if ball.rally >= Config.Throw.RallyHeavy then
		damage += 1
	end
	if fl.heated then
		damage = if thrower.isBot then damage + 1 else F.MaxHp
	end
	Fighters.damage(victim, damage, thrower, if fl.heated then "heated" else ball.kind, dir, ball.rally)
	if ball.kind == "cage" and not victim.ko then
		victim.cagedUntil = Ctx.now() + (s.cageSeconds or 2.5)
		Net.fxAll("cage", { id = victim.id, seconds = s.cageSeconds or 2.5 })
	elseif ball.kind == "gravity" then
		well(ball, pos, thrower)
	elseif ball.kind == "cannonball" then
		for _, o in enemiesNear(thrower, pos, (s.splashRadius or 9) * giant()) do
			if o ~= victim then
				Fighters.damage(o, 1, thrower, "cannonball", o.root.Position - pos)
			end
		end
		Net.fxAll("explode", { pos = pos, radius = s.splashRadius or 9, color = ballColor(ball) })
		releaseRider(fl, pos)
		Balls.remove(ball)
		return
	end
	if s.returns and fl.kind == "throw" then
		returnTo(ball, pos, thrower)
		return
	end
	local side = if Ctx.arena then Arena.sideOf(Ctx.arena, victim.root.Position) else nil
	local scatter = Vector3.new(Ctx.rand() * 8 - 4, 0, Ctx.rand() * 8 - 4)
	setLoose(ball, landAt(victim.root.Position + scatter, side))
end

local function landed(ball: Ball, pos: Vector3)
	local fl = ball.flight :: Flight
	endFlight(ball, pos, "land")
	if ball.kind == "bomb" and fl.kind ~= "pass" then
		explode(ball, landAt(pos, nil), fl.thrower)
		return
	end
	if ball.kind == "cannonball" then
		local s = spec("cannonball")
		local at = landAt(pos, nil)
		for _, o in enemiesNear(fl.thrower, at, (s.splashRadius or 9) * giant()) do
			Fighters.damage(o, 1, fl.thrower, "cannonball", o.root.Position - at)
		end
		Net.fxAll("explode", { pos = at, radius = s.splashRadius or 9, color = ballColor(ball) })
		releaseRider(fl, at)
		Balls.remove(ball)
		return
	end
	if ball.kind == "gravity" and fl.kind == "throw" then
		well(ball, landAt(pos, nil), fl.thrower)
	end
	if spec(ball.kind).returns and fl.kind == "throw" then
		returnTo(ball, pos, fl.thrower)
		return
	end
	setLoose(ball, landAt(pos, nil))
end

-- New players get wider catch windows for their first rounds, and wider still on the practice lob.
local function windowsFor(f: Fighter, lesson: boolean?): any
	if f.isBot or not (f.rookie or lesson) then
		return CC
	end
	return if lesson then Config.Catch.Lesson else Config.Catch.Rookie
end

local function resolvePending(ball: Ball, now: number)
	local fl = ball.flight :: Flight
	local pend = fl.pending
	if not pend then
		return
	end
	local victim = pend.victim
	if victim.ko or not victim.inMatch then
		fl.pending = nil
		fl.ignore[victim.id] = true
		return
	end
	local press = victim.press
	if press and not press.consumed then
		local rtt = Net.rtt(victim.player)
		local extra = if victim.perk == "anchor" then 0.06 else 0
		local outcome = Catch.resolve(windowsFor(victim, fl.lesson), pend.impactAt, press.at, rtt, extra)
		if Catch.isCatch(outcome) then
			caught(ball, victim, outcome, pend.pos)
			return
		end
	end
	if now >= pend.deadline then
		if now < victim.iframesUntil then
			-- dashed through it: the ball keeps flying
			fl.pending = nil
			fl.ignore[victim.id] = true
			Net.fxAll("dodge", { id = victim.id })
			return
		end
		hit(ball, victim, pend.pos)
	end
end

local function contactRadius(ball: Ball): number
	return spec(ball.kind).hitRadius * 0.55 * giant() + 0.8
end

local function touching(pos: Vector3, f: Fighter, r: number): boolean
	local d = f.root.Position - pos
	return Vector3.new(d.X, 0, d.Z).Magnitude <= r and math.abs(d.Y) <= r + 2
end

local function stepFlight(ball: Ball, now: number)
	local fl = ball.flight :: Flight
	if fl.pending then
		resolvePending(ball, now)
		return
	end
	if now < fl.startAt then
		return
	end
	local pos = flightPos(fl, now)
	ball.part.CFrame = CFrame.new(pos)
	local rider = fl.rider
	if rider then
		rider.root.CFrame = CFrame.new(pos)
	end
	local r = contactRadius(ball)
	if fl.kind == "pass" or fl.kind == "return" then
		local t = fl.target
		if t and not t.ko and touching(pos, t, r + 1) then
			endFlight(ball, pos, "catch")
			if t.holding or t.carrying or t.curled then
				setLoose(ball, landAt(t.root.Position, nil))
			else
				ball.flight = nil
				Balls.pickup(t, ball)
				Net.fxAll("receive", { id = t.id, ball = ball.id })
			end
			return
		end
	else
		for _, o in Ctx.fighters do
			if not fl.ignore[o.id] and aimable(fl.thrower, o) and not o.curled and touching(pos, o, r) then
				if now < o.iframesUntil then
					fl.ignore[o.id] = true
					Net.fxAll("dodge", { id = o.id })
				else
					local rtt = Net.rtt(o.player)
					fl.pending = {
						victim = o,
						impactAt = now,
						deadline = Catch.deadline(windowsFor(o, fl.lesson), now, rtt),
						pos = pos,
					}
					Net.fxAll("pending", { id = ball.id, victim = o.id, pos = pos })
					resolvePending(ball, now)
					return
				end
			end
		end
	end
	local t = now - fl.startAt
	local arena = Ctx.arena
	local floor = if arena then arena.floorY else -1000
	if
		t > fl.plan.duration + 0.5
		or (t > fl.plan.duration and pos.Y < floor + 1)
		or (arena and (pos.Y < arena.killY or math.abs(pos.X - arena.center.X) > arena.halfWidth + 20))
	then
		landed(ball, pos)
	end
end

-- A catch press from a player or a bot, stamped in server time.
function Balls.press(f: Fighter, at: number): boolean
	local now = Ctx.now()
	if f.ko or f.curled or not f.inMatch then
		return false
	end
	local extra = if f.perk == "slinger" then 0.2 else 0
	if not Catch.canPress(windowsFor(f, false), f.press, now, extra) then
		return false
	end
	f.press = { at = at, consumed = false }
	for _, b in Ctx.balls do
		local fl = b.flight
		if fl and fl.pending and fl.pending.victim == f then
			resolvePending(b, now)
		end
	end
	return true
end

-- Spawning -----------------------------------------------------------------

local function padFree(pos: Vector3): boolean
	for _, b in Ctx.balls do
		if b.state == "loose" and (b.part.Position - pos).Magnitude < 3 then
			return false
		end
	end
	return true
end

local function pickPad(): Vector3?
	local arena = Ctx.arena
	if not arena then
		return nil
	end
	local free: { Vector3 } = {}
	for _, p in arena.pads do
		if padFree(p) then
			table.insert(free, p)
		end
	end
	if #free == 0 then
		return nil
	end
	return free[Ctx.random:NextInteger(1, #free)]
end

local function rollMutation(): string?
	local mul = 1
	if WorldClock.eventKind() == "surge" then
		mul = SP.SurgeChance / SP.MutationChance
	end
	if WorldClock.remix().id == "mutant" then
		mul *= 3
	end
	local id, pity = Economy.rollMutation(Config, Ctx.rand, Balls.pity, mul)
	Balls.pity = pity
	return id
end

function Balls.spawnSpecial(kind: string?, mutation: string?): Ball?
	local pad = pickPad()
	if not pad then
		return nil
	end
	local k = kind
	if not k then
		if WorldClock.remix().id == "boomer" then
			k = "boomerang"
		else
			local kinds = Config.SpecialKinds
			k = kinds[Ctx.random:NextInteger(1, #kinds)]
		end
	end
	return Balls.spawn(k :: string, mutation or rollMutation(), pad)
end

local function spawnTick(dt: number)
	if not Balls.spawning or not Ctx.arena then
		return
	end
	spawnCooldown -= dt
	local standard, special = 0, 0
	for _, b in Ctx.balls do
		if b.kind == "standard" then
			standard += 1
		elseif b.kind ~= "cannonball" then
			special += 1
		end
	end
	local frenzy = WorldClock.eventKind() == "frenzy"
	if frenzy then
		if special < SP.FrenzyCap and spawnCooldown <= 0 then
			if Balls.spawnSpecial(nil, nil) then
				spawnCooldown = 1.6
			end
		end
		return
	end
	if standard < SP.StandardBalls and spawnCooldown <= 0 then
		local pad = pickPad()
		if pad then
			Balls.spawn("standard", rollMutation(), pad)
			spawnCooldown = 1.2
		end
	end
	specialTimer += dt
	if specialTimer >= SP.SpecialEvery and special < SP.SpecialCap then
		if Balls.spawnSpecial(nil, nil) then
			specialTimer = 0
		end
	end
end

-- Per-frame: flights, pending catches, auto pickup, fuses, spawns.
function Balls.step(now: number, dt: number)
	for _, b in Ctx.balls do
		if not Ctx.balls[b.id] then
			continue
		end
		if b.fuseAt and now >= b.fuseAt then
			local pos = if b.holder then b.holder.root.Position else b.part.Position
			if b.flight then
				pos = flightPos(b.flight, now)
				endFlight(b, pos, "explode")
			end
			explode(b, pos, b.lastThrower)
			continue
		end
		if b.state == "flight" and b.flight then
			stepFlight(b, now)
		elseif b.state == "loose" then
			local pos = b.part.Position
			if b.kind ~= "standard" and now - b.bornAt > 40 then
				Balls.remove(b)
				continue
			end
			for _, f in Ctx.fighters do
				if
					f.inMatch
					and not f.ko
					and not f.curled
					and not f.carriedBy
					and not f.holding
					and not f.carrying
					and touching(pos, f, F.PickupRadius)
				then
					Balls.pickup(f, b)
					break
				end
			end
		elseif b.state == "held" then
			local h = b.holder
			if not h or h.holding ~= b or not h.model.Parent then
				setLoose(b, landAt(b.part.Position, nil))
			end
		end
	end
	-- Cannonball pickups: an empty-handed ally scoops a curled teammate.
	local anyCurled = false
	for _, f in Ctx.fighters do
		if f.curled and not f.carriedBy and f.inMatch then
			anyCurled = true
			break
		end
	end
	if anyCurled then
		for _, rider in Ctx.fighters do
			if rider.curled and not rider.carriedBy and rider.inMatch then
				for _, c in Ctx.fighters do
					if
						c ~= rider
						and c.team == rider.team
						and c.inMatch
						and not c.ko
						and not c.curled
						and not c.holding
						and not c.carrying
						and touching(rider.root.Position, c, F.PickupRadius + 1)
					then
						Fighters.carry(c, rider)
						break
					end
				end
			end
		end
	end
	spawnTick(dt)
end

return Balls
