--!strict
-- Camera help in a fight: stands back when an arena opens and drifts round to face the crowd when the player
-- is not steering the view. Any mouse, stick or finger on the camera switches the drift off at once.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Creatures = require(script.Parent.Art.Creatures)
local Net = require(script.Parent.Net)

local Look = {}
local lp = Players.LocalPlayer
local steeredAt = -10
local lastCtx = "hub"
local speed = 0

local BACK: { [string]: number } = { hub = 13, pit = 17, boss = 23, duel = 16 }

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

local function step(dt: number)
	local s = Net.state
	local ctx = if s and s.arena then tostring(s.arena.ctx) else "hub"
	if ctx ~= lastCtx then
		lastCtx = ctx
		if BACK[ctx] then
			Look.back(BACK[ctx])
		end
	end
	local cam = Workspace.CurrentCamera
	local char = lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (cam and root and root:IsA("BasePart")) or cam.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local want = 0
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
	speed += (want - speed) * math.min(1, dt * 5)
	if math.abs(speed) > 0.01 then
		local pivot = cam.Focus.Position
		cam.CFrame = CFrame.new(pivot) * CFrame.Angles(0, speed * dt, 0) * CFrame.new(-pivot) * cam.CFrame
	end
end

function Look.start()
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
