--!strict
-- Sound: Willow House's own palette. Felt taps, clinks and toy voices, and a music box that grows a heartbeat.
local Sfx = require(script.Parent.Kit.Sfx)

local Sound = {}

Sfx.define("press", {
	layers = {
		{ s = "step2", pitch = 1.9, vol = 0.5 },
		{ s = "thud", pitch = 1.9, vol = 0.2, at = 0.01 },
		{ s = "note", semi = 19, vol = 0.1, len = 0.12, wide = 6 },
	},
	jitter = 0.03,
})
Sfx.define("hover", { layers = { { s = "step", pitch = 2.6, vol = 0.12 } }, gap = 0.05 })
Sfx.define("tap", { layers = { { s = "step2", pitch = 1.9, vol = 0.5 } } })
Sfx.define("back", { layers = { { s = "step2", pitch = 1.4, vol = 0.45 }, { s = "swish", pitch = 1.6, vol = 0.12 } } })
Sfx.define("dull", { layers = { { s = "thud", pitch = 1.7, vol = 0.3 } } })
Sfx.define(
	"page",
	{ layers = { { s = "swish", pitch = 1.15, vol = 0.45 }, { s = "step", pitch = 1.7, vol = 0.25, at = 0.16 } } }
)
Sfx.define("letter", {
	layers = { { s = "thud", pitch = 1.35, vol = 0.5 }, { s = "step2", pitch = 1.1, vol = 0.3 } },
	jitter = 0.05,
})
Sfx.define("pop", { layers = { { s = "step2", pitch = 1.7, vol = 0.5 }, { s = "jump", pitch = 1.8, vol = 0.18 } } })
Sfx.define("coin", {
	layers = {
		{ s = "note", semi = 24, vol = 0.18, len = 0.3 },
		{ s = "note", semi = 31, vol = 0.16, at = 0.06, len = 0.5 },
	},
	jitter = 0.03,
	gap = 0.04,
})
Sfx.define(
	"cooldown",
	{ layers = { { s = "note", semi = 12, vol = 0.14, len = 0.3 }, { s = "note", semi = 19, vol = 0.14, at = 0.08 } } }
)
Sfx.define("heart", {
	layers = {
		{ s = "thud", pitch = 0.62, vol = 0.8, high = -20 },
		{ s = "tone", semi = -29, vol = 0.34, hold = 0.14, a = 0.005, r = 0.12, to = 0.7 },
		{ s = "thud", pitch = 0.52, vol = 0.55, at = 0.17, high = -24 },
		{ s = "tone", semi = -31, vol = 0.22, at = 0.17, hold = 0.14, a = 0.005, r = 0.12, to = 0.7 },
	},
	gap = 0.1,
})
-- props
Sfx.define("hop", { layers = { { s = "step", pitch = 1.5, vol = 0.24 } }, jitter = 0.16, group = "world" })
Sfx.define("clink", {
	layers = { { s = "note", semi = 26, vol = 0.24, len = 0.22 }, { s = "step2", pitch = 2.2, vol = 0.3 } },
	jitter = 0.05,
	group = "world",
})
Sfx.define("morph", {
	layers = {
		{ s = "step2", pitch = 2.3, vol = 0.34 },
		{ s = "step2", pitch = 2.6, vol = 0.34, at = 0.05 },
		{ s = "step2", pitch = 2.9, vol = 0.34, at = 0.095 },
		{ s = "step2", pitch = 3.3, vol = 0.34, at = 0.135 },
		{ s = "jump", pitch = 1.5, to = 1.7, vol = 0.6, at = 0.18 },
		{ s = "thud", pitch = 1.3, vol = 0.5, at = 0.18 },
		{ s = "swish", pitch = 1.7, vol = 0.34, at = 0.18, len = 0.3 },
		{ s = "note", semi = 19, vol = 0.16, at = 0.2, len = 0.5, wide = 8, wet = true },
	},
	group = "world",
	jitter = 0.03,
})
Sfx.define("ratchet", {
	layers = { { s = "step2", pitch = 2.4, vol = 0.34 }, { s = "bite", pitch = 2.6, vol = 0.12 } },
	jitter = 0.08,
	group = "world",
})
Sfx.define("wound", {
	layers = {
		{ s = "step2", pitch = 1.3, vol = 0.6 },
		{ s = "note", semi = 12, vol = 0.3, wide = 8 },
		{ s = "note", semi = 16, vol = 0.3, at = 0.1, wide = 8 },
		{ s = "note", semi = 19, vol = 0.3, at = 0.2, wide = 8 },
		{ s = "note", semi = 24, vol = 0.34, at = 0.3, wide = 8, wet = true },
		{ s = "tone", semi = 0, vol = 0.14, at = 0.3, hold = 0.9, a = 0.03, r = 0.8, chorus = 0.6 },
		{ s = "tone", semi = 7, vol = 0.12, at = 0.3, hold = 0.9, a = 0.03, r = 0.8, chorus = 0.6 },
	},
	group = "big",
	duck = 0.35,
	duckTime = 0.7,
})
Sfx.define("sneeze", {
	layers = {
		{ s = "voice", pitch = 2.3, vol = 0.6 },
		{ s = "swish", pitch = 1.9, vol = 0.6, at = 0.1 },
		{ s = "step", pitch = 2, vol = 0.4, at = 0.12 },
	},
	group = "world",
})
Sfx.define("taunt", {
	layers = { { s = "voice", pitch = 2.6, vol = 0.5 }, { s = "voice", pitch = 3.1, vol = 0.4, at = 0.14 } },
	jitter = 0.1,
	group = "world",
})
-- the Collector
Sfx.define("boot", {
	layers = {
		{ s = "step", pitch = 0.6, vol = 0.4 },
		{ s = "thud", pitch = 0.72, vol = 0.9 },
		{ s = "tone", semi = -31, vol = 0.6, hold = 0.42, a = 0.004, r = 0.38, to = 0.6, min = 0.35 },
		{ s = "rumble", pitch = 0.75, vol = 0.5, hold = 0.55, a = 0.02, r = 0.5, min = 0.5, high = -14 },
		{ s = "bite", pitch = 0.4, vol = 0.12, at = 0.16, high = -18, min = 0.6 },
	},
	jitter = 0.06,
	group = "world",
})
Sfx.define("sniff", {
	layers = {
		{ s = "swish", pitch = 2.7, vol = 0.34, low = -24 },
		{ s = "swish", pitch = 3, vol = 0.36, at = 0.24, low = -24 },
		{ s = "swish", pitch = 3.3, vol = 0.4, at = 0.46, low = -24 },
	},
	group = "world",
})
Sfx.define("hum", {
	layers = {
		{ s = "voice", pitch = 0.5, vol = 0.5 },
		{ s = "voice", pitch = 0.58, vol = 0.45, at = 0.36 },
		{ s = "voice", pitch = 0.44, vol = 0.45, at = 0.74 },
	},
	group = "world",
	jitter = 0.06,
})
Sfx.define("swing", {
	layers = {
		{ s = "swish", pitch = 0.8, to = 1.5, vol = 0.8 },
		{ s = "air", pitch = 1.2, to = 2, hold = 0.35, a = 0.2, r = 0.1, vol = 0.5 },
	},
	group = "world",
	jitter = 0.05,
})
Sfx.define("bonk", {
	layers = {
		{ s = "step2", pitch = 1.2, vol = 0.8 },
		{ s = "thud", pitch = 1.0, vol = 1 },
		{ s = "boom", pitch = 1.5, vol = 0.45, len = 0.9 },
		{ s = "note", semi = 5, to = 0.8, vol = 0.4, len = 0.3, wide = 30 },
		{ s = "tone", semi = -24, vol = 0.5, hold = 0.4, a = 0.004, r = 0.35, to = 0.5 },
		{ s = "note", semi = 24, vol = 0.12, at = 0.12, len = 0.2, wet = true },
		{ s = "note", semi = 29, vol = 0.1, at = 0.2, len = 0.2, wet = true },
	},
	group = "world",
	jitter = 0.05,
	duck = 0.45,
	duckTime = 0.35,
})
Sfx.define("whiff", {
	layers = { { s = "swish", pitch = 0.8, vol = 0.6 }, { s = "voice", pitch = 0.6, vol = 0.3, at = 0.2 } },
	group = "world",
})
Sfx.define("boxed", {
	layers = {
		{ s = "step2", pitch = 0.8, vol = 0.7 },
		{ s = "thud", pitch = 0.62, vol = 1 },
		{ s = "bite", pitch = 0.5, vol = 0.18, at = 0.1, high = -14 },
		{ s = "note", semi = 7, vol = 0.24, at = 0.22, wide = 12, wet = true },
		{ s = "note", semi = 3, vol = 0.24, at = 0.42, wide = 12, wet = true },
		{ s = "note", semi = -5, to = 0.9, vol = 0.3, at = 0.66, wide = 12, wet = true },
		{ s = "tone", semi = -17, vol = 0.24, at = 0.66, hold = 0.9, a = 0.05, r = 0.8, chorus = 0.5 },
	},
	group = "big",
	duck = 0.6,
	duckTime = 0.9,
})
Sfx.define("rattle", {
	layers = {
		{ s = "step2", pitch = 1.6, vol = 0.4 },
		{ s = "step2", pitch = 1.8, vol = 0.4, at = 0.08 },
		{ s = "step2", pitch = 1.5, vol = 0.4, at = 0.16 },
	},
	group = "world",
})
Sfx.define(
	"dash",
	{ layers = { { s = "swish", pitch = 1.1, vol = 0.8 }, { s = "splash", pitch = 1.8, vol = 0.16 } }, group = "world" }
)
Sfx.define("boing", {
	layers = { { s = "jump", pitch = 1.2, vol = 0.7 }, { s = "note", semi = 10, vol = 0.2, len = 0.3 } },
	group = "world",
})
-- the instant camera and the album
Sfx.define("shutter", {
	layers = {
		{ s = "step2", pitch = 2.7, vol = 0.5 },
		{ s = "bite", pitch = 3.2, vol = 0.16, at = 0.05 },
		{ s = "thud", pitch = 1.5, vol = 0.4, at = 0.09 },
	},
})
Sfx.define("develop", {
	layers = {
		{ s = "air", pitch = 0.8, to = 2.2, hold = 1.3, a = 1.1, r = 0.08, vol = 0.32 },
		{ s = "note", semi = 7, vol = 0.12, at = 0.5, wide = 8, wet = true },
		{ s = "note", semi = 11, vol = 0.14, at = 0.8, wide = 8, wet = true },
		{ s = "note", semi = 14, vol = 0.18, at = 1.1, wide = 8, wet = true },
		{ s = "note", semi = 19, vol = 0.3, at = 1.35, wide = 8, wet = true },
		{ s = "choir", semi = -5, vol = 0.16, at = 1.3, hold = 1.9, a = 0.12, r = 1.4, chorus = 1 },
		{ s = "choir", semi = 2, vol = 0.14, at = 1.34, hold = 1.9, a = 0.12, r = 1.4, chorus = 1 },
		{ s = "choir", semi = 7, vol = 0.12, at = 1.38, hold = 1.9, a = 0.12, r = 1.4, chorus = 1 },
		{ s = "tone", semi = -17, vol = 0.2, at = 1.3, hold = 1.9, a = 0.05, r = 1.5, chorus = 0.6 },
	},
	group = "big",
	duck = 0.75,
	duckTime = 1.9,
})
Sfx.define("stamp", {
	layers = {
		{ s = "step2", pitch = 1.1, vol = 0.6 },
		{ s = "thud", pitch = 0.9, vol = 1 },
		{ s = "tone", semi = -24, vol = 0.4, hold = 0.25, a = 0.004, r = 0.22, to = 0.6 },
		{ s = "note", semi = 24, vol = 0.14, at = 0.08, len = 0.4, wide = 10, wet = true },
	},
	duck = 0.4,
	duckTime = 0.25,
})
-- things you do
Sfx.define(
	"freeze",
	{ layers = { { s = "note", semi = 19, vol = 0.2, len = 0.2 }, { s = "note", semi = 14, vol = 0.2, at = 0.07 } } }
)
Sfx.define(
	"letgo",
	{ layers = { { s = "jump", pitch = 1.6, vol = 0.24 }, { s = "note", semi = 14, vol = 0.12, at = 0.03 } } }
)
Sfx.define("pinch", { layers = { { s = "bite", pitch = 2.4, vol = 0.2 }, { s = "jump", pitch = 2.3, vol = 0.2 } } })
Sfx.define("wind", {
	layers = {
		{ s = "step2", pitch = 2.1, vol = 0.36 },
		{ s = "bite", pitch = 3, vol = 0.1, at = 0.04 },
		{ s = "step2", pitch = 2.6, vol = 0.24, at = 0.09 },
	},
	jitter = 0.05,
	group = "world",
})
-- the evening: what the house says when the round turns
Sfx.define("ready", {
	layers = {
		{ s = "swish", pitch = 1.5, vol = 0.3 },
		{ s = "step2", pitch = 2, vol = 0.3 },
		{ s = "step2", pitch = 2.3, vol = 0.3, at = 0.07 },
		{ s = "step2", pitch = 2.6, vol = 0.3, at = 0.13 },
		{ s = "note", semi = 7, vol = 0.28, at = 0.18, wide = 8, wet = true },
		{ s = "note", semi = 12, vol = 0.28, at = 0.3, wide = 8, wet = true },
		{ s = "note", semi = 16, vol = 0.3, at = 0.42, wide = 8, wet = true },
		{ s = "tone", semi = 0, vol = 0.12, at = 0.42, hold = 0.9, a = 0.04, r = 0.8, chorus = 0.6 },
	},
	group = "big",
})
Sfx.define("chime", {
	layers = {
		{ s = "thud", pitch = 0.6, vol = 0.7 },
		{ s = "note", semi = -12, vol = 0.5, wide = 14, wet = true },
		{ s = "tone", semi = -17, vol = 0.3, hold = 1.6, a = 0.005, r = 1.55, wide = 12 },
		{ s = "tone", semi = -5, vol = 0.12, hold = 1.2, a = 0.005, r = 1.15, wide = 20 },
		{ s = "thud", pitch = 0.6, vol = 0.7, at = 1.1 },
		{ s = "note", semi = -12, vol = 0.5, at = 1.1, wide = 14, wet = true },
		{ s = "tone", semi = -17, vol = 0.3, at = 1.1, hold = 2, a = 0.005, r = 1.95, wide = 12 },
		{ s = "tone", semi = -4, vol = 0.12, at = 1.1, hold = 1.6, a = 0.005, r = 1.55, wide = 20 },
	},
	group = "big",
	duck = 0.7,
	duckTime = 2.4,
})
Sfx.define("door", {
	layers = {
		{ s = "bite", pitch = 0.42, to = 1.4, vol = 0.24, high = -14 },
		{ s = "voice", pitch = 0.26, to = 1.5, vol = 0.16, at = 0.2, high = -20 },
		{ s = "thud", pitch = 0.45, vol = 1, at = 0.95 },
		{ s = "boom", pitch = 0.7, vol = 0.45, at = 0.95 },
		{ s = "tone", semi = -31, vol = 0.5, at = 0.95, hold = 0.9, a = 0.005, r = 0.85, to = 0.6 },
		{ s = "rumble", pitch = 0.7, vol = 0.3, at = 0.95, hold = 1.4, a = 0.02, r = 1.3, high = -16 },
	},
	group = "big",
	duck = 0.6,
	duckTime = 1.6,
})
Sfx.define("lightsOut", {
	layers = {
		{ s = "step2", pitch = 0.55, vol = 1 },
		{ s = "bite", pitch = 0.7, vol = 0.3, len = 0.12 },
		{ s = "thud", pitch = 0.42, vol = 1, at = 0.03 },
		{ s = "tone", semi = -33, vol = 0.6, at = 0.03, hold = 0.35, a = 0.004, r = 0.32, to = 0.5 },
		{ s = "tone", semi = -5, vol = 0.12, hold = 0.35, a = 0.002, r = 0.3, to = 0.3 },
		{ s = "note", semi = 19, vol = 0.4, at = 0.95, len = 1, wide = 10, wet = true, echo = 0.7 },
	},
	group = "big",
	duck = 1,
	duckTime = 2,
	gap = 2,
})
Sfx.define("lastMinute", {
	layers = {
		{ s = "note", semi = -5, vol = 0.4, wide = 16, wet = true },
		{ s = "note", semi = -4, vol = 0.4, at = 0.22, wide = 16, wet = true },
		{ s = "tone", semi = -17, vol = 0.3, hold = 1.3, a = 0.02, r = 1.1, drive = 0.3, chorus = 0.6 },
		{ s = "tone", semi = -11, vol = 0.22, at = 0.22, hold = 1.2, a = 0.02, r = 1, drive = 0.3, chorus = 0.6 },
		{ s = "thud", pitch = 0.5, vol = 0.9 },
		{ s = "thud", pitch = 0.5, vol = 0.7, at = 0.22 },
	},
	group = "big",
	duck = 0.6,
	duckTime = 1,
})
Sfx.define("breath", {
	layers = {
		{ s = "thud", pitch = 0.4, vol = 0.8 },
		{ s = "tone", semi = -36, vol = 0.45, hold = 1.6, a = 0.01, r = 1.5, to = 0.7 },
		{ s = "air", pitch = 0.6, to = 0.4, hold = 1.4, a = 0.02, r = 1.2, vol = 0.4 },
	},
	group = "big",
	duck = 0.85,
	duckTime = 1.1,
	gap = 1.5,
})
-- what each shape says when you become it, and what a step this heavy does to a shelf
Sfx.define("unlockRun", {
	layers = {
		{ s = "note", semi = 7, vol = 0.3, wide = 7 },
		{ s = "note", semi = 11, vol = 0.3, at = 0.09, wide = 7 },
		{ s = "note", semi = 14, vol = 0.32, at = 0.18, wide = 7 },
		{ s = "note", semi = 19, vol = 0.36, at = 0.27, wide = 7, echo = 0.5 },
		{ s = "tone", semi = 7, vol = 0.14, at = 0.27, hold = 1.1, a = 0.03, r = 0.9, chorus = 0.6 },
		{ s = "tone", semi = -5, vol = 0.14, at = 0.27, hold = 1.1, a = 0.03, r = 0.9, chorus = 0.6 },
		{ s = "choir", semi = 2, vol = 0.12, at = 0.3, hold = 1.2, a = 0.15, r = 0.9, chorus = 1 },
	},
	group = "big",
	duck = 0.5,
	duckTime = 0.9,
})
Sfx.define("sayCup", {
	layers = {
		{ s = "note", semi = 29, vol = 0.34, len = 0.5, wide = 14, wet = true },
		{ s = "step2", pitch = 2.5, vol = 0.34 },
		{ s = "note", semi = 34, vol = 0.16, at = 0.07, len = 0.4 },
	},
	jitter = 0.04,
	group = "world",
})
Sfx.define("sayDrum", {
	layers = {
		{ s = "thud", pitch = 0.7, vol = 0.9 },
		{ s = "tone", semi = -20, vol = 0.5, hold = 0.35, a = 0.004, r = 0.32, to = 0.7 },
		{ s = "step", pitch = 1.8, vol = 0.24, at = 0.03 },
		{ s = "step", pitch = 1.9, vol = 0.18, at = 0.07 },
	},
	jitter = 0.05,
	group = "world",
})
Sfx.define("sayPlush", {
	layers = {
		{ s = "voice", pitch = 2.7, to = 1.35, vol = 0.4, high = -8 },
		{ s = "voice", pitch = 3.2, to = 0.7, vol = 0.32, at = 0.15, high = -8 },
		{ s = "swish", pitch = 1.4, vol = 0.14, len = 0.2 },
	},
	jitter = 0.08,
	group = "world",
})
Sfx.define("sayWood", {
	layers = {
		{ s = "step2", pitch = 1.15, vol = 0.7 },
		{ s = "thud", pitch = 1.6, vol = 0.34 },
		{ s = "step2", pitch = 0.9, vol = 0.6, at = 0.11 },
		{ s = "thud", pitch = 1.3, vol = 0.3, at = 0.11 },
	},
	jitter = 0.06,
	group = "world",
})
Sfx.define("sayTin", {
	layers = {
		{ s = "note", semi = 9, vol = 0.24, len = 0.3, drive = 0.4, wide = 40 },
		{ s = "note", semi = 15.4, vol = 0.18, len = 0.4, wide = 25, wet = true },
		{ s = "step2", pitch = 1.7, vol = 0.5 },
		{ s = "step2", pitch = 1.9, vol = 0.2, at = 0.09 },
	},
	jitter = 0.05,
	group = "world",
})
Sfx.define("sayClock", {
	layers = {
		{ s = "step2", pitch = 1.7, vol = 0.5 },
		{ s = "step2", pitch = 1.3, vol = 0.5, at = 0.14 },
		{ s = "note", semi = 17, vol = 0.24, at = 0.28, len = 0.6, wide = 10, wet = true },
	},
	group = "world",
})
Sfx.define("saySoft", {
	layers = {
		{ s = "swish", pitch = 2.4, vol = 0.24, len = 0.2, low = -16 },
		{ s = "swish", pitch = 2.9, vol = 0.2, at = 0.09, len = 0.2, low = -16 },
		{ s = "step", pitch = 1.8, vol = 0.3, at = 0.02 },
	},
	jitter = 0.08,
	group = "world",
})
Sfx.define("sayBall", {
	layers = {
		{ s = "jump", pitch = 1.0, to = 1.5, vol = 0.6 },
		{ s = "thud", pitch = 1.4, vol = 0.4 },
		{ s = "jump", pitch = 1.3, to = 1.4, vol = 0.34, at = 0.2 },
	},
	jitter = 0.05,
	group = "world",
})
Sfx.define("shelfRattle", {
	layers = {
		{ s = "note", semi = 27, vol = 0.12, at = 0.05, len = 0.12 },
		{ s = "step2", pitch = 2.6, vol = 0.2, at = 0.07 },
		{ s = "note", semi = 31, vol = 0.09, at = 0.13, len = 0.1 },
		{ s = "step2", pitch = 3, vol = 0.15, at = 0.17 },
		{ s = "note", semi = 26, vol = 0.07, at = 0.23, len = 0.1 },
	},
	jitter = 0.14,
	group = "world",
})
Sfx.define("breatheIn", {
	layers = {
		{ s = "air", pitch = 1.5, to = 1.35, hold = 1.0, a = 0.5, r = 0.3, vol = 0.5, low = -10 },
		{ s = "voice", pitch = 0.2, vol = 0.05, at = 0.1, high = -24 },
	},
	group = "world",
	jitter = 0.05,
})
Sfx.define("breatheOut", {
	layers = {
		{ s = "air", pitch = 1.0, to = 0.7, hold = 1.3, a = 0.12, r = 0.95, vol = 0.7, high = -10 },
		{ s = "rumble", pitch = 1.1, hold = 1, a = 0.1, r = 0.8, vol = 0.12, high = -20 },
	},
	group = "world",
	jitter = 0.05,
})
Sfx.define("freed", {
	layers = {
		{ s = "jump", pitch = 1.1, to = 1.6, vol = 0.6 },
		{ s = "note", semi = 12, vol = 0.28, at = 0.06, wide = 8 },
		{ s = "note", semi = 16, vol = 0.28, at = 0.13, wide = 8 },
		{ s = "note", semi = 19, vol = 0.3, at = 0.2, wide = 8, wet = true },
		{ s = "choir", semi = 4, vol = 0.12, at = 0.1, hold = 0.8, a = 0.08, r = 0.6, chorus = 1 },
	},
	group = "big",
})
Sfx.define("land", {
	layers = {
		{ s = "thud", pitch = 0.9, vol = 0.8 },
		{ s = "step", pitch = 1.1, vol = 0.4 },
		{ s = "swish", pitch = 1.2, vol = 0.16, at = 0.03, len = 0.25 },
	},
	group = "world",
	jitter = 0.08,
})
Sfx.define("relief", {
	layers = {
		{ s = "note", semi = 12, vol = 0.34, wide = 9, wet = true },
		{ s = "note", semi = 16, vol = 0.3, at = 0.025, wide = 9, wet = true },
		{ s = "note", semi = 19, vol = 0.3, at = 0.05, wide = 9, wet = true },
		{ s = "note", semi = 24, vol = 0.34, at = 0.075, wide = 9, wet = true },
		{ s = "tone", semi = 0, vol = 0.18, hold = 1.5, a = 0.02, r = 1.3, chorus = 0.8 },
		{ s = "tone", semi = 4, vol = 0.15, hold = 1.5, a = 0.02, r = 1.3, chorus = 0.8 },
		{ s = "tone", semi = 7, vol = 0.15, hold = 1.5, a = 0.02, r = 1.3, chorus = 0.8 },
		{ s = "step2", pitch = 2.2, vol = 0.3, at = 0.55 },
		{ s = "step2", pitch = 2.4, vol = 0.3, at = 0.67 },
		{ s = "step2", pitch = 2.7, vol = 0.3, at = 0.77 },
	},
	group = "big",
	duck = 0.5,
	duckTime = 0.8,
	gap = 2,
})
-- the rooms
Sfx.define("clockTick", { layers = { { s = "step2", pitch = 1.5, vol = 0.34 } }, group = "world", gap = 0.3 })
Sfx.define("clockTock", { layers = { { s = "step2", pitch = 1.15, vol = 0.36 } }, group = "world", gap = 0.3 })
Sfx.define("chuff", { layers = { { s = "swish", pitch = 2.3, vol = 0.1, len = 0.2 } }, group = "world" })
Sfx.define("chuffHard", {
	layers = { { s = "swish", pitch = 1.9, vol = 0.18, len = 0.25 }, { s = "step", pitch = 1.1, vol = 0.12 } },
	group = "world",
})
Sfx.define("crackle", {
	layers = { { s = "bite", pitch = 3.6, vol = 0.12, len = 0.06 }, { s = "step", pitch = 2.7, vol = 0.14 } },
	jitter = 0.35,
	group = "world",
})
Sfx.define("tick", { layers = { { s = "step2", pitch = 2.8, vol = 0.16 } }, gap = 0.2 })
Sfx.define("tock", { layers = { { s = "step2", pitch = 2.2, vol = 0.16 } }, gap = 0.2 })

-- which voice a shape has
local SAYS: { [string]: string } = {
	Teapot = "sayCup",
	Mug = "sayCup",
	Vase = "sayCup",
	Bust = "sayCup",
	Drum = "sayDrum",
	Barrel = "sayDrum",
	Bucket = "sayDrum",
	Pot = "sayTin",
	Toaster = "sayTin",
	Tv = "sayTin",
	Bin = "sayTin",
	Lamp = "sayTin",
	Teddy = "sayPlush",
	Cushion = "sayPlush",
	Ball = "sayBall",
	Tire = "sayBall",
	Clock = "sayClock",
	Plant = "saySoft",
	Cone = "saySoft",
	Books = "saySoft",
}
function Sound.voice(kind: string, at: Vector3, vol: number?)
	Sfx.play(SAYS[kind] or "sayWood", { at = at, range = 70, vol = vol })
end

local theme: any = nil
local mood = -1
local held = false
function Sound.start()
	Sfx.place("hall")
	-- Above 0.72 the box winds down: half the notes, each one sagging. Above 0.9 there is only the heart and his breath.
	theme = Sfx.music({
		bpm = 92,
		scale = Sfx.Scales.minor,
		root = 0,
		track = "main",
		voices = {
			-- the music box: high, sparse, a little out of breath
			{ steps = "0...4...7...4...5...2...4.......", octave = 2, vol = 0.5, echo = 0.4, wide = 7, max = 0.72 },
			{
				steps = "......9.......7.......4.......2.",
				octave = 2,
				vol = 0.32,
				echo = 0.5,
				chance = 0.7,
				wide = 7,
				max = 0.72,
			},
			{
				steps = "0.......7.......5.......2.......",
				octave = 2,
				vol = 0.42,
				echo = 0.5,
				wide = 18,
				to = 0.9,
				min = 0.72,
				max = 0.9,
			},
			{
				steps = "0...............5...............3...............4...............",
				octave = 0,
				vol = 0.4,
				echo = 0.2,
				max = 0.9,
			},
			-- the house itself: a warm held chord under everything
			{
				s = "tone",
				steps = "0...............5...............3...............4...............",
				octave = 0,
				vol = 0.13,
				hold = 15,
				a = 0.7,
				r = 1.1,
				chord = { 2, 4 },
				chorus = 0.7,
				wide = 9,
				max = 0.72,
			},
			{
				s = "tone",
				steps = "0...............5...............3...............4...............",
				octave = -1,
				vol = 0.2,
				hold = 14,
				a = 0.3,
				r = 1,
				chorus = 0.3,
				max = 0.9,
			},
			-- he is in the house
			{
				s = "choir",
				steps = "0...............1...............0...............3...............",
				octave = 0,
				vol = 0.1,
				hold = 15,
				a = 0.9,
				r = 1,
				chord = { 2 },
				chorus = 1,
				min = 0.24,
				max = 0.9,
			},
			{ steps = "0.......0.......0.......1.......", octave = -1, vol = 0.6, min = 0.3, max = 0.9 },
			{ s = "thud", steps = "0.0.....0.0.....", octave = -1, vol = 0.6, min = 0.45, max = 0.72 },
			{ steps = "0.2.4.2.0.2.4.2.0.3.5.3.1.3.4.3.", octave = 1, vol = 0.26, min = 0.55, max = 0.72 },
		},
	} :: any)
	Sound.intensity(0)
end

function Sound.intensity(n: number)
	local to = if held then 1 else n
	if theme and math.abs(to - mood) > 0.04 then
		mood = to
		theme.intensity(to)
	end
end

-- His breath, somewhere above you. Call every frame with the place of his head.
local lungs, nextBreath = 0, 0
function Sound.breathe(head: Vector3, d: number)
	local now = os.clock()
	if d > 30 or now < nextBreath then
		return
	end
	lungs += 1
	local near = 1 - d / 30
	nextBreath = now + (if lungs % 2 == 0 then 1.75 else 1.25)
	Sfx.play(if lungs % 2 == 0 then "breatheOut" else "breatheIn", { at = head, range = 60, vol = 0.35 + near * 0.9 })
end

-- One of his steps: from a tap two rooms away to a quake that rattles the shelf beside you.
function Sound.boot(at: Vector3)
	local camera = workspace.CurrentCamera
	local d = if camera then (camera.CFrame.Position - at).Magnitude else 99
	local power = math.clamp(1.15 - d / 70, 0.12, 1)
	Sfx.play("boot", { at = at, range = 110, power = power })
	if d < 32 then
		local side = camera.CFrame.RightVector * (if math.random() < 0.5 then -7 else 7)
		Sfx.play("shelfRattle", { at = camera.CFrame.Position + side, range = 40, vol = (1 - d / 32) ^ 0.6 })
	end
end

-- A sound in the room: quieter with distance, silent past `reach`.
function Sound.near(name: string, at: Vector3, reach: number, vol: number?)
	local camera = workspace.CurrentCamera
	local d = if camera then (camera.CFrame.Position - at).Magnitude else reach
	if d < reach then
		Sfx.play(name, { at = at, vol = (1 - d / reach) * (vol or 1) })
	end
end

-- A fire is one low, steady breath you hear beside it, with a pop now and then. `where` is the part it burns on.
function Sound.fire(where: BasePart): () -> ()
	local roar = Sfx.loop({ s = "air", pitch = 0.62, vol = 0.07, high = -14 }, where, "world")
	roar.sound.RollOffMinDistance = 5
	roar.sound.RollOffMaxDistance = 34
	local alive = true
	task.spawn(function()
		while alive do
			task.wait(5 + math.random() * 8)
			if alive then
				Sound.near("crackle", where.Position, 20)
			end
		end
	end)
	return function()
		alive = false
		roar.stop()
	end
end

-- Ticking means one thing: the last half minute. Then the clock nearest to you is heard, and only that one.
local clocks: { [Vector3]: boolean } = {}
local ticking = false
function Sound.clock(at: Vector3): () -> ()
	clocks[at] = true
	return function()
		clocks[at] = nil
	end
end
function Sound.last(on: boolean)
	if on == ticking then
		return
	end
	ticking = on
	if not on then
		return
	end
	task.spawn(function()
		local n = 0
		while ticking do
			local camera = workspace.CurrentCamera
			local best, near = 70, nil :: Vector3?
			for at in clocks do
				local d = (camera.CFrame.Position - at).Magnitude
				if d < best then
					best, near = d, at
				end
			end
			n += 1
			if near then
				Sound.near(if n % 2 == 0 then "clockTick" else "clockTock", near, 70)
			end
			task.wait(1)
		end
	end)
end

-- The air of the place: soft in the hall, thinner in the hunt, close and low when he leans in.
local AIR: { [string]: { number } } = {
	hall = { 0.035, 0.5 },
	hide = { 0.05, 0.42 },
	hunt = { 0.075, 0.3 },
	dark = { 0.12, 0.22 },
	close = { 0.14, 0.16 },
}
local air: any = nil
local place = ""
function Sound.place(name: string)
	local to = AIR[name]
	if not to or place == name then
		return
	end
	local was = place
	place = name
	held = name == "close"
	-- the dark makes the house feel twice as big
	Sfx.place(if name == "hall" or name == "dark" then "hall" else "room", 1)
	if not air then
		air = Sfx.loop({ s = "air", pitch = to[2], vol = 0.001, high = -16, rec = "amb" }, nil, "amb")
	end
	air.set(to[1], to[2], if name == "close" then 0.4 else 1.6)
	if name == "close" then
		Sfx.play("breath")
	elseif name == "dark" then
		Sfx.play("lightsOut")
	elseif was == "close" and name == "hunt" then
		Sfx.play("relief")
	end
end

-- The curtain, the end of a night, a new thing in the house.
function Sound.curtain()
	Sfx.riser(0.5, 0.3)
	task.delay(0.5, Sfx.chord, { -12, 0, 7, 12, 15 }, 2.4, { s = "tone", a = 0.03, strum = 0.05, vol = 0.2 }, nil)
	task.delay(0.55, Sfx.chord, { 3, 7 }, 2.4, { s = "choir", a = 0.3, chorus = 1, vol = 0.12 }, nil)
end
function Sound.win()
	Sfx.duck(0.8, 1.8, 1.4)
	Sfx.sting({ { 0, 0 }, { 0.12, 4 }, { 0.24, 7 }, { 0.36, 12 }, { 0.6, 16 }, { 0.6, 19 } } :: any, 0.4, 0.4)
	task.delay(0.58, Sfx.chord, { -12, 0, 4, 7, 12 }, 1.7, { drive = 0.2, a = 0.03, strum = 0.02, vol = 0.24 }, nil)
	task.delay(0.62, Sfx.chord, { 4, 7, 12 }, 1.7, { s = "choir", a = 0.2, chorus = 1, vol = 0.13 }, nil)
end
function Sound.lose()
	Sfx.duck(0.8, 1.8, 1.4)
	Sfx.sting({ { 0, 7 }, { 0.2, 6 }, { 0.4, 3 }, { 0.7, -2 } } :: any, 0.36, 0.4)
	task.delay(0.7, Sfx.chord, { -17, -5, -2, 3 }, 1.9, { a = 0.1, to = 0.94, vol = 0.2 }, nil)
end
function Sound.unlock()
	Sfx.play("unlockRun")
end

return Sound
