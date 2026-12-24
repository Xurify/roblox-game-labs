--!strict
--!native
--[[ Shelf: every painted picture of the interface by name, in the order they are needed. Sizes are units at a screen
height of 900. Shelf.fill() puts them all in the queue of Goods. ]]
local Canvas = require(script.Parent.Canvas)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Picto = require(script.Parent.Picto)

local Shelf = {}
type Canvas = Canvas.Canvas
type Shape = Canvas.Shape
local box, circle, ring, pen, poly, minus, oval, grow, both, rough, star, within =
	Canvas.box,
	Canvas.circle,
	Canvas.ring,
	Canvas.pen,
	Canvas.poly,
	Canvas.minus,
	Canvas.oval,
	Canvas.grow,
	Canvas.both,
	Canvas.rough,
	Canvas.star,
	Canvas.within
local smooth, fbm, noise = Canvas.smooth, Canvas.fbm, math.noise
local hex = Color3.fromHex
local paint = Goods.paint

Shelf.WANTS = { "cold", "thirst", "dark" }
Shelf.DO = {
	"blanket",
	"tea",
	"lamp",
	"wheel",
	"off",
	"take",
	"come",
	"ladder",
	"coin",
	"cord",
	"left",
	"right",
	"push",
	"pull",
	"turn",
	"again",
	"look",
	"throw",
	"open",
	"sound",
	"mouse",
	"calm",
}
Shelf.KINDS = { "moth", "hare", "lantern", "matchbox", "paper", "snowman" }
Shelf.PARTS = { "stove", "red", "radio", "lights", "green", "flags", "plants", "plum", "curtains", "gold" }
Shelf.PAINT =
	{ red = hex("B4473F"), green = hex("4F7A5B"), plum = hex("7D5792"), gold = hex("D9A441") } :: { [string]: Color3 }

local PATCH: { [string]: { [string]: Color3 } } = {
	cold = {
		ground = hex("F3E2BE"),
		rim = hex("C9432F"),
		a = hex("C9432F"),
		b = hex("EDA52E"),
		c = hex("2F78A8"),
		x = hex("F7EBCF"),
	},
	thirst = {
		ground = hex("F3E2BE"),
		rim = hex("1F7C7C"),
		a = hex("1F6F75"),
		b = hex("DD7A28"),
		c = hex("8A7B8E"),
		x = hex("F7EBCF"),
	},
	dark = {
		ground = hex("33406F"),
		rim = hex("E09A28"),
		a = hex("F0E2C4"),
		b = hex("F6B93A"),
		c = hex("E2622F"),
		x = hex("33406F"),
	},
}

-- the line on the map wanders up the board, 20 places
Shelf.LINE = {} :: { Vector2 }
for i = 0, 19 do
	local row, col = i // 4, i % 4
	local x = if row % 2 == 1 then 3 - col else col
	table.insert(
		Shelf.LINE,
		Vector2.new(50 + x * 60 + math.sin(i * 2.1) * 9, 372 - row * 74 - col * 9 + math.cos(i * 1.7) * 8)
	)
end

-- fine lines like on banknotes and old tickets
local function guilloche(c: Canvas, s: Shape, colour: Color3, k: number, gap: number, wave: number, seed: number)
	c:fill(s, function(x, y)
		local v = y + math.sin(x / wave + seed) * 5 + math.sin(x / wave * 2.3 + seed * 2 + y * 0.02) * 2.4
		local d = math.abs(v % gap - gap / 2)
		local u = y - math.sin(x / wave + seed) * 5 - math.sin(x / wave * 1.7 + 2) * 3
		local e = math.abs(u % gap - gap / 2)
		local a = smooth(0.75, 0.25, d) + smooth(0.75, 0.25, e) * 0.8
		return colour.R, colour.G, colour.B, math.min(1, a) * k
	end)
end
Shelf.guilloche = guilloche

-- a ticket with a bite out of both ends
local function biteTicket(x: number, y: number, hw: number, hh: number, bite: number): Shape
	local body = box(x, y, hw, hh, 3)
	local a, b = circle(x - hw, y, bite), circle(x + hw, y, bite)
	return function(px, py)
		return math.max(body(px, py), -a(px, py), -b(px, py))
	end
end

local function ticket(name: string, w: number, h: number, base: Color3, ink: Color3, line: Color3, seed: number)
	paint(name, w + 24, h + 28, 1.5, function(c)
		local x, y = w / 2 + 12, h / 2 + 10
		local s = biteTicket(x, y, w / 2, h / 2, 9)
		Goods.shadow(c, s, 9, 0.5)
		c:fill(s, Goods.paper(s, base, seed))
		guilloche(c, grow(s, -9), line, 0.26, 8, 21, seed)
		Goods.fibres(c, s, w + 24, h + 28, 26, seed)
		local frame = minus(grow(s, -6), grow(s, -7.6))
		c:fill(frame, Goods.ink(ink, seed))
		c:fill(minus(grow(s, -9.2), grow(s, -9.9)), Goods.ink(ink, seed + 1))
	end)
end

-- the long one. All of it is one sheet: `long` from the machine down to the holes, `stub` below them
Shelf.LONG = Vector2.new(560, 600)
Shelf.STUB = Vector2.new(560, 104)
local EDGE = 16 -- room for the shadow around both
Shelf.EDGE = EDGE
local function holes(w: number, y: number, r: number, gap: number): Shape
	return function(x, py)
		local dx = (x - EDGE) % gap - gap / 2
		local dy = py - y
		return if x > EDGE - gap and x < EDGE + w + gap then math.sqrt(dx * dx + dy * dy) - r else 9
	end
end
local function long(name: string, base: Color3, line: Color3, rays: boolean, seed: number)
	local w, h = Shelf.LONG.X, Shelf.LONG.Y
	paint(name, w + EDGE * 2, h + EDGE, 1.2, function(c)
		local x = EDGE + w / 2
		local cut = holes(w, h, 2.6, 12)
		local body = box(x, h / 2 - 20, w / 2, h / 2 + 20, 1)
		local edge = function(px: number, py: number): number
			-- the sides were cut by the machine, not quite straight
			return body(px, py) + noise(py * 0.03, seed, 0.5) * 0.9 + noise(py * 0.21, seed, 2) * 0.35
		end
		local s = minus(edge, cut)
		Goods.shadow(c, edge, 13, 0.55)
		c:fill(s, Goods.paper(edge, base, seed))
		if rays then
			-- a night to remember: a sun behind the number
			c:fill(grow(s, -16), function(px, py)
				local dx, dy = px - x, py - 170
				local a = (math.atan2(dy, dx) / math.pi * 16) % 1
				local r = math.sqrt(dx * dx + dy * dy)
				local on = smooth(0.24, 0.26, math.abs(a - 0.5))
				return line.R, line.G, line.B, on * 0.36 * smooth(390, 90, r) * smooth(56, 60, r)
			end, { 0, 60, w + EDGE * 2, 420 })
		end
		guilloche(c, grow(s, -15), line, 0.2, 11, 27, seed)
		-- shadow of the machine it hangs from, and two soft folds from the pocket
		c:fill(s, function(_, py)
			local fold = math.exp(-((py - 490) / 2.2) ^ 2) * 0.12 - math.exp(-((py - 493) / 3) ^ 2) * 0.1
			local top = smooth(46, 0, py) * 0.42
			return 0.1, 0.05, 0.12, math.max(0, top + math.max(0, fold))
		end)
		c:fill(s, function(_, py)
			return 1, 1, 0.95, math.exp(-((py - 494) / 3) ^ 2) * 0.25 + math.exp(-((py - 200) / 60) ^ 2) * 0.05
		end)
		Goods.fibres(c, edge, w + EDGE * 2, h, 330, seed)
	end)
end
local function stub(name: string, base: Color3, bar: Color3, seed: number)
	local w, h = Shelf.STUB.X, Shelf.STUB.Y
	paint(name, w + EDGE * 2, h + EDGE * 2, 1.5, function(c)
		local x = EDGE + w / 2
		local cut = holes(w, 0, 2.6, 12)
		local body = box(x, h / 2, w / 2, h / 2, 1)
		-- worn round at the lower corners
		local edge = function(px: number, py: number): number
			local d = body(px, py)
			if py > h - 12 then
				d = math.max(d, box(x, h / 2 - 30, w / 2, h / 2 + 30, 9)(px, py))
			end
			return d + noise(py * 0.05, px * 0.03, seed) * 1.1
		end
		local s = minus(edge, cut)
		Goods.shadow(c, edge, 13, 0.55)
		c:fill(s, Goods.paper(edge, base, seed))
		-- printed over nearly all of it
		local field = box(x, h / 2 + 2, w / 2 - 14, h / 2 - 15, 7)
		c:fill(field, Goods.ink(bar, seed, 0.35))
		guilloche(c, grow(field, -5), Look.CREAM, 0.16, 9, 19, seed)
		c:fill(minus(grow(field, -4.5), grow(field, -6)), function()
			return Look.CREAM.R, Look.CREAM.G, Look.CREAM.B, 0.8
		end)
		Goods.fibres(c, edge, w + EDGE * 2, h, 40, seed)
	end)
end

-- the bus from above, engraved. Front on the right, seats where Shelf.seat says
Shelf.BUS = Vector2.new(394, 172)
function Shelf.seat(row: number, side: string): Vector2
	return Vector2.new(284 - (row - 1) * 53.5, if side == "L" then 45 else 127)
end
Shelf.WHEEL = Vector2.new(345, 47)
Shelf.DOOR = Vector2.new(334, 152)
local function busPlan(c: Canvas)
	local ink = Goods.ink(Look.INK, 4, 0.9)
	local soft = function(a: number)
		return function()
			return Look.INK.R, Look.INK.G, Look.INK.B, a
		end
	end
	local body = function(x: number, y: number): number
		-- round at the front, square at the back
		local r = if x > 200 then 46 else 16
		return box(194, 86, 184, 74, r)(x, y)
	end
	for _, w in { { 72, 1 }, { 316, 1 }, { 72, -1 }, { 316, -1 } } do
		c:fill(box(w[1], 86 + w[2] * 76, 23, 7, 4), ink)
	end
	c:fill(body, function(x, y, d)
		local k = 1 + noise(x * 0.2, y * 0.2, 2) * 0.03
		if d > -9 then
			return 0.85 * k, 0.4 * k, 0.24 * k, 0.32
		end
		return 1 * k, 0.97 * k, 0.88 * k, 0.75
	end)
	c:fill(minus(body, grow(body, -3)), ink)
	c:fill(minus(grow(body, -9), grow(body, -10.4)), ink)
	-- boards of the floor, a carpet down the middle
	c:fill(grow(body, -11), function(x, y)
		local d = math.abs(y % 9 - 4.5)
		return Look.INK.R,
			Look.INK.G,
			Look.INK.B,
			smooth(0.6, 0.2, d) * 0.2 + smooth(0.5, 0.2, math.abs(x % 71 - 35)) * 0.08
	end)
	local rug = box(163, 86, 136, 12, 2)
	c:fill(rug, function(x, y)
		local a = (x + math.abs(y - 86)) % 15
		return 0.83, 0.3, 0.22, if a < 7 then 0.62 else 0.36
	end)
	c:fill(minus(rug, grow(rug, -1.3)), ink)
	-- seats with a back
	for row = 1, 5 do
		for _, side in { "L", "R" } do
			local p = Shelf.seat(row, side)
			local s = box(p.X, p.Y, 20, 20, 7)
			c:fill(s, function(x, y)
				local hatch = smooth(0.8, 0.3, math.abs((x + y) % 5 - 2.5))
				return 0.11, 0.43, 0.45, 0.2 + hatch * 0.22
			end)
			c:fill(minus(s, grow(s, -1.8)), ink)
			c:fill(box(p.X - 19, p.Y, 4, 21, 3.5), ink)
		end
	end
	-- driver, wheel, door, windscreen
	c:fill(ring(Shelf.WHEEL.X, Shelf.WHEEL.Y, 13, 3), ink)
	c:fill(pen({ Shelf.WHEEL.X, Shelf.WHEEL.Y - 13, Shelf.WHEEL.X, Shelf.WHEEL.Y + 13 }, 2.4), ink)
	c:fill(circle(Shelf.WHEEL.X, Shelf.WHEEL.Y, 4), ink)
	c:cut(box(Shelf.DOOR.X, 156, 17, 6, 0), nil, 0.9)
	c:fill(pen({ 317, 158, 324, 146 }, 2.4), ink)
	c:fill(pen({ 351, 158, 344, 146 }, 2.4), ink)
	c:fill(pen(Canvas.curve({ 362, 44, 371, 64, 373, 86, 371, 108, 362, 128 }, 5), 2), soft(0.7))
end

-- a small coloured print on enamel. faint: only a shadow of it, for a place nobody has been to
local function print_(c: Canvas, name: string, x: number, y: number, r: number, faint: boolean)
	local ink: { [string]: Color3 } = { a = Look.NAVY, b = Look.MUSTARD, c = Look.CORAL }
	for _, p in Picto.get(name) do
		local s = Canvas.moved(function(px: number, py: number): number
			return p.shape(px / r, py / r) * r
		end, x, y)
		if p.kind == "x" then
			if not faint then
				c:cut(s)
			end
		else
			local col = ink[p.kind]
			c:fill(s, function()
				return col.R, col.G, col.B, if faint then 0.13 else 1
			end, { x - r * 1.1, y - r * 1.1, x + r * 1.1, y + r * 1.1 })
		end
	end
end
function Shelf.fill()
	-- ---------------------------------------------------- what is needed in the first minute
	-- the wet windscreen comes first of all
	paint("drop", 40, 46, 1.6, function(c)
		-- upside down in it: the light of the road below, the dark sky above
		local s = both(circle(20, 25, 14), poly({ 20, 5, 28, 18, 12, 18 }, 3))
		c:fill(s, function(x, y, d)
			local v = math.clamp((y - 8) / 32, 0, 1)
			local rim = smooth(-7, 0, d)
			local spec = smooth(16, 5, (x - 15) ^ 2 + (y - 18) ^ 2)
			local low = smooth(0.55, 1, v) * 0.6
			return 0.42 + low * 0.7 + spec,
				0.52 + low * 0.42 + spec,
				0.86 + spec,
				0.16 + rim * 0.34 + low * 0.35 + spec * 0.8
		end)
	end)
	paint("bokeh", 64, 64, 1.5, function(c)
		c:fill(circle(32, 32, 30), function(x, y, d)
			local n = noise(x * 0.1, y * 0.1, 2) * 0.1
			return 1, 1, 1, 0.55 + n + smooth(-5, -1, d) * 0.4
		end, nil, 2.5)
	end)
	paint("wiper", 30, 366, 1.2, function(c)
		c:fill(pen({ 15, 364, 15, 120 }, 5), hex("0A0C16"))
		c:fill(pen({ 14, 364, 14, 120 }, 1), hex("3C4668"))
		c:fill(pen({ 15, 8, 15, 236 }, 7), hex("06070E"))
		c:fill(pen({ 12.4, 8, 12.4, 236 }, 1.4), hex("4A5680"))
		c:fill(box(15, 122, 6, 9, 3), hex("11131F"))
	end)
	paint("dash", 640, 72, 1, function(c)
		-- the board under the windscreen, dark, with the light of two dials on it
		local s = function(x: number, y: number): number
			return 16 + ((x - 320) / 320) ^ 2 * 13 - y
		end
		c:fill(s, function(x, y, d)
			local k = noise(x * 0.01, y * 0.3, 3) * 0.02
			local glow = math.exp(-(((x - 170) / 60) ^ 2 + ((y - 40) / 26) ^ 2))
				+ math.exp(-(((x - 238) / 50) ^ 2 + ((y - 40) / 26) ^ 2))
			local lip = smooth(-5, -1, d) * 0.12
			return 0.045 + k + glow * 0.2 + lip,
				0.035 + k + glow * 0.11 + lip * 1.1,
				0.07 + k + glow * 0.03 + lip * 1.9,
				1
		end)
		for _, x in { 170, 238 } do
			c:fill(ring(x, 46, 15, 2), function()
				return 1, 0.75, 0.4, 0.8
			end)
			c:fill(pen({ x, 46, x + 7, 38 }, 1.8), hex("FFC277"))
		end
	end)
	paint("badge", 104, 112, 1.6, function(c)
		local s = box(52, 54, 41, 41, 13)
		Goods.shadow(c, s, 10, 0.55)
		c:fill(s, Goods.enamel(s, Look.BLUE, 108, 4.5))
		local line = grow(s, -10)
		c:fill(minus(line, grow(line, -1.5)), function()
			return 1, 0.95, 0.84, 0.5
		end)
		Goods.chip(c, 88.5, 82, 3.6, 2)
		Goods.chip(c, 15.4, 33, 2.2, 6)
		Goods.gloss(c, s, 52, 54, 60, 82, 1)
		-- the hole the string goes through, with a brass eye
		c:fill(circle(52, 20.5, 5.4), Goods.brass(circle(52, 20.5, 5.4), 14, 27, 2, 1.6))
		c:cut(circle(52, 20.5, 2.7))
	end)
	paint("key", 56, 60, 1.6, function(c)
		local s = both(box(28, 32, 17, 17, 7), circle(28, 13, 6.5))
		Goods.shadow(c, s, 6, 0.55)
		c:fill(s, Goods.brass(s, 8, 50, 3, 2.4))
		c:cut(circle(28, 12, 2.6))
	end)
	for _, name in Shelf.DO do
		paint("do_" .. name, 64, 64, 1.7, function(c)
			Goods.pictoEnamel(c, name, 32, 32, 28)
		end)
	end
	paint("eye", 20, 20, 2, function(c)
		-- a small brass eye the string is tied to
		c:fill(circle(10.6, 11.4, 7), function()
			return 0.05, 0.03, 0.08, 0.5
		end, nil, 4)
		c:fill(circle(10, 10, 6), Goods.brass(circle(10, 10, 6), 3, 17, 2, 2))
		c:fill(circle(10, 10, 2.2), hex("2B1A12"))
	end)
	paint("rope", 11, 22, 3, function(c)
		-- red cord, twisted; the picture repeats downwards
		c:fill(box(5.5, 11, 4.6, 40), function(x, y)
			local u = (x - 5.5) / 4.6
			local twist = math.sin((y / 11 + u * 0.32) * math.pi * 2)
			local k = (1 - u * u * 0.55 - u * 0.12) * (0.88 + twist * 0.2)
			return 0.84 * k, 0.2 * k, 0.15 * k, 1
		end)
	end)
	local ROUND: { [string]: Color3 } =
		{ round = Look.BLUE, round_red = Color3.fromHex("BC3A2C"), round_green = Color3.fromHex("2C7A5C") }
	for name, colour in ROUND do
		paint(name, 128, 134, 1.4, function(c)
			-- big round buttons for thumbs, and the bell
			local s = circle(64, 64, 53)
			Goods.shadow(c, s, 11, 0.55)
			c:fill(s, Goods.brass(s, 10, 118, 6, 5))
			local field = circle(64, 64, 45)
			c:fill(field, Goods.enamel(field, colour, 124, 0.01))
			Goods.gloss(c, field, 64, 64, 76, 96, 1)
		end)
	end
	for _, want in Shelf.WANTS do
		paint("patch_" .. want, 160, 160, 1.4, function(c)
			local col = PATCH[want]
			local cloth = rough(circle(80, 78, 70), 1.6, 9, 3)
			Goods.shadow(c, cloth, 8, 0.5)
			c:fill(cloth, Goods.felt(cloth, col.rim, 2))
			local ground = rough(circle(80, 78, 56), 0.9, 8, 5)
			c:fill(Canvas.moved(ground, 0.5, 1.5), function()
				return 0.1, 0.05, 0.12, 0.35
			end, nil, 3)
			c:fill(ground, Goods.felt(ground, col.ground, 7))
			Goods.stitch(c, Goods.around(80, 78, 51, 26, 0.6, 2), col.rim:Lerp(Color3.new(0, 0, 0), 0.25), 2)
			Goods.pictoFelt(c, want, 80, 79, 42, col)
		end)
	end
	paint("stitch", 30, 13, 2, function(c)
		-- one thick stitch in white wool, coloured by the label
		Goods.stitch(c, { { 6, 5.5, 24, 5.5 } }, Color3.new(1, 1, 1), 5)
	end)
	paint("blind", 450, 95, 1, function(c)
		-- the cloth of the roll: soft folds, bent away above and below, a little glass in front
		c:fill(function()
			return -9
		end, function(x, y)
			local v = y / 95
			local round = smooth(0.62, 1, math.abs(v - 0.5) * 2)
			local fold = noise(x * 0.012, y * 0.06, 3) * 0.16 + noise(x * 0.05, y * 0.01, 7) * 0.08
			local a = math.clamp(round * 0.75 + math.max(0, fold), 0, 0.9)
			return 0.03, 0.02, 0.06, a
		end)
		c:fill(function(x, y)
			local u = (x + (95 - y) * 0.7 - 250) / 60
			return math.abs(u) * 60 - 34
		end, function(_, y)
			return 1, 0.96, 0.88, 0.05 * (1 - y / 95)
		end)
	end)
	-- ---------------------------------------------------- depot, fork, pay
	paint("tag_up", 214, 116, 1.5, function(c)
		-- the same tag, hung by the middle of its upper edge
		local s = poly({ 40, 10, 174, 9, 200, 34, 201, 100, 13, 102, 14, 34 }, 3)
		Goods.shadow(c, s, 9, 0.5)
		c:fill(s, Goods.paper(s, hex("DDB57A"), 6, 1.2))
		Goods.fibres(c, s, 214, 116, 60, 8)
		c:fill(minus(grow(s, -5.5), grow(s, -6.8)), Goods.ink(hex("8A3B2A"), 2))
		c:fill(circle(107, 23, 9.5), Goods.ink(hex("B4472F"), 5, 0.6))
		c:cut(circle(107, 23, 4.4))
	end)
	paint("tag", 214, 116, 1.5, function(c)
		local s = poly({ 40, 18, 196, 16, 199, 90, 40, 92, 17, 72, 17, 38 }, 3)
		Goods.shadow(c, s, 9, 0.5)
		c:fill(s, Goods.paper(s, hex("DDB57A"), 6, 1.2))
		Goods.fibres(c, s, 214, 116, 60, 8)
		c:fill(minus(grow(s, -5.5), grow(s, -6.8)), Goods.ink(hex("8A3B2A"), 2))
		c:fill(circle(36, 55, 10.5), Goods.ink(hex("B4472F"), 5, 0.6))
		c:cut(circle(36, 55, 4.6))
	end)
	paint("coin", 60, 62, 1.8, function(c)
		local s = circle(30, 29, 22)
		Goods.shadow(c, s, 5, 0.5)
		c:fill(s, function(x, y, d)
			local a = Canvas.angle(y - 29, x - 30)
			local k = 0.84 + math.cos((a + 2.2) * 2) * 0.1 - (y - 29) * 0.006
			k += Goods.facing(s, x, y) * math.exp(-((d + 1.6) / 1.4) ^ 2) * 0.5
			k -= math.exp(-((d + 5) / 0.8) ^ 2) * 0.24
			return 1.06 * k, 0.78 * k, 0.34 * k, 1
		end)
		local e = star(30, 29.6, 12, 5.4, 5)
		c:fill(Canvas.moved(e, 0.5, 1.1), function()
			return 0.45, 0.26, 0.08, 0.6
		end)
		c:fill(e, function(_, y)
			local k = 1 - (y - 29) * 0.012
			return 1.05 * k, 0.83 * k, 0.42 * k, 1
		end)
	end)
	ticket("fare", 236, 104, Look.PAPER, Look.CORAL, hex("E08A5C"), 2)
	ticket("fare_home", 236, 104, hex("EFE8C9"), hex("2C6E57"), hex("7DB08C"), 5)
	paint("one", 60, 60, 1.8, function(c)
		-- somebody, printed
		Goods.pictoInk(c, "one", 30, 30, 25, Look.CORAL, 0.8)
	end)
	ticket("pay", 132, 64, Look.PAPER, Look.TEAL, hex("6FB0A8"), 3)
	paint("pay_gold", 156, 92, 1.5, function(c)
		local s = biteTicket(78, 42, 66, 32, 9)
		Goods.shadow(c, s, 9, 0.55)
		c:fill(s, Goods.brass(s, 8, 76, 9, 2))
		c:fill(minus(grow(s, -6), grow(s, -7.4)), hex("8A4B1C"))
	end)
	paint("pin", 40, 44, 1.8, function(c)
		local s = circle(19, 17, 10)
		Goods.shadow(c, circle(21, 22, 9), 6, 0.6)
		c:fill(s, function(x, y)
			local dx, dy = (x - 19) / 10, (y - 17) / 10
			local z = math.sqrt(math.max(0, 1 - dx * dx - dy * dy))
			local k = 0.4 + 0.6 * math.max(0, -dx * 0.35 - dy * 0.6 + z * 0.7)
			local spec = smooth(0.08, 0.02, (dx + 0.32) ^ 2 + (dy + 0.4) ^ 2)
			return 0.87 * k + spec, 0.26 * k + spec * 0.85, 0.2 * k + spec * 0.8, 1
		end)
	end)
	for _, id in Shelf.PARTS do
		local colour = Shelf.PAINT[id]
		for i = 1, 2 do
			-- twice, a little different: the drawing breathes
			paint("chalk_" .. id .. i, 200, 200, 1.1, function(c)
				Goods.pictoChalk(c, id, 100 + i * 0.8, 100, 92, colour)
			end)
		end
	end
	-- ---------------------------------------------------- the machine
	paint("machine", 642, 184, 1.4, function(c)
		local body = function(x: number, y: number): number
			return box(321, 60, 287, 86, 30)(x, y)
		end
		local lip = box(321, 146, 305, 13, 9)
		Goods.shadow(c, both(body, lip), 16, 0.6)
		c:fill(body, Goods.enamel(body, Look.TEAL, 170, 0.01))
		c:fill(minus(body, grow(body, -6)), Goods.brass(body, -20, 150, 2, 3))
		Goods.gloss(c, grow(body, -5), 321, 66, 470, 150, 0.8)
		-- a brass frame with the numbers behind it
		local frame = box(321, 78, 122, 43, 14)
		Goods.shadow(c, frame, 7, 0.6)
		c:fill(frame, Goods.brass(frame, 34, 122, 4, 4))
		local window = box(321, 78, 106, 29, 6)
		c:fill(grow(window, 2), hex("4A2C18"))
		c:fill(window, hex("15111C"))
		for _, x in { 213, 429 } do
			Goods.screw(c, x - (if x < 321 then 7 else -7), 78, 5.5, x)
		end
		for _, x in { 58, 584 } do
			Goods.screw(c, x, 40, 7, x * 1.7)
			Goods.screw(c, x, 112, 7, x * 0.9)
		end
		-- a small star on both sides
		for _, x in { 128, 514 } do
			c:fill(star(x, 77, 15, 6.6, 5), function()
				return 0.96, 0.72, 0.3, 0.95
			end)
		end
		Goods.chip(c, 48, 80, 4, 3)
		Goods.chip(c, 548, 24, 3, 5)
		-- the mouth: teeth to tear the paper on
		c:fill(lip, Goods.brass(lip, 130, 162, 8, 3.4))
		c:fill(box(321, 150, 297, 3.6, 3), hex("20130E"))
		c:fill(function(x, y)
			local t = math.abs(x % 9 - 4.5)
			return math.max(math.abs(x - 321) - 295, y - 161 + t * 0.9, 155 - y)
		end, function(_, y)
			local k = 1.1 - (y - 155) * 0.07
			return 0.95 * k, 0.76 * k, 0.45 * k, 1
		end)
	end)
	paint("crank", 116, 116, 1.4, function(c)
		-- turns around its middle; the knob is at the top
		local arm = both(pen({ 58, 58, 58, 20 }, 13), circle(58, 58, 15))
		Goods.shadow(c, arm, 7, 0.5)
		c:fill(arm, Goods.brass(arm, 10, 76, 5, 3))
		Goods.screw(c, 58, 58, 6, 30)
		local knob = circle(58, 20, 14)
		Goods.shadow(c, knob, 6, 0.55)
		c:fill(knob, function(x, y)
			local dx, dy = (x - 58) / 14, (y - 20) / 14
			local z = math.sqrt(math.max(0, 1 - dx * dx - dy * dy))
			local k = 0.42 + 0.62 * math.max(0, -dx * 0.35 - dy * 0.55 + z * 0.75)
			local spec = smooth(0.09, 0.02, (dx + 0.3) ^ 2 + (dy + 0.36) ^ 2) * 0.8
			return 0.85 * k + spec, 0.27 * k + spec, 0.2 * k + spec, 1
		end)
	end)
	paint("drum", 8, 64, 1, function(c)
		-- the round of a number wheel: dark above and below
		c:fill(box(4, 32, 9, 40), function(_, y)
			local t = math.abs(y / 64 - 0.46) * 2
			return 0.03, 0.02, 0.06, smooth(0.25, 1.02, t) * 0.92
		end)
	end)
	-- ---------------------------------------------------- the long ticket
	long("long", Look.PAPER, hex("D9A779"), false, 3)
	stub("stub", Look.PAPER, Look.CORAL, 3)
	paint("bus", Shelf.BUS.X, Shelf.BUS.Y, 1.8, busPlan)
	for _, kind in Shelf.KINDS do
		paint("home_" .. kind, 52, 52, 2.2, function(c)
			-- a round rubber stamp: the ring and the face, in white, coloured by the label
			c:fill(circle(26, 26, 22), function()
				return 1, 1, 1, 0.17
			end)
			c:fill(ring(26, 26, 23, 2), Color3.new(1, 1, 1))
			Goods.pictoInk(c, kind, 26, 26, 17.5, Color3.new(1, 1, 1), 0.9)
		end)
	end
	paint("stamp", 236, 236, 1.3, function(c)
		-- what the big stamp leaves behind. White, coloured by the label
		local white = Color3.new(1, 1, 1)
		c:fill(ring(118, 118, 100, 10), white)
		c:fill(ring(118, 118, 87, 3), white)
		for i = 0, 1 do
			for k = -1, 1 do
				local a = math.rad(90 + i * 180 + k * 21)
				c:fill(star(118 + math.cos(a) * 74, 118 + math.sin(a) * 74, 10, 4.4, 5), white)
			end
		end
		c:each(function(x, y, r, g, b, a)
			local miss = smooth(0.12, 0.5, fbm(x * 0.05, y * 0.05, 8, 4) + noise(x * 0.8, y * 0.8, 3) * 0.3)
			return r, g, b, a * (0.95 - miss * 0.72)
		end)
	end)
	paint("stamper", 220, 300, 1.2, function(c)
		-- the stamp itself, seen from the front: a wooden handle on a rubber foot
		local foot = box(110, 262, 96, 17, 7)
		local handle = both(box(110, 226, 78, 20, 10), box(110, 150, 21, 70, 12), oval(110, 62, 46, 40))
		Goods.shadow(c, both(foot, handle), 16, 0.5)
		c:fill(foot, function(x, y)
			local k = 1.1 - (y - 246) * 0.02 + noise(x * 0.3, y * 0.3, 1) * 0.05
			return 0.62 * k, 0.17 * k, 0.15 * k, 1
		end)
		local grain = Goods.wood(hex("B9713C"), 4)
		c:fill(handle, function(x, y, d)
			local r, g, b = grain(y, x, d)
			local half = if y < 104 then 46 elseif y < 208 then 21 else 78
			local u = (x - 110) / half
			local k = 1.06 - u * u * 0.42 - u * 0.14 + math.exp(-((u + 0.42) / 0.13) ^ 2) * 0.3
			if y > 100 and y < 112 then
				k *= 0.78
			end
			return r * k, g * k, b * k, 1
		end)
		local collar = box(110, 205, 30, 6, 3)
		c:fill(collar, Goods.brass(collar, 198, 212, 2, 2))
	end)
	paint("strand", 24, 10, 3, function(c)
		-- a short piece of twisted black wool thread
		local s = pen({ 5, 5, 19, 5 }, 7)
		c:fill(s, function(x, y, d)
			local twist = math.sin((x * 0.9 + (y - 5) * 1.1) * 1.75)
			local k = 0.07 + smooth(0.2, 1, twist) * 0.07 + math.max(0, 5 - y) * 0.025 - smooth(-1.4, 0, d) * 0.05
			return k * 1.05, k * 0.92, k * 1.3, 1
		end)
	end)
	paint("hole", 34, 34, 1.8, function(c)
		-- punched out: you look through the paper into the dark, its cut edge catches the light below
		c:fill(circle(17, 17.8, 12.6), function()
			return 1, 0.97, 0.88, 0.9
		end)
		c:fill(circle(17, 17, 12), function(x, y)
			local d = math.sqrt((x - 17) ^ 2 + (y - 17) ^ 2)
			local k = smooth(12.4, 6, d + (17 - y) * 0.3)
			return 0.1 + k * 0.06, 0.06 + k * 0.05, 0.12 + k * 0.1, 0.96
		end)
	end)
	paint("knit", 96, 96, 1.34, function(c)
		-- wool for the gloves: nearly white, so the painted colours stay. Repeats without a seam
		c:fill(function()
			return -9
		end, function(x, y)
			local u = (x / 12) % 1
			local side = math.abs(u - 0.5)
			local v = y / 9.6 - side * 1.3
			local loop = 0.5 + 0.5 * math.cos(v * 2 * math.pi)
			local gap = smooth(0.4, 0.5, side) + smooth(0.09, 0, side) * 0.7
			local k = 0.8 + loop * 0.2 - gap * 0.2 + noise(x * 0.9, y * 0.9, 4) * 0.03
			return k, k, k * 0.99, 1
		end)
	end)
	paint("speck", 256, 256, 1, function(c)
		-- paper that shows through the print
		local wrap = 256
		c:fill(function()
			return -9
		end, function(x, y)
			local n = noise(x * 0.72, y * 0.72, 3) + noise(x * 1.9, y * 1.9, 8) * 0.5
			local patchy = noise(x / wrap * 4, y / wrap * 4, 5) + 0.35
			return 1, 1, 1, smooth(0.36, 0.62, n * (0.7 + patchy)) * 0.62
		end)
	end)
	long("long_best", hex("F7D27C"), hex("E08A2C"), true, 5)
	stub("stub_best", hex("F7D27C"), hex("B8322A"), 5)
	long("long_lost", hex("AEB4C4"), hex("6D7898"), false, 7)
	stub("stub_lost", hex("AEB4C4"), hex("2A3157"), 7)
	paint("flood", 520, 330, 1, function(c)
		-- ink that ran out from the wheel over the whole front of the bus. Middle = the wheel
		local function blot(x: number, y: number): number
			local dx, dy = x - 350, y - 118
			local a = Canvas.angle(dy, dx)
			local r = math.sqrt(dx * dx + dy * dy * 1.25)
			local u, v = math.cos(a), math.sin(a)
			-- hair, not water: this is somebody
			local hair = math.abs((a / math.pi * 17 + noise(u * 2, v * 2, 6) * 2.5) % 1 - 0.5) * 2
			local reach = 66 + noise(u * 1.3, v * 1.3, 4) * 26 + hair * (13 + noise(a * 3, 2, 8) * 14)
			return (r - reach) * 0.7
		end
		local drops = both(
			pen(Canvas.curve({ 322, 170, 320, 214, 323, 262 }, 5), 7),
			circle(323, 266, 6.6),
			pen(Canvas.curve({ 372, 160, 374, 196, 372, 226 }, 5), 5),
			circle(372, 229, 5),
			circle(238, 150, 4.4),
			circle(252, 204, 3)
		)
		local all = both(blot, drops)
		c:fill(all, function()
			return 0.18, 0.16, 0.36, 0.32
		end, nil, 16)
		c:fill(all, function(x, y, d)
			local k = smooth(0, -9, d)
			local rim = math.exp(-((d + 2) / 2) ^ 2) * 0.05
			return 0.075 + rim,
				0.055 + rim,
				0.13 + rim * 2,
				0.9 + k * 0.1 - smooth(0.3, 0.7, fbm(x * 0.05, y * 0.05, 4, 3)) * 0.08
		end)
	end)
	-- ---------------------------------------------------- cards on the wall
	paint("photo", 196, 224, 1.2, function(c)
		-- a card with a wavy edge; the picture itself is laid into its window
		local s = function(x: number, y: number): number
			local d = box(98, 106, 82, 92, 2)(x, y)
			return d + math.abs(math.sin((x + y) * 0.42)) * 1.8
		end
		Goods.shadow(c, s, 9, 0.55)
		c:fill(s, Goods.paper(s, hex("F6EBD2"), 12, 1.3))
		c:fill(box(98, 94, 69, 66, 1), hex("6A5140"))
	end)
	paint("plate", 340, 108, 1.6, function(c)
		-- the button: thick coral enamel in a brass frame, a screw at each end
		local s = Canvas.minus(
			box(170, 50, 158, 40, 17),
			both(circle(12, 10, 12), circle(328, 10, 12), circle(12, 90, 12), circle(328, 90, 12))
		)
		Goods.shadow(c, s, 13, 0.72)
		c:fill(s, Goods.brass(s, 10, 90, 3, 4))
		local field = Canvas.minus(
			box(170, 50, 146, 28.5, 10),
			both(circle(20, 18, 12), circle(320, 18, 12), circle(20, 82, 12), circle(320, 82, 12))
		)
		-- it lies a little deeper than the frame
		c:fill(grow(field, 2.4), function(_, y)
			return 0.2, 0.09, 0.05, 0.7 - (y - 20) / 60 * 0.4
		end)
		c:fill(field, function(x, y, d)
			local v = (y - 21) / 58
			local k = 1.02 - v * 0.42 + noise(x * 0.03, y * 0.03, 8) * 0.06
			local f = Goods.facing(field, x, y)
			local roll = math.exp(-((d + 3) / 2.4) ^ 2) * f
			return 0.86 * k + roll * 0.26, 0.2 * k + roll * 0.24, 0.13 * k + roll * 0.2, 1
		end)
		c:fill(minus(grow(field, -5), grow(field, -6.4)), function()
			return 1, 0.9, 0.72, 0.55
		end)
		-- the lamp above mirrored in the glass
		c:fill(Canvas.within(grow(field, -7.4), box(170, 33, 150, 9.5, 9)), function(_, y)
			return 1, 0.86, 0.74, 0.2 - (y - 24) / 20 * 0.13
		end)
	end)
	paint("card", 520, 440, 1.2, function(c)
		-- the timetable that carries the settings
		local s = box(260, 212, 244, 196, 6)
		Goods.shadow(c, s, 16, 0.6)
		c:fill(s, Goods.paper(s, Look.PAPER, 21, 1.2))
		guilloche(c, grow(s, -20), hex("D9A779"), 0.16, 12, 31, 4)
		Goods.fibres(c, s, 520, 440, 220, 5)
		c:fill(minus(grow(s, -11), grow(s, -13.4)), Goods.ink(Look.TEAL, 3))
		c:fill(minus(grow(s, -16), grow(s, -17)), Goods.ink(Look.TEAL, 4))
		for _, x in { 34, 486 } do
			Goods.screw(c, x, 34, 6.5, x)
			Goods.screw(c, x, 390, 6.5, x * 2)
		end
	end)
	paint("rail", 260, 40, 1.4, function(c)
		local s = box(130, 19, 120, 7, 7)
		c:fill(grow(s, 1.6), function()
			return 1, 0.98, 0.9, 0.7
		end)
		c:fill(s, function(_, y)
			local k = 0.75 + smooth(12, 24, y) * 0.5
			return 0.2 * k, 0.13 * k, 0.17 * k, 1
		end)
		for i = 0, 10 do
			c:fill(
				pen({ 14 + i * 23.2, 31, 14 + i * 23.2, if i % 5 == 0 then 38 else 35 }, 1.6),
				Goods.ink(Look.INK, 2)
			)
		end
	end)
	paint("rail_short", 140, 40, 1.4, function(c)
		local s = box(70, 19, 60, 10, 10)
		c:fill(grow(s, 1.6), function()
			return 1, 0.98, 0.9, 0.7
		end)
		c:fill(s, function(x, y)
			-- the far end is green: on
			local k = 0.75 + smooth(9, 26, y) * 0.5
			local g = smooth(60, 90, x)
			return (0.2 + g * 0.05) * k, (0.13 + g * 0.35) * k, (0.17 + g * 0.2) * k, 1
		end)
	end)
	for _, name in { "sound", "mouse", "calm" } do
		paint("sign_" .. name, 82, 87, 1.5, function(c)
			local s = box(41, 40, 32, 32, 10)
			Goods.shadow(c, s, 7, 0.5)
			c:fill(s, Goods.enamel(s, Look.TEAL, 80, 3.4))
			Goods.gloss(c, s, 41, 40, 46, 64, 0.9)
			local over = Canvas.new(82, 87, 1.5)
			Goods.pictoEnamel(over, name, 41, 41, 22)
			c:lay(over)
		end)
	end
	paint("cog", 60, 63, 1.6, function(c)
		local teeth: { Shape } = { circle(30, 29, 17) }
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			table.insert(
				teeth,
				pen({ 30 + math.cos(a) * 14, 29 + math.sin(a) * 14, 30 + math.cos(a) * 20, 29 + math.sin(a) * 20 }, 7)
			)
		end
		local s = minus(both(table.unpack(teeth)), circle(30, 29, 6.4))
		Goods.shadow(c, s, 7, 0.55)
		c:fill(s, Goods.brass(s, 6, 52, 6, 2.6))
	end)
	paint("map", 280, 420, 1.3, function(c)
		-- white enamel, a blue rim, the coast, and the line with its twenty holes for lamps
		local s = box(140, 210, 139, 209, 10)
		c:fill(s, Goods.enamel(s, hex("F1E6CC"), 420, 0.01))
		local rim = minus(s, grow(s, -13))
		c:fill(rim, Goods.enamel(rim, Look.BLUE, 420, 0.01))
		c:fill(minus(grow(s, -16), grow(s, -17.4)), Look.BLUE)
		local inner = grow(s, -18)
		local coast = function(x: number, y: number): number
			return math.max(inner(x, y), 196 + math.sin(y * 0.024) * 30 + noise(y * 0.03, 2, 1) * 26 - x)
		end
		c:fill(coast, function(_, y, d)
			local wave = smooth(1.6, 0.6, math.abs((d + math.sin(y * 0.12) * 2) % 13 - 6.5))
			return 0.46 + wave * 0.2, 0.72 + wave * 0.12, 0.76 + wave * 0.08, 1
		end)
		for i = 0, 5 do
			local hx, hy = 40 + (i * 71 % 150), 70 + i * 58
			c:fill(function(x, y)
				return math.max(math.sqrt((x - hx) ^ 2 + ((y - hy) * 1.25) ^ 2) - 25 - i % 3 * 6, y - hy, inner(x, y))
			end, function(_, y)
				return 0.66, 0.76, 0.56, 0.55 - (hy - y) * 0.004
			end)
		end
		local line = {}
		for _, p in Shelf.LINE do
			table.insert(line, p.X)
			table.insert(line, p.Y)
		end
		local soft = Canvas.curve(line, 7)
		c:fill(pen(soft, 13), hex("FFF7E4"))
		c:fill(pen(soft, 8), Look.CORAL)
		for _, p in Shelf.LINE do
			c:fill(circle(p.X, p.Y, 12), Look.INK, { p.X - 14, p.Y - 14, p.X + 14, p.Y + 14 })
			c:fill(
				circle(p.X, p.Y, 10.4),
				Goods.brass(circle(p.X, p.Y, 10.4), p.Y - 11, p.Y + 11, 2, 1.8),
				{ p.X - 14, p.Y - 14, p.X + 14, p.Y + 14 }
			)
		end
		for i, p in Shelf.LINE do
			print_(c, "place_" .. i, p.X, p.Y - 28, 15, true)
		end
		Goods.gloss(c, s, 140, 210, 260, 420, 0.55)
		Goods.chip(c, 268, 330, 6, 3)
		Goods.chip(c, 10, 120, 4, 8)
		Goods.chip(c, 226, 409, 5, 5)
		for _, p in { { 20, 20 }, { 260, 20 }, { 20, 400 }, { 260, 400 } } do
			Goods.screw(c, p[1], p[2], 6, p[1] + p[2])
		end
	end)
	for i = 1, 20 do
		paint("place_" .. i, 40, 40, 2.6, function(c)
			print_(c, "place_" .. i, 20, 20, 17, false)
		end)
	end
	for _, on in { true, false } do
		paint(if on then "bulb_on" else "bulb_off", 20, 20, 2.4, function(c)
			c:fill(circle(10, 10, 7), function(x, y)
				local d = math.sqrt((x - 10) ^ 2 + (y - 10) ^ 2) / 7
				local spec = smooth(3, 0.6, (x - 7.6) ^ 2 + (y - 7) ^ 2)
				if on then
					return 1, 0.93 - d * 0.35 + spec, 0.62 - d * 0.42 + spec, 1
				end
				local k = 0.3 + (1 - d) * 0.12
				return k + spec * 0.6, k * 0.96 + spec * 0.6, k * 1.1 + spec * 0.6, 1
			end)
		end)
	end
	paint("knob", 60, 64, 1.6, function(c)
		local s = circle(30, 29, 20)
		Goods.shadow(c, s, 9, 0.6)
		c:fill(s, Goods.brass(s, 8, 50, 7, 3))
		local top = circle(30, 29, 11)
		c:fill(top, function(x, y)
			local a = Canvas.angle(y - 29, x - 30)
			local k = 0.86 + math.cos((a - 0.8) * 2) * 0.2
			return 0.98 * k, 0.75 * k, 0.4 * k, 1
		end)
	end)
	paint("dot", 32, 32, 2, function(c)
		c:fill(circle(16, 16, 15), function(x, y)
			local d = math.sqrt((x - 16) ^ 2 + (y - 16) ^ 2) / 15
			return 1, 1, 1, (1 - d) ^ 2
		end)
	end)
	paint("glint", 128, 128, 1, function(c)
		c:fill(function()
			return -9
		end, function(x, y)
			local u = (x + (y - 64) * 0.5 - 64) / 26
			return 1, 0.97, 0.85, math.exp(-u * u) * 0.85
		end)
	end)
end

Shelf.ticket, Shelf.pictos, Shelf.within = biteTicket, Picto, within
return Shelf
