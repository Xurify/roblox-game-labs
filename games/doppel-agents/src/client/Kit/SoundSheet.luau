--!strict
-- Written by _kit/foundry/build.py. The recordings are in assets/audio.
-- To hear them in game: run _kit/foundry/upload.py, or upload assets/audio/sounds.ogg and music.ogg at
-- create.roblox.com > Creations > Audio and put the two asset numbers in id and musicId.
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
	heavyHit = { 37.9579, 1.9046, 0.8, 2 },
	intel = { 41.9672, 2.9392, 0.6, 1 },
	iris = { 45.0064, 0.5200, 0.4, 1 },
	lights = { 45.6264, 2.4534, 0.85, 1 },
	lost = { 48.1798, 2.9023, 0.55, 1 },
	maskOff = { 51.1821, 0.6176, 0.55, 2 },
	noticed = { 52.6173, 2.2332, 0.65, 1 },
	open = { 54.9505, 1.0195, 0.38, 2 },
	paper = { 57.1895, 0.3592, 0.35, 4 },
	paperAway = { 59.0264, 0.3000, 0.32, 3 },
	paperHover = { 60.2264, 0.1400, 0.16, 3 },
	reward = { 60.9464, 2.2311, 0.6, 1 },
	shoe = { 63.2775, 1.5331, 0.3, 6 },
	shoeOther = { 73.0758, 1.5272, 0.26, 6 },
	shutter = { 82.8390, 0.2004, 0.4, 2 },
	slowSnap = { 83.4398, 1.9940, 0.55, 2 },
	snap = { 87.6278, 1.3722, 0.5, 3 },
	spotlight = { 92.0445, 2.0794, 0.7, 2 },
	stamp = { 96.4034, 0.5603, 0.7, 2 },
	steps = { 97.7240, 2.6952, 0.4, 2 },
	suspense = { 103.3145, 4.9215, 0.6, 1 },
	tackle = { 108.3360, 0.4497, 0.8, 2 },
	telegram = { 109.4354, 1.0000, 0.5, 1 },
	tick = { 110.5354, 0.0500, 0.2, 3 },
	typed = { 110.9854, 0.0600, 0.28, 5 },
	unmask = { 111.7854, 2.6868, 0.8, 1 },
	unmaskChord = { 114.5722, 4.0710, 0.85, 1 },
	vault = { 118.7432, 3.4643, 1, 1 },
	amb = { 122.4075, 16.0000, 1, 1 },
}

local tracks: { [string]: Slice } = {
	alt = { 0.2500, 49.2308 },
	["main+"] = { 50.0808, 55.3846 },
	main = { 106.0654, 55.3846 },
}

return { id = 0, musicId = 0, slices = slices, tracks = tracks }
