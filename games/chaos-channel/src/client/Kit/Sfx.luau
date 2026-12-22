--!strict
-- Sfx: layered sound effects, tuned notes and quiet generative music from the sounds built into Roblox.
-- No asset IDs. Every sound is a recipe: layers of short slices with pitch, volume, timing and tone.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")

local Sfx = {}

-- file, first audible second, last audible second, trim to a common loudness
local S = {
	fall = { "action_falling.ogg", 0, 10, 2.2 }, -- airy wind loop
	step = { "action_footsteps_plastic.mp3", 0.03, 0.13, 1.6 }, -- one soft tick
	step2 = { "action_footsteps_plastic.mp3", 0.62, 0.74, 1.6 },
	rise = { "action_get_up.mp3", 0, 0.5, 1.6 }, -- cloth and air
	jump = { "action_jump.mp3", 0.07, 0.2, 1.3 }, -- short chirp
	thud = { "action_jump_land.mp3", 0, 0.24, 1.3 }, -- low body thump
	swish = { "action_swim.mp3", 0.2, 1.1, 1 }, -- noisy sweep
	boom = { "impact_explosion_03.mp3", 0, 2.5, 0.6 }, -- big low explosion
	splash = { "impact_water.mp3", 0, 2.2, 0.6 },
	voice = { "oof.ogg", 0, 0.33, 0.5 },
	bite = { "ouch.ogg", 0, 0.4, 0.5 }, -- noisy, gritty
	note = { "volume_slider.ogg", 0, 0.17, 0.9 }, -- clean blip, G4 at pitch 1
}
export type Sample =
	"fall"
	| "step"
	| "step2"
	| "rise"
	| "jump"
	| "thud"
	| "swish"
	| "boom"
	| "splash"
	| "voice"
	| "bite"
	| "note"
export type Group = "ui" | "world" | "music"
-- pitch: playback speed. semi: same thing in semitones. vol: 0-1. at: delay in seconds.
-- from/len: slice of the sample in seconds of source audio. low/mid/high: EQ in dB (-80 to 10). echo: 0-1.
export type Layer = {
	s: Sample,
	pitch: number?,
	semi: number?,
	vol: number?,
	at: number?,
	from: number?,
	len: number?,
	low: number?,
	mid: number?,
	high: number?,
	echo: number?,
	drive: number?,
}
export type Recipe = { layers: { Layer }, jitter: number?, gap: number?, group: Group? }
-- at: a part, attachment or world position for 3D sound. Leave it out for flat UI sound.
export type PlayOpts = { at: (BasePart | Attachment | Vector3)?, pitch: number?, vol: number?, range: number? }

local groups: { [string]: SoundGroup } = {}
local levels: { [string]: number } = { ui = 0.7, world = 0.8, music = 0.32 }
local function group(name: string): SoundGroup
	local g = groups[name]
	if not g then
		g = Instance.new("SoundGroup")
		g.Name = "Kit_" .. name
		g.Volume = levels[name] or 0.7
		g.Parent = SoundService
		groups[name] = g
	end
	return g
end
for _, n in { "ui", "world", "music" } do
	group(n)
end

-- Settings hook: Sfx.setLevel("music", 0) mutes music.
function Sfx.setLevel(name: Group, v: number)
	levels[name] = v
	group(name).Volume = v
end
function Sfx.getLevel(name: Group): number
	return levels[name]
end

local voices = 0
local MAX_VOICES = 40
local holder = Instance.new("Folder")
holder.Name = "KitSounds"
holder.Parent = SoundService

local function build(layer: Layer, parent: Instance, g: Group, pitchMul: number, volMul: number, loop: boolean): Sound
	local d = S[layer.s]
	local snd = Instance.new("Sound")
	snd.SoundId = "rbxasset://sounds/" .. d[1] :: string
	snd.SoundGroup = group(g)
	snd.Volume = (layer.vol or 0.5) * (d[4] :: number) * volMul
	snd.PlaybackSpeed = math.clamp((layer.pitch or 1) * 2 ^ ((layer.semi or 0) / 12) * pitchMul, 0.05, 8)
	local from = layer.from or (d[2] :: number)
	local to = math.min(from + (layer.len or ((d[3] :: number) - from)), d[3] :: number)
	snd.PlaybackRegionsEnabled = true
	snd.PlaybackRegion = NumberRange.new(from, to)
	snd.LoopRegion = NumberRange.new(from, to)
	snd.Looped = loop
	if layer.low or layer.mid or layer.high then
		local eq = Instance.new("EqualizerSoundEffect")
		eq.LowGain = layer.low or 0
		eq.MidGain = layer.mid or 0
		eq.HighGain = layer.high or 0
		eq.Parent = snd
	end
	if layer.echo and layer.echo > 0 then
		local e = Instance.new("EchoSoundEffect")
		e.Delay = 0.18
		e.Feedback = 0.35 * layer.echo
		e.WetLevel = -14 + 10 * layer.echo
		e.DryLevel = 0
		e.Parent = snd
	end
	if layer.drive and layer.drive > 0 then
		local x = Instance.new("DistortionSoundEffect")
		x.Level = math.clamp(layer.drive, 0, 0.9)
		x.Parent = snd
	end
	snd.Parent = parent
	return snd
end

local function fire(layer: Layer, parent: Instance, g: Group, pitchMul: number, volMul: number)
	if voices >= MAX_VOICES then
		return
	end
	voices += 1
	local snd = build(layer, parent, g, pitchMul, volMul, false)
	local life = (snd.PlaybackRegion.Max - snd.PlaybackRegion.Min) / snd.PlaybackSpeed
		+ (if layer.echo then 1 else 0.15)
	snd:Play()
	task.delay(life, function()
		voices -= 1
		snd:Destroy()
	end)
end

local recipes: { [string]: Recipe } = {}
local last: { [string]: number } = {}

-- Name a sound once, play it anywhere. jitter = random pitch spread (0.06 is natural). gap = min seconds between plays.
function Sfx.define(name: string, recipe: Recipe)
	recipes[name] = recipe
end

function Sfx.play(name: string, opts: PlayOpts?)
	local r = recipes[name]
	if not r then
		warn("[Sfx] no recipe named " .. name)
		return
	end
	local now = os.clock()
	if now - (last[name] or 0) < (r.gap or 0.03) then
		return
	end
	last[name] = now
	local o: PlayOpts = opts or {}
	local parent: Instance = holder
	local g: Group = r.group or (if o.at then "world" else "ui")
	local at = o.at
	if at then
		if typeof(at) == "Vector3" then
			local a = Instance.new("Attachment")
			a.WorldPosition = at
			a.Parent = workspace.Terrain
			Debris:AddItem(a, 5)
			parent = a
		else
			parent = at :: Instance
		end
	end
	local j = r.jitter or 0
	local pitch = (o.pitch or 1) * (1 + (math.random() * 2 - 1) * j)
	for _, layer in r.layers do
		local function go()
			if parent.Parent then
				fire(layer, parent, g, pitch, o.vol or 1)
			end
		end
		if layer.at and layer.at > 0 then
			task.delay(layer.at, go)
		else
			go()
		end
	end
end

-- Tuned note. semi is semitones above G4: 0 G, 2 A, 4 B, 5 C, 7 D, 9 E, 12 G. Negative goes down.
function Sfx.note(semi: number, vol: number?, g: Group?, echo: number?)
	fire({ s = "note", semi = semi, vol = vol or 0.4, echo = echo }, holder, g or "ui", 1, 1)
end

-- A short melody: { {0, 0}, {0.09, 4}, {0.18, 7} } = seconds, semitone.
function Sfx.sting(notes: { { number } }, vol: number?, echo: number?)
	for _, n in notes do
		task.delay(n[1], Sfx.note, n[2], vol or 0.45, "ui", echo)
	end
end

export type Loop =
	{ sound: Sound, set: (vol: number?, pitch: number?, time: number?) -> (), stop: (fade: number?) -> () }
-- A sound that keeps going: engines, wind, fire, crowd beds. Move it with loop.set(volume, pitch).
function Sfx.loop(layer: Layer, at: (BasePart | Attachment)?, g: Group?): Loop
	local TweenService = game:GetService("TweenService")
	local snd = build(layer, at or holder, g or (if at then "world" else "ui"), 1, 1, true)
	local trim = S[layer.s][4] :: number
	snd:Play()
	return {
		sound = snd,
		set = function(vol: number?, pitch: number?, time: number?)
			local goal: { [string]: any } = {}
			if vol then
				goal.Volume = vol * trim
			end
			if pitch then
				goal.PlaybackSpeed = math.clamp(pitch, 0.05, 8)
			end
			TweenService:Create(snd, TweenInfo.new(time or 0.15), goal):Play()
		end,
		stop = function(fade: number?)
			TweenService:Create(snd, TweenInfo.new(fade or 0.3), { Volume = 0 }):Play()
			Debris:AddItem(snd, (fade or 0.3) + 0.05)
		end,
	}
end

-- Music: a small step sequencer. Keep it sparse and quiet; it should feel like a place, not a ringtone.
-- Each voice has steps like "0..7..4...": a digit or letter is a scale degree (0-9, a=10...), "." rests.
export type Voice = {
	s: Sample?,
	steps: string,
	octave: number?,
	vol: number?,
	echo: number?,
	low: number?,
	high: number?,
	chance: number?,
	from: number?,
	len: number?,
	min: number?, -- only plays when intensity is at least this
}
export type Song = { bpm: number, scale: { number }, root: number?, voices: { Voice } }
export type Player = { intensity: (n: number) -> (), stop: () -> () }

Sfx.Scales = {
	major = { 0, 2, 4, 5, 7, 9, 11 },
	minor = { 0, 2, 3, 5, 7, 8, 10 },
	pentatonic = { 0, 2, 4, 7, 9 },
	minorPenta = { 0, 3, 5, 7, 10 },
	dorian = { 0, 2, 3, 5, 7, 9, 10 },
	phrygian = { 0, 1, 4, 5, 7, 8, 10 },
	lydian = { 0, 2, 4, 6, 7, 9, 11 },
}

function Sfx.music(song: Song): Player
	local alive = true
	local level = 0
	local stepTime = 60 / song.bpm / 4
	task.spawn(function()
		local i = 0
		local nextAt = os.clock()
		while alive do
			i += 1
			for _, v in song.voices do
				local n = #v.steps
				local ch = string.sub(v.steps, (i - 1) % n + 1, (i - 1) % n + 1)
				if ch ~= "." and level >= (v.min or 0) and math.random() <= (v.chance or 1) then
					local deg = tonumber(ch, 16) or 0
					local count = #song.scale
					local semi = song.scale[deg % count + 1]
						+ 12 * (deg // count)
						+ 12 * (v.octave or 0)
						+ (song.root or 0)
					fire({
						s = v.s or "note",
						semi = semi,
						vol = v.vol or 0.35,
						echo = v.echo,
						low = v.low,
						high = v.high,
						from = v.from,
						len = v.len,
					}, holder, "music", 1, 1)
				end
			end
			nextAt += stepTime
			local w = nextAt - os.clock()
			if w < -0.5 then
				nextAt = os.clock()
			end
			task.wait(math.max(0, w))
		end
	end)
	return {
		intensity = function(n: number)
			level = n
		end,
		stop = function()
			alive = false
		end,
	}
end

task.spawn(function()
	local list = {}
	for _, d in S do
		local snd = Instance.new("Sound")
		snd.SoundId = "rbxasset://sounds/" .. d[1] :: string
		table.insert(list, snd)
	end
	pcall(function()
		ContentProvider:PreloadAsync(list)
	end)
end)

-- Starting points. Redefine them per game so no two games share a click.
Sfx.define("hover", { layers = { { s = "step", pitch = 2.4, vol = 0.12 } }, gap = 0.05 })
Sfx.define(
	"tap",
	{ layers = { { s = "note", semi = 7, vol = 0.22, len = 0.05 }, { s = "step", pitch = 1.6, vol = 0.3 } } }
)
Sfx.define(
	"back",
	{ layers = { { s = "note", semi = -5, vol = 0.22, len = 0.07 }, { s = "step2", pitch = 1.1, vol = 0.3 } } }
)
Sfx.define("open", {
	layers = {
		{ s = "rise", pitch = 1.5, vol = 0.3 },
		{ s = "note", semi = 0, vol = 0.2 },
		{ s = "note", semi = 7, vol = 0.2, at = 0.06 },
	},
})
Sfx.define(
	"error",
	{ layers = { { s = "note", semi = -8, vol = 0.4 }, { s = "note", semi = -9, vol = 0.4, at = 0.09 } }, gap = 0.2 }
)
Sfx.define(
	"coin",
	{ layers = { { s = "note", semi = 16, vol = 0.25 }, { s = "note", semi = 21, vol = 0.3, at = 0.06 } }, gap = 0.05 }
)
Sfx.define("reward", {
	layers = {
		{ s = "note", semi = 0, vol = 0.35 },
		{ s = "note", semi = 4, vol = 0.35, at = 0.08 },
		{ s = "note", semi = 7, vol = 0.35, at = 0.16 },
		{ s = "note", semi = 12, vol = 0.45, at = 0.26, echo = 0.7 },
	},
})
Sfx.define("whoosh", { layers = { { s = "swish", pitch = 1.9, vol = 0.35, len = 0.5, low = -14 } }, jitter = 0.08 })
Sfx.define("hit", {
	layers = {
		{ s = "thud", pitch = 1.25, vol = 0.8 },
		{ s = "bite", pitch = 1.7, vol = 0.18, len = 0.12, low = -20 },
	},
	jitter = 0.08,
})
Sfx.define("heavyHit", {
	layers = { { s = "thud", pitch = 0.7, vol = 1 }, { s = "boom", pitch = 1.7, vol = 0.45, len = 0.7 } },
	jitter = 0.06,
})
Sfx.define("clang", {
	layers = {
		{ s = "note", semi = 19, vol = 0.35, echo = 0.4 },
		{ s = "note", semi = 26, vol = 0.25 },
		{ s = "thud", pitch = 2.2, vol = 0.5 },
	},
	jitter = 0.05,
})
Sfx.define(
	"explosion",
	{ layers = { { s = "boom", vol = 0.9 }, { s = "thud", pitch = 0.5, vol = 0.8 } }, jitter = 0.08 }
)

return Sfx
