--!strict
-- Written by _kit/foundry/build.py. The recordings are in assets/audio.
-- To hear them in game: upload assets/audio/sounds.ogg and assets/audio/music.ogg at
-- create.roblox.com > Creations > Audio, then put the two asset numbers in id and musicId.
-- While they are 0 the game plays its built-in sounds instead.
export type Slice = { number }

-- start, length, volume, takes (takes lie one after another, 0.1 s apart)
local slices: { [string]: Slice } = {
	bell = { 0.1000, 3.1320, 0.55, 1 },
	breach = { 3.3320, 2.1977, 0.95, 2 },
	brush = { 7.9273, 0.3381, 0.34, 3 },
	built = { 9.2417, 2.6021, 0.85, 1 },
	buy = { 11.9438, 0.6511, 0.45, 1 },
	cannon = { 12.6949, 4.1557, 1.15, 3 },
	castOff = { 25.4619, 2.9713, 0.8, 1 },
	charted = { 28.5332, 4.1545, 0.95, 1 },
	cheer = { 32.7877, 2.5373, 0.7, 1 },
	clean = { 35.4250, 2.4957, 0.6, 1 },
	clink = { 38.0207, 0.5052, 0.35, 3 },
	coin = { 39.8363, 0.6623, 0.4, 2 },
	crack = { 41.3609, 1.5416, 0.65, 3 },
	creak = { 46.2856, 1.4711, 0.35, 3 },
	deny = { 50.9990, 0.2776, 0.4, 1 },
	fanfare = { 51.3766, 3.4040, 0.85, 1 },
	grapple = { 54.8806, 0.8054, 0.7, 2 },
	hammer = { 56.6915, 0.5186, 0.5, 3 },
	homeward = { 58.5473, 4.3278, 0.6, 1 },
	hover = { 62.9751, 0.1379, 0.16, 3 },
	hullGroan = { 63.6889, 2.0475, 0.3, 3 },
	hurt = { 70.1314, 1.5165, 0.8, 3 },
	lanternFlame = { 74.9809, 1.5434, 0.5, 2 },
	lanternHome = { 78.2678, 2.8759, 0.55, 1 },
	lanternLeft = { 81.2436, 2.0582, 0.45, 1 },
	leapOff = { 83.4018, 4.4947, 0.7, 2 },
	luff = { 92.5913, 1.7991, 0.4, 4 },
	page = { 100.1878, 0.3958, 0.35, 3 },
	rare = { 101.6751, 3.5271, 0.7, 1 },
	reward = { 105.3022, 2.7571, 0.6, 1 },
	roar = { 108.1593, 6.9849, 1, 1 },
	ropeSnap = { 115.2442, 1.6140, 0.6, 3 },
	sail = { 120.3862, 0.9390, 0.6, 2 },
	sailsFill = { 122.4642, 5.1846, 0.8, 1 },
	shipBell = { 127.7488, 1.9760, 0.55, 1 },
	shut = { 129.8248, 0.5906, 0.45, 2 },
	splat = { 131.2060, 0.5081, 0.45, 2 },
	stow = { 132.4222, 0.3000, 0.5, 3 },
	sum = { 133.6222, 2.6129, 0.7, 1 },
	sunk = { 136.3350, 5.1854, 1.1, 1 },
	swing = { 141.6204, 0.2822, 0.42, 3 },
	tally = { 142.7672, 0.6393, 0.4, 1 },
	tap = { 143.5064, 0.3291, 0.32, 3 },
	thunder = { 144.7937, 4.4799, 0.95, 2 },
	warn = { 153.9535, 1.4706, 0.5, 1 },
	whale = { 155.5241, 6.9850, 1, 1 },
	whoosh = { 162.6092, 1.9107, 0.4, 3 },
	wrench = { 168.6413, 0.9395, 0.5, 3 },
	amb = { 171.8599, 16.0000, 1, 1 },
	amb2 = { 188.1599, 16.0000, 1, 1 },
}

local tracks: { [string]: Slice } = {
	["main+"] = { 0.2500, 58.3784 },
	main = { 59.2284, 58.3784 },
}

return { id = 0, musicId = 0, slices = slices, tracks = tracks }
