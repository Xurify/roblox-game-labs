--!strict
-- Written by _kit/foundry/build.py. The recordings are in assets/audio.
-- To hear them in game: upload assets/audio/sounds.ogg and assets/audio/music.ogg at
-- create.roblox.com > Creations > Audio, then put the two asset numbers in id and musicId.
-- While they are 0 the game plays its built-in sounds instead.
export type Slice = { number }

-- start, length, volume, takes (takes lie one after another, 0.1 s apart)
local slices: { [string]: Slice } = {
	broadside = { 0.1000, 4.5392, 1.15, 2 },
	cannon = { 9.3784, 4.2118, 1.05, 3 },
	cast_off = { 22.3138, 4.3213, 0.95, 1 },
	clang = { 26.7351, 1.2478, 0.6, 4 },
	collapse = { 32.1262, 4.5298, 1.1, 1 },
	count = { 36.7560, 1.8775, 0.5, 1 },
	crate = { 38.7335, 1.6508, 0.7, 3 },
	creak = { 43.9859, 1.3667, 0.3, 3 },
	drum = { 48.3859, 3.6291, 0.8, 3 },
	duel = { 59.5732, 5.6780, 1, 1 },
	duel_won = { 65.3512, 4.0967, 1.05, 1 },
	home = { 69.5479, 4.5396, 1.1, 1 },
	impact = { 74.1875, 1.7104, 0.8, 4 },
	leg = { 81.4291, 0.2100, 0.3, 5 },
	leg_own = { 82.9791, 1.6892, 0.5, 5 },
	level = { 91.9252, 3.2197, 0.9, 1 },
	offer = { 95.2449, 3.6693, 0.7, 1 },
	page_lost = { 99.0142, 4.0784, 0.8, 1 },
	page_won = { 103.1926, 2.9904, 0.85, 1 },
	push_on = { 106.2830, 4.9494, 0.9, 1 },
	reclaim = { 111.3324, 5.5603, 1, 1 },
	rope = { 116.9928, 0.3864, 0.4, 3 },
	sail = { 118.4520, 1.9779, 0.6, 3 },
	sand = { 124.6856, 0.5000, 0.45, 3 },
	slash = { 126.4856, 0.2155, 0.5, 4 },
	storm_wall = { 127.7475, 6.3854, 1, 1 },
	turn_home = { 134.2329, 4.8157, 0.85, 1 },
	ui_click = { 139.1486, 0.3500, 0.32, 3 },
	ui_close = { 140.4986, 0.2573, 0.36, 2 },
	ui_coin = { 141.2131, 0.7304, 0.42, 4 },
	ui_hover = { 144.5349, 0.2256, 0.16, 3 },
	ui_no = { 145.5117, 0.2900, 0.42, 2 },
	ui_note = { 146.2917, 0.8201, 0.34, 1 },
	ui_page = { 147.2118, 0.3889, 0.4, 3 },
	ui_stamp = { 148.6784, 0.6508, 0.6, 3 },
	amb = { 151.0309, 16.0000, 1, 1 },
	amb2 = { 167.3309, 14.0000, 1, 1 },
}

local tracks: { [string]: Slice } = {
	["main+"] = { 0.2500, 55.3846 },
	main = { 56.2346, 55.3846 },
}

return { id = 0, musicId = 0, slices = slices, tracks = tracks }
