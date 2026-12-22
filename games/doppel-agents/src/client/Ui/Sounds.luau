--!strict
-- The caper's ears: paper, a typewriter and finger snaps over an upright bass. The band is your cover:
-- as somebody starts to watch, the players stop one by one until only the bass is left, then only your own shoes.
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local Sounds = {}

Sfx.define("paperHover", {
	layers = { { s = "swish", pitch = 3.6, vol = 0.1, len = 0.12, low = -30, high = 6 } },
	gap = 0.05,
	jitter = 0.1,
})
Sfx.define("snap", {
	layers = {
		{ s = "step", pitch = 2.9, vol = 0.5, low = -20, high = 8 },
		{ s = "step2", pitch = 4.2, vol = 0.35, at = 0.012, low = -30, high = 8, echo = 0.4 },
	},
	jitter = 0.04,
})
-- The photographer winds on, then the shutter and the bulb.
Sfx.define("wind", {
	layers = {
		{ s = "step", pitch = 3.8, vol = 0.4, low = -20, high = 6 },
		{ s = "step", pitch = 4.1, vol = 0.35, at = 0.05, low = -20, high = 6 },
		{ s = "step2", pitch = 3.2, vol = 0.4, at = 0.11, low = -20, high = 6 },
	},
})
Sfx.define("shutter", {
	layers = {
		{ s = "step2", pitch = 2.4, vol = 0.8 },
		{ s = "swish", pitch = 2.8, vol = 0.5, at = 0.02, len = 0.3, low = -20 },
		{ s = "step", pitch = 1.9, vol = 0.6, at = 0.09 },
	},
	duck = 0.5,
	duckTime = 0.8,
})
Sfx.define("deny", {
	layers = { { s = "thud", pitch = 1.9, vol = 0.35, len = 0.2 }, { s = "note", semi = -17, vol = 0.3, len = 0.08 } },
	gap = 0.2,
})
Sfx.define("paper", {
	layers = {
		{ s = "swish", pitch = 2.3, vol = 0.32, len = 0.4, low = -24, high = 5 },
		{ s = "swish", pitch = 3.4, vol = 0.2, at = 0.05, len = 0.3, low = -30, high = 8 },
	},
	jitter = 0.12,
	gap = 0.05,
})
Sfx.define("paperAway", {
	layers = { { s = "swish", pitch = 3, vol = 0.24, len = 0.3, low = -26, high = 4 } },
	jitter = 0.1,
	gap = 0.05,
})
Sfx.define("stamp", {
	layers = {
		{ s = "thud", pitch = 1.1, vol = 0.9 },
		{ s = "step2", pitch = 0.8, vol = 0.5, at = 0.01 },
		{ s = "swish", pitch = 2.6, vol = 0.12, at = 0.09, len = 0.2, low = -20 },
	},
	gap = 0.08,
})
Sfx.define("typed", {
	layers = { { s = "step", pitch = 3.4, vol = 0.12, low = -20 } },
	jitter = 0.18,
	gap = 0.03,
})
Sfx.define("noticed", {
	layers = {
		{ s = "note", semi = 3, vol = 0.45, low = -3 },
		{ s = "note", semi = 9, vol = 0.45 },
		{ s = "note", semi = 2, vol = 0.45, at = 0.13, echo = 0.7 },
		{ s = "note", semi = 8, vol = 0.45, at = 0.13, echo = 0.7 },
		{ s = "swish", pitch = 1.4, vol = 0.3 },
	},
	gap = 0.6,
})
Sfx.define("ghosted", {
	layers = {
		{ s = "swish", pitch = 1.5, vol = 0.5, len = 0.6, low = -12 },
		{ s = "note", semi = -5, vol = 0.45, at = 0.05 },
		{ s = "note", semi = 2, vol = 0.45, at = 0.14 },
		{ s = "note", semi = 5, vol = 0.45, at = 0.23 },
		{ s = "note", semi = 9, vol = 0.5, at = 0.42, echo = 1 },
		{ s = "note", semi = 14, vol = 0.45, at = 0.42, echo = 1 },
		{ s = "thud", pitch = 1, vol = 0.7, at = 0.42 },
		{ s = "splash", pitch = 3.6, vol = 0.12, at = 0.42, low = -40, high = 8 },
	},
})
Sfx.define("intel", {
	layers = {
		{ s = "swish", pitch = 2.4, vol = 0.25, len = 0.3, low = -20 },
		{ s = "note", semi = 7, vol = 0.35, at = 0.05 },
		{ s = "note", semi = 10, vol = 0.35, at = 0.12 },
		{ s = "note", semi = 14, vol = 0.42, at = 0.2, echo = 0.7 },
	},
	gap = 0.1,
})
Sfx.define("bad", {
	layers = {
		{ s = "note", semi = -4, vol = 0.45 },
		{ s = "note", semi = -10, vol = 0.5, at = 0.1, echo = 0.5 },
		{ s = "thud", pitch = 0.8, vol = 0.6 },
	},
	gap = 0.3,
})
Sfx.define("iris", {
	layers = {
		{ s = "rise", pitch = 1.1, vol = 0.3, low = -8 },
		{ s = "swish", pitch = 1.2, vol = 0.3, len = 0.7, low = -16 },
	},
})
-- A theatre lamp thrown on.
Sfx.define("spotlight", {
	layers = {
		{ s = "step2", pitch = 1.3, vol = 0.6 },
		{ s = "thud", pitch = 1.5, vol = 0.45, at = 0.01 },
		{ s = "note", semi = -10, vol = 0.22, at = 0.02, echo = 0.6 },
	},
	jitter = 0.05,
})
-- Elastic snaps, the mask flies.
Sfx.define("unmask", {
	layers = {
		{ s = "step", pitch = 3.8, vol = 0.4, low = -20, high = 8 },
		{ s = "swish", pitch = 2.7, vol = 0.34, at = 0.03, len = 0.35, low = -22, high = 6 },
	},
	jitter = 0.08,
})
Sfx.define("best", {
	layers = {
		{ s = "thud", pitch = 1.1, vol = 0.8 },
		{ s = "note", semi = 5, vol = 0.4, at = 0.08 },
		{ s = "note", semi = 9, vol = 0.4, at = 0.16 },
		{ s = "note", semi = 14, vol = 0.45, at = 0.24, echo = 0.9 },
	},
	gap = 0.3,
})
-- Three keys of a telegraph, then the slip of paper.
Sfx.define("telegram", {
	layers = {
		{ s = "note", semi = 12, vol = 0.22, len = 0.05 },
		{ s = "note", semi = 12, vol = 0.22, at = 0.1, len = 0.05 },
		{ s = "note", semi = 12, vol = 0.22, at = 0.2, len = 0.16 },
		{ s = "swish", pitch = 2.3, vol = 0.3, at = 0.3, len = 0.35, low = -24, high = 5 },
	},
	gap = 0.5,
})
Sfx.define("tick", { layers = { { s = "note", semi = 19, vol = 0.12, len = 0.03 } }, gap = 0.04 })

-- The Kit's own names, in this game's material.
Sfx.define("open", {
	layers = {
		{ s = "swish", pitch = 1.7, vol = 0.34, len = 0.55, low = -22, high = 4 },
		{ s = "thud", pitch = 1.6, vol = 0.3, at = 0.12 },
	},
})
Sfx.define("coin", {
	layers = {
		{ s = "note", semi = 24, vol = 0.16, len = 0.05 },
		{ s = "note", semi = 29, vol = 0.18, at = 0.07, len = 0.12, echo = 0.4 },
	},
	jitter = 0.03,
	gap = 0.06,
})
-- A cash drawer of vibraphone: struck, then left to shimmer.
Sfx.define("reward", {
	layers = {
		{ s = "step2", pitch = 2.6, vol = 0.3, low = -20 },
		{ s = "tone", semi = 2, vol = 0.16, hold = 0.5, a = 0.004, r = 0.8, trem = 5, at = 0.03 },
		{ s = "tone", semi = 5, vol = 0.16, hold = 0.45, a = 0.004, r = 0.8, trem = 5, at = 0.1 },
		{ s = "tone", semi = 9, vol = 0.16, hold = 0.4, a = 0.004, r = 0.9, trem = 5, at = 0.17 },
		{ s = "tone", semi = 16, vol = 0.12, hold = 0.35, a = 0.004, r = 1, trem = 5, at = 0.24, echo = 0.5 },
	},
	gap = 0.25,
	group = "big",
})
-- Shoes. Yours are dry and close; everybody else's come from where they stand.
Sfx.define("shoe", {
	layers = {
		{ s = "step", pitch = 1.5, vol = 0.3, low = -4, high = -8 },
		{ s = "thud", pitch = 2.2, vol = 0.1, len = 0.08, high = -20 },
	},
	jitter = 0.09,
	gap = 0.12,
	group = "world",
})
Sfx.define("shoeOther", {
	layers = { { s = "step2", pitch = 1.3, vol = 0.34, low = -6, high = -10 } },
	jitter = 0.14,
	gap = 0.09,
	group = "world",
})
Sfx.define("boots", {
	layers = {
		{ s = "thud", pitch = 1.3, vol = 0.6 },
		{ s = "step", pitch = 1, vol = 0.45, at = 0.015 },
	},
	jitter = 0.08,
	gap = 0.08,
	group = "world",
})
-- A coat turned inside out.
Sfx.define("flip", {
	layers = {
		{ s = "swish", pitch = 1.9, vol = 0.42, len = 0.4, low = -18, high = 3 },
		{ s = "step2", pitch = 3, vol = 0.28, at = 0.16, low = -20 },
		{ s = "tone", semi = 5, vol = 0.12, hold = 0.12, a = 0.004, r = 0.4, trem = 5, at = 0.17 },
		{ s = "tone", semi = 12, vol = 0.12, hold = 0.12, a = 0.004, r = 0.5, trem = 5, at = 0.24 },
	},
	jitter = 0.03,
})
Sfx.define("flipOther", {
	layers = { { s = "swish", pitch = 2.1, vol = 0.4, len = 0.35, low = -18 } },
	jitter = 0.08,
	gap = 0.15,
	group = "world",
})
Sfx.define("glass", {
	layers = {
		{ s = "note", semi = 26, vol = 0.16, len = 0.05, low = -40 },
		{ s = "note", semi = 31, vol = 0.12, at = 0.03, len = 0.09, low = -40 },
	},
	jitter = 0.12,
	group = "world",
})
Sfx.define("gadget", {
	layers = {
		{ s = "step", pitch = 2.4, vol = 0.4 },
		{ s = "note", semi = 10, vol = 0.2, at = 0.05, len = 0.05, echo = 0.4 },
		{ s = "swish", pitch = 3, vol = 0.24, at = 0.04, len = 0.25, low = -20 },
	},
	jitter = 0.05,
	gap = 0.1,
})
-- The mains go: a knife switch, then the hum runs down.
Sfx.define("lights", {
	layers = {
		{ s = "thud", pitch = 0.8, vol = 0.8 },
		{ s = "step2", pitch = 0.7, vol = 0.5, at = 0.02 },
		{ s = "tone", semi = -17, vol = 0.3, hold = 0.8, a = 0.01, r = 0.5, to = 0.4, high = -20, at = 0.05 },
	},
	group = "big",
	duck = 0.5,
	duckTime = 0.9,
})
Sfx.define("lost", {
	layers = {
		{ s = "tone", semi = 2, vol = 0.14, hold = 0.25, a = 0.01, r = 0.6, trem = 5 },
		{ s = "tone", semi = -3, vol = 0.14, hold = 0.35, a = 0.01, r = 0.9, trem = 5, at = 0.2 },
	},
	gap = 0.5,
})
-- The vault: bolts, a long hinge, and air that has not moved in years.
Sfx.define("vault", {
	layers = {
		{ s = "step2", pitch = 0.6, vol = 0.6 },
		{ s = "step2", pitch = 0.55, vol = 0.6, at = 0.16 },
		{ s = "thud", pitch = 0.6, vol = 0.9, at = 0.34 },
		{ s = "tone", semi = -22, vol = 0.3, hold = 0.9, a = 0.2, r = 0.7, to = 1.12, drive = 0.3, at = 0.36 },
		{ s = "air", pitch = 0.7, vol = 0.2, hold = 0.9, a = 0.3, r = 0.8, at = 0.5 },
	},
	group = "big",
	duck = 0.5,
	duckTime = 1.2,
})
Sfx.define("caught", {
	layers = {
		{ s = "thud", pitch = 0.7, vol = 0.9 },
		{ s = "tone", semi = -5, vol = 0.24, hold = 0.7, a = 0.01, r = 0.5, to = 0.6, drive = 0.3 },
		{ s = "tone", semi = -2, vol = 0.2, hold = 0.7, a = 0.01, r = 0.5, to = 0.6, drive = 0.3 },
	},
	group = "big",
	gap = 0.5,
})
-- One slow finger snap in an empty hall.
Sfx.define("slowSnap", {
	layers = {
		{ s = "step", pitch = 2.5, vol = 0.75, low = -14, high = 6 },
		{ s = "step2", pitch = 3.6, vol = 0.4, at = 0.012, low = -24, high = 6, echo = 0.7 },
	},
	group = "big",
})

-- The band. `max` is how much suspicion each player will put up with before they lower their instrument.
local calm: Sfx.Song = {
	bpm = 104,
	swing = 0.3,
	scale = Sfx.Scales.dorian,
	root = -5,
	track = "main",
	voices = {
		-- upright bass
		{
			s = "tone",
			steps = "0...2...4...5...6...5...4...1...",
			octave = -2,
			vol = 0.42,
			hold = 2,
			a = 0.005,
			r = 0.16,
			low = 5,
			high = -24,
			max = 0.82,
		},
		{ s = "step", steps = "0...2...4...5...6...5...4...1...", octave = 0, vol = 0.05, high = -20, max = 0.82 },
		-- finger snaps on two and four
		{ s = "step", steps = "....8.......8...", vol = 0.3, low = -30, high = 8, max = 0.55 },
		-- brushes
		{ s = "swish", steps = "7..77..77..77..7", octave = 1, vol = 0.05, len = 0.1, low = -40, high = 2, max = 0.4 },
		-- vibraphone
		{
			s = "tone",
			steps = "..0...............1.............",
			octave = 0,
			chord = { 2, 4, 6 },
			vol = 0.09,
			hold = 6,
			a = 0.006,
			r = 0.7,
			chorus = 0.5,
			wide = 6,
			echo = 0.4,
			max = 0.26,
		},
		{
			s = "tone",
			steps = "........7...9.......b...9...7...................4...7...6.......",
			octave = 0,
			vol = 0.1,
			hold = 2,
			a = 0.005,
			r = 0.4,
			chorus = 0.3,
			echo = 0.7,
			chance = 0.75,
			max = 0.12,
		},
	},
}
-- The case is under your arm: the same bass, a held breath of low brass, and a typewriter keeping time.
local tense: Sfx.Song = {
	bpm = 116,
	swing = 0.3,
	scale = Sfx.Scales.dorian,
	root = -5,
	track = "main",
	voices = {
		{
			s = "tone",
			steps = "0..00...2..22...",
			octave = -2,
			vol = 0.42,
			hold = 2,
			a = 0.005,
			r = 0.12,
			low = 5,
			high = -24,
			max = 0.82,
		},
		{
			s = "tone",
			steps = "0...............1...............",
			octave = -1,
			chord = { 4 },
			vol = 0.1,
			hold = 15,
			a = 0.8,
			r = 0.6,
			drive = 0.2,
			chorus = 0.5,
			high = -18,
			max = 0.6,
		},
		{ s = "step", steps = "7.777.7.7.777.77", octave = 1, vol = 0.07, low = -30, max = 0.4 },
		{ s = "step", steps = "....8.......8...", vol = 0.32, low = -30, high = 8, max = 0.55 },
	},
}
local chase: Sfx.Song = {
	bpm = 156,
	swing = 0.2,
	scale = Sfx.Scales.dorian,
	root = -5,
	track = "alt",
	voices = {
		{
			s = "tone",
			steps = "0...2...3...4...3...2...6...4...",
			octave = -2,
			vol = 0.5,
			hold = 2,
			a = 0.005,
			r = 0.1,
			low = 5,
			high = -20,
		},
		{ s = "step", steps = "....8.......8..8", vol = 0.45, low = -30, high = 8, max = 1.5 },
		{ s = "swish", steps = "7.777.777.777.77", octave = 1, vol = 0.07, len = 0.1, low = -40, high = 2, max = 1.5 },
		-- stabs of brass, and one long note that will not let go
		{
			s = "tone",
			steps = "0.....0.........1.....1.........",
			octave = 0,
			chord = { 2, 4, 6 },
			vol = 0.13,
			hold = 1,
			a = 0.01,
			r = 0.12,
			drive = 0.4,
			chorus = 0.6,
			max = 1.5,
		},
		{
			s = "tone",
			steps = "7...............",
			octave = 0,
			vol = 0.07,
			hold = 15,
			a = 0.4,
			r = 0.4,
			drive = 0.3,
			high = -12,
		},
		{ s = "thud", steps = "0.......0.......", vol = 0.4 },
	},
}
local Songs: { [string]: Sfx.Song } = { calm = calm, tense = tense, chase = chase }

local mode, heatNow = "off", 0
local wantMode, wantHeat = "calm", 0.45
local began, hushed = false, false
local current: Sfx.Player? = nil
local murmur: Sfx.Loop? = nil

local function apply()
	local want = if hushed then "off" else wantMode
	if want ~= mode then
		mode = want
		if current then
			current.stop()
			current = nil
		end
		local song = Songs[want]
		if song then
			current = Sfx.music(song)
		end
	end
	if current then
		current.intensity(wantHeat)
	end
	-- The party talks lower when somebody is staring.
	if murmur then
		murmur.set(if hushed then 0 else 0.16 * (1 - 0.75 * math.min(1, wantHeat)), nil, if hushed then 0.15 else 1.2)
	end
end

-- "calm" | "tense" | "chase", and how closely you are being watched (0 to 1; 2 while you stand hidden in a chase).
function Sounds.mood(want: string, heat: number)
	if not began then
		return
	end
	heatNow = heat
	if want ~= wantMode or math.abs(heat - wantHeat) > 0.02 then
		wantMode, wantHeat = want, heat
		apply()
	end
end

-- Under the title there is only bass and snapping fingers. The band comes in with the doors.
function Sounds.warm()
	Sfx.place("room", 0)
	local me = game:GetService("Players").LocalPlayer
	-- The engine's own plastic footsteps would double ours.
	local function shoes(character: Model)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if not root then
			return
		end
		local function quiet(child: Instance)
			if child:IsA("Sound") and child.Name == "Running" then
				child.Volume = 0
			end
		end
		root.ChildAdded:Connect(quiet)
		for _, child in root:GetChildren() do
			quiet(child)
		end
	end
	me.CharacterAdded:Connect(shoes)
	if me.Character then
		task.spawn(shoes, me.Character)
	end
	-- Studio only: a test can ask what has been heard so far.
	if game:GetService("RunService"):IsStudio() then
		me:GetAttributeChangedSignal("SoundAsk"):Connect(function()
			local heard, never = Sfx.report()
			me:SetAttribute("SoundReport", string.format("%s %.2f | %s | never: %s", mode, wantHeat, heard, never))
		end)
	end
	murmur = Sfx.loop({ s = "air", rec = "amb", pitch = 0.55, vol = 0, low = -10, mid = 2, high = -34 }, nil, "amb")
	apply()
end

function Sounds.begin()
	began = true
	wantHeat = 0
	apply()
end

-- Every sound stops, and the room becomes a hall.
function Sounds.hush(on: boolean)
	if hushed == on then
		return
	end
	hushed = on
	Sfx.place(if on then "hall" else "room", if on then 0.1 else 0.8)
	apply()
end

-- The mask comes off. A rival gets the whole brass section, a guest gets the same breath and a long way down.
function Sounds.reveal(rival: boolean, step: number)
	if rival then
		Sfx.duck(0.2, 1.2)
		Sfx.impact(0.4)
		local up = {}
		for _, n in { -12, 0, 3, 7, 10, 14 } do
			table.insert(up, n + step)
		end
		Sfx.chord(up, 1.3, { drive = 0.4, chorus = 0.6, a = 0.02, r = 1.1, vol = 0.24 })
	else
		Sfx.chord({ -5, -2, 2 }, 0.6, { drive = 0.2, chorus = 0.6, a = 0.02, r = 0.35, to = 0.6, vol = 0.18 })
	end
end

local Players = game:GetService("Players")
-- Only the two nearest pairs of shoes are heard, so a step means somebody is close.
local EAR = 25
local ears: { [Model]: { far: number, at: number } } = {}
local function listens(model: Model, far: number): boolean
	local now = os.clock()
	local count, worst, worstFar = 0, nil :: Model?, 0
	for other, e in ears do
		if now - e.at > 1.2 or not other.Parent then
			ears[other] = nil
		elseif other ~= model then
			count += 1
			if e.far > worstFar then
				worst, worstFar = other, e.far
			end
		end
	end
	if count >= 2 and worst then
		if far >= worstFar then
			ears[model] = nil
			return false
		end
		ears[worst] = nil
	end
	ears[model] = { far = far, at = now }
	return true
end

-- Wired to every pair of feet in the crowd.
function Sounds.step(model: Model, at: Vector3, speed: number)
	local mine = Players.LocalPlayer.Character
	if model == mine then
		Sfx.play("shoe", { vol = (if speed > 13 then 1.5 else 1) * (0.7 + 0.8 * math.min(1, heatNow)) })
		return
	end
	local root = mine and mine.PrimaryPart
	if not root then
		return
	end
	local far = (at - root.Position).Magnitude
	if speed > 13 then
		if far < 60 then
			Sfx.play("boots", { at = at, range = 60 })
		end
	elseif far < EAR and listens(model, far) then
		local cam = workspace.CurrentCamera
		local behind = cam ~= nil and cam.CFrame.LookVector:Dot(at - root.Position) < -2
		Sfx.play("shoeOther", { at = at, range = 30, vol = if behind then 1.7 else 0.9 })
	end
end

function Sounds.flip(model: Model, at: Vector3)
	if model == Players.LocalPlayer.Character then
		Sfx.play("flip")
	else
		Sfx.play("flipOther", { at = at, range = 45 })
	end
end

-- Glasses touch somewhere in the party.
local nextGlass = 0
function Sounds.party(models: { [Model]: any })
	local now = os.clock()
	if now < nextGlass or not began or hushed or heatNow > 0.5 then
		return
	end
	nextGlass = now + 2.5 + math.random() * 5
	local camera = workspace.CurrentCamera
	for model in models do
		if model.Parent and camera then
			local at = model:GetPivot().Position
			local far = (at - camera.CFrame.Position).Magnitude
			if far > 14 and far < 45 and math.random() < 0.2 then
				Sfx.play("glass", { at = at, range = 50 })
				return
			end
		end
	end
end

return Sounds
