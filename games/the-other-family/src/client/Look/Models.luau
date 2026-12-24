--!strict
--[[ What every thing of the house looks like: drawn once in its own space (foot on the floor, front looks to -z), then copied.
A model has groups; `joints` says where a group turns. Things.luau moves them. ]]
local Make = require(script.Parent.Make)
local Shape = require(script.Parent.Shape)

local V, V2, C, A = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local hex = Make.hex
local plank, turn, ball, pipe = Shape.plank, Shape.turn, Shape.ball, Shape.pipe

type Group = (name: string?) -> Shape.Pens
export type Flame = { at: Vector3, size: number, range: number, bright: number }
export type Model = {
	joints: { [string]: CFrame }?,
	draw: (Group) -> (),
	flames: { Flame }?,
}

local WALNUT, DARK, OAK = hex("7E4828"), hex("4E2C1C"), hex("9A6236")
local BRASS, COPPER, IRON, STEEL = hex("E0A04A"), hex("C8703F"), hex("3B363D"), hex("8D8A90")
local CREAM, RED, TEAL, GREEN, GOLD, PLUM, BLUE, INK =
	hex("F1E2C0"),
	hex("B03A32"),
	hex("2F6E67"),
	hex("4C7A5A"),
	hex("E3AC4E"),
	hex("6E3048"),
	hex("3F6596"),
	hex("2A2028")
local WAX = hex("F3E3BE")

local function dim(c: Color3, k: number): Color3
	return Color3.new(math.min(c.R * k, 1), math.min(c.G * k, 1), math.min(c.B * k, 1))
end

local Models = {} :: { [string]: Model }

-- ---------------------------------------------------------------- pieces
local function leg(b: Shape.Builder, at: Vector3, h: number, color: Color3, thick: number?)
	local t = (thick or 1) * 0.16
	turn(b, {
		t * 0.7,
		0,
		t * 0.95,
		h * 0.06,
		t * 0.6,
		h * 0.12,
		t * 1.05,
		h * 0.3,
		t * 0.75,
		h * 0.42,
		t * 1.1,
		h * 0.62,
		t * 0.8,
		h * 0.7,
		t * 1.25,
		h * 0.78,
		t * 1.25,
		h,
	}, 10, C(at), color)
end
local function knob(b: Shape.Builder, at: Vector3, r: number)
	turn(
		b,
		{ r * 0.4, 0, r * 0.4, r * 0.5, r, r * 0.9, r * 0.95, r * 1.5, 0, r * 1.8 },
		12,
		C(at) * A(-pi / 2, 0, 0),
		BRASS
	)
end
local function candle(p: Shape.Pens, at: Vector3, r: number, h: number)
	turn(p("china"), { r, 0, r * 1.04, h * 0.6, r * 0.92, h * 0.94, r * 0.7, h, 0, h - 0.05 }, 14, C(at), WAX)
	for i = 0, 2 do -- wax that ran down
		local a = i * 2.2 + 0.6
		local x, z = cos(a) * r, sin(a) * r
		pipe(p("china"), {
			at + V(x * 0.9, h, z * 0.9),
			at + V(x * 1.1, h * 0.85, z * 1.1),
			at + V(x * 1.08, h * (0.35 + i * 0.13), z * 1.08),
		}, 0.05, 6, WAX, 3)
	end
	pipe(p("plain"), { at + V(0, h - 0.05, 0), at + V(0.02, h + 0.16, 0) }, 0.02, 5, INK)
end
-- a panel door in a frame: middle at, looking to -z
local function panels(
	b: Shape.Builder,
	w: number,
	h: number,
	thick: number,
	at: CFrame,
	color: Color3,
	rows: { number },
	inner: Color3?
)
	plank(b, V(w, h, thick * 0.6), 0.04, at, dim(inner or color, 0.75))
	plank(b, V(0.42, h, thick), 0.08, at * C(-w / 2 + 0.21, 0, 0), color)
	plank(b, V(0.42, h, thick), 0.08, at * C(w / 2 - 0.21, 0, 0), color)
	local y = -h / 2
	for i, r in rows do
		local size = r * (h - 0.4)
		plank(b, V(w - 0.7, 0.4, thick), 0.08, at * C(0, y + 0.2, 0), color)
		plank(
			b,
			V(w - 1.15, size - 0.68, thick * 0.92),
			0.14,
			at * C(0, y + 0.2 + size / 2, 0),
			dim(inner or color, 1.06 + 0.03 * i)
		)
		y += size
	end
	plank(b, V(w - 0.7, 0.4, thick), 0.08, at * C(0, h / 2 - 0.2, 0), color)
end

--[[ A portrait of an ancestor, 1 = high to the frame. kind picks the person. ]]
type Ancestor = { skin: string, hair: string, coat: string, back: string, hat: string?, beard: boolean?, bun: boolean? }
local PEOPLE: { Ancestor } = {
	{ skin = "D9A27C", hair = "E9E3DA", coat = "3B4A66", back = "5B4636", hat = "top", beard = true },
	{ skin = "E8B896", hair = "7A2F22", coat = "2E5E50", back = "6B4A3A", bun = true },
	{ skin = "C98F68", hair = "2A1B1B", coat = "8E3B32", back = "3E4A46", beard = true },
	{ skin = "EFC8A8", hair = "D9B25C", coat = "6E3350", back = "4B5460", bun = true },
	{ skin = "D8A17E", hair = "5A3A28", coat = "C08A3A", back = "44323C", hat = "bow" },
}
local function Models_portrait(p: Shape.Pens, at: CFrame, w: number, h: number, kind: number)
	local who = PEOPLE[(kind - 1) % #PEOPLE + 1]
	local m, f = p("metal"), p("plain")
	-- frame: four rounded sides, corners with shells
	for _, s in { -1, 1 } do
		pipe(
			m,
			{ (at * C(s * w / 2, -h / 2, 0)).Position, (at * C(s * w / 2, h / 2, 0)).Position },
			0.17,
			8,
			hex("C98B38")
		)
		pipe(
			m,
			{ (at * C(-w / 2, s * h / 2, 0)).Position, (at * C(w / 2, s * h / 2, 0)).Position },
			0.17,
			8,
			hex("C98B38")
		)
		pipe(m, {
			(at * C(s * (w / 2 - 0.22), -h / 2, -0.06)).Position,
			(at * C(s * (w / 2 - 0.22), h / 2, -0.06)).Position,
		}, 0.06, 6, hex("F0C063"))
		pipe(m, {
			(at * C(-w / 2, s * (h / 2 - 0.22), -0.06)).Position,
			(at * C(w / 2, s * (h / 2 - 0.22), -0.06)).Position,
		}, 0.06, 6, hex("F0C063"))
		for _, q in { -1, 1 } do
			m:blob(V(0.55, 0.55, 0.34), 2, at * C(s * w / 2, q * h / 2, -0.04), hex("E2A548"))
		end
	end
	for i = -2, 2 do
		m:blob(V(0.16, 0.5, 0.16), 1, at * C(0, h / 2 + 0.02, -0.08) * A(0, 0, -i * 0.5) * C(0, 0.24, 0), hex("E2A548"))
	end
	plank(f, V(w, h, 0.08), 0.02, at, hex(who.back))
	local k = math.min(w, h * 0.8) / 2.4
	local function blob(size: Vector3, x: number, y: number, z: number, col: string | Color3)
		f:blob(
			size * k,
			2,
			at * C(x * k, y * k - h * 0.1, -0.06 - z * k),
			if typeof(col) == "string" then hex(col) else col
		)
	end
	f:blob(V(w * 0.8, h * 0.8, 0.05), 2, at * C(0, h * 0.06, -0.04), hex(who.back):Lerp(CREAM, 0.18)) -- light behind the head
	blob(V(2, 1.5, 0.3), 0, -0.98, 0, who.coat)
	blob(V(0.66, 0.6, 0.34), 0, -0.3, 0.04, who.skin)
	blob(V(0.9, 0.5, 0.36), 0, -0.52, 0.04, CREAM)
	blob(V(1.18, 1.34, 0.3), 0, 0.5, 0, who.hair)
	blob(V(0.94, 1.14, 0.4), 0, 0.36, 0.07, who.skin)
	blob(V(0.98, 0.42, 0.36), 0, 0.88, 0.12, who.hair)
	if who.beard then
		blob(V(0.88, 0.7, 0.4), 0, -0.02, 0.12, who.hair)
		blob(V(0.34, 0.1, 0.3), 0, 0.1, 0.24, "8E3B32")
	else
		blob(V(0.26, 0.1, 0.3), 0, 0, 0.16, "B0463C")
	end
	if who.bun then
		blob(V(0.6, 0.55, 0.3), 0, 1.24, 0, who.hair)
	end
	if who.hat == "top" then
		blob(V(1.5, 0.18, 0.36), 0, 0.98, 0.14, INK)
		plank(f, V(0.92, 0.8, 0.12) * k, 0.05, at * C(0, 1.36 * k - h * 0.1, -0.12), INK)
	elseif who.hat == "bow" then
		blob(V(0.5, 0.34, 0.3), -0.26, 1.02, 0.14, "B0463C")
		blob(V(0.5, 0.34, 0.3), 0.26, 1.02, 0.14, "B0463C")
	end
	blob(V(0.2, 0.3, 0.26), 0, 0.3, 0.24, dim(hex(who.skin), 0.9))
	for _, s in { -1, 1 } do
		blob(V(0.26, 0.2, 0.2), s * 0.22, 0.46, 0.2, CREAM)
		blob(V(0.13, 0.15, 0.16), s * 0.22 + 0.03, 0.45, 0.26, INK)
		blob(V(0.32, 0.07, 0.2), s * 0.22, 0.63, 0.2, dim(hex(who.hair), 0.8))
	end
end

-- ---------------------------------------------------------------- the things
Models.door = {
	joints = { leaf = C(0, 0, 2.5) },
	draw = function(g: Group)
		local p = g("leaf")
		local face = C(0, 4.42, 0.02) * A(0, pi / 2, 0)
		panels(p("wood"), 4.85, 8.7, 0.42, face, hex("7B3F2A"), { 0.36, 0.2, 0.44 }, hex("8E4C30"))
		for _, s in { -1, 1 } do
			local m = p("metal")
			plank(m, V(0.06, 1.1, 0.42), 0.03, C(s * 0.23, 4.2, -1.98), BRASS)
			turn(
				m,
				{ 0.07, 0, 0.07, 0.18, 0.2, 0.3, 0.19, 0.44, 0, 0.5 },
				14,
				C(s * 0.24, 4.35, -1.98) * A(0, 0, -s * pi / 2),
				BRASS
			)
			for _, y in { 1.2, 4.4, 7.6 } do
				pipe(m, { V(s * 0.2, y - 0.3, 2.42), V(s * 0.2, y + 0.3, 2.42) }, 0.08, 8, BRASS)
			end
		end
	end,
}
Models.stand = {
	draw = function(g: Group)
		local p = g()
		local m = p("metal")
		Shape.around(3, 1, function(at)
			pipe(m, {
				at * 0.1 + V(0, 0.75, 0),
				at * 0.35 + V(0, 0.7, 0),
				at * 0.6 + V(0, 0.22, 0),
				at * 0.78 + V(0, 0.09, 0),
				at * 0.86 + V(0, 0.2, 0),
			}, 0.075, 7, IRON, 4)
		end)
		turn(m, {
			0.12,
			0.6,
			0.18,
			0.72,
			0.08,
			0.9,
			0.06,
			1.7,
			0.15,
			1.9,
			0.06,
			2.1,
			0.055,
			3.4,
			0.14,
			3.55,
			0.06,
			3.75,
			0.08,
			4.2,
			0.2,
			4.32,
			0.55,
			4.4,
			0.6,
			4.5,
			0.5,
			4.52,
			0.3,
			4.46,
			0,
			4.46,
		}, 16, nil, IRON)
		turn(m, { 0.16, 1.82, 0.19, 1.9, 0.16, 1.98 }, 14, nil, BRASS)
		turn(m, { 0.15, 3.48, 0.18, 3.55, 0.15, 3.62 }, 14, nil, BRASS)
		for i = 0, 1 do -- two curls
			local s = i * 2 - 1
			pipe(m, {
				V(0, 2.9, 0),
				V(s * 0.3, 3.1, 0),
				V(s * 0.46, 3.45, 0),
				V(s * 0.3, 3.66, 0),
				V(s * 0.2, 3.5, 0),
				V(s * 0.3, 3.42, 0),
			}, 0.04, 6, IRON, 5)
		end
		candle(p, V(0, 4.46, 0), 0.24, 1.15)
	end,
	flames = { { at = V(0, 5.78, 0), size = 2.1, range = 24, bright = 1.3 } },
}
Models.candle = {
	draw = function(g: Group)
		local p = g()
		local m = p("metal")
		turn(
			m,
			{ 0, 0, 0.62, 0, 0.7, 0.1, 0.66, 0.16, 0.5, 0.08, 0.24, 0.1, 0.22, 0.34, 0.27, 0.38, 0.2, 0.4, 0, 0.36 },
			20,
			nil,
			BRASS
		)
		pipe(m, { V(0.6, 0.1, 0), V(0.95, 0.16, 0), V(0.98, 0.42, 0), V(0.66, 0.36, 0) }, 0.05, 7, BRASS, 4)
		candle(p, V(0, 0.34, 0), 0.2, 0.9)
	end,
	flames = { { at = V(0, 1.42, 0), size = 1.9, range = 22, bright = 1.2 } },
}
Models.stove = {
	draw = function(g: Group)
		local p = g()
		local e, m = p("china"), p("metal")
		local green = hex("2F7A5C")
		for _, x in { -2, 2 } do
			for _, z in { -1.05, 1.05 } do
				pipe(m, {
					V(x, 0.75, z),
					V(x * 1.12, 0.5, z * 1.12),
					V(x * 1.06, 0.12, z * 1.06),
					V(x * 1.18, 0.04, z * 1.2),
				}, 0.13, 8, IRON, 4)
			end
		end
		e:box(V(4.9, 2.9, 2.7), 0.28, C(0, 2.15, 0), green)
		plank(m, V(5.5, 0.28, 3.3), 0.12, C(0, 3.78, 0), IRON)
		pipe(m, { V(-2.4, 3.35, -1.62), V(2.4, 3.35, -1.62) }, 0.07, 8, BRASS)
		for _, x in { -1.25, 1.25 } do -- plates
			turn(m, { 0.75, 0, 0.75, 0.05, 0.6, 0.07, 0.56, 0.04, 0, 0.05 }, 22, C(x, 3.92, -0.4), dim(IRON, 1.5))
		end
		-- fire door with glowing slits, baking oven beside it
		e:box(V(2, 1.5, 0.2), 0.12, C(-1.15, 2.2, -1.4), dim(green, 1.25))
		e:box(V(2, 1.5, 0.2), 0.12, C(1.2, 2.2, -1.4), dim(green, 1.25))
		plank(m, V(1.6, 1.1, 0.1), 0.05, C(-1.15, 2.2, -1.5), IRON)
		plank(m, V(1.6, 0.12, 0.12), 0.05, C(1.2, 2.6, -1.52), BRASS)
		for i = 0, 3 do
			plank(m, V(0.12, 0.8, 0.14), 0.03, C(-1.66 + i * 0.34, 2.2, -1.56), dim(IRON, 0.8))
		end
		knob(m, V(-0.32, 2.2, -1.52), 0.1)
		plank(e, V(4.4, 0.5, 0.2), 0.1, C(0, 1.05, -1.38), dim(green, 0.8))
		-- a leaf in relief
		for i = -2, 2 do
			m:blob(V(0.14, 0.42, 0.08), 1, C(1.2, 1.95, -1.52) * A(0, 0, i * 0.5) * C(0, 0.2, 0), BRASS)
		end
		-- the pipe goes up and bends into the wall
		pipe(
			m,
			{ V(1.5, 3.8, 0.8), V(1.5, 6.5, 0.8), V(1.52, 8.4, 0.85), V(1.5, 9.3, 1.3), V(1.5, 9.4, 2.2) },
			0.42,
			16,
			dim(IRON, 1.15),
			5
		)
		for _, y in { 4, 6.6 } do
			turn(m, { 0.44, -0.1, 0.5, -0.08, 0.5, 0.08, 0.44, 0.1 }, 18, C(1.5, y, 0.8), BRASS)
		end
		-- a copper kettle and a pot
		turn(m, {
			0,
			0,
			0.6,
			0,
			0.72,
			0.2,
			0.66,
			0.6,
			0.4,
			0.86,
			0.3,
			0.9,
			0.28,
			0.98,
			0.1,
			1.05,
			0.08,
			1.15,
			0.12,
			1.22,
			0,
			1.28,
		}, 22, C(-1.2, 3.98, -0.3), COPPER)
		pipe(m, { V(-1.8, 4.3, -0.3), V(-2.15, 4.55, -0.3), V(-2.2, 4.85, -0.3) }, 0.1, 8, COPPER, 4)
		pipe(m, { V(-1.75, 4.6, -0.3), V(-1.6, 5.4, -0.3), V(-0.8, 5.4, -0.3), V(-0.65, 4.6, -0.3) }, 0.05, 7, DARK, 5)
	end,
	flames = { { at = V(-1.15, 1.95, -1.42), size = 1.9, range = 24, bright = 1.5 } },
}
Models.hearth = {
	draw = function(g: Group)
		local p = g()
		local s, m, w = p("plaster"), p("metal"), p("wood")
		local stone, warm = hex("A08478"), hex("8A5548")
		local rng = Random.new(4)
		for _, x in { -1, 1 } do -- rough stones, no two alike
			for i = 0, 5 do
				local odd = i % 2
				s:box(
					V(1.75 - odd * 0.2 + rng:NextNumber(-0.08, 0.08), 0.82, 2.4 - odd * 0.1),
					0.16,
					C(x * (2.85 + odd * 0.05), 0.42 + i * 0.83, 0) * A(0, rng:NextNumber(-0.04, 0.04), 0),
					stone:Lerp(warm, rng:NextNumber())
				)
			end
		end
		for i = 0, 6 do -- the arch
			local a = pi * (i + 0.5) / 7
			s:box(
				V(0.95, 0.9, 2.45),
				0.14,
				C(cos(a) * 2.05, 3.5 + sin(a) * 1.1, 0) * A(0, 0, a - pi / 2),
				stone:Lerp(warm, rng:NextNumber())
			)
		end
		s:box(V(4.4, 5, 0.3), 0.05, C(0, 2.5, 1), hex("2B211F"))
		s:box(V(6.8, 0.8, 1.8), 0.1, C(0, 4.98, 0.25), dim(stone, 0.8))
		s:box(V(7.4, 0.24, 3.2), 0.1, C(0, 0.12, -0.3), dim(stone, 0.75))
		plank(w, V(8, 0.5, 2.9), 0.16, C(0, 5.6, 0), WALNUT)
		plank(w, V(8.4, 0.22, 3.2), 0.08, C(0, 5.96, 0), dim(WALNUT, 1.25))
		for i = -3, 3 do
			m:blob(V(0.16, 0.36, 0.16), 1, C(i * 1.05, 5.55, -1.46), BRASS)
		end
		-- logs on fire dogs
		for i = 0, 2 do
			local log = C(0.1 * i, 0.62 + (i % 2) * 0.34, 0.1 + i * 0.22) * A(0, 0.24 - i * 0.24, pi / 2)
			turn(w, { 0, -1.45, 0.26, -1.42, 0.3, -1, 0.27, 0, 0.31, 1, 0.26, 1.42, 0, 1.45 }, 10, log, DARK)
		end
		for _, x in { -1.1, 1.1 } do
			pipe(m, { V(x, 0.2, 0.7), V(x, 0.36, 0), V(x, 0.3, -0.7), V(x, 0.9, -0.95) }, 0.07, 7, IRON, 4)
			ball(m, 0.16, V(x, 1, -0.98), BRASS, 2)
		end
		-- on the mantel: a clock, two candlesticks, a china dog
		turn(
			m,
			{ 0.3, 6.07, 0.32, 6.15, 0.1, 6.3, 0.09, 6.8, 0.2, 6.9, 0.2, 6.98, 0, 6.96 },
			14,
			C(-3.2, 0, -0.4),
			BRASS
		)
		turn(
			m,
			{ 0.3, 6.07, 0.32, 6.15, 0.1, 6.3, 0.09, 6.8, 0.2, 6.9, 0.2, 6.98, 0, 6.96 },
			14,
			C(3.2, 0, -0.4),
			BRASS
		)
		turn(p("china"), { 0.12, 6.95, 0.12, 7.7, 0, 7.7 }, 10, C(-3.2, 0, -0.4), WAX)
		turn(p("china"), { 0.12, 6.95, 0.12, 7.45, 0, 7.45 }, 10, C(3.2, 0, -0.4), WAX)
		local d = p("china")
		d:blob(V(0.6, 0.75, 0.6), 2, C(2.1, 6.4, -0.5), CREAM)
		d:blob(V(0.5, 0.45, 0.5), 2, C(2.1, 6.88, -0.62), CREAM)
		d:blob(V(0.2, 0.34, 0.2), 1, C(1.86, 6.86, -0.58), OAK)
		d:blob(V(0.2, 0.34, 0.2), 1, C(2.34, 6.86, -0.58), OAK)
		ball(d, 0.06, V(2.1, 6.86, -0.88), INK)
	end,
	flames = {
		{ at = V(0, 1.4, 0), size = 5, range = 32, bright = 2 },
		{ at = V(-0.75, 1.1, -0.1), size = 3.4, range = 0, bright = 0 },
		{ at = V(0.8, 1.15, 0.05), size = 3, range = 0, bright = 0 },
	},
}
Models.dresser = {
	joints = { l = C(-3.2, 0, -0.75), r = C(3.2, 0, -0.75) },
	draw = function(g: Group)
		local p = g()
		local w, d, m = p("wood"), p("china"), p("metal")
		local body = hex("3F7568")
		for _, x in { -3.1, 3.1 } do
			ball(w, 0.34, V(x, 0.22, -0.8), DARK, 2)
			ball(w, 0.34, V(x, 0.22, 0.8), DARK, 2)
		end
		plank(w, V(6.9, 3.1, 2.2), 0.14, C(0, 1.95, 0.05), body)
		plank(w, V(7.4, 0.3, 2.7), 0.12, C(0, 3.62, 0), OAK)
		for i = -1, 1 do
			plank(w, V(2, 0.8, 0.2), 0.09, C(i * 2.18, 2.95, -1.1), dim(body, 1.2))
			knob(m, V(i * 2.18, 2.95, -1.2), 0.12)
			panels(w, 2, 1.7, 0.22, C(i * 2.18, 1.5, -1.1), dim(body, 1.1), { 1 })
			knob(m, V(i * 2.18 + 0.7, 1.6, -1.22), 0.09)
		end
		plank(w, V(6.8, 5.1, 0.2), 0.05, C(0, 6.2, 1), dim(body, 0.7))
		for _, x in { -3.35, 3.35 } do
			plank(w, V(0.28, 5.2, 1.8), 0.08, C(x, 6.2, 0.2), body)
		end
		plank(w, V(6.6, 0.18, 1.6), 0.05, C(0, 6.05, 0.2), OAK)
		local crown = {}
		for i = 0, 14 do
			local t = i / 14
			table.insert(crown, V2((0.5 - t) * 7.6, 0.25 + sin(t * pi) ^ 1.6 * 0.9 + 0.12 * cos(t * pi * 6)))
		end
		table.insert(crown, V2(-3.8, -0.1))
		table.insert(crown, V2(3.8, -0.1))
		w:extrude(crown, 0.4, 0.12, C(0, 8.95, -0.5), dim(body, 1.12))
		plank(w, V(7.6, 0.3, 2.3), 0.1, C(0, 8.85, 0.1), body)
		for i = -2, 2 do -- plates and jugs behind the doors
			turn(
				d,
				{ 0, 0, 0.42, 0.02, 0.62, 0.12, 0.6, 0.16, 0.4, 0.08, 0, 0.06 },
				20,
				C(i * 1.22, 6.75, 0.72) * A(-pi / 2 + 0.16, 0, 0),
				CREAM
			)
			turn(d, { 0.44, 0.095, 0.52, 0.13, 0.5, 0.15 }, 20, C(i * 1.22, 6.75, 0.71) * A(-pi / 2 + 0.16, 0, 0), BLUE)
			local cup = if i % 2 == 0 then RED else BLUE
			turn(
				d,
				{ 0, 0, 0.28, 0, 0.4, 0.3, 0.36, 0.62, 0.3, 0.6, 0.26, 0.1, 0, 0.08 },
				16,
				C(i * 1.22, 3.78, 0.3),
				cup
			)
			pipe(
				d,
				{ V(i * 1.22 + 0.36, 4.3, 0.3), V(i * 1.22 + 0.62, 4.2, 0.3), V(i * 1.22 + 0.4, 3.96, 0.3) },
				0.05,
				6,
				cup,
				4
			)
		end
		for _, side in { "l", "r" } do
			local s = if side == "l" then -1 else 1
			local q = g(side)
			panels(q("wood"), 3.1, 4.7, 0.26, C(s * 1.62, 6.25, -0.78), dim(body, 1.15), { 0.5, 0.5 })
			knob(q("metal"), V(s * 0.36, 6.05, -0.92), 0.13)
			-- a painted heart
			for _, k in { -1, 1 } do
				q("plain"):blob(V(0.34, 0.5, 0.06), 2, C(s * 1.62 + k * 0.12, 7.35, -0.92) * A(0, 0, -k * 0.6), RED)
			end
		end
	end,
}
Models.wardrobe = {
	joints = { l = C(-2.7, 0, -1.1), r = C(2.7, 0, -1.1) },
	draw = function(g: Group)
		local p = g()
		local w = p("wood")
		local body = hex("6B3426")
		plank(w, V(6, 9, 0.25), 0.05, C(0, 4.7, 1.1), dim(body, 0.5))
		for _, x in { -2.85, 2.85 } do
			plank(w, V(0.4, 8.8, 2.4), 0.1, C(x, 4.7, 0), body)
			ball(w, 0.36, V(x * 0.96, 0.2, -0.9), DARK, 2)
			turn(
				w,
				{ 0.2, 0.6, 0.26, 0.9, 0.14, 1.2, 0.17, 4.6, 0.14, 8, 0.26, 8.4, 0.2, 8.8 },
				10,
				C(x * 1.02, 0, -1.2),
				dim(body, 1.3)
			)
		end
		plank(w, V(6.3, 0.5, 2.7), 0.12, C(0, 0.55, 0), dim(body, 0.9))
		plank(w, V(6.7, 0.5, 2.9), 0.16, C(0, 9.15, 0), body)
		local crown = {}
		for i = 0, 16 do
			local t = i / 16
			table.insert(crown, V2((0.5 - t) * 6.6, 0.2 + sin(t * pi) ^ 1.3 * 1.15))
		end
		w:extrude(crown, 0.5, 0.16, C(0, 9.3, -0.9), dim(body, 1.12))
		for i = -3, 3 do
			p("metal"):blob(V(0.16, 0.6, 0.14), 1, C(0, 9.55, -1.2) * A(0, 0, i * 0.4) * C(0, 0.34, 0), BRASS)
		end
		pipe(p("metal"), { V(-2.7, 8.3, 0.2), V(2.7, 8.3, 0.2) }, 0.07, 8, BRASS)
		for i, col in { RED, BLUE, CREAM, GREEN, PLUM } do -- clothes on hangers
			local x = -2 + (i - 1) * 1
			pipe(p("metal"), { V(x, 8.3, 0.2), V(x, 8, 0.2) }, 0.03, 5, STEEL)
			Shape.curtain(p("drape"), 1.5, 4.6 + (i % 2) * 0.9, C(x, 7.95, 0.2) * A(0, pi / 2 - 0.2, 0), col, 3)
			p("cloth"):blob(V(0.42, 0.5, 1.5), 2, C(x, 7.75, 0.2), col)
		end
		for _, side in { "l", "r" } do
			local s = if side == "l" then -1 else 1
			local q = g(side)
			panels(q("wood"), 2.68, 8.1, 0.3, C(s * 1.36, 4.85, -1.15), dim(body, 1.25), { 0.34, 0.66 }, hex("87452E"))
			knob(q("metal"), V(s * 0.34, 4.6, -1.3), 0.15)
			q("glass"):box(V(1.4, 3.6, 0.05), 0.02, C(s * 1.36, 6.2, -1.32), hex("CFE0EA"))
			for i = -1, 1 do -- inlaid flowers
				q("plain"):blob(V(0.2, 0.46, 0.05), 1, C(s * 1.36, 2.2, -1.32) * A(0, 0, i * 0.8) * C(0, 0.26, 0), GOLD)
			end
		end
	end,
}
Models.flour = {
	joints = { sack = C(0, 0, 0.9), spill = CFrame.identity },
	draw = function(g: Group)
		local p = g("sack")
		local b = p("cloth")
		turn(b, {
			0,
			0,
			0.95,
			0.02,
			1.16,
			0.5,
			1.12,
			1.4,
			0.96,
			2.1,
			0.5,
			2.5,
			0.36,
			2.62,
			0.5,
			2.8,
			0.72,
			3.15,
			0.62,
			3.2,
			0.36,
			2.9,
			0,
			2.85,
		}, 22, nil, hex("E4D2AC"))
		pipe(
			p("plain"),
			{ V(-0.4, 2.62, 0), V(0, 2.6, -0.42), V(0.4, 2.62, 0), V(0, 2.6, 0.42), V(-0.4, 2.64, 0) },
			0.07,
			6,
			RED,
			5
		)
		pipe(p("plain"), { V(0.1, 2.6, -0.42), V(0.3, 2.3, -0.75), V(0.2, 1.9, -0.95) }, 0.05, 6, RED, 4)
		for i = 0, 5 do -- an ear of wheat printed on it
			for _, s in { -1, 1 } do
				p("plain"):blob(
					V(0.16, 0.3, 0.06),
					1,
					C(s * 0.13, 0.95 + i * 0.17, -1.14 + i * 0.012) * A(0, 0, -s * 0.5),
					hex("B06A2C")
				)
			end
		end
		local h = g("spill")("snow")
		h:blob(
			V(5.2, 0.42, 5),
			3,
			C(-1.6, 0.02, 2.6),
			CREAM:Lerp(Color3.new(1, 1, 1), 0.5),
			function(d: Vector3): number
				return 1 + 0.16 * math.noise(d.X * 2.4, d.Z * 2.4, 3)
			end
		)
	end,
}
local function chair(p: Shape.Pens, color: Color3, seat: Color3)
	local w = p("wood")
	for _, x in { -0.85, 0.85 } do
		leg(w, V(x, 0, -0.85), 1.95, color, 1)
		pipe(
			w,
			{ V(x, 0, 1), V(x * 0.98, 1.95, 0.88), V(x * 0.96, 3.4, 1.08), V(x * 1.02, 4.75, 1.4) },
			0.13,
			8,
			color,
			5
		)
		ball(w, 0.18, V(x * 1.02, 4.86, 1.42), color, 2)
		pipe(w, { V(x, 0.7, -0.85), V(x, 0.7, 0.95) }, 0.075, 7, color)
	end
	pipe(w, { V(-0.85, 0.95, -0.85), V(0.85, 0.95, -0.85) }, 0.075, 7, color)
	plank(w, V(2.05, 0.22, 2.05), 0.1, C(0, 1.95, 0), color)
	Shape.cushion(p("velvet"), V(1.95, 0.42, 1.95), C(0, 2.2, -0.02), seat)
	for i, y in { 2.95, 3.65, 4.35 } do
		pipe(
			w,
			{ V(-0.84, y, 1.02 + i * 0.1), V(0, y + 0.22, 1.2 + i * 0.1), V(0.84, y, 1.02 + i * 0.1) },
			0.13,
			8,
			dim(color, 1.15),
			5
		)
	end
end
Models.chair = {
	draw = function(g: Group)
		chair(g(), OAK, RED)
	end,
}
Models.rocking = {
	joints = { all = CFrame.identity },
	draw = function(g: Group)
		local p = g("all")
		local w = p("wood")
		local col = hex("8B4A2B")
		for _, x in { -1, 1 } do
			pipe(
				w,
				{ V(x, 0.62, -2), V(x, 0.2, -1), V(x, 0.12, 0.2), V(x, 0.24, 1.3), V(x, 0.72, 2.5) },
				0.14,
				8,
				dim(col, 0.8),
				6
			)
			leg(w, V(x, 0.2, -0.85), 1.75, col, 1)
			leg(w, V(x, 0.2, 0.85), 1.75, col, 1)
			pipe(w, { V(x, 1.9, 0.95), V(x * 1.02, 3.4, 1.25), V(x * 0.98, 5.1, 1.75) }, 0.13, 8, col, 5)
			ball(w, 0.2, V(x * 0.98, 5.25, 1.78), col, 2)
			pipe(
				w,
				{ V(x * 1.02, 3.25, 1.2), V(x * 1.14, 3.32, 0), V(x * 1.1, 3.22, -1), V(x * 1.02, 2.95, -1.2) },
				0.15,
				8,
				dim(col, 1.2),
				5
			)
			leg(w, V(x * 1.02, 2, -0.8), 1.2, col, 0.8)
		end
		plank(w, V(2.3, 0.22, 2.2), 0.1, C(0, 1.98, 0), col)
		Shape.cushion(p("velvet"), V(2.1, 0.6, 2), C(0, 2.3, -0.02), RED)
		for i = -2, 2 do
			pipe(w, { V(i * 0.36, 2, 0.98), V(i * 0.37, 3.5, 1.32), V(i * 0.38, 4.9, 1.7) }, 0.075, 7, dim(col, 1.1), 4)
		end
		local top = {}
		for i = 0, 12 do
			local t = i / 12
			table.insert(top, V2((0.5 - t) * 2.3, 0.1 + sin(t * pi) * 0.55))
		end
		table.insert(top, V2(-1.1, -0.22))
		table.insert(top, V2(1.1, -0.22))
		w:extrude(top, 0.24, 0.09, C(0, 5, 1.72) * A(0.24, 0, 0), dim(col, 1.2))
		-- a shawl somebody left there
		Shape.curtain(p("drape"), 1.6, 2.4, C(0.35, 5.35, 1.55) * A(0.22, 0, 0.05), TEAL, 4)
		Shape.curtain(p("drape"), 1.6, 1.9, C(0.35, 5.35, 2) * A(0.1, pi, -0.05), TEAL, 4)
	end,
}
Models.horse = {
	joints = { all = CFrame.identity },
	draw = function(g: Group)
		local p = g("all")
		local w, c, v = p("wood"), p("china"), p("velvet")
		local white, red = hex("EFE4D0"), hex("B7372E")
		for _, x in { -0.75, 0.75 } do
			pipe(
				w,
				{ V(x, 0.75, -2.9), V(x, 0.24, -1.6), V(x, 0.12, 0), V(x, 0.24, 1.6), V(x, 0.75, 2.9) },
				0.15,
				8,
				red,
				6
			)
			for _, z in { -1.3, 1.25 } do
				pipe(c, {
					V(x * 0.45, 2.7, z * 0.75),
					V(x * 0.7, 1.7, z * 1.05),
					V(x * 0.85, 1, z * 0.95),
					V(x, 0.3, z * 1.12),
				}, function(t: number): number
					return 0.34 - 0.19 * t
				end, 10, white, 5)
				turn(w, { 0.24, 0, 0.2, 0.3, 0, 0.3 }, 10, C(x, 0.2, z * 1.12), DARK)
			end
		end
		for _, z in { -2, 2 } do
			plank(w, V(1.7, 0.16, 0.34), 0.06, C(0, 0.42, z), red)
		end
		c:blob(V(1.5, 1.6, 3.3), 3, C(0, 2.95, 0.1), white, function(d: Vector3): number
			return 1 + 0.12 * math.abs(d.Z)
		end)
		pipe(c, { V(0, 3, -1.05), V(0, 3.9, -1.6), V(0, 4.8, -1.95), V(0, 5, -2.3) }, function(t: number): number
			return 0.68 - 0.26 * t
		end, 14, white, 6)
		pipe(c, { V(0, 5.05, -1.8), V(0, 4.85, -2.5), V(0, 4.4, -3.05) }, function(t: number): number
			return 0.46 - 0.17 * t
		end, 12, white, 5)
		for i = 0, 5 do -- dapples
			c:blob(V(0.1, 0.42, 0.42), 1, C(0.72, 3.1 + 0.25 * sin(i * 2), -0.7 + i * 0.32), hex("C9BCA8"))
			c:blob(V(0.1, 0.42, 0.42), 1, C(-0.72, 3.1 + 0.25 * cos(i * 2), -0.7 + i * 0.32), hex("C9BCA8"))
		end
		for _, x in { -0.2, 0.2 } do
			c:blob(V(0.18, 0.5, 0.24), 1, C(x, 5.5, -1.75) * A(0.2, 0, -x), white)
			ball(p("plain"), 0.1, V(x * 1.95, 5.02, -2.25), INK, 1)
		end
		for i = 0, 7 do -- mane
			local t = i / 7
			v:blob(
				V(0.26, 0.85, 0.5),
				2,
				C(0, 5.4 - t * 2.2, -1.45 + t * 0.95) * A(-0.7, 0, 0.25 * sin(i * 2)),
				hex("6A3423")
			)
		end
		pipe(v, { V(0, 3.4, 1.6), V(0, 3.5, 2.1), V(0.05, 2.6, 2.6), V(0, 1.7, 2.5) }, function(t: number): number
			return 0.12 + 0.34 * sin(t * pi * 0.8)
		end, 10, hex("6A3423"), 6)
		-- saddle and bridle
		v:blob(V(1.62, 0.6, 1.35), 2, C(0, 3.62, 0.1), BLUE)
		pipe(
			p("plain"),
			{ V(-0.78, 3.3, 0.1), V(-0.8, 2.6, 0.1), V(0, 2.1, 0.1), V(0.8, 2.6, 0.1), V(0.78, 3.3, 0.1) },
			0.07,
			6,
			red,
			5
		)
		pipe(
			p("plain"),
			{ V(-0.36, 4.7, -2.72), V(0, 5.02, -2.6), V(0.36, 4.7, -2.72), V(0, 4.3, -2.76), V(-0.36, 4.7, -2.72) },
			0.05,
			6,
			red,
			4
		)
		pipe(p("plain"), { V(0.38, 4.6, -2.7), V(0.5, 4.2, -1.4), V(0.3, 4, -0.3) }, 0.045, 6, red, 5)
		pipe(p("plain"), { V(-0.38, 4.6, -2.7), V(-0.5, 4.2, -1.4), V(-0.3, 4, -0.3) }, 0.045, 6, red, 5)
	end,
}
-- the clock has a face: the hands are its moustache, the moon looks out above
Models.clock = {
	joints = { hand = C(0, 7.6, -1.1), swing = C(0, 5.9, -0.85) },
	draw = function(g: Group)
		local p = g()
		local w, m, c = p("wood"), p("metal"), p("china")
		local col = hex("6E3423")
		plank(w, V(2.9, 0.4, 2.2), 0.14, C(0, 0.2, 0), dim(col, 0.8))
		panels(w, 2.5, 1.7, 1.8, C(0, 1.2, 0), col, { 1 })
		plank(w, V(2.8, 0.26, 2.1), 0.1, C(0, 2.12, 0), dim(col, 1.2))
		for _, x in { -0.88, 0.88 } do -- a case with an open window for the pendulum
			plank(w, V(0.34, 3.7, 1.5), 0.09, C(x, 4.1, 0), col)
			turn(w, { 0.14, 2.3, 0.1, 2.6, 0.12, 4, 0.1, 5.4, 0.14, 5.8 }, 10, C(x * 1.12, 0, -0.72), dim(col, 1.4))
		end
		plank(w, V(1.5, 3.7, 0.2), 0.05, C(0, 4.1, 0.6), dim(col, 0.45))
		plank(w, V(2.7, 0.3, 2), 0.12, C(0, 6.05, 0), dim(col, 1.2))
		-- the head: round, with ears
		turn(
			w,
			{ 1.55, -0.9, 1.6, -0.75, 1.6, 0.75, 1.5, 0.95, 0, 0.95 },
			30,
			C(0, 7.6, 0) * A(-pi / 2, 0, 0) * A(pi, 0, 0),
			col
		)
		turn(
			m,
			{ 1.3, 0, 1.52, 0.02, 1.52, 0.16, 1.34, 0.24, 1.22, 0.12 },
			34,
			C(0, 7.6, -0.88) * A(-pi / 2, 0, 0),
			BRASS
		)
		turn(c, { 1.32, 0, 1.3, 0.06, 0, 0.1 }, 34, C(0, 7.6, -0.92) * A(-pi / 2, 0, 0), hex("F6E8C8"))
		for i = 0, 11 do
			local a = i / 12 * 2 * pi
			plank(
				p("plain"),
				V(if i % 3 == 0 then 0.12 else 0.06, 0.26, 0.04),
				0.01,
				C(0, 7.6, -1.03) * A(0, 0, a) * C(0, 1.08, 0),
				INK
			)
		end
		for _, s in { -1, 1 } do
			c:blob(V(0.36, 0.42, 0.1), 2, C(s * 0.38, 7.9, -1.02), Color3.new(1, 1, 1))
			p("plain"):blob(V(0.15, 0.2, 0.08), 1, C(s * 0.38 + 0.05, 7.86, -1.08), INK)
			pipe(
				p("plain"),
				{ V(s * 0.2, 8.2, -1.05), V(s * 0.4, 8.3, -1.05), V(s * 0.6, 8.2, -1.05) },
				0.035,
				6,
				hex("6E3423"),
				4
			)
			c:blob(V(0.34, 0.24, 0.06), 1, C(s * 0.62, 7.4, -1.0), hex("E08A6A"))
			-- scrolls on top
			pipe(w, {
				V(s * 1.5, 8.6, -0.3),
				V(s * 1.15, 9.2, -0.3),
				V(s * 0.6, 9.35, -0.3),
				V(s * 0.38, 9.7, -0.3),
				V(s * 0.62, 9.92, -0.3),
				V(s * 0.78, 9.7, -0.3),
			}, 0.17, 8, dim(col, 1.2), 6)
		end
		pipe(p("plain"), { V(-0.36, 7.14, -1.04), V(0, 7.02, -1.05), V(0.36, 7.14, -1.04) }, 0.035, 6, hex("8E3B32"), 5)
		turn(m, { 0.1, 9.1, 0.26, 9.25, 0.1, 9.45, 0.2, 9.7, 0.08, 10, 0, 10.3 }, 12, C(0, 0, -0.3), BRASS)
		local hand = g("hand")
		for _, s in { -1, 1 } do -- the hands
			hand("plain"):blob(V(0.62, 0.16, 0.05), 2, C(s * 0.36, 7.52, -1.1) * A(0, 0, s * 0.28), INK)
			ball(hand("plain"), 0.09, V(s * 0.68, 7.62, -1.1), INK, 1)
		end
		ball(hand("metal"), 0.15, V(0, 7.6, -1.12), BRASS, 2)
		local sw = g("swing")
		pipe(sw("metal"), { V(0, 5.95, -0.5), V(0, 3.4, -0.5) }, 0.045, 6, BRASS)
		turn(
			sw("metal"),
			{ 0, 0, 0.5, 0.02, 0.56, 0.08, 0.5, 0.14, 0, 0.2 },
			22,
			C(0, 3.2, -0.42) * A(-pi / 2, 0, 0),
			BRASS
		)
	end,
}
local function painting(kind: number): Model
	return {
		joints = { all = CFrame.identity },
		draw = function(g: Group)
			local p = g("all")
			Models_portrait(p, CFrame.identity, 2.6, 3.4, kind)
			-- the back: bare wood, and somebody scratched two eyes in it
			plank(p("wood"), V(2.7, 3.5, 0.1), 0.03, C(0, 0, 0.12), OAK)
			for _, s in { -1, 1 } do
				p("plain"):blob(V(0.5, 0.36, 0.05), 2, C(s * 0.42, 0.35, 0.18), INK)
				p("plain"):blob(V(0.14, 0.14, 0.05), 1, C(s * 0.42, 0.35, 0.21), CREAM)
			end
			pipe(p("plain"), { V(-0.6, -0.5, 0.18), V(0, -0.78, 0.18), V(0.6, -0.5, 0.18) }, 0.05, 6, INK, 5)
		end,
	}
end
Models.picture = painting(1)
Models.picture2 = painting(2)
Models.picture3 = painting(4)
Models.bell = {
	joints = { all = CFrame.identity },
	draw = function(g: Group)
		local p = g("all")
		turn(
			p("metal"),
			{ 0.62, -0.55, 0.66, -0.48, 0.5, -0.3, 0.4, 0.05, 0.36, 0.3, 0.2, 0.46, 0.08, 0.5, 0.08, 0.6, 0, 0.62 },
			22,
			C(0, 0, -0.6),
			BRASS
		)
		ball(p("metal"), 0.16, V(0, -0.55, -0.6), IRON, 2)
		pipe(
			p("metal"),
			{ V(0, 0.55, -0.6), V(0, 0.95, -0.5), V(0, 1.05, -0.1), V(0, 0.7, 0.2), V(0, 0.2, 0.25) },
			0.055,
			7,
			IRON,
			5
		)
		pipe(p("cloth"), { V(0, -0.6, -0.6), V(0.03, -1.3, -0.6), V(0, -1.7, -0.6) }, 0.05, 6, RED, 4)
		p("cloth"):blob(V(0.24, 0.42, 0.24), 1, C(0, -1.85, -0.6), RED)
	end,
}
Models.piano = {
	joints = { key = C(0.4, 3.2, -0.6) },
	draw = function(g: Group)
		local p = g()
		local w, m, c = p("wood"), p("metal"), p("china")
		local col = hex("5A2A22")
		plank(w, V(7, 4.9, 1.8), 0.16, C(0, 2.65, 0.5), col)
		plank(w, V(7.5, 0.3, 2.3), 0.12, C(0, 5.24, 0.45), dim(col, 1.3))
		plank(w, V(7.2, 0.5, 1.8), 0.14, C(0, 2.75, -0.95), col)
		plank(w, V(7.2, 0.3, 0.3), 0.1, C(0, 3.22, -1.75), dim(col, 1.2))
		for _, x in { -1, 1 } do
			panels(w, 3.1, 1.6, 0.2, C(x * 1.68, 4.25, -0.45), dim(col, 1.15), { 1 }, hex("7B3D2C"))
			plank(w, V(0.4, 1, 1.9), 0.14, C(x * 3.45, 3.3, -0.95), col)
			leg(w, V(x * 3.2, 0, -1.55), 2.6, dim(col, 1.2), 1.7)
			panels(w, 3.2, 1.9, 0.16, C(x * 1.68, 1.5, -0.42), dim(col, 0.95), { 1 })
			-- brass arms with candles
			pipe(
				m,
				{ V(x * 2.9, 4.3, -0.55), V(x * 2.9, 4.1, -1.1), V(x * 2.9, 4.35, -1.35), V(x * 2.9, 4.6, -1.3) },
				0.05,
				7,
				BRASS,
				5
			)
			turn(m, { 0.08, 4.6, 0.26, 4.66, 0.24, 4.7, 0, 4.7 }, 12, C(x * 2.9, 0, -1.3), BRASS)
			turn(c, { 0.1, 4.68, 0.1, 5.2, 0, 5.2 }, 10, C(x * 2.9, 0, -1.3), WAX)
		end
		for i = 0, 25 do -- white keys, one a little yellow
			c:box(
				V(0.225, 0.2, 1.15),
				0.035,
				C(-3.1 + i * 0.25, 3.12, -1.12),
				if i % 7 == 3 then hex("E8D4A4") else hex("F7F0DF")
			)
			if i % 7 ~= 2 and i % 7 ~= 6 and i < 25 then
				plank(w, V(0.13, 0.18, 0.7), 0.04, C(-2.98 + i * 0.25, 3.27, -0.92), INK)
			end
		end
		-- a sheet of music and a stand
		plank(w, V(2.4, 0.14, 0.4), 0.05, C(0, 4, -0.7), BRASS)
		for _, x in { -0.56, 0.56 } do
			c:box(V(1.08, 1.4, 0.03), 0.01, C(x, 4.75, -0.6) * A(0.12, x * 0.12, 0), CREAM)
			for i = 0, 3 do
				p("plain"):box(V(0.85, 0.02, 0.01), 0.004, C(x, 4.4 + i * 0.26, -0.68 + i * 0.03), INK)
				ball(p("plain"), 0.045, V(x - 0.3 + i * 0.2, 4.44 + i * 0.24, -0.68 + i * 0.03), INK)
			end
		end
		for _, x in { -0.4, 0, 0.4 } do
			pipe(m, { V(x, 0.3, -0.5), V(x, 0.2, -0.95) }, 0.08, 7, BRASS)
		end
		-- the stool
		turn(w, { 0.3, 1.1, 0.16, 1.3, 0.14, 1.7, 0.9, 1.8, 0.95, 1.9, 0, 1.95 }, 20, C(0, 0, -3.5), col)
		Shape.around(3, 1, function(at)
			pipe(
				w,
				{ at * 0.1 + V(0, 1.2, -3.5), at * 0.5 + V(0, 0.8, -3.5), at * 0.85 + V(0, 0.1, -3.5) },
				0.12,
				8,
				col,
				4
			)
		end)
		Shape.cushion(p("velvet"), V(1.9, 0.5, 1.9), C(0, 2.1, -3.5), RED)
		g("key")("china"):box(V(0.75, 0.22, 1.2), 0.04, C(0.4, 3.14, -1.14), hex("FBF4E2"))
	end,
}
Models.ball = {
	joints = { all = C(0, 1, 0) },
	draw = function(g: Group)
		local b = g("all")("china")
		local cols = { RED, CREAM, BLUE, CREAM, GOLD, CREAM }
		b:blob(V(2, 2, 2), 3, C(0, 1, 0))
		b:paint(function(q: Vector3): Color3
			local a = math.atan2(q.Z, q.X) / (2 * pi) * 6 + 0.12 * sin(q.Y * 3)
			if math.abs(q.Y - 1) > 0.93 then
				return RED
			end
			return cols[math.floor(a) % 6 + 1]
		end)
	end,
}
Models.doll = {
	draw = function(g: Group)
		local p = g()
		local c, f = p("cloth"), p("plain")
		local skin = hex("F0D2B0")
		turn(c, { 0, 0, 0.85, 0.02, 0.82, 0.2, 0.55, 0.8, 0.34, 1.3, 0.2, 1.4 }, 20, nil, RED)
		turn(c, { 0.86, 0, 0.92, 0.06, 0.84, 0.16 }, 20, nil, CREAM)
		c:blob(V(1.1, 1.08, 1.02), 3, C(0, 1.86, 0), skin)
		for i = 0, 9 do -- woollen hair
			local a = i / 9 * pi
			c:blob(
				V(0.36, 0.55, 0.5),
				1,
				C(cos(a) * 0.5, 2.15 + sin(a) * 0.22, 0.12) * A(0, 0, a - pi / 2),
				hex("C9652F")
			)
		end
		for _, s in { -1, 1 } do
			pipe(
				c,
				{ V(s * 0.52, 1.95, 0.1), V(s * 0.75, 1.5, -0.1), V(s * 0.72, 1.05, -0.2) },
				0.14,
				8,
				hex("C9652F"),
				4
			)
			c:blob(V(0.3, 0.16, 0.2), 1, C(s * 0.73, 1.12, -0.2), TEAL)
			turn(f, { 0.13, 0, 0.12, 0.05, 0, 0.06 }, 12, C(s * 0.22, 1.92, -0.47) * A(-pi / 2, 0, 0), INK) -- button eyes
			ball(f, 0.025, V(s * 0.22 - 0.04, 1.97, -0.54), CREAM)
			f:blob(V(0.2, 0.14, 0.05), 1, C(s * 0.36, 1.72, -0.42), hex("E08A7A"))
			pipe(c, { V(s * 0.3, 1.2, 0), V(s * 0.7, 0.95, -0.15), V(s * 0.85, 0.65, -0.3) }, 0.13, 8, skin, 4)
		end
		pipe(f, { V(-0.13, 1.66, -0.49), V(0, 1.61, -0.51), V(0.13, 1.66, -0.49) }, 0.02, 5, RED, 3)
		for i = 0, 2 do
			ball(f, 0.06, V(0, 0.55 + i * 0.28, -0.62 + i * 0.13), GOLD)
		end
	end,
}
Models.vase = {
	draw = function(g: Group)
		local p = g()
		local c = p("china")
		turn(c, {
			0,
			0,
			0.42,
			0,
			0.46,
			0.1,
			0.4,
			0.2,
			0.78,
			0.8,
			0.82,
			1.15,
			0.5,
			1.65,
			0.34,
			1.85,
			0.36,
			2,
			0.5,
			2.12,
			0.42,
			2.1,
			0.28,
			1.9,
			0,
			1.85,
		}, 26, nil, hex("2F5F96"))
		turn(c, { 0.795, 0.86, 0.84, 1, 0.835, 1.12, 0.8, 1.2 }, 26, nil, CREAM)
		turn(c, { 0.52, 2.1, 0.53, 2.14, 0.49, 2.15 }, 26, nil, GOLD)
		local kinds = { hex("D9772F"), hex("E8B84A"), hex("A8382F"), hex("F2E3C2"), hex("D9772F") }
		for i = 0, 4 do -- dried flowers
			local a = i * 1.26
			local top = V(cos(a) * 0.62, 3.1 + 0.35 * sin(i * 2.4), sin(a) * 0.62)
			pipe(p("plain"), { V(0, 1.9, 0), top * V(0.4, 0.9, 0.4), top }, 0.03, 5, GREEN, 4)
			for q = 0, 7 do
				p("fluff"):blob(
					V(0.16, 0.46, 0.08),
					1,
					C(top) * A(0.4 * sin(a), 0, -0.4 * cos(a)) * A(0, q / 8 * 2 * pi, 0) * A(1.15, 0, 0) * C(0, 0.22, 0),
					kinds[i + 1]
				)
			end
			ball(p("plain"), 0.12, top + V(0, 0.04, 0), DARK)
		end
	end,
}
local function chest(
	body: Color3,
	lid: Color3,
	metal: Color3,
	round: number,
	deco: ((Shape.Pens) -> ())?
): (Group) -> ()
	return function(g: Group)
		local p = g()
		local w, m = p("wood"), p("metal")
		plank(w, V(4.9, 0.3, 2.7), 0.1, C(0, 0.2, 0), dim(body, 0.8))
		for _, z in { -1.3, 1.3 } do
			for i = 0, 2 do
				plank(w, V(4.8, 0.76, 0.22), 0.07, C(0, 0.6 + i * 0.77, z), dim(body, 0.95 + (i % 2) * 0.14))
			end
		end
		for _, x in { -2.3, 2.3 } do
			plank(w, V(0.22, 2.3, 2.5), 0.07, C(x, 1.35, 0), body)
			for _, z in { -1.36, 1.36 } do
				plank(m, V(0.4, 2.45, 0.12), 0.05, C(x, 1.3, z), metal)
				for _, y in { 0.35, 1.3, 2.2 } do
					ball(m, 0.07, V(x, y, z * 1.05), metal)
				end
			end
			pipe(m, { V(x * 1.05, 1.6, -0.5), V(x * 1.2, 1.35, 0), V(x * 1.05, 1.6, 0.5) }, 0.07, 7, IRON, 4)
		end
		plank(w, V(4.3, 0.1, 2.3), 0.02, C(0, 2, 0), hex("1B1216"))
		if deco then
			deco(p)
		end
		local q = g("lid")
		local arch = {}
		for i = 0, 12 do
			local t = i / 12
			table.insert(arch, V2((0.5 - t) * 2.96, sin(t * pi) ^ 0.6 * round))
		end
		table.insert(arch, V2(-1.48, -0.12))
		table.insert(arch, V2(1.48, -0.12))
		q("wood"):extrude(arch, 5.1, 0.12, C(0, 2.62, 0) * A(0, pi / 2, 0), lid)
		for _, x in { -1.6, 1.6 } do
			local strap = {}
			for i = 0, 10 do
				local t = i / 10
				table.insert(strap, V(x, 2.6 + sin(t * pi) ^ 0.6 * (round + 0.04), (t - 0.5) * 3))
			end
			pipe(q("metal"), strap, 0.09, 6, metal, 1)
		end
		plank(q("metal"), V(0.7, 0.6, 0.14), 0.06, C(0, 2.5, -1.52), metal)
		ball(q("metal"), 0.11, V(0, 2.4, -1.6), IRON)
	end
end
Models.toybox = {
	joints = { lid = C(0, 2.5, 1.4) },
	draw = chest(hex("4E7FA8"), hex("C44536"), GOLD, 0.5, function(p)
		for i = -1, 1 do
			local cols = { GOLD, CREAM, RED }
			for q = 0, 4 do
				p("plain"):blob(
					V(0.24, 0.6, 0.06),
					1,
					C(i * 1.3, 1.4, -1.44) * A(0, 0, q / 5 * 2 * pi) * C(0, 0.26, 0),
					cols[i + 2]
				)
			end
		end
		-- a teddy looks out from under the lid
		p("velvet"):blob(V(0.8, 0.5, 0.8), 2, C(-0.9, 2.15, 0), hex("B57A42"))
	end),
}
Models.trunk = { joints = { lid = C(0, 2.5, 1.4) }, draw = chest(hex("7A4A30"), hex("693C28"), BRASS, 0.95) }
Models.books = {
	joints = { b1 = C(-0.38, 5.8, 0), b2 = C(0.38, 5.8, 0), b3 = C(1.14, 5.8, 0) },
	draw = function(g: Group)
		local p = g()
		local w, c = p("wood"), p("velvet")
		local rng = Random.new(9)
		plank(w, V(7, 9, 0.24), 0.05, C(0, 4.6, 0.95), dim(DARK, 0.7))
		for _, x in { -3.32, 3.32 } do
			plank(w, V(0.4, 9, 2.2), 0.1, C(x, 4.5, 0), WALNUT)
			turn(w, { 0.2, 0.4, 0.14, 0.8, 0.17, 4.5, 0.14, 8.4, 0.2, 8.8 }, 10, C(x, 0, -1.08), dim(WALNUT, 1.3))
		end
		plank(w, V(7.4, 0.5, 2.6), 0.16, C(0, 9.15, 0), WALNUT)
		plank(w, V(7.1, 0.4, 2.4), 0.1, C(0, 0.2, 0), dim(WALNUT, 0.8))
		local cols = {
			hex("8E2F2B"),
			hex("2F5F7A"),
			hex("3E6B4A"),
			hex("C89B4A"),
			hex("5E2F4A"),
			hex("A65A2C"),
			hex("D9C9A0"),
			hex("2F3E5E"),
		}
		local function book(
			b: Shape.Builder,
			m: Shape.Builder,
			x: number,
			y: number,
			wide: number,
			h: number,
			lean: number,
			col: Color3
		)
			local at = C(x, y + h / 2, 0) * A(0, 0, lean)
			b:box(V(wide, h, 1.5), 0.07, at, col)
			p("china"):box(V(wide * 0.7, h - 0.12, 1.3), 0.02, at * C(0, 0.03, 0.12), CREAM)
			m:box(V(wide + 0.02, 0.05, 1.4), 0.01, at * C(0, h * 0.32, -0.08), BRASS)
			m:box(V(wide + 0.02, 0.05, 1.4), 0.01, at * C(0, -h * 0.3, -0.08), BRASS)
		end
		for shelf = 0, 3 do
			local y = 0.45 + shelf * 2.22
			plank(w, V(6.4, 0.24, 2), 0.06, C(0, y - 0.12, 0), WALNUT)
			local x = -3.05
			while x < 2.9 do
				local wide = rng:NextNumber(0.3, 0.62)
				local h = rng:NextNumber(1.25, 1.8)
				local hole = shelf == 2 and x + wide > -0.85 and x < 1.6
				if hole then
					x = 1.6
				elseif shelf == 1 and x > 0.4 and x < 1.4 then -- a small globe between them
					ball(p("china"), 0.55, V(1.05, y + 0.95, -0.1), hex("5F9BA8"), 2)
					turn(p("metal"), { 0.36, 0, 0.3, 0.1, 0.06, 0.2, 0.05, 0.42 }, 12, C(1.05, y, -0.1), BRASS)
					x = 1.75
				else
					if x + wide < 3.05 then
						book(
							c,
							p("metal"),
							x + wide / 2,
							y,
							wide - 0.03,
							h,
							if rng:NextNumber() < 0.12 then 0.1 else 0,
							cols[rng:NextInteger(1, #cols)]
						)
					end
					x += wide
				end
			end
		end
		for i = 1, 3 do
			local x = -1.14 + i * 0.76
			local q = g("b" .. i)
			q("velvet"):box(V(0.66, 1.65, 1.5), 0.08, C(x, 5.75, 0), cols[i * 2 - 1])
			q("china"):box(V(0.46, 1.52, 1.36), 0.02, C(x, 5.78, 0.12), CREAM)
			q("metal"):box(V(0.68, 0.06, 1.4), 0.01, C(x, 6.25, -0.08), BRASS)
			q("metal"):box(V(0.68, 0.06, 1.4), 0.01, C(x, 5.2, -0.08), BRASS)
		end
	end,
}
Models.bed = {
	joints = { sheet = C(0, 2.6, -1) },
	draw = function(g: Group)
		local p = g()
		local w = p("wood")
		local col = hex("6B3324")
		plank(w, V(6.4, 1, 9), 0.16, C(0, 1.1, 0), col)
		for _, x in { -3.2, 3.2 } do
			for _, z in { -4.3, 4.3 } do -- four turned posts that carry a canopy
				turn(w, {
					0.26,
					0,
					0.3,
					0.3,
					0.2,
					0.6,
					0.32,
					1,
					0.32,
					2,
					0.18,
					2.4,
					0.26,
					3,
					0.13,
					4.2,
					0.13,
					7.4,
					0.24,
					8,
					0.14,
					8.3,
					0.24,
					8.7,
				}, 12, C(x, 0, z), dim(col, 1.15))
			end
		end
		for _, x in { -3.2, 3.2 } do
			plank(w, V(0.34, 0.44, 9.2), 0.12, C(x, 8.8, 0), col)
		end
		for _, z in { -4.3, 4.3 } do
			plank(w, V(6.9, 0.44, 0.34), 0.12, C(0, 8.8, z), col)
		end
		local head = {}
		for i = 0, 16 do
			local t = i / 16
			table.insert(head, V2((0.5 - t) * 6.1, 2 + sin(t * pi) ^ 1.2 * 1.6))
		end
		table.insert(head, V2(-3, -1))
		table.insert(head, V2(3, -1))
		w:extrude(head, 0.4, 0.14, C(0, 2.6, 4.3), col)
		plank(w, V(6, 1.6, 0.35), 0.14, C(0, 1.9, -4.3), col)
		for i = -2, 2 do
			p("metal"):blob(V(0.2, 0.7, 0.14), 1, C(0, 4.7, 4.02) * A(0, 0, -i * 0.45) * C(0, 0.42, 0), BRASS)
		end
		Shape.cushion(p("cloth"), V(6, 1.2, 8.4), C(0, 1.95, 0), hex("F3EAD6"))
		for _, x in { -1.45, 1.45 } do
			Shape.cushion(p("cloth"), V(2.5, 0.95, 1.6), C(x, 2.75, 3.1) * A(0.35, x * 0.05, 0), hex("FBF3E2"))
		end
		Shape.cushion(p("velvet"), V(1.4, 0.7, 1.2), C(0, 2.95, 2.25) * A(0.5, 0.2, 0), hex("9C3040"))
		-- curtains at the four posts and a frill round the top
		local cloth = hex("7E2A3C")
		for _, x in { -3.2, 3.2 } do
			Shape.curtain(p("drape"), 1.9, 7.9, C(x, 8.6, 3.5) * A(0, pi / 2, 0), cloth, 4, 0.5, 0)
			Shape.curtain(p("drape"), 1.5, 7.9, C(x, 8.6, -3.7) * A(0, pi / 2, 0), cloth, 3, 0.5, 0)
			Shape.curtain(p("drape"), 9, 0.95, C(x * 1.04, 8.95, 0) * A(0, pi / 2, 0), cloth, 14)
		end
		Shape.curtain(p("drape"), 6.6, 0.95, C(0, 8.95, -4.45), cloth, 10)
		local q = g("sheet")("quilt")
		-- a quilt that hangs over both sides
		local nx, nz = 18, 14
		local base = #q.p
		for iz = 0, nz do
			for ix = 0, nx do
				local x, z = (ix / nx - 0.5) * 8.2, -1.3 + (iz / nz - 0.5) * 6
				local over = math.max(0, math.abs(x) - 3.1)
				local y = 2.72 - over * 1.3 + 0.1 * sin(x * 1.7 + z) + 0.08 * sin(z * 2.3)
				local id = q:vert(V(math.clamp(x, -3.25 - over * 0.12, 3.25 + over * 0.12), y, z), Color3.new(1, 1, 1))
				q.u[id] = V2(x / 7, z / 7)
			end
		end
		for iz = 0, nz - 1 do
			for ix = 0, nx - 1 do
				local a = base + iz * (nx + 1) + ix + 1
				q:quad(a, a + nx + 1, a + nx + 2, a + 1)
			end
		end
		plank(g("sheet")("cloth"), V(6.6, 0.3, 1.1), 0.14, C(0, 2.86, 1.75), hex("FBF3E2"))
	end,
}
-- under the cloth stands a dress form; off comes the cloth in one pull
Models.sheet = {
	joints = { cloth = CFrame.identity, heap = CFrame.identity },
	draw = function(g: Group)
		local p = g()
		local w = p("wood")
		Shape.around(3, 1, function(at)
			pipe(w, { V(0, 0.9, 0), at * 0.6 + V(0, 0.6, 0), at * 1.05 + V(0, 0.08, 0) }, 0.1, 8, DARK, 4)
		end)
		pipe(w, { V(0, 0.7, 0), V(0, 2.8, 0) }, 0.12, 10, DARK)
		turn(
			p("velvet"),
			{ 0, 2.6, 0.7, 2.62, 0.78, 3, 0.56, 3.7, 0.72, 4.3, 0.84, 4.75, 0.6, 5.2, 0.28, 5.35, 0.24, 5.6, 0, 5.65 },
			24,
			nil,
			hex("B98A5C")
		)
		ball(w, 0.24, V(0, 5.8, 0), DARK, 2)
		for i = 0, 4 do
			ball(p("metal"), 0.05, V(0, 3.2 + i * 0.4, -0.72 - 0.05 * sin(i * 1.4)), BRASS)
		end
		local c = g("cloth")("drape")
		local rows = {
			{ 0.05, 6.4 },
			{ 0.3, 6.32 },
			{ 0.46, 6 },
			{ 0.5, 5.5 },
			{ 0.95, 4.9 },
			{ 1.1, 4 },
			{ 1.2, 2.6 },
			{ 1.45, 1.2 },
			{ 1.75, 0.1 },
		}
		local rings = {}
		local n = 40
		for i = #rows, 1, -1 do
			local r = rows[i]
			local ring = {}
			for k = 1, n do
				local a = -k / n * 2 * pi
				local fold = 1 + (i / #rows) * 0.13 * sin(a * 9 + i * 0.15)
				table.insert(
					ring,
					V(
						cos(a) * r[1] * fold,
						r[2] + 0.12 * sin(a * 9) * (if i == #rows then 1 else 0),
						sin(a) * r[1] * fold
					)
				)
			end
			table.insert(rings, ring)
		end
		c:loft(rings, hex("EFE6D2"))
		for _, s in { -1, 1 } do -- two holes somebody cut in it
			g("cloth")("plain"):blob(V(0.17, 0.25, 0.08), 1, C(s * 0.17, 5.98, -0.44), INK)
		end
		g("heap")("drape"):blob(V(4.2, 0.9, 3.8), 3, C(0, 0.1, 0), hex("EFE6D2"), function(d: Vector3): number
			return 1 + 0.22 * sin(d.X * 9 + d.Z * 5) * math.max(d.Y, 0) + 0.15 * math.noise(d.X * 3, d.Z * 3)
		end)
	end,
}
Models.music = {
	joints = { lid = C(0, 3.85, 0.75), girl = C(0, 4, 0) },
	draw = function(g: Group)
		local p = g()
		local w, m = p("wood"), p("metal")
		for _, x in { -0.9, 0.9 } do
			for _, z in { -0.9, 0.9 } do
				leg(w, V(x, 0, z), 2.6, WALNUT, 1.1)
			end
		end
		plank(w, V(2.4, 0.26, 2.4), 0.1, C(0, 2.7, 0), OAK)
		plank(w, V(2, 0.95, 1.7), 0.1, C(0, 3.35, 0), hex("8E2F35"))
		for _, x in { -0.95, 0.95 } do
			turn(m, { 0.12, 2.85, 0.08, 3, 0.09, 3.7, 0.13, 3.85 }, 8, C(x, 0, -0.8), BRASS)
		end
		for i = -2, 2 do
			m:blob(V(0.12, 0.42, 0.08), 1, C(0, 3.2, -0.88) * A(0, 0, i * 0.5) * C(0, 0.2, 0), BRASS)
		end
		plank(g("lid")("wood"), V(2.1, 0.22, 1.8), 0.08, C(0, 3.95, 0), hex("A83A3E"))
		g("lid")("glass"):box(V(1.6, 0.03, 1.3), 0.01, C(0, 3.83, 0), hex("E8F0F4"))
		local q = g("girl")
		turn(q("cloth"), { 0.2, 4.35, 0.62, 4.42, 0.55, 4.5, 0.14, 4.75, 0.12, 4.95, 0, 5 }, 18, nil, hex("F4DCD8"))
		pipe(q("china"), { V(0, 4, 0), V(0, 4.45, 0) }, 0.05, 6, CREAM)
		ball(q("china"), 0.19, V(0, 5.16, 0), hex("F3D3B4"), 2)
		ball(q("plain"), 0.13, V(0, 5.34, 0.06), hex("5A2F22"), 1)
		pipe(
			q("china"),
			{ V(-0.1, 4.9, 0), V(-0.34, 5.15, 0), V(0, 5.6, 0), V(0.34, 5.15, 0), V(0.1, 4.9, 0) },
			0.04,
			6,
			hex("F3D3B4"),
			5
		)
	end,
}
Models.jack = {
	joints = { lid = C(0, 2.4, 1.2), head = CFrame.identity },
	draw = function(g: Group)
		local p = g()
		local w, m = p("wood"), p("metal")
		for i = 0, 3 do
			local at = A(0, i * pi / 2, 0)
			panels(
				w,
				2.4,
				2.4,
				0.24,
				at * C(0, 1.2, -1.12),
				if i % 2 == 0 then hex("B7372E") else hex("2F6E67"),
				{ 1 },
				GOLD
			)
			for q = 0, 4 do
				p("plain"):blob(
					V(0.2, 0.55, 0.06),
					1,
					at * C(0, 1.2, -1.24) * A(0, 0, q / 5 * 2 * pi) * C(0, 0.24, 0),
					CREAM
				)
			end
		end
		pipe(m, { V(1.2, 1.2, 0), V(1.55, 1.2, 0), V(1.55, 0.75, 0), V(1.8, 0.75, 0) }, 0.06, 7, BRASS)
		ball(w, 0.14, V(1.9, 0.75, 0), RED, 1)
		plank(g("lid")("wood"), V(2.6, 0.24, 2.6), 0.1, C(0, 2.5, 0), hex("35579A"))
		local h = g("head")
		local spring = {}
		for i = 0, 60 do
			local a = i / 60 * 2 * pi * 6
			table.insert(spring, V(cos(a) * 0.5, -0.6 + i / 60 * 2.1, sin(a) * 0.5))
		end
		pipe(h("metal"), spring, 0.05, 5, STEEL, 1)
		turn(h("cloth"), { 0.2, 1.4, 1.05, 1.32, 1.1, 1.42, 0.3, 1.62 }, 24, nil, GOLD)
		h("china"):blob(V(1.55, 1.6, 1.5), 3, C(0, 2.2, 0), hex("F6E7D2"))
		for _, s in { -1, 1 } do
			h("plain"):blob(V(0.32, 0.42, 0.12), 1, C(s * 0.3, 2.42, -0.68), INK)
			ball(h("plain"), 0.07, V(s * 0.3 + 0.04, 2.5, -0.76), CREAM)
			h("plain"):blob(V(0.32, 0.26, 0.1), 1, C(s * 0.5, 2.05, -0.6), RED)
			pipe(
				h("cloth"),
				{ V(s * 0.3, 2.85, 0), V(s * 0.85, 3.4, 0), V(s * 1.25, 3.1, 0) },
				function(t: number): number
					return 0.42 - 0.3 * t
				end,
				10,
				if s < 0 then RED else TEAL,
				5
			)
			ball(h("metal"), 0.16, V(s * 1.28, 2.98, 0), BRASS, 1)
		end
		ball(h("plain"), 0.24, V(0, 2.2, -0.8), RED, 2)
		pipe(h("plain"), { V(-0.42, 1.9, -0.68), V(0, 1.7, -0.76), V(0.42, 1.9, -0.68) }, 0.05, 6, RED, 5)
	end,
}

return {
	list = Models,
	portrait = Models_portrait,
	chair = chair,
	leg = leg,
	candle = candle,
	panels = panels,
	dim = dim,
	knob = knob,
}
