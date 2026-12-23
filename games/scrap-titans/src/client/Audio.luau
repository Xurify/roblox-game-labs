--!strict
-- The sound of the game: hydraulics and sheet steel. Every recipe by name, the reactor and yard beds,
-- the cold start before a fight, and an arena-rock theme whose guitars and drums lean in with the danger.
-- Loudness ladder: hover < tap < footstep < hit < scrap < limb off, club hit, victory.
local Sfx = require(script.Parent.Kit.Sfx)

local Audio = {}
local def = Sfx.define

-- ---------------------------------------------------------------- interface: latches, levers, plate
def("hover", { layers = { { s = "step", pitch = 2.5, vol = 0.09 } }, gap = 0.05, jitter = 0.05 })
def("tap", {
	layers = {
		{ s = "step", pitch = 1.7, vol = 0.45 },
		{ s = "note", semi = 14, vol = 0.05, len = 0.05, drive = 0.5 },
		{ s = "thud", pitch = 2.4, vol = 0.16 },
		{ s = "step2", pitch = 2.5, vol = 0.22, at = 0.04 },
	},
	jitter = 0.04,
})
def("back", {
	layers = {
		{ s = "step2", pitch = 1.1, vol = 0.4 },
		{ s = "thud", pitch = 1.7, vol = 0.18, at = 0.03 },
	},
	jitter = 0.04,
})
-- A sheet slides in on a hydraulic arm and latches.
def("open", {
	layers = {
		{ s = "air", pitch = 1.9, to = 0.8, hold = 0.16, a = 0.02, r = 0.08, vol = 0.12 },
		{ s = "tone", semi = -14, to = 1.3, hold = 0.14, a = 0.03, r = 0.05, vol = 0.03, drive = 0.5, high = -18 },
		{ s = "step", pitch = 1.2, vol = 0.45, at = 0.14 },
		{ s = "thud", pitch = 1.5, vol = 0.25, at = 0.14 },
	},
	jitter = 0.05,
})
-- The shutter that covers every change of place.
def("wipe", {
	layers = {
		{ s = "swish", pitch = 1.5, vol = 0.28, len = 0.6, low = -14 },
		{ s = "rumble", pitch = 1.5, hold = 0.3, a = 0.05, r = 0.12, vol = 0.22 },
		{ s = "thud", pitch = 0.75, vol = 0.55, at = 0.29 },
		{ s = "note", semi = 7, vol = 0.12, drive = 0.7, at = 0.29, echo = 0.3 },
	},
	gap = 0.3,
})
def("snap", {
	layers = {
		{ s = "step", pitch = 1.4, vol = 0.8 },
		{ s = "thud", pitch = 2.2, vol = 0.35 },
		{ s = "note", semi = 19, vol = 0.1, drive = 0.4, at = 0.02 },
	},
	jitter = 0.08,
})
def("unsnap", {
	layers = {
		{ s = "step2", pitch = 0.9, vol = 0.7 },
		{ s = "tone", semi = -2, to = 0.6, hold = 0.09, r = 0.05, vol = 0.035, drive = 0.6 },
	},
	jitter = 0.1,
})
-- The cockpit: a bakelite switch with a filament behind it, and a long lever over a ratchet.
def("lamp", {
	layers = {
		{ s = "step", pitch = 2.3, vol = 0.4 },
		{ s = "tone", semi = 9, hold = 0.02, a = 0.004, r = 0.05, vol = 0.02 },
	},
	jitter = 0.06,
})
def("lever", {
	layers = {
		{ s = "step", pitch = 1.7, vol = 0.4 },
		{ s = "step", pitch = 1.5, vol = 0.4, at = 0.05 },
		{ s = "step2", pitch = 0.7, vol = 0.7, at = 0.11 },
		{ s = "thud", pitch = 1.1, vol = 0.4, at = 0.12 },
	},
	jitter = 0.08,
	gap = 0.3,
})
def("spray", {
	layers = {
		{ s = "step", pitch = 1.9, vol = 0.3 },
		{ s = "air", pitch = 2.6, hold = 0.26, a = 0.02, r = 0.1, vol = 0.3, low = -30, at = 0.04 },
	},
	jitter = 0.1,
})
-- Ratchet, press, clang: armour going on.
def("refit", {
	layers = {
		{ s = "step", pitch = 1.9, vol = 0.45 },
		{ s = "step", pitch = 2.0, vol = 0.45, at = 0.06 },
		{ s = "step", pitch = 2.1, vol = 0.45, at = 0.12 },
		{ s = "air", pitch = 1.6, to = 0.6, hold = 0.14, a = 0.01, r = 0.08, vol = 0.22, at = 0.14 },
		{ s = "thud", pitch = 0.6, vol = 1, at = 0.24 },
		{ s = "note", semi = 7, vol = 0.32, drive = 0.6, at = 0.24, echo = 0.5 },
		{ s = "note", semi = 14, vol = 0.2, drive = 0.4, at = 0.25, echo = 0.5 },
		{ s = "tone", semi = -24, to = 0.7, hold = 0.35, r = 0.25, vol = 0.12, drive = 0.5, at = 0.24 },
	},
	duck = 0.5,
	duckTime = 0.5,
	gap = 0.2,
})
def("error", {
	layers = {
		{ s = "tone", semi = -17, hold = 0.09, r = 0.03, vol = 0.09, drive = 0.8, high = -14 },
		{ s = "tone", semi = -18, hold = 0.14, r = 0.06, vol = 0.09, drive = 0.8, high = -14, at = 0.12 },
		{ s = "thud", pitch = 1.4, vol = 0.3 },
	},
	gap = 0.2,
})
def("coin", {
	layers = {
		{ s = "note", semi = 12, vol = 0.17 },
		{ s = "step", pitch = 2.2, vol = 0.3 },
		{ s = "note", semi = 19, vol = 0.07, at = 0.04, echo = 0.3 },
	},
	jitter = 0.03,
	gap = 0.04,
})
def("tick", { layers = { { s = "step", pitch = 2.1, vol = 0.2 } }, gap = 0.03, jitter = 0.06 })
def("stamp", {
	layers = {
		{ s = "step", pitch = 0.9, vol = 0.4 },
		{ s = "thud", pitch = 0.7, vol = 0.9 },
		{ s = "boom", pitch = 2.2, vol = 0.2, len = 0.5 },
	},
	jitter = 0.05,
	gap = 0.08,
})
def("count", {
	layers = {
		{ s = "note", semi = -5, vol = 0.35, drive = 0.5 },
		{ s = "thud", pitch = 0.95, vol = 0.55 },
		{ s = "step", pitch = 1.5, vol = 0.25 },
	},
})
-- Two horn notes and a plate: something was earned.
def("reward", {
	layers = {
		{ s = "tone", semi = -12, hold = 0.16, a = 0.01, r = 0.06, vol = 0.09, drive = 0.55, chorus = 0.4 },
		{ s = "tone", semi = -5, hold = 0.5, a = 0.01, r = 0.35, vol = 0.1, drive = 0.5, chorus = 0.5, at = 0.13 },
		{ s = "tone", semi = 2, hold = 0.5, a = 0.01, r = 0.35, vol = 0.08, drive = 0.4, chorus = 0.5, at = 0.13 },
		{ s = "note", semi = 14, vol = 0.28, at = 0.13, echo = 0.6 },
		{ s = "thud", pitch = 0.9, vol = 0.5, at = 0.13 },
	},
	gap = 0.2,
})

-- ---------------------------------------------------------------- machines: weight first
def("servo", {
	layers = {
		{ s = "tone", semi = -9, to = 1.3, hold = 0.15, a = 0.03, r = 0.05, vol = 0.04, drive = 0.35, high = -20 },
		{ s = "air", pitch = 2.2, to = 1.2, hold = 0.12, a = 0.02, r = 0.05, vol = 0.05, low = -20 },
	},
	jitter = 0.08,
	gap = 0.09,
	group = "world",
})
def("stomp", {
	layers = {
		{ s = "step", pitch = 0.55, vol = 0.45 },
		{ s = "thud", pitch = 0.58, vol = 0.8 },
		{ s = "rumble", pitch = 0.9, hold = 0.16, a = 0.01, r = 0.13, vol = 0.45, min = 0.35 },
		{ s = "note", semi = -10, vol = 0.1, drive = 0.8, at = 0.02, min = 0.5 },
		{ s = "boom", pitch = 0.8, vol = 0.6, len = 1.4, min = 0.85 },
	},
	jitter = 0.08,
	gap = 0.05,
	group = "world",
})
def("blaster", {
	layers = {
		{ s = "bite", pitch = 2.6, vol = 0.2, len = 0.08, drive = 0.4 },
		{ s = "boom", pitch = 2.9, vol = 0.5, len = 0.5 },
		{ s = "tone", semi = 2, to = 0.4, hold = 0.07, r = 0.04, vol = 0.08, drive = 0.7 },
		{ s = "step2", pitch = 1.5, vol = 0.22, at = 0.06 },
	},
	jitter = 0.07,
	gap = 0.03,
	group = "world",
})
def("rail", {
	layers = {
		{ s = "note", semi = 26, vol = 0.24, drive = 0.5 },
		{ s = "tone", semi = 19, to = 0.12, hold = 0.42, r = 0.3, vol = 0.12, drive = 0.8, wide = 25 },
		{ s = "boom", pitch = 1.6, vol = 0.85, len = 1.3 },
		{ s = "thud", pitch = 0.5, vol = 0.7 },
		{ s = "air", pitch = 2.4, to = 0.6, hold = 0.6, a = 0.01, r = 0.5, vol = 0.2, wet = true, at = 0.05 },
	},
	jitter = 0.04,
	far = true,
	group = "world",
})
def("mortar", {
	layers = {
		{ s = "thud", pitch = 0.45, vol = 1 },
		{ s = "boom", pitch = 1.3, vol = 0.5, len = 0.6 },
		{ s = "tone", semi = -24, to = 0.5, hold = 0.24, r = 0.18, vol = 0.2, drive = 0.4 },
		{ s = "tone", semi = 5, to = 0.55, hold = 0.7, a = 0.2, r = 0.3, vol = 0.02, at = 0.15, wet = true },
	},
	jitter = 0.06,
	far = true,
	group = "world",
})
def("arc", {
	layers = {
		{ s = "bite", pitch = 3, vol = 0.28, drive = 0.8, low = -30 },
		{ s = "tone", semi = -17, hold = 0.2, r = 0.1, vol = 0.1, drive = 0.95, trem = 34 },
		{ s = "bite", pitch = 2.3, vol = 0.22, at = 0.06, drive = 0.8, low = -30 },
	},
	jitter = 0.14,
	gap = 0.06,
	group = "world",
})
-- The climb: one robot against one, so a stream of fire is one phrase of three shots, not three cues.
def("burst", {
	layers = {
		{ s = "bite", pitch = 2.3, vol = 0.16, len = 0.08, drive = 0.4 },
		{ s = "boom", pitch = 2.5, vol = 0.4, len = 0.5 },
		{ s = "boom", pitch = 2.7, vol = 0.32, len = 0.45, at = 0.3 },
		{ s = "bite", pitch = 2.5, vol = 0.1, len = 0.08, drive = 0.4, at = 0.3 },
		{ s = "boom", pitch = 2.4, vol = 0.36, len = 0.5, at = 0.6 },
		{ s = "step2", pitch = 1.4, vol = 0.16, at = 0.66 },
	},
	jitter = 0.05,
	group = "world",
})
def("arcs", {
	layers = {
		{ s = "bite", pitch = 3, vol = 0.18, drive = 0.8, low = -30 },
		{ s = "tone", semi = -17, hold = 0.8, a = 0.02, r = 0.12, vol = 0.07, drive = 0.95, trem = 31 },
		{ s = "bite", pitch = 2.4, vol = 0.13, at = 0.34, drive = 0.8, low = -30 },
		{ s = "bite", pitch = 2.8, vol = 0.13, at = 0.62, drive = 0.8, low = -30 },
	},
	jitter = 0.1,
	group = "world",
})
-- The two best moments of the game, louder than anything else in it. A shoulder tears: a strained groan, the
-- crack, sheet steel ripping, and the weight letting go.
def("tearoff", {
	layers = {
		{ s = "tone", semi = -9, to = 1.7, hold = 0.12, a = 0.01, r = 0.03, vol = 0.2, drive = 0.95, wide = 30 },
		{ s = "bite", pitch = 1.2, vol = 0.8, len = 0.12, drive = 0.9, at = 0.1 },
		{ s = "bite", pitch = 0.6, vol = 0.8, drive = 0.9, low = -8, at = 0.13 },
		{ s = "tone", semi = 7, to = 0.3, hold = 0.6, r = 0.25, vol = 0.24, drive = 0.9, wide = 40, at = 0.13 },
		{ s = "boom", pitch = 0.9, vol = 1, at = 0.13, wet = true },
		{ s = "thud", pitch = 0.4, vol = 1, at = 0.14 },
		{ s = "note", semi = 0, vol = 0.4, drive = 0.85, at = 0.16, echo = 0.6 },
	},
	gap = 0.3,
	group = "big",
	duck = 0.95,
	duckTime = 0.8,
})
-- It flies in: a rising pull that ends in nothing, so the slam lands in silence.
def("reel", {
	layers = {
		{ s = "tone", semi = -24, to = 3.4, hold = 0.27, a = 0.05, r = 0.02, vol = 0.16, drive = 0.8, trem = 30 },
		{ s = "air", pitch = 0.8, to = 2.8, hold = 0.27, a = 0.2, r = 0.02, vol = 0.34 },
	},
	gap = 0.2,
	group = "big",
	duck = 0.95,
	duckTime = 0.9,
})
-- Steel on steel, three bolts, and a horn chord: you are bigger now.
def("bolton", {
	layers = {
		{ s = "thud", pitch = 0.42, vol = 1 },
		{ s = "boom", pitch = 0.7, vol = 1, wet = true },
		{ s = "note", semi = -5, vol = 0.5, drive = 0.7, echo = 0.5 },
		{ s = "step", pitch = 1.7, vol = 0.5, at = 0.13 },
		{ s = "step", pitch = 1.8, vol = 0.5, at = 0.2 },
		{ s = "step", pitch = 1.9, vol = 0.5, at = 0.27 },
		{
			s = "tone",
			semi = -24,
			hold = 0.7,
			a = 0.03,
			r = 0.5,
			vol = 0.26,
			drive = 0.75,
			chorus = 0.5,
			at = 0.24,
			wet = true,
		},
		{
			s = "tone",
			semi = -17,
			hold = 0.7,
			a = 0.03,
			r = 0.5,
			vol = 0.2,
			drive = 0.75,
			chorus = 0.5,
			at = 0.24,
			wet = true,
		},
		{
			s = "tone",
			semi = -12,
			hold = 0.7,
			a = 0.05,
			r = 0.5,
			vol = 0.14,
			drive = 0.7,
			wide = 14,
			at = 0.3,
			wet = true,
		},
	},
	gap = 0.3,
	group = "big",
	duck = 0.95,
	duckTime = 1.1,
})
-- Thirty tonnes out of the sky.
def("dropin", {
	layers = {
		{ s = "boom", pitch = 0.5, vol = 1, wet = true },
		{ s = "thud", pitch = 0.4, vol = 1 },
		{ s = "rumble", pitch = 0.6, hold = 0.8, a = 0.01, r = 0.6, vol = 0.6 },
		{ s = "note", semi = -10, vol = 0.24, drive = 0.8, at = 0.03, echo = 0.5 },
	},
	gap = 0.5,
	group = "big",
	duck = 0.6,
	duckTime = 0.7,
})
def("ping", {
	layers = {
		{ s = "step", pitch = 1.9, vol = 0.5 },
		{ s = "note", semi = 15, vol = 0.14, drive = 0.5 },
	},
	jitter = 0.16,
	gap = 0.04,
	group = "world",
})
def("hitmark", {
	layers = {
		{ s = "step", pitch = 2.2, vol = 0.36 },
		{ s = "thud", pitch = 2, vol = 0.18 },
		{ s = "note", semi = 12, vol = 0.2, drive = 0.5, min = 0.8 },
	},
	jitter = 0.06,
	gap = 0.05,
})
def("break", {
	layers = {
		{ s = "bite", pitch = 1.3, vol = 0.2, len = 0.14, drive = 0.5 },
		{ s = "thud", pitch = 1.1, vol = 0.7 },
		{ s = "note", semi = 9, vol = 0.24, drive = 0.7 },
		{ s = "step", pitch = 1.1, vol = 0.35, at = 0.13 },
		{ s = "step2", pitch = 1.4, vol = 0.25, at = 0.22 },
	},
	jitter = 0.12,
	gap = 0.05,
	group = "world",
})
-- A limb comes off: the crack, a held breath of 80 ms, then the metal lets go.
def("shear", {
	layers = {
		{ s = "bite", pitch = 1.4, vol = 0.5, len = 0.07, drive = 0.8 },
		{ s = "note", semi = 12, vol = 0.4, drive = 0.8, len = 0.06 },
		{ s = "tone", semi = 5, to = 0.4, hold = 0.5, r = 0.2, vol = 0.17, drive = 0.9, wide = 40, at = 0.15 },
		{ s = "tone", semi = 11, to = 0.4, hold = 0.42, r = 0.2, vol = 0.09, drive = 0.9, at = 0.15 },
		{ s = "bite", pitch = 0.7, vol = 0.4, drive = 0.85, low = -10, at = 0.15 },
		{ s = "boom", pitch = 1.3, vol = 0.8, at = 0.15, wet = true },
		{ s = "note", semi = 3, vol = 0.35, drive = 0.8, at = 0.16, echo = 0.5 },
	},
	jitter = 0.05,
	gap = 0.1,
	group = "big",
	duck = 0.7,
	duckTime = 0.45,
})
-- The limb arriving on the ground, played where it lands.
def("land", {
	layers = {
		{ s = "thud", pitch = 0.5, vol = 1 },
		{ s = "note", semi = -3, vol = 0.32, drive = 0.8, echo = 0.4 },
		{ s = "rumble", pitch = 1.1, hold = 0.22, a = 0.01, r = 0.18, vol = 0.45 },
		{ s = "note", semi = 1, vol = 0.18, drive = 0.8, at = 0.17 },
		{ s = "step", pitch = 0.8, vol = 0.4, at = 0.27 },
	},
	jitter = 0.1,
	gap = 0.12,
	group = "world",
})
def("explosion", {
	layers = {
		{ s = "bite", pitch = 0.9, vol = 0.2, len = 0.1, drive = 0.7 },
		{ s = "boom", vol = 1 },
		{ s = "thud", pitch = 0.42, vol = 1 },
		{ s = "tone", semi = -26, to = 0.4, hold = 0.6, r = 0.45, vol = 0.3, min = 0.5 },
		{ s = "rumble", pitch = 0.7, hold = 0.9, a = 0.05, r = 0.7, vol = 0.5, at = 0.1, wet = true, min = 0.6 },
	},
	jitter = 0.08,
	gap = 0.05,
	far = true,
	group = "world",
})
def("dash", {
	layers = {
		{ s = "boom", pitch = 2.2, vol = 0.45, len = 0.6 },
		{ s = "air", pitch = 2.6, to = 0.7, hold = 0.42, a = 0.01, r = 0.3, vol = 0.45 },
		{ s = "tone", semi = -12, to = 1.6, hold = 0.24, a = 0.02, r = 0.12, vol = 0.05, drive = 0.6 },
	},
	jitter = 0.06,
	group = "world",
})
-- Current climbs, the limb leaves the ground, and the fist closes on it.
def("magnet", {
	layers = {
		{ s = "tone", semi = -24, to = 3, hold = 0.32, a = 0.04, r = 0.02, vol = 0.16, drive = 0.8, trem = 28 },
		{ s = "air", pitch = 0.8, to = 2.4, hold = 0.32, a = 0.2, r = 0.02, vol = 0.25 },
		{ s = "thud", pitch = 0.8, vol = 1, at = 0.34 },
		{ s = "note", semi = 7, vol = 0.36, drive = 0.7, at = 0.34, echo = 0.4 },
		{ s = "note", semi = 14, vol = 0.2, drive = 0.5, at = 0.35, echo = 0.4 },
	},
	group = "world",
})
def("swing", {
	layers = {
		{ s = "tone", semi = -14, to = 1.5, hold = 0.18, a = 0.05, r = 0.05, vol = 0.07, drive = 0.5 },
		{ s = "air", pitch = 0.9, to = 2.2, hold = 0.26, a = 0.12, r = 0.1, vol = 0.8, at = 0.08 },
		{ s = "swish", pitch = 0.8, vol = 0.8, len = 0.7, at = 0.12 },
	},
	jitter = 0.05,
	group = "world",
})
def("clubhit", {
	layers = {
		{ s = "note", semi = 5, vol = 0.5, drive = 0.8, len = 0.08 },
		{ s = "thud", pitch = 0.38, vol = 1 },
		{ s = "boom", pitch = 0.95, vol = 1, at = 0.03 },
		{ s = "tone", semi = -24, to = 0.45, hold = 0.6, r = 0.45, vol = 0.32, drive = 0.3, at = 0.03 },
		{
			s = "tone",
			semi = -2,
			to = 0.7,
			hold = 0.7,
			r = 0.6,
			vol = 0.09,
			drive = 0.8,
			wide = 35,
			at = 0.04,
			wet = true,
		},
		{ s = "note", semi = 10, vol = 0.4, drive = 0.6, echo = 0.6, at = 0.04 },
		{ s = "step", pitch = 0.8, vol = 0.5, at = 0.32 },
		{ s = "step2", pitch = 0.9, vol = 0.4, at = 0.41 },
	},
	group = "big",
	duck = 0.75,
	duckTime = 0.4,
})
def("hurt", {
	layers = {
		{ s = "thud", pitch = 0.8, vol = 0.7 },
		{ s = "bite", pitch = 0.9, vol = 0.18, len = 0.16, drive = 0.6 },
		{ s = "note", semi = -8, vol = 0.22, drive = 0.8 },
		{ s = "rumble", pitch = 1.2, hold = 0.2, a = 0.01, r = 0.16, vol = 0.3, min = 0.5 },
	},
	jitter = 0.1,
	gap = 0.2,
})
def("alarm", {
	layers = {
		{ s = "tone", semi = -3, hold = 0.12, a = 0.01, r = 0.03, vol = 0.08, drive = 0.7, high = -12 },
		{ s = "tone", semi = -3, hold = 0.12, a = 0.01, r = 0.03, vol = 0.08, drive = 0.7, high = -12, at = 0.22 },
		{ s = "tone", semi = 0, hold = 0.2, a = 0.01, r = 0.08, vol = 0.08, drive = 0.7, high = -12, at = 0.44 },
	},
	gap = 1,
})
-- An enemy machine is finished: a power chord with the blast still rolling.
def("kill", {
	layers = {
		{ s = "thud", pitch = 0.5, vol = 0.9 },
		{ s = "tone", semi = -17, hold = 0.7, a = 0.01, r = 0.5, vol = 0.16, drive = 0.8, wide = 14 },
		{ s = "tone", semi = -10, hold = 0.7, a = 0.01, r = 0.5, vol = 0.13, drive = 0.8, wide = 14 },
		{ s = "tone", semi = -5, hold = 0.6, a = 0.01, r = 0.45, vol = 0.09, drive = 0.7, at = 0.1 },
		{ s = "note", semi = 7, vol = 0.24, drive = 0.4, at = 0.1, echo = 0.5 },
	},
	group = "big",
	duck = 0.5,
	duckTime = 0.4,
})
def("lost", {
	layers = {
		{ s = "tone", semi = -17, to = 0.84, hold = 0.35, a = 0.02, r = 0.25, vol = 0.08, drive = 0.5, high = -16 },
	},
	gap = 0.4,
})
def("go", {
	layers = {
		{ s = "tone", semi = -17, hold = 0.8, a = 0.02, r = 0.5, vol = 0.18, drive = 0.7, wide = 12 },
		{ s = "tone", semi = -10, hold = 0.8, a = 0.02, r = 0.5, vol = 0.14, drive = 0.7, wide = 12 },
		{ s = "note", semi = 7, vol = 0.4, drive = 0.4, echo = 0.6 },
		{ s = "boom", pitch = 1.2, vol = 0.5, len = 1 },
	},
	group = "big",
})
-- Your machine's horn: two stacked fifths of brass over the yard.
def("horn", {
	layers = {
		{ s = "tone", semi = -29, hold = 1.3, a = 0.05, r = 0.5, vol = 0.34, drive = 0.8, chorus = 0.6, wet = true },
		{ s = "tone", semi = -22, hold = 1.3, a = 0.07, r = 0.5, vol = 0.24, drive = 0.8, chorus = 0.6, wet = true },
		{ s = "tone", semi = -17, hold = 1.2, a = 0.1, r = 0.5, vol = 0.14, drive = 0.7, wide = 16, wet = true },
		{ s = "boom", pitch = 0.5, vol = 0.5 },
	},
	gap = 1.5,
	group = "big",
	duck = 0.5,
	duckTime = 1,
})
-- Theirs answers from across the arena: higher, sourer, further away.
def("rivalhorn", {
	layers = {
		{ s = "tone", semi = -25, hold = 0.3, a = 0.04, r = 0.1, vol = 0.18, drive = 0.9, high = -10, wet = true },
		{
			s = "tone",
			semi = -24,
			hold = 1.1,
			a = 0.05,
			r = 0.6,
			vol = 0.22,
			drive = 0.9,
			high = -10,
			at = 0.34,
			wet = true,
		},
		{
			s = "tone",
			semi = -18,
			hold = 1.1,
			a = 0.05,
			r = 0.6,
			vol = 0.13,
			drive = 0.9,
			high = -10,
			at = 0.34,
			wet = true,
		},
	},
	gap = 1.5,
	group = "big",
})
def("logo", {
	layers = {
		{ s = "thud", pitch = 0.42, vol = 1 },
		{ s = "boom", pitch = 0.62, vol = 0.8 },
		{ s = "tone", semi = -29, hold = 1.6, a = 0.02, r = 1.2, vol = 0.26, drive = 0.7, wide = 12, wet = true },
		{ s = "tone", semi = -22, hold = 1.6, a = 0.02, r = 1.2, vol = 0.2, drive = 0.7, wide = 12, wet = true },
		{ s = "note", semi = 7, vol = 0.25, drive = 0.5, echo = 0.7 },
	},
	group = "big",
	duck = 0.6,
	duckTime = 0.8,
})
def("lose", {
	layers = {
		{ s = "boom", pitch = 0.6, vol = 0.6 },
		{ s = "tone", semi = -17, to = 0.5, hold = 1.1, a = 0.02, r = 0.6, vol = 0.18, drive = 0.7, wide = 18 },
		{ s = "tone", semi = -14, to = 0.5, hold = 1.1, a = 0.02, r = 0.6, vol = 0.1, drive = 0.7, wide = 18 },
		{ s = "rumble", pitch = 0.6, hold = 1, a = 0.1, r = 0.7, vol = 0.4 },
	},
	group = "big",
	duck = 0.7,
	duckTime = 0.9,
})
def("win", {
	layers = {
		{ s = "thud", pitch = 0.5, vol = 1 },
		{ s = "boom", pitch = 0.9, vol = 0.6 },
		{ s = "tone", semi = -17, hold = 0.3, a = 0.02, r = 0.1, vol = 0.17, drive = 0.75, wide = 12 },
		{ s = "tone", semi = -10, hold = 0.3, a = 0.02, r = 0.1, vol = 0.14, drive = 0.75, wide = 12 },
		{ s = "tone", semi = -14, hold = 0.3, a = 0.02, r = 0.1, vol = 0.17, drive = 0.75, wide = 12, at = 0.3 },
		{ s = "tone", semi = -7, hold = 0.3, a = 0.02, r = 0.1, vol = 0.14, drive = 0.75, wide = 12, at = 0.3 },
		{
			s = "tone",
			semi = -12,
			hold = 1.5,
			a = 0.02,
			r = 1.1,
			vol = 0.2,
			drive = 0.75,
			wide = 12,
			at = 0.6,
			wet = true,
		},
		{
			s = "tone",
			semi = -5,
			hold = 1.5,
			a = 0.02,
			r = 1.1,
			vol = 0.17,
			drive = 0.75,
			wide = 12,
			at = 0.6,
			wet = true,
		},
		{ s = "choir", semi = 7, hold = 1.5, a = 0.05, r = 1, vol = 0.12, chorus = 0.8, at = 0.6, wet = true },
		{ s = "thud", pitch = 0.6, vol = 0.8, at = 0.3 },
		{ s = "boom", pitch = 0.75, vol = 0.8, at = 0.6 },
	},
	group = "big",
	duck = 0.9,
	duckTime = 1.4,
})
-- Far-off work in the scrapyard, so the yard is never silent and never the same.
def("yard", {
	layers = {
		{ s = "note", semi = -7, vol = 0.12, drive = 0.6, echo = 0.7, high = -16, wet = true },
		{ s = "thud", pitch = 0.7, vol = 0.22, high = -20 },
		{ s = "note", semi = -5, vol = 0.07, drive = 0.6, echo = 0.7, high = -16, at = 0.36, wet = true },
	},
	jitter = 0.25,
	group = "amb",
})
def("crane", {
	layers = {
		{
			s = "tone",
			semi = -19,
			to = 1.25,
			hold = 1.6,
			a = 0.5,
			r = 0.6,
			vol = 0.035,
			drive = 0.6,
			trem = 7,
			high = -20,
			wet = true,
		},
		{ s = "rumble", pitch = 0.6, hold = 1.6, a = 0.4, r = 0.8, vol = 0.12 },
	},
	jitter = 0.2,
	group = "amb",
})

-- ---------------------------------------------------------------- beds
local fighting = false
local wind: Sfx.Loop? = nil
local far: Sfx.Loop? = nil
local reactor: Sfx.Loop? = nil
local gears: Sfx.Loop? = nil

function Audio.start()
	Sfx.place("metal")
	wind = Sfx.loop({ s = "air", pitch = 0.75, vol = 0.12, high = -10, rec = "amb" }, nil, "amb")
	far = Sfx.loop({ s = "rumble", pitch = 0.45, vol = 0.12, high = -24, rec = "amb2" }, nil, "amb")
	task.spawn(function()
		local n = 0
		while true do
			task.wait(3.5 + math.random() * 5)
			n += 1
			Sfx.play(if n % 3 == 0 then "crane" else "yard", { vol = if fighting then 0.4 else 1 })
		end
	end)
	Audio.music()
end

-- The space changes with the mode: sheet steel in the yard, a canyon of wrecks in the arena.
function Audio.mode(fight: boolean)
	if fight == fighting then
		return
	end
	fighting = fight
	Sfx.place(if fight then "canyon" else "metal", 1)
	if wind and far then
		wind.set(if fight then 0.2 else 0.12, if fight then 0.95 else 0.75, 1.2)
		far.set(if fight then 0.2 else 0.12, if fight then 0.55 else 0.45, 1.2)
	end
	if fight then
		if reactor == nil then
			reactor = Sfx.loop({ s = "rumble", pitch = 0.7, vol = 0, high = -30 }, nil, "world")
			gears = Sfx.loop({ s = "tone", semi = -31, vol = 0, drive = 0.55, high = -26 }, nil, "world")
		end
	else
		if reactor then
			reactor.stop(0.5)
		end
		if gears then
			gears.stop(0.5)
		end
		reactor, gears = nil, nil
	end
end

-- Your own machine under you: load rises with speed, and it coughs when it is badly hurt.
function Audio.engine(speed: number, health: number)
	local a, b = reactor, gears
	if a == nil or b == nil then
		return
	end
	local k = math.clamp(speed / 30, 0, 1)
	if health <= 0 then
		a.set(0, nil, 0.3)
		b.set(0, nil, 0.3)
		return
	end
	local cough = if health < 0.35 then 0.8 + math.random() * 0.4 else 1
	a.set((0.13 + 0.12 * k) * cough, 0.65 + 0.4 * k, 0.12)
	b.set((0.028 + 0.03 * k) * cough, 2 ^ (-31 / 12) * (1 + 0.5 * k) * (0.92 + 0.08 * cough), 0.12)
end

-- Cold start: relays click up the body, the turbine climbs, one held breath, then the reactor lights.
function Audio.boot(time: number)
	for i = 0, 6 do
		task.delay(i / 7 * time * 0.6, function()
			Sfx.play("relay", { step = i, power = 0.4 + i * 0.1 })
		end)
	end
	Sfx.riser(time, 0.32, -5)
	task.delay(time, Sfx.duck, 0.95, 0.24, 0.6)
	task.delay(time + 0.2, function()
		Sfx.chord({ -24, -12, -5, 0 }, 2, { s = "tone", a = 0.02, drive = 0.7, vol = 0.12, chorus = 0.5, wide = 12 })
		Sfx.impact(0.7)
	end)
end
def("relay", {
	layers = {
		{ s = "step", pitch = 1, vol = 0.6 },
		{ s = "thud", pitch = 1.3, vol = 0.35 },
		{ s = "note", semi = -5, vol = 0.1, drive = 0.6 },
	},
	gap = 0.03,
})

-- ---------------------------------------------------------------- music
local song: Sfx.Player? = nil
local want = 0.2
-- D minor at 132. Calm: a clean arpeggio over held fifths. Danger: palm-muted power chords, full kit, a lead.
function Audio.music()
	if song then
		return
	end
	song = Sfx.music({
		bpm = 132,
		track = "main",
		scale = { 0, 2, 3, 5, 7, 8, 10 },
		root = -5,
		voices = {
			-- calm
			{
				s = "tone",
				steps = "0...............................5...............................",
				octave = -1,
				chord = { 4 },
				hold = 31,
				a = 0.8,
				r = 1.2,
				vol = 0.07,
				chorus = 0.8,
				wide = 9,
				high = -14,
				max = 0.45,
			},
			{ steps = "0...4...2...4...5...4...3...2...", octave = 0, vol = 0.13, echo = 0.7, high = -6 },
			{
				s = "tone",
				steps = "0.......0.......",
				octave = -2,
				hold = 6,
				r = 0.3,
				vol = 0.12,
				drive = 0.3,
				max = 0.45,
			},
			-- the machine wakes
			{ s = "thud", steps = "0...0...0...0...0...0...0...0.0.", octave = -1, vol = 0.6, min = 0.35 },
			{ s = "step", steps = "..0...0...0...0...0...0...0...00", octave = 1, vol = 0.24, min = 0.35 },
			{
				s = "tone",
				steps = "0.00..0.0.00..3.0.00..0.5.55..4.",
				octave = -1,
				chord = { 4 },
				hold = 0.8,
				a = 0.004,
				r = 0.03,
				vol = 0.11,
				drive = 0.8,
				high = -12,
				min = 0.46,
			},
			{
				s = "tone",
				steps = "0...0...0...3...0...0...5...4...",
				octave = -2,
				hold = 3,
				a = 0.01,
				r = 0.08,
				vol = 0.16,
				drive = 0.5,
				high = -14,
				min = 0.46,
			},
			-- the fight
			{ s = "bite", steps = "....0.......0...", octave = 1, vol = 0.13, len = 0.12, low = -20, min = 0.6 },
			{ s = "boom", steps = "....0.......0...", octave = 1, vol = 0.12, len = 0.4, min = 0.6 },
			{
				s = "tone",
				steps = "7.....6.4.......7.....6.8.9.....",
				octave = 0,
				hold = 3.5,
				a = 0.02,
				r = 0.16,
				vol = 0.075,
				drive = 0.6,
				chorus = 0.3,
				echo = 0.3,
				min = 0.62,
			},
			{
				s = "choir",
				steps = "0...............5...............",
				octave = 0,
				chord = { 2, 4 },
				hold = 15,
				a = 0.3,
				r = 0.5,
				vol = 0.09,
				chorus = 0.9,
				min = 0.8,
			},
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

-- A short answer in key with the music.
function Audio.sting(degrees: { number })
	if song then
		song.sting(degrees, { s = "tone", hold = 0.5, drive = 0.5, vol = 0.1 })
	end
end

return Audio
