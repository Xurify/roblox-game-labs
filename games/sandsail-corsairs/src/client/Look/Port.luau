--!strict
-- Port: Driftport. Timber terraces on stilts, six stalls with their own silhouettes, bunting and lanterns,
-- and the corsair town that hangs off the fallen colossus on scaffolds and rope bridges.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Ink = require(script.Parent.Ink)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Dunes = require(ReplicatedStorage.Shared.Sim.Dunes)

local Port = {}
local V, C, K = Vector3.new, Color3.fromRGB, Ink.C
type B = Ink.Builder
local V2 = Vector2.new

local PLANK = { C(224, 178, 140), C(210, 160, 126), C(234, 192, 152), C(198, 146, 120), C(218, 170, 134) }

-- Pieces ---------------------------------------------------------------------------------------------
local function planks(b: B, len: number, wide: number, pw: number, seed: number, thick: number?)
	local n = math.floor(wide / pw + 0.5)
	local th = thick or 0.5
	local rng = Random.new(seed)
	b:box(V(len, 0.2, wide), 0, CFrame.new(0, -th - 0.1, 0), C(92, 48, 68))
	for i = 1, n do
		local z = -wide / 2 + (i - 0.5) * pw
		local x = -len / 2
		while x < len / 2 - 0.1 do
			local l = math.min(rng:NextNumber(len * 0.3, len * 0.7), len / 2 - x)
			if len / 2 - (x + l) < len * 0.16 then
				l = len / 2 - x
			end
			b:box(
				V(l - 0.1, th, pw - 0.16),
				0.07,
				CFrame.new(x + l / 2, -th / 2 + rng:NextNumber(-0.05, 0), z),
				PLANK[rng:NextInteger(1, #PLANK)]
			)
			x += l
		end
	end
end

local function deckTile(len: number, wide: number, pw: number, seed: number): () -> MeshPart?
	return function()
		local b = Mesh.new()
		planks(b, len, wide, pw, seed)
		return Ink.done(b, { line = 0, smooth = 0, low = 1, high = 1, name = "Planks", flat = true })
	end
end

local function rail(b: B, a: Vector3, e: Vector3, posts: number, h: number)
	local prev: Vector3? = nil
	for i = 0, posts do
		local p = a:Lerp(e, i / posts)
		b:box(V(0.7, h + 0.6, 0.7), 0.12, CFrame.new(p + V(0, h / 2, 0)), K.woodDark)
		b:blob(V(0.55, 0.5, 0.55), 1, CFrame.new(p + V(0, h + 0.6, 0)), K.saffron)
		if prev then
			Ink.rope(b, prev + V(0, h - 0.3, 0), p + V(0, h - 0.3, 0), 0.7, 0.16)
			Ink.rope(b, prev + V(0, h * 0.5, 0), p + V(0, h * 0.5, 0), 0.6, 0.12)
		end
		prev = p
	end
end

local function railing(len: number): () -> MeshPart?
	return function()
		local b = Mesh.new()
		rail(b, V(-len / 2, 0, 0), V(len / 2, 0, 0), math.max(1, math.floor(len / 7)), 3)
		return Ink.done(b, { line = 0.09, name = "Rail" })
	end
end

local function skirt(): MeshPart?
	local b = Mesh.new()
	b:box(V(24, 1.6, 0.9), 0.15, CFrame.new(0, -1.3, 0), K.woodDark)
	for _, x in { -9, 9 } do
		Ink.pole(b, V(x, 0.2, -0.4), V(x + 0.6, -20, -1.4), 0.9, 1.2, K.wood)
	end
	Ink.beam(b, V(-9, -3, -0.7), V(9, -13, -1.2), 0.5, 0.8, K.woodDark)
	Ink.beam(b, V(9, -3, -0.7), V(-9, -13, -1.2), 0.5, 0.8, K.woodDark)
	return Ink.done(b, { line = 0.12, name = "Skirt" })
end

local function lamp(): MeshPart?
	local b = Mesh.new()
	b:box(V(1.4, 1, 1.4), 0.2, CFrame.new(0, 0.4, 0), K.woodDark)
	Ink.pole(b, V(0, 0, 0), V(0.2, 11, 0), 0.34, 0.24, K.wood)
	b:tube(Mesh.curve({ V(0.1, 9.6, 0), V(0.7, 11.6, 0), V(2.2, 12, 0), V(3.1, 11, 0) }, 4), 0.18, 6, K.iron)
	Ink.lantern(b, V(3.1, 8.9, 0), 1.35)
	b:extrude(
		{ V2(-1.6, 0), V2(-0.4, -1.2), V2(-1.6, -2.4), V2(1.2, -2.4), V2(1.2, 0) },
		0.1,
		0.02,
		CFrame.new(-1.4, 9.4, 0),
		K.coral
	)
	return Ink.done(b, { line = 0.1, name = "Lamp" })
end

local function cargo(kind: number): () -> MeshPart?
	return function()
		local b = Mesh.new()
		if kind == 1 then
			Ink.crate(b, CFrame.new(0, 2, 0), V(4, 4, 4))
			Ink.crate(b, CFrame.new(4.4, 1.5, 0.6) * CFrame.Angles(0, 0.3, 0), V(3, 3, 3), K.wood)
			Ink.crate(b, CFrame.new(0.5, 5.2, 0.2) * CFrame.Angles(0, 0.5, 0), V(2.4, 2.4, 2.4), K.saffron)
			Ink.barrel(b, CFrame.new(-3.6, 0, 1.2), 1.4, 3.6)
			Ink.barrel(b, CFrame.new(-3, 0, -2), 1.3, 3.4, K.coral)
		elseif kind == 2 then
			-- sacks, a rolled carpet and clay jars
			for i, s in { { 0, 0 }, { 2.6, 0.8 }, { 1.2, 2.4 } } do
				b:blob(
					V(2, 1.7, 1.7),
					2,
					CFrame.new(s[1], 1, s[2]) * CFrame.Angles(0, i, 0),
					K.bone,
					Mesh.rough(0.1, 1, i)
				)
				b:blob(V(0.5, 0.5, 0.5), 1, CFrame.new(s[1], 2.7, s[2]), K.rope)
			end
			b:blob(V(1.9, 1.6, 1.6), 2, CFrame.new(1.2, 3.4, 1), K.cream, Mesh.rough(0.1, 1, 9))
			b:lathe(
				{ V2(0, 0), V2(1, 0), V2(1.5, 1.4), V2(0.7, 2.8), V2(0.95, 3.2), V2(0, 3.1) },
				12,
				CFrame.new(-3, 0, 0),
				K.teal
			)
			b:lathe(
				{ V2(0, 0), V2(0.8, 0), V2(1.2, 1), V2(0.55, 2.2), V2(0.75, 2.5), V2(0, 2.4) },
				12,
				CFrame.new(-4, 0, 2.4),
				K.coral
			)
			b:tube({ V(-5, 0.8, -2.4), V(0, 0.8, -3), V(4.6, 0.8, -2.6) }, 0.9, 10, K.indigo)
		else
			-- spare cannon on a trestle, shot pile
			Ink.beam(b, V(-3, 0.4, -1), V(3, 0.4, -1), 0.8, 0.8, K.wood)
			Ink.beam(b, V(-3, 0.4, 1), V(3, 0.4, 1), 0.8, 0.8, K.wood)
			b:lathe({
				V2(0, -4),
				V2(1, -3.8),
				V2(1.15, -3),
				V2(0.9, 2.6),
				V2(1.15, 2.8),
				V2(1.15, 3.6),
				V2(0.6, 3.6),
				V2(0.55, 2.4),
				V2(0, 2.4),
			}, 12, CFrame.new(0, 1.7, 0) * CFrame.Angles(0, 0, math.rad(90)), K.iron)
			for i, p in
				{
					V(5, 0.7, -1.4),
					V(5, 0.7, 0),
					V(5, 0.7, 1.4),
					V(6.2, 0.7, -0.7),
					V(6.2, 0.7, 0.7),
					V(5.4, 1.8, -0.7),
					V(5.4, 1.8, 0.7),
				}
			do
				b:blob(V(0.7, 0.7, 0.7), 2, CFrame.new(p), if i == 6 then K.brass else K.iron)
			end
		end
		return Ink.done(b, { line = 0.1, name = "Cargo" })
	end
end

local function strand(len: number, count: number): () -> MeshPart?
	return function()
		local b = Mesh.new()
		Ink.bunting(
			b,
			V(-len / 2, 0, 0),
			V(len / 2, 0, 0),
			len * 0.07,
			count,
			2,
			{ K.coral, K.cream, K.teal, K.saffron, K.indigo }
		)
		return Ink.done(b, { line = 0, name = "Bunting", flat = true })
	end
end

local function mast(): MeshPart?
	local b = Mesh.new()
	b:lathe({ V2(0, 0), V2(2, 0), V2(1.7, 1.2), V2(0, 1.2) }, 10, nil, K.stoneShade)
	Ink.pole(b, V(0, 0, 0), V(0, 34, 0), 0.7, 0.36, K.wood)
	b:blob(V(0.9, 1.1, 0.9), 2, CFrame.new(0, 34.6, 0), K.saffron)
	for _, y in { 8, 18, 27 } do
		b:lathe({ V2(0.55, y - 0.4), V2(0.95, y - 0.35), V2(0.95, y + 0.35), V2(0.5, y + 0.4) }, 10, nil, K.brass)
	end
	return Ink.done(b, { line = 0.11, name = "Mast" })
end

-- A long swallow-tailed pennant, modelled mid-ripple; it swings from its left edge at runtime.
local function pennant(c1: Color3, c2: Color3): () -> MeshPart?
	return function()
		local b = Mesh.new()
		for side = 0, 1 do
			local prev: { number }? = nil
			for i = 0, 14 do
				local t = i / 14
				local x = t * 15
				local z = math.sin(t * 7) * 0.9 * t + side * 0.08
				local h = 2.6 * (1 - 0.35 * t)
				local notch = if t > 0.8 then (t - 0.8) / 0.2 * 1.5 else 0
				local cur = {
					b:vert(V(x, h - 0.3 * t, z), c1),
					b:vert(V(x - notch, 0.5 - 0.3 * t, z), c1),
					b:vert(V(x - notch, 0.5 - 0.3 * t, z), c2),
					b:vert(V(x, -h - 0.3 * t, z), c2),
				}
				if prev then
					for _, k in { 1, 3 } do
						if side == 1 then
							b:quad(prev[k], prev[k + 1], cur[k + 1], cur[k])
						else
							b:quad(prev[k], cur[k], cur[k + 1], prev[k + 1])
						end
					end
				end
				prev = cur
			end
		end
		return Ink.done(b, { line = 0.1, name = "Pennant", flat = true })
	end
end

-- Stalls -------------------------------------------------------------------------------------------
local function posts(b: B, w: number, d: number, hf: number, hb: number)
	for _, sx in { -1, 1 } do
		Ink.pole(b, V(sx * w / 2, -0.2, -d / 2), V(sx * w / 2, hf, -d / 2), 0.5, 0.42, K.wood)
		Ink.pole(b, V(sx * w / 2, -0.2, d / 2), V(sx * w / 2, hb, d / 2), 0.55, 0.45, K.wood)
	end
end

local function counter(b: B, w: number, z: number, col: Color3)
	for i = 0, math.floor(w / 2) - 1 do
		b:box(
			V(1.86, 3.2, 0.6),
			0.1,
			CFrame.new(-w / 2 + 1 + i * 2, 1.7, z),
			if i % 2 == 0 then col else col:Lerp(K.plum, 0.2)
		)
	end
	b:box(V(w + 1, 0.5, 2.2), 0.12, CFrame.new(0, 3.5, z), K.woodPale)
end

local function wall(b: B, w: number, h: number, z: number, col: Color3)
	for i = 0, math.floor(w / 2.4) - 1 do
		local hh = h + math.sin(i * 2.3) * 0.5
		b:box(
			V(2.3, hh, 0.5),
			0.08,
			CFrame.new(-w / 2 + 1.2 + i * 2.4, hh / 2, z),
			if i % 3 == 1 then col:Lerp(K.plum, 0.22) else col
		)
	end
end

local FORMS: { [string]: (b: B, s: Layout.Stall) -> () } = {
	Shipwright = function(b, s)
		local w, h, d = s.size.X, s.size.Y, s.size.Z
		posts(b, w, d, h, h + 3)
		wall(b, w, h * 0.7, d / 2, K.wood)
		Ink.awning(
			b,
			V(-w / 2 - 1, h + 3.6, d / 2 + 1),
			V(w / 2 + 1, h + 3.6, d / 2 + 1),
			V(w / 2 + 2, h - 0.6, -d / 2 - 4),
			V(-w / 2 - 2, h - 0.6, -d / 2 - 4),
			1.4,
			9,
			s.roof,
			s.roof2,
			1.6
		)
		counter(b, 12, -d / 2 + 2, K.coral)
		-- a walker leg hangs from the crane, half painted
		Ink.pole(b, V(w / 2 + 3, 0, -d / 2), V(w / 2 + 3, h + 9, -d / 2), 0.7, 0.5, K.woodDark)
		Ink.beam(b, V(w / 2 + 6, h + 8, -d / 2), V(w / 2 - 12, h + 8, -d / 2 - 2), 0.8, 1, K.wood)
		b:tube(
			Mesh.curve(
				{ V(8, h + 6, -d / 2 - 6), V(12, h + 2, -d / 2 - 7), V(13.5, h - 6, -d / 2 - 7), V(11, 1, -d / 2 - 7) },
				5
			),
			function(t: number)
				return 1.5 - t * 1.1
			end,
			9,
			K.saffron
		)
		b:blob(V(1.7, 1.7, 1.7), 2, CFrame.new(13, h, -d / 2 - 7), K.iron)
		for i = 0, 3 do
			b:tube(
				Mesh.curve({ V(-10 + i * 3.4, 1, 2), V(-12 + i * 3.4, 5, 4), V(-10 + i * 3.4, 9, 5) }, 5),
				0.35,
				6,
				K.woodPale
			)
		end
		Ink.barrel(b, CFrame.new(-w / 2 + 3, 0, -d / 2 - 1.5), 1.5, 3.8, K.indigo)
	end,
	["Drifting Merchant"] = function(b, s)
		-- a round striped pavilion
		local r, h = 9, 11
		local n = 20
		for seg = 0, n - 1 do
			local a0, a1 = seg / n * math.pi * 2, (seg + 1) / n * math.pi * 2
			local col = if math.floor(seg / 2) % 2 == 0 then s.roof else s.roof2
			local prof = {
				{ 0.01, h + 9 },
				{ r * 0.32, h + 4.6 },
				{ r * 0.75, h + 1.2 },
				{ r * 1.16, h - 0.4 },
				{ r * 1.14, h - 2 },
			}
			local prev: { number }? = nil
			for i, p in prof do
				local drop = if i == 5 and seg % 2 == 0 then 0.8 else 0
				local cur = {
					b:vert(V(math.cos(a0) * p[1], p[2] - drop, math.sin(a0) * p[1]), col),
					b:vert(
						V(math.cos(a1) * p[1], p[2] - (if i == 5 and seg % 2 == 1 then 0.8 else 0), math.sin(a1) * p[1]),
						col
					),
				}
				if prev then
					b:quad(prev[1], cur[1], cur[2], prev[2])
				end
				prev = cur
			end
		end
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2 + 0.52
			Ink.pole(
				b,
				V(math.cos(a) * r, 0, math.sin(a) * r),
				V(math.cos(a) * r, h - 0.6, math.sin(a) * r),
				0.4,
				0.34,
				K.brass
			)
		end
		b:lathe({ V2(0, 0), V2(r * 0.8, 0), V2(r * 0.8, 0.8), V2(0, 0.8) }, 16, nil, K.indigo)
		counter(b, 8, -5.4, K.teal)
		b:lathe(
			{ V2(0, 0), V2(1, 0), V2(1.5, 1.4), V2(0.7, 2.8), V2(0, 3.2) },
			12,
			CFrame.new(-3, 3.7, -5.4) * CFrame.new(0, 0, 0),
			K.coral
		)
		b:blob(V(1.1, 1.1, 1.1), 2, CFrame.new(2, 4.8, -5.4), C(150, 230, 224))
		b:blob(V(0.8, 1.2, 0.8), 2, CFrame.new(0, h + 9.4, 0), K.saffron)
		Ink.lantern(b, V(0, h - 4.4, -7.4), 1.3)
	end,
	["Trading Post"] = function(b, s)
		local w, h, d = s.size.X, s.size.Y, s.size.Z
		posts(b, w, d, h + 2, h - 1)
		wall(b, w, h * 0.8, d / 2, K.woodPale)
		Ink.awning(
			b,
			V(-w / 2 - 1, h, d / 2 + 1),
			V(w / 2 + 1, h, d / 2 + 1),
			V(w / 2 + 1.4, h + 1.6, -d / 2 - 3),
			V(-w / 2 - 1.4, h + 1.6, -d / 2 - 3),
			2.2,
			7,
			s.roof,
			s.roof2,
			1.8
		)
		counter(b, w - 2, -d / 2 + 1, K.saffron)
		-- balance scales
		Ink.pole(b, V(0, 3.6, -d / 2 + 1), V(0, 8, -d / 2 + 1), 0.24, 0.2, K.brass)
		Ink.beam(b, V(-3, 8.3, -d / 2 + 1), V(3, 7.6, -d / 2 + 1), 0.3, 0.3, K.brass)
		for _, k in { { -3, 5.7 }, { 3, 5 } } do
			b:lathe({ V2(0, 0), V2(1, 0.2), V2(1.2, 0.6), V2(0, 0.5) }, 10, CFrame.new(k[1], k[2], -d / 2 + 1), K.brass)
			Ink.rope(b, V(k[1] - 1, k[2] + 0.5, -d / 2 + 1), V(k[1], k[2] + 2.4, -d / 2 + 1), 0, 0.06)
			Ink.rope(b, V(k[1] + 1, k[2] + 0.5, -d / 2 + 1), V(k[1], k[2] + 2.4, -d / 2 + 1), 0, 0.06)
		end
		Ink.crate(b, CFrame.new(w / 2 + 3, 1.6, -4), V(3.2, 3.2, 3.2))
		Ink.crate(b, CFrame.new(w / 2 + 2.6, 4.4, -4.2) * CFrame.Angles(0, 0.4, 0), V(2.4, 2.4, 2.4), K.teal)
		Ink.crate(b, CFrame.new(-w / 2 - 3, 1.6, -3), V(3.2, 3.2, 3.2), K.wood)
	end,
	Refinery = function(b, s)
		-- kiln dome, bent chimney and glowing glass
		b:lathe({
			V2(0, 0),
			V2(9.6, 0),
			V2(9.8, 1.4),
			V2(9, 1.6),
			V2(8.8, 6),
			V2(7, 10.4),
			V2(3.6, 13.2),
			V2(2.6, 13.6),
			V2(0, 13.6),
		}, 20, CFrame.new(-2, 0, 0), C(222, 128, 98))
		for _, y in { 4, 8.4 } do
			b:lathe({
				V2(8.7 - (y - 4) * 0.32, y - 0.3),
				V2(9.5 - (y - 4) * 0.32, y - 0.2),
				V2(9.4 - (y - 4) * 0.36, y + 0.4),
				V2(8.5 - (y - 4) * 0.36, y + 0.5),
			}, 20, CFrame.new(-2, 0, 0), K.iron)
		end
		b:tube(Mesh.curve({ V(-2, 12, 0), V(-2, 18, 0), V(0, 21, 0), V(1, 26, 0) }, 5), 1.7, 10, K.plum)
		b:lathe({ V2(1.2, 0), V2(2.4, 0), V2(2.4, 1.2), V2(1.2, 1.2) }, 12, CFrame.new(1.05, 25.6, 0), K.brass)
		b:blob(V(3.4, 3.6, 1.6), 2, CFrame.new(-2, 3, -8.2), K.ink)
		b:blob(V(2.7, 2.8, 1.6), 2, CFrame.new(-2, 2.8, -8.7), C(255, 176, 74))
		Ink.awning(b, V(6, 12, 6), V(16, 12, 6), V(17, 9, -9), V(5, 9, -9), 1, 5, s.roof, s.roof2, 1.4)
		for _, p in { { 6.4, 6 }, { 15.6, 6 }, { 6.4, -8 }, { 15.6, -8 } } do
			Ink.pole(b, V(p[1], 0, p[2]), V(p[1], if p[2] > 0 then 12 else 9.4, p[2]), 0.4, 0.34, K.wood)
		end
		b:box(V(9, 0.6, 3), 0.1, CFrame.new(11, 3.4, -5), K.woodPale)
		for i, c in { C(140, 236, 224), C(255, 200, 110), C(246, 130, 160) } do
			b:lathe(
				{ V2(0, 0), V2(0.8, 0), V2(1.1, 0.9), V2(0.35, 2), V2(0.4, 2.7), V2(0, 2.7) },
				10,
				CFrame.new(7 + i * 2, 3.7, -5),
				c
			)
		end
	end,
	Outfitter = function(b, s)
		local w, h, d = s.size.X, s.size.Y, s.size.Z
		posts(b, w, d, h, h + 2)
		wall(b, w, h * 0.7, d / 2, K.teal)
		Ink.awning(
			b,
			V(-w / 2 - 1, h + 2.4, d / 2 + 1),
			V(w / 2 + 1, h + 2.4, d / 2 + 1),
			V(w / 2 + 1.4, h - 0.6, -d / 2 - 3),
			V(-w / 2 - 1.4, h - 0.6, -d / 2 - 3),
			1,
			6,
			s.roof,
			s.roof2,
			1.4
		)
		counter(b, 6, -d / 2 + 1, K.indigo)
		-- bolts of sailcloth and a hat on a stand
		for i, c in { K.saffron, K.indigo, K.coral, K.teal } do
			b:tube({ V(-6 + i, 0.4, 2), V(-6 + i * 1.1, 4, 3), V(-6 + i * 1.2, 7.4, 4) }, 0.7, 8, c)
		end
		Ink.pole(b, V(4.6, 0, -4), V(4.6, 5, -4), 0.2, 0.2, K.brass)
		b:lathe(
			{ V2(0, 0), V2(2.2, 0), V2(1.9, 0.3), V2(1, 0.4), V2(0.8, 1.5), V2(0, 1.7) },
			14,
			CFrame.new(4.6, 5, -4),
			K.plum
		)
	end,
}

local function tavern(b: B, s: Layout.Stall)
	-- the hull of an old walker turned upside down
	local w, h, d = s.size.X, s.size.Y, s.size.Z
	local rings: { { Vector3 } } = {}
	local cols: { Color3 } = {}
	for i = 0, 12 do
		local t = i / 12
		local x = (t - 0.5) * (w + 12)
		local k = math.sin(math.pi * math.clamp(t * 0.9 + 0.06, 0, 1)) ^ 0.55
		local ring: { Vector3 } = {}
		for j = 0, 10 do
			local a = math.pi * j / 10
			table.insert(
				ring,
				V(x, h * 0.62 + math.sin(a) * (h * 0.62) * k + 2 * (t - 0.5) ^ 2 * 6, -math.cos(a) * (d / 2 + 2.4) * k)
			)
		end
		table.insert(rings, ring)
		table.insert(cols, if i % 2 == 0 then K.wood else K.woodDark)
	end
	for r = 1, 12 do
		local ids: { { number } } = {}
		for q = 0, 1 do
			local row = {}
			for _, p in rings[r + q] do
				table.insert(row, b:vert(p, cols[r]))
			end
			ids[q + 1] = row
		end
		for j = 1, 10 do
			b:quad(ids[1][j], ids[1][j + 1], ids[2][j + 1], ids[2][j])
		end
	end
	Ink.beam(b, V(-w / 2 - 7, h * 1.32, 0), V(w / 2 + 7, h * 1.32, 0), 1.2, 1.6, K.saffron)
	wall(b, w, h * 0.7, d / 2 - 1, K.wood)
	posts(b, w, d - 1, h * 0.7, h * 0.7)
	counter(b, 12, -d / 2 + 3, K.indigo)
	Ink.awning(
		b,
		V(-9, h * 0.72, -d / 2),
		V(9, h * 0.72, -d / 2),
		V(10, h * 0.5, -d / 2 - 6),
		V(-10, h * 0.5, -d / 2 - 6),
		0.6,
		6,
		s.roof,
		s.roof2,
		1.2
	)
	for i = -1, 1 do
		Ink.barrel(b, CFrame.new(i * 3.2, 3.8, -d / 2 + 5), 1.3, 3)
	end
	Ink.lantern(b, V(-11, h * 0.42, -d / 2 - 1.6), 1.3)
	Ink.lantern(b, V(11, h * 0.42, -d / 2 - 1.6), 1.3)
end

local function chart(): MeshPart?
	-- the round map table that launches a voyage
	local b = Mesh.new()
	b:lathe({
		V2(0, 0),
		V2(1.8, 0),
		V2(1.4, 0.6),
		V2(0.7, 1.4),
		V2(1, 2.4),
		V2(3.8, 2.7),
		V2(4.1, 3),
		V2(4.1, 3.4),
		V2(3.7, 3.5),
		V2(3.6, 3.3),
		V2(0, 3.3),
	}, 22, CFrame.new(0, -2, 0), K.wood)
	b:lathe({ V2(0, 3.3), V2(3.5, 3.3), V2(3.5, 3.42), V2(0, 3.45) }, 22, CFrame.new(0, -2, 0), K.cream)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local r = if i % 2 == 0 then 3 else 1.7
		local col = if i == 0 then K.coral else K.indigo
		local tip = V(math.cos(a) * r, 1.52, math.sin(a) * r)
		local s1 = V(math.cos(a + 0.5) * 0.7, 1.5, math.sin(a + 0.5) * 0.7)
		local s2 = V(math.cos(a - 0.5) * 0.7, 1.5, math.sin(a - 0.5) * 0.7)
		b:tri(b:vert(V(0, 1.6, 0), col), b:vert(s1, col), b:vert(tip, col))
		b:tri(
			b:vert(V(0, 1.6, 0), col:Lerp(K.ink, 0.3)),
			b:vert(tip, col:Lerp(K.ink, 0.3)),
			b:vert(s2, col:Lerp(K.ink, 0.3))
		)
	end
	return Ink.done(b, { line = 0.09, name = "Chart", low = 0.9 })
end

local function board(): MeshPart?
	local b = Mesh.new()
	for _, x in { -14.6, 14.6 } do
		Ink.pole(b, V(x, -12, 0.4), V(x, 13, 0.4), 0.8, 0.7, K.wood)
		b:blob(V(1.2, 1.3, 1.2), 2, CFrame.new(x, 13.6, 0.4), K.saffron)
	end
	b:box(V(30, 22, 1), 0.3, CFrame.new(0, 0, 0.2), K.cream)
	b:box(V(31, 1.4, 1.8), 0.3, CFrame.new(0, 11.4, 0.1), K.woodDark)
	b:box(V(31, 1.4, 1.8), 0.3, CFrame.new(0, -11.4, 0.1), K.woodDark)
	Ink.awning(b, V(-17, 16, 3), V(17, 16, 3), V(18, 12.6, -4), V(-18, 12.6, -4), 0.6, 10, K.coral, K.cream, 1.4)
	return Ink.done(b, { line = 0.14, name = "Board" })
end

-- The hanging town ------------------------------------------------------------------------------------
local function platform(b: B, cf: CFrame, w: number, d: number, down: number, rails: boolean?)
	b:box(V(w, 1.6, d), 0.3, cf, K.woodPale)
	for i = 0, math.floor(w / 6) do
		b:box(V(0.5, 0.4, d), 0, cf * CFrame.new(-w / 2 + i * 6, 0.9, 0), K.woodDark)
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local p = (cf * CFrame.new(sx * (w / 2 - 1.5), 0, sz * (d / 2 - 1.5))).Position
			Ink.pole(b, p, V(p.X, p.Y - down, p.Z), 1, 1.3, K.wood, 6)
		end
	end
	if down > 16 then
		for _, sz in { -1, 1 } do
			local p = (cf * CFrame.new(-w / 2 + 1.5, -1, sz * (d / 2 - 1.5))).Position
			local q = (cf * CFrame.new(w / 2 - 1.5, -1, sz * (d / 2 - 1.5))).Position
			local n = math.floor(down / 22)
			for i = 0, n - 1 do
				local up, lo = V(0, -i * 22, 0), V(0, -(i + 1) * 22, 0)
				Ink.beam(b, p + up, q + lo, 0.9, 0.9, K.woodDark)
				Ink.beam(b, q + up, p + lo, 0.9, 0.9, K.woodDark)
			end
		end
	end
	if rails then
		for i = 0, math.floor(w / 5) do
			local p = (cf * CFrame.new(-w / 2 + i * 5, 0.8, -d / 2)).Position
			b:box(V(0.7, 4, 0.7), 0, CFrame.new(p + V(0, 2, 0)), K.woodDark)
		end
		Ink.beam(
			b,
			(cf * CFrame.new(-w / 2, 4.4, -d / 2)).Position,
			(cf * CFrame.new(w / 2, 4.4, -d / 2)).Position,
			0.6,
			0.6,
			K.woodDark
		)
	end
end

local function hut(b: B, cf: CFrame, w: number, h: number, d: number, col: Color3, roof: Color3, roof2: Color3)
	b:box(V(w, h, d), 0.5, cf * CFrame.new(0, h / 2, 0), col)
	b:box(V(w * 0.26, h * 0.6, 0.6), 0.1, cf * CFrame.new(-w * 0.2, h * 0.3, -d / 2), K.ink)
	b:box(V(w * 0.24, h * 0.28, 0.6), 0.1, cf * CFrame.new(w * 0.22, h * 0.58, -d / 2), C(255, 216, 130))
	b:box(V(w * 0.3, 0.8, 1.4), 0.1, cf * CFrame.new(w * 0.22, h * 0.4, -d / 2 - 0.4), K.woodDark)
	local function at(x: number, y: number, z: number): Vector3
		return (cf * CFrame.new(x, y, z)).Position
	end
	Ink.awning(
		b,
		at(-w / 2 - 1.4, h * 1.5, d * 0.1),
		at(w / 2 + 1.4, h * 1.5, d * 0.1),
		at(w / 2 + 2, h * 0.94, -d / 2 - 4),
		at(-w / 2 - 2, h * 0.94, -d / 2 - 4),
		0.8,
		6,
		roof,
		roof2,
		1.8
	)
	Ink.awning(
		b,
		at(w / 2 + 1.4, h * 1.5, d * 0.1),
		at(-w / 2 - 1.4, h * 1.5, d * 0.1),
		at(-w / 2 - 2, h * 0.94, d / 2 + 3),
		at(w / 2 + 2, h * 0.94, d / 2 + 3),
		0.8,
		6,
		roof,
		roof2,
		1.8
	)
end

local function flagpole(b: B, at: Vector3, h: number, c1: Color3, c2: Color3, dir: Vector3)
	Ink.pole(b, at, at + V(0, h, 0), 0.7, 0.4, K.woodDark, 6)
	for side = -1, 1, 2 do
		for i = 0, 7 do
			local function p(k: number, y: number): Vector3
				return at
					+ V(0, h - 1 - y - k * 0.4, 0)
					+ dir * (k * 2.6)
					+ dir:Cross(Vector3.yAxis) * (math.sin(k * 0.9) * 1.3 * k / 7 + side * 0.08)
			end
			local hh = 7 * (1 - i / 13)
			local h2 = 7 * (1 - (i + 1) / 13)
			local col = if i % 2 == 0 then c1 else c2
			local ids =
				{ b:vert(p(i, 0), col), b:vert(p(i, hh), col), b:vert(p(i + 1, h2), col), b:vert(p(i + 1, 0), col) }
			if side == 1 then
				b:quad(ids[1], ids[2], ids[3], ids[4])
			else
				b:quad(ids[1], ids[4], ids[3], ids[2])
			end
		end
	end
end

local function bridge(b: B, a: Vector3, e: Vector3, sag: number, wide: number)
	local n = math.floor((e - a).Magnitude / 4)
	local side = (e - a).Unit:Cross(Vector3.yAxis).Unit * wide / 2
	local function pt(t: number): Vector3
		return a:Lerp(e, t) - V(0, sag * 4 * t * (1 - t), 0)
	end
	for i = 0, n - 1 do
		local p, q = pt((i + 0.1) / n), pt((i + 0.85) / n)
		Ink.beam(b, p, q, wide, 0.7, if i % 3 == 0 then K.wood else K.woodPale, 0)
		if i % 3 == 0 then
			for _, s in { -1, 1 } do
				Ink.beam(b, p + side * s, p + side * s + V(0, 4, 0), 0.5, 0.5, K.woodDark, 0)
			end
		end
	end
	for _, s in { -1, 1 } do
		local pts = {}
		for i = 0, 14 do
			table.insert(pts, pt(i / 14) + side * s + V(0, 4, 0))
		end
		b:tube(pts, 0.3, 5, K.rope)
	end
end

-- Built in world space around Layout.Statue / Layout.Hand.
local function town1(): MeshPart?
	local b = Mesh.new()
	local s = Layout.Statue
	local function at(x: number, y: number, z: number, yaw: number?): CFrame
		local p = (s * CFrame.new(x, y, z)).Position
		local _, ry = s:ToOrientation()
		return CFrame.new(p) * CFrame.Angles(0, ry + (yaw or 0), 0)
	end
	-- lip of sand to jaw: the great landing on the lit cheek
	local a = at(44, 44, -34, 0.35)
	platform(b, a, 46, 26, 60, true)
	hut(b, a * CFrame.new(-8, 0.8, 3), 17, 11, 12, C(255, 226, 180), K.coral, K.cream)
	flagpole(b, (a * CFrame.new(20, 0.8, -8)).Position, 26, K.saffron, K.indigo, V(-0.2, 0, 1).Unit)
	local c = at(56, 78, -10, 0.7)
	platform(b, c, 30, 20, 34, true)
	hut(b, c * CFrame.new(2, 0.8, 2), 14, 10, 10, C(120, 196, 190), K.indigo, K.cream)
	bridge(b, (a * CFrame.new(18, 1, 6)).Position, (c * CFrame.new(-10, 1, -6)).Position, -1, 4)
	-- shaded cheek
	local d = at(-42, 62, -34, -0.5)
	platform(b, d, 36, 22, 78, true)
	hut(b, d * CFrame.new(4, 0.8, 2), 16, 11, 11, C(246, 178, 120), K.teal, K.cream)
	Ink.lantern(b, (d * CFrame.new(-14, 2, -8)).Position, 4)
	return Ink.done(b, { line = 0.42, smooth = 30, name = "TownA" })
end

local function town2(): MeshPart?
	local b = Mesh.new()
	local s, h = Layout.Statue, Layout.Hand
	local top = (s * CFrame.new(0, 150, 0)).Position
	flagpole(b, top - V(0, 6, 0), 44, K.coral, K.cream, V(-0.1, 0, 1).Unit)
	local from = (s * CFrame.new(-54, 63, -40)).Position
	local palm = (h * CFrame.new(0, 84, -8)).Position
	bridge(b, from, palm, 14, 5)
	Ink.bunting(
		b,
		top + V(0, 20, 0),
		(h * CFrame.new(0, 138, 0)).Position,
		26,
		22,
		8,
		{ K.coral, K.cream, K.teal, K.saffron, K.indigo }
	)
	-- low quay between statue and hand
	local mid = CFrame.new(372, 2, 96) * CFrame.Angles(0, math.rad(90), 0)
	platform(b, mid, 60, 22, 22, true)
	hut(b, mid * CFrame.new(-16, 0.8, 2), 18, 11, 12, C(255, 226, 180), K.saffron, K.indigo)
	hut(b, mid * CFrame.new(14, 0.8, 2), 14, 9, 11, C(226, 128, 142), K.cream, K.coral)
	flagpole(b, (mid * CFrame.new(28, 0.8, 0)).Position, 30, K.teal, K.cream, V(0, 0, 1))
	for i, p in { V(-26, 2.4, -6), V(0, 2.4, -5), V(24, 2.4, -7) } do
		Ink.crate(b, mid * CFrame.new(p) * CFrame.Angles(0, i, 0), V(4, 4, 4), if i == 2 then K.teal else nil)
	end
	return Ink.done(b, { line = 0.4, smooth = 30, name = "TownB" })
end

function Port.jobs(): { [string]: () -> MeshPart? }
	local jobs: { [string]: () -> MeshPart? } = {
		deckA = deckTile(36, 40, 4, 3),
		deckB = deckTile(36, 40, 4, 8),
		walk = deckTile(40, 14, 2.8, 5),
		pier = deckTile(26, 8, 2, 11),
		ramp = deckTile(19, 7, 1.75, 4),
		rail24 = railing(24),
		rail12 = railing(12),
		skirt = skirt,
		lamp = lamp,
		cargo1 = cargo(1),
		cargo2 = cargo(2),
		cargo3 = cargo(3),
		strand40 = strand(44, 14),
		mast = mast,
		pennantA = pennant(K.coral, K.cream),
		pennantB = pennant(K.saffron, K.indigo),
		pennantC = pennant(K.teal, K.cream),
		chart = chart,
		board = board,
		townA = town1,
		townB = town2,
	}
	for _, s in Layout.Stalls do
		jobs["stall_" .. s.name] = function()
			local b = Mesh.new();
			(FORMS[s.name] or tavern)(b, s)
			return Ink.done(b, { line = 0.13, smooth = 34, name = s.name })
		end
	end
	return jobs
end

type Sway = { part: BasePart, cf: CFrame, phase: number, kind: string, speed: number }
local sways: { Sway } = {}

function Port.sway(part: BasePart, kind: string, speed: number?)
	table.insert(sways, { part = part, cf = part.CFrame, phase = math.random() * 6, kind = kind, speed = speed or 1 })
end

Port.templates = {} :: { [string]: MeshPart }
function Port.start(t: { [string]: MeshPart })
	Port.templates = t
	local folder = Instance.new("Folder")
	folder.Name = "Driftport"
	folder.Parent = workspace
	local function put(name: string, cf: CFrame, scale: number?, shadow: boolean?): MeshPart?
		local tpl = t[name]
		if not tpl then
			return nil
		end
		local p = Mesh.place(tpl, cf, folder, scale)
		p.CastShadow = shadow ~= false
		return p
	end
	-- hide the plain colliders
	local world = workspace:WaitForChild("World", 15)
	local props = world and world:WaitForChild("Props", 15)
	if props then
		local function hide(inst: Instance)
			if inst:IsA("BasePart") then
				inst.LocalTransparencyModifier = 1
				inst.CastShadow = false
			end
		end
		for _, p in props:GetDescendants() do
			hide(p)
		end
		props.DescendantAdded:Connect(hide)
	end
	local yaw90 = CFrame.Angles(0, math.rad(90), 0)
	local T = Layout.Terrace
	for ix = 0, 5 do
		for iz = 0, 5 do
			local x, z = T.x0 + 18 + ix * 36, T.z0 + 20 + iz * 40
			put(
				if (ix + iz) % 2 == 0 then "deckA" else "deckB",
				CFrame.new(x, 1.02, z) * CFrame.Angles(0, if (ix * 3 + iz) % 4 < 2 then math.pi else 0, 0),
				1,
				false
			)
		end
	end
	for i = 0, 8 do
		put("skirt", CFrame.new(T.x0 + 12 + i * 24, 0, T.z0), 1, false)
		put("skirt", CFrame.new(T.x0 + 12 + i * 24, 0, T.z1) * CFrame.Angles(0, math.pi, 0), 1, false)
		put("rail24", CFrame.new(T.x0 + 12 + i * 24, 1, T.z0 + 1), 1, false)
		put("rail24", CFrame.new(T.x0 + 12 + i * 24, 1, T.z1 - 1), 1, false)
	end
	for i = 0, 9 do
		put("skirt", CFrame.new(T.x0, 0, T.z0 + 12 + i * 24) * yaw90, 1, false)
		put("rail24", CFrame.new(T.x0 + 1, 1, T.z0 + 12 + i * 24) * yaw90, 1, false)
	end
	local w = Layout.Walk
	for i = 0, 14 do
		local z = -w.half + 20 + i * 40
		if z < w.half then
			put("walk", CFrame.new(w.x, 1.12, z) * yaw90, 1, false)
		end
	end
	for i = 0, 23 do
		put(
			"skirt",
			CFrame.new(w.x + w.width / 2, 0.3, -w.half + 12 + i * 24) * CFrame.Angles(0, math.rad(-90), 0),
			1,
			false
		)
	end
	-- sea side rail, open where each pier starts
	local cuts = table.clone(Layout.Berths)
	table.sort(cuts)
	local z0 = -w.half
	table.insert(cuts, w.half)
	for _, c in cuts do
		local z1 = if c == w.half then w.half else c - 5
		local len = z1 - z0
		local n = math.max(1, math.floor(len / 24 + 0.5))
		for i = 0, n - 1 do
			local p =
				put("rail24", CFrame.new(w.x + w.width / 2 - 0.6, 1.1, z0 + (i + 0.5) * len / n) * yaw90, 1, false)
			if p then
				p.Size *= V(1, 1, 1) + V(len / n / 24 - 1, 0, 0)
			end
		end
		z0 = c + 5
	end
	local stern = Layout.BerthX - 20
	for i, z in Layout.Berths do
		put("pier", CFrame.new(129.5, 1.12, z), 1, false)
		local rise = Layout.DeckTop - 1.1
		put("ramp", CFrame.new(stern - 9, 1.12 + rise / 2, z) * CFrame.Angles(0, 0, math.atan2(rise, 18)), 1, false)
		put(
			"lamp",
			CFrame.new(118, 1.1, z - 5.4) * CFrame.Angles(0, math.rad(if i % 2 == 0 then -90 else 90), 0),
			1,
			false
		)
		put("skirt", CFrame.new(130, 0.3, z - 4), 1, false)
		put("skirt", CFrame.new(130, 0.3, z + 4) * CFrame.Angles(0, math.pi, 0), 1, false)
	end
	for _, s in Layout.Stalls do
		put("stall_" .. s.name, Layout.stallCF(s))
	end
	put("chart", Layout.Chart)
	put("board", Layout.Board)
	-- colossus and its town
	put("head", Layout.Statue)
	put("crown", Layout.Statue)
	put("hand", Layout.Hand)
	put("townA", CFrame.identity)
	put("townB", CFrame.identity)
	-- foreground dressing around the spawn view
	put("cargo1", CFrame.new(100, 1.05, 24) * CFrame.Angles(0, 0.6, 0), 1.1)
	put("cargo2", CFrame.new(102, 1.05, -34) * CFrame.Angles(0, 2.2, 0), 1.1)
	put("cargo3", CFrame.new(88, 1.05, 40) * CFrame.Angles(0, 0.4, 0))
	put("cargo1", CFrame.new(40, 1.05, -62) * CFrame.Angles(0, 2, 0))
	put("cargo2", CFrame.new(-48, 1.05, 58))
	put("cargo3", CFrame.new(60, 1.05, 66) * CFrame.Angles(0, 1.8, 0))
	put("cargo1", CFrame.new(112, 1.1, 118) * CFrame.Angles(0, 1, 0))
	put("cargo2", CFrame.new(112, 1.1, -110))
	local poles =
		{ V(100, 1, 34), V(100, 1, -46), V(56, 1, 56), V(56, 1, -56), V(4, 1, 66), V(-46, 1, -34), V(-48, 1, 20) }
	for i, p in poles do
		put("mast", CFrame.new(p))
		local f = put(
			({ "pennantA", "pennantB", "pennantC" })[i % 3 + 1],
			CFrame.new(p + V(0, 31, 0)) * CFrame.Angles(0, math.rad(-70), 0)
		)
		if f then
			Port.sway(f, "flag")
		end
	end
	for _, l in { { 1, 3 }, { 2, 4 }, { 3, 5 }, { 4, 6 }, { 5, 7 }, { 3, 4 } } do
		local a, e = poles[l[1]] + V(0, 26, 0), poles[l[2]] + V(0, 26, 0)
		local p = put("strand40", CFrame.lookAt((a + e) / 2, e, Vector3.yAxis) * yaw90, 1, false)
		if p then
			local k = (e - a).Magnitude / 44
			p.Size *= V(k, 1, 1)
			Port.sway(p, "strand")
		end
	end
	for _, p in { V(70, 1, 26), V(70, 1, -26), V(20, 1, 40), V(20, 1, -40), V(-30, 1, 0) } do
		local lampCf = CFrame.new(p) * CFrame.Angles(0, math.atan2(p.X, p.Z) + 1.57, 0)
		put("lamp", lampCf, 1)
		local glow = Instance.new("Part")
		glow.Anchored = true
		glow.CanCollide = false
		glow.CanQuery = false
		glow.Transparency = 1
		glow.Size = Vector3.one
		glow.CFrame = lampCf * CFrame.new(3.1, 9.6, 0)
		glow.Parent = folder
		local light = Instance.new("PointLight")
		light.Color = C(255, 190, 110)
		light.Range = 16
		light.Brightness = 0.5
		light.Shadows = false
		light.Parent = glow
	end

	local clock = 0
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		local cam = workspace.CurrentCamera
		if cam and cam.CFrame.Position.X > 1400 then
			return
		end
		for _, s in sways do
			local a = clock * s.speed + s.phase
			if s.kind == "flag" then
				s.part.CFrame = s.cf
					* CFrame.Angles(
						math.sin(a * 2.3) * 0.05,
						math.sin(a * 1.1) * 0.16 + math.sin(a * 3.1) * 0.05,
						math.sin(a * 1.7) * 0.05
					)
			elseif s.kind == "strand" then
				s.part.CFrame = s.cf * CFrame.Angles(math.sin(a * 1.4) * 0.12, 0, 0)
			end
		end
	end)
end

Port.groundAt = function(x: number, z: number): number
	return (Dunes.height(x, z))
end

return Port
