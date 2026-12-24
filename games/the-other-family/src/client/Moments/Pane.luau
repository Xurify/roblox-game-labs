--!strict
--[[ Loading: you look through a window, and the glass is all fogged up. When everything is there, a hand nobody sees is laid
on the pane and wipes it, and behind it stands the house. Then you lean in and the sash goes past you.

  Pane.start()   Pane.wipe(done)   done is called as soon as the title may start to move ]]
local AssetService = game:GetService("AssetService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Sound = require(script.Parent.Parent.Sound)
local Ui = require(script.Parent.Parent.Ui)
local Watch = require(script.Parent.Parent.Watch)

local Pane = {}
local W, H = 256, 144
local gui = Ui.screen("Window", 40)
gui.ScreenInsets = Enum.ScreenInsets.None
local fogs: { ImageLabel } = {}
local wings: { Frame } = {}
local picture: EditableImage? = nil
local buf = buffer.create(W * H * 4)
local blur = Instance.new("BlurEffect")
blur.Size = 18
blur.Name = "Glass"
blur.Parent = Lighting
local sash: Frame
local fitting: RBXScriptConnection

local function flush()
	local p = picture
	if p then
		p:WritePixelsBuffer(Vector2.zero, Vector2.new(W, H), buf)
	end
end

function Pane.start()
	-- two wings, each with its half of the glass
	for i, x in { 0, 1 } do
		local wing = Ui.make("Frame", {
			Name = "Wing",
			Size = UDim2.fromScale(0.5, 1),
			AnchorPoint = Vector2.new(x, 0.5),
			Position = UDim2.fromScale(x, 0.5),
			ZIndex = 1,
		}, gui)
		wings[i] = wing
		fogs[i] = Ui.make("ImageLabel", {
			Name = "Fog",
			Size = UDim2.fromScale(1, 1),
			ImageRectOffset = Vector2.new(x * W / 2, 0),
			ImageRectSize = Vector2.new(W / 2, H),
		}, wing)
	end
	local ok, img = pcall(function()
		return AssetService:CreateEditableImage({ Size = Vector2.new(W, H) })
	end)
	if ok and img then
		picture = img
		for y = 0, H - 1 do
			for x = 0, W - 1 do
				local n = math.noise(x * 0.03, y * 0.03, 1) * 0.5 + math.noise(x * 0.09, y * 0.07, 2) * 0.25
				local d = math.noise(x * 0.9, y * 0.9, 3) * 0.05 -- fine drops
				local v = 0.7 + n * 0.16 + d
				local i = (y * W + x) * 4
				buffer.writeu8(buf, i, v * 206)
				buffer.writeu8(buf, i + 1, v * 214)
				buffer.writeu8(buf, i + 2, v * 226)
				buffer.writeu8(buf, i + 3, math.clamp(0.95 + n * 0.1, 0, 1) * 255)
			end
		end
		flush()
		for _, f in fogs do
			f.ImageContent = Content.fromObject(img)
		end
	else
		for _, f in fogs do
			f.BackgroundColor3 = Color3.fromRGB(150, 156, 166)
			f.BackgroundTransparency = 0.1
		end
	end
	-- the window: a frame of four beams, and two wings that meet in the middle
	sash = Ui.make("Frame", {
		Name = "Sash",
		Size = UDim2.fromScale(1, 1),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 2,
	}, gui)
	local upright: { any } = {}
	local function beam(on: Instance, size: UDim2, at: UDim2, turn: number, z: number)
		local shade = Ui.make("Frame", { -- its shadow on the glass
			Size = size + UDim2.fromOffset(0, 16),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = at + UDim2.fromOffset(if turn == 0 then 0 else 9, if turn == 0 then 9 else 0),
			Rotation = turn,
			BackgroundColor3 = Color3.fromRGB(20, 14, 22),
			BackgroundTransparency = 0.72,
			ZIndex = z,
		}, on)
		local wood = Ui.picture(on, "beam", {
			Size = size,
			Position = at,
			Rotation = turn,
			ZIndex = z,
			BackgroundTransparency = 0,
			BackgroundColor3 = Color3.fromRGB(132, 116, 100),
		})
		if turn ~= 0 then
			table.insert(upright, shade)
			table.insert(upright, wood)
		end
	end
	for i, wing in wings do
		beam(wing, UDim2.new(1, 0, 0, 40), UDim2.fromScale(0.5, 0.36), 0, 2)
		beam(
			wing,
			UDim2.fromOffset(0, 36),
			UDim2.new(if i == 1 then 1 else 0, if i == 1 then -17 else 17, 0.5, 0),
			90,
			3
		)
	end
	beam(sash, UDim2.fromOffset(0, 104), UDim2.new(0, 26, 0.5, 0), 90, 4)
	beam(sash, UDim2.fromOffset(0, 104), UDim2.new(1, -26, 0.5, 0), 90, 4)
	beam(sash, UDim2.new(1.1, 0, 0, 104), UDim2.new(0.5, 0, 0, 22), 0, 5)
	beam(sash, UDim2.new(1.1, 0, 0, 120), UDim2.new(0.5, 0, 1, -24), 0, 5)
	-- a beam that stands is as long as the screen is high, also when the window changes its size
	local cam = workspace.CurrentCamera
	local function fit()
		for _, b in upright do
			b.Size = UDim2.fromOffset(cam.ViewportSize.Y / Ui.scale(gui) * 1.5, b.Size.Y.Offset)
		end
	end
	fitting = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		task.defer(fit)
	end)
	fit()
end

-- takes the fog away round a point; soft at the edge, the drops run together there
local function rub(cx: number, cy: number, r: number, most: number)
	local x0, x1 = math.max(0, math.floor(cx - r - 2)), math.min(W - 1, math.ceil(cx + r + 2))
	local y0, y1 = math.max(0, math.floor(cy - r - 2)), math.min(H - 1, math.ceil(cy + r + 2))
	for y = y0, y1 do
		for x = x0, x1 do
			local d = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2) + math.noise(x * 0.35, y * 0.35) * 2.2
			if d < r then
				local i = (y * W + x) * 4 + 3
				local k = 1 - most * math.clamp((r - d) / 3.5, 0, 1)
				buffer.writeu8(buf, i, buffer.readu8(buf, i) * k)
			end
		end
	end
end

-- palm, four fingers and a thumb
local HAND = {
	{ 0, 0, 13 },
	{ -5, -5, 9 },
	{ 6, -4, 9 },
	{ -12, -19, 4 },
	{ -14, -27, 3.7 },
	{ -5, -24, 4.2 },
	{ -6, -34, 3.9 },
	{ 3, -24, 4.2 },
	{ 4, -33, 3.8 },
	{ 11, -19, 3.8 },
	{ 14, -26, 3.4 },
	{ 17, 0, 4.4 },
	{ 23, -7, 3.8 },
}

function Pane.wipe(done: () -> ())
	task.spawn(function()
		local function track(f: (number) -> (), time: number)
			local t = 0
			while t < time do
				t = math.min(time, t + math.min(RunService.PreRender:Wait() * Watch.slow, 0.1))
				f(t / time)
				flush()
			end
		end
		local hx, hy = W * 0.63, H * 0.6
		Sound.play("palm")
		track(function(u)
			for _, p in HAND do
				rub(hx + p[1], hy + p[2], p[3] * (0.8 + 0.35 * u), 0.5)
			end
		end, 0.28)
		task.wait(0.35 / Watch.slow)
		Sound.play("wipe")
		-- one long movement: over to the left, back, and down again
		local before: { number }? = nil
		track(function(u)
			local e = u * u * (3 - 2 * u)
			local a = e * math.pi * 3.1
			local x = W * 0.5 + math.cos(a) * W * 0.4 * (0.35 + 0.65 * math.min(1, e * 4)) + (hx - W * 0.64) * (1 - e)
			local y = hy + (e - 0.05) * -H * 0.16 + math.sin(a * 2) * H * 0.2 - math.sin(e * math.pi) * H * 0.14
			local from = before or { x, y }
			local n = math.max(1, math.ceil(math.max(math.abs(x - from[1]), math.abs(y - from[2])) / 6))
			for i = 1, n do
				local k = i / n
				rub(from[1] + (x - from[1]) * k, from[2] + (y - from[2]) * k, 27, 0.75)
			end
			before = { x, y }
			blur.Size = 18 * (1 - e)
		end, 1.15)
		done()
		-- the wings swing open towards you, then you lean in and the frame goes past
		Sound.play("swing", 0.6)
		local t = 0
		while t < 1.5 do
			t += RunService.PreRender:Wait() * Watch.slow
			local u = math.clamp(t / 1.0, 0, 1)
			local e = u * u * (3 - 2 * u)
			local a = e * math.rad(96)
			for i, wing in wings do
				wing.Size = UDim2.fromScale(0.5 * math.max(0.0, math.cos(a)), 1 + 0.35 * math.sin(a))
				wing.Visible = a < math.rad(88)
				fogs[i].ImageTransparency = e
			end
			local v = math.clamp((t - 0.35) / 1.1, 0, 1)
			local past = v * v * (3 - 2 * v)
			sash.Size = UDim2.fromScale(1 + past * 0.3, 1 + past * 0.34)
		end
		fitting:Disconnect()
		blur:Destroy()
		gui:Destroy()
		if picture then
			picture:Destroy()
			picture = nil
		end
	end)
end

return Pane
