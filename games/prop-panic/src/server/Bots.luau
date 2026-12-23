--!strict
-- Bot props and bot hunters. Perception (sight, noise, memory) is gathered here;
-- decisions come from Sim/PropBrain and Sim/HunterBrain.

local Workspace = game:GetService("Workspace")

local Deps = require(script.Parent.Deps)
local Ctx = require(script.Parent.Ctx)
local Actors = require(script.Parent.Actors)
local Combat = require(script.Parent.Combat)
local Abilities = require(script.Parent.Abilities)
local World = require(script.Parent.World.World)

local Config = Deps.Config
local PropBrain = Deps.PropBrain
local Boo = Deps.Boo
local HunterBrain = Deps.HunterBrain
local B = Config.Bot

type Actor = Actors.Actor

local Bots = {}

local simRng = Deps.Rng.new(os.time() % 100000)
local rng = Random.new()
local instanceKeys = setmetatable({}, { __mode = "k" }) :: { [Instance]: string }
local nextInstanceKey = 0

local function instKey(inst: Instance): string
	local existing = instanceKeys[inst]
	if existing then
		return existing
	end
	nextInstanceKey += 1
	local key = tostring(nextInstanceKey)
	instanceKeys[inst] = key
	return key
end

type Brain = {
	path: { Vector3 },
	goal: string,
	visitAt: number,
	booAt: number,
	hideUntil: number,
	nextThink: number,
	pauseUntil: number,
	targetId: string?,
	key: any?,
	checked: { [string]: number },
	remembers: { [string]: boolean },
	falseMemory: { [Instance]: boolean },
}

local function rt(): number
	return Workspace:GetServerTimeNow()
end

local function newBrain(): Brain
	return {
		path = {},
		goal = "idle",
		visitAt = 0,
		booAt = 0,
		hideUntil = 0,
		nextThink = 0,
		pauseUntil = 0,
		targetId = nil,
		key = nil,
		checked = {},
		remembers = {},
		falseMemory = {},
	}
end

local function brainOf(a: Actor): Brain
	if a.brain == nil then
		a.brain = newBrain()
	end
	return a.brain :: Brain
end

-- Rigs ---------------------------------------------------------------------------

local function rigPart(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.Parent = model
	return p
end

-- A chunky toy-soldier hunter built from parts. Pivot sits at its feet.
function Bots.buildHunterRig(a: Actor, at: Vector3): Model
	local m = Instance.new("Model")
	m.Name = "BotHunter_" .. a.id
	local base = CFrame.new(at)
	-- Plain parts for sight, tags and distance. Every client dresses them as the tall stitched Collector.
	local body = rigPart(m, "Body", Vector3.new(3, 7, 2.4), base * CFrame.new(0, 3.8, 0), Color3.fromRGB(90, 60, 110))
	local head = rigPart(m, "Head", Vector3.new(2, 2, 2), base * CFrame.new(0, 8.6, 0), Color3.fromRGB(220, 190, 160))
	body.Transparency, head.Transparency = 1, 1
	body.CastShadow, head.CastShadow = false, false
	m.PrimaryPart = body
	m.WorldPivot = base
	m:AddTag("PP_Hunter")
	m:SetAttribute("ActorId", a.id)
	m.Parent = World.bots
	return m
end

-- Movement -------------------------------------------------------------------------

local function stepAlong(a: Actor, speed: number, dt: number): boolean
	local brain = brainOf(a)
	local m = a.model
	if m == nil or #brain.path == 0 then
		return false
	end
	local pos = m:GetPivot().Position
	local target = brain.path[1]
	local flatT = Vector3.new(target.X, pos.Y, target.Z)
	local d = flatT - pos
	if brain.goal == "investigate" and #brain.path == 1 and d.Magnitude <= B.SniffDistance then
		brain.path = {}
		return false
	end
	local stepLen = speed * dt
	if d.Magnitude <= stepLen then
		table.remove(brain.path, 1)
		local facing = if d.Magnitude > 0.05 then d.Unit else Actors.facing(a)
		m:PivotTo(CFrame.lookAt(flatT, flatT + facing))
		return #brain.path > 0
	end
	local dir = d.Unit
	local nextPos = pos + dir * stepLen
	m:PivotTo(CFrame.lookAt(nextPos, nextPos + dir))
	return true
end

local function goTo(a: Actor, to: Vector3)
	local round = Ctx.Round
	local m = a.model
	if round == nil or round.map == nil or m == nil then
		return
	end
	local from = m:GetPivot().Position
	local brain = brainOf(a)
	-- Still walking there: keep going instead of planning the same trip again.
	local last = brain.path[#brain.path]
	if last and ((last - to) * Vector3.new(1, 0, 1)).Magnitude < 2 then
		return
	end
	brain.path = World.path(round.map, from, Vector3.new(to.X, 0, to.Z))
end

-- Line of sight from any hunter's eyes to `pos` within view range.
local function watchedBy(pos: Vector3): (boolean, number, Actor?)
	local nearest = math.huge
	local seen = false
	local who: Actor? = nil
	for _, h in Actors.list do
		if h.role == "hunter" then
			local hp = Actors.position(h)
			if hp then
				local d = (hp - pos).Magnitude
				if d < nearest then
					nearest = d
					who = h
				end
				if d <= B.HunterViewRange and Combat.canSee(hp + Vector3.new(0, 5, 0), pos + Vector3.new(0, 2, 0)) then
					seen = true
				end
			end
		end
	end
	return seen, nearest, who
end
Bots.watchedBy = watchedBy

-- Props ------------------------------------------------------------------------

-- Picks a hiding spot in a room and a disguise that blends with its objects.
local function chooseHide(a: Actor, avoid: Vector3?)
	local round = Ctx.Round
	if round == nil or round.map == nil then
		return
	end
	local map = round.map
	local roomIdx = rng:NextInteger(1, #map.rooms)
	if avoid then
		local far = 0
		for i, room in map.rooms do
			local d = (room.center - avoid).Magnitude + rng:NextNumber(0, 20)
			if d > far then
				far = d
				roomIdx = i
			end
		end
	end
	local room = map.rooms[roomIdx]
	local counts = map.kindsByRoom[roomIdx] or {}
	local kind = PropBrain.pickDisguise(counts, simRng) or "Crate"
	-- Stand next to an object of the same kind: a pair reads as a set.
	local spot = room.center + Vector3.new(rng:NextNumber(-15, 15), 0, rng:NextNumber(-15, 15))
	for _, obj in map.objects do
		if obj:GetAttribute("Room") == roomIdx and obj:GetAttribute("Kind") == kind then
			local p = obj:GetPivot().Position
			local ang = rng:NextNumber(0, math.pi * 2)
			spot = p + Vector3.new(math.cos(ang) * 3.2, 0, math.sin(ang) * 3.2)
			break
		end
	end
	local brain = brainOf(a)
	brain.goal = "hide"
	brain.key = nil
	goTo(a, spot)
	if a.kind ~= kind then
		local at = if a.model then a.model:GetPivot() else nil
		Actors.dress(a, kind, { roll = true, at = at })
	end
	local hs = Config.Balance.HideSeconds
	brain.hideUntil = rt() + rng:NextNumber(hs[1], hs[2])
end

function Bots.startProp(a: Actor, at: Vector3)
	a.brain = newBrain()
	local ground = Vector3.new(at.X, 0, at.Z)
	Actors.dress(a, "Crate", { at = CFrame.new(ground) })
	chooseHide(a, nil)
end

local function nearestKey(pos: Vector3): any?
	local round = Ctx.Round
	if round == nil then
		return nil
	end
	local best, bestD = nil, math.huge
	for _, k in round.keys do
		if k.active and k.channelBy == nil then
			local d = (k.pos - pos).Magnitude
			if d < bestD then
				best, bestD = k, d
			end
		end
	end
	return best
end

-- Friends tease him too, once or twice a night: far from him, out of his sight, and he hears it like any taunt.
local teaseAt = 0
local function tease(a: Actor, now: number, seen: boolean, hunterDist: number)
	if now > teaseAt + 60 then
		teaseAt = now + rng:NextNumber(20, 40) -- a new round
	elseif now >= teaseAt and not seen and hunterDist > 45 and Ctx.Round.taunt(a) then
		teaseAt = now + rng:NextNumber(50, 80)
	end
end

local function thinkProp(a: Actor, now: number)
	local round = Ctx.Round
	local m = a.model
	if round == nil or m == nil then
		return
	end
	local brain = brainOf(a)
	local pos = m:GetPivot().Position
	local seen, hunterDist, hunter = watchedBy(pos)
	local boxed = 0
	for _, o in Actors.list do
		if o.role == "prop" and o.state == "boxed" then
			boxed += 1
		end
	end
	-- A person in the coat walks past with his back turned: too good to miss.
	if hunter and hunter.player and hunter.model == nil and hunterDist < 14 and now >= a.exposedUntil then
		local char = hunter.player.Character
		local hroot = char and char:FindFirstChild("HumanoidRootPart")
		if hroot and hroot:IsA("BasePart") and #brain.path == 0 and now - brain.booAt > 1 then
			brain.booAt = now
			local to = pos - hroot.Position
			local flat = Vector3.new(to.X, 0, to.Z)
			local behind = if flat.Magnitude > 0.1 then hroot.CFrame.LookVector:Dot(flat.Unit) else 1
			if Boo.dares(Config, hunterDist, behind, now - round.lastBotBoo, round.botBoos, rng:NextNumber()) then
				round.lastBotBoo = now
				round.botBoos += 1
				round.scare(a, hunter)
				chooseHide(a, hroot.Position)
				brain.goal = "flee"
				return
			end
		end
	end
	if a.channel == nil and #brain.path == 0 then
		tease(a, now, seen, hunterDist)
	end
	local keysAvailable = nearestKey(pos) ~= nil
	-- Channelling: abort only when a hunter gets close.
	if a.channel then
		if hunterDist < B.PropFleeDistance and seen then
			round.cancelChannel(a)
		else
			return
		end
	end
	local action = PropBrain.decide(Config, {
		hunterVisible = seen,
		hunterDistance = hunterDist,
		exposed = now < a.exposedUntil,
		keysAvailable = keysAvailable,
		boxedAllies = boxed,
		hideTimer = math.max(0, brain.hideUntil - now),
		moving = #brain.path > 0,
	}, simRng)
	if action == "flee" then
		if now - a.lastAbility >= Abilities.cooldown(a) and rng:NextNumber() < 0.7 then
			Abilities.use(a)
		end
		local hp = if hunter then Actors.position(hunter) else nil
		chooseHide(a, hp)
		brain.goal = "flee"
	elseif action == "stay" then
		if seen and brain.goal ~= "flee" then
			brain.path = {} -- freeze while watched
		end
	elseif action == "key" then
		if brain.goal ~= "key" then
			local k = nearestKey(pos)
			if k then
				brain.goal = "key"
				brain.key = k
				goTo(a, k.pos + Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3)))
			end
		end
	elseif action == "rescue" then
		if brain.goal ~= "rescue" and round.map then
			brain.goal = "rescue"
			goTo(a, round.map.toyBox + Vector3.new(6, 0, -6))
		end
	elseif action == "reposition" then
		if brain.goal ~= "hide" or #brain.path == 0 then
			chooseHide(a, nil)
		end
	end
end

local function arriveProp(a: Actor, now: number)
	local round = Ctx.Round
	local brain = brainOf(a)
	if round == nil or a.model == nil then
		return
	end
	local pos = (a.model :: Model):GetPivot().Position
	if brain.goal == "key" and brain.key then
		local k = brain.key
		if k.active and k.channelBy == nil and (k.pos - pos).Magnitude <= Config.Round.KeyRadius then
			round.startChannel(a, "key", k)
		end
		brain.goal = "hide"
		local hs = Config.Balance.HideSeconds
		brain.hideUntil = now + rng:NextNumber(hs[1], hs[2]) * 0.5
	elseif brain.goal == "rescue" and round.map then
		if (round.map.toyBox - pos).Magnitude <= Config.Round.RescueRadius + 4 then
			round.startChannel(a, "rescue", nil)
		end
		brain.goal = "hide"
		brain.hideUntil = now + 6
	elseif brain.goal == "flee" then
		brain.goal = "hide"
	end
end

-- Hunters ------------------------------------------------------------------------

local function rookieRound(): boolean
	for _, a in Actors.list do
		if a.role == "prop" and not a.isBot and a.rookie then
			return true
		end
	end
	return false
end

local function propTargetInstance(p: Actor): Instance?
	if p.model then
		return p.model
	end
	local _, _, root = Actors.character(p)
	return root
end

local function thinkHunter(a: Actor, now: number)
	local round = Ctx.Round
	local m = a.model
	if round == nil or m == nil or round.phase ~= "Hunt" then
		return
	end
	local brain = brainOf(a)
	if now < brain.pauseUntil or now < a.stunUntil then
		return
	end
	local rookie = rookieRound()
	local here = m:GetPivot().Position
	local eye = here + Vector3.new(0, 6, 0)
	local cands: { any } = {}
	local lookup: { [string]: any } = {}
	for _, p in Actors.list do
		if p.role == "prop" and p.state == "free" and now >= (Combat.botIgnore[p.id] or 0) then
			local pos = Actors.position(p)
			if pos then
				local d = (pos - here).Magnitude
				local visible = d <= B.HunterViewRange and Combat.canSee(eye, pos + Vector3.new(0, 2, 0))
				if brain.remembers[p.id] == nil then
					brain.remembers[p.id] = HunterBrain.remembers(Config, simRng, rookie)
				end
				local noise = if d < 70 then p.noise else 0
				if round.radarOn then
					noise = math.max(noise, 0.3)
				end
				if visible or noise > 0.05 then
					local checkedAt = brain.checked[p.id]
					local id = p.id
					table.insert(cands, {
						id = id,
						distance = d,
						visible = visible,
						moving = Actors.isMoving(p) or p.channel ~= nil,
						noise = noise,
						unfamiliar = brain.remembers[p.id] and visible,
						checkedAgo = if checkedAt then now - checkedAt else nil,
					})
					lookup[id] = { kind = "prop", actor = p, pos = pos }
				end
			end
		end
	end
	-- Decoys sliding away look exactly like a startled prop.
	local decoys = World.decoys
	if decoys then
		for _, dm in decoys:GetChildren() do
			if dm:IsA("Model") then
				local pos = dm:GetPivot().Position
				local d = (pos - here).Magnitude
				if d <= B.HunterViewRange and Combat.canSee(eye, pos + Vector3.new(0, 2, 0)) then
					local id = "D" .. instKey(dm)
					local checkedAt = brain.checked[id]
					table.insert(cands, {
						id = id,
						distance = d,
						visible = true,
						moving = true,
						noise = 0.2,
						unfamiliar = true,
						checkedAgo = if checkedAt then now - checkedAt else nil,
					})
					lookup[id] = { kind = "decoy", model = dm, pos = pos }
				end
			end
		end
	end
	-- False memories: some real objects look "moved" and draw a wasted check.
	if round.map then
		for _, obj in round.map.objects do
			local pos = obj:GetPivot().Position
			local d = (pos - here).Magnitude
			if d <= 40 then
				if brain.falseMemory[obj] == nil then
					brain.falseMemory[obj] = rng:NextNumber() < (if rookie then 0.14 else 0.08)
				end
				if brain.falseMemory[obj] and Combat.canSee(eye, pos + Vector3.new(0, 2, 0)) then
					local id = "O" .. instKey(obj)
					local checkedAt = brain.checked[id]
					table.insert(cands, {
						id = id,
						distance = d,
						visible = true,
						moving = false,
						noise = 0,
						unfamiliar = true,
						checkedAgo = if checkedAt then now - checkedAt else nil,
					})
					lookup[id] = { kind = "object", model = obj, pos = pos }
				end
			end
		end
	end
	local decision = HunterBrain.decide(Config, cands, simRng, rookie)
	-- Once a round he makes a point of leaning over a real player. Sit still and he only sniffs.
	if brain.visitAt == 0 then
		brain.visitAt = now + (if rookie then B.VisitRookieSeconds else B.VisitSeconds)
	end
	if now >= brain.visitAt and (decision.action ~= "swing" or now >= brain.visitAt + 12) then
		local best = math.huge
		for _, p in Actors.list do
			if p.player and p.role == "prop" and p.state == "free" then
				local pos = Actors.position(p)
				if pos and (pos - here).Magnitude < best and not lookup[p.id] then
					best = (pos - here).Magnitude
					lookup[p.id] = { kind = "prop", actor = p, pos = pos }
					decision = { action = "investigate", id = p.id, score = 1 }
				elseif pos and lookup[p.id] and (pos - here).Magnitude < best then
					best = (pos - here).Magnitude
					decision = { action = "investigate", id = p.id, score = 1 }
				end
			end
		end
		if best > 200 then
			brain.visitAt = now + 8
		end
	end
	local pauseSecs = if rookie then B.RookieCheckPauseSeconds else B.CheckPauseSeconds
	if decision.action == "patrol" or decision.id == nil then
		if #brain.path == 0 and round.map then
			local rooms = round.map.rooms
			local room = rooms[rng:NextInteger(1, #rooms)]
			goTo(a, room.center + Vector3.new(rng:NextNumber(-12, 12), 0, rng:NextNumber(-12, 12)))
			brain.goal = "patrol"
		end
		return
	end
	local info = lookup[decision.id :: string]
	if info == nil then
		return
	end
	local dist = (info.pos - here).Magnitude
	if decision.action == "swing" then
		if dist <= Config.Hunter.TagRange - 1.5 then
			local look = Vector3.new(info.pos.X, here.Y, info.pos.Z)
			if (look - here).Magnitude > 0.1 then
				m:PivotTo(CFrame.lookAt(here, look))
			end
			local inst: Instance? = if info.kind == "prop" then propTargetInstance(info.actor) else info.model
			Combat.tag(a, inst)
			brain.checked[decision.id :: string] = now
			brain.pauseUntil = now + pauseSecs
			brain.path = {}
		else
			goTo(a, info.pos)
			brain.goal = "chase"
			-- The Warden nets a target it can see in range.
			if a.hunterType == "Warden" and dist <= Config.Hunter.NetRange and info.kind ~= "object" then
				local look = Vector3.new(info.pos.X, here.Y, info.pos.Z)
				m:PivotTo(CFrame.lookAt(here, look))
				Abilities.use(a)
			end
		end
	else -- investigate
		if dist <= B.SniffDistance + 1.2 then
			-- lean in, sniff, tilt his head, and only then decide
			local seconds = if info.kind == "prop" and info.actor.player then B.SniffSeconds else pauseSecs
			brain.checked[decision.id :: string] = now + seconds
			brain.pauseUntil = now + seconds
			brain.path = {}
			if info.kind == "prop" and info.actor.player then
				brain.visitAt = now + B.VisitAgainSeconds
			end
			a.sniffUntil = now + seconds
			local look = Vector3.new(info.pos.X, here.Y, info.pos.Z)
			if (look - here).Magnitude > 0.1 then
				m:PivotTo(CFrame.lookAt(here, look))
			end
			m:SetAttribute("SniffAt", info.pos)
			m:SetAttribute("SniffFrom", now)
			m:SetAttribute("SniffUntil", a.sniffUntil)
		else
			goTo(a, info.pos)
			brain.goal = "investigate"
		end
	end
end

function Bots.startHunter(a: Actor, at: Vector3)
	a.brain = newBrain()
	if a.model then
		(a.model :: Model):Destroy()
	end
	a.model = Bots.buildHunterRig(a, Vector3.new(at.X, 0, at.Z))
end

-- A sneeze right in his face: he forgets he already checked you and looks again at once.
function Bots.forget(prop: Actor)
	for _, h in Actors.list do
		if h.isBot and h.role == "hunter" and h.brain then
			local brain = brainOf(h)
			brain.checked[prop.id] = nil
			if h.sniffUntil > rt() then
				h.sniffUntil = rt() + 0.7
				brain.pauseUntil = h.sniffUntil
				if h.model then
					h.model:SetAttribute("SniffUntil", h.sniffUntil)
				end
			end
		end
	end
end

-- Nothing here. He turns his back on the toy and thinks about where to look next.
function Bots.turnAway(h: Actor, from: Vector3, seconds: number)
	local m = h.model
	if not h.isBot or not m then
		return
	end
	local here = m:GetPivot().Position
	local off = Vector3.new(here.X - from.X, 0, here.Z - from.Z)
	if off.Magnitude > 0.5 then
		m:PivotTo(CFrame.lookAt(here, here + off))
	end
	local brain = brainOf(h)
	brain.path = {}
	brain.pauseUntil = math.max(brain.pauseUntil, rt() + seconds)
end

function Bots.placeHunter(a: Actor, at: Vector3)
	if a.model then
		(a.model :: Model):PivotTo(CFrame.new(Vector3.new(at.X, 0, at.Z)))
	end
	brainOf(a).path = {}
end

-- Step --------------------------------------------------------------------------

function Bots.step(dt: number)
	local round = Ctx.Round
	if round == nil then
		return
	end
	local now = rt()
	local phase = round.phase
	for _, a in Actors.list do
		if not a.isBot or a.model == nil then
			continue
		end
		local brain = brainOf(a)
		if a.role == "prop" and a.state == "free" and (phase == "Hide" or phase == "Hunt") then
			if a.channel == nil then
				local speed = if now < a.exposedUntil then Config.Prop.ExposedBoostSpeed else B.PropWalkSpeed
				local before = #brain.path
				stepAlong(a, speed, dt)
				if before > 0 and #brain.path == 0 then
					arriveProp(a, now)
				end
			end
			if phase == "Hunt" and now >= brain.nextThink then
				brain.nextThink = now + 0.45 + rng:NextNumber(0, 0.2)
				thinkProp(a, now)
			end
		elseif a.role == "hunter" and phase == "Hunt" then
			if now >= a.stunUntil and now >= brain.pauseUntil then
				local speed = if rookieRound() then B.RookieWalkSpeed else B.WalkSpeed
				if now < a.slowUntil then
					speed = Config.Hunter.WhiffSlowSpeed
				end
				stepAlong(a, speed, dt)
			end
			if now >= brain.nextThink then
				brain.nextThink = now + 0.35
				thinkHunter(a, now)
			end
		end
	end
end

return Bots
