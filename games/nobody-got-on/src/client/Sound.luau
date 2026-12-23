--!strict
--[[ Sound: everything you hear, all of it real recordings (creator "ProSoundEffects") and licensed music (APM Music).
Every asset number of the game is in this file. docs/sounds.md says what each one is.
This is the first set, made only from recordings we already measured for The Way You Came. A real engine, a real horn, rain
and music of its own are still missing.

  Sound.play(name, volume?)            in your ears
  Sound.at(name, position, volume?)    in the world, quieter with distance
  Sound.music(where?)                  "depot", "road", "stop" or nil
  Sound.has(name), Sound.names
]]
local Sfx = require(script.Parent.SoundKit)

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
	limbs = {
		{ 9117974962, 0.06, 0.28, 2.55 },
		{ 9117974962, 0.62, 0.20, 2.42 },
		{ 9117974962, 1.14, 0.24, 3.06 },
		{ 9117975079, 0.00, 0.25, 2.58 },
		{ 9117975482, 0.58, 0.24, 4.61 },
		{ 9117974855, 0.92, 0.18, 2.51 },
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
	scrape = {
		{ 9113776610, 0.12, 0.38, 1.04 },
		{ 9113776616, 0.15, 0.43, 0.56 },
		{ 9113776775, 0.08, 0.67, 0.55 },
		{ 9113597285, 0.74, 0.56, 0.95 },
		{ 9113597177, 0.75, 0.55, 0.80 },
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
	pour = {
		{ 9119034358, 0.43, 0.52, 1.04 },
		{ 9119034605, 0.15, 0.60, 1.51 },
		{ 9119034593, 0.41, 0.54, 1.44 },
		{ 9117268552, 0.04, 0.66, 3.57 },
		{ 9114768379, 0.00, 0.65, 2.19 },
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
	noteG6 = {
		{ 9117042460, 0.70, 2.59, 0.73 },
	},
	noteD7 = {
		{ 9117040764, 0.74, 2.59, 0.48 },
	},
}

-- long ones that loop: { asset, level }
local LOOPS = {
	depot = { 9044807803, 0.45 }, -- Wind-Up Birdsong
	road = { 9040115499, 0.3 }, -- Transparencies 3
	night = { 9112764558, 3 }, -- Crickets Night 2
}

local RECIPES: { [string]: Sfx.Recipe } = {
	step = {
		group = "step",
		jitter = 0.07,
		layers = { { s = "foot", vol = 0.42, dull = 5 }, { s = "plank", vol = 0.12, dull = 12, pitch = 0.8 } },
	},
	-- the bus
	dooropen = {
		reach = 90,
		layers = {
			{ s = "bolt", vol = 0.6 },
			{ s = "hinge", vol = 0.4, at = 0.12, pitch = 1.1 },
			{ s = "whirr", vol = 0.25, at = 0.05, pitch = 1.3 },
		},
	},
	doorshut = { reach = 90, layers = { { s = "door", vol = 0.7, pitch = 1.05 }, { s = "bolt", vol = 0.4, at = 0.3 } } },
	seat = { reach = 40, layers = { { s = "cloth", vol = 0.5 }, { s = "spring", vol = 0.08, at = 0.06, pitch = 0.8 } } },
	engine = {
		reach = 90,
		layers = {
			{ s = "ratchet", vol = 0.35, dull = 8, pitch = 0.6, cut = 1.4 },
			{ s = "clunk", vol = 0.5, at = 0.9, pitch = 0.8 },
		},
	},
	brake = {
		reach = 90,
		gap = 0.6,
		layers = {
			{ s = "sink", vol = 0.4, dull = 5, pitch = 1.2, cut = 1.2 },
			{ s = "clunk", vol = 0.45, at = 0.9, pitch = 0.7 },
		},
	},
	horn = {
		reach = 220,
		gap = 0.8,
		layers = { { s = "bell", vol = 0.7, pitch = 0.8 }, { s = "bell", vol = 0.55, at = 0.28, pitch = 0.8 } },
	},
	bell = { reach = 90, layers = { { s = "bell", vol = 0.8 }, { s = "bell", vol = 0.4, at = 0.16, pitch = 1.12 } } },
	rattle = {
		reach = 60,
		layers = {
			{ s = "teeth", vol = 0.6, pitch = 0.7 },
			{ s = "ratchet", vol = 0.3, dull = 5, cut = 0.8 },
			{ s = "teeth", vol = 0.5, at = 0.5, pitch = 0.75 },
		},
	},
	bump = {
		jitter = 0.08,
		layers = {
			{ s = "deep", vol = 0.55, cut = 0.6 },
			{ s = "door", vol = 0.3, pitch = 0.7 },
			{ s = "jingle", vol = 0.2, at = 0.05 },
		},
	},
	creak = {
		jitter = 0.08,
		reach = 46,
		layers = { { s = "floor", vol = 0.5 }, { s = "timber", vol = 0.25, at = 0.1 } },
	},
	blink = { layers = { { s = "click", vol = 0.6, pitch = 0.7 }, { s = "low", vol = 0.35, cut = 1.2 } } },
	near = { layers = { { s = "low", vol = 0.55, cut = 3 }, { s = "scrape", vol = 0.2, at = 0.2, pitch = 0.6 } } },
	lampout = { layers = { { s = "clunk", vol = 0.5, pitch = 0.75 }, { s = "click", vol = 0.4, pitch = 0.6 } } },
	lost = { group = "big", duck = 0.9, duckFor = 3, layers = { { s = "deep", vol = 0.8 }, { s = "low", vol = 0.6 } } },
	-- passengers
	aboard = { reach = 60, layers = { { s = "noteE5", vol = 0.3 }, { s = "noteB5", vol = 0.3, at = 0.1 } } },
	sit = { jitter = 0.08, reach = 40, layers = { { s = "cloth", vol = 0.4 }, { s = "plank", vol = 0.15, at = 0.05 } } },
	want_cold = {
		jitter = 0.06,
		reach = 46,
		layers = { { s = "limbs", vol = 0.35, pitch = 1.4 }, { s = "limbs", vol = 0.25, at = 0.14, pitch = 1.5 } },
	},
	want_thirst = {
		jitter = 0.06,
		reach = 46,
		layers = { { s = "chip", vol = 0.5 }, { s = "chip", vol = 0.4, at = 0.18 } },
	},
	want_dark = {
		jitter = 0.06,
		reach = 46,
		layers = { { s = "noteB5", vol = 0.16, pitch = 0.75 }, { s = "noteE5", vol = 0.16, at = 0.2, pitch = 0.75 } },
	},
	take_tea = { layers = { { s = "pour", vol = 0.4, cut = 0.7 }, { s = "chip", vol = 0.4, at = 0.5 } } },
	take_blanket = { layers = { { s = "cloth", vol = 0.6 } } },
	take_lamp = { layers = { { s = "jingle", vol = 0.35 }, { s = "click", vol = 0.3, at = 0.08 } } },
	put = { layers = { { s = "press", vol = 0.4 } } },
	spill = { layers = { { s = "scatter", vol = 0.4, pitch = 1.3 }, { s = "pour", vol = 0.3, at = 0.05, cut = 0.5 } } },
	give_tea = { reach = 40, layers = { { s = "chip", vol = 0.5 }, { s = "noteG5", vol = 0.2, at = 0.08 } } },
	give_blanket = { reach = 40, layers = { { s = "cloth", vol = 0.6 }, { s = "noteE5", vol = 0.2, at = 0.08 } } },
	give_lamp = { reach = 40, layers = { { s = "jingle", vol = 0.3 }, { s = "noteD5", vol = 0.2, at = 0.08 } } },
	content = { reach = 40, layers = { { s = "noteG5", vol = 0.2 }, { s = "noteD6", vol = 0.2, at = 0.12 } } },
	reveal = {
		group = "big",
		duck = 0.7,
		duckFor = 2,
		layers = {
			{ s = "low", vol = 0.6 },
			{ s = "groan", vol = 0.5, at = 0.1, pitch = 0.6 },
			{ s = "limbs", vol = 0.4, at = 0.4, pitch = 0.7 },
		},
	},
	sad = { reach = 60, layers = { { s = "noteE5", vol = 0.3 }, { s = "noteD5", vol = 0.3, at = 0.25 } } },
	-- the fork, the end
	fork = { layers = { { s = "noteG5", vol = 0.3 }, { s = "noteD6", vol = 0.3, at = 0.14 } } },
	way = { layers = { { s = "press", vol = 0.6 }, { s = "noteG6", vol = 0.2, at = 0.05 } } },
	coin = { group = "ui", jitter = 0.04, layers = { { s = "chip", vol = 0.5 }, { s = "noteD6", vol = 0.18 } } },
	buy = {
		group = "ui",
		layers = {
			{ s = "jingle", vol = 0.5 },
			{ s = "noteG5", vol = 0.25, at = 0.1 },
			{ s = "noteD6", vol = 0.25, at = 0.2 },
		},
	},
	won = {
		group = "ui",
		layers = {
			{ s = "noteG5", vol = 0.3 },
			{ s = "noteB5", vol = 0.3, at = 0.12 },
			{ s = "noteD6", vol = 0.3, at = 0.24 },
			{ s = "noteG6", vol = 0.3, at = 0.4 },
		},
	},
	regular = {
		group = "ui",
		layers = {
			{ s = "noteD6", vol = 0.3, at = 0.6 },
			{ s = "noteG6", vol = 0.3, at = 0.72 },
			{ s = "noteD7", vol = 0.3, at = 0.84 },
		},
	},
	gone = { group = "ui", layers = { { s = "noteD5", vol = 0.3, pitch = 0.75 } } },
	no = { group = "ui", gap = 0.3, layers = { { s = "press", vol = 0.4, pitch = 0.7 } } },
}

Sfx.setup(TAKES, RECIPES)
Sound.names = {} :: { string }
for n in RECIPES do
	table.insert(Sound.names, n)
end
table.sort(Sound.names)

function Sound.has(name: string): boolean
	return RECIPES[name] ~= nil
end
function Sound.play(name: string, volume: number?)
	Sfx.play(name, { vol = volume })
end
function Sound.at(name: string, position: Vector3, volume: number?)
	Sfx.play(name, { at = position, vol = volume })
end

local tracks: { [string]: Sfx.Stream } = {}
local night = Sfx.stream(LOOPS.night[1], "amb", LOOPS.night[2])
for _, name in { "depot", "road" } do
	local l = LOOPS[name]
	tracks[name] = Sfx.stream(l[1], "music", l[2])
end
function Sound.music(where: string?)
	for name, track in tracks do
		track.level(if name == where then 1 else 0, 2.5)
	end
	night.level(if where == "stop" or where == "depot" then 1 elseif where == "road" then 0.35 else 0, 1.5)
end

Sound.report = Sfx.report
Sfx.room(0.4)
task.spawn(Sfx.preload, 20)

return Sound
