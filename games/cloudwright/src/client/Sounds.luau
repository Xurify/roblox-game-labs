--!strict
-- Every sound in the sky. One material: rope, brass bell, timber. One key: G major.
local RunService = game:GetService("RunService")

local Sfx = require(script.Parent.Kit.Sfx)
local ShipCarry = require(script.Parent.ShipCarry)
local Env = require(script.Parent.Env)

local Sounds = {}

local wind: Sfx.Loop? = nil
local gust: Sfx.Loop? = nil
local engine: Sfx.Loop? = nil
local gale: Sfx.Loop? = nil
local breath: EqualizerSoundEffect? = nil
local song: Sfx.Player? = nil
local heat = 0
local nextCreak = 3
local nextFlap = 0

-- The voyage tune. Lanterns light it note by note; the one that comes home plays it to the end.
local TUNE = { 4, 5, 7, 8, 7, 5, 9 }
local lit = 0

local function recipes()
	-- Rope
	Sfx.define("grapple", {
		layers = {
			{ s = "thud", pitch = 1.6, vol = 0.5 },
			{ s = "swish", pitch = 2.2, vol = 0.45, len = 0.3 },
			{ s = "tone", semi = -9, to = 1.7, hold = 0.22, r = 0.16, vol = 0.12, trem = 26 },
			{ s = "step2", pitch = 1.5, vol = 0.35, at = 0.12 },
		},
		jitter = 0.08,
	})
	Sfx.define("clink", {
		layers = {
			{ s = "step2", pitch = 1.9, vol = 0.7 },
			{ s = "thud", pitch = 1.7, vol = 0.45 },
			{ s = "note", semi = 19, vol = 0.22, echo = 0.4 },
			{ s = "note", semi = 26.3, vol = 0.12, echo = 0.4 },
		},
		jitter = 0.08,
	})
	-- Out over the drop: rope bites, the air opens up, the body falls.
	Sfx.define("leapOff", {
		layers = {
			{ s = "thud", pitch = 0.8, vol = 0.8 },
			{ s = "step2", pitch = 0.6, vol = 0.8, at = 0.02 },
			{ s = "air", pitch = 0.8, to = 2.1, hold = 1.3, a = 0.5, r = 0.5, vol = 0.55 },
			{ s = "tone", semi = -20, to = 1.5, hold = 0.5, r = 0.3, vol = 0.24, trem = 17 },
		},
		duck = 0.35,
		duckTime = 0.8,
	})
	Sfx.define("homeward", {
		layers = {
			{ s = "swish", pitch = 1.1, vol = 0.5 },
			{ s = "tone", semi = -20, to = 1.9, hold = 0.7, r = 0.4, vol = 0.22, trem = 14 },
			{ s = "air", pitch = 1.9, to = 0.7, hold = 1.2, a = 0.2, r = 0.6, vol = 0.45 },
		},
	})
	-- The strongbox comes free: iron, timber, and a short bright bell.
	Sfx.define("wrench", {
		layers = {
			{ s = "bite", pitch = 1.3, vol = 0.24, len = 0.1 },
			{ s = "thud", pitch = 0.62, vol = 0.95 },
			{ s = "step2", pitch = 0.55, vol = 0.9, at = 0.03 },
			{ s = "note", semi = 12, vol = 0.3, at = 0.03, echo = 0.6 },
			{ s = "note", semi = 19.1, vol = 0.2, at = 0.03, echo = 0.6 },
			{ s = "rise", pitch = 0.5, vol = 0.4, at = 0.08 },
		},
		jitter = 0.04,
	})
	Sfx.define("clean", {
		layers = {
			{ s = "note", semi = 12, vol = 0.4, echo = 0.5 },
			{ s = "note", semi = 19, vol = 0.4, at = 0.07, echo = 0.5 },
			{ s = "note", semi = 24, vol = 0.42, at = 0.14, echo = 0.8 },
			{ s = "choir", semi = 0, hold = 0.9, a = 0.06, r = 0.7, vol = 0.24, chorus = 1, wet = true },
			{ s = "choir", semi = 7, hold = 0.9, a = 0.06, r = 0.7, vol = 0.2, chorus = 1, wet = true },
		},
		duck = 0.4,
		duckTime = 0.5,
	})
	-- Timber
	Sfx.define("stow", {
		layers = {
			{ s = "step2", pitch = 1.2, vol = 0.5 },
			{ s = "thud", pitch = 0.92, vol = 0.8 },
			{ s = "step", pitch = 0.6, vol = 0.8, at = 0.03 },
			{ s = "tone", semi = -24, to = 0.6, hold = 0.18, r = 0.14, vol = 0.4 },
		},
		jitter = 0.08,
	})
	-- One rung higher for every crate of a haul.
	Sfx.define("tally", {
		layers = {
			{ s = "note", semi = 0, vol = 0.3, echo = 0.4 },
			{ s = "note", semi = 12, vol = 0.12, echo = 0.4 },
		},
		group = "ui",
	})
	Sfx.define("rare", {
		layers = {
			{ s = "note", semi = 7, vol = 0.36, echo = 0.5 },
			{ s = "note", semi = 12, vol = 0.36, at = 0.09, echo = 0.5 },
			{ s = "note", semi = 16, vol = 0.36, at = 0.18, echo = 0.5 },
			{ s = "note", semi = 23, vol = 0.4, at = 0.27, echo = 0.8 },
			{ s = "choir", semi = 4, hold = 1.3, a = 0.3, r = 0.9, vol = 0.22, chorus = 1, wet = true },
			{ s = "choir", semi = 11, hold = 1.3, a = 0.4, r = 0.9, vol = 0.18, chorus = 1, wet = true },
			{ s = "air", pitch = 1.4, to = 2.2, hold = 0.8, a = 0.3, r = 0.4, vol = 0.24 },
		},
		duck = 0.35,
		duckTime = 0.9,
	})
	-- Brass: a cast bell has a hum an octave down, a prime, a fifth and a nominal.
	Sfx.define("bell", {
		layers = {
			{ s = "step2", pitch = 2.2, vol = 0.6 },
			{ s = "thud", pitch = 1.5, vol = 0.5 },
			{ s = "tone", semi = -12, hold = 2.8, a = 0.01, r = 2.6, vol = 0.3, wide = 7, wet = true },
			{ s = "tone", semi = 0, hold = 2, a = 0.004, r = 1.9, vol = 0.3, wide = 5, wet = true },
			{ s = "tone", semi = 7, hold = 1.2, a = 0.004, r = 1.1, vol = 0.14, wet = true },
			{ s = "note", semi = 12, vol = 0.42, echo = 0.9 },
			{ s = "note", semi = 19.2, vol = 0.24, echo = 0.9 },
		},
		group = "big",
		duck = 0.5,
		duckTime = 0.7,
	})
	Sfx.define("shipBell", {
		layers = {
			{ s = "step2", pitch = 2.6, vol = 0.4 },
			{ s = "note", semi = 12, vol = 0.4, echo = 0.8 },
			{ s = "note", semi = 24.1, vol = 0.18, echo = 0.8 },
			{ s = "tone", semi = 0, hold = 1.1, a = 0.004, r = 1, vol = 0.14, wide = 6 },
		},
	})
	Sfx.define("coin", {
		layers = {
			{ s = "step2", pitch = 2.6, vol = 0.24 },
			{ s = "note", semi = 12, vol = 0.18, len = 0.06 },
			{ s = "note", semi = 19, vol = 0.1, at = 0.02, echo = 0.2 },
		},
		jitter = 0.02,
		gap = 0.035,
		group = "ui",
	})
	-- The press of a big brass button; what it makes ("built") answers from the server.
	Sfx.define("hammer", {
		layers = {
			{ s = "step2", pitch = 0.8, vol = 0.9 },
			{ s = "thud", pitch = 0.9, vol = 0.7 },
			{ s = "note", semi = -12, vol = 0.24, len = 0.1, at = 0.02 },
		},
		jitter = 0.03,
		group = "ui",
	})
	Sfx.define("buy", {
		layers = {
			{ s = "step2", pitch = 1.8, vol = 0.5 },
			{ s = "note", semi = 7, vol = 0.26, len = 0.08, at = 0.02 },
			{ s = "note", semi = 12, vol = 0.24, len = 0.14, at = 0.09, echo = 0.3 },
			{ s = "step2", pitch = 2.5, vol = 0.22, at = 0.12 },
		},
		jitter = 0.02,
		group = "ui",
	})
	-- Fighting: crack, body, then the clouds answer.
	Sfx.define("cannon", {
		layers = {
			{ s = "bite", pitch = 1.9, vol = 0.4, len = 0.08 },
			{ s = "boom", pitch = 1.5, vol = 0.85, len = 1.3 },
			{ s = "thud", pitch = 0.5, vol = 1 },
			{ s = "tone", semi = -20, to = 0.35, hold = 0.35, r = 0.25, vol = 0.6 },
			{ s = "fall", pitch = 1.8, vol = 0.2, len = 0.4, at = 0.08 },
			{ s = "boom", pitch = 1.1, vol = 0.26, at = 0.62, high = -20, wet = true },
			{ s = "boom", pitch = 0.9, vol = 0.14, at = 1.15, high = -30, wet = true },
		},
		jitter = 0.08,
		far = true,
	})
	Sfx.define("crack", {
		layers = {
			{ s = "bite", pitch = 0.9, vol = 0.45, len = 0.2 },
			{ s = "thud", pitch = 0.75, vol = 0.85 },
			{ s = "step2", pitch = 0.7, vol = 0.8, at = 0.05 },
			{ s = "step", pitch = 0.9, vol = 0.5, at = 0.13 },
			{ s = "step2", pitch = 1.3, vol = 0.35, at = 0.21 },
		},
		jitter = 0.12,
		far = true,
	})
	-- Our own planks take the shot.
	Sfx.define("hurt", {
		layers = {
			{ s = "boom", pitch = 1.2, vol = 0.7, len = 0.9 },
			{ s = "thud", pitch = 0.45, vol = 1 },
			{ s = "rise", pitch = 0.36, vol = 0.6, at = 0.1, high = -6 },
			{ s = "tone", semi = -27, to = 0.6, hold = 0.8, a = 0.02, r = 0.6, vol = 0.6, drive = 0.3 },
		},
		group = "big",
		duck = 0.45,
		duckTime = 0.4,
		gap = 0.15,
	})
	Sfx.define("sunk", {
		layers = {
			{ s = "boom", pitch = 0.6, vol = 0.8 },
			{ s = "rise", pitch = 0.28, vol = 0.8, at = 0.2 },
			{ s = "tone", semi = -24, to = 0.5, hold = 2.6, a = 0.1, r = 1.6, vol = 0.6, drive = 0.3, wide = 14 },
			{ s = "air", pitch = 1.5, to = 0.5, hold = 2.8, a = 0.4, r = 1.6, vol = 0.6 },
			{ s = "choir", semi = -8, hold = 2.2, a = 0.6, r = 1.4, vol = 0.24, at = 0.5, chorus = 1, to = 0.89 },
			{ s = "choir", semi = -5, hold = 2.2, a = 0.6, r = 1.4, vol = 0.24, at = 0.5, chorus = 1, to = 0.89 },
		},
		group = "big",
		duck = 0.9,
		duckTime = 2,
	})
	Sfx.define("splat", {
		layers = {
			{ s = "splash", pitch = 1.3, vol = 0.5, len = 0.8 },
			{ s = "bite", pitch = 0.5, vol = 0.4 },
			{ s = "thud", pitch = 0.9, vol = 0.6 },
		},
		jitter = 0.1,
		far = true,
	})
	Sfx.define("creak", {
		layers = {
			{ s = "rise", pitch = 0.42, vol = 0.34, low = -12, high = -4 },
			{ s = "step", pitch = 0.5, vol = 0.2, at = 0.3 },
			{ s = "rise", pitch = 0.27, vol = 0.5, at = 0.05, high = -8, min = 0.5 },
			{ s = "tone", semi = -26, to = 1.25, hold = 0.6, a = 0.15, r = 0.3, vol = 0.24, trem = 19, min = 0.7 },
		},
		jitter = 0.22,
		group = "world",
	})
	-- Canvas cracks when the wind changes side.
	Sfx.define("luff", {
		layers = {
			{ s = "swish", pitch = 0.9, vol = 0.4, len = 0.5, low = -8 },
			{ s = "thud", pitch = 1.1, vol = 0.45, at = 0.05 },
			{ s = "step2", pitch = 0.8, vol = 0.4, at = 0.13 },
		},
		jitter = 0.15,
		group = "world",
	})
	Sfx.define("thunder", {
		layers = {
			{ s = "bite", pitch = 0.9, vol = 0.24, min = 0.7 },
			{ s = "boom", pitch = 0.5, vol = 0.6, high = -14, wet = true },
			{ s = "rumble", pitch = 0.42, hold = 2.6, a = 0.2, r = 2, vol = 0.6, high = -20, at = 0.15 },
		},
		jitter = 0.15,
		group = "world",
	})
	-- Two calls on a ship's horn, a fourth apart.
	Sfx.define("warn", {
		layers = {
			{ s = "tone", semi = -17, hold = 0.42, a = 0.05, r = 0.12, vol = 0.5, drive = 0.55, wide = 12 },
			{ s = "tone", semi = -10, hold = 0.42, a = 0.05, r = 0.12, vol = 0.24, drive = 0.5 },
			{ s = "tone", semi = -12, hold = 1, a = 0.05, r = 0.6, vol = 0.55, drive = 0.6, wide = 12, at = 0.5 },
			{ s = "tone", semi = -5, hold = 1, a = 0.05, r = 0.6, vol = 0.26, drive = 0.5, at = 0.5 },
		},
		group = "big",
		duck = 0.5,
		duckTime = 1.2,
	})
	-- The leviathan: a throat as long as a street, then its song over the whole sky.
	Sfx.define("roar", {
		layers = {
			{ s = "rumble", pitch = 0.36, hold = 3.2, a = 0.5, r = 1.8, vol = 0.8, high = -16 },
			{ s = "tone", semi = -31, to = 1.6, hold = 1.6, a = 0.5, r = 0.4, vol = 0.8, drive = 0.4, wide = 24 },
			{
				s = "tone",
				semi = -23,
				to = 0.55,
				hold = 2,
				a = 0.2,
				r = 1.4,
				vol = 0.7,
				drive = 0.3,
				wide = 24,
				at = 1.5,
			},
			{ s = "choir", semi = -20, to = 1.34, hold = 1.7, a = 0.5, r = 0.5, vol = 0.6, chorus = 1 },
			{ s = "choir", semi = -8, to = 0.67, hold = 2.2, a = 0.3, r = 1.6, vol = 0.4, chorus = 1, at = 1.4 },
			{ s = "voice", pitch = 0.2, vol = 0.7, low = 6, at = 0.3 },
		},
		group = "big",
		duck = 0.85,
		duckTime = 2.6,
	})
	Sfx.define("breach", {
		layers = {
			{ s = "splash", pitch = 0.42, vol = 0.9, low = 6 },
			{ s = "boom", pitch = 0.55, vol = 0.8, high = -8 },
			{ s = "tone", semi = -22, to = 0.35, hold = 1.1, r = 0.8, vol = 0.9 },
			{ s = "air", pitch = 0.6, to = 1.4, hold = 3, a = 0.15, r = 2.2, vol = 0.8, at = 0.1 },
		},
		group = "big",
		jitter = 0.05,
	})
	Sfx.define("lanternLeft", {
		layers = {
			{ s = "rise", pitch = 1.1, vol = 0.4 },
			{ s = "bite", pitch = 2.6, vol = 0.12, len = 0.08, at = 0.1 },
			{ s = "air", pitch = 1.1, to = 0.6, hold = 1.4, a = 0.3, r = 0.9, vol = 0.24, at = 0.12 },
		},
	})
	Sfx.define("lanternHome", {
		layers = {
			{ s = "swish", pitch = 1.1, vol = 0.4 },
			{ s = "thud", pitch = 1.3, vol = 0.4, at = 0.08 },
			{ s = "air", pitch = 0.7, to = 1.6, hold = 1.2, a = 0.5, r = 0.5, vol = 0.24 },
		},
	})
	Sfx.define("lanternFlame", {
		layers = {
			{ s = "bite", pitch = 2.8, vol = 0.1, len = 0.08 },
			{ s = "air", pitch = 1.6, hold = 0.5, a = 0.05, r = 0.4, vol = 0.16 },
		},
		jitter = 0.05,
	})
	Sfx.define("castOff", {
		layers = {
			{ s = "step2", pitch = 0.7, vol = 0.7 },
			{ s = "bite", pitch = 1.6, vol = 0.24, len = 0.1 },
			{ s = "tone", semi = -24, to = 1.3, hold = 0.9, a = 0.1, r = 0.6, vol = 0.34, at = 0.1 },
			{ s = "air", pitch = 0.6, to = 1.7, hold = 1.5, a = 0.6, r = 0.7, vol = 0.5, at = 0.15 },
			{ s = "thud", pitch = 0.9, vol = 0.6, at = 0.42 },
		},
	})
	-- First cast-off, piece by piece. Sounds.castOff puts them in order.
	Sfx.define("ropeSnap", {
		layers = {
			{ s = "bite", pitch = 2.1, vol = 0.45, len = 0.09 },
			{ s = "step2", pitch = 0.6, vol = 1 },
			{ s = "thud", pitch = 1.4, vol = 0.8 },
			{ s = "tone", semi = 2, to = 0.3, hold = 0.2, r = 0.16, vol = 0.24, trem = 30 },
		},
		group = "world",
	})
	Sfx.define("hullGroan", {
		layers = {
			{ s = "tone", semi = -24, to = 0.7, hold = 1.7, a = 0.12, r = 1, vol = 0.95, drive = 0.3, wide = 16 },
			{ s = "rumble", pitch = 0.4, hold = 1.9, a = 0.2, r = 1.2, vol = 0.6, high = -22 },
			{ s = "rise", pitch = 0.24, vol = 0.7, at = 0.1, high = -6 },
			{ s = "step", pitch = 0.4, vol = 0.6, at = 0.7 },
		},
		group = "big",
	})
	Sfx.define("sailsFill", {
		layers = {
			{ s = "air", pitch = 0.5, to = 1.9, hold = 3.4, a = 1.1, r = 1.8, vol = 0.95 },
			{ s = "thud", pitch = 0.6, vol = 1, at = 0.55 },
			{ s = "swish", pitch = 0.5, vol = 0.6, at = 0.4 },
			{ s = "thud", pitch = 0.85, vol = 0.6, at = 0.82 },
		},
		group = "big",
	})
	-- Paper, cork and brass: the table and its pages
	Sfx.define(
		"hover",
		{ layers = { { s = "step", pitch = 1.9, vol = 0.12 } }, jitter = 0.06, gap = 0.05, group = "ui" }
	)
	Sfx.define("tap", {
		layers = {
			{ s = "step2", pitch = 1.3, vol = 0.45 },
			{ s = "thud", pitch = 2.1, vol = 0.24 },
			{ s = "note", semi = 7, vol = 0.12, len = 0.05 },
		},
		jitter = 0.04,
		group = "ui",
	})
	Sfx.define("page", {
		layers = {
			{ s = "rise", pitch = 1.5, vol = 0.4, high = 4 },
			{ s = "swish", pitch = 2.4, vol = 0.16, len = 0.3 },
			{ s = "step", pitch = 1.1, vol = 0.24, at = 0.14 },
		},
		jitter = 0.08,
		group = "ui",
	})
	Sfx.define("shut", {
		layers = {
			{ s = "rise", pitch = 1.9, vol = 0.26 },
			{ s = "thud", pitch = 1.2, vol = 0.45, at = 0.06 },
			{ s = "step2", pitch = 0.9, vol = 0.3, at = 0.07 },
		},
		group = "ui",
	})
	Sfx.define("deny", {
		layers = {
			{ s = "thud", pitch = 1.2, vol = 0.5 },
			{ s = "note", semi = -8, vol = 0.24, len = 0.08 },
			{ s = "step", pitch = 0.7, vol = 0.4, at = 0.09 },
		},
		group = "ui",
	})
	-- The winch pawl on an empty rope: barely there, however fast the key is pressed.
	Sfx.define("slack", {
		layers = { { s = "step2", pitch = 1.7, vol = 0.14 } },
		jitter = 0.08,
		gap = 0.8,
		group = "ui",
	})
	Sfx.define("brush", {
		layers = {
			{ s = "splash", pitch = 2.6, vol = 0.24, len = 0.4 },
			{ s = "swish", pitch = 1.7, vol = 0.3, len = 0.5 },
			{ s = "swish", pitch = 2, vol = 0.24, len = 0.4, at = 0.16 },
		},
		jitter = 0.1,
		group = "ui",
	})
	Sfx.define("reward", {
		layers = {
			{ s = "note", semi = 4, vol = 0.3, echo = 0.3 },
			{ s = "note", semi = 7, vol = 0.3, at = 0.08, echo = 0.3 },
			{ s = "note", semi = 12, vol = 0.36, at = 0.16, echo = 0.7 },
			{ s = "tone", semi = -12, hold = 0.9, a = 0.05, r = 0.7, vol = 0.18, chorus = 0.7 },
			{ s = "tone", semi = -5, hold = 0.9, a = 0.05, r = 0.7, vol = 0.14, chorus = 0.7 },
		},
		group = "ui",
	})
	-- Three mallet blows, then the new part sings.
	Sfx.define("built", {
		layers = {
			{ s = "step2", pitch = 1.1, vol = 0.9 },
			{ s = "thud", pitch = 1.2, vol = 0.8 },
			{ s = "step2", pitch = 1.1, vol = 0.9, at = 0.19 },
			{ s = "thud", pitch = 1.25, vol = 0.8, at = 0.19 },
			{ s = "step2", pitch = 0.9, vol = 1, at = 0.42 },
			{ s = "thud", pitch = 0.7, vol = 1, at = 0.42 },
			{ s = "tone", semi = -12, hold = 1.5, a = 0.04, r = 1.1, vol = 0.34, drive = 0.4, wide = 9, at = 0.46 },
			{ s = "tone", semi = -5, hold = 1.5, a = 0.05, r = 1.1, vol = 0.26, drive = 0.3, wide = 9, at = 0.5 },
			{ s = "tone", semi = 4, hold = 1.5, a = 0.06, r = 1.1, vol = 0.22, wide = 9, at = 0.54 },
			{ s = "note", semi = 12, vol = 0.36, at = 0.54, echo = 0.7 },
			{ s = "note", semi = 19, vol = 0.3, at = 0.64, echo = 0.8 },
		},
		group = "big",
		duck = 0.5,
		duckTime = 1.2,
	})
	-- A new rank: horns climb a fifth and land on the open chord.
	Sfx.define("fanfare", {
		layers = {
			{ s = "tone", semi = -5, hold = 0.16, a = 0.02, r = 0.06, vol = 0.36, drive = 0.5, wide = 9 },
			{ s = "tone", semi = -5, hold = 0.12, a = 0.02, r = 0.05, vol = 0.36, drive = 0.5, wide = 9, at = 0.2 },
			{ s = "tone", semi = 0, hold = 0.2, a = 0.02, r = 0.08, vol = 0.38, drive = 0.5, wide = 9, at = 0.34 },
			{ s = "tone", semi = -12, hold = 1.9, a = 0.03, r = 1.4, vol = 0.36, drive = 0.5, wide = 9, at = 0.56 },
			{ s = "tone", semi = 0, hold = 1.9, a = 0.03, r = 1.4, vol = 0.3, drive = 0.4, wide = 9, at = 0.56 },
			{ s = "tone", semi = 7, hold = 1.9, a = 0.03, r = 1.4, vol = 0.3, drive = 0.4, wide = 9, at = 0.56 },
			{ s = "choir", semi = 4, hold = 2.1, a = 0.15, r = 1.5, vol = 0.3, chorus = 1, at = 0.56 },
			{ s = "thud", pitch = 0.6, vol = 0.9, at = 0.56 },
			{ s = "boom", pitch = 1.4, vol = 0.3, at = 0.56, high = -10, len = 1.2 },
			{ s = "note", semi = 24, vol = 0.24, at = 0.6, echo = 0.9 },
		},
		group = "big",
		duck = 0.75,
		duckTime = 1.9,
	})
	-- A new place on the chart: the quill, then a chord that opens like a view.
	Sfx.define("charted", {
		layers = {
			{ s = "swish", pitch = 3.2, vol = 0.18, len = 0.24 },
			{ s = "swish", pitch = 3.8, vol = 0.16, len = 0.2, at = 0.14 },
			{ s = "tone", semi = -12, hold = 2.4, a = 0.3, r = 1.6, vol = 0.24, chorus = 0.8, at = 0.2 },
			{ s = "tone", semi = -5, hold = 2.3, a = 0.3, r = 1.6, vol = 0.22, chorus = 0.8, at = 0.28 },
			{ s = "choir", semi = 2, hold = 2.2, a = 0.4, r = 1.5, vol = 0.26, chorus = 1, at = 0.36 },
			{ s = "choir", semi = 7, hold = 2.1, a = 0.4, r = 1.5, vol = 0.22, chorus = 1, at = 0.46 },
			{ s = "note", semi = 14, vol = 0.26, at = 0.5, echo = 0.8 },
		},
		group = "big",
		duck = 0.6,
		duckTime = 1.6,
	})
	-- The sum on the voyage page: a stamp with weight.
	Sfx.define("sum", {
		layers = {
			{ s = "thud", pitch = 0.8, vol = 0.8 },
			{ s = "step2", pitch = 0.8, vol = 0.6 },
			{ s = "tone", semi = -12, hold = 0.9, a = 0.02, r = 0.7, vol = 0.26, chorus = 0.7 },
			{ s = "tone", semi = 4, hold = 0.9, a = 0.02, r = 0.7, vol = 0.2, chorus = 0.7 },
			{ s = "note", semi = 16, vol = 0.3, echo = 0.6 },
		},
		group = "ui",
	})
end

-- Raises the music for a while: 1 is a chase or a breach.
function Sounds.excite(amount: number)
	heat = math.max(heat, amount)
end

-- Below deck, at the table: close timber walls. Outside: the whole sky.
function Sounds.indoors(inside: boolean)
	Sfx.place(if inside then "wood" else "sky", 0.4)
	Sfx.setLevel("amb", if inside then 0.2 else 0.5)
end

-- The grand moment of the game: rope, silence, hull, sails, and the sky opens.
function Sounds.castOff()
	Sfx.play("ropeSnap")
	Sfx.duck(1, 0.6, 2.4)
	task.delay(0.25, Sfx.play, "hullGroan", nil)
	task.delay(0.75, Sfx.play, "sailsFill", nil)
	task.delay(1.15, function()
		Sfx.chord({ -12, -5, 0, 4, 7 }, 3, { s = "choir", a = 0.6, vol = 0.3, chorus = 1, strum = 0.05 })
		Sfx.chord({ -24, -12, -5 }, 3, { a = 0.4, vol = 0.3, drive = 0.2 })
		Sfx.play("shipBell", { vol = 0.7 })
		Sounds.excite(0.7)
	end)
end

local function sing(degrees: { number }, vol: number)
	if song then
		song.sting(degrees, { s = "note", vol = vol, echo = 0.8, octave = 0 })
		song.sting(degrees, { s = "tone", vol = vol * 0.4, hold = 0.5, a = 0.02, r = 0.4, chorus = 0.8, octave = -1 })
	end
end

-- Each flame adds the next note of the voyage tune. The lantern that comes home finishes it.
function Sounds.lantern(stage: string)
	if stage == "home" then
		Sfx.play("lanternHome")
		Sfx.duck(0.5, 1.4)
		sing(TUNE, 0.4)
		task.delay(#TUNE * 0.2 + 0.15, function()
			Sfx.chord({ -12, -5, 0, 4, 12 }, 1.8, { s = "choir", a = 0.12, vol = 0.32, chorus = 1, strum = 0.04 })
		end)
		lit = 0
		return
	end
	if stage == "left" then
		lit = 0
	end
	lit = lit % (#TUNE - 1) + 1
	Sfx.play(if stage == "left" then "lanternLeft" else "lanternFlame")
	sing({ TUNE[lit] }, 0.45)
end

function Sounds.start()
	recipes()
	Sounds.indoors(false)
	wind = Sfx.loop({ s = "air", pitch = 0.62, vol = 0.5, high = -12, rec = "amb" }, nil, "amb")
	gust = Sfx.loop({ s = "air", pitch = 1.25, vol = 0.5, low = -14 }, nil, "amb")
	gale = Sfx.loop({ s = "rumble", pitch = 0.4, vol = 0.5, high = -24 }, nil, "amb")
	engine =
		Sfx.loop({ s = "swish", pitch = 0.5, vol = 0.5, from = 0.3, len = 0.5, high = -14, rec = "amb2" }, nil, "amb")
	for _, l in { wind, gust, gale, engine } do
		if l then
			l.set(0, nil, 0)
		end
	end
	if wind then
		breath = wind.sound:FindFirstChildOfClass("EqualizerSoundEffect")
	end
	-- Rising seafaring theme in 6/8. Pads and a low choir hold the harmony; bells carry the tune.
	song = Sfx.music({
		bpm = 74,
		scale = Sfx.Scales.major,
		root = 0,
		track = "main",
		voices = {
			{ s = "tone", steps = "0.....4.....5.....3.....", octave = -2, hold = 6, a = 0.25, r = 0.5, vol = 0.34 },
			{
				s = "tone",
				steps = "0.....1.....2.....0.....",
				octave = -1,
				chord = { 2, 4 },
				hold = 6.4,
				a = 0.5,
				r = 0.7,
				vol = 0.24,
				chorus = 0.9,
				high = -8,
			},
			{ steps = "0.24.24.24.25.25.23.13.1", octave = -1, vol = 0.2, echo = 0.4 },
			{ steps = "4..5.47..4..3..1.24.....", octave = 0, vol = 0.34, echo = 0.6, chance = 0.9 },
			{ steps = "0..0..0..0..0..0..0..0..", octave = -2, s = "thud", vol = 0.3, min = 0.35 },
			{
				s = "choir",
				steps = "4.....4.....2.....5.....",
				octave = -1,
				chord = { 3 },
				hold = 6.2,
				a = 0.5,
				r = 0.8,
				vol = 0.24,
				chorus = 1,
				min = 0.45,
			},
			{ steps = "7.68.7..5.7.65.4..3.12..", octave = 0, vol = 0.26, echo = 0.5, min = 0.5 },
			{
				s = "tone",
				steps = "7.....8.....9.....7..8..",
				octave = -1,
				hold = 5,
				a = 0.06,
				r = 0.5,
				vol = 0.22,
				drive = 0.4,
				wide = 9,
				min = 0.68,
			},
			{ steps = "..x..x..x..x..x..x..x.xx", s = "step", octave = 1, vol = 0.3, min = 0.6 },
		} :: { any },
	})
	-- From the calm air the wall only mutters now and then. Close to it, every strike is heard.
	local lastRoll = -60
	Env.onThunder = function(_: Vector3, away: number)
		local t = os.clock()
		if t - lastRoll < math.clamp((away - 350) / 45, 0, 18) then
			return
		end
		lastRoll = t
		task.delay(math.min(away / 900, 1.4), function()
			Sfx.play("thunder", { vol = 0.8, power = math.clamp(1.1 - away / 1200, 0.2, 1) })
		end)
	end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		local step = acc
		acc = 0
		local pose, stats, state = ShipCarry.read()
		local speed, height, turn, rush = 0, 0, 0, 0
		if pose and stats and state then
			speed = math.clamp(math.abs(state.speed) / math.max(1, stats.maxSpeed), 0, 1)
			rush = math.clamp((state.speed / math.max(1, stats.maxSpeed) - 1) / 0.45, 0, 1)
			height = math.clamp((pose.Position.Y - 120) / 260, 0, 1)
			turn = math.clamp(math.abs(state.yawRate) / math.max(0.01, stats.turnRate), 0, 1)
		end
		local throttle = math.abs(ShipCarry.controls().throttle)
		local storm = Env.storm()
		if wind then
			wind.set(
				0.3 + speed * 0.6 + height * 0.1 + rush * 0.35,
				0.5 + speed * 0.7 + height * 0.15 + rush * 0.4,
				0.4
			)
		end
		if breath and breath.Parent then
			breath.HighGain += (-16 + speed * 14 + height * 4 - breath.HighGain) * 0.25
		end
		if gust then
			gust.set(speed * speed * 0.3 + storm * 0.4 + rush * 0.5, 1.1 + speed * 0.5 + turn * 0.3 + rush * 0.35, 0.4)
		end
		if gale then
			gale.set(storm * 0.9, 0.36 + storm * 0.12, 0.6)
		end
		if engine then
			engine.set(0.06 + throttle * 0.2, 0.42 + speed * 0.34 + throttle * 0.1, 0.3)
		end
		heat = math.max(0, heat - step * 0.07)
		if song then
			song.intensity(math.clamp(0.22 + speed * 0.28 + height * 0.24 + storm * 0.2 + heat, 0, 1))
		end
		-- The harder she turns, the more the hull has to say.
		nextCreak -= step * (0.6 + speed + turn * speed * 7)
		if nextCreak <= 0 then
			nextCreak = 4 + math.random() * 5
			Sfx.play("creak", { vol = 0.8, power = math.clamp(0.25 + turn * speed, 0, 1) })
		end
		nextFlap = math.max(0, nextFlap - step)
		if turn > 0.75 and speed > 0.45 and nextFlap == 0 then
			nextFlap = 5 + math.random() * 3
			Sfx.play("luff", { power = speed })
		end
	end)
end

return Sounds
