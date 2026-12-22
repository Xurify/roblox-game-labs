--!strict
-- Written by _kit/foundry/build.py. The recordings are in assets/audio.
-- To hear them in game: upload assets/audio/sounds.ogg and assets/audio/music.ogg at
-- create.roblox.com > Creations > Audio, then put the two asset numbers in id and musicId.
-- While they are 0 the game plays its built-in sounds instead.
export type Slice = { number }

-- start, length, volume, takes (takes lie one after another, 0.1 s apart)
local slices: { [string]: Slice } = {
	alarm = { 0.1000, 2.9506, 0.55, 1 },
	bad = { 3.1506, 3.0473, 0.55, 1 },
	best = { 6.2979, 2.7939, 0.65, 1 },
	boots = { 9.1918, 1.5324, 0.42, 5 },
	carriage = { 17.3540, 0.8091, 0.4, 1 },
	caught = { 18.2632, 2.3903, 0.8, 1 },
	coin = { 20.7535, 0.5138, 0.4, 3 },
	deny = { 22.5949, 0.1944, 0.4, 1 },
	flip = { 22.8893, 1.4663, 0.55, 2 },
	flipOther = { 26.0220, 0.3727, 0.36, 3 },
	gadget = { 27.4401, 0.8500, 0.45, 2 },
	ghosted = { 29.3401, 2.9084, 0.55, 1 },
	glass = { 32.3485, 1.7698, 0.35, 3 },
	intel = { 37.9579, 2.9392, 0.6, 1 },
	iris = { 40.9971, 0.5200, 0.4, 1 },
	lights = { 41.6171, 2.4534, 0.85, 1 },
	lost = { 44.1706, 2.9023, 0.55, 1 },
	maskOff = { 47.1729, 0.6176, 0.55, 2 },
	noticed = { 48.6081, 2.2332, 0.65, 1 },
	open = { 50.9412, 1.0195, 0.38, 2 },
	paper = { 53.1803, 0.3592, 0.35, 4 },
	paperAway = { 55.0171, 0.3000, 0.32, 3 },
	paperHover = { 56.2171, 0.1400, 0.16, 3 },
	reward = { 56.9371, 2.2311, 0.6, 1 },
	shoe = { 59.2682, 1.5331, 0.3, 6 },
	shoeOther = { 69.0666, 1.5272, 0.26, 6 },
	shutter = { 78.8297, 0.2004, 0.4, 2 },
	slowSnap = { 79.4306, 1.9940, 0.55, 2 },
	snap = { 83.6185, 1.3722, 0.5, 3 },
	spotlight = { 88.0353, 2.0794, 0.7, 2 },
	stamp = { 92.3941, 0.5603, 0.7, 2 },
	steps = { 93.7148, 2.6952, 0.4, 2 },
	suspense = { 99.3053, 4.9215, 0.6, 1 },
	tackle = { 104.3268, 0.4497, 0.8, 2 },
	telegram = { 105.4261, 1.0000, 0.5, 1 },
	tick = { 106.5261, 0.0500, 0.2, 3 },
	typed = { 106.9761, 0.0600, 0.28, 5 },
	unmask = { 107.7761, 2.6868, 0.8, 1 },
	unmaskChord = { 110.5629, 4.0710, 0.85, 1 },
	vault = { 114.7339, 3.4643, 1, 1 },
	amb = { 118.3982, 16.0000, 1, 1 },
}

local tracks: { [string]: Slice } = {
	alt = { 0.2500, 49.2308 },
	["main+"] = { 50.0808, 55.3846 },
	main = { 106.0654, 55.3846 },
}

return { id = 0, musicId = 0, slices = slices, tracks = tracks }
