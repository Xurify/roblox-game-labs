--!strict
--[[ SoundKit: plays short cuts out of real recordings, and long ones that loop. It knows nothing about this game: the lists are
in Sounds/, the mixing desk (what muffles what) is Sounds/Desk.luau.

A cut is { asset, start, length, level }: which file, which part of it, and the factor that makes all cuts equally loud.
A recipe is one thing you hear: one or more layers, each picking a random cut of a group (never the same twice in a row).
Every file keeps its own loaded player, so a hit starts at once. Files that did not load are skipped.

  local Sfx = SoundKit.book("bus")      own names, so that two lists never mix. Folk has one, the bus has one
  Sfx.setup(cuts, recipes)
  Sfx.play(name, { at: Vector3?, vol: number?, pitch: number?, on: Channel? })
      tuned = true: exactly this pitch, for a tune; delay: seconds from now
  SoundKit.stream(loop, options) -> Stream { level(v, seconds), pitch(k), low(hz), move(position?, reach?), now() }
  SoundKit.duck(amount, seconds)        beds and steps step back (0 to 1), then return
  SoundKit.step(dt)                     once a frame
  SoundKit.preload(seconds?)            returns when everything is there or after the time
  Sfx.report()                          what was played how often, and what never was
  SoundKit.watch = function(name, loud, channel)   for tests: every sound that starts ]]
local SoundService = game:GetService("SoundService")
local Desk = require(script.Parent.Sounds.Desk)
local Catalog = require(script.Parent.Sounds.Catalog)

local SoundKit = {}

export type Take = { number }
export type Channel = Desk.Channel
export type Group = "step" | "world" | "folk" | "sign" | "big" | "ui" | "music" | "amb"
export type Layer = {
	s: string, -- group of cuts
	vol: number?,
	at: number?, -- seconds after the first layer
	pitch: number?,
	dull: number?, -- dB off the top (older lists)
	low: number?, -- only what is below so many Hz
	high: number?, -- only what is above so many Hz
	chance: number?, -- 0 to 1
	cut: number?, -- stop after this many seconds of the recording
	rise: number?, -- seconds to come in, for cuts from the middle of something
	fall: number?, -- seconds to go out at the end (0.05)
}
export type Recipe = {
	layers: { Layer },
	group: Group?, -- default world
	on: Channel?, -- where it is heard when it has no place in the world. Default flat
	gap: number?, -- not again within this many seconds
	once: string?, -- all recipes with the same word share the gap: two scripts may ask for the same thing
	jitter: number?, -- random pitch, 0.05 = 5% up or down
	reach: number?, -- studs until it is silent (default 60)
	tire: number?, -- heard again and again it gets quieter, down to this much; after ten quiet seconds it is new again
	place: Vector3?, -- it always comes from here, whatever is asked
	duck: number?,
	duckFor: number?,
}
export type Options = {
	at: Vector3?,
	vol: number?,
	pitch: number?,
	on: Channel?,
	walls: number?,
	tap: Instance?,
	tuned: boolean?,
	delay: number?,
}
type Voice = {
	player: AudioPlayer,
	filter: AudioFilter?,
	wire: Wire, -- the last one of the chain
	spot: Attachment?,
	emitter: AudioEmitter?,
	target: Instance?,
	reach: number,
	busy: boolean,
	loud: number, -- relative priority when the pool fills up
	level: number,
	group: Group,
	bus: string,
	born: number,
	long: number,
	rise: number,
	fall: number,
	set: number,
}
export type Stream = {
	level: (number, number?) -> (),
	pitch: (number) -> (),
	low: (number) -> (),
	move: (Vector3?, number?) -> (),
	to: (Channel) -> (),
	now: () -> (number, number, boolean), -- level, seconds into the file, does it run
	solo: (Instance, number) -> AudioPlayer,
	probe: (Instance, number) -> (),
	loops: () -> number, -- how often it has begun again
}
export type Loop = {
	bus: string?,
	group: Group?,
	on: Channel?,
	high: number?,
	low: number?,
	from: number?, -- where it begins the first time; default: anywhere
}

local MOST = 24 -- short sounds at once
export type WatchInfo = {
	bus: string,
	group: Group,
	pitch: number,
	cut: number,
	assets: { number },
	underwater: number,
}
SoundKit.MOST = MOST
SoundKit.watch = nil :: ((string, number, Channel, WatchInfo?) -> ())?

local ids: { [number]: { Voice } } = {}
local live: { Voice } = {}
local top = 0 -- most voices ever at once

local stage = Instance.new("Part")
stage.Name = "SoundStage"
stage.Anchored = true
stage.CanCollide = false
stage.CanQuery = false
stage.CanTouch = false
stage.Transparency = 1
stage.Size = Vector3.one * 0.1
stage.Parent = workspace

local store = Instance.new("Folder")
store.Name = "SoundVoices"
store.Parent = SoundService

-- ---------------------------------------------------------------- who steps back for whom
local levels: { [Group]: number } = { step = 1, world = 1, folk = 1, sign = 1, big = 1, ui = 1, music = 1, amb = 1 }
local yields: { [Group]: number } =
	{ step = 0.6, world = 0.3, folk = 0.15, sign = 0, big = 0, ui = 0, music = 0.7, amb = 1 }
local ducked = 0
local requests: { { amount: number, expires: number } } = {}

function SoundKit.setLevel(group: Group, level: number)
	levels[group] = level
end
function SoundKit.duck(amount: number, seconds: number)
	-- A quiet radio message must not prolong the complete hush after an escape.
	local expires = os.clock() + seconds
	for i = #requests, 1, -1 do
		local r = requests[i]
		if r.amount >= amount and r.expires >= expires then
			return
		elseif r.amount <= amount and r.expires <= expires then
			table.remove(requests, i)
		end
	end
	table.insert(requests, { amount = math.clamp(amount, 0, 1), expires = expires })
end
function SoundKit.ducked(): number
	return ducked
end
-- A mix group belongs to a player setting. Priority (group) controls ducking independently.
local mix: { [string]: number } = {}
local busOf: { [string]: string } = {}
for _, bus in Catalog.order do
	mix[bus] = 1
	for name in string.gmatch(Catalog.events[bus] or "", "[%w_]+") do
		busOf[name] = bus
	end
end
function SoundKit.volume(bus: string, level: number)
	mix[bus] = math.clamp(level, 0, 1.25)
end
local function gain(group: Group, bus: string): number
	if bus == "Solo" then
		return 1
	end
	return mix[bus] * levels[group] * (1 - ducked * yields[group])
end

-- Per-category trim so active Trip 1 and Trip 6 loudness stay within +/-2 LU of docs/sounds.md.
local function mixCategory(bus: string, group: Group, name: string): string
	if
		name == "storm"
		or name == "howl"
		or string.sub(name, 1, 6) == "storm_"
		or string.sub(name, 1, 8) == "thunder_"
	then
		return "storm"
	end
	if string.sub(name, 1, 6) == "alien_" or name == "box_giggle" or name == "take_alien" then
		return "alien"
	end
	if
		string.sub(name, 1, 7) == "danger_"
		or string.sub(name, 1, 6) == "break_"
		or string.sub(name, 1, 10) == "lamps_out_"
		or string.sub(name, 1, 9) == "mischief_"
		or name == "lamp_out"
		or name == "lamps_fail"
		or name == "lever_ready"
		or name == "kettle_on"
		or name == "kettle_ready"
		or name == "arrive_silence"
		or name == "radio_crackle"
		or name == "siren"
		or name == "reveal"
		or name == "lost"
		or name == "me_scare"
		or name == "curl"
		or name == "say_mrg"
		or name == "say_rad"
		or name == "say_brk"
		or name == "say_dng"
	then
		return "alerts"
	end
	if bus == "Engine" then
		return "engine"
	end
	if bus == "Weather" then
		return "rain"
	end
	if bus == "Voices" or group == "folk" then
		return "kids"
	end
	if bus == "Signs" or group == "ui" or name == "no" then
		return "ui"
	end
	return "crew"
end
-- Quiet-by-default balance: calm everyday mix; storm and alerts stand out where needed.
local CATEGORY_GAIN: { [string]: number } = {
	storm = 2.4,
	alerts = 3.5,
	alien = 1.26,
	kids = 2.68,
	engine = 1.56,
	rain = 1.15,
	crew = 0.94,
	ui = 1.05,
}
local function categoryTrim(bus: string, group: Group, name: string): number
	if bus == "Solo" then
		return 1
	end
	return CATEGORY_GAIN[mixCategory(bus, group, name)] or 1
end

-- ---------------------------------------------------------------- 10 s repeat guard
-- Tracks (timestamp, pitchBucket) per recording asset ID so no asset plays >2x in 10 s
-- at the same pitch/variant without shifting cleanly.
local REPEAT_WINDOW = 10
local recentAssets: { [number]: { { t: number, b: number } } } = {}
local PITCH_STEPS = {
	1.122,
	0.891,
	1.26,
	0.794,
	1.414,
	0.707,
	1.189,
	0.841,
	1.335,
	0.749,
	1.498,
	0.667,
	1.587,
	0.63,
	1.682,
	0.595,
} -- +/-2..9 semitone variants so even a stampede never repeats >2x in 10 s

local function pruneAsset(asset: number, now: number): { { t: number, b: number } }
	local list = recentAssets[asset]
	if not list then
		list = {}
		recentAssets[asset] = list
		return list
	end
	for i = #list, 1, -1 do
		if now - list[i].t > REPEAT_WINDOW then
			table.remove(list, i)
		end
	end
	return list
end

local function pitchBucket(speed: number): number
	return math.round(math.log(math.max(speed, 0.1)) / math.log(1.06))
end

local function assetCount(asset: number, now: number, bucket: number?): number
	local list = pruneAsset(asset, now)
	if bucket == nil then
		return #list
	end
	local n = 0
	for _, entry in list do
		if entry.b == bucket then
			n += 1
		end
	end
	return n
end

local function guardPitch(asset: number, speed: number, now: number): number
	local base = pitchBucket(speed)
	if assetCount(asset, now, base) < 2 then
		return speed
	end
	local bestSpeed = speed
	local bestHits = math.huge
	for _, factor in PITCH_STEPS do
		local cand = math.clamp(speed * factor, 0.5, 2.2)
		local hits = assetCount(asset, now, pitchBucket(cand))
		if hits < bestHits then
			bestHits, bestSpeed = hits, cand
			if hits == 0 then
				return cand
			end
		end
	end
	return bestSpeed
end

local function recordAsset(asset: number, speed: number, now: number)
	local list = pruneAsset(asset, now)
	table.insert(list, { t = now, b = pitchBucket(speed) })
end

-- ---------------------------------------------------------------- distance
local curves: { [number]: { [number]: number } } = {}
local waterCurves: { [number]: { [number]: number } } = {}
local function curve(reach: number, underwater: boolean?): { [number]: number }
	local bank = if underwater then waterCurves else curves
	local c = bank[reach]
	if not c then
		c = { [0] = 1, [4] = 1 }
		local span = if underwater then reach * 1.35 else reach
		local power = if underwater then 0.9 else 1.5
		for i = 1, 8 do
			c[4 + span * i / 8] = (1 - i / 8) ^ power
		end
		bank[reach] = c
	end
	return c
end
local function hearing(d: number, reach: number, sub: number?): number
	local depth = sub or 0
	local air = math.clamp(1 - math.max(d - 4, 0) / reach, 0, 1) ^ 1.5
	if depth < 0.05 then
		return air
	end
	local wet = math.clamp(1 - math.max(d - 4, 0) / (reach * 1.35), 0, 1) ^ 0.9
	return air * (1 - depth) + wet * depth
end
local function waterLowpass(dist: number, sub: number): number?
	if sub < 0.05 then
		return nil
	end
	local wetHz = math.clamp(2200 / (1 + (dist / 12) ^ 1.15), 240, 20000)
	return math.exp(math.log(20000) * (1 - sub) + math.log(wetHz) * sub)
end

-- ---------------------------------------------------------------- voices
local function voice(asset: number): Voice
	local p = Instance.new("AudioPlayer")
	p.Name = tostring(asset)
	p.Asset = "rbxassetid://" .. asset
	p.Volume = 0
	p.Parent = store
	local v: Voice = {
		player = p,
		wire = Desk.wire(p, Desk.input("flat")),
		target = Desk.input("flat"),
		reach = 0,
		busy = false,
		loud = 0,
		level = 1,
		group = "world",
		bus = "Hands",
		born = 0,
		long = 0,
		rise = 0,
		fall = 0,
		set = 0,
	}
	local list = ids[asset] or {}
	table.insert(list, v)
	ids[asset] = list
	return v
end

local function free(v: Voice)
	v.busy = false
	v.player:Stop()
	v.player.Volume = 0
	v.set = 0
	local i = table.find(live, v)
	if i then
		table.remove(live, i)
	end
end

local function idle(asset: number): Voice?
	local list = ids[asset]
	if not list or not list[1] or not list[1].player.IsReady then
		return nil
	end
	for _, v in list do
		if not v.busy and v.player.IsReady then
			return v
		end
	end
	if #list < 5 then
		local extra = voice(asset)
		if extra.player.IsReady then
			return extra
		end
	end
	return nil
end

local function shape(v: Voice, low: number?, high: number?)
	local f = v.filter
	if not low and not high then
		if f and not f.Bypass then
			f.Bypass = true
		end
		return
	end
	if not f then
		local new = Instance.new("AudioFilter")
		new.Q = 0.7
		new.Parent = v.player
		-- player -> filter -> where it went before
		v.wire.SourceInstance = new
		Desk.wire(v.player, new)
		v.filter = new
		f = new
	end
	local filter = f :: AudioFilter
	filter.Bypass = false
	if high then
		-- both: a band around the middle
		filter.FilterType = if low then Enum.AudioFilterType.Bandpass else Enum.AudioFilterType.Highpass12dB
		filter.Frequency = if low then math.sqrt(low * high) else high
		filter.Q = if low then math.clamp(math.sqrt(low * high) / math.max(low - high, 1), 0.3, 4) else 0.7
	else
		filter.FilterType = Enum.AudioFilterType.Lowpass12dB
		filter.Frequency = low :: number
		filter.Q = 0.7
	end
end

local function send(v: Voice, where: Vector3?, channel: Channel, reach: number)
	if where then
		local e, spot = v.emitter, v.spot
		if not e or not spot then
			local a = Instance.new("Attachment")
			a.Parent = stage
			local new = Instance.new("AudioEmitter")
			new.Parent = a
			v.spot, v.emitter = a, new
			e, spot = new, a
		end
		local emitter = e :: AudioEmitter
		local sub = Desk.underwater() > 0.35
		local reachKey = if sub then -reach else reach
		if v.reach ~= reachKey then
			v.reach = reachKey
			emitter:SetDistanceAttenuation(curve(reach, sub))
		end
		local g = Desk.group(channel)
		if emitter.AudioInteractionGroup ~= g then
			emitter.AudioInteractionGroup = g
		end
		-- very close the direction flips about: keep it a few studs out
		local ear = workspace.CurrentCamera.CFrame.Position
		local d = where - ear
		local at = where
		if d.Magnitude < 3 then
			at = ear + (if d.Magnitude > 0.1 then d.Unit else Vector3.new(0, -1, 0)) * 3
		end
		(spot :: Attachment).WorldPosition = at
		if v.target ~= emitter then
			v.target = emitter
			v.wire.TargetInstance = emitter
		end
	else
		local input = Desk.input(channel)
		if v.target ~= input then
			v.target = input
			v.wire.TargetInstance = input
		end
	end
end

local FALL = 0.05

local books: { [string]: any } = {}
function SoundKit.book(title: string): any
	local Sfx = {}
	books[title] = Sfx
	local takes: { [string]: { Take } } = {}
	local recipes: { [string]: Recipe } = {}
	local last: { [string]: number } = {}
	local lastPlay: { [string]: number } = {}
	local lastLoud: { [string]: number } = {}
	local played: { [string]: number } = {}
	local worn: { [string]: number } = {}
	local lastFoot = -1

	function Sfx.setup(allTakes: { [string]: { Take } }, allRecipes: { [string]: Recipe })
		takes, recipes = allTakes, allRecipes
		if title == "folk" then
			-- Keep the actor library independent. Only the mixed book has these layers.
			recipes = table.clone(allRecipes)
			for name, original in allRecipes do
				if string.sub(name, 1, 4) == "ask_" then
					local call = table.clone(original)
					-- Two passengers of one kind can ask on the same frame.
					-- A nearer second call must not bypass the shared gap.
					call.once, call.gap, call.tire = name, 0.85, 0.58
					recipes[name] = call
				end
			end
			local movements = require(script.Parent.Sounds.PassengerMix) :: { [string]: Layer }
			for name, movement in movements do
				local recipe = table.clone(recipes[name])
				recipe.layers = table.clone(recipe.layers)
				table.insert(recipe.layers, 1, movement)
				recipes[name] = recipe
			end
		end
		-- A sequence may schedule several cuts of one asset before the first one ends.
		-- Prewarm these players so the second and third taps work even on first use.
		for _, recipe in recipes do
			local uses: { [number]: number } = {}
			for _, l in recipe.layers do
				local seen: { [number]: boolean } = {}
				for _, take in takes[l.s] do
					local id = take[1]
					if not seen[id] then
						seen[id] = true
						uses[id] = (uses[id] or 0) + 1
						if uses[id] <= 5 and (not ids[id] or #ids[id] < uses[id]) then
							voice(id)
						end
					end
				end
			end
		end
		for _, list in takes do
			for _, t in list do
				if not ids[t[1]] then
					voice(t[1])
				end
			end
		end
	end

	-- Pick a ready cut that was not just used and has the fewest plays in the last 10 s.
	local function choose(group: string): (Take?, Voice?, number)
		local list = takes[group]
		if not list then
			return nil, nil, 0
		end
		local now = os.clock()
		local start = math.random(#list)
		local bestIdx = 0
		local bestVoice: Voice? = nil
		local bestHits = math.huge
		for step = 0, #list - 1 do
			local i = (start + step - 1) % #list + 1
			if i ~= last[group] or #list == 1 then
				local v = idle(list[i][1])
				if v then
					local hits = assetCount(list[i][1], now)
					if hits < bestHits then
						bestIdx, bestVoice, bestHits = i, v, hits
						if hits == 0 then
							break
						end
					end
				end
			end
		end
		if bestVoice then
			last[group] = bestIdx
			return list[bestIdx], bestVoice, bestIdx
		end
		-- Only repeat a cut if every alternative was busy or still loading.
		local previous = last[group]
		if previous and #list > 1 then
			local take = list[previous]
			return take, idle(take[1]), previous
		end
		return nil, nil, 0
	end

	local function layer(
		bus: string,
		l: Layer,
		r: Recipe,
		o: Options,
		channel: Channel,
		vol: number,
		heard: number,
		pitch: number
	): (boolean, number, number, number)
		local loud = vol * (l.vol or 1)
		if loud * heard < 0.004 then
			return false, 0, pitch, 0
		end
		local take, v, cutIdx = choose(l.s)
		if not take or not v then
			return false, 0, pitch, 0
		end
		local priority = if bus == "Solo" then 4 elseif r.group == "sign" or r.group == "big" then 2 else 1
		local score = loud * heard * priority
		if #live >= MOST then
			-- Reserve a ready replacement before stealing a voice. Protect nearby warnings.
			local quiet = live[1]
			for _, active in live do
				if active.loud < quiet.loud then
					quiet = active
				end
			end
			if quiet.loud >= score then
				return false, 0, pitch, 0
			end
			free(quiet)
		end
		local p = v.player
		local now = os.clock()
		local baseSpeed = math.clamp(pitch * (l.pitch or 1), 0.1, 8)
		local speed = if bus == "Solo" or o.tuned then baseSpeed else guardPitch(take[1], baseSpeed, now)
		if bus ~= "Solo" and not o.tuned then
			recordAsset(take[1], speed, now)
		end
		local len = math.min(take[3], l.cut or math.huge)
		local walls = o.walls or 0
		local low = l.low or (if l.dull then 20000 / 2 ^ (l.dull / 4) else nil)
		if walls > 0 then
			low = math.min(low or 20000, 9000 / (1 + walls * 2))
		end
		local sub = Desk.underwater()
		if o.at and sub > 0.05 and bus ~= "Solo" then
			local dist = (o.at - workspace.CurrentCamera.CFrame.Position).Magnitude
			local wetHz = waterLowpass(dist, sub)
			if wetHz then
				low = math.min(low or 20000, wetHz)
			end
		end
		shape(v, low, l.high)
		if o.tap then
			v.wire.TargetInstance = o.tap
			v.target = o.tap
		else
			send(v, o.at, channel, r.reach or 60)
		end
		v.bus = bus
		v.busy = true
		v.loud, v.level = score, loud * take[4]
		v.group = r.group or "world"
		v.long = len / speed
		v.rise, v.fall = l.rise or 0, l.fall or FALL
		p.PlaybackSpeed = speed
		p.PlaybackRegion = NumberRange.new(take[2], take[2] + len)
		p.TimePosition = take[2]
		v.set = if v.rise > 0 then 0 else math.min(v.level * gain(v.group, v.bus), 10)
		p.Volume = v.set
		local at = (l.at or 0) + (o.delay or 0)
		if at > 0 then
			-- to the sample, whatever the frame rate
			p:Play(SoundService:GetMixerTime() + at)
		else
			p:Play()
		end
		v.born = os.clock() + at
		table.insert(live, v)
		top = math.max(top, #live)
		return true, take[1], speed, cutIdx
	end

	function Sfx.play(name: string, options: Options?)
		-- The muted game must not take short players away from a Studio
		-- audition. Beds and their crossfades keep running behind the panel.
		if Desk.isSolo() and not (options and options.tap) then
			return
		end
		local r = recipes[name]
		if not r then
			warn("[SoundKit] no sound called " .. name .. " in " .. title)
			return
		end
		local o: Options = if options then table.clone(options) else {}
		o.at = r.place or o.at
		local vol = o.vol or 1
		local bus = if title == "folk" or title == "tune" then "Voices" else (busOf[name] or "Hands")
		if o.tap then
			for _, l in r.layers do
				if not l.chance or math.random() < l.chance then
					layer("Solo", l, r, o, "flat", vol, 1, 1)
				end
			end
			return
		end
		local heard = 1
		local channel: Channel = o.on or r.on or "flat"
		local sub = Desk.underwater()
		if o.at then
			channel = o.on or Desk.zone(o.at)
			heard = hearing((o.at - workspace.CurrentCamera.CFrame.Position).Magnitude, r.reach or 60, sub)
		end
		if vol * heard < 0.02 or mix[bus] == 0 then
			return
		end
		-- too soon after the same sound, unless this one is clearly closer (eight pairs of feet at once)
		local t = os.clock()
		-- A whole classroom boards at once. Retain the wing gap and limit
		-- the combined patter independently of the crew's own boots.
		local foot = title == "folk" and r.group == "step"
		if foot and t - lastFoot < 0.19 then
			return
		end
		local key = r.once or name
		if t - (lastPlay[key] or -9) < (r.gap or 0.03) and (r.once or vol * heard < (lastLoud[key] or 0) * 1.25) then
			return
		end
		-- Compare like for like. Wear applies to playback, never to the
		-- previous distance estimate or the next repeat bypasses the gap.
		local relative = vol * heard
		local floor = r.tire
		if floor then
			worn[key] = if t - (lastPlay[key] or -99) > 10 then 1 else math.max((worn[key] or 1) * 0.8, floor)
			vol *= worn[key]
		end
		local level = vol * (0.966 + math.random() * 0.068)
		local started = false
		local j = r.jitter or 0.023
		local pitch = (o.pitch or 1) * (1 + (math.random() * 2 - 1) * j)
		local usedAssets: { number } = {}
		local firstSpeed = pitch
		local firstCut = 0
		local catMul = categoryTrim(bus, r.group or "world", name)
		for _, l in r.layers do
			if not l.chance or math.random() < l.chance then
				local okLayer, aid, spd, cidx = layer(bus, l, r, o, channel, level * catMul, heard, pitch)
				if okLayer then
					if not started then
						firstSpeed, firstCut = spd, cidx
					end
					started = true
					table.insert(usedAssets, aid)
				end
			end
		end
		if not started then
			return
		end
		if foot then
			lastFoot = t
		end
		lastPlay[key], lastLoud[key] = t, relative
		played[name] = (played[name] or 0) + 1
		if r.duck then
			SoundKit.duck(r.duck * math.min(vol * heard, 1), r.duckFor or 0.6)
		end
		local watch = SoundKit.watch
		if watch then
			watch(name, vol * heard * catMul, channel, {
				bus = bus,
				group = r.group or "world",
				pitch = firstSpeed,
				cut = firstCut,
				assets = usedAssets,
				underwater = sub,
			})
		end
	end

	function Sfx.sources(name: string): ({ [number]: boolean }, number, number)
		local result: { [number]: boolean } = {}
		local length = 0
		for _, l in recipes[name].layers do
			for _, t in takes[l.s] do
				result[t[1]] = true
				length = math.max(length, (l.at or 0) + math.min(t[3], l.cut or math.huge) / (l.pitch or 1))
			end
		end
		return result, length, #recipes[name].layers
	end

	function Sfx.has(name: string): boolean
		return recipes[name] ~= nil
	end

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
	Sfx.preload = SoundKit.preload
	return Sfx
end

-- ---------------------------------------------------------------- long recordings that loop
local steps: { (number) -> () } = {}
local players: { AudioPlayer } = {}

local function color(parent: Instance, o: Loop): (AudioFilter, Instance)
	local tone = Instance.new("AudioFilter")
	tone.FilterType = Enum.AudioFilterType.Lowpass12dB
	tone.Q = 0.7
	tone.Frequency = o.low or 20000
	tone.Parent = parent
	local last: Instance = tone
	if o.high then
		local h = Instance.new("AudioFilter")
		h.FilterType = Enum.AudioFilterType.Highpass12dB
		h.Q = 0.7
		h.Frequency = o.high
		h.Parent = parent
		Desk.wire(tone, h)
		last = h
	end
	return tone, last
end

-- loop = { asset, from, to, overlap, level }
function SoundKit.stream(loop: Take, options: Loop?): Stream
	local o: Loop = options or {}
	local asset, from, to, over, trim = loop[1], loop[2], loop[3], loop[4], loop[5]
	local group: Group = o.group or "amb"
	local bus = o.bus or "Weather"
	local tone, last = color(store, o)
	local channel: Channel = o.on or "cabin"
	local out = Desk.wire(last, Desk.input(channel))
	local both: { AudioPlayer } = {}
	for i = 1, if over > 0 then 2 else 1 do
		local p = Instance.new("AudioPlayer")
		p.Name = "Loop" .. asset
		p.Asset = "rbxassetid://" .. asset
		p.Volume = 0
		p.Looping = over == 0
		p.Parent = store
		Desk.wire(p, tone)
		both[i] = p
		table.insert(players, p)
	end
	local start = o.from
	local turn = 1
	local mixing = 0 -- how far the end has gone over into the start again
	local v, aim, rate, speed = 0, 0, 2, 1
	local running, again = false, 0
	local set = { -1, -1 }
	-- Long takes still have a decoder seek after IsReady. Hold one silent,
	-- stationary cursor per bed. Arm the second only just before a join.
	local parked = { false, false }
	local function prepare(i: number, at: number?)
		local p = both[i]
		if parked[i] or not p.IsReady then
			return
		end
		p.Volume, set[i] = 0, 0
		p.TimePosition = at or (from + math.random() * math.max(math.min(to, p.TimeLength) - from - over - 4, 0))
		p.PlaybackSpeed = 0
		p:Play()
		parked[i] = true
	end
	local spot: Attachment? = nil
	local emitter: AudioEmitter? = nil
	local far = 0

	local function volume(i: number, k: number)
		local want = math.clamp(k * v * trim * gain(group, bus), 0, 10)
		if math.abs(want - set[i]) > 0.002 or (want == 0 and set[i] ~= 0) then
			set[i] = want
			both[i].Volume = want
		end
	end
	table.insert(steps, function(dt: number)
		if aim == 0 and v < 0.0015 then
			if running then
				running = false
				v, mixing = 0, 0
				for i, p in both do
					p:Stop()
					p.Volume = 0
					set[i], parked[i] = 0, false
				end
			end
			if not parked[turn] then
				prepare(turn, start)
			end
			return
		end
		v += (aim - v) * math.min(1, dt * rate)
		local p = both[turn]
		if not running then
			if not p.IsReady then
				return
			end
			prepare(turn, start)
			running, parked[turn] = true, false
			p.PlaybackSpeed = speed
			volume(turn, 1)
			return
		end
		if over > 0 then
			local other = 3 - turn
			local long = math.min(to, p.TimeLength)
			local rest = (long - p.TimePosition) / speed
			if mixing == 0 and rest < over / speed + 0.32 then
				prepare(other, from)
			end
			if mixing == 0 and rest < over / speed and parked[other] then
				parked[other] = false
				both[other].PlaybackSpeed = speed
				mixing = 0.0001
				again += 1
			end
			if mixing > 0 then
				-- Follow the mixer even if a render frame stalls.
				mixing = math.clamp(math.max(mixing + dt * speed / over, 1 - rest * speed / over), 0, 1)
				-- equal power, so that nothing dips in the middle
				volume(turn, math.cos(mixing * math.pi / 2))
				volume(other, math.sin(mixing * math.pi / 2))
				if mixing >= 1 then
					-- cos(pi/2) is not exactly zero. Clear the outgoing gain even
					-- when the remaining change is below the update threshold.
					volume(turn, 0)
					p:Stop()
					turn, mixing = other, 0
				end
				return
			end
		end
		volume(turn, 1)
	end)
	if over == 0 then
		both[1].Looped:Connect(function()
			again += 1
		end)
	end
	return {
		level = function(want: number, seconds: number?)
			aim = if want < 0.002 then 0 else want
			rate = 3 / math.max(seconds or 1.5, 0.05)
		end,
		pitch = function(k: number)
			if math.abs(k - speed) > 0.002 then
				speed = math.clamp(k, 0.1, 4)
				if running then
					both[turn].PlaybackSpeed = speed
					if mixing > 0 then
						both[3 - turn].PlaybackSpeed = speed
					end
				end
			end
		end,
		low = function(hz: number)
			local h = math.clamp(hz, 60, 20000)
			if math.abs(tone.Frequency - h) > h * 0.02 then
				tone.Frequency = h
			end
		end,
		to = function(where: Channel)
			if where ~= channel then
				channel = where
				if emitter then
					emitter.AudioInteractionGroup = Desk.group(channel)
				else
					out.TargetInstance = Desk.input(channel)
				end
			end
		end,
		move = function(at: Vector3?, reach: number?)
			if not at then
				return
			end
			local s = spot
			if not s then
				local a = Instance.new("Attachment")
				a.Parent = stage
				local e = Instance.new("AudioEmitter")
				e.AudioInteractionGroup = Desk.group(channel)
				e.Parent = a
				out.TargetInstance = e
				spot, emitter, s = a, e, a
			end
			if reach and reach ~= far then
				far = reach;
				(emitter :: AudioEmitter):SetDistanceAttenuation(curve(reach, Desk.underwater() > 0.35))
			end
			(s :: Attachment).WorldPosition = at
		end,
		now = function()
			return v, both[turn].TimePosition, running
		end,
		solo = function(target: Instance, level: number)
			local p = Instance.new("AudioPlayer")
			p.Asset = both[1].Asset
			p.Volume = math.min(10, level * trim)
			p.PlaybackRegion = NumberRange.new(from, to)
			p.TimePosition = from
			p.Parent = target
			local input, output = color(p, o)
			Desk.wire(p, input)
			Desk.wire(output, target)
			p:Play()
			return p
		end,
		probe = function(target: Instance, at: number)
			out.TargetInstance = target
			start = at
			if parked[turn] then
				both[turn]:Stop()
				parked[turn] = false
			end
			prepare(turn, at)
		end,
		loops = function()
			return again
		end,
	}
end

-- ---------------------------------------------------------------- once a frame
function SoundKit.step(dt: number)
	local t = os.clock()
	local want = 0
	for i = #requests, 1, -1 do
		local r = requests[i]
		if t >= r.expires then
			table.remove(requests, i)
		else
			want = math.max(want, r.amount)
		end
	end
	if math.abs(want - ducked) > 0.002 then
		-- down at once, back slowly
		ducked += (want - ducked) * math.min(1, dt * (if want > ducked then 22 else 1.8))
	end
	for i = #live, 1, -1 do
		local v = live[i]
		local age = t - v.born
		if age >= v.long then
			free(v)
		elseif age >= 0 then
			local k = 1
			if v.rise > 0 then
				k = math.min(age / v.rise, 1)
			end
			if v.fall > 0 then
				k = math.min(k, (v.long - age) / v.fall)
			end
			local now = math.clamp(v.level * gain(v.group, v.bus) * k, 0, 10)
			if math.abs(now - v.set) > 0.002 + v.set * 0.01 or (now == 0 and v.set ~= 0) then
				v.set = now
				v.player.Volume = now
			end
		end
	end
	for _, f in steps do
		f(dt)
	end
end

-- how many short sounds play now, and the most there ever were
function SoundKit.count(): (number, number)
	return #live, top
end

-- Solo bus for the Studio listening desk and the analyzer demo. No distance,
-- gameplay cooldowns, ducking, or changes to gameplay usage counters.
function SoundKit.sources(book: string, name: string): ({ [number]: boolean }, number, number)
	return books[book].sources(name)
end

function SoundKit.audition(book: string, name: string, level: number, tap: Instance, channel: Channel?)
	books[book].play(name, { vol = level, tap = tap, on = channel })
end

function SoundKit.stopSolo()
	for i = #live, 1, -1 do
		if live[i].bus == "Solo" then
			free(live[i])
		end
	end
end

local loading = false
function SoundKit.preload(seconds: number?)
	if loading then
		return
	end
	loading = true
	local start = os.clock()
	while os.clock() - start < (seconds or 20) do
		local missing = 0
		for _, list in ids do
			if not list[1].player.IsReady then
				missing += 1
			end
		end
		for _, p in players do
			if not p.IsReady then
				missing += 1
			end
		end
		if missing == 0 then
			break
		end
		task.wait(0.2)
	end
end

-- numbers of recordings that are not there
function SoundKit.missing(): { number }
	local out = {}
	for id, list in ids do
		if not list[1].player.IsReady then
			table.insert(out, id)
		end
	end
	for _, p in players do
		if not p.IsReady then
			table.insert(out, tonumber((string.gsub(p.Name, "%D", ""))) or 0)
		end
	end
	return out
end

return SoundKit
