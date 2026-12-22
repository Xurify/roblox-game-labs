--!strict
-- Camera moves that are not the player's: the opening crane shot down from the chandelier.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shot = {}

function Shot.arrive(player: Player)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and humanoid) then
		camera.CameraType = Enum.CameraType.Custom
		return
	end
	local face =
		CFrame.lookAlong(root.Position, root.CFrame.LookVector * Vector3.new(1, 0, 1) + Vector3.new(0, 0, -0.001))
	local finish = CFrame.lookAt((face * CFrame.new(1.4, 4.4, 13.5)).Position, (face * CFrame.new(0, 2.2, -6)).Position)
	local start = CFrame.lookAt((face * CFrame.new(-7, 15, 24)).Position, (face * CFrame.new(0, 11, -26)).Position)
	local began = os.clock()
	local moved = false
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = start
	local time = 2.6
	while not moved do
		local t = math.clamp((os.clock() - began) / time, 0, 1)
		local k = TweenService:GetValue(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		camera.CFrame = start:Lerp(finish, k)
		if t >= 1 or humanoid.MoveDirection.Magnitude > 0.1 then
			moved = true
		end
		RunService.RenderStepped:Wait()
	end
	camera.CFrame = finish
	camera.CameraSubject = humanoid
	camera.CameraType = Enum.CameraType.Custom
end

return Shot
