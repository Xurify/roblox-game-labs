--!strict
-- Bot AI runner: drives every bot fighter using Sim/BotBrain and the same ball/catch API as players.
local Ctx = require(script.Parent.Ctx)
local Arena = require(script.Parent.Arena)
local Fighters = require(script.Parent.Fighters)
local Balls = require(script.Parent.Balls)

type Fighter = Ctx.Fighter
type Ball = Ctx.Ball

local Config = Ctx.Config
local BotBrain = Ctx.Sim.BotBrain
local F = Config.Fighter

local Bots = {}

local function skillOf(f: Fighter): any
	return Config.BotSkills[f.skill] or Config.BotSkills.regular
end

-- Called by Balls when a throw or fake targets a fighter.
function Bots.incoming(target: Fighter, ball: Ball?, flightTime: number, isFake: boolean, thrower: Fighter)
	if not target.isBot or target.ko or not target.inMatch then
		return
	end
	local skill = skillOf(target)
	local easy = thrower.rookie == true
	local reaction = BotBrain.react(skill, Ctx.rand, isFake, math.max(flightTime, 0.05), easy)
	local now = Ctx.now()
	if reaction.kind == "catch" then
		local impactAt = now + math.max(flightTime, 0.05)
		target.brain.pressAt = math.max(now + 0.05, impactAt + reaction.lateness)
		target.brain.pressFor = if ball then ball.id else nil
	elseif reaction.kind == "bite" then
		target.brain.pressAt = now + math.max(0.08, skill.reaction * 0.5)
		target.brain.pressFor = nil
	elseif reaction.kind == "dash" then
		target.brain.dashAt = now + math.max(0.05, flightTime * 0.45)
		local away = target.root.Position - thrower.root.Position
		away = Vector3.new(away.X, 0, away.Z)
		local side = Vector3.new(-away.Z, 0, away.X)
		if side.Magnitude < 0.1 then
			side = Vector3.new(1, 0, 0)
		else
			side = side.Unit
		end
		if Ctx.rand() < 0.5 then
			side = -side
		end
		target.brain.dashDir = side
	end
end
Ctx.hooks.incoming = Bots.incoming

local function dashBot(f: Fighter, dir: Vector3)
	local now = Ctx.now()
	local cd = if f.perk == "phantom" then F.DashCooldown * 0.7 else F.DashCooldown
	if now - f.lastDash < cd or f.ko or f.carriedBy then
		return
	end
	if now < f.cagedUntil then
		return
	end
	f.lastDash = now
	f.iframesUntil = now + F.DashIFrames
	local d = Vector3.new(dir.X, 0, dir.Z)
	d = if d.Magnitude > 0.01 then d.Unit else f.root.CFrame.LookVector
	local dist = if f.perk == "phantom" then F.DashDistance * 0.85 else F.DashDistance
	f.root.AssemblyLinearVelocity = d * (dist / F.DashSeconds) + Vector3.new(0, 6, 0)
end

local function buildObs(f: Fighter, passive: boolean): (any, { [string]: Fighter })
	local arena = Ctx.arena or Arena.get("yard")
	local byId: { [string]: Fighter } = {}
	local enemies = {}
	local allies = {}
	for _, o in Ctx.fighters do
		if o == f or not o.inMatch or o.ko or o.carriedBy then
			continue
		end
		byId[o.id] = o
		local entry = {
			id = o.id,
			pos = Ctx.v3(o.root.Position),
			holding = o.holding ~= nil or o.carrying ~= nil,
			curled = o.curled,
			isPlayer = not o.isBot,
			rookie = o.rookie,
		}
		if Ctx.enemies(f, o) then
			table.insert(enemies, entry)
		else
			table.insert(allies, entry)
		end
	end
	local loose = {}
	for _, b in Ctx.balls do
		if b.state == "loose" then
			table.insert(loose, { id = b.id, pos = Ctx.v3(b.part.Position) })
		end
	end
	local side = 0
	if f.team == "A" then
		side = -1
	elseif f.team == "B" then
		side = 1
	end
	return {
		pos = Ctx.v3(f.root.Position),
		holding = f.holding ~= nil or f.carrying ~= nil,
		holdingAlly = f.carrying ~= nil,
		-- a caught ball burns the hands: every bot sends it back sooner, so rallies can live
		holdTime = math.max(0, Ctx.now() - f.holdSince)
			+ (if f.holding and f.holding.caughtAt then Config.Throw.RallyHurry else 0),
		enemies = enemies,
		allies = allies,
		looseBalls = loose,
		side = side,
		center = Ctx.v3(arena.center),
		halfWidth = arena.halfWidth,
		halfDepth = arena.halfDepth,
		canCurl = f.team == "A" or f.team == "B",
		passive = passive,
		lastFake = Ctx.now() - f.brain.lastFakeAt,
	},
		byId
end

function Bots.count(): number
	local n = 0
	for _, f in Ctx.fighters do
		if f.isBot then
			n += 1
		end
	end
	return n
end

function Bots.ensure(count: number, skill: string?): { Fighter }
	local list: { Fighter } = {}
	for _, f in Ctx.fighters do
		if f.isBot then
			table.insert(list, f)
		end
	end
	while #list < count do
		local bot = Fighters.addBot(nil, skill)
		Fighters.place(bot, Arena.hubPoint(Ctx.rand), Arena.hubCenter)
		table.insert(list, bot)
	end
	return list
end

-- Makes sure a named character is on the roof.
function Bots.named(name: string): Fighter
	for _, f in Ctx.fighters do
		if f.isBot and f.name == name then
			return f
		end
	end
	local bot = Fighters.addBot(name, "regular")
	Fighters.place(bot, Arena.hubPoint(Ctx.rand), Arena.hubCenter)
	return bot
end

function Bots.removeExtra(keep: number)
	local list: { Fighter } = {}
	for _, f in Ctx.fighters do
		if f.isBot and not f.inMatch then
			table.insert(list, f)
		end
	end
	local total = Bots.count()
	for _, b in list do
		if total <= keep then
			break
		end
		Fighters.remove(b)
		total -= 1
	end
end

function Bots.removeOne(): boolean
	for _, f in Ctx.fighters do
		if f.isBot then
			Fighters.remove(f)
			return true
		end
	end
	return false
end

function Bots.applySkillAll(skill: string)
	for _, f in Ctx.fighters do
		if f.isBot then
			f.skill = skill
		end
	end
end

-- Per-frame bot tick: pending catches/dashes run every frame; decisions run on a short timer.
function Bots.step(now: number)
	if Ctx.frozen then
		return
	end
	local roundPassive = Ctx.hooks.isTeamPassive
	local arena = Ctx.arena
	for _, f in Ctx.fighters do
		if not f.isBot or not f.model.Parent then
			continue
		end
		if f.ko or f.carriedBy then
			continue
		end
		if not f.inMatch then
			-- Hub wanderers keep the plaza alive.
			if now >= f.brain.nextThink then
				f.brain.nextThink = now + 2.5 + Ctx.rand() * 3
				local dest = Arena.hubPoint(Ctx.rand)
				f.humanoid:MoveTo(dest)
			end
			continue
		end
		if f.brain.pressAt and now >= f.brain.pressAt then
			local pressFor = f.brain.pressFor
			f.brain.pressAt = nil
			f.brain.pressFor = nil
			if pressFor == nil or Ctx.balls[pressFor] ~= nil then
				Balls.press(f, now)
			end
		end
		if f.brain.dashAt and now >= f.brain.dashAt then
			local dir = f.brain.dashDir or f.root.CFrame.RightVector
			f.brain.dashAt = nil
			f.brain.dashDir = nil
			dashBot(f, dir)
		end
		if now < f.brain.nextThink then
			continue
		end
		local skill = skillOf(f)
		f.brain.nextThink = now + 0.25 + Ctx.rand() * 0.3
		local passive = if roundPassive then roundPassive(f.team) else false
		local obs, byId = buildObs(f, passive)
		local decision = BotBrain.decide(skill, obs, Ctx.rand)
		if decision.kind == "throw" then
			local target = if decision.target then byId[decision.target] else nil
			Balls.throw(f, {
				target = target,
				style = decision.style,
				charge = decision.charge,
				lesson = decision.soft,
				speedMul = if decision.soft then 0.7 else 1,
				lead = skill.lead,
			})
		elseif decision.kind == "pass" then
			local target = if decision.target then byId[decision.target] else nil
			if target then
				Balls.throw(f, { target = target, pass = true })
			end
		elseif decision.kind == "fake" then
			local target = if decision.target then byId[decision.target] else nil
			if Balls.fake(f, target) then
				f.brain.lastFakeAt = now
			end
		elseif decision.kind == "curl" then
			Fighters.curl(f)
		elseif decision.kind == "moveTo" and decision.pos then
			local dest = Ctx.vec(decision.pos)
			if arena then
				dest = Arena.landing(arena, dest, if f.team == "A" then -1 else 1)
			end
			f.humanoid:MoveTo(dest)
			-- Jump if a Skyway gap is ahead.
			if arena and arena.gap > 0 then
				local toGap = math.abs(f.root.Position.X - arena.center.X)
				if toGap < arena.gap + 6 and toGap > arena.gap - 2 then
					f.humanoid.Jump = true
				end
			end
		end
	end
end

return Bots
