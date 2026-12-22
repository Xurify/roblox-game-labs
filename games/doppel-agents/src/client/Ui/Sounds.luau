--!strict
-- The caper's ears: finger snaps for clicks, paper for panels, a walking bass that speeds up when you are chased.
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local Sounds = {}

Sfx.define("paperHover", {
	layers = { { s = "swish", pitch = 3.6, vol = 0.1, len = 0.12, low = -30, high = 6 } },
	gap = 0.05,
	jitter = 0.1,
})
Sfx.define("snap", {
	layers = {
		{ s = "step", pitch = 2.9, vol = 0.5, low = -20, high = 8 },
		{ s = "step2", pitch = 4.2, vol = 0.35, at = 0.012, low = -30, high = 8, echo = 0.4 },
	},
	jitter = 0.04,
})
Sfx.define("deny", {
	layers = { { s = "thud", pitch = 1.9, vol = 0.35, len = 0.2 }, { s = "note", semi = -17, vol = 0.3, len = 0.08 } },
	gap = 0.2,
})
Sfx.define("paper", {
	layers = {
		{ s = "swish", pitch = 2.3, vol = 0.32, len = 0.4, low = -24, high = 5 },
		{ s = "swish", pitch = 3.4, vol = 0.2, at = 0.05, len = 0.3, low = -30, high = 8 },
	},
	jitter = 0.12,
	gap = 0.05,
})
Sfx.define("paperAway", {
	layers = { { s = "swish", pitch = 3, vol = 0.24, len = 0.3, low = -26, high = 4 } },
	jitter = 0.1,
	gap = 0.05,
})
Sfx.define("stamp", {
	layers = {
		{ s = "thud", pitch = 1.1, vol = 0.9 },
		{ s = "step2", pitch = 0.8, vol = 0.5, at = 0.01 },
		{ s = "swish", pitch = 2.6, vol = 0.12, at = 0.09, len = 0.2, low = -20 },
	},
	gap = 0.08,
})
Sfx.define("typed", {
	layers = { { s = "step", pitch = 3.4, vol = 0.12, low = -20 } },
	jitter = 0.18,
	gap = 0.03,
})
Sfx.define("noticed", {
	layers = {
		{ s = "note", semi = 3, vol = 0.45, low = -3 },
		{ s = "note", semi = 9, vol = 0.45 },
		{ s = "note", semi = 2, vol = 0.45, at = 0.13, echo = 0.7 },
		{ s = "note", semi = 8, vol = 0.45, at = 0.13, echo = 0.7 },
		{ s = "swish", pitch = 1.4, vol = 0.3 },
	},
	gap = 0.6,
})
Sfx.define("ghosted", {
	layers = {
		{ s = "swish", pitch = 1.5, vol = 0.5, len = 0.6, low = -12 },
		{ s = "note", semi = -5, vol = 0.45, at = 0.05 },
		{ s = "note", semi = 2, vol = 0.45, at = 0.14 },
		{ s = "note", semi = 5, vol = 0.45, at = 0.23 },
		{ s = "note", semi = 9, vol = 0.5, at = 0.42, echo = 1 },
		{ s = "note", semi = 14, vol = 0.45, at = 0.42, echo = 1 },
		{ s = "thud", pitch = 1, vol = 0.7, at = 0.42 },
		{ s = "splash", pitch = 3.6, vol = 0.12, at = 0.42, low = -40, high = 8 },
	},
})
Sfx.define("intel", {
	layers = {
		{ s = "swish", pitch = 2.4, vol = 0.25, len = 0.3, low = -20 },
		{ s = "note", semi = 7, vol = 0.35, at = 0.05 },
		{ s = "note", semi = 10, vol = 0.35, at = 0.12 },
		{ s = "note", semi = 14, vol = 0.42, at = 0.2, echo = 0.7 },
	},
	gap = 0.1,
})
Sfx.define("bad", {
	layers = {
		{ s = "note", semi = -4, vol = 0.45 },
		{ s = "note", semi = -10, vol = 0.5, at = 0.1, echo = 0.5 },
		{ s = "thud", pitch = 0.8, vol = 0.6 },
	},
	gap = 0.3,
})
Sfx.define("iris", {
	layers = {
		{ s = "rise", pitch = 1.1, vol = 0.3, low = -8 },
		{ s = "swish", pitch = 1.2, vol = 0.3, len = 0.7, low = -16 },
	},
})
-- A theatre lamp thrown on.
Sfx.define("spotlight", {
	layers = {
		{ s = "step2", pitch = 1.3, vol = 0.6 },
		{ s = "thud", pitch = 1.5, vol = 0.45, at = 0.01 },
		{ s = "note", semi = -10, vol = 0.22, at = 0.02, echo = 0.6 },
	},
	jitter = 0.05,
})
-- Elastic snaps, the mask flies.
Sfx.define("unmask", {
	layers = {
		{ s = "step", pitch = 3.8, vol = 0.4, low = -20, high = 8 },
		{ s = "swish", pitch = 2.7, vol = 0.34, at = 0.03, len = 0.35, low = -22, high = 6 },
	},
	jitter = 0.08,
})
Sfx.define("best", {
	layers = {
		{ s = "thud", pitch = 1.1, vol = 0.8 },
		{ s = "note", semi = 5, vol = 0.4, at = 0.08 },
		{ s = "note", semi = 9, vol = 0.4, at = 0.16 },
		{ s = "note", semi = 14, vol = 0.45, at = 0.24, echo = 0.9 },
	},
	gap = 0.3,
})
-- Three keys of a telegraph, then the slip of paper.
Sfx.define("telegram", {
	layers = {
		{ s = "note", semi = 12, vol = 0.22, len = 0.05 },
		{ s = "note", semi = 12, vol = 0.22, at = 0.1, len = 0.05 },
		{ s = "note", semi = 12, vol = 0.22, at = 0.2, len = 0.16 },
		{ s = "swish", pitch = 2.3, vol = 0.3, at = 0.3, len = 0.35, low = -24, high = 5 },
	},
	gap = 0.5,
})
Sfx.define("tick", { layers = { { s = "note", semi = 19, vol = 0.12, len = 0.03 } }, gap = 0.04 })

-- Two arrangements of the same tune. Calm walks; chase runs.
local calm: Sfx.Song = {
	bpm = 104,
	scale = Sfx.Scales.dorian,
	root = -5,
	voices = {
		{ steps = "0...2...4...5...6...5...4...1...", octave = -2, vol = 0.85, low = 6, high = -18 },
		{ s = "step", steps = "....8.......8...", octave = 0, vol = 0.32, low = -30, high = 8 },
		{ s = "swish", steps = "7..77..77..77..7", octave = 1, vol = 0.05, len = 0.1, low = -40, high = 4 },
		{
			steps = "........7...9.......b...9...7...................4...7...6.......",
			octave = 0,
			vol = 0.2,
			echo = 0.9,
			chance = 0.75,
		},
		{ steps = "0..0..0.0..0..0.", octave = -1, vol = 0.22, len = 0.05, min = 1 },
	},
}
local chase: Sfx.Song = {
	bpm = 156,
	scale = Sfx.Scales.dorian,
	root = -5,
	voices = {
		{ steps = "0...2...3...4...3...2...6...4...", octave = -2, vol = 1, low = 6, high = -14 },
		{ s = "step", steps = "....8.......8..8", vol = 0.45, low = -30, high = 8 },
		{ s = "swish", steps = "7.777.777.777.77", octave = 1, vol = 0.08, len = 0.1, low = -40, high = 4 },
		{ steps = "7.....7...9.....a.....a...9.....", vol = 0.3, echo = 0.4 },
		{ steps = "4.....4...6.....7.....7...6.....", vol = 0.26, echo = 0.4 },
		{ s = "thud", steps = "0.......0.......", vol = 0.35 },
	},
}

local mode = ""
local current: Sfx.Player? = nil

-- "calm" | "tense" | "chase" | "off"
function Sounds.mood(want: string)
	if want == mode then
		return
	end
	local wasChase, isChase = mode == "chase", want == "chase"
	mode = want
	if want == "off" or current == nil or wasChase ~= isChase then
		if current then
			current.stop()
			current = nil
		end
		if want ~= "off" then
			current = Sfx.music(if isChase then chase else calm)
		end
	end
	if current then
		current.intensity(if want == "tense" then 1 else 0)
	end
end

return Sounds
