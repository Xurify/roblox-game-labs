--!strict
-- The sound of the isles: glazed ceramic, one body per element, chains that play a rising tune,
-- and a bright theme in three over the sea.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Sfx = require(script.Parent.Kit.Sfx)
local ReactionData = require(ReplicatedStorage.Shared.Sim.ReactionData)

local Audio = {}

local define = Sfx.define

-- Interface: a glazed tile being set down, brushed or bumped ---------------------------------------------
define("press", {
	layers = {
		{ s = "step", pitch = 2.1, vol = 0.4 },
		{ s = "note", semi = 19, vol = 0.2, len = 0.06 },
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
-- A name tile lands on the title wall. Played with a rising step.
define("tile", {
	layers = {
		{ s = "step", pitch = 1.5, vol = 0.5 },
		{ s = "note", semi = 0, vol = 0.22, echo = 0.35 },
		{ s = "thud", pitch = 1.9, vol = 0.25 },
	},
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
define("coin", {
	layers = {
		{ s = "note", semi = 21, vol = 0.2 },
		{ s = "note", semi = 28, vol = 0.2, at = 0.05, echo = 0.3 },
		{ s = "step", pitch = 2.7, vol = 0.2 },
	},
	gap = 0.04,
	group = "ui",
})
define("reward", {
	layers = {
		{ s = "note", semi = 7, vol = 0.28 },
		{ s = "note", semi = 12, vol = 0.28, at = 0.08 },
		{ s = "note", semi = 16, vol = 0.3, at = 0.16 },
		{ s = "note", semi = 24, vol = 0.32, at = 0.26, echo = 0.7 },
		{ s = "tone", semi = 0, vol = 0.12, hold = 0.9, a = 0.1, r = 0.6, chorus = 0.6, wide = 8, at = 0.1 },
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
-- Bought, attuned, forged: the kiln door and a held fifth.
define("forge", {
	layers = {
		{ s = "thud", pitch = 0.8, vol = 0.6 },
		{ s = "air", pitch = 0.8, to = 1.7, vol = 0.18, hold = 0.5, a = 0.15, r = 0.25 },
		{ s = "tone", semi = 0, vol = 0.16, hold = 1, a = 0.06, r = 0.6, chorus = 0.7, wide = 9, at = 0.12 },
		{ s = "tone", semi = 7, vol = 0.14, hold = 1, a = 0.06, r = 0.6, chorus = 0.7, wide = 9, at = 0.12 },
		{ s = "note", semi = 19, vol = 0.24, at = 0.14 },
		{ s = "note", semi = 24, vol = 0.26, at = 0.24, echo = 0.7 },
	},
	group = "ui",
})

-- The grand ones ---------------------------------------------------------------------------------------
-- A new isle, a finished name, a perfect spark: sea-deep drum, choir, and bells up the chord.
define("unlock", {
	layers = {
		{ s = "boom", pitch = 0.8, vol = 0.5 },
		{ s = "tone", semi = -24, vol = 0.4, hold = 1.6, a = 0.02, r = 1.1, wide = 6 },
		{ s = "tone", semi = -12, vol = 0.2, hold = 1.9, a = 0.12, r = 1.1, chorus = 0.8, wide = 9 },
		{ s = "tone", semi = -5, vol = 0.18, hold = 1.9, a = 0.12, r = 1.1, chorus = 0.8, wide = 9 },
		{ s = "choir", semi = 0, vol = 0.2, hold = 2, a = 0.25, r = 1.1, chorus = 1, wide = 12 },
		{ s = "choir", semi = 4, vol = 0.18, hold = 2, a = 0.3, r = 1.1, chorus = 1, wide = 12 },
		{ s = "note", semi = 7, vol = 0.26, at = 0.06 },
		{ s = "note", semi = 12, vol = 0.28, at = 0.15 },
		{ s = "note", semi = 16, vol = 0.3, at = 0.24 },
		{ s = "note", semi = 19, vol = 0.32, at = 0.33, echo = 0.6 },
		{ s = "note", semi = 24, vol = 0.34, at = 0.45, echo = 0.9 },
	},
	gap = 0.6,
	group = "big",
	duck = 0.8,
	duckTime = 1.4,
})
define("victory", {
	layers = {
		{ s = "boom", pitch = 0.7, vol = 0.6 },
		{ s = "tone", semi = -12, vol = 0.26, hold = 0.3, a = 0.02, r = 0.1, drive = 0.4, chorus = 0.7 },
		{ s = "tone", semi = -5, vol = 0.24, hold = 0.3, a = 0.02, r = 0.1, drive = 0.4, chorus = 0.7, at = 0.28 },
		{ s = "tone", semi = 0, vol = 0.26, hold = 2, a = 0.03, r = 1.2, drive = 0.4, chorus = 0.8, at = 0.56 },
		{ s = "tone", semi = 4, vol = 0.22, hold = 2, a = 0.03, r = 1.2, drive = 0.3, chorus = 0.8, at = 0.56 },
		{ s = "tone", semi = 7, vol = 0.22, hold = 2, a = 0.03, r = 1.2, drive = 0.3, chorus = 0.8, at = 0.56 },
		{ s = "choir", semi = 12, vol = 0.18, hold = 2.2, a = 0.2, r = 1.2, chorus = 1, wide = 12, at = 0.56 },
		{ s = "boom", pitch = 0.6, vol = 0.6, at = 0.56 },
		{ s = "note", semi = 19, vol = 0.3, at = 0.62 },
		{ s = "note", semi = 24, vol = 0.32, at = 0.74 },
		{ s = "note", semi = 31, vol = 0.3, at = 0.86, echo = 0.9 },
	},
	group = "big",
	duck = 0.9,
	duckTime = 2.2,
})
define("defeat", {
	layers = {
		{ s = "thud", pitch = 0.6, vol = 0.7 },
		{ s = "tone", semi = -8, vol = 0.22, hold = 1.6, a = 0.08, r = 1, chorus = 0.7, wide = 9 },
		{ s = "tone", semi = -5, vol = 0.18, hold = 1.6, a = 0.08, r = 1, chorus = 0.7, wide = 9 },
		{ s = "note", semi = 7, vol = 0.24, at = 0.1 },
		{ s = "note", semi = 4, vol = 0.24, at = 0.32 },
		{ s = "note", semi = -1, vol = 0.24, at = 0.56, echo = 0.7 },
	},
	group = "big",
	duck = 0.7,
	duckTime = 1.6,
})
-- You break: the world goes quiet round the pieces.
define("fallen", {
	layers = {
		{ s = "tone", semi = -12, to = 0.5, vol = 0.42, hold = 0.9, r = 0.7, wide = 10 },
		{ s = "boom", pitch = 0.55, vol = 0.85 },
		{ s = "thud", pitch = 0.6, vol = 0.9 },
		{ s = "note", semi = 16, vol = 0.24, at = 0.1 },
		{ s = "note", semi = 11, vol = 0.22, at = 0.22 },
		{ s = "note", semi = 4, vol = 0.22, at = 0.38, echo = 0.7 },
	},
	group = "big",
	duck = 0.85,
	duckTime = 0.9,
})
define("mutation", {
	layers = {
		{ s = "air", pitch = 0.8, to = 2.4, vol = 0.35, hold = 0.7, a = 0.5, r = 0.1 },
		{ s = "choir", semi = 6, vol = 0.22, hold = 1.5, a = 0.2, r = 0.9, chorus = 1, wide = 16, at = 0.5 },
		{ s = "choir", semi = 11, vol = 0.2, hold = 1.5, a = 0.2, r = 0.9, chorus = 1, wide = 16, at = 0.5 },
		{ s = "note", semi = 18, vol = 0.24, at = 0.55 },
		{ s = "note", semi = 23, vol = 0.24, at = 0.66 },
		{ s = "note", semi = 30, vol = 0.24, at = 0.77, echo = 0.9 },
	},
	group = "big",
	duck = 0.6,
	duckTime = 1.4,
})

-- Gauntlets: click, body, tail --------------------------------------------------------------------------
define("Fire", {
	layers = {
		{ s = "step", pitch = 1.3, vol = 0.35 },
		{ s = "air", pitch = 0.7, to = 1.9, vol = 0.55, hold = 0.38, a = 0.05, r = 0.22 },
		{ s = "thud", pitch = 1, vol = 0.55 },
		{ s = "rumble", pitch = 1.5, vol = 0.22, hold = 0.4, a = 0.02, r = 0.3, high = -10 },
		{ s = "bite", pitch = 0.7, vol = 0.1, len = 0.1, at = 0.12, high = -12 },
		{ s = "bite", pitch = 0.9, vol = 0.08, len = 0.08, at = 0.21, high = -12 },
	},
	jitter = 0.08,
})
define("Frost", {
	layers = {
		{ s = "note", semi = 26, vol = 0.22, wide = 14, echo = 0.4 },
		{ s = "note", semi = 31, vol = 0.17, at = 0.04, wide = 14 },
		{ s = "note", semi = 35, vol = 0.1, at = 0.09, wide = 18, echo = 0.4 },
		{ s = "tone", semi = 24, vol = 0.05, hold = 0.35, a = 0.02, r = 0.28, wide = 18 },
		{ s = "step", pitch = 1.3, vol = 0.6, at = 0.1 },
		{ s = "step2", pitch = 1.9, vol = 0.35, at = 0.15 },
	},
	jitter = 0.04,
})
define("Storm", {
	layers = {
		{ s = "bite", pitch = 2.6, vol = 0.34, len = 0.1, low = -18, drive = 0.4 },
		{ s = "bite", pitch = 2, vol = 0.24, len = 0.12, at = 0.05, low = -18 },
		{ s = "thud", pitch = 1.6, vol = 0.4 },
		{ s = "rumble", pitch = 1, vol = 0.45, hold = 0.65, a = 0.03, r = 0.5, at = 0.05 },
	},
	jitter = 0.1,
})
define("Toxic", {
	layers = {
		{ s = "splash", pitch = 1.7, vol = 0.32, len = 0.8 },
		{ s = "tone", semi = -9, to = 1.8, vol = 0.16, hold = 0.1, a = 0.01, r = 0.05 },
		{ s = "tone", semi = -5, to = 1.9, vol = 0.14, hold = 0.09, a = 0.01, r = 0.05, at = 0.12 },
		{ s = "tone", semi = 0, to = 2, vol = 0.12, hold = 0.08, a = 0.01, r = 0.05, at = 0.22 },
		{ s = "jump", pitch = 0.5, vol = 0.35 },
	},
	jitter = 0.1,
})
define("Wind", {
	layers = {
		{ s = "air", pitch = 0.9, to = 1.8, vol = 0.8, hold = 0.42, a = 0.08, r = 0.26 },
		{ s = "swish", pitch = 1.6, vol = 0.45, low = -10 },
		{ s = "tone", semi = 12, to = 1.5, vol = 0.04, hold = 0.35, a = 0.1, r = 0.2, wide = 20 },
	},
	jitter = 0.08,
})
define("Stone", {
	layers = {
		{ s = "thud", pitch = 0.5, vol = 1 },
		{ s = "tone", semi = -24, to = 0.6, vol = 0.4, hold = 0.25, r = 0.2 },
		{ s = "boom", pitch = 1.6, vol = 0.3, len = 0.7 },
		{ s = "step2", pitch = 0.6, vol = 0.8, at = 0.05 },
		{ s = "step", pitch = 0.8, vol = 0.7, at = 0.13 },
		{ s = "step2", pitch = 1, vol = 0.4, at = 0.22 },
	},
	jitter = 0.06,
})

-- Reactions and impacts ---------------------------------------------------------------------------------
define("tick", {
	layers = { { s = "note", semi = 19, vol = 0.18, len = 0.05 }, { s = "thud", pitch = 1.9, vol = 0.4 } },
	jitter = 0.05,
	gap = 0.04,
})
-- One bell per link of a chain; Sfx climbs the scale with `step`.
define("bell", {
	layers = {
		{ s = "note", semi = 7, vol = 0.34, echo = 0.4 },
		{ s = "note", semi = 19, vol = 0.14, at = 0.01 },
		{ s = "tone", semi = 7, vol = 0.1, hold = 0.5, a = 0.01, r = 0.45, wide = 7 },
	},
	gap = 0.02,
	group = "ui",
})
define("crackle", {
	layers = {
		{ s = "step", pitch = 1.4, vol = 0.7 },
		{ s = "note", semi = 22, vol = 0.18, at = 0.03 },
		{ s = "step2", pitch = 1.8, vol = 0.6, at = 0.06 },
		{ s = "note", semi = 17, vol = 0.14, at = 0.1 },
		{ s = "step", pitch = 2.2, vol = 0.4, at = 0.14 },
	},
	jitter = 0.08,
	gap = 0.05,
})
define("ouch", {
	layers = {
		{ s = "thud", pitch = 0.8, vol = 1.1 },
		{ s = "boom", pitch = 1.5, vol = 0.35 },
		{ s = "note", semi = -12, vol = 0.3, len = 0.1 },
		{ s = "step2", pitch = 1.2, vol = 0.45, at = 0.03 },
	},
	jitter = 0.08,
	gap = 0.12,
})
define("shatter", {
	layers = {
		{ s = "thud", pitch = 0.7, vol = 0.9 },
		{ s = "note", semi = 24, vol = 0.24, wide = 12 },
		{ s = "note", semi = 19, vol = 0.22, at = 0.05 },
		{ s = "note", semi = 14, vol = 0.22, at = 0.1, echo = 0.4 },
		{ s = "step", pitch = 1.1, vol = 0.8, at = 0.05 },
		{ s = "step2", pitch = 1.3, vol = 0.7, at = 0.13 },
		{ s = "step", pitch = 1.6, vol = 0.5, at = 0.22 },
		{ s = "step2", pitch = 2, vol = 0.35, at = 0.34 },
	},
	jitter = 0.05,
	far = true,
})
-- Your knockout: a bright answer on top of the pieces.
define("trophy", {
	layers = {
		{ s = "note", semi = 12, vol = 0.24 },
		{ s = "note", semi = 19, vol = 0.24, at = 0.07 },
		{ s = "note", semi = 24, vol = 0.24, at = 0.14, echo = 0.6 },
		{ s = "tone", semi = 0, vol = 0.14, hold = 0.7, a = 0.03, r = 0.5, chorus = 0.7, wide = 9 },
	},
	group = "big",
	duck = 0.35,
	duckTime = 0.4,
})
define("blast", {
	layers = {
		{ s = "bite", pitch = 1.4, vol = 0.16, len = 0.05, high = -8 },
		{ s = "boom", pitch = 1, vol = 0.9 },
		{ s = "thud", pitch = 0.45, vol = 1 },
		{ s = "tone", semi = -20, to = 0.45, vol = 0.5, hold = 0.45, r = 0.35, min = 0.5 },
		{ s = "step", pitch = 1, vol = 0.8, at = 0.06 },
		{ s = "step2", pitch = 1.3, vol = 0.5, at = 0.16 },
		{ s = "rumble", pitch = 0.8, vol = 0.4, hold = 0.9, a = 0.02, r = 0.7, min = 0.8 },
	},
	jitter = 0.05,
	gap = 0.05,
	far = true,
})
define("mix", {
	layers = {
		{ s = "boom", pitch = 1.7, vol = 0.45, len = 1 },
		{ s = "air", pitch = 1.1, to = 1.7, vol = 0.3, hold = 0.3, a = 0.02, r = 0.2 },
		{ s = "note", semi = 12, vol = 0.2, echo = 0.5 },
		{ s = "step", pitch = 1.3, vol = 0.5, at = 0.04 },
	},
	jitter = 0.05,
	gap = 0.06,
	far = true,
})
define("freeze", {
	layers = {
		{ s = "note", semi = 24, vol = 0.22, wide = 16 },
		{ s = "note", semi = 29, vol = 0.18, at = 0.05, wide = 16 },
		{ s = "tone", semi = 12, to = 0.7, vol = 0.12, hold = 0.6, a = 0.02, r = 0.5, wide = 18 },
		{ s = "step", pitch = 0.9, vol = 0.7, at = 0.03 },
		{ s = "step2", pitch = 1.1, vol = 0.6, at = 0.1 },
		{ s = "step", pitch = 1.5, vol = 0.4, at = 0.18 },
	},
	jitter = 0.05,
})
define("steam", {
	layers = {
		{ s = "air", pitch = 1.8, to = 0.8, vol = 0.55, hold = 0.7, a = 0.03, r = 0.55 },
		{ s = "splash", pitch = 1.6, vol = 0.35, len = 0.7 },
	},
	jitter = 0.06,
	gap = 0.06,
})
define("vortex", {
	layers = {
		{ s = "air", pitch = 0.6, to = 1.9, vol = 0.7, hold = 0.32, a = 0.26, r = 0.04 },
		{ s = "tone", semi = -17, to = 1.7, vol = 0.2, hold = 0.32, a = 0.2, r = 0.05 },
	},
	jitter = 0.06,
	gap = 0.08,
})
define("splash", {
	layers = {
		{ s = "splash", pitch = 0.9, vol = 0.9 },
		{ s = "thud", pitch = 0.5, vol = 0.6 },
		{ s = "boom", pitch = 2.2, vol = 0.2, len = 0.6 },
		{ s = "splash", pitch = 1.5, vol = 0.3, at = 0.3 },
	},
	jitter = 0.08,
	far = true,
})
-- A chest of glaze pours into the shrine: four bells and a held warm chord.
define("bank", {
	layers = {
		{ s = "step", pitch = 1.2, vol = 0.5 },
		{ s = "note", semi = 7, vol = 0.26 },
		{ s = "note", semi = 12, vol = 0.26, at = 0.07 },
		{ s = "note", semi = 16, vol = 0.28, at = 0.14 },
		{ s = "note", semi = 19, vol = 0.3, at = 0.21, echo = 0.7 },
		{ s = "tone", semi = -12, vol = 0.2, hold = 1.3, a = 0.08, r = 0.9, chorus = 0.7, wide = 8 },
		{ s = "tone", semi = 4, vol = 0.14, hold = 1.3, a = 0.12, r = 0.9, chorus = 0.7, wide = 8 },
	},
	group = "big",
	duck = 0.5,
	duckTime = 0.8,
})

-- Moving ------------------------------------------------------------------------------------------------
define("foot", { layers = { { s = "step", pitch = 1.05, vol = 0.34 } }, jitter = 0.14, gap = 0.14, group = "world" })
define("hop", {
	layers = { { s = "rise", pitch = 1.9, vol = 0.2 }, { s = "step2", pitch = 1.3, vol = 0.35 } },
	jitter = 0.08,
	gap = 0.15,
	group = "world",
})
define("land", {
	layers = {
		{ s = "thud", pitch = 1.1, vol = 0.45 },
		{ s = "step", pitch = 0.8, vol = 0.45 },
		{ s = "note", semi = 5, vol = 0.07, len = 0.05 },
	},
	jitter = 0.08,
	gap = 0.15,
	group = "world",
})
define("dash", {
	layers = {
		{ s = "air", pitch = 1.1, to = 2.1, vol = 0.6, hold = 0.26, a = 0.03, r = 0.18 },
		{ s = "swish", pitch = 2, vol = 0.3, len = 0.5 },
		{ s = "rise", pitch = 1.6, vol = 0.25 },
	},
	jitter = 0.06,
	group = "world",
})
-- Sailing to another place.
define("voyage", {
	layers = {
		{ s = "air", pitch = 0.6, to = 1.6, vol = 0.6, hold = 1, a = 0.4, r = 0.5 },
		{ s = "splash", pitch = 0.7, vol = 0.3, at = 0.1 },
		{ s = "tone", semi = -12, vol = 0.18, hold = 1.2, a = 0.2, r = 0.8, chorus = 0.8, wide = 9 },
		{ s = "note", semi = 7, vol = 0.24, at = 0.1 },
		{ s = "note", semi = 12, vol = 0.24, at = 0.26, echo = 0.6 },
	},
	group = "big",
	duck = 0.4,
	duckTime = 0.8,
})

-- The world ---------------------------------------------------------------------------------------------
define("warn", {
	layers = {
		{ s = "note", semi = -5, vol = 0.3 },
		{ s = "note", semi = -5, vol = 0.3, at = 0.2 },
		{ s = "tone", semi = -17, to = 1.5, vol = 0.24, hold = 0.7, a = 0.3, r = 0.1 },
	},
	gap = 0.4,
})
define("thunder", {
	layers = {
		{ s = "boom", pitch = 0.6, vol = 0.6 },
		{ s = "boom", pitch = 0.8, vol = 0.4, at = 0.3 },
		{ s = "rumble", pitch = 0.6, vol = 0.5, hold = 2.6, a = 0.2, r = 2 },
	},
	gap = 1,
	group = "big",
	duck = 0.4,
	duckTime = 1,
})
define("start", {
	layers = {
		{ s = "note", semi = 12, vol = 0.3 },
		{ s = "note", semi = 19, vol = 0.32, at = 0.12, echo = 0.5 },
		{ s = "tone", semi = -12, vol = 0.28, hold = 0.9, a = 0.02, r = 0.6, drive = 0.4, chorus = 0.7 },
		{ s = "tone", semi = -5, vol = 0.24, hold = 0.9, a = 0.02, r = 0.6, drive = 0.4, chorus = 0.7 },
		{ s = "boom", pitch = 0.9, vol = 0.4 },
	},
	group = "big",
	duck = 0.5,
	duckTime = 0.8,
})
-- One Spark: the single thin tone of a flask in flight, over hush.
define("spark", {
	layers = {
		{ s = "tone", semi = 12, to = 1.5, vol = 0.12, hold = 0.42, a = 0.05, r = 0.05, wide = 5 },
		{ s = "note", semi = 24, vol = 0.1, echo = 0.4 },
	},
	group = "big",
})
define("near", {
	layers = {
		{ s = "note", semi = 16, vol = 0.24, at = 0.1 },
		{ s = "note", semi = 14, vol = 0.24, at = 0.3, echo = 0.7 },
		{ s = "step", pitch = 1.6, vol = 0.5 },
		{ s = "step2", pitch = 2, vol = 0.4, at = 0.07 },
	},
	group = "ui",
})
define("gull", {
	layers = {
		{ s = "tone", semi = 21, to = 0.72, vol = 0.05, hold = 0.24, a = 0.04, r = 0.12, wide = 25 },
		{ s = "tone", semi = 22, to = 0.68, vol = 0.05, hold = 0.3, a = 0.04, r = 0.16, wide = 25, at = 0.34 },
		{ s = "tone", semi = 20, to = 0.7, vol = 0.035, hold = 0.3, a = 0.04, r = 0.2, wide = 25, at = 0.74 },
	},
	jitter = 0.1,
	group = "amb",
})
define("chapel", {
	layers = {
		{ s = "note", semi = -5, vol = 0.16, echo = 0.8, high = -8 },
		{ s = "tone", semi = -5, vol = 0.07, hold = 2.2, a = 0.01, r = 2, wide = 8, high = -10 },
		{ s = "note", semi = -10, vol = 0.14, echo = 0.8, at = 1.4, high = -8 },
		{ s = "tone", semi = -10, vol = 0.06, hold = 2.2, a = 0.01, r = 2, wide = 8, at = 1.4, high = -10 },
	},
	group = "amb",
})

-- Chains are the music ----------------------------------------------------------------------------------

-- Every element owns one tone of a G chord, so any chain ends in tune.
local TONE: { [string]: number } = { Stone = -12, Fire = 0, Toxic = 4, Frost = 7, Wind = 11, Storm = 16 }
local madeOf: { [string]: { string } } = {}
for _, r in ReactionData.Reactions do
	local list = {}
	for _, e in { r.incoming, r.on } do
		if TONE[e] then
			table.insert(list, e)
		end
	end
	madeOf[r.name] = list
end

local links, lastLink = 0, 0
local used: { [string]: boolean } = {}

-- The chord that closes a chain: one tone for each element that took part.
local function finale(count: number)
	local semis = { -24 }
	for e, semi in TONE do
		if used[e] then
			table.insert(semis, semi)
		end
	end
	if #semis < 3 then
		table.insert(semis, 12)
	end
	table.sort(semis)
	local grand = math.clamp((count - 2) / 6, 0, 1)
	Sfx.duck(0.4 + 0.4 * grand, 0.5 + 0.7 * grand)
	Sfx.chord(semis, 1.1 + grand, { vol = 0.24 + 0.12 * grand, a = 0.03, strum = 0.035 })
	if count >= 5 then
		Sfx.chord({ 12, 16, 19 }, 1.4 + grand, { s = "choir", vol = 0.12 + 0.06 * grand, a = 0.25, chorus = 1 })
	end
end

-- One of your reactions went off. The body is the reaction's; the bell climbs with the chain.
function Audio.react(name: string, at: Vector3, power: number, mine: boolean, urn: boolean)
	local els = madeOf[name]
	Sfx.play(if urn or power >= 0.6 then "blast" else "mix", {
		at = at,
		power = power,
		vol = if mine then 0.95 else 0.45,
	})
	if not mine then
		return
	end
	local now = os.clock()
	if now - lastLink > 1.6 then
		links = 0
		table.clear(used)
	end
	lastLink = now
	Sfx.play("bell", { step = links })
	links += 1
	for _, e in els or {} do
		used[e] = true
	end
	local body = if els then els[#els] else nil
	if body then
		Sfx.play(body, { at = at, vol = 0.45, power = 0.5 })
	end
	local count = links
	task.delay(0.95, function()
		if links == count and lastLink == now and count >= 2 then
			finale(count)
		end
	end)
end

-- Places, footsteps and beds ----------------------------------------------------------------------------

local place = ""
function Audio.place(name: "open" | "stone" | "canyon")
	if place ~= name then
		place = name
		Sfx.place(name, 0.8)
	end
end

local function feet(char: Model)
	local hum = char:WaitForChild("Humanoid", 10)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not hum or not hum:IsA("Humanoid") or not root or not root:IsA("BasePart") then
		return
	end
	-- The stock footsteps are plastic; the isles are glazed tile.
	local function hush(s: Instance)
		if s:IsA("Sound") and s.Name ~= "Splash" and s.Name ~= "Swimming" then
			s.Volume = 0
		end
	end
	for _, s in root:GetChildren() do
		hush(s)
	end
	root.ChildAdded:Connect(hush)
	hum.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Jumping then
			Sfx.play("hop")
		elseif new == Enum.HumanoidStateType.Landed then
			Sfx.play("land")
		end
	end)
	local walked = 0
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function(dt: number)
		if not root.Parent then
			conn:Disconnect()
			return
		end
		if hum.FloorMaterial == Enum.Material.Air or root.Anchored then
			return
		end
		local v = root.AssemblyLinearVelocity
		walked += math.min(Vector3.new(v.X, 0, v.Z).Magnitude, 24) * dt
		if walked > 6.2 then
			walked = 0
			Sfx.play("foot")
		end
	end)
end

local song: any = nil
local heat = 0
local floor = 0.3

-- A waltz: twelve steps to the bar, plucked melody over held strings and a rocking bass.
function Audio.start()
	song = Sfx.music({
		bpm = 126,
		scale = Sfx.Scales.lydian,
		root = 0,
		track = "main",
		voices = {
			-- Strings that breathe under everything: I, II, vi, V, one bar each.
			{
				s = "tone",
				steps = "0...........1...........5...........4...........",
				octave = -1,
				chord = { 2, 4 },
				hold = 12.5,
				a = 0.5,
				r = 0.6,
				chorus = 0.9,
				wide = 9,
				vol = 0.17,
				high = -6,
			},
			{
				s = "note",
				steps = "0...4...7...1...3...8...5...7...9...8...6...4...",
				octave = -1,
				vol = 0.13,
				echo = 0.35,
			},
			{
				s = "note",
				steps = "7...9.b.9...8.....a.8...7...9...c...b...9.8.....",
				octave = 0,
				vol = 0.09,
				echo = 0.55,
				min = 0.05,
			},
			{ s = "note", steps = "....4...4...", octave = 0, vol = 0.05, echo = 0.2, min = 0.2, chance = 0.8 },
			-- Fights: bass, drum and tile taps, then horns, then a choir.
			{
				s = "tone",
				steps = "0.....0.0...1.....1.1...5.....5.5...4.....4.4...",
				octave = -2,
				hold = 1.8,
				a = 0.02,
				r = 0.1,
				vol = 0.3,
				min = 0.4,
			},
			{ s = "thud", steps = "0.....0...0.", octave = -1, vol = 0.24, min = 0.4 },
			{ s = "step", steps = "..0.0...0.0.", octave = 1, vol = 0.16, min = 0.45 },
			{
				s = "tone",
				steps = "7.......9...8...........c.......b...9.....8.....",
				octave = -1,
				hold = 4,
				a = 0.04,
				r = 0.2,
				drive = 0.4,
				chorus = 0.6,
				vol = 0.13,
				min = 0.62,
			},
			{
				s = "choir",
				steps = "4...........5...........7...........6...........",
				octave = 0,
				hold = 12,
				a = 0.3,
				r = 0.5,
				chorus = 1,
				wide = 12,
				vol = 0.1,
				min = 0.8,
			},
		},
	} :: any)
	Sfx.setLevel("music", 0.34)
	local sea = Sfx.loop({ s = "splash", pitch = 0.32, vol = 0.12, high = -14, rec = "amb" }, nil, "amb")
	local wind = Sfx.loop({ s = "air", pitch = 0.55, vol = 0.14, high = -18, rec = "amb2" }, nil, "amb")
	Audio.place("open")
	local me = Players.LocalPlayer
	me.CharacterAdded:Connect(feet)
	if me.Character then
		task.spawn(feet, me.Character)
	end
	task.spawn(function()
		while true do
			heat = math.max(floor, heat - 0.03)
			song.intensity(heat)
			-- Slow swells: the sea and the wind trade places every few seconds.
			local t = os.clock()
			sea.set(0.11 + 0.05 * math.sin(t * 0.55), nil, 0.5)
			wind.set(0.12 + 0.05 * math.sin(t * 0.23 + 2), 0.55 + 0.05 * math.sin(t * 0.31), 0.5)
			task.wait(0.5)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(7 + math.random() * 9)
			Sfx.play(if math.random() < 0.7 then "gull" else "chapel")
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
