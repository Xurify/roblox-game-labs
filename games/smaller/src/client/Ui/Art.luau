--!strict
--!native
--!optimize 2
-- Every painted piece of the interface: out of a sewing drawer. Still no Roblox in here, only pictures in memory.
--   Art.pieces[name](Draw) -> Canvas          bash lab/art.sh paints all of them to look at
local Art = {}
Art.hex = {
	cream = 0xF4E7C9,
	cotton = 0xFBF5E8,
	kraft = 0xD9B27C,
	ink = 0x36201D,
	red = 0xB9382A,
	night = 0x1D3444,
	teal = 0x2E6E6C,
	gold = 0xE7AE45,
	brass = 0xC99A4B,
	string = 0xE9DCC0,
}
Art.title = "" -- set by Paper, printed on the label and in the postmark
local D: typeof(require(script.Parent.Draw)) = nil :: any -- set by paint
local G: any = nil
local C = {} :: { [string]: { number } }

-- ------------------------------------------------------------ small drawings, 100 x 100, one ink and one colour
type Stroke = { number }
local pi = math.pi
local function arc(cx: number, cy: number, r: number, a: number, b: number, ry: number?): { number }
	local out = {}
	for i = 0, 14 do
		local t = a + (b - a) * i / 14
		table.insert(out, cx + math.cos(t) * r)
		table.insert(out, cy + math.sin(t) * (ry or r))
	end
	return out
end
Art.icons = {
	drawers = {
		fill = { { 16, 50, 84, 50, 84, 70, 16, 70 } },
		line = {
			{ 20, 16, 80, 16, 80, 90, 20, 90, 20, 16 },
			{ 20, 40, 80, 40 },
			{ 14, 48, 86, 48, 86, 70, 14, 70, 14, 48 },
			{ 44, 28, 56, 28 },
			{ 42, 59, 58, 59 },
			{ 44, 80, 56, 80 },
		},
	},
	ruler = {
		fill = { { 12, 66, 72, 14, 88, 32, 28, 84 } },
		line = {
			{ 12, 66, 72, 14, 88, 32, 28, 84, 12, 66 },
			{ 24, 56, 31, 64 },
			{ 36, 45, 46, 57 },
			{ 48, 35, 55, 43 },
			{ 60, 25, 70, 37 },
		},
	},
	wagon = {
		fill = { { 14, 40, 86, 40, 80, 66, 20, 66 } },
		line = {
			{ 12, 38, 88, 38, 81, 66, 19, 66, 12, 38 },
			{ 50, 38, 50, 66 },
			{ 81, 60, 94, 60 },
			arc(32, 76, 10, 0, 2 * pi),
			arc(68, 76, 10, 0, 2 * pi),
		},
	},
	points = {
		fill = { arc(70, 24, 11, 0, 2 * pi) },
		line = {
			arc(70, 24, 11, 0, 2 * pi),
			{ 64, 34, 46, 70 },
			{ 26, 70, 68, 70, 74, 88, 20, 88, 26, 70 },
			arc(40, 46, 20, pi * 1.05, pi * 1.5),
			{ 13, 34, 20, 48, 30, 38 },
		},
	},
	biscuit = {
		fill = { arc(50, 52, 34, 0, 2 * pi) },
		line = {
			arc(50, 52, 36, -0.2, pi * 1.62),
			{ 85, 45, 74, 44, 72, 34, 62, 32, 63, 20 },
			{ 36, 40, 37, 41 },
			{ 54, 50, 55, 51 },
			{ 34, 62, 35, 63 },
			{ 62, 68, 63, 69 },
			{ 80, 20, 81, 21 },
			{ 90, 32, 91, 33 },
		},
	},
	cup = {
		fill = { { 18, 42, 70, 42, 64, 74, 52, 82, 36, 82, 24, 74 } },
		line = {
			{ 16, 40, 72, 40, 66, 72, 54, 82, 34, 82, 22, 72, 16, 40 },
			arc(74, 54, 13, -pi * 0.5, pi * 0.62),
			{ 34, 28, 38, 22, 34, 15, 38, 8 },
			{ 52, 28, 56, 22, 52, 15, 56, 8 },
			{ 16, 91, 74, 91 },
		},
	},
	cat = {
		fill = {
			arc(50, 66, 20, 0, 2 * pi, 17),
			arc(24, 44, 9, 0, 2 * pi, 12),
			arc(41, 28, 9, 0, 2 * pi, 12),
			arc(60, 28, 9, 0, 2 * pi, 12),
			arc(77, 44, 9, 0, 2 * pi, 12),
		},
		line = {},
	},
	door = {
		fill = { { 28, 90, 28, 44, 34, 28, 50, 20, 66, 28, 72, 44, 72, 90 } },
		line = {
			{ 26, 90, 26, 44, 33, 27, 50, 18, 67, 27, 74, 44, 74, 90 },
			{ 14, 91, 86, 91 },
			{ 62, 58, 63, 59 },
		},
	},
	hand = {
		fill = { { 34, 52, 72, 48, 74, 72, 62, 88, 42, 88, 30, 70 } },
		line = {
			{ 34, 54, 34, 24, 40, 19, 45, 24, 46, 48 },
			{ 46, 44, 48, 16, 54, 12, 59, 17, 58, 46 },
			{ 58, 44, 61, 24, 67, 21, 71, 26, 69, 50 },
			{ 69, 48, 73, 38, 79, 37, 81, 43, 77, 68, 66, 88, 42, 88, 28, 68, 16, 54, 19, 47, 26, 48, 35, 58 },
		},
	},
	jump = {
		fill = { arc(58, 20, 9, 0, 2 * pi) },
		line = {
			arc(58, 20, 9, 0, 2 * pi),
			{ 55, 32, 46, 54, 62, 64, 56, 82 },
			{ 46, 54, 32, 64, 20, 58 },
			{ 53, 38, 38, 42, 28, 30 },
			{ 54, 38, 68, 46, 80, 36 },
			{ 28, 92, 72, 92 },
		},
	},
	put = {
		fill = { { 30, 54, 70, 54, 70, 84, 30, 84 } },
		line = {
			{ 30, 54, 70, 54, 70, 84, 30, 84, 30, 54 },
			{ 50, 10, 50, 40 },
			{ 38, 30, 50, 42, 62, 30 },
			{ 16, 92, 84, 92 },
		},
	},
	basket = {
		fill = { { 14, 48, 86, 48, 78, 82, 22, 82 } },
		line = {
			{ 12, 46, 88, 46, 79, 84, 21, 84, 12, 46 },
			arc(50, 46, 28, pi, 2 * pi, 30),
			{ 34, 48, 37, 82 },
			{ 50, 48, 50, 82 },
			{ 66, 48, 63, 82 },
			{ 17, 64, 83, 64 },
		},
	},
	friend = {
		fill = { { 30, 90, 32, 60, 42, 50, 58, 50, 68, 60, 70, 90 } },
		line = {
			arc(50, 30, 15, 0, 2 * pi),
			{ 28, 90, 31, 60, 41, 50, 59, 50, 69, 60, 72, 90 },
		},
	},
} :: { [string]: { fill: { Stroke }, line: { Stroke } } }

-- draws one of them, x0 y0 = upper left corner
local function icon(c: any, name: string, x0: number, y0: number, size: number, ink: any, colour: any, thick: number?)
	local it = Art.icons[name]
	local k = size / 100
	local w = (thick or 6.4) * k
	local function to(p: { number }, off: number): { number }
		local out = table.create(#p, 0)
		for i = 1, #p, 2 do
			out[i] = x0 + p[i] * k + off
			out[i + 1] = y0 + p[i + 1] * k + off
		end
		return out
	end
	local box = { x0 - 3, y0 - 3, x0 + size + 3, y0 + size + 3 }
	for i, p in it.fill do
		D.fill(c, D.poly(to(p, 2.2 * k)), D.ink(colour, i + 3, 0.92), 1.2, box)
	end
	for i, p in it.line do
		D.fill(c, D.rough(D.line(to(p, 0), w), 0.35, 5, i), D.ink(ink, i, 0.97), 1.1, box)
	end
end

local function set(draw: any)
	D = draw
	for n: string, h: number in Art.hex :: { [string]: number } do
		C[n] = D.hex(h)
	end
end

-- a metal ring in a hole: the eye a string goes through
local function eye(c: any, x: number, y: number, r: number)
	local box = { x - r * 2, y - r * 2, x + r * 2, y + r * 2 }
	local ring = D.circle(x, y, r)
	D.fill(c, D.shift(ring, 1.5, 2.5), D.flat({ 0.1, 0.04, 0.03 }, 0.35), 5, box)
	D.fill(c, ring, function(px, py)
		local k = 0.62 + 0.42 * math.cos(math.atan2(py - y, px - x) * 2 + 2.2)
		return C.brass[1] * k + 0.1 * k, C.brass[2] * k + 0.08 * k, C.brass[3] * k, 1
	end, 1, box)
	D.edge(c, ring, r * 0.35, 0.7, box)
	D.fill(c, D.circle(x, y, r * 0.52), D.flat({ 0.12, 0.06, 0.05 }), 1, box)
end

local function tall(w: number, h: number, paper: string, seed: number)
	local c = D.new(w, h)
	local x0, y0, x1, y1, k = 8, 6, w - 12, h - 16, w * 0.17
	local s = D.rough(D.poly({ x0 + k, y0, x1 - k, y0, x1, y0 + k, x1, y1, x0, y1, x0, y0 + k }), 0.8, 26, seed)
	D.fill(c, s, D.paper(C[paper], seed, 0.9), 1)
	D.edge(c, s, 3, 0.5)
	D.shadow(c, s, 2, 3, 2, 0.35)
	D.shadow(c, s, 4, 8, 7, 0.4)
	return c, s
end

local function wide(w: number, h: number, paper: string, seed: number)
	local c = D.new(w, h)
	local x0, y0, x1, y1, k = 8, 6, w - 12, h - 16, h * 0.24
	local s = D.rough(D.poly({ x0 + k, y0, x1, y0, x1, y1, x0 + k, y1, x0, y1 - k, x0, y0 + k }), 0.8, 26, seed)
	D.fill(c, s, D.paper(C[paper], seed, 0.9), 1)
	D.edge(c, s, 3, 0.5)
	D.shadow(c, s, 2, 3, 2, 0.35)
	D.shadow(c, s, 4, 8, 7, 0.4)
	return c, s
end

local function stampOf(w: number, h: number): any
	local c = D.new(w, h)
	local x0, y0, x1, y1 = 7, 5, w - 9, h - 11
	local s = D.rect(x0, y0, x1, y1)
	local holes: { any } = {}
	local n, m = (w - 16) // 9.3, (h - 16) // 9.3
	for i = 0, n do
		local x = x0 + i * (x1 - x0) / n
		table.insert(holes, D.circle(x, y0, 2.8))
		table.insert(holes, D.circle(x, y1, 2.8))
	end
	for i = 0, m do
		local y = y0 + i * (y1 - y0) / m
		table.insert(holes, D.circle(x0, y, 2.8))
		table.insert(holes, D.circle(x1, y, 2.8))
	end
	local cut = D.any(table.unpack(holes))
	local cutout = D.cut(s, cut)
	D.fill(c, cutout, D.paper(C.cotton, 8, 0.3), 1)
	D.fill(c, D.ring(D.rect(x0 + 7, y0 + 7, x1 - 7, y1 - 7, 2), 2.6), D.ink(C.red, 3, 0.97), 1.2)
	D.shadow(c, cutout, 1.5, 3, 2.4, 0.5)
	return c
end

local function glow(c: any, x: number, y: number, r: number, colour: any, strong: number)
	D.fill(c, D.circle(x, y, r), function(px, py)
		local d = math.sqrt((px - x) ^ 2 + (py - y) ^ 2) / r
		return colour[1], colour[2], colour[3], strong * (1 - d) ^ 2
	end, 1, { x - r, y - r, x + r, y + r })
end

-- ------------------------------------------------------------ the label of the matchbox, 1000 x 640
local function label(): any
	local w, h = 1000, 640
	local c = D.new(w, h)
	local all = D.rect(0, 0, w, h)
	-- paper only where the night will not cover it
	for _, b in { { 0, 0, w, 70 }, { 0, h - 70, w, h }, { 0, 70, 70, h - 70 }, { w - 70, 70, w, h - 70 } } do
		D.fill(c, D.rect(b[1], b[2], b[3], b[4]), function(x, y)
			local r, g, bl = D.paper(C.cream, 3, 1)(x, y, -math.min(x, y, w - x, h - y))
			return r, g, bl, 1
		end, 0.01, b)
	end
	local ink, red, night, gold = C.ink, C.red, C.night, C.gold
	-- frames
	D.fill(c, D.cut(D.rect(20, 20, w - 20, h - 20, 10), D.rect(44, 44, w - 44, h - 44, 4)), D.ink(red, 5), 1.2)
	D.fill(c, D.ring(D.rect(53, 53, w - 53, h - 53, 3), 3), D.ink(ink, 6), 1.2)
	local x0, y0, x1, y1 = 64, 64, w - 64, h - 64
	local picture = D.rect(x0, y0, x1, y1)
	local function within(s: any): any
		return D.both(s, picture)
	end
	-- the night, lighter towards the houses, in fine printed lines
	D.fill(c, picture, function(x, y)
		local k = (y - y0) / (y1 - y0)
		local n = 1
		local far = math.sqrt((x - 500) ^ 2 + ((y - 520) * 1.25) ^ 2) / 430
		local warm = math.clamp(1 - far, 0, 1)
		local lines = (if (y + 2 * math.sin(x * 0.012)) % 9 < 4 then 1 else 0) * warm ^ 0.7 * 1.5
		local ink_ = 1 + 0.12 * math.noise(x / 11, y / 11, 8) + 0.05 * math.noise(x / 60, y / 60, 3)
		local r, g, b =
			night[1] * (0.8 + k * 0.4) * ink_, night[2] * (0.8 + k * 0.4) * ink_, night[3] * (0.8 + k * 0.3) * ink_
		return r + (0.86 - r) * lines * 0.42, g + (0.46 - g) * lines * 0.42, b + (0.24 - b) * lines * 0.42, n
	end, 1.2)
	for i = 1, 46 do
		local x, y = x0 + 20 + D.speck(i, 3, 1) * (x1 - x0 - 40), y0 + 14 + D.speck(i, 9, 2) * 300
		local r = 1.4 + D.speck(i, 5, 4) * 2.2
		D.fill(c, D.circle(x, y, r), D.ink(C.cream, i, 0.9), 1.2, { x - 5, y - 5, x + 5, y + 5 })
	end
	-- a button for a moon
	local mx, my = 838, 158
	glow(c, mx, my, 110, C.gold, 0.35)
	local moon = D.circle(mx, my, 47)
	local bm = { mx - 60, my - 60, mx + 60, my + 60 }
	D.fill(c, moon, D.ink(C.cream, 4), 1.2, bm)
	D.fill(c, D.ring(D.circle(mx, my, 35), 3.5), D.ink(gold, 4), 1.2, bm)
	for _, o in { { -10, -10 }, { 10, -10 }, { -10, 10 }, { 10, 10 } } do
		D.fill(c, D.circle(mx + o[1], my + o[2], 5), D.ink(night, 2), 1.2, bm)
	end
	D.fill(c, D.ring(moon, 3.5), D.ink(ink, 3), 1.2, bm)

	local function solid(p: { number }, colour: any, box: any, seed: number)
		D.fill(c, within(D.shift(D.poly(p), 2.5, 2)), D.ink(colour, seed), 1.2, box)
	end
	local function outline(p: { number }, box: any, thick: number?)
		local q = table.clone(p)
		table.insert(q, p[1])
		table.insert(q, p[2])
		D.fill(c, within(D.rough(D.line(q, thick or 5), 0.5, 7, 3)), D.ink(ink, 7, 0.97), 1.2, box)
	end
	-- far roofs
	for i, r in
		{ { 90, 455, 74 }, { 205, 470, 60 }, { 345, 440, 66 }, { 640, 452, 72 }, { 770, 430, 70 }, { 892, 462, 80 } }
	do
		local x, y, s = r[1], r[2], r[3]
		solid(
			{ x - s * 0.6, 600, x - s * 0.6, y, x, y - s * 0.7, x + s * 0.6, y, x + s * 0.6, 600 },
			D.mix(night, C.teal, 0.45),
			{ x - s, y - s, x + s, 600 },
			i
		)
		glow(c, x, y + 12, 26, gold, 0.6)
		D.fill(c, D.rect(x - 7, y + 4, x + 7, y + 22, 1), D.ink(gold, i), 1.2, { x - 12, y, x + 12, y + 26 })
	end
	-- the ground
	D.fill(c, within(D.oval(500, 760, 760, 238)), D.ink(D.mix(red, ink, 0.5), 12), 1.2, { x0, 500, x1, y1 })
	for i = 0, 25 do -- paved with buttons
		local row = i % 2
		local x, y = 92 + i * 34, 552 + row * 17 - 24 * math.sin((i * 34 + 28) / 872 * pi)
		local s = D.oval(x, y, 15, 7)
		local col = ({ C.cream, gold, C.teal, C.kraft })[i % 4 + 1]
		local b = { x - 20, y - 12, x + 20, y + 12 }
		D.fill(c, within(s), D.ink(D.mix(col, ink, 0.12), i), 1.2, b)
		D.fill(c, within(D.ring(s, 2.2)), D.ink(ink, i), 1.2, b)
		D.fill(c, within(D.any(D.circle(x - 4, y, 1.6), D.circle(x + 4, y, 1.6))), D.ink(ink, i), 1.2, b)
	end
	-- cotton reel tower
	do
		local x, y = 222, 520
		local b = { 130, 250, 315, 540 }
		solid({ x - 58, y - 196, x + 58, y - 196, x + 58, y - 24, x - 58, y - 24 }, red, b, 3)
		for i = 0, 15 do
			local yy = y - 190 + i * 11
			D.fill(c, D.line({ x - 58, yy + 4, x + 60, yy - 3 }, 2.4), D.ink(D.mix(red, ink, 0.62), i), 1.2, b)
		end
		for _, yy in { y - 212, y - 24 } do
			local p = { x - 74, yy, x + 74, yy, x + 74, yy + 20, x - 74, yy + 20 }
			solid(p, C.kraft, b, 4)
			outline(p, b)
		end
		outline({ x - 58, y - 192, x + 58, y - 192, x + 58, y - 24, x - 58, y - 24 }, b)
		solid({ x - 26, y - 212, x, y - 262, x + 26, y - 212 }, C.teal, b, 6)
		outline({ x - 26, y - 212, x, y - 262, x + 26, y - 212 }, b)
		for _, o in { { -24, -150 }, { 24, -112 }, { -24, -74 } } do
			glow(c, x + o[1], y + o[2], 34, gold, 0.75)
			local s = D.rect(x + o[1] - 12, y + o[2] - 15, x + o[1] + 12, y + o[2] + 15, 11)
			D.fill(c, s, D.ink(C.gold, 2), 1.2, b)
			D.fill(c, D.ring(s, 4), D.ink(ink, 2), 1.2, b)
		end
	end
	-- the thimble, in the middle
	do
		local x, y = 498, 534
		local b = { x - 130, 280, x + 130, 560 }
		local body = D.curve({
			x - 98,
			y,
			x - 92,
			y - 70,
			x - 80,
			y - 160,
			x - 58,
			y - 206,
			x,
			y - 224,
			x + 58,
			y - 206,
			x + 80,
			y - 160,
			x + 92,
			y - 70,
			x + 98,
			y,
		}, 6)
		local s = D.poly(body)
		D.fill(c, D.shift(s, 2.5, 2), function(px, py)
			local k = (px - x) / 100
			local lit = 1.02 - 0.42 * math.max(0, k) - 0.12 * math.max(0, -k - 0.4)
			return 0.86 * lit, 0.87 * lit, 0.84 * lit, 0.95 - 0.1 * math.max(0, D.cloud(px, py, 9, 2))
		end, 1.2, b)
		for row = 0, 6 do
			for col = -5, 5 do
				local px, py = x + (col + row % 2 * 0.5) * 17.5, y - 200 + row * 17
				if s(px, py) < -11 then
					D.fill(c, D.circle(px, py, 4.3), D.ink(D.mix(ink, C.teal, 0.35), row + col + 9, 0.8), 1.2, b)
				end
			end
		end
		local band = { x - 98, y - 74, x + 98, y - 74, x + 101, y - 54, x - 101, y - 54 }
		solid(band, gold, b, 5)
		outline(band, b)
		outline(body, b, 6)
		for _, o in { -62, 62 } do
			glow(c, x + o, y - 26, 40, gold, 0.8)
			local q = D.rect(x + o - 15, y - 42, x + o + 15, y - 12, 14)
			D.fill(c, q, D.ink(C.gold, 2), 1.2, b)
			D.fill(c, D.ring(q, 4), D.ink(ink, 2), 1.2, b)
			D.fill(c, D.line({ x + o, y - 42, x + o, y - 12 }, 3), D.ink(ink, 2), 1.2, b)
		end
		local d = D.any(D.rect(x - 23, y - 34, x + 23, y + 2), D.circle(x, y - 34, 23))
		D.fill(c, d, D.ink(red, 8), 1.2, b)
		D.fill(c, D.ring(d, 5), D.ink(ink, 2), 1.2, b)
		D.fill(c, D.circle(x + 12, y - 20, 3.4), D.ink(gold, 2), 1.2, b)
	end
	-- a matchbox house, half open
	do
		local x, y = 742, 530
		local b = { 630, 330, 880, 560 }
		local low = { x - 92, y - 96, x + 84, y - 96, x + 84, y, x - 92, y }
		solid(low, C.kraft, b, 5)
		outline(low, b)
		local top = { x - 66, y - 158, x + 112, y - 158, x + 112, y - 98, x - 66, y - 98 }
		solid(top, C.teal, b, 6)
		outline(top, b)
		D.fill(c, D.ring(D.rect(x - 54, y - 148, x + 100, y - 108, 3), 3), D.ink(C.cream, 3), 1.2, b)
		D.fill(c, D.rect(x - 90, y - 22, x + 82, y - 3), D.ink(D.mix(ink, red, 0.3), 3), 1.2, b)
		for _, o in { -56, 48 } do
			glow(c, x + o, y - 58, 40, gold, 0.75)
			local q = D.rect(x + o - 17, y - 76, x + o + 17, y - 40, 2)
			D.fill(c, q, D.ink(gold, 2), 1.2, b)
			D.fill(c, D.any(D.ring(q, 4), D.line({ x + o, y - 76, x + o, y - 40 }, 3)), D.ink(ink, 2), 1.2, b)
		end
		local d = D.rect(x - 20, y - 66, x + 14, y, 2)
		D.fill(c, d, D.ink(red, 8), 1.2, b)
		D.fill(c, D.ring(d, 4.5), D.ink(ink, 2), 1.2, b)
	end
	-- the string of lights
	do
		local p = {}
		for i = 0, 40 do
			local u = i / 40
			table.insert(p, x0 + u * (x1 - x0))
			table.insert(p, 292 + 34 * math.sin(u * pi * 3 + 0.5) ^ 2 - 10)
		end
		D.fill(c, within(D.line(p, 3)), D.ink(ink, 2), 1.2, { x0, 260, x1, 350 })
		for i = 2, 39, 3 do
			local x, y = p[i * 2 - 1], p[i * 2] + 10
			local col = ({ gold, D.hex(0xE8674B), C.cream, D.hex(0x7FC0B0) })[i // 3 % 4 + 1]
			glow(c, x, y, 34, col, 0.6)
			local b = { x - 12, y - 14, x + 12, y + 16 }
			D.fill(c, D.oval(x, y + 2, 7, 10), D.ink(col, i), 1.2, b)
			D.fill(
				c,
				D.any(D.ring(D.oval(x, y + 2, 7, 10), 2.4), D.rect(x - 4, y - 12, x + 4, y - 7)),
				D.ink(ink, i),
				1.2,
				b
			)
		end
	end
	-- the name of the game, a little crooked and not quite in register, as from a small press
	do
		local size = math.min(168, 168 * 652 / D.long(G, Art.title, 168))
		local x = 424 - D.long(G, Art.title, size) / 2
		local function spot(i: number, along: number): (number, number, number)
			local u = (along + x - 424) / 326
			return x + along, 196 + 10 * u * u + (i % 3 - 1) * 1.6, u * 0.055 + (i % 2 - 0.5) * 0.02
		end
		for pass = 1, 3 do
			D.write(G, Art.title, size, spot, function(s: any, box: any, i: number)
				local off = if pass == 1 then 7 elseif pass == 2 then 5 else 0
				local tint = D.ink(if pass == 1 then ink elseif pass == 2 then red else C.cotton, i + pass, 0.97)
				D.fill(c, D.shift(if pass == 1 then D.grow(s, 4) else s, off, off), tint, 1.2, box)
			end)
		end
	end
	-- worn at the corners and along the folds
	D.fill(c, all, function(x, y)
		local e = math.min(x, y, w - x, h - y)
		if e > 26 and math.abs(x - 318) > 12 then
			return 0, 0, 0, 0
		end
		local n = D.cloud(x, y, 22, 40)
		local corner = math.min(math.sqrt(math.min(x, w - x) ^ 2 + math.min(y, h - y) ^ 2) / 60, 1)
		local k = math.clamp((n * 9 + 5 - e) / 6, 0, 1) * 0.8 + math.clamp((0.35 + n * 0.3 - corner) * 4, 0, 1) * 0.5
		local fold = math.exp(-((x - 318 + n * 4) ^ 2) / 5) * 0.16
		return 0.93, 0.86, 0.72, math.min(1, k + fold)
	end, 1)
	return c
end

-- fur with the light behind it, and the soft bare skin in the middle of it
local function paw(w: number, h: number, shape: any, skin: any, seed: number): any
	local c = D.new(w, h)
	local dark, mid, rim = D.hex(0x2B1610), D.hex(0x6E3A1C), D.hex(0xF0A050)
	local function hair(x: number, y: number): number
		return math.noise(x / 5.5, y / 46, seed) * 0.6 + math.noise(x / 2.3, y / 24, seed + 4) * 0.4
	end
	-- single hairs stand out over the edge
	local furry = function(x: number, y: number): number
		return shape(x, y)
			- 9 * math.abs(math.noise(x / 4.2, y / 38, seed + 9)) * 2
			- 5 * math.noise(x / 9, y / 60, seed)
	end
	D.fill(c, furry, function(x, y, d)
		local n = hair(x, y)
		local stripe = math.clamp(D.cloud(x * 0.6, y * 1.7, 90, seed) * 1.4 + 0.3, 0, 1)
		local k = math.clamp(0.42 + n * 0.75 + stripe * 0.35, 0, 1)
		local r, g, b =
			dark[1] + (mid[1] - dark[1]) * k, dark[2] + (mid[2] - dark[2]) * k, dark[3] + (mid[3] - dark[3]) * k
		-- light comes round the edge and gets caught in the hairs
		local light = math.clamp(math.exp(d / 15) * (0.55 + n * 0.9), 0, 1)
		return r + (rim[1] - r) * light, g + (rim[2] - g) * light, b + (rim[3] - b) * light, 1
	end, 2)
	-- the hairs grow over the edge of the skin
	local bare = function(x: number, y: number): number
		return skin(x, y) + 7 * math.abs(math.noise(x / 4, y / 22, seed + 2)) * 2
	end
	D.shadow(c, bare, 0, -5, 10, 0.5)
	local a, b_ = D.hex(0x4E2A2B), D.hex(0x9A5A54)
	D.fill(c, bare, function(x, y, d)
		local gx, gy = skin(x + 2, y) - skin(x - 2, y), skin(x, y + 2) - skin(x, y - 2)
		local round = math.exp(d / 26)
		local lit = math.clamp(0.36 + round * (gy * 0.11 - gx * 0.03), 0, 1)
		lit += 0.05 * D.cloud(x, y, 30, seed) + 0.035 * (D.speck(x, y, seed) - 0.5)
		-- small wrinkles
		lit -= 0.09 * math.exp(-math.abs(math.noise(x / 26, y / 15, seed + 6)) * 26)
		return a[1] + (b_[1] - a[1]) * lit, a[2] + (b_[2] - a[2]) * lit, a[3] + (b_[3] - a[3]) * lit, 1
	end, 5)
	return c
end

Art.pieces = {
	-- a luggage tag on a string: something to do
	tag = function()
		local c = tall(150, 186, "kraft", 11)
		eye(c, 73, 25, 9)
		return c
	end,
	tagRed = function()
		local c = tall(150, 186, "red", 12)
		eye(c, 73, 25, 9)
		return c
	end,
	-- the same, lying: grows with its word (cut 90 left, 40 right)
	tagWide = function()
		local c = wide(300, 104, "cream", 21)
		eye(c, 32, 47, 9)
		return c
	end,
	tagKeep = function()
		local c = tall(204, 210, "kraft", 14)
		eye(c, 100, 27, 10)
		return c
	end,
	-- the big one to press, with printed red lines (cut 110 left, 60 right)
	tagBig = function()
		local c, s = wide(460, 168, "cream", 31)
		local red = C.red
		D.fill(c, D.both(D.ring(D.grow(s, -11), 4), D.rect(0, 0, 600, 200)), D.ink(red, 4), 1.2)
		D.fill(c, D.both(D.ring(D.grow(s, -18), 1.8), D.rect(0, 0, 600, 200)), D.ink(red, 4), 1.2)
		eye(c, 52, 79, 13)
		return c
	end,
	-- a key: a postage stamp
	stamp = function()
		return stampOf(72, 72)
	end,
	stampWide = function() -- cut 40 left and right
		return stampOf(144, 72)
	end,
	-- a woven name tape: one line of words (cut 40 left and right)
	tape = function()
		local w, h = 240, 78
		local c = D.new(w, h)
		local s = D.rect(8, 8, w - 8, h - 14, 1)
		s = D.rough(s, 0.7, 6, 2)
		D.fill(c, s, D.cloth(C.cotton, 4, 3), 1)
		for _, y in { 15.5, h - 21.5 } do
			D.fill(c, D.rect(9, y - 2, w - 9, y + 2), D.cloth(C.red, 3, 3), 1)
		end
		for _, x in { 17, w - 17 } do -- sewn on
			for i = 0, 4 do
				local y = 12 + i * 10
				D.thread(c, { x - 3, y, x + 3, y + 5 }, 2.6, C.red, 0.4)
			end
		end
		D.edge(c, s, 2, 0.35)
		D.shadow(c, s, 1, 2, 2, 0.4)
		D.shadow(c, s, 3, 7, 6, 0.4)
		return c
	end,
	-- the tape measure, one piece of 128 to lay below each other
	measure = function()
		local w, h = 112, 128
		local c = D.new(w, h)
		local s = D.rect(6, -40, w - 14, h + 40)
		local col = D.hex(0xF0CF73)
		D.fill(c, s, function(x, y)
			local k = 1
				+ 0.05 * D.cloud(x, 0, 24, 5)
				+ 0.02 * (D.speck(x, y, 3) - 0.5)
				+ 0.05 * math.sin((x - 6) / (w - 20) * pi)
				- 0.03 * math.sin(y / 128 * pi * 2)
			return col[1] * k, col[2] * k, col[3] * k, 1
		end, 1)
		D.fill(c, D.any(D.rect(10, -9, 13, 200), D.rect(w - 21, -9, w - 18, 200)), D.ink(C.red, 5, 0.75), 1.2)
		D.edge(c, s, 2.4, 0.55)
		D.shadow(c, s, 5, 0, 5, 0.42)
		return c
	end,
	measureEnd = function() -- the brass end of it
		local w, h = 112, 62
		local c = D.new(w, h)
		local s = D.rect(3, -20, w - 11, h - 18, 3)
		D.fill(c, s, function(x, y)
			local k = 0.86 + 0.32 * math.sin(y / 11 + 0.6) + 0.06 * D.cloud(x, y * 6, 30, 2)
			return C.brass[1] * k, C.brass[2] * k, C.brass[3] * k, 1
		end, 1)
		D.edge(c, s, 4, 0.7)
		for _, x in { 22, w - 30 } do
			local r = D.circle(x, 20, 5.5)
			D.fill(c, r, D.flat(D.mix(C.brass, C.cream, 0.35)), 1)
			D.edge(c, r, 3, 0.9)
		end
		D.shadow(c, s, 4, 7, 6, 0.45)
		return c
	end,
	-- a pin with a glass head, the point to the right
	pin = function()
		local w, h = 176, 60
		local c = D.new(w, h)
		D.fill(c, D.shift(D.line({ 26, 24, 158, 24 }, 4), 3, 9), D.flat({ 0.1, 0.04, 0.03 }, 0.4), 6)
		D.fill(c, D.poly({ 168, 25, 134, 22, 26, 22, 26, 27, 134, 27 }), function(_, y)
			local k = if y < 24.5 then 0.95 else 0.6
			return k, k, k * 1.02, 1
		end, 1)
		local head = D.circle(24, 24, 17)
		D.fill(c, D.shift(head, 4, 9), D.flat({ 0.1, 0.04, 0.03 }, 0.45), 9)
		D.fill(c, head, function(x, y)
			local dx, dy = (x - 24) / 17, (y - 24) / 17
			local k = 0.62 - 0.35 * (dx * 0.5 + dy * 0.8) + 0.25 * math.max(0, dx * 0.6 + dy * 0.7) ^ 2
			local shine = math.exp(-((dx + 0.38) ^ 2 + (dy + 0.42) ^ 2) * 16)
			return math.min(1, C.red[1] * k * 1.55 + shine), C.red[2] * k * 1.5 + shine, C.red[3] * k * 1.5 + shine, 1
		end, 1)
		return c
	end,
	-- the match that burns while the door is still open. The burnt half is drawn over the fresh one
	match = function()
		local w, h = 420, 40
		local c = D.new(w, h)
		local s = D.rect(10, 11, w - 20, 24, 1)
		D.fill(c, s, D.wood(D.hex(0xF3DDB0), D.hex(0xD8B27B), 3, true), 1)
		D.edge(c, s, 4, 0.6)
		D.shadow(c, s, 3, 6, 4, 0.45)
		return c
	end,
	matchBurnt = function()
		local w, h = 420, 40
		local c = D.new(w, h)
		local s = D.rough(D.rect(10, 13, w - 20, 23, 2), 1.6, 9, 4)
		D.fill(c, s, function(x, y)
			local k = 0.13 + 0.07 * D.cloud(x, y, 6, 3)
			return k * 1.1, k, k, 1
		end, 1)
		D.edge(c, s, 3, 0.35)
		D.shadow(c, s, 3, 6, 4, 0.4)
		return c
	end,
	flame = function()
		local w, h = 96, 150
		local c = D.new(w, h)
		D.fill(c, D.oval(48, 96, 46, 52), function(x, y)
			local d = math.sqrt(((x - 48) / 46) ^ 2 + ((y - 96) / 52) ^ 2)
			return 1, 0.55, 0.16, 0.5 * math.max(0, 1 - d) ^ 1.6
		end, 1)
		local out = D.poly(D.curve({ 48, 8, 60, 42, 72, 78, 70, 108, 48, 126, 27, 108, 26, 80, 40, 46, 48, 8 }, 8))
		D.fill(c, out, function(_, y, d)
			local k = math.clamp(-d / 15, 0, 1)
			local up = math.clamp((y - 20) / 60, 0, 1)
			return 1, 0.5 + 0.42 * k, 0.1 + 0.55 * k ^ 1.5, 0.55 + 0.45 * up
		end, 5)
		D.fill(c, D.oval(48, 108, 11, 17), D.flat({ 1, 0.99, 0.88 }, 0.95), 12)
		return c
	end,
	-- something is over there: a needle
	needle = function()
		local w, h = 120, 44
		local c = D.new(w, h)
		local s = D.poly({ 8, 18, 14, 14, 40, 14.5, 108, 19, 112, 20, 108, 21, 40, 25.5, 14, 26, 8, 22 })
		D.shadow(c, s, 2, 6, 4, 0.5)
		D.fill(c, s, function(x, y)
			local k = 0.98 - 0.045 * math.abs(y - 18) - 0.03 * math.sin(x * 0.05)
			return k, k * 0.98, k * 0.94, 1
		end, 1)
		D.edge(c, s, 4, 0.5)
		D.fill(c, D.rect(15, 18.4, 32, 21.6, 1.5), D.flat({ 0.2, 0.12, 0.1 }), 1)
		return c
	end,
	-- a sewing button: menu, touch, sliders
	button = function()
		local n = 160
		local c = D.new(n, n)
		local m = n / 2 - 4
		local s = D.circle(m, m, 68)
		D.shadow(c, s, 3, 4, 3, 0.4)
		D.shadow(c, s, 4, 9, 7, 0.4)
		local col = C.cream
		D.fill(c, s, function(x, y)
			local dx, dy = (x - m) / 68, (y - m) / 68
			local r = math.sqrt(dx * dx + dy * dy)
			local dip = if r < 0.74 then -0.06 + 0.07 * (dx * 0.6 + dy * 0.8) else 0.02 - 0.1 * (dx * 0.6 + dy * 0.8)
			local groove = -0.2 * math.exp(-((r - 0.75) ^ 2) * 900) * (0.6 - (dx * 0.6 + dy * 0.8))
			local pearl = 0.035 * D.cloud(x, y, 34, 4)
			local k = 1 + dip + groove + pearl
			return col[1] * k, col[2] * k, col[3] * k, 1
		end, 1)
		D.edge(c, s, 6, 0.6)
		return c
	end,
	buttonSmall = function() -- with four holes, sewn on with red thread
		local n = 84
		local c = D.new(n, n)
		local m = n / 2 - 3
		local s = D.circle(m, m, 34)
		D.shadow(c, s, 2, 5, 4, 0.5)
		D.fill(c, s, function(x, y)
			local dx, dy = (x - m) / 34, (y - m) / 34
			local r = math.sqrt(dx * dx + dy * dy)
			local k = 1 + (if r < 0.7 then -0.06 + 0.08 * (dx * 0.6 + dy * 0.8) else 0.02 - 0.1 * (dx * 0.6 + dy * 0.8))
			k -= 0.18 * math.exp(-((r - 0.71) ^ 2) * 500)
			return C.red[1] * k * 1.1, C.red[2] * k * 1.1, C.red[3] * k * 1.1, 1
		end, 1)
		D.edge(c, s, 4, 0.6)
		for _, o in { { -8, -8 }, { 8, -8 }, { -8, 8 }, { 8, 8 } } do
			D.fill(c, D.circle(m + o[1], m + o[2], 4), D.flat({ 0.16, 0.05, 0.05 }), 1)
		end
		D.thread(c, { m - 8, m - 8, m + 8, m + 8 }, 4.4, C.string, 0.4)
		D.thread(c, { m + 8, m - 8, m - 8, m + 8 }, 4.4, C.string, 0.4)
		return c
	end,
	bow = function()
		local w, h = 130, 92
		local c = D.new(w, h)
		local r = D.mix(C.red, C.cream, 0.05)
		D.thread(c, D.curve({ 64, 40, 46, 60, 34, 82 }), 6, r, 0.4)
		D.thread(c, D.curve({ 64, 40, 80, 58, 98, 80 }), 6, r, 0.4)
		D.thread(c, D.curve({ 64, 40, 36, 14, 12, 18, 16, 44, 64, 40 }), 6.5, r, 0.4)
		D.thread(c, D.curve({ 64, 40, 92, 12, 116, 18, 110, 44, 64, 40 }), 6.5, r, 0.4)
		D.thread(c, { 60, 34, 68, 46 }, 10, r, 0.4)
		return c
	end,
	-- the round postmark: the town's name goes round inside
	postmark = function()
		local n = 260
		local c = D.new(n, n)
		local m = n / 2
		local ink = D.mix(C.night, C.teal, 0.3)
		local function worn(s: any): any
			return function(x, y)
				return s(x, y) + math.max(0, D.cloud(x, y, 30, 6)) * 2.6
			end
		end
		D.fill(
			c,
			worn(D.any(D.ring(D.circle(m, m, 120), 6), D.ring(D.circle(m, m, 74), 3.5))),
			D.ink(ink, 5, 0.85),
			1.4
		)
		-- the name goes round between the rings
		local size = 40
		local long = D.long(G, Art.title, size) * 1.12
		D.write(G, Art.title, size, function(_, along: number): (number, number, number)
			local a = (along * 1.12 - long / 2) / 84
			return m + math.sin(a) * 84, m - math.cos(a) * 84, a
		end, function(s: any, box: any)
			D.fill(c, worn(s), D.ink(ink, 5, 0.9), 1.2, box)
		end)
		for i = -2, 2 do -- and stars below
			local a = pi + i * 0.3
			local x, y = m + math.sin(a) * 97, m - math.cos(a) * 97
			D.fill(c, D.circle(x, y, 4), D.ink(ink, i, 0.8), 1.2, { x - 6, y - 6, x + 6, y + 6 })
		end
		return c
	end,
	-- the paper of a sewing pattern: pause and settings. 720 x 620
	pattern = function()
		local w, h = 720, 620
		local c = D.new(w, h)
		local s = D.rough(D.rect(12, 10, w - 18, h - 24, 2), 1.4, 40, 6)
		local tissue = D.hex(0xE8D3A6)
		D.fill(c, s, function(x, y, d)
			local r, g, b = D.paper(tissue, 9, 0.6)(x, y, d)
			-- it was folded: two creases with a light and a dark side
			local k = 0
			for _, f in { x - 238, x - 474, (y - 304) } do
				k += 0.09 * math.exp(-f * f / 40) * (if f > 0 then -1 else 1)
			end
			return r + k, g + k, b + k, 1
		end, 1)
		local ink = D.mix(C.ink, C.teal, 0.25)
		local function dashed(p: { number }, wide_: number, len: number, col: any)
			for i = 1, #p - 3, 2 do
				local ax, ay, bx, by = p[i], p[i + 1], p[i + 2], p[i + 3]
				local l = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
				for j = 0, l // (len * 1.7) do
					local u, v = j * len * 1.7 / l, math.min(1, (j * len * 1.7 + len) / l)
					local x0, y0, x1, y1 =
						ax + (bx - ax) * u, ay + (by - ay) * u, ax + (bx - ax) * v, ay + (by - ay) * v
					D.fill(c, D.line({ x0, y0, x1, y1 }, wide_), D.ink(col, j, 0.7), 1.2, {
						math.min(x0, x1) - 4,
						math.min(y0, y1) - 4,
						math.max(x0, x1) + 4,
						math.max(y0, y1) + 4,
					})
				end
			end
		end
		dashed({ 42, 40, w - 48, 40, w - 48, h - 54, 42, h - 54, 42, 40 }, 3, 16, ink)
		D.edge(c, s, 2.4, 0.4)
		D.shadow(c, s, 3, 4, 3, 0.35)
		D.shadow(c, s, 5, 12, 10, 0.45)
		return c
	end,
	-- a paper slip with a printed line (cut 24 all round)
	slip = function()
		local w, h = 320, 96
		local c = D.new(w, h)
		local s = D.rough(D.rect(8, 6, w - 12, h - 16, 2), 1, 18, 9)
		D.fill(c, s, D.paper(C.cotton, 13, 0.7), 1)
		D.edge(c, s, 2, 0.4)
		D.shadow(c, s, 2, 3, 2, 0.3)
		D.shadow(c, s, 4, 8, 7, 0.4)
		return c
	end,
	label = label,
	-- the rough side a match is struck on, 512 x 96
	striker = function()
		local w, h = 512, 96
		local c = D.new(w, h)
		D.fill(c, D.rect(0, 0, w, h), D.paper(D.hex(0xC9A067), 5, 0.3), 1)
		D.fill(c, D.rough(D.rect(10, 16, w - 10, h - 16, 2), 1, 9, 3), function(x, y)
			local dot = math.sin(x * 0.9 + y * 0.5) * math.sin(y * 0.9 - x * 0.45)
			local k = 0.2 + 0.08 * dot + 0.06 * D.cloud(x, y, 8, 2)
			-- struck before
			local a = math.exp(-((y - 40 - x * 0.03) ^ 2) / 20) * math.clamp(D.cloud(x, y, 60, 5) + 0.4, 0, 1)
			return k * 1.25 + a * 0.25, k * 0.8 + a * 0.2, k * 0.72 + a * 0.16, 1
		end, 1)
		return c
	end,
	-- a bed of cotton wool for the tray, 640 x 410
	cotton = function()
		local w, h = 640, 410
		local c = D.new(w, h)
		-- soft lumps, each pressed against the next
		local puff: { { number } } = {}
		local cell = 82
		for j = -1, h // cell + 1 do
			for i = -1, w // cell + 1 do
				local k = i * 7 + j * 31
				puff[(j + 1) * 20 + i + 2] = {
					(i + 0.5 + (D.speck(k, j, 3) - 0.5) * 0.9) * cell,
					(j + 0.5 + (D.speck(k, i, 5) - 0.5) * 0.9) * cell,
					52 + 26 * D.speck(i, j, 8),
				}
			end
		end
		local function high(x: number, y: number): number
			local sum = 0
			local ci, cj = x // cell, y // cell
			for j = cj - 1, cj + 1 do
				for i = ci - 1, ci + 1 do
					local q = puff[(j + 1) * 20 + i + 2]
					if q then
						local z = 1 - ((x - q[1]) ^ 2 + (y - q[2]) ^ 2) / (q[3] * q[3])
						if z > 0 then
							sum += z * z * z * q[3] * 0.9
						end
					end
				end
			end
			local wisp = math.noise(x / 30, y / 30, 8) * 4 + math.noise(x / 9, y / 9, 5) * 1.6
			local dent = math.exp(-(((x - 320) / 150) ^ 2 + ((y - 215) / 120) ^ 2)) -- something lies here
			return sum + wisp - dent * 18
		end
		D.fill(c, D.rect(-9, -9, w + 9, h + 9), function(x, y)
			local z = high(x, y)
			local dx, dy = z - high(x + 2, y), z - high(x, y + 2)
			local l = 1 / math.sqrt(dx * dx + dy * dy + 5)
			local lit = (-dx * 0.55 - dy * 0.8 + 2.1) * l
			local fibre = 0.03 * math.noise(x * 0.5 + y * 0.2, y * 0.09, 4) + 0.02 * (D.speck(x, y, 2) - 0.5)
			local k = 0.73 + 0.23 * lit + fibre
			local e = math.min(x, y, w - x, h - y)
			k *= 1 - 0.45 * math.exp(-e / 22) -- darker in the corners of the tray
			local cool = math.max(0, 1 - k) -- the hollows are warm, not grey
			return math.min(1, k * 1.02 + cool * 0.1), math.min(1, k * 0.985), math.min(1, k * 0.93 - cool * 0.12), 1
		end, 1)
		return c
	end,
	-- the cat's paw over the lens, dark because all light is behind it: the ball of the foot, and one toe pointing down
	pawPalm = function()
		return paw(
			640,
			520,
			D.oval(320, 190, 330, 296),
			D.any(D.oval(320, 268, 150, 92), D.oval(232, 214, 70, 60), D.oval(408, 214, 70, 60)),
			3
		)
	end,
	pawToe = function()
		return paw(
			300,
			480,
			D.any(D.oval(150, 330, 122, 126), D.rect(34, -60, 266, 330, 60)),
			D.oval(150, 344, 62, 74),
			9
		)
	end,
	card = function() -- plain cardboard, 256 x 256
		local c = D.new(256, 256)
		D.fill(c, D.rect(-9, -9, 300, 300), D.paper(D.hex(0xD8B683), 15, 0), 1)
		return c
	end,
	-- the table under the box, dark old wood
	table = function()
		local w, h = 1000, 640
		local c = D.new(w, h)
		local wood = D.wood(D.hex(0x4A3022), D.hex(0x24150F), 7, true)
		D.fill(c, D.rect(-9, -9, w + 9, h + 9), function(x, y)
			local board = (y // 160)
			local r, g, b = wood(x + board * 370, y * 0.9 + board * 90, 0)
			local gap = math.exp(-((y % 160 - 2) ^ 2) / 6) * 0.7
			local k = (1 - gap) * (0.94 + 0.06 * math.sin(y % 160 / 160 * pi))
			-- somebody once put a wet cup here
			local d = math.abs(math.sqrt((x - 836) ^ 2 + (y - 505) ^ 2) - 74)
			local ring = math.exp(-d * d / 14) * (0.55 + 0.45 * D.cloud(x, y, 50, 3))
			k *= 1 + 0.4 * ring
			return r * k, g * k, b * k, 1
		end, 1)
		return c
	end,
} :: { [string]: () -> any }

for name in Art.icons do
	Art.pieces["i_" .. name] = function()
		local n = 108
		local c = D.new(n, n)
		icon(c, name, 4, 4, 100, C.ink, C.red)
		return c
	end
end
-- the same drawings in light ink for red paper
Art.pieces.i_cat = function()
	local c = D.new(108, 108)
	icon(c, "cat", 4, 4, 100, C.cotton, C.cotton)
	return c
end

function Art.paint(draw: any, glyphs: any, name: string): any
	G = glyphs
	set(draw)
	return Art.pieces[name]()
end

return Art
