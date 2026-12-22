--!strict
-- Audio: every sound recipe in the game, the wind bed and the desert-surf theme.
local Sfx = require(script.Parent.Kit.Sfx)

local Audio = {}

local function def(name: string, group: Sfx.Group, jitter: number, layers: { Sfx.Layer }, gap: number?)
	Sfx.define(name, { layers = layers, jitter = jitter, group = group, gap = gap })
end

-- Interface: paper, wood blocks and coins.
def("ui_hover", "ui", 0.08, { { s = "step", pitch = 1.9, vol = 0.16 } }, 0.04)
def("ui_click", "ui", 0.05, {
	{ s = "step2", pitch = 1.15, vol = 0.5 },
	{ s = "thud", pitch = 1.9, vol = 0.22, len = 0.1 },
})
def("ui_page", "ui", 0.06, {
	{ s = "swish", pitch = 2.1, vol = 0.3, len = 0.5, low = -20 },
	{ s = "rise", pitch = 1.6, vol = 0.25, at = 0.03 },
})
def("ui_close", "ui", 0.06, { { s = "swish", pitch = 2.7, vol = 0.2, len = 0.4, low = -20 } })
def("ui_stamp", "ui", 0.04, {
	{ s = "thud", pitch = 0.9, vol = 0.8 },
	{ s = "step2", pitch = 0.7, vol = 0.6 },
	{ s = "boom", pitch = 2.2, vol = 0.14, len = 0.5, high = -20 },
})
def("ui_no", "ui", 0.02, {
	{ s = "note", semi = -13, vol = 0.4, drive = 0.3 },
	{ s = "note", semi = -14, vol = 0.4, at = 0.09, drive = 0.3 },
})
def("ui_coin", "ui", 0.03, {
	{ s = "note", semi = 17, vol = 0.24 },
	{ s = "note", semi = 24, vol = 0.24, at = 0.055, echo = 0.2 },
}, 0.05)
def("ui_note", "ui", 0.03, {
	{ s = "note", semi = 5, vol = 0.26 },
	{ s = "swish", pitch = 2.4, vol = 0.14, len = 0.3, low = -20 },
})

-- World.
def("cannon", "world", 0.08, {
	{ s = "boom", pitch = 1.35, vol = 0.9, len = 1.8 },
	{ s = "thud", pitch = 0.55, vol = 1, drive = 0.4 },
	{ s = "bite", pitch = 0.8, vol = 0.12, high = -8 },
})
def("impact", "world", 0.08, {
	{ s = "boom", pitch = 0.95, vol = 1, len = 2 },
	{ s = "thud", pitch = 0.75, vol = 0.8, drive = 0.5 },
	{ s = "step2", pitch = 0.5, vol = 0.8, at = 0.03 },
	{ s = "step", pitch = 0.65, vol = 0.6, at = 0.1 },
})
def("sand", "world", 0.12, {
	{ s = "splash", pitch = 0.62, vol = 0.45, high = -14, len = 1.2 },
	{ s = "thud", pitch = 0.6, vol = 0.5 },
})
def("leg", "world", 0.1, {
	{ s = "thud", pitch = 0.42, vol = 0.8, high = -10 },
	{ s = "splash", pitch = 0.9, vol = 0.1, len = 0.4, high = -20, low = -10 },
}, 0.05)
def("sail", "world", 0.1, {
	{ s = "rise", pitch = 0.7, vol = 0.7 },
	{ s = "swish", pitch = 1.3, vol = 0.35, at = 0.05, len = 0.7 },
	{ s = "thud", pitch = 1.1, vol = 0.4, at = 0.16 },
})
def("rope", "world", 0.06, {
	{ s = "swish", pitch = 1.8, vol = 0.5, len = 0.8 },
	{ s = "step", pitch = 0.8, vol = 0.5 },
	{ s = "thud", pitch = 1.2, vol = 0.5, at = 0.24 },
})
def("slash", "world", 0.1, { { s = "swish", pitch = 2.5, vol = 0.45, len = 0.5, low = -10 } })
def("clang", "world", 0.08, {
	{ s = "note", semi = 9, vol = 0.32, drive = 0.5, echo = 0.2 },
	{ s = "note", semi = 14.4, vol = 0.22, drive = 0.5 },
	{ s = "thud", pitch = 1.4, vol = 0.6 },
})
def("collapse", "world", 0.03, {
	{ s = "boom", pitch = 0.62, vol = 1 },
	{ s = "splash", pitch = 0.4, vol = 0.8, at = 0.35, high = -12 },
	{ s = "thud", pitch = 0.4, vol = 1, at = 0.5 },
	{ s = "thud", pitch = 0.34, vol = 1, at = 0.95 },
	{ s = "step2", pitch = 0.4, vol = 0.9, at = 0.7 },
})
def("crate", "world", 0.06, {
	{ s = "step2", pitch = 0.7, vol = 0.8 },
	{ s = "thud", pitch = 1, vol = 0.6 },
	{ s = "note", semi = 12, vol = 0.2, at = 0.05 },
	{ s = "note", semi = 16, vol = 0.2, at = 0.11 },
	{ s = "note", semi = 19, vol = 0.24, at = 0.17, echo = 0.3 },
})
def("creak", "world", 0.2, {
	{ s = "voice", pitch = 0.24, vol = 0.1, high = -20, low = -6 },
	{ s = "step", pitch = 0.5, vol = 0.3 },
})
def("footstep", "world", 0.14, { { s = "step", pitch = 0.9, vol = 0.3 } }, 0.1)

-- Desert surf in Phrygian dominant: a galloping bass, a twangy lead with echo, and hand drums that
-- join when enemies close in.
local song: Sfx.Song = {
	bpm = 104,
	scale = { 0, 1, 4, 5, 7, 8, 10 },
	root = -3,
	voices = {
		{ s = "note", octave = -2, vol = 0.5, high = -14, steps = "0..00.0.0..00.0.1..11.1.0..00.0." },
		{
			s = "note",
			octave = 0,
			vol = 0.2,
			echo = 0.45,
			steps = "................4.5.4.2.1...0.......2.4.5...4.2.1.2.1...0.......",
		},
		{
			s = "note",
			octave = 1,
			vol = 0.09,
			echo = 0.6,
			chance = 0.55,
			steps = "7.......4...........8...7.......",
		},
		{ s = "thud", octave = 0, vol = 0.3, min = 1, high = -8, steps = "7.....7...7....." },
		{ s = "step2", octave = 0, vol = 0.24, min = 1, steps = "....7..7....7.77" },
		{
			s = "note",
			octave = 0,
			vol = 0.17,
			min = 2,
			echo = 0.25,
			steps = "0000111144442211555544442222111100001111444455557777555544442211",
		},
		{ s = "thud", octave = -1, vol = 0.5, min = 2, steps = "0...0...0...0.0." },
	},
}

local player: Sfx.Player? = nil
local wind: Sfx.Loop? = nil
function Audio.start()
	if player then
		return
	end
	player = Sfx.music(song)
	wind = Sfx.loop({ s = "fall", pitch = 0.55, vol = 0.1, high = -16 }, nil, "world")
end

function Audio.mood(level: number)
	if player then
		player.intensity(level)
	end
end

function Audio.wind(vol: number, pitch: number)
	if wind then
		wind.set(vol, pitch, 0.6)
	end
end

return Audio
