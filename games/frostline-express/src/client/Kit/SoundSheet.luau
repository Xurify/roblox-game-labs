--!strict
-- Written by _kit/foundry/build.py. The recordings are in assets/audio.
-- To hear them in game: upload assets/audio/sounds.ogg and assets/audio/music.ogg at
-- create.roblox.com > Creations > Audio, then put the two asset numbers in id and musicId.
-- While they are 0 the game plays its built-in sounds instead.
export type Slice = { number }

-- start, length, volume, takes (takes lie one after another, 0.1 s apart)
local slices: { [string]: Slice } = {
	alarm = { 0.1000, 2.1289, 0.85, 1 },
	back = { 2.3289, 0.2341, 0.3, 2 },
	beast = { 2.9972, 2.7734, 1.2, 2 },
	bell = { 8.7440, 1.7007, 0.5, 1 },
	buzz = { 10.5446, 0.1200, 0.26, 4 },
	clack = { 11.4246, 0.3500, 0.4, 4 },
	clang = { 13.2246, 0.9774, 0.6, 3 },
	coin = { 16.4569, 0.5092, 0.36, 3 },
	crackle = { 18.2845, 0.2075, 0.3, 4 },
	done = { 19.5144, 1.1208, 0.5, 1 },
	doorSlide = { 20.7352, 1.4092, 0.8, 2 },
	dread = { 23.7535, 3.0556, 0.9, 1 },
	error = { 26.9092, 0.6736, 0.36, 1 },
	explosion = { 27.6827, 4.2226, 1.1, 2 },
	flap = { 36.3279, 0.0600, 0.22, 5 },
	footSnow = { 37.1279, 0.2296, 0.28, 5 },
	footWood = { 38.7758, 0.2262, 0.24, 5 },
	found = { 40.4068, 3.0468, 0.55, 1 },
	guilty = { 43.5536, 3.8428, 1.05, 1 },
	gust = { 47.4964, 1.9882, 0.5, 3 },
	heart = { 53.7609, 0.4900, 0.6, 1 },
	heavyHit = { 54.3509, 0.8136, 0.85, 2 },
	hit = { 56.1781, 0.6468, 0.6, 3 },
	hover = { 58.4185, 0.0600, 0.16, 3 },
	innocent = { 58.8985, 4.4778, 0.95, 1 },
	knock = { 63.4763, 2.9873, 0.85, 1 },
	lampOut = { 66.5637, 0.2321, 0.4, 3 },
	lampsOut = { 67.5600, 1.9843, 0.95, 1 },
	open = { 69.6443, 0.9245, 0.4, 1 },
	page = { 70.6688, 0.4172, 0.4, 3 },
	punch = { 72.2203, 0.1393, 0.5, 3 },
	reward = { 72.9383, 3.2509, 0.8, 1 },
	roar = { 76.2893, 1.9752, 0.85, 2 },
	rustle = { 80.4397, 0.3717, 0.34, 3 },
	scrape = { 81.8548, 1.1879, 0.55, 3 },
	sideDark = { 85.7185, 3.7574, 0.9, 1 },
	sideLight = { 89.5759, 3.4687, 0.8, 1 },
	signDrop = { 93.1446, 1.1353, 0.6, 2 },
	slip = { 95.6153, 0.7387, 0.34, 2 },
	snapped = { 97.2927, 0.9464, 0.6, 2 },
	spanner = { 99.3855, 0.1786, 0.45, 3 },
	stamp = { 100.2213, 0.6301, 0.7, 3 },
	steam = { 102.4116, 1.5536, 0.5, 2 },
	stir = { 105.7188, 0.4387, 0.36, 3 },
	tap = { 107.3349, 0.1533, 0.32, 3 },
	tick = { 108.0949, 0.0600, 0.2, 3 },
	whistleLong = { 108.5749, 5.7427, 1, 1 },
	whistleShort = { 114.4176, 4.2383, 0.9, 1 },
	whistleWrong = { 118.7559, 4.9096, 0.95, 1 },
	whoosh = { 123.7656, 0.7448, 0.5, 2 },
	wind = { 125.4552, 0.6900, 0.34, 3 },
	amb = { 127.9252, 15.6522, 1, 1 },
	amb2 = { 143.8774, 14.0000, 1, 1 },
}

local tracks: { [string]: Slice } = {
	alt = { 0.2500, 46.9565 },
	["main+"] = { 47.8065, 62.6087 },
	main = { 111.0152, 62.6087 },
}

return { id = 0, musicId = 0, slices = slices, tracks = tracks }
