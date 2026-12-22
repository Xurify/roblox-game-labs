--!strict
-- Every sound in the sky: wind, timber, rope, brass and the 6/8 sailing theme.
local RunService = game:GetService("RunService")

local Sfx = require(script.Parent.Kit.Sfx)
local ShipCarry = require(script.Parent.ShipCarry)
local Env = require(script.Parent.Env)

local Sounds = {}

local wind: Sfx.Loop? = nil
local gust: Sfx.Loop? = nil
local engine: Sfx.Loop? = nil
local song: Sfx.Player? = nil
local heat = 0
local nextCreak = 3

local function define()
	Sfx.define("grapple", {
		layers = {
			{ s = "swish", pitch = 2.2, vol = 0.5, len = 0.3 },
			{ s = "jump", pitch = 0.62, vol = 0.5 },
			{ s = "note", semi = -9, vol = 0.24, len = 0.1, echo = 0.2 },
		},
		jitter = 0.08,
	})
	Sfx.define("clink", {
		layers = {
			{ s = "note", semi = 19, vol = 0.22, echo = 0.3 },
			{ s = "step2", pitch = 1.9, vol = 0.7 },
			{ s = "thud", pitch = 1.7, vol = 0.4 },
		},
		jitter = 0.1,
	})
	Sfx.define("stow", {
		layers = {
			{ s = "thud", pitch = 0.92, vol = 0.7 },
			{ s = "step", pitch = 0.6, vol = 0.8, at = 0.02 },
			{ s = "note", semi = 7, vol = 0.16, at = 0.02 },
		},
		jitter = 0.08,
	})
	Sfx.define("rare", {
		layers = {
			{ s = "note", semi = 7, vol = 0.36, echo = 0.5 },
			{ s = "note", semi = 12, vol = 0.36, at = 0.09, echo = 0.5 },
			{ s = "note", semi = 16, vol = 0.36, at = 0.18, echo = 0.5 },
			{ s = "note", semi = 21, vol = 0.4, at = 0.27, echo = 0.7 },
			{ s = "swish", pitch = 1.6, vol = 0.3 },
		},
	})
	Sfx.define("bell", {
		layers = {
			{ s = "note", semi = -5, vol = 0.7, echo = 0.8 },
			{ s = "note", semi = 2, vol = 0.45, echo = 0.8 },
			{ s = "note", semi = 7.12, vol = 0.32, echo = 0.8 },
			{ s = "note", semi = 14.3, vol = 0.2, echo = 0.8 },
			{ s = "thud", pitch = 1.5, vol = 0.5 },
		},
	})
	Sfx.define("coin", {
		layers = { { s = "note", semi = 24, vol = 0.14, len = 0.05 }, { s = "step2", pitch = 2.6, vol = 0.24 } },
		jitter = 0.14,
		gap = 0.03,
		group = "ui",
	})
	Sfx.define("cannon", {
		layers = {
			{ s = "boom", pitch = 1.7, vol = 0.75, len = 1.1 },
			{ s = "thud", pitch = 0.6, vol = 0.9 },
			{ s = "fall", pitch = 1.8, vol = 0.2, len = 0.4, at = 0.08 },
		},
		jitter = 0.1,
	})
	Sfx.define("crack", {
		layers = {
			{ s = "bite", pitch = 0.72, vol = 0.5 },
			{ s = "thud", pitch = 0.75, vol = 0.8 },
			{ s = "step2", pitch = 0.7, vol = 0.8, at = 0.05 },
		},
		jitter = 0.12,
	})
	Sfx.define("splat", {
		layers = { { s = "splash", pitch = 1.3, vol = 0.5, len = 0.8 }, { s = "bite", pitch = 0.5, vol = 0.4 } },
		jitter = 0.1,
	})
	Sfx.define("hammer", {
		layers = {
			{ s = "step2", pitch = 1.1, vol = 0.9 },
			{ s = "thud", pitch = 1.4, vol = 0.5 },
			{ s = "note", semi = 14, vol = 0.1, len = 0.06 },
		},
		jitter = 0.08,
	})
	Sfx.define("creak", {
		layers = {
			{ s = "rise", pitch = 0.42, vol = 0.34, low = -12, high = -4 },
			{ s = "step", pitch = 0.5, vol = 0.2, at = 0.3 },
		},
		jitter = 0.25,
	})
	Sfx.define("thunder", {
		layers = {
			{ s = "boom", pitch = 0.52, vol = 0.5, high = -18, echo = 0.6 },
			{ s = "fall", pitch = 0.4, vol = 0.3, len = 1.4 },
		},
		jitter = 0.15,
	})
	Sfx.define("warn", {
		layers = {
			{ s = "note", semi = -10, vol = 0.5, echo = 0.4 },
			{ s = "note", semi = -10, vol = 0.5, at = 0.22, echo = 0.4 },
			{ s = "note", semi = -4, vol = 0.5, at = 0.44, echo = 0.6 },
		},
	})
	Sfx.define("roar", {
		layers = {
			{ s = "voice", pitch = 0.24, vol = 0.9, low = 6, echo = 0.7 },
			{ s = "bite", pitch = 0.2, vol = 0.8, at = 0.1, echo = 0.7 },
			{ s = "fall", pitch = 0.32, vol = 0.8, len = 1.8 },
			{ s = "voice", pitch = 0.16, vol = 0.9, at = 0.7, low = 6, echo = 0.8 },
		},
	})
	Sfx.define("breach", {
		layers = {
			{ s = "splash", pitch = 0.42, vol = 0.9, low = 6 },
			{ s = "boom", pitch = 0.6, vol = 0.6, high = -10 },
			{ s = "swish", pitch = 0.4, vol = 0.7, at = 0.1 },
		},
	})
	Sfx.define("swing", {
		layers = {
			{ s = "swish", pitch = 0.8, vol = 0.6 },
			{ s = "fall", pitch = 1.5, vol = 0.4, len = 0.9 },
			{ s = "rise", pitch = 0.8, vol = 0.4 },
		},
	})
	-- The lantern family: paper, a struck flame, warm fifths.
	Sfx.define("lanternLeft", {
		layers = {
			{ s = "rise", pitch = 1.1, vol = 0.4 },
			{ s = "note", semi = 7, vol = 0.34, at = 0.12, echo = 0.5 },
			{ s = "note", semi = 14, vol = 0.3, at = 0.3, echo = 0.6 },
			{ s = "note", semi = 19, vol = 0.24, at = 0.5, echo = 0.7 },
		},
	})
	Sfx.define("lanternHome", {
		layers = {
			{ s = "swish", pitch = 1.1, vol = 0.4 },
			{ s = "note", semi = 19, vol = 0.28, echo = 0.5 },
			{ s = "note", semi = 14, vol = 0.32, at = 0.12, echo = 0.5 },
			{ s = "note", semi = 7, vol = 0.36, at = 0.24, echo = 0.6 },
			{ s = "note", semi = 26, vol = 0.24, at = 0.42, echo = 0.7 },
		},
	})
	Sfx.define("lanternFlame", {
		layers = {
			{ s = "note", semi = 21, vol = 0.26, echo = 0.6 },
			{ s = "note", semi = 26, vol = 0.22, at = 0.14, echo = 0.7 },
		},
		jitter = 0.03,
	})
	Sfx.define("castOff", {
		layers = {
			{ s = "rise", pitch = 0.7, vol = 0.5 },
			{ s = "swish", pitch = 0.6, vol = 0.5, at = 0.1 },
			{ s = "step2", pitch = 0.8, vol = 0.4, at = 0.2 },
		},
	})
	Sfx.define("page", {
		layers = {
			{ s = "rise", pitch = 1.5, vol = 0.4, high = 4 },
			{ s = "swish", pitch = 2.4, vol = 0.16, len = 0.3 },
		},
		jitter = 0.06,
		group = "ui",
	})
	Sfx.define("shut", {
		layers = { { s = "rise", pitch = 1.9, vol = 0.26 }, { s = "thud", pitch = 1.5, vol = 0.3, at = 0.06 } },
		group = "ui",
	})
	Sfx.define("buy", {
		layers = {
			{ s = "step2", pitch = 0.9, vol = 0.8 },
			{ s = "note", semi = 0, vol = 0.32, at = 0.05, echo = 0.3 },
			{ s = "note", semi = 7, vol = 0.32, at = 0.14, echo = 0.3 },
			{ s = "note", semi = 12, vol = 0.36, at = 0.23, echo = 0.5 },
		},
		group = "ui",
	})
	Sfx.define("deny", {
		layers = { { s = "note", semi = -7, vol = 0.3, len = 0.08 }, { s = "thud", pitch = 1.2, vol = 0.4 } },
		group = "ui",
	})
	Sfx.define("fanfare", {
		layers = {
			{ s = "note", semi = 0, vol = 0.4, echo = 0.4 },
			{ s = "note", semi = 7, vol = 0.4, at = 0.13, echo = 0.4 },
			{ s = "note", semi = 12, vol = 0.4, at = 0.26, echo = 0.4 },
			{ s = "note", semi = 16, vol = 0.4, at = 0.46, echo = 0.6 },
			{ s = "note", semi = 19, vol = 0.42, at = 0.46, echo = 0.6 },
			{ s = "boom", pitch = 1.9, vol = 0.24, at = 0.44, high = -8, len = 0.9 },
		},
		group = "ui",
	})
end

-- Raises the music for a while: 1 is a chase or a breach.
function Sounds.excite(amount: number)
	heat = math.max(heat, amount)
end

function Sounds.start()
	define()
	wind = Sfx.loop({ s = "fall", pitch = 0.62, vol = 0.5, high = -8 }, nil, "world")
	gust = Sfx.loop({ s = "fall", pitch = 1.25, vol = 0.5, low = -10 }, nil, "world")
	engine = Sfx.loop({ s = "swish", pitch = 0.5, vol = 0.5, from = 0.3, len = 0.5, high = -14 }, nil, "world")
	for _, l in { wind, gust, engine } do
		if l then
			l.set(0, nil, 0)
		end
	end
	-- Rising seafaring theme in 6/8: steps are eighth notes, twelve to a bar pair.
	song = Sfx.music({
		bpm = 74,
		scale = Sfx.Scales.major,
		root = -2,
		voices = {
			{ steps = "0.....4.....5.....3.....", octave = -2, vol = 0.5, echo = 0.4 },
			{ steps = "0.24.24.24.25.25.23.13.1", octave = -1, vol = 0.24, echo = 0.4 },
			{ steps = "4..5.47..4..3..1.24.....", octave = 0, vol = 0.34, echo = 0.6, chance = 0.9 },
			{ steps = "0..0..0..0..0..0..0..0..", octave = -2, s = "thud", vol = 0.3, min = 0.35 },
			{ steps = "7.68.7..5.7.65.4..3.12..", octave = 0, vol = 0.26, echo = 0.5, min = 0.5 },
			{ steps = "..x..x..x..x..x..x..x.xx", s = "step", octave = 1, vol = 0.3, min = 0.6 },
		} :: { any },
	})
	Env.onThunder = function()
		Sfx.play("thunder", { vol = 0.6 })
	end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		local step = acc
		acc = 0
		local pose, stats, state = ShipCarry.read()
		local speed, height = 0, 0
		if pose and stats and state then
			speed = math.clamp(math.abs(state.speed) / math.max(1, stats.maxSpeed), 0, 1)
			height = math.clamp((pose.Position.Y - 120) / 260, 0, 1)
		end
		local throttle = math.abs(ShipCarry.controls().throttle)
		if wind then
			wind.set(0.16 + speed * 0.32, 0.55 + speed * 0.4 + height * 0.1, 0.4)
		end
		if gust then
			gust.set(speed * speed * 0.2, 1.1 + speed * 0.5, 0.4)
		end
		if engine then
			engine.set(0.03 + throttle * 0.09, 0.42 + speed * 0.34 + throttle * 0.1, 0.3)
		end
		heat = math.max(0, heat - step * 0.07)
		if song then
			song.intensity(math.clamp(0.22 + speed * 0.28 + height * 0.24 + heat, 0, 1))
		end
		nextCreak -= step * (0.6 + speed)
		if nextCreak <= 0 then
			nextCreak = 4 + math.random() * 6
			Sfx.play("creak", { vol = 0.5 })
		end
	end)
end

return Sounds
