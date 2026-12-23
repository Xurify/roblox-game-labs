--!strict
-- Every sound in the game. To swap one, change its number in Takes and run `python lab/sound_sheet.py`, which
-- measures the new recording and rewrites SoundFacts.luau and docs/sounds.md.
-- Takes: recordings that do the same job; one is picked at random and never twice in a row.
-- Cues: what the game asks for. `vol` is loudness, not a multiplier: 1 is as loud for every recording.

export type Layer = {
	take: string,
	vol: number,
	pitch: number?,
	at: number?, -- seconds after the start
	len: number?, -- fade out after this long
	min: number?, -- only from this much power up
}
export type Cue = {
	layers: { Layer },
	group: ("ui" | "world" | "big")?,
	jitter: number?, -- random pitch, 0.06 is natural
	gap: number?, -- fewest seconds between two
	duck: number?, -- how far the music steps back, 0 to 1
	duckTime: number?,
	far: boolean?, -- arrives later from further away
}

local Sounds = {}

Sounds.Takes = {
	-- weight
	thud = { 9116908193, 9116908273, 9116908179, 9116907950 },
	giant = { 9116477297, 9116478399, 9116908029 },
	foot = { 9118242144, 9118241906, 9118240835 },
	rubble = { 9118612670, 9118612942, 9118613455, 9118613697 },
	-- metal
	hammer = { 9125672726, 9125672562, 9125672731, 9125672551 },
	dent = { 9118269934, 9125819208, 9116673944, 9125819216 },
	slam = { 9116673678, 9116673944, 9116887596 },
	crash = { 9116546593, 9116546326, 9116546968, 9116547012 },
	plates = { 9118201103, 9118201789, 9116524438 },
	rip = { 9119952808, 9119952988, 9119952875 },
	twang = { 9116775177, 9116775508, 9116775915 },
	wreck = { 9118269493, 9120368953, 9120270679 },
	-- guns
	pop = { 9117841338, 9117841516, 9117847793 },
	nail = { 9117055782, 9117054206, 9117053526, 9117052716 },
	auto = { 9116360636, 9116361236, 9116360781, 9116360418 },
	blast = { 9113696198, 9113696749, 9113701277, 9113696197 },
	beam = { 9116236630, 9116235979, 9116233551 },
	lob = { 9114363548, 9114363540, 9120006500 },
	zap = { 9114277402, 9114277338, 9114277623, 9114277528 },
	bang = { 9113701389, 9113701324, 9113698184, 9113701797 },
	tail = { 9114224721, 9114361597, 9120705982 },
	-- the machine
	servo = { 9118370609, 9118354013, 9118341307 },
	air = { 9113058368, 9113058544, 9113058242 },
	hatch = { 9116644054, 9116742681, 9126144495 },
	latch = { 9116728376, 9116725218, 9116722779 },
	belt = { 9125921369, 9125921121 },
	crank = { 9116375769, 9116374818, 9116375871 },
	wrench = { 9117707273, 9117706848, 9117706213 },
	winch = { 9113766302, 9113766300, 9126234500 },
	switch = { 9120103801, 9120102763, 9120096636 },
	lever = { 9116260154, 9125626478, 9125626484 },
	swoosh = { 9126229255, 9120709477, 9125648149 },
	horn = { 9119077419 },
	horn2 = { 9114075649 },
	buzzer = { 9113085665 },
	spray = { 9120560491 },
	-- buttons and sheets: wood and small latches
	wood = { 9114072359, 9125654847, 9120888980 },
	knock = { 9113225986, 9113225979, 9120907511 },
	click = { 9119717523, 9119717529 },
	coin = { 9113849731, 9113849651, 9113849492 },
	bell = { 9125485591 },
	-- short pieces of music
	win = { 1844584698 },
	lose = { 1844442578 },
	-- long ones
	engine = { 9112919269 },
	birds = { 9116971178 },
	water = { 9120552671 },
	garageMusic = { 9043325535 },
	fightMusic = { 113554213644551 },
} :: { [string]: { number } }

Sounds.Cues = {
	-- buttons
	tap = { layers = { { take = "wood", vol = 0.3 } }, jitter = 0.05 },
	back = { layers = { { take = "wood", vol = 0.28, pitch = 0.75 } }, jitter = 0.04 },
	open = { layers = { { take = "swoosh", vol = 0.16, pitch = 1.3 }, { take = "wood", vol = 0.26, at = 0.12 } } },
	snap = { layers = { { take = "latch", vol = 0.34, pitch = 1.1, len = 0.3 } }, jitter = 0.05 },
	unsnap = { layers = { { take = "latch", vol = 0.26, pitch = 0.85, len = 0.3 } }, jitter = 0.05 },
	tick = { layers = { { take = "click", vol = 0.12 } }, gap = 0.05 },
	stamp = { layers = { { take = "knock", vol = 0.42 } }, jitter = 0.05, gap = 0.1 },
	count = { layers = { { take = "wood", vol = 0.36, pitch = 0.8 } }, gap = 0.1 },
	error = {
		layers = { { take = "wood", vol = 0.3, pitch = 0.55 }, { take = "wood", vol = 0.3, pitch = 0.5, at = 0.11 } },
		gap = 0.25,
	},
	coin = { layers = { { take = "coin", vol = 0.24 } }, jitter = 0.05, gap = 0.08 },
	reward = { layers = { { take = "bell", vol = 0.26 }, { take = "knock", vol = 0.3 } }, gap = 0.3 },
	spray = { layers = { { take = "spray", vol = 0.2, len = 0.5 } }, gap = 0.4 },
	refit = {
		layers = { { take = "wrench", vol = 0.26, len = 0.5 }, { take = "slam", vol = 0.45, at = 0.42 } },
		gap = 0.3,
	},
	wipe = {
		layers = { { take = "swoosh", vol = 0.3, pitch = 0.8 }, { take = "hatch", vol = 0.35, at = 0.29 } },
		gap = 0.3,
	},

	-- climbing in: belt, seat, hatch, then the engine catches
	seat = { layers = { { take = "foot", vol = 0.4 }, { take = "belt", vol = 0.22, at = 0.1, len = 0.4 } } },
	hatch = { layers = { { take = "hatch", vol = 0.55 }, { take = "thud", vol = 0.35 } }, gap = 0.3 },
	ignite = { layers = { { take = "crank", vol = 0.5 } }, group = "world", gap = 1 },
	lamp = { layers = { { take = "switch", vol = 0.2 } }, jitter = 0.05, gap = 0.12 },
	lever = { layers = { { take = "lever", vol = 0.36 } }, gap = 0.3 },
	whoosh = { layers = { { take = "swoosh", vol = 0.3 } }, jitter = 0.06 },
	boot = { layers = { { take = "crank", vol = 0.55 } }, group = "world", gap = 1 },

	-- walking
	stomp = {
		layers = {
			{ take = "thud", vol = 0.8 },
			{ take = "foot", vol = 0.3, pitch = 1.1 },
			{ take = "rubble", vol = 0.16, pitch = 1.3, at = 0.05, len = 0.5, min = 0.5 },
			{ take = "giant", vol = 0.7, at = 0.02, min = 0.75 },
		},
		jitter = 0.05,
		group = "world",
	},
	servo = { layers = { { take = "servo", vol = 0.2 } }, jitter = 0.06, gap = 0.8, group = "world" },
	dash = {
		layers = { { take = "air", vol = 0.3, len = 0.45 }, { take = "swoosh", vol = 0.35, pitch = 0.8 } },
		jitter = 0.05,
		group = "world",
	},
	dropin = {
		layers = {
			{ take = "giant", vol = 1 },
			{ take = "crash", vol = 0.55, len = 1.6 },
			{ take = "rubble", vol = 0.4, at = 0.12 },
		},
		gap = 0.5,
		group = "big",
		duck = 0.6,
		duckTime = 0.8,
	},

	-- guns, one voice each
	blaster = {
		layers = { { take = "pop", vol = 0.26, pitch = 0.8 }, { take = "nail", vol = 0.12, len = 0.1 } },
		jitter = 0.06,
		group = "world",
	},
	twin = { layers = { { take = "auto", vol = 0.3, len = 0.3 } }, jitter = 0.05, group = "world" },
	cannon = {
		layers = { { take = "blast", vol = 0.7 }, { take = "thud", vol = 0.45 } },
		jitter = 0.05,
		far = true,
		group = "world",
	},
	rail = {
		layers = { { take = "beam", vol = 0.55 }, { take = "blast", vol = 0.35, pitch = 1.2 } },
		jitter = 0.05,
		far = true,
		group = "world",
	},
	mortar = { layers = { { take = "lob", vol = 0.65 } }, jitter = 0.06, far = true, group = "world" },
	arc = { layers = { { take = "zap", vol = 0.36, len = 0.45 } }, jitter = 0.08, group = "world" },

	-- hits: a hammer on steel is yours landing on them, a dull dent is theirs landing on you
	hitmark = { layers = { { take = "hammer", vol = 0.26 } }, jitter = 0.08, group = "world" },
	hurt = {
		layers = { { take = "dent", vol = 0.55, pitch = 0.8 }, { take = "thud", vol = 0.45, min = 0.5 } },
		jitter = 0.06,
	},
	["break"] = { layers = { { take = "plates", vol = 0.42, len = 1 } }, jitter = 0.06, group = "world" },
	explosion = {
		layers = { { take = "bang", vol = 0.75 }, { take = "tail", vol = 0.4, at = 0.08, min = 0.6 } },
		jitter = 0.06,
		far = true,
		group = "world",
	},
	land = {
		layers = {
			{ take = "slam", vol = 0.7 },
			{ take = "plates", vol = 0.25, at = 0.15 },
			{ take = "thud", vol = 0.5 },
		},
		jitter = 0.06,
		group = "world",
	},
	alarm = {
		layers = { { take = "buzzer", vol = 0.2, len = 0.16 }, { take = "buzzer", vol = 0.2, len = 0.16, at = 0.26 } },
		gap = 2,
	},

	-- an arm: the shoulder rips, cables snap, it drops; then it flies over and is bolted on
	tearoff = {
		layers = {
			{ take = "rip", vol = 0.85, pitch = 0.85 },
			{ take = "wreck", vol = 0.8, at = 0.12 },
			{ take = "twang", vol = 0.35, pitch = 1.2, at = 0.2 },
			{ take = "giant", vol = 0.7, at = 0.12 },
		},
		gap = 0.3,
		group = "big",
		duck = 0.9,
		duckTime = 1,
	},
	reel = { layers = { { take = "winch", vol = 0.5, len = 0.7 } }, group = "big", duck = 0.9, duckTime = 0.9 },
	bolton = {
		layers = {
			{ take = "slam", vol = 0.95 },
			{ take = "giant", vol = 0.9 },
			{ take = "wrench", vol = 0.4, at = 0.22, len = 0.6 },
		},
		gap = 0.3,
		group = "big",
		duck = 0.9,
		duckTime = 1.2,
	},
	shear = {
		layers = { { take = "rip", vol = 0.6 }, { take = "plates", vol = 0.4, at = 0.1 } },
		gap = 0.1,
		group = "big",
		duck = 0.6,
	},
	magnet = {
		layers = { { take = "winch", vol = 0.35, len = 0.34 }, { take = "slam", vol = 0.6, at = 0.34 } },
		group = "world",
	},
	swing = { layers = { { take = "swoosh", vol = 0.5, pitch = 0.6 } }, jitter = 0.05, group = "world" },
	clubhit = {
		layers = {
			{ take = "wreck", vol = 0.8 },
			{ take = "giant", vol = 0.8 },
			{ take = "plates", vol = 0.3, at = 0.25 },
		},
		group = "big",
		duck = 0.7,
		duckTime = 0.5,
	},

	-- the big answers
	kill = {
		layers = {
			{ take = "crash", vol = 0.8 },
			{ take = "bang", vol = 0.7 },
			{ take = "tail", vol = 0.45, at = 0.1 },
		},
		group = "big",
		duck = 0.6,
		duckTime = 0.8,
	},
	lost = { layers = { { take = "slam", vol = 0.4, pitch = 0.7 } }, gap = 0.4 },
	go = { layers = { { take = "knock", vol = 0.5 }, { take = "thud", vol = 0.5 } }, group = "big" },
	horn = { layers = { { take = "horn", vol = 0.5, len = 2 } }, gap = 1.5, group = "big", duck = 0.5, duckTime = 1.5 },
	rivalhorn = { layers = { { take = "horn2", vol = 0.34, pitch = 0.7, len = 1.8 } }, gap = 1.5, group = "big" },
	logo = {
		layers = { { take = "slam", vol = 0.7 }, { take = "giant", vol = 0.6 } },
		group = "big",
		duck = 0.6,
		duckTime = 0.8,
	},
	win = { layers = { { take = "win", vol = 0.5 } }, group = "big", duck = 1, duckTime = 4 },
	lose = { layers = { { take = "lose", vol = 0.42 } }, group = "big", duck = 1, duckTime = 3.5 },
} :: { [string]: Cue }

return Sounds
