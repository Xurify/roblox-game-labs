--!strict
--!native
--!optimize 2
-- Paint for floors and walls: crisp flat shapes laid on a plane as one mesh with vertex colours.
-- Coordinates are (x, z) on the plane, z pointing down the page; each new layer sits a hair above the last.
local Flat = {}
Flat.__index = Flat

local STEP = 0.035

export type Flat = typeof(setmetatable({} :: { b: any, cf: CFrame, y: number }, Flat))

function Flat.new(builder: any, cf: CFrame?): Flat
	return setmetatable({ b = builder, cf = cf or CFrame.identity, y = 0 }, Flat) :: Flat
end

-- Puts the following shapes above everything drawn so far.
function Flat.layer(self: Flat, n: number?): Flat
	self.y += STEP * (n or 1)
	return self
end

-- Convex (or fan-friendly from the first point) polygon.
function Flat.poly(self: Flat, pts: { Vector2 }, color: Color3 | (Vector2) -> Color3)
	local area = 0
	for i = 1, #pts do
		local a, b = pts[i], pts[i % #pts + 1]
		area += a.X * b.Y - b.X * a.Y
	end
	local ids = {}
	for i, p in pts do
		local c = if typeof(color) == "function" then color(p) else color
		ids[i] = self.b:vert(self.cf * Vector3.new(p.X, self.y, p.Y), c)
	end
	for i = 2, #ids - 1 do
		if area > 0 then
			self.b:tri(ids[1], ids[i + 1], ids[i])
		else
			self.b:tri(ids[1], ids[i], ids[i + 1])
		end
	end
end

function Flat.rect(self: Flat, x0: number, z0: number, x1: number, z1: number, color: any)
	self:poly({ Vector2.new(x0, z0), Vector2.new(x1, z0), Vector2.new(x1, z1), Vector2.new(x0, z1) }, color)
end

-- A strip from a to b, with optional different widths at each end.
function Flat.line(self: Flat, a: Vector2, b: Vector2, w: number, color: any, w2: number?)
	local d = (b - a).Unit
	local n = Vector2.new(-d.Y, d.X)
	local w1 = w / 2
	local we = (w2 or w) / 2
	self:poly({ a + n * w1, b + n * we, b - n * we, a - n * w1 }, color)
end

function Flat.disc(self: Flat, x: number, z: number, r: number, color: any, seg: number?)
	local n = seg or 32
	local pts = {}
	for i = 1, n do
		local a = i / n * math.pi * 2
		pts[i] = Vector2.new(x + math.cos(a) * r, z + math.sin(a) * r)
	end
	self:poly(pts, color)
end

-- Ring sector between two radii; angles in radians, measured from +x towards +z.
function Flat.arc(
	self: Flat,
	x: number,
	z: number,
	r0: number,
	r1: number,
	a0: number,
	a1: number,
	color: any,
	seg: number?
)
	local n = seg or math.max(3, math.ceil(math.abs(a1 - a0) / 0.12))
	for i = 0, n - 1 do
		local a = a0 + (a1 - a0) * i / n
		local b = a0 + (a1 - a0) * (i + 1) / n
		local ca, sa, cb, sb = math.cos(a), math.sin(a), math.cos(b), math.sin(b)
		if r0 <= 0 then
			self:poly(
				{ Vector2.new(x, z), Vector2.new(x + ca * r1, z + sa * r1), Vector2.new(x + cb * r1, z + sb * r1) },
				color
			)
		else
			self:poly({
				Vector2.new(x + ca * r0, z + sa * r0),
				Vector2.new(x + ca * r1, z + sa * r1),
				Vector2.new(x + cb * r1, z + sb * r1),
				Vector2.new(x + cb * r0, z + sb * r0),
			}, color)
		end
	end
end

-- Rays from a point, clipped to a rectangle.
function Flat.rays(self: Flat, cx: number, cz: number, n: number, rect: { number }, color: any, phase: number?)
	for i = 0, n - 1 do
		local a = (i + (phase or 0)) / n * math.pi * 2
		local b = a + math.pi / n
		local pts = { Vector2.new(cx, cz) }
		for k = 0, 4 do
			local t = a + (b - a) * k / 4
			local dx, dz = math.cos(t), math.sin(t)
			local lx = if dx > 1e-4 then (rect[3] - cx) / dx elseif dx < -1e-4 then (rect[1] - cx) / dx else 1e9
			local lz = if dz > 1e-4 then (rect[4] - cz) / dz elseif dz < -1e-4 then (rect[2] - cz) / dz else 1e9
			local l = math.min(lx, lz)
			table.insert(pts, Vector2.new(cx + dx * l, cz + dz * l))
		end
		self:poly(pts, color)
	end
end

-- Halftone dots shrinking along +x (dir 1) or -x (dir -1).
function Flat.halftone(
	self: Flat,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	pitch: number,
	color: any,
	dir: number
)
	local cols = math.floor((x1 - x0) / pitch)
	for i = 0, cols do
		local t = if cols > 0 then i / cols else 0
		if dir < 0 then
			t = 1 - t
		end
		local r = pitch * 0.62 * (1 - t) + 0.06
		local off = if i % 2 == 0 then 0 else pitch / 2
		local z = z0 + off + pitch / 2
		while z < z1 do
			self:disc(x0 + i * pitch, z, r, color, 9)
			z += pitch
		end
	end
end

-- Starburst with n spikes.
function Flat.burst(self: Flat, x: number, z: number, r0: number, r1: number, n: number, color: any, seed: number?)
	local pts = { Vector2.new(x, z) }
	for i = 0, n * 2 do
		local a = i / (n * 2) * math.pi * 2
		local k = 1 + math.noise((i % (n * 2)) * 1.7, (seed or 1) * 3.3) * 0.35
		local r = if i % 2 == 0 then r1 * k else r0
		table.insert(pts, Vector2.new(x + math.cos(a) * r, z + math.sin(a) * r))
	end
	for i = 2, #pts - 1 do
		self:poly({ pts[1], pts[i], pts[i + 1] }, color)
	end
end

return Flat
