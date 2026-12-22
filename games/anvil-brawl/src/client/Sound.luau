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
local function clang(pitch: number, vol: number): any
	return {
		{ s = "bite", pitch = 0.75 * pitch, vol = 0.5 * vol, len = 0.09, low = 2, high = 3 },
		{ s = "note", pitch = 2.4 * pitch, vol = 0.55 * vol, from = 0, len = 0.7, high = 4, echo = 0.45 },
		{ s = "note", pitch = 3.61 * pitch, vol = 0.28 * vol, from = 0, len = 0.5, high = 5 },
		{ s = "thud", pitch = 1.5 * pitch, vol = 0.6 * vol },
	}
end

function Sound.start()
	define("clangUi", { layers = clang(1, 0.55), jitter = 0.03, gap = 0.03 })
	define("tapUi", { layers = clang(1.5, 0.3), jitter = 0.04, gap = 0.03 })
	define("strike", { layers = clang(0.8, 0.8), jitter = 0.09, gap = 0.04 })
	define("strikeBig", {
		layers = {
			{ s = "thud", pitch = 0.6, vol = 1.1, low = 6 },
			{ s = "boom", pitch = 1.7, vol = 0.35, len = 0.7 },
			{ s = "note", pitch = 1.5, vol = 0.5, len = 0.8, high = 3, echo = 0.45 },
			{ s = "bite", pitch = 0.5, vol = 0.5 },
		},
		jitter = 0.08,
		gap = 0.05,
	})
	define("swingAir", { layers = { { s = "swish", pitch = 0.8, vol = 0.45 } }, jitter = 0.14, gap = 0.05 })
	define("charge", { layers = { { s = "rise", pitch = 0.9, vol = 0.45 } }, gap = 0.2 })
	define("launch", {
		layers = {
			{ s = "boom", pitch = 2.1, vol = 0.6, len = 1 },
			{ s = "swish", pitch = 0.5, vol = 0.8 },
			{ s = "rise", pitch = 1.8, vol = 0.3 },
		},
		gap = 0.1,
	})
	define("greatSlam", {
		layers = {
			{ s = "boom", pitch = 0.6, vol = 0.9 },
			{ s = "thud", pitch = 0.35, vol = 1.4, low = 8 },
			{ s = "note", pitch = 0.5, vol = 0.9, high = 2, echo = 0.45 },
			{ s = "note", pitch = 0.753, vol = 0.5, echo = 0.45 },
		},
		gap = 0.3,
	})
	define("impPop", {
		layers = {
			{ s = "splash", pitch = 1.9, vol = 0.22, len = 0.4 },
			{ s = "voice", pitch = 2.3, vol = 0.16, len = 0.22 },
			{ s = "thud", pitch = 1.8, vol = 0.4 },
		},
		jitter = 0.2,
		gap = 0.04,
	})
	define("golemPop", {
		layers = {
			{ s = "thud", pitch = 0.7, vol = 0.8 },
			{ s = "bite", pitch = 0.6, vol = 0.5 },
			{ s = "note", pitch = 0.9, vol = 0.25, len = 0.4 },
		},
		jitter = 0.15,
		gap = 0.05,
	})
	define("scrap", {
		layers = { { s = "note", pitch = 4.2, vol = 0.18, len = 0.14 }, { s = "bite", pitch = 2.4, vol = 0.1 } },
		jitter = 0.12,
		gap = 0.04,
	})
	define("warn", {
		layers = { { s = "note", pitch = 0.7, vol = 0.35, len = 0.35 }, { s = "rise", pitch = 1.6, vol = 0.2 } },
		gap = 0.12,
	})
	define("ouch", {
		layers = { { s = "thud", pitch = 0.9, vol = 0.8 }, { s = "bite", pitch = 0.8, vol = 0.3 } },
		jitter = 0.1,
		gap = 0.1,
	})
	define("bellows", { layers = { { s = "swish", pitch = 0.35, vol = 0.4 } }, gap = 0.2 })
	define("stamp", {
		layers = {
			{ s = "thud", pitch = 0.8, vol = 1 },
			{ s = "bite", pitch = 0.6, vol = 0.4 },
			{ s = "note", pitch = 1.2, vol = 0.4, high = 3, echo = 0.45 },
		},
		gap = 0.1,
	})
	define("snuff", { layers = { { s = "splash", pitch = 2.4, vol = 0.25, len = 0.5, high = 3 } }, gap = 0.1 })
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

local song: any = nil
function Sound.music(level: number)
	if not song then
		song = (Sfx.music :: any)({
			bpm = 112,
			scale = Sfx.Scales.minorPenta,
			root = -5,
			voices = {
				-- stomp, anvil on the off-beat, bass, melody, fight layer
				{ s = "thud", steps = "0.....0.....0.....0..0..", vol = 0.55, low = 5, min = 0 },
				{ s = "bite", steps = "...0.....0.....0.....0.0", vol = 0.16, octave = 0, min = 0 },
				{ s = "note", steps = "0.....0..0..3.....2.....", octave = -2, vol = 0.42, low = 4, min = 0 },
				{
					s = "note",
					steps = "0..2..4.3.2.0...........0..2..4.5.4.2...........",
					octave = 0,
					vol = 0.17,
					echo = 0.45,
					min = 0,
				},
				{ s = "thud", steps = "0..0..0..0..", octave = 1, vol = 0.26, min = 1 },
				{ s = "note", steps = "7.5.4.7.5.4.7.5.4.2.4.5.", octave = 0, vol = 0.13, min = 1 },
				{ s = "note", steps = "0..0..0..0..3..3..2..2..", octave = -1, vol = 0.2, min = 2 },
			},
		})
	end
	if song then
		song.intensity(level)
	end
end

return Sound
