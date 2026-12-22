--!strict
-- Written by _kit/foundry/build.py. The recordings are in assets/audio.
-- To hear them in game: upload assets/audio/sounds.ogg and assets/audio/music.ogg at
-- create.roblox.com > Creations > Audio, then put the two asset numbers in id and musicId.
-- While they are 0 the game plays its built-in sounds instead.
export type Slice = { number }

-- start, length, volume, takes (takes lie one after another, 0.1 s apart)
local slices: { [string]: Slice } = {
	away = { 0.1000, 5.9105, 0.9, 1 },
	bigDrum = { 6.1105, 3.8279, 0.95, 3 },
	bigRoar = { 17.8943, 5.5779, 1.2, 2 },
	birds = { 29.2500, 3.4237, 0.5, 2 },
	breath = { 36.2973, 1.4938, 0.55, 3 },
	burrow = { 41.0788, 4.0380, 0.75, 2 },
	burst = { 49.3547, 5.7939, 1.25, 1 },
	cage = { 55.2486, 4.7387, 1, 1 },
	chomp = { 60.0873, 0.5600, 0.75, 3 },
	claw = { 62.0673, 0.4733, 0.6, 4 },
	cocoon = { 64.3606, 6.6495, 0.9, 1 },
	coin = { 71.1101, 0.4426, 0.34, 3 },
	crack = { 72.7378, 3.6931, 0.8, 2 },
	creak = { 80.3240, 4.0355, 0.4, 3 },
	down = { 92.7306, 4.4831, 0.75, 1 },
	dummy = { 97.3138, 0.1800, 0.5, 4 },
	explosion = { 98.4338, 4.2531, 1.1, 2 },
	farRoar = { 107.1399, 5.0346, 0.7, 2 },
	footfall1 = { 117.4091, 3.0945, 0.45, 4 },
	footfall2 = { 130.1871, 3.4193, 0.65, 4 },
	footfall3 = { 144.2641, 3.7240, 0.95, 4 },
	frogs = { 159.5601, 3.9505, 0.3, 3 },
	harpoon = { 171.7117, 3.7125, 0.7, 3 },
	heal = { 183.1492, 3.7393, 0.5, 1 },
	heart = { 186.9885, 0.4900, 0.65, 1 },
	heavyHit = { 187.5785, 3.3607, 0.8, 3 },
	hide = { 197.9604, 0.4490, 0.45, 3 },
	horn = { 199.6073, 5.1518, 0.9, 1 },
	hover = { 204.8591, 0.0600, 0.16, 3 },
	jet = { 205.3391, 0.5500, 0.5, 3 },
	owl = { 207.2891, 4.5998, 0.36, 2 },
	rally = { 216.6886, 4.2533, 0.75, 1 },
	ready = { 221.0419, 0.5448, 0.42, 1 },
	refuse = { 221.6867, 0.1600, 0.36, 2 },
	roar = { 222.2067, 4.7683, 0.95, 3 },
	shield = { 236.8115, 3.8026, 0.62, 2 },
	shotMender = { 244.6167, 0.3967, 0.4, 4 },
	shotSnarer = { 246.6035, 0.2443, 0.45, 4 },
	shotStriker = { 247.9806, 3.4514, 0.6, 4 },
	shotWarden = { 262.1860, 0.2500, 0.5, 5 },
	sore = { 263.9360, 0.4108, 0.6, 4 },
	stamp = { 265.9792, 0.5801, 0.62, 2 },
	stepSoft = { 267.3394, 0.1300, 0.2, 5 },
	tap = { 268.4894, 0.1397, 0.32, 3 },
	thunk = { 269.2083, 0.1200, 0.42, 5 },
	whoosh = { 270.3083, 0.3785, 0.42, 3 },
	won = { 271.7439, 5.8985, 1.05, 1 },
	amb = { 277.8424, 18.0000, 1, 1 },
	amb2 = { 296.1424, 14.0000, 1, 1 },
}

local tracks: { [string]: Slice } = {
	alt = { 0.2500, 62.6087 },
	["main+"] = { 63.4587, 52.1739 },
	main = { 116.2326, 52.1739 },
}

return { id = 0, musicId = 0, slices = slices, tracks = tracks }
