--!strict
-- Written by _kit/foundry/build.py. The recordings are in assets/audio.
-- To hear them in game: upload assets/audio/sounds.ogg and assets/audio/music.ogg at
-- create.roblox.com > Creations > Audio, then put the two asset numbers in id and musicId.
-- While they are 0 the game plays its built-in sounds instead.
export type Slice = { number }

-- start, length, volume, takes (takes lie one after another, 0.1 s apart)
local slices: { [string]: Slice } = {
	alarm = { 0.1000, 3.4307, 0.7, 1 },
	bonk = { 3.6307, 0.2535, 0.75, 3 },
	brass = { 4.6913, 3.7276, 0.6, 1 },
	bubble = { 8.5189, 0.3104, 0.26, 5 },
	cheer = { 10.5710, 3.3189, 0.6, 3 },
	clap = { 20.8276, 3.5490, 0.7, 2 },
	clunk = { 28.1256, 2.4364, 0.7, 2 },
	count = { 33.1984, 0.2300, 0.42, 2 },
	deny = { 33.8583, 0.3000, 0.35, 1 },
	ding = { 34.2583, 1.5683, 0.45, 1 },
	doom = { 35.9266, 5.4275, 0.75, 1 },
	drumroll = { 41.4540, 2.5624, 0.7, 1 },
	exit = { 44.1164, 2.6635, 0.5, 3 },
	fanfare = { 52.4071, 4.3296, 0.8, 1 },
	flutter = { 56.8366, 0.4592, 0.35, 2 },
	gasp = { 57.9550, 2.1802, 0.7, 2 },
	glow = { 62.5154, 3.9866, 0.3, 1 },
	grand = { 66.6020, 4.6220, 0.85, 1 },
	hover = { 71.3240, 0.0500, 0.18, 3 },
	impact = { 71.7740, 0.4106, 0.75, 3 },
	knock = { 73.3058, 0.1255, 0.5, 3 },
	ko = { 73.9822, 2.6603, 0.95, 2 },
	laugh = { 79.5028, 3.2317, 0.65, 2 },
	launch = { 86.1661, 0.8000, 0.85, 2 },
	onair = { 87.9661, 3.0703, 0.7, 1 },
	ouch = { 91.1364, 0.2584, 0.5, 3 },
	plop = { 92.2116, 0.3355, 0.55, 3 },
	poof = { 93.5180, 0.4167, 0.5, 2 },
	press = { 94.5515, 0.0800, 0.32, 3 },
	ready = { 95.0915, 1.3222, 0.55, 1 },
	reward = { 96.5137, 1.5350, 0.7, 1 },
	rival = { 98.1487, 2.5922, 0.66, 1 },
	roll = { 100.8409, 0.6987, 0.4, 1 },
	sadTrombone = { 101.6397, 2.8808, 0.65, 1 },
	slab = { 104.6205, 0.4500, 0.75, 2 },
	slam = { 105.7205, 2.4407, 0.75, 2 },
	static = { 110.8020, 0.4500, 0.3, 2 },
	sting = { 111.9020, 2.4256, 0.8, 1 },
	swing = { 114.4276, 0.2834, 0.45, 3 },
	thump = { 115.5779, 0.3500, 0.65, 3 },
	ticket = { 116.9279, 0.3000, 0.4, 2 },
	trunk = { 117.7279, 0.6802, 0.65, 2 },
	vote = { 119.2884, 0.5058, 0.4, 2 },
	wah = { 120.4999, 3.5475, 0.62, 1 },
	whistle = { 124.1473, 2.2056, 0.45, 2 },
	whoosh = { 128.7586, 0.2837, 0.45, 3 },
	wrap = { 129.9098, 3.1975, 0.62, 1 },
	amb = { 133.3073, 12.0000, 1, 1 },
	amb2 = { 145.6073, 16.0000, 1, 1 },
}

local tracks: { [string]: Slice } = {
	["main+"] = { 0.2500, 55.3846 },
	main = { 56.2346, 55.3846 },
}

return { id = 0, musicId = 0, slices = slices, tracks = tracks }
