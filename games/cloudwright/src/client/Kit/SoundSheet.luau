--!strict
-- Written by _kit/foundry/build.py. The recordings are in assets/audio.
-- To hear them in game: run _kit/foundry/upload.py, or upload assets/audio/sounds.ogg and music.ogg at
-- create.roblox.com > Creations > Audio and put the two asset numbers in id and musicId.
-- While they are 0 the game plays its built-in sounds instead.
export type Slice = { number }

-- start, length, volume, takes (takes lie one after another, 0.1 s apart)
local slices: { [string]: Slice } = {
	back = { 0.1000, 0.2100, 0.32, 2 },
	bell = { 0.7200, 3.1320, 0.55, 1 },
	breach = { 3.9520, 2.1977, 0.95, 2 },
	brush = { 8.5473, 0.3381, 0.34, 3 },
	built = { 9.8617, 2.6021, 0.85, 1 },
	buy = { 12.5638, 0.6511, 0.45, 1 },
	cannon = { 13.3149, 4.1557, 1.15, 3 },
	castOff = { 26.0819, 2.9713, 0.8, 1 },
	charted = { 29.1532, 4.1545, 0.95, 1 },
	cheer = { 33.4077, 2.5373, 0.7, 1 },
	clean = { 36.0450, 2.4957, 0.6, 1 },
	clink = { 38.6407, 0.5052, 0.35, 3 },
	coin = { 40.4563, 0.6623, 0.4, 2 },
	crack = { 41.9809, 1.5416, 0.65, 3 },
	creak = { 46.9056, 1.4711, 0.35, 3 },
	deny = { 51.6190, 0.2776, 0.4, 1 },
	fanfare = { 51.9966, 3.4040, 0.85, 1 },
	grapple = { 55.5006, 0.8054, 0.7, 2 },
	hammer = { 57.3115, 0.5186, 0.5, 3 },
	homeward = { 59.1673, 4.3278, 0.6, 1 },
	hover = { 63.5951, 0.1379, 0.16, 3 },
	hullGroan = { 64.3089, 2.0475, 0.3, 3 },
	hurt = { 70.7514, 1.5165, 0.8, 3 },
	lanternFlame = { 75.6009, 1.5434, 0.5, 2 },
	lanternHome = { 78.8878, 2.8759, 0.55, 1 },
	lanternLeft = { 81.8636, 2.0582, 0.45, 1 },
	leapOff = { 84.0218, 4.4947, 0.7, 2 },
	luff = { 93.2113, 1.7991, 0.4, 4 },
	open = { 100.8078, 0.8236, 0.4, 2 },
	page = { 102.6550, 0.3958, 0.35, 3 },
	rare = { 104.1423, 3.5271, 0.7, 1 },
	reward = { 107.7693, 2.7571, 0.6, 1 },
	roar = { 110.6265, 6.9849, 1, 1 },
	ropeSnap = { 117.7113, 1.6140, 0.6, 3 },
	sail = { 122.8534, 0.9390, 0.6, 2 },
	sailsFill = { 124.9314, 5.1846, 0.8, 1 },
	shipBell = { 130.2160, 1.9760, 0.55, 1 },
	shut = { 132.2920, 0.5906, 0.45, 2 },
	splat = { 133.6732, 0.5081, 0.45, 2 },
	stow = { 134.8893, 0.3000, 0.5, 3 },
	sum = { 136.0893, 2.6129, 0.7, 1 },
	sunk = { 138.8022, 5.1854, 1.1, 1 },
	swing = { 144.0876, 0.2822, 0.42, 3 },
	tally = { 145.2343, 0.6393, 0.4, 1 },
	tap = { 145.9736, 0.3291, 0.32, 3 },
	thunder = { 147.2608, 4.4799, 0.95, 2 },
	warn = { 156.4207, 1.4706, 0.5, 1 },
	whale = { 157.9913, 6.9850, 1, 1 },
	whoosh = { 165.0763, 1.9107, 0.4, 3 },
	wrench = { 171.1085, 0.9395, 0.5, 3 },
	amb = { 174.3270, 16.0000, 1, 1 },
	amb2 = { 190.6270, 16.0000, 1, 1 },
}

local tracks: { [string]: Slice } = {
	["main+"] = { 0.2500, 58.3784 },
	main = { 59.2284, 58.3784 },
}

return { id = 0, musicId = 0, slices = slices, tracks = tracks }
