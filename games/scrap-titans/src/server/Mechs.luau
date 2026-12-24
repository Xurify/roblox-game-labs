--!strict
-- Block mechs: one Part per block, star-welded to the Pilot Core. Damage runs
-- through MechGraph; anything no longer connected to the core is sheared off as
-- physics debris and the drive and weapons recompute from what is left.
local Debris = game:GetService("Debris")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Defs = require(ReplicatedStorage.Shared.Defs)
local MechGraph = require(ReplicatedStorage.Shared.Sim.MechGraph)
local Drive = require(ReplicatedStorage.Shared.Sim.Drive)
local Graft = require(ReplicatedStorage.Shared.Sim.Graft)
local Muzzle = require(ReplicatedStorage.Shared.Sim.Muzzle)
local World = require(script.Parent.World)
local FxBus = require(script.Parent.FxBus)

export type Block = Graft.Block

-- A climbing robot has one health number for its hull and one for each limb, however many blocks they have.
export type Fit = {
	cell: number,
	speed: number,
	hull: number,
	limb: { [string]: number }, -- what each socket takes before it tears off
	worn: Graft.Worn,
}
export type Wear = {
	worn: Graft.Worn,
	speed: number,
	limbOf: { [number]: string }, -- block key to the socket it hangs on
	joint: { [string]: number }, -- socket to the block that holds it
	body: { number },
	floor: number, -- the hull never falls below this share; 0 for a fair fight
}

export type Input = { moveX: number, moveZ: number, aim: Vector3?, fire: boolean, boost: boolean }

export type Mech = {
	id: number,
	model: Model,
	root: BasePart,
	rootAtt: Attachment,
	graph: MechGraph.Graph,
	parts: { [number]: BasePart },
	welds: { [number]: WeldConstraint },
	forces: { [number]: VectorForce },
	blocks: { [number]: Block },
	baseColor: { [number]: Color3 },
	cell: number,
	team: number,
	zone: string,
	owner: Player?,
	isBot: boolean,
	isDummy: boolean,
	isBoss: boolean,
	name: string,
	pilot: string,
	alive: boolean,
	input: Input,
	params: Drive.DriveParams,
	driveForce: VectorForce?,
	align: AlignOrientation?,
	yaw: number,
	boostUntil: number,
	boostCharges: number,
	boostRecharge: number,
	nextFire: { [number]: number },
	logicMult: { [number]: number },
	logicAuto: { [number]: boolean },
	nextLogic: number,
	damageMult: number,
	flippedSince: number?,
	stillAt: Vector3, -- where it last made headway while trying to move
	stillSince: number,
	slip: Vector3?, -- way round the scenery it is pressed against
	slipPart: BasePart?,
	slipFor: Vector3, -- the push that needed it
	slipUntil: number,
	spawnedAt: number,
	lastAttacker: Mech?,
	humanHit: Mech?,
	humanHitAt: number,
	meltAt: number?,
	hits: { [number]: number }, -- damage each cell really took
	lostAt: { [number]: number }, -- the order cells came off in
	losses: number,
	lastKey: number?,
	rayParams: RaycastParams,
	tag: any,
	initialPropulsion: number,
	initialWeapons: number,
	wear: Wear?,
	rev: number,
	rush: number?, -- running at somebody at this speed
	soft: number?, -- takes this many times the damage
}

export type SpawnSpec = {
	blocks: { any }, -- Block, or any older blueprint that has x, y, z and id
	name: string,
	pilot: string,
	team: number,
	zone: string,
	owner: Player?,
	isBot: boolean,
	isDummy: boolean?,
	isBoss: boolean?,
	cf: CFrame,
	damageMult: number?,
	fit: Fit?,
	drop: boolean?, -- falls out of the sky on screen
	now: number,
}

local Mechs = {}

Mechs.byId = {} :: { [number]: Mech }
local nextId = 1

-- Hooks wired by the game layer.
Mechs.canDamage = function(_a: Mech?, _b: Mech): boolean
	return true
end
Mechs.onDeath = function(_victim: Mech, _killer: Mech?) end
Mechs.onShear = function(_attacker: Mech, _victim: Mech, _size: number) end
Mechs.onTorn = function(_victim: Mech, _socket: string, _limb: Model) end
Mechs.onHit = function(_attacker: Mech?, _victim: Mech, _amount: number, _broke: boolean) end

-- Collision groups: debris only collides with the world.
pcall(function()
	PhysicsService:RegisterCollisionGroup("Debris")
end)
pcall(function()
	PhysicsService:RegisterCollisionGroup("MechParts")
end)
pcall(function()
	PhysicsService:CollisionGroupSetCollidable("Debris", "MechParts", false)
	PhysicsService:CollisionGroupSetCollidable("Debris", "Debris", false)
end)

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.FilterDescendantsInstances = { World.MechFolder, World.DebrisFolder, World.FxFolder }
groundParams.IgnoreWater = true

local TEAM_COLORS: { [number]: Color3 } = {
	[0] = Color3.fromRGB(230, 230, 230),
	[1] = Color3.fromRGB(70, 160, 255),
	[2] = Color3.fromRGB(255, 80, 80),
	[3] = Color3.fromRGB(255, 170, 40),
}
Mechs.TeamColors = TEAM_COLORS

-- The server only owns plain colliders. Clients dress them (see client/Mech/Rig), so each part carries
-- what a client needs to know: which block it is, its paint and how badly it is hurt.
local function blockPart(b: Block, cell: number, cf: CFrame): BasePart
	local def = Defs.get(b.id)
	local kind = if def then def.kind else "frame"
	local p = Instance.new("Part")
	p.Size = Vector3.one * cell * 0.98 * (b.big or 1)
	p.CFrame = cf
	p.Color = (Defs.look(b.id, b.mut, b.paint))
	p.Transparency = 1
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Name = b.id
	p.CollisionGroup = "MechParts"
	local mutDef = if b.mut then Config.Mutations[b.mut] else nil
	local density = math.clamp((if def then def.mass else 1) * 0.6 * (if mutDef then mutDef.mass else 1), 0.05, 100)
	p.CustomPhysicalProperties = PhysicalProperties.new(density, 0.3, 0.05, 1, 1)
	if kind == "wheel" or kind == "hover" or kind == "leg" or kind == "booster" then
		p.CanCollide = false
	end
	p:SetAttribute("GridX", b.x)
	p:SetAttribute("GridY", b.y)
	p:SetAttribute("GridZ", b.z)
	p:SetAttribute("BlockId", b.id)
	p:SetAttribute("Mut", b.mut)
	p:SetAttribute("Paint", b.paint)
	p:SetAttribute("Big", b.big)
	p:SetAttribute("Seat", if b.px then Vector3.new(b.px, b.py, b.pz) else nil)
	p:SetAttribute("Socket", b.limb)
	return p
end

-- Where a block sits, seen from the pilot core.
local function seat(b: Block, root: MechGraph.Node, cell: number): CFrame
	local x, y, z = Graft.at(b)
	return CFrame.new((x - root.x) * cell, (y - root.y) * cell, (z - root.z) * cell)
end

-- Legs reach far below their block, so shots at the shin need something to hit.
local function shinPart(p: BasePart, id: number, key: number, cell: number)
	local shin = Instance.new("Part")
	shin.Name = "Shin"
	shin.Transparency = 1
	shin.CastShadow = false
	shin.CanCollide = false
	shin.CanTouch = false
	shin.Massless = true
	shin.Size = Vector3.new(cell * 1.1, cell * 2.7, cell * 1.2)
	shin.CFrame = p.CFrame * CFrame.new(0, -cell * 1.6, 0)
	shin.CollisionGroup = "MechParts"
	shin:SetAttribute("MechId", id)
	shin:SetAttribute("Key", key)
	local w = Instance.new("WeldConstraint")
	w.Part0 = p
	w.Part1 = shin
	w.Parent = shin
	shin.Parent = p
end

local function dominantDef(graph: MechGraph.Graph): (number, number)
	local kind = graph.stats.driveKind
	local speed, ride, n = 0, 0, 0
	for _, node in graph.nodes do
		if node.kind == kind then
			local d = Defs.get(node.id)
			if d then
				speed += d.speed or 30
				ride += d.rideHeight or 1
				n += 1
			end
		end
	end
	if n == 0 then
		return 0, 0
	end
	return speed / n, ride / n
end

function Mechs.recompute(m: Mech)
	local s = m.graph.stats
	local speed, ride = dominantDef(m.graph)
	m.params = Drive.params(Config.Drive, {
		thrust = s.thrust,
		mass = s.mass,
		propulsion = s.propulsion,
		propulsionAtStart = math.max(1, m.initialPropulsion),
		driveKind = s.driveKind,
		boosters = s.boosters,
		kindSpeed = speed,
		kindRide = ride * m.cell / Config.Cell,
	})
	local w = m.wear
	if w and m.params.maxSpeed > 0 then
		m.params.maxSpeed, m.params.accel, m.params.turnRate = w.speed, 95, Config.Drive.TurnRate
	end
	m.nextLogic = 0
	local al = m.align
	if al then
		al.MaxAngularVelocity = math.max(1.2, m.params.turnRate)
	end
end

-- 0..1 "health": the lower of core hp and blocks left above the death line.
function Mechs.health(m: Mech): number
	local g = m.graph
	local frac = (g.stats.count - g.initialCount * Config.Match.DeathFraction)
		/ math.max(1, g.initialCount * (1 - Config.Match.DeathFraction))
	local hpFrac = 0
	local rk = g.rootKey
	local root = if rk then g.nodes[rk] else nil
	if root then
		hpFrac = root.hp / root.maxHp
	end
	if m.wear then
		return math.clamp(hpFrac, 0, 1)
	end
	return math.clamp(math.min(frac, hpFrac), 0, 1)
end

local function updateBar(m: Mech)
	m.model:SetAttribute("Health", math.floor(Mechs.health(m) * 100 + 0.5) / 100)
	m.model:SetAttribute("Left", m.graph.stats.count)
end

-- Pools onto the graph: the core carries the hull, each socket's joint carries its limb.
local function fitPools(m: Mech, f: Fit, floor: number)
	local w: Wear = { worn = f.worn, speed = f.speed, limbOf = {}, joint = {}, body = {}, floor = floor }
	local keys: { number } = {}
	for k in m.blocks do
		table.insert(keys, k)
	end
	table.sort(keys)
	for _, k in keys do
		local b, node = m.blocks[k], m.graph.nodes[k]
		if k == m.graph.rootKey then
			node.hp, node.maxHp = f.hull, f.hull
		elseif b.limb then
			w.limbOf[k] = b.limb
			if b.joint then
				w.joint[b.limb] = k
				node.hp = f.limb[b.limb] or 200
				node.maxHp = node.hp
			end
		else
			table.insert(w.body, k)
		end
	end
	-- Plates fall in a scattered order, the same every time.
	table.sort(w.body, function(a: number, b: number): boolean
		return (a * 7919) % 1009 < (b * 7919) % 1009
	end)
	m.wear = w
end

-- What the pools look like: the hull sheds its plates one after another, a limb only scorches.
local function showPools(m: Mech)
	local w, g = m.wear, m.graph
	local root = if g.rootKey then g.nodes[g.rootKey] else nil
	if w == nil or root == nil then
		return
	end
	local function set(k: number, hp: number)
		local p = m.parts[k]
		if p then
			p:SetAttribute("Hp", math.floor(math.clamp(hp, 0, 1) * 20 + 0.5) / 20)
		end
	end
	local frac = root.hp / root.maxHp
	set(g.rootKey :: number, frac)
	for i, k in w.body do
		local at = (i - 0.5) / #w.body * 0.85
		set(k, if frac > at then 0.5 + math.min(0.5, (frac - at) * 1.6) else 0.3)
	end
	for k, s in w.limbOf do
		local joint = g.nodes[w.joint[s] or 0]
		if joint then
			set(k, 0.5 + 0.5 * joint.hp / joint.maxHp)
		end
	end
end

-- 0 to 1: how firmly a limb still hangs on.
function Mechs.limbLeft(m: Mech, socket: string): number
	local w = m.wear
	local node = if w then m.graph.nodes[w.joint[socket] or 0] else nil
	return if node then node.hp / node.maxHp else 0
end

function Mechs.spawn(spec: SpawnSpec): Mech?
	local graph = MechGraph.build(spec.blocks, Defs.node)
	local rootKey = graph.rootKey
	if rootKey == nil then
		return nil
	end
	local rootNode = graph.nodes[rootKey]
	local fit = spec.fit
	local cell = if spec.isBoss then Config.BossCell elseif fit then fit.cell else Config.Cell
	local minY = math.huge
	for _, b in spec.blocks do
		minY = math.min(minY, b.y)
	end
	local _, ride = dominantDef(graph)
	if not spec.isBoss then
		ride *= cell / Config.Cell
	end
	local lift = (rootNode.y - minY) * cell + cell / 2 + ride + 0.3
	local rootCf = spec.cf * CFrame.new(0, lift, 0)
	local id = nextId
	nextId += 1
	local model = Instance.new("Model")
	model.Name = "Mech" .. id
	local parts: { [number]: BasePart } = {}
	local welds: { [number]: WeldConstraint } = {}
	local blocks: { [number]: Block } = {}
	local baseColor: { [number]: Color3 } = {}
	local rootPart: BasePart? = nil
	for _, b in spec.blocks do
		local k = MechGraph.key(b.x, b.y, b.z)
		if graph.nodes[k] and parts[k] == nil then
			local p = blockPart(b, cell, rootCf * seat(b, rootNode, cell))
			p:SetAttribute("MechId", id)
			p:SetAttribute("Key", k)
			parts[k] = p
			blocks[k] = b
			baseColor[k] = p.Color
			if b.id == "leg" then
				shinPart(p, id, k, cell)
			end
			if k == rootKey then
				rootPart = p
			end
		end
	end
	if rootPart == nil then
		model:Destroy()
		return nil
	end
	local root = rootPart :: BasePart
	root.Name = "Core"
	for k, p in parts do
		if k ~= rootKey then
			if spec.isBoss then
				p.Anchored = true
			else
				local w = Instance.new("WeldConstraint")
				w.Part0 = root
				w.Part1 = p
				w.Parent = p
				welds[k] = w
			end
		end
		p.Parent = model
	end
	model.PrimaryPart = root
	local count = 0
	for _ in parts do
		count += 1
	end
	model:SetAttribute("Id", id)
	model:SetAttribute("Blocks", count)
	model:SetAttribute("Left", count)
	model:SetAttribute("Kit", spec.name)
	model:SetAttribute("Pilot", spec.pilot)
	model:SetAttribute("Team", spec.team)
	model:SetAttribute("Bot", spec.isBot)
	model:SetAttribute("Dummy", spec.isDummy == true)
	model:SetAttribute("Boss", spec.isBoss == true)
	model:SetAttribute("Owner", if spec.owner then spec.owner.UserId else 0)
	model:SetAttribute("Cell", cell)
	model:SetAttribute("Health", 1)
	model:SetAttribute("Climb", fit ~= nil)
	model:SetAttribute("Drop", spec.drop == true)
	local rootAtt = Instance.new("Attachment")
	rootAtt.Name = "RootAtt"
	rootAtt.Parent = root
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { model, World.DebrisFolder, World.FxFolder }
	rp.IgnoreWater = true
	local _, yaw0 = spec.cf:ToOrientation()
	local m: Mech = {
		id = id,
		model = model,
		root = root,
		rootAtt = rootAtt,
		graph = graph,
		parts = parts,
		welds = welds,
		forces = {},
		blocks = blocks,
		baseColor = baseColor,
		cell = cell,
		team = spec.team,
		zone = spec.zone,
		owner = spec.owner,
		isBot = spec.isBot,
		isDummy = spec.isDummy == true,
		isBoss = spec.isBoss == true,
		name = spec.name,
		pilot = spec.pilot,
		alive = true,
		input = { moveX = 0, moveZ = 0, aim = nil, fire = false, boost = false },
		params = {
			maxSpeed = 0,
			accel = 0,
			turnRate = 1,
			rideHeight = 1,
			strafe = false,
			boostCharges = 0,
			gait = 0,
		},
		driveForce = nil,
		align = nil,
		yaw = yaw0,
		boostUntil = 0,
		boostCharges = 1,
		boostRecharge = 0,
		nextFire = {},
		logicMult = {},
		logicAuto = {},
		nextLogic = 0,
		damageMult = spec.damageMult or 1,
		flippedSince = nil,
		stillAt = spec.cf.Position,
		stillSince = spec.now,
		slip = nil,
		slipPart = nil,
		slipFor = Vector3.zero,
		slipUntil = 0,
		spawnedAt = spec.now,
		lastAttacker = nil,
		humanHit = nil,
		hits = {},
		lostAt = {},
		losses = 0,
		lastKey = nil,
		humanHitAt = -100,
		meltAt = nil,
		rayParams = rp,
		tag = nil,
		initialPropulsion = graph.stats.propulsion,
		initialWeapons = #graph.stats.weapons,
		wear = nil,
		rev = 0,
	}
	if fit then
		fitPools(m, fit, 0)
	end
	-- Stagger first shots so volleys do not sync up.
	for i, k in graph.stats.weapons do
		m.nextFire[k] = spec.now + 0.6 + (i % 4) * 0.07
	end
	if spec.isBoss or spec.isDummy then
		root.Anchored = true
	else
		for k, node in graph.nodes do
			if node.kind == "wheel" or node.kind == "hover" or node.kind == "leg" then
				local p = parts[k]
				local att = Instance.new("Attachment")
				att.Name = "Susp"
				att.Parent = p
				local vf = Instance.new("VectorForce")
				vf.Name = "Susp"
				vf.Attachment0 = att
				vf.RelativeTo = Enum.ActuatorRelativeTo.World
				vf.ApplyAtCenterOfMass = false
				vf.Force = Vector3.zero
				vf.Parent = p
				m.forces[k] = vf
			end
		end
		local df = Instance.new("VectorForce")
		df.Name = "Drive"
		df.Attachment0 = rootAtt
		df.RelativeTo = Enum.ActuatorRelativeTo.World
		df.ApplyAtCenterOfMass = true
		df.Force = Vector3.zero
		df.Parent = root
		m.driveForce = df
		local al = Instance.new("AlignOrientation")
		al.Name = "Upright"
		al.Mode = Enum.OrientationAlignmentMode.OneAttachment
		al.Attachment0 = rootAtt
		al.Responsiveness = 22
		al.MaxTorque = 1e9
		al.CFrame = CFrame.fromOrientation(0, m.yaw, 0)
		al.Parent = root
		m.align = al
	end
	Mechs.recompute(m)
	m.boostCharges = math.max(1, m.params.boostCharges)
	model.Parent = World.MechFolder
	if not root.Anchored then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
	Mechs.byId[id] = m
	return m
end

-- Rebuilds a climbing robot where it stands: same machine, same speed and aim, a new set of parts and maybe a
-- new size. `repair` makes it whole; without it every pool keeps its share.
function Mechs.regraft(m: Mech, blocks: { Block }, f: Fit, repair: boolean, now: number)
	local old, rootKey = m.wear, m.graph.rootKey
	if old == nil or rootKey == nil or not m.alive then
		return
	end
	local root = m.root
	local hull = Mechs.health(m)
	local left: { [string]: number } = {}
	for s in old.joint do
		left[s] = Mechs.limbLeft(m, s)
	end
	local count = 0
	local graph = MechGraph.build(blocks :: any, Defs.node)
	for _ in graph.nodes do
		count += 1
	end
	-- The client keeps the old shell until all `Blocks` parts of this `Rev` are there.
	m.rev += 1
	m.model:SetAttribute("Blocks", count)
	m.model:SetAttribute("Cell", f.cell)
	m.model:SetAttribute("Rev", m.rev)
	local vel, spin, cf = root.AssemblyLinearVelocity, root.AssemblyAngularVelocity, root.CFrame
	for k, p in m.parts do
		if k ~= rootKey then
			p:Destroy()
		end
	end
	table.clear(m.forces)
	table.clear(m.welds)
	-- Legs grow downwards, so the core rises by as much as they gain.
	local rootNode = graph.nodes[rootKey]
	local grown = (rootNode.y + 0.5 + 5.5 / Config.Cell) * (f.cell - m.cell)
	cf += Vector3.new(0, grown, 0)
	m.cell = f.cell
	m.graph = graph
	m.parts, m.blocks, m.baseColor = { [rootKey] = root }, {}, {}
	root.Size = Vector3.one * f.cell * 0.98
	root.CFrame = cf
	root:SetAttribute("Rev", m.rev)
	for _, b in blocks do
		local k = MechGraph.key(b.x, b.y, b.z)
		m.blocks[k] = b
		if k ~= rootKey then
			local p = blockPart(b, f.cell, cf * seat(b, rootNode, f.cell))
			p:SetAttribute("MechId", m.id)
			p:SetAttribute("Key", k)
			p:SetAttribute("Rev", m.rev)
			m.parts[k] = p
			if b.id == "leg" then
				shinPart(p, m.id, k, f.cell)
			end
			local bond = Instance.new("WeldConstraint")
			bond.Part0 = root
			bond.Part1 = p
			bond.Parent = p
			m.welds[k] = bond
			p.Parent = m.model
			if b.id == "leg" then
				local att = Instance.new("Attachment")
				att.Name = "Susp"
				att.Parent = p
				local vf = Instance.new("VectorForce")
				vf.Name = "Susp"
				vf.Attachment0 = att
				vf.RelativeTo = Enum.ActuatorRelativeTo.World
				vf.ApplyAtCenterOfMass = false
				vf.Force = Vector3.zero
				vf.Parent = p
				m.forces[k] = vf
			end
		end
		m.baseColor[k] = m.parts[k].Color
	end
	fitPools(m, f, old.floor)
	if not repair then
		graph.nodes[rootKey].hp *= hull
		local wear = m.wear
		for s, frac in left do
			local node = if wear then graph.nodes[wear.joint[s] or 0] else nil
			if node then
				node.hp *= math.max(0.05, frac)
			end
		end
	end
	for i, k in graph.stats.weapons do
		m.nextFire[k] = math.max(m.nextFire[k] or 0, now + 0.1 + (i % 5) * 0.09)
	end
	m.initialPropulsion = graph.stats.propulsion
	m.initialWeapons = #graph.stats.weapons
	Mechs.recompute(m)
	root.AssemblyLinearVelocity = vel
	root.AssemblyAngularVelocity = spin
	showPools(m)
	updateBar(m)
end

function Mechs.fromPart(part: Instance?): (Mech?, number?)
	if part == nil then
		return nil, nil
	end
	local id = part:GetAttribute("MechId")
	local key = part:GetAttribute("Key")
	if typeof(id) ~= "number" or typeof(key) ~= "number" then
		return nil, nil
	end
	return Mechs.byId[id], key
end

local function clearForces(m: Mech, k: number)
	local vf = m.forces[k]
	if vf then
		vf:Destroy()
		m.forces[k] = nil
	end
end

local function trimDebris()
	local kids = World.DebrisFolder:GetChildren()
	local over = #kids - 60
	-- Loose scraps go first. A limb is a weapon: it stays until its own timer ends, and one in a
	-- magnet hand is never taken away.
	for _, c in kids do
		if over <= 0 then
			break
		end
		if c:GetAttribute("Limb") == nil then
			c:Destroy()
			over -= 1
		end
	end
end

local rng = Random.new()

-- Sheds detached blocks as tumbling physics chunks.
local function shed(m: Mech, detached: { number }, fromPos: Vector3?)
	if #detached == 0 then
		return
	end
	local rootVel = if m.root.Anchored then Vector3.zero else m.root.AssemblyLinearVelocity
	for _, chunk in MechGraph.chunks(detached) do
		local first: BasePart? = nil
		local cm = Instance.new("Model")
		cm.Name = "Chunk"
		cm:SetAttribute("Zone", m.zone)
		-- In the world before the parts move over: a trip through nil reaches clients as delete and recreate,
		-- and the moulded shells they hang on these parts would vanish with them.
		cm.Parent = World.DebrisFolder
		local sum = Vector3.zero
		local n = 0
		for _, k in chunk do
			local p = m.parts[k]
			if p then
				local w = m.welds[k]
				if w then
					w:Destroy()
					m.welds[k] = nil
				end
				clearForces(m, k)
				m.parts[k] = nil
				p:SetAttribute("MechId", nil)
				p.CollisionGroup = "Debris"
				p.CanQuery = false
				local shin = p:FindFirstChild("Shin")
				if shin then
					shin:Destroy()
				end
				p.Parent = cm
				sum += p.Position
				n += 1
				local f = first
				if f == nil then
					first = p
				else
					local nw = Instance.new("WeldConstraint")
					nw.Part0 = f
					nw.Part1 = p
					nw.Parent = p
				end
			end
		end
		local f = first
		if f and n > 0 then
			-- Whole limbs lie around long enough to be picked up and swung.
			local socket = if m.wear then m.wear.limbOf[chunk[1]] else nil
			local worn = if m.wear and socket then m.wear.worn[socket] else nil
			local limb = (n >= 3 or worn ~= nil) and not m.isBoss
			cm.PrimaryPart = f
			if limb then
				cm:SetAttribute("Limb", n)
				cm:SetAttribute("Loose", os.clock())
				cm:SetAttribute("Of", m.id)
			end
			if worn then
				-- What it is goes with it, so whoever takes it gets the whole part.
				for key, value in worn :: any do
					cm:SetAttribute("P_" .. key, value)
				end
				cm:SetAttribute("Cell", m.cell)
				cm:SetAttribute("Stay", true)
				for _, k in chunk do
					m.blocks[k] = nil
				end
			end
			for _, d in cm:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = false
					if worn then
						d:SetAttribute("Hp", 1)
					end
				end
			end
			local center = sum / n
			local away = center - (fromPos or m.root.Position)
			away = Vector3.new(away.X, 0, away.Z)
			if away.Magnitude < 0.01 then
				away = Vector3.new(1, 0, 0)
			end
			local kick = if m.isBoss then 14 else 22
			f.AssemblyLinearVelocity = rootVel + away.Unit * kick + Vector3.new(0, 26, 0)
			f.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-3, 3), rng:NextNumber(-3, 3), rng:NextNumber(-3, 3))
			local taker = m.lastAttacker
			if worn and taker and taker.owner then
				-- A prize flies towards the one who tore it off.
				local to = taker.root.Position - center
				local flat = Vector3.new(to.X, 0, to.Z)
				if flat.Magnitude > 1 then
					f.AssemblyLinearVelocity = flat.Unit * math.clamp(flat.Magnitude * 0.42, 8, 34)
						+ Vector3.new(0, 46, 0)
				end
			end
			-- A limb in a fist, in the air or freshly dropped is still in play.
			local function expire()
				local keep = cm:GetAttribute("Keep")
				if
					cm:GetAttribute("HeldBy") ~= nil
					or cm:GetAttribute("Flying") ~= nil
					or cm:GetAttribute("Stay") == true
					or (typeof(keep) == "number" and keep > os.clock())
				then
					task.delay(3, expire)
				else
					cm:Destroy()
				end
			end
			task.delay(if limb then 16 else 6, expire)
			FxBus.emit({ "shed", center, n, m.id })
			local a = m.lastAttacker
			if a and a.owner and limb and m.alive then
				FxBus.to(a.owner, { "shear", center, n, m.id })
				Mechs.onShear(a, m, n)
			end
			if socket and worn and m.wear then
				m.wear.worn = Graft.lose(m.wear.worn, socket)
				if m.alive then
					Mechs.onTorn(m, socket, cm)
				end
			end
		else
			cm:Destroy()
		end
	end
	trimDebris()
end

function Mechs.kill(m: Mech, killer: Mech?)
	if not m.alive then
		return
	end
	m.alive = false
	local pos = m.root.Position
	FxBus.emit({ "boom", pos, m.cell * (if m.isBoss then 10 else 4) })
	-- Wreck: a few loose pieces fly, the rest stays welded as one hulk.
	local loose: { number } = {}
	local w = m.wear
	if w then
		-- Everything taken from someone else comes off whole and stays on the ground.
		for s, part in table.clone(w.worn) do
			if part.rung > 0 then
				local whole: { number } = {}
				for k, of in w.limbOf do
					if of == s and k ~= w.joint[s] and m.parts[k] then
						table.insert(whole, k)
					end
				end
				shed(m, whole, pos)
			end
		end
	end
	for k in m.parts do
		if k ~= m.graph.rootKey and rng:NextNumber() < 0.3 and not (w and w.limbOf[k]) then
			table.insert(loose, k)
		end
	end
	shed(m, loose, pos)
	for k in m.forces do
		clearForces(m, k)
	end
	if m.driveForce then
		m.driveForce:Destroy()
		m.driveForce = nil
	end
	if m.align then
		m.align:Destroy()
		m.align = nil
	end
	for _, d in m.model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = "Debris"
			d.CanQuery = false
			d.Anchored = false
			d:SetAttribute("MechId", nil)
			if d:GetAttribute("BlockId") then
				d:SetAttribute("Hp", 0.2)
			end
		end
	end
	if m.isBoss then
		-- Boss parts were anchored without welds: weld what is left so it topples as one.
		for _, p in m.parts do
			if p ~= m.root then
				local bond = Instance.new("WeldConstraint")
				bond.Part0 = m.root
				bond.Part1 = p
				bond.Parent = p
			end
		end
	end
	m.model:SetAttribute("Zone", m.zone)
	m.model.Parent = World.DebrisFolder
	m.root.AssemblyLinearVelocity += Vector3.new(0, if m.isBoss then 10 else 30, 0)
	m.root.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2))
	Debris:AddItem(m.model, 5)
	Mechs.byId[m.id] = nil
	Mechs.onDeath(m, killer)
end

function Mechs.remove(m: Mech)
	m.alive = false
	Mechs.byId[m.id] = nil
	m.model:Destroy()
end

-- Applies damage to one block. Returns true if the block broke.
function Mechs.damage(m: Mech, key: number, amount: number, attacker: Mech?, hitPos: Vector3?): boolean
	if not m.alive then
		return false
	end
	local w = m.wear
	if w then
		key = w.joint[w.limbOf[key] or ""] or m.graph.rootKey or key
	end
	local node = m.graph.nodes[key]
	if node == nil then
		return false
	end
	if w and w.floor > 0 and key == m.graph.rootKey then
		amount = math.min(amount, math.max(0, node.hp - node.maxHp * w.floor))
	end
	if attacker then
		m.lastAttacker = attacker
		if attacker.owner then
			m.humanHit = attacker
			m.humanHitAt = os.clock()
		end
	end
	amount *= m.soft or 1
	m.hits[key] = (m.hits[key] or 0) + math.clamp(amount, 0, math.max(0, node.hp))
	m.lastKey = key
	local broke, detached = MechGraph.damage(m.graph, key, amount)
	if broke then
		m.losses += 1
		m.lostAt[key] = m.losses
		-- The blow that kills drops everything at once. That is the wreck, not a limb coming off.
		if m.graph.rootKey ~= nil then
			for _, k in detached do
				m.lostAt[k] = m.losses
			end
		end
	end
	Mechs.onHit(attacker, m, amount, broke)
	local p = m.parts[key]
	if broke then
		if p then
			FxBus.emit({ "pop", p.Position, p.Color, m.cell })
			clearForces(m, key)
			local bond = m.welds[key]
			if bond then
				bond:Destroy()
				m.welds[key] = nil
			end
			m.parts[key] = nil
			if p ~= m.root then
				p:Destroy()
			end
		end
		shed(m, detached, hitPos)
		Mechs.recompute(m)
	elseif w then
		showPools(m)
	elseif p then
		local frac = math.clamp(node.hp / node.maxHp, 0, 1)
		p:SetAttribute("Hp", math.floor(frac * 20) / 20)
	end
	updateBar(m)
	if m.graph.rootKey == nil or w == nil and MechGraph.isDead(m.graph, Config.Match.DeathFraction) then
		Mechs.kill(m, attacker)
	end
	return broke
end

function Mechs.nearestKey(m: Mech, pos: Vector3): (number?, number)
	local bestKey: number? = nil
	local bestD = math.huge
	for k, p in m.parts do
		local d = (p.Position - pos).Magnitude
		if d < bestD then
			bestD = d
			bestKey = k
		end
	end
	return bestKey, bestD
end

-- Damage every block within `radius` cells of the block nearest to `pos`.
-- Returns the total damage dealt.
function Mechs.splash(m: Mech, pos: Vector3, radius: number, amount: number, attacker: Mech?): number
	local center, dist = Mechs.nearestKey(m, pos)
	if center == nil or dist > (radius + 1.5) * m.cell then
		return 0
	end
	local total = 0
	local w = m.wear
	if w then
		-- One blast, one bite out of the nearest pool and half of one out of the hull or the nearest limb.
		local first = w.limbOf[center]
		Mechs.damage(m, center, amount, attacker, pos)
		total = amount
		local other = if first then m.graph.rootKey else nil
		if first == nil then
			local gap = (radius + 1.5) * m.cell
			for k in w.limbOf do
				local p = m.parts[k]
				if p and (p.Position - pos).Magnitude < gap then
					other, gap = k, (p.Position - pos).Magnitude
				end
			end
		end
		if other and m.alive then
			Mechs.damage(m, other, amount * 0.5, attacker, pos)
			total += amount * 0.5
		end
		return total
	end
	for _, k in MechGraph.within(m.graph, center, radius) do
		if not m.alive then
			break
		end
		local p = m.parts[k]
		if m.graph.nodes[k] and p then
			local falloff = 1 - math.clamp((p.Position - pos).Magnitude / ((radius + 1) * m.cell), 0, 0.7)
			Mechs.damage(m, k, amount * falloff, attacker, pos)
			total += amount * falloff
		end
	end
	return total
end

function Mechs.setInput(m: Mech, moveX: number, moveZ: number, aim: Vector3?, fire: boolean, boost: boolean)
	local mag = math.sqrt(moveX * moveX + moveZ * moveZ)
	if mag > 1 then
		moveX /= mag
		moveZ /= mag
	end
	m.input.moveX = moveX
	m.input.moveZ = moveZ
	m.input.aim = aim
	m.input.fire = fire
	if boost then
		m.input.boost = true
	end
end

function Mechs.nearestEnemy(m: Mech, range: number): Mech?
	local best: Mech? = nil
	local bestD = range
	local pos = m.root.Position
	for _, o in Mechs.byId do
		if o ~= m and o.alive and Mechs.canDamage(m, o) then
			local d = (o.root.Position - pos).Magnitude
			if d < bestD then
				bestD = d
				best = o
			end
		end
	end
	return best
end

local function report(m: Mech, victim: Mech, pos: Vector3, amount: number, broke: boolean, from: Vector3)
	local o = m.owner
	if o then
		FxBus.to(o, { "hm", pos, math.floor(amount + 0.5), broke, victim.id })
	end
	local vo = victim.owner
	if vo then
		FxBus.to(vo, { "hurt", from, math.floor(amount + 0.5) })
	end
end

-- One aimed shot from `m` at one block, for a moment the match has to be sure of.
function Mechs.snipe(m: Mech, victim: Mech, key: number, amount: number)
	local part = victim.parts[key]
	if part == nil then
		return
	end
	local origin, pos = m.root.Position + Vector3.new(0, m.cell, 0), part.Position
	FxBus.emit({ "tr", origin, pos, Color3.fromRGB(255, 210, 90), 0.25, m.id, 0, "blaster" })
	local broke = Mechs.damage(victim, key, amount, m, origin)
	report(m, victim, pos, amount, broke, origin)
end

-- Where a worn gun is drawn: the end of its barrel, and the point on the same line where the barrel starts.
local function barrel(m: Mech, key: number, part: BasePart, aim: Vector3?): (Vector3, Vector3?)
	local b = m.blocks[key]
	if b == nil or b.limb == nil then
		return (part.CFrame * CFrame.new(0, 0, -m.cell * 0.9)).Position, nil
	end
	local k = m.cell / 2
	local arm = b.limb == "armR" or b.limb == "armL"
	local tip = Muzzle.tip(b.id, b.paint, b.big, b.x, b.y - 2, b.z, arm, m.owner ~= nil)
	local rest: Vector3 = (m.root.CFrame:PointToObjectSpace(part.Position)) / k
	if b.limb == "back" and b.y == 4 and m.owner then
		rest -= Vector3.new(0, 1.7 * (b.big or 1), 0) -- the second pair on your back is drawn as part of the first
	end
	local from: Muzzle.Spot = { x = rest.X + tip.x, y = rest.Y + tip.y, z = rest.Z }
	local to: Muzzle.Spot = { x = from.x, y = from.y, z = rest.Z + tip.z }
	if arm and aim then
		local d = aim - m.root.Position
		local pitch = math.atan2(d.Y, Vector3.new(d.X, 0, d.Z).Magnitude)
		from = Muzzle.swing(from, pitch)
		to = Muzzle.swing(to, pitch)
	end
	local function world(p: Muzzle.Spot): Vector3
		return (m.root.CFrame:PointToWorldSpace(Vector3.new(p.x, p.y, p.z) * k))
	end
	return world(to), world(from)
end

local function hitscan(
	m: Mech,
	key: number,
	origin: Vector3,
	target: Vector3,
	def: Config.BlockDef,
	mutDmg: number,
	breech: Vector3?
)
	local range = def.range or 200
	local dir = target - origin
	if dir.Magnitude < 0.1 then
		return
	end
	dir = dir.Unit
	local spread = math.rad(def.spread or 0)
	if spread > 0 then
		local cf = CFrame.lookAt(Vector3.zero, dir)
			* CFrame.Angles(rng:NextNumber(-spread, spread), rng:NextNumber(-spread, spread), 0)
		dir = cf.LookVector
	end
	-- Somebody who stands closer than the end of the barrel is hit as well.
	local result = if breech then workspace:Raycast(breech, origin - breech, m.rayParams) else nil
	result = result or workspace:Raycast(origin, dir * range, m.rayParams)
	local hitPos = if result then result.Position else origin + dir * range
	local isRail = def.id == "rail"
	FxBus.emit({
		"tr",
		origin,
		hitPos,
		if isRail then Color3.fromRGB(120, 220, 255) else Color3.fromRGB(255, 210, 90),
		if isRail then 0.6 else 0.25,
		m.id,
		key,
		def.id,
	})
	if result then
		local victim, struck = Mechs.fromPart(result.Instance)
		if victim and struck and victim.alive and Mechs.canDamage(m, victim) then
			local amount = (def.dmg or 10) * mutDmg * m.damageMult
			local broke = Mechs.damage(victim, struck, amount, m, hitPos)
			report(m, victim, hitPos, amount, broke, origin)
		else
			FxBus.emit({ "spark", hitPos })
		end
	end
end

local function lob(m: Mech, key: number, origin: Vector3, aim: Vector3, def: Config.BlockDef, mutDmg: number)
	local flat = Vector3.new(aim.X - origin.X, 0, aim.Z - origin.Z)
	local range = def.range or 180
	local target = aim
	if flat.Magnitude > range then
		local p = origin + flat.Unit * range
		local down = workspace:Raycast(p + Vector3.new(0, 60, 0), Vector3.new(0, -160, 0), m.rayParams)
		target = if down then down.Position else Vector3.new(p.X, 0, p.Z)
	end
	local flight = 0.55 + math.min(flat.Magnitude, range) / 240
	FxBus.emit({ "lob", origin, target, flight, m.id, key })
	local radius = def.splash or 2
	local amount = (def.dmg or 40) * mutDmg * m.damageMult
	task.delay(flight, function()
		FxBus.emit({ "boom", target, radius * m.cell * 2.2, m.id })
		for _, v in Mechs.byId do
			if
				v.alive
				and Mechs.canDamage(m, v)
				and (v.root.Position - target).Magnitude < 30 * v.cell / Config.Cell
			then
				local dealt = Mechs.splash(v, target, radius, amount, m)
				if dealt > 0 then
					report(m, v, target, dealt, false, origin)
				end
			end
		end
	end)
end

local function arc(m: Mech, key: number, origin: Vector3, def: Config.BlockDef, mutDmg: number): boolean
	local range = (def.range or 70) * math.max(1, m.cell / Config.Cell)
	local first = Mechs.nearestEnemy(m, range)
	if first == nil then
		return false
	end
	local amount = (def.dmg or 20) * mutDmg * m.damageMult
	local victims: { Mech } = { first }
	for _, o in Mechs.byId do
		if
			o ~= first
			and o.alive
			and Mechs.canDamage(m, o)
			and (o.root.Position - first.root.Position).Magnitude < 30
		then
			table.insert(victims, o)
			break
		end
	end
	local from = origin
	for i, v in victims do
		local bk = Mechs.nearestKey(v, from)
		if bk then
			local p = v.parts[bk]
			local pos = p.Position
			FxBus.emit({ "zap", from, pos, if i == 1 then m.id else 0, key })
			local dealt = amount * (if i == 1 then 1 else 0.6)
			local broke = Mechs.damage(v, bk, dealt, m, pos)
			report(m, v, pos, dealt, broke, origin)
			from = pos
		end
	end
	return true
end

local function refreshLogic(m: Mech, now: number)
	local stats = m.graph.stats
	if now < m.nextLogic then
		return
	end
	m.nextLogic = now + 0.25
	if #stats.logic == 0 then
		m.logicMult, m.logicAuto = {}, {}
		return
	end
	local ws: { Drive.Cellish } = {}
	for _, k in stats.weapons do
		local n = m.graph.nodes[k]
		if n then
			table.insert(ws, { key = k, x = n.x, y = n.y, z = n.z, id = n.id })
		end
	end
	local ls: { Drive.Cellish } = {}
	for _, k in stats.logic do
		local n = m.graph.nodes[k]
		if n then
			table.insert(ls, { key = k, x = n.x, y = n.y, z = n.z, id = n.id })
		end
	end
	m.logicMult, m.logicAuto = Drive.logic(Config.Logic, now, ws, ls)
end

-- True while a Pulse Clock is overdriving at least one weapon (for client FX).
function Mechs.overdriven(m: Mech): boolean
	for _, v in m.logicMult do
		if v > 1 then
			return true
		end
	end
	return false
end

local function fireWeapons(m: Mech, now: number)
	refreshLogic(m, now)
	local autoTarget: Mech? = nil
	local autoChecked = false
	for _, k in m.graph.stats.weapons do
		local node = m.graph.nodes[k]
		local part = m.parts[k]
		if node and part and now >= (m.nextFire[k] or 0) then
			local def = Defs.get(node.id)
			if def and def.kind == "weapon" then
				local firing = m.input.fire
				local aim = m.input.aim
				if not firing and m.logicAuto[k] then
					if not autoChecked then
						autoChecked = true
						autoTarget = Mechs.nearestEnemy(m, Config.Logic.SensorRange)
					end
					local t = autoTarget
					if t then
						firing = true
						aim = t.root.Position
					end
				end
				if firing then
					local mut = if node.mut then Config.Mutations[node.mut] else nil
					local rate = (if mut then mut.fireRate else 1) * (m.logicMult[k] or 1)
					local mutDmg = (if mut then mut.dmg else 1) * (m.blocks[k].power or 1)
					local origin, breech = barrel(m, k, part, aim)
					local fired = false
					if def.id == "arc" then
						fired = arc(m, k, origin, def, mutDmg)
					elseif aim then
						fired = true
						if def.id == "mortar" then
							lob(m, k, origin, aim, def, mutDmg)
						else
							hitscan(m, k, origin, aim, def, mutDmg, breech)
						end
					end
					if fired then
						m.nextFire[k] = now + (def.cooldown or 0.5) / rate
					else
						m.nextFire[k] = now + 0.2
					end
				end
			end
		end
	end
end

-- Pressed against scenery for a second: the way round it, along the face it leans on and a little outwards.
local slipParams = OverlapParams.new()
slipParams.FilterType = Enum.RaycastFilterType.Include
slipParams.FilterDescendantsInstances = { World.MapFolder }
local function wayRound(m: Mech, push: Vector3): (Vector3?, BasePart?)
	local pos = m.root.Position
	local best: BasePart? = nil
	local gap, out = math.huge, Vector3.zero
	for _, p in workspace:GetPartBoundsInRadius(pos + push * m.cell * 2, m.cell * 5, slipParams) do
		if
			p.CanCollide
			and p.Size.Y > 1.5
			and p.Position.Y + p.Size.Y / 2 > pos.Y - m.cell * 5
			and p.Size.X * p.Size.Z < 6000
		then
			local l = p.CFrame:PointToObjectSpace(pos)
			local h = p.Size / 2
			local near = Vector3.new(math.clamp(l.X, -h.X, h.X), math.clamp(l.Y, -h.Y, h.Y), math.clamp(l.Z, -h.Z, h.Z))
			local d = pos - p.CFrame:PointToWorldSpace(near)
			d = Vector3.new(d.X, 0, d.Z)
			if d.Magnitude > 0.01 and d.Magnitude < gap and d:Dot(push) < 0 then
				best, gap, out = p, d.Magnitude, d.Unit
			end
		end
	end
	if best == nil then
		return nil, nil
	end
	local along = Vector3.new(-out.Z, 0, out.X)
	local lean = along:Dot(push)
	if math.abs(lean) < 0.25 then
		lean = along:Dot(pos - best.Position) -- head-on: the nearer corner
	end
	return (along * (if lean < 0 then -1 else 1) + out * 0.3).Unit, best
end

-- Is `part` still between the machine and where it is heading? Flat test, half a mech wide on every side.
local function inTheWay(m: Mech, part: BasePart, push: Vector3): boolean
	local pos = m.root.Position
	if part.Parent == nil or (part.Position - pos):Dot(push) < 0 then
		return false
	end
	local l, d = part.CFrame:PointToObjectSpace(pos), part.CFrame:VectorToObjectSpace(push)
	local hx, hz = part.Size.X / 2 + m.cell * 3, part.Size.Z / 2 + m.cell * 3
	for i = 0, 8 do
		local q = l + d * m.cell * i
		if math.abs(q.X) < hx and math.abs(q.Z) < hz then
			return true
		end
	end
	return false
end

local function physics(m: Mech, now: number)
	local root = m.root
	local p = m.params
	local mass = root.AssemblyMass
	local g = workspace.Gravity
	local cell = m.cell
	-- Suspension: one critically damped spring per propulsion block.
	local n = 0
	for _ in m.forces do
		n += 1
	end
	local grounded = 0
	if n > 0 then
		local mi = mass / n
		local omega = 2 * math.pi * 1.6
		local k = mi * omega * omega
		local c = 2 * 0.75 * mi * omega
		local target = p.rideHeight + cell / 2
		for key, vf in m.forces do
			local part = m.parts[key]
			if part then
				local pos = part.Position
				local hit = workspace:Raycast(pos, Vector3.new(0, -(target + cell * 3), 0), groundParams)
				if hit then
					grounded += 1
					local h = pos.Y - hit.Position.Y
					local t = target
					local v = root:GetVelocityAtPosition(pos).Y
					local f = mi * g + k * (t - h) - c * v
					vf.Force = Vector3.new(0, math.clamp(f, 0, 4 * mi * g), 0)
				else
					vf.Force = Vector3.zero
				end
			end
		end
	end
	-- Heading and horizontal drive.
	local mv = Vector3.new(m.input.moveX, 0, m.input.moveZ)
	local vel = root.AssemblyLinearVelocity
	local vh = Vector3.new(vel.X, 0, vel.Z)
	local look = root.CFrame.LookVector
	local fwd = Vector3.new(look.X, 0, look.Z)
	if fwd.Magnitude < 0.05 then
		fwd = Vector3.new(0, 0, -1)
	end
	fwd = fwd.Unit
	local desiredYaw = m.yaw
	local vdes = Vector3.zero
	local boosting = now < m.boostUntil
	local speed = m.rush or p.maxSpeed * (if boosting then Config.Drive.BoostSpeed else 1)
	local aim = m.input.aim
	if p.strafe then
		if aim then
			local d = aim - root.Position
			if Vector3.new(d.X, 0, d.Z).Magnitude > 2 then
				desiredYaw = math.atan2(-d.X, -d.Z)
			end
		elseif mv.Magnitude > 0.1 then
			desiredYaw = math.atan2(-mv.X, -mv.Z)
		end
		vdes = mv * speed
	elseif mv.Magnitude > 0.1 then
		local dir = mv.Unit
		local reverse = dir:Dot(fwd) < -0.5 and not boosting
		local face = if reverse then -dir else dir
		desiredYaw = math.atan2(-face.X, -face.Z)
		local heading = if reverse then -fwd else fwd
		local alignment = math.max(0, dir:Dot(heading))
		vdes = heading * speed * mv.Magnitude * (0.25 + 0.75 * alignment)
	end
	-- Scenery never holds a machine: a second of pushing without headway and it slides round the obstacle.
	local still = root.Position - m.stillAt
	if
		mv.Magnitude < 0.3
		or p.maxSpeed <= 0
		or m.isBoss
		or m.input.fire
		or Vector3.new(still.X, 0, still.Z).Magnitude > 2.5
	then
		m.stillAt, m.stillSince = root.Position, now
	elseif now - m.stillSince > 1 then
		m.stillAt, m.stillSince = root.Position, now
		m.slip, m.slipPart = wayRound(m, mv.Unit)
		m.slipFor, m.slipUntil = mv.Unit, now + 3
	end
	local slip = m.slip
	if slip then
		local push = if mv.Magnitude > 0.3 then mv.Unit else Vector3.zero
		if now > m.slipUntil or push:Dot(m.slipFor) < 0.6 or m.input.fire then
			m.slip = nil
		else
			local part = m.slipPart
			if part and inTheWay(m, part, push) then
				vdes = slip * speed * 0.7
			else
				m.slip = nil
			end
		end
	end
	m.yaw = desiredYaw
	local al = m.align
	if al then
		al.CFrame = CFrame.fromOrientation(0, desiredYaw, 0)
	end
	local df = m.driveForce
	if df then
		local gripFrac = if n > 0 then grounded / n else 0
		if gripFrac > 0 and p.maxSpeed > 0 then
			local a = (vdes - vh) * 6
			local lim = if m.rush then 420 else p.accel * (if boosting then 2.2 else 1)
			if a.Magnitude > lim then
				a = a.Unit * lim
			end
			df.Force = a * mass * gripFrac
		else
			-- Crippled or airborne: a little air control so you are never fully stuck.
			local a = vdes * 0.2 - vh * 0.1
			df.Force = Vector3.new(a.X, 0, a.Z) * mass * 0.5
		end
	end
	-- Boost.
	if m.input.boost then
		m.input.boost = false
		if m.boostCharges > 0 and p.maxSpeed > 0 then
			m.boostCharges -= 1
			m.boostUntil = now + Config.Drive.BoostSeconds
			m.boostRecharge = math.max(m.boostRecharge, now + Config.Drive.BoostCooldown)
			FxBus.emit({ "dash", root.Position, m.id })
		end
	end
	if m.boostCharges < math.max(1, p.boostCharges) and now >= m.boostRecharge then
		m.boostCharges += 1
		m.boostRecharge = now + Config.Drive.BoostCooldown
	end
	-- Self-righting and the kill plane.
	if root.CFrame.UpVector.Y < 0.72 then
		local since = m.flippedSince
		if since == nil then
			m.flippedSince = now
		elseif now - since > 1 then
			m.flippedSince = nil
			m.model:PivotTo(
				CFrame.new(root.Position + Vector3.new(0, cell * 3, 0)) * CFrame.fromOrientation(0, m.yaw, 0)
			)
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end
	else
		m.flippedSince = nil
	end
	if root.Position.Y < -60 then
		Mechs.kill(m, m.lastAttacker)
	end
end

-- A machine with no guns and no club has a few seconds before its core goes. Nobody is left
-- limping around a fight they can no longer change.
local function meltdown(m: Mech, now: number)
	local bare = m.wear == nil
		and m.initialWeapons > 0
		and #m.graph.stats.weapons == 0
		and m.model:GetAttribute("Club") == nil
	if not bare or m.zone == "hub" then
		if m.meltAt then
			m.meltAt = nil
			m.model:SetAttribute("Melt", nil)
		end
	elseif m.meltAt == nil then
		m.meltAt = now + (if m.owner then 7 else 2.4)
		m.model:SetAttribute("Melt", true)
	elseif now >= m.meltAt then
		Mechs.kill(m, m.lastAttacker)
	end
end

-- Who gets the wreck: the last hit, or a human who hurt it in the last eight seconds.
function Mechs.credit(m: Mech, killer: Mech?): Mech?
	if (killer == nil or killer.owner == nil) and m.humanHit and os.clock() - m.humanHitAt < 8 then
		return m.humanHit
	end
	return killer
end

function Mechs.step(now: number)
	for _, m in Mechs.byId do
		if m.alive and not m.isBoss and not m.isDummy then
			physics(m, now)
			if m.alive then
				fireWeapons(m, now)
				meltdown(m, now)
			end
		end
	end
end

function Mechs.inZone(zone: string): { Mech }
	local out: { Mech } = {}
	for _, m in Mechs.byId do
		if m.zone == zone and m.alive then
			table.insert(out, m)
		end
	end
	return out
end

-- Clears everything that broke off in one yard, wrecks included.
function Mechs.sweep(zone: string)
	for _, c in World.DebrisFolder:GetChildren() do
		if c:GetAttribute("Zone") == zone then
			c:Destroy()
		end
	end
end

function Mechs.teleport(m: Mech, cf: CFrame)
	m.model:PivotTo(cf * CFrame.new(0, m.cell * 3 + m.params.rideHeight, 0))
	local _, yaw = cf:ToOrientation()
	m.yaw = yaw
	if not m.root.Anchored then
		m.root.AssemblyLinearVelocity = Vector3.zero
		m.root.AssemblyAngularVelocity = Vector3.zero
	end
end

return Mechs
