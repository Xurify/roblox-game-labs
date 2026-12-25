--!strict
--!native
--[[ Goods: what the interface is made of: ticket paper, enamel, brass, cloth. Painted once, then shared.
  Goods.show(label, name)        puts the picture on an ImageLabel, now or as soon as it is painted
  Goods.image(parent, name, x, y, size?)   a new ImageLabel in its own size (units), middle at x, y
  Goods.paint(name, w, h, k, fn) a new picture: fn(canvas) draws it
  Goods.hurry(name)              paint this one next
  Goods.lazy, Goods.queue(name)  lazy: pictures are only written down and wait until somebody asks for them
  Goods.size[name]               Vector2 in units, the soft shadow is part of it
Shaders: Goods.paper, enamel, brass, felt, wood: ready for Canvas.fill ]]
local Canvas = require(script.Parent.Canvas)
local Look = require(script.Parent.Look)
local Picto = require(script.Parent.Picto)

local Goods = {}
type Canvas = Canvas.Canvas
type Shape = Canvas.Shape
type Shader = Canvas.Shader

local noise, abs, sin, cos, max, min, exp, floor =
	math.noise, math.abs, math.sin, math.cos, math.max, math.min, math.exp, math.floor
local smooth, fbm = Canvas.smooth, Canvas.fbm
local box, circle, ring, pen, poly, minus, rough, star, oval =
	Canvas.box,
	Canvas.circle,
	Canvas.ring,
	Canvas.pen,
	Canvas.poly,
	Canvas.minus,
	Canvas.rough,
	Canvas.star,
	Canvas.oval
local hex = Color3.fromHex

-- ---------------------------------------------------------------- the shelf
type Job = {
	name: string,
	w: number,
	h: number,
	k: number,
	fn: (Canvas) -> (),
	photo: (() -> (buffer, number, number))?,
}
local jobs: { Job } = {} -- in the order they are painted
local todo: { [string]: Job } = {}
local later: { [string]: boolean } = {} -- known, but nobody has asked for it yet
local ready: { [string]: Content } = {}
local waiting: { [string]: { any } } = {}
local wants: { [any]: string } = setmetatable({} :: any, { __mode = "k" }) :: any -- what a label shows or waits for
Goods.size = {} :: { [string]: Vector2 }
Goods.took = {} :: { [string]: number }
Goods.slice = 0.05 -- seconds of a frame for painting. 0 = from the title on: a small share of the frame
Goods.lazy = false -- true: a new picture is only written down, and painted when somebody wants to see it
Goods.keep = false -- a Painter only knows the pictures and waits to be told

local function done(name: string, content: Content?, took: number)
	Goods.took[name] = took
	todo[name] = nil
	if content then
		ready[name] = content
		for _, l in waiting[name] or {} do
			if wants[l] == name then
				l.ImageContent = content
			end
		end
	end
	waiting[name] = nil
end
-- paints one right here
function Goods.make(name: string): (Content?, number)
	local job = todo[name]
	if not job then
		return nil, 0
	end
	local t = os.clock()
	local photo: (() -> (buffer, number, number))? = job.photo
	if photo then
		local ok, out, w, h = pcall(photo :: any)
		if not ok then
			warn("[Ui] " .. name .. ": " .. tostring(out))
			if Canvas.apart then
				task.synchronize()
			end
			return nil, os.clock() - t
		end
		return Canvas.upload(out, w, h), os.clock() - t
	end
	local c = Canvas.new(job.w, job.h, job.k)
	job.fn(c)
	local content = c:bake()
	return content, os.clock() - t
end

-- a few painters, each on its own core. When they do not answer we paint here
local HANDS = 4
local busy = 0
local free: { Actor } = {}
local hired = false
local working = false
local function work()
	if working then
		return
	end
	working = true
	task.spawn(function()
		if not hired then
			hired = true
			local plan = script.Parent:FindFirstChild("Painter")
			if plan and plan:IsA("LocalScript") then
				for i = 1, HANDS do
					local a = Instance.new("Actor")
					a.Name = "Painter" .. i
					local s = plan:Clone()
					s.Parent = a
					s.Enabled = true
					a.ChildAdded:Connect(function(o)
						if o:IsA("ImageLabel") then
							local content: Content? = o.ImageContent
							if (content :: Content).SourceType == Enum.ContentSourceType.None then
								content = nil
							end
							done(o.Name, content, (o:GetAttribute("Took") :: number?) or 0)
							task.defer(o.Destroy, o)
							busy -= 1
							table.insert(free, a)
						end
					end)
					a.Parent = script.Parent
					task.spawn(function()
						local t = os.clock()
						while not a:GetAttribute("Ready") and os.clock() - t < 20 do
							task.wait()
						end
						if a:GetAttribute("Ready") then
							table.insert(free, a)
						end
					end)
				end
			end
		end
		local since = os.clock()
		local frame = 1 / 60
		while #jobs > 0 do
			local a = table.remove(free)
			if a then
				local job = table.remove(jobs, 1) :: Job
				busy += 1
				a:SendMessage(
					"paint",
					job.name,
					if Goods.slice > 0 then Goods.slice else math.clamp(frame * 0.2, 0.001, 0.012)
				)
			elseif busy == 0 and os.clock() - since > 6 then
				-- nobody came
				local job = table.remove(jobs, 1) :: Job
				Canvas.slice = if Goods.slice > 0 then math.min(Goods.slice, 0.02) else 0.003
				done(job.name, Goods.make(job.name))
			else
				frame += (task.wait() - frame) * 0.1
			end
		end
		working = false
	end)
end
function Goods.paint(name: string, w: number, h: number, k: number, fn: (Canvas) -> ())
	if ready[name] or todo[name] then
		return
	end
	local job: Job = { name = name, w = w, h = h, k = k, fn = fn }
	Goods.size[name] = Vector2.new(w, h)
	todo[name] = job
	if Goods.keep or Goods.lazy then
		later[name] = true
		return
	end
	table.insert(jobs, job)
	task.defer(work)
end
-- a finished picture (Ui/Pictures): fn gives its pixels. It waits until somebody asks for it
function Goods.photo(name: string, fn: () -> (buffer, number, number))
	if not ready[name] and not todo[name] then
		todo[name] = { name = name, w = 1, h = 1, k = 1, fn = function() end, photo = fn }
		later[name] = true
	end
end
-- a picture that was only written down goes into the queue
function Goods.queue(name: string)
	local job = todo[name]
	if job and later[name] and not Goods.keep then
		later[name] = nil
		table.insert(jobs, job)
		task.defer(work)
	end
end
function Goods.hurry(name: string)
	Goods.queue(name)
	local job = todo[name]
	local at = job and table.find(jobs, job)
	if at and at > 1 then
		table.insert(jobs, 1, table.remove(jobs, at) :: Job)
	end
end
function Goods.show(label: any, name: string)
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	wants[label] = name
	local have = ready[name]
	if have then
		label.ImageContent = have
	else
		waiting[name] = waiting[name] or {}
		table.insert(waiting[name], label)
		Goods.hurry(name)
	end
end
-- waits for a picture, for those who need the content itself
function Goods.wait(name: string): Content?
	Goods.hurry(name)
	local t = os.clock()
	while not ready[name] and todo[name] and os.clock() - t < 40 do
		task.wait()
	end
	return ready[name]
end
function Goods.has(name: string): boolean
	return ready[name] ~= nil
end
function Goods.content(name: string): Content?
	return ready[name]
end
function Goods.left(): number
	return #jobs + busy + (if working then 1 else 0)
end
function Goods.image(parent: Instance, name: string, x: number, y: number, size: Vector2?): ImageLabel
	local l = Instance.new("ImageLabel")
	l.Name = name
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromOffset(x, y)
	local s = size or Goods.size[name] or Vector2.new(64, 64)
	l.Size = UDim2.fromOffset(s.X, s.Y)
	Goods.show(l, name)
	l.Parent = parent
	return l
end

-- ---------------------------------------------------------------- light on an edge
-- which way the rim faces: above 0 towards the lamp (above, a little left)
local function facing(s: Shape, x: number, y: number): number
	local gx, gy = s(x + 0.5, y) - s(x - 0.5, y), s(x, y + 0.5) - s(x, y - 0.5)
	return -(gx * 0.4 + gy * 0.9)
end
Goods.facing = facing

-- a soft shadow under something. up: how far it hangs above what is behind
function Goods.shadow(c: Canvas, s: Shape, up: number, k: number?, area: Canvas.Box?)
	local strength = k or 0.5
	c:fill(function(x, y)
		return max(s(x - up * 0.18, y - up * 0.55), 0) - up * 0.55
	end, function(x, y)
		local d = max(s(x - up * 0.18, y - up * 0.55), 0) / (up * 1.05)
		local a = max(0, 1 - d)
		return 0.03, 0.02, 0.07, a * a * strength
	end, area)
end

-- ---------------------------------------------------------------- shaders
function Goods.paper(s: Shape, base: Color3?, seed: number?, old: number?): Shader
	local b, q, w = base or Look.PAPER, seed or 1, old or 1
	return function(x, y, d)
		local k = 1 + fbm(x * 0.3, y * 0.3, q, 2) * 0.05 + noise(x * 1.4, y * 0.35, q) * 0.045
		local stain = smooth(0.1, 0.7, fbm(x * 0.011, y * 0.011, q + 9, 3))
		k -= stain * 0.09 * w
		local r, g, bl = b.R * k, b.G * k, b.B * k
		-- yellow and rubbed towards the edge
		local e = smooth(-22, 0, d + fbm(x * 0.05, y * 0.05, q + 3, 2) * 14)
		r, g, bl = r * (1 - e * 0.07 * w), g * (1 - e * 0.13 * w), bl * (1 - e * 0.27 * w)
		-- the cut edge has a thickness
		if d > -2.2 then
			local f = facing(s, x, y) * smooth(-2.2, -0.4, d)
			r, g, bl = r + f * 0.13, g + f * 0.13, bl + f * 0.12
		end
		return r, g, bl, 1
	end
end
-- fibres in the paper: short hairs, darker and lighter
function Goods.fibres(c: Canvas, s: Shape, w: number, h: number, n: number, seed: number)
	local rng = Random.new(seed)
	for i = 1, n do
		local x, y = rng:NextNumber(4, w - 4), rng:NextNumber(4, h - 4)
		if s(x, y) < -3 then
			local a, l = rng:NextNumber(0, 6.28), rng:NextNumber(3, 9)
			local bend = rng:NextNumber(-0.9, 0.9)
			local x1, y1 = x + cos(a) * l * 0.5, y + sin(a) * l * 0.5
			local x2, y2 = x1 + cos(a + bend) * l * 0.5, y1 + sin(a + bend) * l * 0.5
			local col = if i % 3 == 0 then hex("FFFBEA") elseif i % 7 == 0 then hex("8A5A3C") else hex("A98A62")
			local dark = if i % 3 == 0 then 0.5 else 0.3
			c:fill(pen({ x, y, x1, y1, x2, y2 }, 0.7), function()
				return col.R, col.G, col.B, dark
			end, { min(x, x1, x2) - 1, min(y, y1, y2) - 1, max(x, x1, x2) + 1, max(y, y1, y2) + 1 })
		end
	end
end
function Goods.enamel(s: Shape, colour: Color3, h: number, rim: number?): Shader
	local w = rim or 4
	return function(x, y, d)
		local r, g, b
		local v = y / h
		if d > -1.6 then
			r, g, b = 0.24, 0.2, 0.24 -- the steel under it
		elseif d > -1.6 - w then
			r, g, b = 0.98, 0.93, 0.82
		else
			local k = 1.14 - v * 0.34 + fbm(x * 0.02, y * 0.02, 5, 2) * 0.08
			r, g, b = colour.R * k, colour.G * k, colour.B * k
		end
		-- the glass is thick and runs down over the edge
		local f = facing(s, x, y)
		local roll = exp(-((d + 3.4) / 2.6) ^ 2)
		local inner = exp(-((d + 1.6 + w + 1.5) / 1.6) ^ 2)
		local add = f * roll * 0.34 - f * inner * 0.13
		return r + add, g + add, b + add, 1
	end
end
-- the lamp and the window mirrored in the glass
function Goods.gloss(c: Canvas, s: Shape, x: number, y: number, w: number, h: number, k: number?)
	local top = Canvas.within(Canvas.grow(s, -7), function(px, py)
		return (py - y) - h * 0.42 + ((px - x) / w) ^ 2 * h * 0.35
	end)
	c:fill(top, function(_, py)
		return 1, 1, 1, (0.2 - (py - y + h * 0.4) / h * 0.16) * (k or 1)
	end)
end
-- a piece of the glass is gone: the grey first coat, then iron and a little rust
function Goods.chip(c: Canvas, x: number, y: number, r: number, seed: number)
	local area = { x - r * 2, y - r * 2, x + r * 2, y + r * 4 }
	c:fill(oval(x + 0.3, y + r * 1.4, r * 0.35, r * 1.5), function(_, py)
		return 0.55, 0.28, 0.12, 0.34 * max(0, 1 - (py - y) / (r * 2.6))
	end, area, 2)
	c:fill(rough(circle(x, y, r), r * 0.3, r * 0.9, seed), hex("CFC8B8"), area)
	c:fill(rough(circle(x + r * 0.08, y + r * 0.1, r * 0.72), r * 0.3, r * 0.7, seed + 3), function(px, py)
		local k = 0.8 + noise(px * 0.8, py * 0.8, seed) * 0.5
		return 0.27 * k, 0.17 * k, 0.14 * k, 1
	end, area)
end
function Goods.screw(c: Canvas, x: number, y: number, r: number, turn: number)
	local area = { x - r * 2, y - r * 2, x + r * 2, y + r * 2 }
	c:fill(circle(x + r * 0.1, y + r * 0.35, r * 1.18), function()
		return 0.05, 0.04, 0.1, 0.55
	end, area, r * 0.7)
	c:fill(circle(x, y, r), function(px, py)
		local dx, dy = (px - x) / r, (py - y) / r
		local k = 0.72 + 0.34 * cos((Canvas.angle(dy, dx) - 0.9) * 2) - (dx * 0.25 + dy * 0.5) * 0.5
		return 0.9 * k, 0.72 * k, 0.4 * k, 1
	end, area)
	local a = math.rad(turn)
	c:fill(
		pen({ x - cos(a) * r * 0.72, y - sin(a) * r * 0.72, x + cos(a) * r * 0.72, y + sin(a) * r * 0.72 }, r * 0.3),
		hex("4A2F1E"),
		area
	)
end
-- y0 to y1: how high the piece is, for the light on it
function Goods.brass(s: Shape, y0: number, y1: number, seed: number?, wide: number?): Shader
	local q, bev = seed or 1, wide or 3.4
	return function(x, y, d)
		local v = (y - y0) / (y1 - y0) + noise(x * 0.012, 0.5, q) * 0.06
		local k = 0.8
			+ 0.4 * exp(-((v - 0.2) / 0.15) ^ 2)
			- 0.24 * exp(-((v - 0.56) / 0.16) ^ 2)
			+ 0.2 * exp(-((v - 0.86) / 0.1) ^ 2)
		k += noise(x * 0.03, y * 2.4, q) * 0.09 + noise(x * 0.11, y * 1.1, q + 2) * 0.05
		local old = smooth(0.05, 0.6, fbm(x * 0.035, y * 0.035, q + 5, 3))
		k -= old * 0.17
		if d > -bev * 2 then
			k += facing(s, x, y) * exp(-((d + bev * 0.55) / (bev * 0.55)) ^ 2) * 0.62
			k -= exp(-((d + bev * 1.5) / (bev * 0.4)) ^ 2) * 0.16
		end
		return 0.93 * k, (0.68 - old * 0.02) * k, 0.31 * k + max(0, k - 1.05) * 0.5, 1
	end
end
function Goods.felt(s: Shape, colour: Color3, seed: number?): Shader
	local q = seed or 1
	return function(x, y, d)
		local k = 1 + fbm(x * 0.28, y * 0.28, q, 3) * 0.2 + noise(x * 1.1, y * 1.1, q) * 0.12
		k += noise(x * 0.5 + y * 0.9, y * 0.14 - x * 0.05, q + 4) * 0.1
		k -= smooth(-3.5, 0, d) * 0.2
		k += facing(s, x, y) * exp(-((d + 3) / 2.4) ^ 2) * 0.22
		return colour.R * k, colour.G * k, colour.B * k, 1
	end
end
function Goods.wood(colour: Color3, seed: number?): Shader
	local q = seed or 1
	return function(x, y)
		local warp = noise(x * 0.01, y * 0.03, q) * 5
		local k = 1 + noise(x * 0.008, (y + warp * 3) * 0.16, q) * 0.36 + noise(x * 0.025, y * 0.9, q + 2) * 0.16
		return colour.R * k, colour.G * k, colour.B * k, 1
	end
end
-- printed: the ink does not catch everywhere
function Goods.ink(colour: Color3, seed: number?, wear: number?): Shader
	local q, w = seed or 1, wear or 1
	return function(x, y)
		local miss = smooth(0.18, 0.62, fbm(x * 0.12, y * 0.12, q, 3) + noise(x * 0.9, y * 0.9, q + 3) * 0.35)
		return colour.R, colour.G, colour.B, 0.94 - miss * 0.6 * w
	end
end

-- ---------------------------------------------------------------- the small drawings in each material
local function placed(s: Shape, x: number, y: number, r: number): Shape
	return function(px, py)
		return s((px - x) / r, (py - y) / r) * r
	end
end
-- cream glass on enamel. Cut-outs take the colour away again
function Goods.pictoEnamel(c: Canvas, name: string, x: number, y: number, r: number)
	local ink = { a = hex("FFF3DA"), b = hex("F7B63C"), c = hex("F08A5C") }
	for _, p in Picto.get(name) do
		local s = placed(p.shape, x, y, r)
		if p.kind == "x" then
			c:cut(s)
		else
			local col = (ink :: any)[p.kind] :: Color3
			c:fill(s, function(px, py, d)
				local k = 1 + facing(s, px, py) * exp(-((d + 1) / 0.9) ^ 2) * 0.1 - (py - y) / r * 0.05
				return col.R * k, col.G * k, col.B * k, 1
			end)
		end
	end
end
function Goods.pictoInk(c: Canvas, name: string, x: number, y: number, r: number, colour: Color3, wear: number?)
	for _, p in Picto.get(name) do
		local s = placed(p.shape, x, y, r)
		if p.kind == "x" then
			c:cut(s)
		else
			c:fill(s, colour)
		end
	end
	local w = wear or 1
	c:each(function(px, py, cr, cg, cb, a)
		local miss = smooth(0.2, 0.6, fbm(px * 0.16, py * 0.16, #name, 3) + noise(px * 1.1, py * 1.1, 3) * 0.4)
		return cr, cg, cb, a * (0.95 - miss * 0.6 * w)
	end)
end
-- drawn on the wall with chalk: outlines, a few strokes inside
function Goods.pictoChalk(c: Canvas, name: string, x: number, y: number, r: number, paint: Color3?)
	for i, p in Picto.get(name) do
		local s = placed(p.shape, x, y, r)
		local wob = i * 3.7
		local function line(px: number, py: number): number
			local d = s(px + noise(px * 0.05, py * 0.05, wob) * 3.4, py + noise(px * 0.05, py * 0.05, wob + 9) * 3.4)
			return d
		end
		if p.kind ~= "x" then
			c:cut(line, nil, 0.85)
			local fill = if p.kind == "b" and paint then paint else nil
			c:fill(line, function(px, py)
				local stroke = abs((px * 0.8 + py + noise(px * 0.02, py * 0.02, 2) * 9) % 7 - 3.5) - 1.5
				local grit = noise(px * 0.7, py * 0.7, 4) + noise(px * 2.1, py * 2.1, 6) * 0.6
				local a = (if stroke < 0 then 0.36 else 0.08) * smooth(-0.35, 0.35, grit)
				local col = fill or hex("FFF6E6")
				return col.R, col.G, col.B, if fill then a * 2.4 else a
			end)
		end
		c:fill(function(px, py)
			return abs(line(px, py)) - 1.5 - noise(px * 0.09, py * 0.09, wob) * 0.8
		end, function(px, py)
			local grit = noise(px * 0.8, py * 0.8, 1) + noise(px * 2.3, py * 2.3, 5) * 0.7
			return 1, 0.97, 0.9, 0.35 + 0.65 * smooth(-0.5, 0.1, grit)
		end)
	end
end
-- cut out of felt and laid on, each piece with its own little shadow
function Goods.pictoFelt(c: Canvas, name: string, x: number, y: number, r: number, colours: { [string]: Color3 })
	for i, p in Picto.get(name) do
		local s = rough(placed(p.shape, x, y, r), 0.5, 3, i)
		if p.kind == "x" then
			c:fill(s, Goods.felt(s, colours.x, i))
		else
			c:fill(Canvas.moved(s, 0.6, 1.6), function()
				return 0.1, 0.05, 0.12, 0.4
			end, nil, 2.4)
			c:fill(s, Goods.felt(s, colours[p.kind], i))
		end
	end
end

-- a row of stitches along the edge of a shape: thread lies on top and pulls the cloth in
function Goods.stitch(c: Canvas, at: { { number } }, colour: Color3, w: number)
	for _, s in at do
		local area =
			{ min(s[1], s[3]) - w * 2, min(s[2], s[4]) - w * 2, max(s[1], s[3]) + w * 2, max(s[2], s[4]) + w * 2.4 }
		c:fill(pen({ s[1] + 0.3, s[2] + w * 0.5, s[3] + 0.3, s[4] + w * 0.5 }, w * 1.3), function()
			return 0.08, 0.04, 0.1, 0.45
		end, area, w)
		local p = pen(s, w)
		local dx, dy = s[3] - s[1], s[4] - s[2]
		local l = math.sqrt(dx * dx + dy * dy)
		c:fill(p, function(x, y, d)
			local t = ((x - s[1]) * dx + (y - s[2]) * dy) / l
			local across = ((y - s[2]) * dx - (x - s[1]) * dy) / l
			local k = 0.92 + facing(p, x, y) * 0.22 + sin((t + across * 0.9) * 2.6) * 0.1 + d * 0.02
			return colour.R * k, colour.G * k, colour.B * k, 1
		end, area)
	end
end
-- { x0, y0, x1, y1 } for n stitches around a circle
function Goods.around(cx: number, cy: number, r: number, n: number, share: number, seed: number): { { number } }
	local list = {}
	for i = 0, n - 1 do
		local a = (i + noise(i * 0.7, seed, 0.5) * 0.3) / n * math.pi * 2
		local h = math.pi / n * share
		local q = r + noise(i * 1.3, seed, 3.3) * 1.2
		table.insert(list, { cx + cos(a - h) * q, cy + sin(a - h) * q, cx + cos(a + h) * r, cy + sin(a + h) * r })
	end
	return list
end

Goods.box, Goods.star, Goods.ring, Goods.minus, Goods.poly, Goods.floor = box, star, ring, minus, poly, floor
return Goods
