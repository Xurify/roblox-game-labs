--!strict
-- Sculpted pieces of the main stage: arch, big set, curtains, risers, cranes, booths, audience.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Client = script.Parent.Parent
local Mesh = require(Client:WaitForChild("Kit", 10):WaitForChild("Mesh", 10))
local P = require(Client:WaitForChild("Palette", 10))
local PropMeshes = require(script.Parent:WaitForChild("PropMeshes", 10))
local Layout = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Layout", 10))

local HubMeshes = {}
type B = typeof(Mesh.new())
local V3, V2, CF, ANG = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi = math.pi
local rounded = PropMeshes.rounded
local METAL = Color3.fromRGB(86, 72, 70)
local DARK = Color3.fromRGB(46, 32, 34)
local WHITE = Color3.new(1, 1, 1)

local function band(b: B, inner: number, outer: number, depth: number, color: Color3)
	local rings = {}
	local function add(dir: Vector3, base: Vector3)
		table.insert(rings, {
			base + dir * inner + V3(0, 0, depth),
			base + dir * outer + V3(0, 0, depth),
			base + dir * outer,
			base + dir * inner,
		})
	end
	add(V3(1, 0, 0), V3(0, 0, 0))
	for i = 0, 40 do
		local a = i / 40 * pi
		add(V3(math.cos(a), math.sin(a), 0), V3(0, Layout.ArchY, 0))
	end
	add(V3(-1, 0, 0), V3(0, 0, 0))
	b:loft(rings, color, false, false)
end

local function arch(): B
	local b = Mesh.new()
	local r = Layout.ArchRadii
	for i = 1, 5 do
		band(b, r[i + 1], r[i], 7 - i * 1.1, P.Stripes[i])
	end
	return b
end

local function rays(): B
	local b = Mesh.new()
	local n = 23
	for i = 0, n - 1 do
		local a0, a1 = i / n * pi, (i + 1) / n * pi
		local long = if i % 2 == 0 then 82 else 72
		local col = if i % 2 == 0 then P.MustardDark else P.TomatoDark
		local z = if i % 2 == 0 then 0.6 else 0
		local function at(a: number, rr: number, zz: number): Vector3
			return V3(math.cos(a) * rr, Layout.ArchY + math.sin(a) * rr, zz)
		end
		local v = {
			b:vert(at(a0, 40, z), col),
			b:vert(at(a0, long, z), col),
			b:vert(at((a0 + a1) / 2, long + 3, z), col),
			b:vert(at(a1, long, z), col),
			b:vert(at(a1, 40, z), col),
		}
		b:quad(v[1], v[2], v[3], v[5])
		b:tri(v[3], v[4], v[5])
	end
	return b
end

local function bulbRow(offset: number): () -> B
	return function()
		local b = Mesh.new()
		for _, ringIndex in { 1, 6 } do
			local r = Layout.ArchRadii[ringIndex] + (if ringIndex == 1 then 0.4 else 0.6)
			local count = if ringIndex == 1 then 54 else 36
			for i = 0, count do
				if i % 3 == offset then
					local a = i / count * pi
					b:blob(
						V3(1.3, 1.3, 1.3),
						1,
						CF(math.cos(a) * r, Layout.ArchY + math.sin(a) * r, if ringIndex == 1 then 6 else 2.2),
						WHITE
					)
				end
			end
		end
		return b
	end
end

local function television(): B
	local b = Mesh.new()
	local s = Layout.ScreenSize
	local w, h = s.X + 9, s.Y + 4.4
	-- walnut cabinet, rounded like an old portable
	b:loft({
		Mesh.ring(CF(0, 0, -s.Z), w - 5, h - 5, 32, 5),
		Mesh.ring(CF(0, 0, -s.Z + 2), w - 1, h - 1, 32, 5),
		Mesh.ring(CF(0, 0, -0.8), w, h, 32, 5),
		Mesh.ring(CF(0, 0, 0), w - 0.8, h - 0.8, 32, 5),
	}, { P.Chocolate, P.Walnut, P.Walnut, P.Walnut }, true, true)
	-- cream bezel
	b:extrude(rounded(s.X + 2, s.Y + 1.6, 3, 6), 0.8, 0.3, CF(-3, 0, 0.1) * ANG(0, pi, 0), P.Cream)
	b:extrude(rounded(s.X + 0.4, s.Y + 0.2, 2.4, 6), 0.4, 0.1, CF(-3, 0, 0.5) * ANG(0, pi, 0), P.ChocolateDark)
	-- control strip: two dials, a speaker grille
	local x = w / 2 - 3
	b:extrude(rounded(4.6, h - 3.4, 1.4, 4), 0.6, 0.2, CF(x, 0, 0.1) * ANG(0, pi, 0), P.Mustard)
	for i, y in { 7.4, 2.8 } do
		b:lathe(
			{ V2(0, 0.9), V2(1.2, 0.9), V2(1.5, 0.6), V2(1.6, 0) },
			20,
			CF(x, y, 0.4) * ANG(pi / 2, 0, 0),
			{ P.Cream, P.Cream, P.Tomato, P.TomatoDark }
		)
		b:box(V3(0.3, 1.9, 0.5), 0.1, CF(x, y, 1.3) * ANG(0, 0, i * 0.8), P.Chocolate)
	end
	for i = 0, 6 do
		b:box(V3(3.2, 0.42, 0.3), 0.1, CF(x, -1 - i * 1.15, 0.5), P.Chocolate)
	end
	-- splayed legs
	for _, sx in { -1, 1 } do
		b:tube(
			{ V3(sx * (w / 2 - 6), -h / 2 + 0.6, -1.4), V3(sx * (w / 2 - 3.6), -Layout.ScreenCenter.Y + 3.1, -0.6) },
			function(t)
				return 0.75 - t * 0.35
			end,
			10,
			{ P.Walnut, P.Mustard }
		)
		b:tube(
			{ V3(sx * (w / 2 - 6), -h / 2 + 0.6, -7), V3(sx * (w / 2 - 3.6), -Layout.ScreenCenter.Y + 3.1, -8) },
			0.5,
			8,
			P.Walnut
		)
		-- rabbit ears
		b:tube({ V3(sx * 0.8, h / 2, -4), V3(sx * 10, h / 2 + 12, -4) }, 0.22, 6, P.CreamDark)
		b:blob(V3(1.5, 1.5, 1.5), 1, CF(sx * 10, h / 2 + 12, -4), P.Tomato)
	end
	b:blob(V3(6, 2.4, 4), 2, CF(0, h / 2, -4), P.Chocolate)
	return b
end

local function curtain(): B
	local b = Mesh.new()
	b:sheet(13, 34, 52, 10, function(x, z)
		local t = z / 34 + 0.5 -- 0 at the top
		local pinch = math.exp(-((t - 0.62) ^ 2) / 0.02)
		local f = math.sin(x * 2.6 + math.sin(t * 3) * 0.6) * (0.55 + t * 0.4) * (1 - pinch * 0.6)
		local lit = 0.62 + 0.38 * math.max(0, math.sin(x * 2.6 + 0.9))
		return f, P.dark(P.Tomato, lit * (1 - t * 0.25))
	end, CF(0, 17, 0) * ANG(pi / 2, 0, 0), true)
	b:tube(Mesh.curve({ V3(-6, 13.4, 1.4), V3(0, 12, 1.9), V3(6, 13.6, 1.4) }, 4), 0.4, 7, P.Mustard)
	return b
end

local function pelmet(): B
	-- scalloped valance across the top of the opening
	local b = Mesh.new()
	local n = 9
	for i = 1, n do
		local a = pi * (0.12 + 0.76 * (i - 0.5) / n)
		local r = 26.6
		b:blob(
			V3(9.4, 5.6, 1.8),
			2,
			CF(math.cos(a) * r, Layout.ArchY + math.sin(a) * r, 1.4) * ANG(0, 0, a - pi / 2),
			if i % 2 == 0 then P.Tomato else P.TomatoDark
		)
		b:blob(V3(1, 1.4, 1), 1, CF(math.cos(a) * (r - 3), Layout.ArchY + math.sin(a) * (r - 3), 1.6), P.Mustard)
	end
	return b
end

local function stage(): B
	local b = Mesh.new()
	local r = Layout.StageRadius
	local prof, cols = {}, {}
	local function p(x: number, y: number, c: Color3)
		table.insert(prof, V2(x, y))
		table.insert(cols, c)
	end
	local tread = { P.Teal, P.Mustard }
	for i = 1, 3 do
		local rr = r + (3 - i) * 3
		p(rr, i - 1, P.ChocolateDark)
		p(rr, i - 0.24, P.Chocolate)
		p(rr + 0.12, i - 0.24, P.Light)
		p(rr + 0.12, i - 0.02, P.Light)
		p(rr, i + 0.02, P.Cream)
		if i < 3 then
			p(rr, i + 0.02, tread[i])
			p(rr - 3, i + 0.02, tread[i])
		end
	end
	-- stage top: rings of the show's stripes
	local ringR = { r, 21, 17.6, 14.2, 10.8, 7.4, 4 }
	local ringC = { P.Cream, P.Tomato, P.Orange, P.Mustard, P.Cream, P.Teal, P.Tomato }
	for i, rr in ringR do
		p(rr, 3.02, ringC[i])
		p(ringR[i + 1] or 0, 3.02, ringC[i])
	end
	b:lathe(prof, 56, nil, cols)
	return b
end

local function floorArt(): B
	local b = Mesh.new()
	local R = Layout.HubRadius
	b:lathe(
		{ V2(R, 0), V2(62, 0), V2(62, 0), V2(60.6, 0), V2(60.6, 0), V2(0, 0) },
		64,
		nil,
		{ P.CreamDark, P.CreamDark, P.Teal, P.Teal, P.Cream, P.Cream }
	)
	-- the rainbow: down from the arch, round the floor and back up the other side
	local cz = 8
	for i = 1, 5 do
		local rOut, rIn = Layout.ArchRadii[i], Layout.ArchRadii[i + 1]
		local path: { { Vector3 } } = {}
		table.insert(path, { V3(rIn, 0, Layout.ArchZ), V3(rOut, 0, Layout.ArchZ) })
		for k = 0, 36 do
			local a = k / 36 * pi
			local d = V3(math.cos(a), 0, math.sin(a) * 0.72)
			table.insert(path, { V3(0, 0, cz) + d * rIn, V3(0, 0, cz) + d * rOut })
		end
		table.insert(path, { V3(-rIn, 0, Layout.ArchZ), V3(-rOut, 0, Layout.ArchZ) })
		local col = P.Stripes[i]
		for k = 1, #path - 1 do
			local a, c = path[k], path[k + 1]
			local y = V3(0, 0.05, 0)
			b:quad(b:vert(a[1] + y, col), b:vert(c[1] + y, col), b:vert(c[2] + y, col), b:vert(a[2] + y, col))
		end
	end
	return b
end

local function floorRim(): B
	-- low kerb with footlights around the whole lot
	local b = Mesh.new()
	b:lathe({
		V2(Layout.HubRadius + 1, -2),
		V2(Layout.HubRadius + 1, 1.2),
		V2(Layout.HubRadius - 0.6, 1.2),
		V2(Layout.HubRadius - 0.6, 0),
	}, 64, nil, { P.Chocolate, P.Tomato, P.Mustard, P.Chocolate })
	return b
end

local function risers(side: number): () -> B
	return function()
		local b = Mesh.new()
		local r = Layout.Risers
		for tier = 1, r.Tiers do
			local r0 = r.Inner + (tier - 1) * r.Depth
			local top = tier * r.Rise
			local low = top - r.Rise - 0.4
			local rings = {}
			for i = 0, 26 do
				local a = math.rad(r.From + i / 26 * (r.To - r.From))
				local d = V3(math.sin(a) * side, 0, -math.cos(a))
				table.insert(rings, {
					d * r0 + V3(0, low, 0),
					d * r0 + V3(0, top, 0),
					d * (r0 + r.Depth) + V3(0, top, 0),
					d * (r0 + r.Depth) + V3(0, math.min(low, 0), 0),
				})
			end
			if side > 0 then
				for _, ring in rings do
					ring[1], ring[2], ring[3], ring[4] = ring[4], ring[3], ring[2], ring[1]
				end
			end
			b:loft(rings, if tier % 2 == 1 then P.TealDark else P.Teal, true, true)
			-- cream nosing
			local lip = {}
			for i = 0, 26 do
				local a = math.rad(r.From + i / 26 * (r.To - r.From))
				table.insert(lip, V3(math.sin(a) * side, 0, -math.cos(a)) * r0 + V3(0, top - 0.1, 0))
			end
			b:tube(lip, 0.22, 5, P.Mustard)
		end
		return b
	end
end

-- Audience: small rounded people in dusky versions of the palette.
local function fan(kind: number): () -> B
	return function()
		local b = Mesh.new()
		local skin = ({
			Color3.fromRGB(196, 138, 98),
			Color3.fromRGB(120, 74, 52),
			Color3.fromRGB(224, 172, 128),
			Color3.fromRGB(150, 96, 66),
		})[kind]
		local shirt = ({ P.Tomato, P.Mustard, P.Cream, P.Orange })[kind]
		local hair = ({ P.ChocolateDark, P.Ink, P.Walnut, P.Mustard })[kind]
		b:loft({
			Mesh.ring(CF(0, 0, 0) * ANG(pi / 2, 0, 0), 2, 1.3, 12, 2),
			Mesh.ring(CF(0, 1.4, 0) * ANG(pi / 2, 0, 0), 1.9, 1.2, 12, 2),
			Mesh.ring(CF(0, 2.3, 0) * ANG(pi / 2, 0, 0), 1.2, 0.8, 12, 2),
		}, shirt, true, true)
		b:blob(V3(1.4, 1.5, 1.4), 2, CF(0, 3, 0), skin)
		local puff = ({ 2.6, 1.8, 1.7, 2.2 })[kind]
		b:blob(V3(puff, puff * 0.85, puff), 2, CF(0, 3.5, 0.28), hair)
		for _, s in { -1, 1 } do
			if kind % 2 == 1 then
				b:tube({ V3(s * 0.9, 1.9, 0), V3(s * 1.5, 2.9, -0.3), V3(s * 1.2, 4.3, -0.3) }, 0.26, 7, shirt)
				b:blob(V3(0.6, 0.6, 0.6), 1, CF(s * 1.2, 4.5, -0.3), skin)
			else
				b:tube({ V3(s * 0.9, 1.9, 0), V3(s * 1, 1.3, -0.8), V3(s * 0.3, 1.8, -1.2) }, 0.26, 7, shirt)
				b:blob(V3(0.6, 0.6, 0.6), 1, CF(s * 0.3, 1.9, -1.3), skin)
			end
		end
		return b
	end
end

local function craneBase(): B
	local b = Mesh.new()
	b:lathe({
		V2(0, 0),
		V2(3.4, 0),
		V2(3.4, 0.9),
		V2(2.6, 1.3),
		V2(1, 1.6),
		V2(0.8, 9),
		V2(1.3, 9.2),
		V2(1.3, 10),
		V2(0, 10),
	}, 20, nil, { DARK, DARK, P.Tomato, P.Tomato, P.Cream, P.Cream, P.Mustard, P.Mustard, P.Mustard })
	return b
end
local function craneBoom(): B
	-- pivot at the origin, camera out along -Z
	local b = Mesh.new()
	for _, x in { -0.5, 0.5 } do
		b:tube({ V3(x, 0.5, 8), V3(x, 0.5, -22) }, 0.18, 6, P.Cream)
		b:tube({ V3(x, -0.5, 8), V3(x, -0.2, -22) }, 0.18, 6, P.Cream)
	end
	for i = 0, 13 do
		local z = 7 - i * 2.1
		b:tube({ V3(-0.5, 0.5, z), V3(0.5, -0.4, z - 1) }, 0.1, 4, P.Tomato)
	end
	b:box(V3(2.6, 2.6, 3), 0.3, CF(0, 0, 8.6), P.Chocolate)
	b:box(V3(2.7, 0.6, 3.1), 0.1, CF(0, 0, 8.6), P.Mustard)
	b:tube({ V3(0, 0, -22), V3(0, -2, -22) }, 0.3, 8, METAL)
	return b
end
local function craneHead(): B
	local b = Mesh.new()
	b:box(V3(2, 2, 3.6), 0.35, CF(0, 0, 0), P.Teal)
	b:box(V3(2.1, 0.4, 3.7), 0.1, CF(0, -0.2, 0), P.Cream)
	b:lathe(
		{ V2(0, 0), V2(0.7, 0), V2(0.7, 1.2), V2(1, 1.4), V2(1, 1.9), V2(0, 1.7) },
		18,
		CF(0, 0, -1.6) * ANG(-pi / 2, 0, 0),
		{ DARK, DARK, DARK, P.Chocolate, P.Chocolate, Color3.fromRGB(150, 220, 226) }
	)
	b:lathe(
		{ V2(0.5, -0.3), V2(0.95, -0.3), V2(0.95, 0.3), V2(0.5, 0.3) },
		16,
		CF(0, 1.7, -0.6) * ANG(0, 0, pi / 2),
		DARK
	)
	b:lathe({ V2(0.5, -0.3), V2(0.95, -0.3), V2(0.95, 0.3), V2(0.5, 0.3) }, 16, CF(0, 1.7, 1) * ANG(0, 0, pi / 2), DARK)
	return b
end

local function truss(): B
	local b = Mesh.new()
	for _, o in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
		b:tube({ V3(-58, o[1], o[2]), V3(58, o[1], o[2]) }, 0.16, 5, METAL)
	end
	for i = 0, 28 do
		local x = -58 + i * 4
		b:tube({ V3(x, -1, 1), V3(x + 2, 1, 1), V3(x + 4, -1, 1) }, 0.1, 4, METAL)
	end
	for i = 0, 8 do
		local x = -44 + i * 11
		local col = if i % 2 == 0 then P.Tomato else P.Teal
		b:tube({ V3(x, -1, 0), V3(x, -2.2, 0) }, 0.15, 5, METAL)
		b:lathe(
			{ V2(0, -1.4), V2(0.9, -1.3), V2(1.2, 0.8), V2(1.45, 1.4), V2(1.2, 1.4), V2(0, 0.9) },
			14,
			CF(x, -3.2, 0) * ANG(pi * 0.8, 0, 0),
			{ DARK, col, col, col, P.Light, P.Light }
		)
	end
	for _, s in { -1, 1 } do
		for _, o in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
			b:tube({ V3(s * 58 + o[1], 1, o[2]), V3(s * 58 + o[1], -46, o[2]) }, 0.16, 5, METAL)
		end
		for i = 0, 11 do
			b:tube(
				{ V3(s * 58 - 1, -i * 4, 1), V3(s * 58 + 1, -i * 4 - 2, 1), V3(s * 58 - 1, -i * 4 - 4, 1) },
				0.1,
				4,
				METAL
			)
		end
	end
	return b
end

-- ------------------------------------------------------------------ booths
local function counter(b: B, w: number, d: number, h: number, a: Color3, c: Color3)
	b:box(V3(w, h, d), 0.4, CF(0, h / 2, 0), a)
	local n = math.floor(w / 1.5)
	for i = 1, n do
		if i % 2 == 0 then
			b:box(V3(w / n * 0.86, h - 0.9, 0.3), 0.12, CF((i - 0.5) / n * w - w / 2, h / 2 - 0.1, -d / 2 - 0.06), c)
		end
	end
	b:box(V3(w + 0.8, 0.45, d + 0.8), 0.18, CF(0, h + 0.1, 0), P.Walnut)
	b:box(V3(w + 0.3, 0.5, d + 0.3), 0.1, CF(0, 0.25, 0), P.Chocolate)
end
local function signFrame(b: B, w: number, y: number, z: number, color: Color3)
	for _, s in { -1, 1 } do
		b:tube({ V3(s * w * 0.42, 0, z + 0.4), V3(s * w * 0.42, y, z + 0.4) }, 0.24, 8, P.Chocolate)
	end
	b:extrude(rounded(w + 1.4, 4.4, 2, 6), 0.7, 0.18, CF(0, y + 0.6, z), color)
	b:extrude(rounded(w + 0.2, 3.2, 1.5, 6), 0.3, 0.08, CF(0, y + 0.6, z - 0.45), P.Cream)
	for i = 0, 9 do
		for _, s in { -1, 1 } do
			b:blob(V3(0.42, 0.42, 0.42), 1, CF((i / 9 - 0.5) * (w - 1.6), y + 0.6 + s * 1.85, z - 0.42), P.Light)
		end
	end
end

local function hatRow(b: B, y: number, z: number, xs: { number })
	local cols = { P.Tomato, P.Mustard, P.Teal, P.Orange, P.Cream }
	for i, x in xs do
		local c = cols[i % 5 + 1]
		b:lathe(
			{ V2(0, 0), V2(1.05, 0), V2(1.05, 0.14), V2(0.62, 0.2), V2(0.56, 0.95), V2(0, 1.05) },
			16,
			CF(x, y, z),
			{ c, c, c, P.Chocolate, c, c }
		)
	end
end

local booths: { [string]: () -> B } = {}
booths.wardrobe = function()
	local b = Mesh.new()
	b:box(V3(14, 0.5, 5), 0.15, CF(0, 0.25, 0), P.Tomato)
	-- rail of costumes
	b:tube({ V3(-6.4, 0.4, 0.6), V3(-6.4, 6.4, 0.6), V3(2.2, 6.4, 0.6), V3(2.2, 0.4, 0.6) }, 0.18, 8, P.Mustard)
	local cols = { P.Teal, P.Cream, P.Tomato, P.Mustard, P.Orange, P.Teal, P.TomatoDark }
	for i, c in cols do
		local x = -6 + i * 1.06
		b:loft({
			Mesh.ring(CF(x, 2, 0.6) * ANG(pi / 2, 0, 0.1), 0.5, 2.8, 10, 2),
			Mesh.ring(CF(x, 4, 0.6) * ANG(pi / 2, 0, 0.1), 0.42, 1.8, 10, 2),
			Mesh.ring(CF(x, 5.6, 0.6) * ANG(pi / 2, 0, 0.1), 0.36, 2.3, 10, 2),
			Mesh.ring(CF(x, 6, 0.6) * ANG(pi / 2, 0, 0.1), 0.2, 0.6, 10, 2),
		}, c, true, true)
	end
	-- mirror ringed with bulbs
	b:extrude(rounded(4.6, 7, 2.2, 6), 0.5, 0.15, CF(4.9, 4.4, 0.4), P.Tomato)
	b:extrude(rounded(3.6, 6, 1.7, 6), 0.2, 0.05, CF(4.9, 4.4, 0), Color3.fromRGB(170, 214, 212))
	for i = 0, 13 do
		local a = i / 14 * pi * 2
		b:blob(V3(0.5, 0.5, 0.5), 1, CF(4.9 + math.cos(a) * 2.05, 4.4 + math.sin(a) * 3.2, 0), P.Light)
	end
	signFrame(b, 13, 10, 1.4, P.Tomato)
	return b
end
booths.cart = function()
	local b = Mesh.new()
	b:box(V3(10, 3.2, 4.6), 0.4, CF(0, 3, 0), P.Mustard)
	b:box(V3(10.2, 0.6, 4.8), 0.12, CF(0, 3.2, 0), P.Tomato)
	b:box(V3(10.2, 0.4, 4.8), 0.12, CF(0, 2.5, 0), P.Cream)
	for _, s in { -1, 1 } do
		b:lathe(
			{ V2(1.1, -0.2), V2(1.6, -0.2), V2(1.6, 0.2), V2(1.1, 0.2) },
			20,
			CF(s * 3.4, 1.6, -2.5) * ANG(pi / 2, 0, 0),
			P.Chocolate
		)
		for k = 0, 3 do
			b:box(V3(0.22, 2.8, 0.2), 0.04, CF(s * 3.4, 1.6, -2.5) * ANG(0, 0, k * pi / 4), P.Cream)
		end
		b:tube({ V3(s * 4.6, 4.4, 1.6), V3(s * 4.6, 9, 1.6) }, 0.2, 7, P.Chocolate)
	end
	b:box(V3(2, 1.6, 1.6), 0.2, CF(-3, 5.4, 0), P.Teal)
	b:box(V3(1.6, 1.2, 1.6), 0.2, CF(-0.8, 5.2, 0.3), P.Tomato)
	hatRow(b, 4.7, -0.4, { 1.2, 3.4 })
	for i = 1, 7 do
		local col = if i % 2 == 0 then P.Cream else P.Tomato
		b:box(V3(11.4 / 7, 0.25, 6), 0.06, CF((i - 4) * 11.4 / 7, 8.6, -0.4) * ANG(-0.2, 0, 0), col)
		b:blob(V3(11.4 / 7, 1.2, 0.4), 1, CF((i - 4) * 11.4 / 7, 7.9, -3.3), col)
	end
	signFrame(b, 10, 10.6, 1.6, P.Teal)
	return b
end
booths.workshop = function()
	local b = Mesh.new()
	b:box(V3(12, 0.7, 4.6), 0.15, CF(0, 3.4, 0), P.Walnut)
	for _, s in { -1, 1 } do
		b:box(V3(0.8, 3.2, 4), 0.1, CF(s * 5.2, 1.6, 0), P.Chocolate)
	end
	b:box(V3(10, 0.4, 3.4), 0.1, CF(0, 1, 0), P.Walnut)
	b:box(V3(12, 5, 0.4), 0.1, CF(0, 6.4, 2.1), P.Teal)
	for i = -2, 2 do
		b:box(V3(0.3, 2.2, 0.25), 0.05, CF(i * 2.2, 6.2, 1.8), P.Walnut)
		b:box(V3(1.3, 0.7, 0.35), 0.08, CF(i * 2.2, 7.4, 1.8), if i % 2 == 0 then P.Tomato else P.Cream)
	end
	-- half-built prop: a papier-mache planet
	b:blob(V3(3, 3, 3), 2, CF(-3, 5.4, -0.2), P.Orange, Mesh.rough(0.08, 2, 4))
	b:lathe({ V2(1.7, 0), V2(2.6, 0.1), V2(1.7, 0.2) }, 26, CF(-3, 5.4, -0.2) * ANG(0.4, 0, 0.3), P.Cream)
	b:lathe({ V2(0, 0), V2(0.8, 0), V2(0.8, 1.5), V2(0, 1.5) }, 14, CF(1.4, 3.8, -0.6), P.Mustard)
	b:lathe({ V2(0, 0), V2(0.8, 0), V2(0.8, 1.5), V2(0, 1.5) }, 14, CF(3.4, 3.8, 0.2), P.Tomato)
	b:box(V3(2.4, 2, 2.4), 0.2, CF(3, 2.2, 0), P.Cream)
	signFrame(b, 11, 10.4, 2, P.Mustard)
	return b
end
booths.director = function()
	local b = Mesh.new()
	b:box(V3(15, 0.6, 7), 0.2, CF(0, 0.3, 0.4), P.Chocolate)
	-- slanted desk full of keys
	b:loft({
		{ V3(-7, 0.6, -2.4), V3(-7, 3.6, -2.2), V3(-7, 4.8, 0.8), V3(-7, 0.6, 0.8) },
		{ V3(7, 0.6, -2.4), V3(7, 3.6, -2.2), V3(7, 4.8, 0.8), V3(7, 0.6, 0.8) },
	}, P.Cream, true, true)
	local cols = { P.Tomato, P.Mustard, P.Teal, P.Orange }
	for r = 0, 2 do
		for i = 0, 10 do
			b:box(
				V3(0.8, 0.4, 0.62),
				0.12,
				CF(-5.6 + i * 1.12, 3.95 + r * 0.37, -1.5 + r * 0.92) * ANG(-0.38, 0, 0),
				cols[(i + r * 2) % 4 + 1]
			)
		end
	end
	-- wall of sets
	for r = 0, 1 do
		for i = -1, 1 do
			b:box(
				V3(4.4, 3.2, 1.8),
				0.4,
				CF(i * 4.7, 6.8 + r * 3.4, 2.4),
				if (i + r) % 2 == 0 then P.Tomato else P.Teal
			)
			b:box(V3(3.4, 2.4, 0.3), 0.15, CF(i * 4.7 - 0.2, 6.8 + r * 3.4, 1.45), P.ChocolateDark)
		end
	end
	signFrame(b, 14, 14, 2.6, P.Tomato)
	return b
end
booths.weekly = function()
	local b = Mesh.new()
	b:box(V3(12, 0.7, 4), 0.2, CF(0, 0.35, 0), P.Chocolate)
	b:extrude(rounded(12, 10, 1.4, 5), 0.6, 0.15, CF(0, 5.6, 1), P.ChocolateDark)
	local cols = { P.Teal, P.Mustard, P.Orange, P.Tomato, P.Cream }
	for i = 1, 5 do
		local h = 1.6 + i * 1.25
		b:box(V3(1.6, h, 1), 0.2, CF(-6 + i * 2, 1 + h / 2, 0.3), cols[i])
	end
	b:tube({ V3(-4.6, 3.6, -0.4), V3(-1.6, 5, -0.4), V3(0.6, 6.6, -0.4), V3(4.4, 9.4, -0.4) }, 0.18, 6, P.Light)
	b:extrude({ V2(0.9, -0.5), V2(0, 1.1), V2(-0.9, -0.5) }, 0.4, 0.05, CF(4.8, 9.8, -0.4) * ANG(0, 0, -0.85), P.Light)
	signFrame(b, 11, 12.4, 1.2, P.Teal)
	return b
end
booths.shop = function()
	local b = Mesh.new()
	counter(b, 12, 3.4, 3.4, P.Tomato, P.Cream)
	b:box(V3(12, 8, 0.5), 0.15, CF(0, 4, 2.4), P.Mustard)
	for r = 0, 1 do
		b:box(V3(11, 0.35, 1.6), 0.08, CF(0, 5 + r * 2.1, 1.7), P.Walnut)
		hatRow(b, 5.2 + r * 2.1, 1.5, { -4.4, -1.6, 1.4, 4.2 })
	end
	b:box(V3(1.7, 1.5, 1.7), 0.15, CF(-4, 4.3, 0), P.Teal)
	b:box(V3(1.8, 0.35, 0.4), 0.05, CF(-4, 5.1, 0), P.Cream)
	b:box(V3(0.4, 0.35, 1.8), 0.05, CF(-4, 5.1, 0), P.Cream)
	signFrame(b, 11, 10.8, 1.9, P.Tomato)
	return b
end
booths.trade = function()
	local b = Mesh.new()
	counter(b, 8, 3, 3.2, P.Teal, P.Cream)
	for _, s in { -1, 1 } do
		b:extrude(
			{ V2(1.6, 0), V2(0.2, 1.3), V2(0.2, 0.5), V2(-1.4, 0.5), V2(-1.4, -0.5), V2(0.2, -0.5), V2(0.2, -1.3) },
			0.5,
			0.1,
			CF(0, 5 + s * 0.8 + 0.4, 0.4) * ANG(0, 0, if s > 0 then 0 else pi),
			if s > 0 then P.Tomato else P.Mustard
		)
	end
	signFrame(b, 8, 8.6, 1, P.Orange)
	return b
end

-- The starter prize: a trunk-sized gift box, lid separate so it can fly off.
local function prize(): B
	local b = Mesh.new()
	b:box(V3(4.6, 3.2, 4.6), 0.25, CF(0, 1.6, 0), P.Cream)
	for i = -1, 1 do
		b:box(V3(4.7, 0.5, 4.7), 0.1, CF(0, 1.6 + i * 1, 0), ({ P.Teal, P.Mustard, P.Tomato })[i + 2])
	end
	b:box(V3(1, 3.26, 4.8), 0.08, CF(0, 1.6, 0), P.TomatoDark)
	b:box(V3(4.8, 3.26, 1), 0.08, CF(0, 1.6, 0), P.TomatoDark)
	return b
end
local function prizeLid(): B
	local b = Mesh.new()
	b:box(V3(5.1, 0.9, 5.1), 0.2, CF(0, 0.45, 0), P.Mustard)
	b:box(V3(1.05, 0.98, 5.2), 0.08, CF(0, 0.45, 0), P.TomatoDark)
	b:box(V3(5.2, 0.98, 1.05), 0.08, CF(0, 0.45, 0), P.TomatoDark)
	for _, s in { -1, 1 } do
		b:blob(V3(2.2, 1.3, 1.1), 2, CF(s * 1.05, 1.5, 0) * ANG(0, 0, s * 0.4), P.Tomato)
		b:blob(V3(1.1, 1.1, 2), 2, CF(0, 1.3, s * 0.95) * ANG(-s * 0.4, 0, 0), P.Tomato)
	end
	b:blob(V3(1, 1, 1), 2, CF(0, 1.4, 0), P.TomatoDark)
	return b
end

local function cloud(): B
	local b = Mesh.new()
	for i, c in
		{
			{ -4.4, 0, 5.4, 3.4 },
			{ 0, 1.1, 7, 5 },
			{ 4.4, 0.1, 5.6, 3.6 },
			{ 1.6, -0.8, 8.6, 2.6 },
			{ -2, -0.8, 7.6, 2.6 },
		}
	do
		b:blob(V3(c[3], c[4], 1.3), 2, CF(c[1], c[2], i * 0.12), P.Cream)
	end
	return b
end

local function shaded(fn: () -> B, low: number?, smooth: number?, material: Enum.Material?): () -> MeshPart?
	return function()
		local b = fn()
		if low and low < 1 then
			b:shade({ low = low, high = 1.05, grain = 0.04, under = 0.3, tint = Color3.fromRGB(70, 40, 80) })
		end
		return b:build({ smooth = smooth or 42, material = material or Enum.Material.SmoothPlastic })
	end
end

HubMeshes.jobs = {
	Arch = shaded(arch, 0.85),
	Rays = shaded(rays, 0.9),
	BulbsA = shaded(bulbRow(0)),
	BulbsB = shaded(bulbRow(1)),
	BulbsC = shaded(bulbRow(2)),
	Television = shaded(television, 0.8),
	Curtain = shaded(curtain, 0.8, 80, Enum.Material.Fabric),
	Pelmet = shaded(pelmet, 0.85, 60, Enum.Material.Fabric),
	Stage = shaded(stage, 1),
	Floor = shaded(floorArt, 1),
	Rim = shaded(floorRim, 1),
	RiserL = shaded(risers(-1), 0.8),
	RiserR = shaded(risers(1), 0.8),
	Fan1 = shaded(fan(1), 0.55),
	Fan2 = shaded(fan(2), 0.55),
	Fan3 = shaded(fan(3), 0.55),
	Fan4 = shaded(fan(4), 0.55),
	CraneBase = shaded(craneBase, 0.8),
	CraneBoom = shaded(craneBoom, 0.9),
	CraneHead = shaded(craneHead, 0.85),
	Truss = shaded(truss, 0.9),
	Prize = shaded(prize, 0.8),
	PrizeLid = shaded(prizeLid, 0.85),
	Cloud = shaded(cloud, 0.82, 60),
} :: { [string]: () -> MeshPart? }
for id, fn in booths do
	HubMeshes.jobs["Booth_" .. id] = shaded(fn, 0.78)
end

return HubMeshes
