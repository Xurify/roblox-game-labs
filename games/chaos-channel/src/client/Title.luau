--!strict
-- Title: the test card splits like a curtain and the stage is already lit behind it.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Burst = require(script.Parent.Live.Burst)
local Hud = require(script.Parent.Hud)
local Motion = require(script.Parent.Kit.Motion)
local P = require(script.Parent.Palette)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Sound = require(script.Parent.Sound)
local Ui = require(script.Parent.Ui)
local arrived = require(script.Parent.Arrived)

local Title = {}
local new = Ui.new
local V3, CF = Vector3.new, CFrame.new
local player = Players.LocalPlayer

local HOME = CF(V3(0, 7, 12), V3(0, 13.5, -74))

-- Puts the normal follow camera behind the player, tipped up enough to see the whole arch.
function Title.settle(inShow: boolean?)
	local cam = Workspace.CurrentCamera
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if cam and root then
		local at = root.Position + V3(0, 1.5, 0)
		local back = -root.CFrame.LookVector
		if inShow then
			-- in the show the lens sits higher and further back: the ground ahead is where the action is
			cam.CFrame = CFrame.lookAt(at + back * 17 + V3(0, 5.6, 0), at + V3(0, 1.6, 0))
			player.CameraMinZoomDistance = 18
			task.delay(0.3, function()
				player.CameraMinZoomDistance = 6
			end)
			return
		end
		cam.CFrame = CFrame.lookAt(at + back * 11 + V3(0, 0.6, 0), at + V3(0, 1.1, 0))
	end
end

function Title.run(ready: () -> boolean, done: () -> ())
	local playerGui = player:WaitForChild("PlayerGui", 10)
	local curtain = playerGui and playerGui:FindFirstChild("Curtain") :: ScreenGui?
	Hud.hide("title", true)
	local cam = Workspace.CurrentCamera :: Camera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = HOME
	cam.FieldOfView = 58
	-- The first press always counts, wherever it lands and however early it comes: the test card answers at once and the
	-- title lifts as soon as it can.
	local pressed = curtain ~= nil and curtain:GetAttribute("Pressed") == true
	local onPress: (() -> ())? = nil
	local cons: { RBXScriptConnection } = {}
	table.insert(
		cons,
		UserInputService.InputBegan:Connect(function(input)
			local kind = input.UserInputType
			if
				kind == Enum.UserInputType.MouseButton1
				or kind == Enum.UserInputType.Touch
				or kind == Enum.UserInputType.Keyboard
				or kind == Enum.UserInputType.Gamepad1
			then
				if not pressed then
					pressed = true
					Sfx.play("press")
				end
				if onPress then
					onPress()
				end
			end
		end)
	)
	local t0 = os.clock()
	local rig = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		cam.CFrame = HOME * CF(math.sin(t * 0.35) * 1.6, math.sin(t * 0.5) * 0.35, -t * 0.55)
	end)
	while (not ready() and os.clock() - t0 < 12) or not arrived() do
		task.wait()
	end
	task.wait(0.25)

	local gui = Screen.layer("Title", 60, true)
	local root: Frame = new("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local fit: Frame = new("Frame", root, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(1400, 860),
		BackgroundTransparency = 1,
	})
	local k = Instance.new("UIScale")
	k.Parent = fit
	Screen.onLayout(function()
		local v = Screen.viewport()
		k.Scale = math.min(v.Y / 860, v.X / 1180)
	end)
	local rainbow = { P.ChocolateDark, P.Teal, P.Mustard, P.Orange, P.Tomato, P.ChocolateDark }
	local a = Ui.lettering(
		fit,
		"CHAOS",
		210,
		{ size = UDim2.fromOffset(1200, 230), pos = UDim2.fromOffset(700, 236), anchor = Vector2.new(0.5, 0.5), z = 3 },
		rainbow,
		8
	)
	local b = Ui.lettering(
		fit,
		"CHANNEL",
		150,
		{ size = UDim2.fromOffset(1200, 170), pos = UDim2.fromOffset(700, 412), anchor = Vector2.new(0.5, 0.5), z = 4 },
		rainbow,
		7
	)
	a.root.Rotation, b.root.Rotation = -4, -4
	a.root.Visible, b.root.Visible = false, false
	local go = Ui.button(fit, {
		name = "GoOnAir",
		text = "GO ON AIR",
		icon = "microphone",
		color = P.Tomato,
		size = UDim2.fromOffset(350, 92),
		pos = UDim2.fromOffset(700, 742),
		anchor = Vector2.new(0.5, 0.5),
		px = 38,
		radius = 26,
		z = 6,
	})
	go.root.Visible = false

	-- the bars roll away, every other one up
	if curtain then
		local band = curtain:FindFirstChild("Band") :: Frame?
		if band then
			Motion.tween(band, 0.16, { Size = UDim2.fromScale(1, 0) }, Enum.EasingStyle.Quad)
		end
		Sfx.play("static")
		task.wait(0.14)
		Sfx.play("whoosh")
		for i = 1, 7 do
			local bar = curtain:FindFirstChild("Bar" .. i) :: Frame?
			if bar then
				task.delay(math.abs(i - 4) * 0.05, function()
					Motion.tween(
						bar,
						0.42,
						{ Position = UDim2.new((i - 1) / 7, -1, if i % 2 == 0 then -1.05 else 1.05, 0) },
						Enum.EasingStyle.Quart,
						Enum.EasingDirection.In
					)
				end)
			end
		end
		task.delay(0.8, function()
			curtain:Destroy()
		end)
		task.wait(0.4)
	end
	go.root.Visible = true
	Motion.enter(go.root, 0.5, 4, 0.5)
	local landed = false
	local leave: () -> ()
	local acked = false
	onPress = function()
		if not acked then
			acked = true
			go.text.Text = "HERE WE GO!"
			Motion.pop(go.root, 0.5)
			Sfx.play("go")
		end
		if landed then
			leave()
		end
	end
	a.root.Visible = true
	Motion.enter(a.root, 0.25, 3.4, 0.42)
	Sfx.play("bonk")
	Motion.shake(0.35)
	task.wait(0.2)
	b.root.Visible = true
	Motion.enter(b.root, 0.25, 3.4, 0.42)
	Sfx.play("bonk", { pitch = 0.8 })
	Motion.shake(0.45)
	Burst.confetti(V3(-16, 12, -50), 26, 1)
	Burst.confetti(V3(16, 12, -50), 26, 1)
	Sfx.play("fanfare")
	Sound.applause(2.2, 0.8)

	local gone = false
	leave = function()
		if gone then
			return
		end
		gone = true
		for _, c in cons do
			c:Disconnect()
		end
		Motion.spring(a.root, { Position = UDim2.fromOffset(700, -320) }, 2.6, 0.9)
		Motion.spring(b.root, { Position = UDim2.fromOffset(700, -260) }, 2.2, 0.9)
		Motion.spring(go.root, { Position = UDim2.fromOffset(700, 1150) }, 2.4, 0.9)
		Sfx.play("whoosh", { pitch = 0.9 })
		-- crane down to the player
		rig:Disconnect()
		local from, t1 = cam.CFrame, os.clock()
		local move: RBXScriptConnection
		move = RunService.RenderStepped:Connect(function()
			local u = math.min(1, (os.clock() - t1) / 0.95)
			local e = u * u * (3 - 2 * u)
			local ch = player.Character
			local r = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			local to = HOME
			if r then
				local at = r.Position + V3(0, 1.5, 0)
				to = CFrame.lookAt(at - r.CFrame.LookVector * 11 + V3(0, 0.6, 0), at + V3(0, 1.1, 0))
			end
			cam.CFrame = from:Lerp(to, e)
			cam.FieldOfView = 58 + 12 * e
			if u >= 1 then
				move:Disconnect()
				cam.CameraType = Enum.CameraType.Custom
				Title.settle()
				Hud.hide("title", false)
				done()
				gui:Destroy()
			end
		end)
	end
	go.root.Activated:Connect(onPress)
	table.insert(
		cons,
		player:GetAttributeChangedSignal("InMatch"):Connect(function()
			if player:GetAttribute("InMatch") then
				leave()
			end
		end)
	)
	task.wait(0.3)
	landed = true
	if pressed then
		-- pressed while the set was still loading: the title gets one good look, then lifts
		onPress()
	elseif player:GetAttribute("InMatch") then
		leave()
	else
		task.delay(7, leave)
	end
end

return Title
