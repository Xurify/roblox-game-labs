--!strict
--!native
--[[ Skin: the rounded body of the bus as a sheet you can walk on with two numbers: `a` = how far around the bus (studs,
starting at the right rear corner, forwards along the right side, across the front, back along the left side, across the
back) and `y` = height. Above the wall the sheet closes over the roof. Windows and doors are rectangles in a and y, so
they follow the round corners by themselves. ]]
local Road = script.Parent.Parent.Road
local Carve = require(Road.Kit.Carve)

local Skin = {}
Skin.__index = Skin

local pi, cos, sin, min, max = math.pi, math.cos, math.sin, math.min, math.max

Skin.WALL = 9.7 -- up to here the sides are upright, above it the roof begins
Skin.BELT = 4 -- height of the line where the lower paint ends

export type Hole = { a0: number, a1: number, y0: number, y1: number, r: number }
export type Skin = typeof(setmetatable(
	{} :: {
		w: number,
		f: number,
		b: number,
		rf: number,
		rb: number,
		top: number, -- height of the roof in the middle
		belly: number, -- how far the sides stand out, and how far the nose does
		nose: number,
		right: number, -- length of each straight side
		parts: { number }, -- lengths of the eight pieces
		total: number,
	},
	Skin
))

-- The nose is round, the back is not: cocoa machine, box and stairs stand right in its corners (BusPlan).
-- inset 0 = the outside. belly and nose make it stout; the inner wall has neither, it is flat at x = 8.6
function Skin.new(inset: number, top: number, belly: number?, nose: number?): Skin
	local w, f, b, rf, rb = 9 - inset, 24.1 - inset, 24.35 - inset, 4.5 - inset, 1.7 - inset
	local side = f - rf + b - rb
	local parts = { side, rf * pi / 2, 2 * (w - rf), rf * pi / 2, side, rb * pi / 2, 2 * (w - rb), rb * pi / 2 }
	local total = 0
	for _, p in parts do
		total += p
	end
	return setmetatable({
		w = w,
		f = f,
		b = b,
		rf = rf,
		rb = rb,
		top = top,
		belly = belly or 0,
		nose = nose or 0,
		right = side,
		parts = parts,
		total = total,
	}, Skin)
end

-- how far around: right side, left side, front and back
function Skin.R(self: Skin, z: number): number
	return self.b - self.rb - z
end
function Skin.L(self: Skin, z: number): number
	return self.parts[1] + self.parts[2] + self.parts[3] + self.parts[4] + z + self.f - self.rf
end
function Skin.front(self: Skin, x: number): number
	return self.parts[1] + self.parts[2] + (self.w - self.rf) - x
end
function Skin.back(self: Skin, x: number): number
	return self.total - self.parts[8] - self.parts[7] / 2 + x
end

-- v runs from the lowest edge (below 0) over WALL up to WALL + 1 = the middle of the roof.
-- Gives the height, how far the side comes in, and how far the front comes in
function Skin.lift(self: Skin, v: number): (number, number, number)
	if v <= Skin.WALL then
		local tuck = max(0, 0.7 - v) -- the body curls in at the bottom
		local out = sin(pi * math.clamp((v + 0.9) / 6.4, 0, 1)) * self.belly
		local snout = sin(pi * math.clamp((v + 0.9) / 5.4, 0, 1)) ^ 0.8 * self.nose
		return v, tuck * tuck * 0.24 - out, max(0, v - 4.2) * 0.07 - snout
	end
	local t = min(v - Skin.WALL, 1) * pi / 2
	local y = Skin.WALL + (self.top - Skin.WALL) * sin(t) ^ 0.92
	return y, self.w * (1 - max(cos(t), 0) ^ 0.6), 0.385
end

-- Where the lower paint ends: level along the sides, a deep V on the nose
function Skin.belt(self: Skin, a: number): number
	local t = min(math.abs(a - self:front(0)) / 8.6, 1)
	local k = 1 - t
	return Skin.BELT - 2.75 * k * k * (3 - 2 * k)
end

-- Height of the roof over a place x beside the middle
function Skin.roof(self: Skin, x: number): number
	local c = min(math.abs(x) / self.w, 1) ^ (1 / 0.6)
	return Skin.WALL + (self.top - Skin.WALL) * math.sqrt(1 - c * c) ^ 0.92
end

function Skin.at(self: Skin, a: number, v: number): (Vector3, Vector3)
	local y, inset, lean = self:lift(v)
	local w = max(self.w - inset, 0.01)
	local along = if inset > 0 then inset * 0.8 else inset * 0.4
	local f, b = self.f - along, self.b - along
	local rf, rb = min(self.rf, w), min(self.rb, w)
	local parts = self.parts
	local i = 1
	local left = a % self.total
	while i < 8 and left > parts[i] do
		left -= parts[i]
		i += 1
	end
	local k = left / parts[i]
	local x, z, nx, nz
	if i == 1 then
		z = math.clamp(self.b - self.rb - left, -(f - rf), b - rb)
		x, nx, nz = w, 1, 0
	elseif i == 5 then
		z = math.clamp(left - self.f + self.rf, -(f - rf), b - rb)
		x, nx, nz = -w, -1, 0
	elseif i == 2 or i == 4 then
		local t = if i == 2 then k * pi / 2 else pi / 2 + k * pi / 2
		nx, nz = cos(t), -sin(t)
		x = (if i == 2 then w - rf else -(w - rf)) + nx * rf
		z = -(f - rf) + nz * rf
	elseif i == 3 then
		x, z, nx, nz = (w - rf) * (1 - 2 * k), -f, 0, -1
	elseif i == 6 or i == 8 then
		local t = if i == 6 then pi + k * pi / 2 else pi * 1.5 + k * pi / 2
		nx, nz = cos(t), -sin(t)
		x = (if i == 6 then -(w - rb) else w - rb) + nx * rb
		z = (b - rb) + nz * rb
	else
		x, z, nx, nz = (w - rb) * (2 * k - 1), b, 0, 1
	end
	if nz < 0 then
		z += math.abs(nz) ^ 1.5 * lean
	end
	local up = 0
	if v > Skin.WALL then
		up = sin(min(v - Skin.WALL, 1) * pi / 2) ^ 2 * 1.4
	end
	return Vector3.new(x, y, z), Vector3.new(nx, up, nz).Unit
end

-- Distance along the sheet from the bottom, for pictures.
function Skin.up(_: Skin, v: number): number
	if v <= Skin.WALL then
		return v + 1
	end
	return Skin.WALL + 1 + (v - Skin.WALL) * 10
end

-- The sheet itself, without the holes. uv(a, v) gives the place in the picture.
function Skin.sheet(
	self: Skin,
	b: Carve.Builder,
	levels: { number },
	holes: { Hole },
	color: (a: number, v: number, at: Vector3) -> Color3,
	uv: ((a: number, v: number) -> Vector2)?,
	inside: boolean?,
	step: number?,
	bend: ((a: number, v: number) -> number)? -- moves a level up or down along the way round
)
	local marks: { number } = {}
	local function mark(a: number)
		for _, m in marks do
			if math.abs(m - a) < 0.02 then
				return
			end
		end
		table.insert(marks, a)
	end
	local from = 0
	for i, len in self.parts do
		local n = if i % 2 == 0 then 7 else math.max(1, math.ceil(len / (step or 3)))
		for k = 0, n do
			mark(from + len * k / n)
		end
		from += len
	end
	for _, h in holes do
		mark(h.a0)
		mark(h.a1)
	end
	table.sort(marks)
	local grid: { { number } } = {}
	local out: { { Vector3 } } = {}
	for i, a in marks do
		grid[i], out[i] = {}, {}
		for j, level in levels do
			local v = if bend then bend(a, level) else level
			local p, n = self:at(a, v)
			local id = b:vert(p, color(a, v, p))
			if uv then
				b.u[id] = uv(a, v)
			end
			grid[i][j], out[i][j] = id, n
		end
	end
	for i = 1, #marks - 1 do
		local a = (marks[i] + marks[i + 1]) / 2
		for j = 1, #levels - 1 do
			local v = (levels[j] + levels[j + 1]) / 2
			if bend then
				v = (bend(a, levels[j]) + bend(a, levels[j + 1])) / 2
			end
			local open = false
			for _, h in holes do
				if a > h.a0 and a < h.a1 and v > h.y0 and v < h.y1 then
					open = true
					break
				end
			end
			if not open then
				local n = out[i][j] + out[i + 1][j + 1]
				Carve.face(b, grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1], if inside then -n else n)
			end
		end
	end
end

-- A flat shape that lies on the skin: paint, patches, chips. The outline (in a and v) must be seen whole from its middle.
-- `rings` more rings let it follow a curve.
function Skin.shape(self: Skin, b: Carve.Builder, outline: { Vector2 }, lift: number, color: Color3, rings: number?)
	local mid = Vector2.zero
	for _, q in outline do
		mid += q / #outline
	end
	local n = rings or 1
	local function vert(q: Vector2): number
		local p, out = self:at(q.X, q.Y)
		return b:vert(p + out * lift, color)
	end
	local center = vert(mid)
	local _, face = self:at(mid.X, mid.Y)
	local last: { number } = {}
	for r = 1, n do
		local ring = {}
		for i, q in outline do
			ring[i] = vert(mid + (q - mid) * (r / n))
		end
		for i = 1, #outline do
			local j = i % #outline + 1
			if r == 1 then
				Carve.tri(b, center, ring[i], ring[j], face)
			else
				Carve.face(b, last[i], last[j], ring[j], ring[i], face)
			end
		end
		last = ring
	end
end

-- A band of paint along the skin from a0 to a1. low and high give its edges.
function Skin.band(
	self: Skin,
	b: Carve.Builder,
	a0: number,
	a1: number,
	low: (a: number) -> number,
	high: (a: number) -> number,
	lift: number,
	color: Color3,
	every: number?,
	rows: number?
)
	local n = math.ceil((a1 - a0) / (every or 0.3))
	local m = rows or 1
	local last: { number } = {}
	for i = 0, n do
		local a = a0 + (a1 - a0) * i / n
		local v0, v1 = low(a), high(a)
		local row = {}
		local out = Vector3.zero
		for k = 0, m do
			local p, nn = self:at(a, v0 + (v1 - v0) * k / m)
			row[k + 1] = b:vert(p + nn * lift, color)
			out = nn
		end
		if i > 0 then
			for k = 1, m do
				Carve.face(b, last[k], row[k], row[k + 1], last[k + 1], out)
			end
		end
		last = row
	end
end

-- The rounded outline of a hole, as a path for Carve.sweep: u points into the opening, v out of the wall.
function Skin.edge(self: Skin, h: Hole, steps: number?): { { p: Vector3, u: Vector3, v: Vector3 } }
	local points = Carve.rounded(h.a0, h.a1, h.y0, h.y1, h.r, steps or 5)
	-- long straight pieces need points of their own where the wall is round
	local list: { Vector2 } = {}
	for i, q in points do
		table.insert(list, q)
		local next = points[i % #points + 1]
		local d = next - q
		local n = math.floor(d.Magnitude / 1.2)
		for k = 1, n do
			table.insert(list, q + d * k / (n + 1))
		end
	end
	local path = {}
	local mid = Vector2.new((h.a0 + h.a1) / 2, (h.y0 + h.y1) / 2)
	for i, q in list do
		local p, n = self:at(q.X, q.Y)
		local before, after = list[(i - 2) % #list + 1], list[i % #list + 1]
		local along = self:at(after.X, after.Y) - self:at(before.X, before.Y)
		local u = along:Cross(n)
		u = if u.Magnitude > 1e-4 then u.Unit else Vector3.yAxis
		-- in the flat picture the inside of the hole lies this way
		local t = (after - before).Unit
		local inwards = Vector2.new(-t.Y, t.X)
		if inwards:Dot(mid - q) < 0 then
			inwards = -inwards
		end
		local probe = self:at(q.X + inwards.X * 0.1, q.Y + inwards.Y * 0.1) - p
		if probe:Dot(u) < 0 then
			u = -u
		end
		path[i] = { p = p, u = u, v = n }
	end
	return path
end

-- Fills the four corners between the square hole in the sheet and its round frame.
function Skin.corners(
	self: Skin,
	b: Carve.Builder,
	h: Hole,
	color: Color3,
	inside: boolean?,
	uv: ((a: number, v: number) -> Vector2)?,
	low: number?, -- only corners between these two heights
	high: number?
)
	local function vert(q: Vector2): number
		local id = b:vert(self:at(q.X, q.Y), color)
		if uv then
			b.u[id] = uv(q.X, q.Y)
		end
		return id
	end
	local steps = 5
	local points = Carve.rounded(h.a0, h.a1, h.y0, h.y1, h.r, steps)
	local square = {
		Vector2.new(h.a1, h.y0),
		Vector2.new(h.a1, h.y1),
		Vector2.new(h.a0, h.y1),
		Vector2.new(h.a0, h.y0),
	}
	for c, q in square do
		if q.Y < (low or -math.huge) or q.Y >= (high or math.huge) then
			continue
		end
		local _, n = self:at(q.X, q.Y)
		local id = vert(q)
		for s = 1, steps do
			local i = (c - 1) * (steps + 1) + s
			Carve.tri(b, id, vert(points[i]), vert(points[i + 1]), if inside then -n else n)
		end
	end
end

return Skin
