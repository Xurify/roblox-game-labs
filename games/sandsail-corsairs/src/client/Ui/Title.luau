--!strict
-- Title: a comic cover hides the mesh build, then the cover tears off onto the real view of the colossus
-- while the camera drifts in. Any input skips it once the world is ready.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Paint = require(Client.Kit.Paint)
local Screen = require(Client.Kit.Screen)
local Sfx = require(Client.Kit.Sfx)
local Theme = require(Client.Theme)

local Title = {}
Title.active = true

local C = Theme.C

local function logo(parent: Frame): Frame
	local holder = Theme.frame(parent, {
		Name = "Logo",
		Size = UDim2.fromOffset(980, 330),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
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

-- The painted cover: sun, planet, three rows of dunes and a walker, all in flat inked colour.
local function cover(parent: ScreenGui): (Frame, () -> ())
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
		local W, H = 640, 360
		local rows = {
			{ y = 300, a = 26, f = 0.011, p = 0.4, lit = C.sun, dark = C.dune },
			{ y = 338, a = 34, f = 0.0085, p = 2.2, lit = C.dune, dark = C.coral },
			{ y = 390, a = 30, f = 0.0068, p = 4.4, lit = C.coral, dark = C.plum },
		}
		local content = Paint.image(W, H, function(x, y)
			x, y = x * 1.25, y * 1.25
			local col = Color3.fromRGB(96, 208, 200):Lerp(C.cream, math.clamp((y - 60) / 250, 0, 1) ^ 1.4)
			local r, g, b = col.R, col.G, col.B
			local dx, dy = x - 560, y - 220
			local d = math.sqrt(dx * dx + dy * dy)
			if d < 118 then
				local rim = math.clamp(118 - d, 0, 1)
				r, g, b = r + (1 - r) * rim, g + (0.95 - g) * rim, b + (0.78 - b) * rim
			elseif d < 150 then
				-- halftone glow
				local hx, hy = x % 8 - 4, y % 8 - 4
				if math.sqrt(hx * hx + hy * hy) < (150 - d) / 9 then
					r, g, b = 1, 0.95, 0.78
				end
			end
			for _, w in rows do
				local s = x * w.f + w.p
				local k = s - math.floor(s / 6.283) * 6.283
				local top = w.y - w.a * (math.sin(k) + 0.35 * math.sin(k * 2 + 0.8)) + math.noise(x * 0.02, w.p) * 6
				if y > top then
					-- the shadow leans away from the sun as it falls down the face
					local lean = k + (y - top) * 0.016
					local slope = math.cos(lean) + 0.7 * math.cos(lean * 2 + 0.8)
					local edge = top + 18 + 60 * math.clamp(-slope, 0, 1)
					local c = if slope < 0 and y < edge + 40 then w.dark else w.lit
					r, g, b = c.R, c.G, c.B
					if y < top + 2.4 then
						r, g, b = C.ink.R, C.ink.G, C.ink.B
					end
				end
			end
			return r, g, b, 1
		end)
		if content and art.Parent then
			art.ImageContent = content
			art.ImageTransparency = 0
		end
	end
	local note = Theme.panel(page, "box2", C.cream, {
		Size = UDim2.fromOffset(380, 58),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -34, 1, -34),
	})
	Screen.autoScale(note, 0.7)
	local tip = Theme.text(note, "Six legs. One sail. No mercy.", 24, C.ink, {
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local live = true
	task.spawn(function()
		local lines =
			{ "Six legs. One sail. No mercy.", "Filling the sails...", "Waking the legs...", "Raking the dunes..." }
		local i = 1
		while live do
			task.wait(1.3)
			i = i % #lines + 1
			tip.Text = lines[i]
		end
	end)
	return page, function()
		live = false
	end
end

-- Runs the whole title. `ready` is polled until the world is built, `path` gives the camera at t seconds.
local gui: ScreenGui, page: Frame, quiet: () -> (), canvas: Frame, mark: Frame
function Title.raise()
	gui = Screen.layer("Title", 60, true)
	page, quiet = cover(gui)
	canvas = Theme.canvas("TitleLogo", 61, true)
	mark = logo(canvas)
end

function Title.run(ready: () -> boolean, path: (t: number) -> CFrame, done: () -> ())
	local skip = false
	local c = UserInputService.InputBegan:Connect(function(io)
		if
			io.UserInputType == Enum.UserInputType.Keyboard
			or io.UserInputType == Enum.UserInputType.MouseButton1
			or io.UserInputType == Enum.UserInputType.Touch
			or io.UserInputType == Enum.UserInputType.Gamepad1
		then
			skip = true
		end
	end)
	local t0 = os.clock()
	while not ready() and os.clock() - t0 < 25 do
		task.wait()
	end
	while os.clock() - t0 < 1.3 do
		task.wait()
	end
	skip = false
	quiet()
	local cam = workspace.CurrentCamera
	local live = os.clock()
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = path(0)
	local step = RunService.RenderStepped:Connect(function()
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = path(os.clock() - live)
	end)
	task.wait(0.12)
	Sfx.play("ui_page")
	Motion.tween(
		page,
		0.55,
		{ Position = UDim2.fromScale(-1.05, 0.08), Rotation = -5 },
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In
	)
	Motion.spring(mark, { Position = UDim2.fromScale(0.5, 0.235) }, 2.2, 0.8)
	while os.clock() - live < 2.7 and not (skip and os.clock() - live > 0.5) do
		task.wait()
	end
	c:Disconnect()
	step:Disconnect()
	Title.active = false
	Sfx.play("ui_close")
	Motion.tween(mark, 0.28, { Position = UDim2.fromScale(0.5, -0.5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	done()
	task.delay(0.6, function()
		gui:Destroy()
		local g = canvas.Parent
		if g then
			g:Destroy()
		end
	end)
end

return Title
