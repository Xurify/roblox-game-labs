--!strict
-- The two soundstages: painted floors, painted domes, cut-out ground rows, lighting rigs. Plus far scenery.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Client = script.Parent.Parent
local Mesh = require(Client:WaitForChild("Kit", 10):WaitForChild("Mesh", 10))
local P = require(Client:WaitForChild("Palette", 10))
local Layout = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Layout", 10))

local StageMeshes = {}
type B = typeof(Mesh.new())
local V3, V2, CF, ANG = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi = math.pi
local rgb = Color3.fromRGB
local METAL = rgb(70, 58, 62)

-- rings: { outerRadius, color } from the outside in
local function rings(b: B, list: { { any } }, segments: number, y: number)
	local prof, cols = {}, {}
	for i, r in list do
		table.insert(prof, V2(r[1], y))
		table.insert(cols, r[2])
		table.insert(prof, V2(if list[i + 1] then list[i + 1][1] else 0, y))
		table.insert(cols, r[2])
	end
	b:lathe(prof, segments, nil, cols)
end

local function ribbon(b: B, points: { Vector3 }, width: number, colors: { Color3 }, y: number)
	local n = #colors
	for k = 1, #points - 1 do
		local a, c = points[k], points[k + 1]
		local d0 = (points[math.min(k + 1, #points)] - points[math.max(k - 1, 1)]).Unit
		local d1 = (points[math.min(k + 2, #points)] - points[k]).Unit
		local s0, s1 = V3(-d0.Z, 0, d0.X), V3(-d1.Z, 0, d1.X)
		for i, col in colors do
			local l, r = (i - 1 - n / 2) * width, (i - n / 2) * width
			local lift = V3(0, y, 0)
			b:quad(
				b:vert(a + s0 * l + lift, col),
				b:vert(a + s0 * r + lift, col),
				b:vert(c + s1 * r + lift, col),
				b:vert(c + s1 * l + lift, col)
			)
		end
	end
end

local function floorBacklot(): B
	local b = Mesh.new()
	local sand, sand2 = rgb(222, 184, 132), rgb(206, 164, 112)
	rings(b, {
		{ Layout.CycRadius, rgb(172, 118, 84) },
		{ 172, P.Tomato },
		{ 169, P.Cream },
		{ 167.5, sand },
		{ 122, sand2 },
		{ 118, sand },
		{ 78, sand2 },
		{ 74, sand },
		{ 24, P.Tomato },
		{ 21, P.Orange },
		{ 18, P.Mustard },
		{ 15, P.Cream },
		{ 12, P.Teal },
		{ 9, P.Chocolate },
	}, 84, 0)
	local cols = { P.Tomato, P.Orange, P.Mustard, P.Cream, P.Teal }
	ribbon(b, Mesh.curve({ V3(-168, 0, -20), V3(-120, 0, -54), V3(-62, 0, -26), V3(-16, 0, 0) }, 8), 3.2, cols, 0.04)
	ribbon(b, Mesh.curve({ V3(168, 0, 20), V3(120, 0, 54), V3(62, 0, 26), V3(16, 0, 0) }, 8), 3.2, cols, 0.04)
	ribbon(b, Mesh.curve({ V3(20, 0, -168), V3(54, 0, -120), V3(26, 0, -62), V3(0, 0, -16) }, 8), 3.2, cols, 0.04)
	ribbon(b, Mesh.curve({ V3(-20, 0, 168), V3(-54, 0, 120), V3(-26, 0, 62), V3(0, 0, 16) }, 8), 3.2, cols, 0.04)
	return b
end

local function marksBacklot(): B
	local b = Mesh.new()
	-- worn sand, tyre tracks, dolly rails and cable runs: a working backlot, not a blank floor
	local rng = Random.new(8)
	for _ = 1, 40 do
		local a, r = rng:NextNumber(0, pi * 2), rng:NextNumber(30, 158)
		local w, d = rng:NextNumber(7, 18), rng:NextNumber(0.3, 0.55)
		local col = if rng:NextNumber() < 0.5 then rgb(212, 172, 120) else rgb(230, 194, 144)
		local at = CF(math.cos(a) * r, 0.012, math.sin(a) * r) * ANG(0, rng:NextNumber(0, 6), 0)
		local hub = b:vert(at.Position, col)
		local last: number? = nil
		local first: number? = nil
		for k = 0, 17 do
			local th = k / 18 * pi * 2
			local q = w * (0.86 + 0.14 * math.sin(th * 3 + a * 5))
			local id = b:vert(at * V3(math.cos(th) * q, 0, math.sin(th) * q * d), col)
			if last then
				b:tri(hub, id, last)
			end
			first = first or id
			last = id
		end
		if last and first then
			b:tri(hub, first, last)
		end
	end
	local TYRE, CABLE, RAIL = rgb(176, 134, 92), rgb(70, 46, 40), rgb(150, 112, 80)
	local function dashes(points: { Vector3 }, side: number, long: number, gap: number, w: number, col: Color3)
		for k = 1, #points - 1 do
			local a, c = points[k], points[k + 1]
			local d = c - a
			local dir = d.Unit
			local out = V3(-dir.Z, 0, dir.X) * side
			local s0 = 0
			while s0 < d.Magnitude do
				local m = a + dir * (s0 + long / 2) + out
				local f, r2 = dir * (long / 2), V3(-dir.Z, 0, dir.X) * (w / 2)
				local up = V3(0, 0.03, 0)
				b:quad(
					b:vert(m - f - r2 + up, col),
					b:vert(m - f + r2 + up, col),
					b:vert(m + f + r2 + up, col),
					b:vert(m + f - r2 + up, col)
				)
				s0 += long + gap
			end
		end
	end
	for _, path in
		{
			{ V3(-150, 0, -78), V3(-96, 0, -92), V3(-40, 0, -70), V3(10, 0, -88), V3(76, 0, -96), V3(140, 0, -70) },
			{ V3(-146, 0, 64), V3(-92, 0, 40), V3(-44, 0, 58), V3(8, 0, 44), V3(78, 0, 82), V3(132, 0, 90) },
			{ V3(-70, 0, -140), V3(-84, 0, -70), V3(-70, 0, 0), V3(-90, 0, 80), V3(-60, 0, 140) },
		}
	do
		local pts = Mesh.curve(path, 4)
		dashes(pts, 2.6, 1.1, 0.9, 1.5, TYRE)
		dashes(pts, -2.6, 1.1, 0.9, 1.5, TYRE)
	end
	for q = 0, 1 do
		local pts = {}
		for k = 0, 16 do
			local a = q * pi + 0.35 + k / 16 * 1.1
			table.insert(pts, V3(math.cos(a) * 100, 0, math.sin(a) * 100))
		end
		dashes(pts, 0, 0.7, 2.2, 6.4, RAIL)
		for _, side in { -2.1, 2.1 } do
			local line = {}
			for i, p in pts do
				line[i] = p + p.Unit * side + V3(0, 0.16, 0)
			end
			b:tube(line, 0.16, 5, CABLE)
		end
	end
	for k = 1, 9 do
		local a = k / 9 * pi * 2 + 0.2
		local pts = {}
		for i = 0, 5 do
			local r = 166 - i * 13
			local aa = a + math.sin(i * 1.7 + k) * 0.07
			table.insert(pts, V3(math.cos(aa) * r, 0.1, math.sin(aa) * r))
		end
		b:tube(Mesh.curve(pts, 5), 0.2, 5, CABLE)
	end
	-- gaffer-tape marks
	for _ = 1, 46 do
		local a, r = rng:NextNumber(0, pi * 2), rng:NextNumber(28, 160)
		local at = CF(math.cos(a) * r, 0.05, math.sin(a) * r) * ANG(0, rng:NextNumber(0, 6), 0)
		local col = ({ P.Cream, P.Tomato, P.Teal })[rng:NextInteger(1, 3)]
		b:box(V3(3.2, 0.08, 0.5), 0.01, at, col)
		b:box(V3(0.5, 0.08, 3.2), 0.01, at, col)
	end
	return b
end

local function floorMarsh(): B
	local b = Mesh.new()
	local a1, a2 = rgb(44, 82, 92), rgb(36, 68, 84)
	rings(b, {
		{ Layout.CycRadius, rgb(30, 44, 70) },
		{ 172, P.Teal },
		{ 169, P.Mustard },
		{ 167.5, a1 },
		{ 126, a2 },
		{ 82, a1 },
		{ 46, a2 },
		{ 22, P.TealDark },
		{ 19, P.Mustard },
		{ 16, P.Tomato },
		{ 13, P.Cream },
		{ 10, P.TealDark },
	}, 84, 0)
	local rng = Random.new(31)
	-- painted lily pads and puddles
	for _ = 1, 90 do
		local a, r = rng:NextNumber(0, pi * 2), rng:NextNumber(26, 162)
		local s = rng:NextNumber(1.6, 6)
		local at = CF(math.cos(a) * r, 0.04 + rng:NextNumber(0, 0.03), math.sin(a) * r)
			* ANG(0, rng:NextNumber(0, 6), 0)
		local col = ({ rgb(58, 132, 124), rgb(76, 160, 130), rgb(90, 196, 186), rgb(52, 96, 130) })[rng:NextInteger(
			1,
			4
		)]
		b:lathe({ V2(s, 0), V2(0, 0) }, 14, at, col)
		b:lathe({ V2(s * 0.62, 0.02), V2(0, 0.02) }, 14, at, col:Lerp(Color3.new(1, 1, 1), 0.16))
	end
	local cols = { rgb(90, 196, 186), rgb(64, 150, 160), rgb(116, 74, 150) }
	ribbon(b, Mesh.curve({ V3(-166, 0, 30), V3(-110, 0, 70), V3(-66, 0, 20), V3(-18, 0, 0) }, 8), 3, cols, 0.1)
	ribbon(b, Mesh.curve({ V3(166, 0, -30), V3(110, 0, -70), V3(66, 0, -20), V3(18, 0, 0) }, 8), 3, cols, 0.1)
	return b
end

-- A painted dome: colour is a function of height (0..1) and heading.
local function dome(paint: (t: number, a: number) -> Color3): () -> B
	return function()
		local b = Mesh.new()
		local R = Layout.CycRadius
		local n, m = 72, 12
		local ids: { { number } } = {}
		for j = 0, m do
			ids[j] = {}
			local t = j / m
			local e = t * 1.35
			local rr = R * math.cos(e * 0.92)
			local y = R * 0.8 * math.sin(e) - 2
			for i = 0, n do
				local a = i / n * pi * 2
				ids[j][i] = b:vert(V3(math.cos(a) * rr, y, math.sin(a) * rr), paint(t, a))
			end
		end
		for j = 0, m - 1 do
			for i = 0, n - 1 do
				b:quad(ids[j][i], ids[j][i + 1], ids[j + 1][i + 1], ids[j + 1][i])
			end
		end
		return b
	end
end

local function mix(stops: { { any } }, t: number): Color3
	for i = 1, #stops - 1 do
		local a, c = stops[i], stops[i + 1]
		if t <= c[1] then
			return (a[2] :: Color3):Lerp(c[2], math.clamp((t - a[1]) / (c[1] - a[1]), 0, 1))
		end
	end
	return stops[#stops][2]
end

local function sunset(t: number, a: number): Color3
	local base = mix({
		{ 0, rgb(226, 146, 84) },
		{ 0.12, rgb(218, 148, 96) },
		{ 0.27, rgb(176, 156, 128) },
		{ 0.46, rgb(88, 142, 144) },
		{ 1, rgb(24, 76, 94) },
	}, t)
	local d = math.cos(a - pi * 0.5)
	local glow = math.max(0, d) ^ 4 * math.max(0, 1 - t * 1.8)
	return base:Lerp(rgb(236, 150, 80), glow * 0.6)
end

-- The painted sun: flat poster rings laid on the inside of the dome, half sunk behind the town.
local SUN = {
	{ 104, rgb(150, 74, 62) },
	{ 86, rgb(196, 76, 46) },
	{ 69, rgb(220, 108, 46) },
	{ 52, rgb(228, 150, 48) },
	{ 35, rgb(236, 194, 112) },
}
local function sunRings(): B
	local b = Mesh.new()
	local R = Layout.CycRadius
	for i, ring in SUN do
		local outer = ring[1] :: number
		local inner = if SUN[i + 1] then SUN[i + 1][1] :: number else 0
		local col = ring[2] :: Color3
		local prev: { number }? = nil
		for k = 0, 56 do
			local w = k / 56 * pi
			local ids = {}
			for m = 0, 3 do
				local q = inner + (outer - inner) * m / 3
				-- throw a true circle from the opening mark onto the curved wall, so it reads round
				local eye, aim = V3(0, 8, -120), V3(math.cos(w) * q, 24 + math.sin(w) * q, R)
				local lo, hi = 0.3, 1.4
				for _ = 1, 16 do
					local mid = (lo + hi) / 2
					local p = eye:Lerp(aim, mid)
					local el = math.asin(math.clamp((p.Y + 2) / (R * 0.8), 0, 0.98))
					if V3(p.X, 0, p.Z).Magnitude < R * math.cos(el * 0.92) * 0.972 then
						lo = mid
					else
						hi = mid
					end
				end
				ids[m + 1] = b:vert(eye:Lerp(aim, lo), col)
			end
			if prev then
				for m = 1, 3 do
					b:quad(prev[m], prev[m + 1], ids[m + 1], ids[m])
					b:quad(prev[m], ids[m], ids[m + 1], prev[m + 1])
				end
			end
			prev = ids
		end
	end
	return b
end

local function night(t: number, a: number): Color3
	local base = mix({
		{ 0, rgb(48, 128, 134) },
		{ 0.14, rgb(38, 92, 122) },
		{ 0.35, rgb(36, 54, 104) },
		{ 0.7, rgb(26, 30, 70) },
		{ 1, rgb(14, 14, 40) },
	}, t)
	local glow = math.max(0, math.cos(a + 2)) ^ 5 * math.max(0, 1 - t * 2)
	return base:Lerp(rgb(150, 214, 200), glow * 0.55)
end

-- Cut-out scenery standing in front of the dome, three layers deep.
local function groundRow(colors: { Color3 }, seed: number, city: boolean): () -> B
	return function()
		local b = Mesh.new()
		for layer = 1, 3 do
			local R = Layout.CycRadius - 8 - layer * 6
			local n = 120
			local col = colors[layer]
			local prev: { number }? = nil
			for i = 0, n do
				local a = i / n * pi * 2
				local h = 0
				local k = i % n
				if city and layer == 1 then
					h = 20 + math.floor(math.noise(math.floor(k / 3) * 0.71, seed) * 5 + 2.5) * 6
				else
					h = 27
						- layer * 6
						+ math.sin(a * (3 + layer * 2) + seed + layer) * (7 - layer * 1.2)
						+ math.sin(a * (11 + layer) + layer) * 2
				end
				h = math.max(h, 5)
				local x, z = math.cos(a) * R, math.sin(a) * R
				local lo, hi = b:vert(V3(x, -1, z), P.dark(col, 0.72)), b:vert(V3(x, h, z), col)
				if prev then
					b:quad(prev[1], lo, hi, prev[2])
				end
				prev = { lo, hi }
			end
		end
		return b
	end
end

local function moonDisc(): B
	local b = Mesh.new()
	local R = Layout.CycRadius - 6
	local at = CF(math.cos(-2) * R, 62, math.sin(-2) * R)
	local cf = CFrame.lookAt(at.Position, V3(0, 62, 0)) * ANG(-pi / 2, 0, 0)
	b:lathe({ V2(26, 0), V2(0, 0) }, 40, cf, rgb(90, 150, 160))
	b:lathe({ V2(20, 0.4), V2(0, 0.4) }, 40, cf, rgb(232, 232, 204))
	b:lathe({ V2(4, 0.7), V2(0, 0.7) }, 16, cf * CF(6, 0, 5), rgb(200, 206, 186))
	b:lathe({ V2(2.6, 0.7), V2(0, 0.7) }, 16, cf * CF(-7, 0, -4), rgb(200, 206, 186))
	return b
end

local function rowBacklot(): B
	local b = groundRow({ rgb(214, 132, 92), rgb(70, 136, 132), rgb(34, 92, 96) }, 3, true)()
	return b
end
local function rowMarsh(): B
	local b = groundRow({ rgb(44, 78, 118), rgb(30, 66, 92), rgb(20, 46, 66) }, 9, false)()
	b:add(moonDisc())
	local rng = Random.new(2)
	for _ = 1, 90 do
		local a, e = rng:NextNumber(0, pi * 2), rng:NextNumber(0.35, 1.05)
		local R = Layout.CycRadius - 5
		local pos =
			V3(math.cos(a) * R * math.cos(e * 0.92), R * 0.8 * math.sin(e) - 4, math.sin(a) * R * math.cos(e * 0.92))
		b:blob(V3(1, 1, 1) * rng:NextNumber(0.8, 2), 1, CF(pos), P.Light)
	end
	return b
end

-- Overhead lighting ring: one clean hoop with lamp cans, out by the wall so the sky stays open.
local function rig(): B
	local b = Mesh.new()
	local r, n = 168, 48
	local path, up = {}, {}
	for i = 0, n do
		local a = i / n * pi * 2
		path[i + 1] = V3(math.cos(a) * r, 0, math.sin(a) * r)
		up[i + 1] = path[i + 1] + V3(0, 5, 0)
	end
	b:tube(path, 0.7, 5, METAL)
	b:tube(up, 0.7, 5, METAL)
	for i = 1, n do
		b:tube({ path[i], up[i + 1] }, 0.35, 4, METAL)
		if i % 3 == 0 then
			local col = P.Stripes[(i / 3) % 4 + 2]
			local at = CFrame.lookAt(path[i] - V3(0, 3.6, 0), V3(0, -78, 0)) * ANG(-pi / 2, 0, 0)
			b:lathe(
				{ V2(0, -4.4), V2(2.8, -4), V2(3.6, 2.2), V2(4.4, 4.2), V2(3.6, 4.2), V2(0, 2.8) },
				14,
				at,
				{ METAL, col, col, col, P.Light, P.Light }
			)
		end
	end
	return b
end

local function cone(): B
	local b = Mesh.new()
	b:lathe({ V2(0.1, 1), V2(1, -1) }, 20, nil, Color3.new(1, 1, 1))
	return b
end

-- Far scenery round the main stage: painted hills and a broadcast tower.
local function skyline(): B
	local b = Mesh.new()
	for layer = 1, 3 do
		local R = 300 - layer * 34
		local col = ({ rgb(134, 160, 150), rgb(74, 124, 124), rgb(36, 80, 88) })[layer]
		local prev: { number }? = nil
		for i = 0, 140 do
			local a = i / 140 * pi * 2
			local h = 46 - layer * 9 + math.sin(a * (4 + layer) + layer * 2) * 10 + math.sin(a * 13 + layer) * 3
			if layer == 3 then
				h = 14
					+ (if math.noise(math.floor(i / 2) * 0.53, 4) > 0 then 9 else 0)
					+ math.floor(math.noise(math.floor(i / 2) * 1.7, 8) * 4) * 4
			end
			local x, z = math.cos(a) * R, math.sin(a) * R
			local lo, hi = b:vert(V3(x, -10, z), P.dark(col, 0.8)), b:vert(V3(x, math.max(4, h), z), col)
			if prev then
				b:quad(prev[1], lo, hi, prev[2])
			end
			prev = { lo, hi }
		end
	end
	return b
end
local function tower(): B
	local b = Mesh.new()
	local function w(y: number): number
		return 13 * (1 - y / 130) + 1.2
	end
	for i = 0, 11 do
		local y0, y1 = i * 10, i * 10 + 10
		local col = if i % 2 == 0 then P.Tomato else P.Cream
		for _, c in { { 1, 1 }, { 1, -1 }, { -1, -1 }, { -1, 1 } } do
			b:tube({ V3(c[1] * w(y0), y0, c[2] * w(y0)), V3(c[1] * w(y1), y1, c[2] * w(y1)) }, 0.7, 4, col)
			b:tube({ V3(c[1] * w(y0), y0, c[2] * w(y0)), V3(-c[2] * w(y1), y1, c[1] * w(y1)) }, 0.35, 4, col)
		end
	end
	b:tube({ V3(0, 118, 0), V3(0, 146, 0) }, 0.6, 6, P.Cream)
	b:blob(V3(4, 4, 4), 1, CF(0, 147, 0), P.Tomato)
	for _, y in { 60, 90 } do
		b:lathe({ V2(5, 0), V2(4.4, 1.6), V2(0, 2.4) }, 18, CF(0, y, w(y)) * ANG(pi / 2, 0, 0), P.Cream)
	end
	return b
end

local function build(fn: () -> B, material: Enum.Material?, smooth: number?, shade: boolean?): () -> MeshPart?
	return function()
		local b = fn()
		if shade then
			b:shade({ low = 0.8, high = 1.05, grain = 0.04, under = 0.25 })
		end
		return b:build({ smooth = smooth or 40, material = material or Enum.Material.SmoothPlastic })
	end
end

StageMeshes.jobs = {
	FloorBacklot = build(floorBacklot),
	FloorMarsh = build(floorMarsh),
	MarksBacklot = build(marksBacklot),
	DomeBacklot = build(function(): B
		local b = dome(sunset)()
		b:add(sunRings())
		return b
	end, Enum.Material.Neon, 180),
	DomeMarsh = build(dome(night), Enum.Material.Neon, 180),
	RowBacklot = build(rowBacklot, Enum.Material.SmoothPlastic, 30),
	RowMarsh = build(rowMarsh, Enum.Material.SmoothPlastic, 30),
	RigBacklot = build(rig),
	RigMarsh = build(rig),
	Cone = build(cone, Enum.Material.Neon, 180),
	Skyline = build(skyline, nil, 20),
	Tower = build(tower),
} :: { [string]: () -> MeshPart? }

return StageMeshes
