--!strict
-- Opening: the name is laid tile by tile while the world is sculpted, then the wall flips away over the bay.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Art = require(script.Parent.Art)
local Motion = require(script.Parent.Kit.Motion)
local Paint = require(script.Parent.Kit.Paint)
local Scenery = require(script.Parent.Scenery)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Theme = require(script.Parent.Theme)

local Title = {}
Title.playing = true

local LocalPlayer = Players.LocalPlayer
local V2 = Vector2.new
local rgb = Art.rgb

local gui: ScreenGui
local wall: Frame
local cells: { ImageLabel } = {}
local wordmark: Frame
local letters: { { tile: ImageLabel, laid: boolean, scale: UIScale } } = {}
local laid = 0
local COLS, ROWS = 10, 6

-- One hand-painted wall tile: quarter arcs in the corners and a small star, tone on tone.
local function wallTile(): Content?
	local base, line, pale = { 0.105, 0.265, 0.565 }, { 0.16, 0.36, 0.69 }, { 0.36, 0.58, 0.83 }
	return Paint.image(100, 100, function(px, py)
		local x, y = px - 50, py - 50
		local cx, cy = 50 - math.abs(x), 50 - math.abs(y)
		local corner = math.sqrt(cx * cx + cy * cy)
		local r = math.sqrt(x * x + y * y)
		local a = math.atan2(y, x)
		local function soft(d: number): number
			return math.clamp(0.5 - d, 0, 1)
		end
		local arc = math.max(soft(math.abs(corner - 30) - 2), soft(math.abs(corner - 22) - 0.8))
		local star = soft(r - (9 + 7 * math.abs(math.cos(a * 2)) ^ 3))
		local seam = soft(math.min(cx, cy) - 1.2)
		local n = 1 + Paint.fbm(px * 0.05, py * 0.05, 3, 3) * 0.12
		local out = { base[1], base[2], base[3] }
		for i = 1, 3 do
			out[i] += (line[i] - out[i]) * arc
			out[i] += (pale[i] - out[i]) * star * 0.55
			out[i] = out[i] * n * (1 - seam * 0.35)
		end
		return out[1], out[2], out[3], 1
	end)
end

local function lay(i: number)
	local l = letters[i]
	if not l or l.laid then
		return
	end
	l.laid = true
	l.tile.Visible = true
	l.scale.Scale = 1.7
	l.tile.Rotation = (math.random() - 0.5) * 30
	Motion.spring(l.scale, { Scale = 1 }, 5, 0.62)
	Motion.spring(l.tile, { Rotation = (math.random() - 0.5) * 3 }, 5, 0.6)
	Sfx.play("tile", { step = i - 1 })
end

function Title.show()
	gui = Screen.layer("Title", 90, true)
	wall = Instance.new("Frame")
	wall.Size = UDim2.fromScale(1, 1)
	wall.BackgroundColor3 = rgb(27, 68, 144)
	wall.BorderSizePixel = 0
	wall.Parent = gui
	Screen.hideCore()
	Screen.closeChat()
end

-- Needs Theme's tiles, so it runs once those are painted.
function Title.letters()
	local image = wallTile()
	for y = 0, ROWS - 1 do
		for x = 0, COLS - 1 do
			local c = Instance.new("ImageLabel")
			c.AnchorPoint = V2(0.5, 0.5)
			c.Position = UDim2.fromScale((x + 0.5) / COLS, (y + 0.5) / ROWS)
			c.Size = UDim2.new(1 / COLS, 1, 1 / ROWS, 1)
			c.BackgroundColor3 = rgb(27, 68, 144)
			c.BorderSizePixel = 0
			if image then
				c.ImageContent = image
			end
			c.Parent = wall
			cells[y * COLS + x + 1] = c
		end
	end
	wall.BackgroundTransparency = 1

	wordmark = Theme.frame(gui, UDim2.fromOffset(1040, 330), UDim2.fromScale(0.5, 0.42), V2(0.5, 0.5))
	Screen.autoScale(wordmark, 0.62)
	local function row(word: string, y: number, size: number, gap: number)
		local w = #word * (size + gap) - gap
		for i = 1, #word do
			local t = Theme.plate(
				wordmark,
				"card",
				UDim2.fromOffset(size, size),
				UDim2.new(0.5, -w / 2 + (i - 1) * (size + gap) + size / 2, 0, y),
				V2(0.5, 0.5)
			)
			t.Name = "Letter"
			t.Visible = false
			Theme.text(
				t,
				{
					text = string.sub(word, i, i),
					size = math.floor(size * 0.86),
					font = Theme.Display,
					color = Theme.Cobalt,
					box = UDim2.fromScale(1, 1),
					pos = UDim2.fromScale(0.5, 0.49),
					anchor = V2(0.5, 0.5),
					align = Enum.TextXAlignment.Center,
				} :: any
			)
			local s = Instance.new("UIScale")
			s.Parent = t
			table.insert(letters, { tile = t, laid = false, scale = s })
		end
	end
	row("CATALYST", 74, 118, 7)
	row("ISLES", 214, 118, 7)
	-- A gold repair runs through the finished name.
	local crack =
		Theme.image(wordmark, "cracks", UDim2.fromOffset(960, 34), UDim2.new(0.5, 0, 0, 144), nil, V2(0.5, 0.5))
	crack.Name = "Repair"
	crack.ImageTransparency = 1
	crack.ZIndex = 5
	-- Whatever the load is doing, a new letter lands every half second.
	task.spawn(function()
		while gui.Parent and laid < #letters - 1 do
			if Theme.has("card") then
				laid += 1
				lay(laid)
			end
			task.wait(0.45)
		end
	end)
end

function Title.progress(k: number)
	if not Theme.has("card") then
		return
	end
	local want = math.floor(k * #letters + 0.001)
	while laid < want do
		laid += 1
		lay(laid)
	end
end

local function behindPlayer(): CFrame?
	local char = LocalPlayer.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if root and root:IsA("BasePart") then
		local look = root.CFrame.LookVector
		look = Vector3.new(look.X, 0, look.Z)
		look = if look.Magnitude > 0.1 then look.Unit else Vector3.new(0.64, 0, 0.77)
		local head = root.Position + Vector3.new(0, 3.3, 0)
		return CFrame.lookAt(head - look * 11.6 + Vector3.new(0, 6, 0), head)
	end
	return nil
end

-- Flips the wall away in a diagonal wave, drifts past the orrery and settles behind the player. Yields.
-- A slow device may lift it before the orrery stands: then the camera comes down from above the player instead.
function Title.open(landmark: boolean)
	local cam = Workspace.CurrentCamera
	for i = 1, #letters do
		if not letters[i].laid then
			lay(i)
			task.wait(0.03)
		end
	end
	local crack = wordmark:FindFirstChild("Repair")
	if crack then
		Motion.tween(crack, 0.35, { ImageTransparency = 0 })
		Sfx.play("unlock")
	end
	local skip = false
	local conn = UserInputService.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if
			t == Enum.UserInputType.Keyboard
			or t == Enum.UserInputType.MouseButton1
			or t == Enum.UserInputType.Touch
			or t == Enum.UserInputType.Gamepad1
		then
			skip = true
		end
	end)
	ContextActionService:BindActionAtPriority("TitleHold", function()
		return Enum.ContextActionResult.Pass
	end, false, 3000, Enum.UserInputType.MouseButton1)

	-- The name slides aside as the wall lifts, so the orrery stands beside it instead of behind it.
	local small = wordmark:FindFirstChildOfClass("UIScale")
	local glide = TweenInfo.new(0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	TweenService:Create(wordmark, glide, { Position = UDim2.fromScale(0.315, 0.44) }):Play()
	if small then
		TweenService:Create(small, glide, { Scale = small.Scale * 0.86 }):Play()
	end

	cam.CameraType = Enum.CameraType.Scriptable
	local orrery = Scenery.OrreryAt
	local eye0 = orrery + Vector3.new(-86, -26, -74)
	local start = os.clock()
	local SPAN = 3.1
	local from = CFrame.lookAt(eye0, orrery + Vector3.new(0, -6, 0))
	-- Turn left until the orrery stands three quarters across the screen, whatever its shape.
	local view = cam.ViewportSize
	local wide = math.tan(math.rad(31)) * view.X / math.max(1, view.Y)
	from = CFrame.new(eye0) * CFrame.Angles(0, math.atan(0.54 * wide), 0) * from.Rotation
	local home = if landmark then nil else behindPlayer()
	if home then
		from = home * CFrame.new(0, 9, 30)
	end
	cam.CFrame = from
	cam.FieldOfView = 62
	local step = RunService.RenderStepped:Connect(function()
		local k = math.clamp((os.clock() - start) / SPAN, 0, 1)
		local goal = behindPlayer()
		if goal then
			-- Hang on the landmark first, then swoop home along a rising arc.
			local s = math.clamp((k - 0.42) / 0.58, 0, 1)
			s = s * s * s * (s * (s * 6 - 15) + 10)
			local drift = from * CFrame.new(k * 9, k * 2, -k * 8)
			local p = drift.Position:Lerp(goal.Position, s) + Vector3.new(0, math.sin(s * math.pi) * 12, 0)
			cam.CFrame = CFrame.new(p) * drift.Rotation:Lerp(goal.Rotation, s)
			cam.FieldOfView = 62 + 8 * s
		end
	end)
	task.wait(0.25)
	for i, c in cells do
		local x, y = (i - 1) % COLS, math.floor((i - 1) / COLS)
		task.delay((x + y) * 0.018, function()
			Motion.tween(
				c,
				0.3,
				{ Size = UDim2.new(0, 0, 1 / ROWS, 1), ImageTransparency = 0.2 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			task.wait(0.31)
			c:Destroy()
		end)
	end
	Sfx.play("page")
	while os.clock() - start < SPAN and not (skip and os.clock() - start > 0.8) do
		if os.clock() - start > SPAN * 0.62 then
			break
		end
		RunService.RenderStepped:Wait()
	end
	if skip then
		start = math.min(start, os.clock() - SPAN * 0.66)
	end
	-- The letters lift off in turn as the camera comes home.
	for i, l in letters do
		task.delay(i * 0.018, function()
			Motion.tween(
				l.tile,
				0.26,
				{ Position = l.tile.Position - UDim2.fromOffset(0, 1300), Rotation = (math.random() - 0.5) * 50 },
				Enum.EasingStyle.Cubic,
				Enum.EasingDirection.In
			)
		end)
	end
	if crack then
		Motion.tween(crack, 0.12, { ImageTransparency = 1 })
	end
	while os.clock() - start < SPAN do
		RunService.RenderStepped:Wait()
	end
	step:Disconnect()
	conn:Disconnect()
	ContextActionService:UnbindAction("TitleHold")
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = 70
	Title.playing = false
	task.delay(0.6, function()
		gui:Destroy()
	end)
end

return Title
