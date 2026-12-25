--!strict
-- Stops, bus actions and the people on this trip. Bus actions take priority over legacy cues.
local Kit = require(script.Parent.Parent.SoundKit)
type Recipe = Kit.Recipe

local Places: { [string]: Recipe } = {
	-- Repairs follow visible contacts. Friendly responses never duck like warnings.
	tyre_jack = {
		gap = 0.3,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "gearshift", vol = 0.23, pitch = 0.8, cut = 0.32, low = 3500 },
			{ s = "ratchet", vol = 0.18, pitch = 0.72, at = 0.09, cut = 0.45 },
			{ s = "spring", vol = 0.074, pitch = 0.78, at = 0.29, cut = 0.42, low = 2400 },
		},
	},
	tyre_cap_off = {
		gap = 0.3,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "hasp", vol = 0.21, pitch = 1.13, cut = 0.23 },
			{ s = "lid", vol = 0.12, pitch = 0.78, at = 0.06, cut = 0.3, low = 5200 },
		},
	},
	tyre_cap_land = {
		gap = 0.3,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "lid", vol = 0.21, pitch = 0.83 },
			{ s = "enamel", vol = 0.14, pitch = 0.81, at = 0.062 },
			{ s = "enamel", vol = 0.07, pitch = 0.89, at = 0.135 },
		},
	},
	tyre_ring = {
		gap = 0.5,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "tyredrop", vol = 0.21, pitch = 0.78 },
			{ s = "rubber", vol = 0.15, pitch = 0.82, at = 0.025, cut = 0.8 },
			{ s = "leather", vol = 0.11, pitch = 1.04, at = 0.34, cut = 0.56 },
		},
	},
	tyre_flop = {
		gap = 0.4,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "tyredrop", vol = 0.29, pitch = 0.68 },
			{ s = "thud", vol = 0.19, pitch = 0.75, at = 0.025, cut = 0.32, low = 1150 },
			{ s = "pressure", vol = 0.065, pitch = 0.81, at = 0.08, cut = 0.48, low = 2600 },
		},
	},
	tyre_pump = {
		gap = 0.22,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "ratchet", vol = 0.26, pitch = 0.85, cut = 0.23, low = 4900 },
			{ s = "doorhiss", vol = 0.175, pitch = 1.14, at = 0.04, cut = 0.3, low = 3450 },
		},
	},
	tyre_away = {
		gap = 0.5,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "tyredrop", vol = 0.22, pitch = 0.72 },
			{ s = "whoosh", vol = 0.145, pitch = 0.69, at = 0.057 },
			{ s = "rubber", vol = 0.094, pitch = 0.83, at = 0.075, cut = 0.49, low = 3000 },
		},
	},
	tyre_nail = {
		gap = 0.38,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "coin", vol = 0.135, pitch = 1.24, cut = 0.26 },
			{ s = "keys", vol = 0.064, pitch = 1.36, at = 0.077, cut = 0.18 },
		},
	},
	tyre_nut_off = {
		gap = 0.16,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "ratchet", vol = 0.21, pitch = 1.07, cut = 0.3 },
			{ s = "screw", vol = 0.11, pitch = 1.09, at = 0.08, cut = 0.19 },
		},
	},
	tyre_nut_in = {
		gap = 0.11,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "enamel", vol = 0.18, pitch = 1.29, cut = 0.23 },
			{ s = "coin", vol = 0.13, pitch = 1.15, at = 0.035, cut = 0.22 },
		},
	},
	tyre_hop = {
		gap = 0.36,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "tyredrop", vol = 0.24, pitch = 0.93 },
			{ s = "spring", vol = 0.088, pitch = 1.08, at = 0.06, cut = 0.33 },
		},
	},
	tyre_on = {
		gap = 0.36,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "thud", vol = 0.25, pitch = 0.77 },
			{ s = "tyredrop", vol = 0.21, pitch = 0.82, at = 0.023 },
			{ s = "chain", vol = 0.087, pitch = 0.85, at = 0.04, cut = 0.21 },
		},
	},
	tyre_nut_up = {
		gap = 0.11,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "keys", vol = 0.17, pitch = 1.05, cut = 0.23 },
			{ s = "enamel", vol = 0.085, pitch = 1.12, at = 0.04, cut = 0.19 },
		},
	},
	tyre_nut_on = {
		gap = 0.16,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "ratchet", vol = 0.215, pitch = 0.92, cut = 0.24 },
			{ s = "clack", vol = 0.16, pitch = 0.87, at = 0.15, cut = 0.18 },
		},
	},
	tyre_cap_up = {
		gap = 0.3,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "enamel", vol = 0.15, pitch = 0.81 },
			{ s = "lid", vol = 0.12, pitch = 1.08, at = 0.075, cut = 0.21 },
		},
	},
	tyre_done = {
		gap = 0.6,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "doorclunk", vol = 0.25, pitch = 0.94, cut = 0.36, low = 4000 },
			{ s = "lid", vol = 0.165, pitch = 0.86, at = 0.035 },
			{ s = "spring", vol = 0.105, pitch = 0.81, at = 0.164, cut = 0.45 },
		},
	},
	boil_open = {
		gap = 0.45,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "hasp", vol = 0.21, pitch = 0.89 },
			{ s = "hinge", vol = 0.165, at = 0.06, cut = 0.49 },
			{ s = "pressure", vol = 0.125, pitch = 0.96, at = 0.105, cut = 0.86, low = 4200 },
		},
	},
	boil_done = {
		gap = 0.7,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "slosh", vol = 0.18, pitch = 0.8 },
			{ s = "pressure", vol = 0.17, pitch = 0.78, at = 0.047, cut = 0.9, low = 2600 },
			{ s = "dribble", vol = 0.1, pitch = 0.88, at = 0.76 },
		},
	},
	boil_shut = {
		gap = 0.4,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "doorclunk", vol = 0.22, pitch = 0.75 },
			{ s = "hasp", vol = 0.16, pitch = 0.92, at = 0.094, cut = 0.27 },
		},
	},
	boil_pump = {
		gap = 0.25,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "lever", vol = 0.165, pitch = 1.1, cut = 0.26 },
			{ s = "slosh", vol = 0.16, pitch = 0.85, at = 0.025, cut = 0.31 },
			{ s = "spring", vol = 0.077, pitch = 1.11, at = 0.055, cut = 0.29 },
		},
	},
	boil_hiss = {
		gap = 0.39,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "pressure", vol = 0.185, pitch = 1.11, cut = 0.54, low = 4800 },
			{ s = "spatter", vol = 0.09, pitch = 0.86, at = 0.105, cut = 0.24 },
		},
	},
	boil_ring = {
		gap = 0.55,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "pop", vol = 0.13, pitch = 0.82, cut = 0.22 },
			{ s = "steam", vol = 0.128, pitch = 1.14, at = 0.025, cut = 0.62, low = 2900 },
		},
	},
	lamps_branch = {
		gap = 0.32,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "crackwood", vol = 0.21, pitch = 1.08 },
			{ s = "leaves", vol = 0.145, pitch = 0.96, at = 0.027, cut = 0.43 },
		},
	},
	lamps_kite = {
		gap = 0.32,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "paper", vol = 0.195, pitch = 1.09 },
			{ s = "sheetwind", vol = 0.107, pitch = 0.89, at = 0.04, cut = 0.6 },
		},
	},
	lamps_open = {
		gap = 0.28,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "hasp", vol = 0.195, pitch = 1.23, cut = 0.27 },
			{ s = "hinge", vol = 0.105, pitch = 1.18, at = 0.08, cut = 0.31 },
		},
	},
	lamps_out = {
		gap = 0.24,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "screw", vol = 0.18, pitch = 1.05 },
			{ s = "glasstap", vol = 0.08, pitch = 1.06, at = 0.094 },
		},
	},
	lamps_new = {
		gap = 0.24,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "glasstap", vol = 0.135, pitch = 0.93 },
			{ s = "paper", vol = 0.11, pitch = 1.04, at = 0.02, cut = 0.29 },
			{ s = "pane", vol = 0.068, pitch = 1.11, at = 0.087, cut = 0.29 },
		},
	},
	lamps_flicker = {
		gap = 0.25,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "relay", vol = 0.15, pitch = 1.11, cut = 0.17 },
			{ s = "zap", vol = 0.11, pitch = 1.19, at = 0.03, cut = 0.18, low = 5100 },
			{ s = "relay", vol = 0.083, pitch = 0.92, at = 0.135, cut = 0.2 },
		},
	},
	lamps_shut = {
		gap = 0.24,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "clack", vol = 0.18, pitch = 0.87 },
			{ s = "hasp", vol = 0.115, pitch = 1.2, at = 0.056, cut = 0.21 },
		},
	},
	lamps_done = {
		gap = 0.5,
		reach = 95,
		jitter = 0.055,
		layers = {
			{ s = "breaker", vol = 0.19, pitch = 0.94 },
			{ s = "zap", vol = 0.105, pitch = 0.88, at = 0.04, cut = 0.26, low = 4300 },
			{ s = "pane", vol = 0.085, pitch = 0.89, at = 0.1, cut = 0.38 },
		},
	},
	door_creak = {
		gap = 0.34,
		reach = 72,
		jitter = 0.055,
		layers = {
			{ s = "leather", vol = 0.19, pitch = 0.84, cut = 0.5 },
			{ s = "creak", vol = 0.117, at = 0.041, cut = 0.33 },
		},
	},
	door_squeak = {
		gap = 0.34,
		reach = 72,
		jitter = 0.055,
		layers = {
			{ s = "bench", vol = 0.12, pitch = 1.35, cut = 0.28 },
			{ s = "rubber", vol = 0.195, pitch = 1.3, at = 0.012, cut = 0.48, low = 4600 },
		},
	},
	door_pop = {
		gap = 0.45,
		reach = 72,
		jitter = 0.055,
		layers = {
			{ s = "pop", vol = 0.245, pitch = 0.73 },
			{ s = "rubber", vol = 0.113, pitch = 1.08, at = 0.012, cut = 0.22 },
			{ s = "doorhiss", vol = 0.083, pitch = 0.83, at = 0.052, cut = 0.32 },
		},
	},
	door_land = {
		gap = 0.38,
		reach = 72,
		jitter = 0.055,
		layers = {
			{ s = "thud", vol = 0.245, pitch = 0.71 },
			{ s = "leather", vol = 0.13, pitch = 0.86, at = 0.017, cut = 0.32 },
			{ s = "keys", vol = 0.11, pitch = 0.83, at = 0.055, cut = 0.25 },
		},
	},
	door_swish = {
		gap = 0.42,
		reach = 72,
		jitter = 0.055,
		layers = {
			{ s = "doorhiss", vol = 0.2, pitch = 0.92 },
			{ s = "doorair", vol = 0.115, pitch = 1.15, at = 0.05, cut = 0.6, low = 3100 },
		},
	},
	danger_fire_mug = {
		gap = 0.56,
		reach = 72,
		jitter = 0.033,
		layers = {
			{ s = "cup", vol = 0.18, pitch = 1.07 },
			{ s = "pressure", vol = 0.14, pitch = 1.11, at = 0.035, cut = 0.58, low = 3200 },
			{ s = "spatter", vol = 0.075, pitch = 0.91, at = 0.135 },
		},
	},
	danger_hitch_cocoa = {
		gap = 0.55,
		reach = 72,
		jitter = 0.033,
		layers = {
			{ s = "cup", vol = 0.155, pitch = 0.91 },
			{ s = "sip", vol = 0.19, pitch = 0.86, at = 0.09, cut = 0.72 },
			{ s = "sigh", vol = 0.112, pitch = 0.98, at = 0.61, cut = 0.76, low = 3500 },
		},
	},
	danger_hitch_friend = {
		gap = 0.7,
		reach = 260,
		jitter = 0.033,
		layers = {
			{ s = "breathy", vol = 0.31, pitch = 0.84, cut = 0.84, low = 3300 },
			{ s = "purr", vol = 0.17, pitch = 0.84, at = 0.21, cut = 0.62, low = 2300 },
		},
	},
	danger_tapper_warm = {
		gap = 0.55,
		reach = 72,
		jitter = 0.033,
		layers = {
			{ s = "blanket", vol = 0.196, pitch = 0.89 },
			{ s = "purr", vol = 0.155, pitch = 0.93, at = 0.12, cut = 0.76, low = 3100 },
		},
	},
	danger_tapper_song = {
		gap = 0.31,
		reach = 72,
		jitter = 0.033,
		layers = {
			{ s = "glasstap", vol = 0.142, pitch = 0.81, cut = 0.21, low = 4100 },
			{ s = "knock", vol = 0.081, pitch = 1.18, at = 0.008, cut = 0.155, low = 1700 },
		},
	},
	-- ------------------------------------------------------------ the school yard
	count_hop = {
		reach = 62,
		jitter = 0.08,
		layers = { { s = "pat", vol = 0.18, pitch = 1.15 }, { s = "foot", vol = 0.07, pitch = 1.3, at = 0.05 } },
	},
	count_patter = {
		reach = 85,
		group = "step",
		jitter = 0.09,
		gap = 0.09,
		layers = {
			{ s = "foot", vol = 0.52, pitch = 1.25 },
			{ s = "plank", vol = 0.34, pitch = 1.25 },
		},
	},
	count_run = {
		reach = 60,
		group = "step",
		jitter = 0.09,
		gap = 0.08,
		layers = { { s = "foot", vol = 0.13, pitch = 1.15 }, { s = "leaves", vol = 0.05, cut = 0.2, pitch = 1.3 } },
	},
	-- something steps on a twig behind you: the sound of this stop
	count_twig = {
		group = "sign",
		reach = 95,
		jitter = 0.08,
		duck = 0.45,
		duckFor = 0.8,
		layers = { { s = "crackwood", vol = 0.36 } },
	},
	count_birch = {
		group = "sign",
		reach = 78,
		jitter = 0.07,
		duck = 0.3,
		duckFor = 0.8,
		layers = {
			{ s = "bough", vol = 0.34, pitch = 0.78, cut = 0.7 },
			{ s = "giant", vol = 0.16, cut = 0.5, at = 0.32, low = 300, fall = 0.2 },
			{ s = "leaves", vol = 0.09, at = 0.3, cut = 0.4 },
		},
	},
	count_chalk = { reach = 30, jitter = 0.05, layers = { { s = "crayon", vol = 0.14 } } },
	count_hands = {
		gap = 0.15,
		layers = { { s = "cloth", vol = 0.32, low = 5000 }, { s = "pat", vol = 0.18, at = 0.04, pitch = 1.15 } },
	},
	count_lamp = { reach = 60, layers = { { s = "breaker", vol = 0.16, pitch = 1.1 } } },
	count_here = { reach = 40, jitter = 0.08, layers = { { s = "coo", vol = 0.2 } } },
	count_take = {
		reach = 40,
		layers = { { s = "cloth", vol = 0.18 }, { s = "coo", vol = 0.18, at = 0.12, pitch = 1.1 } },
	},
	count_ran = {
		reach = 50,
		layers = { { s = "coo", vol = 0.2, pitch = 1.3 }, { s = "leaves", vol = 0.2, at = 0.08 } },
	},
	count_tag = {
		group = "big",
		reach = 90,
		duck = 0.8,
		duckFor = 2,
		layers = {
			{ s = "bough", vol = 0.42, pitch = 0.6 },
			{ s = "giant", vol = 0.3, at = 0.1, low = 400, fall = 0.4 },
			{ s = "leaves", vol = 0.26, at = 0.35 },
			{ s = "bough", vol = 0.28, at = 0.8, pitch = 0.7 },
		},
	},
	count_owl = { group = "amb", reach = 190, jitter = 0.05, layers = { { s = "coo", vol = 0.12 } } },
	count_swing = { group = "amb", reach = 55, jitter = 0.03, layers = { { s = "swing", vol = 0.11 } } },
	-- ------------------------------------------------------------ the page that turns
	-- the tab is pulled out, then ticks its way home, faster and faster
	page_pull = {
		reach = 90,
		layers = { { s = "paper", vol = 0.26, pitch = 0.75 }, { s = "windup", vol = 0.16, at = 0.1, pitch = 0.8 } },
	},
	page_tick = {
		group = "sign",
		reach = 150,
		jitter = 0.02,
		gap = 0.06,
		layers = { { s = "clack", vol = 0.2, pitch = 0.8, cut = 0.12 }, { s = "relay", vol = 0.08, pitch = 0.8 } },
	},
	page_home = {
		reach = 150,
		layers = { { s = "paper", vol = 0.3, pitch = 0.6 }, { s = "thud", vol = 0.36, at = 0.12, pitch = 0.8 } },
	},
	-- everything folds flat, then the whole sky goes over you
	page_fold = {
		reach = 220,
		duck = 0.35,
		duckFor = 1.6,
		layers = {
			{ s = "paper", vol = 0.3, pitch = 0.6 },
			{ s = "paper", vol = 0.26, at = 0.12, pitch = 0.5 },
			{ s = "paper", vol = 0.22, at = 0.3, pitch = 0.52 },
		},
	},
	page_turn = {
		group = "big",
		reach = 260,
		layers = {
			{ s = "cloth", vol = 0.34, pitch = 0.45, rise = 0.25, fall = 0.6 },
			{ s = "sheetwind", vol = 0.4, at = 0.25, pitch = 0.45, low = 900, rise = 0.3, fall = 0.7 },
			{ s = "giant", vol = 0.5, at = 1.6, low = 420, fall = 0.6 },
		},
	},
	page_rise = {
		reach = 220,
		layers = {
			{ s = "paper", vol = 0.26, pitch = 0.62 },
			{ s = "paper", vol = 0.24, at = 0.08, pitch = 0.6 },
			{ s = "paper", vol = 0.2, at = 0.3, pitch = 0.6 },
			{ s = "paper", vol = 0.2, at = 0.42, pitch = 0.75 },
		},
	},
	page_lift = { layers = { { s = "paperfeed", vol = 0.2, pitch = 0.7 }, { s = "paper", vol = 0.14, at = 0.1 } } },
	page_stand = {
		reach = 220,
		layers = {
			{ s = "thud", vol = 0.26, pitch = 0.6, low = 2500 },
			{ s = "paper", vol = 0.12, at = 0.06, pitch = 0.6 },
		},
	},
	page_slide = { reach = 120, layers = { { s = "paperfeed", vol = 0.3, pitch = 0.75, fall = 0.3 } } },
	-- somebody stood on the line
	page_flat = {
		reach = 100,
		layers = {
			{ s = "thud", vol = 0.34, pitch = 0.9 },
			{ s = "paper", vol = 0.3, at = 0.02, pitch = 1.3, cut = 0.7 },
		},
	},
	page_cut = {
		reach = 100,
		layers = {
			{ s = "scissors", vol = 0.36, pitch = 0.75 },
			{ s = "thud", vol = 0.26, at = 0.1 },
			{ s = "paper", vol = 0.26, at = 0.12, pitch = 1.3, cut = 0.7 },
		},
	},
	page_pop = {
		reach = 80,
		layers = { { s = "paper", vol = 0.28, pitch = 1.25 }, { s = "cloth", vol = 0.14, at = 0.1 } },
	},
	-- the scissors
	page_wake = {
		group = "big",
		reach = 200,
		gap = 2,
		duck = 0.75,
		duckFor = 1.8,
		layers = {
			{ s = "scissors", vol = 0.44, pitch = 0.5 },
			{ s = "enamel", vol = 0.12, at = 0.02, pitch = 0.4 },
			{ s = "scissors", vol = 0.5, at = 0.7, pitch = 0.6 },
		},
	},
	page_snip = {
		group = "sign",
		reach = 120,
		jitter = 0.06,
		gap = 0.12,
		layers = { { s = "scissors", vol = 0.34, pitch = 0.72 }, { s = "paper", vol = 0.07, at = 0.05 } },
	},
	page_crush = {
		group = "big",
		reach = 200,
		duck = 0.5,
		duckFor = 1.4,
		layers = {
			{ s = "paper", vol = 0.44, pitch = 0.6 },
			{ s = "thud", vol = 0.4, at = 0.05, pitch = 0.6 },
			{ s = "scissors", vol = 0.16, at = 0.5, pitch = 0.5 },
		},
	},
}

local FRONT = Vector3.new(0, 0.5, -26)

local Bus: { [string]: Recipe } = {
	-- ------------------------------------------------------------ the bus
	bus_door_open = {
		once = "dooropen",
		gap = 0.8,
		reach = 90,
		layers = {
			{ s = "doorclunk", vol = 0.3 },
			{ s = "doorair", vol = 0.4, at = 0.05, fall = 0.2 },
			{ s = "doorclunk", vol = 0.42, at = 0.62, pitch = 0.92 },
		},
	},
	bus_door_shut = {
		once = "doorshut",
		gap = 0.8,
		reach = 90,
		layers = { { s = "doorhiss", vol = 0.3 }, { s = "doorslam", vol = 0.5, at = 0.36 } },
	},
	bus_horn = {
		gap = 0.5,
		reach = 300,
		jitter = 0.03,
		duck = 0.4,
		layers = {
			{ s = "horn", vol = 0.49, pitch = 0.96, low = 4700 },
			{ s = "oldhorn", vol = 0.22, pitch = 0.88, at = 0.033, low = 3000 },
			{ s = "windowshake", vol = 0.08, at = 0.09, pitch = 0.84, cut = 0.47 },
		},
	},
	-- it sinks into its springs when it stands
	bus_dip = {
		on = "cabin",
		gap = 2,
		jitter = 0.08,
		layers = {
			{ s = "spring", vol = 0.18, pitch = 0.76 },
			{ s = "bench", vol = 0.12, pitch = 0.72 },
			{ s = "windowshake", vol = 0.12, at = 0.08 },
		},
	},
	bus_down = {
		on = "cabin",
		gap = 2,
		group = "big",
		layers = {
			{ s = "windowboom", vol = 0.55, pitch = 0.8 },
			{ s = "bench", vol = 0.4, at = 0.08, pitch = 0.7 },
			{ s = "cups", vol = 0.3, at = 0.12 },
			{ s = "airbrake", vol = 0.4, at = 0.55, low = 6000 },
		},
	},
	engine_rev = {
		on = "cabin",
		gap = 3,
		layers = {
			{ s = "lever", vol = 0.26, pitch = 0.82, low = 4500 },
			{ s = "airbrake", vol = 0.26, at = 0.15, cut = 0.6 },
		},
	},
	step_in = {
		gap = 0.5,
		jitter = 0.08,
		layers = { { s = "plank", vol = 0.2, pitch = 0.8 }, { s = "creak", vol = 0.12, at = 0.1 } },
	},
	step_out = {
		gap = 0.5,
		jitter = 0.08,
		layers = { { s = "plank", vol = 0.13 }, { s = "puddle", vol = 0.2, at = 0.12, pitch = 0.8 } },
	},
	bump = {
		on = "cabin",
		gap = 0.4,
		jitter = 0.07,
		tire = 0.6,
		layers = {
			{ s = "thud", vol = 0.42, pitch = 0.72 },
			{ s = "windowshake", vol = 0.26, at = 0.04 },
			{ s = "bench", vol = 0.3, at = 0.1 },
			{ s = "cups", vol = 0.18, at = 0.12, chance = 0.6 },
		},
	},
	point = {
		gap = 0.15,
		jitter = 0.08,
		layers = { { s = "pop", vol = 0.2, pitch = 0.9 }, { s = "pat", vol = 0.16, at = 0.02 } },
	},
	no = {
		group = "ui",
		on = "flat",
		gap = 0.35,
		layers = {
			{ s = "cloth", vol = 0.2, pitch = 0.77, cut = 0.26 },
			{ s = "enamel", vol = 0.18, at = 0.04, pitch = 0.72, low = 4500 },
		},
	},
	lamp_on = {
		jitter = 0.05,
		layers = {
			{ s = "screw", vol = 0.2 },
			{ s = "relay", vol = 0.3, at = 0.12 },
			{ s = "cup", vol = 0.08, at = 0.14, pitch = 1.5 },
		},
	},
	lamp_out = {
		group = "sign",
		jitter = 0.06,
		reach = 80,
		layers = { { s = "breaker", vol = 0.42, pitch = 0.95 }, { s = "cup", vol = 0.14, at = 0.03, pitch = 0.7 } },
	},
	window_open = {
		group = "sign",
		jitter = 0.06,
		layers = { { s = "windowboom", vol = 0.36 }, { s = "whoosh", vol = 0.16, at = 0.05, pitch = 0.6 } },
	},
	window_shut = {
		jitter = 0.05,
		layers = { { s = "windowshake", vol = 0.2 }, { s = "thud", vol = 0.3, at = 0.08, pitch = 1.1 } },
	},
	curtain = {
		jitter = 0.08,
		gap = 0.2,
		layers = { { s = "rings", vol = 0.3 }, { s = "cloth", vol = 0.16, at = 0.05, pitch = 0.8 } },
	},
	lever_ready = {
		group = "sign",
		gap = 3,
		layers = { { s = "deskbell", vol = 0.34, pitch = 1.2 }, { s = "deskbell", vol = 0.34, at = 0.36, pitch = 1.2 } },
	},
	-- wheels fold up, seven life belts swell, a funnel pops out
	to_boat = {
		on = "cabin",
		group = "big",
		gap = 4,
		duck = 0.35,
		duckFor = 2.5,
		layers = {
			{ s = "lever", vol = 0.45, pitch = 0.7 },
			{ s = "splashbig", vol = 0.5, at = 0.35, pitch = 0.75 },
			{ s = "rubber", vol = 0.3, at = 0.8, pitch = 0.8 },
			{ s = "airbrake", vol = 0.34, at = 1.1, pitch = 0.8 },
			{ s = "rubber", vol = 0.3, at = 1.9, pitch = 1 },
			{ s = "ratchet", vol = 0.2, at = 2.4 },
			{ s = "rubber", vol = 0.26, at = 3.1, pitch = 1.2 },
			{ s = "pop", vol = 0.5, at = 4.1, pitch = 0.6 },
			{ s = "steam", vol = 0.2, at = 4.3, pitch = 0.8, cut = 1.2, fall = 0.4 },
			{ s = "chorus", vol = 0.2, at = 4.5, pitch = 1.25 },
		},
	},
	-- the last air leaves the floats, then the lake closes over the roof and it gets quiet
	to_dive = {
		on = "cabin",
		group = "big",
		gap = 4,
		duck = 0.35,
		duckFor = 3,
		layers = {
			{ s = "lever", vol = 0.45, pitch = 0.68 },
			{ s = "airbrake", vol = 0.3, at = 0.4, pitch = 0.62 },
			{ s = "bubbles", vol = 0.3, at = 1, pitch = 0.8 },
			{ s = "splashbig", vol = 0.34, at = 2.2, pitch = 0.6, low = 2400 },
			{ s = "bubbles", vol = 0.34, at = 3, pitch = 0.66 },
			{ s = "creak", vol = 0.2, at = 4.6, pitch = 0.55, low = 1500 },
			{ s = "bubbles", vol = 0.2, at = 5.4, pitch = 0.6, low = 1800 },
		},
	},
	to_surface = {
		on = "cabin",
		group = "big",
		gap = 4,
		layers = {
			{ s = "lever", vol = 0.45, pitch = 0.8 },
			{ s = "airbrake", vol = 0.26, at = 0.4, pitch = 0.9 },
			{ s = "bubbles", vol = 0.34, at = 1.2, pitch = 1 },
			{ s = "rubber", vol = 0.24, at = 2, pitch = 1 },
			{ s = "splashbig", vol = 0.44, at = 4.2, pitch = 0.8 },
			{ s = "slosh", vol = 0.3, at = 5, pitch = 0.9 },
		},
	},
	sub_creak = {
		group = "amb",
		jitter = 0.1,
		reach = 60,
		layers = {
			{ s = "creak", vol = 0.17, pitch = 0.5, low = 1300 },
			{ s = "bench", vol = 0.08, at = 0.3, chance = 0.5, pitch = 0.6, low = 1100 },
		},
	},
	danger_sub_in = {
		reach = 90,
		layers = { { s = "whoosh", vol = 0.14, pitch = 0.7 }, { s = "deskbell", vol = 0.2, at = 0.1, pitch = 0.8 } },
	},
	danger_sub_step = { reach = 60, layers = { { s = "foot", vol = 0.2, pitch = 0.8 } } },
	danger_sub_nod = {
		reach = 90,
		layers = { { s = "coo", vol = 0.26, pitch = 0.7 }, { s = "paper", vol = 0.14, at = 0.5 } },
	},
	danger_sub_turn = {
		reach = 90,
		layers = { { s = "creak", vol = 0.2, pitch = 1.2 }, { s = "coo", vol = 0.26, at = 0.7, pitch = 0.5 } },
	},
	danger_sub_out = { reach = 90, layers = { { s = "whoosh", vol = 0.16, pitch = 0.8 } } },
	danger_other_on = { reach = 200, layers = { { s = "giant", vol = 0.3, pitch = 0.6, low = 600 } } },
	danger_other_off = {
		reach = 200,
		layers = { { s = "relay", vol = 0.3, pitch = 0.7 }, { s = "whoosh", vol = 0.2, at = 0.8, pitch = 0.5 } },
	},
	danger_boots_step = {
		reach = 70,
		layers = { { s = "puddle", vol = 0.24, pitch = 1.1 }, { s = "squish", vol = 0.12, at = 0.05 } },
	},
	danger_boots_off = {
		reach = 90,
		layers = { { s = "pop", vol = 0.2, pitch = 0.8 }, { s = "doorclunk", vol = 0.16, at = 2, pitch = 1.1 } },
	},
	danger_boots_sit = {
		reach = 90,
		layers = { { s = "leather", vol = 0.3, pitch = 0.8 }, { s = "sheetwind", vol = 0.14, at = 0.2 } },
	},
	danger_falsestation = {
		reach = 220,
		layers = {
			{ s = "pumpbell", vol = 0.22, pitch = 0.6 },
			{ s = "relay", vol = 0.16, at = 0.2, pitch = 0.8, cut = 1.4 },
		},
	},
	danger_station_off = {
		reach = 200,
		layers = {
			{ s = "relay", vol = 0.3 },
			{ s = "relay", vol = 0.26, at = 0.4, pitch = 0.9 },
			{ s = "relay", vol = 0.24, at = 0.8, pitch = 0.8 },
		},
	},
	danger_station_lick = {
		reach = 120,
		layers = { { s = "squish", vol = 0.34, pitch = 0.6 }, { s = "windowshake", vol = 0.12, at = 0.4 } },
	},
	danger_eye = {
		reach = 220,
		layers = {
			{ s = "giant", vol = 0.24, pitch = 0.42, low = 420 },
			{ s = "bubbles", vol = 0.12, at = 0.9, pitch = 0.5, low = 900 },
		},
	},
	danger_eye_look = {
		reach = 200,
		layers = {
			{ s = "creak", vol = 0.12, pitch = 0.4, low = 900 },
			{ s = "boom", vol = 0.18, at = 0.4, pitch = 0.6, low = 380 },
		},
	},
	danger_eye_off = { reach = 200, layers = { { s = "slosh", vol = 0.24, at = 0.1, pitch = 0.5, low = 900 } } },
	danger_light = { reach = 260, layers = { { s = "siren", vol = 0.3, pitch = 0.4, low = 700, cut = 2 } } },
	danger_light_right = {
		reach = 240,
		layers = { { s = "handbell", vol = 0.3, pitch = 0.7 }, { s = "handbell", vol = 0.26, at = 0.6, pitch = 0.7 } },
	},
	danger_light_scrape = {
		reach = 120,
		layers = { { s = "chain", vol = 0.2, pitch = 0.5, low = 1200 }, { s = "thud", vol = 0.34, pitch = 0.6 } },
	},
	danger_lantern = {
		reach = 200,
		layers = {
			{ s = "boom", vol = 0.26, pitch = 0.5, low = 420 },
			{ s = "creak", vol = 0.12, at = 0.9, pitch = 0.42, low = 900 },
		},
	},
	danger_lantern_near = {
		reach = 200,
		layers = {
			{ s = "bubbles", vol = 0.26, pitch = 0.55, low = 1500 },
			{ s = "boom", vol = 0.2, at = 0.5, pitch = 0.6, low = 380 },
		},
	},
	danger_lantern_by = {
		reach = 200,
		layers = {
			{ s = "bubbles", vol = 0.2, pitch = 0.6, low = 1600 },
			{ s = "slosh", vol = 0.24, at = 1.9, pitch = 0.5, low = 900 },
		},
	},
	danger_lantern_gulp = {
		reach = 200,
		layers = {
			{ s = "thud", vol = 0.34, pitch = 0.6, low = 800 },
			{ s = "pop", vol = 0.4, at = 0.5, pitch = 0.45 },
			{ s = "bubbles", vol = 0.34, at = 1.1, pitch = 0.8 },
		},
	},
	-- the balloon fills: Lou's lever, the belts of the roll run out, the cloth fills, everything creaks once, and the wheels are off
	to_blimp = {
		on = "cabin",
		group = "big",
		gap = 4,
		duck = 0.35,
		duckFor = 2.5,
		layers = {
			{ s = "lever", vol = 0.45, pitch = 0.72 },
			{ s = "ratchet", vol = 0.24, at = 0.4, pitch = 0.8 },
			{ s = "hinge", vol = 0.2, at = 0.8, pitch = 0.6 },
			{ s = "cloth", vol = 0.34, at = 1.2, pitch = 0.5, rise = 0.1, fall = 0.4 },
			{ s = "sheetwind", vol = 0.4, at = 1.5, pitch = 0.5, low = 1600, rise = 0.2, fall = 0.6 },
			{ s = "ratchet", vol = 0.2, at = 2.1, pitch = 1 },
			{ s = "creak", vol = 0.24, at = 2.7, pitch = 0.7 },
			{ s = "whoosh", vol = 0.36, at = 3.4, pitch = 0.6 },
			{ s = "chorus", vol = 0.2, at = 4.2, pitch = 1.25 },
		},
	},
	-- and in again, before the street at Lou's
	from_blimp = {
		on = "cabin",
		group = "big",
		gap = 4,
		layers = {
			{ s = "lever", vol = 0.45, pitch = 0.78 },
			{ s = "cloth", vol = 0.3, at = 0.5, pitch = 0.6 },
			{ s = "ratchet", vol = 0.24, at = 0.9, pitch = 0.9 },
			{ s = "hinge", vol = 0.18, at = 1.7, pitch = 0.7 },
			{ s = "airbrake", vol = 0.26, at = 3, pitch = 0.8 },
			{ s = "thud", vol = 0.4, at = 4.4, pitch = 0.7 },
			{ s = "bench", vol = 0.3, at = 4.5 },
		},
	},
	-- the little school bus of the fakes gets away: it coughs, hums and goes up
	wreck_flies = {
		reach = 190,
		gap = 4,
		layers = {
			{ s = "cough", vol = 0.3, pitch = 1.4 },
			{ s = "bubbles", vol = 0.24, at = 0.5, pitch = 0.8 },
			{ s = "windup", vol = 0.24, at = 0.7, pitch = 0.8 },
			{ s = "whoosh", vol = 0.4, at = 1.7, pitch = 0.55 },
			{ s = "chorus", vol = 0.26, at = 2, pitch = 1.5 },
			{ s = "oldhorn", vol = 0.2, at = 2.6, pitch = 1.5 },
		},
	},
	to_wheels = {
		on = "cabin",
		group = "big",
		gap = 4,
		layers = {
			{ s = "lever", vol = 0.45, pitch = 0.75 },
			{ s = "airbrake", vol = 0.4, at = 0.4, pitch = 0.7 },
			{ s = "rubber", vol = 0.26, at = 0.9, pitch = 1.1 },
			{ s = "ratchet", vol = 0.22, at = 1.6 },
			{ s = "splashbig", vol = 0.36, at = 2.4, pitch = 0.9 },
			{ s = "thud", vol = 0.4, at = 4.6, pitch = 0.7 },
			{ s = "bench", vol = 0.3, at = 4.7 },
		},
	},
	rope = {
		gap = 0.4,
		jitter = 0.05,
		on = "cabin",
		layers = {
			{ s = "whoosh", vol = 0.4, pitch = 0.75 },
			{ s = "rope", vol = 0.2, at = 0.05, low = 3500, fall = 0.3 },
			{ s = "giggle", vol = 0.2, at = 0.2, pitch = 0.8 },
			{ s = "fall", vol = 0.4, at = 0.86 },
		},
	},
	-- ------------------------------------------------------------ what breaks, and what repairs it
	break_tyre = {
		on = "cabin",
		group = "big",
		duck = 0.45,
		duckFor = 1.2,
		layers = {
			{ s = "tyredrop", vol = 0.46, pitch = 0.69 },
			{ s = "pressure", vol = 0.38, at = 0.035, pitch = 1.22 },
			{ s = "thud", vol = 0.4, at = 0.5, pitch = 0.7 },
			{ s = "windowshake", vol = 0.3, at = 0.55 },
		},
	},
	break_boil = {
		on = "cabin",
		group = "sign",
		duck = 0.38,
		duckFor = 1.0,
		layers = { { s = "steam", vol = 0.38, fall = 0.6 }, { s = "ratchet", vol = 0.16, at = 0.4, pitch = 0.6 } },
	},
	break_lamps = {
		on = "cabin",
		group = "sign",
		duck = 0.38,
		duckFor = 0.9,
		layers = {
			{ s = "crackwood", vol = 0.42 },
			{ s = "cups", vol = 0.24, at = 0.06, pitch = 1.3, low = 2800 },
			{ s = "breaker", vol = 0.34, at = 0.3 },
		},
	},
	break_door = {
		group = "sign",
		reach = 90,
		duck = 0.38,
		duckFor = 1.0,
		layers = {
			{ s = "doorclunk", vol = 0.5, pitch = 0.8 },
			{ s = "chain", vol = 0.32, at = 0.2 },
			{ s = "creak", vol = 0.32, at = 0.35, pitch = 0.7 },
		},
	},
	kettle_on = {
		on = "cabin",
		group = "sign",
		gap = 4,
		layers = {
			{ s = "relay", vol = 0.11, pitch = 0.95 },
			{ s = "steam", vol = 0.15, pitch = 1.15, rise = 0.55, fall = 0.6 },
		},
	},
	kettle_off = {
		on = "cabin",
		gap = 2,
		layers = { { s = "airbrake", vol = 0.2, pitch = 1.4, cut = 0.5, fall = 0.2 } },
	},
	trouble_done = {
		group = "big",
		gap = 1.5,
		reach = 160,
		layers = { { s = "thud", vol = 0.4, pitch = 0.8 }, { s = "chorus", vol = 0.16, at = 0.3, pitch = 1.3 } },
	},
	saw = { gap = 0.3, jitter = 0.08, reach = 90, layers = { { s = "saw", vol = 0.36 } } },
	ratchet = { gap = 0.3, jitter = 0.08, reach = 80, layers = { { s = "ratchet", vol = 0.3 } } },
	-- ------------------------------------------------------------ kids. Their voices belong to the figures (Folk/Sounds)
	kid_board = {
		gap = 0.2,
		jitter = 0.08,
		layers = {
			{ s = "plank", vol = 0.2, pitch = 1.35 },
			{ s = "plank", vol = 0.2, at = 0.17, pitch = 1.45 },
			{ s = "leather", vol = 0.1, at = 0.1, pitch = 1.3 },
		},
	},
	kid_off = {
		gap = 0.2,
		jitter = 0.08,
		layers = {
			{ s = "plank", vol = 0.2, pitch = 1.4 },
			{ s = "plank", vol = 0.2, at = 0.16, pitch = 1.3 },
			{ s = "coo", vol = 0.24, at = 0.3, pitch = 1.25 },
		},
	},
	-- the best moment of a trip: the voices at the window and the stamp
	kid_home = {
		group = "big",
		gap = 0.6,
		reach = 170,
		jitter = 0.02,
		tire = 0.55,
		layers = {
			{ s = "chorus", vol = 0.22, pitch = 1.22, cut = 1.6, fall = 0.6 },
			{ s = "stampdown", vol = 0.34, at = 0.62 },
		},
	},
	kid_miss = {
		group = "sign",
		gap = 0.4,
		layers = { { s = "gasp", vol = 0.3, pitch = 1.2 }, { s = "whoosh", vol = 0.2, pitch = 0.9 } },
	},
	kid_missed = { group = "sign", gap = 0.6, layers = { { s = "sigh", vol = 0.3, pitch = 1.4 } } },
	kid_kerb = {
		gap = 1,
		jitter = 0.08,
		reach = 120,
		layers = {
			{ s = "foot", vol = 0.14, pitch = 1.16, low = 2600 },
			{ s = "coo", vol = 0.4, pitch = 1.4 },
			{ s = "cup", vol = 0.16, at = 0.1, pitch = 1.4 },
		},
	},
	kid_in = {
		gap = 0.3,
		jitter = 0.06,
		layers = { { s = "fall", vol = 0.26, pitch = 1.3 }, { s = "coo", vol = 0.3, at = 0.12, pitch = 1.5 } },
	},
	-- the strap runs through, then a small hollow click
	kid_belt = {
		gap = 0.12,
		jitter = 0.08,
		reach = 40,
		layers = {
			{ s = "cloth", vol = 0.12, pitch = 1.2 },
			{ s = "hasp", vol = 0.1, at = 0.04, pitch = 1.5, cut = 0.22, fall = 0.08, low = 3200 },
		},
	},
	kid_unbelt = {
		gap = 0.12,
		jitter = 0.08,
		reach = 40,
		layers = {
			{ s = "hasp", vol = 0.08, pitch = 1.75, cut = 0.14, fall = 0.06, low = 3600 },
			{ s = "cloth", vol = 0.12, at = 0.08, pitch = 0.95 },
		},
	},
	kid_lift = {
		gap = 0.5,
		jitter = 0.05,
		layers = {
			{ s = "blanket", vol = 0.26, pitch = 0.9 },
			{ s = "sigh", vol = 0.2, at = 0.25, pitch = 1.5, cut = 0.9, fall = 0.3 },
		},
	},
	kid_lay = {
		gap = 0.5,
		jitter = 0.05,
		layers = { { s = "blanket", vol = 0.22 }, { s = "bench", vol = 0.12, at = 0.15 } },
	},
	kid_wet = { gap = 0.5, layers = { { s = "slosh", vol = 0.3 }, { s = "gasp", vol = 0.2, at = 0.15, pitch = 1.4 } } },
	kid_give = {
		group = "big",
		gap = 1,
		reach = 120,
		layers = { { s = "blanket", vol = 0.22, pitch = 0.85 }, { s = "coo", vol = 0.26, at = 0.35, pitch = 0.8 } },
	},
	kid_frozen = {
		group = "sign",
		gap = 1,
		layers = {
			{ s = "cups", vol = 0.2, pitch = 1.6 },
			{ s = "ticks", vol = 0.3, at = 0.1, pitch = 1.3 },
			{ s = "ticks", vol = 0.26, at = 0.55, pitch = 1.4 },
		},
	},
	kid_warm = { gap = 1, layers = { { s = "sigh", vol = 0.24, pitch = 1.5, cut = 1, fall = 0.3 } } },
	kid_sneeze = {
		once = "sneeze",
		gap = 0.65,
		jitter = 0.05,
		layers = {
			{ s = "sneeze", vol = 0.25, pitch = 1.42, low = 4800 },
			{ s = "sniff", vol = 0.105, pitch = 1.19, at = 0.82, low = 3800 },
		},
	},
	kid_care = {
		gap = 0.3,
		jitter = 0.04,
		layers = { { s = "cloth", vol = 0.115, cut = 0.29 }, { s = "coo", vol = 0.2, pitch = 1.35 } },
	},
	kid_wrong = {
		group = "sign",
		gap = 0.5,
		layers = {
			{ s = "sniff", vol = 0.13, pitch = 1.12, cut = 0.23 },
			{ s = "coo", vol = 0.4, pitch = 0.72 },
			{ s = "pat", vol = 0.4, at = 0.12 },
			{ s = "squish", vol = 0.3, at = 0.2, pitch = 1.2 },
		},
	},
	kid_packs = {
		group = "sign",
		gap = 1,
		layers = {
			{ s = "zip", vol = 0.36 },
			{ s = "leather", vol = 0.2, at = 0.25 },
			{ s = "coo", vol = 0.3, at = 0.4, pitch = 0.75 },
		},
	},
	kid_help = {
		group = "sign",
		gap = 1,
		layers = {
			{ s = "plank", vol = 0.2, pitch = 1.4 },
			{ s = "plank", vol = 0.2, at = 0.15, pitch = 1.5 },
			{ s = "plank", vol = 0.2, at = 0.3, pitch = 1.4 },
		},
	},
	kid_hum = {
		group = "folk",
		reach = 30,
		gap = 1,
		jitter = 0.06,
		layers = {
			{ s = "breathy", vol = 0.105, pitch = 1.69, low = 1600 },
			{ s = "purr", vol = 0.09, pitch = 1.18, at = 0.08, low = 2200 },
		},
	},
	kid_murmur = {
		group = "folk",
		reach = 30,
		gap = 1,
		jitter = 0.09,
		layers = {
			{ s = "purr", vol = 0.074, pitch = 1.22, low = 1700, cut = 0.3 },
			{ s = "baby", vol = 0.09, pitch = 1.33, low = 2500 },
			{ s = "coo", vol = 0.06, at = 0.4, pitch = 1.5 },
		},
	},
	kid_snore = {
		group = "folk",
		reach = 26,
		gap = 2.4,
		jitter = 0.05,
		layers = {
			{ s = "snore", vol = 0.105, pitch = 1.25 },
			{ s = "purr", vol = 0.072, at = 0.17, pitch = 0.92, low = 1400 },
		},
	},
	-- what the figures ask for themselves, better than the nearest old recording (Sound.luau)
	folk_knock = {
		group = "sign",
		gap = 0.16,
		reach = 122,
		duck = 0.36,
		duckFor = 0.52,
		layers = { { s = "glasstap", vol = 0.55 }, { s = "pane", vol = 0.16, cut = 0.23, low = 950, at = 0.016 } },
	},
	folk_sigh = { group = "folk", reach = 65, layers = { { s = "sigh", vol = 0.23, pitch = 1.16 } } },
	folk_sneeze = {
		once = "sneeze",
		gap = 0.65,
		jitter = 0.05,
		reach = 55,
		layers = { { s = "sneeze", vol = 0.24, pitch = 1.39, low = 4650 }, { s = "cloth", vol = 0.085, at = 0.18 } },
	},
	folk_giggle = { gap = 0.4, jitter = 0.08, reach = 55, layers = { { s = "giggle", vol = 0.2, pitch = 1.2 } } },
	folk_plop = {
		gap = 0.2,
		jitter = 0.08,
		reach = 90,
		layers = { { s = "pop", vol = 0.42, pitch = 0.7 }, { s = "squish", vol = 0.34, at = 0.04 } },
	},
	folk_splat = {
		gap = 0.2,
		jitter = 0.08,
		reach = 80,
		layers = { { s = "squish", vol = 0.36, pitch = 0.8 }, { s = "fall", vol = 0.2 } },
	},
	folk_hop = {
		gap = 0.1,
		jitter = 0.1,
		reach = 60,
		layers = {
			{ s = "squish", vol = 0.22, pitch = 1.3, cut = 0.3, fall = 0.1 },
			{ s = "pop", vol = 0.12, at = 0.03, pitch = 1.3 },
		},
	},
	folk_puff = {
		gap = 0.2,
		jitter = 0.08,
		reach = 70,
		layers = { { s = "whoosh", vol = 0.2, pitch = 1.1 }, { s = "pop", vol = 0.2, at = 0.05 } },
	},
	-- ------------------------------------------------------------ things in the paws
	take_blanket = {
		gap = 0.2,
		jitter = 0.07,
		layers = { { s = "blanket", vol = 0.23 }, { s = "cloth", vol = 0.095, at = 0.085, pitch = 0.78, low = 3900 } },
	},
	take_wet = {
		gap = 0.2,
		jitter = 0.07,
		layers = { { s = "blanket", vol = 0.2, pitch = 0.85 }, { s = "slosh", vol = 0.2, at = 0.06 } },
	},
	take_cocoa = {
		gap = 0.2,
		jitter = 0.05,
		layers = { { s = "cup", vol = 0.26 }, { s = "spoon", vol = 0.12, at = 0.1, cut = 0.5, fall = 0.1 } },
	},
	take_mop = { gap = 0.2, layers = { { s = "plank", vol = 0.22, pitch = 1.2 }, { s = "mop", vol = 0.2, at = 0.1 } } },
	take_broom = {
		gap = 0.2,
		layers = {
			{ s = "plank", vol = 0.24, pitch = 1.3 },
			{ s = "swing", vol = 0.12, at = 0.1, cut = 0.4, fall = 0.1 },
		},
	},
	take_extinguisher = {
		gap = 0.2,
		layers = { { s = "nozzle", vol = 0.26, pitch = 1.1 }, { s = "chain", vol = 0.1, at = 0.1 } },
	},
	take_alien = {
		gap = 0.2,
		layers = { { s = "squish", vol = 0.28, at = 0.06 }, { s = "chatter", vol = 0.24, pitch = 1.23 } },
	},
	take_kid = { gap = 0.2, layers = { { s = "blanket", vol = 0.2, pitch = 0.9 } } },
	take_bread = { gap = 0.2, layers = { { s = "paper", vol = 0.2 } } },
	take_candy = { gap = 0.2, jitter = 0.06, layers = { { s = "paper", vol = 0.16, pitch = 1.25 } } },
	take_plank = {
		gap = 0.2,
		layers = { { s = "plank", vol = 0.78, pitch = 0.9 }, { s = "thud", vol = 0.42, at = 0.03, pitch = 1.25 } },
	},
	take_cork = { gap = 0.2, layers = { { s = "pop", vol = 0.32, pitch = 1.2 } } },
	take_part = { gap = 0.2, layers = { { s = "chain", vol = 0.2 }, { s = "thud", vol = 0.2, at = 0.05 } } },
	take_can = {
		gap = 0.2,
		layers = { { s = "nozzle", vol = 0.26 }, { s = "slosh", vol = 0.2, at = 0.1, low = 1800 } },
	},
	put_back = {
		gap = 0.2,
		jitter = 0.06,
		layers = { { s = "thud", vol = 0.54, pitch = 1.1 }, { s = "cloth", vol = 0.35 } },
	},
	drink = {
		gap = 0.6,
		on = "cabin",
		jitter = 0.05,
		layers = { { s = "sip", vol = 0.2 }, { s = "sip", vol = 0.2, at = 0.9 } },
	},
	mug_fill = {
		gap = 1,
		jitter = 0.04,
		layers = { { s = "clack", vol = 0.2 }, { s = "pour", vol = 0.26, at = 0.12, fall = 0.4 } },
	},
	mug_full = {
		gap = 0.6,
		group = "sign",
		layers = { { s = "spoon", vol = 0.2, cut = 0.4, fall = 0.1 }, { s = "cup", vol = 0.12, at = 0.08 } },
	},
	mess_spill = {
		gap = 0.3,
		jitter = 0.06,
		layers = { { s = "splash", vol = 0.3 }, { s = "cup", vol = 0.2, at = 0.05, pitch = 0.8 } },
	},
	mess_clean = {
		gap = 0.4,
		jitter = 0.06,
		layers = { { s = "mop", vol = 0.3 }, { s = "slosh", vol = 0.14, at = 0.2 } },
	},
	blanket_off = {
		gap = 0.5,
		jitter = 0.06,
		layers = { { s = "blanket", vol = 0.2, pitch = 1.1 }, { s = "slosh", vol = 0.12, at = 0.2 } },
	},
	rack_hang = {
		gap = 0.3,
		jitter = 0.06,
		layers = {
			{ s = "rings", vol = 0.16 },
			{ s = "blanket", vol = 0.24, at = 0.05 },
			{ s = "drip", vol = 0.12, at = 0.5 },
		},
	},
	rack_dry = {
		gap = 1,
		group = "sign",
		layers = { { s = "cloth", vol = 0.14 }, { s = "pullchain", vol = 0.1, at = 0.06 } },
	},
	rack_aside = { gap = 0.3, jitter = 0.05, layers = { { s = "rings", vol = 0.3 } } },
	-- ------------------------------------------------------------ aliens
	alien_plop = {
		group = "big",
		gap = 0.4,
		jitter = 0.05,
		reach = 120,
		duck = 0.4,
		duckFor = 1.0,
		layers = {
			{ s = "pop", vol = 0.36, pitch = 0.68 },
			{ s = "squish", vol = 0.34, at = 0.05 },
			{ s = "chatter", vol = 0.29, at = 0.3, pitch = 1.2 },
		},
	},
	alien_hop = {
		gap = 0.1,
		jitter = 0.1,
		reach = 80,
		duck = 0.22,
		duckFor = 0.55,
		layers = {
			{ s = "dribble", vol = 0.21, pitch = 0.89 },
			{ s = "squish", vol = 0.29, pitch = 1.2, cut = 0.35, fall = 0.1 },
			{ s = "bench", vol = 0.22, at = 0.55, pitch = 1.3 },
		},
	},
	alien_squeak = {
		group = "sign",
		gap = 0.6,
		jitter = 0.08,
		reach = 90,
		duck = 0.32,
		duckFor = 0.65,
		layers = {
			{ s = "chatter", vol = 0.36, pitch = 1.45, low = 4200 },
			{ s = "squish", vol = 0.23, at = 0.11, pitch = 1.25, cut = 0.29 },
		},
	},
	alien_odd = {
		group = "sign",
		gap = 1,
		reach = 80,
		duck = 0.35,
		duckFor = 0.9,
		layers = { { s = "chatter", vol = 0.24, pitch = 0.8 }, { s = "windup", vol = 0.28, at = 0.1, pitch = 0.8 } },
	},
	alien_change = {
		group = "sign",
		gap = 0.4,
		reach = 90,
		duck = 0.45,
		duckFor = 1.1,
		layers = {
			{ s = "whoosh", vol = 0.26, pitch = 0.78 },
			{ s = "alienbuzz", vol = 0.28, at = 0.04, pitch = 1.05, cut = 0.55 },
			{ s = "pop", vol = 0.26, at = 0.18, pitch = 1.28 },
			{ s = "chatter", vol = 0.22, at = 0.26, pitch = 1.55, cut = 0.32 },
		},
	},
	alien_got = {
		group = "big",
		gap = 0.6,
		on = "cabin",
		duck = 0.55,
		duckFor = 1.2,
		layers = {
			{ s = "squish", vol = 0.34, pitch = 0.9, at = 0.06 },
			{ s = "alienbuzz", vol = 0.26, at = 0.02, pitch = 1.32, cut = 0.46 },
			{ s = "chatter", vol = 0.32, pitch = 0.88 },
		},
	},
	alien_box = {
		group = "big",
		gap = 0.6,
		duck = 0.45,
		duckFor = 1.2,
		layers = {
			{ s = "hasp", vol = 0.34, pitch = 0.88 },
			{ s = "hinge", vol = 0.32, at = 0.09 },
			{ s = "thud", vol = 0.42, pitch = 0.8, at = 0.34 },
			{ s = "chatter", vol = 0.3, at = 0.4, pitch = 1.3, low = 1400 },
		},
	},
	box_giggle = {
		group = "sign",
		gap = 1,
		reach = 60,
		layers = {
			{ s = "chatter", vol = 0.36, pitch = 1.4, low = 1500 },
			{ s = "chatter", vol = 0.3, at = 0.34, pitch = 1.15, low = 1500 },
			{ s = "lid", vol = 0.12, at = 0.6 },
		},
	},
	mischief_fight = {
		group = "sign",
		gap = 1,
		reach = 80,
		layers = {
			{ s = "pat", vol = 0.4 },
			{ s = "coo", vol = 0.36, at = 0.1, pitch = 0.8 },
			{ s = "pat", vol = 0.4, at = 0.24 },
			{ s = "coo", vol = 0.34, at = 0.36, pitch = 1.5 },
		},
	},
	mischief_bags = {
		group = "sign",
		gap = 1,
		reach = 80,
		layers = {
			{ s = "leather", vol = 0.3 },
			{ s = "whoosh", vol = 0.16, at = 0.12 },
			{ s = "leather", vol = 0.3, at = 0.3, pitch = 1.2 },
		},
	},
	mischief_window = { group = "sign", gap = 1, reach = 90, layers = { { s = "windowboom", vol = 0.5 } } },
	mischief_honk = {
		group = "sign",
		gap = 1,
		reach = 160,
		layers = {
			{ s = "horn", vol = 0.4, pitch = 1.2, cut = 0.4, fall = 0.1 },
			{ s = "horn", vol = 0.4, at = 0.5, pitch = 1.2, cut = 0.7, fall = 0.1 },
		},
	},
	mischief_spill = {
		group = "sign",
		gap = 1,
		reach = 80,
		layers = { { s = "cups", vol = 0.3 }, { s = "splash", vol = 0.31, at = 0.1 } },
	},
	-- ------------------------------------------------------------ jokes
	prank_foam = {
		gap = 0.5,
		reach = 80,
		layers = { { s = "foam", vol = 0.5 }, { s = "giggle", vol = 0.2, at = 0.7, pitch = 1.2 } },
	},
	prank_box = {
		gap = 0.5,
		reach = 80,
		layers = {
			{ s = "hinge", vol = 0.28, pitch = 1.3, cut = 0.37 },
			{ s = "thud", vol = 0.5, at = 0.26, pitch = 0.75 },
			{ s = "hasp", vol = 0.26, at = 0.3 },
			{ s = "giggle", vol = 0.24, at = 0.4, pitch = 1.25 },
		},
	},
	prank_hat = {
		gap = 0.5,
		layers = {
			{ s = "hat", vol = 0.26 },
			{ s = "pop", vol = 0.3, at = 0.1 },
			{ s = "giggle", vol = 0.16, at = 0.3, pitch = 1.3 },
		},
	},
	prank_sat = {
		gap = 0.6,
		on = "cabin",
		layers = {
			{ s = "fall", vol = 0.44, pitch = 0.9 },
			{ s = "bench", vol = 0.3, at = 0.05 },
			{ s = "giggle", vol = 0.18, at = 0.5, pitch = 1.25 },
		},
	},
	thief_take = {
		gap = 0.6,
		reach = 60,
		layers = { { s = "pullchain", vol = 0.2, cut = 0.2 }, { s = "zip", vol = 0.26, at = 0.25 } },
	},
	thief_back = { group = "sign", gap = 0.6, layers = { { s = "zip", vol = 0.26, pitch = 0.9 } } },
	thief_gone = {
		group = "sign",
		gap = 1,
		on = "cabin",
		layers = { { s = "zip", vol = 0.2 }, { s = "sigh", vol = 0.26, at = 0.3, pitch = 0.9 } },
	},
	-- ------------------------------------------------------------ courage
	me_scare = {
		on = "flat",
		group = "big",
		gap = 0.6,
		duck = 0.4,
		layers = {
			{ s = "gasp", vol = 0.13, pitch = 0.95, cut = 0.8, fall = 0.3 },
			{ s = "windowboom", vol = 0.088, pitch = 0.6 },
		},
	},
	crew_scare = {
		on = "cabin",
		gap = 0.6,
		layers = { { s = "gasp", vol = 0.18, pitch = 0.9, cut = 0.8, fall = 0.3 } },
	},
	curl = {
		on = "flat",
		group = "big",
		gap = 0.8,
		duck = 0.5,
		duckFor = 1.4,
		layers = {
			{ s = "zip", vol = 0.18, pitch = 0.8 },
			{ s = "fall", vol = 0.18, at = 0.2 },
			{ s = "blanket", vol = 0.115, at = 0.12 },
		},
	},
	getup = {
		on = "flat",
		group = "big",
		gap = 0.8,
		layers = { { s = "zip", vol = 0.36, pitch = 1.15 }, { s = "sigh", vol = 0.24, at = 0.15, pitch = 1 } },
	},
	brave_mug = { on = "flat", gap = 0.5, layers = { { s = "sigh", vol = 0.22, pitch = 1 } } },
	brave_kid = {
		on = "flat",
		gap = 0.5,
		layers = { { s = "purr", vol = 0.09, pitch = 1.25, low = 3200 }, { s = "coo", vol = 0.18 } },
	},
	brave_calm = { on = "flat", gap = 0.5, layers = { { s = "breath", vol = 0.18 } } },
	brave_box = { on = "flat", gap = 0.5, layers = { { s = "lid", vol = 0.18 } } },
	brave_song = { on = "flat", gap = 0.5, layers = { { s = "giggle", vol = 0.18 } } },
	-- the passengers answer with a cheer
	song = {
		on = "cabin",
		group = "big",
		gap = 3,
		layers = {
			{ s = "chorus", vol = 0.16, pitch = 1.1 },
			{ s = "chorus", vol = 0.16, at = 2.2, pitch = 1.32 },
			{ s = "baby", vol = 0.12, at = 1.1, pitch = 1.3 },
		},
	},
	-- ------------------------------------------------------------ dangers
	danger_hitchhiker = {
		group = "sign",
		gap = 3,
		reach = 200,
		layers = { { s = "sheetwind", vol = 0.3, pitch = 0.6 }, { s = "deskbell", vol = 0.22, at = 0.3, pitch = 0.5 } },
	},
	danger_tapper = {
		group = "sign",
		gap = 0.5,
		reach = 90,
		jitter = 0.03,
		layers = {
			{ s = "glasstap", vol = 0.5 },
			{ s = "glasstap", vol = 0.46, at = 0.34 },
			{ s = "glasstap", vol = 0.5, at = 0.5 },
		},
	},
	danger_fire = {
		group = "sign",
		gap = 2,
		reach = 90,
		layers = {
			{ s = "match", vol = 0.285, pitch = 0.6, low = 2800 },
			{ s = "ticks", vol = 0.26, at = 0.4, low = 2800 },
		},
	},
	danger_right = { on = "cabin", group = "sign", gap = 1, layers = { { s = "sigh", vol = 0.22, pitch = 1.1 } } },
	danger_wrong = {
		on = "cabin",
		group = "big",
		gap = 1,
		duck = 0.5,
		duckFor = 1.2,
		layers = {
			{ s = "windowboom", vol = 0.6, pitch = 0.65 },
			{ s = "gasp", vol = 0.3, at = 0.1, pitch = 1.2 },
			{ s = "cups", vol = 0.2, at = 0.1 },
		},
	},
	danger_friend = {
		group = "sign",
		gap = 1,
		reach = 120,
		layers = {
			{ s = "breath", vol = 0.095, pitch = 0.83, cut = 0.45, low = 2100 },
			{ s = "coo", vol = 0.26, pitch = 0.6 },
		},
	},
	danger_kind = {
		group = "sign",
		gap = 1,
		reach = 90,
		layers = {
			{ s = "purr", vol = 0.11, pitch = 0.87, cut = 0.45, low = 1900 },
			{ s = "coo", vol = 0.26, pitch = 0.65 },
		},
	},
	-- ------------------------------------------------------------ the storm
	thunder_far = {
		on = "out",
		group = "big",
		gap = 1.5,
		reach = 400,
		jitter = 0.08,
		layers = { { s = "boom", vol = 0.36, low = 700 } },
	},
	thunder_near = {
		on = "out",
		group = "big",
		gap = 1.5,
		reach = 400,
		jitter = 0.08,
		layers = { { s = "thunder", vol = 0.5, fall = 0.8 } },
	},
	siren = {
		on = "out",
		group = "big",
		gap = 10,
		reach = 500,
		layers = {
			{ s = "warning", vol = 0.13, pitch = 0.72, low = 1650, fall = 0.38 },
			{ s = "siren", vol = 0.32, rise = 0.5, fall = 2.5, low = 2200 },
		},
	},
	bridge_in = {
		on = "cabin",
		group = "big",
		gap = 3,
		duck = 0.85,
		duckFor = 1.6,
		layers = {
			{ s = "whoosh", vol = 0.5, pitch = 0.45 },
			{ s = "windowboom", vol = 0.3, at = 0.05, pitch = 0.7 },
			{ s = "drip", vol = 0.2, at = 1 },
			{ s = "drip", vol = 0.2, at = 2.6 },
		},
	},
	all_breathe = {
		on = "cabin",
		group = "sign",
		gap = 3,
		layers = { { s = "sigh", vol = 0.26, pitch = 0.9 }, { s = "sigh", vol = 0.16, at = 0.35, pitch = 1.5 } },
	},
	storm_hit = {
		on = "cabin",
		group = "big",
		gap = 2,
		layers = {
			{ s = "thunder", vol = 0.42, fall = 0.8 },
			{ s = "windowboom", vol = 0.32, at = 0.05, pitch = 0.6 },
			{ s = "windowshake", vol = 0.5, at = 0.12 },
			{ s = "gasp", vol = 0.3, at = 0.3, pitch = 1.2 },
		},
	},
	storm_hand = {
		group = "sign",
		gap = 0.12,
		jitter = 0.1,
		reach = 60,
		tire = 0.55,
		layers = {
			{ s = "pane", vol = 0.3, pitch = 0.9, cut = 0.5, fall = 0.2 },
			{ s = "squish", vol = 0.12, at = 0.03, pitch = 0.7 },
		},
	},
	storm_letgo = {
		group = "sign",
		gap = 0.12,
		jitter = 0.1,
		reach = 60,
		layers = {
			{ s = "pane", vol = 0.12, pitch = 0.94, cut = 0.3 },
			{ s = "rubber", vol = 0.25, pitch = 1.5, cut = 0.5, fall = 0.15 },
			{ s = "pop", vol = 0.26, at = 0.4, pitch = 0.8 },
		},
	},
	storm_free = {
		on = "cabin",
		group = "big",
		gap = 3,
		layers = {
			{ s = "whoosh", vol = 0.5, pitch = 0.5 },
			{ s = "airbrake", vol = 0.3, at = 0.1 },
			{ s = "chorus", vol = 0.26, at = 0.45, pitch = 1.2 },
		},
	},
	-- the bus lifts away and the wind falls back
	storm_carry = {
		on = "cabin",
		group = "big",
		gap = 5,
		duck = 0.5,
		duckFor = 5,
		layers = { { s = "whoosh", vol = 0.5, pitch = 0.4 }, { s = "giggle", vol = 0.16, at = 1.4, pitch = 1.2 } },
	},
	over = { on = "flat", gap = 2, layers = { { s = "paper", vol = 0.2 } } },
	-- ------------------------------------------------------------ gas station
	station_in = {
		gap = 1,
		reach = 90,
		layers = {
			{ s = "pumpbell", vol = 0.4 },
			{ s = "zap", vol = 0.11, at = 0.19, low = 3600 },
			{ s = "pumpbell", vol = 0.32, at = 0.36 },
		},
	},
	station_out = { on = "cabin", gap = 1, layers = { { s = "pumpbell", vol = 0.26, pitch = 0.94 } } },
	nozzle_in = {
		gap = 0.4,
		jitter = 0.04,
		layers = { { s = "nozzle", vol = 0.44 }, { s = "slosh", vol = 0.14, at = 0.4, low = 1500 } },
	},
	nozzle_out = { gap = 0.4, jitter = 0.04, layers = { { s = "nozzle", vol = 0.4, pitch = 1.1 } } },
	tank_full = {
		group = "sign",
		gap = 1,
		reach = 90,
		layers = { { s = "pumpbell", vol = 0.46, pitch = 1.12 }, { s = "clack", vol = 0.3, at = 0.05 } },
	},
	station_spill = {
		group = "sign",
		gap = 1,
		reach = 90,
		layers = { { s = "splashbig", vol = 0.36, pitch = 1.1 }, { s = "gasp", vol = 0.2, at = 0.2, pitch = 1.2 } },
	},
	knock = { gap = 0.5, reach = 80, jitter = 0.04, layers = { { s = "knock", vol = 0.44 } } },
	-- ------------------------------------------------------------ Lou's
	lou_in = {
		on = "cabin",
		group = "big",
		gap = 3,
		layers = { { s = "airbrake", vol = 0.36 }, { s = "bench", vol = 0.2, at = 0.5, pitch = 0.75 } },
	},
	coffee = {
		on = "cabin",
		gap = 3,
		layers = {
			{ s = "clack", vol = 0.2 },
			{ s = "pour", vol = 0.26, at = 0.15, fall = 0.4 },
			{ s = "cup", vol = 0.2, at = 1.7 },
			{ s = "spoon", vol = 0.16, at = 2 },
		},
	},
	kettle_ready = {
		group = "sign",
		on = "out",
		gap = 3,
		layers = { { s = "steam", vol = 0.26, rise = 0.5, fall = 0.7 } },
	},
	radio_crackle = {
		on = "cabin",
		group = "sign",
		gap = 0.6,
		layers = { { s = "static", vol = 0.2 }, { s = "static", vol = 0.14, at = 0.4, pitch = 1.2 } },
	},
	gate_knock = { group = "sign", gap = 1, reach = 90, layers = { { s = "knock", vol = 0.46, pitch = 0.75 } } },
	shop_buy = {
		on = "flat",
		gap = 0.3,
		layers = { { s = "coin", vol = 0.26 }, { s = "register", vol = 0.26, at = 0.12, fall = 0.4 } },
	},
	shop_on = {
		on = "cabin",
		gap = 0.4,
		group = "big",
		layers = { { s = "ratchet", vol = 0.3 }, { s = "thud", vol = 0.4, at = 0.35 } },
	},
	clock_tick = { on = "flat", gap = 0.2, layers = { { s = "relay", vol = 0.23, pitch = 1.5 } } },
	ticket = {
		on = "flat",
		gap = 1,
		layers = {
			{ s = "swing", vol = 0.2, pitch = 0.8 },
			{ s = "chain", vol = 0.12, at = 0.3 },
			{ s = "clack", vol = 0.2, at = 0.5 },
		},
	},
	marge_glass = {
		group = "sign",
		gap = 0.5,
		reach = 120,
		layers = { { s = "glasstap", vol = 0.4 }, { s = "glasstap", vol = 0.36, at = 0.18 } },
	},
	marge_cord = {
		gap = 0.5,
		reach = 100,
		layers = { { s = "pullchain", vol = 0.26 }, { s = "relay", vol = 0.26, at = 0.4 } },
	},
	-- ------------------------------------------------------------ the boss, Benno
	boss_on = {
		group = "sign",
		gap = 2,
		reach = 70,
		layers = {
			{ s = "plank", vol = 0.26, pitch = 0.7 },
			{ s = "plank", vol = 0.26, at = 0.5, pitch = 0.66 },
			{ s = "leather", vol = 0.16, at = 0.8 },
			{ s = "clack", vol = 0.2, at = 1.1 },
		},
	},
	boss_tick = {
		group = "sign",
		gap = 0.4,
		reach = 60,
		layers = { { s = "crayon", vol = 0.3, pitch = 1.3 }, { s = "cup", vol = 0.14, at = 0.14 } },
	},
	boss_cross = {
		group = "sign",
		gap = 0.4,
		reach = 60,
		layers = { { s = "crayon", vol = 0.3, pitch = 0.9 }, { s = "crayon", vol = 0.3, at = 0.16, pitch = 0.85 } },
	},
	trainee_helps = {
		gap = 1,
		reach = 60,
		layers = {
			{ s = "clack", vol = 0.26, pitch = 0.85 },
			{ s = "splash", vol = 0.2, at = 0.2 },
			{ s = "chatter", vol = 0.16, at = 0.6 },
		},
	},
	-- ------------------------------------------------------------ who speaks. Marge comes out of the radio: a click, her voice, a click
	say_mrg = {
		on = "cabin",
		group = "sign",
		gap = 0.8,
		duck = 0.45,
		duckFor = 2.6,
		layers = {
			{ s = "static", vol = 0.077, low = 2800 },
			{ s = "coo", vol = 0.07, at = 0.3, pitch = 0.5, high = 420, low = 2400 },
			{ s = "coo", vol = 0.07, at = 0.52, pitch = 0.56, high = 420, low = 2400 },
			{ s = "coo", vol = 0.063, at = 0.8, pitch = 0.47, high = 420, low = 2400 },
			{ s = "static", vol = 0.042, at = 1.3, pitch = 1.3, low = 2800 },
		},
	},
	say_lou = {
		on = "cabin",
		gap = 0.8,
		duck = 0.25,
		duckFor = 1.6,
		layers = {
			{ s = "breathy", vol = 0.095, pitch = 0.93, cut = 0.37, fall = 0.15, low = 1800 },
			{ s = "coo", vol = 0.24, pitch = 0.42 },
			{ s = "coo", vol = 0.22, at = 0.26, pitch = 0.38 },
		},
	},
	say_box = { on = "cabin", gap = 0.8, layers = { { s = "chatter", vol = 0.26, pitch = 1.2, low = 1500 } } },
	-- ------------------------------------------------------------ water
	water_ford = {
		on = "out",
		gap = 2,
		reach = 120,
		layers = {
			{ s = "splashbig", vol = 0.5, pitch = 0.7 },
			{ s = "splashbig", vol = 0.4, at = 0.35, pitch = 0.85 },
		},
	},
	water_float = {
		on = "out",
		gap = 0.1,
		jitter = 0.08,
		reach = 90,
		layers = {
			{ s = "slosh", vol = 0.18, pitch = 1.13, cut = 0.47, low = 2600 },
			{ s = "bubbles", vol = 0.24, at = 0.08, pitch = 0.9 },
			{ s = "rubber", vol = 0.25, pitch = 1.1, cut = 0.6, fall = 0.15 },
			{ s = "pop", vol = 0.2, at = 0.5, pitch = 0.9 },
		},
	},
	water_lap = {
		on = "out",
		gap = 0.6,
		jitter = 0.12,
		reach = 90,
		layers = {
			{ s = "slosh", vol = 0.22, pitch = 0.8, low = 3000 },
			{ s = "bubbles", vol = 0.12, at = 0.12, pitch = 1.05 },
		},
	},
	bowl_fill = {
		on = "cabin",
		gap = 0.6,
		jitter = 0.12,
		layers = {
			{ s = "slosh", vol = 0.22, pitch = 0.8, low = 3000 },
			{ s = "bubbles", vol = 0.12, at = 0.12, pitch = 1.05 },
		},
	},
	water_puddle = {
		on = "out",
		gap = 0.6,
		jitter = 0.1,
		reach = 90,
		tire = 0.6,
		layers = { { s = "splashbig", vol = 0.09, pitch = 1.05 }, { s = "puddle", vol = 0.06 } },
	},
	-- ------------------------------------------------------------ places
	places_bolt = { gap = 0.2, jitter = 0.08, reach = 80, layers = { { s = "ratchet", vol = 0.3 } } },
	places_chalk = { gap = 0.2, jitter = 0.08, layers = { { s = "crayon", vol = 0.2 } } },
	places_cord = { gap = 0.4, layers = { { s = "pullchain", vol = 0.24 } } },
	places_door_open = {
		gap = 0.3,
		jitter = 0.05,
		reach = 90,
		layers = { { s = "clack", vol = 0.2 }, { s = "creak", vol = 0.3, at = 0.08, pitch = 0.9 } },
	},
	places_door_shut = {
		gap = 0.3,
		jitter = 0.05,
		reach = 90,
		layers = { { s = "creak", vol = 0.2, pitch = 1.1 }, { s = "thud", vol = 0.4, at = 0.3 } },
	},
	places_gate_open = {
		group = "big",
		gap = 2,
		reach = 160,
		layers = {
			{ s = "chain", vol = 0.4, pitch = 0.8 },
			{ s = "bough", vol = 0.3, at = 0.05, pitch = 0.6 },
			{ s = "halldoor", vol = 0.3, at = 0.1, cut = 2, fall = 0.6, pitch = 1.1 },
			{ s = "bang", vol = 0.3, at = 1.1 },
		},
	},
	places_gate_shut = {
		gap = 2,
		reach = 160,
		layers = { { s = "bough", vol = 0.3, pitch = 0.6 }, { s = "bang", vol = 0.4, at = 0.7 } },
	},
	places_glass_tap = {
		group = "sign",
		gap = 0.5,
		reach = 120,
		layers = {
			{ s = "glasstap", vol = 0.44 },
			{ s = "glasstap", vol = 0.4, at = 0.17 },
			{ s = "glasstap", vol = 0.44, at = 0.34 },
		},
	},
	places_hatch_chain = {
		gap = 1,
		reach = 140,
		layers = {
			{ s = "chain", vol = 0.4 },
			{ s = "chain", vol = 0.4, at = 0.22, pitch = 0.9 },
			{ s = "ratchet", vol = 0.2, at = 0.1, pitch = 0.7 },
		},
	},
	places_hatch_thud = {
		group = "big",
		gap = 1,
		reach = 160,
		layers = { { s = "bang", vol = 0.39, pitch = 0.8 }, { s = "thud", vol = 0.29, pitch = 0.6 } },
	},
	places_huh = {
		gap = 1,
		reach = 70,
		layers = {
			{ s = "breathy", vol = 0.12, pitch = 0.95, low = 1900, cut = 0.5, fall = 0.16 },
			{ s = "coo", vol = 0.3, pitch = 0.4 },
		},
	},
	places_kettle = {
		group = "sign",
		gap = 3,
		reach = 110,
		layers = { { s = "steam", vol = 0.3, rise = 0.5, fall = 0.7 } },
	},
	places_part_lift = {
		gap = 0.3,
		reach = 80,
		layers = { { s = "chain", vol = 0.24 }, { s = "creak", vol = 0.16, at = 0.1 } },
	},
	places_part_on = {
		gap = 0.4,
		reach = 80,
		layers = { { s = "thud", vol = 0.44 }, { s = "ratchet", vol = 0.2, at = 0.15 } },
	},
	places_crane_on = {
		gap = 0.5,
		reach = 90,
		layers = { { s = "relay", vol = 0.3 }, { s = "ratchet", vol = 0.3, at = 0.1, pitch = 0.6 } },
	},
	places_crane_off = {
		gap = 0.5,
		reach = 90,
		layers = { { s = "ratchet", vol = 0.26, pitch = 0.7 }, { s = "thud", vol = 0.2, at = 0.4 } },
	},
	places_school_bell = {
		group = "sign",
		gap = 4,
		reach = 220,
		layers = { { s = "handbell", vol = 0.34, fall = 0.8 } },
	},
	-- Foreshadow with material sounds, keeping the big impacts for the wave.
	trouble_saw_a = {
		gap = 0.21,
		reach = 90,
		jitter = 0.05,
		layers = { { s = "saw", vol = 0.34, cut = 0.45 }, { s = "creak", vol = 0.09, low = 1600 } },
	},
	trouble_saw_b = {
		gap = 0.21,
		reach = 90,
		jitter = 0.05,
		layers = { { s = "saw", vol = 0.28, pitch = 0.87, cut = 0.42 }, { s = "crackwood", vol = 0.08, at = 0.18 } },
	},
	trouble_tree_roll = {
		gap = 1,
		reach = 145,
		layers = {
			{ s = "crackwood", vol = 0.48, pitch = 0.73 },
			{ s = "bough", vol = 0.38, at = 0.12 },
			{ s = "giant", vol = 0.36, at = 0.65, low = 900 },
		},
	},
	trouble_plank_up = {
		reach = 68,
		gap = 0.25,
		layers = { { s = "plank", vol = 0.32 }, { s = "creak", vol = 0.13, pitch = 1.24 } },
	},
	trouble_plank_down = {
		reach = 85,
		gap = 0.25,
		layers = { { s = "plank", vol = 0.4, pitch = 0.77 }, { s = "puddle", vol = 0.24, at = 0.04 } },
	},
	trouble_bubble = {
		reach = 66,
		gap = 0.35,
		jitter = 0.18,
		layers = { { s = "pop", vol = 0.22, pitch = 0.63 }, { s = "squish", vol = 0.09, cut = 0.26 } },
	},
	danger_hitch_hum = {
		group = "sign",
		gap = 3,
		reach = 110,
		duck = 0.55,
		duckFor = 2,
		layers = {
			{ s = "static", vol = 0.28 },
			{ s = "growl", vol = 0.25, pitch = 0.66, low = 480, fall = 0.6 },
			{ s = "static", vol = 0.14, at = 1.5, pitch = 0.8 },
		},
	},
	danger_hitch_step = {
		reach = 115,
		layers = { { s = "puddle", vol = 0.34, pitch = 0.69 }, { s = "giant", vol = 0.28, low = 520 } },
	},
	danger_hitch_roof = {
		group = "sign",
		reach = 130,
		layers = {
			{ s = "windowboom", vol = 0.48 },
			{ s = "windowshake", vol = 0.34, at = 0.1 },
			{ s = "foot", vol = 0.36, pitch = 0.63, at = 0.35 },
		},
	},
	danger_knock = {
		group = "sign",
		gap = 0.1,
		reach = 100,
		layers = {
			{ s = "glasstap", vol = 0.37, pitch = 0.87 },
			{ s = "knock", vol = 0.23, cut = 0.22, low = 1650 },
			{ s = "pane", vol = 0.15, at = 0.018, pitch = 0.67, cut = 0.32 },
		},
	},
	danger_tapper_oh = {
		reach = 94,
		layers = {
			{ s = "breath", vol = 0.16, cut = 0.39, low = 2400 },
			{ s = "coo", vol = 0.34, pitch = 0.69, low = 2000 },
			{ s = "cloth", vol = 0.22, at = 0.19 },
		},
	},
	danger_tapper_in = {
		reach = 105,
		layers = {
			{ s = "pane", vol = 0.4 },
			{ s = "whoosh", vol = 0.38, pitch = 0.55 },
			{ s = "gasp", vol = 0.23, at = 0.14 },
		},
	},
	danger_fire_hiss = {
		group = "sign",
		duck = 0.42,
		duckFor = 1.8,
		reach = 110,
		layers = {
			{ s = "pressure", vol = 0.25, pitch = 0.91, fall = 0.45, low = 2400 },
			{ s = "relay", vol = 0.2, low = 2600 },
		},
	},
	danger_fire_foam = {
		reach = 96,
		layers = { { s = "foam", vol = 0.4 }, { s = "pressure", vol = 0.25, pitch = 1.14, at = 0.2, fall = 0.8 } },
	},
	danger_fire_breath = {
		gap = 0.6,
		reach = 80,
		layers = { { s = "whoosh", vol = 0.18, pitch = 0.54 }, { s = "crackwood", vol = 0.12, at = 0.18 } },
	},
	danger_fire_pop = {
		gap = 0.22,
		reach = 80,
		jitter = 0.16,
		layers = { { s = "crackwood", vol = 0.18, pitch = 1.42, low = 3200 } },
	},
	danger_marshmallow = {
		reach = 72,
		layers = { { s = "pop", vol = 0.29 }, { s = "squish", vol = 0.13, pitch = 1.3, cut = 0.29 } },
	},
	storm_closes = {
		group = "big",
		gap = 3,
		duck = 0.45,
		duckFor = 1.4,
		layers = { { s = "boom", vol = 0.35, low = 730, fall = 0.7 }, { s = "windowshake", vol = 0.23, at = 0.27 } },
	},
	storm_tears = {
		group = "big",
		gap = 2,
		duck = 0.45,
		duckFor = 1.2,
		layers = { { s = "sheetwind", vol = 0.31, pitch = 0.64 }, { s = "tear", vol = 0.2, pitch = 0.45 } },
	},
	storm_flash = { reach = 450, gap = 1.2, layers = { { s = "crackwood", vol = 0.32, pitch = 0.67, high = 550 } } },
	storm_caught_kid = {
		group = "sign",
		reach = 95,
		duck = 0.45,
		duckFor = 1.0,
		layers = {
			{ s = "cloth", vol = 0.29 },
			{ s = "splash", vol = 0.21, at = 0.06 },
			{ s = "gasp", vol = 0.25, pitch = 1.22, at = 0.12 },
		},
	},
	storm_thunder = {
		on = "out",
		group = "big",
		gap = 1.5,
		reach = 400,
		jitter = 0.08,
		layers = {
			{ s = "crackwood", vol = 0.34, at = 0.01, pitch = 0.78, high = 600 },
			{ s = "thunder", vol = 0.48, pitch = 0.92, fall = 0.8 },
			{ s = "windowshake", vol = 0.38, at = 0.18, pitch = 0.88 },
		},
	},
	danger_hitch_seen = {
		group = "sign",
		gap = 2.5,
		reach = 180,
		duck = 0.5,
		duckFor = 1.2,
		layers = {
			{ s = "warning", vol = 0.22, pitch = 0.55, low = 1100, cut = 0.5 },
			{ s = "windowshake", vol = 0.26, at = 0.08, cut = 0.42 },
			{ s = "static", vol = 0.2, at = 0.24, cut = 0.3 },
		},
	},
	danger_hitch_again = {
		group = "sign",
		gap = 2.5,
		reach = 130,
		duck = 0.55,
		duckFor = 1.8,
		layers = {
			{ s = "static", vol = 0.26, pitch = 1.32 },
			{ s = "alienbuzz", vol = 0.24, at = 0.08, pitch = 0.72, low = 1800, cut = 0.52 },
			{ s = "growl", vol = 0.28, at = 0.28, pitch = 0.82, low = 620 },
			{ s = "static", vol = 0.18, at = 0.9, pitch = 1.15 },
		},
	},
	danger_otherbus = {
		group = "sign",
		gap = 3,
		reach = 220,
		duck = 0.45,
		duckFor = 1.4,
		layers = {
			{ s = "oldhorn", vol = 0.28, pitch = 0.62, low = 1300 },
			{ s = "airbrake", vol = 0.22, at = 0.42, pitch = 0.75, low = 2400 },
		},
	},
	danger_substitute = {
		group = "sign",
		gap = 3,
		reach = 160,
		duck = 0.45,
		duckFor = 1.3,
		layers = {
			{ s = "turnkey", vol = 0.24, pitch = 0.72 },
			{ s = "doorclunk", vol = 0.34, at = 0.14, pitch = 0.68 },
			{ s = "chatter", vol = 0.22, at = 0.36, pitch = 1.15, low = 1200 },
		},
	},
	-- one stroke over the wet glass and back
	wipers = {
		on = "cabin",
		gap = 0.4,
		layers = { { s = "wiper", vol = 0.2, fall = 0.1 }, { s = "cloth", vol = 0.05, at = 0.5, pitch = 1.3 } },
	},
	danger_boots = {
		group = "sign",
		gap = 0.6,
		reach = 110,
		duck = 0.42,
		duckFor = 0.9,
		layers = {
			{ s = "foot", vol = 0.34, pitch = 0.58, low = 650 },
			{ s = "puddle", vol = 0.22, at = 0.05, pitch = 0.72 },
			{ s = "foot", vol = 0.36, at = 0.44, pitch = 0.54, low = 650 },
			{ s = "creak", vol = 0.2, at = 0.48, pitch = 0.7 },
		},
	},
	danger_tapper_sneeze = {
		group = "sign",
		gap = 0.8,
		reach = 95,
		duck = 0.4,
		duckFor = 0.9,
		layers = {
			{ s = "sneeze", vol = 0.28, pitch = 0.78, low = 3400 },
			{ s = "pane", vol = 0.18, at = 0.12, cut = 0.28, pitch = 0.85 },
			{ s = "sniff", vol = 0.16, at = 0.72, pitch = 0.85 },
		},
	},
	danger_fire_on = {
		group = "sign",
		gap = 1.5,
		reach = 110,
		duck = 0.48,
		duckFor = 1.1,
		layers = {
			{ s = "match", vol = 0.34, pitch = 0.92 },
			{ s = "whoosh", vol = 0.28, at = 0.08, pitch = 0.68 },
			{ s = "crackwood", vol = 0.26, at = 0.14, pitch = 1.2 },
		},
	},
	lamps_fail = {
		group = "sign",
		reach = 90,
		layers = { { s = "breaker", vol = 0.37 }, { s = "relay", vol = 0.22, pitch = 0.73, at = 0.09 } },
	},
	kid_yawn = {
		group = "folk",
		gap = 1.8,
		layers = {
			{ s = "breath", vol = 0.13 },
			{ s = "breathy", vol = 0.13, pitch = 1.51, at = 0.14, low = 1900 },
			{ s = "sigh", vol = 0.09, pitch = 1.33, at = 0.53, low = 2200 },
		},
	},
	kid_sniff = {
		group = "folk",
		gap = 2,
		jitter = 0.055,
		layers = { { s = "sniff", vol = 0.17, pitch = 1.14, low = 4100 }, { s = "cloth", vol = 0.06, at = 0.12 } },
	},
	kid_shiver = {
		group = "folk",
		gap = 1,
		layers = { { s = "breath", vol = 0.14, pitch = 1.31 }, { s = "cloth", vol = 0.12, at = 0.14 } },
	},
	kid_squabble = {
		group = "folk",
		gap = 2,
		layers = {
			{ s = "cloth", vol = 0.13, pitch = 1.14, cut = 0.28 },
			{ s = "coo", vol = 0.15, pitch = 1.12 },
			{ s = "baby", vol = 0.15, at = 0.26 },
		},
	},
	kid_whimper = {
		group = "folk",
		layers = {
			{ s = "coo", vol = 0.14, pitch = 0.83, low = 2050 },
			{ s = "snivel", vol = 0.11, pitch = 1.09, low = 2150 },
		},
	},
	kid_ask = {
		group = "folk",
		layers = {
			{ s = "breath", vol = 0.088, pitch = 1.17, cut = 0.19, fall = 0.07 },
			{ s = "coo", vol = 0.16, pitch = 1.2 },
		},
	},
	say_boss = {
		group = "folk",
		gap = 0.8,
		layers = {
			{ s = "paper", vol = 0.083, pitch = 0.86, cut = 0.29 },
			{ s = "coo", vol = 0.24, pitch = 0.58 },
			{ s = "crayon", vol = 0.13, at = 0.21 },
		},
	},
	low_phone = {
		gap = 5,
		layers = { { s = "telephone", vol = 0.23, low = 3400 }, { s = "telephone", vol = 0.19, at = 1.67, low = 2850 } },
	},
	low_pickup = { gap = 3, layers = { { s = "clack", vol = 0.13 }, { s = "static", vol = 0.08, cut = 0.16 } } },
	low_swing = { gap = 2, layers = { { s = "swing", vol = 0.13, pitch = 0.88 } } },
}

-- names with the same sound
local SAME: { [string]: string } = {
	lamps_back = "lamp_on",
	take_bag = "take_blanket",
	take_rag = "take_blanket",
	take_nozzle = "nozzle_in",
	take_water = "take_can",
	say_k = "kid_ask",
	say_f = "kid_ask",
	say_a = "say_box",
	take_medicine = "take_can",
	say_mch = "say_lou",
	say_rad = "say_mrg",
	say_brk = "say_mrg",
	say_cpy = "say_mrg",
	say_bolt = "say_mrg",
	say_badge = "say_mrg",
	say_roof = "say_mrg",
	say_qui = "say_mrg",
	say_frz = "kid_shiver",
	say_fam = "kid_murmur",
	say_slp = "kid_hum",
	say_acc = "folk_giggle",
	say_aft = "say_lou",
	say_hnd = "say_lou",
	low_hat = "prank_hat",
	low_curtain = "curtain",
	low_lamp = "lamp_on",
	low_arch = "bus_dip",
	lamp_relit = "lamp_on",
	say_dng = "say_mrg",
	take_lamp = "lamp_on",

	break_jack = "ratchet",
	thief_open = "thief_back",
}
for name, same in SAME do
	Bus[name] = Bus[same]
end
Bus.bus_horn.place = FRONT
Bus.siren.place = Vector3.new(-40, 30, 70)
Bus.kid_home.place = Vector3.new(28, 2.5, -16)

Bus.storm_free.duck, Bus.storm_free.duckFor = 1, 1.1
for name, recipe in Bus do
	if string.sub(name, 1, 7) == "danger_" and not recipe.duck then
		-- Some danger cues share an ordinary action. Only duck when it is a warning.
		local warning = table.clone(recipe)
		warning.duck, warning.duckFor = 0.42, 0.75
		Places[name] = warning
	else
		Places[name] = recipe
	end
end

return Places
