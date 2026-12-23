--!strict
-- Camera help in a fight: stands back when an arena opens and drifts round to face the crowd when the player
-- is not steering the view. Any mouse, stick or finger on the camera switches the drift off at once.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Crater = require(script.Parent.Art.Crater)
local Creatures = require(script.Parent.Art.Creatures)
local Net = require(script.Parent.Net)

local Look = {}
local lp = Players.LocalPlayer
local steeredAt = -10
local lastCtx = "hub"
local speed, tilt = 0, 0
local bossUp = false
local calmed = false

local BACK: { [string]: number } = { hub = 13, pit = 17, boss = 28, duel = 16 }
local BOSS_BACK, BOSS_PITCH = 28, math.rad(-31) -- a boss is seen whole, from above the squad

function Look.back(studs: number, secs: number?)
	lp.CameraMaxZoomDistance = 40
	lp.CameraMinZoomDistance = studs
	lp.CameraMaxZoomDistance = studs
	task.delay(secs or 0.6, function()
		lp.CameraMinZoomDistance = 6
		lp.CameraMaxZoomDistance = 40
	end)
end

local function steering(): boolean
	if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
		steeredAt = os.clock()
	end
	return os.clock() - steeredAt < 1.6
end

local lastChar: Model? = nil
local cachedRoot: BasePart? = nil
local clearAcc = 0

local function step(dt: number)
	local s = Net.state
	local ctx = if s and s.arena then tostring(s.arena.ctx) else "hub"
	if ctx ~= lastCtx then
		lastCtx = ctx
		bossUp = ctx == "boss"
		if BACK[ctx] then
			Look.back(BACK[ctx])
		end
	end
	local cam = Workspace.CurrentCamera
	local char = lp.Character
	if char ~= lastChar then
		lastChar = char
		local r = char and char:FindFirstChild("HumanoidRootPart")
		cachedRoot = if r and r:IsA("BasePart") then r else nil
	elseif char and not (cachedRoot and cachedRoot.Parent == char) then
		local r = char:FindFirstChild("HumanoidRootPart")
		cachedRoot = if r and r:IsA("BasePart") then r else nil
	end
	local root = cachedRoot
	if not (cam and root) or cam.CameraType ~= Enum.CameraType.Custom then
		return
	end
	if ctx ~= "hub" then
		clearAcc += dt
		if clearAcc >= 0.1 then
			clearAcc = 0
			Creatures.clear(cam.CFrame.Position, 10)
		end
	end
	if bossUp ~= calmed then
		calmed = bossUp
		Crater.calm(bossUp)
	end
	local want, wantTilt = 0, 0
	if ctx ~= "hub" and BACK[ctx] and not steering() then
		local to = Creatures.crowdFrom(root.Position, 60)
		if to and to.Magnitude > 3 then
			local look = cam.CFrame.LookVector
			local a = math.atan2(-look.X, -look.Z)
			local b = math.atan2(-to.X, -to.Z)
			local off = (b - a + math.pi) % (2 * math.pi) - math.pi
			local loose = math.rad(24)
			if math.abs(off) > loose then
				want = math.sign(off) * math.min((math.abs(off) - loose) * 2.4, math.rad(130))
			end
		end
	end
	if bossUp and ctx ~= "hub" and not steering() then
		local off = BOSS_PITCH - math.asin(math.clamp(cam.CFrame.LookVector.Y, -1, 1))
		if math.abs(off) > math.rad(2) then
			wantTilt = math.clamp(off * 2, -0.7, 0.7)
		end
	end
	speed += (want - speed) * math.min(1, dt * 5)
	tilt += (wantTilt - tilt) * math.min(1, dt * 5)
	if math.abs(tilt) > 0.01 then
		local pivot = cam.Focus.Position
		local axis = cam.CFrame.RightVector
		cam.CFrame = CFrame.new(pivot) * CFrame.fromAxisAngle(axis, tilt * dt) * CFrame.new(-pivot) * cam.CFrame
	end
	if math.abs(speed) > 0.01 then
		local pivot = cam.Focus.Position
		cam.CFrame = CFrame.new(pivot) * CFrame.Angles(0, speed * dt, 0) * CFrame.new(-pivot) * cam.CFrame
	end
end

function Look.start()
	Net.on("wave", function(d)
		local boss = d.boss == true and not d.rest
		if boss and not bossUp then
			Look.back(BOSS_BACK, 0.9)
		end
		bossUp = boss
	end)
	UserInputService.InputChanged:Connect(function(input, processed)
		if
			(input.UserInputType == Enum.UserInputType.Touch and not processed)
			or (input.KeyCode == Enum.KeyCode.Thumbstick2 and input.Position.Magnitude > 0.2)
		then
			steeredAt = os.clock()
		end
	end)
	RunService:BindToRenderStep("LookDrift", Enum.RenderPriority.Camera.Value + 1, step)
end

return Look
