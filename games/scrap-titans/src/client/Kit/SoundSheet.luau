--!strict
-- Written by _kit/foundry/build.py. The recordings are in assets/audio.
-- To hear them in game: run _kit/foundry/upload.py, or upload assets/audio/sounds.ogg and music.ogg at
-- create.roblox.com > Creations > Audio and put the two asset numbers in id and musicId.
-- While they are 0 the game plays its built-in sounds instead.
export type Slice = { number }

-- start, length, volume, takes (takes lie one after another, 0.1 s apart)
local slices: { [string]: Slice } = {
	alarm = { 0.1000, 1.4775, 0.5, 1 },
	arc = { 1.6775, 1.0049, 0.6, 4 },
	back = { 6.0971, 0.1519, 0.32, 2 },
	blaster = { 6.6009, 1.6834, 0.55, 5 },
	["break"] = { 15.5180, 1.5813, 0.8, 3 },
	clubhit = { 20.5619, 3.7437, 1.05, 3 },
	coin = { 32.0930, 0.5383, 0.4, 4 },
	count = { 34.6463, 0.0700, 0.26, 3 },
	crane = { 35.1563, 2.2418, 0.3, 2 },
	dash = { 39.8398, 0.5337, 0.65, 3 },
	error = { 41.7410, 0.3200, 0.4, 1 },
	explosion = { 42.1610, 4.3180, 1.15, 3 },
	go = { 55.4150, 4.1803, 1, 1 },
	heavyHit = { 59.6953, 0.8666, 0.85, 3 },
	hitmark = { 62.5950, 0.0757, 0.36, 3 },
	horn = { 63.1221, 4.8643, 0.95, 1 },
	hover = { 68.0864, 0.0600, 0.16, 3 },
	hurt = { 68.5664, 0.7816, 0.65, 4 },
	kill = { 72.0929, 2.9542, 0.95, 1 },
	land = { 75.1471, 3.6190, 0.9, 3 },
	logo = { 86.3041, 3.1792, 1, 1 },
	lose = { 89.5832, 3.5787, 0.85, 1 },
	lost = { 93.2619, 4.7665, 0.85, 1 },
	magnet = { 98.1284, 1.1761, 0.8, 2 },
	mortar = { 100.6805, 3.6249, 0.75, 3 },
	open = { 111.8553, 0.3103, 0.45, 2 },
	ping = { 112.6760, 2.4659, 0.4, 5 },
	rail = { 125.5053, 4.0131, 0.95, 3 },
	refit = { 137.8446, 1.1178, 0.65, 2 },
	relay = { 140.2802, 0.0850, 0.3, 3 },
	reward = { 140.8352, 1.8471, 0.7, 1 },
	rivalhorn = { 142.7823, 4.9514, 0.75, 1 },
	servo = { 147.8338, 0.2790, 0.22, 4 },
	shear = { 149.3496, 3.9931, 1.05, 3 },
	snap = { 161.6289, 0.2566, 0.6, 3 },
	spray = { 162.6987, 0.4961, 0.4, 3 },
	stamp = { 164.4869, 0.7875, 0.7, 2 },
	stomp = { 166.2619, 3.3773, 0.6, 5 },
	swing = { 183.6483, 0.4793, 0.6, 4 },
	tap = { 185.9655, 0.1522, 0.32, 4 },
	tick = { 186.9743, 0.0500, 0.22, 3 },
	unsnap = { 187.4243, 0.2087, 0.5, 3 },
	win = { 188.3505, 3.8261, 1, 1 },
	wipe = { 192.2766, 1.1071, 0.6, 1 },
	yard = { 193.4837, 4.0423, 0.3, 3 },
	amb = { 206.0107, 16.0000, 1, 1 },
	amb2 = { 222.3107, 14.0000, 1, 1 },
}

local tracks: { [string]: Slice } = {
	["main+"] = { 0.2500, 58.1818 },
	main = { 59.0318, 58.1818 },
}

return { id = 0, musicId = 0, slices = slices, tracks = tracks }
