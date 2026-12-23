--!strict
-- Sounds: every noise the train makes, from five materials: brass, steam, oak, paper and felt.
-- The rails are the beat, a night waltz in D minor sits on top, and the whistle is the signature.
-- Semitones count from G4, so the key note D is -5 (or 7 an octave up).
local Workspace = game:GetService("Workspace")

local Kit = script.Parent.Parent.Kit
local Sfx = require(Kit.Sfx)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local Train = require(script.Parent.Parent.World.Train)

local Sounds = {}

local define = Sfx.define

------------------------------------------------------------------- small things: felt, paper, oak
define("hover", { layers = { { s = "step", pitch = 2.6, vol = 0.09, high = -10 } }, gap = 0.05 })
define("tap", {
	layers = {
		{ s = "step2", pitch = 1.4, vol = 0.36 },
		{ s = "thud", pitch = 2.3, vol = 0.24, high = -8 },
		{ s = "tone", semi = -5, vol = 0.1, hold = 0.07, a = 0.004, r = 0.06 },
	},
	jitter = 0.04,
	gap = 0.04,
})
define("back", {
	layers = {
		{ s = "swish", pitch = 2.1, vol = 0.24, len = 0.5, low = -18 },
		{ s = "thud", pitch = 1.8, vol = 0.3, at = 0.09, high = -10 },
	},
	jitter = 0.05,
})
define("open", {
	layers = {
		{ s = "step2", pitch = 1.1, vol = 0.35 },
		{ s = "swish", pitch = 1.8, vol = 0.28, len = 0.6, low = -16, at = 0.03 },
		{ s = "tone", semi = 2, vol = 0.12, hold = 0.35, a = 0.02, r = 0.28, chorus = 0.5, at = 0.08 },
		{ s = "tone", semi = 7, vol = 0.12, hold = 0.45, a = 0.02, r = 0.36, chorus = 0.5, at = 0.15 },
	},
})
define("error", {
	layers = {
		{ s = "thud", pitch = 1.1, vol = 0.5, high = -10 },
		{ s = "tone", semi = -17, vol = 0.3, hold = 0.14, a = 0.005, r = 0.08, drive = 0.3 },
		{ s = "tone", semi = -18, vol = 0.3, hold = 0.24, a = 0.005, r = 0.18, drive = 0.3, at = 0.13 },
	},
	gap = 0.2,
})
define("flap", { layers = { { s = "step", pitch = 2.3, vol = 0.08, high = -8 } }, jitter = 0.18, gap = 0.05 })
define("slip", {
	layers = {
		{ s = "swish", pitch = 2.8, vol = 0.2, len = 0.4, low = -20 },
		{ s = "step", pitch = 1.9, vol = 0.24, at = 0.12 },
		{ s = "tone", semi = 7, vol = 0.07, hold = 0.2, a = 0.01, r = 0.17, at = 0.14 },
	},
	jitter = 0.04,
	gap = 0.12,
})
define("page", {
	layers = {
		{ s = "swish", pitch = 2.3, vol = 0.34, len = 0.6, low = -18 },
		{ s = "step2", pitch = 1.1, vol = 0.26, at = 0.16 },
		{ s = "air", pitch = 1.6, vol = 0.1, hold = 0.3, a = 0.05, r = 0.22, low = -20 },
	},
	jitter = 0.06,
})
define("signDrop", {
	layers = {
		{ s = "swish", pitch = 1.2, vol = 0.3, len = 0.4, low = -10 },
		{ s = "thud", pitch = 0.95, vol = 0.7, at = 0.16 },
		{ s = "step2", pitch = 0.8, vol = 0.4, at = 0.17 },
		{ s = "tone", semi = -17, vol = 0.35, hold = 0.7, a = 0.01, r = 0.6, drive = 0.25, chorus = 0.4, at = 0.16 },
		{ s = "note", semi = 7, vol = 0.12, echo = 0.4, at = 0.19 },
		{ s = "step", pitch = 1.7, vol = 0.22, at = 0.36 },
	},
	group = "big",
})
define("tick", {
	layers = { { s = "step", pitch = 1.6, vol = 0.34 }, { s = "thud", pitch = 2.6, vol = 0.18, high = -6 } },
	gap = 0.3,
})
define("stamp", {
	layers = {
		{ s = "swish", pitch = 1.9, vol = 0.14, len = 0.12, low = -12 },
		{ s = "thud", pitch = 0.7, vol = 0.9, at = 0.03 },
		{ s = "step2", pitch = 0.62, vol = 0.55, at = 0.03 },
		{ s = "tone", semi = -24, to = 0.5, vol = 0.5, hold = 0.22, a = 0.004, r = 0.18, at = 0.03 },
		{ s = "boom", pitch = 1.7, vol = 0.16, len = 0.6, high = -14, at = 0.04 },
	},
	jitter = 0.04,
	group = "big",
	duck = 0.35,
	duckTime = 0.2,
})
define("punch", {
	layers = {
		{ s = "step2", pitch = 1.8, vol = 0.45 },
		{ s = "step", pitch = 1.2, vol = 0.35, at = 0.05 },
		{ s = "swish", pitch = 3, vol = 0.1, len = 0.25, low = -20 },
	},
	jitter = 0.05,
})
define("knock", {
	layers = {
		{ s = "thud", pitch = 1.2, vol = 0.8 },
		{ s = "step2", pitch = 0.6, vol = 0.4 },
		{ s = "thud", pitch = 1.14, vol = 0.8, at = 0.33 },
		{ s = "step2", pitch = 0.58, vol = 0.4, at = 0.33 },
		{ s = "thud", pitch = 0.95, vol = 1, at = 0.66 },
		{ s = "tone", semi = -17, vol = 0.35, hold = 1.6, a = 0.05, r = 1.3, chorus = 0.5, at = 0.66 },
		{ s = "tone", semi = -14, vol = 0.25, hold = 1.6, a = 0.05, r = 1.3, chorus = 0.5, at = 0.66 },
	},
	group = "big",
	duck = 0.6,
	duckTime = 0.9,
})
define("coin", {
	layers = {
		{ s = "note", semi = 14, vol = 0.24 },
		{ s = "note", semi = 19, vol = 0.24, at = 0.06, echo = 0.25 },
		{ s = "step", pitch = 2.2, vol = 0.14 },
	},
	jitter = 0.01,
	gap = 0.05,
})

------------------------------------------------------------------- work
define("scrape", {
	layers = {
		{ s = "swish", pitch = 1.4, vol = 0.36, len = 0.5, low = -10 },
		{ s = "bite", pitch = 0.5, vol = 0.12, low = -10 },
		{ s = "step2", pitch = 0.7, vol = 0.4, at = 0.18 },
	},
	jitter = 0.12,
	group = "world",
})
-- the firebox taking a shovel of coal
define("roar", {
	layers = {
		{ s = "step2", pitch = 0.9, vol = 0.45 },
		{ s = "rumble", pitch = 1.1, vol = 0.75, hold = 1.3, a = 0.06, r = 1 },
		{ s = "air", pitch = 0.9, to = 1.7, vol = 0.4, hold = 0.9, a = 0.05, r = 0.7 },
		{ s = "tone", semi = -29, to = 1.5, vol = 0.35, hold = 0.7, a = 0.05, r = 0.55, drive = 0.4 },
		{ s = "step", pitch = 1.1, vol = 0.3, at = 0.3 },
	},
	jitter = 0.06,
	group = "world",
})
define("spanner", {
	layers = {
		{ s = "note", semi = 14, vol = 0.12, echo = 0.2 },
		{ s = "step2", pitch = 1.6, vol = 0.5 },
		{ s = "tone", semi = -5, vol = 0.1, hold = 0.1, a = 0.003, r = 0.09, drive = 0.5 },
	},
	jitter = 0.1,
	group = "world",
})
define("clang", {
	layers = {
		{ s = "thud", pitch = 1.1, vol = 0.6 },
		{ s = "note", semi = 7, vol = 0.3, echo = 0.5 },
		{ s = "note", semi = 13, vol = 0.14, echo = 0.4 },
		{ s = "tone", semi = -5, vol = 0.3, hold = 0.6, a = 0.004, r = 0.55, drive = 0.5, chorus = 0.3 },
	},
	jitter = 0.05,
	group = "world",
})
define("stir", {
	layers = {
		{ s = "splash", pitch = 2.2, vol = 0.12, len = 0.5, high = -10 },
		{ s = "note", semi = 7, vol = 0.06, at = 0.14 },
	},
	jitter = 0.14,
	group = "world",
})
define("rustle", {
	layers = {
		{ s = "rise", pitch = 1.3, vol = 0.32, high = -6 },
		{ s = "swish", pitch = 2.4, vol = 0.16, len = 0.3, low = -16 },
		{ s = "step", pitch = 1.1, vol = 0.22, at = 0.15 },
	},
	jitter = 0.14,
	group = "world",
})
define("wind", {
	layers = {
		{ s = "step", pitch = 1.7, vol = 0.45 },
		{ s = "step", pitch = 2, vol = 0.35, at = 0.09 },
		{ s = "note", semi = 19, vol = 0.03, at = 0.09 },
	},
	jitter = 0.06,
	group = "world",
})
define("done", {
	layers = {
		{ s = "thud", pitch = 1.4, vol = 0.45 },
		{ s = "note", semi = 7, vol = 0.28 },
		{ s = "note", semi = 14, vol = 0.32, at = 0.08, echo = 0.3 },
		{ s = "tone", semi = 2, vol = 0.14, hold = 0.5, a = 0.02, r = 0.4, chorus = 0.5, at = 0.08 },
		{ s = "tone", semi = 7, vol = 0.14, hold = 0.5, a = 0.02, r = 0.4, chorus = 0.5, at = 0.08 },
	},
})
define("found", {
	layers = {
		{ s = "note", semi = 7, vol = 0.32, echo = 0.4 },
		{ s = "note", semi = 10, vol = 0.32, at = 0.11, echo = 0.4 },
		{ s = "note", semi = 14, vol = 0.36, at = 0.22, echo = 0.5 },
		{ s = "choir", semi = -5, vol = 0.22, hold = 1, a = 0.25, r = 0.6, chorus = 0.8, at = 0.2 },
		{ s = "choir", semi = 2, vol = 0.2, hold = 1, a = 0.25, r = 0.6, chorus = 0.8, at = 0.2 },
	},
	group = "big",
})
define("reward", {
	layers = {
		{ s = "thud", pitch = 0.9, vol = 0.6 },
		{ s = "tone", semi = -5, vol = 0.3, hold = 1.5, a = 0.02, r = 1, drive = 0.2, chorus = 0.7 },
		{ s = "tone", semi = -1, vol = 0.26, hold = 1.4, a = 0.02, r = 1, drive = 0.2, chorus = 0.7, at = 0.09 },
		{ s = "tone", semi = 2, vol = 0.26, hold = 1.3, a = 0.02, r = 1, drive = 0.2, chorus = 0.7, at = 0.18 },
		{ s = "choir", semi = 7, vol = 0.3, hold = 1.5, a = 0.2, r = 1, chorus = 1, at = 0.27 },
		{ s = "note", semi = 19, vol = 0.22, echo = 0.6, at = 0.27 },
	},
	group = "big",
	duck = 0.6,
	duckTime = 1,
})
define("bell", {
	layers = {
		{ s = "note", semi = 19, vol = 0.32, echo = 0.5 },
		{ s = "note", semi = 26, vol = 0.12, echo = 0.5 },
		{ s = "tone", semi = 7, vol = 0.16, hold = 0.9, a = 0.003, r = 0.85, chorus = 0.4 },
		{ s = "note", semi = 19, vol = 0.24, at = 0.2, echo = 0.5 },
	},
	gap = 0.2,
})
define("alarm", {
	layers = {
		{ s = "thud", pitch = 0.6, vol = 0.9 },
		{ s = "tone", semi = -17, vol = 0.5, hold = 0.9, a = 0.01, r = 0.6, drive = 0.5, wide = 14 },
		{ s = "note", semi = 14, vol = 0.4, echo = 0.2 },
		{ s = "note", semi = 14, vol = 0.4, at = 0.14 },
		{ s = "note", semi = 14, vol = 0.4, at = 0.28 },
		{ s = "tone", semi = -4, vol = 0.32, hold = 0.35, a = 0.01, r = 0.1, drive = 0.5, at = 0.02 },
		{ s = "tone", semi = -5, vol = 0.32, hold = 0.8, a = 0.01, r = 0.6, drive = 0.5, at = 0.42 },
	},
	gap = 1,
	group = "big",
	duck = 0.6,
	duckTime = 0.8,
})
-- three generic names the kit ships with, in this train's own iron
define(
	"hit",
	{ layers = { { s = "thud", pitch = 1.2, vol = 0.6 }, { s = "step2", pitch = 0.9, vol = 0.4 } }, jitter = 0.08 }
)
define("heavyHit", {
	layers = {
		{ s = "thud", pitch = 0.6, vol = 1 },
		{ s = "tone", semi = -24, to = 0.5, vol = 0.6, hold = 0.4, a = 0.004, r = 0.35 },
	},
	group = "big",
})
define("explosion", {
	layers = {
		{ s = "boom", pitch = 0.7, vol = 0.9 },
		{ s = "rumble", pitch = 0.8, vol = 0.7, hold = 1.6, a = 0.02, r = 1.4 },
	},
	group = "big",
	duck = 0.7,
})
define("whoosh", {
	layers = {
		{ s = "air", pitch = 0.6, to = 2.2, vol = 0.6, hold = 0.8, a = 0.3, r = 0.4 },
		{ s = "swish", pitch = 0.8, vol = 0.4, at = 0.2 },
	},
	group = "big",
})

------------------------------------------------------------------- the train and the weather
define("clack", {
	layers = {
		{ s = "thud", pitch = 0.72, vol = 0.36, high = -14 },
		{ s = "step2", pitch = 0.6, vol = 0.2, high = -10 },
		{ s = "thud", pitch = 0.64, vol = 0.32, at = 0.13, high = -16 },
		{ s = "step2", pitch = 0.54, vol = 0.14, at = 0.13, high = -10 },
	},
	jitter = 0.03,
	group = "world",
})
define("footWood", {
	layers = { { s = "thud", pitch = 1.7, vol = 0.18, high = -8 }, { s = "step", pitch = 0.8, vol = 0.3 } },
	jitter = 0.15,
	group = "world",
})
define("footSnow", {
	layers = {
		{ s = "swish", pitch = 2.8, vol = 0.12, len = 0.22 },
		{ s = "step2", pitch = 0.5, vol = 0.3 },
		{ s = "air", pitch = 2, vol = 0.05, hold = 0.12, a = 0.02, r = 0.08 },
	},
	jitter = 0.15,
	group = "world",
})
define("crackle", { layers = { { s = "step", pitch = 2.2, vol = 0.26 } }, jitter = 0.6, group = "world" })
define("steam", {
	layers = { { s = "air", pitch = 2, to = 1.2, vol = 0.5, hold = 1.5, a = 0.04, r = 1.3, low = -18 } },
	group = "world",
	jitter = 0.08,
})
-- the carriage doors: iron runs, stops, and the weather comes in or is cut off
define("doorSlide", {
	layers = {
		{ s = "swish", pitch = 0.7, vol = 0.6, len = 0.9 },
		{ s = "rumble", pitch = 1.6, vol = 0.4, hold = 0.6, a = 0.05, r = 0.2 },
		{ s = "thud", pitch = 0.55, vol = 1, at = 0.55 },
		{ s = "tone", semi = -22, vol = 0.35, hold = 0.7, a = 0.004, r = 0.6, drive = 0.5, at = 0.55 },
	},
	group = "big",
})
define("gust", {
	layers = {
		{ s = "air", pitch = 0.8, to = 1.5, vol = 0.9, hold = 1.7, a = 0.08, r = 1.2 },
		{ s = "swish", pitch = 0.5, vol = 0.5 },
	},
	jitter = 0.1,
	gap = 1.2,
	group = "world",
})

-- The whistle: four brass pipes a minor third apart, breath first, bending up as the pressure builds.
local function pipes(hold: number, vol: number, at: number, drop: number): { Sfx.Layer }
	local out: { Sfx.Layer } = {
		{ s = "air", pitch = 2.2, vol = vol * 0.9, hold = hold * 0.9, a = 0.03, r = hold * 0.5, low = -14, at = at },
	}
	for i, semi in { -5, -2, 1, 4 } do
		table.insert(
			out,
			{
				s = "tone",
				semi = semi - drop,
				vol = vol * (if i == 1 then 1 else 0.8),
				hold = hold,
				a = 0.15,
				r = hold * 0.35,
				to = 1.03,
				drive = 0.3,
				chorus = 0.5,
				wide = 8,
				at = at,
			} :: any
		)
	end
	return out
end
local function join(a: { Sfx.Layer }, b: { Sfx.Layer }): { Sfx.Layer }
	for _, l in b do
		table.insert(a, l)
	end
	return a
end
define("whistleShort", { layers = pipes(0.9, 0.24, 0, 0), group = "big", duck = 0.5, duckTime = 0.9 })
define("whistleLong", {
	layers = join(pipes(0.42, 0.25, 0, 0), pipes(1.6, 0.3, 0.68, 0)),
	group = "big",
	duck = 0.65,
	duckTime = 2,
})
-- the same whistle at the wrong moment: too low, and it sags
do
	local wrong = pipes(2.6, 0.26, 0, 5)
	for _, l in wrong do
		l.to = 0.9
		l.high = -10
	end
	define("whistleWrong", { layers = wrong, group = "big", duck = 0.8, duckTime = 2.4 })
end

function Sounds.whistle(long: boolean?, wrong: boolean?)
	Sfx.play(if wrong then "whistleWrong" elseif long then "whistleLong" else "whistleShort")
end

------------------------------------------------------------------- verdicts: one harmony each, so the ear knows before the eye
local function verdict(semis: { number }, s: string, more: { Sfx.Layer }): Sfx.Recipe
	local layers: { Sfx.Layer } = more
	for i, semi in semis do
		table.insert(
			layers,
			{ s = s, semi = semi, vol = 0.3, hold = 2, a = 0.06, r = 1.4, chorus = 0.8, at = (i - 1) * 0.07 } :: any
		)
	end
	return { layers = layers, group = "big", duck = 0.7, duckTime = 1.4 }
end
define(
	"guilty",
	verdict({ -17, -5, -1, 2, 7 }, "tone", {
		{ s = "thud", pitch = 0.6, vol = 0.9 },
		{ s = "choir", semi = 7, vol = 0.35, hold = 2.2, a = 0.3, r = 1.4, chorus = 1 },
		{ s = "note", semi = 19, vol = 0.24, echo = 0.7, at = 0.3 },
	})
)
define(
	"innocent",
	verdict({ -17, -14, -11, -5 }, "choir", {
		{ s = "thud", pitch = 0.5, vol = 0.9 },
		{ s = "tone", semi = -16, to = 0.94, vol = 0.35, hold = 2.2, a = 0.05, r = 1.6, drive = 0.3, wide = 18 },
		{ s = "note", semi = 1, vol = 0.24, echo = 0.8, at = 0.45 },
		{ s = "note", semi = -5, vol = 0.24, echo = 0.8, at = 0.8 },
	})
)
define("sideLight", verdict({ -5, -1, 2, 7 }, "tone", { { s = "note", semi = 14, vol = 0.24, echo = 0.6, at = 0.28 } }))
define(
	"sideDark",
	verdict({ -17, -16, -11 }, "tone", {
		{ s = "rumble", pitch = 0.5, vol = 0.6, hold = 1.8, a = 0.3, r = 1.1 },
		{ s = "choir", semi = -11, vol = 0.3, hold = 1.8, a = 0.3, r = 1.2, chorus = 1 },
	})
)

------------------------------------------------------------------- dread
define("lampsOut", {
	layers = {
		{ s = "step2", pitch = 1.8, vol = 0.5 },
		{ s = "thud", pitch = 0.55, vol = 1, at = 0.05 },
		{ s = "tone", semi = -17, to = 0.35, vol = 0.6, hold = 1.5, a = 0.01, r = 1.1, drive = 0.3, at = 0.05 },
		{ s = "air", pitch = 1.4, to = 0.4, vol = 0.45, hold = 1.3, a = 0.02, r = 1, at = 0.05 },
	},
	group = "big",
	duck = 0.9,
	duckTime = 1.2,
})
define(
	"lampOut",
	{ layers = { { s = "step2", pitch = 2.2, vol = 0.4 }, { s = "thud", pitch = 0.9, vol = 0.4, at = 0.04 } } }
)
define("buzz", {
	layers = {
		{ s = "bite", pitch = 1.9, vol = 0.16, len = 0.09, low = -24, high = -8 },
		{ s = "step", pitch = 2.4, vol = 0.2 },
		{ s = "tone", semi = -22, vol = 0.2, hold = 0.14, a = 0.003, r = 0.06, drive = 0.9, trem = 28 },
	},
	jitter = 0.12,
	group = "world",
})
define("heart", {
	layers = {
		{ s = "thud", pitch = 0.5, vol = 0.8, high = -20 },
		{ s = "tone", semi = -29, vol = 0.4, hold = 0.12, a = 0.01, r = 0.1 },
		{ s = "thud", pitch = 0.44, vol = 0.55, at = 0.19, high = -20 },
	},
	group = "world",
})
define("snapped", {
	layers = {
		{ s = "note", semi = 14, vol = 0.34, echo = 0.7 },
		{ s = "note", semi = 13, vol = 0.3, at = 0.05, echo = 0.7 },
		{ s = "bite", pitch = 1, vol = 0.3, len = 0.5, low = -12, high = -6 },
		{ s = "tone", semi = 2, to = 0.4, vol = 0.3, hold = 0.35, a = 0.003, r = 0.3, drive = 0.6 },
	},
	group = "big",
})
-- something moves under the floor, and every lamp glass starts to chatter
define("dread", {
	layers = {
		{ s = "rumble", pitch = 0.45, vol = 0.9, hold = 2, a = 1.1, r = 0.4, high = -18 },
		{ s = "tone", semi = -34, vol = 0.5, hold = 2, a = 1, r = 0.4, trem = 5, wide = 22 },
		{ s = "note", semi = 21, vol = 0.04, at = 0.5 },
		{ s = "note", semi = 22, vol = 0.05, at = 0.72 },
		{ s = "note", semi = 21, vol = 0.05, at = 0.9 },
		{ s = "note", semi = 22, vol = 0.06, at = 1.05 },
		{ s = "note", semi = 21, vol = 0.06, at = 1.17 },
		{ s = "note", semi = 22, vol = 0.07, at = 1.27 },
	},
	group = "big",
})
-- never loud first: this only ever follows the silence
define("beast", {
	layers = {
		{ s = "boom", pitch = 0.5, vol = 1 },
		{ s = "thud", pitch = 0.45, vol = 1 },
		{ s = "rumble", pitch = 0.7, vol = 1, hold = 2, a = 0.02, r = 1.6 },
		{ s = "tone", semi = -29, to = 0.55, vol = 0.8, hold = 1.7, a = 0.03, r = 1.2, drive = 0.8, wide = 25 },
		{ s = "tone", semi = -23, to = 0.6, vol = 0.45, hold = 1.5, a = 0.03, r = 1.1, drive = 0.7, trem = 17 },
		{ s = "choir", semi = -17, to = 0.8, vol = 0.45, hold = 1.7, a = 0.05, r = 1.2, chorus = 1 },
		{ s = "choir", semi = -11, to = 0.8, vol = 0.35, hold = 1.7, a = 0.05, r = 1.2, chorus = 1 },
	},
	group = "big",
	duck = 0.8,
	duckTime = 1.6,
})

local WORK: { [string]: { any } } = {
	Shovel = { "scrape", 0.55 },
	GatherCoal = { "scrape", 0.6 },
	Repair = { "spanner", 0.42 },
	FixBrakes = { "spanner", 0.42 },
	ThrowSwitch = { "spanner", 0.6 },
	Cook = { "stir", 0.5 },
	Stoke = { "scrape", 0.6 },
	Patrol = { "wind", 0.3 },
}
function Sounds.work(kind: string, at: Vector3): () -> ()
	local on = true
	local w = WORK[kind] or { "rustle", 0.4 }
	task.spawn(function()
		while on do
			Sfx.play(w[1], { at = at })
			task.wait(w[2])
		end
	end)
	return function()
		on = false
	end
end

------------------------------------------------------------------- music
-- moods: 0 the title, 1 an ordinary night, 2 trouble (the tune is gone, the bass walks), 3 dread (one low held note)
local music: Sfx.Player? = nil
local major: Sfx.Player? = nil
local mood, wanted = -1, 0
local forced: number? = nil
local function settle()
	local n = forced or wanted
	if n ~= mood and music then
		mood = n
		music.intensity(n)
	end
end
function Sounds.mood(n: number)
	wanted = n
	settle()
end
-- a scene takes the music over until it hands it back with nil
function Sounds.force(n: number?)
	forced = n
	settle()
end

-- The case is closed: silence, then the waltz comes back in major with a choir. Losing keeps it in minor.
local finale = 0
function Sounds.solved(delay: number, won: boolean)
	finale += 1
	local mine = finale
	Sounds.force(4)
	task.delay(math.max(0, delay - 0.3), function()
		if mine == finale then
			Sfx.duck(0.9, 0.3)
		end
	end)
	task.delay(delay, function()
		if mine ~= finale then
			return
		end
		local third = if won then -1 else -2
		Sfx.impact(0.4)
		Sfx.chord({ -17, -5, third, 2, 7 }, 3.4, { s = "choir", a = 0.35, chorus = 1, vol = 0.32 })
		Sfx.chord({ -17, -10, -5 }, 2.6, { a = 0.05, drive = 0.3, vol = 0.24 })
		if won then
			major = Sfx.music({
				bpm = 92,
				scale = Sfx.Scales.major,
				root = -5,
				track = "alt",
				voices = {
					{ steps = "0...........3...........4...........0...........", octave = -2, vol = 0.3, echo = 0.2 },
					{ steps = "....2...2.......5...5.......6...6.......2...2...", octave = 0, vol = 0.12, echo = 0.4 },
					{ steps = "....4...4.......7...7.......8...8.......4...4...", octave = 0, vol = 0.12, echo = 0.4 },
					{
						steps = "7.......9.a.9...a.......c.......b.a.8...7...............",
						octave = 1,
						vol = 0.15,
						echo = 0.6,
					},
					{
						s = "choir",
						steps = "0...........3...........4...........0...........",
						octave = 0,
						vol = 0.13,
						hold = 12,
						chord = { 2, 4 },
						a = 0.4,
						r = 0.6,
						chorus = 1,
					},
				},
			} :: any)
		else
			Sounds.force(nil)
		end
	end)
end
function Sounds.unsolved()
	finale += 1
	if major then
		major.stop()
		major = nil
	end
	Sounds.force(nil)
end

local windLoop: Sfx.Loop? = nil
local fireLoop: Sfx.Loop? = nil
local bogieLoop: Sfx.Loop? = nil
function Sounds.start()
	windLoop = Sfx.loop({ s = "air", pitch = 0.8, vol = 0, rec = "amb" } :: any, nil, "amb")
	fireLoop = Sfx.loop({ s = "rumble", pitch = 1.2, vol = 0, low = -6, high = -10, rec = "amb2" } :: any, nil, "amb")
	bogieLoop = Sfx.loop({ s = "rumble", pitch = 0.6, vol = 0, high = -20 }, nil, "amb")
	-- a night waltz in D minor: bass on one, two soft chords, held brass under a music-box tune
	music = Sfx.music({
		bpm = 92,
		scale = Sfx.Scales.minor,
		root = -5,
		track = "main",
		-- scene 3 is the dread: the hot layer replaces the waltz instead of joining it
		blend = function(level: number): (number, number)
			if level >= 3 then
				return 0, 1
			end
			return 1, 0
		end,
		voices = {
			{
				steps = "0...........5...........3...........4...........",
				octave = -2,
				vol = 0.32,
				echo = 0.2,
				max = 2,
			},
			{ steps = "....2...2.......0...0.......5...5.......1...1...", octave = 0, vol = 0.12, echo = 0.4, max = 2 },
			{ steps = "....4...4.......2...2.......7...7.......4...4...", octave = 0, vol = 0.12, echo = 0.4, max = 1 },
			{
				steps = "7.......9.a.9...7.......5.......7.5.4...........7.......9.a.b...c.......a.......9.7.8...........",
				octave = 1,
				vol = 0.15,
				echo = 0.6,
				max = 1,
			},
			{
				s = "tone",
				steps = "0...........5...........3...........4...........",
				octave = -1,
				vol = 0.1,
				hold = 12,
				chord = { 2, 4 },
				a = 0.5,
				r = 0.7,
				chorus = 0.8,
				wide = 8,
				high = -12,
				max = 2,
			},
			{ steps = "0.0...0.0.0...0.0.0...0.", octave = -2, vol = 0.24, min = 2, max = 2, high = -10 },
			{
				s = "tone",
				steps = "7...........8...........7...........6...........",
				octave = 0,
				vol = 0.08,
				hold = 12,
				a = 0.6,
				r = 0.6,
				chorus = 0.6,
				min = 2,
				max = 2,
			},
			{
				s = "tone",
				steps = "0.......................1.......................",
				octave = -3,
				vol = 0.3,
				hold = 24,
				a = 0.8,
				r = 1,
				wide = 24,
				min = 3,
				max = 3,
			},
		},
	} :: any)
	Sounds.mood(0)
	Sfx.place("snow", 0.1)
end

------------------------------------------------------------------- every frame
local BEAT = 60 / 92
local CRUISE = 60 -- studs per second at which the rails fall in with the waltz
local travelled = 0
local crackleAt = 0
local slow = 0
local wasInside: boolean? = nil
local wasOpen: boolean? = nil
local placeNow = ""
local blast = 0 -- the wind that comes through a door, dying away

function Sounds.step(dt: number, speed: number, blizzard: boolean)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local p = cam.CFrame.Position
	local inside = math.abs(p.Z) < Layout.HalfWidth and p.X > Layout.NoseX and p.Y > Layout.FloorY
	local open = Workspace:GetAttribute("Platform") == true
	if wasOpen ~= nil and open ~= wasOpen then
		Sfx.play("doorSlide")
		if open and inside then
			task.delay(0.4, function()
				Sfx.play("gust")
				blast = 1
			end)
		end
	end
	wasOpen = open
	if wasInside ~= nil and inside ~= wasInside and open then
		Sfx.play("gust", { vol = if inside then 0.35 else 0.8 })
		blast = if inside then 0 else 1
	end
	wasInside = inside
	local place = if Train.tunnel > 0.5 then "stone" elseif inside then "wood" else "snow"
	if place ~= placeNow then
		placeNow = place
		Sfx.place(place :: any, 0.4)
	end
	blast = math.max(0, blast - dt * (if inside then 0.7 else 0.45))

	if speed > 0 then
		travelled += speed * dt
		if travelled > CRUISE * BEAT then
			travelled = 0
			Sfx.play(
				"clack",
				{ vol = (if inside then 0.8 else 1) * math.clamp(speed / 40, 0.4, 1), pitch = 0.94 + speed / 700 }
			)
		end
	end
	slow += dt
	if slow > 0.12 then
		slow = 0
		if windLoop then
			local shut = inside and not open
			local w = (if shut then 0.07 elseif inside then 0.26 else 0.42)
				+ (if blizzard then (if shut then 0.12 else 0.3) else 0)
				+ speed / (if shut then 900 else 400)
				+ blast * 0.4
			local pitch = (if shut then 0.55 else 0.85) + speed / 160 + (if blizzard then 0.25 else 0) + blast * 0.4
			windLoop.set(w, pitch + math.sin(os.clock() * 0.6) * 0.07, 0.16)
		end
		if bogieLoop then
			local k = math.clamp(speed / 60, 0, 1.2)
			bogieLoop.set(k * (if inside then 0.42 else 0.3), 0.4 + k * 0.35, 0.2)
		end
		local cab = Layout.Jobs.Shovel.at
		local near = math.clamp(1 - (p - cab).Magnitude / 34, 0, 1)
		if fireLoop then
			fireLoop.set(near * 0.4, 1.1 + math.sin(os.clock() * 2.1) * 0.08, 0.2)
		end
		crackleAt -= 0.12
		if near > 0 and crackleAt <= 0 then
			crackleAt = 0.5 + math.random() * 0.9
			Sfx.play("crackle", { at = cab, vol = near })
		end
	end
end

return Sounds
