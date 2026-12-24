--!strict
--[[ Sound: everything you hear. Real recordings from Roblox's own library (creator ProSoundEffects) and licensed music (APM).
Every asset number of the game is in this file; docs/sounds.md says what each one is.

  Sound.play(name, volume?, pitch?)                 in your ears
  Sound.at(name, position, volume?, walls?, pitch?) somewhere in the house, walls = how many rooms away
  Sound.music(mood, seconds?)   "title", "house", "end", nil
  Sound.place(where, season)    "house", "title"
  Sound.heart(strength)         beats for some seconds after a fright
]]
local RunService = game:GetService("RunService")
local Sfx = require(script.Parent.Kit.Sfx)

local Sound = {}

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
	door = {
		{ 9113283834, 0.31, 0.69, 0.59 },
		{ 9113283836, 0.27, 0.63, 0.63 },
		{ 9113283827, 0.14, 0.56, 1.43 },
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
	bolt = {
		{ 9114539694, 1.71, 0.26, 1.06 },
		{ 9114539854, 1.79, 0.26, 1.17 },
		{ 9114539628, 1.83, 0.27, 1.61 },
		{ 9114539741, 1.85, 0.23, 1.13 },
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
	spring = {
		{ 9116801211, 0.54, 0.96, 0.82 },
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
	piano = {
		{ 9117314551, 0.00, 3.10, 0.57 },
		{ 9117314322, 0.18, 1.80, 0.40 },
		{ 9117325570, 0.24, 2.20, 0.37 },
	},
	chime = {
		{ 9114133612, 0.08, 3.60, 1.71 },
		{ 9114133632, 0.25, 2.60, 1.45 },
	},
	bounce = {
		{ 9113337936, 0.88, 0.40, 0.34 },
		{ 9113337962, 4.99, 0.35, 0.37 },
	},
	gasp = {
		{ 9125573322, 0.06, 0.40, 0.75 },
		{ 9125572450, 0.08, 0.55, 0.67 },
		{ 9125572759, 0.02, 0.45, 1.10 },
		{ 9125572950, 0.25, 0.45, 1.30 },
	},
	blow = {
		{ 9113702967, 0.02, 0.45, 4.80 },
		{ 9113702955, 0.02, 0.42, 3.64 },
		{ 9120439676, 0.00, 0.50, 6.67 },
	},
	wicker = {
		{ 9120829478, 0.04, 0.90, 1.00 },
		{ 9120829478, 2.70, 1.15, 0.56 },
		{ 9120829478, 1.40, 1.00, 1.00 },
	},
	thump = {
		{ 9126241463, 0.20, 1.30, 0.29 },
		{ 9126241225, 0.09, 0.80, 0.38 },
		{ 9126241164, 0.24, 0.80, 0.28 },
		{ 9126241222, 0.20, 1.40, 0.36 },
	},
	body = {
		{ 9113481218, 0.04, 0.70, 1.58 },
		{ 9113481976, 0.40, 0.50, 1.22 },
	},
	whump = {
		{ 9113819689, 0.05, 0.20, 0.61 },
		{ 9113820125, 0.05, 0.20, 0.73 },
	},
	drag = {
		{ 9119079222, 0.00, 1.50, 2.00 },
	},
	bag = {
		{ 9113245457, 0.42, 0.60, 0.18 },
	},
	pages = {
		{ 9113549794, 1.90, 0.50, 0.82 },
	},
	sleigh = {
		{ 9114826597, 0.70, 1.60, 1.14 },
		{ 9114826444, 0.20, 1.80, 3.16 },
	},
	pan = {
		{ 9117197803, 1.28, 1.00, 0.18 },
	},
	giggle = {
		{ 9114571613, 0.34, 1.10, 2.55 },
		{ 9114571779, 0.38, 0.90, 3.33 },
	},
}

-- long ones that loop: { asset, level }
local LOOPS = {
	title = { 9044807803, 0.5 }, -- Wind-Up Birdsong
	house = { 9040115499, 0.34 }, -- Transparencies 3
	last = { 1837383236, 0.55 }, -- Hear You Singing
	night = { 9112764558, 2.2 }, -- Crickets Night 2
	fire = { 9112780193, 4 }, -- Fireplace Constant Burning Flame 1
}

local RECIPES: { [string]: Sfx.Recipe } = {
	-- you
	foot = { layers = { { s = "foot", vol = 0.34 }, { s = "plank", vol = 0.2 } }, group = "step", jitter = 0.08 },
	rug = { layers = { { s = "rug", vol = 0.4 } }, group = "step", jitter = 0.08 },
	others = { layers = { { s = "plank", vol = 0.3 } }, group = "step", jitter = 0.1, reach = 26 },
	-- the house
	open = { layers = { { s = "bolt", vol = 0.6 }, { s = "hinge", vol = 0.75, at = 0.05 } }, jitter = 0.08, reach = 60 },
	slam = {
		layers = {
			{ s = "door", vol = 1.5 },
			{ s = "bolt", vol = 0.7, at = 0.04 },
			{ s = "deep", vol = 0.55, cut = 0.9 },
		},
		group = "big",
		reach = 110,
		jitter = 0.05,
	},
	light = { layers = { { s = "press", vol = 0.5 }, { s = "blow", vol = 0.25, at = 0.05, pitch = 1.5 } }, reach = 30 },
	blow = { layers = { { s = "blow", vol = 1 } }, reach = 34, jitter = 0.08 },
	douse = { layers = { { s = "blow", vol = 1, pitch = 0.7 }, { s = "rustle", vol = 0.5, at = 0.08 } }, reach = 44 },
	rock = {
		layers = {
			{ s = "wicker", vol = 0.9 },
			{ s = "timber", vol = 0.5, at = 0.6 },
			{ s = "wicker", vol = 0.6, at = 1.2, pitch = 0.92 },
			{ s = "wicker", vol = 0.35, at = 2.3, pitch = 0.96 },
		},
		reach = 60,
	},
	doors = {
		layers = {
			{ s = "groan", vol = 0.9 },
			{ s = "crack", vol = 0.5, at = 0.04, cut = 0.3 },
			{ s = "pan", vol = 0.3, at = 0.1, pitch = 1.3 },
		},
		reach = 80,
		jitter = 0.06,
	},
	lid = { layers = { { s = "groan", vol = 0.9, pitch = 0.85 }, { s = "body", vol = 0.9, at = 0.18 } }, reach = 70 },
	shut = { layers = { { s = "door", vol = 0.85, pitch = 1.25 }, { s = "plank", vol = 0.6 } }, reach = 70 },
	sheet = { layers = { { s = "whump", vol = 0.9 }, { s = "drag", vol = 0.9, at = 0.04 } }, reach = 40 },
	turn = { layers = { { s = "scrape", vol = 0.55 }, { s = "plank", vol = 0.4, at = 0.25 } }, reach = 40 },
	piano = { layers = { { s = "piano", vol = 1.3 } }, group = "big", reach = 130 },
	clock = {
		layers = { { s = "chime", vol = 1.2, pitch = 0.5 }, { s = "tick", vol = 0.5 } },
		group = "big",
		reach = 130,
	},
	books = {
		layers = { { s = "bag", vol = 0.7, at = 0.28 }, { s = "pages", vol = 0.8 }, { s = "body", vol = 1, at = 0.4 } },
		reach = 80,
	},
	flour = { layers = { { s = "bag", vol = 0.6, pitch = 0.9 }, { s = "drag", vol = 0.7, at = 0.06 } }, reach = 50 },
	bell = { layers = { { s = "sleigh", vol = 0.9 } }, reach = 80 },
	musicbox = {
		layers = {
			{ s = "windup", vol = 0.7 },
			{ s = "noteE5", at = 0.9 },
			{ s = "noteG5", at = 1.35 },
			{ s = "noteB5", at = 1.8 },
			{ s = "noteD6", at = 2.25 },
			{ s = "noteB5", at = 2.95, vol = 0.8 },
			{ s = "noteG5", at = 3.5, vol = 0.8 },
			{ s = "noteE5", at = 4.3, vol = 0.7, pitch = 0.94 },
		},
		group = "big",
		reach = 120,
	},
	jack = {
		layers = { { s = "spring", vol = 1.1 }, { s = "body", vol = 0.8 }, { s = "giggle", vol = 0.7, at = 0.35 } },
		reach = 80,
	},
	lift = { layers = { { s = "scrape", vol = 0.3, cut = 0.2 }, { s = "rustle", vol = 0.3 } }, reach = 26 },
	throw = { layers = { { s = "whump", vol = 0.5 } }, reach = 40 },
	crash = { layers = { { s = "thump", vol = 1.3 } }, group = "big", reach = 100, jitter = 0.08 },
	soft = { layers = { { s = "body", vol = 0.8 } }, reach = 50, jitter = 0.08 },
	bounce = { layers = { { s = "bounce", vol = 0.9 } }, reach = 70, jitter = 0.08 },
	-- signs
	creak = { layers = { { s = "floor", vol = 1.1 }, { s = "timber", vol = 0.3 } }, reach = 60 },
	print = { layers = { { s = "rug", vol = 0.35 } }, reach = 24 },
	breath = { layers = { { s = "gasp", vol = 0.16, pitch = 0.7 } }, reach = 24 },
	-- frights
	boo = {
		layers = { { s = "strings", vol = 1.15 }, { s = "deep", vol = 1.2 } },
		group = "big",
		duck = 0.9,
		duckFor = 2.4,
	},
	uneasy = { layers = { { s = "low", vol = 0.7 }, { s = "strings", vol = 0.18, pitch = 0.6 } } },
	gasp = { layers = { { s = "gasp", vol = 0.9 } }, reach = 70, jitter = 0.12 },
	lantern = {
		layers = { { s = "crack", vol = 0.35, pitch = 1.5, at = 0.32 }, { s = "bell", vol = 0.35, at = 0.34 } },
		reach = 60,
	},
	heart = { layers = { { s = "low", vol = 1 }, { s = "low", vol = 0.7, at = 0.22, pitch = 0.92 } }, group = "big" },
	got = {
		layers = {
			{ s = "noteE5", vol = 0.7 },
			{ s = "noteB5", vol = 0.6, at = 0.09 },
			{ s = "noteE6", vol = 0.6, at = 0.18 },
		},
		group = "ui",
	},
	weak = { layers = { { s = "noteD5", vol = 0.3, cut = 0.5 } }, group = "ui" },
	run = { layers = { { s = "door", vol = 1.2 }, { s = "gust", vol = 0.8, at = 0.1 } }, group = "big", reach = 120 },
	windy = {
		layers = {
			{ s = "gust", vol = 0.5 },
			{ s = "pane", vol = 0.35, at = 0.6 },
			{ s = "timber", vol = 0.3, at = 1.4, chance = 0.6 },
		},
		group = "amb",
	},
	-- interface
	press = { layers = { { s = "press", vol = 0.8 }, { s = "click", vol = 0.3 } }, group = "ui" },
	time = { layers = { { s = "tick", vol = 0.5 } }, group = "ui" },
	-- the interface and the ways between two states, made of takes that were there already
	touch = { layers = { { s = "tick", vol = 0.22, pitch = 1.5 } }, group = "ui", gap = 0.05, jitter = 0.05 },
	key = { layers = { { s = "press", vol = 0.6 }, { s = "bolt", vol = 0.9, at = 0.14 } }, group = "ui" },
	knock = {
		layers = { { s = "plank", vol = 0.55 }, { s = "timber", vol = 0.22, at = 0.05 } },
		group = "ui",
		jitter = 0.06,
	},
	window = {
		layers = { { s = "press", vol = 0.35 }, { s = "blow", vol = 0.2, at = 0.02, pitch = 1.6 } },
		group = "ui",
	},
	closed = {
		layers = { { s = "rustle", vol = 0.3, pitch = 1.3 }, { s = "noteE5", vol = 0.16, cut = 0.5 } },
		group = "ui",
	},
	look = { layers = { { s = "noteB5", vol = 0.2, cut = 0.6 } }, group = "ui", gap = 0.4 },
	swing = {
		layers = { { s = "groan", vol = 0.9 }, { s = "hinge", vol = 0.7, at = 0.3, pitch = 0.8 } },
		group = "big",
	},
	clap = { layers = { { s = "door", vol = 1.3, pitch = 0.8 }, { s = "deep", vol = 0.6, cut = 0.9 } }, group = "big" },
	palm = { layers = { { s = "body", vol = 0.5, pitch = 1.3 }, { s = "pane", vol = 0.3 } }, group = "ui" },
	wipe = {
		layers = { { s = "drag", vol = 0.6, pitch = 1.25 }, { s = "drag", vol = 0.5, at = 0.5, pitch = 1.1 } },
		group = "ui",
	},
	pour = {
		layers = {
			{ s = "gust", vol = 1.1 },
			{ s = "rustle", vol = 0.6, at = 0.3 },
			{ s = "rustle", vol = 0.5, at = 1.1 },
		},
		group = "big",
	},
	heap = { layers = { { s = "bag", vol = 0.8 }, { s = "rustle", vol = 0.9, at = 0.05 } }, group = "big" },
	over = {
		layers = {
			{ s = "chime", vol = 0.9, pitch = 0.6 },
			{ s = "noteG5", at = 0.5 },
			{ s = "noteB5", at = 0.9 },
			{ s = "noteD6", at = 1.3 },
			{ s = "noteG6", at = 1.9 },
		},
		group = "big",
		duck = 0.6,
		duckFor = 2,
	},
}
Sfx.setup(TAKES, RECIPES)
Sfx.room(0.5)

local music: { [string]: Sfx.Stream } = {
	title = Sfx.stream(LOOPS.title[1], "music", LOOPS.title[2]),
	house = Sfx.stream(LOOPS.house[1], "music", LOOPS.house[2]),
	["end"] = Sfx.stream(LOOPS.last[1], "music", LOOPS.last[2]),
}
local night = Sfx.stream(LOOPS.night[1], "amb", LOOPS.night[2])

function Sound.play(name: string, vol: number?, pitch: number?)
	Sfx.play(name, { vol = vol, pitch = pitch })
end

function Sound.at(name: string, at: Vector3, vol: number?, walls: number?, pitch: number?)
	Sfx.play(name, { at = at, vol = vol, walls = walls, pitch = pitch })
end

function Sound.music(mood: string?, seconds: number?)
	for name, s in music do
		s.level(if name == mood then 1 else 0, seconds or 2)
	end
end

function Sound.place(where: string, season: number)
	-- crickets in autumn, only a little wind in the snow
	night.level(if season == 1 then (if where == "title" then 1 else 0.35) else 0.08, 1.5)
	night.dull(0, if where == "title" then 0 else -6, if where == "title" then 0 else -16)
end

local beats = 0
local since = 0
function Sound.heart(strength: number)
	beats = math.max(beats, math.floor(4 + strength / 12))
	since = 9
end
local wind = 6
RunService.Heartbeat:Connect(function(dt)
	since += dt
	if beats > 0 and since > 0.62 + 0.45 / (beats + 1) then
		since = 0
		beats -= 1
		Sfx.play("heart", { vol = math.clamp(beats / 6, 0.15, 1) })
	end
	wind -= dt
	if wind < 0 then
		wind = 14 + math.random() * 16
		Sfx.play("windy", { vol = 0.6 })
	end
end)

function Sound.preload(seconds: number?)
	Sfx.preload(seconds)
end

return Sound
