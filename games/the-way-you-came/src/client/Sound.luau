--!strict
--[[ Sound: everything you hear, all of it real recordings (creator "ProSoundEffects") and licensed music (APM Music).
Every asset number in the game is in this file. docs/sounds.md says what each one is and how it measured.

  Sound.play(name, volume?, pitch?)                 in your ears: your own steps, your hands, the interface
  Sound.at(name, position, volume?, walls?, pitch?) out in the house. It gets quieter with distance by itself (volume 1 =
                                                    normal, do not work out the distance yourself), walls = how many are
                                                    between: duller and shorter reach
  Sound.music(mood, seconds?)   "porch", "alone" (in the house), "carry" (somebody on your back), "out" (night won), nil = none
  Sound.near(k)                 0 = no doll near, 1 = it touches you. Thins the music and brings in the low pulse
  Sound.place(where, fire?)     "porch" (night, fire, an owl), "house" (night through the walls, timber, wind), "off".
                                fire = position of the fire on the porch
  Sound.pause(on)               stops the world and the music; the interface still clicks
  Sound.volume(all)             0 to 1, the player's own setting
  Sound.preload(seconds?)       loads everything, returns when done (default at most 20 s). Runs by itself at the start
  Sound.names                   every name, for tests

Names. You: boards, rug, tiles, creak. Dolls: doll (step), windup, tick, pass (close pass), break, crash.
The floor before a crash: strain, mend. Front door: knock, open, shut, lock. Gate: lever, yarn, gateup, gatedown, gateshut. Trap: trapget, trapset, snap.
The lies: dance, clap (a doll dances), lift, lower (the lid of the house), grab, blink, glass, hint.
Finds: button, treasure, person, jar, jarone, gift. Ends: caught, out, star1, star2, star3. Interface: press, click, tape.
]]
local RunService = game:GetService("RunService")
local Sfx = require(script.Parent.Kit.Sfx)

local Sound = {}

-- ---------------------------------------------------------------- the asset numbers
-- { asset, start, length, level }: seconds into the file, seconds long, and the factor that makes all takes equally loud
local TAKES: { [string]: { Sfx.Take } } = {
	foot = {
		{ 9114523345, 0.00, 0.30, 2.63 },
		{ 9114523358, 0.00, 0.30, 2.40 },
		{ 9114523629, 0.00, 0.30, 2.48 },
		{ 9114523161, 0.00, 0.30, 1.61 },
		{ 9114523351, 0.00, 0.30, 3.22 },
		{ 9114523612, 0.00, 0.30, 1.52 },
		{ 9114523636, 0.00, 0.30, 1.34 },
	},
	plank = {
		{ 9120910993, 0.00, 0.30, 2.07 },
		{ 9120910010, 0.00, 0.30, 1.59 },
		{ 9120910658, 0.00, 0.30, 2.19 },
		{ 9120911163, 0.00, 0.30, 1.57 },
		{ 9120910970, 0.00, 0.30, 1.53 },
	},
	rug = {
		{ 9113315357, 0.55, 0.25, 5.51 },
		{ 9113315380, 0.40, 0.25, 9.99 },
		{ 9113314880, 0.67, 0.28, 13.00 },
		{ 9113314711, 0.52, 0.28, 7.56 },
		{ 9113314703, 0.57, 0.28, 6.36 },
	},
	stone = {
		{ 9113921754, 0.00, 0.30, 0.90 },
		{ 9113921903, 0.00, 0.30, 1.26 },
	},
	wooden = {
		{ 9117974467, 1.00, 0.20, 1.56 },
		{ 9117974467, 1.91, 0.21, 0.70 },
		{ 9117974467, 3.68, 0.20, 2.12 },
		{ 9117974108, 1.25, 0.20, 2.25 },
		{ 9117973835, 0.51, 0.16, 1.53 },
		{ 9117973835, 0.67, 0.23, 1.08 },
		{ 9117973864, 0.57, 0.18, 0.56 },
		{ 9117973864, 0.86, 0.19, 0.72 },
		{ 9117973864, 1.06, 0.19, 1.17 },
		{ 9117973864, 3.46, 0.24, 0.90 },
		{ 9117973902, 0.34, 0.18, 1.76 },
		{ 9117973902, 0.77, 0.23, 0.78 },
		{ 9117973902, 1.53, 0.22, 0.71 },
		{ 9117973902, 2.80, 0.22, 0.74 },
		{ 9117973902, 3.67, 0.21, 0.94 },
		{ 9117973902, 4.37, 0.23, 1.65 },
	},
	limbs = {
		{ 9117974962, 0.06, 0.28, 2.55 },
		{ 9117974962, 0.62, 0.20, 2.42 },
		{ 9117974962, 1.14, 0.24, 3.06 },
		{ 9117975079, 0.00, 0.25, 2.58 },
		{ 9117975482, 0.58, 0.24, 4.61 },
		{ 9117974855, 0.92, 0.18, 2.51 },
	},
	knock = {
		{ 9120918492, 0.32, 0.65, 0.57 },
		{ 9120918621, 0.26, 0.79, 0.54 },
		{ 9120918534, 0.23, 0.74, 0.65 },
	},
	bolt = {
		{ 9114539694, 1.71, 0.26, 1.06 },
		{ 9114539854, 1.79, 0.26, 1.17 },
		{ 9114539628, 1.83, 0.27, 1.61 },
		{ 9114539741, 1.85, 0.23, 1.13 },
	},
	hinge = {
		{ 9120839010, 0.63, 1.02, 4.75 },
		{ 9120839364, 0.71, 0.94, 6.48 },
		{ 9120839599, 1.33, 0.67, 7.64 },
	},
	groan = {
		{ 9126265063, 0.04, 0.82, 1.99 },
		{ 9126264414, 0.38, 0.27, 1.97 },
		{ 9126264174, 0.03, 0.27, 1.18 },
		{ 9120880880, 0.04, 0.27, 2.61 },
	},
	door = {
		{ 9113283834, 0.31, 0.69, 0.59 },
		{ 9113283836, 0.27, 0.63, 0.63 },
		{ 9113283827, 0.14, 0.56, 1.43 },
	},
	windup = {
		{ 9117044099, 0.45, 0.55, 5.69 },
		{ 9117044349, 0.48, 0.60, 8.03 },
		{ 9117044078, 0.37, 0.61, 8.03 },
		{ 9114016851, 0.97, 0.98, 4.33 },
		{ 9114016658, 0.74, 0.68, 3.64 },
	},
	tick = {
		{ 9117043852, 0.00, 0.18, 3.55 },
		{ 9117044346, 0.00, 0.22, 7.54 },
		{ 9117044083, 0.10, 0.22, 4.64 },
	},
	scrape = {
		{ 9113776610, 0.12, 0.38, 1.04 },
		{ 9113776616, 0.15, 0.43, 0.56 },
		{ 9113776775, 0.08, 0.67, 0.55 },
		{ 9113597285, 0.74, 0.56, 0.95 },
		{ 9113597177, 0.75, 0.55, 0.80 },
	},
	crack = {
		{ 9120801590, 0.16, 0.64, 0.31 },
		{ 9120802003, 0.05, 0.45, 0.71 },
		{ 9126242477, 0.19, 0.76, 0.41 },
		{ 9126242455, 0.29, 0.46, 0.67 },
		{ 9126242263, 0.36, 0.29, 1.54 },
	},
	scatter = {
		{ 9117974558, 0.14, 0.81, 0.85 },
		{ 9117974639, 0.01, 0.61, 0.90 },
		{ 9113559266, 0.88, 0.97, 0.34 },
		{ 9120855029, 1.06, 0.44, 0.75 },
		{ 9120855225, 0.03, 0.92, 0.69 },
		{ 9120855331, 0.03, 1.37, 1.01 },
	},
	bell = {
		{ 9116470868, 0.34, 0.78, 1.42 },
		{ 9116470119, 0.13, 0.27, 1.40 },
		{ 9116470793, 1.15, 0.35, 1.55 },
		{ 9117040151, 0.24, 0.36, 1.32 },
		{ 9113421788, 0.17, 0.68, 2.12 },
	},
	spring = {
		{ 9116801211, 0.54, 0.96, 0.82 },
	},
	teeth = {
		{ 9116785204, 0.10, 0.30, 3.73 },
		{ 9116785580, 1.16, 0.29, 2.07 },
		{ 9116785580, 1.94, 0.46, 2.24 },
		{ 9116784861, 0.37, 0.28, 3.36 },
	},
	snap = {
		{ 9114001863, 0.02, 0.33, 1.03 },
		{ 9114001801, 0.01, 0.29, 1.16 },
		{ 9114001273, 0.02, 0.28, 0.96 },
		{ 9114001365, 0.02, 0.28, 0.86 },
	},
	jaw = {
		{ 9116723007, 0.00, 0.40, 1.00 },
		{ 9116722683, 0.00, 0.42, 0.99 },
		{ 9116722545, 0.00, 0.50, 0.91 },
		{ 9116722865, 0.00, 0.50, 0.79 },
	},
	lever = {
		{ 9116260154, 0.06, 0.49, 1.18 },
		{ 9116259834, 0.03, 0.47, 1.19 },
		{ 9116260150, 0.05, 0.45, 0.86 },
	},
	clunk = {
		{ 9120874316, 0.02, 0.33, 2.30 },
		{ 9120874804, 0.02, 0.48, 1.80 },
		{ 9120875310, 0.01, 0.39, 1.72 },
		{ 9120874180, 0.03, 0.35, 1.72 },
	},
	whirr = {
		{ 9114452629, 0.84, 0.34, 3.19 },
		{ 9114451733, 0.06, 0.43, 0.50 },
		{ 9114449412, 0.74, 0.86, 1.22 },
	},
	ratchet = {
		{ 9120956561, 0.94, 3.16, 1.26 },
		{ 9126260880, 2.93, 2.57, 1.21 },
		{ 9120955609, 1.67, 1.93, 2.19 },
		{ 9126260828, 0.40, 2.20, 1.74 },
	},
	sink = {
		{ 9120956280, 0.47, 1.63, 1.82 },
		{ 9126260880, 0.43, 1.17, 1.38 },
	},
	chip = {
		{ 9114126100, 0.00, 0.25, 0.91 },
		{ 9114126099, 0.03, 0.27, 1.22 },
		{ 9114126195, 0.00, 0.25, 1.03 },
		{ 9114126420, 0.00, 0.25, 2.41 },
		{ 9114126496, 0.00, 0.22, 4.01 },
		{ 9114551884, 0.04, 0.26, 3.11 },
	},
	jingle = {
		{ 9116170262, 0.00, 0.40, 2.19 },
		{ 9116174828, 0.00, 0.50, 3.03 },
		{ 9116170453, 0.35, 0.35, 5.32 },
	},
	cloth = {
		{ 9113819586, 0.03, 0.27, 0.61 },
		{ 9113820124, 0.03, 0.29, 0.59 },
		{ 9113819689, 0.04, 0.28, 0.84 },
		{ 9113819607, 0.03, 0.25, 0.92 },
	},
	rustle = {
		{ 9113823418, 0.27, 0.48, 2.93 },
		{ 9113824230, 0.30, 0.60, 4.27 },
		{ 9113823112, 0.20, 0.30, 2.56 },
	},
	pour = {
		{ 9119034358, 0.43, 0.52, 1.04 },
		{ 9119034605, 0.15, 0.60, 1.51 },
		{ 9119034593, 0.41, 0.54, 1.44 },
		{ 9117268552, 0.04, 0.66, 3.57 },
		{ 9114768379, 0.00, 0.65, 2.19 },
	},
	strings = {
		{ 9117323317, 0.19, 1.11, 0.64 },
		{ 9117323053, 0.08, 1.02, 0.55 },
		{ 9117323019, 0.10, 1.20, 0.67 },
		{ 9117323316, 0.10, 1.20, 0.39 },
		{ 9117323076, 0.16, 1.14, 0.77 },
	},
	deep = {
		{ 9125484367, 0.01, 1.79, 0.36 },
		{ 9125484743, 0.01, 1.79, 0.26 },
		{ 9125484700, 0.03, 1.77, 0.25 },
	},
	low = {
		{ 9119879867, 0.01, 0.59, 0.91 },
		{ 9119882039, 0.03, 0.57, 0.88 },
		{ 9119883471, 0.01, 0.59, 1.02 },
	},
	press = {
		{ 9120880067, 0.00, 0.25, 3.78 },
		{ 9120880314, 0.00, 0.25, 4.07 },
		{ 9120880810, 0.00, 0.25, 2.54 },
		{ 9120880071, 0.00, 0.25, 4.00 },
	},
	click = {
		{ 9119719754, 0.08, 0.22, 1.42 },
		{ 9119719267, 0.15, 0.23, 1.07 },
		{ 9119719266, 0.19, 0.26, 0.84 },
		{ 9119719009, 0.08, 0.30, 1.14 },
	},
	tape = {
		{ 9113836687, 0.00, 0.15, 0.95 },
		{ 9113836714, 0.00, 0.45, 0.86 },
		{ 9113836182, 0.25, 0.45, 1.14 },
	},
	timber = {
		{ 9114837030, 0.39, 1.36, 3.00 },
		{ 9114837030, 2.01, 1.29, 3.37 },
		{ 9114837030, 3.62, 0.88, 2.66 },
		{ 9114836811, 0.96, 1.94, 1.90 },
		{ 9114838018, 0.54, 1.96, 4.28 },
		{ 9114836915, 1.14, 3.16, 2.90 },
	},
	floor = {
		{ 9120835184, 0.75, 0.25, 3.92 },
		{ 9120835184, 1.08, 0.48, 3.54 },
		{ 9120835184, 1.60, 0.32, 3.17 },
		{ 9120835184, 2.21, 0.54, 2.97 },
		{ 9120835433, 4.46, 0.29, 4.43 },
	},
	gust = {
		{ 9116432106, 4.92, 2.38, 3.22 },
		{ 9116431856, 0.71, 3.19, 1.27 },
		{ 9114229142, 1.00, 4.80, 3.40 },
		{ 9116432084, 1.20, 2.10, 3.65 },
	},
	pane = {
		{ 9120764684, 0.74, 0.51, 1.08 },
		{ 9120763470, 1.13, 0.97, 1.19 },
		{ 9120764684, 2.37, 0.58, 2.07 },
	},
	owl = {
		{ 9117181273, 1.57, 1.43, 2.05 },
		{ 9117181271, 1.45, 1.55, 2.19 },
	},
	noteD5 = {
		{ 9117043643, 0.69, 2.58, 1.07 },
	},
	noteE5 = {
		{ 9117042664, 0.80, 2.59, 1.51 },
	},
	noteG5 = {
		{ 9117041276, 0.58, 2.58, 0.90 },
	},
	noteB5 = {
		{ 9117043866, 0.58, 2.59, 0.65 },
	},
	noteD6 = {
		{ 9117043076, 1.33, 2.59, 0.69 },
	},
	noteE6 = {
		{ 9117042974, 0.36, 2.58, 0.98 },
	},
	noteG6 = {
		{ 9117042460, 0.70, 2.59, 0.73 },
	},
	noteB6 = {
		{ 9117043411, 0.62, 2.59, 0.46 },
	},
	noteD7 = {
		{ 9117040764, 0.74, 2.59, 0.48 },
	},
}

-- long ones that loop: { asset, level }
local LOOPS = {
	porch = { 9044807803, 0.5 }, -- Wind-Up Birdsong
	alone = { 9040115499, 0.42 }, -- Transparencies 3
	carry = { 1839909393, 0.38 }, -- Nursery Crime
	out = { 1837383236, 0.55 }, -- Hear You Singing
	night = { 9112764558, 3.6 }, -- Crickets Night 2
	fire = { 9112780193, 5 }, -- Fireplace Constant Burning Flame 1
}

-- ---------------------------------------------------------------- what is played when
local RECIPES: { [string]: Sfx.Recipe } = {
	boards = {
		group = "step",
		jitter = 0.06,
		layers = { { s = "foot", vol = 0.5, dull = 4 }, { s = "plank", vol = 0.11, dull = 14, pitch = 0.82 } },
	},
	rug = { group = "step", jitter = 0.07, layers = { { s = "rug", vol = 0.42, dull = 6 } } },
	tiles = {
		group = "step",
		jitter = 0.05,
		layers = { { s = "foot", vol = 0.4 }, { s = "stone", vol = 0.12, dull = 6 } },
	},
	creak = { group = "step", jitter = 0.1, gap = 2, layers = { { s = "floor", vol = 0.22 } } },

	doll = {
		jitter = 0.05,
		gap = 0.05,
		reach = 34,
		layers = { { s = "wooden", vol = 0.9 }, { s = "limbs", vol = 0.22, at = 0.04, chance = 0.45 } },
	},
	windup = { jitter = 0.03, gap = 0.3, reach = 30, layers = { { s = "windup", vol = 0.55 } } },
	tick = { jitter = 0.03, reach = 22, layers = { { s = "tick", vol = 0.3 } } },
	pass = {
		jitter = 0.04,
		gap = 0.4,
		reach = 40,
		layers = { { s = "scrape", vol = 0.75 }, { s = "noteB5", vol = 0.16 } },
	},
	["break"] = {
		group = "big",
		jitter = 0.05,
		reach = 400, -- the whole house has to hear it
		duck = 0.5,
		duckFor = 0.8,
		layers = {
			{ s = "crack", vol = 1 },
			{ s = "limbs", vol = 0.5, at = 0.05 },
			{ s = "scatter", vol = 0.75, at = 0.14 },
			{ s = "bell", vol = 0.3, at = 0.3, chance = 0.7 },
			{ s = "spring", vol = 0.12, at = 0.22, chance = 0.35, pitch = 1.4 },
		},
	},
	crash = {
		group = "big",
		jitter = 0.04,
		reach = 400,
		duck = 0.8,
		duckFor = 1.5,
		layers = {
			{ s = "crack", vol = 0.92 },
			{ s = "deep", vol = 0.5, cut = 0.9 },
			{ s = "crack", vol = 0.62, at = 0.07, pitch = 0.88 },
			{ s = "scatter", vol = 0.85, at = 0.16 },
			{ s = "bell", vol = 0.4, at = 0.26 },
			{ s = "scatter", vol = 0.55, at = 0.42, pitch = 1.1 },
			{ s = "spring", vol = 0.14, at = 0.36, pitch = 1.4 },
			{ s = "wooden", vol = 0.35, at = 0.95 },
			{ s = "wooden", vol = 0.22, at = 1.16, pitch = 1.1 },
		},
	},

	-- the floor opens before two dolls break: it gives a little every second, and lies down again if they do not
	strain = {
		jitter = 0.1,
		gap = 0.15,
		reach = 85,
		layers = {
			{ s = "floor", vol = 0.62, pitch = 0.78 },
			{ s = "groan", vol = 0.2, at = 0.06, pitch = 0.62, chance = 0.7 },
			{ s = "plank", vol = 0.12, at = 0.14, pitch = 0.7 },
		},
	},
	mend = {
		reach = 70,
		layers = { { s = "floor", vol = 0.4, pitch = 0.7 }, { s = "plank", vol = 0.4, at = 0.5, pitch = 0.75 } },
	},

	knock = { gap = 1, reach = 170, layers = { { s = "knock", vol = 0.95 } } },
	open = {
		gap = 0.4,
		reach = 130,
		layers = {
			{ s = "bolt", vol = 0.7 },
			{ s = "groan", vol = 0.5, at = 0.18, pitch = 0.85 },
			{ s = "hinge", vol = 0.4, at = 0.3, pitch = 0.9 },
		},
	},
	shut = {
		gap = 0.4,
		reach = 130,
		layers = { { s = "door", vol = 0.95, pitch = 0.92 }, { s = "bolt", vol = 0.45, at = 0.42 } },
	},
	lock = { jitter = 0.04, gap = 0.2, layers = { { s = "bolt", vol = 0.6 } } },

	lever = {
		reach = 90,
		gap = 0.2,
		layers = { { s = "lever", vol = 0.85, dull = 5 }, { s = "clunk", vol = 0.55, at = 0.2 } },
	},
	yarn = { jitter = 0.05, gap = 0.5, reach = 60, layers = { { s = "whirr", vol = 0.4, dull = 5 } } },
	gateup = {
		gap = 0.6,
		reach = 100,
		layers = {
			{ s = "ratchet", vol = 0.6, dull = 4, cut = 1.7 },
			{ s = "clunk", vol = 0.6, at = 1.6, pitch = 0.85 },
		},
	},
	gatedown = { gap = 0.6, reach = 100, layers = { { s = "sink", vol = 0.45, dull = 6, pitch = 0.85 } } },
	gateshut = {
		gap = 0.4,
		reach = 110,
		layers = { { s = "door", vol = 0.9, pitch = 0.8 }, { s = "plank", vol = 0.4, at = 0.06 } },
	},

	trapget = { jitter = 0.04, layers = { { s = "teeth", vol = 0.35 }, { s = "jaw", vol = 0.12, at = 0.12 } } },
	trapset = {
		jitter = 0.03,
		reach = 70,
		layers = { { s = "teeth", vol = 0.65 }, { s = "click", vol = 0.5, at = 0.24 } },
	},
	snap = {
		group = "big",
		reach = 400,
		duck = 0.4,
		duckFor = 0.4,
		layers = { { s = "snap", vol = 0.9 }, { s = "jaw", vol = 0.8 } },
	},

	button = { jitter = 0.03, layers = { { s = "chip", vol = 0.42 }, { s = "noteE6", vol = 0.09, cut = 0.5 } } },
	treasure = {
		layers = {
			{ s = "jingle", vol = 0.55 },
			{ s = "noteG6", vol = 0.22, at = 0.06 },
			{ s = "noteB6", vol = 0.26, at = 0.19 },
		},
	},
	person = {
		duck = 0.5,
		duckFor = 1.2,
		layers = {
			{ s = "cloth", vol = 0.6, dull = 6 },
			{ s = "rustle", vol = 0.4, at = 0.12 },
			{ s = "noteG5", vol = 0.26, at = 0.1 },
			{ s = "noteB5", vol = 0.28, at = 0.28 },
			{ s = "noteE6", vol = 0.3, at = 0.46 },
		},
	},
	jar = { jitter = 0.05, gap = 0.05, layers = { { s = "pour", vol = 0.55 }, { s = "chip", vol = 0.25, at = 0.1 } } },
	jarone = { jitter = 0.08, layers = { { s = "chip", vol = 0.35, pitch = 1.15 } } },
	gift = {
		layers = {
			{ s = "rustle", vol = 0.5 },
			{ s = "noteB5", vol = 0.25, at = 0.15 },
			{ s = "noteE6", vol = 0.27, at = 0.28 },
			{ s = "noteG6", vol = 0.3, at = 0.41 },
		},
	},

	-- a few steps on the spot and four tines of the music box; "clap" is the same from a doll, all wood
	dance = {
		gap = 0.5,
		layers = {
			{ s = "noteE5", vol = 0.3 },
			{ s = "noteB5", vol = 0.26, at = 0.29 },
			{ s = "noteG5", vol = 0.28, at = 0.57 },
			{ s = "noteE6", vol = 0.28, at = 0.86 },
			{ s = "noteE5", vol = 0.26, at = 1.14 },
			{ s = "noteB5", vol = 0.24, at = 1.43 },
			{ s = "noteG6", vol = 0.26, at = 1.71 },
			{ s = "cloth", vol = 0.3, at = 0.05 },
			{ s = "cloth", vol = 0.3, at = 1.1 },
		},
	},
	clap = {
		gap = 0.2,
		reach = 80,
		layers = {
			{ s = "windup", vol = 0.4 },
			{ s = "wooden", vol = 0.7 },
			{ s = "wooden", vol = 0.6, at = 0.29 },
			{ s = "wooden", vol = 0.7, at = 0.57 },
			{ s = "wooden", vol = 0.6, at = 0.86 },
			{ s = "wooden", vol = 0.7, at = 1.14 },
			{ s = "wooden", vol = 0.6, at = 1.43 },
			{ s = "wooden", vol = 0.7, at = 1.71 },
		},
	},
	-- the lid of the house
	lift = {
		gap = 1,
		reach = 200,
		layers = {
			{ s = "groan", vol = 0.8, pitch = 0.6 },
			{ s = "timber", vol = 0.9, pitch = 0.7 },
			{ s = "deep", vol = 0.55, at = 0.5 },
		},
	},
	lower = {
		gap = 1,
		reach = 200,
		layers = { { s = "groan", vol = 0.5, pitch = 0.7 }, { s = "door", vol = 0.8, pitch = 0.6, at = 0.7 } },
	},
	-- the hand takes the crate; you stand somewhere else; a mirror that is only a mirror; the clue begins to glow
	grab = {
		reach = 200,
		layers = {
			{ s = "door", vol = 1, pitch = 0.6 },
			{ s = "timber", vol = 0.9, at = 0.1 },
			{ s = "groan", vol = 0.6, at = 0.25 },
		},
	},
	blink = { layers = { { s = "gust", vol = 0.8 }, { s = "clunk", vol = 0.6, pitch = 0.7 } } },
	glass = { layers = { { s = "knock", vol = 0.6, pitch = 1.3 }, { s = "crack", vol = 0.7, pitch = 1.5, at = 0.04 } } },
	-- nights 4 to 10
	train = {
		reach = 150,
		layers = {
			{ s = "bell", vol = 0.6 },
			{ s = "ratchet", vol = 0.5, at = 0.3 },
			{ s = "whirr", vol = 0.5, at = 0.5 },
		},
	},
	turn = { layers = { { s = "timber", vol = 0.7, pitch = 0.6 }, { s = "gust", vol = 0.6, at = 0.1 } } },
	yes = { layers = { { s = "noteE5", vol = 0.45 } } },
	no = { layers = { { s = "clunk", vol = 0.6, pitch = 0.7 }, { s = "strings", vol = 0.3, pitch = 0.7 } } },
	hint = { layers = { { s = "noteE5", vol = 0.5 }, { s = "noteB5", vol = 0.45, at = 0.18 } } },

	caught = {
		group = "big",
		duck = 1,
		duckFor = 2,
		layers = {
			{ s = "strings", vol = 0.85, cut = 1 },
			{ s = "deep", vol = 0.7, cut = 1.1 },
			{ s = "wooden", vol = 0.5, at = 0.05 },
		},
	},
	out = {
		duck = 0.8,
		duckFor = 1.6,
		layers = {
			{ s = "noteE5", vol = 0.52 },
			{ s = "noteG5", vol = 0.49, at = 0.13 },
			{ s = "noteB5", vol = 0.49, at = 0.26 },
			{ s = "noteE6", vol = 0.54, at = 0.39 },
			{ s = "noteG6", vol = 0.54, at = 0.52 },
			{ s = "noteB6", vol = 0.60, at = 0.7 },
			{ s = "noteE5", vol = 0.45, at = 0.7 },
		},
	},
	star1 = { group = "ui", layers = { { s = "press", vol = 0.6 }, { s = "noteE6", vol = 0.38, at = 0.02 } } },
	star2 = { group = "ui", layers = { { s = "press", vol = 0.6 }, { s = "noteG6", vol = 0.4, at = 0.02 } } },
	star3 = {
		group = "ui",
		layers = {
			{ s = "press", vol = 0.6 },
			{ s = "noteB6", vol = 0.42, at = 0.02 },
			{ s = "noteE6", vol = 0.26, at = 0.09 },
			{ s = "noteE5", vol = 0.26, at = 0.16 },
		},
	},

	press = { group = "ui", jitter = 0.04, layers = { { s = "press", vol = 0.5 } } },
	click = {
		group = "ui",
		jitter = 0.03,
		layers = { { s = "press", vol = 0.35 }, { s = "click", vol = 0.16, dull = 8 } },
	},
	tape = { group = "ui", jitter = 0.04, layers = { { s = "tape", vol = 0.2, dull = 6 } } },

	-- the place itself, played from here
	timber = { group = "amb", jitter = 0.08, reach = 90, layers = { { s = "timber", vol = 0.4 } } },
	gust = { group = "amb", jitter = 0.08, reach = 90, layers = { { s = "gust", vol = 0.4 } } },
	pane = { group = "amb", reach = 90, layers = { { s = "gust", vol = 0.35 }, { s = "pane", vol = 0.22, at = 1.1 } } },
	owl = { group = "amb", reach = 200, layers = { { s = "owl", vol = 0.2 } } },
	low = { group = "amb", layers = { { s = "low", vol = 0.8, dull = 30 } } },
}

Sfx.setup(TAKES, RECIPES)
Sound.names = {} :: { string }
for n in RECIPES do
	table.insert(Sound.names, n)
end
table.sort(Sound.names)

function Sound.play(name: string, volume: number?, pitch: number?)
	Sfx.play(name, { vol = volume, pitch = pitch })
end

function Sound.at(name: string, where: Vector3, volume: number?, walls: number?, pitch: number?)
	Sfx.play(name, { at = where, vol = volume, walls = walls, pitch = pitch })
end

-- ---------------------------------------------------------------- music
export type Mood = "porch" | "alone" | "carry" | "out"
local tracks: { [string]: Sfx.Stream } = {}
for _, mood in { "porch", "alone", "carry", "out" } do
	local l = (LOOPS :: any)[mood]
	tracks[mood] = Sfx.stream(l[1], "music", l[2])
end
local now: string? = nil
local near, nearWant, pulseAt = 0, 0, 0

function Sound.music(mood: Mood?, seconds: number?)
	if mood == now then
		return
	end
	now = mood
	for name, t in tracks do
		if name == mood then
			if t.sound.Volume < 0.02 then
				t.sound.TimePosition = 0
			end
			t.level(1, (seconds or 2.4) * 0.6)
		else
			t.level(0, seconds or 2.4)
		end
	end
end

function Sound.near(k: number)
	nearWant = math.clamp(k, 0, 1)
end

-- ---------------------------------------------------------------- the place
local night = Sfx.stream(LOOPS.night[1], "amb", LOOPS.night[2])
local fire = Sfx.stream(LOOPS.fire[1], "amb", LOOPS.fire[2])
local place = "off"
local stirAt = 0

function Sound.place(where: "porch" | "house" | "off", fireAt: Vector3?)
	if where ~= place then
		place = where
		stirAt = os.clock() + math.random(8, 16)
		Sfx.room(if where == "house" then 1 else 0)
	end
	if fireAt then
		fire.move(fireAt, 70)
	end
	if where == "porch" then
		night.dull(0, 0, 0)
		night.level(1, 1.5)
		fire.level(1, 1.5)
	elseif where == "house" then
		-- the night is still there, on the other side of the wall
		night.dull(0, -8, -22)
		night.level(0.5, 2)
		fire.level(0, 2)
	else
		night.level(0, 1)
		fire.level(0, 1)
	end
end

local held = false
RunService.Heartbeat:Connect(function(dt)
	if held then
		return
	end
	local t = os.clock()
	if math.abs(nearWant - near) > 0.004 then
		near += (nearWant - near) * math.min(1, dt * (if nearWant > near then 5 else 1.4))
		-- the body of the music goes first, only the bare tines are left
		for _, tr in tracks do
			tr.dull(-26 * near, -13 * near, -2 * near)
		end
	end
	if near > 0.12 and t > pulseAt then
		pulseAt = t + 1.25 - 0.72 * near
		Sfx.play("low", { vol = 0.25 + 0.65 * near, pitch = 0.8 + 0.12 * near })
	end
	if place ~= "off" and t > stirAt then
		stirAt = t + math.random(15, 34)
		local cam = workspace.CurrentCamera.CFrame.Position
		local a = math.random() * math.pi * 2
		local at = cam + Vector3.new(math.cos(a) * 28, 6, math.sin(a) * 28)
		if place == "porch" then
			Sfx.play("owl", { at = at + Vector3.new(0, 20, 0) })
		else
			local dice = math.random()
			Sfx.play(if dice < 0.5 then "timber" elseif dice < 0.8 then "gust" else "pane", { at = at })
		end
	end
end)

-- ---------------------------------------------------------------- the whole of it
function Sound.pause(on: boolean)
	held = on
	Sfx.pause(on)
end

-- both 0 to 10, 10 = as it was mixed. music is on top of the volume of everything
function Sound.volume(volume: number, music: number)
	local all = (volume / 10) ^ 1.7 -- half way sounds half as loud
	Sfx.setLevel("step", 0.8 * all)
	Sfx.setLevel("world", all)
	Sfx.setLevel("big", all)
	Sfx.setLevel("ui", 0.8 * all)
	Sfx.setLevel("music", 0.8 * all * (music / 10) ^ 1.7)
	Sfx.setLevel("amb", 0.8 * all)
end
Sound.volume(10, 10)
Sound.preload = Sfx.preload
Sound.report = Sfx.report
task.spawn(function()
	Sound.preload()
end)

return Sound
