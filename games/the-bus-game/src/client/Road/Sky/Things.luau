--!strict
--!native
--[[ Things of the sky: the sea of clouds, single clouds, pieces of town that the storm has carried up, streets that hang in the
air, and the whale of cloud. Only shapes; where they are is in Sky/init. ]]
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local Homes = require(Kit.Homes)
local Tree = require(script.Parent.Parent.Parent.Kit.Tree)
local Green = require(script.Parent.Parent.Hill.Green)

type B = Carve.Builder
local Things = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos, clamp, noise = math.pi, math.sin, math.cos, math.clamp, math.noise
local tone = Homes.tone

local EARTH = { c(150, 108, 88), c(124, 88, 84), c(104, 76, 88), c(86, 66, 90) }
local GRASS = { c(150, 164, 82), c(166, 172, 88), c(136, 154, 80) }
local WHITE = Color3.new(1, 1, 1)
local TOP, SHADE = c(255, 238, 216), c(190, 160, 204)

local function ease(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
Things.ease = ease

-- ---------------------------------------------------------------- clouds
-- One tile of the sea of clouds. Its edges are the same on all tiles, so they fit in any order
Things.SEA = 300
function Things.sea(seed: number): B
	local b = Mesh.new()
	local L, n = Things.SEA, 46
	-- round heaps of three sizes, like cauliflower. Those near the edge are the same on every tile and go on in the next one
	local domes: { { number } } = {}
	local function sow(rng: Random, count: number, r0: number, r1: number, low: number, high: number, margin: number)
		for _ = 1, count do
			local r = rng:NextNumber(r0, r1)
			local reach = L / 2 - (if margin > 0 then r + margin else 0)
			local x, z, y = rng:NextNumber(-reach, reach), rng:NextNumber(-reach, reach), rng:NextNumber(low, high)
			for i = -1, 1 do
				for j = -1, 1 do
					if math.abs(x + i * L) < L / 2 + r and math.abs(z + j * L) < L / 2 + r then
						table.insert(domes, { x + i * L, z + j * L, r, y })
					end
				end
			end
		end
	end
	sow(Random.new(4), 26, 34, 58, -26, -8, 0)
	sow(Random.new(9), 46, 15, 26, -2, 12, 0)
	sow(Random.new(seed * 31), 10, 36, 56, -12, 12, 4)
	sow(Random.new(seed * 57), 16, 14, 24, 8, 26, 4)
	local function height(x: number, z: number): number
		local top = -6
		for _, d in domes do
			local q = (x - d[1]) ^ 2 + (z - d[2]) ^ 2
			if q < d[3] * d[3] then
				top = math.max(top, d[4] + math.sqrt(d[3] * d[3] - q) * 0.82)
			end
		end
		return top
	end
	local ids: { { number } } = {}
	for i = 0, n do
		ids[i] = {}
		for j = 0, n do
			local x, z = (i / n - 0.5) * L, (j / n - 0.5) * L
			local y = height(x, z)
			ids[i][j] = b:vert(v3(x, y, z), SHADE:Lerp(TOP, clamp((y - 2) / 40, 0, 1) ^ 0.75))
		end
	end
	for i = 0, n - 1 do
		for j = 0, n - 1 do
			Carve.face(b, ids[i][j], ids[i + 1][j], ids[i + 1][j + 1], ids[i][j + 1], Vector3.yAxis)
		end
	end
	return b
end

-- A heap of cloud with a flat foot, about 60 wide
function Things.cloud(seed: number): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	local n = 9
	for i = 1, n do
		local t = (i - 0.5) / n * 2 - 1
		local big = (1 - t * t) * 0.75 + 0.3
		local r = (13 + rng:NextNumber(0, 6)) * big
		b:blob(
			v3(r * 1.25, r * 1.05, r * 1.15) * 2 * 0.72,
			2,
			cf(t * 27, r * 0.42 + rng:NextNumber(0, 5) * big, rng:NextNumber(-8, 8)) * ang(0, rng:NextNumber(0, 6), 0),
			TOP,
			Mesh.rough(0.12, 1.7, seed + i)
		)
	end
	Carve.warp(b, function(p: Vector3): Vector3
		return if p.Y < 0 then v3(p.X, p.Y * 0.28, p.Z) else p
	end)
	b:paint(function(p: Vector3): Color3
		return SHADE:Lerp(TOP, clamp((p.Y + 3) / 20, 0, 1) ^ 0.75)
	end)
	return b
end

-- ---------------------------------------------------------------- ground that hangs in the air
export type Island = { rx: number, rz: number, deep: number, seed: number, flat: number }
-- Meadow on top (y = 0, level as far as `flat`), torn earth below with roots and stones in it
function Things.island(o: Island): B
	local b = Mesh.new()
	local seg, rows = 40, 7
	local function edge(a: number): number
		return 1
			+ noise(cos(a) * 1.6 + o.seed, sin(a) * 1.6, o.seed * 0.7) * 0.2
			+ noise(cos(a) * 5, sin(a) * 5, o.seed) * 0.05
	end
	local function round(j: number): number
		return j / seg * pi * 2
	end
	-- the meadow
	local ids: { { number } } = {}
	for i = 0, rows do
		ids[i] = {}
		local r = i / rows
		for j = 0, seg - 1 do
			local a = round(j)
			local x, z = cos(a) * r * o.rx * edge(a), sin(a) * r * o.rz * edge(a)
			local out = ease(o.flat, 1, r)
			local y = -out * 2.6 + noise(x * 0.05, z * 0.05, o.seed) * 1.3 * ease(o.flat, o.flat + 0.12, r) * (1 - out)
			local col = GRASS[(i * 3 + j // 5) % 3 + 1]
			ids[i][j] = b:vert(v3(x, y, z), tone(col, 0.92 + noise(x * 0.09, z * 0.09, 3) * 0.24))
		end
	end
	for i = 0, rows - 1 do
		for j = 0, seg - 1 do
			local q = (j + 1) % seg
			Carve.face(b, ids[i][j], ids[i + 1][j], ids[i + 1][q], ids[i][q], Vector3.yAxis)
		end
	end
	-- the grass hangs over the edge, then earth in layers, and it gets narrow in steps
	local steps = 7
	local last = {}
	for j = 0, seg - 1 do
		local a = round(j)
		last[j] = b:vert(v3(cos(a) * o.rx * edge(a), -2.6, sin(a) * o.rz * edge(a)), tone(GRASS[3], 0.8))
	end
	for i = 0, steps do
		local t = i / steps
		local row = {}
		for j = 0, seg - 1 do
			local a = round(j)
			local lump = noise(cos(a) * 3 + i, sin(a) * 3, o.seed + i * 0.6)
			local r = (1 - t) ^ 0.8 * (1.015 + lump * 0.24 * (0.3 + t))
			if i == 0 then
				r = 1.012
			end
			local y = -3.8 - t ^ 1.15 * o.deep + lump * o.deep * 0.12 * t
			local col = if i == 0 then tone(GRASS[3], 0.66) else EARTH[math.min((i + 1) // 2 + 1, 4)]
			row[j] =
				b:vert(v3(cos(a) * o.rx * edge(a) * r, y, sin(a) * o.rz * edge(a) * r), tone(col, 0.94 + lump * 0.3))
		end
		for j = 0, seg - 1 do
			local q = (j + 1) % seg
			local a = round(j)
			Carve.face(b, last[j], row[j], row[q], last[q], v3(cos(a), -0.35, sin(a)))
		end
		last = row
	end
	local rng = Random.new(o.seed)
	for i = 1, 9 do
		local a = rng:NextNumber(0, pi * 2)
		local t = rng:NextNumber(0.1, 0.55)
		local r = (1 - t) ^ 0.8
		local at = v3(cos(a) * o.rx * edge(a) * r, -4 - t * o.deep, sin(a) * o.rz * edge(a) * r)
		if i % 3 == 0 then
			local s = rng:NextNumber(3, 7)
			b:blob(v3(s, s * 0.8, s), 1, cf(at) * ang(a, a, 0), c(150, 140, 156), Mesh.rough(0.2, 1.5, i))
		else
			-- roots look for the ground they had
			local out = v3(cos(a), 0, sin(a))
			b:tube(
				Mesh.curve({
					at - out,
					at + out * 1.6 - v3(0, 2, 0),
					at + out * 1.1 - v3(0, 7, 0),
					at + out * 2.4 - v3(0, 12 + i, 0),
				}, 3),
				function(k: number): number
					return 0.6 * (1 - k) + 0.1
				end,
				5,
				c(126, 86, 70)
			)
		end
	end
	return b
end

-- seen from far: a trunk and a few round heaps of leaves
local function shrub(b: B, at: Vector3, col: Color3, k: number, seed: number)
	Tree.limb(b, { at - v3(0, 1, 0), at + v3(0.2, 3.4 * k, 0) }, 0.6 * k, 0.4 * k, c(146, 106, 92))
	local lumps: { Tree.Lump } = {}
	for i = 0, 3 do
		local a = i * 1.7 + seed
		local out = if i == 3 then 0 else 1.9 * k
		lumps[i + 1] = {
			at = at + v3(cos(a) * out, (5 + (if i == 3 then 2 else 0)) * k, sin(a) * out),
			size = v3(5, 4.4, 5) * k,
		}
	end
	Tree.crown(b, lumps, { col = col, seed = seed, leaf = 2.5 * k })
end

-- a small one with houses, trees and washing on it: a street corner of the town
function Things.quarter(seed: number, homes: number, size: number): (B, B)
	local rng = Random.new(seed)
	local b = Things.island({ rx = size, rz = size * 0.86, deep = size * 1.05, seed = seed, flat = 0.6 })
	local g = Mesh.new()
	local taken: { Vector3 } = {}
	local function spot(near: number, far: number, gap: number): Vector3?
		for _ = 1, 30 do
			local a, r = rng:NextNumber(0, pi * 2), rng:NextNumber(near, far) * size
			local p = v3(cos(a) * r, 0, sin(a) * r * 0.86)
			local free = true
			for _, q in taken do
				free = free and (p - q).Magnitude > gap
			end
			if free then
				table.insert(taken, p)
				return p
			end
		end
		return nil
	end
	for i = 1, homes do
		local p = if homes == 1 then Vector3.zero else spot(0.1, 0.55, 15)
		if p then
			if homes == 1 then
				table.insert(taken, p)
			end
			Green.cottage(
				b,
				g,
				cf(p) * ang(0, rng:NextNumber(0, 6), noise(i, seed * 0.37) * 0.06),
				1.15 + rng:NextNumber(0, 0.35),
				seed * 3 + i
			)
		end
	end
	for i = 1, homes + 2 do
		local p = spot(0.3, 0.78, 9)
		if p then
			local col = ({ c(150, 160, 84), c(204, 146, 88), c(124, 146, 88) })[i % 3 + 1]
			shrub(b, p, col, rng:NextNumber(0.9, 1.4), seed + i)
		end
	end
	return b, g
end

-- a house of the high street. Its front looks to +Z
function Things.alone(seed: number): (B, B)
	local rng = Random.new(seed)
	local walls = { c(240, 206, 150), c(206, 140, 120), c(170, 190, 180), c(232, 178, 120) }
	local roofs = { c(176, 82, 66), c(104, 84, 124), c(84, 104, 136) }
	local w = rng:NextNumber(13, 16)
	local b, g = Homes.house({
		w = w,
		d = 12,
		floors = if seed % 2 == 0 then { 8, 7.4 } else { 8.4, 7.4, 6.6 },
		wall = walls[seed % 4 + 1],
		roof = roofs[seed % 3 + 1],
		gable = seed % 2 == 1,
		seed = seed,
		timber = seed % 3 ~= 0,
		free = true,
	})
	return b, g
end

-- The big store of the town. The first stop of a trip stands on its flat roof. The origin is the middle of the roof; the street
-- crosses it along Z at x = Things.STORE.street, and there the low wall round the roof is open
Things.STORE = { x = 126, z = 118, high = 86, street = -96 }
function Things.store(): (B, B)
	local b, g = Mesh.new(), Mesh.new()
	local S = Things.STORE
	local BRICK, TRIM = c(192, 116, 98), c(246, 226, 196)
	b:box(v3(S.x * 2, S.high, S.z * 2), 1.2, cf(0, -S.high / 2, 0), BRICK)
	for i = 0, 4 do
		local y = -2 - i * 20
		local out = if i == 0 then 5 else 2
		b:box(v3(S.x * 2 + out, if i == 0 then 3.4 else 1.4, S.z * 2 + out), 0.4, cf(0, y, 0), tone(TRIM, 1 - i * 0.05))
	end
	-- the low wall round the roof
	for _, e in { -1, 1 } do
		b:box(v3(2.4, 3.2, S.z * 2), 0.4, cf(e * (S.x - 0.6), 1.2, 0), TRIM)
		local open = 21
		local left, right = S.street - open + S.x, S.x - (S.street + open)
		b:box(v3(left, 3.2, 2.4), 0.4, cf(-S.x + left / 2, 1.2, e * (S.z - 0.6)), TRIM)
		b:box(v3(right, 3.2, 2.4), 0.4, cf(S.x - right / 2, 1.2, e * (S.z - 0.6)), TRIM)
	end
	-- four floors of tall windows. Somebody has left the light on in most of them
	local function wall(from: Vector3, along: Vector3, out: Vector3, long: number, seed: number)
		local n = math.floor(long / 21)
		for floor = 0, 3 do
			for i = 1, n do
				local at = from + along * ((i - 0.5) / n * long) + v3(0, -13 - floor * 20, 0)
				local face = CFrame.lookAt(at, at - out)
				b:box(v3(11, 14.4, 0.9), 0.2, face, TRIM)
				local lit = noise(i * 1.7 + seed, floor * 2.3) > -0.22
				local pane = if lit then g else b
				for _, s in { -1, 1 } do
					pane:box(v3(4.4, 12.2, 1.3), 0.1, face * cf(s * 2.45, 0, 0), if lit then WHITE else c(72, 78, 122))
				end
			end
		end
	end
	wall(v3(-S.x, 0, S.z), Vector3.xAxis, Vector3.zAxis, S.x * 2, 1)
	wall(v3(-S.x, 0, -S.z), Vector3.xAxis, -Vector3.zAxis, S.x * 2, 5)
	wall(v3(-S.x, 0, -S.z), Vector3.zAxis, -Vector3.xAxis, S.z * 2, 9)
	-- on the roof, behind the lawn: chimneys and the water tank on its legs
	for i, at in { v3(96, 0, -84), v3(108, 0, -60), v3(104, 0, 78) } do
		b:box(v3(7, 17, 7), 0.6, cf(at + v3(0, 8.5, 0)), tone(BRICK, 0.9))
		b:box(v3(8.6, 2, 8.6), 0.4, cf(at + v3(0, 17.4, 0)), TRIM)
		b:lathe({ v2(1.7, 18), v2(1.4, 22), v2(0, 22) }, 10, cf(at), tone(c(214, 128, 88), 1 - i * 0.05))
	end
	local tank = v3(94, 0, 40)
	for _, x in { -6, 6 } do
		for _, z in { -6, 6 } do
			b:tube({ tank + v3(x, 0, z), tank + v3(x * 0.85, 17, z * 0.85) }, 0.7, 6, c(110, 80, 80))
		end
	end
	b:lathe(
		{ v2(0, 16), v2(9.4, 16), v2(9.8, 30), v2(10.6, 30.4), v2(0, 38) },
		18,
		cf(tank),
		{ c(150, 104, 84), c(168, 118, 90), c(182, 130, 96), c(104, 84, 124), c(120, 96, 140) }
	)
	return b, g
end

-- ---------------------------------------------------------------- streets
Things.TILE = 16
-- what is under a piece of street: earth and broken pipes. Closed below, so that it is a thing and not a carpet
function Things.under(seed: number): B
	local b = Mesh.new()
	local rows, cols = 4, 10
	local L = Things.TILE + 0.6
	local ids: { { number } } = {}
	for i = 0, rows do
		ids[i] = {}
		for j = 0, cols do
			local u = j / cols * 2 - 1
			local z = (i / rows - 0.5) * L
			-- the seams of all tiles are the same
			local own = sin(i / rows * pi)
			local lump = noise(u * 2.2, i * 0.8, seed * 3.1) * 5 * own + noise(u * 4, 0.5, 9) * 2.4
			local y = -2.7 - (1 - u * u) ^ 0.7 * (7.5 + lump)
			ids[i][j] = b:vert(
				v3(u * 15.7, y, z),
				tone(EARTH[if math.abs(u) > 0.8 then 1 elseif math.abs(u) > 0.45 then 2 else 3], 0.95 + lump * 0.05)
			)
		end
	end
	for i = 0, rows - 1 do
		for j = 0, cols - 1 do
			Carve.face(b, ids[i][j], ids[i + 1][j], ids[i + 1][j + 1], ids[i][j + 1], -Vector3.yAxis)
		end
	end
	return b
end

-- a street that has come apart: slabs of cobbles with sky between them. `gone`: how much of it is missing
function Things.loose(seed: number, gone: number): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	local L = Things.TILE
	for i = 0, 2 do
		local x = -15
		while x < 14 do
			local w = math.min(rng:NextNumber(5, 8.5), 15.2 - x)
			if rng:NextNumber() > gone and w > 2 then
				local size = v3(w - 0.5, rng:NextNumber(1.6, 2.6), L / 3 - 0.5)
				local at = cf(x + w / 2, -1.62 - size.Y / 2 - rng:NextNumber(0, 0.22), (i - 1) * L / 3)
					* ang(rng:NextNumber(-0.035, 0.035), rng:NextNumber(-0.06, 0.06), rng:NextNumber(-0.035, 0.035))
				local k = rng:NextNumber(0.86, 1.06)
				b:box(size, 0.3, at, tone(c(206, 188, 184), k))
				b:blob(
					v3(size.X * 0.84, 3.4, size.Z * 0.84),
					1,
					at * cf(0, -size.Y / 2, 0),
					tone(EARTH[2], k),
					Mesh.rough(0.25, 1.6, seed + i + x)
				)
			end
			x += w
		end
	end
	return b
end

-- where the street tears off
function Things.torn(seed: number): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	for i = 0, 6 do
		local x = -13.4 + i * 4.45
		local long = rng:NextNumber(1.5, 6)
		b:box(
			v3(4.3, 1.8, long + 2),
			0.3,
			cf(x, -2.55, -long / 2 + 1) * ang(-rng:NextNumber(0.01, 0.05), rng:NextNumber(-0.05, 0.05), 0),
			tone(c(196, 178, 176), rng:NextNumber(0.86, 1.06))
		)
		b:blob(
			v3(4.8, 7 + rng:NextNumber(0, 4), 4),
			1,
			cf(x, -6.4, 1),
			EARTH[i % 3 + 1],
			Mesh.rough(0.25, 1.5, seed + i)
		)
	end
	-- a broken water pipe: it still drips
	b:tube({ v3(6, -5.2, 3), v3(6, -5.2, -4.4) }, 0.7, 10, c(96, 104, 126))
	b:tube({ v3(6, -5.2, -4), v3(6, -5.2, -4.8) }, 0.92, 10, c(120, 128, 148))
	return b
end

-- the ground such a house stood on, when it came up alone
function Things.root(seed: number): B
	local b = Things.island({ rx = 14, rz = 13, deep = 21, seed = seed + 0.5, flat = 0.75 })
	shrub(b, v3(9.6, 0, 6.4), c(150, 160, 86), 0.62, seed)
	return b
end

function Things.birds(): B
	local b = Mesh.new()
	for i = -4, 4 do
		local at = v3(i * 5.5, sin(i * 2.2) * 1.5, math.abs(i) * 5)
		for _, s in { -1, 1 } do
			local col = c(92, 70, 112)
			local p, q, r =
				b:vert(at + v3(0, 0, -0.8), col), b:vert(at + v3(0, 0, 0.8), col), b:vert(at + v3(s * 3, 1.3, 0.7), col)
			b:tri(p, q, r)
			b:tri(q, p, r)
		end
	end
	return b
end

-- ---------------------------------------------------------------- the whale
-- Made of the same cloud as everything here. Body, eyelid and one fin; it swims towards -Z, its eye looks to -X
function Things.whale(): (B, B, B, B)
	local body, fin, tail, lid = Mesh.new(), Mesh.new(), Mesh.new(), Mesh.new()
	local rings = {}
	local n = 18
	for i = 0, n do
		local t = i / n
		local r = math.max(0.03, sin(clamp(t * 1.12 + 0.05, 0, 1) ^ 0.62 * pi)) ^ 0.72
		r *= 1 - 0.25 * t
		local y = -6 * (1 - t) + 14 * t * t
		rings[i + 1] = Mesh.ring(cf(0, y, 78 - 150 * (1 - t)) * ang(0, pi, 0), 46 * r, 40 * r * (1 - 0.2 * t), 22, 2.2)
	end
	body:loft(rings, TOP)
	Carve.warp(body, function(p: Vector3): Vector3
		-- grooves under the chin
		if p.Y < -4 and p.Z < 10 then
			return p + v3(0, sin(p.X * 1.1) * 0.8, 0)
		end
		return p * (1 + noise(p.X * 0.06, p.Y * 0.06, p.Z * 0.05) * 0.06)
	end)
	body:paint(function(p: Vector3): Color3
		local k = clamp((p.Y + 16) / 34, 0, 1)
		return c(188, 166, 208):Lerp(c(255, 232, 220), k)
	end)
	for i = 1, 12 do
		-- it is made of cloud: heaps on its back
		local z = -52 + i * 9.6
		body:blob(
			v3(17, 9, 15),
			2,
			cf(sin(i * 2.4) * 8, 13 + sin(i * 1.7) * 2 - math.abs(z) * 0.04, z),
			c(255, 236, 224),
			Mesh.rough(0.12, 1.6, i)
		)
	end
	local f = {}
	for i = 0, 8 do
		local t = i / 8
		f[i + 1] = Mesh.ring(
			cf(0, -t * 9, t * t * 16) * ang(0, 0, 0) * cf(-t * 34, 0, 0) * ang(0, pi / 2, 0),
			15 * (1 - t * 0.75),
			4 * (1 - t * 0.8),
			10,
			2
		)
	end
	fin:loft(f, c(226, 204, 226))
	local out = {}
	for i = 0, 20 do
		local t = i / 20 * 2 - 1
		out[i + 1] = v2(t * 32, 11 - 15 * math.abs(t) ^ 1.5)
	end
	for i = 0, 12 do
		local t = 1 - i / 6
		table.insert(out, v2(t * 27, -5 + 12 * (1 - math.abs(t)) ^ 1.3 - 3))
	end
	tail:extrude(out, 4, 1.4, ang(pi / 2, 0, 0), c(244, 220, 222))
	lid:blob(v3(2, 5.6, 6.4), 2, CFrame.identity, c(232, 210, 224))
	return body, fin, tail, lid
end

return Things
