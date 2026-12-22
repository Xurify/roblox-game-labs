--!strict
-- Written by _kit/foundry/build.py. The recordings are in assets/audio.
-- To hear them in game: run _kit/foundry/upload.py, or upload assets/audio/sounds.ogg and music.ogg at
-- create.roblox.com > Creations > Audio and put the two asset numbers in id and musicId.
-- While they are 0 the game plays its built-in sounds instead.
export type Slice = { number }

-- start, length, volume, takes (takes lie one after another, 0.1 s apart)
local slices: { [string]: Slice } = {
	broadside = { 0.1000, 4.5392, 1.15, 2 },
	cannon = { 9.3784, 4.2118, 1.05, 3 },
	cast_off = { 22.3138, 4.3213, 0.95, 1 },
	clang = { 26.7351, 1.2478, 0.6, 4 },
	coin = { 32.1262, 0.5610, 0.4, 4 },
	collapse = { 34.7700, 4.5298, 1.1, 1 },
	count = { 39.3998, 1.8775, 0.5, 1 },
	crate = { 41.3773, 1.6508, 0.7, 3 },
	creak = { 46.6298, 1.3667, 0.3, 3 },
	drum = { 51.0298, 3.6291, 0.8, 3 },
	duel = { 62.2170, 5.6780, 1, 1 },
	duel_won = { 67.9950, 4.0967, 1.05, 1 },
	home = { 72.1917, 4.5396, 1.1, 1 },
	impact = { 76.8313, 1.7104, 0.8, 4 },
	leg = { 84.0729, 0.2100, 0.3, 5 },
	leg_own = { 85.6229, 1.6892, 0.5, 5 },
	level = { 94.5690, 3.2197, 0.9, 1 },
	offer = { 97.8888, 3.6693, 0.7, 1 },
	page_lost = { 101.6580, 4.0784, 0.8, 1 },
	page_won = { 105.8364, 2.9904, 0.85, 1 },
	push_on = { 108.9268, 4.9494, 0.9, 1 },
	reclaim = { 113.9762, 5.5603, 1, 1 },
	reward = { 119.6366, 2.6976, 0.65, 1 },
	rope = { 122.4341, 0.3864, 0.4, 3 },
	sail = { 123.8933, 1.9779, 0.6, 3 },
	sand = { 130.1270, 0.5000, 0.45, 3 },
	slash = { 131.9270, 0.2155, 0.5, 4 },
	storm_wall = { 133.1889, 6.3854, 1, 1 },
	turn_home = { 139.6742, 4.8157, 0.85, 1 },
	ui_click = { 144.5900, 0.3500, 0.32, 3 },
	ui_close = { 145.9400, 0.2573, 0.36, 2 },
	ui_coin = { 146.6545, 0.7304, 0.42, 4 },
	ui_hover = { 149.9762, 0.2256, 0.16, 3 },
	ui_no = { 150.9530, 0.2900, 0.42, 2 },
	ui_note = { 151.7330, 0.8201, 0.34, 1 },
	ui_page = { 152.6532, 0.3889, 0.4, 3 },
	ui_stamp = { 154.1198, 0.6508, 0.6, 3 },
	amb = { 156.4723, 16.0000, 1, 1 },
	amb2 = { 172.7723, 14.0000, 1, 1 },
}

local tracks: { [string]: Slice } = {
	["main+"] = { 0.2500, 55.3846 },
	main = { 56.2346, 55.3846 },
}

return { id = 0, musicId = 0, slices = slices, tracks = tracks }
