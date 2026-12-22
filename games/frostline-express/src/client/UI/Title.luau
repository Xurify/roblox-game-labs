--!strict
-- Title: the train builds behind the lettering, then the platform appears and any key boards you.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Look = require(script.Parent.Look)
local Bus = require(script.Parent.Bus)
local Cine = require(script.Parent.Cine)
local Sounds = require(script.Parent.Sounds)
local P = Look.P

local Title = {}

local function ease(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
-- Drifts along the platform toward the lamp-lit nose of the engine.
local function drift(t: number): (CFrame, number)
	local k = ease(t / 14)
	local eye = Vector3.new(-134, 6.4, 24):Lerp(Vector3.new(-128, 7, 21.5), k)
	local target = Vector3.new(-111, 9.4, 3):Lerp(Vector3.new(-106, 9, 3), k)
	return CFrame.lookAt(eye, target), 52
end

function Title.run(progress: () -> number, ready: () -> boolean, dressed: () -> boolean, done: () -> ())
	local root = Look.canvas("Title", 50)
	local cover = Look.frame(
		root,
		{ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(14, 20, 36) }
	)
	Look.fade(cover, Color3.fromRGB(150, 170, 230), Color3.fromRGB(255, 255, 255))
	local shade = Look.frame(root, {
		Size = UDim2.fromScale(0.62, 1),
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(8, 12, 26),
		ZIndex = 1,
	})
	local g = Look.fade(shade, Color3.new(1, 1, 1), Color3.new(1, 1, 1), 0)
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.55, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})

	local small = Screen.compact()
	local k = if small then 0.55 else 1
	local block = Look.frame(root, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, if small then 48 else 96, 0.44, 0),
		Size = UDim2.fromOffset(760, 380),
		ZIndex = 3,
	})
	local u = Instance.new("UIScale")
	u.Scale = k
	u.Parent = block
	-- One lockup: the big frosted name, and under it EXPRESS riding on the rail behind a tiny engine.
	local function letters(text: string, size: number, at: Vector2, grow: number, grad: ColorSequence): TextLabel
		local holder = Look.frame(block, {
			Position = UDim2.fromOffset(at.X, at.Y),
			Size = UDim2.fromOffset(700, size * 1.2),
			ZIndex = 3,
		})
		local up = Instance.new("UIScale") -- engine text stops at 100 px, so the name is drawn bigger here
		up.Scale = grow
		up.Parent = holder
		local dark = Color3.fromRGB(26, 12, 20)
		local function line(dx: number, dy: number, color: Color3, z: number): TextLabel
			return Look.text(holder, text, size, color, {
				FontFace = Look.Display,
				Position = UDim2.fromOffset(dx, dy),
				Size = UDim2.fromScale(1, 1),
				TextTruncate = Enum.TextTruncate.None,
				ZIndex = z,
			})
		end
		Look.ink(line(1.5, 4, dark, 3), dark, 4)
		Look.ink(line(0.6, 1.6, P.BrassDark, 4), P.BrassDark, 1.4)
		local l = line(0, 0, Color3.new(1, 1, 1), 5)
		local f = Instance.new("UIGradient")
		f.Rotation = 90
		f.Color = grad
		f.Parent = l
		return l
	end
	letters(
		"Frostline",
		96,
		Vector2.new(0, 0),
		2,
		ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(214, 236, 255)),
			ColorSequenceKeypoint.new(0.42, Color3.fromRGB(240, 248, 255)),
			ColorSequenceKeypoint.new(0.5, P.Cream),
			ColorSequenceKeypoint.new(0.7, P.BrassLight),
			ColorSequenceKeypoint.new(0.84, P.Brass),
			ColorSequenceKeypoint.new(1, P.BrassDark),
		})
	)
	letters("E X P R E S S", 62, Vector2.new(8, 196), 1, ColorSequence.new(P.BrassLight, P.Brass))
	-- the rail
	for i, y in { 280, 290 } do
		local rail = Look.frame(block, {
			Position = UDim2.fromOffset(8, y),
			Size = UDim2.fromOffset(0, if i == 1 then 4 else 2),
			BackgroundTransparency = 0,
			BackgroundColor3 = if i == 1 then P.Brass else P.BrassDark,
			ZIndex = 4,
		})
		Motion.tween(rail, 0.9, { Size = UDim2.fromOffset(690, if i == 1 then 4 else 2) }, Enum.EasingStyle.Quart)
	end
	task.spawn(function()
		local e = Look.picture(block, "engine", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromOffset(470, 282),
			Size = UDim2.fromOffset(118, 69),
			ImageColor3 = P.BrassLight,
			ZIndex = 5,
		})
		Motion.tween(e, 1.6, { Position = UDim2.fromOffset(634, 282) }, Enum.EasingStyle.Quart)
	end)
	Look.text(block, "Keep the fire burning. Find out who wants it cold.", 29, P.Cream, {
		Position = UDim2.fromOffset(8, 302),
		Size = UDim2.fromOffset(760, 42),
		FontFace = Look.Italic,
		TextTruncate = Enum.TextTruncate.None,
		ZIndex = 4,
	})

	-- a tiny engine drags the loading line along
	local track = Look.frame(root, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, if small then 48 else 102, 1, if small then -36 else -92),
		Size = UDim2.fromOffset(if small then 320 else 560, 40),
		ZIndex = 3,
	})
	local ends: { Frame } = {}
	for i = 0, 1 do
		local stop = Look.frame(track, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(i, 0, 1, -2),
			Size = UDim2.fromOffset(15, 15),
			BackgroundTransparency = 0,
			BackgroundColor3 = if i == 0 then P.Amber else P.Cream,
			ZIndex = 5,
		})
		Look.round(stop)
		table.insert(ends, stop)
	end
	local rail = Look.frame(track, {
		Position = UDim2.new(0, 0, 1, -4),
		Size = UDim2.new(1, 0, 0, 4),
		BackgroundTransparency = 0.45,
		BackgroundColor3 = P.Cream,
		ZIndex = 3,
	})
	local run = Look.frame(track, {
		Position = UDim2.new(0, 0, 1, -4),
		Size = UDim2.fromOffset(0, 4),
		BackgroundTransparency = 0,
		BackgroundColor3 = P.Amber,
		ZIndex = 4,
	})
	local loco: ImageLabel? = nil
	task.spawn(function()
		local l = Look.picture(track, "engine", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0, 0, 1, -3),
			Size = UDim2.fromOffset(58, 34),
			ImageColor3 = P.BrassLight,
			ZIndex = 5,
		})
		loco = l
	end)

	local shownAt = os.clock()
	local along = 0
	local live = RunService.RenderStepped:Connect(function(dt)
		along += (progress() - along) * math.min(1, dt * 5)
		run.Size = UDim2.new(along, 0, 0, 4)
		if loco then
			loco.Position = UDim2.new(along, 0, 1, -3 - math.abs(math.sin(os.clock() * 12)) * 1.5)
		end
	end)
	-- never lift the curtain on a missing interface; the scenery alone may be late on a slow machine
	while not (ready() and os.clock() - shownAt > 0.6 and (dressed() or os.clock() - shownAt > 40)) do
		task.wait()
	end
	along = 1
	task.wait(0.1)
	live:Disconnect()

	-- curtain up
	Cine.play(drift, 1e5)
	task.wait(0.12)
	Motion.tween(cover, 0.9, { BackgroundTransparency = 1 })
	Motion.tween(rail, 0.3, { BackgroundTransparency = 1 })
	Motion.tween(run, 0.3, { BackgroundTransparency = 1 })
	for _, stop in ends do
		Motion.tween(stop, 0.3, { BackgroundTransparency = 1 })
	end
	if loco then
		Motion.tween(
			loco,
			0.22,
			{ Position = UDim2.new(1.05, 0, 1, -3), ImageTransparency = 1 },
			Enum.EasingStyle.Linear,
			Enum.EasingDirection.Out
		)
	end
	Sounds.whistle(false)

	local go = false
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local board = Look.sign(
		root,
		"signRed",
		if touch then "Tap to board" else "Press any key to board",
		"bell",
		P.Cream,
		{
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, if small then 48 else 100, 1, if small then -18 else -64),
			Size = UDim2.fromOffset(340, 64),
			ZIndex = 5,
		},
		function()
			go = true
		end
	)
	Motion.enter(board, 0.7)
	local input = UserInputService.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Focus then
			go = true
		end
	end)
	local at = os.clock()
	while not go and os.clock() - at < 60 do
		task.wait()
	end
	input:Disconnect()
	Motion.tween(shade, 0.5, { BackgroundTransparency = 1 })
	Motion.spring(block, { Position = UDim2.new(0, -1000, 0.44, 0) }, 1.6, 1)
	Motion.spring(board, { Position = UDim2.new(0, 100, 1, 200) }, 2, 1)
	Cine.stop()
	Bus.title = false
	done()
	task.wait(1)
	local gui = root.Parent
	if gui then
		gui:Destroy()
	end
end

return Title
