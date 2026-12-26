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
	fallSide: number,
	lastHitSide: number,
	hopAt: number?, -- seconds into stepping over a wreck
	crushed: boolean?,
	lastCause: { kind: string, captain: string? }?, -- what is taking this hull apart
	captain: string?, -- whose colours a raider sails under
	setHp: (number) -> (),
	hull: number,
	maxHull: number,
	lastHitAt: number,
	damageBy: { [Player]: number },
	roll: number,
	width: number,
	length: number,
	cannonTips: { Attachment },
	helmPrompt: ProximityPrompt?,
	sector: string?,
	onSunk: ((Ship, Player?) -> ())?,
}

local ships: { [number]: Ship } = {}
local serial = 0

Ships.onHelm = nil :: ((Player, Ship) -> ())?

local DIMS: { [string]: { w: number, l: number, legs: number, sails: number } } = {
	corsair = { w = 18, l = 40, legs = 6, sails = 1 },
	raider = { w = 12, l = 28, legs = 4, sails = 1 },
	escort = { w = 14, l = 32, legs = 6, sails = 2 },
	caravan = { w = 24, l = 56, legs = 8, sails = 2 },
}

local function c3(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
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
		Transparency = 1,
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

-- Publish what this walker wears. The clients sculpt hull, sails, legs and guns from these attributes;
-- the server only keeps the deck, its rails and the muzzle points.
function Ships.dress(ship: Ship, tiers: { [string]: number }, sailId: string?, extras: { [string]: boolean }?)
	local m = ship.model
	m:SetAttribute("Sails", tiers.sails or 1)
	m:SetAttribute("Legs", tiers.legs or 1)
	m:SetAttribute("HullTier", tiers.hull or 1)
	m:SetAttribute("Cannons", tiers.cannons or 1)
	m:SetAttribute("Harpoon", tiers.harpoon or 1)
	m:SetAttribute("Hold", tiers.hold or 1)
	m:SetAttribute("SailId", sailId or "sail_canvas")
	m:SetAttribute("BoneProw", extras ~= nil and extras.fig_bone == true)
	m:SetAttribute("Gilded", extras ~= nil and extras.lantern_gilded == true)
	local guns = 2 + (if ship.stats then ship.stats.barrels or 1 else 1)
	if guns == #ship.cannonTips / 2 then
		return
	end
	for _, tip in ship.cannonTips do
		tip:Destroy()
	end
	ship.cannonTips = {}
	m:SetAttribute("Guns", guns)
	for _, side in { -1, 1 } do
		for i = 1, guns do
			local tip = Instance.new("Attachment")
			tip.Name = "Muzzle"
			tip.Position = Vector3.new(side * (ship.width / 2 + 3), 2.6, Ships.gunZ(ship.length, guns, i))
			tip.Parent = ship.deck
			table.insert(ship.cannonTips, tip)
		end
	end
end

function Ships.gunZ(length: number, guns: number, i: number): number
	return (i - (guns + 1) / 2) * math.min(5.4, length * 0.6 / guns) - 2
end

local function buildHull(ship: Ship)
	local deck = ship.deck
	local w, l = ship.width, ship.length
	local rail = Color3.fromRGB(128, 70, 60)
	local mat = Enum.Material.SmoothPlastic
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
		Transparency = 1,
		Anchored = false,
		CanCollide = true,
		CollisionGroup = "Ships",
		CustomPhysicalProperties = PhysicalProperties.new(0.6, 0.9, 0, 1, 1),
	})
	deck.Parent = model
	model.PrimaryPart = deck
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
	local lastHp = -1
	local function setHp(frac: number)
		local f = math.floor(math.clamp(frac, 0, 1) * 250 + 0.5) / 250
		if f ~= lastHp then
			lastHp = f
			model:SetAttribute("Hp", f)
		end
	end
	setHp(1)
	model:SetAttribute("Kind", kind)
	model:SetAttribute("Title", name)
	local look_ = cf.LookVector
	local ship: Ship = {
		id = serial,
		kind = kind,
		name = name,
		model = model,
		deck = deck,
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
		fallSide = 1,
		lastHitSide = 0,
		lastCause = nil,
		captain = nil,
		setHp = setHp,
		hull = stats.maxHull,
		maxHull = stats.maxHull,
		lastHitAt = -100,
		damageBy = {},
		roll = 0,
		width = dims.w,
		length = dims.l,
		cannonTips = {},
		helmPrompt = nil,
		sector = nil,
		onSunk = nil,
	}
	buildHull(ship)
	Ships.dress(ship, { sails = dims.sails * 3, legs = 1, cannons = 1, hold = 1 }, nil, nil)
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
	ship.model:SetAttribute("Title", name)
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

-- Enemies slow down with every leg you shoot off them. Your own ship only looks it.
local function limp(ship: Ship): number
	local c = Ctx.Config.Combat
	local lost = Ctx.Gunnery.legsLost(ship.hull / math.max(1, ship.maxHull), 2, c.LegSteps)
	return Ctx.Gunnery.limp(lost, c.LimpPerLeg)
end

-- Hull damage. Returns true when this hit sank the ship.
function Ships.damage(ship: Ship, amount: number, by: Player?, clock: number): boolean
	if not ship.alive or ship.sinking then
		return false
	end
	local maxHull = math.max(1, ship.maxHull)
	local beforeRatio = ship.hull / maxHull
	ship.hull = math.max(0, ship.hull - amount)
	local afterRatio = ship.hull / maxHull
	ship.lastHitAt = clock
	if by then
		ship.damageBy[by] = (ship.damageBy[by] or 0) + amount
	end
	ship.setHp(afterRatio)
	if ship.ai and ship.hull > 0 then
		local steps = Ctx.Config.Combat.LegSteps
		local snapped = Ctx.Gunnery.legHit(beforeRatio, afterRatio, 2, steps)
		if snapped > 0 then
			local lost = Ctx.Gunnery.legsLost(afterRatio, 2, steps)
			ship.model:SetAttribute("LegsLost", lost)
			Ctx.fxAll("legSnap", {
				shipId = ship.id,
				pos = ship.deck.Position,
				lost = lost,
				snapped = snapped,
			})
		end
	end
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
	ship.model:SetAttribute("Sinking", true)
	-- which side gives way: the one that took the last shot
	ship.fallSide = if ship.lastHitSide ~= 0 then ship.lastHitSide else (if ship.id % 2 == 0 then 1 else -1)
	ship.model:SetAttribute("FallSide", ship.fallSide)
	ship.crushed = ship.ai ~= nil and ship.ai.trampled == true
	Ctx.fxAll("fall", {
		shipId = ship.id,
		pos = ship.deck.Position,
		side = ship.fallSide,
		under = if ship.crushed then ship.ai.targetShip.id else nil,
	})
	if not keepModel then
		task.delay(7, function()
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
	ship.model:SetAttribute("Sinking", nil)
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
				maxSpeed = stats.maxSpeed * (if ship.ai then (ship.ai.speedMul or 1) * limp(ship) else 1),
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
				else math.max(
					(Dunes.ride(s.x, s.z, s.heading, ship.length) - Dunes.FLOOR) * 0.8 - 2,
					-- the hull hangs up to 8 below the deck: lift it clear of a crest it would cut through
					Dunes.peak(s.x, s.z, s.heading, ship.length) + 4
				)
		end
		ship.groundY += (ship.groundTarget - ship.groundY) * math.min(1, dt * 3)
		local speedFrac = math.clamp(math.abs(s.speed) / math.max(1, ship.stats.maxSpeed), 0, 1)
		local bob = math.sin(clock * (2 + speedFrac * 5) + ship.id) * (0.15 + speedFrac * 0.35)
		ship.roll += ((-ship.input.steer * speedFrac * 0.09) - ship.roll) * math.min(1, dt * 3)
		local y = ship.groundY + World.DECK_TOP - 0.5 + bob
		local pitch = math.sin(clock * 3.1 + ship.id) * 0.012 * speedFrac
		local sinkRoll = 0
		if ship.hopAt then
			-- up and over the wreck: bow first, then down hard on the far side
			local t = ship.hopAt + dt
			ship.hopAt = if t < 1.1 then t else nil
			local f = math.min(1, t / 1.1)
			y += math.sin(f * math.pi) * 7.5
			pitch += math.sin(f * math.pi * 2) * 0.2
		end
		if ship.sinking then
			-- legs buckle, the hull drops, bounces once and slides down the lee of the dune
			local t = (ship.sinking :: number) + dt
			ship.sinking = t
			local drop = ship.groundY - (ship.groundTarget - 6.5)
			local f = if ship.crushed then math.clamp(t / 0.35, 0, 1) else math.clamp((t - 0.35) / 0.9, 0, 1)
			local bounce = if t > 1.25 and t < 1.75 then math.sin((t - 1.25) * math.pi * 2) * 1.6 else 0
			y += -(drop + 6.5) * f * f + bounce - math.max(0, t - 5) * 5
			sinkRoll = -ship.fallSide * math.min(0.3, t * t * 0.22)
			if t > 1.1 and t < 3.4 and not ship.crushed then
				local slide = (3.4 - t) * 7 * dt
				s.x += math.sin(s.heading) * slide
				s.z += math.cos(s.heading) * slide
			end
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

-- Muzzle i of the side facing a world point (guns ripple bow to stern).
function Ships.cannonOrigin(ship: Ship, i: number, toward: Vector3): (Vector3, number)
	local rel = ship.deck.CFrame:PointToObjectSpace(toward)
	local side = if rel.X < 0 then 0 else 1
	local per = #ship.cannonTips / 2
	if per >= 1 then
		local tip = ship.cannonTips[side * per + (i - 1) % per + 1]
		if tip and tip.Parent then
			return tip.WorldPosition, side * 2 - 1
		end
	end
	return (ship.deck.CFrame * CFrame.new(0, 3, -ship.length / 2)).Position, side * 2 - 1
end

return Ships
