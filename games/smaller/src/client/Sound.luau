--!strict
-- All sounds: recordings from Roblox's own library (ProSoundEffects, music APMOfficial). Every number stands here once
-- and in docs/sounds.md. The smaller you are, the deeper and wider the world sounds.
--   Sound.play(name, { at = Vector3?, vol = 1?, pitch = 1? })
--   Sound.loop(name, at)  -> the Sound, to move and to turn up and down        Sound.music(name)
--   Sound.size(h)         once a frame, cheap
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sound = { ready = false }

-- { number, starts at, length, loudness }
type Take = { number }
local TAKES: { [string]: { Take } } = {
	wood = {
		{ 9114523345, 0, 0.3, 1.3 },
		{ 9114523358, 0, 0.3, 1.2 },
		{ 9114523629, 0, 0.3, 1.2 },
		{ 9114523161, 0, 0.3, 0.9 },
	},
	carpet = { { 9113315357, 0.55, 0.25, 2.4 }, { 9113315380, 0.4, 0.25, 3 }, { 9113314711, 0.52, 0.28, 3 } },
	tiles = { { 9113921754, 0, 0.3, 0.45 }, { 9113921903, 0, 0.3, 0.6 } },
	wool = { { 9119079222, 0, 0.5, 0.7 } },
	jump = { { 9113070119, 0, 0.5, 0.35 } },
	land = { { 9120880067, 0, 0.6, 0.8 }, { 9120880314, 0, 0.6, 0.8 } },
	take = { { 9114619221, 0, 1.2, 0.5 } },
	bulb = { { 9114618924, 0, 1.2, 0.55 } },
	drawers = { { 9114061142, 0, 2, 0.9 } },
	ruler = { { 9125495135, 0, 1.6, 0.8 } },
	wagon = { { 9120227404, 0, 1, 0.8 } },
	points = { { 9120089728, 0, 0.5, 1 } },
	biscuit = { { 9113734503, 0, 1.6, 0.8 } },
	cat = { { 9113984526, 0, 1.4, 1 } },
	whole = { { 9119447936, 0, 5, 0.6 } },
	bell = { { 9114826043, 0, 0.7, 0.4 }, { 9114826043, 1.4, 0.7, 0.4 } },
	growl = { { 9120039903, 0, 1.3, 0.7 } },
	leap = { { 9126229255, 0, 1, 0.8 } },
	caught = { { 9120041219, 0, 1.4, 0.7 } },
	flap = { { 9120851071, 0, 0.9, 0.5 } },
	whistle = { { 9120223157, 0, 1.2, 0.35 } },
	drink = { { 9113861348, 0, 1, 0.7 } },
	chime = { { 1842214068, 0, 5, 0.6 } },
	folk = { { 9112810987, 2, 3, 0.4 } },
	bump = { { 9113466745, 0, 0.8, 0.7 } },
	click = { { 9120089728, 0, 0.4, 0.6 } },
	-- interface and moments
	strike = { { 9120930385, 0, 1.6, 0.9 } },
	slide = { { 9113579530, 0, 1.5, 0.9 } },
	rush = { { 9114344079, 0, 4, 0.5 } },
	hinge = { { 9114493937, 0, 1.8, 0.7 } },
	gasp = { { 9116292530, 0, 1.4, 0.16 } },
	swell = { { 9043355561, 0, 4, 0.5 } },
	paper = { { 9118835414, 0, 0.6, 0.35 }, { 9118835637, 0, 0.6, 0.35 } },
	sheet = { { 9117231544, 0, 1.4, 0.5 } },
	touch = { { 9117214938, 0, 0.2, 0.25 } },
	cloth = { { 9113837941, 0, 0.5, 0.45 } },
	stitch = { { 9120200698, 0, 0.12, 0.12 } },
	stamp = { { 9120880067, 0, 0.5, 1.1 } },
	-- the house by itself (Hum.luau)
	tick = { { 9120089728, 0, 0.3, 0.5 } },
	creak = { { 9125563505, 0, 2, 0.5 }, { 9114493567, 0, 2.6, 0.5 }, { 9114493461, 0, 2, 0.5 } },
	paw = { { 9120880067, 0, 0.35, 0.7 }, { 9120880314, 0, 0.35, 0.7 } },
	breath = { { 9120033274, 0, 3.6, 0.5 }, { 9120037707, 0, 3, 0.5 } },
}
local LOOPS: { [string]: Take } = {
	fire = { 9112780193, 0.5, 60 },
	train = { 9120228355, 0.5, 70 },
	vacuum = { 9120361051, 0.35, 90 },
	purr = { 9116389698, 0.5, 40 },
	wind = { 9114057104, 0.4, 60 },
	tank = { 9112752575, 0.22, 46 },
}
local MUSIC: { [string]: Take } = {
	big = { 9038472426, 0.16 },
	small = { 1838853206, 0.2 },
	town = { 1838853276, 0.24 },
}

local world = Instance.new("SoundGroup")
world.Name = "World"
world.Parent = SoundService
local echo = Instance.new("ReverbSoundEffect")
echo.WetLevel, echo.DryLevel, echo.DecayTime = -30, 0, 0.8
echo.Parent = world
local tone = Instance.new("EqualizerSoundEffect")
tone.LowGain, tone.MidGain, tone.HighGain = 0, 0, 0
tone.Parent = world
local songs = Instance.new("SoundGroup")
songs.Name = "Songs"
songs.Parent = SoundService
local folder = Instance.new("Folder")
folder.Name = "Sounds"
folder.Parent = workspace

-- everything is fetched once at the start, so the first step is not silent
Sound.missing = {} :: { string }
task.spawn(function()
	local bank: { Instance } = {}
	local function want(id: number)
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. id
		table.insert(bank, s)
	end
	for _, takes in TAKES do
		for _, t in takes do
			want(t[1])
		end
	end
	for _, l in LOOPS do
		want(l[1])
	end
	for _, m in MUSIC do
		want(m[1])
	end
	pcall(function()
		ContentProvider:PreloadAsync(bank, function(id: string, status: Enum.AssetFetchStatus)
			if status ~= Enum.AssetFetchStatus.Success then
				table.insert(Sound.missing, id .. " " .. status.Name)
			end
		end)
	end)
	for _, s in bank do
		s.Parent = folder -- kept, so nothing is thrown out of the memory again
	end
	Sound.ready = true
end)

local deep = 1
local last = {} :: { [string]: number }
local loops: { [string]: Sound } = {}

local function holder(at: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.WorldPosition = at
	a.Parent = workspace.Terrain
	return a
end

function Sound.play(name: string, o: { at: Vector3?, vol: number?, pitch: number?, reach: number? }?)
	local takes = TAKES[name]
	if not takes then
		return
	end
	local now = os.clock()
	if now - (last[name] or 0) < 0.05 then
		return
	end
	last[name] = now
	local t = takes[math.random(#takes)]
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = "rbxassetid://" .. t[1]
	s.Volume = t[4] * ((o and o.vol) or 1)
	s.PlaybackSpeed = ((o and o.pitch) or 1) * (0.96 + math.random() * 0.08) * deep
	s.SoundGroup = world
	local at = o and o.at
	local a: Attachment? = nil
	if at then
		a = holder(at)
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = 14
		s.RollOffMaxDistance = (o and o.reach) or 160
		s.Parent = a
	else
		s.Parent = folder
	end
	s.TimePosition = t[2]
	s:Play()
	task.delay(t[3] / s.PlaybackSpeed, function()
		TweenService:Create(s, TweenInfo.new(0.12), { Volume = 0 }):Play()
		task.wait(0.15)
		s:Destroy()
		if a then
			a:Destroy()
		end
	end)
end

function Sound.loop(name: string, at: Vector3): Sound
	local was = loops[name]
	if was then
		return was
	end
	local l = LOOPS[name]
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = "rbxassetid://" .. l[1]
	s.Looped = true
	s.Volume = 0
	s:SetAttribute("Full", l[2])
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 10
	s.RollOffMaxDistance = l[3]
	s.SoundGroup = world
	s.Parent = holder(at)
	s:Play()
	loops[name] = s
	return s
end
-- moves a loop and sets how loud it is, 0..1
function Sound.tune(name: string, at: Vector3, loud: number, pitch: number?)
	local s = Sound.loop(name, at)
	local a = s.Parent :: Attachment
	a.WorldPosition = at
	local want = (s:GetAttribute("Full") :: number) * loud
	if math.abs(s.Volume - want) > 0.004 then
		s.Volume += (want - s.Volume) * 0.2
	end
	s.PlaybackSpeed = (pitch or 1) * deep
end

local song: Sound? = nil
local songName = ""
function Sound.music(name: string)
	if name == songName then
		return
	end
	songName = name
	local old = song
	if old then
		TweenService:Create(old, TweenInfo.new(2), { Volume = 0 }):Play()
		task.delay(2.1, function()
			old:Destroy()
		end)
	end
	local m = MUSIC[name]
	if not m then
		song = nil
		return
	end
	local s = Instance.new("Sound")
	s.Name = "Music"
	s.SoundId = "rbxassetid://" .. m[1]
	s.Looped = true
	s.Volume = 0
	s.SoundGroup = songs
	s.Parent = folder
	s:Play()
	TweenService:Create(s, TweenInfo.new(3), { Volume = m[2] }):Play()
	song = s
end

-- down = 0 as big as a person, 1 as small as a thumb
function Sound.size(down: number)
	local want = 1 - 0.24 * down
	if math.abs(want - deep) > 0.004 then
		deep = want
		echo.WetLevel = -30 + 20 * down
		echo.DecayTime = 0.8 + 2.4 * down
		tone.LowGain = 5 * down
		tone.HighGain = -3 * down
	end
end

return Sound
