--!strict
--!optimize 2
-- HallShapes: the sculpted pieces that only live in the hall of Willow House.
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Furniture = require(script.Parent.Furniture)
local Patterns = require(script.Parent.Patterns)
local Props = require(script.Parent.Props)

local HallShapes = {}

local C = Color3.fromRGB
local V2, V3 = Vector2.new, Vector3.new
local CF, ANG = CFrame.new, CFrame.Angles
local rad = math.rad
type B = Mesh.Builder

local CREAM, BUTTER, CORAL, MINT = C(255, 240, 216), C(255, 210, 120), C(240, 116, 100), C(136, 206, 178)
local PLUM, LAV, SKY, WOOD = C(92, 62, 130), C(176, 158, 230), C(112, 160, 222), C(178, 112, 72)
local DARKWOOD, BRASS, INK, ROSE = C(120, 70, 62), C(234, 178, 88), C(50, 36, 70), C(236, 146, 164)
local star = Props.star
local sewingButton = Furniture.sewingButton

local function v(list: { { number } }): { Vector2 }
	local out = {}
	for i, p in list do
		out[i] = V2(p[1], p[2])
	end
	return out
end

local FACE = Enum.Material.SmoothPlastic

local make: { [string]: () -> MeshPart? } = {}

local function finish(b: B, name: string, smooth: number?, shade: boolean?): MeshPart?
	if shade ~= false then
		b:shade({ low = 0.66, high = 1.06, under = 0.34, grain = 0.03, tint = C(70, 42, 106) })
	end
	local part = b:build({ smooth = smooth or 42, material = FACE, name = name })
	if part then
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
	end
	return part
end

-- The back wall with a round hole for the moon window. Hole centre is the origin.
HallShapes.window = { x = -33, y = 39, r = 15.5 }
function make.windowWall()
	local w = HallShapes.window
	local left, right, bottom, top = -76 - w.x, 76 - w.x, -w.y, 66 - w.y
	local angles: { number } = {}
	for i = 0, 71 do
		table.insert(angles, i / 72 * math.pi * 2)
	end
	for _, c in { { left, bottom }, { right, bottom }, { left, top }, { right, top } } do
		table.insert(angles, math.atan2(c[2], c[1]) % (math.pi * 2))
	end
	table.sort(angles, function(a: number, b: number)
		return a > b
	end)
	local inner, outer, back = {}, {}, {}
	for i, a in angles do
		local x, y = math.cos(a), math.sin(a)
		local kx = if x > 0 then right / x elseif x < 0 then left / x else math.huge
		local ky = if y > 0 then top / y elseif y < 0 then bottom / y else math.huge
		local k = math.min(kx, ky)
		inner[i] = V3(x * w.r, y * w.r, 0)
		outer[i] = V3(x * k, y * k, 0)
		back[i] = V3(x * w.r, y * w.r, 2.4)
	end
	local b = Mesh.new()
	b:loft({ outer, inner, back }, Color3.new(1, 1, 1), false, false)
	local part = b:build({ smooth = 20, material = FACE, name = "WindowWall", uv = 13 })
	local content = Patterns.get("Hall")
	if part and content then
		(part :: any).TextureContent = content
	end
	return part
end

function make.windowFrame()
	local b = Mesh.new()
	local r = HallShapes.window.r
	b:lathe(
		v({ { r - 0.9, -0.6 }, { r - 0.9, 1 }, { r + 0.4, 1.6 }, { r + 1.4, 1.2 }, { r + 1.8, 0.4 }, { r + 1.8, -0.6 } }),
		56,
		ANG(rad(-90), 0, 0),
		C(214, 176, 206),
		true
	)
	b:lathe(
		v({ { 5.2, -0.4 }, { 5.2, 0.5 }, { 6, 0.5 }, { 6, -0.4 }, { 5.2, -0.4 } }),
		36,
		ANG(rad(-90), 0, 0),
		C(196, 158, 200)
	)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + math.pi / 8
		b:tube(
			{ V3(math.cos(a) * 5.6, math.sin(a) * 5.6, 0), V3(math.cos(a) * (r - 0.4), math.sin(a) * (r - 0.4), 0) },
			0.42,
			8,
			C(196, 158, 200)
		)
	end
	return finish(b, "WindowFrame")
end

function make.curtain()
	local b = Mesh.new()
	-- origin at the rod; the cloth hangs down and is tied back near the bottom
	b:sheet(11, 38, 30, 20, function(x, z)
		local k = (z + 19) / 38
		local fold = math.sin(x * 2.6 + k * 1.2) * (0.5 + k * 0.4)
		return fold, C(226, 104, 98):Lerp(C(150, 58, 92), 0.5 - fold * 0.5)
	end, nil, true)
	local p = b.p
	for i, q in p do
		local k = (q.Z + 19) / 38
		local pinch = 1 - 0.62 * math.exp(-((k - 0.66) / 0.17) ^ 2)
		p[i] = V3(-5.5 + (q.X + 5.5) * pinch, -k * 38, -q.Y)
	end
	return finish(b, "Curtain", 80, false)
end

function make.rod()
	local b = Mesh.new()
	b:tube({ V3(-30, 0, 0), V3(30, 0, 0) }, 0.6, 12, BRASS)
	for _, x in { -30, 30 } do
		b:blob(V3(2.6, 2.6, 2.6), 2, CF(x, 0, 0), BRASS)
	end
	for i = -9, 9 do
		b:lathe(v({ { 0.7, -0.15 }, { 1, 0 }, { 0.7, 0.15 } }), 12, CF(i * 3, 0, 0) * ANG(0, 0, rad(90)), BUTTER)
	end
	return finish(b, "CurtainRod")
end

-- The clock: 22 wide, 50 tall, front towards -Z. Its face is at y 37.
function make.clockBody()
	local b = Mesh.new()
	b:box(V3(24, 3, 16), 0.6, CF(0, 1.5, 0), DARKWOOD)
	b:box(V3(21, 7, 14), 0.5, CF(0, 6, 0), WOOD)
	b:box(V3(15, 4, 0.8), 0.4, CF(0, 6, -7), DARKWOOD)
	sewingButton(b, CF(0, 6, -7.5) * ANG(0, math.pi, 0), 1.3, BRASS)
	b:box(V3(20, 1.6, 14.6), 0.5, CF(0, 10, 0), DARKWOOD)
	-- waist: a frame around an open case
	for _, x in { -1, 1 } do
		b:box(V3(3.2, 17, 11), 0.4, CF(x * 6.6, 19, 0), WOOD)
		b:lathe(
			v({ { 0.7, 0 }, { 1.1, 0.4 }, { 0.8, 1 }, { 0.8, 15 }, { 1.1, 15.6 }, { 0.7, 16 } }),
			14,
			CF(x * 8.6, 11, -5),
			BRASS
		)
	end
	b:box(V3(11, 17, 1), 0.2, CF(0, 19, 4), C(74, 46, 92))
	b:box(V3(20, 2, 14.6), 0.6, CF(0, 27.8, 0), DARKWOOD)
	-- hood
	b:box(V3(22, 19, 13), 0.7, CF(0, 38, 0), WOOD)
	for _, x in { -1, 1 } do
		b:lathe(
			v({ { 1.1, 0 }, { 1.4, 0.5 }, { 0.9, 1.4 }, { 0.9, 15 }, { 1.4, 16 }, { 1.1, 17 } }),
			14,
			CF(x * 10.4, 29, -6),
			DARKWOOD
		)
	end
	b:lathe(
		v({ { 8.4, 0 }, { 9.4, 0.2 }, { 9.6, 0.9 }, { 8.8, 1.4 }, { 8.2, 1 } }),
		48,
		CF(0, 38, -6.4) * ANG(rad(-90), 0, 0),
		BRASS
	)
	-- crest: two scrolls and a moon
	b:box(V3(24, 1.6, 15), 0.5, CF(0, 48, 0), DARKWOOD)
	for _, s in { -1, 1 } do
		b:tube(
			Mesh.curve({
				V3(s * 11, 49, -5),
				V3(s * 7, 51.4, -5),
				V3(s * 3.4, 54.4, -5),
				V3(s * 2, 53, -5),
				V3(s * 3.2, 52, -5),
			}, 6),
			function(t)
				return 1.4 - t * 0.7
			end,
			10,
			WOOD
		)
	end
	local moon = {}
	for i = 0, 14 do
		local a = rad(50) + i / 14 * rad(260)
		table.insert(moon, V3(math.cos(a) * 2.4, 57.4 + math.sin(a) * 2.4, -5))
	end
	b:tube(moon, function(t)
		return 0.1 + math.sin(t * math.pi) * 0.95
	end, 10, BUTTER)
	return finish(b, "GrandClock")
end

function make.clockFace()
	local b = Mesh.new()
	b:lathe(
		v({ { 0, 0 }, { 8.4, 0 }, { 8.4, 0.3 }, { 8, 0.4 }, { 0, 0.55 } }),
		48,
		ANG(rad(-90), 0, 0),
		C(255, 236, 196)
	)
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		local at = CF(math.sin(a) * 6.9, math.cos(a) * 6.9, -0.5) * ANG(0, 0, -a)
		if i == 0 then
			b:extrude(star(5, 1.2, 0.55), 0.3, 0.08, at, CORAL)
		elseif i % 3 == 0 then
			b:box(V3(0.8, 1.7, 0.3), 0.12, at, PLUM)
		else
			b:box(V3(0.4, 1, 0.3), 0.1, at, C(150, 110, 150))
		end
	end
	-- a sleepy face
	for _, s in { -1, 1 } do
		local lid = {}
		for i = 0, 8 do
			local t = i / 8
			lid[i + 1] = V3(s * 2.7 + (t - 0.5) * 2.4, 1.6 - math.sin(t * math.pi) * 0.7, -0.6)
		end
		b:tube(lid, 0.16, 6, PLUM)
		b:blob(V3(1.8, 1.1, 0.24), 2, CF(s * 4, -0.5, -0.5), ROSE)
	end
	local smile = {}
	for i = 0, 8 do
		local t = i / 8
		smile[i + 1] = V3((t - 0.5) * 2.6, -2.4 - math.sin(t * math.pi) * 0.7, -0.6)
	end
	b:tube(smile, 0.16, 6, PLUM)
	return finish(b, "ClockFace", 40, false)
end

local function hand(len: number, w: number, color: Color3): B
	local b = Mesh.new()
	b:extrude(
		{ V2(-w * 0.5, -1), V2(w * 0.5, -1), V2(w, len * 0.62), V2(0, len), V2(-w, len * 0.62) },
		0.3,
		0.1,
		nil,
		color
	)
	b:lathe(v({ { 0, -0.3 }, { 0.75, -0.3 }, { 0.75, 0.3 }, { 0, 0.4 } }), 16, ANG(rad(-90), 0, 0), BRASS)
	return b
end
function make.handLong()
	return finish(hand(6.2, 0.42, PLUM), "HandLong", 30, false)
end
function make.handShort()
	return finish(hand(4, 0.6, CORAL), "HandShort", 30, false)
end
function make.pendulum()
	local b = Mesh.new()
	b:box(V3(0.5, 13, 0.3), 0.1, CF(0, -6.5, 0), BRASS)
	b:lathe(
		v({ { 0, -0.5 }, { 2.6, -0.3 }, { 2.8, 0 }, { 2.6, 0.3 }, { 0, 0.5 } }),
		28,
		CF(0, -13.4, 0) * ANG(rad(90), 0, 0),
		BRASS
	)
	b:extrude(star(5, 1.5, 0.7), 0.3, 0.1, CF(0, -13.4, -0.6), BUTTER)
	return finish(b, "Pendulum")
end

function make.stairs()
	local b = Mesh.new()
	-- origin at the foot, centre of the width; climbs towards +Z
	for i = 1, 11 do
		local h, z = i * 3.4, (i - 1) * 6
		b:box(V3(26, h - 0.8, 5.8), 0.1, CF(0, (h - 0.8) / 2, z + 3.1), C(226, 200, 212))
		b:box(V3(27, 0.9, 6.8), 0.35, CF(0, h - 0.45, z + 2.8), WOOD)
		b:box(V3(14, 0.2, 6.9), 0.08, CF(0, h + 0.05, z + 2.75), CORAL)
		b:box(V3(14, 3.4, 0.25), 0.08, CF(0, h - 1.7, z - 0.62), CORAL)
		for _, s in { -1, 1 } do
			b:box(V3(0.8, 0.24, 6.95), 0.08, CF(s * 6.4, h + 0.08, z + 2.72), BUTTER)
			b:box(V3(0.8, 3.4, 0.3), 0.08, CF(s * 6.4, h - 1.7, z - 0.64), BUTTER)
		end
		b:tube({ V3(-7.6, h + 0.3, z - 0.5), V3(7.6, h + 0.3, z - 0.5) }, 0.22, 6, BRASS)
	end
	return finish(b, "Stairs", 25)
end
function make.railing()
	local b = Mesh.new()
	for i = 1, 11 do
		local h, z = i * 3.4, (i - 1) * 6
		for k = 0, 1 do
			b:lathe(
				v({ { 0.5, 0 }, { 0.35, 0.8 }, { 0.75, 2.6 }, { 0.3, 4.4 }, { 0.45, 7.4 + k * 1.2 } }),
				8,
				CF(-12.4, h, z + 1.3 + k * 3),
				C(238, 214, 220)
			)
		end
	end
	b:tube({ V3(-12.4, 10.6, -1), V3(-12.4, 10.6 + 34, 60), V3(-12.4, 45.4, 66) }, 0.95, 12, DARKWOOD)
	b:box(V3(3.4, 11, 3.4), 0.5, CF(-12.4, 5.5, -1.6), DARKWOOD)
	b:box(V3(4.2, 1, 4.2), 0.3, CF(-12.4, 11.3, -1.6), BRASS)
	b:blob(V3(3.8, 3.8, 3.8), 3, CF(-12.4, 13.6, -1.6), BUTTER)
	return finish(b, "Railing")
end

-- Rocking horse, nose towards +Z, origin on the floor.
function make.horse()
	local b = Mesh.new()
	local coat = C(246, 230, 226)
	b:blob(V3(6, 5.6, 11.4), 3, CF(0, 9.6, -0.4), coat, function(d)
		return 1 + math.max(0, d.Z) * 0.06
	end)
	b:tube(Mesh.curve({ V3(0, 10.4, 3.6), V3(0, 13.6, 5.4), V3(0, 16.6, 6.2) }, 6), function(t)
		return 2.3 - t * 0.9
	end, 14, coat)
	b:blob(V3(2.9, 3, 5.4), 3, CF(0, 16.9, 7.8) * ANG(rad(24), 0, 0), coat)
	b:blob(V3(2.5, 2.2, 2.2), 2, CF(0, 15.9, 9.8), C(255, 206, 200))
	for _, s in { -1, 1 } do
		b:blob(V3(0.7, 0.9, 0.7), 2, CF(s * 1.36, 17.5, 8.2), INK)
		b:lathe(v({ { 0.55, 0 }, { 0.4, 0.9 }, { 0, 1.7 } }), 8, CF(s * 0.8, 18, 6) * ANG(0, 0, rad(-s * 12)), coat)
		b:tube(Mesh.curve({ V3(s * 1.9, 8, 3.6), V3(s * 2.4, 5, 5.2), V3(s * 2.6, 2.2, 6.2) }, 5), function(t)
			return 1.25 - t * 0.6
		end, 10, coat)
		b:tube(Mesh.curve({ V3(s * 1.9, 8, -4), V3(s * 2.4, 5, -5.4), V3(s * 2.6, 2.2, -6.2) }, 5), function(t)
			return 1.35 - t * 0.7
		end, 10, coat)
		b:blob(V3(1.8, 1.3, 1.9), 1, CF(s * 2.6, 2.1, 6.4), PLUM)
		b:blob(V3(1.8, 1.3, 1.9), 1, CF(s * 2.6, 2.1, -6.4), PLUM)
		-- rockers
		local arc = {}
		for i = -10, 10 do
			local z = i * 1.05
			table.insert(arc, V3(s * 2.7, 0.55 + (z / 10) ^ 2 * 2.6, z))
		end
		b:tube(arc, 0.62, 10, CORAL)
		b:blob(V3(1.7, 1.7, 1.7), 2, CF(s * 2.7, 3.4, 10.6), BUTTER)
		b:blob(V3(1.7, 1.7, 1.7), 2, CF(s * 2.7, 3.4, -10.6), BUTTER)
		-- bridle
		b:tube({ V3(s * 1.6, 16.2, 9.2), V3(s * 1.7, 15.6, 6.4), V3(s * 2.6, 12.4, 1.6) }, 0.18, 6, CORAL)
	end
	for _, z in { -5, 5 } do
		b:tube({ V3(-2.7, 1.2, z), V3(2.7, 1.2, z) }, 0.4, 8, BUTTER)
	end
	-- mane and tail in yarn
	for i = 0, 9 do
		local t = i / 9
		b:blob(
			V3(1.7, 1.9, 1.6),
			1,
			CF(math.sin(i * 2.2) * 0.35, 18.8 - t * 7.2, 5.4 - t * 3.4 + math.sin(t * 3) * -0.4),
			if i % 2 == 0 then CORAL else ROSE
		)
	end
	for i = -2, 2 do
		b:tube(
			Mesh.curve({ V3(i * 0.2, 10.4, -5.6), V3(i * 0.5, 9.6, -8), V3(i * 0.9, 5.6 + math.abs(i) * 0.4, -8.8) }, 5),
			function(t)
				return 0.55 - t * 0.35
			end,
			7,
			if i % 2 == 0 then CORAL else ROSE
		)
	end
	-- saddle
	b:blob(V3(6.5, 2.4, 5), 3, CF(0, 11.4, -0.8), PLUM)
	b:blob(V3(6.7, 1, 5.4), 3, CF(0, 10.7, -0.8), BUTTER)
	b:extrude(star(5, 1, 0.46), 0.3, 0.08, CF(3.2, 10, -0.8) * ANG(0, rad(90), 0), BUTTER)
	b:extrude(star(5, 1, 0.46), 0.3, 0.08, CF(-3.2, 10, -0.8) * ANG(0, rad(90), 0), BUTTER)
	return finish(b, "RockingHorse", 60)
end

-- Round braided rug, radius 20.
function make.rug()
	local b = Mesh.new()
	local rings = {
		{ 20, C(196, 84, 84) },
		{ 18, C(236, 206, 176) },
		{ 17, C(92, 62, 128) },
		{ 14, C(150, 124, 196) },
		{ 12.4, C(92, 62, 128) },
		{ 10, C(226, 176, 104) },
		{ 8.8, C(196, 84, 84) },
		{ 4.6, C(236, 206, 176) },
		{ 3.6, C(108, 166, 146) },
	}
	local profile, colors = { V2(0, 0), V2(20.4, 0) }, { PLUM, PLUM }
	for i, r in rings do
		local inner = if rings[i + 1] then rings[i + 1][1] :: number else 0
		local r0 = r[1] :: number
		local n = math.max(1, math.floor((r0 - inner) / 0.9))
		for k = 0, n - 1 do
			local a = r0 - (r0 - inner) * k / n
			local z = r0 - (r0 - inner) * (k + 0.5) / n
			table.insert(profile, V2(a, 0.16))
			table.insert(colors, r[2] :: Color3)
			table.insert(profile, V2(z, 0.3))
			table.insert(colors, r[2] :: Color3)
		end
	end
	table.insert(profile, V2(0, 0.2))
	table.insert(colors, CORAL)
	b:lathe(profile, 56, nil, colors)
	return finish(b, "RoundRug", 50, false)
end

function make.track()
	local b = Mesh.new()
	for _, r in { 22.6, 24.4 } do
		b:lathe(
			v({ { r - 0.14, 0.3 }, { r - 0.14, 0.62 }, { r + 0.14, 0.62 }, { r + 0.14, 0.3 } }),
			64,
			nil,
			BRASS,
			true
		)
	end
	for i = 0, 47 do
		local a = i / 48 * math.pi * 2
		b:box(V3(3.2, 0.3, 0.8), 0.08, ANG(0, a, 0) * CF(23.5, 0.16, 0), DARKWOOD)
	end
	return finish(b, "Track", 30, false)
end

local function wheels(b: B, len: number, r: number)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b:lathe(
				v({ { 0, -0.2 }, { r, -0.2 }, { r, 0.2 }, { 0, 0.24 } }),
				16,
				CF(x * 1.05, r, z * len * 0.32) * ANG(0, 0, rad(-90 * x)),
				BUTTER
			)
		end
	end
end
function make.engine() -- drives towards +Z
	local b = Mesh.new()
	wheels(b, 5, 0.7)
	b:box(V3(2, 0.7, 5), 0.2, CF(0, 1.2, 0), PLUM)
	b:tube({ V3(0, 2.3, -0.4), V3(0, 2.3, 2.4) }, 0.95, 16, CORAL)
	b:lathe(v({ { 0, 0 }, { 0.98, 0 }, { 0.8, 0.3 }, { 0, 0.36 } }), 16, CF(0, 2.3, 2.4) * ANG(rad(90), 0, 0), BRASS)
	b:box(V3(2.1, 2.6, 1.9), 0.2, CF(0, 2.8, -1.4), CORAL)
	b:box(V3(2.6, 0.35, 2.4), 0.15, CF(0, 4.2, -1.4), PLUM)
	b:lathe(v({ { 0.32, 0 }, { 0.32, 1 }, { 0.62, 1.5 }, { 0.5, 1.6 }, { 0, 1.4 } }), 12, CF(0, 3, 1.6), PLUM)
	b:blob(V3(0.8, 0.8, 0.8), 2, CF(0, 3.3, 0.4), BRASS)
	for _, x in { -1, 1 } do
		b:box(V3(0.1, 0.9, 0.9), 0.05, CF(x * 1.05, 3.1, -1.4), BUTTER)
	end
	return finish(b, "Engine")
end
function make.wagon()
	local b = Mesh.new()
	wheels(b, 4, 0.6)
	b:box(V3(2, 0.4, 4), 0.15, CF(0, 1, 0), DARKWOOD)
	b:box(V3(2.1, 1.3, 4), 0.2, CF(0, 1.8, 0), Color3.new(1, 1, 1))
	for i = 0, 6 do
		b:blob(
			V3(1.1, 1.1, 1.1),
			1,
			CF(math.sin(i * 2.4) * 0.45, 2.7, -1.4 + i * 0.46),
			({ BUTTER, CORAL, MINT, LAV })[i % 4 + 1]
		)
	end
	return finish(b, "Wagon")
end

function make.dome()
	local b = Mesh.new()
	b:lathe(
		v({ { 8.6, 0 }, { 8.7, 5 }, { 8.4, 9 }, { 6.8, 12.4 }, { 3.8, 14.4 }, { 0, 15 } }),
		32,
		nil,
		C(214, 226, 255)
	)
	return finish(b, "Dome", 60, false)
end
function make.cakeStand()
	local b = Mesh.new()
	b:lathe(v({ { 0, 0 }, { 6, 0 }, { 5.4, 0.3 }, { 0, 0.3 } }), 32, nil, ROSE)
	local rim = {}
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		b:blob(V3(2.4, 0.9, 1.4), 1, ANG(0, a, 0) * CF(0, 0.4, 9), CREAM)
	end
	rim = v({ { 0, 0.2 }, { 9.2, 0.2 }, { 9.4, 0.5 }, { 0, 0.55 } })
	b:lathe(rim, 40, nil, { ROSE, ROSE, CREAM, CREAM })
	b:lathe(v({ { 0.7, 0 }, { 0.9, 0.6 }, { 1.6, 1.4 }, { 1.2, 2.4 }, { 0, 2.8 } }), 16, CF(0, 15, 0), BRASS)
	return finish(b, "CakeStand")
end

-- Four stalls. 12 x 7 x 6, front towards +Z, origin on the floor.
make["Stall_Album"] = function() -- a reading stand with the photo album lying open on it
	local b = Mesh.new()
	b:lathe(
		v({
			{ 0, 0 },
			{ 3.4, 0 },
			{ 3.4, 0.5 },
			{ 2.6, 0.9 },
			{ 1, 1.5 },
			{ 0.8, 3.4 },
			{ 1.3, 4 },
			{ 0.9, 4.6 },
			{ 0, 4.8 },
		}),
		22,
		CF(),
		{ WOOD, WOOD, WOOD, WOOD, DARKWOOD, BRASS, WOOD, WOOD }
	)
	local lid = CF(0, 5.6, 0) * ANG(rad(38), 0, 0)
	b:box(V3(11.6, 0.6, 7.4), 0.25, lid, WOOD)
	b:box(V3(11.6, 0.9, 0.6), 0.2, lid * CF(0, 0.5, 3.6), DARKWOOD)
	b:box(V3(10.8, 0.4, 6.6), 0.2, lid * CF(0, 0.45, -0.1), CORAL)
	for _, s in { -1, 1 } do
		b:box(V3(5, 0.5, 6), 0.2, lid * CF(s * 2.56, 0.8, -0.1) * ANG(0, 0, rad(s * 3)), CREAM)
	end
	b:box(V3(0.7, 0.1, 3), 0.04, lid * CF(3.6, 1.1, 3.4), BUTTER)
	for _, s in { -1, 1 } do
		sewingButton(b, lid * CF(s * 5.2, 0.2, 3.95), 0.6, BUTTER)
	end
	return finish(b, "PhotoAlbum")
end

make["Stall_Tricks"] = function() -- an open sewing box
	local b = Mesh.new()
	b:box(V3(12.6, 6, 6.6), 0.5, CF(0, 3.4, 0), CORAL)
	b:box(V3(13.2, 0.8, 7.2), 0.3, CF(0, 0.4, 0), WOOD)
	b:box(V3(13.2, 0.8, 7.2), 0.3, CF(0, 6.5, 0), WOOD)
	b:box(V3(11.6, 0.3, 5.6), 0.1, CF(0, 6.9, 0), PLUM)
	b:box(V3(12.8, 6.4, 0.8), 0.4, CF(0, 9.8, -4.6) * ANG(rad(-20), 0, 0), CORAL)
	b:box(V3(11, 5, 0.6), 0.6, CF(0, 9.8, -4.2) * ANG(rad(-20), 0, 0), CREAM)
	sewingButton(b, CF(0, 3.4, 3.35), 1.5, BUTTER)
	for i = -5, 5 do
		b:box(V3(0.7, 0.14, 0.1), 0.03, CF(i * 1.12, 5.4, 3.36), CREAM)
		b:box(V3(0.7, 0.14, 0.1), 0.03, CF(i * 1.12, 1.4, 3.36), CREAM)
	end
	for i, c in { MINT, BUTTER, LAV, SKY } do
		local x = -4.6 + (i - 1) * 1.9
		b:lathe(
			v({
				{ 0, 0 },
				{ 0.85, 0 },
				{ 0.85, 0.3 },
				{ 0.6, 0.4 },
				{ 0.75, 1.1 },
				{ 0.6, 1.9 },
				{ 0.85, 2 },
				{ 0.85, 2.3 },
				{ 0, 2.3 },
			}),
			14,
			CF(x, 7, 0.8 + (i % 2) * 0.7),
			{ WOOD, WOOD, WOOD, c, c, c, WOOD, WOOD, WOOD }
		)
	end
	b:blob(V3(3.4, 2.4, 3.4), 3, CF(3.7, 7.9, 0.3), C(226, 78, 78))
	b:extrude(star(6, 1, 0.4), 0.3, 0.08, CF(3.7, 9.1, 0.3) * ANG(rad(-90), 0, 0), C(108, 164, 104))
	for i = 0, 4 do
		local a = i * 1.3
		b:tube({
			V3(3.7 + math.cos(a) * 0.8, 8.8, 0.3 + math.sin(a) * 0.8),
			V3(3.7 + math.cos(a) * 1.7, 10.4, 0.3 + math.sin(a) * 1.7),
		}, 0.07, 5, CREAM)
		b:blob(
			V3(0.4, 0.4, 0.4),
			1,
			CF(3.7 + math.cos(a) * 1.7, 10.4, 0.3 + math.sin(a) * 1.7),
			({ BUTTER, MINT, LAV, SKY, CREAM })[i + 1]
		)
	end
	return finish(b, "SewingBox")
end
make["Stall_Dress up"] = function() -- a wardrobe with its doors open
	local b = Mesh.new()
	b:box(V3(10.6, 15, 5), 0.4, CF(0, 8.3, -0.6), MINT)
	b:box(V3(9, 12.6, 0.6), 0.3, CF(0, 8.4, 1.8), C(66, 44, 98))
	b:box(V3(12, 1.2, 6.2), 0.4, CF(0, 0.6, -0.4), WOOD)
	b:box(V3(12, 1.2, 6.2), 0.4, CF(0, 16, -0.4), WOOD)
	b:extrude({ V2(-5.4, 0), V2(5.4, 0), V2(3, 1.8), V2(0, 2.8), V2(-3, 1.8) }, 4, 0.2, CF(0, 16.4, -0.4), MINT)
	b:extrude(star(5, 1, 0.5), 0.5, 0.1, CF(0, 17.7, 1.8), BUTTER)
	for _, s in { -1, 1 } do
		b:box(V3(4.6, 12.8, 0.5), 0.2, CF(s * 6.4, 8.4, 3.4) * ANG(0, rad(s * 62), 0), C(158, 220, 196))
		b:box(V3(3, 4.6, 0.3), 0.14, CF(s * 6.4, 11, 3.4) * ANG(0, rad(s * 62), 0) * CF(0, 0, 0.2), MINT)
		b:box(V3(3, 4.6, 0.3), 0.14, CF(s * 6.4, 5.6, 3.4) * ANG(0, rad(s * 62), 0) * CF(0, 0, 0.2), MINT)
	end
	b:tube({ V3(-4, 13.4, 2.4), V3(4, 13.4, 2.4) }, 0.2, 8, BRASS)
	for i, c in { CORAL, BUTTER, LAV, SKY, ROSE } do
		local x = -3.4 + (i - 1) * 1.7
		b:extrude({ V2(-0.7, -5.4), V2(0.7, -5.4), V2(0.5, -1), V2(0, -0.2), V2(-0.5, -1) }, 1, 0.2, CF(x, 13, 2.6), c)
	end
	b:lathe(
		v({ { 0, 0 }, { 1.9, 0 }, { 1.9, 0.2 }, { 1.1, 0.24 }, { 1.2, 2.2 }, { 0, 2.3 } }),
		18,
		CF(-2, 2.2, 3),
		{ PLUM, PLUM, PLUM, CORAL, PLUM, PLUM }
	)
	b:lathe(v({ { 1.2, 0 }, { 0.6, 1.4 }, { 0, 3 } }), 14, CF(2, 2.2, 3), { CORAL, BUTTER, BUTTER })
	return finish(b, "Wardrobe")
end
make["Stall_Cart"] = function() -- a rummage cart with a striped awning
	local b = Mesh.new()
	b:box(V3(11, 3, 5.4), 0.4, CF(0, 4, 0), PLUM)
	b:box(V3(11.6, 0.6, 6), 0.2, CF(0, 5.6, 0), WOOD)
	for _, s in { -1, 1 } do
		b:lathe(
			v({ { 1.9, -0.25 }, { 2.4, -0.25 }, { 2.4, 0.25 }, { 1.9, 0.25 }, { 1.9, -0.25 } }),
			24,
			CF(s * 3.6, 2.4, 3) * ANG(rad(90), 0, 0),
			BUTTER
		)
		b:blob(V3(1, 1, 0.8), 1, CF(s * 3.6, 2.4, 3), BUTTER)
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			b:tube(
				{ V3(s * 3.6, 2.4, 3), V3(s * 3.6 + math.cos(a) * 2.1, 2.4 + math.sin(a) * 2.1, 3) },
				0.17,
				6,
				BUTTER
			)
		end
		b:tube({ V3(s * 5.3, 5.6, 2.4), V3(s * 5.3, 12, 2.4) }, 0.24, 8, WOOD)
		b:tube({ V3(s * 5.3, 5.6, -2.4), V3(s * 5.3, 13.4, -2.4) }, 0.24, 8, WOOD)
	end
	for i = 0, 7 do
		local c = if i % 2 == 0 then CORAL else CREAM
		b:box(V3(1.52, 0.4, 7.4), 0.12, CF(-5.3 + i * 1.514, 12.9, 0.4) * ANG(rad(14), 0, 0), c)
		b:blob(V3(1.52, 1.7, 0.5), 1, CF(-5.3 + i * 1.514, 11.7, 4), c)
	end
	b:lathe(v({ { 0, 0 }, { 0.9, 0 }, { 1.4, 1 }, { 0.6, 2 }, { 0.8, 2.6 }, { 0, 2.6 } }), 16, CF(-3.8, 5.9, 0.6), SKY)
	b:box(V3(2.4, 2, 2), 0.2, CF(-0.8, 6.9, 0.6) * ANG(0, 0.3, 0), CORAL)
	b:box(V3(2.6, 0.5, 2.2), 0.15, CF(-0.8, 8.1, 0.6) * ANG(0, 0.3, 0), BUTTER)
	b:blob(V3(2.2, 2.2, 2.2), 3, CF(2, 7, 1), MINT)
	b:extrude(star(5, 1.2, 0.55), 0.5, 0.12, CF(4.2, 7.1, 0.6), BUTTER)
	b:tube({ V3(5.6, 5, 0), V3(7.6, 5.6, 0) }, 0.24, 8, WOOD)
	return finish(b, "RummageCart")
end
make["Stall_Trade"] = function() -- a swap table with a brass scale
	local b = Mesh.new()
	b:lathe(v({ { 0, 0 }, { 2.6, 0 }, { 2, 0.6 }, { 0.8, 1.2 }, { 0.8, 5 }, { 1.6, 5.4 }, { 0, 5.4 } }), 16, nil, WOOD)
	b:lathe(v({ { 0, 5.4 }, { 6, 5.4 }, { 6.2, 5.7 }, { 6, 6 }, { 0, 6 } }), 30, nil, WOOD)
	b:lathe(v({ { 6.35, 4 }, { 6.3, 6.05 }, { 0, 6.12 } }), 30, nil, LAV)
	for i = 0, 19 do
		local a = i / 20 * math.pi * 2
		b:blob(V3(1.8, 1.2, 0.4), 1, ANG(0, a, 0) * CF(0, 4, 6.3), CREAM)
	end
	b:lathe(
		v({ { 0, 6.1 }, { 1.4, 6.1 }, { 1.2, 6.5 }, { 0.3, 6.7 }, { 0.25, 11 }, { 0.5, 11.4 }, { 0, 11.8 } }),
		16,
		nil,
		BRASS
	)
	b:tube({ V3(-3.4, 10.4, 0), V3(3.4, 11.2, 0) }, 0.2, 8, BRASS)
	for _, s in { -1, 1 } do
		local y = 10.8 + s * 0.4
		for k = -1, 1, 2 do
			b:tube({ V3(s * 3.4, y, 0), V3(s * 3.4 + k * 1.1, y - 2.6, 0) }, 0.06, 5, BRASS)
		end
		b:lathe(
			v({ { 0, -0.5 }, { 1, -0.3 }, { 1.4, 0.1 }, { 1.3, 0.14 }, { 0, -0.2 } }),
			18,
			CF(s * 3.4, y - 2.6, 0),
			BRASS
		)
	end
	b:extrude(star(5, 0.8, 0.36), 0.4, 0.1, CF(3.4, 9.1, 0), CORAL)
	b:blob(V3(1.4, 1.4, 1.4), 2, CF(-3.4, 8.4, 0), MINT)
	for _, s in { -1, 1 } do
		b:lathe(
			v({ { 0, 0 }, { 1.3, 0 }, { 0.8, 0.5 }, { 0.6, 2.4 }, { 1.7, 3 }, { 1.8, 3.8 }, { 0, 4 } }),
			16,
			CF(s * 8.4, 0, 1.4),
			{ WOOD, WOOD, WOOD, WOOD, CORAL, CORAL, CORAL }
		)
	end
	return finish(b, "TradeTable")
end

-- A plinth like a cotton reel for the prop of the day.
function make.pedestal()
	local b = Mesh.new()
	b:lathe(v({ { 0, 0 }, { 4.4, 0 }, { 4.4, 0.7 }, { 3.4, 0.9 }, { 3.1, 1.1 } }), 28, nil, WOOD)
	for i = 0, 4 do
		b:lathe(
			v({ { 3, 0 }, { 3.3, 0.14 }, { 3, 0.28 } }),
			28,
			CF(0, 1 + i * 0.26, 0),
			if i % 2 == 0 then CORAL else ROSE
		)
	end
	b:lathe(v({ { 3.1, 2.2 }, { 4.2, 2.4 }, { 4.2, 3 }, { 0, 3 } }), 28, nil, WOOD)
	return finish(b, "Pedestal")
end

function make.lamp() -- a hanging lantern; origin at its hook
	local b = Mesh.new()
	b:tube({ V3(0, 0, 0), V3(0, -1.6, 0) }, 0.14, 6, BRASS)
	b:lathe(v({ { 0.2, -1.5 }, { 1, -2 }, { 3.6, -3.4 }, { 3.7, -3.8 }, { 3.2, -3.7 }, { 0.6, -2.3 } }), 24, nil, CORAL)
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		b:blob(V3(0.8, 0.7, 0.4), 1, ANG(0, a, 0) * CF(0, -3.8, 3.55), BUTTER)
	end
	return finish(b, "Lantern")
end

function make.bulb()
	local b = Mesh.new()
	b:blob(V3(1.9, 2.2, 1.9), 2, nil, Color3.new(1, 1, 1))
	return finish(b, "Bulb", 90, false)
end

function make.flag()
	local b = Mesh.new()
	b:extrude({ V2(0, -3.6), V2(1.7, 0), V2(-1.7, 0) }, 0.16, 0.04, nil, Color3.new(1, 1, 1))
	b:box(V3(3.4, 0.5, 0.24), 0.08, CF(0, -0.1, 0), CREAM)
	return finish(b, "Flag", 30, false)
end
function make.paperStar()
	local b = Mesh.new()
	b:extrude(star(5, 2, 0.9), 0.9, 0.4, nil, Color3.new(1, 1, 1))
	return finish(b, "PaperStar", 20, false)
end

function make.bookStack()
	local b = Mesh.new()
	local rng = Random.new(12)
	local y = 0
	for i, c in { PLUM, CORAL, MINT, BUTTER, SKY, ROSE } do
		local t = rng:NextNumber(2, 3.2)
		local w, d = 15 - i * 0.9, 11 - i * 0.6
		local at = CF(rng:NextNumber(-0.8, 0.8), y + t / 2, 0) * ANG(0, rng:NextNumber(-0.3, 0.3), 0)
		b:box(V3(w - 0.8, t - 0.6, d - 0.7), 0.1, at * CF(0.3, 0, 0), CREAM)
		b:box(V3(w, 0.4, d), 0.14, at * CF(0, t / 2 - 0.2, 0), c)
		b:box(V3(w, 0.4, d), 0.14, at * CF(0, -t / 2 + 0.2, 0), c)
		b:box(V3(0.6, t, d), 0.25, at * CF(-w / 2 + 0.2, 0, 0), c)
		for _, z in { -0.3, 0.3 } do
			b:box(V3(0.7, t * 0.94, 0.5), 0.1, at * CF(-w / 2 + 0.2, 0, z * d), BUTTER)
		end
		y += t
	end
	return finish(b, "BookStack", 30)
end

function make.reel()
	local b = Mesh.new()
	b:lathe(v({ { 0, 0 }, { 4, 0 }, { 4, 0.8 }, { 2.6, 1.2 }, { 2.6, 1.3 } }), 26, nil, WOOD)
	for i = 0, 9 do
		b:lathe(v({ { 2.8, 0 }, { 3.2, 0.3 }, { 2.8, 0.6 } }), 26, CF(0, 1.2 + i * 0.56, 0), Color3.new(1, 1, 1))
	end
	b:lathe(v({ { 2.6, 6.8 }, { 4, 7.2 }, { 4, 8 }, { 0.8, 8 }, { 0.7, 7.4 }, { 0, 7.4 } }), 26, nil, WOOD)
	return finish(b, "Reel", 45)
end

function make.bigButton()
	local b = Mesh.new()
	sewingButton(b, ANG(rad(-90), 0, 0), 3.4, Color3.new(1, 1, 1))
	return finish(b, "BigButton", 30, false)
end

-- Outside the window: layered hills and a crooked tree, near black-plum so the moon draws them.
function make.hills()
	local b = Mesh.new()
	local outline = { V2(-150, -40), V2(150, -40) }
	for i = 0, 40 do
		local x = 150 - i * 7.5
		table.insert(outline, V2(x, 16 + math.sin(x * 0.045) * 8 + math.sin(x * 0.13 + 1) * 3))
	end
	b:extrude(outline, 2, 0, nil, C(74, 54, 124))
	return finish(b, "Hills", 30, false)
end
function make.tree()
	local b = Mesh.new()
	local bark = C(48, 32, 78)
	b:tube(Mesh.curve({ V3(0, -30, 0), V3(1, 6, 0), V3(-2, 26, 0), V3(-7, 40, 0) }, 7), function(t)
		return 3.4 - t * 2.7
	end, 9, bark)
	for _, limb in
		{
			{ V3(0, 12, 0), V3(9, 22, 0), V3(20, 26, 0), V3(26, 34, 0) },
			{ V3(-1, 20, 0), V3(-10, 27, 0), V3(-20, 28, 0), V3(-24, 36, 0) },
			{ V3(9, 22, 0), V3(12, 32, 0), V3(18, 40, 0), V3(17, 46, 0) },
			{ V3(-3, 30, 0), V3(3, 38, 0), V3(6, 46, 0), V3(4, 52, 0) },
		}
	do
		b:tube(Mesh.curve(limb, 6), function(t)
			return 1.5 - t * 1.2
		end, 7, bark)
	end
	for i = 0, 26 do
		local a, r = i * 2.4, 6 + i * 0.9
		b:blob(
			V3(9, 6, 5),
			1,
			CF(math.cos(a) * r * 1.1, 34 + math.sin(a) * r * 0.55, 1),
			C(62, 44, 104),
			Mesh.rough(0.2, 2, i)
		)
	end
	return finish(b, "Tree", 60, false)
end

function make.frame() -- a picture frame, 8 x 10
	local b = Mesh.new()
	for _, s in { -1, 1 } do
		b:box(V3(9.6, 1.4, 0.9), 0.35, CF(0, s * 5.2, 0), BRASS)
		b:box(V3(1.4, 11.8, 0.9), 0.35, CF(s * 4.2, 0, 0), BRASS)
		for _, t in { -1, 1 } do
			b:blob(V3(2, 2, 1.3), 1, CF(s * 4.2, t * 5.2, 0.1), BUTTER)
		end
	end
	b:box(V3(7.4, 9.4, 0.4), 0.05, CF(0, 0, -0.1), C(150, 126, 190))
	return finish(b, "Frame")
end

function make.sconce()
	local b = Mesh.new()
	b:lathe(v({ { 0, 0 }, { 1.4, 0 }, { 1.2, 0.5 }, { 0, 0.7 } }), 18, ANG(rad(90), 0, 0), BRASS)
	b:tube(Mesh.curve({ V3(0, 0, 0.4), V3(0, -1, 2), V3(0, 0.6, 3) }, 5), 0.28, 8, BRASS)
	b:lathe(v({ { 0, 0 }, { 1.4, 0.3 }, { 1.2, 0.5 }, { 0, 0.5 } }), 16, CF(0, 0.6, 3), BRASS)
	b:lathe(v({ { 0, 0 }, { 0.6, 0 }, { 0.55, 3 }, { 0, 3.1 } }), 12, CF(0, 1, 3), CREAM)
	return finish(b, "Sconce")
end
function make.flame()
	local b = Mesh.new()
	b:lathe(v({ { 0, 0 }, { 0.5, 0.5 }, { 0.4, 1.1 }, { 0, 2.1 } }), 8, nil, Color3.new(1, 1, 1))
	return finish(b, "Flame", 80, false)
end

-- Wainscot strip of a given length, along X, centred, front +Z, 7 studs high at scale 1.
function HallShapes.wainscot(len: number, h: number): MeshPart?
	local b = Mesh.new()
	local white = C(238, 222, 236)
	b:box(V3(len, h, 0.4), 0, CF(0, h / 2, 0.1), white)
	b:box(V3(len, h * 0.16, 0.9), 0.14, CF(0, h * 0.08, 0.25), white)
	b:box(V3(len, h * 0.07, 1.1), 0.2, CF(0, h, 0.3), white)
	b:box(V3(len, h * 0.04, 0.7), 0.1, CF(0, h * 0.93, 0.2), white)
	local n = math.max(1, math.floor(len / (h * 0.62)))
	for i = 1, n do
		local w = len / n
		local x = -len / 2 + w * (i - 0.5)
		b:box(V3(w * 0.78, h * 0.62, 0.3), 0.12, CF(x, h * 0.53, 0.28), white)
		b:box(V3(w * 0.78 - h * 0.12, h * 0.5, 0.2), 0.08, CF(x, h * 0.53, 0.4), C(216, 196, 222))
	end
	return finish(b, "Wainscot", 25)
end
function HallShapes.crown(len: number, s: number): MeshPart?
	local b = Mesh.new()
	local white = C(238, 222, 236)
	b:box(V3(len, 1 * s, 0.6 * s), 0.12 * s, CF(0, -1.2 * s, 0.2 * s), white)
	b:box(V3(len, 0.9 * s, 1.3 * s), 0.2 * s, CF(0, -0.45 * s, 0.5 * s), white)
	return finish(b, "Crown", 25)
end

local cache: { [string]: MeshPart } = {}
local busy: { [string]: boolean } = {}
function HallShapes.get(name: string): MeshPart?
	while busy[name] do
		task.wait()
	end
	if cache[name] then
		return cache[name]
	end
	local fn = make[name]
	if not fn then
		return nil
	end
	busy[name] = true
	Mesh.turn()
	local ok, part = pcall(fn)
	busy[name] = nil
	if not ok then
		warn("[Prop Panic] hall shape " .. name .. ": " .. tostring(part))
		return nil
	end
	if part then
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		cache[name] = part
	end
	return part
end

return HallShapes
