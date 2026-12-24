--!strict
--[[ Walls, floors, ceilings, doorways and stairs of the house, drawn from Sim/House. Everything leans a little.

  Rooms.draw(id, pens, front, clip?)     one room with its own side of every wall. front(x, y) = pens for the front wall there
  Rooms.stairs(id, pens)                 one flight with its walls
  Rooms.warp(p)                          how crooked the house is at a place; for everything that is fixed to it
  Rooms.windows(id)                      holes in the front wall ]]
local House = require(game:GetService("ReplicatedStorage").Shared.Sim.House)
local Make = require(script.Parent.Make)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Shape = require(script.Parent.Shape)

local Rooms = {}

local V, V2, C, A = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, exp, min, max = math.pi, math.sin, math.exp, math.min, math.max
local TALL = House.Tall
local hex = Make.hex

export type Look = {
	floor: string,
	board: Color3, -- colour of the floor
	paper: string,
	tint: Color3,
	panel: Color3?, -- wooden panels below
	trim: Color3,
	ceiling: Color3,
	beam: Color3,
	low: number, -- how high the panels are
}
local W = Color3.new(1, 1, 1)
local WALNUT, DARK = hex("7A4527"), hex("4B2A1B")
Rooms.Walnut, Rooms.Dark = WALNUT, DARK
local HALL: Look = {
	floor = "chequer",
	board = W,
	paper = "oak",
	tint = W,
	panel = hex("6A3322"),
	trim = hex("51281C"),
	ceiling = hex("C9A878"),
	beam = hex("4B2A1B"),
	low = 3.15,
}
local function variant(o: { [string]: any }): Look
	local l: any = table.clone(HALL)
	for k, v in o do
		l[k] = v
	end
	return l
end
local LOOKS: { [string]: Look } = {
	hall = HALL,
	kitchen = variant({
		floor = "boards",
		board = hex("B07A48"),
		paper = "plaster",
		tint = hex("E3B25C"),
		panel = false,
		trim = hex("3F6B58"),
		ceiling = hex("E6D3AA"),
		beam = hex("6B4128"),
		low = 5.2,
	}),
	parlour = variant({
		floor = "boards",
		board = hex("8B4F30"),
		paper = "birds",
		panel = hex("4A2333"),
		trim = hex("3A1A28"),
		ceiling = hex("B58A74"),
		beam = hex("3F2026"),
	}),
	nursery = variant({
		floor = "boards",
		board = hex("C99660"),
		paper = "night",
		panel = hex("E8D6AE"),
		trim = hex("D9BF8C"),
		ceiling = hex("35548C"),
		beam = hex("D9BF8C"),
	}),
	landing = variant({
		floor = "boards",
		board = hex("8F5A34"),
		paper = "vine",
		panel = hex("5C3A24"),
		trim = hex("47291A"),
		ceiling = hex("D8BC86"),
	}),
	bedroom = variant({
		floor = "boards",
		board = hex("A46B42"),
		paper = "rose",
		panel = hex("F0DCC2"),
		trim = hex("DDBFA0"),
		ceiling = hex("E9C9B0"),
		beam = hex("8A5A44"),
	}),
	attic = variant({
		floor = "boards",
		board = hex("84583A"),
		paper = "boards",
		tint = hex("8E6442"),
		panel = false,
		trim = hex("53331F"),
		ceiling = hex("7A5438"),
		beam = hex("5A3822"),
		low = 0.5,
	}),
	mainstairs = HALL,
	atticstairs = HALL,
	backstairs = variant({
		floor = "boards",
		board = hex("8F6440"),
		paper = "plaster",
		tint = hex("8FA58A"),
		panel = hex("3F6B58"),
		trim = hex("35594A"),
		ceiling = hex("D9CDB0"),
		beam = hex("6B4128"),
	}),
	sidestairs = variant({
		floor = "boards",
		board = hex("7A4830"),
		paper = "birds",
		panel = hex("4A2333"),
		trim = hex("3A1A28"),
		ceiling = hex("B58A74"),
		beam = hex("3F2026"),
	}),
}
Rooms.Looks = LOOKS

-- no right angle anywhere, but floors stay level and the walls of neighbours lean together
function Rooms.warp(p: Vector3): Vector3
	local f = sin(pi * (p.Y % 13) / 13)
	return p
		+ V(
			0.17 * f * sin(p.Y * 0.34 + p.Z * 0.13 + 1),
			0.34 * f * sin(p.X * 0.24 + p.Z * 0.33 + p.Y * 0.05),
			0.14 * f * sin(p.Y * 0.31 + p.X * 0.12)
		)
end

local rng = Random.new(3)
local function wobble(k: number): number
	return rng:NextNumber(-k, k)
end
local function dim(c: Color3, k: number): Color3
	return Color3.new(min(c.R * k, 1), min(c.G * k, 1), min(c.B * k, 1))
end
Rooms.dim = dim

-- ---------------------------------------------------------------- one side of a wall
-- a runs along the wall, y is the height, d comes out into the room
type Hole = Make.Hole
type Face = {
	at: (a: number, y: number, d: number) -> Vector3,
	frame: (a: number, y: number, d: number) -> CFrame, -- looks into the room; x = along the wall
	into: Vector3,
	a0: number,
	a1: number,
	holes: { Hole },
	pens: (a: number, y: number) -> Shape.Pens,
}

local function face(
	axis: string,
	side: number,
	at: number,
	a0: number,
	a1: number,
	holes: { Hole },
	pens: (a: number, y: number) -> Shape.Pens
): Face
	local into = if axis == "x" then V(-side, 0, 0) else V(0, 0, -side)
	local function where(a: number, y: number, d: number): Vector3
		return if axis == "x" then V(at - side * d, y, a) else V(a, y, at - side * d)
	end
	return {
		at = where,
		frame = function(a: number, y: number, d: number): CFrame
			local p = where(a, y, d)
			return CFrame.lookAt(p, p + into)
		end,
		into = into,
		a0 = a0,
		a1 = a1,
		holes = holes,
		pens = pens,
	}
end

local function cuts(a0: number, a1: number, stepMax: number, more: { number }): { number }
	local list = { a0, a1 }
	for _, m in more do
		if m > a0 + 0.01 and m < a1 - 0.01 then
			table.insert(list, m)
		end
	end
	table.sort(list)
	local out = { list[1] }
	for i = 2, #list do
		local from, to = list[i - 1], list[i]
		if to - from > 0.005 then
			local n = max(1, math.ceil((to - from) / stepMax))
			for k = 1, n do
				table.insert(out, from + (to - from) * k / n)
			end
		end
	end
	return out
end

-- the bare surface between two heights, with holes and soft darkness in the corners
local function surface(
	f: Face,
	kind: string,
	y0: number,
	y1: number,
	d: number,
	color: Color3,
	floorY: number,
	split: number?
)
	local cols: { number }, rows: { number } = {}, {}
	for _, h in f.holes do
		table.insert(cols, h.a0)
		table.insert(cols, h.a1)
		table.insert(rows, h.y0)
		table.insert(rows, h.y1)
	end
	table.insert(cols, f.a0 + 0.9)
	table.insert(cols, f.a1 - 0.9)
	table.insert(rows, y1 - 1)
	if split then
		table.insert(cols, split)
	end
	local xs, ys = cuts(f.a0, f.a1, 2.4, cols), cuts(y0, y1, 2.4, rows)
	local function shade(a: number, y: number): Color3
		local k = 1
			- 0.42 * exp(-max(floorY + TALL - y, 0) / 1.1)
			- 0.25 * exp(-max(y - floorY, 0) / 0.9)
			- 0.34 * exp(-min(a - f.a0, f.a1 - a) / 0.8)
		return dim(color, k)
	end
	for i = 1, #xs - 1 do
		for j = 1, #ys - 1 do
			local l, r, b, t = xs[i], xs[i + 1], ys[j], ys[j + 1]
			local ma, my = (l + r) / 2, (b + t) / 2
			local open = false
			for _, h in f.holes do
				if ma > h.a0 and ma < h.a1 and my > h.y0 and my < h.y1 then
					open = true
				end
			end
			if not open then
				local m = f.pens(ma, my)(kind)
				local p, q, s, u = f.at(l, b, d), f.at(r, b, d), f.at(r, t, d), f.at(l, t, d)
				local v1, v2, v3, v4 =
					m:vert(p, shade(l, b)), m:vert(q, shade(r, b)), m:vert(s, shade(r, t)), m:vert(u, shade(l, t))
				if (q - p):Cross(s - p):Dot(f.into) > 0 then
					m:quad(v1, v2, v3, v4)
				else
					m:quad(v1, v4, v3, v2)
				end
			end
		end
	end
end

-- pieces of the wall between y0 and y1 that no hole touches
local function free(f: Face, y0: number, y1: number, split: number?): { { number } }
	local list: { { number } } = { { f.a0, f.a1 } }
	local function cut(l: number, r: number)
		local out: { { number } } = {}
		for _, s in list do
			if r <= s[1] or l >= s[2] then
				table.insert(out, s)
			else
				if l > s[1] + 0.05 then
					table.insert(out, { s[1], l })
				end
				if r < s[2] - 0.05 then
					table.insert(out, { r, s[2] })
				end
			end
		end
		list = out
	end
	for _, h in f.holes do
		if h.y1 > y0 and h.y0 < y1 then
			cut(h.a0, h.a1)
		end
	end
	if split then
		cut(split - 0.02, split + 0.02)
	end
	return list
end

-- a long board, a little bent, in pieces of 5 studs
local function run(f: Face, l: number, r: number, y: number, d: number, size: Vector2, color: Color3, bevel: number?)
	local n = max(1, math.floor((r - l) / 5 + 0.5))
	for i = 1, n do
		local a, b = l + (r - l) * (i - 1) / n, l + (r - l) * i / n
		Shape.plank(
			f.pens((a + b) / 2, y)("wood"),
			V(b - a + 0.01, size.Y, size.X),
			bevel or 0.09,
			f.frame((a + b) / 2, y, d),
			dim(color, 1 + wobble(0.05))
		)
	end
end

local function dress(f: Face, look: Look, y: number, split: number?)
	local top = y + TALL
	surface(f, look.paper, y + (if look.panel or look.low > 4 then look.low - 0.1 else 0), top, 0, look.tint, y, split)
	-- wooden panels below, or tiles
	if look.panel then
		surface(f, "wood", y, y + look.low, 0.1, dim(look.panel :: Color3, 0.72), y, split)
		for _, s in free(f, y + 0.6, y + look.low - 0.3, split) do
			local n = max(1, math.floor((s[2] - s[1]) / 2.3 + 0.5))
			local wide = (s[2] - s[1]) / n
			if s[2] - s[1] > 0.9 then
				for i = 1, n do
					local a = s[1] + (i - 0.5) * wide
					Shape.plank(
						f.pens(a, y)("wood"),
						V(wide - 0.5, look.low - 1.25, 0.24),
						0.1,
						f.frame(a, y + look.low / 2 + 0.12, 0.14),
						dim(look.panel :: Color3, 1.08 + wobble(0.07))
					)
				end
			end
		end
		for _, s in free(f, y + look.low - 0.2, y + look.low - 0.05, split) do
			run(f, s[1], s[2], y + look.low - 0.06, 0.2, V2(0.42, 0.22), look.trim, 0.08)
			run(f, s[1], s[2], y + look.low - 0.27, 0.16, V2(0.28, 0.18), look.trim, 0.06)
		end
	elseif look.low > 4 then
		surface(f, "tiles", y, y + look.low, 0.06, W, y, split)
		for _, s in free(f, y + look.low - 0.1, y + look.low + 0.1, split) do
			run(f, s[1], s[2], y + look.low, 0.12, V2(0.34, 0.26), look.trim, 0.09)
		end
	end
	for _, s in free(f, y + 0.02, y + 0.5, split) do
		run(f, s[1], s[2], y + 0.3, 0.17, V2(0.34, 0.6), look.trim, 0.1)
	end
	for _, s in free(f, top - 0.5, top - 0.1, split) do
		run(f, s[1], s[2], top - 0.22, 0.24, V2(0.5, 0.42), look.trim, 0.16)
		run(f, s[1], s[2], top - 0.55, 0.12, V2(0.26, 0.24), dim(look.trim, 1.25), 0.08)
	end
end

-- a doorway: two posts that lean, a heavy head with a carved crown
local function doorway(f: Face, l: number, r: number, y: number, tall: number, color: Color3, crown: boolean)
	local d = 0.02
	for _, s in { -1, 1 } do
		local a = if s < 0 then l - 0.32 else r + 0.32
		local b = f.pens(a, y)("wood")
		local turn = A(0, 0, wobble(0.012) + 0.006 * s)
		Shape.plank(b, V(0.74, tall + 0.1, 0.96), 0.14, f.frame(a, y + tall / 2, d) * turn, color)
		Shape.plank(b, V(0.34, tall - 1.6, 0.2), 0.08, f.frame(a, y + tall / 2 + 0.5, d + 0.52) * turn, dim(color, 1.4))
		Shape.plank(b, V(1, 1.1, 1.16), 0.16, f.frame(a, y + 0.55, d), dim(color, 0.92))
		Shape.plank(b, V(0.98, 0.42, 1.16), 0.14, f.frame(a, y + tall - 0.35, d), dim(color, 1.12))
	end
	local mid = (l + r) / 2
	local b = f.pens(mid - 0.1, y)("wood")
	local tilt = A(0, 0, wobble(0.016))
	Shape.plank(b, V(r - l + 2, 0.72, 1), 0.16, f.frame(mid, y + tall + 0.36, d) * tilt, color)
	Shape.plank(b, V(r - l + 2.5, 0.24, 1.3), 0.1, f.frame(mid, y + tall + 0.82, d) * tilt, dim(color, 1.2))
	if crown then
		local shape = {}
		for i = 0, 12 do -- a low arch, counter-clockwise
			local t = i / 12
			table.insert(shape, V2((0.5 - t) * (r - l + 1.6), sin(t * pi) ^ 0.7 * 0.95))
		end
		b:extrude(shape, 0.34, 0.1, f.frame(mid, y + tall + 0.94, d + 0.28) * tilt, dim(color, 1.05))
		local m = f.pens(mid - 0.1, y)("metal")
		for i = -2, 2 do -- a brass shell in it
			local a = i * 0.42
			m:blob(
				V(0.15, 0.56, 0.14),
				1,
				f.frame(mid, y + tall + 1.12, d + 0.48) * tilt * A(0, 0, a) * C(0, 0.26, 0),
				hex("E2A548")
			)
		end
	end
end

function Rooms.windows(cell: string): { Hole }
	local list = {}
	local y = House.cells[cell].y
	for _, w in House.windows do
		if w.cell == cell then
			table.insert(list, { a0 = w.x - 2.4, a1 = w.x + 2.4, y0 = y + 3.2, y1 = y + 9 })
		end
	end
	return list
end

local CLOTH: { [string]: Color3 } = {
	kitchen = hex("B8402F"),
	hall = hex("9E2F2B"),
	parlour = hex("B9762E"),
	nursery = hex("E6B24E"),
	landing = hex("35675F"),
	bedroom = hex("8E2F42"),
	attic = hex("B9A078"),
}
local function window(f: Face, id: string, x: number, y: number, look: Look)
	local p = f.pens(x, y)
	local wood, tilt = p("wood"), A(0, 0, wobble(0.012))
	local mid = f.frame(x, y + 6.1, 0) * tilt
	local color = look.trim
	for _, s in { -1, 1 } do
		Shape.plank(wood, V(0.5, 6.7, 0.5), 0.12, mid * C(s * 2.55, 0, -0.06), color)
		Shape.plank(wood, V(0.24, 5.7, 0.5), 0.05, mid * C(s * 2.32, 0, 0.45), dim(color, 0.8)) -- the side of the hole
	end
	Shape.plank(wood, V(5.9, 0.55, 0.55), 0.14, mid * C(0, 3.12, -0.08), color)
	Shape.plank(wood, V(6.2, 0.2, 0.8), 0.08, mid * C(0, 3.46, -0.14), dim(color, 1.2))
	Shape.plank(wood, V(6.1, 0.3, 1.25), 0.1, mid * C(0, -3.02, -0.2), dim(color, 1.15))
	Shape.plank(wood, V(5.3, 0.45, 0.24), 0.08, mid * C(0, -3.36, -0.06), color)
	-- bars: a cross and a small arch of rays above it
	Shape.plank(wood, V(0.2, 5.7, 0.2), 0.05, mid * C(0, 0, 0.55), dim(color, 1.2))
	Shape.plank(wood, V(4.7, 0.2, 0.2), 0.05, mid * C(0, 0.75, 0.55), dim(color, 1.2))
	for _, s in { -1, 1 } do
		Shape.plank(wood, V(0.13, 2.6, 0.13), 0.03, mid * C(s * 1.1, 1.9, 0.55) * A(0, 0, s * -0.42), dim(color, 1.2))
		Shape.plank(wood, V(2.3, 0.12, 0.13), 0.03, mid * C(s * 1.2, -1.2, 0.55), dim(color, 1.2))
	end
	p("glass"):box(V(4.7, 5.8, 0.06), 0.01, mid * C(0, 0, 0.6), hex("B9CFE0"))
	-- curtains on a rod with round ends
	local cloth = CLOTH[id]
	local m = p("metal")
	Shape.pipe(
		m,
		{ (mid * C(-3.3, 3.75, -0.62)).Position, (mid * C(3.3, 3.75, -0.62)).Position },
		0.09,
		8,
		hex("D79A42")
	)
	for _, s in { -1, 1 } do
		Shape.ball(m, 0.2, (mid * C(s * 3.4, 3.75, -0.62)).Position, hex("D79A42"), 2)
		for i = 0, 4 do
			Shape.pipe(m, {
				(mid * C(s * (3.05 - i * 0.36), 3.6, -0.62)).Position,
				(mid * C(s * (3.05 - i * 0.36), 3.9, -0.62)).Position,
			}, 0.14, 8, hex("D79A42"))
		end
		Shape.curtain(p("drape"), 1.95, 7.1, mid * C(s * 2.35, 3.66, -0.62), cloth, 4, 0.56, s)
		Shape.pipe(p("cloth"), {
			(mid * C(s * 2.95, -0.2, -0.45)).Position,
			(mid * C(s * 2.6, -0.42, -1)).Position,
			(mid * C(s * 2.2, -0.2, -0.6)).Position,
		}, 0.13, 7, hex("E2B45E"))
	end
	-- a frill along the top
	local frill = p("drape")
	local base = #frill.p
	local n = 48
	for i = 0, n do
		local t = i / n
		local a = (t - 0.5) * 6.3
		local wave = sin(t * 34)
		local tone = cloth:Lerp(DARK, 0.18 + 0.2 * wave)
		frill:vert(mid * V(a, 3.9, -0.78 + wave * 0.05), tone)
		frill:vert(mid * V(a, 3.35, -0.84 + wave * 0.12), tone)
		frill:vert(mid * V(a, 2.72 + 0.26 * math.abs(sin(t * pi * 5)), -0.84 + wave * 0.16), tone)
	end
	for i = 0, n - 1 do
		local o = base + i * 3
		frill:quad(o + 1, o + 2, o + 5, o + 4)
		frill:quad(o + 2, o + 3, o + 6, o + 5)
	end
end

-- a floor or a ceiling
local function plate(
	b: Mesh.Builder,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	y: number,
	up: boolean,
	color: Color3
)
	local xs, zs = cuts(x0, x1, 3, { x0 + 1, x1 - 1 }), cuts(z0, z1, 3, { z0 + 1, z1 - 1 })
	local function shade(x: number, z: number): Color3
		local e = min(x - x0, x1 - x, min(z - z0, z1 - z))
		return dim(color, 1 - 0.5 * exp(-e / 1.1))
	end
	for i = 1, #xs - 1 do
		for j = 1, #zs - 1 do
			local a, c, d, e = xs[i], xs[i + 1], zs[j], zs[j + 1]
			local v1, v2, v3, v4 =
				b:vert(V(a, y, d), shade(a, d)),
				b:vert(V(c, y, d), shade(c, d)),
				b:vert(V(c, y, e), shade(c, e)),
				b:vert(V(a, y, e), shade(a, e))
			if up then
				b:quad(v1, v4, v3, v2)
			else
				b:quad(v1, v2, v3, v4)
			end
		end
	end
end

local function beam(b: Mesh.Builder, from: Vector3, to: Vector3, wide: number, high: number, sag: number, color: Color3)
	local rings = {}
	local n = 9
	for i = 0, n do
		local t = i / n
		local p = from:Lerp(to, t) - V(0, sag * sin(t * pi), 0)
		local k = 1 + 0.07 * sin(t * 11 + from.X)
		rings[i + 1] = Mesh.ring(CFrame.lookAt(p, p + (to - from)), wide * k, high * k, 12, 5)
	end
	local first = #b.p + 1
	b:loft(rings, color)
	local along = (to - from).Unit
	for i = first, #b.p do -- the grain along the beam
		local q = b.p[i] - from
		b.u[i] = V2(((i - first) % 12) / 12 * 0.9 + from.X * 0.13, q:Dot(along) / 5)
	end
end

function Rooms.draw(
	id: string,
	pens: Shape.Pens,
	front: (x: number, y: number) -> Shape.Pens,
	clip: { x0: number, x1: number }?
)
	local whole = House.cells[id]
	local k = whole
	if clip then
		k = table.clone(whole)
		k.x0, k.x1 = clip.x0, clip.x1
	end
	local look = LOOKS[id]
	local y = k.y
	local function own(): Shape.Pens
		return pens
	end
	plate(pens(look.floor), k.x0 - 0.5, k.x1 + 0.5, k.z0 - 0.5, k.z1 + 0.5, y, true, look.board)
	plate(pens("boards"), k.x0 - 0.5, k.x1 + 0.5, k.z0 - 0.5, k.z1 + 0.5, y + TALL, false, look.ceiling)
	for i = 1, 3 do
		local x = k.x0 + (k.x1 - k.x0) * (i - 0.5) / 3
		beam(
			pens("wood"),
			V(x, y + TALL - 0.3, k.z0),
			V(x + wobble(0.5), y + TALL - 0.3, k.z1),
			1,
			0.95,
			0.24,
			look.beam
		)
	end
	if id ~= "attic" then
		beam(pens("wood"), V(k.x0, y + TALL - 0.55, 11), V(k.x1, y + TALL - 0.55, 11.3), 1.15, 1.1, 0.3, look.beam)
		for _, s in { -1, 1 } do -- brackets that carry it
			local x = if s < 0 then k.x0 + 0.1 else k.x1 - 0.1
			Shape.pipe(pens("wood"), {
				V(x, y + TALL - 3.6, 11.1),
				V(x - s * 0.5, y + TALL - 2.4, 11.1),
				V(x - s * 1.6, y + TALL - 1.4, 11.1),
				V(x - s * 2.7, y + TALL - 1.05, 11.1),
			}, 0.32, 8, dim(look.beam, 1.1))
		end
	end
	for _, side in { { "x", -1 }, { "x", 1 }, { "z", -1 }, { "z", 1 } } do
		local axis, s = side[1] :: string, side[2] :: number
		local isFront = axis == "z" and s < 0
		local at = if axis == "x" then (if s < 0 then k.x0 else k.x1) else (if s < 0 then k.z0 else k.z1)
		local a0, a1 = k.x0, k.x1
		if axis == "x" then
			a0, a1 = k.z0, k.z1
		end
		local holes: { Hole } = if isFront then Rooms.windows(id) else {}
		local cut = clip and axis == "x" and (if s < 0 then k.x0 > whole.x0 + 0.1 else k.x1 < whole.x1 - 0.1)
		local ways = {}
		for _, w in k.ways do
			if
				w.axis == axis
				and w.side == s
				and not cut
				and (axis == "x" or (w.lo > k.x0 - 1 and w.hi < k.x1 + 1))
			then
				local tall = if w.walk then 9 else TALL
				local low = if not w.walk and id == "landing" then 3 else 0
				table.insert(holes, { a0 = w.lo, a1 = w.hi, y0 = y + low, y1 = y + tall })
				if w.walk then
					table.insert(ways, w)
				end
			end
		end
		local f = face(axis, s, at, a0, a1, holes, if isFront then front else own)
		local split = if isFront and not clip
			then (if id == "attic" then 47 elseif k.x0 < 43 and k.x1 > 43 then 43 else nil)
			else nil
		if clip and isFront then
			continue
		end
		dress(f, look, y, split)
		for _, w in ways do
			doorway(f, w.lo, w.hi, y, 9, look.trim, id ~= "attic" and id ~= "nursery")
		end
		if isFront then
			for _, w in House.windows do
				if w.cell == id then
					window(f, id, w.x, y, look)
				end
			end
		end
	end
	-- the edge of the floor towards the stairs
	if id == "landing" and not clip then
		run(face("z", 1, 22.5, 40, 51.5, {}, own), 40, 51.5, y + 3.05, 0, V2(1.2, 0.3), look.trim, 0.12)
	end
end

local function baluster(b: Mesh.Builder, at: Vector3, h: number, color: Color3)
	Shape.turn(b, {
		0.16,
		0,
		0.16,
		0.25,
		0.09,
		0.32,
		0.2,
		0.62,
		0.21,
		0.8,
		0.08,
		h * 0.5,
		0.07,
		h * 0.62,
		0.14,
		h * 0.72,
		0.08,
		h * 0.8,
		0.13,
		h * 0.94,
		0.13,
		h,
	}, 8, C(at), color)
end
local function newel(b: Mesh.Builder, at: Vector3, color: Color3)
	Shape.plank(b, V(0.8, 1.1, 0.8), 0.1, C(at + V(0, 0.55, 0)), color)
	Shape.turn(b, {
		0.34,
		1.1,
		0.24,
		1.3,
		0.38,
		1.9,
		0.36,
		2.3,
		0.2,
		3,
		0.2,
		3.3,
		0.36,
		3.5,
		0.36,
		3.7,
		0.15,
		3.85,
		0.4,
		4.2,
		0.42,
		4.45,
		0.3,
		4.75,
		0,
		4.85,
	}, 14, C(at), color)
end

function Rooms.stairs(id: string, pens: Shape.Pens)
	local k = House.cells[id]
	local look = LOOKS[id]
	local function own(): Shape.Pens
		return pens
	end
	local ground = id ~= "atticstairs" -- the lower flight draws the walls of its whole shaft
	local wood = pens("wood")
	if ground then
		local top = if id == "mainstairs" then 39 else 26
		for floorY = 0, top - 13, 13 do
			for _, side in { { "x", -1 }, { "x", 1 }, { "z", 1 }, { "z", -1 } } do
				local axis, s = side[1] :: string, side[2] :: number
				local at = if axis == "x" then (if s < 0 then k.x0 else k.x1) else (if s < 0 then k.z0 else k.z1)
				local holes: { Hole } = {}
				if axis == "z" and s < 0 then
					for _, c in House.list do
						if not c.stairs then
							for _, w in c.ways do
								if w.axis == "z" and w.side == 1 and w.at == 22.5 and w.lo >= k.x0 and w.hi <= k.x1 then
									local low = if not w.walk and c.id == "landing" then 3 else 0
									table.insert(holes, {
										a0 = w.lo,
										a1 = w.hi,
										y0 = c.y + low,
										y1 = c.y + (if w.walk then 9 else TALL),
									})
								end
							end
						end
					end
				end
				local a0, a1 = k.x0, k.x1
				if axis == "x" then
					a0, a1 = k.z0, k.z1
				end
				local f = face(axis, s, at, a0, a1, holes, own)
				surface(f, look.paper, floorY, floorY + 13, 0, look.tint, floorY - 6)
				for _, h in holes do
					if h.y0 == floorY and h.y1 == floorY + 9 then
						doorway(f, h.a0, h.a1, floorY, 9, look.trim, false)
					end
				end
			end
		end
		plate(pens(look.floor), k.x0 - 0.5, k.x1 + 0.5, k.z0 - 0.5, k.z1 + 0.5, 0, true, look.board)
		plate(pens("boards"), k.x0 - 0.5, k.x1 + 0.5, k.z0 - 0.5, k.z1 + 0.5, top - 0.1, false, look.ceiling)
	end
	local low, high = k.low :: number, k.high :: number
	local dir = if high > low then 1 else -1
	-- the upper landing, and the lower one of the flight above
	local h0, h1 = min(high, if dir > 0 then k.x1 else k.x0), max(high, if dir > 0 then k.x1 else k.x0)
	plate(pens("boards"), h0, h1, 23, 29, k.y + House.Up, true, dim(look.board == W and WALNUT or look.board, 1))
	plate(pens("boards"), h0, h1, 23, 29, k.y + House.Up - 0.6, false, look.ceiling)
	Shape.plank(wood, V(0.5, 0.7, 6), 0.12, C(high, k.y + House.Up - 0.38, 26), look.trim)
	if not ground then
		local l0, l1 = min(low, if dir > 0 then k.x0 else k.x1), max(low, if dir > 0 then k.x0 else k.x1)
		plate(pens("boards"), l0, l1, 23, 29, k.y, true, WALNUT)
		plate(pens("boards"), l0, l1, 23, 29, k.y - 0.6, false, look.ceiling)
	end
	local n = 13
	local step = (high - low) / n
	local tread = if look.board == W then hex("9A5C34") else dim(look.board, 1.05)
	for i = 1, n do
		local y = k.y + i * House.Up / n
		local x = low + (i - 0.5) * step
		local tilt = A(wobble(0.008), wobble(0.01), 0)
		Shape.plank(
			wood,
			V(math.abs(step) + 0.32, 0.26, 6),
			0.1,
			C(x - step * 0.08, y - 0.13, 26) * tilt,
			dim(tread, 1 + wobble(0.12))
		)
		Shape.plank(wood, V(0.16, 0.9, 5.9), 0.04, C(x - step / 2, y - 0.55, 26), dim(look.panel or look.trim, 0.8))
	end
	-- the side of the flight, one bent board, and the wall under it
	local len = math.sqrt((high - low) ^ 2 + House.Up ^ 2)
	local tilt = math.atan2(House.Up * dir, math.abs(high - low))
	local mid = V((low + high) / 2, k.y + House.Up / 2, 0)
	local lean = A(0, 0, tilt)
	for _, z in { 23.05, 28.9 } do
		Shape.plank(wood, V(len + 0.6, 1.5, 0.3), 0.1, C(mid + V(0, -0.55, z)) * lean, look.trim)
	end
	Shape.plank(wood, V(len, 0.24, 5.8), 0.05, C(mid + V(0, -1.15, 26)) * lean, dim(look.ceiling, 0.8))
	-- rail with turned posts towards the rooms
	for i = 1, n do
		for q = 0, 1 do
			local t = (i - 0.75 + q * 0.5) / n
			local x = low + (high - low) * t
			baluster(wood, V(x, k.y + i * House.Up / n - 0.05, 23.25), 2.75, dim(look.trim, 1.5))
		end
	end
	Shape.pipe(wood, {
		V(low - step * 0.6, k.y + 3.1, 23.25),
		V(low + step * 0.4, k.y + 3.5, 23.25),
		V((low + high) / 2, k.y + House.Up / 2 + 3.35, 23.25),
		V(high - step * 0.4, k.y + House.Up + 3.05, 23.25),
		V(high + step * 0.6, k.y + House.Up + 3.35, 23.25),
	}, 0.22, 10, dim(look.trim, 1.25), 5)
	newel(wood, V(low - step * 0.7, k.y, 23.3), dim(look.trim, 1.2))
	newel(wood, V(high + step * 0.7, k.y + House.Up, 23.3), dim(look.trim, 1.2))
end

Rooms.beam, Rooms.plate, Rooms.baluster = beam, plate, baluster
Rooms.face, Rooms.doorway, Rooms.surface = face, doorway, surface
return Rooms
