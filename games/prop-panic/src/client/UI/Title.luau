--!strict
-- Title: plum theatre curtains, ten felt letters that drop in one by one, and a slow drift across the hall.
local UserInputService = game:GetService("UserInputService")

local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Sound = require(script.Parent.Parent.Sound)
local Felt = require(script.Parent.Felt)

local Title = {}
local V2, V3 = Vector2.new, Vector3.new
local scl, off = UDim2.fromScale, UDim2.fromOffset
Title.playing = false

local WORDS = { "PROP", "PANIC" }
local DYE = { Felt.Coral, Felt.Butter, Felt.Mint, Color3.fromRGB(196, 168, 246), Felt.Butter, Felt.Coral }

type Letter = { root: Frame, goal: UDim2, tilt: number }

local function letter(parent: Instance, char: string, color: Color3, size: number, z: number): Frame
	local root = Felt.box(parent, char, off(size, size * 1.1), nil, V2(0.5, 0.5))
	root.ZIndex = z
	local function layer(c: Color3, stroke: Color3?, thick: number, dy: number): TextLabel
		local l = Felt.text(root, char, size, c, { font = Felt.Display, size = scl(1, 1), position = off(0, dy) })
		if stroke then
			local st = Instance.new("UIStroke")
			st.Color = stroke
			st.Thickness = thick
			st.LineJoinMode = Enum.LineJoinMode.Round
			st.Parent = l
		end
		return l
	end
	layer(Color3.fromRGB(30, 18, 48), Color3.fromRGB(30, 18, 48), size * 0.085, size * 0.075)
	layer(color:Lerp(Felt.Night, 0.5), color:Lerp(Felt.Night, 0.5), size * 0.08, size * 0.03)
	layer(color, Felt.Cream, size * 0.055, 0)
	local face = layer(Color3.new(1, 1, 1), nil, 0, 0)
	local g = Instance.new("UIGradient")
	g.Rotation = 78
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, color:Lerp(Color3.new(1, 1, 1), 0.34)),
		ColorSequenceKeypoint.new(0.5, color),
		ColorSequenceKeypoint.new(1, color:Lerp(Felt.Berry, 0.24)),
	})
	g.Parent = face
	return root
end

-- Runs the opening. `ready` says when the hall is built; `done` runs as the curtains hand over to play.
function Title.play(ready: () -> boolean, behind: () -> CFrame?, done: () -> ())
	Title.playing = true
	local gui = Screen.layer("Title", 40, true)
	local view = Screen.viewport()
	while view.X < 100 do
		task.wait()
		view = Screen.viewport()
	end
	local cover = Instance.new("Frame")
	cover.Size = scl(1, 1)
	cover.BackgroundColor3 = Color3.fromRGB(40, 26, 62)
	cover.BorderSizePixel = 0
	cover.Parent = gui
	-- curtains
	local folds = {}
	for side = -1, 1, 2 do
		local c = Instance.new("ImageLabel")
		c.BackgroundTransparency = 1
		c.Size = scl(0.53, 1.06)
		c.AnchorPoint = V2(if side < 0 then 0 else 1, 0)
		c.Position = scl(if side < 0 then 0 else 1, -0.02)
		c.ZIndex = 2
		c.Parent = gui
		Felt.picture("curtain", 240, 135, c, function(x, y)
			local sag = math.sin(y / 135 * 2.2) * 5
			local w = (x + sag) / 240 * math.pi * 2 * 5.5
			local k = 0.62 + 0.3 * math.sin(w) + 0.1 * math.sin(w * 2.3 + 1)
			k *= 0.72 + 0.4 * (1 - math.abs(y / 135 - 0.42))
			local hem = y > 122 and y < 128
			if hem then
				return 0.95 * k + 0.1, 0.72 * k + 0.08, 0.42 * k + 0.05, 1
			end
			return 0.36 * k + 0.03, 0.2 * k + 0.02, 0.5 * k + 0.06, 1
		end)
		folds[if side < 0 then 1 else 2] = c
	end

	local board = Felt.box(gui, "Logo", off(1200, 520), scl(0.5, 0.42), V2(0.5, 0.5))
	board.ZIndex = 5
	local fit = Instance.new("UIScale")
	fit.Scale = math.min(view.X / 1300, view.Y / 700)
	fit.Parent = board
	local letters: { Letter } = {}
	local n = 0
	for row, word in WORDS do
		local size = if row == 1 then 214 else 236
		local gap = if row == 1 then 176 else 184
		for i = 1, #word do
			n += 1
			local x = (i - (#word + 1) / 2) * gap
			local y = (row - 1.5) * 220 + math.sin(n * 1.9) * 12
			local tilt = math.sin(n * 2.4) * 8
			local l = letter(board, string.sub(word, i, i), DYE[(n - 1) % #DYE + 1], size, 5 + n)
			l.Rotation = tilt
			l.Position = UDim2.new(0.5, x, 0.5, y - 700)
			table.insert(letters, { root = l, goal = UDim2.new(0.5, x, 0.5, y), tilt = tilt })
			if row == 1 and i == 3 then
				-- the O is watching you
				for s = -1, 1, 2 do
					local eye = Felt.box(l, "Eye", off(50, 60), UDim2.new(0.5, s * 27, 0.5, 4), V2(0.5, 0.5))
					eye.BackgroundTransparency = 0
					eye.BackgroundColor3 = Color3.fromRGB(255, 252, 244)
					eye.ZIndex = 8
					local r = Instance.new("UICorner")
					r.CornerRadius = UDim.new(0.5, 0)
					r.Parent = eye
					local st = Instance.new("UIStroke")
					st.Thickness = 5
					st.Color = Felt.Night
					st.Parent = eye
					local pupil = Felt.box(eye, "Pupil", off(27, 33), scl(0.5, 0.55), V2(0.5, 0.5))
					pupil.BackgroundTransparency = 0
					pupil.BackgroundColor3 = Felt.Night
					r = Instance.new("UICorner")
					r.CornerRadius = UDim.new(0.5, 0)
					r.Parent = pupil
					local shine = Felt.box(pupil, "Shine", off(10, 10), scl(0.68, 0.26), V2(0.5, 0.5))
					shine.BackgroundTransparency = 0
					shine.BackgroundColor3 = Color3.new(1, 1, 1)
					r = Instance.new("UICorner")
					r.CornerRadius = UDim.new(0.5, 0)
					r.Parent = shine
				end
			end
		end
	end
	local line = Felt.text(board, "Hide in plain sight. Hold very still.", 38, Felt.Cream, {
		font = Felt.Hand,
		outline = Felt.Night,
		thick = 4,
		size = off(900, 48),
		position = UDim2.new(0.5, 0, 1, -8),
		anchor = V2(0.5, 0),
	})
	line.TextTransparency = 1
	local lineStroke = line:FindFirstChildOfClass("UIStroke")
	if lineStroke then
		lineStroke.Transparency = 1
	end

	-- slow walk through the hall
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local t0 = os.clock()
	local handing = false
	local from, to = CFrame.lookAt(V3(-24, 25, -34), V3(4, 21, 70)), CFrame.lookAt(V3(-3, 13, -30), V3(1, 19, 70))
	local rig: RBXScriptConnection
	rig = game:GetService("RunService").RenderStepped:Connect(function()
		if handing then
			return
		end
		local k = math.clamp((os.clock() - t0) / 7, 0, 1)
		k = k * k * (3 - 2 * k)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = from:Lerp(to, k)
		camera.FieldOfView = 62
	end)

	local skipped = false
	local tap = UserInputService.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Keyboard
			or input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.Gamepad1
		then
			skipped = true
		end
	end)

	for i, l in letters do
		task.delay(0.12 + i * 0.07, function()
			l.root.Rotation = l.tilt * -3
			Motion.spring(l.root, { Position = l.goal, Rotation = l.tilt }, 3.4, 0.52)
			task.wait(0.16)
			Sfx.play("letter", { pitch = 0.9 + i * 0.06 })
		end)
	end
	while not ready() and os.clock() - t0 < 9 do
		task.wait()
	end
	while os.clock() - t0 < 1.1 do
		task.wait()
	end
	cover:Destroy()
	Sfx.play("page")
	Motion.tween(folds[1], 0.9, { Position = scl(-0.56, -0.02) }, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut)
	Motion.tween(folds[2], 0.9, { Position = scl(1.56, -0.02) }, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut)
	Motion.tween(line, 0.5, { TextTransparency = 0 })
	if lineStroke then
		Motion.tween(lineStroke, 0.5, { Transparency = 0 })
	end
	local open = os.clock()
	skipped = false
	while not skipped and os.clock() - open < 3.4 do
		task.wait()
	end
	tap:Disconnect()
	Sfx.play("page")
	for i, l in letters do
		task.delay(i * 0.02, function()
			Motion.spring(l.root, { Position = l.goal - off(0, 900) }, 2.4, 1)
		end)
	end
	Motion.tween(line, 0.2, { TextTransparency = 1 })
	if lineStroke then
		Motion.tween(lineStroke, 0.2, { Transparency = 1 })
	end
	-- hand the camera to the player
	handing = true
	rig:Disconnect()
	local goal = behind()
	if goal then
		Motion.tween(
			camera,
			0.75,
			{ CFrame = goal, FieldOfView = 70 },
			Enum.EasingStyle.Cubic,
			Enum.EasingDirection.InOut
		)
		task.wait(0.75)
	end
	camera.FieldOfView = 70
	camera.CameraType = Enum.CameraType.Custom
	Title.playing = false
	Sound.unlock()
	done()
	task.wait(0.6)
	gui:Destroy()
end

return Title
