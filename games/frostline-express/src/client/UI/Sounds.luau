--!strict
-- Sounds: every noise the train makes. The clickety-clack is the beat; the rest sits on top of it.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Kit = script.Parent.Parent.Kit
local Sfx = require(Kit.Sfx)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)

local Sounds = {}

local define = Sfx.define
define("hover", { layers = { { s = "step", pitch = 3, vol = 0.1 } }, gap = 0.05 })
define(
	"tap",
	{ layers = { { s = "step2", pitch = 1.5, vol = 0.4 }, { s = "thud", pitch = 2.6, vol = 0.22 } }, gap = 0.04 }
)
define("flap", { layers = { { s = "step", pitch = 2.7, vol = 0.11 } }, jitter = 0.18, gap = 0.028 })
define("slip", {
	layers = {
		{ s = "swish", pitch = 3.2, vol = 0.2, len = 0.4, low = -20 },
		{ s = "step", pitch = 2.2, vol = 0.25, at = 0.12 },
		{ s = "step", pitch = 2.5, vol = 0.2, at = 0.19 },
	},
})
define("page", {
	layers = {
		{ s = "swish", pitch = 2.6, vol = 0.32, len = 0.6, low = -18 },
		{ s = "step2", pitch = 1.2, vol = 0.25, at = 0.16 },
	},
})
define("signDrop", {
	layers = {
		{ s = "thud", pitch = 1.3, vol = 0.45, at = 0.16 },
		{ s = "step2", pitch = 2.4, vol = 0.3, at = 0.05 },
		{ s = "step", pitch = 2, vol = 0.3, at = 0.24 },
		{ s = "step2", pitch = 2.7, vol = 0.2, at = 0.36 },
	},
})
define("tick", { layers = { { s = "step", pitch = 1.8, vol = 0.35 } }, gap = 0.3 })
define("stamp", {
	layers = {
		{ s = "thud", pitch = 0.8, vol = 0.8 },
		{ s = "step2", pitch = 0.7, vol = 0.5 },
		{ s = "boom", pitch = 2.2, vol = 0.12, len = 0.6 },
	},
})
define("punch", {
	layers = {
		{ s = "step2", pitch = 2.1, vol = 0.45 },
		{ s = "step", pitch = 1.4, vol = 0.4, at = 0.05 },
		{ s = "swish", pitch = 3.6, vol = 0.12, len = 0.25, low = -20 },
	},
	jitter = 0.05,
})
define("knock", {
	layers = {
		{ s = "thud", pitch = 1.5, vol = 0.7 },
		{ s = "thud", pitch = 1.42, vol = 0.7, at = 0.24 },
		{ s = "thud", pitch = 1.3, vol = 0.9, at = 0.56 },
	},
})
define("scrape", {
	layers = {
		{ s = "swish", pitch = 1.7, vol = 0.32, len = 0.5, low = -10 },
		{ s = "bite", pitch = 0.6, vol = 0.1, low = -10 },
		{ s = "step2", pitch = 0.8, vol = 0.35, at = 0.18 },
	},
	jitter = 0.12,
	group = "world",
})
define("roar", {
	layers = {
		{ s = "boom", pitch = 0.9, vol = 0.45, len = 1.2, high = -14 },
		{ s = "fall", pitch = 1.3, vol = 0.35, len = 0.9 },
		{ s = "step", pitch = 1.1, vol = 0.4, at = 0.1 },
		{ s = "step2", pitch = 1.3, vol = 0.35, at = 0.22 },
	},
	group = "world",
})
define("spanner", {
	layers = {
		{ s = "note", semi = 21, vol = 0.12, echo = 0.2 },
		{ s = "step2", pitch = 1.9, vol = 0.5 },
		{ s = "note", semi = 26, vol = 0.07 },
	},
	jitter = 0.1,
	group = "world",
})
define("stir", {
	layers = {
		{ s = "splash", pitch = 2.6, vol = 0.12, len = 0.5 },
		{ s = "note", semi = 12, vol = 0.06, at = 0.14 },
	},
	jitter = 0.14,
	group = "world",
})
define("rustle", {
	layers = { { s = "rise", pitch = 1.5, vol = 0.35 }, { s = "step", pitch = 1.3, vol = 0.2, at = 0.15 } },
	jitter = 0.14,
	group = "world",
})
define("wind", {
	layers = { { s = "step", pitch = 1.9, vol = 0.45 }, { s = "step", pitch = 2.2, vol = 0.35, at = 0.09 } },
	jitter = 0.06,
	group = "world",
})
define("clack", {
	layers = {
		{ s = "thud", pitch = 0.72, vol = 0.36, high = -16 },
		{ s = "step2", pitch = 0.6, vol = 0.2, high = -10 },
		{ s = "thud", pitch = 0.66, vol = 0.3, at = 0.11, high = -16 },
	},
	jitter = 0.03,
	group = "world",
})
define("footWood", {
	layers = { { s = "thud", pitch = 1.9, vol = 0.16, high = -8 }, { s = "step", pitch = 0.9, vol = 0.3 } },
	jitter = 0.15,
	group = "world",
})
define("footSnow", {
	layers = { { s = "swish", pitch = 3.4, vol = 0.12, len = 0.22 }, { s = "step2", pitch = 0.55, vol = 0.3 } },
	jitter = 0.15,
	group = "world",
})
define("crackle", { layers = { { s = "step", pitch = 2.4, vol = 0.3 } }, jitter = 0.6, group = "world" })
define("steam", { layers = { { s = "fall", pitch = 2.6, vol = 0.5, len = 1.8, low = -20 } }, group = "world" })
define("dread", {
	layers = {
		{ s = "boom", pitch = 0.45, vol = 0.7, high = -20 },
		{ s = "note", semi = -19, vol = 0.4, echo = 0.7 },
		{ s = "note", semi = -18, vol = 0.35, echo = 0.7, at = 0.04 },
		{ s = "voice", pitch = 0.25, vol = 0.12, at = 0.1 },
	},
})
define("lampOut", {
	layers = {
		{ s = "step2", pitch = 2.6, vol = 0.5 },
		{ s = "bite", pitch = 1.9, vol = 0.12, at = 0.03 },
		{ s = "boom", pitch = 0.6, vol = 0.4, at = 0.05, high = -20 },
	},
})
define("alarm", {
	layers = {
		{ s = "note", semi = 14, vol = 0.45, echo = 0.2 },
		{ s = "note", semi = 14, vol = 0.45, at = 0.12 },
		{ s = "note", semi = 14, vol = 0.45, at = 0.24 },
		{ s = "note", semi = 9, vol = 0.45, at = 0.4, echo = 0.4 },
		{ s = "thud", pitch = 0.7, vol = 0.7 },
	},
	gap = 1,
})
define("found", {
	layers = {
		{ s = "note", semi = 7, vol = 0.35, echo = 0.4 },
		{ s = "note", semi = 10, vol = 0.35, at = 0.1, echo = 0.4 },
		{ s = "note", semi = 14, vol = 0.4, at = 0.2, echo = 0.5 },
	},
})
define("done", {
	layers = {
		{ s = "note", semi = 12, vol = 0.3 },
		{ s = "note", semi = 19, vol = 0.32, at = 0.07, echo = 0.2 },
		{ s = "thud", pitch = 1.6, vol = 0.4 },
	},
})
define("bell", {
	layers = {
		{ s = "note", semi = 24, vol = 0.32, echo = 0.5 },
		{ s = "note", semi = 31, vol = 0.16, echo = 0.5 },
		{ s = "note", semi = 24, vol = 0.24, at = 0.16, echo = 0.5 },
	},
})
define("doorSlide", {
	layers = {
		{ s = "swish", pitch = 0.8, vol = 0.8, len = 0.9 },
		{ s = "thud", pitch = 0.55, vol = 1, at = 0.7 },
		{ s = "fall", pitch = 1.6, vol = 0.9, at = 0.5, len = 3 },
	},
})
define("coin", {
	layers = { { s = "note", semi = 19, vol = 0.22 }, { s = "note", semi = 26, vol = 0.24, at = 0.06, echo = 0.2 } },
	gap = 0.05,
})

-- The whistle: a steam organ chord, breathy, with the pitch sagging at the end.
function Sounds.whistle(long: boolean?)
	local function blow(at: number, len: number)
		task.delay(at, function()
			local steps = math.floor(len / 0.045)
			Sfx.play("steam")
			for i = 0, steps do
				local sag = if i > steps - 5 then -(i - steps + 5) * 0.25 else 0
				local vol = math.min(1, (i + 1) / 4) * (if i > steps - 5 then 0.6 else 1)
				for _, semi in { 2, 5, 9, 14 } do
					Sfx.note(semi + sag + math.sin(i * 1.4) * 0.1, 0.11 * vol, "world", 0.25)
				end
				task.wait(0.045)
			end
		end)
	end
	blow(0, if long then 0.45 else 0.35)
	if long then
		blow(0.75, 1.3)
	end
end

local WORK: { [string]: { any } } = {
	Shovel = { "scrape", 0.55 },
	GatherCoal = { "scrape", 0.6 },
	Repair = { "spanner", 0.42 },
	FixBrakes = { "spanner", 0.42 },
	ThrowSwitch = { "spanner", 0.6 },
	Cook = { "stir", 0.5 },
	Stoke = { "scrape", 0.6 },
	Patrol = { "wind", 0.3 },
}
function Sounds.work(kind: string, at: Vector3): () -> ()
	local on = true
	local w = WORK[kind] or { "rustle", 0.4 }
	task.spawn(function()
		while on do
			Sfx.play(w[1], { at = at })
			task.wait(w[2])
		end
	end)
	return function()
		on = false
	end
end

local music: Sfx.Player? = nil
local mood = -1
function Sounds.mood(n: number)
	if n ~= mood and music then
		mood = n
		music.intensity(n)
	end
end

local windLoop: Sfx.Loop? = nil
local fireLoop: Sfx.Loop? = nil
local travelled = 0
local crackleAt = 0
local slow = 0
function Sounds.start()
	windLoop = Sfx.loop({ s = "fall", pitch = 0.8, vol = 0 }, nil, "world")
	fireLoop = Sfx.loop({ s = "fall", pitch = 0.45, vol = 0, high = -12 }, nil, "world")
	-- a night waltz in D minor: bass on one, two soft chords, a music-box tune that thickens with trouble
	music = Sfx.music({
		bpm = 92,
		scale = Sfx.Scales.minor,
		root = -5,
		voices = {
			{ steps = "0...........5...........3...........4...........", octave = -2, vol = 0.32, echo = 0.2 },
			{ steps = "....2...2.......0...0.......5...5.......1...1...", octave = 0, vol = 0.12, echo = 0.4 },
			{ steps = "....4...4.......2...2.......7...7.......4...4...", octave = 0, vol = 0.12, echo = 0.4 },
			{
				steps = "7.......9.a.9...7.......5.......7.5.4...........7.......9.a.b...c.......a.......9.7.8...........",
				octave = 1,
				vol = 0.15,
				echo = 0.6,
				min = 1,
			},
			{ steps = "0.0...0.0.0...0.0.0...0.", octave = -2, vol = 0.24, min = 2, high = -10 },
			{ steps = "7.....8.....7.....6.....", octave = 1, vol = 0.13, echo = 0.5, min = 2 },
		},
	})
	Sounds.mood(0)
end

function Sounds.step(dt: number, speed: number, blizzard: boolean)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local p = cam.CFrame.Position
	local inside = math.abs(p.Z) < Layout.HalfWidth and p.X > Layout.NoseX and p.Y > Layout.FloorY
	travelled += speed * dt
	if travelled > 30 then
		travelled = 0
		Sfx.play(
			"clack",
			{ vol = (if inside then 0.75 else 1) * math.clamp(speed / 40, 0.4, 1), pitch = 0.94 + speed / 700 }
		)
	end
	slow += dt
	if slow > 0.25 then
		slow = 0
		local w = (if inside then 0.1 else 0.26) + (if blizzard then 0.16 else 0) + speed / 600
		if windLoop then
			windLoop.set(w, 0.7 + speed / 130 + (if blizzard then 0.25 else 0) + math.sin(os.clock() * 0.6) * 0.07, 0.3)
		end
		local cab = Layout.Jobs.Shovel.at
		local near = math.clamp(1 - (p - cab).Magnitude / 34, 0, 1)
		if fireLoop then
			fireLoop.set(near * 0.35, 0.5, 0.3)
		end
		crackleAt -= 0.25
		if near > 0 and crackleAt <= 0 then
			crackleAt = math.random() * 0.7
			Sfx.play("crackle", { at = cab, vol = near })
		end
	end
	local _ = Players
end

return Sounds
