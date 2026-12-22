--!strict
-- Written by _kit/foundry/build.py. The recordings are in assets/audio.
-- To hear them in game: upload assets/audio/sounds.ogg and assets/audio/music.ogg at
-- create.roblox.com > Creations > Audio, then put the two asset numbers in id and musicId.
-- While they are 0 the game plays its built-in sounds instead.
export type Slice = { number }

-- start, length, volume, takes (takes lie one after another, 0.1 s apart)
local slices: { [string]: Slice } = {
	back = { 0.1000, 0.2965, 0.3, 2 },
	bellows = { 0.8930, 1.8818, 0.7, 2 },
	bigBell = { 4.8566, 7.1415, 1.1, 1 },
	chain = { 12.0981, 1.4480, 0.55, 3 },
	charge = { 16.7420, 1.5000, 0.5, 1 },
	clang = { 18.3420, 1.1967, 0.7, 3 },
	clangUi = { 22.2322, 0.3000, 0.4, 3 },
	coin = { 23.4322, 0.5174, 0.42, 4 },
	error = { 25.9018, 0.3234, 0.45, 1 },
	explosion = { 26.3253, 2.6742, 1.1, 2 },
	golemPop = { 31.8737, 1.7867, 0.85, 2 },
	greatSlam = { 35.6471, 2.9067, 1.2, 2 },
	heavyHit = { 41.6606, 2.0742, 0.95, 3 },
	hit = { 48.1833, 1.2651, 0.65, 4 },
	horn = { 53.6436, 3.4282, 0.95, 1 },
	hover = { 57.1718, 0.0800, 0.16, 3 },
	impPop = { 57.7118, 0.2900, 0.6, 3 },
	launch = { 58.8818, 0.7261, 0.75, 2 },
	open = { 60.5340, 1.4547, 0.45, 1 },
	ouch = { 62.0887, 0.2591, 0.5, 3 },
	reward = { 63.1659, 2.9659, 0.75, 1 },
	roar = { 66.2318, 2.7825, 1, 2 },
	scrap = { 71.9967, 1.4954, 0.5, 3 },
	snuff = { 76.7828, 1.2010, 0.55, 2 },
	stamp = { 79.3849, 1.3266, 0.75, 2 },
	strike = { 82.2380, 1.5642, 0.8, 4 },
	strikeBig = { 88.8950, 2.1917, 1.05, 2 },
	swingAir = { 93.4785, 0.3210, 0.5, 3 },
	tap = { 94.7416, 0.2158, 0.32, 4 },
	tapUi = { 96.0049, 0.1256, 0.3, 3 },
	warn = { 96.6817, 0.9905, 0.45, 1 },
	whoosh = { 97.7721, 0.3023, 0.5, 3 },
	amb = { 99.0789, 14.0000, 1, 1 },
	amb2 = { 113.3789, 14.0000, 1, 1 },
}

local tracks: { [string]: Slice } = {
	["main+"] = { 0.2500, 51.4286 },
	main = { 52.2786, 51.4286 },
}

return { id = 0, musicId = 0, slices = slices, tracks = tracks }
