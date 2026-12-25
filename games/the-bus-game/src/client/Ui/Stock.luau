--!strict
--!native
--[[ Stock: every painted picture of The Bus Game by name (docs/look.md): portraits, bus cards, the route strip, wishes, paper
strips, the clipboard. Shelf has the pieces that were there before. Sizes are units at a screen height of 900.
Stock.fill() puts them all in the queue of Goods, the first minute first. ]]
local Canvas = require(script.Parent.Canvas)
local Faces = require(script.Parent.Faces)
local Goods = require(script.Parent.Goods)
local StockMore = require(script.Parent.StockMore)
local StockNew = require(script.Parent.StockNew)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Town = require(ReplicatedStorage.Shared.Town)
local Wears = require(script.Parent.Parent.Folk.Wears)

local Stock = {}
type Canvas = Canvas.Canvas
type Shape = Canvas.Shape
local box, circle, ring, pen, curve, poly, minus, oval, grow, both, rough, within, moved =
	Canvas.box,
	Canvas.circle,
	Canvas.ring,
	Canvas.pen,
	Canvas.curve,
	Canvas.poly,
	Canvas.minus,
	Canvas.oval,
	Canvas.grow,
	Canvas.both,
	Canvas.rough,
	Canvas.within,
	Canvas.moved
local smooth, noise = Canvas.smooth, math.noise
local hex = Color3.fromHex
local paint, dab = Goods.paint, Faces.dab
local INK = hex("3A2230")

Stock.KIDS = { "hare", "fox", "duckling", "hedgehog", "mole", "alien" }
Stock.ODD = { "hare", "duckling", "hedgehog", "fox", "mole" }
Stock.MORE = { "cat", "mouse", "owl", "frog", "cow" } -- not the first faces anybody sees: painted late, or when a card asks for one
Stock.WET = { "goldfish", "pufferfish", "seahorse", "shark" } -- from trip 11 on: painted last, or when a card asks for one
Stock.CREW = { "bear", "goose", "toad", "badger", "goat" }
Stock.DO = {
	"wave",
	"stop",
	"cocoa",
	"grab",
	"box",
	"sit",
	"bell",
	"mop",
	"saw",
	"shove",
	"plank",
	"spray",
	"relight",
	"window",
	"curtain",
	"switch",
	"horn",
	"lever",
	"hatch",
	"broom",
	"bolt",
	"carry",
	"crane",
	"rope",
	"book",
	"slow",
	"paw",
	"heart",
	"music",
	"voice",
	"caption",
	"lock",
	"check",
	"zzz",
	"thunder",
	"balloon",
	"phone",
	"candy",
	"bottle",
	"shelfup",
	"pencil",
	"jug",
	"bowl",
}

-- the storm wind of an old print: brush strokes over a sky
local function sky(top: Color3, low: Color3, y0: number, y1: number, seed: number): Canvas.Shader
	return function(x, y)
		local v = math.clamp((y - y0) / (y1 - y0) + noise(x * 0.012, y * 0.04, seed) * 0.22, 0, 1)
		local k = 1 + noise(x * 0.03, y * 0.22, seed + 3) * 0.1 + noise(x * 0.3, y * 0.3, seed) * 0.03
		local c = top:Lerp(low, v)
		return c.R * k, c.G * k, c.B * k, 1
	end
end
Stock.sky = sky

-- ---------------------------------------------------------------- buildings of the strip, 120 x 120, the ground at y = 108
local function pane(c: Canvas, x: number, y: number, w: number, h: number)
	dab(c, box(x, y, w, h, 1.5), hex("FFD774"), { y0 = y - h * 2, y1 = y + h * 3, line = 1.4 })
	c:fill(pen({ x, y - h, x, y + h }, 1.3), INK)
	c:fill(pen({ x - w, y, x + w, y }, 1.3), INK)
end
local function chimney(c: Canvas, x: number, y: number)
	dab(c, box(x, y, 5, 11, 1), hex("9A5A48"), { y0 = y - 14, y1 = y + 14 })
	dab(c, box(x, y - 11, 7, 2.6, 1), hex("6E3F38"), { y0 = y - 16, y1 = y })
end
local HOME = both(box(60, 82, 34, 27, 2), poly({ 26, 58, 60, 26, 94, 58 }, 0))
local build: { [string]: (Canvas) -> () } = {}
function build.walls(c)
	-- white, to be coloured with the colour of the family
	c:fill(HOME, function(x, y, d)
		local k = 1.02 - (y - 26) / 82 * 0.2 + noise(x * 0.05, y * 0.2, 2) * 0.08
		k -= smooth(0.6, 0.2, math.abs((y + noise(x * 0.02, y * 0.02, 5) * 2) % 8 - 4)) * 0.13
		k += Goods.facing(HOME, x, y) * math.exp(-((d + 2) / 3) ^ 2) * 0.12
		return k, k, k, 1
	end)
end
function build.home(c)
	c:fill(minus(grow(HOME, 1.4), HOME), INK)
	chimney(c, 82, 30)
	local roof = poly({ 16, 60, 60, 16, 104, 60, 96, 66, 60, 32, 24, 66 }, 1.5)
	dab(c, roof, hex("4A3A5A"), { y0 = 14, y1 = 74 })
	pane(c, 38, 88, 6.5, 8)
	pane(c, 82, 88, 6.5, 8)
	dab(c, box(60, 95, 8.5, 13.5, 3), hex("F6E6C2"), { y0 = 78, y1 = 120 })
	c:fill(circle(65, 96, 1.6), INK)
end
function build.lantern(c)
	-- a light in every window
	chimney(c, 30, 26)
	dab(c, box(60, 76, 46, 32, 2), hex("E9B44C"), { y0 = 40, y1 = 116 })
	dab(c, poly({ 8, 46, 22, 24, 98, 24, 112, 46 }, 2), hex("4A3A5A"), { y0 = 16, y1 = 56 })
	dab(c, poly({ 46, 26, 60, 6, 74, 26 }, 2), hex("4A3A5A"), { y0 = 2, y1 = 40 })
	pane(c, 60, 22, 4, 4.5)
	for _, x in { 26, 48.5, 71.5, 94 } do
		pane(c, x, 60, 6, 6.5)
	end
	for _, x in { 26, 94 } do
		pane(c, x, 88, 6, 7)
	end
	dab(c, box(60, 93, 9.5, 15, 6), hex("7A4530"), { y0 = 74, y1 = 114 })
	dab(c, circle(44, 86, 5), hex("FFE38C"), { y0 = 76, y1 = 100 })
	dab(c, circle(76, 86, 5), hex("FFE38C"), { y0 = 76, y1 = 100 })
end
function build.school(c)
	dab(c, box(60, 86, 46, 22, 2), hex("B8553F"), { y0 = 56, y1 = 114 })
	dab(c, poly({ 6, 66, 18, 50, 102, 50, 114, 66 }, 1.5), hex("4A3A5A"), { y0 = 42, y1 = 74 })
	dab(c, box(60, 44, 13, 18, 1.5), hex("E7D3AE"), { y0 = 24, y1 = 66 })
	dab(c, poly({ 42, 28, 60, 8, 78, 28 }, 2), hex("4A3A5A"), { y0 = 4, y1 = 36 })
	dab(c, circle(60, 45, 7.5), hex("FFF6DE"), { y0 = 34, y1 = 60 })
	c:fill(pen({ 60, 40.5, 60, 45, 63.5, 46.5 }, 1.5), INK)
	for _, x in { 25, 39, 81, 95 } do
		pane(c, x, 82, 5, 8)
	end
	dab(c, box(60, 95, 10, 13, 2), hex("7A4530"), { y0 = 78, y1 = 114 })
end
function build.shelter(c)
	-- roof, bench, rain
	c:fill(pen({ 26, 48, 26, 108 }, 7), INK)
	c:fill(pen({ 26, 48, 26, 108 }, 4), hex("8A6A4C"))
	c:fill(pen({ 94, 48, 94, 108 }, 7), INK)
	c:fill(pen({ 94, 48, 94, 108 }, 4), hex("8A6A4C"))
	dab(c, box(60, 72, 32, 20, 1), hex("6F9A94"), { y0 = 50, y1 = 100 })
	dab(c, poly({ 8, 50, 24, 28, 104, 34, 112, 52 }, 2), hex("C2513F"), { y0 = 22, y1 = 58 })
	dab(c, box(60, 93, 28, 3.6, 1.6), hex("E9B44C"), { y0 = 86, y1 = 100 })
	for _, x in { 40, 80 } do
		c:fill(pen({ x, 97, x, 107 }, 4), INK)
	end
end
function build.tree(c)
	-- somebody waits under it
	dab(
		c,
		poly(curve({ 52, 108, 55, 84, 52, 62, 66, 62, 65, 84, 72, 108 }, 4), 1),
		hex("7A5238"),
		{ y0 = 60, y1 = 120 }
	)
	local top = rough(both(circle(40, 48, 21), circle(66, 34, 25), circle(84, 54, 19), circle(60, 58, 22)), 1.6, 7, 2)
	dab(c, top, hex("5E8A52"), { y0 = 6, y1 = 86 })
	c:fill(within(grow(top, -4), rough(both(circle(58, 26, 13), circle(36, 42, 9)), 2, 6, 5)), function()
		return 0.62, 0.76, 0.42, 0.75
	end)
end
function build.workshop(c)
	dab(c, box(60, 80, 46, 28, 2), hex("3F7F86"), { y0 = 44, y1 = 114 })
	for i = 0, 2 do
		local x = 14 + i * 30.6
		dab(c, poly({ x, 52, x, 32, x + 30.6, 52 }, 1), hex("4A3A5A"), { y0 = 26, y1 = 62 })
	end
	dab(c, box(60, 88, 25, 20, 2), hex("F6D489"), { y0 = 60, y1 = 124 })
	for i = 0, 3 do
		c:fill(pen({ 36, 74 + i * 9, 84, 74 + i * 9 }, 1.1), hex("A5743E"))
	end
	dab(c, circle(60, 60, 6.5), hex("E2AA4E"), { y0 = 50, y1 = 72 })
	c:fill(circle(60, 60, 2.6), INK)
end
function build.bridge(c)
	-- the covered bridge: a dark mouth to drive into
	dab(c, both(box(60, 78, 44, 30, 2), poly({ 18, 54, 60, 28, 102, 54 }, 0)), hex("A6492F"), { y0 = 30, y1 = 114 })
	for i = 0, 10 do
		c:fill(pen({ 20 + i * 8, 52, 20 + i * 8, 106 }, 0.9), hex("6E2C20"))
	end
	dab(c, poly({ 6, 52, 60, 20, 114, 52, 106, 58, 60, 32, 14, 58 }, 1.5), hex("4A3A5A"), { y0 = 18, y1 = 66 })
	dab(c, both(box(60, 92, 24, 18, 0), circle(60, 76, 24)), hex("20182C"), { y0 = 60, y1 = 150 })
end
Stock.build = build

local function bus(c: Canvas)
	-- 190 x 104, it drives to the right, wheels on y = 96
	local body = function(x: number, y: number): number
		return box(94, 54, 84, 32, if x > 130 then 20 else 9)(x, y)
	end
	dab(c, body, hex("F6B92C"), { y0 = 18, y1 = 92, line = 2 })
	dab(c, box(88, 22, 60, 4, 3), hex("FFF1D2"), { y0 = 14, y1 = 34 })
	c:fill(within(grow(body, -1), box(94, 68, 90, 3.4)), hex("C2513F"))
	for i = 0, 3 do
		dab(c, box(28 + i * 27, 44, 10.5, 12, 4), hex("FFE59A"), { y0 = 26, y1 = 66, line = 1.6 })
	end
	dab(c, box(136, 56, 9, 26, 3), hex("3F7F86"), { y0 = 28, y1 = 90, line = 1.6 })
	dab(c, box(136, 46, 5.5, 10, 2), hex("FFE59A"), { y0 = 30, y1 = 66, line = 1.2 })
	dab(c, poly({ 151, 32, 164, 32, 173, 56, 151, 56 }, 2), hex("CFEAF0"), { y0 = 26, y1 = 64, line = 1.6 })
	dab(c, circle(174, 72, 5), hex("FFF6C8"), { y0 = 64, y1 = 84, line = 1.6 })
	for _, x in { 44, 144 } do
		dab(c, circle(x, 86, 14.5), hex("332A3A"), { y0 = 70, y1 = 106, line = 1.6 })
		dab(c, circle(x, 86, 6.5), hex("E2AA4E"), { y0 = 78, y1 = 96, line = 1 })
	end
end

local function cloud(c: Canvas)
	-- 460 x 220: the storm, cut from dark felt in three layers, a fist of rain below
	local function puff(list: { number }): Shape
		return function(x, y)
			local d = math.huge
			for i = 1, #list, 3 do
				local dx, dy = x - list[i], y - list[i + 1]
				d = math.min(d, math.sqrt(dx * dx + dy * dy) - list[i + 2])
			end
			return d
		end
	end
	for i = 0, 26 do
		local x = 26 + i * 15 + noise(i * 1.7, 2, 3) * 12
		local y = 130 + noise(i * 2.3, 5, 1) * 22
		c:fill(pen({ x, y, x - 13, y + 58 + noise(i, 1, 8) * 26 }, 2.6), function()
			return 0.62, 0.74, 0.86, 0.6
		end)
	end
	local back = rough(
		puff({
			40,
			96,
			52,
			112,
			62,
			56,
			196,
			50,
			50,
			282,
			58,
			56,
			356,
			84,
			48,
			408,
			108,
			34,
			200,
			110,
			70,
			300,
			116,
			56,
		}),
		1.4,
		9,
		2
	)
	Goods.shadow(c, back, 10, 0.4)
	c:fill(back, Goods.felt(back, hex("4B5570"), 2))
	local mid =
		rough(puff({ 30, 118, 42, 104, 100, 48, 182, 92, 52, 262, 100, 50, 334, 116, 42, 386, 124, 26 }), 1.4, 9, 5)
	c:fill(moved(mid, 2, 4), function()
		return 0.05, 0.04, 0.12, 0.4
	end, nil, 7)
	c:fill(mid, Goods.felt(mid, hex("38405C"), 6))
	local low =
		rough(puff({ 20, 140, 32, 82, 134, 38, 150, 130, 40, 216, 136, 36, 280, 138, 32, 330, 140, 22 }), 1.2, 9, 8)
	c:fill(moved(low, 2, 4), function()
		return 0.05, 0.04, 0.12, 0.45
	end, nil, 7)
	c:fill(low, Goods.felt(low, hex("262B45"), 9))
	-- eyes half shut and a mouth full of wind
	for _, s in { 0, 1 } do
		local x = 268 + s * 62
		c:fill(oval(x, 96, 17, 14), hex("F2E7C8"))
		c:fill(circle(x + 6, 99, 6.4), hex("1A1626"))
		c:fill(circle(x + 4, 96, 1.9), Color3.new(1, 1, 1))
		c:fill(
			within(
				oval(x, 96, 18.4, 15.4),
				poly({ x - 24, 70, x + 24, 70, x + 24, 92 + s * -6, x - 24, 86 + s * 6 }, 2)
			),
			Goods.felt(circle(x, 80, 40), hex("38405C"), 6)
		)
	end
	c:fill(oval(330, 128, 15, 11, 12), hex("1A1626"))
	c:fill(oval(332, 131, 9, 5.5, 12), hex("9C3F4A"))
	Goods.stitch(c, {
		{ 60, 60, 74, 48 },
		{ 88, 40, 104, 35 },
		{ 120, 36, 134, 43 },
		{ 168, 22, 184, 14 },
		{ 200, 11, 216, 14 },
		{ 262, 20, 278, 14 },
		{ 294, 16, 308, 24 },
		{ 346, 50, 362, 50 },
	}, hex("8E9BB8"), 3)
end

-- ---------------------------------------------------------------- what the wishes look like
local PATCH: { [string]: { [string]: Color3 } } = {
	cold = {
		ground = hex("F3E2BE"),
		rim = hex("2F78A8"),
		a = hex("C9432F"),
		b = hex("EDA52E"),
		c = hex("2F78A8"),
		x = hex("F7EBCF"),
		draw = "blanket" :: any,
	},
	-- stiff with cold, and its clock runs
	frozen = {
		ground = hex("DDF1FF"),
		rim = hex("3E3A62"),
		a = hex("2F78A8"),
		b = hex("3E3A62"),
		c = hex("C9432F"),
		x = hex("F7EBCF"),
		draw = "snow" :: any,
	},
	-- it shivers. Why, you have to look
	shiver = {
		ground = hex("F3E2BE"),
		rim = hex("7A3B4E"),
		a = hex("7A3B4E"),
		b = hex("2F78A8"),
		c = hex("C9432F"),
		x = hex("F7EBCF"),
		draw = "shiver" :: any,
	},
	hot = {
		ground = hex("F9C46B"),
		rim = hex("D9502E"),
		a = hex("2F78A8"),
		b = hex("C9432F"),
		c = hex("F7EBCF"),
		x = hex("F7EBCF"),
		draw = "sun" :: any,
	},
	-- it will tell its parents
	tell = {
		ground = hex("F7EBCF"),
		rim = hex("B8322A"),
		a = hex("B8322A"),
		b = hex("EDA52E"),
		c = hex("2F78A8"),
		x = hex("F7EBCF"),
		draw = "phone" :: any,
	},
	thirsty = {
		ground = hex("F3E2BE"),
		rim = hex("C9432F"),
		a = hex("C9432F"),
		b = hex("6B4028"),
		c = hex("F7EBCF"),
		x = hex("F3E2BE"),
		draw = "cocoa" :: any,
	},
	-- a fish in the last inch of its water
	dry = {
		ground = hex("F7EBCF"),
		rim = hex("2E8FA3"),
		a = hex("2F78A8"),
		b = hex("5DBAD0"),
		c = hex("E8833A"),
		x = hex("F7EBCF"),
		draw = "bowl" :: any,
	},
	fight = {
		ground = hex("F7D56A"),
		rim = hex("D65A2A"),
		a = hex("7A3B4E"),
		b = hex("D94A32"),
		c = hex("2F78A8"),
		x = hex("F7E9C6"),
		draw = "fight" :: any,
	},
	asleep = {
		ground = hex("33406F"),
		rim = hex("8E9BC8"),
		a = hex("F3E2BE"),
		b = hex("F2B63A"),
		c = hex("E2622F"),
		x = hex("33406F"),
		draw = "zzz" :: any,
	},
	scared = {
		ground = hex("CFC4E6"),
		rim = hex("5A4A8C"),
		a = hex("3E3A62"),
		b = hex("F2B63A"),
		c = hex("2F78A8"),
		x = hex("CFC4E6"),
		draw = "thunder" :: any,
	},
	-- floats up in the sky
	aloft = {
		ground = hex("BFE0E6"),
		rim = hex("2F78A8"),
		a = hex("D94A32"),
		b = hex("F7EBCF"),
		c = hex("5A4A3C"),
		x = hex("BFE0E6"),
		draw = "balloon" :: any,
	},
	-- its big thing should go up on a shelf ...
	shelf = {
		ground = hex("F5E6C4"),
		rim = hex("2E7D74"),
		a = hex("C8503C"),
		b = hex("2E7D74"),
		c = hex("8A5A34"),
		x = hex("F5E6C4"),
		draw = "shelfup" :: any,
	},
	-- ... or the thing up there is its own
	mine = {
		ground = hex("DCE9D0"),
		rim = hex("B4552E"),
		a = hex("C8503C"),
		b = hex("B4552E"),
		c = hex("8A5A34"),
		x = hex("DCE9D0"),
		draw = "shelfdown" :: any,
	},
	-- wants to draw
	draw = {
		ground = hex("DCE9C4"),
		rim = hex("4F8C6A"),
		a = hex("D9483B"),
		b = hex("F3D7A4"),
		c = hex("3A3440"),
		x = hex("DCE9C4"),
		draw = "pencil" :: any,
	},
}
Stock.WISH = {
	"cold",
	"hot",
	"thirsty",
	"dry",
	"fight",
	"asleep",
	"scared",
	"tell",
	"aloft",
	"frozen",
	"shiver",
	"shelf",
	"mine",
	"draw",
}

-- a Painter works on another core, and there no module can be loaded
local function worn(kind: string, look: number): Wears.Wear?
	if Canvas.apart then
		task.synchronize()
	end
	local ok, w = pcall(Wears.of, kind, look)
	if Canvas.apart then
		task.desynchronize()
	end
	return if ok then w else nil
end

function Stock.fill()
	StockNew.first()
	-- ---------------------------------------------------- cards
	for _, kind in Stock.KIDS do
		paint("face_" .. kind, 120, 120, 1.8, function(c)
			Faces.draw[kind](c, "two")
		end)
		paint("hand_" .. kind, 40, 58, 1.8, function(c)
			Faces.paw(c, kind)
		end)
	end
	paint("cap", 60, 40, 2.4, Faces.cap)
	paint("capband", 60, 40, 2.4, Faces.band)
	paint("buscard", 344, 224, 1.4, function(c)
		-- waxed card, round corners, a hole for the string at the top
		local s = box(172, 108, 160, 100, 14)
		Goods.shadow(c, s, 9, 0.5)
		c:fill(s, Goods.paper(s, hex("F8EBCB"), 4, 0.8))
		StockMore.guilloche(c, box(172, 108, 146, 86, 6), hex("B4906A"), 0.2, 8, 23, 3)
		Goods.fibres(c, s, 344, 224, 60, 5)
	end)
	paint("buscard_edge", 344, 224, 1.4, function(c)
		-- the thick coloured rim with a row of small holes, white
		local s = box(172, 108, 160, 100, 14)
		local edge = minus(s, box(172, 108, 147, 87, 7))
		c:fill(edge, function(x, y, d)
			local k = 1.02 - y / 216 * 0.16 + noise(x * 0.3, y * 0.3, 3) * 0.06
			k += Goods.facing(s, x, y) * math.exp(-((d + 1.4) / 1.6) ^ 2) * 0.2
			return k, k, k, 0.97
		end)
		c:fill(minus(box(172, 108, 145, 85, 6), box(172, 108, 143.6, 83.6, 5)), function()
			return 1, 1, 1, 0.8
		end)
	end)
	paint("snap", 164, 190, 1.4, function(c)
		-- a photograph with a white border: rainy evening behind whoever stands there
		local s = rough(box(80, 90, 70, 80, 2), 0.3, 6, 2)
		Goods.shadow(c, s, 7, 0.5)
		c:fill(s, Goods.paper(s, hex("FFFAEC"), 7, 0.5))
		local p = box(80, 90, 62, 72, 1)
		c:fill(p, sky(hex("6F8FA6"), hex("F0C98A"), 16, 166, 4))
		c:fill(within(p, rough(both(oval(30, 170, 62, 34), oval(120, 174, 66, 30)), 2, 9, 3)), hex("6E8A5C"))
		for i = 0, 34 do
			local x, y = 20 + (i * 47) % 126, 22 + (i * 31) % 136
			c:fill(within(p, pen({ x, y, x - 3, y + 11 }, 1)), function()
				return 0.92, 0.96, 1, 0.5
			end, { x - 6, y - 3, x + 3, y + 14 })
		end
		c:fill(minus(p, grow(p, -1.2)), function()
			return 0.2, 0.12, 0.16, 0.5
		end)
	end)
	paint("snapglass", 164, 190, 1, function(c)
		local p = box(80, 90, 62, 72, 1)
		c:fill(
			within(p, function(x, y)
				return math.abs(x + y * 0.55 - 96) - 17
			end),
			function()
				return 1, 1, 1, 0.16
			end,
			nil,
			5
		)
	end)

	-- ---------------------------------------------------- the strip
	for _, name in { "walls", "home", "shelter", "school", "lantern", "workshop", "tree", "bridge" } do
		paint("b_" .. name, 120, 120, 1.7, build[name])
	end
	paint("b_bus", 190, 104, 1.7, bus)
	paint("b_cloud", 460, 220, 1.1, cloud)
	paint("b_dot", 24, 24, 2.4, function(c)
		c:fill(circle(12, 12, 9), function()
			return 0.2, 0.13, 0.2, 0.42
		end)
		c:fill(ring(12, 12, 8.6, 2.4), hex("4A3040"))
	end)
	paint("b_doton", 24, 24, 2.4, function(c)
		c:fill(circle(12, 12, 11.4), function()
			return 1, 0.75, 0.25, 0.55
		end, nil, 4)
		dab(c, circle(12, 12, 8), hex("FFD257"), { y0 = 2, y1 = 26, line = 1.6 })
		c:fill(circle(9.6, 9.2, 2.2), hex("FFF8DC"))
	end)
	StockMore.fill(PATCH, Stock.WISH)
	-- ---------------------------------------------------- what you can do
	for _, name in Stock.DO do
		paint("do_" .. name, 64, 64, 1.7, function(c)
			Goods.pictoEnamel(c, name, 32, 32, 28)
		end)
	end
	for _, kind in Stock.CREW do
		paint("face_" .. kind, 120, 120, 1.7, function(c)
			Faces.draw[kind](c, "two")
		end)
	end
	paint("coat", 120, 66, 1.7, Faces.coat)
	paint("coatstripe", 120, 66, 1.7, Faces.stripe)
	for _, kind in Stock.ODD do
		paint("odd_" .. kind, 120, 120, 1.7, function(c)
			Faces.draw[kind](c, "one")
		end)
	end
	for _, kind in table.move(Stock.WET, 1, #Stock.WET, #Stock.MORE + 1, table.clone(Stock.MORE)) do
		paint("face_" .. kind, 120, 120, 1.8, function(c)
			Faces.draw[kind](c, "two")
		end)
		paint("odd_" .. kind, 120, 120, 1.7, function(c)
			Faces.draw[kind](c, "one")
		end)
		paint("hand_" .. kind, 40, 58, 1.8, function(c)
			Faces.paw(c, kind)
		end)
	end
	-- every kid as it really looks. Only written down: painted when a card with that kid turns up
	local lazy = Goods.lazy
	Goods.lazy = true
	for kid, info in Town.KIDS do
		for _, kind in if info.kind == "hedgehog" then { "hedgehog" } else { info.kind, "hedgehog" } do
			local name, look = Faces.name(kid, kind), Town.look(kid)
			paint("face_" .. name, 120, 120, 1.8, function(c)
				Faces.draw[kind](c, "two", worn(kind, look))
			end)
			paint("hand_" .. name, 40, 58, 1.8, function(c)
				Faces.paw(c, kind, worn(kind, look))
			end)
		end
	end
	Goods.lazy = lazy
	StockMore.late(sky, dab)
	StockNew.fill()
end

return Stock
