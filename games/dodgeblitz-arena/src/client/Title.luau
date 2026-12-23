--!strict
-- The opening: the curtain lifts off a slow flight over the live court, one key drops you into the game.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent :: Instance
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Mesh = require(Kit:WaitForChild("Mesh", 10) :: ModuleScript) :: any
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Screen = require(Kit:WaitForChild("Screen", 10) :: ModuleScript) :: any
local Athlete = require(Client:WaitForChild("Athlete", 10) :: ModuleScript) :: any
local BallArt = require(Client:WaitForChild("BallArt", 10) :: ModuleScript) :: any
local Cam = require(Client:WaitForChild("Cam", 10) :: ModuleScript) :: any
local Fx = require(Client:WaitForChild("Fx", 10) :: ModuleScript) :: any
local Sound = require(Client:WaitForChild("Sound", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any
local World = require(Client:WaitForChild("World", 10) :: ModuleScript) :: any
local arrived = require(script.Parent.Arrived)
local Action = (ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder):WaitForChild("Action", 10) :: RemoteEvent

local Title = { done = false, playedAt = 0, clear = function() end }

-- Key art: a low camera on the centre circle, your athlete about to throw and a rival daring you to.
local EYE, LOOK = Vector3.new(27, 2.7, 3), Vector3.new(-60, 19, 1)

local function flight(t: number): CFrame
	-- pushes in and then keeps drifting, so the view never freezes on an idle player
	local push = 5 * math.exp(-t * 0.9)
	local eye = EYE + Vector3.new(push, push * 0.5, math.sin(t * 0.21) * 1.1)
	return CFrame.lookAt(eye, LOOK) * CFrame.Angles(0, 0, math.sin(t * 0.4) * 0.008)
end

local function heroes(): (number) -> ()
	local folder = Instance.new("Folder")
	folder.Name = "TitleHeroes"
	folder.Parent = workspace
	local you = Athlete.statue(Fx.me, "A", nil, folder)
	local rival = Athlete.statue("bot7", "B", nil, folder)
	local ball = BallArt.make("standard", nil, 2.4, folder)
	local view = CFrame.lookAt(EYE, LOOK)
	local f = Vector3.new(view.LookVector.X, 0, view.LookVector.Z).Unit
	local r = f:Cross(Vector3.yAxis)
	local floor = Vector3.new(EYE.X, 0, EYE.Z)
	local at, bt = floor + f * 9.5 - r * 7.6, floor + f * 11 + r * 8.8
	local a = CFrame.lookAt(at, at + r - f * 0.75)
	local b = CFrame.lookAt(bt, bt - r - f * 0.7)
	local clock = 0
	Title.clear = function()
		folder:Destroy()
	end
	return function(dt: number)
		clock += dt
		Athlete.stand(you, a, dt, clock, { match = true, holding = true, windup = 0.8 + 0.2 * math.sin(clock * 1.7) })
		Athlete.stand(rival, b, dt, clock, { match = true })
		ball.part.CFrame = you.hand
	end
end

function Title.run()
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui", 10) :: PlayerGui
	local curtain = gui:WaitForChild("Curtain", 3) :: ScreenGui?
	Cam.owner = "title"
	local started = os.clock()
	local act: ((number) -> ())? = nil
	local fly = RunService.RenderStepped:Connect(function(dt: number)
		if act then
			act(dt)
		end
		if Cam.owner == "title" then
			local cam = workspace.CurrentCamera
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = flight(math.max(0, os.clock() - started))
			cam.FieldOfView = 58
		end
	end)
	local boot = os.clock()
	-- a press during the curtain counts too: it plays the moment the court is dressed
	local go, lit = false, false
	local function start()
		go = true
	end
	local input = UserInputService.InputBegan:Connect(function(i)
		local t = i.UserInputType
		local press = t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
		local key = t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.Gamepad1
		if key or (press and (not lit or os.clock() - started > 0.4)) then
			start()
		end
	end)
	while (not World.ready and os.clock() - boot < 9) or os.clock() - boot < 0.9 or not arrived() do
		task.wait()
	end
	Mesh.pace = 0.004
	task.spawn(Athlete.preload)
	act = heroes()
	task.wait(0.15)
	started = os.clock()
	lit = true

	local layer = Screen.layer("Title", 101)
	local play = Theme.button(layer, {
		name = "Play",
		text = "STEP ON COURT",
		color = Theme.coral,
		size = UDim2.fromOffset(400, 92),
		position = UDim2.new(0.5, 0, 1, 160),
		anchor = Vector2.new(0.5, 1),
		textSize = 38,
	})
	Screen.autoScale(play, 0.7)
	if UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
		local cap = Theme.keycap(play, "SPACE", 38)
		cap.AnchorPoint = Vector2.new(0.5, 0.5)
		cap.Position = UDim2.new(0.5, 0, 1, 10)
	end

	-- lift the curtain: it swings up and away like a poster torn off a wall
	if curtain then
		local back = curtain:FindFirstChild("Backdrop") :: Frame?
		if back then
			Motion.tween(
				back,
				0.55,
				{ Position = UDim2.fromScale(0.5, -1.4), Rotation = -20 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
		end
		local logo = curtain:FindFirstChild("Logo") :: Frame?
		if logo then
			Motion.tween(
				logo,
				0.7,
				{ Position = UDim2.fromScale(0.5, 0.31) },
				Enum.EasingStyle.Back,
				Enum.EasingDirection.Out
			)
		end
	end
	Sound.play("whiff", { pitch = 0.6, vol = 0.8 })
	Sound.play("roar", { vol = 0.4 })
	Motion.spring(play, { Position = UDim2.new(0.5, 0, 1, -54) }, 3, 0.55)

	play.Activated:Connect(start)
	-- an idle player is walked onto the court, where the coach strip tells them the one thing to do
	while (not go or os.clock() - started < 0.7) and os.clock() - started < 11 do
		play.Rotation = math.sin((os.clock() - started) * 3) * 0.8
		task.wait()
	end
	input:Disconnect()
	Action:FireServer("ready")
	Sound.play("buzzer", { vol = 0.5 })
	Sound.play("throwHot")
	Motion.tween(play, 0.2, { Position = UDim2.new(0.5, 0, 1, 170) })

	-- the letters are thrown off the screen, and a team-coloured strip wipes to the court
	local wipe = Theme.make("Frame", {
		Name = "Wipe",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(-1.3, 0.5),
		Size = UDim2.fromScale(1.5, 2.4),
		Rotation = 14,
		BackgroundColor3 = Theme.coral,
		BorderSizePixel = 0,
		Parent = Screen.layer("Wipe", 99, true),
	})
	for i, c in { Theme.gold, Theme.paper } do
		Theme.make("Frame", {
			BorderSizePixel = 0,
			BackgroundColor3 = c,
			Position = UDim2.fromScale(if i == 1 then 1 else 1.05, 0),
			Size = UDim2.fromScale(if i == 1 then 0.05 else 0.02, 1),
			Parent = wipe,
		})
	end
	if curtain then
		curtain:SetAttribute("Leaving", true)
		local logo = curtain:FindFirstChild("Logo")
		if logo then
			for i, l in logo:GetChildren() do
				if l:IsA("Frame") then
					local side = if i % 2 == 0 then 1 else -1
					task.delay(i * 0.012, function()
						Motion.tween(l, 0.34, {
							Position = l.Position + UDim2.fromOffset(side * (300 + i * 60), -900 + (i % 3) * 260),
							Rotation = side * 160,
						}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					end)
				end
			end
		end
	end
	Motion.tween(wipe, 0.3, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.32)
	-- wait under the wipe until the server has put us on the court
	local t0 = os.clock()
	local player = Players.LocalPlayer
	while os.clock() - t0 < 1.2 do
		local c = player.Character
		if c and c:GetAttribute("InMatch") == true then
			break
		end
		task.wait()
	end
	Cam.owner = "play"
	Mesh.pace = 0.003
	Title.done = true
	Title.playedAt = os.clock()
	fly:Disconnect()
	act = nil
	Title.clear()
	task.wait(0.05)
	Motion.tween(wipe, 0.34, { Position = UDim2.fromScale(2.4, 0.5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	Motion.kickFov(10)
	task.delay(0.5, function()
		if curtain then
			curtain:Destroy()
		end
		layer:Destroy()
		if wipe.Parent then
			wipe.Parent:Destroy()
		end
	end)
end

return Title
