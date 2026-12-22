--!strict
-- Every noise in the game. One material: rubber on a wood floor in a packed hall. The crowd is a player:
-- its bed swells with the ball, holds its breath when a hot one flies at you, and roars on the hit.
local Client = script.Parent
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Sfx = require(Kit:WaitForChild("Sfx", 10) :: ModuleScript) :: any

local Sound = {}
Sound.play = Sfx.play
Sound.sting = Sfx.sting
Sound.note = Sfx.note
Sound.report = Sfx.report

local DEF: { [string]: any } = {
	-- interface: rubber taps, a slap for paper, a thump for stamps
	uiHover = { layers = { { s = "step2", pitch = 1.9, vol = 0.16 } }, jitter = 0.05, gap = 0.05, group = "ui" },
	uiClick = {
		layers = {
			{ s = "step", pitch = 1.5, vol = 0.4 },
			{ s = "thud", pitch = 2, vol = 0.5, to = 0.8, high = -8 },
			{ s = "tone", semi = 5, vol = 0.12, hold = 0.07, r = 0.06, at = 0.015 },
		},
		jitter = 0.03,
		group = "ui",
	},
	uiNo = {
		layers = {
			{ s = "thud", pitch = 1.1, vol = 0.5, high = -10 },
			{ s = "tone", semi = -14, vol = 0.32, hold = 0.12, r = 0.05, drive = 0.5 },
			{ s = "tone", semi = -16, vol = 0.32, at = 0.13, hold = 0.18, r = 0.1, drive = 0.5 },
		},
		group = "ui",
	},
	page = {
		layers = {
			{ s = "swish", pitch = 1.5, vol = 0.45 },
			{ s = "step", pitch = 0.8, vol = 0.5, at = 0.1 },
			{ s = "thud", pitch = 1.4, vol = 0.35, at = 0.12 },
		},
		jitter = 0.05,
		group = "ui",
	},
	stamp = {
		layers = {
			{ s = "step", pitch = 0.7, vol = 0.8 },
			{ s = "thud", pitch = 0.75, vol = 1 },
			{ s = "tone", semi = -26, vol = 0.6, hold = 0.2, r = 0.16, to = 0.6 },
			{ s = "swish", pitch = 0.9, vol = 0.22, at = 0.02 },
		},
		group = "ui",
	},
	coin = {
		layers = {
			{ s = "step2", pitch = 2.4, vol = 0.2 },
			{ s = "note", semi = 17, vol = 0.3, len = 0.12 },
			{ s = "note", semi = 24, vol = 0.24, at = 0.05, len = 0.2, echo = 0.2 },
		},
		gap = 0.03,
		group = "ui",
	},
	tick = {
		layers = { { s = "step", pitch = 1.9, vol = 0.35 }, { s = "note", semi = 12, vol = 0.22, len = 0.06 } },
		group = "ui",
	},
	special = {
		layers = {
			{ s = "thud", pitch = 1.5, vol = 0.5 },
			{ s = "tone", semi = 0, vol = 0.24, hold = 0.34, r = 0.24, chorus = 0.5 },
			{ s = "tone", semi = 5, vol = 0.24, at = 0.07, hold = 0.34, r = 0.24, chorus = 0.5 },
			{ s = "tone", semi = 12, vol = 0.24, at = 0.14, hold = 0.5, r = 0.4, chorus = 0.5, echo = 0.25 },
		},
		group = "ui",
	},

	-- the arm
	charge = {
		layers = {
			{ s = "rise", pitch = 1.5, vol = 0.24, len = 0.5, high = -4 },
			{ s = "tone", semi = -17, vol = 0.14, hold = 0.6, a = 0.3, r = 0.08, to = 1.7, high = -10 },
		},
		group = "world",
	},
	charged = {
		layers = { { s = "step2", pitch = 2, vol = 0.4 }, { s = "note", semi = 19, vol = 0.24, len = 0.1 } },
		group = "world",
	},
	throw = {
		layers = {
			{ s = "step", pitch = 1.1, vol = 0.6 },
			{ s = "swish", pitch = 0.95, vol = 1 },
			{ s = "air", pitch = 1.8, vol = 0.4, hold = 0.32, a = 0.02, r = 0.26, to = 0.6, min = 0.45 },
			{ s = "thud", pitch = 1.4, vol = 0.5 },
		},
		jitter = 0.06,
		group = "world",
	},
	throwHot = {
		layers = {
			{ s = "thud", pitch = 0.9, vol = 0.9, drive = 0.3 },
			{ s = "swish", pitch = 0.7, vol = 1 },
			{ s = "rumble", pitch = 1.7, vol = 0.5, hold = 0.55, a = 0.02, r = 0.4, to = 0.7 },
			{ s = "tone", semi = -12, vol = 0.3, hold = 0.45, r = 0.35, to = 0.5, drive = 0.6, wide = 24 },
		},
		group = "world",
	},
	-- climbs one step with every return: Sound.play("rally", { step = n })
	rally = {
		layers = {
			{ s = "tone", semi = -12, vol = 0.34, hold = 0.3, a = 0.01, r = 0.22, chorus = 0.6, drive = 0.3 },
			{ s = "tone", semi = 0, vol = 0.26, hold = 0.34, a = 0.01, r = 0.26, chorus = 0.6, echo = 0.25 },
			{ s = "step2", pitch = 1.5, vol = 0.5 },
		},
		group = "world",
	},
	whiz = {
		layers = {
			{ s = "swish", pitch = 1.6, vol = 0.8 },
			{ s = "air", pitch = 2.6, vol = 0.5, hold = 0.3, a = 0.06, r = 0.2, to = 0.45 },
		},
		jitter = 0.1,
		group = "world",
	},
	whiff = { layers = { { s = "swish", pitch = 1.9, vol = 0.35 } }, jitter = 0.05, group = "world" },

	-- the hit
	hit = {
		layers = {
			{ s = "step", pitch = 0.8, vol = 1 },
			{ s = "thud", pitch = 1.1, vol = 1, drive = 0.3 },
			{ s = "bite", pitch = 0.75, vol = 0.45 },
			{ s = "tone", semi = -17, vol = 0.55, hold = 0.22, r = 0.18, to = 0.45, min = 0.5 },
			{ s = "boom", pitch = 2.2, vol = 0.35, len = 0.5, min = 0.6 },
		},
		jitter = 0.06,
		group = "world",
	},
	ko = {
		layers = {
			{ s = "step", pitch = 0.6, vol = 1 },
			{ s = "thud", pitch = 0.65, vol = 1, drive = 0.35 },
			{ s = "tone", semi = -20, vol = 0.8, hold = 0.6, r = 0.5, to = 0.35 },
			{ s = "boom", pitch = 1.05, vol = 0.8, len = 1.4, wet = true },
			{ s = "air", pitch = 1.2, vol = 0.35, at = 0.06, hold = 0.7, a = 0.05, r = 0.6, to = 0.5 },
		},
		duck = 0.5,
		duckTime = 0.35,
		group = "big",
	},
	catch = {
		layers = {
			{ s = "step", pitch = 0.9, vol = 0.9 },
			{ s = "thud", pitch = 1.5, vol = 1 },
			{ s = "bite", pitch = 1.4, vol = 0.3 },
			{ s = "tone", semi = 5, vol = 0.24, at = 0.03, hold = 0.22, r = 0.18, chorus = 0.4, echo = 0.2 },
		},
		jitter = 0.04,
		group = "world",
	},
	-- the best sound in the game: the leather touches, the hall goes silent for 120 ms, then all of it at once
	perfect = {
		layers = {
			{ s = "step", pitch = 1.6, vol = 0.35 },
			{ s = "step", pitch = 0.55, vol = 1, at = 0.12 },
			{ s = "thud", pitch = 0.6, vol = 1, at = 0.12, drive = 0.35 },
			{ s = "tone", semi = -24, vol = 1, at = 0.12, hold = 0.55, r = 0.45, to = 0.5 },
			{ s = "boom", pitch = 0.8, vol = 0.6, at = 0.12, high = -12, wet = true },
			{ s = "tone", semi = 0, vol = 0.36, at = 0.2, hold = 0.9, a = 0.02, r = 0.6, chorus = 0.8, drive = 0.25 },
			{ s = "tone", semi = 4, vol = 0.36, at = 0.32, hold = 1, a = 0.02, r = 0.7, chorus = 0.8, drive = 0.25 },
			{ s = "choir", semi = 0, vol = 0.34, at = 0.24, hold = 1.3, a = 0.12, r = 0.9, chorus = 1, wet = true },
			{ s = "choir", semi = 4, vol = 0.34, at = 0.34, hold = 1.3, a = 0.12, r = 0.9, chorus = 1, wet = true },
			{ s = "splash", pitch = 0.34, vol = 0.7, at = 0.2, low = -10, high = -8, echo = 0.4 },
		},
		duck = 1,
		duckTime = 0.24,
		group = "big",
	},
	parry = {
		layers = {
			{ s = "step", pitch = 1.2, vol = 1 },
			{ s = "bite", pitch = 1.9, vol = 0.6 },
			{ s = "thud", pitch = 1.8, vol = 0.8 },
			{ s = "tone", semi = 9, vol = 0.3, hold = 0.4, r = 0.36, to = 1.12, chorus = 0.6, echo = 0.3 },
		},
		group = "world",
	},

	-- the floor
	dash = {
		layers = {
			{ s = "step2", pitch = 1.7, vol = 0.9 },
			{ s = "swish", pitch = 1.25, vol = 0.7 },
			{ s = "air", pitch = 1.6, vol = 0.35, hold = 0.24, a = 0.02, r = 0.2, to = 1.5 },
		},
		jitter = 0.08,
		group = "world",
	},
	squeak = {
		layers = {
			{ s = "step2", pitch = 2.2, vol = 0.35, low = -30 },
			{ s = "tone", semi = 21, vol = 0.05, hold = 0.07, a = 0.01, r = 0.04, to = 1.25 },
		},
		jitter = 0.16,
		gap = 0.12,
		group = "world",
	},
	step = {
		layers = { { s = "step", pitch = 1, vol = 0.3 }, { s = "thud", pitch = 1.9, vol = 0.1 } },
		jitter = 0.15,
		gap = 0.05,
		group = "world",
	},
	bounce = {
		layers = {
			{ s = "thud", pitch = 1.3, vol = 0.6 },
			{ s = "tone", semi = -8, vol = 0.2, hold = 0.12, r = 0.1, to = 0.7 },
			{ s = "thud", pitch = 1.45, vol = 0.32, at = 0.26 },
			{ s = "thud", pitch = 1.6, vol = 0.18, at = 0.43 },
		},
		jitter = 0.09,
		gap = 0.05,
		group = "world",
	},
	pickup = {
		layers = {
			{ s = "step2", pitch = 1.3, vol = 0.6 },
			{ s = "thud", pitch = 1.8, vol = 0.45 },
			{ s = "note", semi = 12, vol = 0.12, len = 0.08 },
		},
		jitter = 0.04,
		group = "world",
	},
	block = {
		layers = {
			{ s = "thud", pitch = 1.6, vol = 0.8 },
			{ s = "tone", semi = -5, vol = 0.3, hold = 0.35, r = 0.3, chorus = 0.8, echo = 0.2 },
		},
		group = "world",
	},
	explode = {
		layers = {
			{ s = "thud", pitch = 0.6, vol = 1, drive = 0.4 },
			{ s = "boom", pitch = 0.8, vol = 1, wet = true },
			{ s = "tone", semi = -24, vol = 0.8, hold = 0.7, r = 0.6, to = 0.4 },
			{ s = "rumble", pitch = 0.9, vol = 0.5, at = 0.05, hold = 0.9, r = 0.8 },
		},
		duck = 0.4,
		far = true,
		group = "big",
	},
	well = {
		layers = {
			{ s = "rise", pitch = 0.6, vol = 0.7, echo = 0.3 },
			{ s = "tone", semi = -20, vol = 0.4, hold = 1.1, a = 0.3, r = 0.5, to = 0.6, trem = 7, wide = 30 },
		},
		group = "world",
	},
	cage = {
		layers = {
			{ s = "bite", pitch = 0.9, vol = 0.7 },
			{ s = "tone", semi = -7, vol = 0.3, hold = 0.5, r = 0.4, drive = 0.5, wide = 30, trem = 12 },
		},
		group = "world",
	},
	bonk = {
		layers = {
			{ s = "thud", pitch = 1.4, vol = 0.8 },
			{ s = "tone", semi = 3, vol = 0.24, hold = 0.22, r = 0.16, to = 0.6 },
		},
		group = "world",
	},

	-- the hall
	buzzer = {
		layers = {
			{ s = "tone", semi = -17, vol = 0.55, hold = 0.9, a = 0.01, r = 0.08, drive = 0.8 },
			{ s = "tone", semi = -16, vol = 0.5, hold = 0.9, a = 0.01, r = 0.08, drive = 0.8 },
			{ s = "thud", pitch = 0.7, vol = 0.6 },
		},
		duck = 0.5,
		duckTime = 0.7,
		gap = 0.6,
		group = "big",
	},
	crowd = {
		layers = {
			{ s = "splash", pitch = 0.42, vol = 0.45, low = -14, high = -9, echo = 0.4 },
			{ s = "choir", semi = -3, vol = 0.2, hold = 0.8, a = 0.08, r = 0.6, to = 1.12, chorus = 1, wide = 40 },
			{
				s = "choir",
				semi = 2,
				vol = 0.16,
				at = 0.05,
				hold = 0.8,
				a = 0.1,
				r = 0.6,
				to = 1.1,
				chorus = 1,
				wide = 60,
			},
		},
		jitter = 0.08,
		gap = 0.25,
		group = "world",
	},
	-- the hall says "ooh": the voices fall
	ooh = {
		layers = {
			{
				s = "choir",
				semi = -5,
				vol = 0.34,
				hold = 0.9,
				a = 0.06,
				r = 0.5,
				to = 0.8,
				chorus = 1,
				wide = 40,
				high = -8,
			},
			{
				s = "choir",
				semi = -9,
				vol = 0.34,
				at = 0.05,
				hold = 0.9,
				a = 0.08,
				r = 0.5,
				to = 0.8,
				chorus = 1,
				wide = 55,
				high = -8,
			},
			{ s = "air", pitch = 0.8, vol = 0.3, hold = 0.9, a = 0.1, r = 0.6 },
		},
		jitter = 0.05,
		gap = 0.6,
		group = "world",
	},
	-- the whole hall breathes in
	inhale = {
		layers = {
			{ s = "air", pitch = 0.9, vol = 0.7, hold = 0.55, a = 0.45, r = 0.06, to = 2 },
			{ s = "choir", semi = -10, vol = 0.16, hold = 0.55, a = 0.45, r = 0.06, to = 1.3, chorus = 1, high = -14 },
		},
		gap = 0.8,
		group = "world",
	},
	roar = {
		layers = {
			{ s = "splash", pitch = 0.32, vol = 0.8, low = -10, high = -8, echo = 0.5 },
			{ s = "air", pitch = 1.5, vol = 0.6, hold = 1.9, a = 0.08, r = 1.5 },
			{ s = "choir", semi = -5, vol = 0.24, hold = 1.7, a = 0.06, r = 1.3, to = 1.15, chorus = 1, wide = 50 },
			{
				s = "choir",
				semi = 0,
				vol = 0.24,
				at = 0.06,
				hold = 1.7,
				a = 0.08,
				r = 1.3,
				to = 1.12,
				chorus = 1,
				wide = 70,
			},
			{
				s = "choir",
				semi = 4,
				vol = 0.18,
				at = 0.12,
				hold = 1.6,
				a = 0.1,
				r = 1.2,
				to = 1.1,
				chorus = 1,
				wide = 60,
				min = 0.6,
			},
		},
		jitter = 0.06,
		gap = 0.4,
		group = "world",
	},
	aww = {
		layers = {
			{
				s = "choir",
				semi = -5,
				vol = 0.36,
				hold = 1.5,
				a = 0.1,
				r = 1,
				to = 0.7,
				chorus = 1,
				wide = 50,
				high = -8,
			},
			{
				s = "choir",
				semi = -12,
				vol = 0.36,
				at = 0.08,
				hold = 1.5,
				a = 0.1,
				r = 1,
				to = 0.72,
				chorus = 1,
				wide = 40,
				high = -8,
			},
			{ s = "air", pitch = 0.7, vol = 0.35, hold = 1.6, a = 0.1, r = 1.3 },
		},
		group = "world",
	},
	clap = {
		layers = {
			{ s = "bite", pitch = 2.2, vol = 0.12, echo = 0.4 },
			{ s = "step", pitch = 1.4, vol = 0.25, at = 0.02, echo = 0.4 },
		},
		jitter = 0.25,
		gap = 0.05,
		group = "world",
	},
	confetti = {
		layers = {
			{ s = "thud", pitch = 1.8, vol = 0.7 },
			{ s = "boom", pitch = 2.4, vol = 0.4, len = 0.4 },
			{ s = "air", pitch = 2, vol = 0.4, at = 0.03, hold = 0.6, r = 0.5, to = 0.6 },
		},
		group = "world",
	},
	-- call them out: a finger jabbed at your rival, then nothing but a heartbeat
	stab = {
		layers = {
			{ s = "step", pitch = 0.7, vol = 1 },
			{ s = "thud", pitch = 0.6, vol = 1, drive = 0.4 },
			{ s = "tone", semi = -24, vol = 0.8, hold = 0.7, r = 0.5, drive = 0.6 },
			{ s = "tone", semi = -12, vol = 0.5, hold = 0.7, r = 0.5, drive = 0.6, wide = 14 },
			{ s = "tone", semi = -9, vol = 0.4, hold = 0.7, r = 0.5, drive = 0.5, wide = 14 },
		},
		duck = 0.95,
		duckTime = 1,
		group = "big",
	},
	heart = {
		layers = {
			{ s = "tone", semi = -29, vol = 1, hold = 0.14, a = 0.01, r = 0.1, to = 0.6 },
			{ s = "thud", pitch = 0.5, vol = 0.7, high = -20 },
			{ s = "tone", semi = -31, vol = 0.8, at = 0.24, hold = 0.16, a = 0.01, r = 0.12, to = 0.6 },
			{ s = "thud", pitch = 0.46, vol = 0.5, at = 0.24, high = -20 },
		},
		group = "big",
	},
}

for name, d in DEF do
	Sfx.define(name, d)
end

-- Grand moments --------------------------------------------------------------------------------------

-- the round is yours: brass and choir over the roar
function Sound.victory(grand: boolean?)
	Sfx.duck(0.9, 1.4, 1.4)
	Sfx.impact(0.7)
	Sfx.chord({ -15, -8, -3, 0, 4 }, 1.5, { drive = 0.4, a = 0.03, strum = 0.05 })
	Sfx.chord({ -3, 0, 4, 9 }, 2, { s = "choir", a = 0.2, chorus = 1, at = 0.1 })
	if grand then
		task.delay(0.55, Sfx.chord, { -10, -3, 2, 6, 9 }, 1.9, { drive = 0.4, a = 0.03, strum = 0.04 })
	end
	Sfx.play("roar", { vol = 1 })
end

function Sound.defeat()
	Sfx.duck(0.8, 1.2, 1.4)
	Sfx.play("aww")
	Sfx.chord({ -20, -13, -10 }, 1.3, { drive = 0.2, a = 0.05, to = 0.94 })
end

-- a crate shakes, then opens
Sound.riser = Sfx.riser
function Sound.reveal()
	Sfx.impact(0.8)
	Sfx.chord({ -12, -5, 0, 4, 7 }, 1.4, { s = "choir", a = 0.02, strum = 0.03 })
	Sfx.chord({ 0, 4, 7, 12 }, 1, { a = 0.02, strum = 0.05, vol = 0.18 })
end

-- Places and beds ------------------------------------------------------------------------------------

local hush: any, voices: any, wind: any = nil, nil, nil
local where = ""
function Sound.place(name: string)
	if name ~= where then
		where = name
		Sfx.place(if name == "court" then "hall" else "open", 0.8)
	end
end

local crowdClock, heartClock = 0, 0
local quietUntil, breathUntil = 0, 0
-- stakes: 0-1, how close either team is to the last point
Sound.stakes = 0

-- Walk-out: music and crowd drop away and only a heartbeat is left, until the first throw.
function Sound.faceOff(seconds: number)
	quietUntil = os.clock() + seconds
	heartClock = 0.9
	Sfx.duck(0.92, seconds, 0.4)
end
function Sound.release()
	if quietUntil > os.clock() then
		quietUntil = 0
		Sfx.duck(0, 0.01, 0.3)
	end
end
-- A hot ball is in the air: the hall breathes in and stops.
function Sound.breath(seconds: number, vol: number?)
	breathUntil = os.clock() + seconds
	Sfx.play("inhale", { vol = vol or 0.9 })
end

-- Every frame. speed: fastest ball in the air (studs/s). heat: 0-1.
function Sound.crowd(dt: number, playing: boolean, speed: number, heat: number)
	if not hush then
		hush = Sfx.loop({ s = "air", pitch = 1.1, vol = 0.12, high = -6, rec = "amb" }, nil, "amb")
		voices = Sfx.loop({ s = "choir", semi = -10, vol = 0.01, chorus = 1, trem = 0.7, high = -12 }, nil, "amb")
		wind = Sfx.loop({ s = "air", pitch = 0.45, vol = 0.05, high = -14, rec = "amb2" }, nil, "amb")
	end
	local now = os.clock()
	if now < quietUntil then
		heartClock += dt
		if heartClock >= 0.92 then
			heartClock = 0
			Sfx.play("heart", { vol = 0.9 })
		end
	end
	crowdClock -= dt
	if crowdClock > 0 then
		return
	end
	crowdClock = 0.12
	local fast = math.clamp((speed - 30) / 110, 0, 1)
	local up = math.clamp(fast * 0.5 + heat * 0.6 + Sound.stakes ^ 2 * 0.4, 0, 1)
	if now < breathUntil then
		up = 0
	end
	local k = if playing then 1 else 0.3
	hush.set((0.16 + 0.5 * up) * k, 1 + up * 0.5, 0.25)
	voices.set((0.03 + 0.2 * up) * k, 2 ^ ((-10 + up * 4) / 12), 0.3)
	wind.set(if playing then 0.06 else 0.3, 0.42 + math.sin(now * 0.35) * 0.08, 0.3)
end

-- Music ----------------------------------------------------------------------------------------------

local music: any = nil

-- One groove, four floors: 0 = menu (keys and pad), 1 = kick and snare, 2 = bass, 3 = hats, horns and lead.
function Sound.startMusic()
	if music then
		return
	end
	music = Sfx.music({
		bpm = 92,
		swing = 0.22,
		track = "main",
		scale = Sfx.Scales.minorPenta,
		root = -3,
		voices = {
			{ s = "note", steps = "0..2..3...2.4...0..2..3...5.4.3.", octave = 0, vol = 0.32, echo = 0.4, high = -8 },
			{ s = "note", steps = "................7...5...4...3...", octave = 1, vol = 0.14, echo = 0.6 },
			{
				s = "tone",
				steps = "0...............3...............",
				octave = -1,
				vol = 0.1,
				hold = 15,
				chord = { 2, 4 },
				a = 0.5,
				r = 0.8,
				chorus = 0.8,
				high = -12,
			},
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
				vol = 0.36,
				len = 0.2,
				low = -10,
				min = 1,
			},
			{
				s = "tone",
				steps = "0..0....0.3.....0..0....3.2.0...",
				octave = -2,
				vol = 0.5,
				hold = 1.6,
				r = 0.08,
				drive = 0.2,
				high = -18,
				min = 2,
			},
			{ s = "step2", steps = "0.0.0.0.0.0.000.0.0.0.0.0.0.0.00", octave = 1, vol = 0.18, low = -30, min = 2 },
			{
				s = "tone",
				steps = "0.....0.........3.....2.........",
				octave = 0,
				vol = 0.16,
				hold = 1.4,
				chord = { 2, 4 },
				a = 0.02,
				r = 0.1,
				drive = 0.6,
				chorus = 0.5,
				min = 3,
			},
			{
				s = "note",
				steps = "5...7..5....4...5...7..9....7...",
				octave = 1,
				vol = 0.22,
				echo = 0.4,
				drive = 0.2,
				min = 3,
			},
		},
	})
	Sound.intensity(0)
end

-- a win answered in key with the beat
function Sound.answer(degrees: { number })
	if music then
		music.sting(degrees, { s = "tone", hold = 0.5, chorus = 0.6, drive = 0.3, vol = 0.4 })
	end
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
