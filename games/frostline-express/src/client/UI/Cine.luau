--!strict
-- Cine: camera moves for the few moments worth taking control for, with a soft hand-back to the player.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Cine = {}
export type Shot = (t: number) -> (CFrame, number)

local shot: Shot? = nil
local began = 0
local length = 0
local finish: (() -> ())? = nil
local back = 0 -- seconds left of the hand-back
local BACK = 0.9
local fromCF = CFrame.new()
local fromFov = 70
Cine.active = false

-- Where the ordinary camera would sit: behind and a little above the player.
local function rest(): CFrame?
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local look = (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	local focus = root.Position + Vector3.new(0, 2, 0)
	local dir = (look - Vector3.new(0, 0.24, 0)).Unit
	return CFrame.lookAt(focus - dir * 11.5, focus)
end

function Cine.play(fn: Shot, seconds: number, done: (() -> ())?)
	shot = fn
	began = os.clock()
	length = seconds
	finish = done
	back = 0
	Cine.active = true
end
function Cine.stop()
	if shot then
		shot = nil
		back = BACK
		local d = finish
		finish = nil
		if d then
			task.spawn(d)
		end
	end
end

RunService:BindToRenderStep("Cine", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local cam = Workspace.CurrentCamera
	if not cam or not Cine.active then
		return
	end
	local fn = shot
	if fn then
		cam.CameraType = Enum.CameraType.Scriptable
		local t = os.clock() - began
		local cf, fov = fn(t)
		cam.CFrame = cf
		cam.FieldOfView = fov
		fromCF, fromFov = cf, fov
		if t >= length then
			Cine.stop()
		end
		return
	end
	back -= dt
	local goal = rest() or fromCF
	local k = math.clamp(1 - back / BACK, 0, 1)
	k = k * k * (3 - 2 * k)
	cam.CFrame = fromCF:Lerp(goal, k)
	cam.FieldOfView = fromFov + (70 - fromFov) * k
	if back <= 0 then
		Cine.active = false
		cam.CFrame = goal
		cam.FieldOfView = 70
		cam.CameraType = Enum.CameraType.Custom
	end
end)

return Cine
