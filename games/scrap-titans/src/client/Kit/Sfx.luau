--!strict
-- Sfx: layered sound effects, sustained tones, places, ducking and generative music from the sounds built into Roblox.
-- No asset IDs needed. Every sound is a recipe: layers of short slices with pitch, envelope, glide, timing and tone.
-- SoundSheet.luau can hold one uploaded recording per game; recipes with a slice there play the recording instead.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local Sheet = require(script.Parent.SoundSheet)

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
	-- sustained: these loop a few exact wave cycles for as long as `hold` says. All tuned so semi 0 is G4.
	tone = { "volume_slider.ogg", 0.096, 0.10102, 2.4, 0.9796 }, -- organ, brass (with drive), bass (semi -24), pads (with chorus)
	choir = { "oof.ogg", 0.06463, 0.07198, 0.42, 0.7174 }, -- sung "ah"
	rumble = { "impact_explosion_03.mp3", 0.35, 1.6, 0.45, 1 }, -- quake, engine, fire
	air = { "action_falling.ogg", 0.4, 9.4, 2.4, 1 }, -- wind, breath, crowd hush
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
	| "tone"
	| "choir"
	| "rumble"
	| "air"
-- ui: dry. world: in the place. big: same place, long tail, for the grand moments. music, amb: ducked under big moments.
export type Group = "ui" | "world" | "music" | "big" | "amb"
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
	hold: number?, -- keep sounding this many seconds (needed by tone and choir, works on any sample)
	a: number?, -- attack: fade-in seconds
	r: number?, -- release: fade-out seconds, inside the sound's life
	to: number?, -- glide: pitch multiplier reached at the end (0.4 = falling impact, 2 = riser)
	chorus: number?, -- 0-1: one voice becomes a section
	trem: number?, -- volume wobble in Hz
	wide: number?, -- cents: adds a second, detuned copy
	wet: boolean?, -- send this layer to the long tail
	min: number?, -- only plays when opts.power is at least this (power defaults to 1)
	rec: string?, -- Sfx.loop only: name of the recorded loop that replaces this layer once the sheet is uploaded
}
-- duck: 0-1, how far music and ambience step back. far: arrives late and dull from a distance.
export type Recipe = {
	layers: { Layer },
	jitter: number?,
	gap: number?,
	group: Group?,
	duck: number?,
	duckTime: number?,
	far: boolean?,
}
-- at: a part, attachment or world position for 3D sound. Leave it out for flat UI sound.
-- power: 0-1 strength of this hit. step: 0, 1, 2... climbs a scale for combos and chains. range: studs it carries.
export type PlayOpts = {
	at: (BasePart | Attachment | Vector3)?,
	pitch: number?,
	vol: number?,
	range: number?,
	power: number?,
	step: number?,
}

local groups: { [string]: SoundGroup } = {}
local levels: { [string]: number } = { ui = 0.7, world = 0.8, music = 0.32, big = 0.85, amb = 0.5 }
local ducked: { [string]: number } = {}
local function group(name: string): SoundGroup
	local g = groups[name]
	if not g then
		g = Instance.new("SoundGroup")
		g.Name = "Kit_" .. name
		g.Volume = levels[name] or 0.7
		-- big and ambience follow the world volume setting
		g.Parent = if name == "big" or name == "amb" then group("world") else SoundService
		groups[name] = g
	end
	return g
end
for _, n in { "ui", "world", "music", "big", "amb" } do
	group(n)
end
-- keeps ten explosions at once from turning into mud
do
	local c = Instance.new("CompressorSoundEffect")
	c.Threshold = -14
	c.Ratio = 5
	c.Attack = 0.008
	c.Release = 0.16
	c.GainMakeup = 0
	c.Priority = 10
	c.Parent = group("world")
end

-- Settings hook: Sfx.setLevel("music", 0) mutes music.
function Sfx.setLevel(name: Group, v: number)
	levels[name] = v
	group(name).Volume = v * (ducked[name] or 1)
end
function Sfx.getLevel(name: Group): number
	return levels[name]
end

-- The place the player is in. Decides the tail on world, big and music. Call again when the place changes.
export type Place = "open" | "room" | "hall" | "stone" | "canyon" | "metal" | "wood" | "sky" | "snow"
local PLACES: { [string]: { number } } = {
	-- decay s, density, diffusion, wet dB on world, wet dB on big
	open = { 1.4, 0.4, 0.5, -26, -13 },
	room = { 0.7, 0.9, 0.8, -17, -11 },
	wood = { 0.9, 0.8, 0.7, -17, -10 },
	hall = { 2.6, 1, 1, -17, -8 },
	stone = { 2.2, 0.9, 0.7, -15, -8 },
	metal = { 1.6, 0.6, 0.4, -15, -8 },
	canyon = { 3.6, 0.5, 0.4, -20, -8 },
	sky = { 4.2, 0.3, 1, -24, -9 },
	snow = { 1.1, 0.3, 0.9, -28, -14 },
}
local verbs: { [string]: ReverbSoundEffect } = {}
function Sfx.place(name: Place, time: number?)
	local p = PLACES[name] or PLACES.open
	local wets: { [string]: number } = { world = p[4], big = p[5], music = p[4] - 1 }
	for g, wet in wets do
		local v = verbs[g]
		if not v then
			v = Instance.new("ReverbSoundEffect")
			v.DryLevel = 0
			v.WetLevel = -80
			v.Parent = group(g)
			verbs[g] = v
		end
		TweenService:Create(v, TweenInfo.new(time or 0.6), {
			DecayTime = p[1] * (if g == "big" then 1.4 else 1),
			Density = p[2],
			Diffusion = p[3],
			WetLevel = wet,
		}):Play()
	end
end

-- Music and ambience step back for a big moment, then return. depth 0-1.
local duckId = 0
function Sfx.duck(depth: number, time: number?, back: number?)
	duckId += 1
	local id = duckId
	local function to(k: number, t: number)
		for _, n in { "music", "amb" } do
			ducked[n] = k
			TweenService:Create(group(n), TweenInfo.new(t), { Volume = levels[n] * k }):Play()
		end
	end
	to(1 - math.clamp(depth, 0, 1), 0.06)
	task.delay(time or 0.5, function()
		if id == duckId then
			to(1, back or 0.9)
		end
	end)
end

local voices = 0
local MAX_VOICES = 56
local holder = Instance.new("Folder")
holder.Name = "KitSounds"
holder.Parent = SoundService

local function build(layer: Layer, parent: Instance, g: Group, pitchMul: number, volMul: number, loop: boolean): Sound
	local d = S[layer.s]
	local snd = Instance.new("Sound")
	snd.SoundId = "rbxasset://sounds/" .. d[1] :: string
	snd.SoundGroup = group(g)
	snd.Volume = (layer.vol or 0.5) * (d[4] :: number) * volMul
	snd.PlaybackSpeed =
		math.clamp((layer.pitch or 1) * (d[5] :: number? or 1) * 2 ^ ((layer.semi or 0) / 12) * pitchMul, 0.02, 12)
	local from = layer.from or (d[2] :: number)
	local to = math.min(from + (layer.len or ((d[3] :: number) - from)), d[3] :: number)
	snd.PlaybackRegionsEnabled = true
	snd.PlaybackRegion = NumberRange.new(from, to)
	snd.LoopRegion = NumberRange.new(from, to)
	snd.Looped = loop or layer.hold ~= nil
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
		x.Priority = 5
		x.Parent = snd
	end
	if layer.chorus and layer.chorus > 0 then
		local c = Instance.new("ChorusSoundEffect")
		c.Depth = 0.25 * layer.chorus
		c.Mix = 0.6 * layer.chorus
		c.Rate = 0.8
		c.Parent = snd
	end
	if layer.trem and layer.trem > 0 then
		local t = Instance.new("TremoloSoundEffect")
		t.Depth = 0.7
		t.Duty = 0.5
		t.Frequency = layer.trem
		t.Parent = snd
	end
	snd.RollOffMode = Enum.RollOffMode.InverseTapered
	snd.RollOffMinDistance = 14
	snd.RollOffMaxDistance = if g == "big" then 900 else 260
	snd.Parent = parent
	return snd
end

local freeAttachments: { Attachment } = {}
local attRefs: { [Attachment]: number } = {}
local MAX_ATTACH_POOL = 24

local function retainAttachment(inst: Instance)
	if inst:IsA("Attachment") and attRefs[inst] ~= nil then
		attRefs[inst] += 1
	end
end

local function releaseAttachment(inst: Instance)
	if inst:IsA("Attachment") then
		local count = attRefs[inst]
		if count ~= nil then
			count -= 1
			if count <= 0 then
				attRefs[inst] = nil
				inst.Parent = nil
				if #freeAttachments < MAX_ATTACH_POOL then
					table.insert(freeAttachments, inst)
				else
					inst:Destroy()
				end
			else
				attRefs[inst] = count
			end
		end
	end
end

local function acquireAttachment(pos: Vector3): Attachment
	local a = table.remove(freeAttachments) or Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = workspace.Terrain
	attRefs[a] = 1
	return a
end

local function fire(layer: Layer, parent: Instance, g: Group, pitchMul: number, volMul: number, range: number?)
	-- when it gets crowded the quiet details go first, never the big layers
	if voices >= MAX_VOICES or (voices >= 36 and (layer.vol or 0.5) * volMul < 0.25) then
		return
	end
	voices += 1
	retainAttachment(parent)
	local snd = build(layer, parent, if layer.wet then "big" else g, pitchMul, volMul, false)
	if range then
		snd.RollOffMaxDistance = range
		snd.RollOffMinDistance = math.max(8, range / 14)
	end
	local speed = snd.PlaybackSpeed
	local body = layer.hold
		or (snd.PlaybackRegion.Max - snd.PlaybackRegion.Min)
			/ (speed * (if layer.to then (1 + layer.to) / 2 else 1))
	local full = snd.Volume
	local a, r = layer.a or (if layer.hold then 0.012 else 0), layer.r or (if layer.hold then 0.06 else 0)
	if a > 0 then
		snd.Volume = 0
		TweenService:Create(snd, TweenInfo.new(math.min(a, body), Enum.EasingStyle.Sine), { Volume = full }):Play()
	end
	if layer.to then
		TweenService:Create(
			snd,
			TweenInfo.new(body, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ PlaybackSpeed = math.clamp(speed * layer.to, 0.02, 12) }
		):Play()
	end
	if r > 0 then
		task.delay(math.max(0, body - r), function()
			TweenService:Create(snd, TweenInfo.new(math.min(r, body)), { Volume = 0 }):Play()
		end)
	end
	snd:Play()
	task.delay(body + (if layer.echo then 1 else 0.15), function()
		voices -= 1
		snd:Destroy()
		releaseAttachment(parent)
	end)
end
-- detuned twin: makes a thin tone sound like several players
local function fireWide(layer: Layer, parent: Instance, g: Group, pitchMul: number, volMul: number, range: number?)
	if layer.wide and layer.wide > 0 then
		local k = 2 ^ (layer.wide / 2400)
		fire(layer, parent, g, pitchMul * k, volMul * 0.7, range)
		fire(layer, parent, g, pitchMul / k, volMul * 0.7, range)
	else
		fire(layer, parent, g, pitchMul, volMul, range)
	end
end

-- Uploaded recording: one file per game, each sound a slice of it. Empty until the owner uploads it.
local slices: { [string]: { number } } = Sheet.slices
local sheetReady, musicReady = false, false
local onSheet: { () -> () } = {}
local function load(id: number, done: () -> ())
	if id <= 0 then
		return
	end
	task.spawn(function()
		local probe = Instance.new("Sound")
		probe.SoundId = "rbxassetid://" .. tostring(id)
		probe.Parent = SoundService
		pcall(function()
			ContentProvider:PreloadAsync({ probe })
		end)
		local ok = probe.IsLoaded and probe.TimeLength > 0
		probe:Destroy()
		if ok then
			done()
		end
	end)
end
load(Sheet.id, function()
	sheetReady = true
	for _, f in onSheet do
		task.spawn(f)
	end
	table.clear(onSheet)
end)
load(Sheet.musicId, function()
	musicReady = true
end)
local function fireSlice(name: string, parent: Instance, g: Group, pitch: number, vol: number, range: number?)
	local c = slices[name]
	local snd = Instance.new("Sound")
	snd.SoundId = "rbxassetid://" .. tostring(Sheet.id)
	snd.SoundGroup = group(g)
	snd.Volume = vol * (c[3] or 0.7)
	snd.PlaybackSpeed = pitch
	snd.PlaybackRegionsEnabled = true
	local from = c[1] + math.random(0, (c[4] or 1) - 1) * (c[2] + 0.1) -- takes lie one after another
	snd.PlaybackRegion = NumberRange.new(from, from + c[2])
	snd.RollOffMode = Enum.RollOffMode.InverseTapered
	snd.RollOffMinDistance = 14
	snd.RollOffMaxDistance = range or (if g == "big" then 900 else 260)
	snd.Parent = parent
	snd:Play()
	voices += 1
	retainAttachment(parent)
	task.delay(c[2] / pitch + 0.1, function()
		voices -= 1
		snd:Destroy()
		releaseAttachment(parent)
	end)
end

local recipes: { [string]: Recipe } = {}
local last: { [string]: number } = {}
local played: { [string]: number } = {}
local COMBO = { 0, 2, 4, 7, 9 }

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
	played[name] = (played[name] or 0) + 1
	local o: PlayOpts = opts or {}
	local parent: Instance = holder
	local g: Group = r.group or (if o.at then "world" else "ui")
	if r.duck then
		Sfx.duck(r.duck, r.duckTime)
	end
	local at = o.at
	local pooledAtt: Attachment? = nil
	if at then
		if typeof(at) == "Vector3" then
			local a = acquireAttachment(at)
			pooledAtt = a
			parent = a
		else
			parent = at :: Instance
		end
	end
	local power = math.clamp(o.power or 1, 0, 1)
	local j = r.jitter or 0
	local pitch = (o.pitch or 1) * (1 + (math.random() * 2 - 1) * j) * (1.12 - 0.12 * power)
	if o.step then
		local n = math.min(o.step, 14)
		pitch *= 2 ^ ((COMBO[n % 5 + 1] + 12 * (n // 5)) / 12)
	end
	local vol = (o.vol or 1) * (0.35 + 0.65 * power)
	local wait, dull = 0, 0
	local cam = workspace.CurrentCamera
	if r.far and at and cam then
		local pos = if typeof(at) == "Vector3"
			then at
			elseif at:IsA("BasePart") then at.Position
			else (at :: Attachment).WorldPosition
		local d = (cam.CFrame.Position - pos).Magnitude
		wait = math.min(d / 900, 0.8)
		dull = -math.clamp((d - 60) / 14, 0, 24)
	end
	if sheetReady and slices[name] then
		if wait > 0 then
			retainAttachment(parent)
			task.delay(wait, function()
				if parent.Parent then
					fireSlice(name, parent, g, pitch, vol, o.range)
				end
				releaseAttachment(parent)
			end)
		else
			if parent.Parent then
				fireSlice(name, parent, g, pitch, vol, o.range)
			end
		end
		if pooledAtt then
			releaseAttachment(pooledAtt)
		end
		return
	end
	for _, l in r.layers do
		if power < (l.min or 0) then
			continue
		end
		local layer = l
		if dull < 0 then
			layer = table.clone(l)
			layer.high = (l.high or 0) + dull
		end
		local after = (layer.at or 0) + wait
		if after > 0 then
			retainAttachment(parent)
			task.delay(after, function()
				if parent.Parent then
					fireWide(layer, parent, g, pitch, vol, o.range)
				end
				releaseAttachment(parent)
			end)
		else
			if parent.Parent then
				fireWide(layer, parent, g, pitch, vol, o.range)
			end
		end
	end
	if pooledAtt then
		releaseAttachment(pooledAtt)
	end
end

-- What has played so far, for drivers: names with counts, and defined names that never played.
function Sfx.report(): (string, string)
	local a, b = {}, {}
	for n in recipes do
		if played[n] then
			table.insert(a, n .. "=" .. played[n])
		else
			table.insert(b, n)
		end
	end
	table.sort(a)
	table.sort(b)
	return table.concat(a, " "), table.concat(b, " ")
end

-- A held chord in semitones above G4: the grand part of a reveal, a win or a sunrise.
-- brass: Sfx.chord({-12,-5,0,4}, 1.6, { drive = 0.5, a = 0.05 }) choir: { s = "choir", a = 0.4, chorus = 1 }
function Sfx.chord(semis: { number }, hold: number, look: { [string]: any }?, g: Group?)
	for i, semi in semis do
		local l: any = { s = "tone", vol = 0.5 / math.sqrt(#semis), a = 0.08, r = hold * 0.45, chorus = 0.7, wide = 9 }
		for k, v in look or {} do
			l[k] = v
		end
		l.semi = semi
		l.hold = hold
		l.at = (l.at or 0) + (i - 1) * (l.strum or 0)
		l.strum = nil
		task.delay(l.at, fireWide, l, holder, g or "big", 1, 1, nil)
	end
end

-- Rising air and tone before something big. Follow it with the hit after `time` seconds.
function Sfx.riser(time: number, vol: number?, semi: number?)
	local v = vol or 0.5
	fire({ s = "air", pitch = 0.7, to = 3.2, hold = time, a = time * 0.9, r = 0.05, vol = v }, holder, "big", 1, 1)
	fireWide({
		s = "tone",
		semi = (semi or 0) - 24,
		to = 4,
		hold = time,
		a = time * 0.95,
		r = 0.04,
		vol = v * 0.35,
		drive = 0.35,
		wide = 20,
	}, holder, "big", 1, 1)
end

-- Deep falling boom with a tail: doors, titans, gongs, final blows.
function Sfx.impact(vol: number?, at: (BasePart | Attachment)?)
	local v = vol or 0.9
	local p: Instance = at or holder
	fire({ s = "tone", semi = -19, to = 0.35, hold = 0.9, r = 0.7, vol = v * 1.1 }, p, "big", 1, 1)
	fire({ s = "boom", pitch = 0.62, vol = v }, p, "big", 1, 1)
	fire({ s = "thud", pitch = 0.55, vol = v }, p, "world", 1, 1)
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
	local snd = build(layer, at or holder, g or (if at then "world" else "ui"), 1, 1, true)
	local trim = S[layer.s][4] :: number
	local tune: number = S[layer.s][5] :: number? or 1
	local base = snd.PlaybackSpeed
	local stopped, recorded = false, false
	snd:Play()
	local function speed(pitch: number): number
		if recorded then
			return math.clamp((pitch * tune / base) ^ 0.6, 0.5, 2)
		end
		return math.clamp(pitch * tune, 0.02, 8)
	end
	local function swap()
		local c = layer.rec and slices[layer.rec]
		if not c or stopped then
			return
		end
		local vol, pitch = snd.Volume / trim, snd.PlaybackSpeed / tune
		recorded = true
		trim = c[3] or 0.7
		for _, fx in snd:GetChildren() do
			fx:Destroy()
		end
		snd:Stop()
		snd.SoundId = "rbxassetid://" .. tostring(Sheet.id)
		snd.PlaybackRegion = NumberRange.new(c[1], c[1] + c[2])
		snd.LoopRegion = NumberRange.new(c[1], c[1] + c[2])
		snd.Volume = vol * trim
		snd.PlaybackSpeed = speed(pitch)
		snd:Play()
	end
	if layer.rec and Sheet.id > 0 then
		if sheetReady then
			swap()
		else
			table.insert(onSheet, swap)
		end
	end
	return {
		sound = snd,
		set = function(vol: number?, pitch: number?, time: number?)
			local goal: { [string]: any } = {}
			if vol then
				goal.Volume = vol * trim
			end
			if pitch then
				goal.PlaybackSpeed = speed(pitch)
			end
			TweenService:Create(snd, TweenInfo.new(time or 0.15), goal):Play()
		end,
		stop = function(fade: number?)
			stopped = true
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
	max: number?, -- and at most this
	hold: number?, -- length in steps: turns blips into held notes (use s = "tone" or "choir")
	chord: { number }?, -- extra scale degrees on top, e.g. { 2, 4 } makes triads
	a: number?,
	r: number?,
	drive: number?,
	chorus: number?,
	wide: number?,
	to: number?,
	mid: number?,
}
-- swing: 0-0.5 delays every second 16th.
-- track: name of the recorded piece that replaces the sequencer once the music file is uploaded. A piece "main"
-- can have a second layer "main+" (drums, brass) that fades in with intensity.
-- blend: turns intensity into the volumes of those two layers, for songs where the default is wrong.
export type Song = {
	bpm: number,
	scale: { number },
	root: number?,
	voices: { Voice },
	swing: number?,
	track: string?,
	blend: ((level: number) -> (number, number))?,
}
export type Player = {
	intensity: (n: number) -> (),
	stop: () -> (),
	-- plays scale degrees on the next beat, in key with the music: player.sting({0, 2, 4, 7})
	sting: (degrees: { number }, look: { [string]: any }?) -> (),
}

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
	local stepTime: number = 60 / song.bpm / 4
	local swing: number = (song.swing or 0) * stepTime
	local count = #song.scale
	local beatAt = os.clock()
	local rec: Sound? = nil
	local hot: Sound? = nil
	local eq: EqualizerSoundEffect? = nil
	-- The level where the last voice enters is where the hot layer is fully in. Songs without entries but with
	-- exits work the other way round: the band drops out as the level rises.
	local enter, leave = 0, 0
	for _, v in song.voices do
		enter = math.max(enter, v.min or 0)
		leave = math.max(leave, if v.max and v.max <= 1 then v.max else 0)
	end
	local function heat(): (number, number)
		if song.blend then
			return song.blend(level)
		elseif enter > 0 then
			return 1, math.clamp(level / enter, 0, 1)
		elseif leave > 0 then
			return 1, 1 - math.clamp(level / leave, 0, 1)
		end
		return 1, 1
	end
	local function mix(time: number)
		local info = TweenInfo.new(time)
		local base, top = heat()
		if rec then
			TweenService:Create(rec, info, { Volume = 1.7 * base }):Play()
		end
		if hot then
			TweenService:Create(hot, info, { Volume = 1.7 * top }):Play()
		elseif eq then
			-- one layer only: calm is further away and duller, intense is full and bright
			TweenService:Create(eq, info, { HighGain = -10 + 10 * top, MidGain = -3 + 3 * top }):Play()
		end
	end
	local function layerOf(c: { number }): Sound
		local snd = Instance.new("Sound")
		snd.SoundId = "rbxassetid://" .. tostring(Sheet.musicId)
		snd.SoundGroup = group("music")
		snd.Looped = true
		snd.PlaybackRegionsEnabled = true
		snd.PlaybackRegion = NumberRange.new(c[1], c[1] + c[2])
		snd.LoopRegion = NumberRange.new(c[1], c[1] + c[2])
		snd.Volume = 0
		snd.Parent = holder
		return snd
	end
	local function startRecording(c: { number }, c2: { number }?)
		local snd = layerOf(c)
		rec = snd
		if c2 then
			local top = layerOf(c2)
			hot = top
			snd:Play()
			top:Play()
		else
			local e = Instance.new("EqualizerSoundEffect")
			e.LowGain, e.MidGain, e.HighGain = 0, -3, -10
			e.Parent = snd
			eq = e
			snd:Play()
		end
		mix(1.5)
	end
	local function semiOf(deg: number, octave: number?): number
		return song.scale[deg % count + 1] + 12 * (deg // count) + 12 * (octave or 0) + (song.root or 0)
	end
	task.spawn(function()
		local i = 0
		local nextAt = os.clock()
		while alive do
			i += 1
			local piece = Sheet.tracks[song.track or ""]
			if musicReady and piece and not rec then
				startRecording(piece, Sheet.tracks[(song.track or "") .. "+"])
			end
			for _, v in if rec then {} else song.voices do
				local n = #v.steps
				local ch = string.sub(v.steps, (i - 1) % n + 1, (i - 1) % n + 1)
				if
					ch ~= "."
					and level >= (v.min or 0)
					and level <= (v.max or 1e9)
					and math.random() <= (v.chance or 1)
				then
					local deg = tonumber(ch, 16) or 0
					local late = if i % 2 == 0 then swing else 0
					local degs = { deg }
					for _, c in v.chord or {} do
						table.insert(degs, deg + c)
					end
					for _, d in degs do
						local layer: Layer = {
							s = v.s or "note",
							semi = semiOf(d, v.octave),
							vol = (v.vol or 0.35) * (0.9 + math.random() * 0.2) / math.sqrt(#degs),
							echo = v.echo,
							low = v.low,
							mid = v.mid,
							high = v.high,
							from = v.from,
							len = v.len,
							hold = if v.hold then v.hold * stepTime else nil,
							a = v.a,
							r = v.r,
							drive = v.drive,
							chorus = v.chorus,
							wide = v.wide,
							to = v.to,
						}
						if late > 0 then
							task.delay(late, fireWide, layer, holder, "music", 1, 1, nil)
						else
							fireWide(layer, holder, "music", 1, 1, nil)
						end
					end
				end
			end
			if i % 4 == 1 then
				beatAt = nextAt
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
			mix(2)
		end,
		stop = function()
			alive = false
			for _, snd in { rec, hot } :: { Sound } do
				TweenService:Create(snd, TweenInfo.new(1.2), { Volume = 0 }):Play()
				Debris:AddItem(snd, 1.3)
			end
		end,
		sting = function(degrees: { number }, look: { [string]: any }?)
			local beat: number = stepTime * 4
			local wait: number = beat - (os.clock() - beatAt) % beat
			if wait > 0.35 then
				wait = 0.02 -- a reward must not lag behind its cause
			end
			for i, d in degrees do
				local l: any = { s = "note", vol = 0.5, echo = 0.5 }
				for k, v in look or {} do
					l[k] = v
				end
				l.semi = semiOf(d, l.octave or 1)
				l.octave = nil
				task.delay(wait + (i - 1) * stepTime, fireWide, l, holder, "big", 1, 1, nil)
			end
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
