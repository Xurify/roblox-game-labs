--!strict
-- Everyone on the show, sculpted limb by limb. Each mesh is modelled round the centre of the limb it covers
-- (R6 proportions). White meshes are tinted per contestant.
local Client = script.Parent.Parent
local Mesh = require(Client:WaitForChild("Kit", 10):WaitForChild("Mesh", 10))
local P = require(Client:WaitForChild("Palette", 10))

local CastMeshes = {}
type B = typeof(Mesh.new())
local V3, V2, CF, ANG = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi = math.pi
local WHITE = Color3.new(1, 1, 1)
local rgb = Color3.fromRGB

-- rows: { y, width, depth, z?, x? } from the bottom up
local function up(b: B, rows: { { number } }, color: any, sides: number?, shape: number?, cf: CFrame?)
	local rings = {}
	for i, r in rows do
		rings[i] = Mesh.ring(
			(cf or CF()) * CF(r[5] or 0, r[1], r[4] or 0) * ANG(pi / 2, 0, 0),
			r[2],
			r[3],
			sides or 14,
			shape or 2.6
		)
	end
	b:loft(rings, color, true, true)
end

local function torso(): B
	local b = Mesh.new()
	up(b, {
		{ -1.12, 1.3, 0.8 },
		{ -0.95, 1.62, 1 },
		{ -0.55, 1.42, 0.9 },
		{ 0.1, 1.7, 1.04 },
		{ 0.62, 1.9, 1.08 },
		{ 0.92, 1.62, 0.96 },
		{ 1.06, 0.9, 0.7 },
	}, WHITE, 18)
	return b
end
local function torsoTrim(): B
	local b = Mesh.new()
	-- belt
	up(b, { { -0.74, 1.56, 1 }, { -0.7, 1.62, 1.06 }, { -0.5, 1.56, 1.02 }, { -0.46, 1.5, 0.96 } }, P.Chocolate, 18)
	b:box(V3(0.42, 0.34, 0.12), 0.05, CF(0, -0.6, -0.55), P.Mustard)
	b:box(V3(0.2, 0.14, 0.14), 0.02, CF(0, -0.6, -0.57), P.Chocolate)
	-- wide pointed collar over a rust neckline
	for side = -1, 1, 2 do
		local pts = { V2(0, 0), V2(0.72, 0.06), V2(0.5, 0.5), V2(0.06, 0.52) }
		local o = {}
		for i, q in pts do
			o[if side > 0 then i else #pts + 1 - i] = V2(q.X * side, q.Y)
		end
		b:extrude(o, 0.12, 0.03, CF(0, 0.5, -0.58) * ANG(-0.16, side * -0.1, side * -0.42), P.Cream)
	end
	up(b, { { 0.95, 0.96, 0.78 }, { 1.12, 0.8, 0.7 }, { 1.14, 0.66, 0.6 } }, P.Cream, 14)
	-- chest stripes that run right round
	for i, c in { P.Cream, P.Chocolate } do
		local y = 0.02 - i * 0.16
		up(b, {
			{ y - 0.07, 1.6 + 0.02, 1.02 },
			{ y - 0.06, 1.66, 1.06 },
			{ y + 0.06, 1.7, 1.08 },
			{ y + 0.07, 1.66, 1.02 },
		}, c, 18)
	end
	-- contestant number bib on the back
	b:box(V3(1.18, 0.98, 0.08), 0.04, CF(0, 0.3, 0.56), P.Cream)
	return b
end
local function arm(): B
	local b = Mesh.new()
	b:blob(V3(0.92, 0.84, 0.9), 2, CF(0, 0.66, 0), WHITE)
	up(
		b,
		{ { -0.72, 1.06, 1.06 }, { -0.62, 1.1, 1.1 }, { -0.25, 0.66, 0.68 }, { 0.3, 0.68, 0.72 }, { 0.8, 0.74, 0.78 } },
		WHITE,
		12
	)
	return b
end
local function hand(): B
	local b = Mesh.new()
	up(b, { { -0.95, 0.34, 0.36 }, { -0.62, 0.36, 0.38 } }, WHITE, 8)
	b:blob(V3(0.6, 0.56, 0.62), 2, CF(0, -1.02, -0.02), WHITE)
	b:blob(V3(0.22, 0.34, 0.24), 1, CF(0, -0.94, -0.3), WHITE)
	return b
end
local function leg(): B
	local b = Mesh.new()
	up(b, {
		{ -0.84, 1.18, 1.26, 0.02 },
		{ -0.74, 1.24, 1.32, 0.02 },
		{ -0.1, 0.78, 0.8 },
		{ 0.5, 0.86, 0.9 },
		{ 1.02, 0.9, 0.94 },
	}, WHITE, 14)
	return b
end
local function shoe(): B
	local b = Mesh.new()
	b:box(V3(0.78, 0.26, 1.26), 0.1, CF(0, -0.9, -0.16), P.Chocolate)
	b:box(V3(0.72, 0.3, 1.12), 0.12, CF(0, -0.72, -0.18), P.Tomato)
	return b
end
local function head(): B
	local b = Mesh.new()
	up(b, { { -0.86, 0.5, 0.5 }, { -0.6, 0.56, 0.56 } }, WHITE, 10)
	b:blob(V3(1.62, 1.6, 1.5), 3, CF(0, 0.06, 0), WHITE, function(d: Vector3): number
		return 1 + math.max(0, -d.Y) * 0.02 + (if d.Y < 0 then math.abs(d.X) * 0.05 else 0)
	end)
	for side = -1, 1, 2 do
		b:blob(V3(0.26, 0.42, 0.34), 1, CF(side * 0.82, 0, 0.04), WHITE)
	end
	b:blob(V3(0.28, 0.26, 0.3), 2, CF(0, -0.08, -0.78), rgb(255, 228, 216))
	return b
end

local INK = rgb(44, 26, 26)
local function face(kind: number): () -> B
	return function()
		local b = Mesh.new()
		local z = -0.66
		if kind == 3 then
			-- big gradient sunglasses
			for side = -1, 1, 2 do
				b:blob(V3(0.66, 0.56, 0.2), 2, CF(side * 0.36, 0.14, z - 0.04) * ANG(0, side * -0.3, 0), P.Mustard)
				b:blob(
					V3(0.54, 0.44, 0.2),
					2,
					CF(side * 0.36, 0.14, z - 0.09) * ANG(0, side * -0.3, 0),
					rgb(84, 40, 44)
				)
				b:blob(V3(0.14, 0.12, 0.08), 1, CF(side * 0.36 - 0.12, 0.24, z - 0.18), rgb(255, 214, 170))
			end
			b:box(V3(0.2, 0.08, 0.08), 0.02, CF(0, 0.18, z - 0.14), P.Mustard)
		else
			for side = -1, 1, 2 do
				b:blob(
					V3(0.4, 0.5, 0.18),
					2,
					CF(side * 0.33, 0.14, z - 0.01) * ANG(0, side * -0.34, 0),
					rgb(255, 252, 244)
				)
				b:blob(V3(0.23, 0.32, 0.12), 2, CF(side * 0.31, 0.12, z - 0.075) * ANG(0, side * -0.34, 0), INK)
				b:blob(V3(0.09, 0.1, 0.06), 1, CF(side * 0.31 + 0.05, 0.2, z - 0.135), WHITE)
				if kind == 2 or kind == 5 then
					b:box(
						V3(0.5, 0.09, 0.12),
						0.03,
						CF(side * 0.35, 0.4, z - 0.02) * ANG(0, side * -0.34, side * 0.12),
						if kind == 2 then rgb(70, 150, 160) else INK
					)
				else
					b:box(
						V3(0.4, 0.1, 0.12),
						0.04,
						CF(side * 0.34, 0.47, z + 0.02)
							* ANG(0, side * -0.34, side * (if kind == 4 then 0.3 else -0.12)),
						INK
					)
				end
			end
		end
		if kind == 1 or kind == 3 then
			-- moustache
			for side = -1, 1, 2 do
				b:tube(
					{ V3(0, -0.24, z - 0.12), V3(side * 0.2, -0.24, z - 0.1), V3(side * 0.4, -0.36, z + 0.02) },
					function(t: number): number
						return 0.11 - t * 0.07
					end,
					7,
					INK
				)
			end
			b:blob(V3(0.26, 0.1, 0.08), 1, CF(0, -0.42, z + 0.0), rgb(150, 50, 50))
		else
			-- open grin with teeth
			b:blob(V3(0.6, 0.34, 0.14), 2, CF(0, -0.38, z + 0.02), rgb(120, 30, 40))
			b:box(V3(0.44, 0.11, 0.08), 0.03, CF(0, -0.3, z - 0.05), WHITE)
			if kind == 2 or kind == 5 then
				for side = -1, 1, 2 do
					b:blob(V3(0.24, 0.16, 0.08), 1, CF(side * 0.54, -0.2, z + 0.12), rgb(240, 130, 120))
				end
			end
		end
		return b
	end
end

local function hair(kind: string): () -> B
	return function()
		local b = Mesh.new()
		local cap = function(rise: number, back: number)
			b:blob(V3(1.74, 1.3 + rise, 1.62), 3, CF(0, 0.32, 0.12), WHITE, function(d: Vector3): number
				local cut = math.clamp((d.Y + 0.35 + d.Z * back) * 3, 0.6, 1)
				return if d.Z < -0.55 and d.Y < 0.35 then 0.72 else cut
			end)
		end
		if kind == "Afro" then
			b:blob(V3(2.75, 2.5, 2.5), 3, CF(0, 0.62, 0.32), WHITE, Mesh.rough(0.09, 3, 5))
			up(
				b,
				{ { 0.34, 1.66, 1.56 }, { 0.36, 1.76, 1.66 }, { 0.62, 1.74, 1.64 }, { 0.64, 1.6, 1.5 } },
				rgb(255, 120, 80),
				18,
				2,
				ANG(0.12, 0, 0)
			)
		elseif kind == "Bob" then
			cap(0.3, 0.6)
			for side = -1, 1, 2 do
				b:tube(
					Mesh.curve({
						V3(side * 0.5, 0.86, -0.1),
						V3(side * 0.88, 0.3, 0),
						V3(side * 0.88, -0.35, 0.02),
						V3(side * 1.08, -0.62, -0.1),
					}, 4),
					function(t: number): number
						return 0.34 - t * 0.12
					end,
					8,
					WHITE
				)
			end
			b:blob(V3(1.7, 1.5, 0.8), 2, CF(0, -0.05, 0.56), WHITE)
		elseif kind == "Mullet" then
			cap(0.3, 0.8)
			b:blob(V3(1.5, 0.62, 0.7), 2, CF(0, 0.8, -0.44) * ANG(0.3, 0, 0), WHITE)
			b:loft({
				Mesh.ring(CF(0, 0.3, 0.56) * ANG(-pi / 2, 0, 0), 1.6, 0.6, 12, 2.4),
				Mesh.ring(CF(0, -0.5, 0.7) * ANG(-pi / 2, 0, 0), 1.5, 0.44, 12, 2.4),
				Mesh.ring(CF(0, -1.15, 0.9) * ANG(-pi / 2, 0, 0), 1.2, 0.2, 12, 2.4),
			}, WHITE, true, true)
		elseif kind == "Quiff" then
			cap(0.3, 0.8)
			b:tube(
				Mesh.curve({ V3(-0.6, 0.62, -0.5), V3(-0.1, 1.05, -0.72), V3(0.5, 1.12, -0.4), V3(0.62, 0.86, 0.2) }, 5),
				function(t: number): number
					return 0.3 + math.sin(t * pi) * 0.14
				end,
				9,
				WHITE
			)
			for side = -1, 1, 2 do
				b:box(V3(0.12, 0.6, 0.34), 0.05, CF(side * 0.8, -0.05, -0.2), WHITE)
			end
		elseif kind == "Buns" then
			cap(0.3, 0.7)
			for side = -1, 1, 2 do
				b:blob(V3(0.86, 0.86, 0.8), 2, CF(side * 0.86, 0.86, 0.2), WHITE, Mesh.rough(0.05, 3, 2))
			end
		else
			cap(0.1, 0.9)
		end
		return b
	end
end

local function hat(kind: string): () -> B
	return function()
		local b = Mesh.new()
		local dim = Color3.new(0.62, 0.6, 0.62)
		if kind == "Cap" then
			b:blob(V3(1.86, 1.3, 1.8), 3, CF(0, 0.56, 0.06), WHITE, function(d: Vector3): number
				return if d.Y < 0 then 0.94 else 1
			end)
			b:box(V3(1.4, 0.12, 0.9), 0.06, CF(0, 0.52, -1.06) * ANG(0.16, 0, 0), dim)
			b:box(V3(0.62, 0.42, 0.12), 0.05, CF(0, 0.86, -0.78) * ANG(-0.35, 0, 0), P.Cream)
		elseif kind == "Tall" then
			b:lathe({
				V2(0, 2.3),
				V2(1.0, 2.26),
				V2(1.02, 2.16),
				V2(0.8, 0.86),
				V2(1.42, 0.72),
				V2(1.48, 0.62),
				V2(1.4, 0.56),
				V2(0, 0.56),
			}, 22, nil, WHITE)
			b:lathe({ V2(0.86, 1.2), V2(0.9, 1.18), V2(0.87, 0.88), V2(0.8, 0.86) }, 22, nil, P.Mustard)
		elseif kind == "Helmet" then
			b:blob(V3(2.1, 1.8, 2), 3, CF(0, 0.34, 0.1), WHITE, function(d: Vector3): number
				return if d.Z < -0.45 and d.Y < 0.42 then 0.72 else 1
			end)
			b:tube(
				Mesh.curve({ V3(0, 0.6, -0.95), V3(0, 1.28, -0.2), V3(0, 1.1, 0.7), V3(0, 0.4, 1.14) }, 6),
				0.16,
				8,
				P.Cream
			)
			b:box(V3(1.5, 0.2, 0.2), 0.08, CF(0, 0.66, -0.86) * ANG(-0.2, 0, 0), P.Mustard)
		elseif kind == "Beanie" then
			b:blob(V3(1.84, 1.5, 1.78), 3, CF(0, 0.6, 0.08), WHITE)
			b:lathe({ V2(0.9, 0.62), V2(1.0, 0.6), V2(1.02, 0.34), V2(0.92, 0.28) }, 20, CF(0, 0, 0.06), dim)
			b:blob(V3(0.6, 0.6, 0.6), 2, CF(0, 1.46, 0.1), P.Cream, Mesh.rough(0.12, 4, 1))
		elseif kind == "Visor" then
			b:lathe({ V2(0.86, 0.62), V2(0.96, 0.6), V2(0.98, 0.3), V2(0.88, 0.28) }, 20, CF(0, 0, 0.04), WHITE)
			b:lathe(
				{ V2(1.5, 0.3), V2(1.52, 0.36), V2(0.8, 0.46), V2(0.8, 0.34), V2(1.5, 0.3) },
				20,
				CF(0, 0.02, -0.42),
				P.Orange
			)
			b:blob(V3(1.5, 0.7, 1.4), 2, CF(0, 0.66, 0.14), rgb(90, 50, 40))
		elseif kind == "Bucket" then
			b:lathe(
				{ V2(0, 1.32), V2(0.72, 1.28), V2(0.94, 0.62), V2(1.44, 0.28), V2(1.4, 0.2), V2(0, 0.4) },
				20,
				nil,
				{ WHITE, WHITE, WHITE, dim, dim, dim }
			)
			b:blob(V3(0.42, 0.42, 0.2), 1, CF(0.5, 0.86, -0.72), P.Tomato)
		elseif kind == "Beret" then
			b:blob(V3(2.2, 0.72, 2.1), 3, CF(0.18, 0.86, 0.1) * ANG(0, 0, -0.2), WHITE)
			b:lathe({ V2(0.84, 0.72), V2(0.92, 0.7), V2(0.92, 0.5), V2(0.82, 0.48) }, 18, nil, dim)
			b:tube({ V3(0.24, 1.1, 0.1), V3(0.34, 1.5, 0.1) }, 0.07, 6, dim)
		elseif kind == "Wide" then
			b:lathe({
				V2(0, 1.44),
				V2(0.4, 1.4),
				V2(0.74, 1.24),
				V2(0.88, 0.62),
				V2(1.62, 0.64),
				V2(1.8, 0.78),
				V2(1.78, 0.7),
				V2(1.5, 0.52),
				V2(0, 0.5),
			}, 22, nil, WHITE)
			b:lathe({ V2(0.86, 0.9), V2(0.92, 0.88), V2(0.96, 0.66), V2(0.86, 0.62) }, 22, nil, P.Chocolate)
			b:extrude({ V2(0, 0.24), V2(-0.22, 0), V2(0, -0.24), V2(0.22, 0) }, 0.1, 0.02, CF(0, 0.8, -0.96), P.Mustard)
		elseif kind == "Bow" then
			for side = -1, 1, 2 do
				b:blob(V3(0.9, 0.62, 0.36), 2, CF(side * 0.46, 1.16, -0.2) * ANG(0, 0, side * 0.3), WHITE)
			end
			b:blob(V3(0.34, 0.36, 0.42), 1, CF(0, 1.14, -0.24), dim)
		else
			-- crown
			b:lathe({ V2(0.82, 0.62), V2(0.96, 0.6), V2(1.0, 0.94), V2(0.9, 0.96), V2(0.82, 0.62) }, 20, nil, P.Mustard)
			for i = 0, 6 do
				local a = i / 7 * pi * 2
				local at = CF(math.sin(a) * 0.95, 1.1, math.cos(a) * 0.95) * ANG(0, a, 0)
				b:extrude({ V2(0, 0.42), V2(-0.36, -0.22), V2(0.36, -0.22) }, 0.12, 0.02, at, P.Mustard)
				b:blob(V3(0.22, 0.22, 0.22), 1, at * CF(0, 0.5, 0), if i % 2 == 0 then P.Tomato else P.Teal)
			end
		end
		return b
	end
end

-- shells that fit over a player's own avatar
local function shell(rows: { { number } }): () -> B
	return function()
		local b = Mesh.new()
		up(b, rows, WHITE, 14)
		return b
	end
end

-- ------------------------------------------------------------------ props in hand (origin at the grip, head up +Y)
local function mallet(gold: boolean): () -> B
	return function()
		local b = Mesh.new()
		local pad, rim = if gold then P.Mustard else P.Tomato, if gold then P.Light else P.Cream
		b:tube({ V3(0, -0.8, 0), V3(0, 2.6, 0) }, 0.15, 8, if gold then P.Cream else P.Walnut)
		b:blob(V3(0.42, 0.42, 0.42), 1, CF(0, -0.85, 0), rim)
		local across = CF(0, 2.75, 0) * ANG(pi / 2, 0, 0)
		b:lathe({
			V2(0, 1.25),
			V2(0.72, 1.2),
			V2(0.86, 1.02),
			V2(0.84, 0.74),
			V2(0.7, 0.7),
			V2(0.7, -0.7),
			V2(0.84, -0.74),
			V2(0.86, -1.02),
			V2(0.72, -1.2),
			V2(0, -1.25),
		}, 18, across, { rim, rim, rim, rim, pad, pad, rim, rim, rim, rim })
		b:lathe({ V2(0.7, 0.16), V2(0.74, 0.14), V2(0.74, -0.14), V2(0.7, -0.16) }, 18, across, rim)
		if gold then
			for i = 0, 5 do
				local a = i / 6 * pi * 2
				b:blob(V3(0.24, 0.24, 0.24), 1, across * CF(math.cos(a) * 0.72, 0.44, math.sin(a) * 0.72), P.Tomato)
				b:blob(V3(0.24, 0.24, 0.24), 1, across * CF(math.cos(a) * 0.72, -0.44, math.sin(a) * 0.72), P.Teal)
			end
		end
		return b
	end
end
local function launcher(): B
	local b = Mesh.new()
	-- a tin-can plunger gun; barrel points -Z
	b:lathe(
		{
			V2(0, 1.3),
			V2(0.4, 1.3),
			V2(0.42, 1.1),
			V2(0.34, 1.0),
			V2(0.34, -0.8),
			V2(0.44, -0.9),
			V2(0.4, -1.1),
			V2(0, -1.1),
		},
		14,
		CF(0, 0.3, -0.5) * ANG(-pi / 2, 0, 0),
		{ P.Mustard, P.Mustard, P.Mustard, P.Teal, P.Teal, P.Tomato, P.Tomato, P.Tomato }
	)
	b:box(V3(0.28, 0.8, 0.4), 0.1, CF(0, -0.25, 0.1) * ANG(-0.2, 0, 0), P.Walnut)
	return b
end
local function plunger(): B
	local b = Mesh.new()
	b:tube({ V3(0, 0, 1.4), V3(0, 0, -1) }, 0.12, 7, P.Mustard)
	b:lathe(
		{ V2(0, 0.5), V2(0.24, 0.46), V2(0.34, 0.2), V2(0.62, -0.2), V2(0.66, -0.36), V2(0.5, -0.3), V2(0, 0) },
		14,
		CF(0, 0, -1.1) * ANG(pi / 2, 0, 0),
		P.Tomato
	)
	return b
end

-- ------------------------------------------------------------------ the host
local function hostBody(): B
	local b = Mesh.new()
	local velvet = P.Tomato
	up(b, {
		{ -2.5, 0.2, 0.2 },
		{ -2.0, 0.7, 0.6 },
		{ -1.1, 1.3, 0.9 },
		{ -0.4, 1.3, 0.9 },
		{ 0.4, 1.9, 1.12 },
		{ 0.86, 1.9, 1.06 },
		{ 1.12, 0.7, 0.6 },
	}, { P.ChocolateDark, P.Chocolate, velvet, velvet, velvet, velvet, velvet }, 18)
	b:extrude({ V2(0, -0.9), V2(0.46, 0.9), V2(-0.46, 0.9) }, 0.14, 0.03, CF(0, 0.2, -0.52) * ANG(0.06, 0, 0), P.Cream)
	for side = -1, 1, 2 do
		local pts = { V2(0, -0.86), V2(0.62, 0.3), V2(0.4, 0.5), V2(0.5, 0.86), V2(0.22, 0.86) }
		local o = {}
		for i, q in pts do
			o[if side > 0 then i else #pts + 1 - i] = V2(q.X * side, q.Y)
		end
		b:extrude(o, 0.12, 0.03, CF(side * 0.08, 0.16, -0.6) * ANG(0.06, 0, 0), P.ChocolateDark)
		b:blob(V3(0.62, 0.44, 0.2), 1, CF(side * 0.3, 0.92, -0.66) * ANG(0, 0, side * 0.2), P.Mustard)
	end
	b:blob(V3(0.24, 0.26, 0.26), 1, CF(0, 0.92, -0.7), P.Orange)
	b:blob(V3(0.36, 0.36, 0.2), 1, CF(0.56, 0.42, -0.66), P.Cream)
	return b
end
local function hostHead(): B
	local b = Mesh.new()
	b:box(V3(3, 2.3, 1.7), 0.42, CF(0, 0.3, 0.1), P.Mustard)
	b:box(V3(2.1, 1.84, 0.3), 0.16, CF(-0.3, 0.3, -0.76), P.Cream)
	b:box(V3(1.82, 1.56, 0.3), 0.14, CF(-0.3, 0.3, -0.82), rgb(40, 60, 62))
	for i = 0, 1 do
		b:lathe(
			{ V2(0, 0.2), V2(0.2, 0.18), V2(0.24, 0), V2(0, 0) },
			12,
			CF(1.1, 0.78 - i * 0.56, -0.74) * ANG(-pi / 2, 0, 0),
			P.Tomato
		)
	end
	for i = 0, 2 do
		b:box(V3(0.44, 0.07, 0.08), 0.02, CF(1.1, -0.18 - i * 0.16, -0.76), P.Chocolate)
	end
	for side = -1, 1, 2 do
		b:tube({ V3(side * 0.1, 1.4, 0.1), V3(side * 0.9, 2.7, 0.2) }, 0.06, 6, P.ChocolateDark)
		b:blob(V3(0.32, 0.32, 0.32), 1, CF(side * 0.9, 2.72, 0.2), P.Tomato)
	end
	b:lathe({ V2(0, 1.7), V2(0.3, 1.66), V2(0.4, 1.4), V2(0, 1.3) }, 14, CF(0, 0, 0.1), P.Tomato)
	return b
end
local function hostArm(): B
	local b = Mesh.new()
	b:blob(V3(0.96, 0.9, 0.96), 2, CF(0, 0.6, 0), P.Tomato)
	up(b, { { -0.7, 0.9, 0.9 }, { -0.6, 0.94, 0.94 }, { 0.6, 0.72, 0.76 } }, P.Tomato, 12)
	up(b, { { -0.86, 0.6, 0.6 }, { -0.68, 0.66, 0.66 } }, P.Cream, 12)
	b:blob(V3(0.7, 0.66, 0.7), 2, CF(0, -1.05, 0), WHITE)
	return b
end
local function mic(): B
	local b = Mesh.new()
	b:tube({ V3(0, 0, 0.5), V3(0, 0, -0.9) }, 0.13, 8, P.ChocolateDark)
	b:blob(V3(0.6, 0.6, 0.66), 2, CF(0, 0, -1.15), P.CreamDark)
	b:lathe({ V2(0.2, 0.08), V2(0.32, 0), V2(0.2, -0.08) }, 12, CF(0, 0, -0.86) * ANG(pi / 2, 0, 0), P.Mustard)
	return b
end

local function build(fn: () -> B, smooth: number?, flat: boolean?): () -> MeshPart?
	return function()
		local b = fn()
		if not flat then
			b:shade({ low = 0.9, high = 1.04, under = 0.16 })
		end
		return b:build({ smooth = smooth or 50, material = Enum.Material.SmoothPlastic })
	end
end

CastMeshes.jobs = {
	Torso = build(torso),
	TorsoTrim = build(torsoTrim, 40),
	Arm = build(arm),
	Hand = build(hand),
	Leg = build(leg),
	Shoe = build(shoe),
	Head = build(head, 70),
	ShellTorso = build(shell({
		{ -1, 1.8, 1.9 },
		{ -0.92, 1.9, 2 },
		{ -0.4, 1.72, 1.86 },
		{ 0.3, 1.96, 1.98 },
		{ 0.86, 1.96, 1.94 },
		{ 1, 1.4, 1.5 },
	})),
	ShellUpper = build(shell({ { -1, 1.7, 1.7 }, { 0, 1.86, 1.86 }, { 0.8, 2, 2 }, { 1, 1.4, 1.4 } })),
	ShellFlare = build(shell({ { -1, 1.86, 1.86 }, { -0.9, 2, 2 }, { 0.2, 1.36, 1.36 }, { 1, 1.4, 1.4 } })),
	Mallet = build(mallet(false)),
	GoldMallet = build(mallet(true)),
	Launcher = build(launcher),
	Plunger = build(plunger),
	HostBody = build(hostBody),
	HostHead = build(hostHead, 40),
	HostArm = build(hostArm),
	HostMic = build(mic),
} :: { [string]: () -> MeshPart? }
for i = 1, 5 do
	CastMeshes.jobs["Face" .. i] = build(face(i), 60, true)
end
for _, k in { "Afro", "Bob", "Mullet", "Quiff", "Buns", "Short" } do
	CastMeshes.jobs["Hair" .. k] = build(hair(k), 60)
end
for _, k in { "Cap", "Tall", "Helmet", "Beanie", "Visor", "Bucket", "Beret", "Wide", "Bow", "Crown" } do
	CastMeshes.jobs["Hat" .. k] = build(hat(k), 45)
end

return CastMeshes
