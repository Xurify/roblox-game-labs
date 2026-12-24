--!strict
--!native
--[[ Glass: what you see while everything is being built. A windscreen at night, full of rain, with the lights of the town
blurred behind it. One stroke of a wiper takes it all away and there is the depot.
  Glass.show()                         at once, before anything else is loaded
  Glass.lamps({ {x, y, size} ... })    two warm lights grow behind the glass, places from 0 to 1 on the screen
  Glass.reach(k)                       how much is built, 0 to 1: the lit line at the bottom grows to there
  Glass.wipe(started?, done?)          the stroke, about 0.8 s
  Glass.on()                           true while it covers the picture ]]
local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Glass = {}
Glass.speed = 1 -- the stroke; tests slow it down to film it

local W, H = 640, 360
local BINS = 360 -- steps of the stroke
local exp, sqrt, floor, clamp, noise, sin, pi =
	math.exp, math.sqrt, math.floor, math.clamp, math.noise, math.sin, math.pi

type Runner = { label: ImageLabel, x: number, y: number, v: number, size: number, stop: number, wob: number }
local gui: ScreenGui? = nil
local sheet: ImageLabel? = nil
local rest: ImageLabel? = nil
local image: any = nil
local pixels: buffer? = nil
local order: buffer? = nil -- the pixels, sorted by the angle at which the wiper reaches them
local first: { number } = {}
local runners: { Runner } = {}
local glows: { { label: ImageLabel, at: number, k: number, size: number } } = {}
local arm: { Frame } = {}
local spin = -1 -- how far the stroke is, 0 to 1; below 0 it has not begun
local clock = 0
local onDone: (() -> ())? = nil
local step: RBXScriptConnection? = nil
local wet = false
local line: Frame? = nil -- how much is built already
local goal, shown = 0.04, 0

-- the wiper turns around a point below the screen. In heights of the screen, x from the middle
local PIVOT_Y = 1.16
local A0, A1 = -pi * 0.5, pi * 0.5 -- from lying on the left to lying on the right

-- out-of-focus lights: x, y in heights, radius, colour
local LIGHTS = {
	{ 0.2, 0.42, 0.075, 1, 0.66, 0.28, 0.5 },
	{ 0.36, 0.5, 0.05, 1, 0.72, 0.36, 0.4 },
	{ 0.47, 0.47, 0.034, 0.95, 0.42, 0.25, 0.34 },
	{ 1.5, 0.4, 0.085, 1, 0.68, 0.3, 0.46 },
	{ 1.33, 0.49, 0.052, 1, 0.74, 0.4, 0.38 },
	{ 1.22, 0.45, 0.03, 0.35, 0.8, 0.78, 0.34 },
	{ 1.68, 0.56, 0.05, 0.35, 0.72, 0.8, 0.3 },
	{ 0.05, 0.58, 0.06, 0.4, 0.62, 0.95, 0.28 },
	{ 0.62, 0.53, 0.022, 1, 0.76, 0.42, 0.36 },
	{ 1.08, 0.53, 0.02, 1, 0.7, 0.36, 0.34 },
	{ 0.85, 0.16, 0.1, 0.62, 0.74, 1, 0.13 },
}

local function disc(size: number, soft: number, r: number, g: number, b: number): any
	local ok, img = pcall(function()
		return AssetService:CreateEditableImage({ Size = Vector2.new(size, size) })
	end)
	if not ok or not img then
		return nil
	end
	local buf = buffer.create(size * size * 4)
	for y = 0, size - 1 do
		for x = 0, size - 1 do
			local d = sqrt((x + 0.5 - size / 2) ^ 2 + (y + 0.5 - size / 2) ^ 2) / (size / 2)
			local a = clamp(1 - d, 0, 1) ^ soft
			local i = (y * size + x) * 4
			buffer.writeu8(buf, i, r)
			buffer.writeu8(buf, i + 1, g)
			buffer.writeu8(buf, i + 2, b)
			buffer.writeu8(buf, i + 3, a * 255)
		end
	end
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(size, size), buf)
	return img
end

-- one drop of water: dark at the top, bright at the bottom (it turns the picture upside down), a spark on its shoulder
local function drop(buf: buffer, cx: number, cy: number, r: number, tall: number, alpha: boolean, by: number)
	for y = floor(cy - r * tall - 1), floor(cy + r * tall + 1) do
		if y >= 0 and y < H then
			for x = floor(cx - r - 1), floor(cx + r + 1) do
				if x >= 0 and x < W then
					local dx, dy = (x + 0.5 - cx) / r, (y + 0.5 - cy) / (r * tall)
					local d = sqrt(dx * dx + dy * dy)
					local k = clamp((1 - d) * r * 0.9, 0, 1)
					if k > 0 then
						local i = (y * W + x) * 4
						local up = (dy + 1) / 2
						local lit = 0.12 + up * up * 0.62
						local edge = clamp((d - 0.72) / 0.28, 0, 1)
						lit *= 1 - edge * 0.55
						local sx, sy = dx + 0.35, dy + 0.45
						local spark = clamp(1 - (sx * sx + sy * sy) * 11, 0, 1) * 0.9
						local pr, pg, pb = lit * 0.74 + spark, lit * 0.84 + spark, lit * 1.12 + spark
						if alpha then
							local a = k * (0.25 + lit * 0.4 + spark) * by
							buffer.writeu8(buf, i, clamp(pr, 0, 1) * 255)
							buffer.writeu8(buf, i + 1, clamp(pg, 0, 1) * 255)
							buffer.writeu8(buf, i + 2, clamp(pb, 0, 1) * 255)
							buffer.writeu8(buf, i + 3, clamp(a, 0, 1) * 255)
						else
							local q = k * by
							for c, v in { pr, pg, pb } do
								local was = buffer.readu8(buf, i + c - 1) / 255
								buffer.writeu8(
									buf,
									i + c - 1,
									clamp(was + (was * 0.7 + v * 0.62 - was) * q, 0, 1) * 255
								)
							end
						end
					end
				end
			end
		end
	end
end

local function breathe(from: number): number
	if os.clock() - from > 0.012 then
		task.wait()
		return os.clock()
	end
	return from
end

local function paint()
	local ok, img = pcall(function()
		return AssetService:CreateEditableImage({ Size = Vector2.new(W, H) })
	end)
	if not ok or not img then
		return
	end
	local buf = buffer.create(W * H * 4)
	local t = os.clock()
	for y = 0, H - 1 do
		local v = (y + 0.5) / H
		for x = 0, W - 1 do
			local u = (x + 0.5) / H
			local n = noise(u * 3.1, v * 3.4, 1.7)
			-- night, a little lighter where the road would be, dark at the corners
			local mid = exp(-((v - 0.56) ^ 2) * 14)
			local r, g, b = 0.028 + mid * 0.05, 0.045 + mid * 0.075, 0.11 + mid * 0.13
			for _, l in LIGHTS do
				local dx, dy = u - l[1], v - l[2]
				local d = sqrt(dx * dx + dy * dy)
				if d < l[3] * 3.2 then
					local k = (
						clamp((l[3] - d) * 60, 0, 1) * (0.55 + 0.45 * d / l[3]) + exp(-(d / l[3]) ^ 2 * 0.7) * 0.4
					) * l[7]
					r, g, b = r + l[4] * k, g + l[5] * k, b + l[6] * k
				end
			end
			-- breath on the glass, and tracks where water ran
			local mist = clamp(0.06 + n * 0.09 + (1 - v) * 0.03, 0, 1)
			local run = noise(u * 26, v * 0.7, 9.2)
			if run > 0.3 then
				mist *= 1 - clamp((run - 0.3) * 6, 0, 1) * 0.85
			end
			r, g, b = r + (0.3 - r) * mist, g + (0.38 - g) * mist, b + (0.56 - b) * mist
			local cx, cy = (x / W - 0.5) * 2, (y / H - 0.5) * 2
			local corner = 1 - clamp((cx * cx + cy * cy - 0.7) * 0.42, 0, 0.6)
			local i = (y * W + x) * 4
			buffer.writeu8(buf, i, clamp(r * corner, 0, 1) * 255)
			buffer.writeu8(buf, i + 1, clamp(g * corner, 0, 1) * 255)
			buffer.writeu8(buf, i + 2, clamp(b * corner, 0, 1) * 255)
			buffer.writeu8(buf, i + 3, 255)
		end
		t = breathe(t)
	end
	local rng = Random.new(5)
	for i = 1, 620 do
		local r = 0.9 + rng:NextNumber() ^ 5 * 8.5
		drop(
			buf,
			rng:NextNumber() * W,
			rng:NextNumber() * H,
			r,
			1 + rng:NextNumber() * 0.25 * math.min(r / 3, 1),
			false,
			1
		)
		if i % 20 == 0 then
			t = breathe(t)
		end
	end
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(W, H), buf)
	image, pixels = img, buf
	local s = sheet
	if s then
		(s :: any).ImageContent = Content.fromObject(img)
		s.ImageTransparency = 0
	end

	-- which pixel falls when
	local count = table.create(BINS + 1, 0)
	local bin = buffer.create(W * H * 2)
	for y = 0, H - 1 do
		for x = 0, W - 1 do
			local dx, dy = (x + 0.5 - W / 2) / H, PIVOT_Y - (y + 0.5) / H
			local a = math.atan2(dx, dy)
			local k = clamp(floor((a - A0) / (A1 - A0) * BINS), 0, BINS - 1)
			buffer.writeu16(bin, (y * W + x) * 2, k)
			count[k + 1] += 1
		end
		t = breathe(t)
	end
	local sum = 0
	local at = table.create(BINS + 1, 0)
	for k = 1, BINS do
		first[k] = sum
		at[k] = sum
		sum += count[k]
	end
	first[BINS + 1] = sum
	local list = buffer.create(W * H * 4)
	for i = 0, W * H - 1 do
		local k = buffer.readu16(bin, i * 2) + 1
		buffer.writeu32(list, at[k] * 4, i)
		at[k] += 1
		if i % 20000 == 0 then
			t = breathe(t)
		end
	end
	order = list

	-- what the rubber leaves behind: a few small drops on thin arcs
	local ok2, img2 = pcall(function()
		return AssetService:CreateEditableImage({ Size = Vector2.new(W, H) })
	end)
	local under = rest
	if ok2 and img2 and under then
		local b2 = buffer.create(W * H * 4)
		for i = 1, 150 do
			local a = A0 + (0.16 + rng:NextNumber() * 0.68) * (A1 - A0)
			local far = (0.35 + floor(rng:NextNumber() * 7) * 0.13 + rng:NextNumber() * 0.012) * H
			drop(
				b2,
				W / 2 + sin(a) * far,
				PIVOT_Y * H - math.cos(a) * far,
				0.8 + rng:NextNumber() ^ 3 * 2.6,
				1,
				true,
				0.8
			)
			if i % 20 == 0 then
				t = breathe(t)
			end
		end
		img2:WritePixelsBuffer(Vector2.zero, Vector2.new(W, H), b2);
		(under :: any).ImageContent = Content.fromObject(img2)
	end
	wet = true
end

local function picture(parent: Instance, name: string, z: number): ImageLabel
	local l = Instance.new("ImageLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	l.Size = UDim2.fromScale(1, 1)
	l.ZIndex = z
	l.Parent = parent
	return l
end

local function bar(parent: Instance, name: string, colour: Color3, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = colour
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Visible = false
	f.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = f
	return f
end

local function lay(f: Frame, v: Vector2, a: number, from: number, to: number, side: number, thick: number)
	-- along the arm from `from` to `to` heights, `side` heights beside it
	local h = v.Y
	local mid = (from + to) / 2
	local x = v.X / 2 + (sin(a) * mid + math.cos(a) * side) * h
	local y = (PIVOT_Y - math.cos(a) * mid + sin(a) * side) * h
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(thick * h, (to - from) * h)
	f.Rotation = math.deg(a)
	f.Visible = true
end

local done = 0 -- bins already wiped
local after = -1
local function frame(dt: number)
	dt = math.min(dt, 0.1)
	clock += dt
	local g = gui
	if not g then
		return
	end
	local v = g.AbsoluteSize
	for _, r in runners do
		-- a drop sits, lets go, runs, sits again
		r.stop -= dt
		if r.stop > 0 then
			r.v *= exp(-dt * 7)
		else
			r.v += (0.1 + r.size * 5 - r.v) * (1 - exp(-dt * 2.4))
			if r.stop < -1.1 then
				r.stop = 0.4 + math.random() * 2.2
			end
		end
		r.y += r.v * dt
		if r.y > 1.05 then
			r.y, r.x, r.v = -0.05, math.random(), 0
		end
		local x = r.x + sin(r.y * 23 + r.wob) * 0.0018
		r.label.Position = UDim2.fromScale(x, r.y)
		r.label.Size = UDim2.fromOffset(r.size * v.Y, r.size * v.Y * (1.25 + r.v * 2.6))
	end
	local l = line
	if l then
		-- always a little on the way, so that nobody takes it for a frozen picture
		goal = math.min(goal + dt * 0.006, 0.97)
		shown += (goal - shown) * (1 - exp(-dt * 1.6))
		l.Size = UDim2.fromScale(shown, 1)
	end
	for _, o in glows do
		o.k = math.min(1, o.k + dt / 0.5)
		local k = o.k * o.k * (3 - 2 * o.k)
		local flick = if o.k < 0.4 then (if noise(clock * 30, o.at) > -0.1 then 1 else 0.35) else 1
		o.label.ImageTransparency = 1 - k * flick * 0.95
		local s = o.size * (0.7 + 0.3 * k) * v.Y
		o.label.Size = UDim2.fromOffset(s, s)
	end
	if spin >= 0 then
		spin = math.min(1, spin + dt / 0.82 * Glass.speed)
		-- a tired motor: slow to start, even, slow to stop
		local k = spin * spin * (3 - 2 * spin) * 0.8 + spin * 0.2
		local a = A0 + (A1 - A0) * (0.13 + 0.76 * k)
		local reach = PIVOT_Y + 0.42
		lay(arm[1], v, a, 0, reach * 0.7, 0.012, 0.021)
		lay(arm[2], v, a, 0.1, reach, 0, 0.0125)
		lay(arm[3], v, a, 0.1, reach, 0.0085, 0.0035)
		lay(arm[4], v, a, reach * 0.36, reach * 0.72, 0.006, 0.03)
		local till = if spin >= 1 then BINS else clamp(floor((a - A0) / (A1 - A0) * BINS), 0, BINS)
		local buf, list = pixels, order
		if buf and list and till > done then
			for i = first[done + 1], first[till + 1] - 1 do
				buffer.writeu8(buf, buffer.readu32(list, i * 4) * 4 + 3, 0)
			end
			done = till
			image:WritePixelsBuffer(Vector2.zero, Vector2.new(W, H), buf)
		elseif not buf and sheet then
			sheet.ImageTransparency = 1
			sheet.BackgroundTransparency = spin
		end
		-- the blade takes the running drops and the two lights along
		local function passed(x: number, y: number): boolean
			return math.atan2((x - 0.5) * v.X / v.Y, PIVOT_Y - y) < a
		end
		for i = #runners, 1, -1 do
			if passed(runners[i].x, runners[i].y) then
				runners[i].label:Destroy()
				table.remove(runners, i)
			end
		end
		for i = #glows, 1, -1 do
			local p = glows[i].label.Position
			if passed(p.X.Scale, p.Y.Scale) then
				glows[i].label:Destroy()
				table.remove(glows, i)
			end
		end
		if spin >= 1 then
			spin = -2
			after = 0
			for _, f in arm do
				f.Visible = false
			end
			if sheet then
				sheet.Visible = false
			end
			local f = onDone
			onDone = nil
			if f then
				task.spawn(f)
			end
		end
	end
	if after >= 0 then
		after += dt
		local r = rest
		if r then
			r.ImageTransparency = clamp((after - 0.3) / 1.4, 0, 1)
		end
		if after > 1.8 then
			after = -1
			if step then
				step:Disconnect()
				step = nil
			end
			g:Destroy()
			gui, sheet, rest = nil, nil, nil
			if image then
				image:Destroy()
			end
			image, pixels, order = nil, nil, nil
		end
	end
end

function Glass.show()
	if gui then
		return
	end
	local g = Instance.new("ScreenGui")
	g.Name = "Glass"
	g.IgnoreGuiInset = true
	g.DisplayOrder = 60
	g.ResetOnSpawn = false
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 20)
	gui = g
	rest = picture(g, "Rest", 1)
	local s = picture(g, "Sheet", 2)
	s.BackgroundTransparency = 0
	s.BackgroundColor3 = Color3.fromRGB(10, 15, 34)
	s.ImageTransparency = 1
	s:GetPropertyChangedSignal("ImageTransparency"):Once(function()
		-- painted now: the plain colour behind it would hide the stroke
		s.BackgroundTransparency = 1
	end)
	sheet = s
	arm = {
		bar(g, "Arm", Color3.fromRGB(34, 32, 46), 7),
		bar(g, "Blade", Color3.fromRGB(14, 13, 20), 8),
		bar(g, "Water", Color3.fromRGB(150, 176, 226), 7),
		bar(g, "Holder", Color3.fromRGB(58, 55, 74), 6),
	}
	arm[3].BackgroundTransparency = 0.35
	task.spawn(paint)
	task.spawn(function()
		local img = disc(48, 0.8, 176, 200, 240)
		if not img then
			return
		end
		local content = Content.fromObject(img)
		for i = 1, 16 do
			local l = picture(g, "Drop", 4)
			l.AnchorPoint = Vector2.new(0.5, 0.8)
			l.ImageTransparency = 0.45
			(l :: any).ImageContent = content
			table.insert(runners, {
				label = l,
				x = (i - 0.5) / 16 + (math.random() - 0.5) * 0.04,
				y = math.random(),
				v = 0,
				size = 0.012 + math.random() ^ 2 * 0.016,
				stop = math.random() * 2,
				wob = math.random() * 6,
			})
		end
	end)
	local track = bar(g, "Track", Color3.fromRGB(70, 82, 120), 5)
	track.Position, track.Size = UDim2.fromScale(0.5, 0.9), UDim2.new(0.26, 0, 0, 6)
	track.BackgroundTransparency, track.Visible = 0.45, true
	local fill = bar(track, "Fill", Color3.fromRGB(255, 196, 92), 6)
	fill.AnchorPoint, fill.Position, fill.Size = Vector2.new(0, 0.5), UDim2.fromScale(0, 0.5), UDim2.fromScale(0, 1)
	fill.Visible = true
	line = fill
	step = RunService.RenderStepped:Connect(frame)
end

function Glass.reach(k: number)
	goal = math.max(goal, k)
end

function Glass.lamps(list: { { number } })
	local g = gui
	if not g then
		return
	end
	local img = disc(128, 1.7, 255, 214, 140)
	local core = disc(64, 0.45, 255, 240, 206)
	for i, q in list do
		for k, pic in { img, core } do
			if pic then
				local l = picture(g, "Lamp", 3)
				l.AnchorPoint = Vector2.new(0.5, 0.5)
				l.Position = UDim2.fromScale(q[1], q[2])
				l.ImageTransparency = 1
				(l :: any).ImageContent = Content.fromObject(pic)
				table.insert(glows, { label = l, at = i * 3.3, k = 0, size = q[3] * (if k == 1 then 5 else 1.15) })
			end
		end
	end
end

function Glass.wipe(finished: (() -> ())?)
	if not gui then
		if finished then
			finished()
		end
		return
	end
	onDone = finished
	done, spin = 0, 0
	local l = line
	if l and l.Parent then
		(l.Parent :: Frame).Visible = false
	end
	line = nil
end

function Glass.on(): boolean
	return gui ~= nil and after < 0
end
function Glass.painted(): boolean
	return wet
end

return Glass
