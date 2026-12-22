--!strict
-- Every sound in the game, mixed from engine samples. Weapon parts are tuned to a pentatonic scale,
-- so building a weapon plays a tune; the music is a stomping 6/8 work song that follows the fight.
local Sfx = require(script.Parent.Kit.Sfx)

local Sound = {}

-- semitones above the root for each part, in the order they are usually forged
Sound.Note = {
	handle = 0,
	hammer = 7,
	rocket = 12,
	blade = 9,
	spring = 4,
	chain = 2,
	magnet = 5,
	coil = 14,
	gyro = 16,
}

local define = Sfx.define :: any

-- One material for the whole game: struck iron. Three parts to every clang:
-- the bite of the blow, the body of the anvil, and the bar that rings on after it.
local BAR = { 0, 12.4, 19.9 } -- partials of a struck bar, a little sharp of a clean chord
local function iron(semi: number, vol: number, ring: number, wet: boolean?): { any }
	return {
		{ s = "bite", semi = semi * 0.3 - 4, vol = 0.42 * vol, len = 0.07, low = 0, high = 2 },
		{ s = "thud", semi = semi * 0.4 + 3, vol = 0.55 * vol, len = 0.25 },
		{
			s = "tone",
			semi = semi + BAR[1],
			vol = 0.3 * vol,
			hold = ring * 0.3,
			a = 0.002,
			r = ring,
			high = -3,
			wet = wet,
		},
		{
			s = "tone",
			semi = semi + BAR[2],
			vol = 0.17 * vol,
			hold = ring * 0.15,
			a = 0.002,
			r = ring * 0.6,
			wet = wet,
		},
		{ s = "tone", semi = semi + BAR[3], vol = 0.09 * vol, hold = 0.02, a = 0.002, r = ring * 0.35, high = -5 },
	}
end

local function with(layers: { any }, more: { any }): { any }
	for _, l in more do
		table.insert(layers, l)
	end
	return layers
end

local function taps()
	-- quietest first: a finger on cold iron, a tap, a proper knock
	define(
		"hover",
		{ layers = { { s = "bite", pitch = 1.7, vol = 0.07, len = 0.05, high = -5 } }, jitter = 0.08, gap = 0.05 }
	)
	define("tap", { layers = iron(12, 0.34, 0.25), jitter = 0.03, gap = 0.03 })
	define("tapUi", { layers = iron(14, 0.3, 0.2), jitter = 0.04, gap = 0.03 })
	define("clangUi", { layers = iron(5, 0.6, 0.55, true), jitter = 0.02, gap = 0.03 })
	define("back", {
		layers = with(iron(2, 0.36, 0.2), { { s = "swish", pitch = 0.7, vol = 0.14, high = -8 } }),
		gap = 0.05,
	})
	define("open", {
		-- an iron door on its hinge, then the latch
		layers = with(
			iron(0, 0.45, 0.6, true),
			{ { s = "air", semi = -8, vol = 0.22, hold = 0.12, a = 0.05, r = 0.25, to = 1.6 } }
		),
		gap = 0.1,
	})
	define("error", {
		-- a cracked bar: it does not ring
		layers = {
			{ s = "thud", pitch = 0.8, vol = 0.55, high = -10 },
			{ s = "tone", semi = -17, vol = 0.26, hold = 0.08, r = 0.12, drive = 0.35, high = -8 },
			{ s = "tone", semi = -16, vol = 0.2, at = 0.11, hold = 0.08, r = 0.16, drive = 0.35, high = -8 },
		},
		gap = 0.15,
	})
	define("coin", {
		layers = {
			{ s = "tone", semi = 24, vol = 0.12, hold = 0.02, a = 0.002, r = 0.22, high = -4 },
			{ s = "bite", pitch = 2.2, vol = 0.09, len = 0.05 },
		},
		jitter = 0.05,
		gap = 0.05,
	})
	define("reward", {
		layers = with(iron(7, 0.6, 1.1, true), {
			{ s = "tone", semi = 12, vol = 0.24, at = 0.11, hold = 0.2, a = 0.002, r = 1.1, wet = true },
			{ s = "tone", semi = 19, vol = 0.2, at = 0.22, hold = 0.3, a = 0.002, r = 1.4, wet = true },
			{ s = "choir", semi = -5, vol = 0.13, at = 0.12, hold = 0.5, a = 0.15, r = 0.9, wet = true },
		}),
		duck = 0.3,
		duckTime = 0.5,
		gap = 0.2,
	})
	define("whoosh", {
		layers = {
			{ s = "swish", pitch = 0.75, vol = 0.32, high = -6 },
			{ s = "air", semi = -10, vol = 0.3, hold = 0.15, a = 0.08, r = 0.35, to = 1.7 },
		},
		jitter = 0.06,
		gap = 0.08,
	})
	define("stamp", {
		layers = with(iron(-5, 0.75, 0.8, true), { { s = "thud", pitch = 0.55, vol = 0.8, low = 5 } }),
		gap = 0.03,
	})
end

local function blows()
	define("strike", { layers = iron(-3, 0.8, 0.5), jitter = 0.05, gap = 0.04 })
	define("hit", { layers = iron(-3, 0.8, 0.5), jitter = 0.05, gap = 0.04 })
	define("clang", { layers = iron(2, 0.8, 0.9, true), jitter = 0.04, gap = 0.05 })
	local big = with(iron(-10, 1, 1.3, true), {
		{ s = "thud", pitch = 0.5, vol = 1.1, low = 6, min = 0.4 },
		{ s = "boom", pitch = 1.6, vol = 0.32, len = 0.7, to = 0.6, min = 0.6 },
		{ s = "tone", semi = -22, vol = 0.4, hold = 0.12, a = 0.002, r = 0.4, to = 0.6, drive = 0.2, min = 0.5 },
	})
	define("strikeBig", { layers = big, jitter = 0.05, gap = 0.05 })
	define("heavyHit", { layers = big, jitter = 0.05, gap = 0.05 })
	define("swingAir", {
		layers = {
			{ s = "swish", pitch = 0.62, vol = 0.36, high = -4 },
			{ s = "air", semi = -5, vol = 0.18, hold = 0.06, a = 0.04, r = 0.16, to = 0.6 },
		},
		jitter = 0.12,
		gap = 0.05,
	})
	define("explosion", {
		layers = {
			{ s = "boom", pitch = 0.95, vol = 0.7, to = 0.7, wet = true },
			{ s = "rumble", semi = -6, vol = 0.45, hold = 0.35, a = 0.01, r = 0.7 },
			{ s = "bite", pitch = 0.5, vol = 0.3, high = -4 },
		},
		jitter = 0.08,
		gap = 0.08,
		far = true,
	})
	define("ouch", {
		layers = {
			{ s = "thud", pitch = 0.8, vol = 0.85, low = 4 },
			{ s = "bite", pitch = 0.7, vol = 0.24, high = -6 },
			{ s = "tone", semi = -15, vol = 0.22, hold = 0.03, r = 0.2, to = 0.7, drive = 0.4 },
		},
		jitter = 0.1,
		gap = 0.1,
	})
	define("impPop", {
		layers = {
			{ s = "splash", pitch = 1.7, vol = 0.18, len = 0.35, high = -5 },
			{ s = "voice", pitch = 2.1, vol = 0.12, len = 0.2, high = -4 },
			{ s = "thud", pitch = 1.7, vol = 0.42 },
			{ s = "tone", semi = 9, vol = 0.1, hold = 0.01, r = 0.14, to = 1.5 },
		},
		jitter = 0.18,
		gap = 0.05,
	})
	define("golemPop", {
		layers = {
			{ s = "thud", pitch = 0.62, vol = 0.85, low = 4 },
			{ s = "bite", pitch = 0.5, vol = 0.4, high = -3 },
			{ s = "rumble", semi = -3, vol = 0.3, hold = 0.12, a = 0.01, r = 0.4 },
			{ s = "tone", semi = -8, vol = 0.18, hold = 0.04, a = 0.002, r = 0.5, wet = true },
		},
		jitter = 0.12,
		gap = 0.06,
	})
	define("scrap", {
		layers = {
			{ s = "tone", semi = 19, vol = 0.1, hold = 0.01, a = 0.002, r = 0.16, high = -4 },
			{ s = "bite", pitch = 2, vol = 0.08, len = 0.05, high = -4 },
		},
		jitter = 0.05,
		gap = 0.05,
	})
	define("warn", {
		-- something big breathes in
		layers = {
			{ s = "tone", semi = -17, vol = 0.3, hold = 0.3, a = 0.08, r = 0.18, to = 1.35, drive = 0.3 },
			{ s = "air", semi = -7, vol = 0.24, hold = 0.3, a = 0.12, r = 0.12, to = 1.6 },
		},
		gap = 0.45,
	})
	define("roar", {
		-- the boss climbs out of the pit
		layers = {
			{ s = "voice", pitch = 0.32, vol = 0.55, hold = 1.1, r = 0.8, to = 0.7, drive = 0.35, wet = true },
			{ s = "rumble", semi = -10, vol = 0.7, hold = 1.3, a = 0.1, r = 1.1 },
			{ s = "tone", semi = -29, vol = 0.45, hold = 1.1, a = 0.1, r = 1, drive = 0.4, to = 0.8 },
			{ s = "choir", semi = -17, vol = 0.24, hold = 1.3, a = 0.3, r = 1.2, wet = true },
		},
		group = "big",
		duck = 0.5,
		duckTime = 1.2,
		gap = 2,
	})
	define("horn", {
		-- a new wave: two men on one long horn
		layers = {
			{ s = "tone", semi = -17, vol = 0.32, hold = 0.45, a = 0.05, r = 0.5, drive = 0.25, wide = 9, wet = true },
			{ s = "tone", semi = -10, vol = 0.24, at = 0.18, hold = 0.5, a = 0.05, r = 0.7, drive = 0.2, wet = true },
			{ s = "thud", pitch = 0.5, vol = 0.6, low = 5 },
		},
		gap = 0.6,
	})
	define("chain", {
		-- stepping through a gate: links run, then the bar drops
		layers = with(iron(-8, 0.6, 0.7, true), {
			{ s = "bite", pitch = 1.3, vol = 0.12, at = 0.06, len = 0.05 },
			{ s = "bite", pitch = 1.1, vol = 0.12, at = 0.13, len = 0.05 },
			{ s = "bite", pitch = 0.95, vol = 0.12, at = 0.21, len = 0.05 },
		}),
		gap = 0.4,
	})
end

local function signature()
	-- The Great Slam, in three acts: heat (Sound.charge), silence (duck), ruin (greatSlam).
	define("launch", {
		layers = {
			{ s = "boom", pitch = 1.9, vol = 0.5, len = 0.9, min = 0.3 },
			{ s = "swish", pitch = 0.45, vol = 0.65, high = -4 },
			{ s = "air", semi = -4, vol = 0.5, hold = 0.3, a = 0.02, r = 0.5, to = 0.6 },
			{ s = "tone", semi = -19, vol = 0.3, hold = 0.2, r = 0.35, to = 1.6, drive = 0.4 },
		},
		gap = 0.1,
	})
	local slam: { any } = {
		{ s = "bite", pitch = 0.45, vol = 0.65 },
		{ s = "thud", pitch = 0.35, vol = 1.3, low = 8 },
		{ s = "boom", pitch = 0.6, vol = 0.9, to = 0.7 },
		{ s = "tone", semi = -26, vol = 0.65, hold = 0.25, a = 0.002, r = 0.7, to = 0.55, drive = 0.3 },
		{ s = "rumble", semi = -8, vol = 0.6, hold = 1.2, a = 0.01, r = 1.1, min = 0.4 },
	}
	for i, semi in { -12, 0, 7, 12 } do
		table.insert(slam, {
			s = "tone",
			semi = semi - 5,
			vol = 0.36 - i * 0.05,
			hold = 0.35,
			a = 0.002,
			r = 2.4,
			chorus = 0.25,
			wet = true,
			min = 0.3,
		})
	end
	define("greatSlam", { layers = slam, group = "big", duck = 0.8, duckTime = 0.2, gap = 0.25 })

	-- The Big Bell. Its partials are not a clean chord, which is what makes it a bell and not an organ.
	define("bigBell", {
		layers = {
			{ s = "bite", pitch = 0.5, vol = 0.5 },
			{ s = "thud", pitch = 0.4, vol = 1, low = 6 },
			{ s = "tone", semi = -24, vol = 0.62, hold = 4, a = 0.004, r = 3, chorus = 0.3, wet = true },
			{ s = "tone", semi = -12, vol = 0.46, hold = 4, a = 0.004, r = 3, chorus = 0.3, wet = true },
			{ s = "tone", semi = -8.8, vol = 0.3, hold = 4, a = 0.004, r = 3, chorus = 0.3, wet = true },
			{ s = "tone", semi = -5, vol = 0.22, hold = 4, a = 0.004, r = 3, chorus = 0.3, wet = true },
		},
		group = "big",
		duck = 0.6,
		duckTime = 2.6,
		far = true,
		gap = 0.4,
	})
	define("bellows", {
		layers = {
			{ s = "air", semi = -9, vol = 0.45, hold = 0.35, a = 0.18, r = 0.3, to = 0.7 },
			{ s = "swish", pitch = 0.32, vol = 0.24, high = -8 },
		},
		gap = 0.2,
	})
	define("snuff", {
		layers = {
			{ s = "splash", pitch = 2.2, vol = 0.18, len = 0.5, high = -2 },
			{ s = "air", semi = 6, vol = 0.24, hold = 0.12, a = 0.02, r = 0.6, to = 0.6 },
		},
		gap = 0.1,
	})
end

-- Two beds that never stop: the heat over the bowl, and the molten rock under the floor.
local heat: Sfx.Loop?, rock: Sfx.Loop? = nil, nil

function Sound.start()
	Sfx.place("stone")
	taps()
	blows()
	signature()
	heat = Sfx.loop({ s = "air", semi = -14, vol = 0.16, high = -14, rec = "amb" }, nil, "amb")
	rock = Sfx.loop({ s = "rumble", semi = -9, vol = 0.24, high = -18, rec = "amb2" }, nil, "amb")
end

-- Heating the rocket: a grinding bass that climbs an octave while air is sucked in. Lasts as long as you hold.
local grind: Sfx.Loop?, draught: Sfx.Loop? = nil, nil
function Sound.charge(on: boolean, time: number?)
	if grind then
		grind.stop(0.07)
	end
	if draught then
		draught.stop(0.12)
	end
	grind, draught = nil, nil
	if on then
		local t = time or 0.8
		-- loop.set takes a plain playback rate, so the glide starts and ends on real rates
		local low = Sfx.loop({ s = "tone", semi = -24, vol = 0.05, drive = 0.5 }, nil, "world")
		local breath = Sfx.loop({ s = "air", semi = -10, vol = 0.02, high = -4 }, nil, "world")
		low.set(0.42, 0.5, t)
		breath.set(0.42, 1.1, t)
		grind, draught = low, breath
	end
end

-- The clang of one weapon part, at its own pitch.
function Sound.part(id: string)
	local semi = (Sound.Note :: any)[id] or 0
	Sfx.play("strike", { pitch = 2 ^ ((semi - 3) / 12), vol = 0.8 })
	Sfx.note(semi, 0.35, "ui", 0.4)
end

function Sound.fanfare(big: boolean?)
	if big then
		Sfx.sting({ { 0, 0 }, { 0.14, 4 }, { 0.28, 7 }, { 0.42, 12 }, { 0.42, 7 }, { 0.7, 16 }, { 0.7, 12 } }, 0.6, 0.5)
	else
		Sfx.sting({ { 0, 7 }, { 0.12, 12 }, { 0.24, 16 } }, 0.45, 0.4)
	end
end

-- The work song. 6/8, stomped. A low drone holds the root, the gang answers in three notes at the end
-- of every fourth bar, and the hammers come in when the fight does. level: 0 yard, 1 pit or duel, 2 boss.
local song: any = nil
local HOT = { [0] = 0, [1] = 0.55, [2] = 1 }
function Sound.music(level: number)
	if not song then
		song = (Sfx.music :: any)({
			bpm = 112,
			track = "main",
			scale = Sfx.Scales.minorPenta,
			root = -5,
			voices = {
				{
					s = "tone",
					steps = "0.......................",
					octave = -2,
					vol = 0.3,
					hold = 23,
					a = 0.3,
					r = 0.5,
					drive = 0.15,
					high = -10,
				},
				{ s = "thud", steps = "0.....0.....0.....0..0..", vol = 0.55, low = 5 },
				{ s = "bite", steps = "...0.....0.....0.....0.0", vol = 0.13, high = -5 },
				{
					s = "tone",
					steps = "0.....0..0..3.....2.....",
					octave = -1,
					vol = 0.2,
					hold = 3,
					a = 0.01,
					r = 0.12,
					high = -6,
				},
				{
					s = "choir",
					steps = "..............................2.....1.....0.....",
					octave = -1,
					vol = 0.3,
					hold = 5,
					a = 0.05,
					r = 0.35,
					chord = { 2 },
					chorus = 0.35,
					echo = 0.4,
				},
				{
					s = "note",
					steps = "0..2..4.3.2.0...........",
					octave = 0,
					vol = 0.12,
					echo = 0.45,
					chance = 0.7,
					max = 0.3,
				},
				{ s = "thud", steps = "0..0..0..0..", octave = 1, vol = 0.26, min = 0.5 },
				{ s = "bite", steps = "0.....0.....", octave = 0, vol = 0.12, min = 0.5, high = -4 },
				{
					s = "tone",
					steps = "7.5.4.7.5.4.7.5.4.2.4.5.",
					octave = -1,
					vol = 0.12,
					hold = 1,
					r = 0.08,
					drive = 0.2,
					min = 0.5,
				},
				{
					s = "tone",
					steps = "0..0..0..0..3..3..2..2..",
					octave = -2,
					vol = 0.3,
					hold = 2,
					r = 0.06,
					drive = 0.45,
					min = 1,
				},
				{
					s = "choir",
					steps = "0...........3.....2.....",
					octave = -1,
					vol = 0.24,
					hold = 9,
					a = 0.08,
					r = 0.3,
					chorus = 0.4,
					echo = 0.4,
					min = 1,
				},
			},
		})
	end
	if song then
		song.intensity(HOT[level] or 0)
	end
	if rock then
		rock.set(0.24 + 0.14 * level, 0.6 + 0.03 * level, 1.5)
	end
	if heat then
		heat.set(0.16 + 0.05 * level, 0.45 + 0.06 * level, 1.5)
	end
end

return Sound
