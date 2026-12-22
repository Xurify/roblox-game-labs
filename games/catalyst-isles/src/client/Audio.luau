--!strict
-- The sound of the isles: ceramic clinks, one voice per element, and a bright theme in three.
local Sfx = require(script.Parent.Kit.Sfx)

local Audio = {}

local define = Sfx.define

-- Interface: a glazed tile being set down, brushed or bumped.
define("press", {
	layers = {
		{ s = "note", semi = 14, vol = 0.2, len = 0.06 },
		{ s = "step", pitch = 2.1, vol = 0.4 },
		{ s = "thud", pitch = 2.6, vol = 0.14 },
	},
	jitter = 0.03,
	group = "ui",
})
define("brush", { layers = { { s = "step2", pitch = 3, vol = 0.09 } }, jitter = 0.1, gap = 0.05, group = "ui" })
define("dull", {
	layers = { { s = "thud", pitch = 1.5, vol = 0.35 }, { s = "note", semi = -8, vol = 0.16, len = 0.07 } },
	gap = 0.15,
	group = "ui",
})
define("page", {
	layers = {
		{ s = "swish", pitch = 2.6, vol = 0.18, len = 0.4, low = -12 },
		{ s = "note", semi = 12, vol = 0.16, at = 0.05 },
		{ s = "note", semi = 19, vol = 0.14, at = 0.1, echo = 0.4 },
	},
	group = "ui",
})
define("shut", {
	layers = { { s = "step2", pitch = 1.5, vol = 0.4 }, { s = "note", semi = 7, vol = 0.14, len = 0.06 } },
	group = "ui",
})
define("unlock", {
	layers = {
		{ s = "boom", pitch = 1.5, vol = 0.25, len = 0.9 },
		{ s = "note", semi = 0, vol = 0.3 },
		{ s = "note", semi = 7, vol = 0.3, at = 0.09 },
		{ s = "note", semi = 12, vol = 0.32, at = 0.18 },
		{ s = "note", semi = 16, vol = 0.34, at = 0.27 },
		{ s = "note", semi = 19, vol = 0.36, at = 0.36, echo = 0.8 },
		{ s = "note", semi = 24, vol = 0.3, at = 0.5, echo = 0.8 },
	},
	group = "ui",
})
define("discover", {
	layers = {
		{ s = "swish", pitch = 2.2, vol = 0.2, len = 0.5 },
		{ s = "note", semi = 9, vol = 0.24, at = 0.06 },
		{ s = "note", semi = 14, vol = 0.26, at = 0.14 },
		{ s = "note", semi = 21, vol = 0.24, at = 0.22, echo = 0.6 },
	},
	group = "ui",
})

-- Gauntlets.
define("Fire", {
	layers = {
		{ s = "swish", pitch = 0.85, vol = 0.55, len = 0.5, high = -6 },
		{ s = "bite", pitch = 0.6, vol = 0.18, len = 0.3, high = -14 },
		{ s = "thud", pitch = 1.1, vol = 0.5 },
	},
	jitter = 0.08,
})
define("Frost", {
	layers = {
		{ s = "note", semi = 26, vol = 0.24, echo = 0.4 },
		{ s = "note", semi = 31, vol = 0.18, at = 0.04 },
		{ s = "bite", pitch = 2.4, vol = 0.16, at = 0.1, low = -20 },
		{ s = "step", pitch = 1.3, vol = 0.6, at = 0.12 },
	},
	jitter = 0.05,
})
define("Storm", {
	layers = {
		{ s = "bite", pitch = 2.9, vol = 0.35, len = 0.12, low = -18 },
		{ s = "bite", pitch = 2.1, vol = 0.25, len = 0.14, at = 0.05, low = -18 },
		{ s = "boom", pitch = 2.6, vol = 0.32, len = 0.7 },
	},
	jitter = 0.1,
})
define("Toxic", {
	layers = {
		{ s = "splash", pitch = 1.7, vol = 0.35, len = 0.8 },
		{ s = "jump", pitch = 0.5, vol = 0.4 },
		{ s = "jump", pitch = 0.62, vol = 0.3, at = 0.14 },
	},
	jitter = 0.08,
})
define("Wind", {
	layers = {
		{ s = "swish", pitch = 1.5, vol = 0.6, low = -10 },
		{ s = "swish", pitch = 2.3, vol = 0.3, at = 0.09, low = -16 },
	},
	jitter = 0.08,
})
define("Stone", {
	layers = {
		{ s = "thud", pitch = 0.5, vol = 1 },
		{ s = "boom", pitch = 1.9, vol = 0.35, len = 0.7 },
		{ s = "step2", pitch = 0.6, vol = 0.8, at = 0.05 },
		{ s = "step", pitch = 0.8, vol = 0.7, at = 0.12 },
	},
	jitter = 0.06,
})

-- Impacts and events.
define("tick", {
	layers = { { s = "note", semi = 19, vol = 0.2, len = 0.05 }, { s = "thud", pitch = 1.9, vol = 0.4 } },
	jitter = 0.06,
	gap = 0.04,
})
define("crackle", {
	layers = {
		{ s = "step", pitch = 1.4, vol = 0.7 },
		{ s = "note", semi = 22, vol = 0.18, at = 0.03 },
		{ s = "step2", pitch = 1.8, vol = 0.6, at = 0.06 },
		{ s = "note", semi = 17, vol = 0.14, at = 0.1 },
		{ s = "step", pitch = 2.2, vol = 0.4, at = 0.14 },
	},
	jitter = 0.1,
	gap = 0.05,
})
define("ouch", {
	layers = { { s = "thud", pitch = 0.9, vol = 0.8 }, { s = "note", semi = -12, vol = 0.22, len = 0.1 } },
	jitter = 0.08,
	gap = 0.12,
})
define("shatter", {
	layers = {
		{ s = "thud", pitch = 0.7, vol = 0.9 },
		{ s = "note", semi = 24, vol = 0.24 },
		{ s = "note", semi = 19, vol = 0.22, at = 0.05 },
		{ s = "note", semi = 14, vol = 0.22, at = 0.1 },
		{ s = "step", pitch = 1.1, vol = 0.8, at = 0.05 },
		{ s = "step2", pitch = 1.3, vol = 0.7, at = 0.13 },
		{ s = "step", pitch = 1.6, vol = 0.5, at = 0.22 },
	},
	jitter = 0.05,
})
define("blast", {
	layers = {
		{ s = "boom", pitch = 1, vol = 0.95 },
		{ s = "thud", pitch = 0.45, vol = 1 },
		{ s = "step", pitch = 1, vol = 0.8, at = 0.06 },
		{ s = "note", semi = 7, vol = 0.12, at = 0.02, echo = 0.8 },
	},
	jitter = 0.05,
	gap = 0.05,
})
define("mix", {
	layers = {
		{ s = "boom", pitch = 1.7, vol = 0.5, len = 1 },
		{ s = "swish", pitch = 1.2, vol = 0.4 },
		{ s = "note", semi = 12, vol = 0.24, echo = 0.5 },
		{ s = "note", semi = 19, vol = 0.24, at = 0.05, echo = 0.5 },
	},
	jitter = 0.05,
	gap = 0.06,
})
define("splash", {
	layers = { { s = "splash", pitch = 0.9, vol = 0.9 }, { s = "boom", pitch = 2.2, vol = 0.2, len = 0.6 } },
	jitter = 0.08,
})
define("knock", {
	layers = {
		{ s = "note", semi = 12, vol = 0.3 },
		{ s = "note", semi = 19, vol = 0.32, at = 0.07 },
		{ s = "note", semi = 24, vol = 0.34, at = 0.14, echo = 0.5 },
		{ s = "thud", pitch = 0.6, vol = 0.8 },
	},
	group = "ui",
	gap = 0.1,
})
define("dash", {
	layers = { { s = "swish", pitch = 2, vol = 0.4, len = 0.5 }, { s = "jump", pitch = 0.8, vol = 0.18 } },
	jitter = 0.06,
})
define("warn", {
	layers = { { s = "note", semi = -5, vol = 0.3 }, { s = "note", semi = -5, vol = 0.3, at = 0.2 } },
	gap = 0.4,
})
define("bank", {
	layers = {
		{ s = "note", semi = 7, vol = 0.26 },
		{ s = "note", semi = 12, vol = 0.26, at = 0.07 },
		{ s = "note", semi = 16, vol = 0.28, at = 0.14 },
		{ s = "note", semi = 19, vol = 0.3, at = 0.21, echo = 0.7 },
	},
	group = "ui",
})
define("thunder", {
	layers = { { s = "boom", pitch = 0.6, vol = 0.6 }, { s = "boom", pitch = 0.8, vol = 0.4, at = 0.3 } },
	gap = 1,
})

local song: any = nil
local heat = 0
local floor = 0.3

-- A waltz: twelve steps to the bar, plucked melody over a rocking bass.
function Audio.start()
	song = Sfx.music({
		bpm = 126,
		scale = Sfx.Scales.lydian,
		root = 0,
		voices = {
			{
				s = "note",
				steps = "0...4...7...5...4...2...3...5...9...8...5...4...",
				octave = -1,
				vol = 0.13,
				echo = 0.35,
				min = 0,
			},
			{
				s = "note",
				steps = "7.8.9.b.9.8.7...5...4.5.7.5.4.2.4...",
				octave = 0,
				vol = 0.085,
				echo = 0.55,
				min = 0.05,
			},
			{ s = "note", steps = "..4...4...4.", octave = 0, vol = 0.05, echo = 0.2, min = 0.2, chance = 0.8 },
			{ s = "thud", steps = "0.....0...0.", octave = -1, vol = 0.2, min = 0.4 },
			{ s = "step", steps = "..0.0...0.0.", octave = 1, vol = 0.16, min = 0.45 },
			{ s = "note", steps = "b..9..7..9..8..5..7..4..", octave = 1, vol = 0.06, echo = 0.4, min = 0.65 },
		},
	} :: any)
	Sfx.loop({ s = "fall", pitch = 0.55, vol = 0.07, high = -18 }, nil, "world")
	Sfx.loop({ s = "splash", pitch = 0.32, vol = 0.05, high = -14 }, nil, "world")
	task.spawn(function()
		while true do
			heat = math.max(floor, heat - 0.03)
			song.intensity(heat)
			task.wait(0.5)
		end
	end)
end

-- Fights push the theme up; it settles by itself.
function Audio.heat(amount: number)
	heat = math.clamp(heat + amount, floor, 1)
end
function Audio.setFloor(n: number)
	floor = n
end

return Audio
