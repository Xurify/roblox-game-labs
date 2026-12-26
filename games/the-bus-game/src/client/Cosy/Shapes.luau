--!strict
--!native
--[[ Shapes: the things kids leave behind, each carved once and placed as often as it is needed. All of them look to -Z and hang on
the plane z = 0 (a cushion stands on y = 0 with its back at z = 0.15). White where the colour of a house goes over it.
  Shapes.<name>() -> Mesh.Builder     sheet pin disc star cushion pot leaves scarf hook ]]
local client = script.Parent.Parent
local Mesh = require(client.Kit.Mesh)
local Carve = require(client.Road.Kit.Carve)

local Shapes = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos = math.pi, math.sin, math.cos
local WHITE = Color3.new(1, 1, 1)
local FACE = ang(-pi / 2, 0, 0) -- what stands up points into the bus

Shapes.SHEET = v2(1, 0.8)
Shapes.DISC = 0.17

-- a page: two corners have come loose
function Shapes.sheet(): Mesh.Builder
	local b = Mesh.new()
	local w, h = Shapes.SHEET.X, Shapes.SHEET.Y
	local nx, ny = 8, 6
	for side = 0, 1 do
		local ids: { { number } } = {}
		for j = 0, ny do
			ids[j] = {}
			for i = 0, nx do
				local u, v = i / nx, j / ny
				local low = math.max(0, v - 0.6) / 0.4
				local curl = low * low * (math.max(0, 0.4 - u) * 0.22 + math.max(0, u - 0.7) * 0.36)
				local id = b:vert(v3((0.5 - u) * w, (0.5 - v) * h, -0.022 - curl + side * 0.012), WHITE)
				b.u[id] = v2(u, v)
				ids[j][i] = id
			end
		end
		for j = 1, ny do
			for i = 1, nx do
				local out = v3(0, 0, if side == 0 then -1 else 1)
				Carve.face(b, ids[j - 1][i - 1], ids[j - 1][i], ids[j][i], ids[j][i - 1], out)
			end
		end
	end
	return b
end
function Shapes.pin(): Mesh.Builder
	local b = Mesh.new()
	b:lathe({ v2(0.05, 0), v2(0.055, 0.03), v2(0.035, 0.055), v2(0, 0.06) }, 9, cf(0, 0, -0.018) * FACE, WHITE)
	return b
end
-- a sticker is thicker than it looks: puffy
function Shapes.disc(): Mesh.Builder
	local b = Mesh.new()
	local r = Shapes.DISC
	local rings = { { 1, 0 }, { 1, 0.014 }, { 0.92, 0.024 }, { 0.5, 0.028 } }
	local n = 24
	local ids: { { number } } = {}
	local function vert(x: number, y: number, z: number): number
		local id = b:vert(v3(x, y, -z), WHITE)
		b.u[id] = v2(0.5 - x / r / 2, 0.5 - y / r / 2)
		return id
	end
	for k, q in rings do
		ids[k] = {}
		for i = 1, n do
			local a = i / n * 2 * pi
			ids[k][i] = vert(cos(a) * r * q[1], sin(a) * r * q[1], q[2])
		end
	end
	for k = 2, #rings do
		for i = 1, n do
			local j = i % n + 1
			local a = (i + 0.5) / n * 2 * pi
			Carve.face(b, ids[k - 1][i], ids[k - 1][j], ids[k][j], ids[k][i], v3(cos(a) * 0.4, sin(a) * 0.4, -1))
		end
	end
	local mid = vert(0, 0, 0.029)
	for i = 1, n do
		Carve.tri(b, mid, ids[#rings][i], ids[#rings][i % n + 1], v3(0, 0, -1))
	end
	return b
end
-- folded out of paper: every ray has a light and a dark side
function Shapes.star(): Mesh.Builder
	local b = Mesh.new()
	local R, r = 0.34, 0.15
	for i = 0, 4 do
		local a = i / 5 * 2 * pi
		local tip = v3(sin(a) * R, cos(a) * R, -0.01)
		for _, s in { -1, 1 } do
			local q = a + s * pi / 5
			local low = v3(sin(q) * r, cos(q) * r, -0.01)
			local k = if s > 0 then 0.78 else 1
			local col = Color3.new(k, k, k)
			local mid = v3(0, 0, -0.11)
			Carve.tri(b, b:vert(mid, col), b:vert(tip, col), b:vert(low, col), v3(0, 0, -1))
			local dark = Color3.new(0.6, 0.6, 0.6)
			Carve.tri(b, b:vert(v3(0, 0, -0.002), dark), b:vert(tip, dark), b:vert(low, dark), v3(0, 0, 1))
		end
	end
	return b
end
-- knitted, plump, leans against the back of the bench. The picture goes over its front
function Shapes.cushion(): Mesh.Builder
	local b = Mesh.new()
	local W, H, D = 0.74, 0.64, 0.3
	Carve.cushion(b, v3(W, H, D), CFrame.identity, WHITE, 3.6, 24)
	for i, p in b.p do
		b.u[i] = v2(math.clamp(0.5 - p.X / W, 0.02, 0.98), math.clamp(0.5 - p.Y / H, 0.02, 0.98))
	end
	-- a small tassel at each corner
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			local from = #b.p
			b:blob(v3(0.09, 0.09, 0.09), 1, cf(sx * W * 0.43, sy * H * 0.42, 0), WHITE)
			for i = from + 1, #b.p do
				b.u[i] = v2(0.03, 0.03)
			end
		end
	end
	local tilt = cf(0, H / 2 - 0.03, 0) * ang(0.1, 0, 0)
	for i, p in b.p do
		b.p[i] = tilt * p
	end
	return b
end
-- a pot in a ring of wood that is screwed to the rib
function Shapes.pot(): Mesh.Builder
	local b = Mesh.new()
	b:lathe({
		v2(0, 0),
		v2(0.15, 0),
		v2(0.2, 0.26),
		v2(0.225, 0.27),
		v2(0.225, 0.34),
		v2(0.18, 0.34),
		v2(0.17, 0.28),
		v2(0, 0.28),
	}, 16, cf(0, -0.16, -0.3), WHITE)
	b:shade({ low = 0.8, high = 1.04, under = 0.2, grain = 0.05 })
	return b
end
function Shapes.leaves(): Mesh.Builder
	local b = Mesh.new()
	local wood, green, light = c(146, 88, 50), c(86, 146, 78), c(134, 186, 98)
	b:box(v3(0.2, 0.34, 0.06), 0.02, cf(0, -0.04, -0.03), wood)
	b:box(v3(0.12, 0.08, 0.14), 0.02, cf(0, 0.02, -0.09), wood)
	local ring = {}
	for i = 0, 14 do
		local a = i / 14 * 2 * pi
		ring[i + 1] = v3(cos(a) * 0.215, 0.02, -0.3 + sin(a) * 0.215)
	end
	b:tube(ring, 0.028, 5, wood)
	b:blob(v3(0.34, 0.08, 0.34), 1, cf(0, 0.12, -0.3), c(92, 62, 46)) -- earth
	for i = 0, 8 do
		local a = i * 2.4
		local tall = 0.3 + (i % 3) * 0.13
		local out = 0.13 + (i % 4) * 0.035
		local top = v3(cos(a) * out, 0.12 + tall, -0.3 + sin(a) * out)
		b:tube(
			Mesh.curve(
				{ v3(0, 0.12, -0.3), v3(cos(a) * out * 0.4, 0.12 + tall * 0.6, -0.3 + sin(a) * out * 0.4), top },
				2
			),
			0.014,
			4,
			green
		)
		b:blob(v3(0.15, 0.05, 0.22), 1, cf(top) * ang(0.5, -a + pi / 2, 0), if i % 2 == 0 then green else light)
	end
	b:blob(Vector3.one * 0.13, 1, cf(0.03, 0.72, -0.31), c(250, 236, 200)) -- one flower
	b:shade({ low = 0.82, high = 1.06, under = 0.25, grain = 0.08 })
	return b
end
-- over the hook, one end longer than the other
function Shapes.scarf(): Mesh.Builder
	local b = Mesh.new()
	local path: { Vector3 } = Mesh.curve({
		v3(-0.13, -0.86, -0.13),
		v3(-0.13, -0.45, -0.14),
		v3(-0.1, -0.12, -0.16),
		v3(0, 0.03, -0.17),
		v3(0.1, -0.12, -0.16),
		v3(0.13, -0.4, -0.13),
		v3(0.13, -0.64, -0.12),
	}, 4)
	local n = #path
	for side = -1, 1, 2 do
		local ids: { { number } } = {}
		for i, p in path do
			local before, after = path[math.max(i - 1, 1)], path[math.min(i + 1, n)]
			local d = (after - before).Unit
			local across = v3(-d.Y, d.X, 0).Unit
			ids[i] = {}
			for k = 0, 4 do
				local t = k / 4 - 0.5
				local bulge = (0.25 - t * t) * 0.16
				local id = b:vert(p + across * t * 0.24 + v3(0, 0, side * (0.02 + bulge)), WHITE)
				b.u[id] = v2(k / 4, i / n)
				ids[i][k] = id
			end
		end
		for i = 2, n do
			for k = 1, 4 do
				Carve.face(b, ids[i - 1][k - 1], ids[i - 1][k], ids[i][k], ids[i][k - 1], v3(0, 0, side))
			end
		end
	end
	-- fringes
	for _, q in { { -0.13, -0.86, -0.13 }, { 0.13, -0.64, -0.12 } } do
		for i = -2, 2 do
			local from = #b.p
			b:box(v3(0.03, 0.12, 0.03), 0.005, cf(q[1] + i * 0.05, q[2] - 0.05, q[3]), WHITE)
			for k = from + 1, #b.p do
				b.u[k] = v2(0.5, 0.995)
			end
		end
	end
	return b
end
function Shapes.hook(): Mesh.Builder
	local b = Mesh.new()
	local wood = c(206, 142, 80)
	b:lathe({ v2(0.12, 0), v2(0.11, 0.05), v2(0, 0.06) }, 12, FACE, wood)
	b:tube({ v3(0, 0, -0.03), v3(0, -0.02, -0.2) }, 0.04, 7, wood)
	b:blob(Vector3.one * 0.13, 1, cf(0, 0, -0.27), wood)
	b:shade({ low = 0.88, high = 1.05, under = 0.2, grain = 0.05 })
	return b
end

return Shapes
