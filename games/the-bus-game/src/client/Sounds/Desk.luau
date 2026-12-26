--!strict
--[[ Desk: the mixing desk. Everything you hear goes through one of five channels; a channel is a place, not a kind of sound.

  cabin   what sounds inside the bus            out    what sounds outside, on the ground and in the hall
  roof    what sounds on the roof (rain, steps) flat   on the screen: signs, tickets. Never muffled, no room
  music   the note bed

Things in the world: AudioPlayer -> AudioEmitter -> (the listener of its place) -> fader -> filter -> mix.
Things without a place: AudioPlayer -> the fader of its channel.
Three rooms (cabin, hall, underwater sub) get sends from every channel and give back their echo.

  Desk.input(channel)               where a wire of a sound without a place ends
  Desk.set(channel, level, cutoff)  how loud, and how many Hz get through the wall
  Desk.room(channel, cabin, hall, sub?)   how much of it echoes, 0 to 1
  Desk.setUnderwater(depth)         0 dry air to 1 fully submerged
  Desk.underwater()                 current submerged depth 0 to 1
  Desk.setSpace(space)              preset room & filter state ("dry" | "cabin" | "rain" | "underwater")
  Desk.wire(a, b), Desk.zone(position), Desk.meter(channel)  loudness right now, for tests ]]
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local SoundService = game:GetService("SoundService")

local Desk = {}

export type Channel = "cabin" | "out" | "roof" | "flat" | "music"
export type Space = "dry" | "cabin" | "rain" | "underwater"
type Strip = {
	fader: AudioFader,
	filter: AudioFilter,
	small: AudioFader,
	big: AudioFader,
	sub: AudioFader,
	listener: AudioListener?,
	meter: AudioAnalyzer?,
}

local TOP = 20000
local root = Instance.new("Folder")
root.Name = "SoundDesk"
root.Parent = SoundService
Desk.root = root

local function make(class: string, name: string): any
	local i = Instance.new(class :: any) :: Instance
	i.Name = name
	i.Parent = root
	return i
end

function Desk.wire(from: Instance, to: Instance): Wire
	local w = Instance.new("Wire")
	w.SourceInstance = from
	w.TargetInstance = to
	w.Parent = from
	return w
end

-- ---------------------------------------------------------------- the way out
local mix = make("AudioFader", "Mix") :: AudioFader
mix.Volume = 0.89
-- Ceiling at -3.0 dBFS keeps 4x-oversampled true peaks strictly below -1.0 dBTP even at max volume.
local limit = make("AudioLimiter", "Limit") :: AudioLimiter
limit.MaxLevel = -3.0
local speaker = make("AudioDeviceOutput", "Speaker") :: AudioDeviceOutput
-- soft on the ear: less of the sharp tones, and what jumps out of the rest is held back (never made louder again after it)
local soft = make("AudioEqualizer", "Soft") :: AudioEqualizer
soft.MidRange = NumberRange.new(300, 3200)
soft.HighGain, soft.MidGain, soft.LowGain = -6, -1.5, 0
local calm = make("AudioCompressor", "Calm") :: AudioCompressor
calm.Threshold, calm.Ratio, calm.Attack, calm.Release, calm.MakeupGain = -30, 3.5, 0.004, 0.18, 0
local gameFeed = make("AudioFader", "Game") :: AudioFader
Desk.wire(mix, gameFeed)
Desk.wire(gameFeed, soft)
Desk.wire(soft, calm)
Desk.wire(calm, limit)
Desk.wire(limit, speaker)

local function room(name: string, decay: number, late: number, bright: number, lowGain: number?): AudioFader
	local door = make("AudioFader", name .. "In") :: AudioFader
	local r = make("AudioReverb", name) :: AudioReverb
	r.DecayTime = decay
	r.LateDelayTime = late
	r.EarlyDelayTime = late * 0.5
	r.HighCutFrequency = bright
	r.DryLevel = -80
	r.WetLevel = 0
	r.LowShelfGain = lowGain or -8
	Desk.wire(door, r)
	Desk.wire(r, mix)
	return door
end
local small = room("Cabin", 0.45, 0.012, 4200, -8)
local big = room("Hall", 2.9, 0.045, 5200, -8)
local subRoom = room("Sub", 1.9, 0.032, 950, 4)

-- ---------------------------------------------------------------- the channels
local strips: { [string]: Strip } = {}
local ears: { AudioListener } = {}
for _, name in { "cabin", "out", "roof", "flat", "music" } do
	local fader = make("AudioFader", name) :: AudioFader
	local filter = make("AudioFilter", name .. "Wall") :: AudioFilter
	filter.FilterType = Enum.AudioFilterType.Lowpass12dB
	filter.Frequency = TOP
	filter.Q = 0.7
	filter.Bypass = true
	Desk.wire(fader, filter)
	Desk.wire(filter, mix)
	local function send(to: AudioFader): AudioFader
		local s = make("AudioFader", name .. "Send") :: AudioFader
		s.Volume = 0
		Desk.wire(filter, s)
		Desk.wire(s, to)
		return s
	end
	local strip: Strip = { fader = fader, filter = filter, small = send(small), big = send(big), sub = send(subRoom) }
	if name ~= "flat" and name ~= "music" then
		local l = Instance.new("AudioListener")
		l.Name = "Ear_" .. name
		l.AudioInteractionGroup = "ngo_" .. name
		Desk.wire(l, fader)
		strip.listener = l
		table.insert(ears, l)
	end
	strips[name] = strip
end

local function follow()
	local cam = workspace.CurrentCamera
	if cam then
		for _, l in ears do
			l.Parent = cam
		end
	end
end
follow()
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(follow)

-- ---------------------------------------------------------------- moving the faders
local function near(a: number, b: number): boolean
	return math.abs(a - b) < 0.004
end

local submerged = 0
function Desk.setUnderwater(depth: number)
	submerged = math.clamp(depth, 0, 1)
end
function Desk.underwater(): number
	return submerged
end

function Desk.input(name: Channel): AudioFader
	return strips[name].fader
end
function Desk.group(name: Channel): string
	return "ngo_" .. name
end

function Desk.set(name: Channel, level: number, cutoff: number?)
	local s = strips[name]
	if not near(s.fader.Volume, level) then
		s.fader.Volume = level
	end
	local hz = math.clamp(cutoff or TOP, 60, TOP)
	if math.abs(s.filter.Frequency - hz) > hz * 0.02 then
		s.filter.Frequency = hz
		s.filter.Bypass = hz > 18000
	end
end

function Desk.room(name: Channel, cabin: number, hall: number, sub: number?)
	local s = strips[name]
	if not near(s.small.Volume, cabin) then
		s.small.Volume = cabin
	end
	if not near(s.big.Volume, hall) then
		s.big.Volume = hall
	end
	local subLevel = sub or 0
	if not near(s.sub.Volume, subLevel) then
		s.sub.Volume = subLevel
	end
end

function Desk.setSpace(space: Space)
	if space == "underwater" then
		Desk.setUnderwater(1)
		Desk.set("cabin", 0.92, 820)
		Desk.set("out", 0.55, 380)
		Desk.set("roof", 0.65, 420)
		Desk.set("flat", 1, 14000)
		Desk.room("cabin", 0.06, 0, 0.38)
		Desk.room("out", 0, 0, 0.65)
		Desk.room("roof", 0, 0, 0.55)
	elseif space == "rain" then
		Desk.setUnderwater(0)
		Desk.set("cabin", 0.42, 780)
		Desk.set("out", 1, TOP)
		Desk.set("roof", 0.92, TOP)
		Desk.set("flat", 1, TOP)
		Desk.room("cabin", 0.08, 0.08, 0)
		Desk.room("out", 0, 0.14, 0)
		Desk.room("roof", 0, 0.1, 0)
	elseif space == "cabin" then
		Desk.setUnderwater(0)
		Desk.set("cabin", 1, TOP)
		Desk.set("out", 0.42, 700)
		Desk.set("roof", 0.8, 1500)
		Desk.set("flat", 1, TOP)
		Desk.room("cabin", 0.18, 0.05, 0)
		Desk.room("out", 0, 0.04, 0)
		Desk.room("roof", 0, 0.04, 0)
	else
		Desk.setUnderwater(0)
		Desk.set("cabin", 1, TOP)
		Desk.set("out", 1, TOP)
		Desk.set("roof", 1, TOP)
		Desk.set("flat", 1, TOP)
		Desk.room("cabin", 0, 0, 0)
		Desk.room("out", 0, 0, 0)
		Desk.room("roof", 0, 0, 0)
	end
end

local monitor: AudioFader? = nil
local monitorLevel = 1
local release: Tween? = nil
function Desk.fadeSolo()
	if monitor then
		local tween = game:GetService("TweenService")
			:Create(monitor, TweenInfo.new(0.045, Enum.EasingStyle.Linear), { Volume = 0 })
		release = tween
		tween:Play()
	end
end
function Desk.isSolo(): boolean
	return gameFeed.Volume == 0
end
function Desk.solo(on: boolean, level: number?): AudioFader
	if release then
		release:Cancel()
		release = nil
	end
	if not monitor then
		local f = make("AudioFader", "Audition") :: AudioFader
		Desk.wire(f, soft)
		monitor = f
	end
	monitorLevel = level or 1
	local fader = monitor :: AudioFader
	fader.Volume = mix.Volume * 0.75 * monitorLevel
	gameFeed.Volume = if on then 0 else 1
	return fader
end

-- Audition a cue through a real Desk channel (filter + reverb) using a dedicated space tap.
local spaceMonitor: {
	[string]: { tap: AudioFader, filter: AudioFilter, small: AudioFader, big: AudioFader, sub: AudioFader },
} =
	{}
function Desk.spaceTap(channel: Channel, level: number?): AudioFader
	local s = strips[channel]
	local entry = spaceMonitor[channel]
	if not entry then
		local tap = make("AudioFader", "SpaceTap_" .. channel) :: AudioFader
		local copyFilter = make("AudioFilter", "SpaceFilter_" .. channel) :: AudioFilter
		copyFilter.FilterType = Enum.AudioFilterType.Lowpass12dB
		copyFilter.Q = 0.7
		Desk.wire(tap, copyFilter)
		Desk.wire(copyFilter, soft)
		local function sendCopy(target: AudioFader, tag: string): AudioFader
			local f = make("AudioFader", "SpaceSend_" .. channel .. "_" .. tag) :: AudioFader
			Desk.wire(copyFilter, f)
			Desk.wire(f, target)
			return f
		end
		entry = {
			tap = tap,
			filter = copyFilter,
			small = sendCopy(small, "cabin"),
			big = sendCopy(big, "hall"),
			sub = sendCopy(subRoom, "sub"),
		}
		spaceMonitor[channel] = entry
	end
	entry.filter.Frequency = s.filter.Frequency
	entry.filter.Bypass = s.filter.Bypass
	entry.small.Volume = s.small.Volume
	entry.big.Volume = s.big.Volume
	entry.sub.Volume = s.sub.Volume
	entry.tap.Volume = mix.Volume * 0.75 * (level or 1) * math.max(s.fader.Volume, 0.35)
	return entry.tap
end

function Desk.level(volume: number)
	mix.Volume = volume
	if monitor then
		monitor.Volume = volume * 0.75 * monitorLevel
	end
end

-- which place a spot belongs to. The bus always stands at the origin
function Desk.zone(p: Vector3): Channel
	if math.abs(p.X) < BusPlan.WIDTH / 2 and math.abs(p.Z) < BusPlan.LENGTH / 2 then
		if p.Y > 11 then
			return if p.Y < 24 then "roof" else "out"
		elseif p.Y > -0.6 then
			return "cabin"
		end
	end
	return "out"
end

-- ---------------------------------------------------------------- for tests
local meters: { [string]: AudioAnalyzer } = {}
function Desk.meter(name: string): AudioAnalyzer
	local m = meters[name]
	if not m then
		m = make("AudioAnalyzer", "Meter_" .. name)
		m.SpectrumEnabled = false
		Desk.wire(if name == "mix" then limit else strips[name].filter, m)
		meters[name] = m
	end
	return m
end

return Desk
