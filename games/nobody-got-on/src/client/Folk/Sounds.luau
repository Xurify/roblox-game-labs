--!strict
--[[ Sounds: the small noises of the passengers. No words, only real recordings (creator "ProSoundEffects").
Every asset number of the passengers is in this file; docs/sounds-folk.md says what each one is.

  Sounds.at(name, kind, position, volume?)
Said by a creature, every kind in its own voice: ask, thanks, hum, cold, cough, afraid, sleep, ahh, sit, step, bye
The same for all: sip, blanket, glass, lamp, lampout, stand, unfold, longstep
  Sounds.names     every name with its kind, for tests
]]
local Sfx = require(script.Parent.Kit.Sfx)

local Sounds = {}

-- { asset, start, length, level }: seconds into the file, seconds long, and the factor that makes all takes equally loud
local TAKES: { [string]: { Sfx.Take } } = {
	-- small light chatter, cut into single syllables
	say = {
		{ 9113989459, 0.76, 0.16, 3.3 },
		{ 9113989459, 1.20, 0.16, 4.0 },
		{ 9113989459, 2.18, 0.24, 2.3 },
		{ 9113989459, 3.74, 0.26, 2.8 },
		{ 9113989459, 4.36, 0.16, 3.6 },
		{ 9113989459, 4.76, 0.18, 2.3 },
		{ 9113989459, 5.44, 0.26, 2.9 },
		{ 9113989459, 6.36, 0.30, 1.25 },
		{ 9113989459, 6.88, 0.14, 3.2 },
	},
	pig = {
		{ 9114684818, 0.36, 0.42, 0.93 },
		{ 9114684818, 1.02, 0.48, 0.77 },
		{ 9114684783, 0.16, 0.54, 1.06 },
		{ 9114684783, 0.90, 0.56, 1.31 },
		{ 9114684783, 2.58, 0.36, 1.2 },
	},
	mouse = {
		{ 9117006438, 0.00, 0.12, 1.65 },
		{ 9117012092, 0.03, 0.28, 1.38 },
		{ 9117012092, 0.40, 0.10, 1.4 },
		{ 9117009309, 0.00, 0.10, 0.88 },
		{ 9117007098, 0.00, 0.10, 0.77 },
		{ 9117008870, 0.00, 0.46, 1.23 },
	},
	cough = {
		{ 9113948416, 0.13, 0.46, 0.46 },
		{ 9113948283, 0.11, 0.40, 0.4 },
		{ 9113948417, 0.00, 0.30, 1.15 },
		{ 9116449574, 0.00, 0.30, 2.56 },
	},
	wing = { { 9113979716, 0.02, 0.56, 10.2 } },
	flame = { { 9114462806, 0.80, 0.90, 1.9 }, { 9114462806, 2.40, 0.90, 1.9 } },
	squeak = { { 9116208296, 0.32, 0.20, 12 }, { 9116208296, 5.08, 0.20, 10.8 }, { 9116208296, 1.02, 0.40, 13 } },
	paper = {
		{ 9126143504, 0.22, 0.34, 5.3 },
		{ 9126143514, 0.52, 0.18, 1.6 },
		{ 9126143266, 0.24, 0.38, 5.2 },
		{ 9120300243, 0.42, 0.66, 6.6 },
	},
	snow = { { 9125965076, 0.50, 0.18, 0.7 }, { 9125965499, 0.88, 0.38, 0.84 }, { 9125965499, 0.16, 0.30, 3.4 } },
	ticks = { { 9113958302, 0.10, 0.45, 1.54 }, { 9113958302, 0.60, 0.50, 1.54 } },
	breath = { { 9113585730, 0.08, 0.40, 9.9 }, { 9113586280, 0.02, 0.32, 12 }, { 9113586144, 0.04, 0.56, 13 } },
	sip = { { 9119956292, 0.10, 0.80, 12 }, { 9119956310, 0.28, 0.66, 12 }, { 9119956311, 0.80, 0.90, 12 } },
	glass = { { 9114596112, 0.12, 0.20, 1.9 }, { 9119927635, 0.00, 0.20, 1.2 }, { 9114596533, 0.94, 0.20, 3.2 } },
	cloth = { { 9113820125, 0.03, 0.18, 1.1 }, { 9125714280, 0.10, 0.36, 0.71 }, { 9119032988, 0.64, 0.58, 2.6 } },
	rub = { { 9113824230, 0.22, 0.50, 4.6 }, { 9119032988, 0.64, 0.58, 2.6 } },
	switch = { { 9116214073, 0.24, 0.12, 4.1 }, { 9116214302, 0.18, 0.14, 8.3 } },
	bulb = { { 9116266633, 0.20, 2.20, 18 } },
	stretch = {
		{ 9125407239, 0.10, 0.80, 1.75 },
		{ 9125407481, 0.08, 0.90, 1.72 },
		{ 9125405163, 0.06, 0.60, 1.85 },
		{ 9125406749, 0.08, 0.50, 3.4 },
	},
	joint = { { 9113930906, 0.42, 0.34, 2.7 }, { 9114810557, 0.27, 0.44, 0.36 }, { 9117613062, 0.23, 0.40, 0.68 } },
	floor = { { 9114493393, 0.00, 0.44, 14 }, { 9114493571, 1.18, 0.30, 14 } },
}

-- voice: takes and pitch; own: what the body itself sounds like
type Voice = { s: string, pitch: number, own: string, loud: number }
local VOICES: { [string]: Voice } = {
	moth = { s = "say", pitch = 0.95, own = "wing", loud = 1.9 },
	hare = { s = "pig", pitch = 0.95, own = "rub", loud = 0.5 },
	lantern = { s = "say", pitch = 0.72, own = "squeak", loud = 1.7 },
	paper = { s = "say", pitch = 1.38, own = "paper", loud = 1.6 },
	snowman = { s = "say", pitch = 0.56, own = "snow", loud = 1.9 },
	matchbox = { s = "mouse", pitch = 0.9, own = "ticks", loud = 0.4 },
}

local recipes: { [string]: Sfx.Recipe } = {
	sip = { jitter = 0.08, reach = 40, layers = { { s = "sip", vol = 0.8 } } },
	blanket = {
		jitter = 0.05,
		reach = 50,
		layers = { { s = "cloth", vol = 0.6 }, { s = "rub", vol = 0.35, at = 0.22 } },
	},
	glass = {
		jitter = 0.04,
		reach = 45,
		layers = { { s = "glass", vol = 0.4 }, { s = "glass", vol = 0.2, at = 0.16, pitch = 1.2 } },
	},
	lamp = {
		jitter = 0.04,
		reach = 45,
		layers = { { s = "switch", vol = 0.5 }, { s = "bulb", vol = 0.12, at = 0.08, cut = 0.8 } },
	},
	lampout = {
		reach = 60,
		layers = {
			{ s = "bulb", vol = 0.55, pitch = 0.8, cut = 1.9 },
			{ s = "bulb", vol = 0.55, at = 1.1, pitch = 0.55, cut = 1.2 },
			{ s = "switch", vol = 0.3, at = 2.7, pitch = 0.7 },
		},
	},
	stand = {
		reach = 90,
		duck = 0.7,
		duckFor = 3,
		layers = { { s = "floor", vol = 0.5, pitch = 0.7 }, { s = "stretch", vol = 0.35, at = 0.35, pitch = 0.6 } },
	},
	unfold = {
		jitter = 0.07,
		reach = 90,
		layers = {
			{ s = "joint", vol = 0.5, pitch = 0.75 },
			{ s = "stretch", vol = 0.3, at = 0.05, pitch = 0.7, cut = 0.35 },
		},
	},
	longstep = {
		jitter = 0.08,
		reach = 80,
		layers = {
			{ s = "joint", vol = 0.35, pitch = 0.55, dull = 8 },
			{ s = "floor", vol = 0.25, at = 0.05, pitch = 0.6 },
		},
	},
}
for kind, v in VOICES do
	-- syllables: { seconds later, pitch, loudness }
	local function speak(name: string, list: { { number } }, own: number, extra: { Sfx.Layer }?)
		local layers: { Sfx.Layer } = extra or {}
		for _, p in list do
			table.insert(layers, { s = v.s, vol = p[3] * v.loud, at = p[1], pitch = v.pitch * p[2] })
		end
		if own > 0 then
			table.insert(layers, { s = v.own, vol = own, at = 0 })
		end
		recipes[name .. "_" .. kind] = { jitter = 0.05, reach = 55, layers = layers }
	end
	speak("ask", { { 0, 0.95, 0.5 }, { 0.2, 1.15, 0.55 } }, 0.2)
	speak("thanks", { { 0, 1.1, 0.5 }, { 0.16, 1.3, 0.5 } }, 0.25)
	speak("hum", { { 0, 0.9, 0.3 }, { 0.3, 1, 0.26 }, { 0.62, 0.85, 0.24 } }, 0)
	speak(
		"cold",
		{ { 0, 1.1, 0.3 }, { 0.11, 1.12, 0.32 }, { 0.22, 1.08, 0.32 }, { 0.33, 1.1, 0.28 }, { 0.44, 1.05, 0.24 } },
		0.3,
		{ { s = "breath", vol = 0.3 } }
	)
	speak("afraid", { { 0, 0.8, 0.42 }, { 0.34, 0.72, 0.34 } }, 0.22)
	speak("bye", { { 0, 1.05, 0.5 }, { 0.17, 1.2, 0.5 }, { 0.36, 1.35, 0.55 } }, 0.3)
	speak("ahh", { { 0.24, 0.8, 0.36 } }, 0, { { s = "breath", vol = 0.5, pitch = math.clamp(v.pitch, 0.7, 1.3) } })
	recipes["cough_" .. kind] = {
		jitter = 0.05,
		reach = 60,
		layers = { { s = "cough", vol = 0.62, pitch = 1.1 + v.pitch * 0.42 }, { s = v.own, vol = 0.15 } },
	}
	recipes["sleep_" .. kind] = {
		jitter = 0.05,
		reach = 30,
		layers = { { s = "breath", vol = 0.7, pitch = math.clamp(v.pitch * 0.8, 0.5, 1.1) } },
	}
	recipes["step_" .. kind] = {
		jitter = 0.1,
		reach = 32,
		group = "step",
		layers = {
			{
				s = v.own,
				vol = if v.own == "snow" then 0.09 elseif v.own == "squeak" or v.own == "ticks" then 0.14 else 0.2,
				dull = 4,
				cut = if v.own == "wing" then nil else 0.25,
			},
		},
	}
	recipes["sit_" .. kind] =
		{ jitter = 0.06, reach = 45, layers = { { s = "cloth", vol = 0.35 }, { s = v.own, vol = 0.4, at = 0.05 } } }
end

Sfx.setup(TAKES, recipes)
Sounds.names = {} :: { string }
for n in recipes do
	table.insert(Sounds.names, n)
end
table.sort(Sounds.names)

function Sounds.at(name: string, kind: string, where: Vector3, volume: number?)
	Sfx.play(if recipes[name] then name else name .. "_" .. kind, { at = where, vol = volume })
end
Sounds.report = Sfx.report
Sounds.preload = Sfx.preload

return Sounds
