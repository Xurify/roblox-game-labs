--!strict
--[[ Recipes: what you hear, and what it is made of. Loudness 1 = as loud as the door slamming, 0.1 = a step.

The ladder (nothing may be louder than the thing you must hear):
  beds and engine 0.05 to 0.2   steps 0.13   things in the hand 0.2 to 0.4   signs (somebody moved, a cup rings) 0.4 to 0.5
  what a passenger wants 0.3   signs on the screen 0.15 to 0.4   door, brake, bell 0.5   big moments 0.6 to 0.8
`python lab/sound_hear.py the-bus-game ladder` works out what really comes out, passengers included.

`once`: several names that mean the same moment. Only the first one is heard, so two scripts may both ask for it. ]]
local Kit = require(script.Parent.Parent.SoundKit)
local Places = require(script.Parent.Places)
type Recipe = Kit.Recipe

local FRONT = Vector3.new(0, 0.5, -26) -- outside, in front of the radiator
local AHEAD = Vector3.new(0, 5, -44)

local Recipes: { [string]: Recipe } = {
	-- ------------------------------------------------------------ the bus
	engine_start = {
		on = "cabin",
		once = "start",
		gap = 2,
		layers = {
			{ s = "turnkey", vol = 0.16, pitch = 0.91 },
			{ s = "ignition", vol = 0.39, at = 0.14, pitch = 0.88, fall = 0.45 },
			{ s = "catch", vol = 0.17, at = 0.27, pitch = 0.94, low = 1600, fall = 0.55 },
		},
	},
	engine_cough = {
		on = "cabin",
		once = "start",
		gap = 2,
		layers = { { s = "cough", vol = 0.34 }, { s = "catch", vol = 0.42, at = 1.15 } },
	},
	engine_off = {
		on = "cabin",
		gap = 3,
		layers = { { s = "cough", vol = 0.26, pitch = 0.62, fall = 0.5 }, { s = "keys", vol = 0.12, at = 0.7 } },
	},
	engine = {
		on = "cabin",
		gap = 2,
		layers = {
			{ s = "lever", vol = 0.3, pitch = 0.85, low = 5000 },
			{ s = "airbrake", vol = 0.3, at = 0.2, low = 4500, cut = 0.6, fall = 0.2 },
		},
	},
	gear = {
		on = "cabin",
		gap = 0.5,
		jitter = 0.05,
		layers = {
			{ s = "gearshift", vol = 0.18, pitch = 0.9, low = 4600 },
			{ s = "lever", vol = 0.10, pitch = 0.71, low = 1700, at = 0.095 },
		},
	},
	brake = {
		on = "cabin",
		once = "brake",
		gap = 4,
		layers = { { s = "airbrake", vol = 0.42, low = 6500 }, { s = "brakesqueak", vol = 0.12, low = 5000 } },
	},
	-- cord pulled: hard, everything slides forward
	cord_brake = {
		on = "cabin",
		once = "brake",
		gap = 3,
		layers = {
			{ s = "brakesqueak", vol = 0.2, low = 6000 },
			{ s = "airbrake", vol = 0.45, at = 0.12, low = 7000 },
			{ s = "windowshake", vol = 0.26, at = 0.2 },
			{ s = "bench", vol = 0.2, at = 0.35, pitch = 0.9 },
		},
	},
	-- the last seconds before a place: iron on iron, everything leans forward. No air yet, that comes when it stands
	arrive_brake = {
		on = "cabin",
		once = "brake",
		gap = 5,
		layers = {
			{ s = "brakesqueak", vol = 0.14, pitch = 0.90, low = 4800 },
			{ s = "bench", vol = 0.12, at = 0.5, pitch = 0.9 },
			{ s = "brakesqueak", vol = 0.15, at = 1.35, pitch = 0.94, low = 5000 },
			{ s = "windowshake", vol = 0.16, at = 1.7 },
		},
	},
	-- it stands: the bus lets go of its air and sinks back
	hiss = {
		on = "cabin",
		once = "hiss",
		gap = 3,
		layers = {
			{ s = "airbrake", vol = 0.4, low = 7000, fall = 0.25 },
			{ s = "bench", vol = 0.13, at = 0.45, pitch = 0.82 },
		},
	},
	clink = {
		on = "cabin",
		gap = 1.2,
		jitter = 0.05,
		layers = { { s = "cups", vol = 0.17, cut = 0.8, fall = 0.3 }, { s = "cup", vol = 0.1, at = 0.45 } },
	},
	arrive_silence = {
		on = "cabin",
		group = "sign",
		gap = 3,
		duck = 0.92,
		duckFor = 1.1,
		layers = {
			{ s = "relay", vol = 0.16, pitch = 1.58 },
			{ s = "relay", vol = 0.12, at = 0.37, pitch = 1.72 },
		},
	},
	dooropen = {
		once = "dooropen",
		gap = 0.8,
		reach = 90,
		layers = {
			{ s = "doorclunk", vol = 0.3 },
			{ s = "doorair", vol = 0.4, at = 0.05, fall = 0.2 },
			{ s = "doorclunk", vol = 0.42, at = 0.85, pitch = 0.92 },
		},
	},
	doorshut = {
		once = "doorshut",
		gap = 0.8,
		reach = 90,
		layers = { { s = "doorhiss", vol = 0.3 }, { s = "doorslam", vol = 0.55, at = 0.42 } },
	},
	horn = { gap = 0.5, reach = 300, layers = { { s = "horn", vol = 0.7 } } },
	bell = {
		on = "cabin",
		once = "bell",
		gap = 0.6,
		layers = { { s = "pullchain", vol = 0.16, cut = 0.2 }, { s = "deskbell", vol = 0.5, at = 0.06 } },
	},
	-- the bus lets go of its lane
	rattle = {
		on = "cabin",
		group = "sign",
		gap = 1.5,
		duck = 0.3,
		duckFor = 1,
		layers = {
			{ s = "windowshake", vol = 0.42 },
			{ s = "doorclunk", vol = 0.22, at = 0.12, pitch = 0.7 },
			{ s = "windowshake", vol = 0.36, at = 0.5, pitch = 0.94 },
		},
	},
	bump = {
		on = "cabin",
		jitter = 0.08,
		gap = 0.15,
		layers = {
			{ s = "giant", vol = 0.55, cut = 0.5, fall = 0.2 },
			{ s = "windowboom", vol = 0.3, fall = 0.4 },
			{ s = "cups", vol = 0.12, at = 0.05, cut = 0.7, fall = 0.3 },
		},
	},
	-- somebody has moved. Quiet, but nothing may cover it
	creak = {
		group = "sign",
		jitter = 0.07,
		reach = 50,
		duck = 0.4,
		duckFor = 0.9,
		layers = { { s = "bench", vol = 0.42 }, { s = "creak", vol = 0.22, at = 0.2, cut = 0.5, fall = 0.15 } },
	},
	suspension = {
		group = "amb",
		gap = 0.65,
		reach = 88,
		jitter = 0.08,
		layers = {
			{ s = "tyredrop", vol = 0.115, pitch = 0.72, low = 780 },
			{ s = "spring", vol = 0.2, pitch = 0.84, low = 4400 },
			{ s = "windowshake", vol = 0.065, at = 0.07, cut = 0.42 },
		},
	},
	body_creak = {
		group = "amb",
		jitter = 0.12,
		reach = 40,
		layers = {
			{ s = "creak", vol = 0.11, fall = 0.1 },
			{ s = "bench", vol = 0.08, at = 0.1, chance = 0.4, pitch = 0.9 },
		},
	},
	seat = { reach = 40, layers = { { s = "leather", vol = 0.28 }, { s = "keys", vol = 0.08, at = 0.3 } } },
	wheel_turn = {
		reach = 30,
		group = "amb",
		gap = 0.6,
		jitter = 0.08,
		layers = { { s = "leather", vol = 0.07, pitch = 0.8 } },
	},
	blinker_tick = { on = "cabin", group = "amb", layers = { { s = "relay", vol = 0.24, pitch = 1.25 } } },
	blinker_tock = { on = "cabin", group = "amb", layers = { { s = "relay", vol = 0.24, pitch = 0.95 } } },
	blink = {
		on = "cabin",
		group = "sign",
		gap = 0.6,
		layers = { { s = "breaker", vol = 0.35, pitch = 0.92 }, { s = "relay", vol = 0.16, at = 0.42, pitch = 1.1 } },
	},
	-- somebody sits right behind you
	near = {
		on = "cabin",
		group = "sign",
		gap = 2,
		duck = 0.6,
		duckFor = 1.8,
		layers = {
			{ s = "leather", vol = 0.3, pitch = 0.88, low = 5000 },
			{ s = "bench", vol = 0.26, at = 0.55, pitch = 0.8 },
		},
	},
	wiper = { on = "cabin", layers = { { s = "wiper", vol = 0.3, fall = 0.1 } } },
	headlamps = { on = "cabin", layers = { { s = "breaker", vol = 0.35 }, { s = "relay", vol = 0.2, at = 0.09 } } },
	lampout = { on = "cabin", group = "sign", gap = 0.1, jitter = 0.03, layers = { { s = "breaker", vol = 0.4 } } },
	lost = {
		on = "cabin",
		group = "big",
		gap = 3,
		duck = 0.9,
		duckFor = 2.6,
		layers = {
			{ s = "growl", vol = 0.36, pitch = 0.48, low = 620, rise = 0.12, fall = 0.6 },
			{ s = "breaker", vol = 0.32, at = 0.08, pitch = 0.72 },
			{ s = "bench", vol = 0.24, at = 0.4, pitch = 0.65 },
		},
	},
	match = {
		once = "match",
		gap = 3,
		layers = { { s = "match", vol = 0.42, high = 420, fall = 0.6 } },
	},
	-- ------------------------------------------------------------ passengers
	aboard = {
		reach = 70,
		layers = {
			{ s = "foot", vol = 0.16, low = 5000 },
			{ s = "plank", vol = 0.16, at = 0.02, pitch = 0.85 },
			{ s = "knob", vol = 0.2, at = 0.4, pitch = 0.8 },
			{ s = "paper", vol = 0.12, at = 0.46 },
		},
	},
	sit = {
		jitter = 0.08,
		reach = 40,
		layers = { { s = "cloth", vol = 0.2 }, { s = "bench", vol = 0.12, at = 0.08, cut = 0.45, fall = 0.15 } },
	},
	-- the two sounds that tell who is real. Measured against engine and rain: clear next to you, still there from the wheel
	cup_ring = {
		group = "sign",
		jitter = 0.07,
		reach = 80,
		gap = 0.12,
		duck = 0.25,
		duckFor = 0.35,
		layers = { { s = "cup", vol = 0.5 } },
	},
	breath = {
		group = "sign",
		jitter = 0.05,
		reach = 26,
		gap = 0.3,
		duck = 0.3,
		duckFor = 0.7,
		layers = { { s = "breath", vol = 0.36, low = 6000, fall = 0.12 } },
	},
	content = {
		reach = 42,
		jitter = 0.06,
		layers = { { s = "cloth", vol = 0.26, pitch = 0.85 }, { s = "purr", vol = 0.12, at = 0.06, cut = 0.4 } },
	},
	reveal = {
		on = "cabin",
		group = "big",
		gap = 2,
		duck = 0.85,
		duckFor = 2.4,
		layers = {
			{ s = "growl", vol = 0.32, pitch = 0.55, low = 800, rise = 0.1, fall = 0.6 },
			{ s = "alienbuzz", vol = 0.26, at = 0.12, pitch = 0.9, cut = 0.6 },
			{ s = "bench", vol = 0.25, at = 0.5, pitch = 0.75 },
		},
	},
	sad = { reach = 60, layers = { { s = "doorbell", vol = 0.12, pitch = 0.62, low = 3000, fall = 1 } } },
	take_tea = {
		group = "world",
		layers = {
			{ s = "cup", vol = 0.22 },
			{ s = "pour", vol = 0.3, at = 0.12, rise = 0.05, cut = 1, fall = 0.2 },
			{ s = "spoon", vol = 0.12, at = 1.15 },
		},
	},
	take_blanket = { layers = { { s = "cloth", vol = 0.3 }, { s = "cloth", vol = 0.22, at = 0.16, pitch = 0.85 } } },
	take_lamp = { layers = { { s = "chain", vol = 0.06, low = 7000 }, { s = "pullchain", vol = 0.2, at = 0.1 } } },
	put = { layers = { { s = "thud", vol = 0.42, pitch = 1.15 }, { s = "clack", vol = 0.18, at = 0.02 } } },
	spill = {
		layers = {
			{ s = "cups", vol = 0.26, cut = 0.5, fall = 0.15 },
			{ s = "splash", vol = 0.26, at = 0.1, pitch = 1.2 },
		},
	},
	-- ------------------------------------------------------------ the fork, the money
	fork = {
		reach = 160,
		on = "out",
		layers = { { s = "chain", vol = 0.12, low = 6000 }, { s = "bench", vol = 0.3, at = 0.1, pitch = 0.75 } },
	},
	way = {
		on = "cabin",
		layers = { { s = "lever", vol = 0.35, pitch = 0.9 }, { s = "relay", vol = 0.18, at = 0.16 } },
	},
	coin = {
		group = "ui",
		jitter = 0.04,
		gap = 0.06,
		layers = { { s = "clack", vol = 0.24 }, { s = "coin", vol = 0.2, at = 0.07 } },
	},
	coin_rare = {
		group = "ui",
		layers = {
			{ s = "clack", vol = 0.24 },
			{ s = "coin", vol = 0.22, at = 0.07 },
			{ s = "doorbell", vol = 0.22, at = 0.16, fall = 1.2 },
		},
	},
	buy = {
		group = "ui",
		layers = {
			{ s = "crank", vol = 0.34 },
			{ s = "coin", vol = 0.24, at = 0.06 },
			{ s = "register", vol = 0.26, at = 0.34, fall = 0.6 },
		},
	},
	won = {
		group = "ui",
		gap = 2,
		layers = { { s = "crank", vol = 0.3 }, { s = "register", vol = 0.32, at = 0.32, fall = 0.7 } },
	},
	regular = {
		group = "ui",
		layers = {
			{ s = "paper", vol = 0.2 },
			{ s = "thud", vol = 0.24, at = 0.2 },
			{ s = "doorbell", vol = 0.18, at = 0.3, fall = 1.2 },
		},
	},
	gone = { group = "ui", gap = 2, layers = { { s = "register", vol = 0.12, pitch = 0.6, low = 2500, fall = 0.8 } } },
	no = {
		group = "ui",
		gap = 0.3,
		layers = { { s = "knob", vol = 0.28, pitch = 0.72 }, { s = "knob", vol = 0.24, at = 0.09, pitch = 0.6 } },
	},
	-- ------------------------------------------------------------ signs and tickets on the screen
	badge_in = {
		group = "ui",
		jitter = 0.06,
		gap = 0.55,
		tire = 0.42,
		layers = { { s = "chain", vol = 0.06, low = 6500 }, { s = "enamel", vol = 0.16, at = 0.05, pitch = 1.35 } },
	},
	badge_out = {
		group = "ui",
		jitter = 0.06,
		gap = 0.08,
		layers = {
			{ s = "chain", vol = 0.14, low = 7500, cut = 0.22 },
			{ s = "knob", vol = 0.09, at = 0.02, pitch = 0.9 },
		},
	},
	badge_press = {
		group = "ui",
		jitter = 0.03,
		gap = 0.05,
		layers = { { s = "enamel", vol = 0.3, pitch = 1.1 }, { s = "knob", vol = 0.16 } },
	},
	press = {
		group = "ui",
		jitter = 0.03,
		gap = 0.05,
		layers = { { s = "knob", vol = 0.3 }, { s = "enamel", vol = 0.12, pitch = 1.5 } },
	},
	patch_sew = {
		group = "ui",
		jitter = 0.05,
		layers = {
			{ s = "cloth", vol = 0.18 },
			{ s = "stitch", vol = 0.12, at = 0.05, high = 500 },
			{ s = "stitch", vol = 0.12, at = 0.12, high = 500, pitch = 1.05 },
			{ s = "stitch", vol = 0.12, at = 0.19, high = 500, pitch = 0.97 },
			{ s = "stitch", vol = 0.1, at = 0.26, high = 500, pitch = 1.08 },
		},
	},
	patch_undo = {
		group = "ui",
		jitter = 0.05,
		layers = {
			{ s = "stitch", vol = 0.1, high = 500, pitch = 1.4 },
			{ s = "stitch", vol = 0.1, at = 0.045, high = 500, pitch = 1.5 },
			{ s = "stitch", vol = 0.1, at = 0.09, high = 500, pitch = 1.6 },
			{ s = "cloth", vol = 0.2, at = 0.12, pitch = 1.2 },
		},
	},
	ticket_print = {
		group = "ui",
		jitter = 0.03,
		gap = 0.05,
		layers = { { s = "clack", vol = 0.26 }, { s = "paperfeed", vol = 0.1, at = 0.05, cut = 0.22, fall = 0.08 } },
	},
	ticket_feed = { group = "ui", layers = { { s = "paperfeed", vol = 0.22, fall = 0.15 } } },
	ticket_give = { group = "ui", jitter = 0.06, layers = { { s = "paper", vol = 0.2 } } },
	ticket_tear = { group = "ui", jitter = 0.04, layers = { { s = "tear", vol = 0.36 } } },
	stamp = {
		group = "ui",
		gap = 0.2,
		layers = { { s = "thud", vol = 0.38 }, { s = "clack", vol = 0.14, at = 0.01, pitch = 0.8 } },
	},
	counter_turn = { group = "ui", jitter = 0.05, gap = 0.096, layers = { { s = "knob", vol = 0.16, pitch = 1.3 } } },
	counter_stop = { group = "ui", layers = { { s = "register", vol = 0.26, fall = 0.7 } } },
	roll_wind = {
		group = "ui",
		gap = 0.3,
		layers = { { s = "cloth", vol = 0.32, fall = 0.15 }, { s = "clack", vol = 0.12, at = 0.08, pitch = 1.1 } },
	},
	-- one line of the roll goes by; roll_wind is the whole way
	roll_turn = {
		group = "ui",
		jitter = 0.05,
		gap = 0.045,
		layers = { { s = "clack", vol = 0.12, pitch = 1.2, cut = 0.12 }, { s = "cloth", vol = 0.08, cut = 0.16 } },
	},
	roll_stop = {
		group = "ui",
		layers = { { s = "thud", vol = 0.2, low = 4000 }, { s = "knob", vol = 0.12, at = 0.02 } },
	},
	tag = {
		group = "ui",
		jitter = 0.06,
		gap = 0.08,
		layers = { { s = "paper", vol = 0.15 }, { s = "stitch", vol = 0.08, at = 0.06, high = 500 } },
	},
	map_lamp = {
		group = "ui",
		jitter = 0.03,
		gap = 0.05,
		layers = { { s = "pullchain", vol = 0.2, cut = 0.45 }, { s = "relay", vol = 0.1, at = 0.05 } },
	},
	photo = {
		group = "ui",
		jitter = 0.05,
		layers = { { s = "paper", vol = 0.18 }, { s = "thud", vol = 0.1, at = 0.14, pitch = 1.3 } },
	},
	-- a finger goes over it: a fingernail on brass
	badge_touch = { group = "ui", jitter = 0.08, gap = 0.04, layers = { { s = "knob", vol = 0.085, pitch = 1.36 } } },
	-- one stitch; patch_sew is the whole seam
	stitch = {
		group = "ui",
		jitter = 0.09,
		gap = 0.035,
		layers = { { s = "stitch", vol = 0.14, high = 500 }, { s = "cloth", vol = 0.05, cut = 0.14 } },
	},
	rope_down = {
		group = "ui",
		layers = {
			{ s = "chain", vol = 0.05, low = 5000 },
			{ s = "cloth", vol = 0.12, pitch = 0.9 },
			{ s = "pullchain", vol = 0.12, at = 0.16, cut = 0.25, pitch = 0.9 },
		},
	},
	ticket_gold = {
		group = "ui",
		layers = { { s = "paper", vol = 0.2 }, { s = "doorbell", vol = 0.2, at = 0.1, fall = 1.4 } },
	},
	ticket_done = {
		group = "ui",
		jitter = 0.05,
		layers = { { s = "paper", vol = 0.14, pitch = 0.9 }, { s = "cloth", vol = 0.06, at = 0.1 } },
	},
	machine = { group = "ui", layers = { { s = "crank", vol = 0.26 }, { s = "clack", vol = 0.12, at = 0.24 } } },
	stamp_best = {
		group = "ui",
		gap = 0.3,
		duck = 0.4,
		duckFor = 0.8,
		layers = {
			{ s = "thud", vol = 0.42, pitch = 0.86 },
			{ s = "giant", vol = 0.16, low = 320, cut = 0.6, fall = 0.3 },
			{ s = "clack", vol = 0.14, at = 0.01, pitch = 0.7 },
			{ s = "enamel", vol = 0.08, at = 0.05, pitch = 1.4 },
		},
	},
	-- the one who never got on, on the ticket: ink runs along the seats, then somebody breathes
	ink = {
		group = "ui",
		jitter = 0.08,
		layers = {
			{ s = "drip", vol = 0.18, pitch = 0.5, low = 2200 },
			{ s = "cloth", vol = 0.06, at = 0.04, pitch = 0.6 },
		},
	},
	eyes = {
		group = "ui",
		duck = 0.5,
		duckFor = 1,
		layers = { { s = "breath", vol = 0.16, pitch = 0.72, low = 4000 } },
	},
	sold = {
		group = "ui",
		layers = {
			{ s = "scissors", vol = 0.2 },
			{ s = "paper", vol = 0.1, at = 0.06 },
			{ s = "coin", vol = 0.22, at = 0.2 },
		},
	},
	card_up = {
		group = "ui",
		gap = 0.13,
		jitter = 0.04,
		layers = {
			{ s = "chain", vol = 0.11, low = 7500 },
			{ s = "thud", vol = 0.24, at = 0.03, pitch = 1.1, low = 4500 },
		},
	},
	card_away = {
		group = "ui",
		jitter = 0.04,
		layers = { { s = "cloth", vol = 0.22, low = 6500 }, { s = "chain", vol = 0.11, low = 6500 } },
	},
	-- ------------------------------------------------------------ steps
	step_wood = {
		group = "step",
		jitter = 0.06,
		reach = 40,
		layers = {
			{ s = "foot", vol = 0.12, low = 6500 },
			{ s = "plank", vol = 0.055, low = 2600, pitch = 0.82 },
			{ s = "creak", vol = 0.045, at = 0.05, chance = 0.1, cut = 0.35, fall = 0.1 },
		},
	},
	step_tin = {
		group = "step",
		jitter = 0.06,
		reach = 60,
		layers = { { s = "enamel", vol = 0.36, pitch = 0.55, low = 4500 }, { s = "foot", vol = 0.25, low = 5000 } },
	},
	step_wet = {
		group = "step",
		jitter = 0.08,
		reach = 40,
		layers = { { s = "foot", vol = 0.09, low = 6000 }, { s = "puddle", vol = 0.085, at = 0.01 } },
	},
	step_stone = {
		group = "step",
		jitter = 0.06,
		reach = 40,
		layers = { { s = "foot", vol = 0.12 }, { s = "dirt", vol = 0.03, at = 0.02 } },
	},
	step_grass = {
		group = "step",
		jitter = 0.08,
		reach = 36,
		layers = { { s = "leaves", vol = 0.1, rise = 0.04, fall = 0.14 }, { s = "foot", vol = 0.07, low = 900 } },
	},
	step_dirt = {
		group = "step",
		jitter = 0.08,
		reach = 36,
		layers = { { s = "dirt", vol = 0.09 }, { s = "foot", vol = 0.07, low = 1200 } },
	},
	step_paper = {
		group = "step",
		jitter = 0.08,
		reach = 36,
		layers = {
			{ s = "paper", vol = 0.085, cut = 0.24, fall = 0.08, pitch = 1.1 },
			{ s = "foot", vol = 0.055, low = 1500 },
		},
	},
	-- ------------------------------------------------------------ the hall and the landscapes
	hall_doors = {
		on = "out",
		once = "halldoors",
		gap = 8,
		reach = 170,
		layers = {
			{ s = "breaker", vol = 0.3, pitch = 0.8 },
			{ s = "halldoor", vol = 0.5, at = 0.12, rise = 0.3, fall = 1.2 },
			{ s = "bang", vol = 0.45, at = 5.4 },
		},
	},
	-- the same doors come down behind you when you are home
	hall_shut = {
		on = "out",
		gap = 6,
		reach = 170,
		place = Vector3.new(0, 10, 56),
		layers = {
			{ s = "halldoor", vol = 0.34, pitch = 0.92, rise = 0.2, cut = 3.2, fall = 0.5 },
			{ s = "bang", vol = 0.5, at = 3.3, pitch = 0.85 },
		},
	},
	storm_bridge = {
		on = "out",
		group = "amb",
		gap = 3,
		layers = {
			{ s = "creak", vol = 0.16, pitch = 0.84, low = 1450 },
			{ s = "drip", vol = 0.18, at = 0.72, pitch = 0.72 },
		},
	},
	storm_drip = {
		group = "amb",
		reach = 160,
		gap = 0.24,
		jitter = 0.13,
		layers = { { s = "spatter", vol = 0.22, pitch = 0.88 }, { s = "drip", vol = 0.11, at = 0.16, pitch = 0.7 } },
	},
	low_drip = {
		group = "amb",
		reach = 130,
		gap = 0.23,
		jitter = 0.08,
		layers = { { s = "drip", vol = 0.21, low = 4300 }, { s = "spatter", vol = 0.085, at = 0.12, low = 1600 } },
	},
	drip = {
		group = "amb",
		jitter = 0.1,
		reach = 80,
		layers = {
			{ s = "drip", vol = 0.15, high = 260 },
			{ s = "spatter", vol = 0.085, at = 0.054, pitch = 0.91, low = 3800 },
		},
	},
	hall_bang = {
		group = "amb",
		jitter = 0.12,
		reach = 200,
		layers = { { s = "shutter", vol = 0.14, low = 2400 }, { s = "bang", vol = 0.11, at = 0.06, fall = 0.3 } },
	},
	paper_rise = {
		group = "amb",
		jitter = 0.1,
		reach = 160,
		layers = { { s = "paper", vol = 0.2, pitch = 0.6 }, { s = "paper", vol = 0.16, at = 0.18, pitch = 0.7 } },
	},
	whale = {
		group = "big",
		gap = 4,
		reach = 260,
		duck = 0.5,
		duckFor = 2.0,
		layers = { { s = "growl", vol = 0.52, pitch = 0.52, low = 1500, rise = 0.6, fall = 2 } },
	},
	whale_tail = {
		group = "big",
		reach = 260,
		layers = { { s = "splash", vol = 0.4, pitch = 0.4, low = 2400, fall = 0.6 } },
	},
	giant_step = {
		group = "big",
		gap = 0.4,
		jitter = 0.08,
		reach = 260,
		layers = {
			{ s = "giant", vol = 0.4, low = 500, fall = 0.6 },
			{ s = "leaves", vol = 0.14, at = 0.05, pitch = 0.6, rise = 0.06, fall = 0.2 },
		},
	},
	roof_step = {
		group = "big",
		gap = 0.4,
		jitter = 0.06,
		reach = 260,
		layers = { { s = "giant", vol = 0.2, pitch = 1.4, low = 700, fall = 0.4 } },
	},
	rope_pull = {
		group = "big",
		jitter = 0.05,
		reach = 260,
		layers = {
			{ s = "rope", vol = 0.3, low = 3500, rise = 0.12, fall = 0.25 },
			{ s = "bench", vol = 0.22, at = 0.35, pitch = 0.6 },
		},
	},
	star = {
		group = "big",
		gap = 3,
		reach = 260,
		layers = {
			{ s = "spoon", vol = 0.16, pitch = 0.8 },
			{ s = "doorbell", vol = 0.2, at = 0.05, pitch = 1.33, fall = 1.4 },
		},
	},
}

-- where a sound comes from when it always comes from the same place
Recipes.horn.place = FRONT
Recipes.hall_doors.place = AHEAD
Recipes.fork.place = Vector3.new(0, 7, -50)

-- names that mean the same: everybody may use the word that fits
local SAME: { [string]: string } = {

	door_fold = "dooropen",
	door_fold_shut = "doorshut",
	engine_run = "engine_start",
	shutter = "hall_doors",
	lampon = "headlamps",
	ui_badge = "badge_in",
	ui_press = "badge_press",
	ui_touch = "badge_touch",
	ui_tick = "badge_touch",
	ui_stitch = "stitch",
	ui_undo = "patch_undo",
	ui_rope = "rope_down",
	ui_fare = "tag",
	ui_paid = "ticket_give",
	ui_gold = "ticket_gold",
	ui_count = "counter_turn",
	ui_machine = "machine",
	ui_print = "ticket_print",
	ui_stamp = "stamp",
	ui_best = "stamp_best",
	ui_done = "ticket_done",
	ui_ink = "ink",
	ui_eyes = "eyes",
	ui_tear = "ticket_tear",
	ui_sold = "sold",
	ui_roll = "roll_turn",
	ui_rolled = "roll_stop",
	ui_card = "card_up",
	ui_away = "card_away",
	ui_wiper = "wiper",
}
for name, same in SAME do
	Recipes[name] = Recipes[same]
end
for name, r in Places do
	Recipes[name] = r
end

-- the lamps go out from the back, row by row: 1 = the last row, 5 = right behind you. Each one is nearer, deeper and drier
for i = 1, 5 do
	Recipes["lamps_out_" .. i] = {
		group = "sign",
		once = "lamps_out_" .. i,
		gap = 1,
		reach = 70,
		place = Vector3.new(0, 8, 17 - (i - 1) * 6.5),
		layers = {
			{ s = "breaker", vol = 0.3 + i * 0.05, pitch = 1.08 - i * 0.05 },
			{ s = "giant", vol = 0.06 * i, at = 0.02, low = 260, cut = 0.5, fall = 0.25 },
		},
	}
end

return Recipes
