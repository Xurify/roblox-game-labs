--!strict
-- Written by _kit/foundry/build.py. The recordings are in assets/audio.
-- To hear them in game: upload assets/audio/sounds.ogg and assets/audio/music.ogg at
-- create.roblox.com > Creations > Audio, then put the two asset numbers in id and musicId.
-- While they are 0 the game plays its built-in sounds instead.
export type Slice = { number }

-- start, length, volume, takes (takes lie one after another, 0.1 s apart)
local slices: { [string]: Slice } = {
	Fire = { 0.1000, 1.8756, 0.75, 2 },
	Frost = { 4.0512, 1.6621, 0.7, 2 },
	Stone = { 7.5755, 1.7276, 0.8, 2 },
	Storm = { 11.2308, 3.6296, 0.8, 2 },
	Toxic = { 18.6900, 0.8113, 0.65, 2 },
	Wind = { 20.5127, 1.9906, 0.65, 2 },
	bank = { 24.6940, 2.1007, 0.7, 1 },
	bell = { 26.8947, 1.5761, 0.45, 1 },
	blast = { 28.5708, 4.0816, 1.1, 2 },
	brush = { 36.9340, 0.2996, 0.3, 3 },
	chapel = { 38.1329, 5.9035, 0.25, 1 },
	coin = { 44.1363, 0.7498, 0.4, 3 },
	crackle = { 46.6858, 0.5974, 0.4, 2 },
	dash = { 48.0807, 0.3095, 0.45, 3 },
	defeat = { 49.3091, 3.5521, 0.75, 1 },
	discover = { 52.9612, 3.0418, 0.75, 1 },
	dull = { 56.1030, 0.1800, 0.4, 3 },
	fallen = { 56.9430, 3.4660, 0.75, 1 },
	foot = { 60.5090, 0.1000, 0.18, 5 },
	forge = { 61.5090, 2.7069, 0.8, 1 },
	freeze = { 64.3159, 1.8318, 0.6, 3 },
	gull = { 70.1112, 3.8568, 0.16, 3 },
	hop = { 81.9817, 0.1800, 0.3, 3 },
	knock = { 82.8217, 0.1365, 0.35, 3 },
	land = { 83.5311, 0.2000, 0.36, 3 },
	mix = { 84.4311, 0.3334, 0.45, 2 },
	mutation = { 85.2980, 3.8234, 0.95, 1 },
	near = { 89.2214, 1.1973, 0.4, 1 },
	ouch = { 90.5187, 0.2591, 0.45, 3 },
	page = { 91.5961, 0.3171, 0.35, 3 },
	press = { 92.8474, 0.1876, 0.35, 3 },
	reward = { 93.7102, 3.0899, 0.6, 1 },
	shatter = { 96.9001, 1.9740, 0.85, 2 },
	shut = { 101.0481, 0.1869, 0.4, 2 },
	spark = { 101.6220, 2.3323, 0.5, 1 },
	splash = { 104.0543, 1.6158, 0.7, 2 },
	start = { 107.4859, 2.8360, 0.85, 1 },
	steam = { 110.4220, 1.9416, 0.6, 2 },
	thunder = { 114.5052, 4.5433, 0.9, 2 },
	tick = { 123.7917, 0.0737, 0.22, 3 },
	tile = { 124.3127, 0.7000, 0.45, 3 },
	trophy = { 126.7127, 2.7580, 0.6, 1 },
	unlock = { 129.5707, 2.4676, 0.75, 1 },
	victory = { 132.1382, 4.3036, 0.95, 1 },
	vortex = { 136.5419, 1.7720, 0.75, 2 },
	voyage = { 140.2858, 2.9522, 0.7, 1 },
	warn = { 143.3379, 0.4325, 0.45, 1 },
	amb = { 143.9704, 18.0000, 1, 1 },
	amb2 = { 162.2704, 14.0000, 1, 1 },
}

local tracks: { [string]: Slice } = {
	["main+"] = { 0.2500, 57.1429 },
	main = { 57.9929, 57.1429 },
}

return { id = 0, musicId = 0, slices = slices, tracks = tracks }
