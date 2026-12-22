--!strict
-- The opening: shut furnace doors. The logo is stamped cold into them and heats letter by letter
-- while the crater is sculpted behind; then the doors part on a slow glide over the great hammer.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Kit = script.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local UI = require(script.Parent.UI)
local P = UI.P
local V2 = Vector2.new
local V3 = Vector3.new

local Title = {}
local SCALE = { 0, 2, 4, 7, 9, 12, 14, 16, 19, 24 }

local open = false
local heat = 0 -- 0..1 real progress
local ready = false
local gui: ScreenGui
local letters: { { hot: TextLabel, holder: Frame, lit: boolean } } = {}

function Title.isOpen(): boolean
	return open
end
function Title.progress(v: number)
	heat = math.max(heat, v)
end
function Title.ready()
	ready = true
end

local function door(side: number): Frame
	local d = Instance.new("Frame")
	d.Name = "Door"
	d.BackgroundColor3 = Color3.fromRGB(30, 24, 36)
	d.BorderSizePixel = 0
	d.Size = UDim2.new(0.5, 1, 1, 0)
	d.Position = if side < 0 then UDim2.fromScale(0, 0) else UDim2.new(0.5, -1, 0, 0)
	d.Parent = gui
	for row = 0, 2 do
		for col = 0, 1 do
			local wide = if (col == 0) == (side < 0) then 0.42 else 0.58
			local x = if side < 0 then (if col == 0 then 0 else 0.42) else (if col == 0 then 0 else 0.58)
			local slab = UI.plate(d, "iron", UDim2.new(wide, -6, 1 / 3, -6), UDim2.new(x, 3, row / 3, 3))
			slab.Name = "Slab"
		end
	end
	-- heavy straps across the slabs, and a jamb along the seam
	for _, y in { 0.17, 0.83 } do
		local strap = UI.plate(d, "bar", UDim2.new(1, -40, 0, 46), UDim2.fromScale(0.5, y), V2(0.5, 0.5))
		strap.ZIndex = 2
	end
	local jamb = UI.plate(
		d,
		"tray",
		UDim2.new(0, 40, 1, 40),
		UDim2.fromScale(if side < 0 then 1 else 0, 0.5),
		V2(if side < 0 then 1 else 0, 0.5)
	)
	jamb.ZIndex = 3
	return d
end

local COLD = ColorSequence.new(Color3.fromRGB(128, 116, 140), Color3.fromRGB(84, 74, 96))
local HOT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 246, 214)),
	ColorSequenceKeypoint.new(0.42, Color3.fromRGB(255, 208, 84)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 104, 26)),
})

local function letter(parent: Frame, ch: string, x: number, w: number, px: number, tilt: number, lift: number)
	local h = UI.group(parent, UDim2.fromOffset(w, px), UDim2.new(0, x, 0.5, lift), V2(0.5, 0.5))
	h.Rotation = tilt
	-- text stops growing at 100 px, so the letters are built at 100 and scaled up
	local face = UI.group(h, UDim2.fromOffset(200, 200), UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
	local grow = Instance.new("UIScale")
	grow.Scale = px / 100
	grow.Parent = face
	local function layer(dy: number, color: Color3, stroke: number, strokeColor: Color3, z: number): TextLabel
		local t = UI.label(face, ch, 100, color, {
			size = UDim2.fromScale(1, 1),
			pos = UDim2.new(0.5, 0, 0.5, dy),
			anchor = V2(0.5, 0.5),
			z = z,
		})
		if stroke > 0 then
			local s = Instance.new("UIStroke")
			s.Thickness = stroke
			s.Color = strokeColor
			s.LineJoinMode = Enum.LineJoinMode.Round
			s.Parent = t
		end
		return t
	end
	local dark = Color3.fromRGB(26, 16, 26)
	layer(8, dark, 8, dark, 1)
	local cold = layer(0, Color3.new(1, 1, 1), 5, dark, 2)
	local g1 = Instance.new("UIGradient")
	g1.Color = COLD
	g1.Rotation = 90
	g1.Parent = cold
	local hot = layer(0, Color3.new(1, 1, 1), 5, Color3.fromRGB(110, 26, 14), 3)
	local g2 = Instance.new("UIGradient")
	g2.Color = HOT
	g2.Rotation = 90
	g2.Parent = hot
	hot.TextTransparency = 1
	local st = hot:FindFirstChildOfClass("UIStroke")
	if st then
		st.Transparency = 1
	end
	table.insert(letters, { hot = hot, holder = h, lit = false })
end

local function light(i: number)
	local l = letters[i]
	if not l or l.lit then
		return
	end
	l.lit = true
	Motion.tween(l.hot, 0.28, { TextTransparency = 0 })
	local st = l.hot:FindFirstChildOfClass("UIStroke")
	if st then
		Motion.tween(st, 0.28, { Transparency = 0 })
	end
	Motion.pop(l.holder, 0.16)
	UI.sparks(UI.center(l.holder), 7, 0.7)
	Sfx.note(SCALE[i] - 5, 0.22, "ui", 0.4)
end

-- Runs the whole opening; calls `play` once when the player steps in.
function Title.run(play: () -> ())
	open = true
	local player = Players.LocalPlayer
	gui = UI.screen("Title", 100, true)
	local left, right = door(-1), door(1)
	local seam = Instance.new("Frame")
	seam.BorderSizePixel = 0
	seam.BackgroundColor3 = P.Molten
	seam.AnchorPoint = V2(0.5, 0)
	seam.Position = UDim2.fromScale(0.5, 0)
	seam.Size = UDim2.new(0, 6, 1, 0)
	seam.ZIndex = 4
	seam.Parent = gui
	local glow = Instance.new("Frame")
	glow.BorderSizePixel = 0
	glow.BackgroundColor3 = P.Ember
	glow.AnchorPoint = V2(0.5, 0)
	glow.Position = UDim2.fromScale(0.5, 0)
	glow.Size = UDim2.new(0, 260, 1, 0)
	glow.ZIndex = 4
	glow.Parent = gui
	local gg = Instance.new("UIGradient")
	gg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.32, 0.85),
		NumberSequenceKeypoint.new(0.5, 0.35),
		NumberSequenceKeypoint.new(0.68, 0.85),
		NumberSequenceKeypoint.new(1, 1),
	})
	gg.Parent = glow

	local logo = UI.group(gui, UDim2.fromOffset(1000, 420), UDim2.fromScale(0.5, 0.45), V2(0.5, 0.5))
	logo.ZIndex = 6
	Screen.autoScale(logo, 0.95)
	local word1 = UI.group(logo, UDim2.fromOffset(700, 180), UDim2.fromScale(0.5, 0), V2(0.5, 0))
	local word2 = UI.group(logo, UDim2.fromOffset(860, 220), UDim2.new(0.5, 0, 0, 176), V2(0.5, 0))
	local w1 = { 118, 122, 116, 66, 96 }
	local x = 350 - 518 / 2
	for i, ch in { "A", "N", "V", "I", "L" } do
		letter(word1, ch, x + w1[i] / 2, w1[i], 170, (i - 3) * 1.6, math.abs(i - 3) * 5)
		x += w1[i]
	end
	local w2 = { 142, 142, 148, 194, 118 }
	x = 430 - 744 / 2
	for i, ch in { "B", "R", "A", "W", "L" } do
		letter(word2, ch, x + w2[i] / 2, w2[i], 214, (i - 3) * -1.4, -math.abs(i - 3) * 5)
		x += w2[i]
	end

	local cam = Workspace.CurrentCamera
	local t0 = os.clock()
	local drive = true
	RunService:BindToRenderStep("TitleCam", Enum.RenderPriority.Camera.Value + 5, function()
		if not drive then
			return
		end
		cam = Workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		local t = os.clock() - t0
		local a = math.sin(t * 0.11) * 0.16
		local eye = V3(math.sin(a) * 74, 9 + math.sin(t * 0.17) * 2, -78 + math.cos(a) * 74 - math.min(t, 30) * 0.5)
		cam.CFrame = CFrame.lookAt(eye, V3(0, 17, -166))
		cam.FieldOfView = 58
	end)

	-- heat the letters in step with the real work behind the doors
	local shown = 0
	local began = os.clock()
	while true do
		local dt = task.wait()
		local cap = math.min(heat, (os.clock() - began) / 1.6)
		if ready then
			cap = 1
		end
		shown = math.min(shown + dt * 1.6, cap)
		for i = 1, math.floor(shown * 10 + 0.01) do
			light(i)
		end
		glow.BackgroundTransparency = 0.55 - shown * 0.5
		seam.BackgroundColor3 = P.EmberDeep:Lerp(P.White, shown)
		if ready and shown >= 0.999 then
			break
		end
		if os.clock() - began > 25 then
			break
		end
	end

	-- the hammer falls and the doors part
	Sfx.play("greatSlam")
	Motion.pop(logo:FindFirstChildOfClass("Frame") or logo, 0.1)
	UI.sparks(V2(Screen.viewport().X / 2, Screen.viewport().Y / 2), 70, 1.8)
	t0 = os.clock()
	seam.Visible = false
	Motion.tween(glow, 0.35, { BackgroundTransparency = 1 })
	Motion.tween(left, 0.7, { Position = UDim2.fromScale(-0.56, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	Motion.tween(right, 0.7, { Position = UDim2.fromScale(1.06, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	Motion.spring(logo, { Position = UDim2.fromScale(0.5, 0.36) }, 1.6, 0.7)

	local startBox = UI.group(gui, UDim2.fromOffset(330, 76), UDim2.fromScale(0.5, 1.2), V2(0.5, 1))
	startBox.ZIndex = 6
	Screen.autoScale(startBox, 0.95)
	local go = false
	UI.hot(startBox, "Light the forge", UDim2.fromScale(1, 1), function()
		go = true
	end, { px = 34 })
	Motion.spring(startBox, { Position = UDim2.new(0.5, 0, 1, -56) }, 2.4, 0.7)
	local conn = UserInputService.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		go = go
			or kind == Enum.UserInputType.Keyboard
			or kind == Enum.UserInputType.Gamepad1
			or kind == Enum.UserInputType.Touch
			or kind == Enum.UserInputType.MouseButton1
	end)
	task.wait(0.35)
	while not go do
		task.wait()
	end
	conn:Disconnect()

	-- hand the camera over: sweep down behind the smith, already facing the great hammer
	Sfx.play("whoosh")
	Motion.tween(
		startBox,
		0.18,
		{ Position = UDim2.fromScale(0.5, 1.25) },
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In
	)
	Motion.tween(logo, 0.24, { Position = UDim2.fromScale(0.5, -0.5) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	drive = false
	player.CameraMaxZoomDistance = 36
	player.CameraMinZoomDistance = 17
	local from = cam.CFrame
	local fov = cam.FieldOfView
	local start = os.clock()
	while true do
		RunService.RenderStepped:Wait()
		cam = Workspace.CurrentCamera
		local a = math.clamp((os.clock() - start) / 0.95, 0, 1)
		local e = 1 - (1 - a) ^ 3
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local at = if root and root:IsA("BasePart") then root.Position else V3(0, 3, 36)
		local goal = CFrame.lookAt(at + V3(0, 7.2, 16), at + V3(0, 3.4, -8))
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = from:Lerp(goal, e)
		cam.FieldOfView = fov + (70 - fov) * e
		if a >= 1 then
			break
		end
	end
	RunService:UnbindFromRenderStep("TitleCam")
	cam.CameraType = Enum.CameraType.Custom
	open = false
	play()
	task.delay(0.6, function()
		player.CameraMinZoomDistance = 6
	end)
	task.delay(0.4, function()
		gui:Destroy()
	end)
end

return Title
