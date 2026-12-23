--!strict
-- Every scenery template for the volcano's mouth. Each entry returns one MeshPart; Crater places them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Layout = require(ReplicatedStorage.Shared.Layout) :: any
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Palette = require(script.Parent.Palette)
local Shapes = require(script.Parent.Shapes)
local P = Palette.C

local V2, V3, CF, ANG = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local rad, cos, sin, pi, noise = math.rad, math.cos, math.sin, math.pi, math.noise
local Metal, Smooth = Enum.Material.Metal, Enum.Material.SmoothPlastic

local Sculpt = {}

local function up(y: number, w: number, d: number, sides: number, shape: number): { Vector3 }
	return Mesh.ring(CF(0, y, 0) * ANG(pi / 2, 0, 0), w, d, sides, shape)
end

-- The skirt of columns under a platform, hot at the foot.
local function skirt(r: number, seed: number, rows: number, open: { { number } }?): () -> MeshPart?
	return function()
		local b = Mesh.new()
		local rng = Random.new(seed)
		for row = 0, rows - 1 do
			local size = 1.9 + row * 0.35
			local rr = r + 1.2 + row * 3.1
			local n = math.floor(2 * pi * rr / (size * 1.82))
			for i = 0, n - 1 do
				local a = (i + row * 0.5) / n * 2 * pi
				local top = if row == 0 then rng:NextNumber(0.1, 1.0) else -row * 3.2 + rng:NextNumber(-2.6, 1.6)
				if row == 0 and i % 7 == 3 then
					top += rng:NextNumber(0.6, 1.6)
				end
				local gap = false
				for _, o in open or {} do
					local d = math.abs((a - o[1] + pi) % (2 * pi) - pi)
					if d < o[2] then
						gap = true
					end
				end
				if gap then
					top = -1.2 - row * 2
				end
				local k = rng:NextNumber()
				Shapes.column(
					b,
					cos(a) * rr,
					sin(a) * rr,
					size,
					-26,
					top,
					P.Basalt:Lerp(P.BasaltDark, k * 0.8),
					P.Ember:Lerp(P.EmberDeep, k),
					rng:NextNumber(0, 0.6)
				)
			end
		end
		b:shade({ low = 0.95, high = 1.05, under = 0.8, grain = 0.05, seed = seed })
		return b:build({ smooth = 20, material = Smooth })
	end
end

type PlateRing = { r0: number, r1: number, n: number, color: Color3, turn: number?, rivets: boolean?, lift: number? }

local function plates(rings: { PlateRing }, seed: number, gap: number, material: Enum.Material?): () -> MeshPart?
	return function()
		local b = Mesh.new()
		local rng = Random.new(seed)
		for _, ring in rings do
			for i = 0, ring.n - 1 do
				local step = 2 * pi / ring.n
				local a0 = i * step + (ring.turn or 0)
				local mid = (ring.r0 + ring.r1) / 2
				local g = gap / 2 / math.max(mid, 1)
				local k = rng:NextNumber()
				local col = ring.color:Lerp(P.IronDeep, k * 0.28):Lerp(P.Bone, (1 - k) * 0.05)
				local y = (ring.lift or 0) + rng:NextNumber(-0.05, 0.03)
				Shapes.sector(
					b,
					V3(0, y, 0),
					ring.r0 + gap / 2,
					ring.r1 - gap / 2,
					a0 + g,
					a0 + step - g,
					0.6,
					0.12,
					col
				)
				if ring.rivets then
					for _, e in { 0.12, 0.88 } do
						for _, q in { 0.14, 0.86 } do
							local a = a0 + step * e
							local r = ring.r0 + (ring.r1 - ring.r0) * q
							Shapes.rivet(b, CF(cos(a) * r, y, sin(a) * r), 0.26, P.IronPale)
						end
					end
				end
			end
		end
		b:shade({ low = 1, high = 1, under = 0.7, grain = 0.09, seed = seed })
		return b:build({ smooth = 20, material = material or Metal, uv = 9 })
	end
end

local CLOTH = Color3.fromRGB(226, 204, 180)

local jobs: { [string]: () -> MeshPart? } = {}
Sculpt.jobs = jobs

local front = pi / 2 -- +Z, towards the hub
local back = -pi / 2

jobs.hubSkirt = skirt(Layout.HubRing.radius, 3, 3, { { back, 0.16 } })
jobs.pitSkirt = skirt(Layout.Arenas.pit.radius, 5, 2, { { front, 0.13 }, { back, 0.16 } })
jobs.bossSkirt = skirt(Layout.Arenas.boss.radius, 7, 3)
jobs.duelSkirt = skirt(Layout.Arenas.duel.radius, 9, 3)

-- cool slate under warm light: people, stalls and fire all stand out from it
local STONE, IRON = Color3.fromRGB(104, 142, 172), Color3.fromRGB(76, 108, 140)
jobs.hubFloor = plates({
	{ r0 = 0, r1 = 4.5, n = 6, color = P.TealDark, rivets = false },
	{ r0 = 4.5, r1 = 9, n = 12, color = IRON, rivets = true },
	{ r0 = 9, r1 = 15, n = 14, color = STONE, turn = 0.2 },
	{ r0 = 15, r1 = 21, n = 18, color = STONE:Lerp(IRON, 0.5), turn = 0.05 },
	{ r0 = 21, r1 = 27.5, n = 22, color = STONE, turn = 0.31 },
	{ r0 = 27.5, r1 = 33.5, n = 26, color = STONE:Lerp(IRON, 0.6), turn = 0.12 },
	{ r0 = 33.5, r1 = 38.6, n = 30, color = IRON, rivets = true },
}, 11, 0.28)
-- arena floors sit darker and cooler than anyone who fights on them, and rough: polished iron mirrors the sunset
-- and turns as pale as the player
local DUSK, NIGHT = Color3.fromRGB(56, 84, 116), Color3.fromRGB(38, 62, 94)
jobs.pitFloor = plates({
	{ r0 = 0, r1 = 6, n = 6, color = P.TealDark:Lerp(NIGHT, 0.35), rivets = true },
	{ r0 = 6.6, r1 = 13, n = 10, color = NIGHT, rivets = true },
	{ r0 = 13, r1 = 20, n = 16, color = DUSK, turn = 0.1 },
	{ r0 = 20.6, r1 = 28, n = 20, color = NIGHT, turn = 0.2, rivets = true },
	{ r0 = 28, r1 = 35.5, n = 24, color = DUSK, turn = 0.05 },
	{ r0 = 35.5, r1 = 43, n = 28, color = NIGHT, turn = 0.16, rivets = true },
	{ r0 = 44.8, r1 = 47, n = 40, color = P.IronPale },
}, 12, 0.34, Enum.Material.Concrete)
jobs.bossFloor = plates({
	{ r0 = 0, r1 = 8, n = 6, color = NIGHT:Lerp(P.EmberDeep, 0.25), rivets = true },
	{ r0 = 8.8, r1 = 17, n = 12, color = NIGHT, rivets = true },
	{ r0 = 17, r1 = 26, n = 18, color = DUSK, turn = 0.1 },
	{ r0 = 26.8, r1 = 36, n = 22, color = NIGHT, turn = 0.2, rivets = true },
	{ r0 = 36, r1 = 46.5, n = 26, color = DUSK, turn = 0.05 },
	{ r0 = 48.4, r1 = 51, n = 40, color = P.IronPale },
}, 13, 0.4, Enum.Material.Concrete)
jobs.duelFloor = plates({
	{ r0 = 0, r1 = 5, n = 6, color = P.Teal:Lerp(P.IronDark, 0.45), rivets = true },
	{ r0 = 5.4, r1 = 12, n = 10, color = NIGHT, rivets = true },
	{ r0 = 12, r1 = 19, n = 16, color = DUSK, turn = 0.1 },
	{ r0 = 19, r1 = 24, n = 20, color = NIGHT, turn = 0.2, rivets = true },
	{ r0 = 25, r1 = 27, n = 28, color = P.IronPale },
}, 14, 0.3, Enum.Material.Concrete)

-- Crater wall: one quarter arc; four copies ring the lake, with a notch cut towards the sunset.
for q = 1, 4 do
	jobs["rim" .. q] = function()
		local b = Mesh.new()
		local rng = Random.new(20 + q)
		for row = 0, 2 do
			local r = 236 + row * 20
			local n = 19
			for i = 0, n - 1 do
				local a = (q - 1) * pi / 2 + (i + row * 0.5) / n * pi / 2
				local d = math.abs((a + pi / 2 + pi) % (2 * pi) - pi) -- angle away from -Z
				local wall = 22 + row * 21 + noise(cos(a) * 2.1 + 5, sin(a) * 2.1, 3) * 44 + rng:NextNumber(-9, 12)
				local notch = math.clamp((d - 0.2) / 0.5, 0, 1)
				notch = notch * notch * (3 - 2 * notch)
				local top = -16 + row * 4 + (wall + 16) * (0.05 + 0.95 * notch)
				local col = Color3.fromRGB(104, 88, 128)
					:Lerp(Color3.fromRGB(52, 98, 112), 0.2 + row * 0.25 + rng:NextNumber() * 0.2)
				Shapes.column(
					b,
					cos(a) * r + rng:NextNumber(-3, 3),
					sin(a) * r,
					10.6 + rng:NextNumber(-1, 1.5),
					-40,
					top,
					col,
					P.EmberDeep:Lerp(P.IronDeep, 0.25),
					rng:NextNumber(0, 1)
				)
			end
		end
		return b:build({ smooth = 20, material = Smooth })
	end
end

-- Lone clusters of columns standing in the lake.
for k = 1, 3 do
	jobs["cluster" .. k] = function()
		local b = Mesh.new()
		local rng = Random.new(40 + k)
		for i = 1, 16 do
			local a = i * 2.4
			local r = 2.3 * math.sqrt(i) * 1.15
			Shapes.column(
				b,
				cos(a) * r,
				sin(a) * r,
				2.4,
				-6,
				(24 - r * 2.2) * (0.6 + k * 0.2) + rng:NextNumber(-3, 3),
				P.Basalt:Lerp(P.BasaltDark, rng:NextNumber()),
				P.Ember,
				0.2
			)
		end
		return b:build({ smooth = 20, material = Smooth })
	end
end

jobs.crust = function()
	local b = Mesh.new()
	b:sheet(300, 300, 62, 62, function(x, z)
		local n = noise(x / 34, z / 34, 1.5) + noise(x / 12, z / 12, 7) * 0.45
		local y = math.clamp(n * 5.2 - 0.55, -3, 0.9)
		local t = math.clamp(y / 0.9, 0, 1)
		return y, P.EmberDeep:Lerp(Color3.fromRGB(40, 28, 38), math.min(1, t * 1.6))
	end)
	return b:build({ smooth = 60, material = Smooth })
end

jobs.volcano = function()
	local b = Mesh.new()
	local prof = { V2(300, 0), V2(210, 60), V2(130, 150), V2(74, 250), V2(46, 300), V2(38, 296), V2(0, 280) }
	b:lathe(prof, 22, nil, {
		Color3.fromRGB(34, 62, 78),
		Color3.fromRGB(36, 64, 80),
		Color3.fromRGB(44, 62, 82),
		Color3.fromRGB(74, 58, 78),
		Color3.fromRGB(150, 70, 62),
		P.Ember,
		P.Molten,
	})
	b:paint(function(pos, c)
		return c:Lerp(Color3.fromRGB(26, 46, 62), math.clamp(noise(pos.X / 60, pos.Y / 60, pos.Z / 60) + 0.2, 0, 0.6))
	end)
	return b:build({ smooth = 25, material = Smooth })
end

---------------------------------------------------------------------------------------------------- landmark

jobs.anvil = function()
	local b = Mesh.new()
	local I, D = Color3.fromRGB(104, 92, 116), P.IronDark
	b:loft({
		up(0, 46, 27, 28, 7),
		up(5, 46, 27, 28, 7),
		up(8, 42, 23, 28, 6),
		up(13, 28, 14, 28, 4),
		up(18, 27, 13.5, 28, 4),
		up(23, 40, 17, 28, 6),
		up(24.4, 48, 19, 28, 8),
		up(34, 48, 19, 28, 8),
		up(35, 47, 18, 28, 8),
	}, {
		D,
		D,
		I:Lerp(D, 0.4),
		I:Lerp(D, 0.6),
		I:Lerp(D, 0.3),
		I,
		I,
		I:Lerp(P.Ember, 0.35),
		P.Molten:Lerp(P.Ember, 0.35),
	})
	local horn = {}
	local hc = {}
	for i = 0, 8 do
		local t = i / 8
		local s = (1 - t ^ 1.7)
		table.insert(
			horn,
			Mesh.ring(
				CFrame.lookAt(V3(-23 - t * 25, 29.8 + t * t * 4, 0), V3(-60, 29.8 + t * t * 4, 0)),
				17 * s + 0.8,
				9 * s + 0.6,
				20,
				2.4
			)
		)
		table.insert(hc, I:Lerp(P.IronPale, t * 0.5))
	end
	b:loft(horn, hc)
	b:box(V3(14, 7.5, 14), 0.9, CF(29, 30.6, 0), I)
	for _, x in { -18, -6, 6, 18 } do
		for _, z in { -13.6, 13.6 } do
			Shapes.rivet(b, CF(x, 2.6, z) * ANG(if z > 0 then pi / 2 else -pi / 2, 0, 0), 1.3, P.Brass)
		end
	end
	-- engraved band around the body
	b:box(V3(48.8, 1.1, 19.8), 0.3, CF(0, 26.4, 0), P.Brass)
	b:shade({ low = 0.8, high = 1.1, under = 0.6, grain = 0.05 })
	return b:build({ smooth = 34, material = Metal, uv = 14 })
end

jobs.hammer = function() -- origin at the middle of the striking underside, handle up
	local b = Mesh.new()
	local I, D = Color3.fromRGB(112, 98, 122), P.IronDark
	local function along(x: number, w: number, h: number): { Vector3 }
		return Mesh.ring(CFrame.lookAt(V3(x, 8, 0), V3(-100, 8, 0)), w, h, 24, 6)
	end
	b:loft({
		along(21, 15, 15),
		along(20, 17, 17),
		along(15.5, 17, 17),
		along(14.4, 14, 14),
		along(8, 13, 13),
		along(-8, 13, 13),
		along(-14.4, 14, 14),
		along(-15.5, 17, 17),
		along(-20, 17, 17),
		along(-21, 15, 15),
	}, { P.IronPale, I, I, D, I, I, D, I, I, P.IronPale })
	b:box(V3(12, 17.4, 14.4), 0.8, CF(0, 8, 0), P.Brass)
	b:box(V3(8.6, 18.2, 13.2), 0.8, CF(0, 8, 0), I)
	-- hot striking plate
	b:box(V3(15, 2.4, 11), 0.5, CF(0, 0.6, 0), P.Molten)
	-- handle
	b:lathe(
		{ V2(3.4, 16), V2(2.7, 19), V2(2.6, 38), V2(3.2, 40), V2(3.2, 43), V2(0, 43) },
		12,
		nil,
		{ P.Brass, P.Leather, P.Leather, P.Brass, P.Brass, P.Brass }
	)
	for i = 0, 6 do
		b:lathe(
			{ V2(2.6, 0), V2(3.05, 0.4), V2(3.05, 1.2), V2(2.6, 1.6) },
			12,
			CF(0, 20 + i * 2.6, 0) * ANG(0.12, 0, 0.1),
			P.LeatherDark
		)
	end
	Shapes.link(b, 6, 8, 0.9, CF(0, 46, 0), P.IronPale)
	-- forge crest on both cheeks
	for _, s in { 1, -1 } do
		local cf = CF(0, 8, 7) * CF(0, 0, 0)
		if s < 0 then
			cf = ANG(0, pi, 0) * cf
		end
		local star = {}
		for i = 0, 7 do
			local a = i / 8 * 2 * pi + pi / 8
			local r = if i % 2 == 0 then 3.6 else 1.7
			table.insert(star, V2(cos(a) * r, sin(a) * r))
		end
		b:extrude(star, 1.4, 0.2, cf, P.Molten)
	end
	b:shade({ low = 0.85, high = 1.08, under = 0.85, grain = 0.04 })
	return b:build({ smooth = 34, material = Metal, uv = 14 })
end

jobs.linkBig = function()
	local b = Mesh.new()
	Shapes.link(b, 4.4, 7.4, 0.85, CFrame.identity, P.IronPale)
	return b:build({ smooth = 60, material = Metal })
end

jobs.pillar = function() -- a basalt tower with an iron collar and brazier; origin at lake level
	local b = Mesh.new()
	local rng = Random.new(61)
	for i = 0, 18 do
		local a = i * 2.399
		local r = 2.9 * math.sqrt(i) * 1.02
		local top = 84 - math.max(0, r - 3) * 4.2 + rng:NextNumber(-4, 4)
		if r > 10 then
			top = rng:NextNumber(18, 48)
		end
		Shapes.column(
			b,
			cos(a) * r,
			sin(a) * r,
			3.2,
			-4,
			top,
			P.Basalt:Lerp(P.BasaltDark, rng:NextNumber()),
			P.Ember,
			0.1
		)
	end
	b:lathe({ V2(9.6, 60), V2(10.8, 60.6), V2(10.8, 65.4), V2(9.6, 66) }, 10, nil, Color3.fromRGB(112, 98, 122))
	b:lathe({ V2(9.8, 40), V2(11.4, 40.6), V2(11.4, 43.4), V2(9.8, 44) }, 10, nil, P.Teal)
	for i = 0, 9 do
		local a = (i + 0.5) / 10 * 2 * pi
		Shapes.rivet(b, CF(cos(a) * 10.4, 63, sin(a) * 10.4) * ANG(0, -a, 0) * ANG(0, 0, -pi / 2), 0.9, P.Brass)
	end
	b:shade({ low = 1, high = 1.04, under = 0.7, grain = 0.05 })
	return b:build({ smooth = 20, material = Smooth })
end

jobs.crossbeam = function() -- spans the pillars; origin at its middle
	local b = Mesh.new()
	local I = Color3.fromRGB(108, 94, 118)
	for _, z in { -4, 4 } do
		Shapes.beam(b, V3(-50, 0, z), V3(50, 0, z), 2.4, 3.4, I)
		Shapes.beam(b, V3(-50, -9, z), V3(50, -9, z), 2, 2.4, I)
		for i = -5, 4 do
			local x = i * 10
			Shapes.beam(b, V3(x, 0, z), V3(x + 10, -9, z), 1.1, 1.1, P.IronDark)
			Shapes.beam(b, V3(x + 10, 0, z), V3(x, -9, z), 1.1, 1.1, P.IronDark)
			Shapes.rivet(
				b,
				CF(x, 0, z + (if z > 0 then 1.2 else -1.2)) * ANG(if z > 0 then pi / 2 else -pi / 2, 0, 0),
				0.7,
				P.Brass
			)
		end
	end
	for i = -5, 5 do
		Shapes.beam(b, V3(i * 10, -9, -4), V3(i * 10, -9, 4), 1.4, 1.4, P.IronDark)
	end
	b:shade({ low = 0.85, high = 1.08 })
	return b:build({ smooth = 20, material = Metal })
end

jobs.cogBig = function()
	local b = Mesh.new()
	Shapes.cog(b, 10, 16, 2.4, CFrame.identity, Color3.fromRGB(150, 116, 92), P.IronPale)
	b:shade({ low = 0.9, high = 1.05, under = 0.9 })
	return b:build({ smooth = 25, material = Metal })
end

jobs.cogTeal = function()
	local b = Mesh.new()
	Shapes.cog(b, 6, 12, 1.6, CFrame.identity, P.Teal:Lerp(P.IronDark, 0.25), P.Brass)
	return b:build({ smooth = 25, material = Metal })
end

-- Stepped iron trough from the great anvil down to the pit's ring moat. Origin at the anvil's foot.
jobs.trough = function()
	local b = Mesh.new()
	for _, s in { 1, -1 } do
		local pts = Mesh.curve({ V3(s * 13, 3, 0), V3(s * 16, 1, 12), V3(s * 13, -1, 22), V3(s * 10, -2, 33) }, 5)
		for i = 1, #pts - 1 do
			for _, o in { -2.6, 2.6 } do
				local d = (pts[i + 1] - pts[i]).Unit
				local side = d:Cross(Vector3.yAxis).Unit * o
				Shapes.beam(b, pts[i] + side, pts[i + 1] + side + d * 0.3, 1, 3, P.Iron)
			end
		end
	end
	return b:build({ smooth = 20, material = Metal })
end
jobs.troughFlow = function()
	local b = Mesh.new()
	for _, s in { 1, -1 } do
		local pts = Mesh.curve({ V3(s * 13, 3, 0), V3(s * 16, 1, 12), V3(s * 13, -1, 22), V3(s * 10, -2, 33) }, 5)
		for i = 1, #pts - 1 do
			Shapes.beam(b, pts[i], pts[i + 1], 4.6, 1.4, P.Molten:Lerp(P.Ember, (i % 3) / 3), 0.1)
		end
	end
	return b:build({ smooth = 60, material = Enum.Material.Neon })
end

---------------------------------------------------------------------------------------------------- pit stands

jobs.stand = function() -- a quarter of terraced seating, centred on angle 0 (+X); origin at the pit centre
	local b = Mesh.new()
	local span = rad(47)
	for t = 0, 3 do
		local r0 = 52 + t * 4.2
		local y = 0.5 + t * 3
		for i = -5, 4 do
			local a0 = i / 5 * span
			local a1 = (i + 1) / 5 * span
			Shapes.sector(
				b,
				V3(0, y, 0),
				r0,
				r0 + 4.4,
				a0 + 0.004,
				a1 - 0.004,
				1.1,
				0.14,
				if i % 2 == 0 then P.Wood else P.Wood:Lerp(P.WoodDark, 0.35)
			)
			Shapes.sector(b, V3(0, y - 1.1, 0), r0 + 0.5, r0 + 4.2, a0, a1, 3, 0.1, P.IronDark)
		end
	end
	for i = -5, 5 do
		local a = i / 5 * span
		local c, s = cos(a), sin(a)
		Shapes.beam(b, V3(c * 51.6, -20, s * 51.6), V3(c * 51.6, 3.6, s * 51.6), 0.9, 0.9, P.Iron)
		Shapes.beam(b, V3(c * 69.4, -20, s * 69.4), V3(c * 69.4, 24, s * 69.4), 1.3, 1.3, P.Iron)
		b:blob(V3(1.2, 1.2, 1.2), 1, CF(c * 51.6, 4, s * 51.6), P.Brass)
		if i < 5 then
			local a2 = (i + 1) / 5 * span
			for _, y in { 1.8, 3.4 } do
				Shapes.beam(b, V3(c * 51.6, y, s * 51.6), V3(cos(a2) * 51.6, y, sin(a2) * 51.6), 0.45, 0.45, P.IronPale)
			end
		end
	end
	b:shade({ low = 0.85, high = 1.05, under = 0.7 })
	return b:build({ smooth = 20, material = Smooth })
end

for i, pair in { { P.Coral, CLOTH }, { P.Teal, CLOTH }, { P.Ember, CLOTH } } do
	jobs["canopy" .. i] = function() -- one bay of the stand roof
		local b = Mesh.new()
		Shapes.awning(b, 13, 15, 5.4, 6, pair[1], pair[2], CFrame.identity)
		return b:build({ smooth = 60, material = Smooth })
	end
	jobs["stallTop" .. i] = function()
		local b = Mesh.new()
		Shapes.awning(b, 13, 9, 2.4, 7, pair[1], pair[2], CFrame.identity)
		return b:build({ smooth = 60, material = Smooth })
	end
end

-- Stout smiths of the crowd. Origin at the feet, facing -Z.
local function smith(coat: Color3, beard: Color3, hat: number, skin: Color3): () -> MeshPart?
	return function()
		local b = Mesh.new()
		b:loft({
			up(0, 1.7, 1.3, 12, 2.4),
			up(0.9, 2.5, 1.9, 12, 2.4),
			up(1.9, 2.7, 2, 12, 2.4),
			up(2.7, 2.1, 1.6, 12, 2.2),
		}, { P.LeatherDark, coat, coat, coat })
		b:box(V3(1.6, 1.7, 0.3), 0.12, CF(0, 1.2, -1), P.Leather)
		b:blob(V3(1.7, 1.6, 1.6), 1, CF(0, 3.4, 0), skin)
		b:blob(V3(1.6, 1.5, 1), 1, CF(0, 2.75, -0.55), beard, Mesh.rough(0.2, 2.2, 3))
		b:blob(V3(0.5, 0.45, 0.5), 1, CF(0, 3.35, -0.85), skin:Lerp(P.Coral, 0.35))
		for _, s in { 1, -1 } do
			b:blob(V3(0.22, 0.28, 0.16), 1, CF(s * 0.34, 3.72, -0.72), P.IronDeep)
			b:tube(
				{ V3(s * 1.2, 2.3, 0), V3(s * 1.7, 2.6, -0.4), V3(s * 1.5, 3.4, -0.8) },
				0.36,
				7,
				coat:Lerp(P.IronDeep, 0.15)
			)
			b:blob(V3(0.7, 0.7, 0.7), 1, CF(s * 1.5, 3.7, -0.85), P.LeatherDark)
		end
		if hat == 1 then
			b:lathe({ V2(1, 3.8), V2(1.05, 4.1), V2(0.8, 4.7), V2(0, 5) }, 10, nil, P.IronPale)
			b:lathe({ V2(1.05, 3.75), V2(1.2, 3.85), V2(1.2, 4), V2(1, 4.1) }, 10, nil, P.Brass)
		elseif hat == 2 then
			b:lathe({ V2(1, 3.85), V2(0.9, 4.4), V2(0.4, 5.2), V2(0, 5.6) }, 9, ANG(0.1, 0, 0.08), P.Red)
		else
			b:tube({ V3(-0.9, 4, -0.5), V3(0, 4.15, -0.9), V3(0.9, 4, -0.5) }, 0.22, 6, P.Brass)
			b:blob(V3(1.75, 0.9, 1.7), 1, CF(0, 4, 0.12), beard)
		end
		b:shade({ low = 0.7, high = 1.12 })
		return b:build({ smooth = 50, material = Smooth })
	end
end
jobs.smith1 = smith(P.TealDark, Color3.fromRGB(196, 92, 44), 1, Color3.fromRGB(232, 172, 132))
jobs.smith2 = smith(Color3.fromRGB(150, 62, 54), Color3.fromRGB(226, 214, 200), 2, Color3.fromRGB(172, 112, 82))
jobs.smith3 = smith(Color3.fromRGB(104, 84, 128), Color3.fromRGB(74, 48, 42), 3, Color3.fromRGB(214, 150, 108))

---------------------------------------------------------------------------------------------------- hub props

jobs.bellTower = function() -- strength tester; front -> +Z, 0 m at y 4, 30 m at y 31
	local b = Mesh.new()
	local I = Color3.fromRGB(96, 86, 110)
	b:box(V3(15.6, 1.6, 7), 0.4, CF(0, 0.8, 0.4), P.Basalt)
	b:box(V3(14.2, 1.4, 5.4), 0.35, CF(0, 2.2, 0.2), I)
	b:box(V3(14.6, 0.5, 5.8), 0.15, CF(0, 3.1, 0.2), P.Brass)
	for _, s in { 1, -1 } do
		-- riveted columns with teal collars, leaning on buttresses
		b:box(V3(1.3, 32, 1.6), 0.25, CF(s * 6.7, 19, 0), I)
		b:box(V3(0.5, 32, 2.1), 0.12, CF(s * 6.7, 19, 0), P.IronDark)
		for i = 0, 3 do
			b:box(V3(1.9, 1.1, 2.4), 0.25, CF(s * 6.7, 7 + i * 8, 0), P.Teal)
			b:box(V3(0.5, 0.5, 2.9), 0.15, CF(s * 6.7, 7 + i * 8, 0), P.Brass)
		end
		Shapes.beam(b, V3(s * 6.7, 15, -0.6), V3(s * 9.2, 1, -1.4), 0.9, 0.9, P.IronDark)
		b:box(V3(2.2, 1.2, 2.2), 0.3, CF(s * 9.2, 0.6, -1.4), P.Basalt)
		-- yoke that carries the bell
		Shapes.beam(b, V3(s * 6.7, 34.6, 0), V3(s * 3.6, 40.2, 0), 1.1, 1.3, I)
	end
	b:box(V3(9, 1.5, 1.9), 0.35, CF(0, 40.6, 0), P.Teal)
	b:box(V3(2, 2.2, 2.4), 0.4, CF(0, 40.6, 0), P.Brass)
	b:lathe({ V2(0, 44.4), V2(0.5, 43), V2(0.3, 42.4), V2(0.9, 41.6) }, 8, nil, P.Brass)
	-- the slate's frame and the puck's twin rails
	b:box(V3(13.2, 0.7, 1.4), 0.2, CF(0, 34.2, 0), P.Brass)
	for _, x in { -0.85, 0.85 } do
		b:box(V3(0.28, 28.4, 0.5), 0.08, CF(x, 17.9, 0.75), P.Brass)
	end
	-- lamp arm
	Shapes.beam(b, V3(0, 15.4, 0.2), V3(0, 15.4, 4.4), 0.7, 0.7, P.IronDark)
	Shapes.beam(b, V3(0, 12.4, 0.4), V3(0, 15.2, 3.2), 0.4, 0.4, P.IronDark)
	b:shade({ low = 0.82, high = 1.1 })
	return b:build({ smooth = 24, material = Metal })
end
jobs.bellRungs = function() -- one painted tooth per metre, a long one every five
	local b = Mesh.new()
	local bands = { P.Teal, P.Bone, P.Molten, P.Ember, P.Coral, P.Red }
	for m = 1, 30 do
		local big = m % 5 == 0
		local color = bands[math.clamp(math.ceil(m / 5), 1, 6)]
		for _, s in { 1, -1 } do
			local w = if big then 1.3 else 0.55
			b:box(V3(w, if big then 0.34 else 0.2, 0.3), 0.06, CF(s * (1.12 + w / 2), 4 + m * 0.9, 0.55), color)
		end
	end
	return b:build({ smooth = 20, material = Smooth })
end
jobs.bigBell = function() -- origin at the crown, where it swings
	local b = Mesh.new()
	b:lathe({
		V2(0, -4.4),
		V2(2.2, -4.5),
		V2(2.75, -4.9),
		V2(2.6, -4.3),
		V2(2, -3.3),
		V2(1.75, -1.9),
		V2(1.5, -0.9),
		V2(0.7, -0.35),
		V2(0, -0.3),
	}, 18, nil, { P.IronDark, P.IronDark, P.Brass, P.Brass, P.Molten, P.Brass, P.Brass, P.Brass, P.Brass })
	b:lathe({ V2(0.3, -5.7), V2(0.62, -5.4), V2(0.5, -4.9), V2(0.2, -4.4) }, 10, nil, P.IronDark)
	b:box(V3(0.8, 0.9, 0.8), 0.2, nil, P.IronDark)
	b:shade({ low = 0.75, high = 1.15 })
	return b:build({ smooth = 50, material = Metal })
end
jobs.bellPuck = function()
	local b = Mesh.new()
	b:box(V3(2.3, 0.9, 0.9), 0.25, nil, P.EmberDeep)
	b:box(V3(1.5, 1.4, 1.1), 0.3, nil, P.Molten)
	return b:build({ smooth = 20, material = Enum.Material.Neon })
end
jobs.bellLampArm = function() -- pivot at the origin, hammer head hanging 7 down
	local b = Mesh.new()
	b:tube({ V3(0, 0, 0), V3(0, -6, 0) }, 0.2, 8, P.Wood)
	b:lathe({ V2(0.55, -0.4), V2(0.7, 0), V2(0.55, 0.4) }, 10, CF(0, 0, 0) * ANG(pi / 2, 0, 0), P.Brass)
	b:box(V3(3, 1.5, 1.5), 0.3, CF(0, -6.6, 0), P.Iron)
	for _, s in { 1, -1 } do
		b:box(V3(0.4, 1.8, 1.8), 0.15, CF(s * 1.35, -6.6, 0), P.Brass)
	end
	b:shade({ low = 0.8, high = 1.1 })
	return b:build({ smooth = 24, material = Metal })
end
jobs.bellLampGlow = function()
	local b = Mesh.new()
	b:box(V3(1.7, 1, 1.75), 0.2, CF(0, -6.6, 0), Color3.new(1, 1, 1))
	b:lathe({ V2(0, -8.2), V2(0.5, -7.8), V2(0.55, -7.4), V2(0, -7.2) }, 8, nil, Color3.new(1, 1, 1))
	return b:build({ smooth = 24, material = Enum.Material.Neon })
end
jobs.bellPad = function() -- strike pad: iron ring with a brass anvil face
	local b = Mesh.new()
	b:lathe({ V2(3.6, 0), V2(3.4, 0.35), V2(2.7, 0.42), V2(2.6, 0.3), V2(0, 0.3) }, 24, nil, {
		P.IronDark,
		P.Teal,
		P.Iron,
		P.IronDark,
		P.IronDark,
	})
	for i = 0, 7 do
		b:lathe({ V2(0.22, 0.3), V2(0.18, 0.55), V2(0, 0.6) }, 6, ANG(0, i / 8 * 2 * pi, 0) * CF(3.05, 0, 0), P.Brass)
	end
	b:shade({ low = 0.85, high = 1.08 })
	return b:build({ smooth = 24, material = Metal })
end

jobs.lantern = function() -- origin at the hook
	local b = Mesh.new()
	b:lathe({ V2(0.9, -2.5), V2(1, -2.3), V2(0.8, -2.2) }, 6, nil, P.IronDark)
	b:lathe({ V2(0.95, -0.75), V2(1.1, -0.65), V2(0.3, -0.1), V2(0, 0) }, 6, nil, P.IronDark)
	for i = 0, 5 do
		local a = i / 6 * 2 * pi
		Shapes.beam(
			b,
			V3(cos(a) * 0.85, -2.3, sin(a) * 0.85),
			V3(cos(a) * 0.85, -0.7, sin(a) * 0.85),
			0.14,
			0.14,
			P.IronDark
		)
	end
	return b:build({ smooth = 20, material = Metal })
end
jobs.lanternGlow = function()
	local b = Mesh.new()
	b:lathe({ V2(0.6, -2.2), V2(0.74, -1.5), V2(0.6, -0.75), V2(0, -0.7) }, 8, nil, Color3.fromRGB(236, 104, 26))
	return b:build({ smooth = 60, material = Enum.Material.Neon })
end

jobs.gate = function() -- two brazier towers either side of the pit road; the landmark is framed between them
	local b = Mesh.new()
	local I = Color3.fromRGB(104, 92, 116)
	for _, s in { 1, -1 } do
		local x = s * 13.5
		b:box(V3(5, 2, 5), 0.35, CF(x, 1, 0), P.Basalt)
		b:box(V3(4, 1, 4), 0.25, CF(x, 2.4, 0), I)
		b:lathe({ V2(1.7, 2.8), V2(1.15, 5), V2(1, 11), V2(1.5, 13) }, 8, CF(x, 0, 0), I)
		for _, y in { 4.6, 10.6 } do
			b:lathe(
				{ V2(1.5, y - 0.5), V2(1.75, y - 0.2), V2(1.75, y + 0.2), V2(1.5, y + 0.5) },
				8,
				CF(x, 0, 0),
				P.Teal
			)
		end
		b:lathe(
			{ V2(1, 12.6), V2(2.7, 14.4), V2(3.1, 16), V2(2.6, 16), V2(1.6, 15) },
			10,
			CF(x, 0, 0),
			{ P.IronDark, P.Iron, P.Brass, P.IronDark, P.EmberDeep }
		)
		for i = 0, 4 do
			local a = i / 5 * pi * 2
			b:tube({
				V3(x + cos(a) * 2.9, 15, sin(a) * 2.9),
				V3(x + cos(a) * 3.3, 17, sin(a) * 3.3),
				V3(x + cos(a) * 2.7, 18.4, sin(a) * 2.7),
			}, 0.24, 5, P.IronDark)
		end
		-- lantern arm, reaching out over the road
		Shapes.beam(b, V3(x, 11, 0), V3(x - s * 4.4, 13.2, 0), 0.5, 0.5, P.IronDark)
	end
	b:shade({ low = 0.8, high = 1.08 })
	return b:build({ smooth = 22, material = Metal })
end

jobs.coals = function() -- the glowing heap in a brazier; origin at the bowl's lip
	local b = Mesh.new()
	b:blob(V3(4.6, 1.8, 4.6), 2, nil, P.Ember, Mesh.rough(0.2, 2, 4))
	return b:build({ smooth = 10, material = Enum.Material.Neon })
end

jobs.bridge = function() -- plank road stepping down from the hub (y 0) to the pit (y -7); runs to -Z
	local b = Mesh.new()
	local len = 16
	for i = 0, 13 do
		local t = i / 13
		b:box(
			V3(12.6, 0.7, 1.05),
			0.1,
			CF(0, -0.35 - 6.8 * t, -t * len),
			if i % 3 == 1 then P.WoodDark:Lerp(P.Wood, 0.4) else P.Wood
		)
	end
	for _, s in { 1, -1 } do
		Shapes.beam(b, V3(s * 6.4, -1, 1), V3(s * 6.4, -8, -len - 1), 0.8, 1.4, P.Iron)
		for i = 0, 3 do
			local t = i / 3
			Shapes.beam(b, V3(s * 6.4, -1 - 6.8 * t, -t * len), V3(s * 6.4, 3 - 6.8 * t, -t * len), 0.6, 0.6, P.Iron)
			b:blob(V3(1, 1, 1), 1, CF(s * 6.4, 3.3 - 6.8 * t, -t * len), P.Brass)
		end
		Shapes.chain(b, V3(s * 6.4, 2.6, 0), V3(s * 6.4, -4.2, -len), 0.8, 0.9, P.IronPale)
	end
	b:shade({ low = 0.8, high = 1.05 })
	return b:build({ smooth = 22, material = Smooth })
end

jobs.workAnvil = function() -- the player's own anvil on a banded stump
	local b = Mesh.new()
	b:lathe({ V2(2.5, 0), V2(2.2, 0.5), V2(2.1, 2), V2(0, 2) }, 14, nil, P.Wood)
	b:lathe({ V2(2.3, 0.7), V2(2.42, 0.8), V2(2.4, 1.3), V2(2.2, 1.4) }, 14, nil, P.IronDark)
	local I = Color3.fromRGB(126, 114, 136)
	b:loft({
		up(2, 3.6, 2, 20, 6),
		up(2.4, 3.4, 1.9, 20, 6),
		up(3, 2, 1.1, 20, 4),
		up(3.5, 2.2, 1.2, 20, 4),
		up(3.9, 3.8, 1.6, 20, 7),
		up(4.7, 3.8, 1.6, 20, 7),
	}, { P.IronDark, I, I, I, I, P.IronPale })
	local horn = {}
	for i = 0, 6 do
		local t = i / 6
		local s = 1 - t ^ 1.7
		horn[i + 1] = Mesh.ring(
			CFrame.lookAt(V3(-1.8 - t * 2.1, 4.35 + t * t * 0.3, 0), V3(-9, 4.35 + t * t * 0.3, 0)),
			1.4 * s + 0.08,
			0.75 * s + 0.06,
			14,
			2.4
		)
	end
	b:loft(horn, P.IronPale)
	-- a hot billet waiting on the face
	b:box(V3(1.9, 0.34, 0.5), 0.08, CF(0.4, 4.86, 0) * ANG(0, 0.3, 0), P.Molten)
	b:shade({ low = 0.8, high = 1.1 })
	return b:build({ smooth = 34, material = Metal })
end

jobs.forgeStall = function() -- posts, tool rack, quench trough behind the anvil; origin on the ground, front -> +Z
	local b = Mesh.new()
	for _, s in { 1, -1 } do
		Shapes.beam(b, V3(s * 6, 0, -3.4), V3(s * 6, 10.4, -3.4), 0.8, 0.8, P.WoodDark)
		Shapes.beam(b, V3(s * 6, 0, 3.6), V3(s * 6, 8.2, 3.6), 0.8, 0.8, P.WoodDark)
		b:box(V3(1.3, 0.8, 1.3), 0.15, CF(s * 6, 0.4, -3.4), P.IronDark)
		b:box(V3(1.3, 0.8, 1.3), 0.15, CF(s * 6, 0.4, 3.6), P.IronDark)
	end
	Shapes.beam(b, V3(-6, 6.6, -3.4), V3(6, 6.6, -3.4), 0.5, 0.6, P.Wood)
	Shapes.beam(b, V3(-6, 3.4, -3.4), V3(6, 3.4, -3.4), 0.5, 0.6, P.Wood)
	for i = 0, 5 do -- hanging tools
		local x = -4.6 + i * 1.8
		Shapes.beam(b, V3(x, 6.4, -3), V3(x, 4.2, -3), 0.22, 0.22, P.Wood)
		if i % 3 == 0 then
			b:box(V3(1.3, 0.7, 0.7), 0.1, CF(x, 4.1, -3), P.IronPale)
		elseif i % 3 == 1 then
			b:tube({ V3(x, 4.4, -3), V3(x - 0.5, 3.9, -3), V3(x - 0.15, 3.3, -3) }, 0.12, 6, P.IronPale)
			b:tube({ V3(x, 4.4, -3), V3(x + 0.5, 3.9, -3), V3(x + 0.15, 3.3, -3) }, 0.12, 6, P.IronPale)
		else
			Shapes.cog(b, 0.65, 8, 0.25, CF(x, 4, -3), P.Brass)
		end
	end
	Shapes.barrel(b, CF(4.4, 0, 0.8), 1.2, 2.8)
	b:lathe({ V2(0.86, 0), V2(0, 0.02) }, 12, CF(4.4, 2.6, 0.8), P.Teal)
	Shapes.crate(b, CF(-4.8, 0, -1.6) * ANG(0, 0.3, 0), 2.1)
	b:shade({ low = 0.75, high = 1.08 })
	return b:build({ smooth = 25, material = Smooth })
end

jobs.bellowsBody = function()
	local b = Mesh.new()
	for i = 0, 5 do
		local y = i * 0.42
		local w = 3 + (if i % 2 == 0 then 0.5 else 0)
		b:lathe(
			{ V2(w * 0.5, y), V2(w * 0.62, y + 0.2), V2(w * 0.5, y + 0.42) },
			16,
			nil,
			if i % 2 == 0 then P.Leather else P.LeatherDark
		)
	end
	b:lathe({ V2(0, 2.4), V2(1.9, 2.42), V2(1.95, 2.7), V2(1.7, 2.85), V2(0, 2.85) }, 16, nil, P.Wood)
	b:shade()
	return b:build({ smooth = 30, material = Smooth })
end

jobs.smelter = function() -- pot-bellied furnace with a chimney; mouth faces +Z
	local b = Mesh.new()
	local brick = Color3.fromRGB(150, 84, 72)
	b:lathe(
		{
			V2(5.2, 0),
			V2(5.2, 1.4),
			V2(4.5, 1.8),
			V2(5, 4.6),
			V2(4.2, 8),
			V2(2.5, 10),
			V2(2, 13),
			V2(1.9, 19),
			V2(2.5, 19.4),
			V2(2.5, 20.6),
			V2(1.6, 20.6),
			V2(1.4, 19),
		},
		16,
		nil,
		{
			P.BasaltDark,
			P.Basalt,
			brick,
			brick,
			brick:Lerp(P.Iron, 0.4),
			P.Iron,
			P.Iron,
			P.Iron,
			P.Brass,
			P.Brass,
			P.IronDark,
			P.IronDeep,
		}
	)
	for _, y in { 3, 6.4 } do
		local r = if y < 4 then 4.95 else 4.75
		b:lathe(
			{ V2(r - 0.1, y), V2(r + 0.25, y + 0.1), V2(r + 0.25, y + 0.7), V2(r - 0.1, y + 0.8) },
			16,
			nil,
			P.IronDark
		)
	end
	-- mouth frame
	local pts = {}
	for i = 0, 10 do
		local a = i / 10 * pi
		table.insert(pts, V3(cos(a) * 2.2, 2.4 + sin(a) * 2.4, 4.9))
	end
	b:tube(pts, 0.42, 8, P.IronPale)
	b:box(V3(5.4, 0.8, 1.6), 0.2, CF(0, 2.1, 5.2), P.IronPale)
	b:tube(Mesh.curve({ V3(-4, 7, 0), V3(-6.4, 8, 0), V3(-6.8, 5, 0), V3(-6.8, 0, 0) }, 5), 0.7, 9, P.Teal)
	for _, y in { 1.4, 4.4 } do
		b:lathe({ V2(0.8, 0), V2(1.05, 0.1), V2(1.05, 0.5), V2(0.8, 0.6) }, 10, CF(-6.8, y, 0), P.Brass)
	end
	b:shade({ low = 0.8, high = 1.08, grain = 0.08 })
	return b:build({ smooth = 32, material = Smooth })
end
jobs.furnaceMouth = function()
	local b = Mesh.new()
	b:blob(V3(4, 4, 1), 2, CF(0, 3.5, 4.6), P.Ember:Lerp(P.Molten, 0.35))
	return b:build({ smooth = 60, material = Enum.Material.Neon })
end

jobs.merchant = function() -- wagon stall; counter faces -X
	local b = Mesh.new()
	b:box(V3(5, 0.7, 11), 0.15, CF(0.8, 1.7, 0), P.WoodDark)
	b:box(V3(1.4, 2.4, 11), 0.15, CF(-1.6, 2.5, 0), P.Teal:Lerp(P.IronDark, 0.2))
	b:box(V3(2.2, 0.4, 11.6), 0.12, CF(-1.7, 3.9, 0), P.Wood)
	for i = 0, 3 do
		b:box(V3(0.2, 1.7, 2.1), 0.1, CF(-2.35, 2.5, -4.1 + i * 2.75), P.Bone:Lerp(P.Brass, 0.4))
	end
	for _, z in { -5.2, 5.2 } do
		Shapes.beam(b, V3(-2, 0.4, z), V3(-2, 8.6, z), 0.5, 0.5, P.WoodDark)
		Shapes.beam(b, V3(3, 0.4, z), V3(3, 10.4, z), 0.5, 0.5, P.WoodDark)
		-- a cart wheel: wooden rim, six spokes, brass hub
		local out = if z > 0 then 1 else -1
		local hub = V3(0.6, 1.85, z + out * 0.55)
		for i = 0, 11 do
			local a0, a1 = i * pi / 6, (i + 1) * pi / 6
			local p0 = hub + V3(math.cos(a0) * 1.62, math.sin(a0) * 1.62, 0)
			local p1 = hub + V3(math.cos(a1) * 1.62, math.sin(a1) * 1.62, 0)
			local over = (p1 - p0).Unit * 0.08
			Shapes.beam(b, p0 - over, p1 + over, 0.34, 0.4, if i % 3 == 0 then P.Brass else P.Wood)
			if i % 2 == 0 then
				Shapes.beam(b, hub, p0, 0.22, 0.24, P.Wood)
			end
		end
		b:lathe(
			{ V2(0.42, -0.2), V2(0.46, 0.1), V2(0.3, 0.3), V2(0, 0.36) },
			10,
			CFrame.new(hub) * ANG(out * pi / 2, 0, 0),
			P.Brass
		)
	end
	-- wares
	b:lathe({ V2(0.5, 0), V2(0.75, 0.6), V2(0.35, 1.2), V2(0.5, 1.4), V2(0, 1.4) }, 10, CF(-1.7, 4.1, -3.4), P.Violet)
	b:lathe({ V2(0.4, 0), V2(0.6, 0.5), V2(0.3, 1), V2(0, 1) }, 10, CF(-1.4, 4.1, -2.2), P.Teal)
	b:box(V3(1.3, 0.5, 0.6), 0.08, CF(-1.7, 4.35, 0) * ANG(0, 0.4, 0), P.Brass)
	b:box(V3(1.3, 0.5, 0.6), 0.08, CF(-1.7, 4.85, 0.1) * ANG(0, -0.2, 0), P.Molten)
	Shapes.cog(b, 0.9, 10, 0.3, CF(-1.6, 5, 3) * ANG(0, pi / 2, 0), P.IronPale)
	Shapes.crate(b, CF(4.4, 0, 4) * ANG(0, 0.2, 0), 2.4)
	Shapes.barrel(b, CF(4.6, 0, 0.6), 1.2, 2.9)
	b:shade({ low = 0.8, high = 1.08 })
	return b:build({ smooth = 25, material = Smooth })
end

jobs.board = function() -- blueprint board; faces -X
	local b = Mesh.new()
	for _, z in { -4, 4 } do
		Shapes.beam(b, V3(0, 0, z), V3(0, 9.4, z), 0.9, 0.9, P.WoodDark)
		b:box(V3(1.6, 0.8, 1.6), 0.15, CF(0, 0.4, z), P.IronDark)
		b:lathe({ V2(0.6, 9.3), V2(0.7, 9.7), V2(0, 10.6) }, 8, CF(0, 0, z), P.Brass)
	end
	b:box(V3(0.5, 6, 8), 0.12, CF(0, 5.6, 0), P.Wood)
	Shapes.beam(b, V3(0, 8.9, -4.6), V3(0, 8.9, 4.6), 0.9, 0.7, P.WoodDark)
	local cols = { P.TealDeep, P.Bone, P.TealDark, P.Bone, P.TealDeep, P.TealDark }
	for i = 0, 5 do
		local z = -2.5 + (i % 3) * 2.5
		local y = if i < 3 then 7 else 4.2
		b:box(V3(0.08, 2.1, 1.8), 0.02, CF(-0.32, y, z) * ANG(((i * 7) % 5 - 2) * 0.04, 0, 0), cols[i + 1])
		b:blob(V3(0.2, 0.24, 0.24), 1, CF(-0.4, y + 0.9, z), P.Ember)
		local ink = if i % 2 == 1 and i < 5 then P.TealDark else P.Bone
		b:box(V3(0.05, 1.2, 0.16), 0.01, CF(-0.38, y - 0.1, z), ink)
		b:box(V3(0.05, 0.4, 0.8), 0.01, CF(-0.38, y + 0.4, z), ink)
	end
	b:shade({ low = 0.8, high = 1.08 })
	return b:build({ smooth = 22, material = Smooth })
end

jobs.chest = function() -- weekly strongbox; faces +X (towards the plaza)
	local b = Mesh.new()
	b:box(V3(3.4, 2.4, 4.8), 0.2, CF(0, 1.4, 0), Color3.fromRGB(150, 52, 44))
	local pts, half = {}, {}
	for i = 0, 8 do
		local a = i / 8 * pi
		table.insert(half, V2(cos(a) * 1.7, sin(a) * 1.3))
	end
	pts = half
	b:extrude(pts, 4.8, 0.16, CF(0, 2.6, 0), Color3.fromRGB(176, 64, 50))
	for _, z in { -2, 0, 2 } do
		b:box(V3(3.7, 2.6, 0.5), 0.1, CF(0, 1.4, z), P.Brass)
		local arc = {}
		for i = 0, 8 do
			local a = i / 8 * pi
			table.insert(arc, V3(cos(a) * 1.78, 2.6 + sin(a) * 1.38, z))
		end
		b:tube(arc, 0.26, 6, P.Brass)
	end
	b:box(V3(0.5, 1.2, 1.1), 0.12, CF(1.75, 2.4, 0), P.IronPale)
	b:blob(V3(0.3, 0.4, 0.3), 1, CF(2.02, 2.4, 0), P.IronDeep)
	b:shade({ low = 0.8, high = 1.1 })
	return b:build({ smooth = 30, material = Metal })
end

jobs.pad = function() -- a round iron hatch with arrow chevrons pointing -Z
	local b = Mesh.new()
	b:lathe(
		{ V2(4.4, 0), V2(4.4, 0.28), V2(4.1, 0.42), V2(3.5, 0.42), V2(3.4, 0.24), V2(0, 0.24) },
		24,
		nil,
		{ P.IronDark, P.Iron, P.Brass, P.Brass, P.IronDark, P.IronDark }
	)
	return b:build({ smooth = 24, material = Metal })
end
jobs.chevrons = function()
	local b = Mesh.new()
	for i = 0, 2 do
		local z = 1.7 - i * 1.5
		for _, s in { 1, -1 } do
			Shapes.beam(b, V3(s * 1.7, 0.32, z + 0.9), V3(0, 0.32, z), 0.55, 0.2, P.Molten, 0.05)
		end
	end
	return b:build({ smooth = 20, material = Enum.Material.Neon })
end

jobs.post = function() -- lamp post; hook at (1.6, 9.2, 0)
	local b = Mesh.new()
	b:box(V3(1.8, 1, 1.8), 0.2, CF(0, 0.5, 0), P.Basalt)
	b:lathe(
		{ V2(0.42, 1), V2(0.34, 5), V2(0.42, 5.2), V2(0.42, 5.6), V2(0.3, 5.8), V2(0.28, 10), V2(0, 10.4) },
		8,
		nil,
		P.Iron
	)
	b:tube(Mesh.curve({ V3(0, 9, 0), V3(0.7, 10, 0), V3(1.6, 10, 0), V3(1.6, 9.2, 0) }, 4), 0.16, 6, P.Iron)
	return b:build({ smooth = 30, material = Metal })
end

jobs.clutter = function() -- barrels, crates and a coal heap for the plaza's edge
	local b = Mesh.new()
	Shapes.barrel(b, CF(0, 0, 0), 1.3, 3)
	Shapes.barrel(b, CF(2.5, 0, 0.8), 1.2, 2.7)
	Shapes.crate(b, CF(-2.8, 0, 0.6) * ANG(0, 0.4, 0), 2.4)
	Shapes.crate(b, CF(-2.6, 2.4, 0.5) * ANG(0, 0.1, 0), 1.6)
	for i = 1, 9 do
		local a = i * 2.4
		local r = 0.55 * math.sqrt(i)
		b:blob(
			V3(1.5, 1.2, 1.4),
			1,
			CF(0.6 + cos(a) * r, 0.9 - r * 0.45, 2.9 + sin(a) * r * 0.7) * ANG(i, i * 2, 0),
			P.IronDark
		)
	end
	b:shade({ low = 0.75, high = 1.08 })
	return b:build({ smooth = 22, material = Smooth })
end

jobs.pipes = function() -- a run of copper pipework for platform edges
	local b = Mesh.new()
	b:tube(
		Mesh.curve({ V3(-6, -6, 0), V3(-6, 2.2, 0), V3(-4, 3, 0), V3(4, 3, 0), V3(6, 2.2, 0), V3(6, -6, 0) }, 5),
		0.75,
		9,
		P.Teal
	)
	b:tube(
		Mesh.curve({
			V3(-3, -6, 0.6),
			V3(-3, 4.4, 0.6),
			V3(-1.4, 5.4, 0.6),
			V3(2, 5.4, 0.6),
			V3(3.2, 4.4, 0.6),
			V3(3.2, -6, 0.6),
		}, 5),
		0.5,
		9,
		P.Brass
	)
	for _, x in { -2.4, 2.4 } do
		b:lathe(
			{ V2(0.8, -0.3), V2(1.1, -0.25), V2(1.1, 0.25), V2(0.8, 0.3) },
			10,
			CF(x, 3, 0) * ANG(0, 0, pi / 2),
			P.Brass
		)
	end
	b:lathe(
		{ V2(0, 0), V2(1.1, 0), V2(1.2, 0.3), V2(0.9, 0.5), V2(0, 0.5) },
		14,
		CF(0.3, 5.4, 1.1) * ANG(pi / 2, 0, 0),
		P.Bone
	)
	b:shade({ low = 0.8, high = 1.1 })
	return b:build({ smooth = 40, material = Metal })
end

jobs.banner = function() -- tall festival pennant on a pole; origin at its foot
	local b = Mesh.new()
	b:lathe(
		{ V2(0.4, 0), V2(0.3, 20), V2(0.7, 20.2), V2(0.7, 20.8), V2(0, 22) },
		8,
		nil,
		{ P.IronDark, P.Iron, P.Brass, P.Brass, P.Brass }
	)
	Shapes.beam(b, V3(0, 19, 0), V3(5.4, 19, 0), 0.35, 0.35, P.Iron)
	return b:build({ smooth = 30, material = Metal })
end
for i, pair in { { P.Coral, P.Molten }, { P.Teal, P.Bone } } do
	jobs["flag" .. i] = function() -- the cloth; origin at the pole end of the arm
		local b = Mesh.new()
		local out = { V2(0.4, 0), V2(0.4, -10), V2(1.6, -11.6), V2(2.8, -10.2), V2(4, -11.6), V2(5.2, -10), V2(5.2, 0) }
		b:extrude(out, 0.16, 0.04, nil, pair[1])
		b:extrude({ -- an anvil
			V2(-2.1, 0.9),
			V2(-0.95, 0.15),
			V2(-0.55, 0),
			V2(-0.6, -0.6),
			V2(-1.25, -1),
			V2(-1.25, -1.45),
			V2(1.25, -1.45),
			V2(1.25, -1),
			V2(0.6, -0.6),
			V2(0.55, 0),
			V2(1.6, 0.35),
			V2(1.6, 1),
		}, 0.3, 0.04, CF(2.85, -5.2, 0), pair[2])
		return b:build({ smooth = 30, material = Smooth })
	end
end

return Sculpt
