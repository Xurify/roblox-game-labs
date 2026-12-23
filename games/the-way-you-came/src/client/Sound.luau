--!strict
-- Every sound in the house. Near silence, a hum, your steps, and the same steps again behind a wall.
-- All of it is mixed in code from Roblox's own built-in samples; no recordings, no generated audio.
local Sfx = require(script.Parent.Kit.Sfx)

local Sound = {}
Sound.strength = 2

local FAR = 4000 -- loudness is worked out here, walls included; the engine only places it left and right

local define = Sfx.define
-- soles on wood: heel, then toe, and the board under them
define("boards", {
	jitter = 0.07,
	gap = 0.02,
	group = "world",
	layers = {
		{ s = "thud", pitch = 0.82, vol = 0.34, high = -14, mid = -3 },
		{ s = "step", pitch = 0.5, vol = 0.26, high = -8 },
		{ s = "step2", pitch = 0.62, vol = 0.12, at = 0.085, high = -10 },
	},
})
define("creak", {
	jitter = 0.18,
	gap = 0.5,
	group = "world",
	layers = {
		{ s = "bite", pitch = 0.34, vol = 0.07, from = 0.05, len = 0.14, high = -18, low = -20, to = 0.8 },
		{ s = "voice", pitch = 0.22, vol = 0.05, high = -26, low = -14, to = 1.25 },
	},
})
define("carpet", {
	jitter = 0.08,
	gap = 0.02,
	group = "world",
	layers = {
		{ s = "thud", pitch = 0.66, vol = 0.32, high = -30, mid = -10 },
		{ s = "rise", pitch = 1.3, vol = 0.05, len = 0.1, high = -10, low = -20 },
	},
})
define("tiles", {
	jitter = 0.06,
	gap = 0.02,
	group = "world",
	layers = {
		{ s = "step", pitch = 0.86, vol = 0.34, echo = 0.25 },
		{ s = "thud", pitch = 1.05, vol = 0.18, high = -10 },
		{ s = "step2", pitch = 0.95, vol = 0.14, at = 0.075 },
	},
})
define("switch", {
	jitter = 0.03,
	layers = {
		{ s = "step", pitch = 2.1, vol = 0.36, low = -14 },
		{ s = "step2", pitch = 1.5, vol = 0.2, at = 0.035 },
		{ s = "note", semi = 26, vol = 0.03, at = 0.01, len = 0.03 },
	},
})
define("latch", {
	jitter = 0.05,
	layers = {
		{ s = "step", pitch = 1.15, vol = 0.4 },
		{ s = "step2", pitch = 0.8, vol = 0.36, at = 0.07 },
		{ s = "bite", pitch = 0.3, vol = 0.1, at = 0.12, len = 0.2, high = -16, low = -16, to = 1.35 },
		{ s = "rise", pitch = 0.5, vol = 0.1, at = 0.1, high = -18 },
	},
})
define("shut", {
	jitter = 0.05,
	layers = {
		{ s = "bite", pitch = 0.36, vol = 0.08, len = 0.16, high = -16, low = -16, to = 0.75 },
		{ s = "thud", pitch = 0.5, vol = 0.62, at = 0.42, high = -12 },
		{ s = "step", pitch = 0.7, vol = 0.36, at = 0.43 },
		{ s = "boom", pitch = 0.9, vol = 0.07, at = 0.43, len = 0.4, high = -30 },
	},
})
define("rattle", {
	jitter = 0.04,
	layers = {
		{ s = "step", pitch = 0.9, vol = 0.34 },
		{ s = "step2", pitch = 1.1, vol = 0.3, at = 0.09 },
		{ s = "step", pitch = 0.8, vol = 0.34, at = 0.17 },
		{ s = "thud", pitch = 0.8, vol = 0.2, at = 0.17, high = -16 },
	},
})
define("arrive", { -- the door it comes in by, heard through the whole house
	layers = {
		{ s = "thud", pitch = 0.42, vol = 0.6, high = -26, mid = -8 },
		{ s = "boom", pitch = 0.6, vol = 0.12, high = -40, mid = -20, len = 0.9 },
		{ s = "bite", pitch = 0.24, vol = 0.06, at = 0.3, len = 0.2, high = -26, low = -14, to = 1.3 },
	},
})
define("tick", {
	jitter = 0.01,
	gap = 0.2,
	group = "world",
	layers = {
		{ s = "step", pitch = 1.9, vol = 0.3, low = -20 },
		{ s = "note", semi = 19, vol = 0.02, len = 0.03 },
	},
})
define("tock", {
	jitter = 0.01,
	gap = 0.2,
	group = "world",
	layers = {
		{ s = "step2", pitch = 1.5, vol = 0.3, low = -20 },
		{ s = "note", semi = 14, vol = 0.02, len = 0.03 },
	},
})
define("key", {
	layers = {
		{ s = "note", semi = 24, vol = 0.1, len = 0.09, echo = 0.4 },
		{ s = "note", semi = 31, vol = 0.07, at = 0.06, len = 0.08, echo = 0.4 },
		{ s = "note", semi = 27.4, vol = 0.05, at = 0.13, len = 0.08, echo = 0.5 },
		{ s = "step", pitch = 2.6, vol = 0.2 },
	},
})
define("unlock", {
	layers = {
		{ s = "step", pitch = 1.4, vol = 0.4 },
		{ s = "step2", pitch = 1, vol = 0.4, at = 0.16 },
		{ s = "thud", pitch = 0.7, vol = 0.5, at = 0.34, high = -10 },
		{ s = "note", semi = 12, vol = 0.05, at = 0.34, len = 0.1, echo = 0.5 },
	},
})
define("paper", {
	jitter = 0.1,
	layers = {
		{ s = "rise", pitch = 1.6, vol = 0.16, high = 2 },
		{ s = "swish", pitch = 1.7, vol = 0.05, len = 0.3 },
	},
})
define("chime", { -- the little lift is there
	layers = {
		{ s = "note", semi = 19, vol = 0.16, echo = 0.6 },
		{ s = "note", semi = 31, vol = 0.05, echo = 0.6 },
		{ s = "step", pitch = 1.7, vol = 0.12 },
	},
})
define("ratchet", {
	jitter = 0.05,
	gap = 0.1,
	group = "world",
	layers = {
		{ s = "step", pitch = 1.3, vol = 0.12, high = -8 },
		{ s = "bite", pitch = 0.3, vol = 0.02, len = 0.1, high = -20 },
	},
})
define("dark", { -- the lamp goes out and everything with it
	group = "big",
	duck = 1,
	duckTime = 2.5,
	layers = {
		{ s = "step", pitch = 1.6, vol = 0.5 },
		{ s = "thud", pitch = 0.4, vol = 0.7, high = -20 },
		{ s = "boom", pitch = 0.42, vol = 0.4, high = -30, mid = -12 },
	},
})
define("reached", { -- the only harsh sound in the game: a rough, scream-like cluster, cut off short
	group = "big",
	duck = 1,
	duckTime = 3,
	layers = {
		{
			s = "choir",
			semi = 11,
			vol = 0.5,
			hold = 0.85,
			a = 0.02,
			r = 0.05,
			trem = 31,
			drive = 0.7,
			wide = 60,
			to = 1.12,
		},
		{ s = "choir", semi = 12.4, vol = 0.4, hold = 0.85, a = 0.02, r = 0.05, trem = 23, drive = 0.8, to = 0.94 },
		{ s = "bite", pitch = 0.55, vol = 0.5, hold = 0.8, drive = 0.6, r = 0.05 },
		{ s = "boom", pitch = 0.5, vol = 0.7, high = -20 },
	},
})
define("closest", {
	layers = {
		{ s = "tone", semi = -24, vol = 0.22, hold = 2.6, a = 0.01, r = 2.2, chorus = 0.5 },
		{ s = "thud", pitch = 0.5, vol = 0.4, high = -24 },
		{ s = "note", semi = 7, vol = 0.05, echo = 0.7 },
	},
})
define(
	"wind",
	{ gap = 3, layers = { { s = "air", pitch = 0.5, vol = 0.12, hold = 5, a = 2, r = 2.5, high = -24, to = 1.2 } } }
)
define("window", {
	layers = {
		{ s = "note", semi = 7, vol = 0.1, echo = 0.7 },
		{ s = "note", semi = 14, vol = 0.07, at = 0.12, echo = 0.7 },
		{ s = "step", pitch = 1.8, vol = 0.2 },
	},
})

-- Plays something at a place, as loud and as dull as the way to it allows.
function Sound.at(name: string, where: Vector3, loud: number, walls: number, pitch: number?)
	if loud < 0.02 then
		return
	end
	local cam = workspace.CurrentCamera
	-- close to the listener the direction flips about; keep it a few studs out
	local from = cam.CFrame.Position
	local d = where - from
	if d.Magnitude < 4 then
		where = from + (if d.Magnitude > 0.1 then d.Unit else Vector3.new(0, -1, 0)) * 4
	end
	Sfx.play(name, { at = where, vol = loud, range = FAR, dull = math.min(walls, 5) * 6, pitch = pitch })
end

function Sound.play(name: string, vol: number?, pitch: number?)
	Sfx.play(name, { vol = vol, pitch = pitch })
end

local hum: Sfx.Loop?, air: Sfx.Loop? = nil, nil
local level = 0
-- The hum of the house. It gets thinner the nearer it is, until there is nothing left to hide behind.
function Sound.hum(want: number, dt: number)
	local low = hum or Sfx.loop({ s = "tone", semi = -33, vol = 0.5, chorus = 0.6, high = -40, mid = -20 }, nil, "amb")
	local wide = air or Sfx.loop({ s = "air", pitch = 0.36, vol = 0.3, high = -30, mid = -8 }, nil, "amb")
	if not hum then
		low.set(0)
		wide.set(0)
	end
	hum, air = low, wide
	local before = level
	level += (want - level) * math.min(1, dt * 0.9)
	if math.abs(level - before) > 1e-4 then
		low.set(0.34 * level)
		wide.set(0.24 * level)
	end
end

function Sound.volume(all: number)
	Sfx.setLevel("world", 0.95 * all)
	Sfx.setLevel("ui", 0.75 * all)
	Sfx.setLevel("amb", 0.55 * all)
	Sfx.setLevel("big", 0.85 * all)
end
Sound.volume(1)
Sound.report = Sfx.report
Sound.place = Sfx.place

return Sound
