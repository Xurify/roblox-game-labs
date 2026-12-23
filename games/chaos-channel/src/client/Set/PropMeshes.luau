--!strict
-- Sculpted set pieces. Every builder stands on y = 0 and faces -Z.
local Kit = script.Parent.Parent:WaitForChild("Kit", 10)
local Mesh = require(Kit:WaitForChild("Mesh", 10))
local P = require(script.Parent.Parent:WaitForChild("Palette", 10))

local PropMeshes = {}
type B = typeof(Mesh.new())

local V3, V2, CF, ANG = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi = math.pi
local PLY = Color3.fromRGB(206, 160, 104)
local PLY_DARK = Color3.fromRGB(160, 112, 66)
local METAL = Color3.fromRGB(92, 78, 74)
local DARK = Color3.fromRGB(48, 34, 34)

local function rounded(w: number, h: number, r: number, steps: number?): { Vector2 }
	local n = steps or 4
	local out = {}
	local corners =
		{ V2(w / 2 - r, r - h / 2), V2(w / 2 - r, h / 2 - r), V2(r - w / 2, h / 2 - r), V2(r - w / 2, r - h / 2) }
	for i, c in corners do
		for k = 0, n do
			local a = (i - 2) * pi / 2 + k / n * pi / 2
			table.insert(out, c + V2(math.cos(a), math.sin(a)) * r)
		end
	end
	return out
end
PropMeshes.rounded = rounded

-- Timber bracing and sandbags: the back of every scenery flat.
local bare = false -- a flat painted on both sides has no timber behind it
local function brace(b: B, w: number, h: number)
	if bare then
		return
	end
	for _, x in { -w * 0.36, 0, w * 0.36 } do
		b:box(V3(0.5, h * 0.94, 0.5), 0.05, CF(x, h * 0.47, 0.75), PLY)
		local len = math.sqrt((h * 0.72) ^ 2 + 25)
		b:box(V3(0.45, len, 0.45), 0.05, CF(x, h * 0.36, 3.1) * ANG(-math.atan2(5, h * 0.72), 0, 0), PLY_DARK)
		b:box(V3(0.6, 0.4, 6), 0.05, CF(x, 0.2, 3.4), PLY)
		b:blob(V3(1.7, 0.9, 1.1), 1, CF(x, 0.75, 5.4), P.TealDark)
	end
	b:box(V3(w * 0.9, 0.5, 0.5), 0.05, CF(0, h * 0.62, 0.75), PLY_DARK)
	b:box(V3(w * 0.9, 0.5, 0.5), 0.05, CF(0, h * 0.12, 0.75), PLY_DARK)
end

local function window(b: B, x: number, y: number, w: number, h: number, frame: Color3, glass: Color3)
	b:box(V3(w + 0.7, h + 0.7, 0.4), 0.1, CF(x, y, -0.55), frame)
	b:box(V3(w, h, 0.3), 0.05, CF(x, y, -0.72), glass)
	b:box(V3(0.25, h, 0.2), 0.03, CF(x, y, -0.92), frame)
	b:box(V3(w * 0.5, 0.35, 0.12), 0.02, CF(x - w * 0.18, y + h * 0.2, -0.9) * ANG(0, 0, 0.7), P.Cream)
end

local function bulbs(b: B, points: { Vector3 }, r: number)
	for _, p in points do
		b:blob(V3(r, r, r) * 2, 1, CF(p), P.Light)
	end
end

local function panel(b: B, w: number, h: number, r: number, color: Color3)
	b:extrude(rounded(w, h, r), 0.8, 0.12, CF(0, h / 2, 0), color)
end

local function awning(b: B, w: number, y: number, depth: number, a: Color3, c: Color3)
	local n = math.floor(w / 2)
	for i = 1, n do
		local x = (i - 0.5) / n * w - w / 2
		local col = if i % 2 == 0 then a else c
		b:box(V3(w / n, 0.25, depth), 0.05, CF(x, y, -depth / 2 - 0.3) * ANG(-0.42, 0, 0), col)
		b:blob(V3(w / n, 1.1, 0.35), 1, CF(x, y - depth * 0.23, -depth * 0.92 - 0.3), col)
	end
end

local function diner(): B
	local b = Mesh.new()
	panel(b, 28, 10, 1.6, P.Cream)
	b:box(V3(28, 3, 0.5), 0.1, CF(0, 1.5, -0.45), P.Teal)
	b:box(V3(28, 0.5, 0.6), 0.1, CF(0, 3.2, -0.5), P.Mustard)
	window(b, -8.6, 5.5, 6, 3.2, P.Chocolate, Color3.fromRGB(255, 214, 128))
	window(b, 8.6, 5.5, 6, 3.2, P.Chocolate, Color3.fromRGB(255, 214, 128))
	b:box(V3(4.4, 7.2, 0.5), 0.15, CF(0, 3.6, -0.6), P.Chocolate)
	b:box(V3(3.4, 6.2, 0.4), 0.1, CF(0, 3.5, -0.8), P.Tomato)
	b:blob(V3(1.6, 1.6, 0.3), 2, CF(0, 5, -1), P.Cream)
	awning(b, 28, 8.7, 3, P.Tomato, P.Cream)
	b:extrude(rounded(17, 5, 2.4, 6), 1, 0.2, CF(0, 12.2, -0.3), P.Tomato)
	b:extrude(rounded(15.4, 3.6, 1.7, 6), 0.4, 0.08, CF(0, 12.2, -0.95), P.ChocolateDark)
	local pts = {}
	for i = 1, 22 do
		local a = i / 22 * pi * 2
		table.insert(
			pts,
			V3(math.clamp(math.cos(a) * 11, -8, 8), 12.2 + math.clamp(math.sin(a) * 3.4, -2.15, 2.15), -0.95)
		)
	end
	bulbs(b, pts, 0.22)
	brace(b, 28, 10)
	return b
end

local function motel(): B
	local b = Mesh.new()
	panel(b, 26, 15, 1, P.Mustard)
	b:box(V3(26, 0.6, 2.4), 0.1, CF(0, 7.6, -1.4), P.Chocolate)
	b:box(V3(27, 1, 2.8), 0.15, CF(0, 15, -0.9), P.TomatoDark)
	for i = -2, 2 do
		if i ~= 0 then
			b:box(V3(2.6, 5, 0.4), 0.1, CF(i * 4.7, 2.5, -0.6), if i % 2 == 0 then P.Teal else P.Tomato)
			b:blob(V3(0.35, 0.35, 0.35), 1, CF(i * 4.7 + 0.9, 2.5, -0.95), P.Light)
		end
		window(b, i * 4.9, 11.3, 2.8, 3.2, P.Chocolate, if i == 1 then P.Light else Color3.fromRGB(120, 186, 180))
	end
	for i = -6, 6 do
		b:box(V3(0.25, 2, 0.25), 0.03, CF(i * 2, 8.8, -2.4), P.Cream)
	end
	b:box(V3(26, 0.3, 0.4), 0.05, CF(0, 9.8, -2.4), P.Cream)
	-- arrow sign
	b:box(V3(0.5, 11, 0.5), 0.05, CF(0, 5.5, -3), P.Cream)
	b:extrude(rounded(7, 3.4, 0.5), 0.7, 0.12, CF(0, 5.4, -3.4), P.Tomato)
	b:extrude({ V2(0, -2), V2(1.9, 0.6), V2(-1.9, 0.6) }, 0.7, 0.1, CF(0, 2.6, -3.4), P.Teal)
	bulbs(
		b,
		{ V3(-3, 6.7, -3.8), V3(3, 6.7, -3.8), V3(-3, 4.1, -3.8), V3(3, 4.1, -3.8), V3(0, 6.7, -3.8), V3(0, 1.1, -3.8) },
		0.22
	)
	brace(b, 26, 15)
	return b
end

local function wave(w: number, base: number, amp: number, bumps: number, phase: number): { Vector2 }
	local out = { V2(-w / 2, 0), V2(w / 2, 0) }
	for i = 0, 26 do
		local t = i / 26
		local x = w / 2 - t * w
		local e = math.min(t, 1 - t) * 6
		table.insert(out, V2(x, base * math.min(1, 0.45 + e) + math.sin(t * bumps * pi + phase) * amp))
	end
	-- star-convex around the middle of the base
	for i, p in out do
		out[i] = p - V2(0, base * 0.35)
	end
	return out
end

local function layers(b: B, w: number, list: { { any } })
	for i, l in list do
		local base = l[1] :: number
		b:extrude(wave(w - i * 0.6, base, l[2], l[3], l[4]), 0.5, 0.08, CF(0, base * 0.35, 0.3 - i * 0.62), l[5])
	end
end

local function hills(): B
	local b = Mesh.new()
	b:lathe({ V2(0, -0.3), V2(5.6, -0.3), V2(5.6, 0.3), V2(0, 0.3) }, 30, CF(-6, 7.4, 0.7) * ANG(pi / 2, 0, 0), P.Light)
	b:lathe(
		{ V2(0, -0.2), V2(4.4, -0.2), V2(4.4, 0.2), V2(0, 0.2) },
		30,
		CF(-6, 7.4, 0.3) * ANG(pi / 2, 0, 0),
		P.Tomato
	)
	layers(b, 30, {
		{ 7.6, 1.4, 2.4, 0.4, P.Orange },
		{ 5.6, 1.1, 3.1, 2.2, P.Mustard },
		{ 3.6, 0.8, 3.6, 0.9, P.Teal },
		{ 1.8, 0.5, 5, 3, P.TealDark },
	})
	brace(b, 26, 6)
	return b
end

local function moon(): B
	local b = Mesh.new()
	b:lathe(
		{ V2(0, -0.3), V2(7.4, -0.3), V2(7.8, 0), V2(7.4, 0.3), V2(0, 0.3) },
		36,
		CF(3, 12, 0.7) * ANG(pi / 2, 0, 0),
		P.Cream
	)
	for _, c in { { 1, 14, 1.4 }, { 5.6, 10.6, 1.9 }, { 4.6, 15.4, 0.9 }, { 0.4, 9.6, 0.9 } } do
		b:lathe(
			{ V2(0, -0.1), V2(c[3], -0.1), V2(c[3], 0.1), V2(0, 0.1) },
			18,
			CF(c[1], c[2], 0.35) * ANG(pi / 2, 0, 0),
			P.CreamDark
		)
	end
	for _, s in { { -9, 15 }, { -11.6, 10.6 }, { -5.4, 18.4 }, { 12.4, 17.6 } } do
		local star = {}
		for i = 0, 9 do
			local a, r = i / 10 * pi * 2 + pi / 10, if i % 2 == 0 then 1.1 else 0.45
			table.insert(star, V2(math.cos(a) * r, math.sin(a) * r))
		end
		b:extrude(star, 0.4, 0.05, CF(s[1], s[2], 0.3), P.Mustard)
		b:box(V3(0.12, s[2], 0.12), 0.02, CF(s[1], s[2] / 2, 0.6), P.CreamDark)
	end
	layers(b, 28, {
		{ 6.4, 1.6, 2.2, 1.2, Color3.fromRGB(70, 78, 130) },
		{ 4.6, 1.1, 3.3, 0.1, Color3.fromRGB(38, 104, 116) },
		{ 2.6, 0.8, 4.2, 2, P.TealDark },
	})
	brace(b, 24, 5)
	return b
end

local function reeds(): B
	local b = Mesh.new()
	local rng = Random.new(5)
	for i = 1, 17 do
		local x = (i - 9) * 1.36 + rng:NextNumber(-0.4, 0.4)
		local h = rng:NextNumber(6, 10.6)
		local tilt = rng:NextNumber(-0.14, 0.14)
		local cf = CF(x, 0, rng:NextNumber(-0.6, 0.4)) * ANG(0, 0, tilt)
		local col = if i % 3 == 0 then Color3.fromRGB(64, 150, 120) elseif i % 3 == 1 then P.Teal else P.TealDark
		b:extrude(
			{ V2(0.55, -h / 2), V2(0.38, h * 0.2), V2(0, h / 2), V2(-0.38, h * 0.2), V2(-0.55, -h / 2) },
			0.25,
			0.03,
			cf * CF(0, h / 2, 0),
			col
		)
		if i % 4 == 1 then
			b:lathe({ V2(0, 0), V2(0.42, 0.2), V2(0.42, 2.2), V2(0, 2.5) }, 10, cf * CF(0, h - 0.4, 0), P.Walnut)
		end
	end
	layers(b, 24, { { 2.4, 0.5, 4, 0.5, P.TealDark } })
	brace(b, 20, 4)
	return b
end

local function record(): B
	local b = Mesh.new()
	local cf = CF(0, 8.6, 0) * ANG(pi / 2, 0, 0)
	b:lathe({ V2(0, -0.4), V2(8.4, -0.4), V2(8.6, 0), V2(8.4, 0.4), V2(0, 0.4) }, 44, cf, P.Ink)
	-- The audience sees vinyl; the backlot sees the plywood it is painted on.
	b:lathe({ V2(0, 0.38), V2(8.2, 0.38), V2(8.2, 0.52), V2(0, 0.52) }, 44, cf, PLY)
	for i, r in { 7.4, 6.4, 5.4 } do
		b:lathe(
			{ V2(r - 0.16, 0.4), V2(r, 0.5), V2(r + 0.16, 0.4) },
			44,
			cf * ANG(pi, 0, 0),
			Color3.fromRGB(90 + i * 6, 58, 52)
		)
	end
	b:lathe({ V2(0, 0.6), V2(3.4, 0.6), V2(3.4, 0.3) }, 30, cf * ANG(pi, 0, 0), P.Tomato)
	b:lathe({ V2(0, 0.75), V2(1.9, 0.75), V2(1.9, 0.3) }, 30, cf * ANG(pi, 0, 0), P.Mustard)
	b:lathe({ V2(0, 0.85), V2(0.4, 0.85), V2(0.4, 0.3) }, 12, cf * ANG(pi, 0, 0), P.Chocolate)
	for i, c in { P.Teal, P.Cream, P.Mustard, P.Orange, P.Tomato } do
		b:box(V3(20, 0.86, 0.5 + i * 0.12), 0.05, CF(0, i * 0.86 - 0.43, -0.7), c)
	end
	brace(b, 16, 13)
	return b
end

local function crate(): B
	local b = Mesh.new()
	b:box(V3(4, 4, 4), 0.1, CF(0, 2.2, 0), PLY)
	for _, s in { -1, 1 } do
		for _, t in { -1, 1 } do
			b:box(V3(0.7, 4.4, 0.7), 0.12, CF(s * 1.85, 2.2, t * 1.85), PLY_DARK)
			b:box(V3(4.4, 0.7, 0.7), 0.12, CF(0, 2.2 + s * 1.85, t * 1.85), PLY_DARK)
			b:box(V3(0.7, 0.7, 4.4), 0.12, CF(s * 1.85, 2.2 + t * 1.85, 0), PLY_DARK)
		end
		b:box(V3(0.6, 4.4, 0.25), 0.05, CF(0, 2.2, s * 2.05) * ANG(0, 0, s * 0.72), PLY_DARK)
		b:box(V3(0.25, 4.4, 0.6), 0.05, CF(s * 2.05, 2.2, 0) * ANG(s * 0.72, 0, 0), PLY_DARK)
	end
	return b
end

local function barrel(): B
	local b = Mesh.new()
	b:lathe(
		{
			V2(0, 0),
			V2(1.3, 0),
			V2(1.5, 0.5),
			V2(1.5, 0.7),
			V2(1.66, 0.7),
			V2(1.66, 1),
			V2(1.6, 1),
			V2(1.68, 2.1),
			V2(1.6, 3.1),
			V2(1.66, 3.1),
			V2(1.66, 3.4),
			V2(1.5, 3.4),
			V2(1.34, 4),
			V2(1.2, 4),
			V2(1.2, 3.8),
			V2(0, 3.8),
		},
		20,
		nil,
		{
			P.Tomato,
			P.Tomato,
			P.Tomato,
			P.Cream,
			P.Cream,
			P.Cream,
			P.Tomato,
			P.Mustard,
			P.Tomato,
			P.Cream,
			P.Cream,
			P.Cream,
			P.Tomato,
			P.Tomato,
			P.Chocolate,
			P.Chocolate,
		}
	)
	return b
end

local function carBody(): B
	local b = Mesh.new()
	local white = Color3.new(1, 1, 1)
	local function ring(z: number, y: number, w: number, h: number): { Vector3 }
		return Mesh.ring(CF(0, y, z), w, h, 16, 5)
	end
	b:loft({
		ring(7.2, 1.7, 5.6, 1.2),
		ring(6.9, 1.7, 6.4, 1.8),
		ring(4, 1.75, 6.8, 2),
		ring(-3, 1.75, 6.8, 2),
		ring(-6.6, 1.6, 6.5, 1.6),
		ring(-7.3, 1.5, 5.8, 1),
	}, white, true, true)
	b:loft({
		ring(6.4, 2.6, 5.4, 0.6),
		ring(5.6, 3.6, 5.2, 2.2),
		ring(4.6, 3.75, 5.2, 2.3),
		ring(-1, 3.75, 5.2, 2.3),
		ring(-2.6, 3, 5.4, 1.2),
	}, white, true, true)
	return b
end
local function carTrim(): B
	local b = Mesh.new()
	local glass = Color3.fromRGB(150, 206, 202)
	for _, s in { -1, 1 } do
		b:box(V3(0.24, 1, 8.8), 0.08, CF(s * 3.42, 1.75, 0), P.Walnut)
		b:box(V3(0.28, 0.2, 13), 0.05, CF(s * 3.42, 2.4, 0), P.Cream)
		b:box(V3(0.2, 1.2, 2.5), 0.1, CF(s * 2.62, 3.85, 0.4), glass)
		b:box(V3(0.2, 1.2, 2.5), 0.1, CF(s * 2.62, 3.85, 3.4), glass)
		for _, z in { -4.4, 4.4 } do
			b:lathe(
				{
					V2(0, -0.5),
					V2(1.3, -0.5),
					V2(1.45, -0.3),
					V2(1.45, 0.3),
					V2(1.3, 0.5),
					V2(0.8, 0.5),
					V2(0.7, 0.62),
					V2(0, 0.66),
				},
				18,
				CF(s * 3.1, 1.4, z) * ANG(0, 0, -s * pi / 2),
				{ DARK, DARK, DARK, DARK, DARK, P.Cream, P.Cream, P.Mustard }
			)
		end
		b:blob(V3(1.2, 1.2, 0.5), 2, CF(s * 2, 1.9, -7.15), P.Light)
		b:blob(V3(1, 0.7, 0.4), 1, CF(s * 2.2, 1.9, 7.2), P.Tomato)
	end
	b:box(V3(4.6, 1.3, 0.2), 0.1, CF(0, 3.7, -1.85) * ANG(-0.75, 0, 0), glass)
	b:box(V3(6.4, 0.7, 0.7), 0.25, CF(0, 0.95, -7.4), P.CreamDark)
	b:box(V3(6.4, 0.7, 0.7), 0.25, CF(0, 0.95, 7.4), P.CreamDark)
	b:box(V3(2.6, 0.8, 0.3), 0.1, CF(0, 1.8, -7.35), P.ChocolateDark)
	-- roof rack with a surfboard: somebody packed for a holiday
	b:box(V3(5, 0.2, 0.3), 0.05, CF(0, 5.05, 0.6), P.Chocolate)
	b:box(V3(5, 0.2, 0.3), 0.05, CF(0, 5.05, 3.6), P.Chocolate)
	b:blob(V3(1.7, 0.35, 10), 2, CF(-0.8, 5.35, 1.8), P.Cream)
	b:blob(V3(0.5, 0.4, 9), 2, CF(-0.8, 5.38, 1.8), P.Teal)
	return b
end

local function casters(b: B, r: number)
	b:lathe({ V2(0, 0.55), V2(r, 0.55), V2(r, 0.95), V2(0, 0.95) }, 20, nil, PLY)
	for i = 1, 4 do
		local a = i / 4 * pi * 2 + 0.4
		b:blob(V3(0.7, 0.7, 0.7), 1, CF(math.cos(a) * r * 0.78, 0.35, math.sin(a) * r * 0.78), DARK)
	end
end

local function palm(): B
	local b = Mesh.new()
	casters(b, 2.2)
	local path = Mesh.curve({ V3(0, 0.9, 0), V3(0.3, 5, 0), V3(1, 9.6, 0), V3(2.2, 13.4, 0) }, 5)
	b:tube(path, function(t)
		return 0.72 - t * 0.3 + (if math.floor(t * 15) % 2 == 0 then 0.08 else 0)
	end, 9, { PLY_DARK, PLY })
	local top = V3(2.2, 13.4, 0)
	for i = 1, 9 do
		local a = i / 9 * pi * 2
		local droop = if i % 2 == 0 then 1.25 else 0.8
		local green = if i % 2 == 0 then P.Teal else Color3.fromRGB(58, 152, 108)
		b:sheet(1.9, 7.4, 4, 7, function(x, z)
			local t = z / 7.4 + 0.5
			local w = math.sin(math.clamp(t, 0, 1) * pi * 0.86 + 0.24)
			return 1.5 * math.sin(t * 1.7) - droop * 3.2 * t * t - math.abs(x) * 0.55 * w,
				green:Lerp(P.Mustard, math.max(0, t - 0.6))
		end, CF(top) * ANG(0, a, 0) * CF(0, 0, 3.6), true)
	end
	for i = 1, 3 do
		b:blob(V3(1, 1, 1), 1, CF(top + V3(math.cos(i * 2.1) * 0.6, -0.5, math.sin(i * 2.1) * 0.6)), P.Walnut)
	end
	return b
end

local function spot(): B
	local b = Mesh.new()
	for i = 1, 3 do
		local a = i / 3 * pi * 2 + 0.5
		b:tube({ V3(0, 2.6, 0), V3(math.cos(a) * 2.4, 0.15, math.sin(a) * 2.4) }, 0.16, 6, METAL)
	end
	b:tube({ V3(0, 1, 0), V3(0, 10.4, 0) }, 0.2, 8, METAL)
	b:tube({ V3(-1.5, 11.4, 0), V3(-1.5, 10.2, 0), V3(1.5, 10.2, 0), V3(1.5, 11.4, 0) }, 0.14, 6, METAL)
	local head = CF(0, 11.5, 0) * ANG(-pi / 2 - 0.42, 0, 0)
	b:lathe({
		V2(0, -1.7),
		V2(0.9, -1.6),
		V2(1.3, -0.9),
		V2(1.3, 1.2),
		V2(1.5, 1.2),
		V2(1.5, 1.5),
		V2(1.2, 1.5),
		V2(1.1, 1.2),
		V2(0, 1.2),
	}, 18, head, { P.TomatoDark, P.TomatoDark, P.Tomato, P.Tomato, P.Cream, P.Cream, P.Light, P.Light, P.Light })
	return b
end

local function camera(): B
	local b = Mesh.new()
	b:lathe({
		V2(0, 0.3),
		V2(2, 0.3),
		V2(2.1, 0.7),
		V2(1.5, 1),
		V2(0.6, 1.3),
		V2(0.5, 3.4),
		V2(0.75, 3.6),
		V2(0.75, 4),
		V2(0, 4),
	}, 18, nil, { DARK, DARK, P.Teal, P.Teal, METAL, METAL, P.Mustard, P.Mustard, P.Mustard })
	b:box(V3(2.4, 2.4, 4.2), 0.35, CF(0, 5.3, 0.2), P.Cream)
	b:box(V3(2.5, 0.5, 4.3), 0.1, CF(0, 5.1, 0.2), P.Tomato)
	b:box(V3(2.5, 0.35, 4.3), 0.1, CF(0, 4.65, 0.2), P.Mustard)
	b:lathe(
		{ V2(0, 0), V2(0.75, 0), V2(0.75, 1.3), V2(1, 1.5), V2(1, 2.1), V2(0.8, 2.1), V2(0.7, 1.8), V2(0, 1.8) },
		18,
		CF(0, 5.4, -1.8) * ANG(-pi / 2, 0, 0),
		{
			DARK,
			DARK,
			DARK,
			P.Chocolate,
			P.Chocolate,
			P.Chocolate,
			Color3.fromRGB(90, 170, 190),
			Color3.fromRGB(150, 220, 226),
		}
	)
	b:lathe(
		{ V2(0.7, -0.35), V2(1.1, -0.35), V2(1.1, 0.35), V2(0.7, 0.35) },
		18,
		CF(0, 7.2, -0.5) * ANG(0, 0, pi / 2),
		DARK
	)
	b:lathe(
		{ V2(0.7, -0.35), V2(1.1, -0.35), V2(1.1, 0.35), V2(0.7, 0.35) },
		18,
		CF(0, 7.2, 1.6) * ANG(0, 0, pi / 2),
		DARK
	)
	b:tube({ V3(-1, 4.4, 2.2), V3(-1.4, 4, 4) }, 0.13, 6, METAL)
	b:tube({ V3(1, 4.4, 2.2), V3(1.4, 4, 4) }, 0.13, 6, METAL)
	b:blob(V3(0.5, 0.5, 0.5), 1, CF(0.9, 6.7, -1.6), P.Tomato)
	return b
end

-- Balloon letters, tall as a house door and just as solid.
local function letter(points: { { Vector3 } }, color: Color3): () -> B
	return function()
		local b = Mesh.new()
		for _, line in points do
			local path = if #line > 2 then Mesh.curve(line, 5) else line
			b:tube(path, function(t)
				return 1.35 * (1 - (2 * t - 1) ^ 10 * 0.35)
			end, 12, color)
			b:blob(V3(2.3, 2.3, 2.3), 1, CF(line[1]), color)
			b:blob(V3(2.3, 2.3, 2.3), 1, CF(line[#line]), color)
		end
		b:box(V3(8, 0.5, 4), 0.1, CF(0, 0.25, 0), PLY)
		return b
	end
end
local function arc(cx: number, cy: number, rx: number, ry: number, a0: number, a1: number, n: number): { Vector3 }
	local out = {}
	for i = 0, n do
		local a = math.rad(a0 + (a1 - a0) * i / n)
		table.insert(out, V3(cx + math.cos(a) * rx, cy + math.sin(a) * ry, 0))
	end
	return out
end

local function donut(): B
	local b = Mesh.new()
	b:lathe({
		V2(0, 0),
		V2(3.6, 0),
		V2(3.6, 0.8),
		V2(3, 1),
		V2(3, 1.8),
		V2(2, 2),
		V2(1, 2.4),
		V2(0.8, 9),
		V2(1.2, 9.2),
		V2(0, 9.4),
	}, 24, nil, { P.Tomato, P.Tomato, P.Tomato, P.Cream, P.Cream, P.Mustard, P.Mustard, P.Teal, P.Teal, P.Teal })
	return b
end
local function donutTop(): B
	local b = Mesh.new()
	local ring = {}
	local cols = {}
	for i = 0, 16 do
		local a = i / 16 * pi * 2
		table.insert(ring, V2(5 + math.cos(a) * 2.6, math.sin(a) * 2.2))
		table.insert(cols, if math.sin(a) > -0.1 then P.Tomato else Color3.fromRGB(226, 160, 84))
	end
	b:lathe(ring, 40, nil, cols)
	local rng = Random.new(3)
	local sprinkle = { P.Cream, P.Mustard, P.Teal, P.Light }
	for i = 1, 46 do
		local a, t = rng:NextNumber(0, pi * 2), rng:NextNumber(0.5, pi - 0.5)
		local r = 5 + math.cos(t) * 2.66
		b:box(
			V3(0.26, 0.26, 0.95),
			0.1,
			CF(math.cos(a) * r, math.sin(t) * 2.26, math.sin(a) * r) * ANG(0, rng:NextNumber(0, 6), 0),
			sprinkle[i % 4 + 1]
		)
	end
	return b
end

local GLOW = Color3.fromRGB(150, 236, 206)
local function shroom(cap: Color3, spots: Color3): () -> B
	return function()
		local b = Mesh.new()
		b:lathe(
			{ V2(0, 0), V2(2.4, 0), V2(1.7, 1.2), V2(1.2, 4), V2(1.1, 8), V2(1.5, 10.6), V2(0, 10.8) },
			16,
			nil,
			{ P.CreamDark, P.CreamDark, P.Cream, P.Cream, P.Cream, GLOW, GLOW }
		)
		b:lathe({
			V2(1.2, 10.4),
			V2(4.4, 10),
			V2(6.4, 9.6),
			V2(7, 10),
			V2(6.8, 11.2),
			V2(5.4, 13.4),
			V2(3, 14.9),
			V2(0, 15.4),
		}, 28, nil, { GLOW, GLOW, GLOW, cap, cap, cap, cap, cap })
		local rng = Random.new(9)
		for i = 1, 11 do
			local a, t = i * 2.4, rng:NextNumber(0.25, 0.92)
			local r, y = 6.5 * math.sin(t * 1.45), 9.6 + 5.7 * math.cos(t * 1.45)
			local s = rng:NextNumber(0.9, 1.9)
			b:blob(V3(s, s, s) * V3(1, 0.7, 1), 1, CF(math.cos(a) * r, y, math.sin(a) * r), spots)
		end
		return b
	end
end

local function log(): B
	local b = Mesh.new()
	local path = Mesh.curve({ V3(-7.2, 1.6, 0), V3(-2, 1.8, 0.3), V3(3, 1.7, -0.2), V3(7.2, 1.7, 0) }, 4)
	b:tube(path, 1.7, 12, P.Walnut)
	for _, s in { -1, 1 } do
		b:lathe(
			{ V2(0, 0), V2(1.35, 0), V2(1.35, 0.16), V2(0, 0.16) },
			16,
			CF(s * 7.24, 1.68, 0) * ANG(0, 0, -s * pi / 2),
			P.CreamDark
		)
		b:lathe(
			{ V2(0, 0), V2(0.7, 0), V2(0.7, 0.24), V2(0, 0.24) },
			14,
			CF(s * 7.24, 1.68, 0) * ANG(0, 0, -s * pi / 2),
			P.Mustard
		)
	end
	for i = 1, 6 do
		b:blob(V3(1.6, 0.8, 1.4), 1, CF(-6 + i * 2, 3.2, math.sin(i * 2) * 0.7), Color3.fromRGB(58, 152, 108))
	end
	b:lathe(
		{ V2(0, 0), V2(0.25, 0), V2(0.2, 1.2), V2(0.9, 1.1), V2(0.5, 1.8), V2(0, 2) },
		10,
		CF(3.4, 3.2, 0),
		{ P.Cream, P.Cream, P.Cream, P.Tomato, P.Tomato, P.Tomato }
	)
	return b
end

local function snail(): B
	local b = Mesh.new()
	b:loft({
		Mesh.ring(CF(0, 0.7, 6), 1.4, 0.8, 12, 2),
		Mesh.ring(CF(0, 0.9, 3), 3.4, 1.8, 12, 2),
		Mesh.ring(CF(0, 1, -1), 3.8, 2, 12, 2),
		Mesh.ring(CF(0, 1.6, -4), 2.6, 2.4, 12, 2),
		Mesh.ring(CF(0, 2.6, -5.4), 1.9, 1.9, 12, 2),
	}, P.Pink, true, true)
	b:blob(V3(2.4, 2.4, 2.2), 2, CF(0, 3.2, -5), P.Pink)
	for _, s in { -1, 1 } do
		b:tube({ V3(s * 0.6, 3.8, -5), V3(s * 1, 6, -5.4) }, 0.2, 6, P.Pink)
		b:blob(V3(1, 1, 1), 2, CF(s * 1, 6.2, -5.5), P.Cream)
		b:blob(V3(0.5, 0.5, 0.4), 1, CF(s * 1, 6.2, -5.95), P.Ink)
	end
	-- shell: a spiral of fat rings
	for i = 0, 26 do
		local t = i / 26
		local a = t * pi * 4.4
		local r = 2.7 * (1 - t * 0.86)
		b:blob(
			V3(3.4, 2.2, 2.2) * (1.05 - t * 0.55),
			1,
			CF(0, 4 + math.sin(a) * r, 0.9 + math.cos(a) * r),
			P.Mustard:Lerp(P.Tomato, t)
		)
	end
	return b
end

local function disco(): B
	local b = Mesh.new()
	b:lathe(
		{ V2(0, 0), V2(4, 0), V2(3, 1.4), V2(2, 5), V2(1.8, 11), V2(2.6, 14.4), V2(0, 14.6) },
		20,
		nil,
		{ P.CreamDark, P.CreamDark, P.Cream, P.Cream, P.Cream, GLOW, GLOW }
	)
	b:lathe(
		{ V2(2, 14), V2(8, 13.6), V2(11, 13), V2(12, 13.6), V2(11.6, 15.6), V2(9, 19), V2(5, 21.2), V2(0, 22) },
		36,
		nil,
		{ GLOW, GLOW, GLOW, P.Tomato, P.Tomato, P.Tomato, P.Tomato, P.Tomato }
	)
	for i = 1, 14 do
		local a, t = i * 2.4, 0.2 + (i % 5) * 0.16
		local r, y = 11.3 * math.sin(t * 1.5), 13.4 + 8.4 * math.cos(t * 1.5)
		b:blob(V3(3, 2, 3) * (0.7 + (i % 3) * 0.25), 1, CF(math.cos(a) * r, y, math.sin(a) * r), P.Cream)
	end
	return b
end

-- A film-leader card, painted on both sides. The board is white so the client can tint it.
local function countBoard(): B
	local b = Mesh.new()
	b:extrude(rounded(7.4, 9.8, 1.1), 0.7, 0.12, CF(0, 4.95, 0), Color3.new(1, 1, 1))
	for _, x in { -2.6, 2.6 } do
		b:box(V3(0.7, 0.35, 2.2), 0.08, CF(x, 0.18, 0), PLY_DARK)
	end
	return b
end
local function countDisc(): B
	local b = Mesh.new()
	local at = CF(0, 5.1, 0)
	b:extrude(rounded(6.4, 8.6, 0.7), 0.84, 0.05, CF(0, 4.95, 0), P.Cream)
	b:box(V3(6.2, 0.16, 0.9), 0.02, at, P.ChocolateDark)
	b:box(V3(0.16, 8.4, 0.9), 0.02, at, P.ChocolateDark)
	for i, r in { 2.9, 2.62, 2.35, 2.1 } do
		b:lathe(
			{ V2(0, -0.46 - i * 0.015), V2(r, -0.46 - i * 0.015), V2(r, 0.46 + i * 0.015), V2(0, 0.46 + i * 0.015) },
			30,
			at * ANG(pi / 2, 0, 0),
			if i % 2 == 1 then P.ChocolateDark else P.Cream
		)
	end
	return b
end

local function face(fn: () -> B): () -> B
	return function()
		bare = true
		local b = fn()
		bare = false
		return b
	end
end
local function shaded(fn: () -> B, low: number?): () -> MeshPart?
	return function()
		local b = fn()
		b:shade({ low = low or 0.62, high = 1.06, grain = 0.05, under = 0.3, tint = Color3.fromRGB(70, 40, 80) })
		return b:build({ smooth = 42, material = Enum.Material.SmoothPlastic })
	end
end

PropMeshes.jobs = {
	Diner = shaded(diner, 0.75),
	DinerFace = shaded(face(diner), 0.75),
	Motel = shaded(motel, 0.75),
	MotelFace = shaded(face(motel), 0.75),
	Hills = shaded(hills, 0.85),
	HillsFace = shaded(face(hills), 0.85),
	Record = shaded(record, 0.8),
	RecordFace = shaded(face(record), 0.8),
	Moon = shaded(moon, 0.85),
	MoonFace = shaded(face(moon), 0.85),
	Reeds = shaded(reeds, 0.7),
	ReedsFace = shaded(face(reeds), 0.7),
	CountFace = shaded(countBoard, 0.85),
	CountDisc = shaded(countDisc, 0.9),
	Crate = shaded(crate, 0.7),
	Barrel = shaded(barrel, 0.75),
	CarBody = shaded(carBody, 0.8),
	CarTrim = shaded(carTrim, 0.85),
	Palm = shaded(palm, 0.8),
	Spot = shaded(spot, 0.8),
	Camera = shaded(camera, 0.8),
	LetterC = shaded(letter({ arc(0.4, 5.2, 2.6, 3.7, 50, 310, 8) }, P.Tomato), 0.8),
	LetterH = shaded(
		letter({
			{ V3(-2.5, 1.5, 0), V3(-2.5, 8.8, 0) },
			{ V3(2.5, 1.5, 0), V3(2.5, 8.8, 0) },
			{ V3(-2.4, 5.2, 0), V3(2.4, 5.2, 0) },
		}, P.Mustard),
		0.8
	),
	LetterA = shaded(
		letter({
			{ V3(-2.8, 1.5, 0), V3(-0.4, 8.8, 0) },
			{ V3(2.8, 1.5, 0), V3(0.4, 8.8, 0) },
			{ V3(-1.7, 4.2, 0), V3(1.7, 4.2, 0) },
		}, P.Teal),
		0.8
	),
	LetterO = shaded(letter({ arc(0, 5.2, 2.7, 3.7, 90, 450, 12) }, P.Orange), 0.8),
	LetterS = shaded(
		letter({
			{
				V3(2.4, 7.9, 0),
				V3(0, 8.9, 0),
				V3(-2.3, 7.4, 0),
				V3(-0.8, 5.6, 0),
				V3(1.4, 4.6, 0),
				V3(2.3, 2.9, 0),
				V3(0, 1.5, 0),
				V3(-2.4, 2.4, 0),
			},
		}, P.Tomato),
		0.8
	),
	Donut = shaded(donut, 0.85),
	DonutTop = shaded(donutTop, 0.8),
	ShroomA = shaded(shroom(P.Tomato, P.Cream), 0.7),
	ShroomB = shaded(shroom(Color3.fromRGB(116, 74, 150), P.Mustard), 0.7),
	ShroomC = shaded(shroom(P.Mustard, P.Tomato), 0.7),
	Log = shaded(log, 0.7),
	Snail = shaded(snail, 0.8),
	Disco = shaded(disco, 0.8),
} :: { [string]: () -> MeshPart? }

return PropMeshes
