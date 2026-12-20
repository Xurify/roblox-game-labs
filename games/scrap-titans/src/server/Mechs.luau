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
local World = require(script.Parent.World)
local FxBus = require(script.Parent.FxBus)

export type Block = { x: number, y: number, z: number, id: string, mut: string?, paint: string? }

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
	spawnedAt: number,
	lastAttacker: Mech?,
	rayParams: RaycastParams,
	plate: BillboardGui?,
	bar: Frame?,
	tag: any,
	initialPropulsion: number,
	initialWeapons: number,
}

export type SpawnSpec = {
	blocks: { Block },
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

local function decor(parent: BasePart, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material)
	local p = Instance.new("Part")
	p.Name = name
	p.Massless = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = material
	p.Color = color
	p.Size = size
	p.CFrame = cf
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local w = Instance.new("WeldConstraint")
	w.Part0 = parent
	w.Part1 = p
	w.Parent = p
	p.Parent = parent
	return p
end

local function weaponLook(part: BasePart, id: string, cell: number, tipColor: Color3)
	local length = cell * 0.9
	local width = cell * 0.32
	local lift = 0
	if id == "rail" then
		length = cell * 2
		width = cell * 0.26
	elseif id == "mortar" then
		length = cell * 0.6
		width = cell * 0.6
		lift = cell * 0.3
	elseif id == "arc" then
		length = cell * 0.5
		width = cell * 0.5
	elseif id == "boss_cannon" then
		length = cell * 1.6
		width = cell * 0.5
	end
	local barrelCf = part.CFrame * CFrame.new(0, lift, -cell / 2 - length / 2 + 0.05)
	local barrel = decor(
		part,
		"Barrel",
		Vector3.new(width, width, length),
		barrelCf,
		Color3.fromRGB(50, 52, 58),
		Enum.Material.Metal
	)
	decor(
		part,
		"Tip",
		Vector3.new(width * 1.1, width * 1.1, 0.2),
		barrel.CFrame * CFrame.new(0, 0, -length / 2),
		tipColor,
		Enum.Material.Neon
	)
end

local function blockPart(b: Block, cell: number, cf: CFrame): BasePart
	local def = Defs.get(b.id)
	local color, material = Defs.look(b.id, b.mut, b.paint)
	local kind = if def then def.kind else "frame"
	local p = Instance.new("Part")
	local s = cell * 0.96
	if kind == "wheel" then
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(cell * 0.7, cell * 1.15, cell * 1.15)
	elseif kind == "hover" then
		p.Size = Vector3.new(s, cell * 0.6, s)
	elseif kind == "logic" then
		p.Size = Vector3.new(cell * 0.7, cell * 0.7, cell * 0.7)
	elseif kind == "booster" then
		p.Size = Vector3.new(cell * 0.8, cell * 0.8, s)
	elseif kind == "leg" then
		p.Size = Vector3.new(cell * 0.6, s, cell * 0.6)
	else
		p.Size = Vector3.new(s, s, s)
	end
	p.CFrame = cf
	p.Color = color
	p.Material = material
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
	if kind == "hover" then
		decor(
			p,
			"Glow",
			Vector3.new(s * 0.8, 0.2, s * 0.8),
			cf * CFrame.new(0, -cell * 0.32, 0),
			Color3.fromRGB(90, 220, 255),
			Enum.Material.Neon
		)
	elseif kind == "booster" then
		local att = Instance.new("Attachment")
		att.Name = "Exhaust"
		att.Position = Vector3.new(0, 0, cell / 2)
		att.Parent = p
		local fire = Instance.new("ParticleEmitter")
		fire.Name = "Flame"
		fire.Texture = "rbxasset://textures/particles/fire_main.dds"
		fire.Rate = 0
		fire.Lifetime = NumberRange.new(0.15, 0.3)
		fire.Speed = NumberRange.new(14, 20)
		fire.Size = NumberSequence.new(0.9, 0.1)
		fire.LightEmission = 1
		fire.Color = ColorSequence.new(Color3.fromRGB(120, 200, 255), Color3.fromRGB(255, 140, 40))
		fire.EmissionDirection = Enum.NormalId.Back
		fire.Parent = att
	elseif kind == "cockpit" then
		decor(
			p,
			"Visor",
			Vector3.new(s * 0.7, s * 0.25, 0.2),
			cf * CFrame.new(0, s * 0.15, -s / 2 - 0.05),
			Color3.fromRGB(30, 230, 255),
			Enum.Material.Neon
		)
	end
	if kind == "weapon" or kind == "cannon" then
		weaponLook(p, b.id, cell, if b.mut then color else Color3.fromRGB(255, 200, 80))
	end
	return p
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
		kindRide = ride,
	})
	m.nextLogic = 0
	local al = m.align
	if al then
		al.MaxAngularVelocity = math.max(1.2, m.params.turnRate)
	end
end

local function makePlate(m: Mech)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Plate"
	bb.Size = UDim2.fromOffset(150, 40)
	bb.StudsOffsetWorldSpace = Vector3.new(0, m.cell * (if m.isBoss then 9 else 4.5), 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = if m.isBoss then 700 else 200
	bb.LightInfluence = 0
	local color = TEAM_COLORS[m.team] or Color3.new(1, 1, 1)
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Size = UDim2.new(1, 0, 0, 22)
	name.Font = Enum.Font.GothamBold
	name.TextScaled = true
	name.TextColor3 = color
	name.TextStrokeTransparency = 0.3
	name.Text = if m.isBoss then m.name else m.pilot
	name.Parent = bb
	local back = Instance.new("Frame")
	back.Size = UDim2.new(1, 0, 0, 8)
	back.Position = UDim2.fromOffset(0, 26)
	back.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	back.BorderSizePixel = 0
	back.Parent = bb
	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromScale(1, 1)
	bar.BackgroundColor3 = color
	bar.BorderSizePixel = 0
	bar.Parent = back
	bb.Parent = m.root
	m.plate = bb
	m.bar = bar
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
	return math.clamp(math.min(frac, hpFrac), 0, 1)
end

local function updateBar(m: Mech)
	local bar = m.bar
	if bar then
		bar.Size = UDim2.fromScale(Mechs.health(m), 1)
	end
end

function Mechs.spawn(spec: SpawnSpec): Mech?
	local graph = MechGraph.build(spec.blocks, Defs.node)
	local rootKey = graph.rootKey
	if rootKey == nil then
		return nil
	end
	local rootNode = graph.nodes[rootKey]
	local cell = if spec.isBoss then Config.BossCell else Config.Cell
	local minY = math.huge
	for _, b in spec.blocks do
		minY = math.min(minY, b.y)
	end
	local _, ride = dominantDef(graph)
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
			local cf = rootCf
				* CFrame.new((b.x - rootNode.x) * cell, (b.y - rootNode.y) * cell, (b.z - rootNode.z) * cell)
			local p = blockPart(b, cell, cf)
			p:SetAttribute("MechId", id)
			p:SetAttribute("Key", k)
			parts[k] = p
			blocks[k] = b
			baseColor[k] = p.Color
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
		spawnedAt = spec.now,
		lastAttacker = nil,
		rayParams = rp,
		plate = nil,
		bar = nil,
		tag = nil,
		initialPropulsion = graph.stats.propulsion,
		initialWeapons = #graph.stats.weapons,
	}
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
		al.Responsiveness = 18
		al.MaxTorque = 1e7
		al.CFrame = CFrame.fromOrientation(0, m.yaw, 0)
		al.Parent = root
		m.align = al
	end
	Mechs.recompute(m)
	m.boostCharges = math.max(1, m.params.boostCharges)
	makePlate(m)
	model.Parent = World.MechFolder
	if not root.Anchored then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
	Mechs.byId[id] = m
	return m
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
	if #kids > 60 then
		for i = 1, #kids - 60 do
			kids[i]:Destroy()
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
			cm.Parent = World.DebrisFolder
			for _, d in cm:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = false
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
			Debris:AddItem(cm, 6)
			FxBus.emit({ "shed", center, n })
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
	FxBus.emit({ "snd", "boom", pos })
	if m.plate then
		m.plate:Destroy()
		m.plate = nil
	end
	-- Wreck: a few loose pieces fly, the rest stays welded as one hulk.
	local loose: { number } = {}
	for k in m.parts do
		if k ~= m.graph.rootKey and rng:NextNumber() < 0.3 then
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
			if d.Name ~= "Tip" and d.Name ~= "Glow" and d.Name ~= "Visor" then
				d.Color = d.Color:Lerp(Color3.fromRGB(30, 26, 24), 0.6)
			end
		end
	end
	if m.isBoss then
		-- Boss parts were anchored without welds: weld what is left so it topples as one.
		for _, p in m.parts do
			if p ~= m.root then
				local w = Instance.new("WeldConstraint")
				w.Part0 = m.root
				w.Part1 = p
				w.Parent = p
			end
		end
	end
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
	local node = m.graph.nodes[key]
	if node == nil then
		return false
	end
	if attacker then
		m.lastAttacker = attacker
	end
	local broke, detached = MechGraph.damage(m.graph, key, amount)
	Mechs.onHit(attacker, m, amount, broke)
	local p = m.parts[key]
	if broke then
		if p then
			FxBus.emit({ "pop", p.Position, p.Color, m.cell })
			clearForces(m, key)
			local w = m.welds[key]
			if w then
				w:Destroy()
				m.welds[key] = nil
			end
			m.parts[key] = nil
			if p ~= m.root then
				p:Destroy()
			end
		end
		shed(m, detached, hitPos)
		Mechs.recompute(m)
	elseif p then
		local frac = math.clamp(node.hp / node.maxHp, 0, 1)
		local base = m.baseColor[key] or p.Color
		p.Color = base:Lerp(Color3.fromRGB(40, 30, 26), (1 - frac) * 0.7)
	end
	updateBar(m)
	if m.graph.rootKey == nil or MechGraph.isDead(m.graph, Config.Match.DeathFraction) then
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
		FxBus.to(o, { "hm", pos, math.floor(amount + 0.5), broke })
	end
	local vo = victim.owner
	if vo then
		FxBus.to(vo, { "hurt", from })
	end
end

local function hitscan(m: Mech, origin: Vector3, target: Vector3, def: Config.BlockDef, mutDmg: number)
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
	local result = workspace:Raycast(origin, dir * range, m.rayParams)
	local hitPos = if result then result.Position else origin + dir * range
	local isRail = def.id == "rail"
	FxBus.emit({
		"tr",
		origin,
		hitPos,
		if isRail then Color3.fromRGB(120, 220, 255) else Color3.fromRGB(255, 210, 90),
		if isRail then 0.6 else 0.25,
	})
	if result then
		local victim, key = Mechs.fromPart(result.Instance)
		if victim and key and victim.alive and Mechs.canDamage(m, victim) then
			local amount = (def.dmg or 10) * mutDmg * m.damageMult
			local broke = Mechs.damage(victim, key, amount, m, hitPos)
			report(m, victim, hitPos, amount, broke, origin)
		else
			FxBus.emit({ "spark", hitPos })
		end
	end
end

local function lob(m: Mech, origin: Vector3, aim: Vector3, def: Config.BlockDef, mutDmg: number)
	local flat = Vector3.new(aim.X - origin.X, 0, aim.Z - origin.Z)
	local range = def.range or 180
	local target = aim
	if flat.Magnitude > range then
		local p = origin + flat.Unit * range
		local down = workspace:Raycast(p + Vector3.new(0, 60, 0), Vector3.new(0, -160, 0), m.rayParams)
		target = if down then down.Position else Vector3.new(p.X, 0, p.Z)
	end
	local flight = 0.55 + math.min(flat.Magnitude, range) / 240
	FxBus.emit({ "lob", origin, target, flight })
	local radius = def.splash or 2
	local amount = (def.dmg or 40) * mutDmg * m.damageMult
	task.delay(flight, function()
		FxBus.emit({ "boom", target, radius * Config.Cell * 2.2 })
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

local function arc(m: Mech, origin: Vector3, def: Config.BlockDef, mutDmg: number): boolean
	local range = def.range or 70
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
			FxBus.emit({ "zap", from, pos })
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
					local mutDmg = if mut then mut.dmg else 1
					local tip = part:FindFirstChild("Tip")
					local origin = if tip and tip:IsA("BasePart") then tip.Position else part.Position
					local fired = false
					if def.id == "arc" then
						fired = arc(m, origin, def, mutDmg)
					elseif aim then
						fired = true
						if def.id == "mortar" then
							lob(m, origin, aim, def, mutDmg)
						else
							hitscan(m, origin, aim, def, mutDmg)
						end
					end
					if fired then
						m.nextFire[k] = now + (def.cooldown or 0.5) / rate
						FxBus.emit({ "snd", def.id, origin })
					else
						m.nextFire[k] = now + 0.2
					end
				end
			end
		end
	end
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
					if p.gait > 0 then
						t += p.gait * math.sin(now * 9 + key * 0.7)
					end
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
	local speed = p.maxSpeed * (if boosting then Config.Drive.BoostSpeed else 1)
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
			local lim = p.accel * (if boosting then 2.2 else 1)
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
			FxBus.emit({ "snd", "boost", root.Position })
			for key, node in m.graph.nodes do
				if node.kind == "booster" then
					local part = m.parts[key]
					local flame = if part then part:FindFirstChild("Flame", true) else nil
					if flame and flame:IsA("ParticleEmitter") then
						flame:Emit(18)
					end
				end
			end
		end
	end
	if m.boostCharges < math.max(1, p.boostCharges) and now >= m.boostRecharge then
		m.boostCharges += 1
		m.boostRecharge = now + Config.Drive.BoostCooldown
	end
	-- Self-righting and the kill plane.
	if root.CFrame.UpVector.Y < 0.35 then
		local since = m.flippedSince
		if since == nil then
			m.flippedSince = now
		elseif now - since > 2 then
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

function Mechs.step(now: number)
	for _, m in Mechs.byId do
		if m.alive and not m.isBoss and not m.isDummy then
			physics(m, now)
			if m.alive then
				fireWeapons(m, now)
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
