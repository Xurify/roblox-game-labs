--!strict
--[[ Hum: plays the tune of a happy bus (the notes and who comes in when: Sim/Hum) and moves whoever hums.
The voices are short pieces of recordings the game already has, chosen because they hold one note. HZ is that note, measured in
the recording; every note of the tune is that piece played faster or slower, so all kinds are in tune with each other.
  local hum = Hum.new()   hum:start(data)   hum:stop()   hum:step(figures, calm)
  hum:beat(id) -> number?   beats since this kid came in, nil while it does not hum ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Rules = require(ReplicatedStorage.Shared.Sim.Hum)
local SoundKit = require(script.Parent.Parent.SoundKit)

local Hum = {}
Hum.__index = Hum
export type Hum = any

type Voice = { s: string, hz: number, octave: number, vol: number, low: number }
-- { asset, start, length, level }, as in Sounds/Library
local TAKES = {
	coo = { { 9113230884, 6.765, 0.21, 2.0 } },
	low = { { 9113230884, 7.795, 0.18, 2.24 } },
	oh = { { 9113785343, 0.06, 0.16, 0.75 } },
	peep = { { 9113989459, 14.275, 0.25, 0.78 } },
}
local ROOT = 293.66 -- the lowest note
local VOICES: { [string]: Voice } = {
	fox = { s = "coo", hz = 387, octave = 0, vol = 0.075, low = 1100 },
	hare = { s = "oh", hz = 424, octave = 0, vol = 0.14, low = 1000 },
	hedgehog = { s = "low", hz = 352, octave = -1, vol = 0.08, low = 800 },
	duckling = { s = "peep", hz = 726, octave = 1, vol = 0.09, low = 2100 },
}
-- there are four recordings. These hum with one of them: big and round ones low, small ones high
for kind, like in
	{
		cow = "hedgehog",
		pufferfish = "hedgehog",
		frog = "hedgehog",
		owl = "fox",
		cat = "fox",
		shark = "fox",
		seahorse = "hare",
		mouse = "duckling",
		goldfish = "duckling",
	} :: { [string]: string }
do
	VOICES[kind] = VOICES[like]
end
Hum.TAKES, Hum.VOICES, Hum.ROOT = TAKES, VOICES, ROOT
local RECIPES: { [string]: any } = {}
for _, v in VOICES do
	RECIPES[v.s] = {
		group = "folk",
		gap = 0,
		jitter = 0,
		reach = 34,
		layers = { { s = v.s, vol = v.vol, low = v.low, rise = 0.045, fall = 0.09 } },
	}
end
do -- never played: SoundKit gets as many players ready as one recipe has layers, and a long note needs three
	local layers = {}
	for _, v in VOICES do
		for _ = 1, 3 do
			table.insert(layers, { s = v.s })
		end
	end
	RECIPES.ready = { layers = layers }
end
local AHEAD = 0.15 -- seconds: so early a note is handed to the mixer, which starts it to the sample

local book: any = nil
local function sounds(): any
	if not book then
		book = SoundKit.book("tune")
		book.setup(TAKES, RECIPES)
	end
	return book
end

function Hum.new(): Hum
	sounds() -- the recordings load while nobody hums yet
	return setmetatable({ now = nil }, Hum)
end
function Hum.start(self: Hum, d: any)
	local notes, long = Rules.notes(d.tune)
	local who = {}
	for _, w in d.who do
		-- whoever comes in too late to a friend's trip begins at the next note
		who[w.id] = { from = w.beat * Rules.BEAT, late = w.late, off = w.off, next = 1, loud = false }
	end
	self.now = { at = d.at, long = long, notes = notes, who = who, order = d.who }
end
function Hum.stop(self: Hum)
	self.now = nil -- the note that sounds rings out by itself
end
local function clock(): number
	return workspace:GetServerTimeNow()
end
function Hum.beat(self: Hum, id: number): number?
	local q = self.now
	local w = q and q.who[id]
	if not q or not w then
		return nil
	end
	local t = clock() - q.at - w.late
	return if t >= w.from and t < q.long then t / Rules.BEAT else nil
end

-- one note of somebody who is no kid on board: the radio (Later/Cockpit)
function Hum.note(kind: string, at: Vector3, half: number, vol: number, delay: number)
	local voice = VOICES[kind] or VOICES.fox
	sounds().play(voice.s, {
		at = at,
		vol = vol,
		pitch = ROOT * 2 ^ (half / 12 + voice.octave) / voice.hz,
		tuned = true,
		delay = delay,
	})
end
function Hum.step(self: Hum, figures: { [number]: any })
	local q = self.now
	if not q then
		return
	end
	local t = clock() - q.at
	if t > q.long + 1 then
		self.now = nil
		return
	end
	local music = Players.LocalPlayer:GetAttribute("Volume_music")
	local k = if type(music) == "number" then math.clamp(music / 0.7, 0, 1) else 1
	local kinds: { [string]: boolean } = {}
	local sung = 0
	for _, x in q.order do
		local fig = figures[x.id]
		local w = q.who[x.id]
		if not fig or not fig.seat or not w then
			continue
		end
		-- one voice of each kind, or a full bus would be a choir; and whoever is clearly beside the others
		local kind: string = fig.rider.kind
		local beside = w.late > 0.1 or math.abs(w.off) > 0.4
		if kinds[kind] and not beside then
			continue
		end
		kinds[kind] = kinds[kind] or not beside
		sung += 1
		if sung > 5 then
			break
		end
		local voice = VOICES[kind] or VOICES.fox
		while q.notes[w.next] do
			local n = q.notes[w.next]
			local wait_ = n.at + w.late - t
			if wait_ > AHEAD then
				break
			end
			w.next += 1
			if wait_ < -0.1 or n.at < w.from - 0.01 or k <= 0.02 then
				continue
			end
			local at = fig.f.root and fig.f:head().Position
			if not at then
				continue
			end
			local pitch = ROOT * 2 ^ ((n.half + w.off) / 12 + voice.octave) / voice.hz
			local piece = TAKES[voice.s][1][3] / pitch
			-- a long note is the same piece two or three times, one going over into the next
			local pieces = math.clamp(math.floor((n.long * 0.72 - piece) / (piece * 0.62)) + 1, 1, 3)
			for i = 0, pieces - 1 do
				sounds().play(voice.s, {
					at = at,
					vol = k * (if i == 0 then 1 else 0.85),
					pitch = pitch,
					tuned = true,
					delay = math.max(0, wait_ + i * piece * 0.62),
				})
			end
		end
	end
end

return Hum
