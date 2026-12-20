--!strict
-- Abstract bot-vs-bot match on a flat 2D arena, built from the same Round rules, BotBrain
-- decisions and Catch windows as the live game. Dependencies are injected (no requires),
-- so Lune specs and tools can run it.

type V3 = { x: number, y: number, z: number }

export type Deps = {
	Config: any,
	Catch: any,
	Round: any,
	BotBrain: any,
	Rng: any,
}

export type Options = {
	seed: number,
	mode: "brawl" | "scramble",
	skills: { string }, -- per-fighter skill tier ids, team A first
	warmup: boolean?,
}

export type Result = {
	duration: number,
	scores: { [string]: number },
	winner: string?,
	throws: number,
	catches: number,
	hits: number,
	kos: number,
}

type Fighter = {
	id: string,
	team: string,
	side: number,
	pos: V3,
	goal: V3,
	hp: number,
	koUntil: number,
	holding: number?,
	holdSince: number,
	lockoutUntil: number,
	lastFake: number,
	skill: any,
}

type Ball = {
	id: number,
	pos: V3,
	state: "loose" | "held" | "flight",
	thrower: Fighter?,
	target: Fighter?,
	impactAt: number,
	launchedAt: number,
	soft: boolean,
	isPass: boolean,
	speed: number,
}

local MatchSim = {}

local HALF_W, HALF_D = 70, 45
local DT = 0.05
local THINK = 0.25

local function dist(a: V3, b: V3): number
	local dx, dz = a.x - b.x, a.z - b.z
	return math.sqrt(dx * dx + dz * dz)
end

local function clampPos(p: V3): V3
	return { x = math.clamp(p.x, -HALF_W, HALF_W), y = 0, z = math.clamp(p.z, -HALF_D, HALF_D) }
end

function MatchSim.run(deps: Deps, opts: Options): Result
	local Config, Catch, Round, BotBrain = deps.Config, deps.Catch, deps.Round, deps.BotBrain
	local rng = deps.Rng.new(opts.seed)
	local rand = function(): number
		return rng:next()
	end
	local fcfg = Config.Fighter
	local catchCfg = Config.Catch

	local fighters: { Fighter } = {}
	local teams: { string } = {}
	local n = #opts.skills
	for i, tier in opts.skills do
		local team, side
		if opts.mode == "scramble" then
			team, side = "F" .. i, 0
		else
			team = if i <= n / 2 then "A" else "B"
			side = if team == "A" then -1 else 1
		end
		if not table.find(teams, team) then
			table.insert(teams, team)
		end
		local spawnX = if side == 0 then (rand() * 2 - 1) * HALF_W else side * HALF_W * 0.7
		local p = { x = spawnX, y = 0, z = (rand() * 2 - 1) * HALF_D * 0.6 }
		table.insert(fighters, {
			id = "f" .. i,
			team = team,
			side = side,
			pos = p,
			goal = p,
			hp = fcfg.MaxHp,
			koUntil = 0,
			holding = nil,
			holdSince = 0,
			lockoutUntil = 0,
			lastFake = -10,
			skill = Config.BotSkills[tier],
		})
	end

	local rules = {
		duration = if opts.warmup then Config.Round.WarmupDuration else Config.Round.Duration,
		koTarget = if opts.mode == "scramble"
			then Config.Round.ScrambleKoTarget
			else (if opts.warmup then Config.Round.WarmupKoTarget else Config.Round.KoTarget),
		overtimeMax = Config.Round.OvertimeMax,
		warmup = opts.warmup == true,
		favored = if opts.warmup then "A" else nil,
	}
	local round = Round.new(rules, teams)

	local balls: { Ball } = {}
	local ballCount = Config.Spawning.StandardBalls + (if opts.mode == "scramble" then 2 else 0)
	for i = 1, ballCount do
		local z = -HALF_D * 0.6 + (i - 1) * (HALF_D * 1.2 / math.max(ballCount - 1, 1))
		local ball: Ball = {
			id = i,
			pos = { x = 0, y = 0, z = z },
			state = "loose",
			impactAt = 0,
			launchedAt = 0,
			soft = false,
			isPass = false,
			speed = 0,
		}
		table.insert(balls, ball)
	end

	local result: Result = { duration = 0, scores = {}, winner = nil, throws = 0, catches = 0, hits = 0, kos = 0 }
	local t = 0
	local nextThink = 0
	local byId: { [string]: Fighter } = {}
	for _, f in fighters do
		byId[f.id] = f
	end

	local function alive(f: Fighter): boolean
		return f.koUntil <= t
	end

	local function land(b: Ball, at: V3)
		b.state = "loose"
		b.pos = clampPos({ x = at.x + (rand() * 2 - 1) * 4, y = 0, z = at.z + (rand() * 2 - 1) * 4 })
		b.thrower, b.target = nil, nil
	end

	local function launch(b: Ball, from: Fighter, to: Fighter, speed: number, isPass: boolean)
		b.launchedAt = t
		b.soft = false
		b.state = "flight"
		b.thrower, b.target = from, to
		b.isPass = isPass
		b.speed = speed
		b.pos = from.pos
		b.impactAt = t + fcfg.WindupSeconds + math.max(dist(from.pos, to.pos) / speed, 0.28)
		from.holding = nil
	end

	local function isEnemy(a: Fighter, b: Fighter): boolean
		return a.team ~= b.team
	end

	local function impact(b: Ball)
		local thrower, target = b.thrower, b.target
		if thrower == nil or target == nil then
			land(b, b.pos)
			return
		end
		if not alive(target) then
			land(b, target.pos)
			return
		end
		if b.isPass then
			if target.holding == nil then
				target.holding = b.id
				target.holdSince = t
				b.state = "held"
			else
				land(b, target.pos)
			end
			return
		end
		if b.soft then
			land(b, target.pos)
			return
		end
		local flightTime = b.impactAt - b.launchedAt
		local passive = Round.enemiesPassive(round, target.team)
		local reaction = BotBrain.react(target.skill, rand, false, flightTime, passive)
		if reaction.kind == "catch" and t >= target.lockoutUntil then
			local outcome = Catch.resolve(catchCfg, b.impactAt, b.impactAt + reaction.lateness, 0)
			if Catch.isCatch(outcome) then
				result.catches += 1
				if target.holding == nil then
					target.holding = b.id
					target.holdSince = t
					b.state = "held"
				else
					-- parry: back at the thrower, faster
					local keep = target.holding
					launch(b, target, thrower, b.speed * catchCfg.ParrySpeedMul, false)
					target.holding = keep
				end
				return
			end
		elseif reaction.kind == "dash" then
			land(b, target.pos)
			return
		end
		if rand() < BotBrain.leadMiss(thrower.skill) then
			land(b, target.pos)
			return
		end
		result.hits += 1
		target.hp -= 1
		if target.hp <= 0 then
			result.kos += 1
			Round.addKo(round, thrower.team)
			target.koUntil = t + fcfg.KoSeconds
			target.hp = fcfg.MaxHp
			if target.holding then
				local held = balls[target.holding]
				land(held, target.pos)
				target.holding = nil
			end
			target.pos = clampPos({
				x = if target.side == 0 then (rand() * 2 - 1) * HALF_W else target.side * HALF_W * 0.85,
				y = 0,
				z = (rand() * 2 - 1) * HALF_D * 0.5,
			})
			target.goal = target.pos
		end
		land(b, target.pos)
	end

	while round.phase ~= "over" and t < 600 do
		t += DT
		Round.step(round, DT)

		-- movement and pickups
		for _, f in fighters do
			if alive(f) then
				local d = dist(f.pos, f.goal)
				local step = fcfg.WalkSpeed * DT
				if d > 0.5 then
					local k = math.min(step / d, 1)
					f.pos = clampPos({
						x = f.pos.x + (f.goal.x - f.pos.x) * k,
						y = 0,
						z = f.pos.z + (f.goal.z - f.pos.z) * k,
					})
				end
				if f.holding == nil then
					for _, b in balls do
						if b.state == "loose" and dist(b.pos, f.pos) <= fcfg.PickupRadius then
							b.state = "held"
							f.holding = b.id
							f.holdSince = t
							break
						end
					end
				end
			end
		end

		-- flights
		for _, b in balls do
			if b.state == "flight" and t >= b.impactAt then
				impact(b)
			elseif b.state == "held" then
				local owner = nil
				for _, f in fighters do
					if f.holding == b.id then
						owner = f
					end
				end
				if owner then
					b.pos = owner.pos
				else
					b.state = "loose"
				end
			end
		end

		if t >= nextThink then
			nextThink = t + THINK
			for _, f in fighters do
				if alive(f) then
					local enemies, allies = {}, {}
					for _, o in fighters do
						if o ~= f and alive(o) then
							local entry =
								{ id = o.id, pos = o.pos, holding = o.holding ~= nil, curled = false, isPlayer = false }
							if isEnemy(f, o) then
								table.insert(enemies, entry)
							else
								table.insert(allies, entry)
							end
						end
					end
					local loose = {}
					for _, b in balls do
						if b.state == "loose" then
							table.insert(loose, { id = tostring(b.id), pos = b.pos })
						end
					end
					local obs = {
						pos = f.pos,
						holding = f.holding ~= nil,
						holdingAlly = false,
						holdTime = t - f.holdSince,
						enemies = enemies,
						allies = allies,
						looseBalls = loose,
						side = f.side,
						center = { x = 0, y = 0, z = 0 },
						halfWidth = HALF_W,
						halfDepth = HALF_D,
						canCurl = false,
						passive = Round.enemiesPassive(round, f.team),
						lastFake = t - f.lastFake,
					}
					local d = BotBrain.decide(f.skill, obs, rand)
					if d.kind == "moveTo" and d.pos then
						f.goal = clampPos(d.pos)
					elseif (d.kind == "throw" or d.kind == "pass") and d.target and f.holding then
						local to = byId[d.target]
						if to and alive(to) then
							local b = balls[f.holding]
							if d.kind == "pass" then
								launch(b, f, to, Config.Throw.PassSpeed, true)
							else
								result.throws += 1
								local speed = Config.Balls.standard.speed
									* (1 + (d.charge or 0) * Config.Throw.ChargeSpeedMul)
								launch(b, f, to, speed, false)
								b.soft = d.soft == true
							end
						end
					elseif d.kind == "fake" and d.target then
						f.lastFake = t
						local to = byId[d.target]
						if to then
							local r = BotBrain.react(to.skill, rand, true, 1, false)
							if r.kind == "bite" then
								to.lockoutUntil = t + catchCfg.EarlyWindow + catchCfg.WhiffLockout
							end
						end
					end
				end
			end
		end
	end

	result.duration = round.elapsed
	result.scores = round.scores
	result.winner = round.winner
	return result
end

return MatchSim
