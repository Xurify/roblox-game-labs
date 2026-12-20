--!strict
-- Authoritative airship simulation, procedural modular hull builder,
-- welded ship-local crewmates, hull breaches, Storm Wall shove,
-- 10 Hz ShipSnap broadcasts, and PassengerPose validation.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local ShipFrame = require(ReplicatedStorage.Shared.Sim.ShipFrame)
local ShipMotion = require(ReplicatedStorage.Shared.Sim.ShipMotion)
local ShipStats = require(ReplicatedStorage.Shared.Sim.ShipStats)
local BotBrain = require(ReplicatedStorage.Shared.Sim.BotBrain)

local Build = require(script.Parent.Build)
local Clock = require(script.Parent.Clock)
local Net = require(script.Parent.Net)
local World = require(script.Parent.World)

export type Breach = {
	id: number,
	localPos: Vector3,
	progress: number,
	part: BasePart,
}

export type CrewMember = {
	name: string,
	model: Model,
	weld: Weld,
	localPos: Vector3,
	taskKind: "patch" | "cannon" | "idle",
	taskTarget: number,
	fireCooldown: number,
}

export type Ship = {
	id: string,
	ownerPlayer: Player?,
	ownerUserId: number,
	ownerName: string,
	isBot: boolean,
	loadout: ShipStats.Loadout,
	stats: ShipStats.Stats,
	style: { hull: number, sail: number },
	state: ShipMotion.State,
	controls: ShipMotion.Controls,
	env: { windX: number, windZ: number },
	hp: number,
	maxHp: number,
	holdCount: number,
	sinking: boolean,
	sinkAt: number,
	stormWarnAt: number,
	stormShoveAt: number,
	circleTest: boolean,
	model: Model,
	root: BasePart,
	winchTip: BasePart,
	helmPosLocal: Vector3,
	cannonMounts: { Vector3 },
	idlePosts: { Vector3 },
	breaches: { Breach },
	nextBreachId: number,
	crew: { CrewMember },
	hpLabel: TextLabel?,
}

local Ships = {}

local shipsById: { [string]: Ship } = {}
local shipsByPlayer: { [Player]: Ship } = {}
local snapAccumulator = 0

-- Callbacks wired by Main.server.luau
Ships.canCrossStormWall = function(_ship: Ship): boolean
	return false
end
Ships.onShipSunk = function(_ship: Ship) end
Ships.onShipRespawned = function(_ship: Ship) end
Ships.onCrewFire = function(_ship: Ship, _mountWorld: Vector3, _targetPos: Vector3) end

local function resolveColor(list: { { number } }, index: number, premium: { number }): Color3
	if index == 99 then
		return Build.rgb(premium)
	end
	local clamped = math.clamp(math.floor(index), 1, #list)
	return Build.rgb(list[clamped])
end

local function poseToCFrame(state: ShipMotion.State): CFrame
	local xform = ShipFrame.pose(state)
	return CFrame.new(ShipFrame.components(xform))
end

local function buildShipGeometry(ship: Ship)
	-- Remove old visuals while keeping the Model container
	for _, child in ship.model:GetChildren() do
		child:Destroy()
	end
	ship.cannonMounts = {}
	ship.idlePosts = {}
	ship.crew = {}
	ship.breaches = {}

	local stats = ship.stats
	local length = stats.length
	local beam = stats.beam
	local halfL = length / 2
	local halfB = beam / 2
	local hullColor = resolveColor(Config.Styles.HullColors, ship.style.hull, Config.Styles.PremiumHull)
	local sailColor = resolveColor(Config.Styles.SailColors, ship.style.sail, Config.Styles.PremiumSail)
	local trimColor = Color3.fromRGB(198, 162, 74)
	local cf = poseToCFrame(ship.state)

	-- Anchored root deck slab: welded children follow Root.CFrame cleanly
	local root = Build.part(ship.model, "Root", Vector3.new(beam, 1.6, length), cf, {
		color = hullColor,
		material = Enum.Material.WoodPlanks,
		anchored = true,
		collide = true,
	})
	ship.root = root
	ship.model.PrimaryPart = root

	local function addPart(name: string, size: Vector3, localCf: CFrame, opts: Build.PartOpts): BasePart
		local optsCopy: Build.PartOpts = {
			color = opts.color,
			material = opts.material,
			shape = opts.shape,
			anchored = false,
			collide = opts.collide,
			transparency = opts.transparency,
			query = opts.query,
			wedge = opts.wedge,
		}
		local part = Build.part(ship.model, name, size, cf * localCf, optsCopy)
		Build.weld(root, part)
		return part
	end

	-- Lower keel belly
	addPart("KeelBelly", Vector3.new(beam * 0.72, 3.2, length * 0.86), CFrame.new(0, -2.2, 0), {
		color = hullColor:Lerp(Color3.fromRGB(40, 32, 26), 0.35),
		material = Enum.Material.Wood,
		collide = true,
	})

	-- Bow prow wedge (pointing -Z)
	addPart(
		"BowProw",
		Vector3.new(beam * 0.85, 4.4, 8),
		CFrame.new(0, -0.4, -halfL - 3.6) * CFrame.Angles(0, math.pi, 0),
		{
			color = hullColor,
			material = Enum.Material.WoodPlanks,
			wedge = true,
			collide = true,
		}
	)

	-- Low side gunwales so players can walk deck safely and jump over cleanly
	local railHeight = 2.0
	addPart("PortRail", Vector3.new(0.8, railHeight, length), CFrame.new(-halfB + 0.4, 1.6, 0), {
		color = hullColor:Lerp(Color3.fromRGB(255, 255, 255), 0.12),
		material = Enum.Material.Wood,
		collide = true,
	})
	addPart("StarboardRail", Vector3.new(0.8, railHeight, length), CFrame.new(halfB - 0.4, 1.6, 0), {
		color = hullColor:Lerp(Color3.fromRGB(255, 255, 255), 0.12),
		material = Enum.Material.Wood,
		collide = true,
	})
	addPart("SternRail", Vector3.new(beam, railHeight, 0.8), CFrame.new(0, 1.6, halfL - 0.4), {
		color = hullColor,
		material = Enum.Material.Wood,
		collide = true,
	})

	-- Helm pedestal & wheel near stern
	local helmZ = halfL - 5
	ship.helmPosLocal = Vector3.new(0, 3.8, helmZ + 2.2)
	addPart("HelmPost", Vector3.new(1.2, 3.2, 1.2), CFrame.new(0, 2.4, helmZ), {
		color = trimColor,
		material = Enum.Material.Metal,
		collide = false,
	})
	addPart("HelmWheel", Vector3.new(2.8, 2.8, 0.4), CFrame.new(0, 3.8, helmZ + 0.6), {
		color = Color3.fromRGB(115, 76, 42),
		material = Enum.Material.Wood,
		shape = Enum.PartType.Cylinder,
		collide = false,
	})

	-- Bow grapple winch (scales visually with Winch level)
	local winchLvl = ship.loadout.Winch
	addPart("WinchBase", Vector3.new(2.6, 2.2, 2.6), CFrame.new(0, 1.9, -halfL + 2.6), {
		color = trimColor,
		material = Enum.Material.Metal,
		collide = false,
	})
	local winchTip = addPart(
		"WinchTip",
		Vector3.new(1.2 + winchLvl * 0.2, 1.2 + winchLvl * 0.2, 2.4 + winchLvl * 0.4),
		CFrame.new(0, 3.2, -halfL + 1.2),
		{
			color = if winchLvl >= 4 then Color3.fromRGB(110, 235, 255) else Color3.fromRGB(245, 200, 90),
			material = Enum.Material.Neon,
			collide = false,
		}
	)
	ship.winchTip = winchTip

	-- Rig (sails and/or rotors based on Rig level 1..5)
	local rigLvl = ship.loadout.Rig
	local mastCount = if rigLvl >= 2 then 2 else 1
	for mastIndex = 1, mastCount do
		local mastZ = if mastCount == 1 then -2 else (if mastIndex == 1 then -halfL * 0.35 else halfL * 0.18)
		local mastH = 16 + rigLvl * 2.5
		addPart("Mast_" .. tostring(mastIndex), Vector3.new(1.2, mastH, 1.2), CFrame.new(0, mastH / 2 + 0.8, mastZ), {
			color = Color3.fromRGB(118, 88, 56),
			material = Enum.Material.Wood,
			collide = false,
		})
		-- Billowing sail
		local sailWidth = beam * (0.95 + rigLvl * 0.08)
		local sailHeight = mastH * 0.52
		addPart(
			"Sail_" .. tostring(mastIndex),
			Vector3.new(sailWidth, sailHeight, 0.5),
			CFrame.new(0, mastH * 0.62, mastZ - 0.8),
			{
				color = sailColor,
				material = if rigLvl >= 5 then Enum.Material.Neon else Enum.Material.Fabric,
				collide = false,
			}
		)
		-- Overhead rotor blades for Rig 3+
		if rigLvl >= 3 then
			local rotorHub = addPart(
				"RotorHub_" .. tostring(mastIndex),
				Vector3.new(1.6, 1.6, 1.6),
				CFrame.new(0, mastH + 1.6, mastZ),
				{
					color = trimColor,
					material = Enum.Material.Metal,
					collide = false,
				}
			)
			rotorHub:SetAttribute("IsRotor", true)
			addPart(
				"RotorBladeA_" .. tostring(mastIndex),
				Vector3.new(beam * 1.4, 0.3, 1.1),
				CFrame.new(0, mastH + 2.0, mastZ),
				{
					color = Color3.fromRGB(215, 224, 236),
					material = Enum.Material.Metal,
					collide = false,
				}
			)
			addPart(
				"RotorBladeB_" .. tostring(mastIndex),
				Vector3.new(1.1, 0.3, beam * 1.4),
				CFrame.new(0, mastH + 2.0, mastZ),
				{
					color = Color3.fromRGB(215, 224, 236),
					material = Enum.Material.Metal,
					collide = false,
				}
			)
		end
	end

	-- Engine nacelles on stern quarters (scale with Engine level 1..5)
	local engineLvl = ship.loadout.Engine
	local engineColor = if engineLvl >= 5
		then Color3.fromRGB(175, 95, 255)
		elseif engineLvl >= 3 then Color3.fromRGB(95, 215, 255)
		else Color3.fromRGB(255, 165, 75)
	local sideOffsets = if engineLvl >= 2 then { -halfB - 1.2, halfB + 1.2 } else { 0 }
	for engineIndex, xOff in sideOffsets do
		local zOff = halfL + (if xOff == 0 then 1.6 else -2.5)
		local nacelle = addPart(
			"Engine_" .. tostring(engineIndex),
			Vector3.new(2.4 + engineLvl * 0.25, 2.4 + engineLvl * 0.25, 4.4 + engineLvl * 0.4),
			CFrame.new(xOff, 0.2, zOff),
			{
				color = Color3.fromRGB(78, 84, 92),
				material = Enum.Material.Metal,
				collide = false,
			}
		)
		local glow = addPart(
			"EngineGlow_" .. tostring(engineIndex),
			Vector3.new(1.6, 1.6, 0.6),
			CFrame.new(xOff, 0.2, zOff + 2.2 + engineLvl * 0.2),
			{
				color = engineColor,
				material = Enum.Material.Neon,
				collide = false,
			}
		)
		Build.emitter(glow, engineColor, 8 + engineLvl * 4, 1.1 + engineLvl * 0.2, 6 + engineLvl * 2, 0.7)
		nacelle:SetAttribute("EnginePart", true)
	end

	-- Cannons along port & starboard gunwales
	local mounts = stats.mounts
	for mountIndex = 1, mounts do
		local side = if mountIndex % 2 == 1 then -1 else 1
		local pairIndex = math.ceil(mountIndex / 2)
		local pairsTotal = math.max(1, math.ceil(mounts / 2))
		local zSpread = length * 0.52
		local zPos = -zSpread / 2 + (pairIndex - 0.5) * (zSpread / pairsTotal)
		local xPos = side * (halfB - 1.2)
		addPart(
			"Cannon_" .. tostring(mountIndex),
			Vector3.new(3.4, 1.2, 1.2),
			CFrame.new(xPos + side * 0.8, 2.5, zPos),
			{
				color = Color3.fromRGB(48, 52, 58),
				material = Enum.Material.Metal,
				collide = false,
			}
		)
		table.insert(ship.cannonMounts, Vector3.new(xPos - side * 1.4, 3.8, zPos))
	end

	-- Idle posts around the deck for bot crewmates
	ship.idlePosts = {
		Vector3.new(-halfB + 2.6, 3.8, -halfL * 0.25),
		Vector3.new(halfB - 2.6, 3.8, -halfL * 0.25),
		Vector3.new(-halfB + 2.6, 3.8, halfL * 0.2),
		Vector3.new(halfB - 2.6, 3.8, halfL * 0.2),
	}

	-- Spawn bot crewmates welded directly to Root via Weld.C0 (zero drift by construction!)
	local crewCount = math.clamp(
		Config.Bots.CrewPerShip + (ship.loadout.Hull - 1),
		Config.Bots.CrewPerShip,
		Config.Bots.CrewPerShipMax
	)
	local crewShirts = {
		Color3.fromRGB(72, 148, 212),
		Color3.fromRGB(218, 128, 62),
		Color3.fromRGB(88, 178, 114),
		Color3.fromRGB(174, 108, 212),
	}
	for crewIndex = 1, crewCount do
		local crewName = Config.Bots.CrewNames[(crewIndex - 1) % #Config.Bots.CrewNames + 1]
		local startLocal = ship.idlePosts[(crewIndex - 1) % #ship.idlePosts + 1]
		local figModel, torso = Build.figure(
			ship.model,
			"Crew_" .. crewName,
			cf * CFrame.new(startLocal),
			crewShirts[(crewIndex - 1) % #crewShirts + 1],
			false
		)
		local weld = Instance.new("Weld")
		weld.Name = "ShipDeckWeld"
		weld.Part0 = root
		weld.Part1 = torso
		weld.C0 = CFrame.new(startLocal)
		weld.C1 = CFrame.new()
		weld.Parent = torso

		Build.billboard(torso, crewName .. " (Crew)", 3.8, Color3.fromRGB(215, 240, 255), 110, 140)
		table.insert(ship.crew, {
			name = crewName,
			model = figModel,
			weld = weld,
			localPos = startLocal,
			taskKind = "idle" :: "patch" | "cannon" | "idle",
			taskTarget = crewIndex,
			fireCooldown = 0,
		})
	end

	-- Floating ship nameplate above the deck
	local titleColor = if ship.isBot then Color3.fromRGB(255, 212, 130) else Color3.fromRGB(165, 238, 255)
	local _, label = Build.billboard(root, ship.ownerName, 16, titleColor, 340, 220)
	ship.hpLabel = label

	-- Sync attributes for client ShipPredictor & HUD
	ship.model:SetAttribute("ShipId", ship.id)
	ship.model:SetAttribute("OwnerUserId", ship.ownerUserId)
	ship.model:SetAttribute("OwnerName", ship.ownerName)
	ship.model:SetAttribute("IsBot", ship.isBot)
	ship.model:SetAttribute("Loadout", ShipStats.encode(ship.loadout))
	ship.model:SetAttribute("Hp", ship.hp)
	ship.model:SetAttribute("MaxHp", ship.maxHp)
	ship.model:SetAttribute("HoldCount", ship.holdCount)
	ship.model:SetAttribute("CargoMax", stats.cargo)
	ship.model:SetAttribute("Sinking", ship.sinking)
end

function Ships.create(
	id: string,
	ownerPlayer: Player?,
	ownerName: string,
	isBot: boolean,
	loadout: ShipStats.Loadout,
	style: { hull: number, sail: number },
	spawnPos: Vector3,
	yaw: number
): Ship
	local clamped = ShipStats.clamp(Config.Ship, loadout)
	local stats = ShipStats.compute(Config.Ship, clamped)
	local model = Instance.new("Model")
	model.Name = "Ship_" .. id
	model.Parent = World.ShipsFolder

	local ship: Ship = {
		id = id,
		ownerPlayer = ownerPlayer,
		ownerUserId = if ownerPlayer then ownerPlayer.UserId else 0,
		ownerName = ownerName,
		isBot = isBot,
		loadout = clamped,
		stats = stats,
		style = { hull = style.hull, sail = style.sail },
		state = ShipMotion.new(spawnPos.X, spawnPos.Y, spawnPos.Z, yaw),
		controls = ShipMotion.idle(),
		env = { windX = 0, windZ = 0 },
		hp = stats.hp,
		maxHp = stats.hp,
		holdCount = 0,
		sinking = false,
		sinkAt = 0,
		stormWarnAt = 0,
		stormShoveAt = 0,
		circleTest = false,
		model = model,
		root = Instance.new("Part"),
		winchTip = Instance.new("Part"),
		helmPosLocal = Vector3.new(0, 3.8, 12),
		cannonMounts = {},
		idlePosts = {},
		breaches = {},
		nextBreachId = 1,
		crew = {},
		hpLabel = nil,
	}

	buildShipGeometry(ship)
	shipsById[id] = ship
	if ownerPlayer then
		shipsByPlayer[ownerPlayer] = ship
	end
	return ship
end

function Ships.rebuild(ship: Ship, loadout: ShipStats.Loadout, style: { hull: number, sail: number })
	local clamped = ShipStats.clamp(Config.Ship, loadout)
	local hpRatio = if ship.maxHp > 0 then math.clamp(ship.hp / ship.maxHp, 0.2, 1) else 1
	ship.loadout = clamped
	ship.stats = ShipStats.compute(Config.Ship, clamped)
	ship.style = { hull = style.hull, sail = style.sail }
	ship.maxHp = ship.stats.hp
	ship.hp = math.max(1, math.floor(ship.maxHp * hpRatio))
	buildShipGeometry(ship)
end

function Ships.destroy(ship: Ship)
	shipsById[ship.id] = nil
	if ship.ownerPlayer and shipsByPlayer[ship.ownerPlayer] == ship then
		shipsByPlayer[ship.ownerPlayer] = nil
	end
	if ship.model.Parent then
		ship.model:Destroy()
	end
end

function Ships.getById(id: string): Ship?
	return shipsById[id]
end

function Ships.getByPlayer(player: Player): Ship?
	return shipsByPlayer[player]
end

function Ships.all(): { [string]: Ship }
	return shipsById
end

function Ships.poseCFrame(ship: Ship): CFrame
	return poseToCFrame(ship.state)
end

function Ships.worldPosition(ship: Ship): Vector3
	return Vector3.new(ship.state.x, ship.state.y, ship.state.z)
end

function Ships.placePlayerOnDeck(player: Player, ship: Ship)
	local character = player.Character
	if not character then
		return
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return
	end
	local targetCf = poseToCFrame(ship.state) * CFrame.new(ship.helmPosLocal)
	hrp.CFrame = CFrame.new(targetCf.Position) * CFrame.Angles(0, ship.state.yaw, 0)
	hrp.AssemblyLinearVelocity = Vector3.zero
	character:SetAttribute("BoardedShipId", ship.id)
	character:SetAttribute("ShipLocalCFrame", CFrame.new(ship.helmPosLocal))
end

-- Opens a visible breach on deck in ship-local coordinates.
function Ships.addBreach(ship: Ship)
	if #ship.breaches >= 4 or ship.sinking then
		return
	end
	local halfL = ship.stats.length * 0.35
	local halfB = ship.stats.beam * 0.32
	local localPos = Vector3.new((math.random() * 2 - 1) * halfB, 1.0, (math.random() * 2 - 1) * halfL)
	local breachId = ship.nextBreachId
	ship.nextBreachId += 1

	local cf = poseToCFrame(ship.state) * CFrame.new(localPos)
	local part = Build.part(ship.model, "Breach_" .. tostring(breachId), Vector3.new(3.2, 0.5, 3.2), cf, {
		color = Color3.fromRGB(255, 68, 42),
		material = Enum.Material.Neon,
		anchored = false,
		collide = false,
	})
	Build.weld(ship.root, part)
	Build.emitter(part, Color3.fromRGB(255, 110, 40), 14, 1.4, 7, 0.8)
	Build.billboard(part, "HULL BREACH", 3.5, Color3.fromRGB(255, 110, 80), 120, 140)

	table.insert(ship.breaches, {
		id = breachId,
		localPos = localPos,
		progress = 0,
		part = part,
	})
end

function Ships.clearBreaches(ship: Ship)
	for _, breach in ship.breaches do
		if breach.part.Parent then
			breach.part:Destroy()
		end
	end
	ship.breaches = {}
end

function Ships.patchOneBreach(ship: Ship): boolean
	local breach = ship.breaches[1]
	if not breach then
		return false
	end
	if breach.part.Parent then
		breach.part:Destroy()
	end
	table.remove(ship.breaches, 1)
	ship.hp = math.min(ship.maxHp, ship.hp + 15)
	ship.model:SetAttribute("Hp", math.floor(ship.hp))
	return true
end

function Ships.damage(ship: Ship, amount: number, now: number, rookieProtected: boolean?)
	if ship.sinking or amount <= 0 then
		return
	end
	local finalDamage = if rookieProtected then amount * 0.5 else amount
	ship.hp = math.max(0, ship.hp - finalDamage)
	ship.model:SetAttribute("Hp", math.floor(ship.hp))

	if finalDamage >= Config.Ship.BreachDamage then
		Ships.addBreach(ship)
	end

	Net.fx({ kind = "shipHit", pos = Ships.worldPosition(ship), shipId = ship.id })

	if ship.hp <= 0 then
		ship.sinking = true
		ship.sinkAt = now + Config.Ship.SinkSeconds
		ship.controls = ShipMotion.idle()
		ship.circleTest = false
		ship.model:SetAttribute("Sinking", true)
		Ships.onShipSunk(ship)
	end
end

function Ships.repairAtDock(ship: Ship, dockPosition: Vector3)
	ship.sinking = false
	ship.sinkAt = 0
	ship.hp = ship.maxHp
	ship.controls = ShipMotion.idle()
	ship.state.speed = 0
	ship.state.vy = 0
	ship.state.yawRate = 0
	ship.state.pitch = 0
	ship.state.roll = 0
	-- Park cleanly beside the dock pier
	ship.state.x = dockPosition.X + 44
	ship.state.y = dockPosition.Y + 4
	ship.state.z = dockPosition.Z - 22
	ship.state.yaw = 0
	Ships.clearBreaches(ship)
	ship.root.CFrame = poseToCFrame(ship.state)
	ship.model:SetAttribute("Hp", ship.hp)
	ship.model:SetAttribute("Sinking", false)
	if ship.ownerPlayer then
		Ships.placePlayerOnDeck(ship.ownerPlayer, ship)
	end
	Ships.onShipRespawned(ship)
end

-- Counts how many OTHER real players are standing aboard `ship` (for co-play bonus).
function Ships.otherPlayersAboard(ship: Ship): { Player }
	local others: { Player } = {}
	for _, player in Players:GetPlayers() do
		if player ~= ship.ownerPlayer then
			local character = player.Character
			if character and character:GetAttribute("BoardedShipId") == ship.id then
				table.insert(others, player)
			end
		end
	end
	return others
end

function Ships.startPassengerListener()
	Net.PassengerPose.OnServerEvent:Connect(function(player: Player, shipId: any, localCf: any)
		if type(shipId) ~= "string" then
			return
		end
		local character = player.Character
		if not character then
			return
		end
		if shipId == "" then
			character:SetAttribute("BoardedShipId", "")
			return
		end
		local ship = shipsById[shipId]
		if not ship or typeof(localCf) ~= "CFrame" then
			return
		end
		local cf = localCf :: CFrame
		local pos = cf.Position
		-- Reject NaN or absurdly out-of-bounds local coordinates
		if pos.X ~= pos.X or pos.Y ~= pos.Y or pos.Z ~= pos.Z then
			return
		end
		local bounds: ShipFrame.Bounds = {
			halfLength = ship.stats.length / 2,
			halfBeam = ship.stats.beam / 2,
			top = 24,
			bottom = -6,
		}
		if not ShipFrame.inBounds({ x = pos.X, y = pos.Y, z = pos.Z }, bounds, Config.Ship.AttachMargin + 6) then
			return
		end
		character:SetAttribute("BoardedShipId", shipId)
		character:SetAttribute("ShipLocalCFrame", cf)
	end)
end

-- Steps crewmate ship-local movement, breach patching, and cannon firing.
local function stepCrew(ship: Ship, dt: number, hostilePos: Vector3?, hostileVel: Vector3?)
	local breachIds: { number } = {}
	for _, breach in ship.breaches do
		table.insert(breachIds, breach.id)
	end
	local tasks = BotBrain.assignCrew(#ship.crew, breachIds, #ship.cannonMounts, hostilePos ~= nil)

	for index, member in ship.crew do
		local assignment = tasks[index]
		if not assignment then
			continue
		end
		member.taskKind = assignment.kind
		member.taskTarget = assignment.target
		member.fireCooldown = math.max(0, member.fireCooldown - dt)

		local targetLocal = ship.idlePosts[(index - 1) % #ship.idlePosts + 1]
		local targetBreach: Breach? = nil

		if assignment.kind == "patch" then
			for _, breach in ship.breaches do
				if breach.id == assignment.target then
					targetBreach = breach
					targetLocal = Vector3.new(breach.localPos.X, 3.8, breach.localPos.Z)
					break
				end
			end
		elseif assignment.kind == "cannon" and ship.cannonMounts[assignment.target] then
			targetLocal = ship.cannonMounts[assignment.target]
		end

		-- Walk smoothly in ship-local space (zero world-space drift!)
		local delta = targetLocal - member.localPos
		local dist = delta.Magnitude
		local walkStep = 11 * dt
		if dist > 0.25 then
			local move = if dist <= walkStep then delta else delta.Unit * walkStep
			member.localPos += move
			local faceYaw = math.atan2(-delta.X, -delta.Z)
			member.weld.C0 = CFrame.new(member.localPos) * CFrame.Angles(0, faceYaw, 0)
		else
			-- At station: perform patching or cannon firing
			if assignment.kind == "patch" and targetBreach then
				targetBreach.progress += dt
				if targetBreach.progress >= Config.Ship.BreachPatchSeconds then
					for bIdx, breach in ship.breaches do
						if breach.id == targetBreach.id then
							if breach.part.Parent then
								breach.part:Destroy()
							end
							table.remove(ship.breaches, bIdx)
							ship.hp = math.min(ship.maxHp, ship.hp + 12)
							ship.model:SetAttribute("Hp", math.floor(ship.hp))
							break
						end
					end
				end
			elseif assignment.kind == "cannon" and hostilePos and member.fireCooldown <= 0 then
				member.fireCooldown = 2.4
				local mountWorld = poseToCFrame(ship.state):PointToWorldSpace(targetLocal)
				local vel = hostileVel or Vector3.zero
				local ax, ay, az = BotBrain.leadTarget(
					mountWorld.X,
					mountWorld.Y,
					mountWorld.Z,
					hostilePos.X,
					hostilePos.Y,
					hostilePos.Z,
					vel.X,
					vel.Y,
					vel.Z,
					220
				)
				Ships.onCrewFire(ship, mountWorld, Vector3.new(ax, ay, az))
			end
		end
	end
end

function Ships.step(
	dt: number,
	now: number,
	elapsedSeconds: number,
	surgeActive: boolean,
	nearestHostile: (Ship) -> (Vector3?, Vector3?)
)
	local snapPayload: { [string]: any } = {}
	local sendSnap = false
	snapAccumulator += dt
	if snapAccumulator >= 1 / Config.Ship.SnapshotHz then
		snapAccumulator = 0
		sendSnap = true
	end

	for _, ship in shipsById do
		if ship.sinking then
			ship.state.y = math.max(Config.World.CloudSea - 10, ship.state.y - 12 * dt)
			ship.state.pitch = math.max(-0.5, ship.state.pitch - 0.15 * dt)
			ship.state.roll += 0.25 * dt
			ship.root.CFrame = poseToCFrame(ship.state)
			if now >= ship.sinkAt then
				-- Respawn at Haven Spire (or nearest allowed dock handled by callback)
				local dockPos = Config.World.Docks[1].pos
				Ships.repairAtDock(ship, Vector3.new(dockPos[1], dockPos[2], dockPos[3]))
			end
		else
			-- Tester 30-degree bank circle mode for effortless walkable-deck verification
			if ship.circleTest then
				ship.controls = { throttle = 0.75, steer = 1, lift = 0 }
			end

			-- Environmental wind & gusts
			local env = World.windAt(ship.state.x, ship.state.z, elapsedSeconds, surgeActive, ship.stats.gustResist)
			ship.env = env
			ShipMotion.step(ship.state, ship.controls, ship.stats, env, dt)

			-- Soft Storm Wall gate with 1.5s telegraph
			local radial = math.sqrt(ship.state.x * ship.state.x + ship.state.z * ship.state.z)
			local wallInner = Config.World.StormWallRadius - Config.World.StormWallThickness * 0.5
			if radial >= wallInner and not Ships.canCrossStormWall(ship) then
				if ship.stormWarnAt == 0 then
					ship.stormWarnAt = now
					ship.stormShoveAt = now + 1.5
					if ship.ownerPlayer then
						Net.announce(
							"STORM WALL AHEAD! Forge a Storm Keel to pass.",
							Color3.fromRGB(130, 210, 255),
							ship.ownerPlayer
						)
						Net.fx({ kind = "stormWarn", shipId = ship.id }, ship.ownerPlayer)
					end
				end
				if now >= ship.stormShoveAt or radial >= Config.World.StormWallRadius + 10 then
					local nx = if radial > 1 then ship.state.x / radial else 0
					local nz = if radial > 1 then ship.state.z / radial else -1
					ship.state.x = nx * (wallInner - 45)
					ship.state.z = nz * (wallInner - 45)
					ship.state.speed = math.min(ship.state.speed, 10)
					ship.stormWarnAt = 0
					ship.stormShoveAt = 0
					if ship.ownerPlayer then
						Net.fx({ kind = "stormShove", pos = Ships.worldPosition(ship) }, ship.ownerPlayer)
					end
				end
			else
				ship.stormWarnAt = 0
				ship.stormShoveAt = 0
			end

			-- Keep ships within outer Abyssal sky boundary
			if radial > 2580 then
				local scale = 2560 / radial
				ship.state.x *= scale
				ship.state.z *= scale
			end

			-- Hull breach water/air leak
			if #ship.breaches > 0 then
				Ships.damage(ship, #ship.breaches * Config.Ship.BreachLeak * dt, now, false)
			end

			-- Update anchored Root CFrame
			ship.root.CFrame = poseToCFrame(ship.state)

			-- Step welded crewmates in ship-local space
			local hostilePos, hostileVel = nearestHostile(ship)
			stepCrew(ship, dt, hostilePos, hostileVel)

			if ship.hpLabel then
				ship.hpLabel.Text = string.format("%s [%d/%d HP]", ship.ownerName, math.ceil(ship.hp), ship.maxHp)
			end
		end

		if sendSnap then
			snapPayload[ship.id] = {
				x = ship.state.x,
				y = ship.state.y,
				z = ship.state.z,
				yaw = ship.state.yaw,
				pitch = ship.state.pitch,
				roll = ship.state.roll,
				speed = ship.state.speed,
				vy = ship.state.vy,
				yawRate = ship.state.yawRate,
				throttle = ship.controls.throttle,
				steer = ship.controls.steer,
				lift = ship.controls.lift,
				windX = ship.env.windX,
				windZ = ship.env.windZ,
			}
		end
	end

	if sendSnap then
		Net.ShipSnap:FireAllClients({
			t = Clock.net(),
			ships = snapPayload,
		})
	end
end

return Ships
