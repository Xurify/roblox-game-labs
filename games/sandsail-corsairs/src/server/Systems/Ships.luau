--!strict
-- Sand-walkers: part-built, welded, unanchored assemblies driven by AlignPosition/AlignOrientation
-- from the pure ShipMotion integrator. The deck is real physics, so players walk on it while
-- it strides across the dunes. Hull and decor are massless and non-colliding.
local Ctx = require(script.Parent.Ctx)
local Build = require(script.Parent.Build)
local World = require(script.Parent.World)
local Figures = require(script.Parent.Figures)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Dunes = require(ReplicatedStorage.Shared.Sim.Dunes)

local Ships = {}

export type Ship = {
	id: number,
	kind: string, -- "corsair" | "raider" | "caravan" | "escort"
	name: string,
	model: Model,
	deck: Part,
	look: Folder,
	align: AlignPosition,
	orient: AlignOrientation,
	state: { x: number, z: number, heading: number, speed: number },
	stats: any,
	input: { throttle: number, steer: number },
	moving: boolean,
	groundY: number,
	groundTarget: number,
	groundAt: number,
	team: string, -- "corsair" | "raider"
	owner: Player?,
	crew: { Player },
	bots: { any },
	voyage: any?,
	ai: any?,
	dock: any?,
	alive: boolean,
	sinking: number?,
	setHp: (number) -> (),
	hull: number,
	maxHull: number,
	lastHitAt: number,
	damageBy: { [Player]: number },
	roll: number,
	width: number,
	length: number,
	lookKey: string,
	cannonTips: { Attachment },
	helmPrompt: ProximityPrompt?,
	sector: string?,
	onSunk: ((Ship, Player?) -> ())?,
	tag: BillboardGui,
	label: TextLabel?,
}

local ships: { [number]: Ship } = {}
local serial = 0

Ships.onHelm = nil :: ((Player, Ship) -> ())?

local DIMS: { [string]: { w: number, l: number, legs: number, sails: number } } = {
	corsair = { w = 18, l = 40, legs = 4, sails = 1 },
	raider = { w = 12, l = 28, legs = 4, sails = 1 },
	escort = { w = 14, l = 32, legs = 6, sails = 2 },
	caravan = { w = 24, l = 56, legs = 8, sails = 2 },
}

local function c3(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function decor(
	folder: Instance,
	deck: Part,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	mat: Enum.Material,
	shape: Enum.PartType?
): Part
	local p = Build.part({
		Name = "Decor",
		Size = size,
		CFrame = deck.CFrame * offset,
		Color = color,
		Material = mat,
		Anchored = false,
		CanCollide = false,
		CanTouch = false,
		Massless = true,
		CollisionGroup = "Ships",
	})
	if shape then
		p.Shape = shape
	end
	p.Parent = folder
	Build.weld(deck, p)
	return p
end

local function solid(
	model: Instance,
	deck: Part,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	mat: Enum.Material
): Part
	local p = Build.part({
		Name = "Rail",
		Size = size,
		CFrame = deck.CFrame * offset,
		Color = color,
		Material = mat,
		Anchored = false,
		CanCollide = true,
		CanTouch = false,
		Massless = true,
		CollisionGroup = "Ships",
	})
	p.Parent = model
	Build.weld(deck, p)
	return p
end

function Ships.sailColor(sailId: string?): Color3
	for _, c in Ctx.Config.Cosmetics do
		if c.id == sailId then
			return c3(c.color)
		end
	end
	return Color3.fromRGB(236, 226, 200)
end

-- (Re)build the cosmetic layer: masts, sails, legs, cannons, hold crates, trinkets.
function Ships.dress(ship: Ship, tiers: { [string]: number }, sailId: string?, extras: { [string]: boolean }?)
	local key = string.format(
		"%d-%d-%d-%d-%s-%s",
		tiers.sails or 1,
		tiers.legs or 1,
		tiers.cannons or 1,
		tiers.hold or 1,
		sailId or "",
		if extras then (if extras.fig_bone then "f" else "") .. (if extras.lantern_gilded then "l" else "") else ""
	)
	if key == ship.lookKey then
		return
	end
	ship.lookKey = key
	ship.look:ClearAllChildren()
	ship.cannonTips = {}
	local deck = ship.deck
	local w, l = ship.width, ship.length
	local look = ship.look
	local wood = c3(Ctx.Config.Colors.wood)
	local dark = c3(Ctx.Config.Colors.darkWood)
	local brass = c3(Ctx.Config.Colors.brass)
	local raider = ship.team == "raider"
	local hullColor = if raider
		then Color3.fromRGB(60, 40, 36)
		elseif ship.kind == "caravan" then c3(Ctx.Config.Colors.caravan)
		else wood
	-- hull body under the deck and a pointed bow
	decor(look, deck, Vector3.new(w - 2, 4, l - 4), CFrame.new(0, -2.5, 1), hullColor, Enum.Material.WoodPlanks)
	local bow = Build.wedge({
		Name = "Bow",
		Size = Vector3.new(w - 2, 5, 8),
		CFrame = deck.CFrame
			* CFrame.new(0, -2, -l / 2 - 3)
			* CFrame.Angles(0, math.pi, 0)
			* CFrame.Angles(math.pi, 0, 0),
		Color = hullColor,
		Material = Enum.Material.WoodPlanks,
		Anchored = false,
		CanCollide = false,
		Massless = true,
		CollisionGroup = "Ships",
	})
	bow.Parent = look
	Build.weld(deck, bow)
	decor(look, deck, Vector3.new(2, 1.4, l + 6), CFrame.new(0, -4.8, -2), dark, Enum.Material.Wood)
	-- masts and sails: more masts as the Sails module grows
	local sailTier = tiers.sails or 1
	local masts = if sailTier >= 10 then 3 elseif sailTier >= 5 then 2 else 1
	if ship.kind == "caravan" then
		masts = 2
	end
	local sailColor = Ships.sailColor(sailId)
	if raider then
		sailColor = Color3.fromRGB(110, 28, 24)
	end
	local mastH = 20 + sailTier * 0.8
	for m = 1, masts do
		local z = (m - (masts + 1) / 2) * (l / (masts + 0.6))
		decor(look, deck, Vector3.new(1.3, mastH, 1.3), CFrame.new(0, mastH / 2, z), dark, Enum.Material.Wood)
		decor(look, deck, Vector3.new(w * 0.9, 0.8, 0.8), CFrame.new(0, mastH * 0.9, z), dark, Enum.Material.Wood)
		local sail = decor(
			look,
			deck,
			Vector3.new(w * 0.82, mastH * 0.62, 0.3),
			CFrame.new(0, mastH * 0.56, z - 0.6) * CFrame.Angles(math.rad(-6), 0, 0),
			sailColor,
			Enum.Material.Fabric
		)
		sail.Name = "Sail"
		if raider then
			-- tattered jib
			decor(
				look,
				deck,
				Vector3.new(0.3, mastH * 0.4, l * 0.3),
				CFrame.new(0, mastH * 0.35, z - l * 0.18),
				sailColor,
				Enum.Material.Fabric
			)
		end
		local flag = decor(
			look,
			deck,
			Vector3.new(0.2, 2, 4),
			CFrame.new(0, mastH + 1, z + 2),
			if raider then Color3.fromRGB(20, 20, 20) else brass,
			Enum.Material.Fabric
		)
		flag.Name = "Flag"
	end
	-- legs: Motor6D-jointed struts the clients swing into a stride
	local legCount = DIMS[ship.kind].legs
	if ship.kind == "corsair" then
		legCount = if (tiers.legs or 1) >= 11 then 8 elseif (tiers.legs or 1) >= 6 then 6 else 4
	end
	local pairs_ = legCount / 2
	for i = 1, pairs_ do
		local z = (i - (pairs_ + 1) / 2) * (l * 0.7 / math.max(1, pairs_ - 1 + 0.001))
		if pairs_ == 1 then
			z = 0
		end
		for _, side in { -1, 1 } do
			local leg = Build.part({
				Name = "Leg",
				Size = Vector3.new(1.3, 8.5, 1.3),
				CFrame = deck.CFrame,
				Color = if raider then Color3.fromRGB(50, 40, 40) else brass,
				Material = Enum.Material.Metal,
				Anchored = false,
				CanCollide = false,
				CanTouch = false,
				Massless = true,
				CollisionGroup = "Ships",
			})
			leg.Parent = look
			local m6 = Instance.new("Motor6D")
			m6.Name = "Stride"
			m6.Part0 = deck
			m6.Part1 = leg
			m6.C0 = CFrame.new(side * (w / 2 - 2), -0.5, z) * CFrame.Angles(0, 0, side * 0.32)
			m6.C1 = CFrame.new(0, 4.2, 0)
			m6:SetAttribute("Phase", (i + (if side > 0 then 0.5 else 0)) * math.pi)
			m6.Parent = leg
			local foot = Build.part({
				Name = "Foot",
				Size = Vector3.new(2.4, 0.8, 3),
				CFrame = leg.CFrame * CFrame.new(0, -4.4, 0),
				Color = dark,
				Material = Enum.Material.Metal,
				Anchored = false,
				CanCollide = false,
				CanTouch = false,
				Massless = true,
				CollisionGroup = "Ships",
			})
			foot.Parent = look
			-- foot follows its leg through the motor (weld to leg, not deck)
			local fw = Instance.new("WeldConstraint")
			fw.Part0 = leg
			fw.Part1 = foot
			fw.Parent = foot
		end
	end
	-- cannons on the bow quarters
	local barrels = if ship.stats then ship.stats.barrels else 1
	for b = 1, barrels do
		local side = if b % 2 == 1 then -1 else 1
		local row = math.floor((b - 1) / 2)
		local cf = CFrame.new(side * (w / 2 - 2.5), 1.6, -l / 2 + 6 + row * 5)
		decor(look, deck, Vector3.new(2.4, 1.2, 2.4), cf * CFrame.new(0, -0.6, 0), dark, Enum.Material.Wood)
		local barrel = decor(
			look,
			deck,
			Vector3.new(5, 1.3, 1.3),
			cf * CFrame.new(0, 0.4, -1.5) * CFrame.Angles(0, math.rad(90), 0),
			if raider then Color3.fromRGB(40, 40, 44) else brass,
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		)
		local tip = Instance.new("Attachment")
		tip.Name = "Muzzle"
		tip.Position = Vector3.new(2.6, 0, 0)
		tip.Parent = barrel
		table.insert(ship.cannonTips, tip)
	end
	-- cargo crates in the hold show the Hold tier
	local crates = math.min(8, 1 + math.floor((tiers.hold or 1) / 2))
	for c = 1, crates do
		local cx = ((c - 1) % 4 - 1.5) * 2.4
		local cz = 4 + math.floor((c - 1) / 4) * 2.4
		decor(
			look,
			deck,
			Vector3.new(2, 2, 2),
			CFrame.new(cx, 1.5, cz),
			Color3.fromRGB(150, 110, 60),
			Enum.Material.WoodPlanks
		)
	end
	if extras and extras.fig_bone then
		decor(
			look,
			deck,
			Vector3.new(2, 2, 6),
			CFrame.new(0, 1, -l / 2 - 6) * CFrame.Angles(math.rad(-20), 0, 0),
			Color3.fromRGB(235, 228, 210),
			Enum.Material.Marble
		)
	end
	local lanternColor = if extras and extras.lantern_gilded
		then Color3.fromRGB(255, 200, 90)
		else Color3.fromRGB(255, 150, 70)
	for _, side in { -1, 1 } do
		local lamp = decor(
			look,
			deck,
			Vector3.new(1, 1.4, 1),
			CFrame.new(side * (w / 2 - 0.5), 4, l / 2 - 2),
			lanternColor,
			Enum.Material.Neon
		)
		Build.light(lamp, lanternColor, 16, 1.2)
	end
end

local function buildHull(ship: Ship)
	local deck = ship.deck
	local w, l = ship.width, ship.length
	local rail = c3(Ctx.Config.Colors.darkWood)
	local mat = Enum.Material.Wood
	-- side rails, bow rail, and a stern rail with a boarding gate in the middle
	solid(ship.model, deck, Vector3.new(1, 3, l), CFrame.new(-w / 2 + 0.5, 2, 0), rail, mat)
	solid(ship.model, deck, Vector3.new(1, 3, l), CFrame.new(w / 2 - 0.5, 2, 0), rail, mat)
	solid(ship.model, deck, Vector3.new(w, 3, 1), CFrame.new(0, 2, -l / 2 + 0.5), rail, mat)
	local gate = 7
	local seg = (w - gate) / 2
	solid(ship.model, deck, Vector3.new(seg, 3, 1), CFrame.new(-w / 2 + seg / 2, 2, l / 2 - 0.5), rail, mat)
	solid(ship.model, deck, Vector3.new(seg, 3, 1), CFrame.new(w / 2 - seg / 2, 2, l / 2 - 0.5), rail, mat)
	-- quarterdeck helm
	if ship.kind == "corsair" then
		local post = solid(ship.model, deck, Vector3.new(1.2, 3.4, 1.2), CFrame.new(0, 2.2, l / 2 - 7), rail, mat)
		local wheel = decor(
			ship.model,
			deck,
			Vector3.new(0.5, 4.4, 4.4),
			CFrame.new(0, 4.2, l / 2 - 7.8),
			c3(Ctx.Config.Colors.brass),
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		)
		wheel.Name = "Wheel"
		wheel.CFrame = deck.CFrame * CFrame.new(0, 4.2, l / 2 - 7.8) * CFrame.Angles(0, math.rad(90), 0)
		local prompt = Build.prompt(post, "Take Helm", "Helm", 0, 10)
		prompt.Triggered:Connect(function(player: Player)
			local cb = Ships.onHelm
			if cb then
				cb(player, ship)
			end
		end)
		ship.helmPrompt = prompt
	end
end

function Ships.spawn(kind: string, name: string, cf: CFrame, stats: any, team: string): Ship
	serial += 1
	local dims = DIMS[kind] or DIMS.corsair
	local model = Instance.new("Model")
	model.Name = string.format("%s_%d", kind, serial)
	local deck = Build.part({
		Name = "Deck",
		Size = Vector3.new(dims.w, 1, dims.l),
		CFrame = cf,
		Color = Color3.fromRGB(176, 128, 82),
		Material = Enum.Material.WoodPlanks,
		Anchored = false,
		CanCollide = true,
		CollisionGroup = "Ships",
		CustomPhysicalProperties = PhysicalProperties.new(0.6, 0.9, 0, 1, 1),
	})
	deck.Parent = model
	model.PrimaryPart = deck
	local look = Instance.new("Folder")
	look.Name = "Look"
	look.Parent = model
	local att = Instance.new("Attachment")
	att.Name = "Drive"
	att.Parent = deck
	local align = Instance.new("AlignPosition")
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.MaxForce = 1e9
	align.MaxVelocity = 1e4
	align.Responsiveness = 45
	align.Position = cf.Position
	align.Parent = deck
	local orient = Instance.new("AlignOrientation")
	orient.Mode = Enum.OrientationAlignmentMode.OneAttachment
	orient.Attachment0 = att
	orient.MaxTorque = 1e10
	orient.MaxAngularVelocity = 1e4
	orient.Responsiveness = 45
	orient.CFrame = cf.Rotation
	orient.Parent = deck
	local color = if team == "raider"
		then c3(Ctx.Config.Colors.bad)
		elseif kind == "caravan" then Color3.fromRGB(255, 210, 90)
		else Color3.fromRGB(110, 220, 120)
	local tag, setHp = Build.healthTag(deck, name, 26, color, 220)
	local look_ = cf.LookVector
	local ship: Ship = {
		id = serial,
		kind = kind,
		name = name,
		model = model,
		deck = deck,
		look = look,
		align = align,
		orient = orient,
		state = { x = cf.Position.X, z = cf.Position.Z, heading = math.atan2(look_.X, look_.Z), speed = 0 },
		stats = stats,
		input = { throttle = 0, steer = 0 },
		moving = false,
		groundY = 0,
		groundTarget = 0,
		groundAt = 0,
		team = team,
		owner = nil,
		crew = {},
		bots = {},
		voyage = nil,
		ai = nil,
		dock = nil,
		alive = true,
		sinking = nil,
		setHp = setHp,
		hull = stats.maxHull,
		maxHull = stats.maxHull,
		lastHitAt = -100,
		damageBy = {},
		roll = 0,
		width = dims.w,
		length = dims.l,
		lookKey = "",
		cannonTips = {},
		helmPrompt = nil,
		sector = nil,
		onSunk = nil,
		tag = tag,
		label = nil,
	}
	buildHull(ship)
	Ships.dress(ship, { sails = dims.sails * 3, legs = 1, cannons = 1, hold = 1 }, nil, nil)
	if team == "raider" or kind == "caravan" then
		local hl = Instance.new("Highlight")
		hl.FillTransparency = 1
		hl.OutlineColor = color
		hl.OutlineTransparency = 0.2
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = model
	end
	model:SetAttribute("ShipId", serial)
	model:SetAttribute("Team", team)
	model:SetAttribute("Speed", 0)
	model.Parent = World.ships
	pcall(function()
		deck:SetNetworkOwner(nil)
	end)
	ships[serial] = ship
	return ship
end

function Ships.get(id: number): Ship?
	return ships[id]
end

function Ships.all(): { [number]: Ship }
	return ships
end

-- The ship (if any) whose deck a world position is standing on.
function Ships.under(pos: Vector3): Ship?
	for _, ship in ships do
		if ship.alive then
			local rel = ship.deck.CFrame:PointToObjectSpace(pos)
			if
				math.abs(rel.X) <= ship.width / 2 + 1
				and math.abs(rel.Z) <= ship.length / 2 + 1
				and rel.Y > -1
				and rel.Y < 9
			then
				return ship
			end
		end
	end
	return nil
end

function Ships.setStats(ship: Ship, stats: any, heal: boolean?)
	local frac = if ship.maxHull > 0 then ship.hull / ship.maxHull else 1
	ship.stats = stats
	ship.maxHull = stats.maxHull
	ship.hull = if heal then stats.maxHull else stats.maxHull * frac
	ship.setHp(ship.hull / ship.maxHull)
end

function Ships.setName(ship: Ship, name: string)
	ship.name = name
	local t = ship.tag:FindFirstChildOfClass("TextLabel")
	if t then
		t.Text = name
	end
end

-- World CFrame a deck-local point maps to (characters stand on top of the deck).
function Ships.deckPoint(ship: Ship, x: number, z: number): CFrame
	return ship.deck.CFrame * CFrame.new(x, 3.5, z)
end

-- Teleport the whole assembly (and optionally everyone aboard) to a pose.
function Ships.teleport(ship: Ship, pos: Vector3, heading: number, riders: { Player }?)
	local before = ship.deck.CFrame
	local cf = CFrame.new(pos) * CFrame.Angles(0, heading + math.pi, 0)
	ship.model:PivotTo(cf)
	ship.deck.AssemblyLinearVelocity = Vector3.zero
	ship.deck.AssemblyAngularVelocity = Vector3.zero
	ship.state = { x = pos.X, z = pos.Z, heading = heading, speed = 0 }
	ship.groundY = pos.Y - (World.DECK_TOP - 0.5)
	ship.groundTarget = ship.groundY
	ship.align.Position = pos
	ship.orient.CFrame = cf.Rotation
	if riders then
		for _, p in riders do
			local root = Ctx.root(p)
			if root then
				local rel = before:ToObjectSpace(root.CFrame)
				local okRel = math.abs(rel.X) < ship.width / 2
					and math.abs(rel.Z) < ship.length / 2
					and rel.Y > -2
					and rel.Y < 12
				local dest = if okRel then cf * rel else cf * CFrame.new(0, 3.5, ship.length / 2 - 10)
				local char = p.Character
				if char then
					char:PivotTo(dest)
					root.AssemblyLinearVelocity = Vector3.zero
				end
			end
		end
	end
end

-- Hull damage. Returns true when this hit sank the ship.
function Ships.damage(ship: Ship, amount: number, by: Player?, clock: number): boolean
	if not ship.alive or ship.sinking then
		return false
	end
	ship.hull = math.max(0, ship.hull - amount)
	ship.lastHitAt = clock
	if by then
		ship.damageBy[by] = (ship.damageBy[by] or 0) + amount
	end
	ship.setHp(ship.hull / ship.maxHull)
	if ship.hull <= 0 then
		local cb = ship.onSunk
		if cb then
			cb(ship, by)
		end
		return true
	end
	return false
end

function Ships.repair(ship: Ship, amount: number)
	if ship.alive and not ship.sinking then
		ship.hull = math.min(ship.maxHull, ship.hull + amount)
		ship.setHp(ship.hull / ship.maxHull)
	end
end

-- Founder into the sand, then remove (enemy ships) or leave for the caller (keepModel).
function Ships.sink(ship: Ship, keepModel: boolean?)
	if ship.sinking then
		return
	end
	ship.sinking = 0
	ship.moving = false
	ship.input = { throttle = 0, steer = 0 }
	for _, fig in ship.bots do
		Figures.remove(fig)
	end
	ship.bots = {}
	for _, fig in Figures.on(ship.deck) do
		Figures.remove(fig)
	end
	Ctx.fxAll("boom", { pos = ship.deck.Position, size = 14, color = { 255, 150, 60 } })
	local smoke = Instance.new("ParticleEmitter")
	smoke.Color = ColorSequence.new(Color3.fromRGB(80, 70, 60))
	smoke.Size = NumberSequence.new(6, 14)
	smoke.Transparency = NumberSequence.new(0.3, 1)
	smoke.Lifetime = NumberRange.new(1.5, 2.5)
	smoke.Rate = 30
	smoke.Speed = NumberRange.new(6, 12)
	smoke.Parent = ship.deck
	if not keepModel then
		task.delay(3, function()
			Ships.remove(ship)
		end)
	end
end

function Ships.remove(ship: Ship)
	ship.alive = false
	ships[ship.id] = nil
	for _, fig in ship.bots do
		Figures.remove(fig)
	end
	if ship.model.Parent then
		ship.model:Destroy()
	end
end

-- Restore a sunk player ship (it is never lost: it simply limps home).
function Ships.restore(ship: Ship)
	ship.sinking = nil
	ship.alive = true
	ships[ship.id] = ship
	local smoke = ship.deck:FindFirstChildOfClass("ParticleEmitter")
	if smoke then
		smoke:Destroy()
	end
	ship.hull = ship.maxHull
	ship.setHp(1)
end

local accum = 0
function Ships.step(dt: number, clock: number)
	accum += dt
	local probe = accum >= 0.15
	if probe then
		accum = 0
	end
	for _, ship in ships do
		if not ship.deck.Parent then
			ships[ship.id] = nil
			continue
		end
		local s = ship.state
		if ship.moving and not ship.sinking then
			local stats = ship.stats
			local motionStats = {
				maxSpeed = stats.maxSpeed * (ship.ai and ship.ai.speedMul or 1),
				accel = stats.accel,
				turnRate = stats.turnRate,
			}
			s = Ctx.ShipMotion.step(s, ship.input, motionStats, dt)
			ship.state = s
		elseif not ship.moving then
			s.speed = 0
		end
		if probe then
			-- 0 is the port's ride line; out on the dunes the walker rises and falls with the sand
			ship.groundTarget = if ship.dock
				then 0
				else (Dunes.ride(s.x, s.z, s.heading, ship.length) - Dunes.FLOOR) * 0.8 - 2
		end
		ship.groundY += (ship.groundTarget - ship.groundY) * math.min(1, dt * 3)
		local speedFrac = math.clamp(math.abs(s.speed) / math.max(1, ship.stats.maxSpeed), 0, 1)
		local bob = math.sin(clock * (2 + speedFrac * 5) + ship.id) * (0.15 + speedFrac * 0.35)
		ship.roll += ((-ship.input.steer * speedFrac * 0.09) - ship.roll) * math.min(1, dt * 3)
		local y = ship.groundY + World.DECK_TOP - 0.5 + bob
		local pitch = math.sin(clock * 3.1 + ship.id) * 0.012 * speedFrac
		local sinkRoll = 0
		if ship.sinking then
			ship.sinking = (ship.sinking :: number) + dt
			y -= (ship.sinking :: number) * 3
			sinkRoll = math.min(0.5, (ship.sinking :: number) * 0.2)
		end
		ship.align.Position = Vector3.new(s.x, y, s.z)
		ship.orient.CFrame = CFrame.Angles(0, s.heading + math.pi, 0) * CFrame.Angles(pitch, 0, ship.roll + sinkRoll)
	end
end

-- Leg stride speed for the clients (cheap attribute, 4 Hz).
function Ships.publish()
	for _, ship in ships do
		local v = math.floor(math.abs(ship.state.speed) * 10) / 10
		if ship.model:GetAttribute("Speed") ~= v then
			ship.model:SetAttribute("Speed", v)
		end
	end
end

-- Bot crewmates standing at stations on a deck.
local BOT_NAMES =
	{ "Ottoline", "Brask", "Pell", "Mirra", "Juno", "Kesk", "Tamsin", "Rook", "Halloway", "Zeb", "Ilsa", "Corin" }
local STATIONS = { Vector3.new(-5, 0, -12), Vector3.new(5, 0, -12), Vector3.new(-5, 0, 4), Vector3.new(5, 0, 4) }

function Ships.fillCrew(ship: Ship, count: number)
	while #ship.bots > count do
		local fig = table.remove(ship.bots)
		if fig then
			Figures.remove(fig)
		end
	end
	local seedName = ship.id * 13
	while #ship.bots < count do
		local i = #ship.bots + 1
		local station = STATIONS[((i - 1) % #STATIONS) + 1]
		local name = BOT_NAMES[((seedName + i) % #BOT_NAMES) + 1] .. " (bot)"
		local fig = Figures.spawn(
			ship.deck,
			station,
			"crew",
			name,
			Ctx.Config.Combat.CrewBotHp,
			Ctx.Config.Combat.CrewBotDamage
		)
		fig.owner = ship
		fig.busy = { station = station }
		table.insert(ship.bots, fig)
	end
end

function Ships.cannonOrigin(ship: Ship, i: number?): Vector3
	local tips = ship.cannonTips
	if #tips > 0 then
		local tip = tips[((i or 1) - 1) % #tips + 1]
		if tip.Parent then
			return tip.WorldPosition
		end
	end
	return (ship.deck.CFrame * CFrame.new(0, 3, -ship.length / 2)).Position
end

return Ships
