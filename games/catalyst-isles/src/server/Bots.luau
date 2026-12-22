--!strict
-- Bots: kinematic bodies (anchored parts moved on Heartbeat) driven by BotBrain. Bots set up
-- reactions on purpose: a "primer" lays an aura, a "detonator" cashes it in. Bosses share the
-- same body/physics code; their decisions live in Modes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local BotBrain = require(ReplicatedStorage.Shared.Sim.BotBrain)
local Combat = require(script.Parent.Combat)
local World = require(script.Parent.World)

type Combatant = Combat.Combatant
type Arena = World.Arena

export type Brain = {
	focus: string?, -- preferred target id (rookie bots hunt the new player who summoned them)
	target: string?,
	move: Vector3,
	face: Vector3?,
	nextThink: number,
	nextCast: number,
	castInterval: number,
	aggression: number,
	setupBias: number,
	raidFocus: boolean,
	strafe: number,
	flipAt: number,
	wander: Vector3?,
	height: number,
	homeTeam: number,
	rookie: boolean,
	poseUntil: number, -- until then, stands facing poseAt (rivals sparring over the urns)
	poseAt: Vector3?,
}

export type SpawnOptions = {
	name: string?,
	arena: Arena,
	mode: string,
	team: number,
	matchId: string?,
	elements: { string }?,
	level: number?,
	health: number?,
	castInterval: number?,
	aggression: number?,
	rookie: boolean?,
	focus: string?,
	raidFocus: boolean?,
	pos: Vector3?,
}

local Bots = {}
Bots.dangers = {} :: { { arena: Arena, pos: Vector3, radius: number, untilT: number } }
Bots.folder = nil :: Folder?

local rng = Random.new(7)
local counter = 0
local nameIndex = 0

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function folder(): Folder
	local f = Bots.folder
	if f and f.Parent then
		return f
	end
	local nf = Instance.new("Folder")
	nf.Name = "Combatants"
	nf.Parent = Workspace
	Bots.folder = nf
	return nf
end

local function rgb(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

local function piece(
	model: Model,
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	mat: Enum.Material,
	shape: Enum.PartType?
): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = name == "HumanoidRootPart"
	p.CastShadow = name ~= "HumanoidRootPart"
	p.Color = color
	p.Material = mat
	if shape then
		p.Shape = shape
	end
	p.CFrame = offset
	p.Parent = model
	return p
end

-- A stylized mage body: robe, head, hood and two element gauntlets. scale 1 = player size.
function Bots.body(
	name: string,
	bodyColor: Color3,
	left: string,
	right: string,
	scale: number,
	at: Vector3
): (Model, BasePart)
	local m = Instance.new("Model")
	m.Name = name
	local base = CFrame.new(at)
	local s = scale
	local root = piece(m, "HumanoidRootPart", Vector3.new(2, 2, 1) * s, base, bodyColor, Enum.Material.SmoothPlastic)
	root.Transparency = 1
	m.PrimaryPart = root
	piece(m, "Robe", Vector3.new(2.6, 3.4, 1.8) * s, base * CFrame.new(0, -0.9 * s, 0), bodyColor, Enum.Material.Fabric)
	piece(
		m,
		"Chest",
		Vector3.new(2.2, 1.4, 1.5) * s,
		base * CFrame.new(0, 1.1 * s, 0),
		bodyColor:Lerp(Color3.new(1, 1, 1), 0.2),
		Enum.Material.SmoothPlastic
	)
	piece(
		m,
		"Head",
		Vector3.new(1.5, 1.5, 1.5) * s,
		base * CFrame.new(0, 2.4 * s, 0),
		Color3.fromRGB(240, 205, 170),
		Enum.Material.SmoothPlastic,
		Enum.PartType.Ball
	)
	piece(
		m,
		"Hood",
		Vector3.new(1.9, 0.6, 1.9) * s,
		base * CFrame.new(0, 3.1 * s, 0),
		bodyColor:Lerp(Color3.new(0, 0, 0), 0.3),
		Enum.Material.Fabric
	)
	local lc = rgb(Combat.elementColor(left))
	local rc = rgb(Combat.elementColor(right))
	local gl = piece(
		m,
		"GauntletL",
		Vector3.new(1.1, 1.1, 1.1) * s,
		base * CFrame.new(-1.7 * s, 0.4 * s, -0.4 * s),
		lc,
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
	local gr = piece(
		m,
		"GauntletR",
		Vector3.new(1.1, 1.1, 1.1) * s,
		base * CFrame.new(1.7 * s, 0.4 * s, -0.4 * s),
		rc,
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
	for _, g in { gl, gr } do
		local light = Instance.new("PointLight")
		light.Color = g.Color
		light.Range = 6 * s
		light.Brightness = 1.5
		light.Parent = g
	end
	m.Parent = folder()
	return m, root
end

function Bots.recolor(c: Combatant)
	local m = c.model
	if not m then
		return
	end
	local gl = m:FindFirstChild("GauntletL")
	local gr = m:FindFirstChild("GauntletR")
	if gl and gl:IsA("BasePart") and c.elements[1] then
		gl.Color = rgb(Combat.elementColor(c.elements[1]))
	end
	if gr and gr:IsA("BasePart") and c.elements[2] then
		gr.Color = rgb(Combat.elementColor(c.elements[2]))
	end
end

function Bots.newBrain(height: number, team: number): Brain
	return {
		focus = nil,
		poseUntil = 0,
		poseAt = nil,
		target = nil,
		move = Vector3.zero,
		face = nil,
		nextThink = 0,
		nextCast = 0,
		castInterval = Config.Bots.CastInterval,
		aggression = 0.7,
		setupBias = 1,
		raidFocus = false,
		strafe = 1,
		flipAt = 0,
		wander = nil,
		height = height,
		homeTeam = team,
		rookie = false,
	}
end

local PAIRS = {
	{ "Fire", "Frost" },
	{ "Frost", "Storm" },
	{ "Fire", "Wind" },
	{ "Toxic", "Fire" },
	{ "Storm", "Wind" },
	{ "Frost", "Stone" },
}

function Bots.nextName(): string
	nameIndex += 1
	local names = Config.Bots.Names
	return names[(nameIndex - 1) % #names + 1]
end

function Bots.spawn(o: SpawnOptions, now: number): Combatant
	counter += 1
	local elements = o.elements or PAIRS[rng:NextInteger(1, #PAIRS)]
	local hp = o.health or Config.Bots.Health
	local c = Combat.create(`b:{counter}`, o.name or Bots.nextName(), "bot", hp)
	c.elements = table.clone(elements)
	for _, e in elements do
		c.levels[e] = o.level or 1
	end
	c.arena = o.arena
	c.mode = o.mode
	c.team = o.team
	c.matchId = o.matchId
	c.shieldUntil = now + 1
	local bodyColor = if o.team == 1
		then Color3.fromRGB(70, 140, 255)
		elseif o.team == 2 then Color3.fromRGB(255, 90, 90)
		elseif o.rookie then Color3.fromRGB(150, 200, 120)
		else Color3.fromRGB(150, 130, 200)
	local at = o.pos or World.randomPoint(o.arena, rng, 12)
	local model, root = Bots.body(c.name, bodyColor, elements[1], elements[2] or elements[1], 1, at)
	Combat.attach(c, model, root, nil)
	local brain = Bots.newBrain(3, o.team)
	brain.focus = o.focus
	brain.castInterval = o.castInterval or Config.Bots.CastInterval
	brain.aggression = o.aggression or 0.7
	brain.raidFocus = o.raidFocus == true
	brain.rookie = o.rookie == true
	brain.setupBias = if (counter % 2) == 0 then 1.4 else 0.8 -- alternate primers and detonators
	brain.nextCast = now + 1.2 + rng:NextNumber(0, 0.8)
	brain.strafe = if rng:NextNumber() < 0.5 then -1 else 1
	c.brain = brain
	model:SetAttribute("Rookie", o.rookie == true)
	return c
end

function Bots.despawn(c: Combatant)
	Combat.remove(c)
	local m = c.model
	if m then
		m:Destroy()
	end
	c.model = nil
	c.root = nil
end

function Bots.setVisible(c: Combatant, visible: boolean)
	local m = c.model
	if not m then
		return
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			d.LocalTransparencyModifier = if visible then 0 else 1
			d.Transparency = if visible then 0 else 1
		elseif d:IsA("PointLight") then
			d.Enabled = visible
		end
	end
end

local function allyElements(c: Combatant): { string }
	local out = {}
	for _, a in Combat.alliesOf(c) do
		for _, e in a.elements do
			if not table.find(out, e) then
				table.insert(out, e)
			end
		end
	end
	if #out == 0 then
		-- Solo bots prime for their own second gauntlet.
		for _, e in c.elements do
			table.insert(out, e)
		end
	end
	return out
end

local function pickTarget(c: Combatant, p: Vector3, b: Brain): Combatant?
	if b.focus then
		local f = Combat.all[b.focus]
		if f and Combat.hostile(c, f) then
			return f
		end
	end
	local best, bestScore = nil :: Combatant?, math.huge
	for _, e in Combat.enemiesOf(c) do
		local ep = Combat.pos(e)
		if ep then
			local d = flat(ep - p).Magnitude
			if d <= Config.Bots.AggroRange or e.kind == "boss" then
				local score = d
				if e.kind == "boss" then
					score -= if b.raidFocus then 1000 else 25
				end
				if e.kind == "player" and b.rookie then
					score -= 20
				end
				if score < bestScore then
					best, bestScore = e, score
				end
			end
		end
	end
	return best
end

local function think(c: Combatant, now: number)
	local b = c.brain :: Brain
	local p = Combat.pos(c)
	local arena = c.arena
	if not p or not arena or not c.alive then
		b.move = Vector3.zero
		return
	end
	if now >= b.flipAt then
		b.flipAt = now + rng:NextNumber(1.5, 3.2)
		b.strafe = -b.strafe
	end
	local poseAt = b.poseAt
	if poseAt and now < b.poseUntil then
		if c.hp < c.maxHp then
			b.poseUntil = now + 0.5
			b.poseAt = nil
		end
		b.move = Vector3.zero
		b.face = flat(poseAt - p)
		return
	end
	-- Read telegraphs: step out of incoming slams.
	local dodge: Vector3? = nil
	for _, d in Bots.dangers do
		if d.arena == arena and d.untilT > now then
			local off = flat(p - d.pos)
			if off.Magnitude < d.radius + 3 then
				dodge = if off.Magnitude > 0.1 then off.Unit else Vector3.new(1, 0, 0)
			end
		end
	end
	local target = pickTarget(c, p, b)
	b.target = if target then target.id else nil
	if not target then
		local w = b.wander
		if not w or flat(w - p).Magnitude < 6 then
			w = World.randomPoint(arena, rng, 14)
			b.wander = w
		end
		local goal = w :: Vector3
		b.move = flat(goal - p).Unit * 0.6
		b.face = b.move
		return
	end
	local tp = Combat.pos(target) :: Vector3
	local toT = flat(tp - p)
	local dist = toT.Magnitude
	local dir = if dist > 0.1 then toT.Unit else Vector3.new(0, 0, 1)
	b.face = dir
	-- Spell choice from the chemistry tables.
	local ready = {}
	for _, e in c.elements do
		if (c.cooldowns[e] or 0) <= now then
			table.insert(ready, e)
		end
	end
	local element = c.elements[1]
	if #ready > 0 then
		local under = World.tileAt(arena, tp)
		local choice = BotBrain.choose(
			Combat.engine :: any,
			ready,
			target.aura,
			if under then under.surface else "None",
			allyElements(c),
			b.raidFocus or target.kind == "boss",
			b.setupBias
		)
		element = choice.element
	end
	local g = Config.Gauntlets[element]
	local range = g.range
	local want = if g.shape == "Cone" then range * 0.55 else range * 0.7
	if target.kind == "boss" then
		want = math.max(want, 12)
	end
	local move: Vector3
	if dist > want + 4 then
		move = dir
	elseif dist < want * 0.5 then
		move = -dir * 0.8
	else
		move = Vector3.new(-dir.Z, 0, dir.X) * b.strafe * 0.7
	end
	if dodge then
		move = dodge
	end
	b.move = move
	if now >= b.nextCast and dist <= range + 3 and Combat.canAct(c, now) then
		local slot = table.find(c.elements, element) or 1
		local roll = rng:NextNumber()
		if roll <= b.aggression or b.rookie then
			local aim = tp
			if g.shape ~= "Cone" and g.shape ~= "Chain" then
				aim = tp + dir * rng:NextNumber(-2, 2)
			end
			Combat.cast(c, slot, aim, target.id, now)
		end
		b.nextCast = now + b.castInterval * rng:NextNumber(0.8, 1.25)
	end
end

-- Kinematic step for every bot and boss body.
function Bots.step(now: number, dt: number)
	for i = #Bots.dangers, 1, -1 do
		if Bots.dangers[i].untilT <= now then
			table.remove(Bots.dangers, i)
		end
	end
	for _, c in Combat.all do
		if c.kind == "player" then
			continue
		end
		local root = c.root
		local model = c.model
		local arena = c.arena
		local b = c.brain :: Brain?
		if not root or not model or not arena or not b then
			continue
		end
		if c.kind == "bot" and now >= b.nextThink then
			b.nextThink = now + Config.Bots.ThinkInterval
			think(c, now)
		end
		local p = root.Position
		local floor = arena.origin.Y + b.height
		local solid = World.grounded(arena, p)
		local airborne = p.Y > floor + 0.4 or not solid
		-- A knocked-out body still finishes its arc; it only rests once it lands.
		if not c.alive and not airborne and c.push.Magnitude < 1 then
			continue
		end
		if p.Y < World.SeaLevel - 4 then
			continue
		end
		local speed = c.speed
		local walk = if c.alive and not airborne then b.move * speed else Vector3.zero
		local v = walk + c.push
		c.push *= math.exp((if airborne then -0.55 else -4.5) * dt)
		if c.push.Magnitude < 0.5 then
			c.push = Vector3.zero
		end
		c.velY -= Workspace.Gravity * 0.7 * dt
		local y = p.Y + c.velY * dt
		if y <= floor and (solid and p.Y >= floor - 1.5) then
			y = floor
			c.velY = 0
		end
		local np = Vector3.new(p.X + v.X * dt, y, p.Z + v.Z * dt)
		if c.kind == "boss" or not airborne then
			np = World.inBounds(arena, np, 2 + b.height * 0.3)
		elseif y < World.SeaLevel then
			model:PivotTo(CFrame.new(np - Vector3.new(0, 6, 0)))
			c.push = Vector3.zero
			Combat.splash(c, now)
			continue
		end
		if c.kind == "bot" then
			for _, prop in arena.props do
				if prop.alive and prop.kind == "pillar" then
					local off = flat(np - prop.part.Position)
					local r = prop.size.X / 2 + 1.6
					if off.Magnitude < r and off.Magnitude > 0.01 then
						np = Vector3.new(prop.part.Position.X, np.Y, prop.part.Position.Z) + off.Unit * r
					end
				end
			end
		end
		local face = b.face
		local look = if face and face.Magnitude > 0.1 then face.Unit else root.CFrame.LookVector
		model:PivotTo(CFrame.lookAt(np, np + flat(look) + Vector3.new(0, 0, 0.001)))
	end
end

return Bots
