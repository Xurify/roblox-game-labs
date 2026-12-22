--!strict
-- Written by _kit/foundry/build.py. The recordings are in assets/audio.
-- To hear them in game: run _kit/foundry/upload.py, or upload assets/audio/sounds.ogg and music.ogg at
-- create.roblox.com > Creations > Audio and put the two asset numbers in id and musicId.
-- While they are 0 the game plays its built-in sounds instead.
export type Slice = { number }

-- start, length, volume, takes (takes lie one after another, 0.1 s apart)
local slices: { [string]: Slice } = {
	alarm = { 0.1000, 3.4307, 0.7, 1 },
	back = { 3.6307, 0.1600, 0.3, 2 },
	bonk = { 4.1507, 0.2535, 0.75, 3 },
	brass = { 5.2113, 3.7276, 0.6, 1 },
	bubble = { 9.0389, 0.3104, 0.26, 5 },
	cheer = { 11.0910, 3.3189, 0.6, 3 },
	clap = { 21.3476, 3.5490, 0.7, 2 },
	clunk = { 28.6456, 2.4364, 0.7, 2 },
	coin = { 33.7184, 0.8251, 0.36, 2 },
	count = { 35.5685, 0.2300, 0.42, 2 },
	deny = { 36.2285, 0.3000, 0.35, 1 },
	ding = { 36.6285, 1.5683, 0.45, 1 },
	doom = { 38.2967, 5.4275, 0.75, 1 },
	drumroll = { 43.8242, 2.5624, 0.7, 1 },
	exit = { 46.4866, 2.6635, 0.5, 3 },
	fanfare = { 54.7772, 4.3296, 0.8, 1 },
	flutter = { 59.2068, 0.4592, 0.35, 2 },
	gasp = { 60.3251, 2.1802, 0.7, 2 },
	glow = { 64.8855, 3.9866, 0.3, 1 },
	go = { 68.9722, 2.5339, 0.75, 1 },
	grand = { 71.6061, 4.6220, 0.85, 1 },
	hover = { 76.3280, 0.0500, 0.18, 3 },
	impact = { 76.7780, 0.4106, 0.75, 3 },
	knock = { 78.3098, 0.1255, 0.5, 3 },
	ko = { 78.9863, 2.6603, 0.95, 2 },
	laugh = { 84.5068, 3.2317, 0.65, 2 },
	launch = { 91.1702, 0.8000, 0.85, 2 },
	onair = { 92.9702, 3.0703, 0.7, 1 },
	open = { 96.1405, 0.9853, 0.4, 1 },
	ouch = { 97.2257, 0.2584, 0.5, 3 },
	plop = { 98.3009, 0.3355, 0.55, 3 },
	poof = { 99.6073, 0.4167, 0.5, 2 },
	press = { 100.6408, 0.0800, 0.32, 3 },
	ready = { 101.1808, 1.3222, 0.55, 1 },
	reward = { 102.6030, 1.5350, 0.7, 1 },
	rival = { 104.2380, 2.5922, 0.66, 1 },
	roll = { 106.9302, 0.6987, 0.4, 1 },
	sadTrombone = { 107.7290, 2.8808, 0.65, 1 },
	slab = { 110.7098, 0.4500, 0.75, 2 },
	slam = { 111.8098, 2.4407, 0.75, 2 },
	static = { 116.8913, 0.4500, 0.3, 2 },
	sting = { 117.9913, 2.4256, 0.8, 1 },
	swing = { 120.5169, 0.2834, 0.45, 3 },
	tap = { 121.6672, 0.0820, 0.3, 3 },
	thump = { 122.2132, 0.3500, 0.65, 3 },
	ticket = { 123.5632, 0.3000, 0.4, 2 },
	trunk = { 124.3632, 0.6802, 0.65, 2 },
	vote = { 125.9237, 0.5058, 0.4, 2 },
	wah = { 127.1352, 3.5475, 0.62, 1 },
	whistle = { 130.7826, 2.2056, 0.45, 2 },
	whoosh = { 135.3939, 0.2837, 0.45, 3 },
	wrap = { 136.5451, 3.1975, 0.62, 1 },
	amb = { 139.9426, 12.0000, 1, 1 },
	amb2 = { 152.2426, 16.0000, 1, 1 },
}

local tracks: { [string]: Slice } = {
	["main+"] = { 0.2500, 55.3846 },
	main = { 56.2346, 55.3846 },
}

return { id = 0, musicId = 0, slices = slices, tracks = tracks }
