--!strict
--!native
--!optimize 2
--[[ Canvas: pictures painted from shapes, layer over layer. Everything on the interface is made with it.
  local c = Canvas.new(120, 80, 2)            120 x 80 units, 2 pixels for each unit
  c:fill(Canvas.box(60, 40, 50, 30, 8), Color3 or function(x, y, d) return r, g, b, a? end, soft?, cutout?)
  local content = c:bake()                    may yield
Shapes are functions(x, y) -> distance: below 0 is inside. Painting is cut in slices of Canvas.slice seconds. ]]
local AssetService = game:GetService("AssetService")

local Canvas = {}
Canvas.__index = Canvas
Canvas.slice = 0.004 -- seconds of every frame that may go into painting
Canvas.apart = false -- in a Painter: on another core

export type Shape = (x: number, y: number) -> number
export type Shader = (x: number, y: number, d: number) -> (number, number, number, number?)
export type Box = { number } -- x0, y0, x1, y1
export type Canvas = typeof(setmetatable(
	{} :: { w: number, h: number, k: number, pw: number, ph: number, buf: buffer },
	Canvas
))

local floor, ceil, min, max, abs, sqrt, clamp, noise, cos, sin, atan2 =
	math.floor,
	math.ceil,
	math.min,
	math.max,
	math.abs,
	math.sqrt,
	math.clamp,
	math.noise,
	math.cos,
	math.sin,
	math.atan2
local readf32, writef32 = buffer.readf32, buffer.writef32

local since = 0
local function breathe()
	if os.clock() - since > Canvas.slice then
		task.wait()
		if Canvas.apart then
			task.desynchronize()
		end
		since = os.clock()
	end
end
Canvas.breathe = breathe

function Canvas.new(w: number, h: number, k: number?): Canvas
	local s = k or 1
	local pw, ph = min(1024, ceil(w * s)), min(1024, ceil(h * s))
	return setmetatable({ w = w, h = h, k = s, pw = pw, ph = ph, buf = buffer.create(pw * ph * 16) }, Canvas)
end

local function shaderOf(paint: Color3 | Shader): Shader
	if typeof(paint) == "Color3" then
		local r, g, b = paint.R, paint.G, paint.B
		return function()
			return r, g, b, 1
		end
	end
	return paint :: Shader
end

-- soft: width of the edge in units (nil = sharp). grow: makes the shape bigger. area: nothing outside it is touched
function Canvas.fill(self: Canvas, shape: Shape, paint: Color3 | Shader, area: Box?, soft: number?)
	local k, pw, ph, buf = self.k, self.pw, self.ph, self.buf
	local shade = shaderOf(paint)
	local x0 = if area then clamp(floor(area[1] * k), 0, pw) else 0
	local y0 = if area then clamp(floor(area[2] * k), 0, ph) else 0
	local x1 = if area then clamp(ceil(area[3] * k), 0, pw) else pw
	local y1 = if area then clamp(ceil(area[4] * k), 0, ph) else ph
	local edge = if soft then 1 / soft else k
	local reach = 0.5 / edge
	for py = y0, y1 - 1 do
		local y = (py + 0.5) / k
		for px = x0, x1 - 1 do
			local x = (px + 0.5) / k
			local d = shape(x, y)
			if d < reach then
				local r, g, b, a = shade(x, y, d)
				local cover = clamp(0.5 - d * edge, 0, 1) * (a or 1)
				if soft then
					cover = cover * cover * (3 - 2 * cover)
				end
				if cover > 0.002 then
					local i = (py * pw + px) * 16
					local rest = 1 - cover
					writef32(buf, i, readf32(buf, i) * rest + r * cover)
					writef32(buf, i + 4, readf32(buf, i + 4) * rest + g * cover)
					writef32(buf, i + 8, readf32(buf, i + 8) * rest + b * cover)
					writef32(buf, i + 12, readf32(buf, i + 12) * rest + cover)
				end
			end
		end
		breathe()
	end
end

-- takes away what lies inside the shape
function Canvas.cut(self: Canvas, shape: Shape, area: Box?, strength: number?)
	local k, pw, ph, buf = self.k, self.pw, self.ph, self.buf
	local x0 = if area then clamp(floor(area[1] * k), 0, pw) else 0
	local y0 = if area then clamp(floor(area[2] * k), 0, ph) else 0
	local x1 = if area then clamp(ceil(area[3] * k), 0, pw) else pw
	local y1 = if area then clamp(ceil(area[4] * k), 0, ph) else ph
	for py = y0, y1 - 1 do
		for px = x0, x1 - 1 do
			local d = shape((px + 0.5) / k, (py + 0.5) / k)
			local rest = 1 - clamp(0.5 - d * k, 0, 1) * (strength or 1)
			if rest < 1 then
				local i = (py * pw + px) * 16
				for o = 0, 12, 4 do
					writef32(buf, i + o, readf32(buf, i + o) * rest)
				end
			end
		end
		breathe()
	end
end

-- another canvas of the same size on top of this one
function Canvas.lay(self: Canvas, over: Canvas)
	local a, b = self.buf, over.buf
	for i = 0, self.pw * self.ph - 1 do
		local o = i * 16
		local rest = 1 - readf32(b, o + 12)
		for k = 0, 12, 4 do
			writef32(a, o + k, readf32(a, o + k) * rest + readf32(b, o + k))
		end
	end
end

-- goes over every pixel: fn(x, y, r, g, b, a) -> r, g, b, a, colours not multiplied with a
function Canvas.each(
	self: Canvas,
	fn: (number, number, number, number, number, number) -> (number, number, number, number)
)
	local k, pw, ph, buf = self.k, self.pw, self.ph, self.buf
	for py = 0, ph - 1 do
		for px = 0, pw - 1 do
			local i = (py * pw + px) * 16
			local a = readf32(buf, i + 12)
			if a > 0.002 then
				local r, g, b, a2 = fn(
					(px + 0.5) / k,
					(py + 0.5) / k,
					readf32(buf, i) / a,
					readf32(buf, i + 4) / a,
					readf32(buf, i + 8) / a,
					a
				)
				writef32(buf, i, r * a2)
				writef32(buf, i + 4, g * a2)
				writef32(buf, i + 8, b * a2)
				writef32(buf, i + 12, a2)
			end
		end
		breathe()
	end
end

function Canvas.bake(self: Canvas): Content?
	local pw, ph, buf = self.pw, self.ph, self.buf
	local out = buffer.create(pw * ph * 4)
	for i = 0, pw * ph - 1 do
		local a = readf32(buf, i * 16 + 12)
		if a > 0.002 then
			local o = 255 / a
			buffer.writeu8(out, i * 4, clamp(readf32(buf, i * 16) * o, 0, 255))
			buffer.writeu8(out, i * 4 + 1, clamp(readf32(buf, i * 16 + 4) * o, 0, 255))
			buffer.writeu8(out, i * 4 + 2, clamp(readf32(buf, i * 16 + 8) * o, 0, 255))
			buffer.writeu8(out, i * 4 + 3, clamp(a * 255, 0, 255))
		end
	end
	-- the colour of see-through pixels shines through at the edge when the picture is made smaller: take it from a neighbour
	for y = 0, ph - 1 do
		for x = 0, pw - 1 do
			local i = (y * pw + x) * 4
			if buffer.readu8(out, i + 3) == 0 then
				for _, s in { -4, 4, -pw * 4, pw * 4 } do
					local n = i + s
					if n >= 0 and n < pw * ph * 4 and buffer.readu8(out, n + 3) > 0 then
						buffer.writeu8(out, i, buffer.readu8(out, n))
						buffer.writeu8(out, i + 1, buffer.readu8(out, n + 1))
						buffer.writeu8(out, i + 2, buffer.readu8(out, n + 2))
						break
					end
				end
			end
		end
		breathe()
	end
	return Canvas.upload(out, pw, ph)
end

-- finished pixels to a picture the engine keeps by itself: the editable copy is given back at once
function Canvas.upload(out: buffer, pw: number, ph: number): Content?
	if Canvas.apart then
		task.synchronize()
	end
	local ok, result = pcall(function(): Content
		local img: EditableImage? = AssetService:CreateEditableImage({ Size = Vector2.new(pw, ph) })
		assert(img, "bake: no memory for another picture")
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(pw, ph), out)
		local status, baked = (AssetService :: any):CreateDataModelContentAsync(Content.fromObject(img))
		img:Destroy()
		assert(typeof(baked) == "Content", "bake: " .. tostring(status))
		return baked
	end)
	if ok then
		return result
	end
	warn("[Ui] " .. tostring(result))
	return nil
end

-- ---------------------------------------------------------------- numbers
function Canvas.smooth(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
function Canvas.fbm(x: number, y: number, seed: number, octaves: number?): number
	local sum, amp, f = 0, 0.6, 1
	for _ = 1, octaves or 3 do
		sum += noise(x * f, y * f, seed) * amp
		amp *= 0.5
		f *= 2.1
	end
	return sum
end

-- ---------------------------------------------------------------- shapes
function Canvas.circle(cx: number, cy: number, r: number): Shape
	return function(x, y)
		local dx, dy = x - cx, y - cy
		return sqrt(dx * dx + dy * dy) - r
	end
end
function Canvas.ring(cx: number, cy: number, r: number, w: number): Shape
	return function(x, y)
		local dx, dy = x - cx, y - cy
		return abs(sqrt(dx * dx + dy * dy) - r) - w / 2
	end
end
-- hw, hh = half the size, r = corner, turn in degrees
function Canvas.box(cx: number, cy: number, hw: number, hh: number, r: number?, turn: number?): Shape
	local o = r or 0
	local c, s = cos(math.rad(turn or 0)), sin(math.rad(turn or 0))
	return function(x, y)
		local dx, dy = x - cx, y - cy
		local qx, qy = abs(dx * c + dy * s) - hw + o, abs(dy * c - dx * s) - hh + o
		local ox, oy = max(qx, 0), max(qy, 0)
		return sqrt(ox * ox + oy * oy) + min(max(qx, qy), 0) - o
	end
end
function Canvas.oval(cx: number, cy: number, rx: number, ry: number, turn: number?): Shape
	local c, s = cos(math.rad(turn or 0)), sin(math.rad(turn or 0))
	local m = min(rx, ry)
	return function(x, y)
		local dx, dy = x - cx, y - cy
		local u, v = (dx * c + dy * s) / rx, (dy * c - dx * s) / ry
		return (sqrt(u * u + v * v) - 1) * m
	end
end
local function seg(px: number, py: number, ax: number, ay: number, bx: number, by: number): number
	local vx, vy, wx, wy = bx - ax, by - ay, px - ax, py - ay
	local l = vx * vx + vy * vy
	local t = if l > 0 then clamp((wx * vx + wy * vy) / l, 0, 1) else 0
	local dx, dy = wx - vx * t, wy - vy * t
	return sqrt(dx * dx + dy * dy)
end
-- a line through points { x, y, x, y, ... } drawn with a round pen
function Canvas.pen(p: { number }, w: number): Shape
	local n = #p
	return function(x, y)
		local d = math.huge
		for i = 1, n - 3, 2 do
			d = min(d, seg(x, y, p[i], p[i + 1], p[i + 2], p[i + 3]))
		end
		return d - w / 2
	end
end
-- a soft curve through the same points
function Canvas.curve(p: { number }, steps: number?): { number }
	local out: { number } = {}
	local n = #p / 2
	local function at(i: number): (number, number)
		local j = clamp(i, 1, n)
		return p[j * 2 - 1], p[j * 2]
	end
	local m = steps or 6
	for i = 1, n - 1 do
		local ax, ay = at(i - 1)
		local bx, by = at(i)
		local cx, cy = at(i + 1)
		local dx, dy = at(i + 2)
		for s = 0, m - 1 do
			local t = s / m
			local t2, t3 = t * t, t * t * t
			table.insert(
				out,
				0.5 * (2 * bx + (cx - ax) * t + (2 * ax - 5 * bx + 4 * cx - dx) * t2 + (3 * bx - ax - 3 * cx + dx) * t3)
			)
			table.insert(
				out,
				0.5 * (2 * by + (cy - ay) * t + (2 * ay - 5 * by + 4 * cy - dy) * t2 + (3 * by - ay - 3 * cy + dy) * t3)
			)
		end
	end
	local ex, ey = at(n)
	table.insert(out, ex)
	table.insert(out, ey)
	return out
end
-- a closed shape with straight sides, round = how far the corners are rounded
function Canvas.poly(p: { number }, round: number?): Shape
	local n = #p / 2
	local o = round or 0
	return function(x, y)
		local d = math.huge
		local inside = false
		local jx, jy = p[n * 2 - 1], p[n * 2]
		for i = 1, n do
			local ix, iy = p[i * 2 - 1], p[i * 2]
			d = min(d, seg(x, y, jx, jy, ix, iy))
			if (iy > y) ~= (jy > y) and x < (jx - ix) * (y - iy) / (jy - iy) + ix then
				inside = not inside
			end
			jx, jy = ix, iy
		end
		return (if inside then -d else d) - o
	end
end
function Canvas.star(cx: number, cy: number, r: number, inner: number, points: number, turn: number?): Shape
	local p = {}
	for i = 0, points * 2 - 1 do
		local a = i / (points * 2) * math.pi * 2 - math.pi / 2 + math.rad(turn or 0)
		local q = if i % 2 == 0 then r else inner
		table.insert(p, cx + cos(a) * q)
		table.insert(p, cy + sin(a) * q)
	end
	return Canvas.poly(p)
end
function Canvas.both(...: Shape): Shape
	local list = { ... }
	return function(x, y)
		local d = math.huge
		for _, s in list do
			d = min(d, s(x, y))
		end
		return d
	end
end
function Canvas.minus(a: Shape, b: Shape): Shape
	return function(x, y)
		return max(a(x, y), -b(x, y))
	end
end
function Canvas.within(a: Shape, b: Shape): Shape
	return function(x, y)
		return max(a(x, y), b(x, y))
	end
end
function Canvas.grow(a: Shape, by: number): Shape
	return function(x, y)
		return a(x, y) - by
	end
end
function Canvas.moved(a: Shape, dx: number, dy: number): Shape
	return function(x, y)
		return a(x - dx, y - dy)
	end
end
-- cut by hand: the edge wanders a little
function Canvas.rough(a: Shape, by: number, size: number, seed: number): Shape
	return function(x, y)
		local d = a(x, y)
		if abs(d) > by * 4 then
			return d
		end
		return d
			+ noise(x / size, y / size, seed) * by * 1.6
			+ noise(x / size * 3.1, y / size * 3.1, seed + 7) * by * 0.7
	end
end
Canvas.angle = atan2

return Canvas
