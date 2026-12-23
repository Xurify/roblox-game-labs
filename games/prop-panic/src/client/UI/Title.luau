--!strict
-- Title: plum theatre curtains with somebody peeking through, then the stuffed letters drop onto the hall rug.
local UserInputService = game:GetService("UserInputService")

local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Logo = require(script.Parent.Parent.House.Logo)
local Sound = require(script.Parent.Parent.Sound)
local Felt = require(script.Parent.Felt)
local arrived = require(script.Parent.Parent.Arrived)

local Title = {}
local V2, V3 = Vector2.new, Vector3.new
local scl, off = UDim2.fromScale, UDim2.fromOffset
Title.playing = false

-- Ten soft folds across the screen. A gradient needs no painting, so the very first frame is already cloth.
local function foldsOf(): ColorSequence
	local keys = {}
	for i = 0, 18 do
		local up = i % 2 == 0
		keys[i + 1] =
			ColorSequenceKeypoint.new(i / 18, if up then Color3.fromRGB(52, 32, 80) else Color3.fromRGB(104, 66, 146))
	end
	return ColorSequence.new(keys)
end

local function round(f: Frame, color: Color3)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = color
	local r = Instance.new("UICorner")
	r.CornerRadius = UDim.new(0.5, 0)
	r.Parent = f
end

-- Runs the opening. `ready` says when the hall is built; `done` runs as the curtains hand over to play.
function Title.play(ready: () -> boolean, built: () -> boolean, behind: () -> CFrame?, done: () -> ())
	Title.playing = true
	local gui = Screen.layer("Title", 40, true)
	local view = Screen.viewport()
	while view.X < 100 do
		task.wait()
		view = Screen.viewport()
	end
	local cover = Instance.new("Frame")
	cover.Size = scl(1, 1)
	cover.BackgroundColor3 = Color3.new(1, 1, 1)
	cover.BorderSizePixel = 0
	local g = Instance.new("UIGradient")
	g.Color = foldsOf()
	g.Parent = cover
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

	-- somebody peeks through the gap while the hall is set up, and a thread sews its way across
	local fit = Instance.new("UIScale")
	fit.Scale = math.min(view.X / 1600, view.Y / 900)
	local fits = { fit }
	local peek = Felt.box(gui, "Peek", off(420, 260), scl(0.5, 0.5), V2(0.5, 0.5))
	peek.ZIndex = 5
	fit.Parent = peek
	local gap = Felt.box(peek, "Gap", off(330, 150), scl(0.5, 0), V2(0.5, 0))
	round(gap, Color3.fromRGB(24, 14, 40))
	local lids = {}
	for s = -1, 1, 2 do
		local eye = Felt.box(gap, "Eye", off(88, 104), UDim2.new(0.5, s * 58, 0.5, 0), V2(0.5, 0.5))
		round(eye, Color3.fromRGB(255, 252, 244))
		local pupil = Felt.box(eye, "Pupil", off(46, 56), scl(0.5, 0.52), V2(0.5, 0.5))
		round(pupil, Felt.Night)
		round(Felt.box(pupil, "Shine", off(16, 16), scl(0.66, 0.28), V2(0.5, 0.5)), Color3.new(1, 1, 1))
		table.insert(lids, { eye = eye, pupil = pupil })
	end
	local dashes = {}
	for i = 1, 12 do
		local d = Felt.box(peek, "Stitch", off(20, 7), UDim2.new(0.5, (i - 6.5) * 32, 0, 206), V2(0.5, 0.5))
		round(d, Felt.Butter)
		d.BackgroundTransparency = 0.82
		dashes[i] = d
	end

	-- the name is sewn on the cloth from the very first frame
	local name = Felt.box(gui, "Name", off(1200, 220), scl(0.5, 0.24), V2(0.5, 0.5))
	name.ZIndex = 5
	fits[2] = fit:Clone()
	fits[2].Parent = name
	local letters = {}
	local word = "PROP PANIC"
	for i = 1, #word do
		local ch = string.sub(word, i, i)
		if ch ~= " " then
			local l =
				Felt.text(name, ch, 150, ({ Felt.Coral, Felt.Butter, Felt.Mint, Felt.Lavender })[(i - 1) % 4 + 1], {
					font = Felt.Display,
					size = off(130, 170),
					position = off(600 + (i - 5.5) * 104, 110 + (i % 2) * 12 - 6),
					anchor = V2(0.5, 0.5),
					outline = Felt.Cream,
					thick = 7,
					z = 6,
				})
			l.Rotation = ((i * 7) % 5 - 2) * 2.4
			table.insert(letters, l)
		end
	end

	local board = Felt.box(gui, "Board", off(1200, 160), scl(0.5, 0.86), V2(0.5, 0.5))
	board.ZIndex = 5
	fits[3] = fit:Clone()
	fits[3].Parent = board
	-- the window can still change size behind the curtain (phones do it on the first frames)
	task.spawn(function()
		while gui.Parent do
			view = gui.AbsoluteSize
			for _, f in fits do
				f.Scale = math.min(view.X / 1600, view.Y / 900)
			end
			task.wait(0.1)
		end
	end)
	local line = Felt.box(board, "Tagline", off(660, 74), scl(0.5, 0.5), V2(0.5, 0.5))
	line.ZIndex = 20
	Felt.ribbon(line, 660, 74, Felt.Violet)
	Felt.text(line, "Hide in plain sight. Hold very still.", 34, Felt.Cream, {
		font = Felt.Hand,
		size = UDim2.new(1, -90, 1, -14),
		position = off(45, 3),
		z = 22,
	})
	local lineSize = Motion.scaleOf(line)
	lineSize.Scale = 0

	-- slow walk through the hall
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local t0 = os.clock()
	local handing = false
	local opened = math.huge
	local aim = Logo.center.Position + V3(0, 9.6, 0)
	local from, to = CFrame.lookAt(V3(-24, 15, -22), aim), CFrame.lookAt(V3(-10, 9, -12), aim)
	local rig: RBXScriptConnection
	rig = game:GetService("RunService").RenderStepped:Connect(function()
		if handing then
			return
		end
		local k = math.clamp((os.clock() - opened) / 4.4, 0, 1)
		k = 1 - (1 - k) ^ 2.4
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

	local function waiting(now: number)
		local t = now - t0
		for i, l in letters do
			l.Rotation = ((i * 7) % 5 - 2) * 2.4 + math.sin(t * 2.2 + i) * 1.6
		end
		local glance = math.sin(t * 1.9) * 0.16
		local blink = (t + 0.4) % 1.9
		local open = if blink < 0.16 then math.abs(blink / 0.16 - 0.5) * 2 else 1
		for _, l in lids do
			l.eye.Size = off(88, 6 + 98 * open)
			l.pupil.Position = scl(0.5 + glance, 0.52)
		end
		local sewn = 12 * (1 - math.exp(-t * 0.42))
		for i, d in dashes do
			d.BackgroundTransparency = 0.82 * (1 - math.clamp(sewn - i + 1, 0, 1))
		end
	end
	while (not ready() and os.clock() - t0 < 25) or os.clock() - t0 < 0.9 or not arrived() do
		waiting(os.clock())
		-- the picture barely moves behind the curtain, so building may take longer frames
		Mesh.slice = if os.clock() - t0 > 5 then 0.09 elseif os.clock() - t0 > 0.8 then 0.04 else 0.02
		task.wait()
	end
	Mesh.slice = 0.014
	opened = os.clock()
	peek:Destroy()
	Motion.tween(name, 0.45, { Position = scl(0.5, -0.3) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.delay(0.3, Logo.drop)
	cover:Destroy()
	Sfx.play("page")
	Sound.curtain()
	Motion.tween(folds[1], 0.9, { Position = scl(-0.56, -0.02) }, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut)
	Motion.tween(folds[2], 0.9, { Position = scl(1.56, -0.02) }, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut)
	task.delay(1.15, function()
		Motion.spring(lineSize, { Scale = 1 }, 4, 0.6)
	end)
	local open = os.clock()
	skipped = false
	-- a slow device holds the title a little longer rather than show an unfinished room
	while (not skipped and os.clock() - open < 3.9) or (not built() and os.clock() - open < 11) do
		if skipped or os.clock() - open > 3.9 then
			Mesh.slice = 0.03
		end
		task.wait()
	end
	tap:Disconnect()
	Sfx.play("page")
	Logo.pop()
	Motion.tween(lineSize, 0.2, { Scale = 0 })
	Mesh.slice = 0.007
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
