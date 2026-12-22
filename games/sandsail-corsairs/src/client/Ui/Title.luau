--!strict
-- Title: a comic cover with the walker striding along the ridge and one plate to press. The plate wakes up as
-- soon as the world is built; pressing it tears the cover off onto your own deck, already under sail.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Paint = require(Client.Kit.Paint)
local Screen = require(Client.Kit.Screen)
local Sfx = require(Client.Kit.Sfx)
local Theme = require(Client.Theme)
local Inkship = require(script.Parent.Inkship)

local Title = {}
Title.active = true

local C = Theme.C

local function logo(parent: Frame): Frame
	local holder = Theme.frame(parent, {
		Name = "Logo",
		Size = UDim2.fromOffset(980, 330),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 556, 0.3, 0),
	})
	local word = "SANDSAIL"
	local widths = { 104, 112, 116, 112, 104, 112, 62, 92 }
	local total = 0
	for _, w in widths do
		total += w
	end
	local x = (980 - total) / 2
	for i = 1, #word do
		local u = (i - 0.5) / #word * 2 - 1
		local size = 158 + 30 * math.abs(u) ^ 1.6
		local l = Theme.letter(holder, string.sub(word, i, i), size, if i > 4 then C.sun else C.cream, {
			Size = UDim2.fromOffset(widths[i], 200),
			Position = UDim2.fromOffset(x, 6 + 26 * (1 - u * u)),
			TextXAlignment = Enum.TextXAlignment.Center,
			Rotation = u * 6,
			ZIndex = 3,
		}, 11, 11)
		x += widths[i]
		local s = Motion.scaleOf(l)
		s.Scale = 0
		task.delay(0.08 + i * 0.045, function()
			Motion.spring(s, { Scale = 1 }, 4.5, 0.5)
		end)
	end
	local ribbon = Theme.panel(holder, "btn", C.coral, {
		Name = "Ribbon",
		Size = UDim2.fromOffset(560, 92),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(490, 262),
		Rotation = -2,
		ZIndex = 4,
	})
	Theme.letter(ribbon, "C O R S A I R S", 56, C.cream, {
		Size = UDim2.new(1, -8, 1, -8),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 5,
	}, 5, 5)
	local s = Motion.scaleOf(ribbon)
	s.Scale = 0
	task.delay(0.62, function()
		Motion.spring(s, { Scale = 1 }, 4, 0.5)
		Sfx.play("ui_stamp")
	end)
	return holder
end

-- The painted cover: a halftone sun and three rows of dunes in flat inked colour.
local function cover(parent: ScreenGui): Frame
	local page = Theme.frame(parent, {
		Name = "Cover",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(96, 208, 200),
		ClipsDescendants = true,
	})
	local art = Instance.new("ImageLabel")
	art.BackgroundTransparency = 1
	art.Size = UDim2.fromScale(1.04, 1.04)
	art.Position = UDim2.fromScale(-0.02, -0.02)
	art.ScaleType = Enum.ScaleType.Crop
	art.ImageTransparency = 1
	art.Parent = page
	do
		local W, H = 960, 540
		local K = 800 / W
		local rows = {
			{ y = 318, a = 14, f = 0.0092, p = 0.4, lit = C.sun, dark = C.dune },
			{ y = 362, a = 22, f = 0.0085, p = 2.6, lit = C.dune, dark = C.coral },
			{ y = 408, a = 20, f = 0.0068, p = 4.7, lit = C.coral, dark = C.plum },
		}
		-- every crest and shadow line is worked out once per column, then blended by how far a pixel is from it
		local crest: { { number } }, shade: { { number } } = {}, {}
		for i, w in rows do
			crest[i], shade[i] = {}, {}
			for x = 0, W do
				local k = x * K * w.f + w.p
				local top = w.y - w.a * (math.sin(k) + 0.35 * math.sin(k * 2 + 0.8))
				local slope = math.cos(k) + 0.7 * math.cos(k * 2 + 0.8)
				local s = math.clamp(-slope, 0, 1)
				crest[i][x] = top
				shade[i][x] = top + 120 * s * s * (3 - 2 * s) + 5 * math.sin(x * K * 0.05)
			end
		end
		local top: Color3 = Color3.fromRGB(96, 208, 200)
		local content = Paint.image(W, H, function(px, py)
			local x, y = px * K, py * K
			local col = top:Lerp(C.cream, math.clamp((y - 60) / 250, 0, 1) ^ 1.4)
			local r, g, b = col.R, col.G, col.B
			local function lay(c: Color3, a: number)
				r, g, b = r + (c.R - r) * a, g + (c.G - g) * a, b + (c.B - b) * a
			end
			local dx, dy = x - 604, y - 214
			local d = math.sqrt(dx * dx + dy * dy)
			if d < 136 then
				lay(Color3.new(1, 0.95, 0.78), math.clamp(136 - d, 0, 1))
			elseif d < 168 then
				local hx, hy = x % 8 - 4, y % 8 - 4
				lay(Color3.new(1, 0.95, 0.78), math.clamp((168 - d) / 9 - math.sqrt(hx * hx + hy * hy) + 0.5, 0, 1))
			end
			local cx = math.floor(px)
			for i, w in rows do
				local crown = crest[i][cx]
				if y > crown - 1 then
					lay(w.lit, math.clamp(y - crown + 0.5, 0, 1))
					lay(w.dark, math.clamp(shade[i][cx] - y, 0, 1) * math.clamp(y - crown, 0, 1))
					lay(C.ink, math.clamp(2.2 - math.abs(y - crown - 1.2), 0, 1))
				end
			end
			return r, g, b, 1
		end)
		if content and art.Parent then
			art.ImageContent = content
			art.ImageTransparency = 0
		end
	end
	return page
end

local gui: ScreenGui, page: Frame, canvas: Frame, front: Frame
local plate: ImageButton, plateText: TextLabel, sub: TextLabel, ashore: ImageButton
local live = true
local ready = false
local choice: string? = nil

local function press(what: string)
	if not ready then
		Sfx.play("ui_no")
		return
	end
	if not choice then
		choice = what
	end
end

function Title.raise()
	gui = Screen.layer("Title", 60, true)
	page = cover(gui)
	canvas = Theme.canvas("TitleLogo", 61, true)
	front = Theme.frame(canvas, { Name = "Front", Size = UDim2.fromScale(1, 1) })
	-- the walker, striding along the ridge in front of the sun
	local ship = Inkship.new(front, 1.45, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.755, 0.865),
	})
	local mark = logo(front)
	plate = Theme.button(front, {
		plate = "card2",
		color = C.paper,
		size = UDim2.fromOffset(520, 150),
		props = {
			Name = "TitleSail",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0, 556, 1, -70),
		},
	}, function()
		press("sail")
	end)
	plateText = Theme.letter(plate, "RIGGING...", 66, C.cream, {
		Size = UDim2.new(1, 0, 0, 84),
		Position = UDim2.fromOffset(0, 10),
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 6, 5)
	sub = Theme.text(plate, "Six legs. One sail. No mercy.", 24, C.ink, {
		Size = UDim2.new(1, -20, 0, 30),
		Position = UDim2.fromOffset(8, 98),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	ashore = Theme.button(front, {
		plate = "card1",
		color = C.cream,
		size = UDim2.fromOffset(200, 74),
		text = "Go ashore",
		textColor = C.ink,
		textSize = 25,
		props = {
			Name = "TitleAshore",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 812, 1, -84),
			Visible = false,
		},
	}, function()
		press("ashore")
	end)
	-- on a phone the wordmark shrinks and drops clear of the ship and of Roblox's own buttons
	Screen.onLayout(function()
		local small = Screen.compact()
		local x = if small then 480 else 556
		Motion.scaleOf(mark).Scale = if small then 1 else 1.3
		mark.Position = UDim2.new(0, x, if small then 0.37 else 0.3, 0)
		plate.Position = UDim2.new(0, x, 1, -70)
		ashore.Position = UDim2.new(0, x + 256, 1, -84)
		ship.frame.Position = UDim2.fromScale(if small then 0.79 else 0.755, 0.865)
	end)
	task.spawn(function()
		local t0 = os.clock()
		while live do
			ship.step(os.clock() - t0)
			task.wait()
		end
	end)
end

-- `ready` is polled until the world is built; `info` says what the plate promises; `path` is the camera ashore.
function Title.run(
	isReady: () -> boolean,
	info: () -> (string, boolean),
	path: (t: number) -> CFrame,
	go: (string) -> (),
	done: () -> ()
)
	local t0 = os.clock()
	while not isReady() and os.clock() - t0 < 25 do
		task.wait()
	end
	while os.clock() - t0 < 1.2 do
		task.wait()
	end
	local line, known = info()
	ready = true
	plateText.Text = "SET SAIL"
	sub.Text = line
	Theme.tint(plate, C.coral)
	Motion.pop(plate, 2)
	Sfx.play("ui_stamp")
	if known then
		ashore.Visible = true
		Motion.enter(ashore, 0.4, 4, 0.5)
	end
	local c = UserInputService.InputBegan:Connect(function(io)
		local k = io.KeyCode
		if
			k == Enum.KeyCode.F
			or k == Enum.KeyCode.Return
			or k == Enum.KeyCode.Space
			or k == Enum.KeyCode.ButtonA
			or k == Enum.KeyCode.ButtonStart
		then
			press("sail")
		elseif k == Enum.KeyCode.Escape or k == Enum.KeyCode.ButtonB then
			press("ashore")
		end
	end)
	local beat = os.clock()
	while not choice do
		if os.clock() - beat > 1.5 then
			beat = os.clock()
			Motion.impulse(Motion.scaleOf(plate), "Scale", 0.9, 3, 0.35)
		end
		task.wait()
	end
	c:Disconnect()
	local what = choice or "sail"
	go(what)
	local cam = workspace.CurrentCamera
	local began = os.clock()
	local step: RBXScriptConnection? = nil
	if what == "ashore" then
		cam.CameraType = Enum.CameraType.Scriptable
		step = RunService.RenderStepped:Connect(function()
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = path(os.clock() - began)
		end)
	end
	task.wait(0.12)
	Sfx.play("ui_page")
	for _, o in { page, front } :: { Frame } do
		Motion.tween(
			o,
			0.55,
			{ Position = UDim2.fromScale(-1.05, 0.08), Rotation = -5 },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
	end
	if step then
		task.wait(1.7)
		step:Disconnect()
	else
		task.wait(0.5)
	end
	Title.active = false
	live = false
	done()
	task.delay(0.3, function()
		gui:Destroy()
		local g = canvas.Parent
		if g then
			g:Destroy()
		end
	end)
end

return Title
