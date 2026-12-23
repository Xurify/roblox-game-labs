--!strict
-- Signature client tech: Ship-local frame dead reckoning & kinematic carry.
-- Advances every ship each PreSimulation using the shared ShipPredictor + ShipMotion,
-- carries the local character (position, upright yaw, AND rotated jump velocity)
-- with coyote grace so walking & jumping on a 30-degree banking deck stays locked
-- within <0.5 studs drift, and renders remote crewmates in ship-local space.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)
local ShipFrame = require(ReplicatedStorage.Shared.Sim.ShipFrame)
local ShipMotion = require(ReplicatedStorage.Shared.Sim.ShipMotion)
local ShipPredictor = require(ReplicatedStorage.Shared.Sim.ShipPredictor)
local ShipStats = require(ReplicatedStorage.Shared.Sim.ShipStats)

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local ShipSnapRemote = Remotes:WaitForChild("ShipSnap", 10) :: RemoteEvent
local PassengerPoseRemote = Remotes:WaitForChild("PassengerPose", 10) :: UnreliableRemoteEvent

type TrackedShip = {
	id: string,
	model: Model,
	root: BasePart,
	loadoutCode: string,
	stats: ShipStats.Stats,
	predictor: ShipPredictor.Predictor,
	env: { windX: number, windZ: number },
	pose: CFrame,
	yaw: number,
	state: ShipMotion.State?,
}

local ShipCarry = {
	-- True while the grapple swing owns the character.
	suspended = false,
}

local localPlayer = Players.LocalPlayer
local tracked: { [string]: TrackedShip } = {}
local ownShipId: string? = nil
local attachedShipId: string? = nil
local outsideSeconds = 0
local isPiloting = true
local localHelmControls: ShipMotion.Controls = { throttle = 0, steer = 0, lift = 0 }
local poseSendAccumulator = 0

local function poseStateToCFrame(state: ShipMotion.State): CFrame
	local xform = ShipFrame.pose(state)
	return CFrame.new(ShipFrame.components(xform))
end

local cachedShipsFolder: Folder? = nil
local shipRayParams = RaycastParams.new()
shipRayParams.FilterType = Enum.RaycastFilterType.Include
local oldPoses: { [string]: CFrame } = {}
local oldYaws: { [string]: number } = {}
local remotePlayers: { [Player]: boolean } = {}

local function getShipsFolder(): Folder?
	if cachedShipsFolder and cachedShipsFolder.Parent then
		return cachedShipsFolder
	end
	local found = workspace:FindFirstChild("Ships")
	if found and found:IsA("Folder") then
		cachedShipsFolder = found
		shipRayParams.FilterDescendantsInstances = { found }
		return found
	end
	return nil
end

local function ensureTracked(shipId: string): TrackedShip?
	local existing = tracked[shipId]
	local shipsFolder = getShipsFolder()
	if not shipsFolder then
		return nil
	end
	local model = shipsFolder:FindFirstChild("Ship_" .. shipId)
	if not model or not model:IsA("Model") then
		tracked[shipId] = nil
		return nil
	end
	local root = model:FindFirstChild("Root")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	local loadoutCode = tostring(model:GetAttribute("Loadout") or "1,1,1,1,1")

	if existing then
		existing.model = model
		existing.root = root
		if existing.loadoutCode ~= loadoutCode then
			existing.loadoutCode = loadoutCode
			existing.stats = ShipStats.compute(Config.Ship, ShipStats.decode(loadoutCode))
			existing.predictor.stats = existing.stats
		end
		return existing
	end

	local stats = ShipStats.compute(Config.Ship, ShipStats.decode(loadoutCode))
	local predictor = ShipPredictor.new(ShipMotion, stats, 9)
	local entry: TrackedShip = {
		id = shipId,
		model = model,
		root = root,
		loadoutCode = loadoutCode,
		stats = stats,
		predictor = predictor,
		env = { windX = 0, windZ = 0 },
		pose = root.CFrame,
		yaw = 0,
		state = nil,
	}
	tracked[shipId] = entry
	return entry
end

local function findShipIdFromPart(part: BasePart): string?
	local current: Instance? = part
	while current and current ~= workspace do
		if current:IsA("Model") then
			local attr = current:GetAttribute("ShipId")
			if type(attr) == "string" then
				return attr
			end
		end
		current = current.Parent
	end
	return nil
end

function ShipCarry.setOwnShipId(id: string?)
	ownShipId = id
end

function ShipCarry.setPiloting(piloting: boolean)
	isPiloting = piloting
end

function ShipCarry.isPiloting(): boolean
	return isPiloting
end

function ShipCarry.setLocalControls(controls: ShipMotion.Controls)
	localHelmControls = controls
end

function ShipCarry.getAttachedShipId(): string?
	return attachedShipId
end

function ShipCarry.getOwnShipRoot(): BasePart?
	if not ownShipId then
		return nil
	end
	local entry = tracked[ownShipId]
	return if entry then entry.root else nil
end

-- Rendered pose, stats and motion of any tracked ship (nil id: your own).
function ShipCarry.read(id: string?): (CFrame?, any, ShipMotion.State?)
	local key = id or ownShipId
	local entry = if key then tracked[key] else nil
	if not entry then
		return nil, nil, nil
	end
	return entry.pose, entry.stats, entry.state
end

function ShipCarry.ownId(): string?
	return ownShipId
end

function ShipCarry.controls(): ShipMotion.Controls
	return localHelmControls
end

function ShipCarry.start()
	ShipSnapRemote.OnClientEvent:Connect(function(packet: any)
		if type(packet) ~= "table" or type(packet.ships) ~= "table" then
			return
		end
		local snapTime = tonumber(packet.t) or workspace:GetServerTimeNow()
		local now = workspace:GetServerTimeNow()

		local seen: { [string]: boolean } = {}
		for shipId, snap in packet.ships :: { [string]: any } do
			seen[shipId] = true
			local entry = ensureTracked(shipId)
			if entry then
				local state: ShipMotion.State = {
					x = snap.x,
					y = snap.y,
					z = snap.z,
					yaw = snap.yaw,
					pitch = snap.pitch,
					roll = snap.roll,
					speed = snap.speed,
					vy = snap.vy,
					yawRate = snap.yawRate,
				}
				local controls: ShipMotion.Controls = {
					throttle = snap.throttle or 0,
					steer = snap.steer or 0,
					lift = snap.lift or 0,
				}
				entry.env = { windX = snap.windX or 0, windZ = snap.windZ or 0 }
				if shipId == ownShipId and isPiloting then
					entry.predictor.localControls = localHelmControls
				else
					entry.predictor.localControls = nil
				end
				ShipPredictor.onSnapshot(entry.predictor, state, controls, snapTime, now, entry.env)
			end
		end

		for shipId in tracked do
			if not seen[shipId] then
				tracked[shipId] = nil
			end
		end
	end)

	-- PreSimulation: step every ship smoothly and carry the local player rigidly in ship-local space
	RunService.PreSimulation:Connect(function(dt: number)
		local clampedDt = math.min(dt, 0.05)
		table.clear(oldPoses)
		table.clear(oldYaws)

		for shipId, entry in tracked do
			if not entry.root.Parent then
				tracked[shipId] = nil
				continue
			end
			oldPoses[shipId] = entry.pose
			oldYaws[shipId] = entry.yaw

			if shipId == ownShipId and isPiloting then
				entry.predictor.localControls = localHelmControls
			else
				entry.predictor.localControls = nil
			end

			local rendered = ShipPredictor.advance(entry.predictor, clampedDt, entry.env)
			if rendered then
				local newPose = poseStateToCFrame(rendered)
				entry.pose = newPose
				entry.yaw = rendered.yaw
				entry.state = rendered
				entry.root.CFrame = newPose
			else
				entry.pose = entry.root.CFrame
			end
		end

		-- Local character attachment & kinematic carry
		local character = localPlayer.Character
		local hrp = if character then character:FindFirstChild("HumanoidRootPart") else nil
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if not character or not hrp or not hrp:IsA("BasePart") or not humanoid or ShipCarry.suspended then
			return
		end

		-- Raycast down onto Ships folder to check if grounded on a ship deck
		local groundedShipId: string? = nil
		local shipsFolder = getShipsFolder()
		if shipsFolder then
			local result = workspace:Raycast(hrp.Position, Vector3.new(0, -7.5, 0), shipRayParams)
			if result and result.Instance:IsA("BasePart") then
				groundedShipId = findShipIdFromPart(result.Instance)
			end
		end

		if groundedShipId and tracked[groundedShipId] then
			attachedShipId = groundedShipId
			outsideSeconds = 0
		elseif isPiloting and ownShipId and tracked[ownShipId] then
			attachedShipId = ownShipId
			outsideSeconds = 0
		elseif attachedShipId then
			local entry = tracked[attachedShipId]
			if not entry then
				attachedShipId = nil
				outsideSeconds = 0
			else
				local localPoint = entry.pose:PointToObjectSpace(hrp.Position)
				local bounds: ShipFrame.Bounds = {
					halfLength = entry.stats.length / 2,
					halfBeam = entry.stats.beam / 2,
					top = 18,
					bottom = -4,
				}
				local inside = ShipFrame.inBounds(
					{ x = localPoint.X, y = localPoint.Y, z = localPoint.Z },
					bounds,
					Config.Ship.AttachMargin
				)
				if inside then
					outsideSeconds = 0
				else
					outsideSeconds += clampedDt
				end
				if
					not ShipFrame.shouldStayAttached(
						false,
						{ x = localPoint.X, y = localPoint.Y, z = localPoint.Z },
						bounds,
						outsideSeconds,
						Config.Ship.AttachMargin,
						Config.Ship.AttachGrace
					)
				then
					attachedShipId = nil
					outsideSeconds = 0
				end
			end
		end

		-- Apply rigid frame carry (position + upright yaw + rotated velocity)
		if attachedShipId then
			local entry = tracked[attachedShipId]
			local oldPose = oldPoses[attachedShipId]
			local oldYaw = oldYaws[attachedShipId]
			if entry and oldPose and oldYaw then
				if isPiloting and attachedShipId == ownShipId then
					-- Keep pilot standing cleanly at the helm wheel while steering
					local helmOffset = Vector3.new(0, 3.8, entry.stats.length / 2 - 2.8)
					local targetPos = entry.pose:PointToWorldSpace(helmOffset)
					hrp.CFrame = CFrame.new(targetPos) * CFrame.Angles(0, entry.yaw, 0)
					hrp.AssemblyLinearVelocity = Vector3.zero
					if humanoid.WalkSpeed ~= 0 then
						humanoid.WalkSpeed = 0
					end
				else
					if humanoid.WalkSpeed ~= 16 then
						humanoid.WalkSpeed = 16
					end
					local localPos = oldPose:PointToObjectSpace(hrp.Position)
					local carriedPos = entry.pose:PointToWorldSpace(localPos)
					local _, curYaw, _ = hrp.CFrame:ToOrientation()
					local deltaYaw = ShipFrame.wrapAngle(entry.yaw - oldYaw)
					hrp.CFrame = CFrame.new(carriedPos) * CFrame.Angles(0, curYaw + deltaYaw, 0)

					-- Rotate velocity with the ship's turn & bank so jumps land back on takeoff!
					local localVel = oldPose:VectorToObjectSpace(hrp.AssemblyLinearVelocity)
					hrp.AssemblyLinearVelocity = entry.pose:VectorToWorldSpace(localVel)
				end

				-- Replicate ship-local pose at 15 Hz for remote clients
				poseSendAccumulator += clampedDt
				if poseSendAccumulator >= 1 / Config.Ship.PassengerHz then
					poseSendAccumulator = 0
					local relCf = entry.pose:ToObjectSpace(hrp.CFrame)
					PassengerPoseRemote:FireServer(attachedShipId, relCf)
				end
			end
		else
			if humanoid.WalkSpeed ~= 16 then
				humanoid.WalkSpeed = 16
			end
			poseSendAccumulator += clampedDt
			if poseSendAccumulator >= 0.25 then
				poseSendAccumulator = 0
				PassengerPoseRemote:FireServer("", CFrame.new())
			end
		end
	end)

	for _, other in Players:GetPlayers() do
		if other ~= localPlayer then
			remotePlayers[other] = true
		end
	end
	Players.PlayerAdded:Connect(function(other)
		if other ~= localPlayer then
			remotePlayers[other] = true
		end
	end)
	Players.PlayerRemoving:Connect(function(other)
		remotePlayers[other] = nil
	end)

	-- PreRender: draw remote passengers in ship-local space so they never lag off decks
	RunService.PreRender:Connect(function()
		if next(remotePlayers) == nil then
			return
		end
		for other in remotePlayers do
			local character = other.Character
			if not character then
				continue
			end
			local shipId = character:GetAttribute("BoardedShipId")
			local localCf = character:GetAttribute("ShipLocalCFrame")
			if type(shipId) == "string" and shipId ~= "" and typeof(localCf) == "CFrame" then
				local entry = tracked[shipId]
				local hrp = character:FindFirstChild("HumanoidRootPart")
				if entry and hrp and hrp:IsA("BasePart") then
					local worldCf = entry.pose * (localCf :: CFrame)
					local _, yaw, _ = worldCf:ToOrientation()
					hrp.CFrame = CFrame.new(worldCf.Position) * CFrame.Angles(0, yaw, 0)
				end
			end
		end
	end)
end

return ShipCarry
