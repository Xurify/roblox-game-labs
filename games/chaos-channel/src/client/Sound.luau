--!strict
-- Everything you hear: foam, brass, applause and the house band.
local Sfx = require(script.Parent.Kit.Sfx)

local Sound = {}
local define = Sfx.define

-- studio controls
define("press", {
	layers = { { s = "step", pitch = 1.25, vol = 0.5 }, { s = "note", semi = 5, vol = 0.14, len = 0.05 } },
	jitter = 0.04,
})
define("hover", { layers = { { s = "step", pitch = 2.7, vol = 0.09 } }, gap = 0.05 })
define("deny", {
	layers = {
		{ s = "voice", pitch = 0.7, vol = 0.22, len = 0.18, high = -10 },
		{ s = "thud", pitch = 1.9, vol = 0.3 },
	},
	gap = 0.2,
})
define("clunk", {
	layers = { { s = "thud", pitch = 2.1, vol = 0.5 }, { s = "step2", pitch = 0.8, vol = 0.6, at = 0.05 } },
	gap = 0.08,
})
define("static", {
	layers = {
		{ s = "splash", pitch = 2.6, vol = 0.28, len = 0.4, low = -30, high = 6 },
		{ s = "thud", pitch = 2.4, vol = 0.45 },
	},
	gap = 0.1,
})
define("ding", { layers = { { s = "note", semi = 17, vol = 0.3, echo = 0.4 } }, gap = 0.08 })
define(
	"ready",
	{ layers = { { s = "note", semi = 9, vol = 0.2 }, { s = "note", semi = 14, vol = 0.26, at = 0.07 } }, gap = 0.3 }
)
define("vote", {
	layers = {
		{ s = "swish", pitch = 1.8, vol = 0.3 },
		{ s = "note", semi = 12, vol = 0.3, at = 0.05 },
		{ s = "thud", pitch = 1.8, vol = 0.5 },
	},
})
define(
	"count",
	{ layers = { { s = "note", semi = 7, vol = 0.32, len = 0.12 }, { s = "step", pitch = 1.8, vol = 0.4 } }, gap = 0.4 }
)
define("ticket", {
	layers = { { s = "step2", pitch = 2, vol = 0.25 }, { s = "note", semi = 12, vol = 0.12, at = 0.04 } },
	gap = 0.12,
})
define("slab", {
	layers = { { s = "swish", pitch = 1.5, vol = 0.3 }, { s = "thud", pitch = 1.7, vol = 0.35, at = 0.1 } },
	gap = 0.2,
})

-- foam and rubber
define("swing", { layers = { { s = "swish", pitch = 1.35, vol = 0.45, low = -6 } }, jitter = 0.12, gap = 0.08 })
define("bonk", {
	layers = {
		{ s = "thud", pitch = 1.05, vol = 0.95 },
		{ s = "note", semi = -5, vol = 0.32, len = 0.12 },
		{ s = "jump", pitch = 1.7, vol = 0.3, len = 0.16, at = 0.02 },
	},
	jitter = 0.12,
})
define("ouch", {
	layers = { { s = "thud", pitch = 0.8, vol = 0.9 }, { s = "voice", pitch = 1.35, vol = 0.2, len = 0.2 } },
	jitter = 0.1,
	gap = 0.15,
})
define("ko", {
	layers = {
		{ s = "thud", pitch = 0.6, vol = 1 },
		{ s = "note", semi = 12, vol = 0.4, echo = 0.5 },
		{ s = "note", semi = 7, vol = 0.34, at = 0.09, echo = 0.5 },
		{ s = "note", semi = 3, vol = 0.34, at = 0.18, echo = 0.5 },
		{ s = "note", semi = 0, vol = 0.44, at = 0.3, echo = 0.7 },
	},
	gap = 0.3,
})
define("knock", {
	layers = { { s = "thud", pitch = 0.75, vol = 0.8 }, { s = "fall", pitch = 1.3, vol = 0.3 } },
	jitter = 0.1,
	gap = 0.1,
})
define("poof", {
	layers = {
		{ s = "splash", pitch = 1.7, vol = 0.22, len = 0.5, low = -20 },
		{ s = "rise", pitch = 1.9, vol = 0.2 },
	},
	jitter = 0.1,
})
define("launch", {
	layers = { { s = "jump", pitch = 1.4, vol = 0.55, len = 0.2 }, { s = "swish", pitch = 1.7, vol = 0.4 } },
	jitter = 0.08,
})
define("plop", {
	layers = { { s = "jump", pitch = 0.8, vol = 0.5, len = 0.14 }, { s = "step", pitch = 0.8, vol = 0.5 } },
	jitter = 0.12,
})
define("trunk", {
	layers = {
		{ s = "thud", pitch = 1.5, vol = 0.6 },
		{ s = "note", semi = 7, vol = 0.24, at = 0.05 },
		{ s = "note", semi = 11, vol = 0.24, at = 0.11 },
		{ s = "note", semi = 14, vol = 0.3, at = 0.17, echo = 0.4 },
	},
	jitter = 0.02,
})

-- disasters
define("whistle", { layers = { { s = "fall", pitch = 1.5, vol = 0.55 } }, jitter = 0.1, gap = 0.12 })
define("impact", {
	layers = { { s = "boom", pitch = 1.1, vol = 0.85 }, { s = "thud", pitch = 0.5, vol = 0.9 } },
	jitter = 0.12,
	gap = 0.08,
})
define("flutter", { layers = { { s = "swish", pitch = 0.6, vol = 0.5 }, { s = "rise", pitch = 0.8, vol = 0.25 } } })
define("thump", { layers = { { s = "thud", pitch = 0.6, vol = 1 }, { s = "boom", pitch = 2, vol = 0.25, len = 0.5 } } })

-- brass: three stacked notes read as a horn section when the low end is pushed
local function brass(name: string, line: { { number } }, vol: number)
	local layers: { any } = {}
	for _, n in line do
		for i, up in { 0, 4, 7 } do
			table.insert(layers, {
				s = "note",
				semi = n[2] + up - (if n[3] and i == 2 then 1 else 0),
				at = n[1],
				vol = vol * (if i == 1 then 1 else 0.7),
				drive = 0.35,
				mid = 4,
				echo = 0.35,
			})
		end
	end
	define(name, { layers = layers, gap = 0.4 })
end
brass("fanfare", { { 0, 0 }, { 0.14, 0 }, { 0.26, 5 }, { 0.5, 9 } }, 0.24)
brass("alarm", { { 0, 3, 1 }, { 0.16, 2, 1 }, { 0.32, 3, 1 }, { 0.48, -3, 1 } }, 0.26)
brass("onair", { { 0, 5 }, { 0.18, 9 }, { 0.36, 12 } }, 0.22)
brass("wah", { { 0, 2, 1 }, { 0.3, 1, 1 }, { 0.6, 0, 1 }, { 0.9, -1, 1 } }, 0.24)

-- a hall full of hands: many short bright splashes at random pitches
function Sound.applause(seconds: number, vol: number)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < seconds do
			local k = 1 - (os.clock() - t0) / seconds
			Sfx.play("clap", { vol = vol * (0.35 + 0.65 * k), pitch = 0.8 + math.random() * 0.7 })
			task.wait(0.035 + math.random() * 0.03)
		end
	end)
end
define("clap", {
	layers = { { s = "step2", pitch = 2.1, vol = 0.32, low = -18, high = 4 } },
	jitter = 0.2,
	gap = 0.02,
	group = "world",
})

function Sound.drumroll(seconds: number)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < seconds do
			local k = (os.clock() - t0) / seconds
			Sfx.play("roll", { vol = 0.35 + 0.65 * k })
			task.wait(0.055)
		end
	end)
end
define("roll", { layers = { { s = "step", pitch = 0.9, vol = 0.5, low = 4 } }, jitter = 0.08, gap = 0.02 })

-- the house band: 104 bpm funk in D dorian. Layers join as the show heats up.
local band: any = nil
function Sound.band()
	if band then
		return
	end
	band = Sfx.music({
		bpm = 104,
		scale = Sfx.Scales.dorian,
		root = -5,
		voices = {
			{ s = "note", steps = "0..0..4.0.6.4.3.", octave = -2, vol = 0.62, low = 6, high = -14, len = 0.22 },
			{ s = "step2", steps = "..0...0...0...0.", octave = 1, vol = 0.13, low = -20, high = 2 },
			{ s = "note", steps = "....4..4......4.....5..5......4.", octave = 0, vol = 0.17, len = 0.09, mid = 4 },
			{ s = "thud", steps = "0.....0...0.....", octave = 0, vol = 0.5, min = 1 },
			{ s = "splash", steps = "....0.......0...", octave = 2, vol = 0.12, len = 0.16, low = -20, min = 1 },
			{
				s = "note",
				steps = "9...7.8.7...4.......7.8.b.9.....",
				octave = 0,
				vol = 0.18,
				len = 0.16,
				echo = 0.4,
				min = 2,
				chance = 0.92,
			},
			{ s = "note", steps = "0.0.4.4.6.6.4.4.", octave = 1, vol = 0.12, len = 0.06, min = 3 },
			{ s = "step", steps = "0.000.0.0.000.00", octave = 1, vol = 0.14, low = -16, min = 3 },
		},
	} :: any)
end
function Sound.heat(n: number)
	if band then
		band.intensity(n)
	end
end

return Sound
