--!strict
-- Every noise in the game, layered from the built-in samples: rubber thumps, shoe squeaks, the crowd,
-- the buzzer and a boom-bap beat that adds bass and hats as the rally heats up.
local Client = script.Parent
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Sfx = require(Kit:WaitForChild("Sfx", 10) :: ModuleScript) :: any

local Sound = {}
Sound.play = Sfx.play
Sound.sting = Sfx.sting
Sound.note = Sfx.note

local DEF: { [string]: any } = {
	uiHover = { layers = { { s = "note", semi = 19, vol = 0.12, len = 0.05 } }, gap = 0.04, group = "ui" },
	uiClick = {
		layers = {
			{ s = "thud", pitch = 2.1, vol = 0.5, high = -8 },
			{ s = "note", semi = 12, vol = 0.28, at = 0.02, len = 0.12 },
		},
		group = "ui",
	},
	uiNo = {
		layers = {
			{ s = "note", semi = -5, vol = 0.4, len = 0.12, drive = 0.3 },
			{ s = "note", semi = -11, vol = 0.4, at = 0.09, len = 0.16, drive = 0.3 },
		},
		group = "ui",
	},
	page = {
		layers = { { s = "swish", pitch = 1.5, vol = 0.5 }, { s = "thud", pitch = 1.3, vol = 0.3, at = 0.12 } },
		group = "ui",
	},
	stamp = {
		layers = {
			{ s = "thud", pitch = 0.8, vol = 0.9 },
			{ s = "boom", pitch = 1.6, vol = 0.3, high = -12 },
			{ s = "swish", pitch = 0.9, vol = 0.3 },
		},
		group = "ui",
	},
	coin = {
		layers = {
			{ s = "note", semi = 24, vol = 0.3, len = 0.14 },
			{ s = "note", semi = 31, vol = 0.24, at = 0.05, len = 0.2, echo = 0.2 },
		},
		gap = 0.03,
		group = "ui",
	},
	tick = { layers = { { s = "note", semi = 12, vol = 0.4, len = 0.07 } }, group = "ui" },
	charge = { layers = { { s = "rise", pitch = 1.7, vol = 0.28, len = 0.55, high = -4 } }, group = "world" },
	charged = { layers = { { s = "note", semi = 24, vol = 0.22, len = 0.1 } }, group = "world" },
	throw = {
		layers = { { s = "swish", pitch = 0.95, vol = 1 }, { s = "thud", pitch = 1.5, vol = 0.45 } },
		jitter = 0.08,
		group = "world",
	},
	throwHot = {
		layers = {
			{ s = "swish", pitch = 0.7, vol = 1 },
			{ s = "boom", pitch = 1.7, vol = 0.6, len = 0.7 },
			{ s = "bite", pitch = 0.6, vol = 0.4 },
		},
		group = "world",
	},
	rally = {
		layers = {
			{ s = "rise", pitch = 1.9, vol = 0.4, len = 0.3, high = -4 },
			{ s = "note", semi = 24, vol = 0.3, at = 0.04, len = 0.16 },
			{ s = "note", semi = 31, vol = 0.3, at = 0.12, len = 0.24, echo = 0.2 },
		},
		group = "world",
	},
	whiz = { layers = { { s = "swish", pitch = 1.6, vol = 0.8 } }, jitter = 0.1, group = "world" },
	hit = {
		layers = {
			{ s = "thud", pitch = 1.15, vol = 1, drive = 0.2 },
			{ s = "bite", pitch = 0.75, vol = 0.6 },
			{ s = "boom", pitch = 2.3, vol = 0.35, len = 0.4 },
		},
		jitter = 0.07,
		group = "world",
	},
	ko = {
		layers = {
			{ s = "boom", pitch = 1.15, vol = 0.9, len = 1.2 },
			{ s = "thud", pitch = 0.7, vol = 1, drive = 0.3 },
			{ s = "bite", pitch = 0.5, vol = 0.7 },
		},
		group = "world",
	},
	catch = {
		layers = {
			{ s = "thud", pitch = 1.7, vol = 1 },
			{ s = "bite", pitch = 1.4, vol = 0.45 },
			{ s = "note", semi = 12, vol = 0.35, at = 0.03, echo = 0.2 },
		},
		jitter = 0.04,
		group = "world",
	},
	perfect = {
		layers = {
			{ s = "thud", pitch = 1.2, vol = 1 },
			{ s = "boom", pitch = 0.9, vol = 0.7, high = -10 },
			{ s = "note", semi = 12, vol = 0.5, echo = 0.5 },
			{ s = "note", semi = 19, vol = 0.5, at = 0.07, echo = 0.5 },
			{ s = "note", semi = 24, vol = 0.5, at = 0.14, echo = 0.6 },
		},
		group = "world",
	},
	parry = {
		layers = {
			{ s = "bite", pitch = 1.9, vol = 0.9 },
			{ s = "note", semi = 26, vol = 0.45, echo = 0.4 },
			{ s = "thud", pitch = 1.9, vol = 0.7 },
		},
		group = "world",
	},
	whiff = { layers = { { s = "swish", pitch = 1.9, vol = 0.35 } }, group = "world" },
	dash = {
		layers = { { s = "swish", pitch = 1.25, vol = 0.7 }, { s = "step2", pitch = 1.8, vol = 0.7 } },
		jitter = 0.08,
		group = "world",
	},
	squeak = {
		layers = { { s = "step2", pitch = 2.3, vol = 0.35, low = -30 } },
		jitter = 0.2,
		gap = 0.06,
		group = "world",
	},
	step = { layers = { { s = "step", pitch = 1.2, vol = 0.3 } }, jitter = 0.15, gap = 0.05, group = "world" },
	bounce = { layers = { { s = "thud", pitch = 1.35, vol = 0.5 } }, jitter = 0.1, gap = 0.05, group = "world" },
	pickup = {
		layers = { { s = "thud", pitch = 1.9, vol = 0.45 }, { s = "note", semi = 12, vol = 0.14, len = 0.08 } },
		group = "world",
	},
	special = {
		layers = {
			{ s = "thud", pitch = 1.5, vol = 0.5 },
			{ s = "note", semi = 12, vol = 0.3 },
			{ s = "note", semi = 17, vol = 0.3, at = 0.06 },
			{ s = "note", semi = 24, vol = 0.3, at = 0.12, echo = 0.3 },
		},
		group = "world",
	},
	block = {
		layers = { { s = "note", semi = 7, vol = 0.4, len = 0.2, echo = 0.3 }, { s = "thud", pitch = 2.2, vol = 0.6 } },
		group = "world",
	},
	explode = {
		layers = {
			{ s = "boom", pitch = 0.85, vol = 1 },
			{ s = "bite", pitch = 0.4, vol = 0.8 },
			{ s = "boom", pitch = 1.7, vol = 0.5, at = 0.06 },
		},
		group = "world",
	},
	well = { layers = { { s = "rise", pitch = 0.6, vol = 0.8, echo = 0.3 } }, group = "world" },
	cage = {
		layers = { { s = "bite", pitch = 0.9, vol = 0.8 }, { s = "note", semi = -5, vol = 0.4, echo = 0.4 } },
		group = "world",
	},
	bonk = {
		layers = {
			{ s = "thud", pitch = 1.4, vol = 0.8 },
			{ s = "note", semi = 5, vol = 0.3, len = 0.1 },
			{ s = "note", semi = 1, vol = 0.3, at = 0.08, len = 0.14 },
		},
		group = "world",
	},
	buzzer = {
		layers = {
			{ s = "note", semi = -17, vol = 0.9, drive = 0.9, len = 0.7 },
			{ s = "note", semi = -16, vol = 0.8, drive = 0.9, len = 0.7 },
			{ s = "boom", pitch = 1.3, vol = 0.4 },
		},
		group = "world",
	},
	crowd = {
		layers = {
			{ s = "splash", pitch = 0.42, vol = 0.55, low = -14, high = -9, echo = 0.4 },
			{ s = "voice", pitch = 1.25, vol = 0.12, echo = 0.7 },
			{ s = "voice", pitch = 0.85, vol = 0.12, at = 0.06, echo = 0.7 },
		},
		jitter = 0.12,
		gap = 0.25,
		group = "world",
	},
	-- the crowd wincing at a near miss: falls instead of rising
	ooh = {
		layers = {
			{ s = "splash", pitch = 0.36, vol = 0.45, low = -12, high = -14, echo = 0.4 },
			{ s = "voice", pitch = 0.95, vol = 0.14, echo = 0.7 },
			{ s = "voice", pitch = 0.72, vol = 0.16, at = 0.12, echo = 0.7 },
		},
		jitter = 0.08,
		gap = 0.6,
		group = "world",
	},
	roar = {
		layers = {
			{ s = "splash", pitch = 0.32, vol = 0.9, low = -10, high = -8, echo = 0.5 },
			{ s = "splash", pitch = 0.42, vol = 0.7, at = 0.18, low = -10, high = -8, echo = 0.5 },
			{ s = "voice", pitch = 1.4, vol = 0.12, echo = 0.8 },
			{ s = "voice", pitch = 1.05, vol = 0.12, at = 0.09, echo = 0.8 },
			{ s = "voice", pitch = 0.75, vol = 0.12, at = 0.15, echo = 0.8 },
		},
		jitter = 0.08,
		gap = 0.4,
		group = "world",
	},
	clap = {
		layers = { { s = "bite", pitch = 2.2, vol = 0.14, echo = 0.5 } },
		jitter = 0.3,
		gap = 0.05,
		group = "world",
	},
	confetti = {
		layers = {
			{ s = "boom", pitch = 2.6, vol = 0.4, len = 0.3 },
			{ s = "swish", pitch = 1.7, vol = 0.5, at = 0.03 },
		},
		group = "world",
	},
}

for name, d in DEF do
	Sfx.define(name, d)
end

local music: any = nil

-- One groove, four floors: 0 = menu (keys and brush), 1 = kick and snare, 2 = bass, 3 = hats and lead.
function Sound.startMusic()
	if music then
		return
	end
	music = Sfx.music({
		bpm = 92,
		scale = Sfx.Scales.minorPenta,
		root = -3,
		voices = {
			{ s = "note", steps = "0..2..3...2.4...0..2..3...5.4.3.", octave = 0, vol = 0.34, echo = 0.4, high = -8 },
			{ s = "note", steps = "................7...5...4...3...", octave = 1, vol = 0.16, echo = 0.6 },
			{
				s = "boom",
				steps = "0......0..0.....0......0.00.....",
				octave = 0,
				vol = 0.55,
				len = 0.35,
				high = -20,
				min = 1,
			},
			{
				s = "bite",
				steps = "....0.......0.......0.......0..0",
				octave = 0,
				vol = 0.4,
				len = 0.2,
				low = -10,
				min = 1,
			},
			{ s = "note", steps = "0..0....0.3.....0..0....3.2.0...", octave = -2, vol = 0.8, high = -18, min = 2 },
			{ s = "step2", steps = "0.0.0.0.0.0.000.0.0.0.0.0.0.0.00", octave = 1, vol = 0.22, low = -30, min = 2 },
			{
				s = "note",
				steps = "5...7..5....4...5...7..9....7...",
				octave = 1,
				vol = 0.24,
				echo = 0.4,
				drive = 0.2,
				min = 3,
			},
		},
	})
	Sound.intensity(0)
end

local level = -1
function Sound.intensity(n: number)
	if music and n ~= level then
		level = n
		music.intensity(n)
	end
end

function Sound.setLevel(group: string, v: number)
	Sfx.setLevel(group, v)
end

return Sound
