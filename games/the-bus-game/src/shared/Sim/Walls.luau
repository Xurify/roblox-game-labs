--!strict
--!native
--[[ Walls: what of a carved place is solid. Looks at the triangles between knee and head, marks the squares of the floor they
stand on, and covers those squares with as few boxes as it can. So a house, a fence or a lamp post stops people exactly where
it is seen, and nobody has to write down a single box. Pure: vectors come in, numbers go out.
  Walls.new({ x0, z0, x1, z1 })        a floor of squares, SIZE wide
  g:mark(p, f, y0, y1)                  points and triangles of a builder; only what lies between the two heights
  g:block(x0, z0, x1, z1, on?)          a whole rectangle, or free again with on = false
  g:way(ax, az, bx, bz, r)              a path of this half width stays free
  g:boxes() -> { { x0, z0, x1, z1 } }
  g:reach(ax, az, bx, bz, r) -> boolean can somebody with this radius walk from a to b?   (for tests) ]]
local Walls = {}
Walls.__index = Walls
Walls.SIZE = 0.5

export type Rect = { number }
export type Walls = typeof(setmetatable(
	{} :: { x0: number, z0: number, w: number, h: number, on: { [number]: boolean } },
	Walls
))
type Point = { X: number, Y: number, Z: number }

function Walls.new(area: Rect): Walls
	local s = Walls.SIZE
	return setmetatable({
		x0 = area[1],
		z0 = area[2],
		w = math.ceil((area[3] - area[1]) / s),
		h = math.ceil((area[4] - area[2]) / s),
		on = {},
	}, Walls)
end

local function put(self: Walls, x: number, z: number)
	local i, j = (x - self.x0) // Walls.SIZE, (z - self.z0) // Walls.SIZE
	if i >= 0 and j >= 0 and i < self.w and j < self.h then
		self.on[j * self.w + i] = true
	end
end

function Walls.mark(self: Walls, points: { any }, f: { number }, y0: number, y1: number, rest: (() -> ())?)
	local s = Walls.SIZE
	local xa, za, xb, zb = self.x0, self.z0, self.x0 + self.w * s, self.z0 + self.h * s
	for t = 1, #f, 3 do
		if rest and t % 1500 == 1 then
			rest()
		end
		local a, b, c: Point = points[f[t]], points[f[t + 1]], points[f[t + 2]]
		local ax, ay, az, bx, by, bz, cx, cy, cz = a.X, a.Y, a.Z, b.X, b.Y, b.Z, c.X, c.Y, c.Z
		if
			math.max(ay, by, cy) < y0
			or math.min(ay, by, cy) > y1
			or math.max(ax, bx, cx) < xa
			or math.min(ax, bx, cx) > xb
			or math.max(az, bz, cz) < za
			or math.min(az, bz, cz) > zb
		then
			continue
		end
		local long = math.max(
			math.abs(ax - bx),
			math.abs(bx - cx),
			math.abs(cx - ax),
			math.abs(az - bz),
			math.abs(bz - cz),
			math.abs(cz - az),
			math.max(math.abs(ay - by), math.abs(by - cy), math.abs(cy - ay)) / 3
		)
		local n = math.clamp(math.ceil(long / (s * 0.8)), 1, 400)
		for i = 0, n do
			local u = i / n
			for j = 0, n - i do
				local v = j / n
				local w = 1 - u - v
				local y = ay * u + by * v + cy * w
				if y >= y0 and y <= y1 then
					put(self, ax * u + bx * v + cx * w, az * u + bz * v + cz * w)
				end
			end
		end
	end
end

function Walls.block(self: Walls, x0: number, z0: number, x1: number, z1: number, on: boolean?)
	local s = Walls.SIZE
	for j = math.max(0, math.floor((z0 - self.z0) / s)), math.min(self.h - 1, math.ceil((z1 - self.z0) / s) - 1) do
		for i = math.max(0, math.floor((x0 - self.x0) / s)), math.min(self.w - 1, math.ceil((x1 - self.x0) / s) - 1) do
			self.on[j * self.w + i] = if on == false then nil else true
		end
	end
end

function Walls.way(self: Walls, ax: number, az: number, bx: number, bz: number, r: number)
	local n = math.max(1, math.ceil(math.max(math.abs(ax - bx), math.abs(az - bz)) / Walls.SIZE))
	for i = 0, n do
		local x, z = ax + (bx - ax) * i / n, az + (bz - az) * i / n
		self:block(x - r, z - r, x + r, z + r, false)
	end
end

function Walls.boxes(self: Walls): { Rect }
	local s, w, h, on = Walls.SIZE, self.w, self.h, self.on
	local done: { [number]: boolean } = {}
	local out: { Rect } = {}
	for j = 0, h - 1 do
		local i = 0
		while i < w do
			local at = j * w + i
			if not on[at] or done[at] then
				i += 1
				continue
			end
			-- as far to the right as it goes, then as far down as the whole row goes
			local e = i
			while e + 1 < w and on[at + e + 1 - i] and not done[at + e + 1 - i] do
				e += 1
			end
			local d = j
			local whole = true
			while whole and d + 1 < h do
				for k = i, e do
					local q = (d + 1) * w + k
					if not on[q] or done[q] then
						whole = false
						break
					end
				end
				if whole then
					d += 1
				end
			end
			for y = j, d do
				for k = i, e do
					done[y * w + k] = true
				end
			end
			table.insert(out, { self.x0 + i * s, self.z0 + j * s, self.x0 + (e + 1) * s, self.z0 + (d + 1) * s })
			i = e + 1
		end
	end
	return out
end

function Walls.reach(self: Walls, ax: number, az: number, bx: number, bz: number, r: number): boolean
	local s, w, h = Walls.SIZE, self.w, self.h
	local k = math.ceil(r / s)
	local function free(i: number, j: number): boolean
		for y = -k, k do
			for x = -k, k do
				if x * x + y * y <= (r / s) ^ 2 and self.on[(j + y) * w + i + x] and i + x >= 0 and i + x < w then
					return false
				end
			end
		end
		return true
	end
	local si, sj = (ax - self.x0) // s, (az - self.z0) // s
	local gi, gj = (bx - self.x0) // s, (bz - self.z0) // s
	local seen = { [sj * w + si] = true }
	local list, n = { { si, sj } }, 1
	while n <= #list do
		local i, j = list[n][1], list[n][2]
		n += 1
		if i == gi and j == gj then
			return true
		end
		for _, q in { { i + 1, j }, { i - 1, j }, { i, j + 1 }, { i, j - 1 } } do
			local at = q[2] * w + q[1]
			if q[1] >= 0 and q[2] >= 0 and q[1] < w and q[2] < h and not seen[at] and free(q[1], q[2]) then
				seen[at] = true
				table.insert(list, q)
			end
		end
	end
	return false
end

return Walls
