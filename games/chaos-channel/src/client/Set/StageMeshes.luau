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
	-- gaffer-tape marks
	local rng = Random.new(8)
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
		{ 0, rgb(250, 206, 142) },
		{ 0.12, rgb(246, 186, 124) },
		{ 0.28, rgb(214, 176, 140) },
		{ 0.5, rgb(108, 158, 158) },
		{ 1, rgb(32, 88, 104) },
	}, t)
	local d = math.cos(a - pi * 0.5)
	local glow = math.max(0, d) ^ 6 * math.max(0, 1 - t * 2.4)
	return base:Lerp(rgb(255, 214, 130), glow * 0.8)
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

local function sunDisc(): B
	local b = Mesh.new()
	local R = Layout.CycRadius - 6
	for i, r in { 34, 28, 22, 16 } do
		b:lathe(
			{ V2(r, 0), V2(0, 0) },
			40,
			CF(0, 34, R - i * 0.4) * ANG(-pi / 2, 0, 0),
			({ rgb(232, 110, 62), P.Orange, P.Mustard, P.Light })[i]
		)
	end
	return b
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
	b:add(sunDisc())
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

-- Overhead lighting grid.
local function rig(): B
	local b = Mesh.new()
	for _, r in { 60, 120 } do
		local path = {}
		for i = 0, 36 do
			local a = i / 36 * pi * 2
			table.insert(path, V3(math.cos(a) * r, 0, math.sin(a) * r))
		end
		b:tube(path, 0.5, 5, METAL)
		local up = {}
		for i, p in path do
			up[i] = p + V3(0, 3, 0)
		end
		b:tube(up, 0.5, 5, METAL)
		for i = 1, 36 do
			b:tube({ path[i], up[i + 1] }, 0.25, 4, METAL)
			if i % 3 == 0 then
				local col = P.Stripes[(i / 3) % 4 + 2]
				local at = CFrame.lookAt(path[i] - V3(0, 2.4, 0), V3(0, -78, 0)) * ANG(-pi / 2, 0, 0)
				b:lathe(
					{ V2(0, -2.6), V2(1.7, -2.4), V2(2.2, 1.4), V2(2.7, 2.6), V2(2.2, 2.6), V2(0, 1.7) },
					12,
					at,
					{ METAL, col, col, col, P.Light, P.Light }
				)
			end
		end
	end
	for i = 1, 8 do
		local a = i / 8 * pi * 2
		b:tube(
			{ V3(math.cos(a) * 60, 1, math.sin(a) * 60), V3(math.cos(a) * 160, 4, math.sin(a) * 160) },
			0.45,
			5,
			METAL
		)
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
	DomeBacklot = build(dome(sunset), Enum.Material.Neon, 180),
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
