--!strict
-- Plays the recordings listed in Sounds.luau. Every recording is levelled by its own measured loudness, started
-- where its sound starts, and preloaded. One that fails to load is left out; if a whole set fails, that layer is
-- silent.
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Facts = require(script.Parent.Parent.SoundFacts)
local Sounds = require(script.Parent.Parent.Sounds)

local Sfx = {}

export type Group = "ui" | "world" | "music" | "big" | "amb"
-- at: a part, attachment or world position. Leave it out for flat sound. power: 0 to 1, how hard it hits.
-- step: 0, 1, 2 climbs in pitch, for counting up. range: studs it carries.
export type PlayOpts = {
	at: (BasePart | Attachment | Vector3)?,
	pitch: number?,
	vol: number?,
	range: number?,
	power: number?,
	step: number?,
}

-- A layer with vol = 1 peaks at this loudness, whatever its recording was mixed at.
local LEVEL = 0.4
-- Lifting a very quiet recording further than this would lift its hiss as well.
local MOST = 5
local MAX_VOICES = 40

-- ---------------------------------------------------------------- groups
local levels: { [string]: number } = { ui = 0.7, world = 0.8, big = 1, amb = 1, music = 1 }
local ducked: { [string]: number } = {}
local groups: { [string]: SoundGroup } = {}
local function group(name: string): SoundGroup
	local g = groups[name]
	if not g then
		g = Instance.new("SoundGroup")
		g.Name = "Kit_" .. name
		g.Volume = levels[name] or 0.7
		-- the big moments and the valley follow the world volume
		g.Parent = if name == "big" or name == "amb" then group("world") else SoundService
		groups[name] = g
	end
	return g
end
for _, n in { "ui", "world", "music", "big", "amb" } do
	group(n)
end
do
	local c = Instance.new("CompressorSoundEffect")
	c.Threshold = -12
	c.Ratio = 4
	c.Attack = 0.01
	c.Release = 0.18
	c.GainMakeup = 0
	c.Parent = group("world")
end

function Sfx.setLevel(name: Group, v: number)
	levels[name] = v
	group(name).Volume = v * (ducked[name] or 1)
end
function Sfx.getLevel(name: Group): number
	return levels[name]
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
	to(1 - math.clamp(depth, 0, 1), 0.08)
	task.delay(time or 0.5, function()
		if id == duckId then
			to(1, back or 0.9)
		end
	end)
end

-- ---------------------------------------------------------------- loading
local dead: { [number]: boolean } = {}
-- The game's own code never waits for this; a cue asked for early just loads by itself.
local function preload()
	local list: { Instance } = {}
	local idOf: { [string]: number } = {}
	for _, ids in Sounds.Takes do
		for _, id in ids do
			local uri = "rbxassetid://" .. id
			if idOf[uri] then
				continue
			end
			idOf[uri] = id
			local s = Instance.new("Sound")
			s.SoundId = uri
			table.insert(list, s)
		end
	end
	local good, bad = 0, 0
	pcall(function()
		ContentProvider:PreloadAsync(list, function(uri: string, status: Enum.AssetFetchStatus)
			local id = idOf[uri]
			if id == nil then
				return
			end
			if status == Enum.AssetFetchStatus.Success then
				good += 1
			else
				bad += 1
				dead[id] = true
			end
		end)
	end)
	print(("[Sound] %d recordings loaded, %d failed"):format(good, bad))
end
task.spawn(preload)

local lastTake: { [string]: number } = {}
local function pick(take: string): number?
	local ids = Sounds.Takes[take]
	if ids == nil then
		return nil
	end
	local open = {}
	for _, id in ids do
		if not dead[id] and id ~= lastTake[take] then
			table.insert(open, id)
		end
	end
	local id = if #open > 0
		then open[math.random(#open)]
		elseif lastTake[take] and not dead[lastTake[take]] then lastTake[take]
		else nil
	if id then
		lastTake[take] = id
	end
	return id
end

local function gain(id: number): number
	local f = Facts[id]
	return if f then math.min(MOST, LEVEL / math.max(0.01, f[2])) else 1
end

-- ---------------------------------------------------------------- one-shots
local holder = Instance.new("Folder")
holder.Name = "KitSounds"
holder.Parent = SoundService

local voices = 0
local played: { [string]: number } = {}
local last: { [string]: number } = {}
local loudest: { [string]: number } = {}

local function sound(id: number, parent: Instance, g: Group): Sound
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. id
	s.SoundGroup = group(g)
	s.Parent = parent
	return s
end

local function fire(l: Sounds.Layer, parent: Instance, g: Group, pitch: number, vol: number, range: number?)
	if voices >= MAX_VOICES then
		return
	end
	local id = pick(l.take)
	if id == nil then
		return
	end
	local f = Facts[id] or { 0, LEVEL, 2 }
	local speed = math.clamp((l.pitch or 1) * pitch, 0.3, 3)
	local s = sound(id, parent, g)
	s.Volume = l.vol * vol * gain(id)
	s.PlaybackSpeed = speed
	s.TimePosition = f[1]
	if range then
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = math.max(14, range / 8)
		s.RollOffMaxDistance = range
	end
	voices += 1
	s:Play()
	local life = math.max(0.1, (f[3] - f[1]) / speed)
	if l.len and l.len < life then
		life = l.len + 0.12
		task.delay(l.len, function()
			TweenService:Create(s, TweenInfo.new(0.12), { Volume = 0 }):Play()
		end)
	end
	task.delay(life + 0.1, function()
		voices -= 1
		s:Destroy()
	end)
end

function Sfx.play(name: string, opts: PlayOpts?)
	local cue = Sounds.Cues[name]
	if not cue then
		warn("[Sound] nothing named " .. name)
		return
	end
	local now = os.clock()
	if now - (last[name] or 0) < (cue.gap or 0.03) then
		return
	end
	last[name] = now
	played[name] = (played[name] or 0) + 1
	local o: PlayOpts = opts or {}
	local g: Group = cue.group or (if o.at then "world" else "ui")
	if cue.duck then
		Sfx.duck(cue.duck, cue.duckTime)
	end
	local power = math.clamp(o.power or 1, 0, 1)
	local jitter = cue.jitter or 0
	local pitch = (o.pitch or 1) * (1 + (math.random() * 2 - 1) * jitter)
	if o.step then
		pitch *= 2 ^ (math.min(o.step, 10) / 12)
	end
	local vol = (o.vol or 1) * (0.45 + 0.55 * power)

	local parent: Instance = holder
	local spot: Attachment? = nil
	local wait = 0
	local at = o.at
	if at then
		local pos = if typeof(at) == "Vector3"
			then at
			elseif at:IsA("BasePart") then at.Position
			else (at :: Attachment).WorldPosition
		if typeof(at) == "Vector3" then
			local a = Instance.new("Attachment")
			a.WorldPosition = pos
			a.Parent = workspace.Terrain
			spot, parent = a, a
		else
			parent = at :: Instance
		end
		local cam = workspace.CurrentCamera
		if cue.far and cam then
			wait = math.min((cam.CFrame.Position - pos).Magnitude / 900, 0.6)
		end
	end
	local total = 0
	for _, l in cue.layers do
		if power < (l.min or 0) then
			continue
		end
		total += l.vol * vol
		local after = (l.at or 0) + wait
		if after > 0 then
			task.delay(after, function()
				if parent.Parent then
					fire(l, parent, g, pitch, vol, o.range)
				end
			end)
		else
			fire(l, parent, g, pitch, vol, o.range)
		end
	end
	loudest[name] = math.max(loudest[name] or 0, total * levels[if g == "big" or g == "amb" then "world" else g])
	if spot then
		local a = spot :: Attachment
		task.delay(9, function()
			a:Destroy()
		end)
	end
end

-- For the test drivers: what played and how often, what never did, and the loudest of them.
function Sfx.report(): (string, string, string)
	local a, b, c = {}, {}, {}
	for n in Sounds.Cues do
		if played[n] then
			table.insert(a, n .. "=" .. played[n])
			table.insert(c, n)
		else
			table.insert(b, n)
		end
	end
	table.sort(a)
	table.sort(b)
	table.sort(c, function(x, y)
		return loudest[x] > loudest[y]
	end)
	local top = {}
	for i = 1, math.min(5, #c) do
		table.insert(top, ("%s %.2f"):format(c[i], loudest[c[i]]))
	end
	return table.concat(a, " "), table.concat(b, " "), table.concat(top, ", ")
end

-- ---------------------------------------------------------------- sounds that keep going
export type Loop = {
	set: (vol: number?, pitch: number?, time: number?) -> (),
	stop: (fade: number?) -> (),
}
-- Starts silent; bring it up with set.
function Sfx.loop(take: string, g: Group): Loop
	local id = (Sounds.Takes[take] or {})[1] or 0
	local s = sound(id, holder, g)
	s.Looped = true
	s.Volume = 0
	s:Play()
	local k = gain(id)
	return {
		set = function(vol: number?, pitch: number?, time: number?)
			local goal: { [string]: any } = {}
			if vol then
				goal.Volume = vol * k
			end
			if pitch then
				goal.PlaybackSpeed = pitch
			end
			TweenService:Create(s, TweenInfo.new(time or 0.2), goal):Play()
		end,
		stop = function(fade: number?)
			TweenService:Create(s, TweenInfo.new(fade or 0.4), { Volume = 0 }):Play()
			task.delay((fade or 0.4) + 0.05, function()
				s:Destroy()
			end)
		end,
	}
end

return Sfx
