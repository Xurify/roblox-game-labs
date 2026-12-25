--!strict
--!native
--[[ Pencils: the drawing things. A flat wooden case that stands open: twelve pencils in the tray, the pad in the lid.
  Pencils.COLORS                 twelve, in the order in which they lie in the case
  Pencils.nearest(hex) -> n      the pencil a kid takes for this color
  Pencils.<name>(...) -> Mesh.Builder
     case(missing, pad, flat)    missing = { [n] = true }: really not there; pad = false: it lies on somebody's lap
                                 flat = the lid is folded back under the tray
     pencil(n)  pad()  ledge()  lamp()
The foot of the case is the middle of its tray, its front looks to -Z. A pencil stands on its tip. The pad lies flat, the top edge
of the paper to -Z. Ledge and lamp hang on the plane z = 0 and look to -Z, like everything in Shapes. ]]
local client = script.Parent.Parent
local Mesh = require(client.Kit.Mesh)

local Pencils = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local hex = Color3.fromHex

Pencils.COLORS = {
	hex("D9483B"),
	hex("EE8A2C"),
	hex("F4C63A"),
	hex("9CC25A"),
	hex("4F9355"),
	hex("57B7B0"),
	hex("4C8FD0"),
	hex("3D4F9A"),
	hex("8A5CB0"),
	hex("E27FAE"),
	hex("94603A"),
	hex("3A3440"),
}
local WOOD, DARK, INSIDE = hex("C98F56"), hex("8E5A34"), hex("E6C896")
local CONE, PAPER, BOARD = hex("F0D2A2"), hex("FBF3E0"), hex("A7794E")
local LONG, THICK = 0.66, 0.043
Pencils.LONG = LONG
Pencils.WIDE, Pencils.DEEP, Pencils.HIGH = 1.26, 0.86, 1.02 -- of the whole case, the lid is up
Pencils.PAD = v3(1.08, 0.075, 0.88)

function Pencils.nearest(color: string): number
	local c = hex(color)
	local best, far = 1, math.huge
	for n, q in Pencils.COLORS do
		local d = (q.R - c.R) ^ 2 + (q.G - c.G) ^ 2 + (q.B - c.B) ^ 2
		if d < far then
			best, far = n, d
		end
	end
	return best
end

-- six sides, a dipped end, cut wood, the lead
local function pencil(b: Mesh.Builder, n: number, at: CFrame)
	local color = Pencils.COLORS[n]
	b:lathe({
		v2(0, 0),
		v2(THICK * 0.3, 0.05),
		v2(THICK * 0.3, 0.051),
		v2(THICK, 0.16),
		v2(THICK, 0.161),
		v2(THICK, LONG - 0.06),
		v2(THICK, LONG - 0.059),
		v2(THICK * 0.9, LONG),
		v2(0, LONG + 0.012),
	}, 7, at, { color, color, CONE, CONE, color, color, PAPER, PAPER, PAPER })
end
function Pencils.pencil(n: number): Mesh.Builder
	local b = Mesh.new()
	pencil(b, n, CFrame.identity)
	return b
end

local function sheets(b: Mesh.Builder, at: CFrame)
	local w, h, d = Pencils.PAD.X, Pencils.PAD.Y, Pencils.PAD.Z
	b:box(v3(w, 0.024, d), 0.008, at * cf(0, 0.012, 0), BOARD)
	-- never quite straight: that is what makes it a pile of paper
	for i = 0, 2 do
		b:box(
			v3(w - 0.05, 0.015, d - 0.05),
			0.004,
			at * cf(0, 0.031 + i * 0.016, 0) * ang(0, (i - 1) * 0.008, 0),
			PAPER
		)
	end
	b:box(v3(w, h + 0.008, 0.09), 0.02, at * cf(0, h / 2, -d / 2 + 0.045), hex("B8483C"))
end
function Pencils.pad(): Mesh.Builder
	local b = Mesh.new()
	sheets(b, CFrame.identity)
	return b
end

function Pencils.case(missing: { [number]: boolean }, pad: boolean, flat: boolean?): Mesh.Builder
	local b = Mesh.new()
	local w, d, rim = Pencils.WIDE, 0.8, 0.05
	b:box(v3(w, 0.05, d), 0.015, cf(0, 0.025, 0), WOOD)
	for s = -1, 1, 2 do
		b:box(v3(rim, 0.15, d), 0.018, cf(s * (w - rim) / 2, 0.075, 0), WOOD)
		b:box(v3(w, 0.15, rim), 0.018, cf(0, 0.075, s * (d - rim) / 2), WOOD)
	end
	b:box(v3(w - 0.09, 0.012, d - 0.09), 0.003, cf(0, 0.055, 0), INSIDE)
	-- two bars with a dent for each pencil: where one is missing you see its place
	local step = (w - 0.16) / 12
	for _, z in { -0.17, 0.2 } do
		b:box(v3(w - 0.1, 0.04, 0.06), 0.01, cf(0, 0.075, z), DARK)
	end
	for n = 1, 12 do
		if not missing[n] then
			local x = (n - 6.5) * step
			pencil(b, n, cf(x, 0.128, -LONG / 2 - 0.005) * ang(pi / 2, 0, 0))
		end
	end
	if flat then
		b:box(v3(w, 0.07, d), 0.018, cf(0, -0.04, 0), WOOD)
		for i, p in b.p do
			b.p[i] = p + v3(0, 0.075, 0)
		end
		b:shade({ low = 0.9, high = 1.05, under = 0.2, grain = 0.04 })
		return b
	end
	-- the lid leans back on its hinge
	local lid = cf(0, 0.13, d / 2 - 0.02) * ang(0.17, 0, 0)
	local h = 0.98
	b:box(v3(w, h, 0.05), 0.02, lid * cf(0, h / 2, 0.02), WOOD)
	for s = -1, 1, 2 do
		b:box(v3(rim, h, 0.1), 0.018, lid * cf(s * (w - rim) / 2, h / 2, -0.03), WOOD)
	end
	b:box(v3(w, rim, 0.1), 0.018, lid * cf(0, h - rim / 2, -0.03), WOOD)
	b:box(v3(w - 0.1, h - 0.06, 0.01), 0.003, lid * cf(0, h / 2, -0.008), INSIDE)
	if pad then
		sheets(b, lid * cf(0, 0.48, -0.014) * ang(-pi / 2, 0, 0) * ang(0, pi, 0) * ang(0, 0, 0))
	end
	-- cloth ribbons over the corners hold the pad
	for s = -1, 1, 2 do
		b:box(v3(0.34, 0.05, 0.012), 0.004, lid * cf(s * 0.47, 0.13, -0.1) * ang(0, 0, s * 0.75), hex("4E8C86"))
	end
	b:shade({ low = 0.9, high = 1.05, under = 0.2, grain = 0.04 })
	return b
end

-- the shelf it stands on: screwed to the wood behind the driver
function Pencils.ledge(): Mesh.Builder
	local b = Mesh.new()
	local wood = hex("A8683C")
	b:box(v3(1.5, 0.09, 1.06), 0.03, cf(0, -0.045, -0.53), wood)
	b:box(v3(1.5, 0.08, 0.05), 0.02, cf(0, 0.02, -1.035), wood)
	for s = -1, 1, 2 do
		b:extrude(
			{ v2(0, 0), v2(0.72, 0), v2(0.6, -0.08), v2(0.1, -0.52), v2(0, -0.56) },
			0.08,
			0.02,
			cf(s * 0.52, -0.085, 0) * ang(0, pi / 2, 0),
			wood
		)
	end
	b:shade({ low = 0.85, high = 1.05, under = 0.22, grain = 0.06 })
	return b
end

-- a small lamp on the wood under the window, for one lap
function Pencils.lamp(): Mesh.Builder
	local b = Mesh.new()
	local wood, cream = hex("B9753F"), hex("F2E2BE")
	b:lathe({ v2(0.1, 0), v2(0.1, 0.03), v2(0.07, 0.05), v2(0, 0.05) }, 12, ang(-pi / 2, 0, 0), wood)
	b:tube(
		Mesh.curve({ v3(0, 0, -0.03), v3(0, 0.02, -0.16), v3(0, 0.14, -0.26), v3(0, 0.15, -0.4) }, 4),
		0.026,
		6,
		wood
	)
	b:lathe({
		v2(0.045, 0.16),
		v2(0.075, 0.14),
		v2(0.19, -0.04),
		v2(0.2, -0.06),
		v2(0.18, -0.055),
		v2(0.06, 0.12),
		v2(0, 0.12),
	}, 16, cf(0, 0.09, -0.42) * ang(0.35, 0, 0), cream)
	b:shade({ low = 0.92, high = 1.04, under = 0.1, grain = 0.03 })
	return b
end
Pencils.BULB = cf(0, 0.09, -0.42) * ang(0.35, 0, 0)

-- what a finger leaves on a foggy pane, stroke by stroke: a sun, a house, a heart
local SCRIBBLE: { { { number } } } = {}
do
	local sun, heart = {}, {}
	for i = 0, 16 do
		local a = i / 16 * 2 * pi
		sun[i + 1] = { 0.2 + cos(a) * 0.09, 0.3 + sin(a) * 0.12 }
		heart[i + 1] = {
			0.82 + 0.11 * sin(a) ^ 3,
			0.42 - 0.13 * (0.81 * cos(a) - 0.31 * cos(2 * a) - 0.125 * cos(3 * a)),
		}
	end
	SCRIBBLE = {
		sun,
		{
			{ 0.38, 0.85 },
			{ 0.38, 0.48 },
			{ 0.52, 0.2 },
			{ 0.66, 0.48 },
			{ 0.66, 0.85 },
			{ 0.38, 0.85 },
		},
		heart,
	}
end
Pencils.STROKES = #SCRIBBLE
function Pencils.finger(upto: number): (number, number) -> (number, number, number, number)
	return function(x: number, y: number): (number, number, number, number)
		local near = math.huge
		for s = 1, upto do
			local list = SCRIBBLE[s]
			for i = 2, #list do
				local a, b = list[i - 1], list[i]
				local ax, ay, bx, by = a[1] * 96, a[2] * 72, b[1] * 96, b[2] * 72
				local dx, dy = bx - ax, by - ay
				local t = math.clamp(((x - ax) * dx + (y - ay) * dy) / math.max(dx * dx + dy * dy, 1e-6), 0, 1)
				near = math.min(near, ((x - ax - dx * t) ^ 2 + (y - ay - dy * t) ^ 2) ^ 0.5)
			end
		end
		return 0.16, 0.2, 0.32, math.clamp(3.1 - near, 0, 1) * 0.75
	end
end

return Pencils
