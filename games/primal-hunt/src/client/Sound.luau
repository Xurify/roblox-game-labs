--!strict
-- Hide drums, bone, wood and wet teeth. Every noise in the forest is a recipe here: a click you feel, a body, a tail.
local Sfx = require(script.Parent.Kit.Sfx)
local State = require(script.Parent.State)

local Sound = {}

local d = Sfx.define

---------------------------------------------------------------- the interface: bone and hide
d("hover", {
	layers = { { s = "step2", pitch = 2.1, vol = 0.09, high = -8 } },
	jitter = 0.08,
	gap = 0.04,
	group = "ui",
})
d("tap", {
	layers = {
		{ s = "step2", pitch = 1.5, vol = 0.34 },
		{ s = "thud", pitch = 1.9, vol = 0.3, low = 3 },
		{ s = "tone", semi = -17, hold = 0.07, r = 0.06, to = 0.7, vol = 0.12 },
	},
	jitter = 0.05,
	group = "ui",
})
d("whoosh", {
	layers = {
		{ s = "air", pitch = 1.3, to = 2, hold = 0.34, a = 0.12, r = 0.2, vol = 0.3 },
		{ s = "swish", pitch = 1.7, vol = 0.22, len = 0.4, high = -10 },
	},
	jitter = 0.08,
})
d("hide", {
	layers = {
		{ s = "swish", pitch = 2.3, vol = 0.24, len = 0.3, low = -10 },
		{ s = "rise", pitch = 0.8, vol = 0.3 },
		{ s = "step2", pitch = 1.1, vol = 0.3, at = 0.05 },
	},
	jitter = 0.1,
	group = "ui",
})
d("open", { -- a hide pulled off the wall
	layers = {
		{ s = "swish", pitch = 1.9, vol = 0.24, len = 0.34, high = -8 },
		{ s = "step2", pitch = 0.95, vol = 0.32, at = 0.06 },
		{ s = "thud", pitch = 1.3, vol = 0.34, low = 3, at = 0.07 },
	},
	jitter = 0.06,
	group = "ui",
})
d("reward", { -- bones poured on a drum
	layers = {
		{ s = "step2", pitch = 2.2, vol = 0.24 },
		{ s = "step2", pitch = 1.8, vol = 0.22, at = 0.07 },
		{ s = "step2", pitch = 2.5, vol = 0.2, at = 0.13 },
		{ s = "thud", pitch = 0.9, vol = 0.5, low = 5, at = 0.16 },
		{ s = "note", semi = 0, vol = 0.14, at = 0.16 },
		{ s = "note", semi = 7, vol = 0.14, at = 0.24, echo = 0.4 },
	},
	group = "ui",
})
d("ready", {
	layers = {
		{ s = "note", semi = 14, vol = 0.14 },
		{ s = "tone", semi = 2, hold = 0.22, a = 0.02, r = 0.18, vol = 0.05, chorus = 0.4 },
	},
	group = "ui",
})
d("refuse", {
	layers = {
		{ s = "step2", pitch = 0.6, vol = 0.45 },
		{ s = "tone", semi = -22, hold = 0.14, r = 0.1, to = 0.75, vol = 0.22 },
	},
	gap = 0.15,
	group = "ui",
})
d("bigDrum", {
	layers = {
		{ s = "step", pitch = 0.4, vol = 0.4 },
		{ s = "thud", pitch = 0.36, vol = 1, low = 8 },
		{ s = "tone", semi = -28, hold = 0.9, r = 0.8, to = 0.6, vol = 0.5 },
		{ s = "boom", pitch = 0.8, vol = 0.25, high = -30, wet = true },
	},
	duck = 0.35,
	duckTime = 0.4,
	group = "ui",
})
d("horn", { -- the lodge calls you out
	layers = {
		{
			s = "tone",
			semi = -17,
			hold = 1.5,
			a = 0.14,
			r = 0.6,
			vol = 0.34,
			drive = 0.3,
			wide = 14,
			chorus = 0.5,
			high = -6,
		},
		{
			s = "tone",
			semi = -10,
			at = 0.42,
			hold = 1.3,
			a = 0.1,
			r = 0.7,
			vol = 0.24,
			drive = 0.25,
			wide = 16,
			chorus = 0.5,
		},
		{ s = "air", pitch = 0.8, hold = 1.2, a = 0.2, r = 0.6, vol = 0.1 },
	},
	group = "big",
	duck = 0.4,
	duckTime = 1,
})
d("won", { -- the pack sings it down
	layers = {
		{ s = "thud", pitch = 0.36, vol = 1, low = 8 },
		{ s = "thud", pitch = 0.42, vol = 0.8, at = 0.34, low = 6 },
		{ s = "choir", semi = -12, hold = 2.6, a = 0.12, r = 1.4, vol = 0.34, chorus = 0.7, wide = 12, at = 0.34 },
		{ s = "choir", semi = -5, hold = 2.4, a = 0.2, r = 1.4, vol = 0.26, chorus = 0.7, at = 0.42 },
		{ s = "choir", semi = 2, hold = 2.2, a = 0.3, r = 1.4, vol = 0.22, chorus = 0.8, at = 0.56 },
		{ s = "tone", semi = -24, hold = 2.4, a = 0.05, r = 1.6, vol = 0.3 },
	},
	group = "big",
	duck = 0.7,
	duckTime = 2.4,
})
d("away", { -- it walks off into the fog
	layers = {
		{ s = "thud", pitch = 0.4, vol = 0.8, low = 6 },
		{ s = "tone", semi = -22, hold = 2.6, a = 0.3, r = 1.6, to = 0.94, vol = 0.32, chorus = 0.6, wide = 18 },
		{ s = "choir", semi = -15, hold = 2.2, a = 0.5, r = 1.4, to = 0.94, vol = 0.18, chorus = 0.7 },
		{ s = "voice", pitch = 0.16, vol = 0.35, at = 0.5, echo = 1, high = -20, wet = true },
	},
	group = "big",
	duck = 0.6,
	duckTime = 2,
})
d("stamp", {
	layers = {
		{ s = "step2", pitch = 1.1, vol = 0.5 },
		{ s = "thud", pitch = 0.8, vol = 0.9, low = 5 },
		{ s = "note", semi = 7, vol = 0.2, at = 0.06, echo = 0.5 },
		{ s = "note", semi = 12, vol = 0.22, at = 0.13, echo = 0.6 },
	},
	group = "ui",
})
d("coin", { layers = { { s = "step2", pitch = 2.4, vol = 0.2 }, { s = "note", semi = 7, vol = 0.12 } }, group = "ui" })

---------------------------------------------------------------- the pack's weapons
d("shotSnarer", {
	layers = {
		{ s = "step2", pitch = 2.4, vol = 0.3 },
		{ s = "thud", pitch = 2.1, vol = 0.5 },
		{ s = "swish", pitch = 3, vol = 0.12, len = 0.15 },
		{ s = "tone", semi = -8, hold = 0.07, r = 0.05, to = 0.5, vol = 0.14 },
	},
	jitter = 0.09,
	gap = 0.05,
})
d("shotMender", {
	layers = {
		{ s = "note", semi = 9, vol = 0.1 },
		{ s = "thud", pitch = 2.6, vol = 0.35 },
		{ s = "tone", semi = 9, hold = 0.12, r = 0.1, to = 1.3, vol = 0.05, chorus = 0.5 },
	},
	jitter = 0.06,
	gap = 0.05,
})
d("shotWarden", {
	layers = {
		{ s = "bite", pitch = 2.6, vol = 0.1, len = 0.06 },
		{ s = "thud", pitch = 1.6, vol = 0.6, low = 3 },
		{ s = "tone", semi = -15, hold = 0.1, r = 0.08, to = 0.4, vol = 0.18, drive = 0.3 },
	},
	jitter = 0.08,
	gap = 0.05,
})
d("shotStriker", {
	layers = {
		{ s = "step2", pitch = 1.8, vol = 0.3 },
		{ s = "boom", pitch = 3, vol = 0.28, len = 0.3 },
		{ s = "thud", pitch = 1.2, vol = 0.65, low = 4 },
		{ s = "air", pitch = 2.4, hold = 0.18, r = 0.16, vol = 0.08, at = 0.03 },
	},
	jitter = 0.08,
	gap = 0.05,
})
d("thunk", { -- a bolt goes into hide
	layers = {
		{ s = "step2", pitch = 1.7, vol = 0.3 },
		{ s = "thud", pitch = 1.5, vol = 0.45 },
		{ s = "bite", pitch = 1.4, vol = 0.18, len = 0.1, low = -8 },
	},
	jitter = 0.12,
	gap = 0.06,
})
d("sore", { -- a hit on the wound that never closed
	layers = {
		{ s = "bite", pitch = 0.95, vol = 0.4, len = 0.22, low = 4 },
		{ s = "thud", pitch = 1, vol = 0.6, low = 4 },
		{ s = "note", semi = 12, vol = 0.16, echo = 0.4 },
	},
	jitter = 0.08,
	gap = 0.12,
})
d("hit", { -- its claws find you: leather, ribs, breath
	layers = {
		{ s = "step2", pitch = 0.85, vol = 0.45 },
		{ s = "thud", pitch = 0.8, vol = 0.8, low = 5 },
		{ s = "bite", pitch = 0.75, vol = 0.28, len = 0.18, min = 0.6 },
		{ s = "air", pitch = 0.9, hold = 0.16, r = 0.14, vol = 0.12, at = 0.03 },
	},
	jitter = 0.1,
	gap = 0.25,
	group = "world",
})
d("heavyHit", {
	layers = {
		{ s = "step2", pitch = 1, vol = 0.5 },
		{ s = "thud", pitch = 0.55, vol = 1, low = 7 },
		{ s = "bite", pitch = 0.6, vol = 0.45, len = 0.3 },
		{ s = "tone", semi = -20, hold = 0.35, r = 0.3, to = 0.4, vol = 0.45, drive = 0.2 },
	},
	jitter = 0.08,
	duck = 0.25,
	duckTime = 0.2,
})
d("harpoon", {
	layers = {
		{ s = "step2", pitch = 0.9, vol = 0.6 },
		{ s = "swish", pitch = 2.4, vol = 0.5, len = 0.3 },
		{ s = "thud", pitch = 0.8, vol = 1, low = 5, at = 0.06 },
		{ s = "bite", pitch = 0.8, vol = 0.35, at = 0.1, len = 0.3 },
		{ s = "tone", semi = -5, hold = 0.5, r = 0.42, to = 1.25, vol = 0.16, trem = 17, drive = 0.3, at = 0.08 }, -- rope sings
	},
	jitter = 0.05,
	duck = 0.3,
	duckTime = 0.25,
})
d("jet", {
	layers = {
		{ s = "swish", pitch = 1.5, vol = 0.4, len = 0.5 },
		{ s = "rumble", pitch = 1.9, hold = 0.5, a = 0.03, r = 0.35, vol = 0.24 },
		{ s = "air", pitch = 1.5, to = 2.2, hold = 0.55, a = 0.03, r = 0.4, vol = 0.34 },
	},
	jitter = 0.06,
})
d("cage", {
	layers = {
		{ s = "thud", pitch = 0.45, vol = 1, low = 6 },
		{ s = "tone", semi = -17, hold = 1.5, a = 0.01, r = 1.2, vol = 0.34, chorus = 0.6 },
		{ s = "tone", semi = -10, at = 0.07, hold = 1.4, r = 1.1, vol = 0.24, chorus = 0.6 },
		{ s = "tone", semi = -5, at = 0.14, hold = 1.3, r = 1.1, vol = 0.2, chorus = 0.6 },
		{ s = "note", semi = 7, vol = 0.3, at = 0.14, echo = 0.8 },
		{ s = "boom", pitch = 0.9, vol = 0.4, wet = true },
	},
	group = "big",
	duck = 0.6,
	duckTime = 0.8,
})
d("heal", {
	layers = {
		{ s = "tone", semi = -5, hold = 0.9, a = 0.1, r = 0.6, vol = 0.12, chorus = 0.8 },
		{ s = "tone", semi = 2, at = 0.08, hold = 0.9, a = 0.1, r = 0.6, vol = 0.1, chorus = 0.8 },
		{ s = "note", semi = 7, vol = 0.18, echo = 0.7 },
		{ s = "note", semi = 14, vol = 0.2, at = 0.14, echo = 0.8 },
		{ s = "rise", pitch = 1.1, vol = 0.35 },
	},
})
d("shield", {
	layers = {
		{ s = "step2", pitch = 0.9, vol = 0.4 },
		{ s = "thud", pitch = 1, vol = 0.6 },
		{ s = "tone", semi = -14, hold = 0.7, r = 0.55, vol = 0.22, chorus = 0.5 },
		{ s = "tone", semi = -7, at = 0.04, hold = 0.7, r = 0.55, vol = 0.16, chorus = 0.5 },
	},
})
d("explosion", { -- the sky falls
	layers = {
		{ s = "step2", pitch = 0.7, vol = 0.7 },
		{ s = "boom", pitch = 0.55, vol = 1 },
		{ s = "thud", pitch = 0.32, vol = 1, low = 9 },
		{ s = "tone", semi = -26, hold = 1.4, r = 1.2, to = 0.35, vol = 0.8 },
		{ s = "rumble", pitch = 0.6, hold = 2.4, a = 0.1, r = 1.8, vol = 0.45, at = 0.15 },
		{ s = "splash", pitch = 0.45, vol = 0.3, at = 0.3, high = -14 },
	},
	jitter = 0.04,
	group = "big",
	duck = 0.8,
	duckTime = 1,
	far = true,
})

---------------------------------------------------------------- the beast
d("chomp", {
	layers = {
		{ s = "bite", pitch = 0.7, vol = 0.6, low = 5 },
		{ s = "step2", pitch = 0.5, vol = 0.7, at = 0.05 },
		{ s = "splash", pitch = 1.8, vol = 0.14, len = 0.3, at = 0.04 },
		{ s = "voice", pitch = 0.22, vol = 0.2, drive = 0.4, at = 0.08 },
	},
	jitter = 0.12,
	gap = 0.2,
})
d("claw", {
	layers = {
		{ s = "swish", pitch = 2, vol = 0.5, len = 0.35 },
		{ s = "bite", pitch = 1.1, vol = 0.4, at = 0.05, len = 0.22 },
		{ s = "thud", pitch = 0.9, vol = 0.4, at = 0.05 },
	},
	jitter = 0.1,
})
d("roar", {
	layers = {
		{ s = "voice", pitch = 0.2, vol = 1, echo = 0.7, drive = 0.55, low = 6 },
		{ s = "bite", pitch = 0.3, vol = 0.7, drive = 0.5, low = 6 },
		{ s = "rumble", pitch = 0.9, hold = 1.5, a = 0.06, r = 0.9, to = 0.6, vol = 0.45 },
		{ s = "tone", semi = -28, hold = 1.4, a = 0.06, r = 0.8, to = 0.6, vol = 0.6, drive = 0.9, trem = 18 },
		{ s = "air", pitch = 0.8, hold = 1.3, a = 0.05, r = 0.8, to = 0.6, vol = 0.3, min = 0.5 },
	},
	jitter = 0.05,
	far = true,
	duck = 0.6,
	duckTime = 0.9,
	group = "big",
})
d("bigRoar", {
	layers = {
		{ s = "voice", pitch = 0.13, vol = 1, echo = 1, drive = 0.6, low = 8 },
		{ s = "voice", pitch = 0.17, vol = 0.9, echo = 0.8, drive = 0.75, at = 0.08 },
		{ s = "bite", pitch = 0.2, vol = 1, drive = 0.6, low = 8 },
		{ s = "rumble", pitch = 0.55, hold = 2.4, a = 0.08, r = 1.5, to = 0.6, vol = 0.6 },
		{
			s = "tone",
			semi = -28,
			hold = 2.4,
			a = 0.08,
			r = 1.4,
			to = 0.6,
			vol = 0.8,
			drive = 0.9,
			trem = 18,
			wide = 24,
		},
		{ s = "choir", semi = -24, hold = 2, a = 0.15, r = 1.2, to = 0.6, vol = 0.35, drive = 0.5, wide = 30 },
		{ s = "air", pitch = 0.7, hold = 2.2, a = 0.05, r = 1.4, to = 0.6, vol = 0.4 },
	},
	group = "big",
	duck = 0.7,
	duckTime = 2,
	far = true,
})
d("farRoar", {
	layers = {
		{ s = "voice", pitch = 0.18, vol = 0.4, echo = 1, drive = 0.3, high = -24, wet = true },
		{ s = "voice", pitch = 0.23, vol = 0.25, echo = 1, high = -20, at = 0.1, wet = true },
		{
			s = "tone",
			semi = -26,
			hold = 1.6,
			a = 0.3,
			r = 1.1,
			to = 0.8,
			vol = 0.12,
			trem = 14,
			high = -20,
			wet = true,
		},
	},
	jitter = 0.1,
	group = "world",
})
d("footfall1", {
	layers = {
		{ s = "step", pitch = 0.7, vol = 0.35 },
		{ s = "thud", pitch = 1.3, vol = 0.18 },
		{ s = "swish", pitch = 2.6, vol = 0.04, len = 0.18 },
	},
	jitter = 0.12,
})
d("footfall2", {
	layers = {
		{ s = "step", pitch = 0.5, vol = 0.4 },
		{ s = "thud", pitch = 0.65, vol = 0.6, low = 4 },
		{ s = "tone", semi = -29, hold = 0.22, r = 0.2, to = 0.6, vol = 0.25 },
	},
	jitter = 0.1,
})
d("footfall3", {
	layers = {
		{ s = "step", pitch = 0.35, vol = 0.5 },
		{ s = "thud", pitch = 0.42, vol = 1, low = 7 },
		{ s = "tone", semi = -33, hold = 0.45, r = 0.4, to = 0.5, vol = 0.6 },
		{ s = "rumble", pitch = 1, hold = 0.7, a = 0.05, r = 0.6, vol = 0.16, at = 0.06 },
	},
	jitter = 0.08,
})
d("stepSoft", {
	layers = { { s = "step", pitch = 0.8, vol = 0.15 }, { s = "swish", pitch = 3.2, vol = 0.03, len = 0.1 } },
	jitter = 0.22,
})
d("cocoon", { -- wet silk, and something breathing inside it
	layers = {
		{ s = "swish", pitch = 0.4, vol = 0.6 },
		{ s = "bite", pitch = 0.4, vol = 0.4, at = 0.3 },
		{ s = "voice", pitch = 0.1, vol = 0.5, echo = 0.8 },
		{
			s = "tone",
			semi = -29,
			hold = 3.4,
			a = 1.2,
			r = 0.8,
			to = 1.35,
			vol = 0.4,
			trem = 5,
			drive = 0.3,
			wide = 20,
		},
		{ s = "choir", semi = -17, hold = 3.4, a = 2.2, r = 0.4, to = 1.12, vol = 0.18, chorus = 0.8, wide = 26 },
	},
	group = "big",
	duck = 0.5,
	duckTime = 3,
})
d("heart", {
	layers = {
		{ s = "thud", pitch = 0.4, vol = 0.7, low = 8, high = -20 },
		{ s = "thud", pitch = 0.33, vol = 0.5, at = 0.19, low = 8, high = -20 },
	},
	group = "world",
	jitter = 0.03,
})
d("burst", {
	layers = {
		{ s = "bite", pitch = 0.45, vol = 1 },
		{ s = "splash", pitch = 0.6, vol = 0.6 },
		{ s = "boom", pitch = 0.5, vol = 1 },
		{ s = "thud", pitch = 0.32, vol = 1, low = 9 },
		{ s = "tone", semi = -31, hold = 1.7, r = 1.5, to = 0.4, vol = 0.9 },
		{ s = "rumble", pitch = 0.5, hold = 3, a = 0.1, r = 2.2, vol = 0.5, at = 0.1 }, -- the ground heaves
		{ s = "swish", pitch = 0.7, vol = 0.3, at = 0.35 }, -- leaves come down
	},
	group = "big",
	duck = 1,
	duckTime = 1.4,
	far = true,
})
d("crack", {
	layers = {
		{ s = "bite", pitch = 2.4, vol = 0.5 },
		{ s = "boom", pitch = 1.6, vol = 0.5 },
		{ s = "note", semi = 24, vol = 0.3, echo = 0.7 },
		{ s = "note", semi = 19, vol = 0.25, at = 0.05, echo = 0.7 },
		{ s = "tone", semi = 7, hold = 0.7, r = 0.6, vol = 0.08, chorus = 0.7, at = 0.04 },
	},
	duck = 0.3,
	duckTime = 0.3,
})
d("breath", {
	layers = {
		{ s = "bite", pitch = 0.6, vol = 0.3 },
		{ s = "rumble", pitch = 1.3, hold = 1.5, a = 0.08, r = 0.7, vol = 0.6, drive = 0.25 },
		{ s = "air", pitch = 0.9, to = 1.4, hold = 1.5, a = 0.05, r = 0.7, vol = 0.5, drive = 0.2 },
		{ s = "voice", pitch = 0.3, vol = 0.4, drive = 0.5 },
	},
})
d("burrow", {
	layers = {
		{ s = "splash", pitch = 0.5, vol = 0.5, high = -20 },
		{ s = "thud", pitch = 0.5, vol = 0.8, low = 4 },
		{ s = "rumble", pitch = 0.7, hold = 1.3, a = 0.1, r = 0.9, vol = 0.45, high = -14 },
	},
})

---------------------------------------------------------------- the pack, the yard, the forest
d("down", {
	layers = {
		{ s = "thud", pitch = 0.6, vol = 0.9, low = 5 },
		{ s = "tone", semi = -10, hold = 0.9, r = 0.7, to = 0.86, vol = 0.26, chorus = 0.5 },
		{ s = "tone", semi = -17, at = 0.16, hold = 1, r = 0.8, to = 0.86, vol = 0.3, chorus = 0.5 },
	},
	duck = 0.45,
	duckTime = 0.6,
})
d("rally", {
	layers = {
		{ s = "thud", pitch = 0.8, vol = 0.5 },
		{ s = "tone", semi = -12, hold = 0.24, r = 0.12, vol = 0.24, drive = 0.2, chorus = 0.4 },
		{ s = "tone", semi = -5, at = 0.11, hold = 0.24, r = 0.12, vol = 0.24, drive = 0.2, chorus = 0.4 },
		{ s = "tone", semi = 0, at = 0.22, hold = 0.9, a = 0.03, r = 0.6, vol = 0.28, drive = 0.2, chorus = 0.5 },
	},
})
d("dummy", {
	layers = {
		{ s = "step2", pitch = 1.1, vol = 0.5 },
		{ s = "thud", pitch = 0.95, vol = 0.8 },
		{ s = "swish", pitch = 2.2, vol = 0.16, len = 0.2 }, -- straw
		{ s = "tone", semi = -12, hold = 0.12, r = 0.1, to = 0.8, vol = 0.12 }, -- the post knocks
	},
	jitter = 0.12,
	gap = 0.06,
})
d("birds", {
	layers = {
		{ s = "swish", pitch = 3, vol = 0.3, low = -20 },
		{ s = "swish", pitch = 3.6, vol = 0.24, at = 0.16, low = -20 },
		{ s = "voice", pitch = 3.1, vol = 0.1, at = 0.1 },
		{ s = "voice", pitch = 3.6, vol = 0.08, at = 0.24 },
		{ s = "voice", pitch = 3.3, vol = 0.07, at = 0.4, echo = 0.5 },
	},
	jitter = 0.2,
	far = true,
})
d("creak", { -- old wood in the dark
	layers = {
		{
			s = "tone",
			semi = -26,
			hold = 0.7,
			a = 0.1,
			r = 0.3,
			to = 1.3,
			vol = 0.12,
			trem = 31,
			drive = 0.5,
			high = -8,
		},
		{ s = "step2", pitch = 0.5, vol = 0.14, at = 0.5 },
	},
	jitter = 0.3,
	group = "amb",
})
d("owl", {
	layers = {
		{ s = "choir", semi = 5, hold = 0.24, a = 0.05, r = 0.12, to = 0.93, vol = 0.06, high = -18, wet = true },
		{
			s = "choir",
			semi = 5,
			at = 0.42,
			hold = 0.6,
			a = 0.06,
			r = 0.4,
			to = 0.88,
			vol = 0.08,
			high = -18,
			wet = true,
		},
	},
	jitter = 0.08,
	group = "amb",
})
d("frogs", {
	layers = {
		{ s = "bite", pitch = 1.9, vol = 0.06, len = 0.07 },
		{ s = "bite", pitch = 2, vol = 0.06, len = 0.07, at = 0.15 },
		{ s = "bite", pitch = 1.85, vol = 0.05, len = 0.07, at = 0.31 },
	},
	jitter = 0.25,
	group = "amb",
})

local song = nil :: any
local moonSong = nil :: any
local level = 0
local fire: any = nil
local bed: any = nil
local red = false

local function turn(loop: any, vol: number, time: number?)
	if loop then
		loop.set(vol, nil, time)
	end
end

local WHERE = { "creak", "owl", "frogs", "farRoar" }
local function wild()
	while true do
		task.wait(5 + math.random() * 8)
		local cam = workspace.CurrentCamera
		if cam and not red then
			local hunt = State.place == "hunt"
			local a = math.random() * math.pi * 2
			local spot = cam.CFrame.Position + Vector3.new(math.cos(a), 0.1, math.sin(a)) * (40 + math.random() * 50)
			local pick = WHERE[math.random(1, if hunt then 3 else 4)]
			Sfx.play(pick, { at = spot, range = 260 } :: any)
		end
	end
end

-- The heart in the cocoon. `k` 0-1: it starts slow and ends as one long roll.
function Sound.heart(pos: Vector3, k: number)
	Sfx.play("heart", { at = pos, range = 320, power = 0.4 + k * 0.6, pitch = 0.9 + k * 0.35 } :: any)
end

-- Everything stops for a breath before it comes out.
function Sound.hush(time: number)
	Sfx.duck(1, time, 0.4)
end

-- It is out: the ground, then the drums of the whole forest.
function Sound.born()
	Sfx.impact(0.9)
	Sfx.chord({ -22, -15, -10, -7 }, 2.4, { s = "choir", a = 0.05, vol = 0.32, chorus = 1, wide = 16 })
	for i, at in { 0.62, 0.9, 1.1, 1.3, 1.42, 1.54 } do
		task.delay(at, Sfx.play, "bigDrum", { vol = 0.4 + i * 0.07, pitch = 1 + i * 0.03 } :: any)
	end
end

-- The forest swallows sound; the lodge holds it close.
function Sound.at(place: string)
	Sfx.place((if place == "yard" then "wood" else "canyon") :: any, 1.2)
	if fire then
		turn(fire, if place == "yard" then 0.16 else 0)
	end
end

function Sound.start()
	Sfx.place("wood" :: any)
	pcall(function()
		bed = Sfx.loop({ s = "air", pitch = 0.42, vol = 0.16, high = -16, rec = "amb" } :: any, nil, "amb")
		turn(bed, 0.16)
		fire = Sfx.loop({ s = "rumble", pitch = 2.3, vol = 0.1, low = -12, trem = 7, rec = "amb2" } :: any, nil, "amb")
		turn(fire, 0.12)
	end)
	task.spawn(wild)
	song = Sfx.music({
		track = "main",
		bpm = 92,
		swing = 0.12,
		scale = Sfx.Scales.dorian,
		root = -10,
		voices = {
			-- the forest hums: this never stops
			{
				s = "tone",
				steps = "0...............3...............",
				octave = -2,
				hold = 17,
				a = 0.9,
				r = 1.2,
				vol = 0.3,
				chorus = 0.6,
				wide = 14,
				high = -8,
			},
			{
				s = "choir",
				steps = "0...............2...............",
				octave = -1,
				chord = { 2, 4 },
				hold = 15,
				a = 1.6,
				r = 1.6,
				vol = 0.16,
				chorus = 0.8,
				high = -12,
				max = 0.62,
			},
			-- hand drums, thicker as it comes
			{ s = "thud", steps = "0.....0...0.....", octave = -1, vol = 0.8, low = 6 },
			{ s = "step", steps = "..0.0..0..0.0.00", vol = 0.35, min = 0.3, chance = 0.85 },
			{ s = "thud", steps = "0..0..0.0..0.0..", octave = 0, vol = 0.55, min = 0.5 },
			{ s = "step2", steps = "0.000.0.0.000.00", octave = 0, vol = 0.4, min = 0.7 },
			{ s = "thud", steps = "0.0.0.0.0.0.0000", octave = -2, vol = 0.8, min = 0.82, low = 6 },
			-- a bone flute answers when it is quiet, horns when it is not
			{
				s = "tone",
				steps = "......7...5.........4...2.......",
				octave = 1,
				hold = 3,
				a = 0.08,
				r = 0.3,
				vol = 0.05,
				chorus = 0.4,
				chance = 0.7,
				max = 0.5,
				echo = 0.7,
			},
			{
				s = "tone",
				steps = "0.......0...1...0.......3...1...",
				octave = -2,
				hold = 4,
				a = 0.04,
				r = 0.2,
				vol = 0.24,
				drive = 0.45,
				wide = 18,
				min = 0.66,
			},
			{
				s = "choir",
				steps = "0.......1.......",
				octave = -1,
				hold = 7,
				a = 0.3,
				r = 0.5,
				vol = 0.2,
				min = 0.8,
				wide = 24,
			},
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

function Sound.answer(notes: { number })
	local player: any = song
	if player then
		player.sting(notes, { s = "tone", hold = 0.5, vol = 0.22, chorus = 0.5, a = 0.02, r = 0.3 } :: any)
	end
end

function Sound.bloodMoon(on: boolean)
	red = on
	if bed then
		turn(bed, if on then 0.03 else 0.16, 2) -- the forest holds its breath
	end
	if on and not moonSong then
		moonSong = Sfx.music({
			track = "alt",
			bpm = 46,
			scale = Sfx.Scales.phrygian,
			root = -14,
			voices = {
				-- three notes that should not touch
				{
					s = "choir",
					steps = "0.......0.......",
					octave = -1,
					chord = { 1, 4 },
					hold = 8,
					a = 3,
					r = 2,
					vol = 0.24,
					wide = 25,
					chorus = 1,
				},
				{
					s = "tone",
					steps = "0.......1.......",
					octave = -2,
					hold = 8,
					a = 1,
					r = 1.4,
					vol = 0.24,
					wide = 30,
				},
				{ s = "thud", steps = "0.0.....0.......", octave = -2, vol = 0.9, low = 8 },
			},
		} :: any)
	elseif not on and moonSong then
		(moonSong :: any).stop()
		moonSong = nil
	end
end

State.on("fx:firstBlood", function()
	Sound.answer({ 0, 4, 7 })
end)
State.on("broughtDown", function()
	Sound.answer({ 0, 4, 7, 12 })
end)
State.on("fx:revived", function()
	Sound.answer({ 2, 4, 7 })
end)
local purse: number? = nil
State.on("profile", function()
	local now = State.profile and State.profile.bones
	if purse and now and now ~= purse then
		Sfx.play("coin")
	end
	purse = now
end)
State.on("returnedToLodge", function()
	Sound.heat(0.2)
	Sound.bloodMoon(false)
end)

return Sound
