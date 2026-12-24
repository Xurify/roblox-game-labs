--!strict
--[[ Which recording is heard when. All numbers are in this one file; docs/sounds.md says what they are.
  Sound.play(name, at?)                        see RECIPES
  Sound.place("room" | "dream" | "off")        music and air
  Sound.hums(list)                             { { at: Vector3, near: 0..1 } }: one voice for each of them
  Sound.ring(k)                                the alarm, 0..1
  Sound.step(at, soft)                         one step on the blankets
  Sound.preload(), Sound.report() ]]
local Sfx = require(script.Parent.Kit.Sfx)

local Sound = {}

-- { asset, start, length, level }. Levels of new recordings are guesses until they are measured.
local TAKES: { [string]: { Sfx.Take } } = {
	notch = { { 9117044346, 0, 0.22, 6 }, { 9117044083, 0.1, 0.22, 4.5 }, { 9117043852, 0, 0.18, 3.4 } },
	spring = { { 9113389530, 0, 1.4, 1 }, { 9113389718, 0, 1.4, 1 }, { 9113389774, 0, 1.4, 1 } },
	blanket = { { 9117373366, 0, 1.6, 1.4 }, { 9117373365, 0, 1.6, 1.4 } },
	flap = {
		{ 9113819586, 0.03, 0.27, 0.6 },
		{ 9113820124, 0.03, 0.29, 0.6 },
		{ 9113819689, 0.04, 0.28, 0.85 },
		{ 9113819607, 0.03, 0.25, 1 },
	},
	rustle = { { 9113823418, 0.27, 0.48, 3 }, { 9113824230, 0.3, 0.6, 4.2 }, { 9113823112, 0.2, 0.3, 2.7 } },
	pat = { { 9113534108, 0, 0.6, 1 } },
	swish = { { 9113842150, 0, 2.4, 1.2 }, { 9113842305, 0, 2.4, 1.2 }, { 9113842459, 0, 2.6, 1.2 } },
	deep = { { 9119377608, 0, 3, 0.8 }, { 9119377637, 0, 3.4, 0.8 } },
	noteLow = { { 9117043643, 0.69, 2.58, 1.1 } },
	noteMid = { { 9117043866, 0.58, 2.59, 0.7 } },
	noteHigh = { { 9117042974, 0.36, 2.58, 1 } },
	shine = { { 9116420641, 0, 4.4, 0.7 }, { 9116420445, 0, 4.4, 0.7 } },
	harp = { { 1840525342, 0, 6, 0.6 } },
	baa = { { 9119065374, 0, 1, 0.8 }, { 9119066777, 0, 1, 0.8 } },
	whistle = { { 9120223157, 0, 1.2, 0.6 } },
}
local RECIPES: { [string]: Sfx.Recipe } = {
	notch = { layers = { { s = "notch", vol = 0.8 } }, group = "ui", jitter = 0.05 },
	tick = { layers = { { s = "notch", vol = 0.14, dull = -8 } }, group = "ui", jitter = 0.03 },
	lamp = { layers = { { s = "notch", vol = 0.7, pitch = 1.3 } }, group = "ui" },
	lie = { layers = { { s = "spring", vol = 0.5 }, { s = "blanket", vol = 0.8, at = 0.15 } } },
	fall = { layers = { { s = "swish", vol = 0.6, pitch = 0.6 }, { s = "harp", vol = 0.5, at = 0.6 } }, group = "big" },
	land = { layers = { { s = "blanket", vol = 0.9, pitch = 0.8 }, { s = "pat", vol = 0.7, pitch = 0.6 } } },
	step = {
		layers = { { s = "flap", vol = 0.3, pitch = 0.62, dull = -10 }, { s = "rustle", vol = 0.3, chance = 0.5 } },
		group = "step",
		jitter = 0.09,
	},
	soft = { layers = { { s = "rustle", vol = 0.16, dull = -8 } }, group = "step", jitter = 0.09 },
	-- one step of somebody as tall as a house, in wool
	tread = {
		layers = {
			{ s = "pat", vol = 0.55, pitch = 0.42, dull = -14 },
			{ s = "blanket", vol = 0.22, pitch = 0.55, dull = -8 },
		},
		jitter = 0.08,
		gap = 0.25,
		reach = 85,
	},
	take = {
		layers = { { s = "flap", vol = 0.6 }, { s = "noteMid", vol = 0.5 }, { s = "noteHigh", vol = 0.45, at = 0.12 } },
	},
	put = { layers = { { s = "pat", vol = 0.7, pitch = 0.8 }, { s = "noteLow", vol = 0.3 } } },
	layer = {
		layers = { { s = "deep", vol = 0.9, pitch = 0.6 }, { s = "shine", vol = 0.4, at = 0.5 } },
		group = "big",
		duck = 0.4,
		duckFor = 1.2,
	},
	early = {
		layers = { { s = "shine", vol = 0.55 }, { s = "noteHigh", vol = 0.5 }, { s = "noteMid", vol = 0.4, at = 0.2 } },
	},
	heard = { layers = { { s = "noteLow", vol = 0.35, pitch = 0.5 } }, gap = 2.5 },
	hide = { layers = { { s = "blanket", vol = 0.8 } } },
	flat = { layers = { { s = "blanket", vol = 0.6, pitch = 0.8 } } },
	caught = {
		layers = {
			{ s = "blanket", vol = 1, pitch = 0.7 },
			{ s = "pat", vol = 0.9, at = 0.5, pitch = 0.6 },
			{ s = "pat", vol = 0.8, at = 1.05, pitch = 0.6 },
		},
		group = "big",
		duck = 0.6,
		duckFor = 1.6,
	},
	free = { layers = { { s = "swish", vol = 0.8 }, { s = "noteHigh", vol = 0.5, at = 0.1 } } },
	rise = { layers = { { s = "swish", vol = 0.7, pitch = 0.7 }, { s = "shine", vol = 0.6, at = 0.8 } }, group = "big" },
	home = {
		layers = {
			{ s = "noteLow", vol = 0.6 },
			{ s = "noteMid", vol = 0.6, at = 0.16 },
			{ s = "noteHigh", vol = 0.6, at = 0.32 },
		},
		group = "big",
	},
	empty = { layers = { { s = "blanket", vol = 0.8 }, { s = "noteLow", vol = 0.4, pitch = 0.75, at = 0.2 } } },
	-- the interface: cloth, thread, a button through its hole
	touch = { layers = { { s = "rustle", vol = 0.22, pitch = 1.3 } }, group = "ui", jitter = 0.08, gap = 0.08 },
	stitch = { layers = { { s = "notch", vol = 0.3, pitch = 1.35, dull = -4 } }, group = "ui", jitter = 0.08 },
	label = { layers = { { s = "flap", vol = 0.55, pitch = 1.15 } }, group = "ui", jitter = 0.05 },
	cloth = { layers = { { s = "blanket", vol = 0.45, pitch = 1.2 } }, group = "ui" },
	press = {
		layers = { { s = "pat", vol = 0.6, pitch = 1.3 }, { s = "notch", vol = 0.4, pitch = 0.8, at = 0.04 } },
		group = "ui",
	},
	sheep = { layers = { { s = "baa", vol = 0.35 } }, jitter = 0.08 },
	train = { layers = { { s = "whistle", vol = 0.3 } } },
}

Sfx.setup(TAKES, RECIPES)
-- from the settings, 0 to 1; 0.7 and 0.8 are what the game was made with
function Sound.level(what: string, k: number)
	if what == "music" then
		Sfx.setLevel("music", 0.75 * k / 0.7)
	else
		Sfx.setLevel("amb", k)
		for _, g in { "step", "world", "big", "ui" } do
			Sfx.setLevel(g :: any, k / 0.8)
		end
	end
end
Sound.level("music", 0.7)
Sound.level("sounds", 0.8)

local lullaby = Sfx.stream(9047785119, "music", 0.35) -- the bedroom
local choir = Sfx.stream(1846114230, "music", 0.4) -- the dream
local wind = Sfx.stream(9114229142, "amb", 0.6)
local bell = Sfx.stream(9113085114, "big", 0.5)
local voices: { Sfx.Stream } = {}

function Sound.play(name: string, at: Vector3?, vol: number?)
	Sfx.play(name, { at = at, vol = vol })
end

function Sound.place(where: string)
	lullaby.level(if where == "room" then 1 else 0, 2)
	choir.level(if where == "dream" then 0.7 else 0, 2.5)
	wind.level(if where == "dream" then 0.5 else 0, 2.5)
	Sfx.room(if where == "room" then 0.4 else 0)
end

function Sound.hums(list: { { at: Vector3, near: number } })
	for i = 1, math.max(#voices, math.min(#list, 6)) do
		local v = voices[i]
		if not v then
			v = Sfx.stream(1840385420, "world", 0.9)
			v.sound.PlaybackSpeed = 0.72 + i * 0.035 -- low voices, none quite like the other
			voices[i] = v
		end
		local h = list[i]
		if h then
			v.move(h.at, 95)
			v.level(0.5 + 0.5 * h.near, 0.3)
		else
			v.level(0, 0.8)
		end
	end
end

local ringing = -1
function Sound.ring(k: number)
	k = math.floor(k * 20 + 0.5) / 20
	if k ~= ringing then
		ringing = k
		bell.level(k, 0.3)
		bell.dull(0, -10 * (1 - k), -30 * (1 - k))
	end
end

function Sound.step(at: Vector3, soft: boolean)
	Sfx.play(if soft then "soft" else "step", { at = at })
end

Sound.preload = Sfx.preload
Sound.report = Sfx.report
return Sound
