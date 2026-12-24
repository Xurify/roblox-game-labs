--!strict
-- Client entry: builds the scene that is asked for and keeps it moving. Keys 1 to 9 switch scenes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared:WaitForChild("Config", 10))
local Stage = require(script.Parent:WaitForChild("Stage", 10))
local Scenes = require(script.Parent:WaitForChild("Scenes", 10))
local Carpet = require(script.Parent:WaitForChild("Carpet", 10))
local Hud = require(script.Parent:WaitForChild("Hud", 10))

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
end)
local camera = workspace.CurrentCamera
local folder: Folder? = nil
local scene: Scenes.Scene? = nil
local t0 = os.clock()

local function open(name: string)
	Stage.ready = false
	scene = nil
	Carpet.clear()
	if folder then
		folder:Destroy()
	end
	task.wait()
	local f = Instance.new("Folder")
	f.Name = "Scene"
	f.Parent = workspace
	folder = f
	local start = os.clock()
	Hud.clear()
	local made = Scenes.build(name, f)
	made.hud(Hud.open())
	t0 = os.clock()
	scene = made
	Stage.scene = name
	Stage.triangles = made.triangles
	task.wait()
	Stage.ready = true
	print(
		string.format(
			"[%s] %s built in %.1f s, carpet %d triangles",
			Config.Title,
			name,
			os.clock() - start,
			made.triangles
		)
	)
end

RunService:BindToRenderStep("Stage", Enum.RenderPriority.Camera.Value + 1, function()
	local s = scene
	if not s then
		return
	end
	local t = Stage.frozen or (os.clock() - t0)
	Stage.cost = s.step(t)
	local v = Stage.view or s.view(t)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(v.eye, v.look)
	camera.FieldOfView = v.fov
	if s.you then
		s.you.Parent = if v.first then nil else folder
	end
end)

UserInputService.InputBegan:Connect(function(input, used)
	local n = input.KeyCode.Value - Enum.KeyCode.One.Value + 1
	if not used and n >= 1 and n <= #Scenes.list and Stage.ready then
		Stage.ask = Scenes.list[n]
	end
end)

print(string.format("[%s] client ready (%s)", Config.Title, Config.Build))
task.wait(0.3)
Stage.ask = Stage.ask or Scenes.list[1]
while true do
	local want = Stage.ask
	if want then
		if want ~= Stage.scene then
			open(want)
		end
		if Stage.ask == want then
			Stage.ask = nil
		end
	end
	task.wait(0.05)
end
