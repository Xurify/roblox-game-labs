--!strict
--[[ What makes each layer another place: it comes out of the ground with the big wave and goes under with the next one.
  1 feathers that stand like trees, felt flowers, balls of wool on the edge   2 wool grass and buttons   3 coats that hang from nowhere   4 loose threads, spools
  5 pins with a light in their heads   6 pins and one red thread
Only to look at: nothing in here stops or hides anybody.
  Layers.prepare()                 makes the shapes, once (yields)
  Layers.show(land, origin, parent)    Layers.hide()
  Layers.step(t, deep)             t = seconds since the dream began, deep = layers (may be broken) ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Look = script.Parent
local Land = require(ReplicatedStorage.Shared.Sim.Land)
local Ground = require(Look.Ground)
local Make = require(Look.Make)
local Mesh = require(Look.Parent.Kit.Mesh)
local Room = require(Look.Room)

local Layers = {}
local rgb, V, V2, C, A = Color3.fromRGB, Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos, sqrt, abs = math.pi, math.sin, math.cos, math.sqrt, math.abs
local floor = math.floor
local WHITE = Color3.new(1, 1, 1)

type Bit = {
	x: number,
	z: number,
	layer: number,
	last: number,
	deep: number,
	up: number,
	sway: number,
	seed: number,
	turn: CFrame,
	shy: number,
	wide: number,
	small: boolean,
	dark: boolean, -- throws a shadow now (if it may at all: casts)
	casts: boolean?,
}
local SMALL: { [string]: boolean } = { daisies = true, grass = true, pompom = true, tuft = true, button = true }
local bits: { Bit } = {}
local parts: { BasePart } = {}
local places: { CFrame } = {}
local origin = Vector3.zero

-- A zip runs across the land of layers 3 and 4, open in the middle: under the quilt lies another night.
local PIECES, LONG = 11, 7 -- pieces of the zip, studs of each
type Zip = {
	x: number,
	z: number,
	dx: number,
	dz: number,
	up: number,
	parts: { { part: BasePart, at: number, off: Vector3 } },
}
local zip: Zip? = nil
local function gape(s: number): number -- half as wide as it is open, s = -1..1 along it
	return 5.2 * math.max(0, 1 - s * s) ^ 0.75
end
local function zipShapes()
	local half = PIECES * LONG / 2
	for i = 1, PIECES do
		local from = (i - 1) * LONG - half
		Make.shape("zip" .. i, "felt", function(b)
			local N = 7
			for _, side in { -1, 1 } do
				local lip = {}
				for k = 0, N do
					local s = from + k / N * LONG
					lip[k + 1] = V((gape(s / half) + 1.05) * side, 0.55, s - from - LONG / 2)
				end
				b:tube(lip, 0.85, 10, rgb(150, 60, 104))
			end
		end, 75, 2)
		Make.shape("teeth" .. i, "paint", function(b)
			for k = 0, 7 do
				local s = from + (k + 0.25) / 8 * LONG
				for _, side in { -1, 1 } do
					local z = s - from - LONG / 2 + (if side > 0 then LONG / 16 else 0)
					b:box(V(0.95, 0.42, 0.44), 0.1, C((gape(s / half) + 0.22) * side, 0.95, z), rgb(255, 200, 104))
				end
			end
			b:shade({ low = 0.8, high = 1.05, grain = 0.02 })
		end, 40, 3)
		Make.shape("under" .. i, nil, function(b)
			local N, W = 6, 8
			local ids: { number } = {}
			for k = 0, N do
				local s = from + (k / N * 1.08 - 0.04) * LONG -- a little over the next piece, or you see a line between them
				local g = gape(s / half) + 0.5
				for j = 0, W do
					local u = j / W * 2 - 1
					local rim = abs(u) ^ 3
					table.insert(
						ids,
						b:vert(
							V(u * g, 0.42 + rim * 0.12, s - from - LONG / 2),
							rgb(16, 14, 58):Lerp(rgb(4, 4, 20), rim)
						)
					)
				end
			end
			for k = 0, N - 1 do
				for j = 0, W - 1 do
					local n = k * (W + 1) + j + 1
					b:quad(ids[n], ids[n + W + 1], ids[n + W + 2], ids[n + 1])
				end
			end
		end, 80)
		Make.shape("deepstars" .. i, nil, function(b)
			for k = 1, 9 do
				local s = from + ((k * 0.618 + i * 0.37) % 1) * LONG
				local g = gape(s / half) - 0.6
				if g > 0.4 then
					local x = (((k * 0.381 + i * 0.73) % 1) * 2 - 1) * g
					local size = 0.1 + (k % 4) * 0.055
					Room.star(size, C(x, 0.56, s - from - LONG / 2) * A(-pi / 2, 0, k), b, rgb(255, 226, 160), 0.05)
				end
			end
		end, 40)
	end
	Make.shape("slider", "paint", function(b)
		local gold = rgb(255, 196, 96)
		b:box(V(4.6, 1.5, 4.2), 0.5, C(0, 1.4, 0), gold)
		b:box(V(1.5, 0.9, 3), 0.3, C(0, 2.5, 0.2), gold)
		-- the tab lies over to one side, a tassel on it
		local tab = {}
		for k = 0, 14 do
			local a = k / 14 * 2 * pi
			tab[k + 1] = V(1.9 + cos(a) * 2.6, 3.0 + sin(a) * 0.35 - cos(a) * 0.7, 1.4 + sin(a) * 1.5)
		end
		b:tube(tab, 0.36, 9, gold)
		b:shade({ low = 0.72, high = 1.06, grain = 0.02 })
	end, 45, 3)
end
-- where there is room for it, not too far from the middle
local function layZip(land: Land.Land, parent: Instance)
	local best, bx, bz, ba = -1, 0, 0, 0
	for i = 0, 35 do
		for r = 34, 62, 14 do
			local a = i / 36 * 2 * pi
			local x, z = cos(a) * r, sin(a) * r
			local dx, dz = -sin(a + 0.35), cos(a + 0.35)
			local free = 99
			for _, p in land.pillows do
				for s = -36, 36, 9 do
					free = math.min(free, sqrt((p.x - x - dx * s) ^ 2 + (p.z - z - dz * s) ^ 2) - p.r)
				end
			end
			if math.min(free, 12) - r * 0.02 > best then
				best, bx, bz, ba = math.min(free, 12) - r * 0.02, x, z, a + 0.35
			end
		end
	end
	local q: Zip = { x = bx, z = bz, dx = -sin(ba), dz = cos(ba), up = 0, parts = {} }
	for i = 1, PIECES do
		for _, key in { "zip", "teeth", "under", "deepstars" } do
			local p = Make.copy(key .. i, C(0, -500, 0), parent)
			if p then
				p.CastShadow = key == "zip"
				if key == "deepstars" then
					p.Material = Enum.Material.Neon
				end
				table.insert(q.parts, {
					part = p,
					at = (i - (PIECES + 1) / 2) * LONG,
					off = p:GetAttribute("Offset") :: Vector3,
				})
			end
		end
	end
	local s = Make.copy("slider", C(0, -500, 0), parent)
	if s then
		table.insert(q.parts, { part = s, at = PIECES * LONG / 2 + 1, off = s:GetAttribute("Offset") :: Vector3 })
	end
	zip = q
end
local function drawZip(t: number, deep: number, moving: { BasePart }, to: { CFrame })
	local q = zip
	if not q then
		return
	end
	local k = math.clamp((deep - 2) * 7, 0, 1) * (1 - math.clamp((deep - 4) * 7, 0, 1))
	if k <= 0 then
		if q.up > 0 then
			q.up = 0
			for _, p in q.parts do
				p.part.CFrame = C(0, -500, 0)
			end
		end
		return
	end
	q.up = k
	local h = LONG / 2
	for _, p in q.parts do
		local x, z = q.x + q.dx * p.at, q.z + q.dz * p.at
		local a = V(x - q.dx * h, Ground.y(x - q.dx * h, z - q.dz * h, t), z - q.dz * h)
		local b = V(x + q.dx * h, Ground.y(x + q.dx * h, z + q.dz * h, t), z + q.dz * h)
		-- the quilt is puffed between its seams: the middle may stand higher than both ends
		local lift = math.max(0, Ground.y(x, z, t) - (a.Y + b.Y) / 2) * 0.7 - (1 - k) * 6
		table.insert(moving, p.part)
		table.insert(to, CFrame.lookAt(origin + (a + b) / 2 + V(0, lift, 0), origin + a + V(0, lift, 0)) * C(p.off))
	end
end

function Layers.prepare()
	zipShapes()
	Make.shape("plume", "felt", function(b)
		-- a down feather, its quill stuck in the cloth
		local line = Mesh.curve({ V(0, -1.4, 0), V(0.1, 2, 0), V(0.35, 6, 0), V(1.3, 10, 0), V(3.4, 12.6, 0) }, 7)
		local rings, tones = {}, {}
		for i = 6, #line do
			local k = (i - 6) / (#line - 6)
			local wide = (sin(math.clamp(k * 0.94 + 0.05, 0, 1) * pi) ^ 0.62) * 1.75 * (1 + 0.1 * (i % 2)) + 0.03
			local up = (line[math.min(i + 1, #line)] - line[math.max(i - 1, 1)]).Unit
			local side = V(0, 0, 1)
			local ring = {}
			for j = 1, 12 do
				local a = -(j - 0.5) / 12 * 2 * pi
				-- the two halves of the vane bend towards you a little
				local x = cos(a) * wide
				table.insert(
					ring,
					line[i] + side * x + up:Cross(side) * (sin(a) * 0.07 + 0.16 * x * x / 1.75) - up * abs(x) * 0.42
				)
			end
			table.insert(rings, ring)
			table.insert(tones, rgb(178, 196, 246):Lerp(rgb(255, 252, 244), math.clamp(k * 1.5, 0, 1)))
		end
		b:loft(rings, tones)
		b:tube(line, function(t)
			return 0.17 * (1 - t * 0.8)
		end, 6, rgb(255, 232, 196))
	end, 70, 2.6)
	Make.shape("daisies", "felt", function(b)
		for i = 0, 4 do
			local a, r = i * 2.4 + 0.5, 0.5 + (i * 0.618 % 1) * 1.7
			local x, z, high = cos(a) * r, sin(a) * r, 1.5 + (i * 0.38 % 1) * 1.5
			b:tube(
				Mesh.curve({ V(x * 0.8, -0.4, z * 0.8), V(x * 0.9, high * 0.6, z), V(x * 1.1, high, z * 1.1) }, 4),
				0.075,
				5,
				rgb(96, 150, 128)
			)
			local at = C(x * 1.1, high, z * 1.1) * A(0.5 * sin(a), a, 0.35)
			local tone = if i % 3 == 0
				then rgb(255, 168, 160)
				elseif i % 3 == 1 then rgb(255, 246, 230)
				else rgb(186, 196, 255)
			for p = 0, 6 do
				local w = p / 7 * 2 * pi
				b:blob(V(0.52, 0.14, 0.82), 1, at * A(0, w, 0) * C(0, 0.02, -0.52) * A(0.18, 0, 0), tone)
			end
			b:blob(V(0.5, 0.36, 0.5), 1, at * C(0, 0.07, 0), rgb(240, 176, 84))
		end
	end, 80, 1.2)
	Make.shape("yarn", "knit", function(b)
		b:blob(V(1.9, 1.9, 1.9), 2, nil, rgb(190, 190, 200))
		for i = 0, 17 do
			local turn = A(i * 1.13, i * 2.4, i * 0.7)
			local bend = 0.28 * sin(i * 1.9)
			local ring = {}
			for j = 0, 22 do
				local a = j / 22 * 2 * pi
				table.insert(ring, turn * V(cos(a) * sqrt(1 - bend * bend), bend, sin(a) * sqrt(1 - bend * bend)))
			end
			b:tube(ring, 0.085, 6, WHITE:Lerp(rgb(214, 208, 232), (i % 3) / 2))
		end
	end, 80, 0.5)
	Make.shape("needle", "wood", function(b)
		b:tube({ V(0, -2.4, 0), V(0, -2.1, 0), V(0, 2.2, 0) }, function(t)
			return if t < 0.1 then 0.01 else 0.07
		end, 9, rgb(238, 190, 128))
		b:blob(V(0.34, 0.34, 0.34), 2, C(0, 2.3, 0), rgb(214, 82, 92))
	end, 60, 2)
	Make.shape("grass", "knit", function(b)
		for i = 0, 10 do
			local a, r = i * 2.4, 0.25 + (i * 0.618 % 1) * 1.5
			local x, z = cos(a) * r, sin(a) * r
			local high = 2.4 + (i * 0.38 % 1) * 2.6
			local c = rgb(176, 132, 226):Lerp(rgb(110, 84, 190), (i * 0.27) % 1)
			b:tube(
				Mesh.curve({
					V(x, -0.5, z),
					V(x * 1.15, high * 0.5, z * 1.15),
					V(x * 1.7, high, z * 1.7),
					V(x * 2.4, high * 0.96, z * 2.4),
				}, 4),
				function(t)
					return 0.24 * (1 - t * 0.55)
				end,
				7,
				c
			)
			b:blob(V(0.6, 0.6, 0.6), 1, C(x * 2.4, high * 0.96, z * 2.4), rgb(236, 206, 255))
		end
	end, 80, 1.4)
	Make.shape("coat", "felt", function(b)
		local dark, lining = rgb(92, 48, 96), rgb(222, 120, 96)
		local rings = {}
		for i = 0, 12 do
			local k = i / 12
			local w = if k < 0.12 then 1.2 + k / 0.12 * 3.6 else 4.8 + k * 2.4
			local d = if k < 0.12 then 1.1 + k * 6 else 2.1 + k * 1.6
			local ring = {}
			for j = 1, 28 do
				local a = -j / 28 * 2 * pi
				local f = 1 + 0.07 * k * cos(a * 9)
				table.insert(ring, V(cos(a) * w * 0.5 * f, -k * 15, sin(a) * d * 0.5 * f))
			end
			table.insert(rings, ring)
		end
		b:loft(rings, dark, true, true)
		for _, s in { -1, 1 } do
			b:tube(
				Mesh.curve(
					{ V(s * 2.0, -1.4, 0), V(s * 3.4, -3.4, 0.1), V(s * 3.9, -6.4, 0.2), V(s * 4.0, -9.2, 0.1) },
					4
				),
				function(t)
					return 0.95 + t * 0.35
				end,
				14,
				dark:Lerp(rgb(70, 40, 90), 0.4)
			)
			b:tube({ V(s * 0.25, -1, -1.0), V(s * 0.75, -3.4, -1.35), V(s * 0.3, -6.2, -1.5) }, 0.32, 8, lining)
		end
		for i = 0, 3 do
			b:lathe(
				{ V2(0, 0), V2(0.3, 0), V2(0.32, 0.1), V2(0, 0.14) },
				12,
				C(0, -6.6 - i * 2, -1.62 - i * 0.12) * A(-pi / 2, 0, 0),
				rgb(250, 200, 96)
			)
		end
		-- the hanger, and its hook
		b:tube({ V(-2.6, -1.0, 0), V(0, 0.5, 0), V(2.6, -1.0, 0) }, 0.2, 8, rgb(196, 130, 90))
		local hook = { V(0, 0.4, 0), V(0, 1.4, 0) }
		for i = 0, 8 do
			local a = -pi / 2 + i / 8 * pi * 1.4
			table.insert(hook, V(cos(a) * 0.62, 2.0 + sin(a) * 0.62, 0))
		end
		b:tube(hook, 0.09, 6, rgb(220, 220, 236))
	end, 60, 3)
	Make.shape("curl", "knit", function(b)
		local line = {}
		for i = 0, 70 do
			local k = i / 70
			local w = k ^ 3 * 2.6
			local a = k * k * 26
			table.insert(line, V(sin(a) * w + sin(k * 5) * 1.5, 110 * (1 - k), cos(a) * w))
		end
		b:tube(line, 0.3, 7, WHITE)
	end)
	-- stuffing that came out, and the bricks somebody lost years ago
	Make.shape("tuft", "felt", function(b)
		for i = 0, 6 do
			local a, r = i * 2.4, 0.34 * i ^ 0.7
			local s = 1.5 - i * 0.11
			b:blob(
				V(s, s * 0.8, s),
				2,
				C(cos(a) * r, 0.42 + (i % 3) * 0.28, sin(a) * r),
				rgb(255, 250, 240):Lerp(rgb(214, 204, 224), (i % 3) * 0.3),
				Mesh.rough(0.1, 2.2, i)
			)
		end
		b:shade({ low = 0.7, high = 1.04, grain = 0.05, tint = rgb(120, 100, 160) })
	end, 80, 1)
	Make.shape("brick", "wood", function(b)
		b:box(V(2, 2, 2), 0.14, nil, rgb(244, 226, 196))
		for i, face in { A(0, 0, 0), A(0, pi / 2, 0), A(0, pi, 0), A(0, -pi / 2, 0), A(-pi / 2, 0, 0) } do
			for q = -1, 1, 2 do
				b:box(V(1.72, 0.12, 0.06), 0.02, face * C(0, q * 0.8, 1), rgb(236, 128, 104))
				b:box(V(0.12, 1.72, 0.06), 0.02, face * C(q * 0.8, 0, 1), rgb(236, 128, 104))
			end
			if i % 2 == 1 then
				b:blob(V(0.95, 0.95, 0.16), 2, face * C(0, 0, 1), rgb(96, 146, 190))
			else
				b:extrude(
					{ V2(-0.55, -0.45), V2(0.55, -0.45), V2(0, 0.55) },
					0.16,
					0.04,
					face * C(0, 0, 1),
					rgb(238, 182, 88)
				)
			end
		end
	end, 40, 1.6)
	Make.shape("spool", "wood", function(b)
		local w = rgb(224, 160, 110)
		b:lathe({
			V2(0, 0),
			V2(1, 0),
			V2(1.02, 0.16),
			V2(0.62, 0.3),
			V2(0.6, 1.7),
			V2(1.02, 1.84),
			V2(1, 2),
			V2(0.22, 2),
			V2(0.2, 1.86),
			V2(0, 1.86),
		}, 28, nil, w)
	end, 40, 1)
	Make.shape("reel", "knit", function(b)
		local prof = {}
		for i = 0, 20 do
			table.insert(prof, V2(0.86 + 0.035 * (i % 2) - ((i / 10 - 1) ^ 6) * 0.1, 0.28 + i / 20 * 1.44))
		end
		b:lathe(prof, 28, nil, rgb(255, 255, 255))
	end, 80, 0.5)
	Make.shape("pin", "paint", function(b)
		b:tube({ V(0, -4, 0), V(0, 10, 0), V(0, 24, 0) }, function(t)
			return 0.1 + t * 0.12
		end, 9, rgb(214, 220, 240))
	end)
	Make.shape("pinhead", "glow", function(b)
		b:blob(V(2.3, 2.3, 2.3), 2, C(0, 24.6, 0), rgb(255, 255, 255))
	end, 80, 1)
end

local BALLS = { rgb(255, 176, 160), rgb(255, 240, 214), rgb(150, 178, 246), rgb(236, 178, 98), rgb(202, 176, 244) }
function Layers.hide()
	for _, p in parts do
		p:Destroy()
	end
	bits, parts, places = {}, {}, {}
	if zip then
		for _, p in zip.parts do
			p.part:Destroy()
		end
		zip = nil
	end
end

function Layers.show(land: Land.Land, o: Vector3, parent: Instance)
	Layers.hide()
	origin = o
	local n = 0
	local function spot(near: number, far: number, room: number): (number, number)
		for _ = 1, 30 do
			n += 1
			local a = n * 2.39996 + land.a
			local r = near + (n * 0.618034 + land.b) % 1 * (far - near)
			local x, z = cos(a) * r, sin(a) * r
			local free = true
			for _, p in land.pillows do
				free = free and (p.x - x) ^ 2 + (p.z - z) ^ 2 > (p.r + room) ^ 2
			end
			local q = zip
			if q then
				local along = (x - q.x) * q.dx + (z - q.z) * q.dz
				local across = abs((x - q.x) * q.dz - (z - q.z) * q.dx)
				free = free and (abs(along) > PIECES * LONG / 2 + 5 or across > 7 + room)
			end
			if free then
				return x, z
			end
		end
		return near, 0
	end
	local function add(
		key: string,
		layer: number,
		last: number,
		x: number,
		z: number,
		size: number,
		deep: number,
		up: number,
		sway: number,
		turn: CFrame?,
		colour: Color3?
	): BasePart?
		local p = Make.copy(key, CFrame.identity, parent)
		if p then
			p.Size *= size
			if colour then
				p.Color = colour
			end
			local off = (p:GetAttribute("Offset") :: Vector3) * size
			table.insert(parts, p)
			p.CFrame = CFrame.new(0, -500, 0)
			table.insert(places, p.CFrame)
			table.insert(bits, {
				x = x,
				z = z,
				layer = layer,
				last = last,
				deep = deep,
				up = up,
				sway = sway,
				seed = n,
				turn = (turn or A(0, n, 0)) * CFrame.new(off),
				shy = 0,
				small = SMALL[key] == true,
				dark = true,
				wide = math.min(math.max(p.Size.X, p.Size.Z) * 0.5, 8),
			})
		end
		return p
	end
	layZip(land, parent)
	-- groves of feathers
	for g = 1, 5 do
		local gx, gz = spot(44, 112, 4)
		for i = 1, 4 do
			local a, r = i * 1.9 + g, 3 + i * 2.1
			local x, z = Land.pushed(land, gx + cos(a) * r, gz + sin(a) * r, 2)
			local size = 0.75 + ((i * 0.618 + g * 0.38) % 1) * 0.75
			n += 1
			add("plume", 1, if g > 3 then 2 else 1, x, z, size, 22, -0.3, 0.06, A(0, i * 1.7 + g, 0.12 * sin(n)))
		end
	end
	for i = 1, 30 do
		local x, z = spot(17, 126, 2)
		add("daisies", 1, 1, x, z, 0.9 + (n * 0.27 % 1) * 0.8, 7, 0, 0.07)
		if i % 2 == 0 then
			local px, pz = spot(20, 130, 3)
			local size = 0.62 + (n * 0.38 % 1) * 0.85
			add("pompom", 1, 2, px, pz, size, 9, size * 1.5, 0.03, nil, BALLS[i // 2 % #BALLS + 1])
		end
	end
	for i = 1, 5 do
		local x, z = spot(28, 118, 7)
		add("button", 1, 1, x, z, 3.4 + i % 3 * 0.7, 6, 0.5, 0, A(-pi / 2 + 0.05, 0, i), BALLS[i % #BALLS + 1])
	end
	-- balls of wool behind the hem, each with its needles
	for i = 1, 7 do
		local a = i / 7 * 2 * pi + land.b
		local x, z = cos(a) * 158, sin(a) * 158
		local size = 11 + (i * 0.618 % 1) * 9
		local turn = A(0.3, i * 1.3, 0.2)
		add("yarn", 1, 3, x, z, size, 70, 6, 0, turn, BALLS[i % #BALLS + 1])
		if i % 2 == 0 then
			add("needle", 1, 3, x, z, size, 70, 6, 0, turn * A(0.5, 0, 0.5))
			add("needle", 1, 3, x, z, size, 70, 6, 0, turn * A(-0.3, 0.4, -0.6))
		end
	end
	for _ = 1, 34 do
		local x, z = spot(14, 126, 3)
		add("grass", 2, 3, x, z, 0.8 + (n * 0.27 % 1) * 0.7, 9, 0, 0.09)
	end
	for i = 1, 6 do
		local x, z = spot(24, 118, 7)
		add(
			"button",
			2,
			4,
			x,
			z,
			3.2,
			6,
			0.5,
			0,
			A(-pi / 2 + 0.06, 0, i),
			if i % 2 == 0 then rgb(255, 170, 170) else nil
		)
	end
	for i = 1, 9 do
		local x, z = spot(26, 124, 8)
		local p = add("coat", 3, 4, x, z, 1.15 + (i % 3) * 0.3, -90, 27 + (i % 3) * 6, 0.06, A(0, i * 1.1, 0))
		if p then
			local q = add("thread", 3, 4, x, z, 1, -90, 30 + (i % 3) * 6, 0, A(0, 0, 0))
			if q then
				q.CastShadow = false
			end
		end
	end
	local LOOSE = { rgb(250, 236, 214), rgb(196, 170, 226), rgb(240, 160, 140), rgb(150, 180, 226) }
	for _ = 1, 22 do
		local x, z = spot(12, 128, 3)
		local p = add("curl", 4, 5, x, z, 0.8 + (n * 0.27 % 1) * 0.5, -120, 5 + (n * 0.38 % 1) * 9, 0.02)
		if p then
			p.Color = LOOSE[n % #LOOSE + 1]
			p.CastShadow = false
		end
	end
	for i = 1, 16 do
		local x, z = spot(15, 128, 3)
		add("tuft", 4, 6, x, z, 1.7 + (n * 0.38 % 1) * 2, 14, -0.3, 0.02)
		if i % 2 == 0 then
			local bx, bz = spot(30, 126, 7)
			local size = 2 + (i % 4) * 0.45
			add("brick", 4, 6, bx, bz, size, 24, size * 0.62, 0, A(0.24 * sin(i), i * 1.3, 0.3 * cos(i * 1.9)))
		end
	end
	local REELS = { rgb(226, 98, 78), rgb(238, 182, 88), rgb(92, 160, 150), rgb(150, 112, 206) }
	for i = 1, 7 do
		local a = i / 7 * 2 * pi + land.c
		local x, z = cos(a) * 146, sin(a) * 146
		local turn = A(0.12 * (i % 3 - 1), i * 2, 0.16 * (i % 2))
		add("spool", 4, 6, x, z, 11 + i % 3 * 3, 60, -2, 0, turn)
		add("reel", 4, 6, x, z, 11 + i % 3 * 3, 60, -2, 0, turn, REELS[i % 4 + 1])
	end
	for i = 1, 26 do
		local x, z = spot(16, 128, 3)
		local size = 0.55 + (n * 0.27 % 1) * 0.6
		local last = if i % 2 == 0 then 5 else 6
		local turn = A(0.16 * sin(n), n, 0.2 * cos(n * 1.7))
		add("pin", 5, last, x, z, size, 34, 0, 0, turn)
		local h = add(
			"pinhead",
			5,
			last,
			x,
			z,
			size,
			34,
			0,
			0,
			turn,
			if last == 6 then rgb(255, 120, 86) else rgb(255, 210, 120)
		)
		if h then
			h.CastShadow = false
			if i % 3 == 0 then
				Make.light(h, if last == 6 then rgb(255, 110, 80) else rgb(255, 200, 110), 1.4, 22)
			end
		end
	end
end

-- small things throw a shadow only near you, things under the cloth none: two thirds of the work, and nobody can see it
local function shadow(b: Bit, p: BasePart, d2: number, up: boolean)
	local want = up and (not b.small or d2 < (if b.dark then 60 else 52) ^ 2)
	if want ~= b.dark then
		b.dark = want
		if b.casts == nil then
			b.casts = p.CastShadow
		end
		p.CastShadow = want and b.casts == true
	end
end

local moving: { BasePart }, to: { CFrame } = {}, {}
local last, owed, turnOf = 0, 0, 0
function Layers.step(t: number, deep: number)
	-- whatever stands between the camera and you ducks under the cloth until you have gone by
	local dt = math.clamp(t - last, 0, 0.1)
	last = t
	local c = Players.LocalPlayer.Character
	local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	local eye = workspace.CurrentCamera.CFrame.Position - origin
	local ex, ez, wx, wz, long = eye.X, eye.Z, 0, 0, 0
	if root then
		wx, wz = root.Position.X - origin.X - ex, root.Position.Z - origin.Z - ez
		long = sqrt(wx * wx + wz * wz)
		if long > 45 or long < 1 then
			long = 0
		else
			wx, wz = wx / long, wz / long
		end
	end
	table.clear(moving)
	table.clear(to)
	-- the cloth itself moves 30 times a second (Look/Ground); what stands on it does not need more
	owed = math.min(owed + dt * 30 * #bits, #bits)
	dt = math.max(dt, 1 / 30)
	for _ = 1, floor(owed) do
		owed -= 1
		turnOf = turnOf % #bits + 1
		local i, b = turnOf, bits[turnOf]
		-- up with the wave of its layer, under with the first wave after its last
		local k = if b.layer == 1 then 1 else math.clamp((deep - (b.layer - 1)) * 9, 0, 1)
		local gone = math.clamp((deep - b.last) * 12, 0, 1)
		k = k * k * (3 - 2 * k) * (1 - gone * gone)
		shadow(b, parts[i], (b.x - eye.X) ^ 2 + (b.z - eye.Z) ^ 2, k > 0)
		if k > 0 then
			local want = 0
			if long > 0 then
				local x, z = b.x - ex, b.z - ez
				local along = x * wx + z * wz
				if along > -4 - b.wide and along < long - 1 and abs(x * wz - z * wx) < b.wide + 2 then
					want = 1
				end
			end
			b.shy += math.clamp(want - b.shy, -dt * 1.6, dt * 5)
			k *= 1 - b.shy * b.shy * (3 - 2 * b.shy)
			local w = sin(t * 0.8 + b.seed) * b.sway
			places[i] = CFrame.new(origin + V(b.x, Ground.y(b.x, b.z, t) + b.up - b.deep * (1 - k), b.z))
				* A(w, 0, w * 0.7)
				* b.turn
		elseif places[i].Y > -400 then
			places[i] = CFrame.new(0, -500, 0) -- once: nothing that is under the cloth costs anything
		else
			continue
		end
		table.insert(moving, parts[i])
		table.insert(to, places[i])
	end
	drawZip(t, deep, moving, to)
	if #moving > 0 then
		workspace:BulkMoveTo(moving, to, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Layers
