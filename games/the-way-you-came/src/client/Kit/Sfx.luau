--!strict
--[[ Sfx: plays short cuts out of real recordings. It knows nothing about this game; Sound.luau holds the lists.

A take is { asset, start, length, trim }: which file, which part of it, and the factor that makes all takes equally loud.
A recipe is one thing you hear: one or more layers, each picking a random take of a group (never the same twice in a row).
Every file keeps its own loaded Sound, so a hit starts at once. Files that did not load are skipped; if none of a group
loaded, that layer is silent.

  Sfx.setup(takes, recipes)
  Sfx.play(name, { at: Vector3?, vol: number?, walls: number?, pitch: number? })
  Sfx.stream(asset, group, trim) -> Stream { sound, eq, level(v, seconds), dull(low, mid, high), move(position, reach) }   loops
  Sfx.preload(seconds?)       loads everything; returns when done or after the time (default 20 s)
  Sfx.setLevel(group, level)  groups: step, world, big, ui, music, amb
  Sfx.duck(amount, seconds)   music, amb and step step back (0 to 1), then return
  Sfx.room(wet)               0 = outside, 1 = the wooden house
  Sfx.pause(on)               freezes everything but ui
  Sfx.report()                "name=times ..." of what was played, and what never was (lab/probe.luau reads this)
]]
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sfx = {}

export type Take = { number }
export type Group = "step" | "world" | "big" | "ui" | "music" | "amb"
export type Layer = {
	s: string, -- group of takes
	vol: number?,
	at: number?, -- seconds after the first layer
	pitch: number?,
	dull: number?, -- dB off the top
	chance: number?, -- 0 to 1
	cut: number?, -- stop after this many seconds
}
export type Recipe = {
	layers: { Layer },
	group: Group?, -- default world
	gap: number?, -- not again within this many seconds
	jitter: number?, -- random pitch, 0.05 = 5% up or down
	reach: number?, -- studs until it is silent (default 60)
	duck: number?,
	duckFor: number?,
}
export type Options = { at: Vector3?, vol: number?, walls: number?, pitch: number? }
type Voice = {
	sound: Sound,
	spot: Attachment,
	eq: EqualizerSoundEffect?,
	busy: number, -- number of the play it belongs to, 0 = free
	loud: number,
	group: Group,
}
export type Stream = {
	sound: Sound,
	eq: EqualizerSoundEffect,
	level: (number, number?) -> (),
	dull: (number, number, number) -> (),
	move: (Vector3?, number?) -> (),
}

local MOST = 26 -- voices at once
local FAR = 4000 -- how loud a thing is, is worked out here; the engine only places it left and right
local FADE = 0.05

local takes: { [string]: { Take } } = {}
local recipes: { [string]: Recipe } = {}
local voices: { [number]: { Voice } } = {}
local live: { Voice } = {}
local last: { [string]: number } = {}
local lastPlay: { [string]: number } = {}
local lastLoud: { [string]: number } = {}
local played: { [string]: number } = {}
local serial = 0
local paused = false

local stage = Instance.new("Part")
stage.Name = "SoundStage"
stage.Anchored = true
stage.CanCollide = false
stage.CanQuery = false
stage.CanTouch = false
stage.Transparency = 1
stage.Size = Vector3.one * 0.1
stage.Parent = workspace

-- ---------------------------------------------------------------- groups, ducking, room
local levels: { [Group]: number } = { step = 1, world = 1, big = 1, ui = 1, music = 1, amb = 1 }
local yields: { [Group]: number } = { step = 0.6, world = 0, big = 0, ui = 0, music = 1, amb = 1 }
local groups: { [Group]: SoundGroup } = {}
local verbs: { ReverbSoundEffect } = {}
for name in levels do
	local g = Instance.new("SoundGroup")
	g.Name = "Sfx_" .. name
	g.Parent = SoundService
	groups[name] = g
	if name ~= "ui" and name ~= "music" then
		local v = Instance.new("ReverbSoundEffect")
		v.DecayTime = 1.1
		v.Density = 0.9
		v.Diffusion = 0.8
		v.DryLevel = 0
		v.WetLevel = -80
		v.Enabled = false
		v.Parent = g
		table.insert(verbs, v)
	end
end

local duckTo, duckTill, ducked = 0, 0, 0
local function apply()
	for name, g in groups do
		g.Volume = levels[name] * (1 - ducked * yields[name])
	end
end
apply()

function Sfx.setLevel(group: Group, level: number)
	levels[group] = level
	apply()
end

function Sfx.duck(amount: number, seconds: number)
	duckTo = math.max(if os.clock() < duckTill then duckTo else 0, amount)
	duckTill = math.max(duckTill, os.clock() + seconds)
end

function Sfx.room(wet: number)
	for _, v in verbs do
		v.Enabled = wet > 0.01
		v.WetLevel = if wet > 0.01 then -26 + 12 * wet else -80
	end
end

RunService.Heartbeat:Connect(function(dt)
	local want = if os.clock() < duckTill then duckTo else 0
	if math.abs(want - ducked) > 0.002 then
		-- down at once, back slowly
		ducked += (want - ducked) * math.min(1, dt * (if want > ducked then 22 else 1.6))
		apply()
	end
end)

-- ---------------------------------------------------------------- voices
local function voice(asset: number): Voice
	local spot = Instance.new("Attachment")
	spot.Parent = stage
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. asset
	s.RollOffMode = Enum.RollOffMode.Linear
	s.RollOffMinDistance = FAR
	s.RollOffMaxDistance = FAR * 2
	s.PlaybackRegionsEnabled = true
	s.Parent = spot
	local v: Voice = { sound = s, spot = spot, busy = 0, loud = 0, group = "world" }
	local list = voices[asset] or {}
	table.insert(list, v)
	voices[asset] = list
	return v
end

local function free(v: Voice)
	v.busy = 0
	v.sound:Stop()
	local i = table.find(live, v)
	if i then
		table.remove(live, i)
	end
end

local function idle(asset: number): Voice?
	local list = voices[asset]
	if not list or not list[1] or not list[1].sound.IsLoaded then
		return nil
	end
	for _, v in list do
		if v.busy == 0 then
			return v
		end
	end
	return if #list < 3 then voice(asset) else nil
end

-- a random take that is loaded and not the last one
local function choose(group: string): (Take?, Voice?)
	local list = takes[group]
	if not list then
		return nil, nil
	end
	local start = math.random(#list)
	for step = 0, #list - 1 do
		local i = (start + step - 1) % #list + 1
		if i ~= last[group] or #list == 1 then
			local v = idle(list[i][1])
			if v then
				last[group] = i
				return list[i], v
			end
		end
	end
	return nil, nil
end

local function shape(v: Voice, low: number, mid: number, high: number)
	if low == 0 and mid == 0 and high == 0 and not v.eq then
		return
	end
	local eq: EqualizerSoundEffect = v.eq or Instance.new("EqualizerSoundEffect")
	if not v.eq then
		eq.Parent = v.sound
		v.eq = eq
	end
	eq.LowGain, eq.MidGain, eq.HighGain = low, mid, high
	eq.Enabled = low ~= 0 or mid ~= 0 or high ~= 0
end

local function layer(l: Layer, group: Group, o: Options, loud: number, pitch: number)
	if paused and group ~= "ui" then
		return
	end
	local vol = loud * (l.vol or 1)
	if vol < 0.01 then
		return
	end
	if #live >= MOST then
		-- the quietest gives way
		local quiet = live[1]
		for _, v in live do
			if v.loud < quiet.loud then
				quiet = v
			end
		end
		if quiet.loud >= vol then
			return
		end
		free(quiet)
	end
	local take, v = choose(l.s)
	if not take or not v then
		return
	end
	serial += 1
	local mine = serial
	v.busy, v.loud, v.group = mine, vol, group
	table.insert(live, v)
	local s = v.sound
	local where = o.at
	if where then
		-- very close the direction flips about: keep it a few studs out
		local ear = workspace.CurrentCamera.CFrame.Position
		local d = where - ear
		if d.Magnitude < 4 then
			where = ear + (if d.Magnitude > 0.1 then d.Unit else Vector3.new(0, -1, 0)) * 4
		end
		s.Parent = v.spot
		v.spot.WorldPosition = where :: Vector3
	else
		s.Parent = SoundService
	end
	s.SoundGroup = groups[group]
	local walls = math.min(o.walls or 0, 4)
	shape(v, 0, -3.5 * walls, math.max(-(l.dull or 0) - 10 * walls, -60))
	local speed = pitch * (l.pitch or 1)
	local len = math.min(take[3], l.cut or math.huge)
	s.PlaybackSpeed = speed
	s.PlaybackRegion = NumberRange.new(take[2], take[2] + len + FADE)
	s.TimePosition = take[2]
	s.Volume = vol * take[4]
	s:Play()
	task.delay(math.max(len / speed - FADE, 0.02), function()
		if v.busy == mine then
			TweenService:Create(s, TweenInfo.new(FADE), { Volume = 0 }):Play()
			task.wait(FADE + 0.02)
			if v.busy == mine then
				free(v)
			end
		end
	end)
end

function Sfx.setup(allTakes: { [string]: { Take } }, allRecipes: { [string]: Recipe })
	takes, recipes = allTakes, allRecipes
	for _, list in takes do
		for _, t in list do
			if not voices[t[1]] then
				voice(t[1])
			end
		end
	end
end

function Sfx.play(name: string, options: Options?)
	local r = recipes[name]
	if not r then
		warn("[Sfx] no sound called " .. name)
		return
	end
	local group: Group = r.group or "world"
	if paused and group ~= "ui" then
		return
	end
	local o: Options = options or {}
	local loud = o.vol or 1
	if o.at then
		local d = (o.at - workspace.CurrentCamera.CFrame.Position).Magnitude * (1 + 0.45 * (o.walls or 0))
		loud *= math.clamp(1 - math.max(d - 3, 0) / (r.reach or 60), 0, 1) ^ 1.4
	end
	if loud < 0.02 then
		return
	end
	-- too soon after the same sound, unless this one is clearly closer (eight dolls step at once)
	local t = os.clock()
	if t - (lastPlay[name] or -9) < (r.gap or 0.03) and loud < (lastLoud[name] or 0) * 1.25 then
		return
	end
	lastPlay[name], lastLoud[name] = t, loud
	played[name] = (played[name] or 0) + 1
	if r.duck then
		Sfx.duck(r.duck * math.min(loud, 1), r.duckFor or 0.6)
	end
	local j = r.jitter or 0
	local pitch = (o.pitch or 1) * (1 + (math.random() * 2 - 1) * j)
	for _, l in r.layers do
		if not l.chance or math.random() < l.chance then
			if l.at and l.at > 0 then
				task.delay(l.at, layer, l, group, o, loud, pitch)
			else
				layer(l, group, o, loud, pitch)
			end
		end
	end
end

-- ---------------------------------------------------------------- long recordings that loop
local streams: { Stream } = {}
function Sfx.stream(asset: number, group: Group, trim: number): Stream
	local spot = Instance.new("Attachment")
	spot.Parent = stage
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. asset
	s.Looped = true
	s.Volume = 0
	s.RollOffMode = Enum.RollOffMode.Linear
	s.SoundGroup = groups[group]
	s.Parent = SoundService
	local eq = Instance.new("EqualizerSoundEffect")
	eq.LowGain, eq.MidGain, eq.HighGain = 0, 0, 0
	eq.Parent = s
	local aim = 0
	local running: Tween?
	local stream: Stream = {
		sound = s,
		eq = eq,
		level = function(v: number, seconds: number?)
			local want = v * trim
			if math.abs(want - aim) < 0.001 then
				return
			end
			aim = want
			if want > 0 and not s.IsPlaying and not paused then
				s:Resume()
			end
			if running then
				running:Cancel()
			end
			local tw = TweenService:Create(
				s,
				TweenInfo.new(seconds or 1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
				{ Volume = want }
			)
			running = tw
			tw.Completed:Connect(function(state)
				if state == Enum.PlaybackState.Completed and aim == 0 then
					s:Pause()
				end
			end)
			tw:Play()
		end,
		dull = function(low: number, mid: number, high: number)
			eq.LowGain, eq.MidGain, eq.HighGain = low, mid, high
		end,
		move = function(at: Vector3?, reach: number?)
			if at then
				spot.WorldPosition = at
				s.RollOffMinDistance = 5
				s.RollOffMaxDistance = reach or 60
				if s.Parent ~= spot then
					s.Parent = spot
				end
			elseif s.Parent ~= SoundService then
				s.Parent = SoundService
			end
		end,
	}
	table.insert(streams, stream)
	return stream
end

function Sfx.pause(on: boolean)
	if on == paused then
		return
	end
	paused = on
	for _, v in table.clone(live) do
		if v.group ~= "ui" then
			free(v)
		end
	end
	for _, st in streams do
		if on then
			st.sound:Pause()
		elseif st.sound.Volume > 0.001 then
			st.sound:Resume()
		end
	end
end

local ready = false
function Sfx.preload(seconds: number?)
	if ready then
		return
	end
	ready = true
	local list: { Instance } = {}
	for _, vs in voices do
		table.insert(list, vs[1].sound)
	end
	for _, st in streams do
		table.insert(list, st.sound)
	end
	local done = false
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
		done = true
	end)
	local t = os.clock()
	while not done and os.clock() - t < (seconds or 20) do
		task.wait(0.1)
	end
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

return Sfx
