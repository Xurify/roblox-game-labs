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
		{ 9113989459, 0.76, 0.16, 1.60 },
		{ 9113989459, 1.20, 0.16, 1.88 },
		{ 9113989459, 2.18, 0.24, 1.28 },
		{ 9113989459, 3.74, 0.26, 1.43 },
		{ 9113989459, 4.36, 0.16, 1.87 },
		{ 9113989459, 4.76, 0.18, 1.19 },
		{ 9113989459, 5.44, 0.26, 1.46 },
		{ 9113989459, 6.36, 0.30, 0.73 },
		{ 9113989459, 6.88, 0.14, 2.21 },
	},
	pig = {
		{ 9114684818, 0.36, 0.42, 0.49 },
		{ 9114684818, 1.02, 0.48, 0.41 },
		{ 9114684783, 0.16, 0.54, 0.56 },
		{ 9114684783, 0.90, 0.56, 0.70 },
		{ 9114684783, 2.58, 0.36, 0.61 },
	},
	mouse = {
		{ 9117006438, 0.00, 0.12, 1.08 },
		{ 9117012092, 0.03, 0.28, 0.69 },
		{ 9117012092, 0.40, 0.10, 1.09 },
		{ 9117009309, 0.00, 0.10, 0.65 },
		{ 9117007098, 0.00, 0.10, 0.57 },
		{ 9117008870, 0.00, 0.46, 0.70 },
	},
	cough = {
		{ 9113948416, 0.13, 0.46, 0.35 },
		{ 9113948283, 0.11, 0.40, 0.35 },
		{ 9113948417, 0.00, 0.30, 0.81 },
		{ 9116449574, 0.00, 0.30, 1.73 },
	},
	wing = { { 9113979716, 0.02, 0.56, 6.02 } },
	squeak = { { 9116208296, 0.32, 0.20, 8.78 }, { 9116208296, 5.08, 0.20, 5.27 }, { 9116208296, 1.02, 0.40, 7.63 } },
	paper = {
		{ 9126143504, 0.22, 0.34, 2.66 },
		{ 9126143514, 0.52, 0.18, 0.72 },
		{ 9126143266, 0.24, 0.38, 2.63 },
		{ 9120300243, 0.42, 0.66, 3.27 },
	},
	snow = { { 9125965076, 0.50, 0.18, 0.54 }, { 9125965499, 0.88, 0.38, 0.62 }, { 9125965499, 0.16, 0.30, 3.27 } },
	ticks = { { 9113958302, 0.10, 0.45, 0.90 }, { 9113958302, 0.60, 0.50, 1.16 } },
	breath = { { 9113585730, 0.08, 0.40, 7.03 }, { 9113586280, 0.02, 0.32, 9.56 }, { 9113586144, 0.04, 0.56, 11.85 } },
	sip = { { 9119956292, 0.10, 0.80, 7.29 }, { 9119956310, 0.28, 0.66, 9.36 }, { 9119956311, 0.80, 0.90, 8.50 } },
	glass = { { 9114596112, 0.12, 0.20, 1.32 }, { 9119927635, 0.00, 0.20, 0.70 }, { 9114596533, 0.94, 0.20, 1.79 } },
	cloth = { { 9113820125, 0.03, 0.18, 0.88 }, { 9125714280, 0.10, 0.36, 0.63 }, { 9119032988, 0.64, 0.58, 1.75 } },
	rub = { { 9113824230, 0.22, 0.50, 2.48 }, { 9119032988, 0.64, 0.58, 1.75 } },
	switch = { { 9116214073, 0.24, 0.12, 3.96 }, { 9116214302, 0.18, 0.14, 4.31 } },
	bulb = { { 9116266633, 0.20, 2.20, 10.73 } },
	stretch = {
		{ 9125407239, 0.10, 0.80, 0.95 },
		{ 9125407481, 0.08, 0.90, 0.90 },
		{ 9125405163, 0.06, 0.60, 0.89 },
		{ 9125406749, 0.08, 0.50, 1.80 },
	},
	joint = { { 9113930906, 0.42, 0.34, 1.61 }, { 9114810557, 0.27, 0.44, 0.27 }, { 9117613062, 0.23, 0.40, 0.34 } },
	floor = { { 9114493393, 0.00, 0.44, 13.89 }, { 9114493571, 1.18, 0.30, 10.48 } },
}

-- voice: takes and pitch; own: what the body itself sounds like
type Voice = { s: string, pitch: number, own: string, loud: number }
local VOICES: { [string]: Voice } = {
	fox = { s = "say", pitch = 1.05, own = "rub", loud = 1 },
	hare = { s = "pig", pitch = 0.95, own = "rub", loud = 1 },
	lantern = { s = "say", pitch = 0.72, own = "squeak", loud = 1 },
	paper = { s = "say", pitch = 1.38, own = "paper", loud = 1 },
	snowman = { s = "say", pitch = 0.56, own = "snow", loud = 1 },
	matchbox = { s = "mouse", pitch = 0.9, own = "ticks", loud = 0.85 },
	hedgehog = { s = "pig", pitch = 1.25, own = "rub", loud = 0.9 },
	duckling = { s = "mouse", pitch = 0.7, own = "wing", loud = 0.9 },
	alien = { s = "say", pitch = 1.5, own = "snow", loud = 1 },
}

local recipes: { [string]: Sfx.Recipe } = {
	sip = { jitter = 0.08, reach = 40, layers = { { s = "sip", vol = 0.2 } } },
	blanket = {
		jitter = 0.05,
		reach = 50,
		layers = { { s = "cloth", vol = 0.24 }, { s = "rub", vol = 0.14, at = 0.22 } },
	},
	glass = {
		jitter = 0.04,
		reach = 45,
		layers = { { s = "glass", vol = 0.2 }, { s = "glass", vol = 0.1, at = 0.16, pitch = 1.2 } },
	},
	lamp = {
		jitter = 0.04,
		reach = 45,
		layers = { { s = "switch", vol = 0.22 }, { s = "bulb", vol = 0.05, at = 0.08, cut = 0.8 } },
	},
	lampout = {
		reach = 60,
		layers = {
			{ s = "bulb", vol = 0.2, pitch = 0.8, cut = 1.9 },
			{ s = "bulb", vol = 0.2, at = 1.1, pitch = 0.55, cut = 1.2 },
			{ s = "switch", vol = 0.26, at = 2.7, pitch = 0.7 },
		},
	},
	stand = {
		reach = 90,
		duck = 0.7,
		duckFor = 3,
		layers = { { s = "floor", vol = 0.34, pitch = 0.7 }, { s = "stretch", vol = 0.26, at = 0.35, pitch = 0.6 } },
	},
	unfold = {
		jitter = 0.07,
		reach = 90,
		layers = {
			{ s = "joint", vol = 0.36, pitch = 0.75 },
			{ s = "stretch", vol = 0.2, at = 0.05, pitch = 0.7, cut = 0.35 },
		},
	},
	longstep = {
		jitter = 0.08,
		reach = 80,
		layers = {
			{ s = "joint", vol = 0.24, pitch = 0.55, dull = 8 },
			{ s = "floor", vol = 0.17, at = 0.05, pitch = 0.6 },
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
	-- on the scale of Sounds/Recipes.luau: a wish is as loud as a sign, a hum is hardly there
	speak("ask", { { 0, 0.95, 0.3 }, { 0.2, 1.15, 0.33 } }, 0.1)
	speak("thanks", { { 0, 1.1, 0.26 }, { 0.16, 1.3, 0.26 } }, 0.12)
	speak("hum", { { 0, 0.9, 0.17 }, { 0.3, 1, 0.15 }, { 0.62, 0.85, 0.13 } }, 0)
	speak(
		"cold",
		{ { 0, 1.1, 0.18 }, { 0.11, 1.12, 0.2 }, { 0.22, 1.08, 0.2 }, { 0.33, 1.1, 0.17 }, { 0.44, 1.05, 0.14 } },
		0.1,
		{ { s = "breath", vol = 0.16 } }
	)
	speak("afraid", { { 0, 0.8, 0.25 }, { 0.34, 0.72, 0.2 } }, 0.1)
	speak("bye", { { 0, 1.05, 0.26 }, { 0.17, 1.2, 0.26 }, { 0.36, 1.35, 0.28 } }, 0.12)
	speak("ahh", { { 0.24, 0.8, 0.18 } }, 0, { { s = "breath", vol = 0.2, pitch = math.clamp(v.pitch, 0.7, 1.3) } })
	recipes["cough_" .. kind] = {
		jitter = 0.05,
		reach = 60,
		layers = { { s = "cough", vol = 0.28, pitch = 1.1 + v.pitch * 0.42 }, { s = v.own, vol = 0.06 } },
	}
	-- somebody who shivers for a minute is heard, but not every time as if it were the first
	for _, sign in { "cold_", "cough_", "afraid_" } do
		recipes[sign .. kind].tire = 0.42
	end
	recipes["sleep_" .. kind] = {
		jitter = 0.05,
		reach = 30,
		layers = { { s = "breath", vol = 0.24, pitch = math.clamp(v.pitch * 0.8, 0.5, 1.1) } },
	}
	recipes["step_" .. kind] = {
		jitter = 0.1,
		reach = 32,
		group = "step",
		-- wings do not flap at every step
		gap = if v.own == "wing" then 1.6 else 0.12,
		layers = {
			{
				s = v.own,
				vol = if v.own == "wing" then 0.07 elseif v.own == "ticks" then 0.13 else 0.1,
				dull = 4,
				cut = if v.own == "wing" then nil else 0.25,
			},
		},
	}
	recipes["sit_" .. kind] =
		{ jitter = 0.06, reach = 45, layers = { { s = "cloth", vol = 0.17 }, { s = v.own, vol = 0.13, at = 0.05 } } }
end

Sfx.setup(TAKES, recipes)
Sounds.names = {} :: { string }
for n in recipes do
	table.insert(Sounds.names, n)
end
table.sort(Sounds.names)

-- these speak with the voices there are: every recording in the game is measured (docs/sounds.md), theirs would not be
local LIKE: { [string]: string } = {
	cat = "fox",
	mouse = "matchbox",
	owl = "duckling",
	frog = "hare",
	cow = "hare",
	goldfish = "duckling",
	pufferfish = "hedgehog",
	seahorse = "hare",
	shark = "fox",
}
local DEEP: { [string]: number } = { cow = 0.8 } -- the same recordings, lower: a cow must not sound like a hare
function Sounds.at(name: string, kind: string, where: Vector3, volume: number?)
	Sfx.play(if recipes[name] then name else name .. "_" .. (LIKE[kind] or kind), {
		at = where,
		vol = volume,
		pitch = DEEP[kind],
	})
end
-- through a small speaker: a wall in between takes the top off
function Sounds.through(voice: string, where: Vector3, pitch: number)
	Sfx.play("hum_" .. (LIKE[voice] or voice), { at = where, vol = 1.5, pitch = pitch * (DEEP[voice] or 1), walls = 1 })
end
-- Sound.luau sets it: the crackle is a recording of the bus, not of the passengers
Sounds.radio = function(_: Vector3, _: number) end
-- The new figures say more than there are recordings for: until somebody makes their own, the nearest of these is played.
local NEAR: { [string]: string } = {
	scared = "afraid",
	aloft = "ahh",
	shelf = "ask",
	mine = "ask",
	giggle = "bye",
	hello = "bye",
	thirsty = "cough",
	dry = "cough",
	yawn = "ahh",
	hot = "ahh",
	angry = "ask",
	sneeze = "cough",
	fight = "ask",
	sulk = "afraid",
	grab = "ask",
	whisper = "hum",
	jump = "thanks",
	hop = "sit",
	hiccup = "sit",
	strain = "ask",
	squeak = "ask",
	pant = "sleep",
	plop = "blanket",
	puff = "blanket",
	splat = "sit",
	mug = "glass",
}
function Sounds.kid(what: string, voice: string, where: Vector3, volume: number?)
	local name = NEAR[what] or what
	for _, full in { name, name .. "_" .. (LIKE[voice] or voice), name .. "_fox" } do
		if recipes[full] then
			Sfx.play(full, { at = where, vol = volume, pitch = DEEP[voice] })
			return
		end
	end
end
Sounds.report = Sfx.report
Sounds.preload = Sfx.preload

return Sounds
