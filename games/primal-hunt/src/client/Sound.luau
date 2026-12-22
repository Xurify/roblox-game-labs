--!strict
-- Hand drums, wood, wet teeth. Every noise in the forest is a recipe here.
local Sfx = require(script.Parent.Kit.Sfx)
local State = require(script.Parent.State)

local Sound = {}

local d = Sfx.define
d("shotSnarer", {
	layers = {
		{ s = "thud", pitch = 2.3, vol = 0.5 },
		{ s = "step", pitch = 0.7, vol = 0.5 },
		{ s = "swish", pitch = 3, vol = 0.1, len = 0.15 },
	},
	jitter = 0.09,
	gap = 0.05,
})
d("shotMender", {
	layers = { { s = "note", semi = 9, vol = 0.12 }, { s = "thud", pitch = 2.7, vol = 0.35 } },
	jitter = 0.06,
	gap = 0.05,
})
d("shotWarden", {
	layers = { { s = "thud", pitch = 1.7, vol = 0.55 }, { s = "bite", pitch = 2.6, vol = 0.1, len = 0.08 } },
	jitter = 0.08,
	gap = 0.05,
})
d("shotStriker", {
	layers = { { s = "boom", pitch = 3.4, vol = 0.25, len = 0.25 }, { s = "thud", pitch = 1.3, vol = 0.6 } },
	jitter = 0.08,
	gap = 0.05,
})
d("thunk", {
	layers = {
		{ s = "thud", pitch = 1.6, vol = 0.4 },
		{ s = "bite", pitch = 1.4, vol = 0.16, len = 0.1, low = -10 },
	},
	jitter = 0.12,
	gap = 0.06,
})
d("harpoon", {
	layers = {
		{ s = "swish", pitch = 2.4, vol = 0.5, len = 0.3 },
		{ s = "thud", pitch = 0.9, vol = 0.9 },
		{ s = "note", semi = -12, vol = 0.35, echo = 0.4 },
		{ s = "bite", pitch = 0.9, vol = 0.3, at = 0.12, len = 0.3 },
	},
})
d("jet", {
	layers = {
		{ s = "swish", pitch = 1.5, vol = 0.5, len = 0.5 },
		{ s = "fall", pitch = 2.2, vol = 0.3, len = 0.4 },
	},
	jitter = 0.06,
})
d("chomp", {
	layers = {
		{ s = "bite", pitch = 0.8, vol = 0.6, low = 4 },
		{ s = "step", pitch = 0.5, vol = 0.6, at = 0.05 },
		{ s = "splash", pitch = 1.8, vol = 0.12, len = 0.3 },
	},
	jitter = 0.12,
	gap = 0.2,
})
d("claw", {
	layers = {
		{ s = "swish", pitch = 2.1, vol = 0.5, len = 0.35 },
		{ s = "bite", pitch = 1.2, vol = 0.35, at = 0.05, len = 0.2 },
	},
	jitter = 0.1,
})
d("roar", {
	layers = {
		{ s = "voice", pitch = 0.2, vol = 1, echo = 0.7, drive = 0.55, low = 6 },
		{ s = "voice", pitch = 0.27, vol = 0.7, echo = 0.6, drive = 0.7, at = 0.05 },
		{ s = "bite", pitch = 0.3, vol = 0.8, drive = 0.5, low = 6 },
		{ s = "boom", pitch = 0.6, vol = 0.35, high = -30 },
	},
	jitter = 0.05,
})
d("bigRoar", {
	layers = {
		{ s = "voice", pitch = 0.13, vol = 1, echo = 1, drive = 0.6, low = 8 },
		{ s = "voice", pitch = 0.17, vol = 0.9, echo = 0.8, drive = 0.75, at = 0.08 },
		{ s = "bite", pitch = 0.2, vol = 1, drive = 0.6, low = 8 },
		{ s = "boom", pitch = 0.45, vol = 0.8 },
	},
})
d("farRoar", {
	layers = {
		{ s = "voice", pitch = 0.18, vol = 0.4, echo = 1, drive = 0.3, high = -24 },
		{ s = "voice", pitch = 0.23, vol = 0.25, echo = 1, high = -20, at = 0.1 },
	},
	jitter = 0.1,
	group = "world",
})
d(
	"footfall1",
	{ layers = { { s = "step", pitch = 0.7, vol = 0.35 }, { s = "thud", pitch = 1.3, vol = 0.16 } }, jitter = 0.12 }
)
d("footfall2", { layers = { { s = "thud", pitch = 0.7, vol = 0.55 } }, jitter = 0.1 })
d("footfall3", {
	layers = {
		{ s = "thud", pitch = 0.42, vol = 1, low = 6 },
		{ s = "boom", pitch = 1.1, vol = 0.18, len = 0.6, high = -30 },
	},
	jitter = 0.08,
})
d("stepSoft", { layers = { { s = "step", pitch = 0.8, vol = 0.16 } }, jitter = 0.2 })
d("cocoon", {
	layers = {
		{ s = "swish", pitch = 0.4, vol = 0.6 },
		{ s = "voice", pitch = 0.1, vol = 0.5, echo = 0.8 },
		{ s = "bite", pitch = 0.4, vol = 0.4, at = 0.3 },
	},
})
d("burst", {
	layers = {
		{ s = "boom", pitch = 0.6, vol = 1, echo = 0.4 },
		{ s = "bite", pitch = 0.45, vol = 0.9 },
		{ s = "splash", pitch = 0.6, vol = 0.6 },
		{ s = "thud", pitch = 0.35, vol = 1, low = 8 },
	},
})
d("crack", {
	layers = {
		{ s = "bite", pitch = 2.4, vol = 0.5 },
		{ s = "note", semi = 24, vol = 0.3, echo = 0.7 },
		{ s = "note", semi = 19, vol = 0.25, at = 0.05, echo = 0.7 },
		{ s = "boom", pitch = 1.6, vol = 0.5 },
	},
})
d("cage", {
	layers = {
		{ s = "note", semi = -5, vol = 0.5, echo = 0.8 },
		{ s = "note", semi = 2, vol = 0.4, at = 0.07, echo = 0.8 },
		{ s = "note", semi = 7, vol = 0.4, at = 0.14, echo = 0.8 },
		{ s = "thud", pitch = 0.5, vol = 1 },
	},
})
d("heal", {
	layers = {
		{ s = "note", semi = 7, vol = 0.25, echo = 0.7 },
		{ s = "note", semi = 11, vol = 0.25, at = 0.07, echo = 0.7 },
		{ s = "note", semi = 14, vol = 0.3, at = 0.14, echo = 0.8 },
		{ s = "rise", pitch = 1.2, vol = 0.4 },
	},
})
d("shield", {
	layers = {
		{ s = "note", semi = -2, vol = 0.4, echo = 0.5 },
		{ s = "note", semi = 5, vol = 0.3, at = 0.05 },
		{ s = "thud", pitch = 1.1, vol = 0.6 },
	},
})
d("breath", {
	layers = {
		{ s = "fall", pitch = 0.9, vol = 0.8, len = 1.1, drive = 0.3 },
		{ s = "boom", pitch = 1.2, vol = 0.4 },
		{ s = "voice", pitch = 0.3, vol = 0.4, drive = 0.5 },
	},
})
d(
	"burrow",
	{ layers = { { s = "splash", pitch = 0.5, vol = 0.5, high = -20 }, { s = "thud", pitch = 0.5, vol = 0.8 } } }
)
d("down", {
	layers = {
		{ s = "thud", pitch = 0.6, vol = 0.9 },
		{ s = "note", semi = -10, vol = 0.4, echo = 0.7 },
		{ s = "note", semi = -17, vol = 0.4, at = 0.16, echo = 0.7 },
	},
})
d("rally", {
	layers = {
		{ s = "note", semi = 0, vol = 0.35 },
		{ s = "note", semi = 7, vol = 0.35, at = 0.09 },
		{ s = "note", semi = 12, vol = 0.4, at = 0.18, echo = 0.6 },
	},
})
d("dummy", {
	layers = {
		{ s = "thud", pitch = 1, vol = 0.8 },
		{ s = "step", pitch = 0.55, vol = 0.7 },
		{ s = "swish", pitch = 2.2, vol = 0.15, len = 0.2 },
	},
	jitter = 0.12,
	gap = 0.06,
})
d("ready", { layers = { { s = "note", semi = 14, vol = 0.16 } }, group = "ui" })
d("hide", {
	layers = {
		{ s = "swish", pitch = 2.6, vol = 0.22, len = 0.25, low = -12 },
		{ s = "step2", pitch = 1.1, vol = 0.3 },
	},
	jitter = 0.1,
	group = "ui",
})
d("drum", {
	layers = { { s = "thud", pitch = 0.62, vol = 0.7, low = 5 }, { s = "step", pitch = 0.4, vol = 0.4 } },
	jitter = 0.04,
	group = "ui",
})
d("bigDrum", {
	layers = {
		{ s = "thud", pitch = 0.36, vol = 1, low = 8, echo = 0.5 },
		{ s = "boom", pitch = 0.8, vol = 0.25, high = -30 },
	},
	group = "ui",
})
d("refuse", {
	layers = { { s = "step2", pitch = 0.6, vol = 0.45 }, { s = "note", semi = -14, vol = 0.18 } },
	gap = 0.15,
	group = "ui",
})
d("birds", {
	layers = {
		{ s = "swish", pitch = 3, vol = 0.3, low = -20 },
		{ s = "voice", pitch = 3.1, vol = 0.1, at = 0.1 },
		{ s = "voice", pitch = 3.6, vol = 0.08, at = 0.24 },
	},
	jitter = 0.2,
})

local song = nil :: any
local moonSong = nil :: any
local level = 0
function Sound.start()
	local ok, wind = pcall(Sfx.loop, { s = "fall", pitch = 0.45, vol = 0.12, high = -18 } :: any, nil, "world")
	if ok and wind then
		(wind :: any).set(0.12)
	end
	song = Sfx.music({
		bpm = 92,
		scale = Sfx.Scales.dorian,
		root = -10,
		voices = {
			{ s = "thud", steps = "0.....0...0.....", octave = -1, vol = 0.8, low = 6 },
			{ s = "step", steps = "..0.0..0..0.0.00", vol = 0.35, min = 0.35, chance = 0.85 },
			{ s = "thud", steps = "0..0..0.0..0.0..", octave = 0, vol = 0.55, min = 0.6 },
			{ s = "note", steps = "0.......4.......3.......2.......", octave = 0, vol = 0.2, echo = 0.9 },
			{
				s = "note",
				steps = "......7...5.........4...2.......",
				octave = 1,
				vol = 0.12,
				echo = 0.9,
				chance = 0.6,
			},
			{ s = "voice", steps = "0...............", octave = -2, vol = 0.16, echo = 1, min = 0.5, high = -20 },
		},
	} :: any)
	if song then
		(song :: any).intensity(0.2)
	end
end

-- 0 = the porch at night, 1 = it is right on top of you.
function Sound.heat(n: number)
	if song and math.abs(n - level) > 0.04 then
		level = n
		song.intensity(n)
	end
end

function Sound.bloodMoon(on: boolean)
	if on and not moonSong then
		moonSong = Sfx.music({
			bpm = 46,
			scale = Sfx.Scales.phrygian,
			root = -14,
			voices = {
				{ s = "voice", steps = "0...1...0...3...", octave = -1, vol = 0.22, echo = 1, high = -16 },
				{ s = "voice", steps = "4...4...5...4...", octave = -1, vol = 0.16, echo = 1, high = -16 },
			},
		} :: any)
	elseif not on and moonSong then
		moonSong.stop()
		moonSong = nil
	end
end

State.on("returnedToLodge", function()
	Sound.heat(0.2)
	Sound.bloodMoon(false)
end)

return Sound
