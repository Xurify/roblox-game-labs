--!strict
-- Mobile-first soft lock-on, spell casting and dash input (touch, keyboard/mouse and gamepad).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)
local FX = require(script.Parent.FX)

local LocalPlayer = Players.LocalPlayer

local Controls = {}

local castRemote: RemoteEvent? = nil
local dashRemote: RemoteEvent? = nil
local loadout: { string } = table.clone(Config.StarterGauntlets)
local slotCooldownEnd: { [number]: number } = {}
local slotCooldownDur: { [number]: number } = {}
local dashCooldownEnd = 0

Controls.lastCast = 0
local lockedModel: Model? = nil
local lockedId: string? = nil

Controls.onTogglePanel = function(_tab: string) end
Controls.onToggleTester = function() end
Controls.isModalOpen = function(): boolean
	return false
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function myRoot(): BasePart?
	local char = LocalPlayer.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

local function isHostileModel(model: Model): boolean
	if model == LocalPlayer.Character then
		return false
	end
	if model:GetAttribute("KO") == true then
		return false
	end
	local myTeam = tonumber(LocalPlayer:GetAttribute("Team")) or 0
	local theirTeam = tonumber(model:GetAttribute("Team")) or 0
	if myTeam ~= 0 and theirTeam ~= 0 and myTeam == theirTeam then
		return false
	end
	return true
end

-- With a mouse, whoever is nearest the pointer wins the lock.
local function cursorPull(p: Vector3): number
	local cam = Workspace.CurrentCamera
	if not cam or not UserInputService.MouseEnabled or UserInputService.TouchEnabled then
		return 0
	end
	local s, on = cam:WorldToViewportPoint(p)
	if not on then
		return 0
	end
	local d = (UserInputService:GetMouseLocation() - Vector2.new(s.X, s.Y)).Magnitude
	return math.clamp(1 - d / 260, 0, 1) * 45
end

-- An urn worth blowing up: under the pointer, or ahead of the player when there is nobody to fight.
local function findUrn(origin: Vector3, look: Vector3, range: number, pointed: boolean): Vector3?
	local best: Vector3? = nil
	local bestScore = math.huge
	for _, inst in CollectionService:GetTagged("Prop") do
		if
			inst:IsA("BasePart")
			and inst:GetAttribute("PropKind") == "barrel"
			and inst:GetAttribute("Alive") ~= false
		then
			local delta = flat(inst.Position - origin)
			if delta.Magnitude <= range then
				if pointed then
					local pull = cursorPull(inst.Position)
					if pull > 28 and -pull < bestScore then
						best, bestScore = inst.Position, -pull
					end
				elseif delta.Magnitude > 0.5 and delta.Unit:Dot(look) > 0.8 and delta.Magnitude < bestScore then
					best, bestScore = inst.Position, delta.Magnitude
				end
			end
		end
	end
	return best
end

local function findSoftLock(): (Model?, string?, Vector3?)
	local root = myRoot()
	local cam = Workspace.CurrentCamera
	if not root or not cam then
		return nil, nil, nil
	end
	local origin = root.Position
	local look = flat(cam.CFrame.LookVector)
	if look.Magnitude < 0.05 then
		look = flat(root.CFrame.LookVector)
	end
	look = if look.Magnitude > 0.05 then look.Unit else Vector3.new(0, 0, -1)
	local minDot = math.cos(math.rad(Config.Combat.SoftLockConeDegrees * 0.5))
	local maxRange = Config.Combat.SoftLockRange

	local bestModel: Model? = nil
	local bestId: string? = nil
	local bestPos: Vector3? = nil
	local bestScore = math.huge

	for _, inst in CollectionService:GetTagged("Combatant") do
		if not inst:IsA("Model") or not isHostileModel(inst) then
			continue
		end
		local eroot = inst:FindFirstChild("HumanoidRootPart") or inst.PrimaryPart
		if not eroot or not eroot:IsA("BasePart") then
			continue
		end
		local id = inst:GetAttribute("Combatant")
		if type(id) ~= "string" then
			continue
		end
		local delta = flat(eroot.Position - origin)
		local dist = delta.Magnitude
		local isBoss = inst:GetAttribute("Boss") == true
		local effRange = maxRange + (if isBoss then 12 else 0)
		if dist > effRange then
			continue
		end
		local dot = if dist > 0.5 then delta.Unit:Dot(look) else 1
		-- Close enemies (< 14 studs) always lock cleanly for phone thumbs.
		if dot < minDot and dist > 14 then
			continue
		end
		local score = dist - dot * 12 - (if isBoss then 10 else 0) - cursorPull(eroot.Position)
		if score < bestScore then
			bestScore = score
			bestModel = inst
			bestId = id
			bestPos = eroot.Position
		end
	end
	return bestModel, bestId, bestPos
end

local function computeAim(element: string, useMouse: boolean): (Vector3, string?)
	local root = myRoot()
	if not root then
		return Vector3.zero, nil
	end
	local g = Config.Gauntlets[element]
	local range = if g then g.range else 26

	local camLook = if Workspace.CurrentCamera then flat(Workspace.CurrentCamera.CFrame.LookVector) else Vector3.zero
	local ahead = if camLook.Magnitude > 0.05 then camLook.Unit else Vector3.new(0, 0, -1)
	if useMouse then
		local urn = findUrn(root.Position, ahead, range + 4, true)
		if urn then
			return Vector3.new(urn.X, root.Position.Y, urn.Z), nil
		end
	end

	-- Always prefer soft lock-on target (mobile-first, zero precision aim required).
	if lockedModel and lockedId and lockedModel.Parent and isHostileModel(lockedModel) then
		local eroot = lockedModel:FindFirstChild("HumanoidRootPart") or lockedModel.PrimaryPart
		if eroot and eroot:IsA("BasePart") then
			return eroot.Position, lockedId
		end
	end

	if not useMouse then
		local urn = findUrn(root.Position, ahead, range + 4, false)
		if urn then
			return Vector3.new(urn.X, root.Position.Y, urn.Z), nil
		end
	end

	-- Desktop mouse fallback onto the arena floor plane.
	local cam = Workspace.CurrentCamera
	if useMouse and cam and not UserInputService.TouchEnabled then
		local mpos = UserInputService:GetMouseLocation()
		local ray = cam:ViewportPointToRay(mpos.X, mpos.Y)
		if math.abs(ray.Direction.Y) > 0.01 then
			local t = (root.Position.Y - ray.Origin.Y) / ray.Direction.Y
			if t > 0 and t < 200 then
				local hit = ray.Origin + ray.Direction * t
				local d = flat(hit - root.Position)
				if d.Magnitude > range then
					hit = root.Position + d.Unit * range
				end
				return Vector3.new(hit.X, root.Position.Y, hit.Z), nil
			end
		end
	end

	local dir = if cam then flat(cam.CFrame.LookVector) else flat(root.CFrame.LookVector)
	if dir.Magnitude < 0.05 then
		dir = Vector3.new(0, 0, -1)
	end
	return root.Position + dir.Unit * (range * 0.65), nil
end

function Controls.setLoadout(list: { string })
	loadout = table.clone(list)
end

-- Turns the body into the throw for a moment, then hands steering back.
local faceToken = 0
local function face(aim: Vector3)
	local root = myRoot()
	local hum = if root and root.Parent then root.Parent:FindFirstChildOfClass("Humanoid") else nil
	if not root or not hum then
		return
	end
	local d = flat(aim - root.Position)
	if d.Magnitude < 0.5 then
		return
	end
	faceToken += 1
	local mine = faceToken
	hum.AutoRotate = false
	root.CFrame = CFrame.lookAt(root.Position, root.Position + d)
	task.delay(0.32, function()
		if faceToken == mine then
			hum.AutoRotate = true
		end
	end)
end

function Controls.castSlot(slot: number, useMouse: boolean?)
	local remote = castRemote
	if not remote then
		return
	end
	local element = loadout[slot]
	if not element then
		return
	end
	local now = os.clock()
	if now < (slotCooldownEnd[slot] or 0) then
		return
	end
	local aim, lockId = computeAim(element, useMouse == true)
	local g = Config.Gauntlets[element]
	local cd = if g then g.cooldown else 1
	slotCooldownDur[slot] = cd
	slotCooldownEnd[slot] = now + cd
	remote:FireServer(slot, aim, lockId)
	face(aim)
	FX.predict(element, aim)
	Controls.lastCast = now
end

-- Both flasks at once, once the dish between them is full.
local pourUntil = 0
function Controls.pour()
	local remote = castRemote
	local now = os.clock()
	local charge = tonumber(LocalPlayer:GetAttribute("Charge")) or 0
	if not remote or now < pourUntil or charge < Config.Catalyst.Need or Controls.isModalOpen() then
		return
	end
	if LocalPlayer:GetAttribute("Mode") == "hub" then
		return
	end
	pourUntil = now + 0.6
	local aim, lockId = computeAim("", false)
	remote:FireServer(0, aim, lockId)
	face(aim)
	Controls.lastCast = now
end

function Controls.dash()
	local remote = dashRemote
	local root = myRoot()
	if not remote or not root then
		return
	end
	local now = os.clock()
	if now < dashCooldownEnd then
		return
	end
	local char = LocalPlayer.Character
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	local dir = if hum and hum.MoveDirection.Magnitude > 0.1 then flat(hum.MoveDirection) else Vector3.zero
	if dir.Magnitude < 0.1 then
		local cam = Workspace.CurrentCamera
		dir = if cam then flat(cam.CFrame.LookVector) else flat(root.CFrame.LookVector)
	end
	if dir.Magnitude < 0.1 then
		dir = Vector3.new(0, 0, -1)
	end
	dashCooldownEnd = now + Config.Combat.DashCooldown
	remote:FireServer(dir.Unit)
end

function Controls.slotCooldownFraction(slot: number): number
	local endAt = slotCooldownEnd[slot] or 0
	local dur = slotCooldownDur[slot] or 1
	local rem = endAt - os.clock()
	return if rem > 0 then math.clamp(rem / dur, 0, 1) else 0
end

function Controls.dashCooldownFraction(): number
	local rem = dashCooldownEnd - os.clock()
	return if rem > 0 then math.clamp(rem / Config.Combat.DashCooldown, 0, 1) else 0
end

function Controls.lockedTargetName(): string?
	if lockedModel and lockedModel.Parent then
		return tostring(lockedModel:GetAttribute("DisplayName") or lockedModel.Name)
	end
	return nil
end

function Controls.start(cast: RemoteEvent, dash: RemoteEvent)
	castRemote = cast
	dashRemote = dash

	local nextLock = 0
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if now < nextLock then
			return
		end
		nextLock = now + 0.05
		local mode = tostring(LocalPlayer:GetAttribute("Mode") or "battle")
		if mode == "hub" then
			lockedModel = nil
			lockedId = nil
			FX.setLockTarget(nil)
			return
		end
		local m, id = findSoftLock()
		lockedModel = m
		lockedId = id
		FX.setLockTarget(m)
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if input.KeyCode == Enum.KeyCode.F2 then
			Controls.onToggleTester()
			return
		end
		if input.KeyCode == Enum.KeyCode.Tab or input.KeyCode == Enum.KeyCode.ButtonSelect then
			Controls.onTogglePanel("")
			return
		end
		if gameProcessed then
			return
		end
		local kc = input.KeyCode
		local ut = input.UserInputType

		if kc == Enum.KeyCode.G then
			Controls.onTogglePanel("gauntlets")
			return
		elseif kc == Enum.KeyCode.M then
			Controls.onTogglePanel("isles")
			return
		elseif kc == Enum.KeyCode.H then
			Controls.onTogglePanel("haven")
			return
		end

		if Controls.isModalOpen() then
			return
		end

		-- Cast Slot 1
		if
			ut == Enum.UserInputType.MouseButton1
			or kc == Enum.KeyCode.One
			or kc == Enum.KeyCode.Q
			or kc == Enum.KeyCode.ButtonR2
			or kc == Enum.KeyCode.ButtonX
		then
			Controls.castSlot(1, ut == Enum.UserInputType.MouseButton1)
		-- Cast Slot 2
		elseif
			ut == Enum.UserInputType.MouseButton2
			or kc == Enum.KeyCode.Two
			or kc == Enum.KeyCode.E
			or kc == Enum.KeyCode.ButtonL2
			or kc == Enum.KeyCode.ButtonY
		then
			Controls.castSlot(2, ut == Enum.UserInputType.MouseButton2)
		-- Cast Slot 3 (Awakening)
		elseif kc == Enum.KeyCode.Three or kc == Enum.KeyCode.R or kc == Enum.KeyCode.ButtonR1 then
			Controls.castSlot(3, false)
		elseif kc == Enum.KeyCode.C or kc == Enum.KeyCode.ButtonL1 then
			Controls.pour()
		-- Dash
		elseif kc == Enum.KeyCode.LeftShift or kc == Enum.KeyCode.F or kc == Enum.KeyCode.ButtonB then
			Controls.dash()
		end
	end)
end

return Controls
