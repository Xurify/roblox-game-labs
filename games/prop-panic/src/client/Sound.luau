--!strict
-- Sound: Willow House's own palette. Felt taps, clinks and toy voices, and a music box that grows a heartbeat.
local Sfx = require(script.Parent.Kit.Sfx)

local Sound = {}

Sfx.define(
	"press",
	{ layers = { { s = "step2", pitch = 1.9, vol = 0.5 }, { s = "note", semi = 19, vol = 0.1, len = 0.12 } } }
)
Sfx.define("hover", { layers = { { s = "step", pitch = 2.6, vol = 0.12 } }, gap = 0.05 })
Sfx.define("tap", { layers = { { s = "step2", pitch = 1.9, vol = 0.5 } } })
Sfx.define("back", { layers = { { s = "step2", pitch = 1.4, vol = 0.45 }, { s = "swish", pitch = 1.6, vol = 0.12 } } })
Sfx.define("dull", { layers = { { s = "thud", pitch = 1.7, vol = 0.3 } } })
Sfx.define(
	"page",
	{ layers = { { s = "swish", pitch = 1.15, vol = 0.45 }, { s = "step", pitch = 1.7, vol = 0.25, at = 0.16 } } }
)
Sfx.define("letter", {
	layers = { { s = "thud", pitch = 1.35, vol = 0.5 }, { s = "step2", pitch = 1.1, vol = 0.3 } },
	jitter = 0.05,
})
Sfx.define("pop", { layers = { { s = "step2", pitch = 1.7, vol = 0.5 }, { s = "jump", pitch = 1.8, vol = 0.18 } } })
Sfx.define("coin", {
	layers = {
		{ s = "note", semi = 24, vol = 0.18, len = 0.3 },
		{ s = "note", semi = 31, vol = 0.16, at = 0.06, len = 0.5 },
	},
	jitter = 0.03,
	gap = 0.04,
})
Sfx.define(
	"cooldown",
	{ layers = { { s = "note", semi = 12, vol = 0.14, len = 0.3 }, { s = "note", semi = 19, vol = 0.14, at = 0.08 } } }
)
Sfx.define("heart", {
	layers = {
		{ s = "thud", pitch = 0.62, vol = 0.8, high = -20 },
		{ s = "thud", pitch = 0.52, vol = 0.55, at = 0.17, high = -24 },
	},
	gap = 0.1,
})
-- props
Sfx.define("hop", { layers = { { s = "step", pitch = 1.5, vol = 0.24 } }, jitter = 0.16, group = "world" })
Sfx.define("clink", {
	layers = { { s = "note", semi = 26, vol = 0.24, len = 0.22 }, { s = "step2", pitch = 2.2, vol = 0.3 } },
	jitter = 0.05,
	group = "world",
})
Sfx.define("morph", {
	layers = {
		{ s = "swish", pitch = 1.7, vol = 0.5 },
		{ s = "note", semi = 7, vol = 0.24, at = 0.04, len = 0.3 },
		{ s = "note", semi = 14, vol = 0.24, at = 0.1, len = 0.3 },
		{ s = "note", semi = 19, vol = 0.26, at = 0.16, len = 0.6, echo = 0.3 },
	},
	group = "world",
})
Sfx.define("ratchet", {
	layers = { { s = "step2", pitch = 2.4, vol = 0.34 }, { s = "bite", pitch = 2.6, vol = 0.12 } },
	jitter = 0.08,
	group = "world",
})
Sfx.define("wound", {
	layers = {
		{ s = "note", semi = 12, vol = 0.3, echo = 0.3 },
		{ s = "note", semi = 16, vol = 0.3, at = 0.1, echo = 0.3 },
		{ s = "note", semi = 19, vol = 0.3, at = 0.2, echo = 0.3 },
		{ s = "note", semi = 24, vol = 0.34, at = 0.3, echo = 0.4 },
	},
})
Sfx.define("sneeze", {
	layers = {
		{ s = "voice", pitch = 2.3, vol = 0.6 },
		{ s = "swish", pitch = 1.9, vol = 0.6, at = 0.1 },
		{ s = "step", pitch = 2, vol = 0.4, at = 0.12 },
	},
	group = "world",
})
Sfx.define("taunt", {
	layers = { { s = "voice", pitch = 2.6, vol = 0.5 }, { s = "voice", pitch = 3.1, vol = 0.4, at = 0.14 } },
	jitter = 0.1,
	group = "world",
})
-- the Collector
Sfx.define("boot", {
	layers = { { s = "thud", pitch = 0.85, vol = 0.7 }, { s = "step", pitch = 0.6, vol = 0.4, at = 0.05 } },
	jitter = 0.06,
	group = "world",
})
Sfx.define("sniff", {
	layers = {
		{ s = "swish", pitch = 2.7, vol = 0.34, low = -24 },
		{ s = "swish", pitch = 3, vol = 0.36, at = 0.24, low = -24 },
		{ s = "swish", pitch = 3.3, vol = 0.4, at = 0.46, low = -24 },
	},
	group = "world",
})
Sfx.define("hum", {
	layers = {
		{ s = "voice", pitch = 0.5, vol = 0.5 },
		{ s = "voice", pitch = 0.58, vol = 0.45, at = 0.36 },
		{ s = "voice", pitch = 0.44, vol = 0.45, at = 0.74 },
	},
	group = "world",
	jitter = 0.06,
})
Sfx.define("swing", { layers = { { s = "swish", pitch = 0.9, vol = 0.8 } }, group = "world" })
Sfx.define("bonk", {
	layers = {
		{ s = "boom", pitch = 1.6, vol = 0.5 },
		{ s = "note", semi = 5, vol = 0.4, len = 0.2 },
		{ s = "thud", pitch = 1.1, vol = 0.8 },
	},
	group = "world",
})
Sfx.define("whiff", {
	layers = { { s = "swish", pitch = 0.8, vol = 0.6 }, { s = "voice", pitch = 0.6, vol = 0.3, at = 0.2 } },
	group = "world",
})
Sfx.define("boxed", {
	layers = {
		{ s = "thud", pitch = 0.8, vol = 0.9 },
		{ s = "note", semi = 3, vol = 0.3, at = 0.05 },
		{ s = "note", semi = -4, vol = 0.34, at = 0.24 },
	},
	group = "world",
})
Sfx.define("rattle", {
	layers = {
		{ s = "step2", pitch = 1.6, vol = 0.4 },
		{ s = "step2", pitch = 1.8, vol = 0.4, at = 0.08 },
		{ s = "step2", pitch = 1.5, vol = 0.4, at = 0.16 },
	},
	group = "world",
})
Sfx.define(
	"dash",
	{ layers = { { s = "swish", pitch = 1.1, vol = 0.8 }, { s = "splash", pitch = 1.8, vol = 0.16 } }, group = "world" }
)
Sfx.define("boing", {
	layers = { { s = "jump", pitch = 1.2, vol = 0.7 }, { s = "note", semi = 10, vol = 0.2, len = 0.3 } },
	group = "world",
})
-- the instant camera and the album
Sfx.define("shutter", {
	layers = {
		{ s = "step2", pitch = 2.7, vol = 0.5 },
		{ s = "bite", pitch = 3.2, vol = 0.16, at = 0.05 },
		{ s = "thud", pitch = 1.5, vol = 0.4, at = 0.09 },
	},
})
Sfx.define("develop", {
	layers = {
		{ s = "swish", pitch = 1.9, vol = 0.22, len = 0.7, low = -20 },
		{ s = "note", semi = 7, vol = 0.1, at = 0.7, echo = 0.5 },
		{ s = "note", semi = 11, vol = 0.12, at = 1, echo = 0.5 },
		{ s = "note", semi = 14, vol = 0.14, at = 1.3, echo = 0.5 },
		{ s = "note", semi = 19, vol = 0.18, at = 1.6, echo = 0.6 },
	},
})
Sfx.define("stamp", {
	layers = {
		{ s = "thud", pitch = 1.05, vol = 0.9 },
		{ s = "step2", pitch = 1.1, vol = 0.5 },
		{ s = "note", semi = 24, vol = 0.12, at = 0.08, len = 0.3, echo = 0.4 },
	},
})
-- things you do
Sfx.define(
	"freeze",
	{ layers = { { s = "note", semi = 19, vol = 0.2, len = 0.2 }, { s = "note", semi = 14, vol = 0.2, at = 0.07 } } }
)
Sfx.define(
	"letgo",
	{ layers = { { s = "jump", pitch = 1.6, vol = 0.24 }, { s = "note", semi = 14, vol = 0.12, at = 0.03 } } }
)
Sfx.define("pinch", { layers = { { s = "bite", pitch = 2.4, vol = 0.2 }, { s = "jump", pitch = 2.3, vol = 0.2 } } })
Sfx.define("wind", {
	layers = {
		{ s = "step2", pitch = 2.1, vol = 0.36 },
		{ s = "bite", pitch = 3, vol = 0.1, at = 0.04 },
		{ s = "step2", pitch = 2.6, vol = 0.24, at = 0.09 },
	},
	jitter = 0.05,
	group = "world",
})
-- the evening: what the house says when the round turns
Sfx.define("ready", {
	layers = {
		{ s = "note", semi = 7, vol = 0.26, echo = 0.3 },
		{ s = "note", semi = 12, vol = 0.26, at = 0.12, echo = 0.3 },
		{ s = "swish", pitch = 1.5, vol = 0.3 },
	},
})
Sfx.define("chime", {
	layers = {
		{ s = "note", semi = -12, vol = 0.5, echo = 0.7 },
		{ s = "note", semi = -5, vol = 0.24, echo = 0.7 },
		{ s = "note", semi = -12, vol = 0.5, at = 0.8, echo = 0.7 },
		{ s = "note", semi = -5, vol = 0.24, at = 0.8, echo = 0.7 },
		{ s = "note", semi = -13, vol = 0.5, at = 1.6, echo = 0.8 },
	},
})
Sfx.define("door", {
	layers = {
		{ s = "bite", pitch = 0.5, vol = 0.24, high = -14 },
		{ s = "voice", pitch = 0.3, vol = 0.14, at = 0.2, high = -20 },
		{ s = "thud", pitch = 0.55, vol = 0.9, at = 0.75 },
	},
})
Sfx.define("lightsOut", {
	layers = {
		{ s = "step2", pitch = 0.9, vol = 0.7 },
		{ s = "voice", pitch = 0.24, vol = 0.3, at = 0.05, high = -20 },
		{ s = "note", semi = -17, vol = 0.4, at = 0.12, echo = 0.7 },
		{ s = "note", semi = -18, vol = 0.4, at = 0.5, echo = 0.7 },
	},
})
Sfx.define("lastMinute", {
	layers = {
		{ s = "note", semi = -5, vol = 0.4, echo = 0.5 },
		{ s = "note", semi = -4, vol = 0.4, at = 0.22, echo = 0.5 },
		{ s = "thud", pitch = 0.5, vol = 0.9 },
		{ s = "thud", pitch = 0.5, vol = 0.7, at = 0.22 },
	},
})
Sfx.define("breath", {
	layers = {
		{ s = "swish", pitch = 0.42, vol = 0.34, high = -18 },
		{ s = "thud", pitch = 0.4, vol = 0.7 },
	},
})
-- the rooms
Sfx.define("clockTick", { layers = { { s = "step2", pitch = 1.5, vol = 0.34 } }, group = "world", gap = 0.3 })
Sfx.define("clockTock", { layers = { { s = "step2", pitch = 1.15, vol = 0.36 } }, group = "world", gap = 0.3 })
Sfx.define("chuff", { layers = { { s = "swish", pitch = 2.3, vol = 0.1, len = 0.2 } }, group = "world" })
Sfx.define("chuffHard", {
	layers = { { s = "swish", pitch = 1.9, vol = 0.18, len = 0.25 }, { s = "step", pitch = 1.1, vol = 0.12 } },
	group = "world",
})
Sfx.define("crackle", {
	layers = { { s = "bite", pitch = 3.6, vol = 0.12, len = 0.06 }, { s = "step", pitch = 2.7, vol = 0.14 } },
	jitter = 0.35,
	group = "world",
})
Sfx.define("tick", { layers = { { s = "step2", pitch = 2.8, vol = 0.16 } }, gap = 0.2 })
Sfx.define("tock", { layers = { { s = "step2", pitch = 2.2, vol = 0.16 } }, gap = 0.2 })

local theme: any = nil
local mood = -1
function Sound.start()
	theme = Sfx.music({
		bpm = 92,
		scale = Sfx.Scales.minor,
		root = 0,
		voices = {
			-- the music box: high, sparse, a little out of breath
			{ steps = "0...4...7...4...5...2...4.......", octave = 2, vol = 0.5, echo = 0.4 },
			{ steps = "......9.......7.......4.......2.", octave = 2, vol = 0.32, echo = 0.5, chance = 0.7 },
			{
				steps = "0...............5...............3...............4...............",
				octave = 0,
				vol = 0.5,
				echo = 0.2,
			},
			-- he is in the house
			{ steps = "0.......0.......0.......1.......", octave = -1, vol = 0.6, min = 0.3 },
			{ s = "thud", steps = "0.0.....0.0.....", octave = -1, vol = 0.6, min = 0.5 },
			{ steps = "0.2.4.2.0.2.4.2.0.3.5.3.1.3.4.3.", octave = 1, vol = 0.28, min = 0.7 },
		},
	} :: any)
	Sound.intensity(0)
end

function Sound.intensity(n: number)
	if theme and math.abs(n - mood) > 0.04 then
		mood = n
		theme.intensity(n)
	end
end

-- A sound in the room: quieter with distance, silent past `reach`.
function Sound.near(name: string, at: Vector3, reach: number, vol: number?)
	local camera = workspace.CurrentCamera
	local d = if camera then (camera.CFrame.Position - at).Magnitude else reach
	if d < reach then
		Sfx.play(name, { at = at, vol = (1 - d / reach) * (vol or 1) })
	end
end

-- Something that keeps making small sounds in one place. Returns the way to stop it.
local function every(at: Vector3, reach: number, low: number, high: number, name: () -> string): () -> ()
	local alive = true
	task.spawn(function()
		while alive do
			Sound.near(name(), at, reach)
			task.wait(low + math.random() ^ 2 * (high - low))
		end
	end)
	return function()
		alive = false
	end
end
function Sound.fire(at: Vector3): () -> ()
	return every(at, 48, 0.07, 0.9, function()
		return "crackle"
	end)
end
function Sound.clock(at: Vector3): () -> ()
	local n = 0
	return every(at, 44, 1, 1, function()
		n += 1
		return if n % 2 == 0 then "clockTick" else "clockTock"
	end)
end

-- The air of the place: soft in the hall, thinner in the hunt, close and low when he leans in.
local AIR: { [string]: { number } } = {
	hall = { 0.035, 0.5 },
	hide = { 0.05, 0.42 },
	hunt = { 0.075, 0.3 },
	dark = { 0.12, 0.22 },
	close = { 0.14, 0.16 },
}
local air: any = nil
local place = ""
function Sound.place(name: string)
	local to = AIR[name]
	if not to or place == name then
		return
	end
	place = name
	if not air then
		air = Sfx.loop({ s = "fall", pitch = to[2], vol = 0.001, high = -16 }, nil, "world")
	end
	air.set(to[1], to[2], if name == "close" then 0.4 else 1.6)
	if name == "close" then
		Sfx.play("breath")
	elseif name == "dark" then
		Sfx.play("lightsOut")
	end
end

function Sound.win()
	Sfx.sting({ { 0, 0 }, { 0.12, 4 }, { 0.24, 7 }, { 0.36, 12 }, { 0.6, 16 }, { 0.6, 19 } } :: any, 0.4, 0.4)
end
function Sound.lose()
	Sfx.sting({ { 0, 7 }, { 0.2, 6 }, { 0.4, 3 }, { 0.7, -2 } } :: any, 0.36, 0.4)
end
function Sound.unlock()
	Sfx.sting({ { 0, 7 }, { 0.09, 11 }, { 0.18, 14 }, { 0.27, 19 }, { 0.5, 23 } } :: any, 0.36, 0.5)
end

return Sound
