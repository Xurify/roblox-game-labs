--!strict
-- The opening shot: your skiff already flying toward Haven at dawn, the name over it, one thing to press.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Art = require(script.Parent.Art)
local ChaseCam = require(script.Parent.ChaseCam)
local Env = require(script.Parent.Env)
local Fleet = require(script.Parent.Fleet)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Input = require(script.Parent.Input)
local Lanterns = require(script.Parent.Lanterns)
local Motion = require(script.Parent.Kit.Motion)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local ShipCarry = require(script.Parent.ShipCarry)
local Sounds = require(script.Parent.Sounds)
local TitleShip = require(script.Parent.TitleShip)
local Look = require(script.Parent.ui.Look)

local Title = {}

local HOLD = 5 -- seconds the title waits before it casts off on its own

type Curtain = {
	open: () -> (),
	stage: () -> ScreenGui?,
	progress: (number) -> (),
	lift: (number) -> (),
	close: () -> (),
}

local FOV = 62

-- Low on her quarter, looking past her to Haven; `k` is how far the camera has climbed.
local function film(cf: CFrame, k: number): CFrame
	local _, yaw = cf:ToOrientation()
	local flat = CFrame.new(cf.Position) * CFrame.Angles(0, yaw, 0)
	return CFrame.lookAt(
		flat * Vector3.new(-31 + k * 5, 2 + k * 7, 50 - k * 6),
		flat * Vector3.new(-14, 18.5 + k * 2, -8)
	)
end

function Title.play()
	local curtain: Curtain? = nil
	local opening = ReplicatedFirst:WaitForChild("Opening", 5)
	local module = opening and opening:WaitForChild("Curtain", 5)
	if module then
		curtain = require(module :: any) :: Curtain
	end
	local fadeShip: ((number) -> ())? = nil
	if curtain then
		curtain.open()
		local stage = curtain.stage()
		if stage then
			fadeShip = TitleShip.new(stage, function(cf)
				return film(cf, 0)
			end, FOV)
		end
	end
	ChaseCam.paused = true
	Input.blocked = true
	local began = os.clock()
	local t0 = math.huge
	local gone, keen = false, false
	local conn = UserInputService.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if
			kind == Enum.UserInputType.Keyboard
			or kind == Enum.UserInputType.Gamepad1
			or kind == Enum.UserInputType.Touch
			or kind == Enum.UserInputType.MouseButton1
		then
			keen = true
			gone = gone or os.clock() - t0 > 0.6
		end
	end)
	task.spawn(Env.build, function(k)
		if curtain then
			curtain.progress(k)
		end
	end)
	-- Lift only on a dressed ship in a dressed world.
	local envReadyAt = math.huge
	while os.clock() - began < 14 do
		if Env.ready and ShipCarry.read() and Fleet.own() and os.clock() - began > 1.4 then
			if envReadyAt == math.huge then
				envReadyAt = os.clock()
			end
			if Lanterns.ready or os.clock() - envReadyAt > 1.0 then
				break
			end
		end
		task.wait(0.05)
	end
	if curtain then
		curtain.progress(1)
	end
	task.wait(0.35)

	local camera = workspace.CurrentCamera
	t0 = os.clock()
	local rolling = RunService.RenderStepped:Connect(function()
		local cf = ShipCarry.read()
		if not cf or not camera then
			return
		end
		local t = os.clock() - t0
		local k = 1 - math.exp(-t * 0.5)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = film(cf, k)
		camera.FieldOfView = FOV
	end)
	if curtain then
		curtain.lift(1.1)
		if fadeShip then
			fadeShip(0.8)
		end
	end
	Sfx.play("whoosh", { vol = 0.5 })

	local layer = Screen.layer("Title", 210)
	local frame = Look.box(layer, 420, 110, UDim2.new(0.5, 0, 1, -46), Vector2.new(0.5, 1))
	Screen.autoScale(frame)
	local function go()
		gone = true
	end
	local cast = Look.button(frame, {
		name = "CastOff",
		text = "Cast off",
		w = 300,
		h = 84,
		kind = "red",
		size = 34,
		pos = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		click = go,
	})
	cast.label.FontFace = Art.Display
	cast.label.TextSize = 46
	Motion.enter(cast.face, 0.01, 3.2, 0.55)
	-- Someone who pressed while it was still loading only wants a glimpse.
	while not gone and os.clock() - t0 < (if keen then 1.3 else HOLD) do
		task.wait(0.03)
	end
	conn:Disconnect()
	Sounds.castOff()
	-- She shudders with the groan, then lifts out of the cloud as the sails fill.
	task.delay(0.25, Motion.shake, 0.3)
	task.delay(0.8, function()
		local ship = ShipCarry.read()
		if ship then
			for i = -2, 2 do
				Fx.puff(ship * Vector3.new(-9, -6, i * 8), 4, 5)
				Fx.puff(ship * Vector3.new(9, -6, i * 8), 4, 5)
			end
		end
		Fleet.cheer(2)
		Motion.kickFov(8)
	end)
	if curtain then
		curtain.close()
	end
	Motion.tween(frame, 0.4, { Position = UDim2.new(0.5, 0, 1, 160) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	rolling:Disconnect()
	ChaseCam.settle()
	ChaseCam.paused = false
	Input.blocked = false
	-- The name has the top of the screen until it is gone; the compass comes after it.
	task.delay(0.6, Hud.present)
	task.delay(0.6, function()
		layer:Destroy()
	end)
end

return Title
