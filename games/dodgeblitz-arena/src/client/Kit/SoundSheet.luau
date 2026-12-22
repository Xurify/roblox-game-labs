--!strict
-- Written by _kit/foundry/build.py. The recordings are in assets/audio.
-- To hear them in game: upload assets/audio/sounds.ogg and assets/audio/music.ogg at
-- create.roblox.com > Creations > Audio, then put the two asset numbers in id and musicId.
-- While they are 0 the game plays its built-in sounds instead.
export type Slice = { number }

-- start, length, volume, takes (takes lie one after another, 0.1 s apart)
local slices: { [string]: Slice } = {
	aww = { 0.1000, 3.4333, 0.75, 1 },
	block = { 3.6333, 2.2049, 0.65, 3 },
	bonk = { 10.5481, 0.2044, 0.7, 3 },
	bounce = { 11.4614, 2.2605, 0.45, 4 },
	buzzer = { 20.9036, 3.3240, 0.75, 1 },
	cage = { 24.3276, 2.6213, 0.8, 2 },
	catch = { 29.7702, 2.2155, 0.75, 3 },
	charge = { 36.7168, 1.1000, 0.4, 1 },
	charged = { 37.9168, 0.5938, 0.4, 1 },
	chord = { 38.6106, 3.1024, 0.7, 1 },
	clap = { 41.8130, 3.6246, 0.6, 2 },
	coin = { 49.2623, 0.5986, 0.35, 2 },
	confetti = { 50.6594, 1.4494, 0.5, 2 },
	crowd = { 53.7583, 3.6794, 0.6, 2 },
	dash = { 61.3172, 0.2990, 0.45, 3 },
	explode = { 62.5142, 2.9255, 1.05, 2 },
	heart = { 68.5652, 0.4800, 0.8, 1 },
	hit = { 69.1452, 2.3346, 0.95, 4 },
	inhale = { 78.8837, 2.3349, 0.6, 1 },
	ko = { 81.3186, 2.8150, 1.1, 2 },
	ooh = { 87.1486, 3.2476, 0.7, 2 },
	page = { 93.8437, 0.2628, 0.35, 2 },
	parry = { 94.5692, 2.3385, 0.8, 2 },
	perfect = { 99.4463, 2.5359, 0.85, 1 },
	pickup = { 102.0822, 0.1600, 0.4, 3 },
	rally = { 102.8622, 0.7071, 0.5, 1 },
	roar = { 103.6693, 4.0897, 0.85, 2 },
	special = { 112.0488, 2.8215, 0.85, 1 },
	squeak = { 114.9702, 0.1107, 0.25, 4 },
	stab = { 115.8129, 3.1106, 0.95, 1 },
	stamp = { 119.0235, 2.4193, 0.65, 2 },
	step = { 124.0621, 0.2169, 0.22, 4 },
	stompClap = { 125.3295, 2.9539, 0.85, 1 },
	throw = { 128.3835, 0.2600, 0.55, 3 },
	throwHot = { 129.4635, 0.4500, 0.75, 2 },
	tick = { 130.5635, 0.0800, 0.25, 3 },
	uiClick = { 131.1035, 0.1200, 0.35, 3 },
	uiHover = { 131.7635, 0.0500, 0.17, 3 },
	uiNo = { 132.2135, 0.2900, 0.4, 1 },
	well = { 132.6035, 0.8935, 0.5, 1 },
	whiff = { 133.5970, 0.1883, 0.3, 4 },
	whistle = { 134.7504, 2.4571, 0.42, 1 },
	whiz = { 137.3075, 0.3260, 0.5, 3 },
	amb = { 138.6856, 16.0000, 1, 1 },
	amb2 = { 154.9856, 14.0000, 1, 1 },
}

local tracks: { [string]: Slice } = {
	["main+"] = { 0.2500, 62.6087 },
	main = { 63.4587, 62.6087 },
}

return { id = 0, musicId = 0, slices = slices, tracks = tracks }
