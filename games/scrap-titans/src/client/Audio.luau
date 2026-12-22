--!strict
-- The sound of the game: every recipe by name, the engine and servo loops, and a driving synth-rock
-- theme whose drums and lead come in as the fight heats up.
local Sfx = require(script.Parent.Kit.Sfx)

local Audio = {}
local def = Sfx.define

-- Interface: snapping plastic, clipped sprue gates, decal sheets.
def("hover", { layers = { { s = "step", pitch = 2.7, vol = 0.1 } }, gap = 0.05 })
def(
	"tap",
	{ layers = { { s = "step", pitch = 1.9, vol = 0.45 }, { s = "step2", pitch = 2.8, vol = 0.3, at = 0.035 } } }
)
def(
	"back",
	{ layers = { { s = "step2", pitch = 1.2, vol = 0.4 }, { s = "step", pitch = 0.9, vol = 0.25, at = 0.04 } } }
)
def("open", {
	layers = {
		{ s = "swish", pitch = 2.6, vol = 0.18, len = 0.4, low = -20 },
		{ s = "step", pitch = 1.4, vol = 0.4, at = 0.09 },
	},
})
def("snap", {
	layers = {
		{ s = "step", pitch = 1.5, vol = 0.8 },
		{ s = "thud", pitch = 2.6, vol = 0.35 },
		{ s = "note", semi = 24, vol = 0.12, at = 0.03 },
	},
	jitter = 0.1,
})
def(
	"unsnap",
	{ layers = { { s = "step2", pitch = 0.9, vol = 0.7 }, { s = "jump", pitch = 1.6, vol = 0.14 } }, jitter = 0.1 }
)
def("spray", { layers = { { s = "swish", pitch = 3.4, vol = 0.24, len = 0.7, low = -40, mid = -8 } }, jitter = 0.12 })
def("error", {
	layers = {
		{ s = "note", semi = -14, vol = 0.4, drive = 0.5 },
		{ s = "note", semi = -15, vol = 0.4, at = 0.1, drive = 0.5 },
	},
	gap = 0.2,
})
def("coin", {
	layers = { { s = "note", semi = 17, vol = 0.18 }, { s = "step", pitch = 2.4, vol = 0.3 } },
	jitter = 0.08,
	gap = 0.04,
})
def("tick", { layers = { { s = "step", pitch = 2.2, vol = 0.2 } }, gap = 0.03 })
def("stamp", {
	layers = { { s = "thud", pitch = 0.8, vol = 0.9 }, { s = "boom", pitch = 2.4, vol = 0.22, len = 0.5 } },
})
def("reward", {
	layers = {
		{ s = "note", semi = -5, vol = 0.3, drive = 0.3 },
		{ s = "note", semi = 2, vol = 0.3, at = 0.09, drive = 0.3 },
		{ s = "note", semi = 7, vol = 0.34, at = 0.18, drive = 0.3 },
		{ s = "note", semi = 14, vol = 0.4, at = 0.3, echo = 0.7 },
		{ s = "thud", pitch = 0.9, vol = 0.6, at = 0.3 },
	},
})
def("count", { layers = { { s = "note", semi = 0, vol = 0.45, drive = 0.4 }, { s = "thud", pitch = 1, vol = 0.6 } } })
def("go", {
	layers = {
		{ s = "note", semi = 12, vol = 0.5, drive = 0.4, echo = 0.6 },
		{ s = "note", semi = 7, vol = 0.4, drive = 0.4 },
		{ s = "boom", pitch = 1.5, vol = 0.4, len = 0.9 },
	},
})
def("logo", {
	layers = {
		{ s = "boom", pitch = 0.62, vol = 0.9 },
		{ s = "thud", pitch = 0.42, vol = 1, echo = 0.6 },
		{ s = "note", semi = -17, vol = 0.5, echo = 0.8, drive = 0.5 },
	},
})

-- Machines.
def("stomp", {
	layers = {
		{ s = "thud", pitch = 0.62, vol = 0.75 },
		{ s = "step", pitch = 0.5, vol = 0.5 },
		{ s = "jump", pitch = 0.45, vol = 0.1, at = 0.05 },
	},
	jitter = 0.08,
	gap = 0.05,
	group = "world",
})
def("blaster", {
	layers = {
		{ s = "boom", pitch = 3.2, vol = 0.5, len = 0.5, low = -10 },
		{ s = "bite", pitch = 2.6, vol = 0.22, len = 0.1, drive = 0.4 },
		{ s = "note", semi = -7, vol = 0.12, len = 0.05, drive = 0.6 },
	},
	jitter = 0.07,
	gap = 0.03,
	group = "world",
})
def("rail", {
	layers = {
		{ s = "note", semi = 26, vol = 0.3, drive = 0.5 },
		{ s = "boom", pitch = 1.9, vol = 0.8, len = 1.2, echo = 0.6 },
		{ s = "swish", pitch = 3.5, vol = 0.3, len = 0.6, low = -20 },
	},
	jitter = 0.04,
	group = "world",
})
def("mortar", {
	layers = { { s = "thud", pitch = 0.5, vol = 1 }, { s = "boom", pitch = 1.4, vol = 0.45, len = 0.5 } },
	jitter = 0.06,
	group = "world",
})
def("arc", {
	layers = {
		{ s = "bite", pitch = 3.2, vol = 0.3, drive = 0.8, low = -30 },
		{ s = "bite", pitch = 2.4, vol = 0.25, at = 0.06, drive = 0.8, low = -30 },
		{ s = "note", semi = 31, vol = 0.14, len = 0.06, drive = 0.8 },
	},
	jitter = 0.14,
	gap = 0.06,
	group = "world",
})
def("ping", {
	layers = { { s = "note", semi = 22, vol = 0.18 }, { s = "step", pitch = 2.1, vol = 0.5 } },
	jitter = 0.16,
	gap = 0.03,
	group = "world",
})
def("hitmark", {
	layers = { { s = "step", pitch = 2.5, vol = 0.4 }, { s = "note", semi = 26, vol = 0.1, len = 0.04 } },
	jitter = 0.05,
	gap = 0.03,
})
def("break", {
	layers = {
		{ s = "thud", pitch = 1.3, vol = 0.7 },
		{ s = "note", semi = 15, vol = 0.25, drive = 0.6 },
		{ s = "bite", pitch = 1.1, vol = 0.22, drive = 0.5 },
	},
	jitter = 0.12,
	gap = 0.05,
	group = "world",
})
-- Metal giving way: a falling screech, a crack, then the weight landing.
def("shear", {
	layers = {
		{ s = "bite", pitch = 0.8, vol = 0.6, drive = 0.85, low = -12 },
		{ s = "voice", pitch = 2.7, vol = 0.18, drive = 0.9, low = -30 },
		{ s = "note", semi = 8, vol = 0.35, drive = 0.8, at = 0.04 },
		{ s = "note", semi = 1, vol = 0.35, drive = 0.8, at = 0.13 },
		{ s = "boom", pitch = 1.5, vol = 0.7, at = 0.05, echo = 0.4 },
		{ s = "thud", pitch = 0.5, vol = 0.9, at = 0.42 },
	},
	jitter = 0.06,
	gap = 0.1,
	group = "world",
})
def("explosion", {
	layers = {
		{ s = "boom", vol = 1 },
		{ s = "thud", pitch = 0.45, vol = 1 },
		{ s = "bite", pitch = 0.6, vol = 0.2, drive = 0.7 },
	},
	jitter = 0.08,
	gap = 0.04,
	group = "world",
})
def("dash", {
	layers = {
		{ s = "swish", pitch = 1.5, vol = 0.7, len = 0.8 },
		{ s = "boom", pitch = 2.6, vol = 0.4, len = 0.5 },
	},
	jitter = 0.06,
	group = "world",
})
def("magnet", {
	layers = {
		{ s = "note", semi = -12, vol = 0.4, drive = 0.8 },
		{ s = "note", semi = -5, vol = 0.4, drive = 0.8, at = 0.07 },
		{ s = "note", semi = 0, vol = 0.4, drive = 0.8, at = 0.14 },
		{ s = "thud", pitch = 1.1, vol = 1, at = 0.3 },
		{ s = "note", semi = 19, vol = 0.3, at = 0.3 },
	},
	group = "world",
})
def("swing", {
	layers = { { s = "swish", pitch = 0.85, vol = 1, len = 0.7, at = 0.12 }, { s = "jump", pitch = 0.4, vol = 0.2 } },
	jitter = 0.05,
	group = "world",
})
def("clubhit", {
	layers = {
		{ s = "thud", pitch = 0.42, vol = 1 },
		{ s = "boom", pitch = 1.2, vol = 0.9 },
		{ s = "note", semi = 10, vol = 0.5, drive = 0.6, echo = 0.5 },
		{ s = "note", semi = 17, vol = 0.35, drive = 0.3, echo = 0.5 },
	},
	group = "world",
})
def("hurt", {
	layers = { { s = "thud", pitch = 0.9, vol = 0.7 }, { s = "bite", pitch = 0.9, vol = 0.2, drive = 0.6 } },
	jitter = 0.1,
	gap = 0.08,
})
def("alarm", {
	layers = {
		{ s = "note", semi = 9, vol = 0.3, drive = 0.5 },
		{ s = "note", semi = 9, vol = 0.3, drive = 0.5, at = 0.2 },
		{ s = "note", semi = 9, vol = 0.3, drive = 0.5, at = 0.4 },
	},
	gap = 1,
})
def("horn", {
	layers = {
		{ s = "note", semi = -24, vol = 0.8, drive = 0.8, echo = 0.8 },
		{ s = "note", semi = -17, vol = 0.6, drive = 0.8, echo = 0.8 },
		{ s = "boom", pitch = 0.5, vol = 0.5 },
	},
	gap = 1,
})

local song: Sfx.Player? = nil
local want = 0.2
-- D minor drive at 132: palm-muted bass, a kick made from the stomp, a brassy lead over the top.
function Audio.music()
	if song then
		return
	end
	song = Sfx.music({
		bpm = 132,
		scale = { 0, 2, 3, 5, 7, 8, 10 },
		root = -5,
		voices = {
			{ s = "note", steps = "0.0.0.0.0.0.2.3.0.0.0.0.5.5.4.3.", octave = -2, vol = 0.5, low = 4, high = -8 },
			{ s = "note", steps = "0...4...2...4...5...4...3...2...", octave = 0, vol = 0.12, echo = 0.7, high = -6 },
			{ s = "thud", steps = "0...0...0...0...0...0...0...0.0.", octave = -1, vol = 0.5, min = 0.35 },
			{ s = "step", steps = "..0...0...0...0...0...0...0...00", octave = 1, vol = 0.28, min = 0.35 },
			{
				s = "bite",
				steps = "....0.......0.......0.......0...",
				octave = 1,
				vol = 0.14,
				len = 0.12,
				low = -20,
				min = 0.6,
			},
			{ s = "note", steps = "7..6..4.7..6..8.9...8..7.6..4...", octave = 0, vol = 0.24, echo = 0.4, min = 0.6 },
			{ s = "note", steps = "0.4.7.4.0.4.7.4.5.2.7.2.3.5.7.5.", octave = 1, vol = 0.09, min = 0.8 },
		},
	})
	Audio.intensity(want)
end

function Audio.intensity(n: number)
	want = n
	if song then
		song.intensity(n)
	end
end

return Audio
