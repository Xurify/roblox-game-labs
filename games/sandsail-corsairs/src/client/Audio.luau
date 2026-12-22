--!strict
-- Audio: every sound recipe in the game, the storm and wind beds, the ship theme and the desert-surf
-- song. One material throughout: bronze, canvas and sand.
local Sfx = require(script.Parent.Kit.Sfx)

local Audio = {}

type Layers = { Sfx.Layer }

local function def(name: string, group: Sfx.Group, jitter: number, layers: Layers, more: { [string]: any }?)
	local r: any = { layers = layers, jitter = jitter, group = group }
	for k, v in more or {} do
		r[k] = v
	end
	Sfx.define(name, r)
end

local function mix(...: Layers): Layers
	local out: Layers = {}
	for _, list in { ... } do
		for _, l in list do
			table.insert(out, l)
		end
	end
	return out
end

-- A struck bronze plate: the root, a sour tenth and a high ring that dies first.
local function bronze(semi: number, vol: number, ring: number, at: number?): Layers
	local t = at or 0
	return {
		{ s = "tone", semi = semi, vol = vol, hold = ring, a = 0.003, r = ring * 0.95, at = t, wide = 7 },
		{ s = "tone", semi = semi + 15.2, vol = vol * 0.4, hold = ring * 0.6, a = 0.002, r = ring * 0.55, at = t },
		{ s = "tone", semi = semi + 24.4, vol = vol * 0.18, hold = ring * 0.25, a = 0.002, r = ring * 0.22, at = t },
	}
end

-- A held brass or choir chord, one layer per voice.
local function held(kind: "tone" | "choir", semis: { number }, vol: number, hold: number, at: number): Layers
	local out: Layers = {}
	for _, semi in semis do
		table.insert(out, {
			s = kind,
			semi = semi,
			vol = vol / math.sqrt(#semis),
			hold = hold,
			a = if kind == "choir" then 0.12 else 0.03,
			r = hold * 0.6,
			at = at,
			chorus = 0.8,
			wide = 9,
			drive = if kind == "tone" then 0.35 else nil,
			wet = true,
		})
	end
	return out
end

-- Your ship's own tune, in semitones above G4. The wreck hums it slowly; raising the wreck sings it.
Audio.THEME = { -3, 1, 2, 4, 5, 2, 1, -3 }

-- Interface: bronze taps, paper and wood.
def("ui_hover", "ui", 0.08, { { s = "step", pitch = 1.9, vol = 0.14 } }, { gap = 0.04 })
def("ui_click", "ui", 0.05, mix({ { s = "step2", pitch = 1.15, vol = 0.45 } }, bronze(9, 0.1, 0.16)))
def("ui_page", "ui", 0.06, {
	{ s = "swish", pitch = 2.1, vol = 0.26, len = 0.5, low = -20 },
	{ s = "rise", pitch = 1.6, vol = 0.25, at = 0.03 },
	{ s = "thud", pitch = 1.7, vol = 0.24, at = 0.16 },
})
def("ui_close", "ui", 0.06, {
	{ s = "swish", pitch = 2.7, vol = 0.18, len = 0.4, low = -20 },
	{ s = "step", pitch = 1.1, vol = 0.3, at = 0.09 },
})
def(
	"ui_stamp",
	"ui",
	0.04,
	mix({
		{ s = "step2", pitch = 0.7, vol = 0.6 },
		{ s = "thud", pitch = 0.8, vol = 0.9 },
		{ s = "boom", pitch = 2, vol = 0.14, len = 0.5, high = -20 },
	}, bronze(-3, 0.16, 0.5))
)
def("ui_no", "ui", 0.02, {
	{ s = "thud", pitch = 1.1, vol = 0.5 },
	{ s = "tone", semi = -20, to = 0.8, hold = 0.2, a = 0.005, r = 0.15, vol = 0.3, drive = 0.3 },
})
def("ui_coin", "ui", 0.03, mix(bronze(14, 0.12, 0.22), bronze(21, 0.13, 0.42, 0.06)), { gap = 0.05 })
def(
	"ui_note",
	"ui",
	0.03,
	mix(bronze(5, 0.09, 0.3), { { s = "swish", pitch = 2.4, vol = 0.12, len = 0.3, low = -20 } })
)

-- World.
def("cannon", "world", 0.08, {
	{ s = "bite", pitch = 0.8, vol = 0.14, high = -8 },
	{ s = "thud", pitch = 0.5, vol = 1, drive = 0.4 },
	{ s = "boom", pitch = 1.2, vol = 0.9, len = 2 },
	{ s = "tone", semi = -22, to = 0.4, hold = 0.34, a = 0.002, r = 0.3, vol = 0.8 },
	{ s = "air", pitch = 1.5, to = 0.5, hold = 0.7, a = 0.03, r = 0.6, vol = 0.14, wet = true, min = 0.6 },
}, { far = true, gap = 0.05 })
-- your own broadside: the song steps back, and the dunes answer twice
def("broadside", "big", 0.04, {
	{ s = "rumble", pitch = 0.7, hold = 1.3, a = 0.02, r = 1.1, vol = 0.5 },
	{ s = "tone", semi = -27, to = 0.5, hold = 1, a = 0.01, r = 0.8, vol = 0.7 },
	{ s = "boom", pitch = 0.7, vol = 0.3, at = 0.75, high = -26, wet = true },
	{ s = "boom", pitch = 0.6, vol = 0.17, at = 1.35, high = -34, wet = true },
}, { duck = 0.45, duckTime = 0.8 })
def("impact", "world", 0.08, {
	{ s = "step2", pitch = 0.5, vol = 0.9 },
	{ s = "thud", pitch = 0.7, vol = 0.9, drive = 0.5 },
	{ s = "boom", pitch = 0.95, vol = 0.9, len = 2 },
	{ s = "tone", semi = -20, to = 0.35, hold = 0.3, a = 0.002, r = 0.25, vol = 0.6, min = 0.5 },
	{ s = "step", pitch = 0.65, vol = 0.6, at = 0.1 },
	{ s = "step2", pitch = 0.8, vol = 0.4, at = 0.21 },
	{ s = "splash", pitch = 0.7, vol = 0.2, at = 0.12, len = 0.7, high = -16 },
}, { far = true })
def("sand", "world", 0.12, {
	{ s = "splash", pitch = 0.62, vol = 0.45, high = -14, len = 1.2 },
	{ s = "thud", pitch = 0.6, vol = 0.5 },
	{ s = "air", pitch = 2.2, hold = 0.6, a = 0.04, r = 0.5, vol = 0.1 },
})
-- Raiders step dry and quick. Your giant lands: a body thump, the ground under it, then the sand running off.
def("leg", "world", 0.1, {
	{ s = "thud", pitch = 0.46, vol = 0.7, high = -10 },
	{ s = "splash", pitch = 0.9, vol = 0.1, len = 0.4, high = -20, low = -10 },
}, { gap = 0.05, far = true })
def("leg_own", "world", 0.05, {
	{ s = "thud", pitch = 0.38, vol = 0.95, high = -10 },
	{ s = "tone", semi = -31, to = 0.6, hold = 0.22, a = 0.004, r = 0.2, vol = 0.6 },
	{ s = "rumble", pitch = 0.6, hold = 0.4, a = 0.02, r = 0.34, vol = 0.3 },
	{ s = "air", pitch = 2.6, to = 0.7, hold = 0.42, a = 0.06, r = 0.32, vol = 0.09, at = 0.07 },
}, { gap = 0.06 })
def("sail", "world", 0.1, {
	{ s = "rise", pitch = 0.7, vol = 0.7 },
	{ s = "swish", pitch = 1.3, vol = 0.35, at = 0.05, len = 0.7 },
	{ s = "thud", pitch = 1, vol = 0.6, at = 0.16 },
	{ s = "air", pitch = 1.1, to = 1.7, hold = 1.2, a = 0.2, r = 0.9, vol = 0.2, at = 0.1, wet = true },
})
-- casting off: the canvas cracks open and one long surf-guitar slide
def("cast_off", "big", 0, {
	{ s = "rise", pitch = 0.6, vol = 0.8 },
	{ s = "thud", pitch = 0.7, vol = 0.9, at = 0.17 },
	{ s = "rumble", pitch = 0.6, hold = 1.4, a = 0.3, r = 1, vol = 0.35 },
	{ s = "tone", semi = -15, to = 2, hold = 0.5, a = 0.003, r = 0.12, vol = 0.24, drive = 0.6, trem = 7, at = 0.1 },
	{ s = "tone", semi = -3, hold = 1.3, a = 0.003, r = 1.1, vol = 0.26, drive = 0.6, trem = 7, at = 0.6, wet = true },
	{ s = "tone", semi = 4, hold = 1.3, a = 0.003, r = 1.1, vol = 0.18, drive = 0.6, trem = 7, at = 0.6, wet = true },
}, { duck = 0.5, duckTime = 1.2 })
def("rope", "world", 0.06, {
	{ s = "swish", pitch = 1.8, vol = 0.5, len = 0.8 },
	{ s = "step", pitch = 0.8, vol = 0.5 },
	{ s = "tone", semi = -8, to = 1.5, hold = 0.24, a = 0.003, r = 0.2, vol = 0.12, trem = 18 },
	{ s = "thud", pitch = 1.2, vol = 0.5, at = 0.24 },
})
def("slash", "world", 0.1, {
	{ s = "swish", pitch = 2.5, vol = 0.45, len = 0.5, low = -10 },
	{ s = "tone", semi = 22, to = 1.2, hold = 0.16, a = 0.02, r = 0.13, vol = 0.05 },
})
def(
	"clang",
	"world",
	0.08,
	mix({
		{ s = "step2", pitch = 1.4, vol = 0.6 },
		{ s = "thud", pitch = 1.4, vol = 0.6 },
	}, bronze(6, 0.24, 0.5))
)
def("collapse", "big", 0.03, {
	{ s = "bite", pitch = 0.5, vol = 0.14, high = -10 },
	{ s = "boom", pitch = 0.62, vol = 1 },
	{ s = "tone", semi = -12, to = 0.3, hold = 1.5, a = 0.02, r = 1, vol = 0.7, drive = 0.4 },
	{ s = "thud", pitch = 0.4, vol = 1, at = 0.5 },
	{ s = "step2", pitch = 0.4, vol = 0.9, at = 0.7 },
	{ s = "thud", pitch = 0.34, vol = 1, at = 0.95 },
	{ s = "rumble", pitch = 0.5, hold = 2.2, a = 0.3, r = 1.6, vol = 0.6, at = 0.4 },
	{ s = "splash", pitch = 0.4, vol = 0.7, at = 0.95, high = -12 },
	{ s = "air", pitch = 1.6, to = 0.5, hold = 1.8, a = 0.1, r = 1.5, vol = 0.2, at = 1, wet = true },
}, { duck = 0.7, duckTime = 1.6, far = true })
def(
	"crate",
	"world",
	0.06,
	mix({
		{ s = "step2", pitch = 0.7, vol = 0.8 },
		{ s = "thud", pitch = 0.9, vol = 0.7 },
		{ s = "step", pitch = 0.6, vol = 0.5, at = 0.08 },
	}, bronze(9, 0.12, 0.3, 0.06), bronze(13, 0.12, 0.3, 0.13), bronze(16, 0.14, 0.7, 0.2))
)
def("creak", "amb", 0.16, {
	{ s = "tone", semi = -26, to = 1.25, hold = 0.7, a = 0.1, r = 0.4, vol = 0.2, trem = 15, drive = 0.4, high = -16 },
	{ s = "step", pitch = 0.5, vol = 0.3, at = 0.3 },
	{ s = "swish", pitch = 0.9, vol = 0.12, at = 0.5, len = 0.6, high = -14 },
})

-- The loop: the hold, the way home, the captain on your wreck.
def("drum", "big", 0.01, {
	{ s = "step2", pitch = 0.6, vol = 0.5 },
	{ s = "thud", pitch = 0.45, vol = 1, drive = 0.3 },
	{ s = "tone", semi = -27, to = 0.6, hold = 0.4, a = 0.003, r = 0.35, vol = 0.8 },
	{ s = "boom", pitch = 1.5, vol = 0.3, len = 0.6, high = -14 },
}, { duck = 0.3, duckTime = 0.7 })
def(
	"home",
	"big",
	0,
	mix(
		{
			{ s = "step2", pitch = 0.6, vol = 0.8 },
			{ s = "boom", pitch = 0.8, vol = 0.9, len = 2.4 },
			{ s = "thud", pitch = 0.42, vol = 1, drive = 0.4 },
			{ s = "tone", semi = -27, to = 0.5, hold = 1, a = 0.004, r = 0.8, vol = 0.8 },
		},
		held("tone", { -15, -8, -3, 1 }, 0.5, 1.9, 0.05),
		held("choir", { -3, 1, 4, 9 }, 0.9, 2.4, 0.1),
		bronze(9, 0.2, 1.6, 0.1)
	),
	{ duck = 0.85, duckTime = 2.2 }
)
def(
	"count",
	"ui",
	0,
	mix(
		bronze(-3, 0.09, 0.2),
		bronze(1, 0.09, 0.2, 0.15),
		bronze(2, 0.1, 0.2, 0.3),
		bronze(4, 0.1, 0.2, 0.45),
		bronze(5, 0.11, 0.2, 0.6),
		bronze(9, 0.13, 0.6, 0.75)
	)
)
def(
	"offer",
	"big",
	0,
	mix(
		{ { s = "rise", pitch = 0.7, vol = 0.5 } },
		bronze(9, 0.2, 0.7),
		bronze(9, 0.2, 0.7, 0.24),
		bronze(16, 0.22, 1.6, 0.48),
		{ { s = "choir", semi = -3, hold = 1.6, a = 0.4, r = 1, vol = 0.3, chorus = 1, wet = true } }
	),
	{ duck = 0.5, duckTime = 1.4 }
)
def(
	"turn_home",
	"big",
	0,
	mix(
		{ { s = "rise", pitch = 0.7, vol = 0.6 }, { s = "thud", pitch = 0.6, vol = 0.7 } },
		held("tone", { -15, -8, -3 }, 0.4, 1.2, 0.1)
	)
)
def(
	"push_on",
	"big",
	0,
	mix({
		{ s = "thud", pitch = 0.5, vol = 1 },
		{ s = "thud", pitch = 0.5, vol = 1, at = 0.14 },
		{ s = "boom", pitch = 1.4, vol = 0.3, at = 0.28, len = 0.8 },
	}, held("tone", { -20, -15, -8 }, 0.6, 0.9, 0.28))
)
-- the horn of the captain who sank you
def("duel", "big", 0, {
	{ s = "thud", pitch = 0.4, vol = 1, drive = 0.4 },
	{ s = "rumble", pitch = 0.5, hold = 2.2, a = 0.2, r = 1.4, vol = 0.4 },
	{
		s = "tone",
		semi = -27,
		hold = 0.7,
		a = 0.05,
		r = 0.2,
		vol = 0.6,
		drive = 0.6,
		chorus = 0.8,
		at = 0.05,
		wet = true,
	},
	{ s = "tone", semi = -15, hold = 0.7, a = 0.05, r = 0.2, vol = 0.3, drive = 0.6, chorus = 0.8, at = 0.05 },
	{
		s = "tone",
		semi = -26,
		hold = 1.5,
		a = 0.05,
		r = 1,
		vol = 0.6,
		drive = 0.6,
		chorus = 0.8,
		at = 0.75,
		wet = true,
	},
	{ s = "tone", semi = -14, hold = 1.5, a = 0.05, r = 1, vol = 0.3, drive = 0.6, chorus = 0.8, at = 0.75 },
}, { duck = 0.75, duckTime = 2 })
def(
	"duel_won",
	"big",
	0,
	mix(
		{ { s = "boom", pitch = 1.1, vol = 0.6, len = 1.4 }, { s = "thud", pitch = 0.5, vol = 0.9 } },
		held("tone", { -15, -11, -8 }, 0.45, 0.35, 0.05),
		held("tone", { -10, -3, 2 }, 0.45, 0.35, 0.35),
		held("tone", { -15, -3, 1, 4 }, 0.55, 1.6, 0.65),
		bronze(9, 0.18, 1.2, 0.65)
	),
	{ duck = 0.7, duckTime = 1.8 }
)
-- raising your own wreck: the whole ship theme at last, brass on top and a choir under it
local raise: Layers = {
	{ s = "rumble", pitch = 0.6, hold = 2.6, a = 0.2, r = 1.6, vol = 0.5 },
	{ s = "step2", pitch = 0.6, vol = 0.8, at = 0.1 },
	{ s = "thud", pitch = 0.5, vol = 0.9 },
	{ s = "air", pitch = 0.7, to = 2.4, hold = 1.2, a = 0.9, r = 0.2, vol = 0.25 },
}
for i, semi in Audio.THEME do
	local at = 0.2 + (i - 1) * 0.2
	local hold = if i == 8 then 1.8 else 0.24
	table.insert(raise, {
		s = "tone" :: Sfx.Sample,
		semi = semi,
		hold = hold,
		a = 0.01,
		r = hold * 0.6,
		vol = 0.34,
		drive = 0.4,
		chorus = 0.6,
		at = at,
		wet = true,
	})
	table.insert(raise, {
		s = "tone" :: Sfx.Sample,
		semi = semi - 12,
		hold = hold,
		a = 0.01,
		r = hold * 0.6,
		vol = 0.26,
		drive = 0.3,
		at = at,
	})
end
def(
	"reclaim",
	"big",
	0,
	mix(raise, held("choir", { -15, -8, -3 }, 0.7, 1.6, 0.2), held("choir", { -15, -3, 1, 4, 9 }, 1, 2.6, 1.6)),
	{ duck = 0.85, duckTime = 3.4 }
)
-- how an ending feels before you read it
def(
	"page_won",
	"big",
	0,
	mix(held("tone", { -15, -11, -8 }, 0.35, 0.3, 0.1), held("tone", { -15, -8, -3, 1 }, 0.45, 1.6, 0.4))
)
def(
	"page_lost",
	"big",
	0,
	mix({
		{ s = "thud", pitch = 0.4, vol = 0.8 },
		{ s = "rumble", pitch = 0.5, hold = 1.8, a = 0.1, r = 1.4, vol = 0.35 },
	}, held("tone", { -15, -11 }, 0.36, 0.5, 0.1), held("tone", { -27, -14, -7 }, 0.42, 1.8, 0.6)),
	{ duck = 0.6, duckTime = 2 }
)
def(
	"level",
	"big",
	0,
	mix(
		bronze(-3, 0.16, 0.4),
		bronze(1, 0.16, 0.4, 0.1),
		bronze(4, 0.16, 0.4, 0.2),
		held("tone", { -15, -3, 1, 4 }, 0.5, 1.5, 0.32),
		held("choir", { -3, 1, 4, 9 }, 0.6, 1.8, 0.32)
	),
	{ duck = 0.7, duckTime = 1.8 }
)
def(
	"storm_wall",
	"big",
	0,
	mix({
		{ s = "boom", pitch = 0.5, vol = 1 },
		{ s = "rumble", pitch = 0.5, hold = 3.4, a = 0.4, r = 2.4, vol = 0.8 },
		{ s = "air", pitch = 0.6, to = 1.8, hold = 3, a = 1.2, r = 1.6, vol = 0.5, wet = true },
	}, held("choir", { -27, -26, -22 }, 1, 3.4, 0.2)),
	{ duck = 0.8, duckTime = 2.4 }
)

-- Desert surf in Phrygian dominant: a galloping bass under a driven guitar with a long echo, a choir pad
-- while the sand is quiet, and hand drums with low brass when raiders close in.
local song: Sfx.Song = {
	bpm = 104,
	scale = { 0, 1, 4, 5, 7, 8, 10 },
	root = -3,
	track = "main",
	voices = {
		{
			s = "tone",
			octave = -2,
			vol = 0.42,
			hold = 1.2,
			a = 0.004,
			r = 0.08,
			drive = 0.2,
			steps = "0..00.0.0..00.0.1..11.1.0..00.0.",
		},
		{
			s = "tone",
			octave = 0,
			vol = 0.13,
			hold = 1.8,
			a = 0.003,
			r = 0.16,
			drive = 0.6,
			echo = 0.6,
			steps = "................4.5.4.2.1...0.......2.4.5...4.2.1.2.1...0.......",
		},
		{
			s = "choir",
			octave = -1,
			vol = 0.13,
			hold = 30,
			a = 1.4,
			r = 1.6,
			chorus = 1,
			wide = 12,
			chord = { 4 },
			max = 1,
			steps = "0...............................1...............................",
		},
		{ s = "note", octave = 1, vol = 0.07, echo = 0.7, chance = 0.5, steps = "7.......4...........8...7......." },
		{ s = "thud", octave = 0, vol = 0.3, min = 1, high = -8, steps = "7.....7...7....." },
		{ s = "step2", octave = 0, vol = 0.24, min = 1, steps = "....7..7....7.77" },
		{
			s = "tone",
			octave = 0,
			vol = 0.11,
			min = 2,
			hold = 0.8,
			a = 0.003,
			r = 0.05,
			drive = 0.6,
			echo = 0.3,
			steps = "0000111144442211555544442222111100001111444455557777555544442211",
		},
		{
			s = "tone",
			octave = -1,
			vol = 0.16,
			min = 2,
			hold = 6,
			a = 0.03,
			r = 0.5,
			drive = 0.5,
			chorus = 0.8,
			chord = { 4 },
			steps = "0.......1.......0.......4...1...",
		},
		{ s = "thud", octave = -1, vol = 0.5, min = 2, steps = "0...0...0...0.0." },
	},
}

local player: Sfx.Player? = nil
local wind: Sfx.Loop? = nil
local canvas: Sfx.Loop? = nil
local storm: { { loop: Sfx.Loop, vol: number } } = {}
local worldLevel = Sfx.getLevel("world")
local inStorm = false

function Audio.start()
	if player then
		return
	end
	Sfx.place("canyon", 0.1)
	player = Sfx.music(song)
	wind = Sfx.loop({ s = "air", pitch = 0.55, vol = 0.1, high = -16, rec = "amb" }, nil, "amb")
	-- canvas and rigging: a slow flutter that only a moving ship has
	canvas = Sfx.loop({ s = "air", pitch = 1.9, vol = 0, low = -14, high = -12, trem = 5, rec = "amb2" }, nil, "amb")
end

function Audio.mood(level: number)
	if player then
		player.intensity(level)
	end
end

function Audio.wind(vol: number, pitch: number, speed: number?)
	if wind then
		wind.set(vol * 2.2, pitch, 0.6)
	end
	local v = speed or 0
	if canvas then
		canvas.set(math.min(0.16, v * 0.006), 1.5 + v * 0.02, 0.8)
	end
	if v > 6 and math.random() < 0.03 then
		Sfx.play("creak", { vol = 0.6 + math.random() * 0.4 })
	end
end

-- near: 0 = no storm in sight, 1 = the wall is here. A full minute of growing air and rumble, then a low
-- choir with the wall itself. Inside, the rest of the world goes dull.
function Audio.storm(near: number, inside: boolean)
	if near <= 0 and #storm == 0 then
		return
	end
	if #storm == 0 then
		local function add(layer: Sfx.Layer, vol: number)
			layer.vol = 0
			table.insert(storm, { loop = Sfx.loop(layer, nil, "ui"), vol = vol })
		end
		add({ s = "air", pitch = 0.8, low = -4, high = -10 }, 0.3)
		add({ s = "rumble", pitch = 0.45, high = -12 }, 0.55)
		for _, semi in { -27, -26, -22 } do
			add({ s = "choir", semi = semi, chorus = 1 }, 0.16)
		end
	end
	for i, e in storm do
		local k = if i <= 2 then near ^ 1.6 else math.clamp((near - 0.75) * 4, 0, 1)
		e.loop.set(e.vol * k, nil, 1)
	end
	if inside ~= inStorm then
		inStorm = inside
		Sfx.setLevel("world", worldLevel * (if inside then 0.6 else 1))
		if inside then
			Sfx.play("storm_wall")
		end
	end
	if near <= 0 then
		for _, e in storm do
			e.loop.stop(1.2)
		end
		table.clear(storm)
	end
end

-- Your wreck hums the ship theme on one lonely voice: slow, and louder the closer you walk.
local humAt, humStep = 0, 0
function Audio.hum(dist: number?)
	if not dist or dist > 700 then
		humStep = 0
		return
	end
	local now = os.clock()
	if now < humAt then
		return
	end
	local n = humStep % 10 + 1
	humAt = now + 0.85
	humStep += 1
	local semi = Audio.THEME[n]
	if semi then
		local k = 1 - dist / 700
		Sfx.chord(
			{ semi - 12 },
			1.5,
			{ a = 0.12, r = 0.9, vol = 0.05 + 0.2 * k * k, wide = 0, chorus = 0.2, echo = 0.7 },
			"world"
		)
	end
end

return Audio
