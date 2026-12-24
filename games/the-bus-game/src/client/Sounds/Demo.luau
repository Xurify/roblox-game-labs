--!strict
-- bash scripts/demo.sh Sounds 360. One isolated analyzer per cue. The short sounds
-- use their actual players, filters and envelopes, upstream of distance and room effects.
local RunService = game:GetService("RunService")
-- The demo branch exits before Main connects its normal drive receiver.
local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 10) :: Folder
local drive = remotes:WaitForChild("Drive", 10) :: UnreliableRemoteEvent
drive.OnClientEvent:Connect(function() end)
local Sound = require(script.Parent.Parent.Sound)
local Kit = require(script.Parent.Parent.SoundKit)
local Library = require(script.Parent.Library)
local Reel = require(script.Parent.Reel)
local Demo = {}

type Sample = {
	name: string,
	meter: AudioAnalyzer,
	start: number,
	first: number,
	peak: number,
	rms: number,
	spectralPeak: number,
	bin: number,
	bins: number,
	minimum: number,
	bed: Kit.Stream?,
}

local function open(cue: Reel.Cue): Sample
	local meter = Instance.new("AudioAnalyzer")
	meter.SpectrumEnabled = true
	meter.WindowSize = Enum.AudioWindowSize.Small
	meter.Parent = script
	local sample: Sample = {
		name = cue.name,
		meter = meter,
		start = os.clock(),
		first = -1,
		peak = 0,
		rms = 0,
		spectralPeak = 0,
		bin = 0,
		bins = 0,
		minimum = 1,
	}
	if cue.bed then
		local take = Library.LOOPS[cue.name]
		local bed = Sound.trip.beds[cue.name]
		sample.bed = bed
		bed.probe(meter, take[3] - take[4] - 0.65)
	end
	return sample
end

local function sampleLevel(s: Sample)
	local m = s.meter
	local peak, rms = m.PeakLevel, m.RmsLevel
	local age = os.clock() - s.start
	if peak > 0.0001 and s.first < 0 then
		s.first = age
	end
	s.peak = math.max(s.peak, peak)
	if age > 0.35 then
		s.minimum = math.min(s.minimum, rms)
	end
	if rms > s.rms or (s.bin == 0 and peak > 0) then
		s.rms = math.max(s.rms, rms)
		local spectrum = m:GetSpectrum()
		s.bins = math.max(s.bins, #spectrum)
		for i, amplitude in spectrum do
			if amplitude > s.spectralPeak then
				s.spectralPeak, s.bin = amplitude, i
			end
		end
	end
end

local function measure(batch: { Reel.Cue }, duration: number)
	local active: { Sample } = {}
	for _, cue in batch do
		table.insert(active, open(cue))
	end
	RunService.Heartbeat:Wait()
	for i, s in active do
		local cue = batch[i]
		s.start = os.clock()
		if s.bed then
			s.bed.level(cue.level, 0.08)
		else
			Reel.play(cue, s.meter)
		end
	end
	Kit.step(1 / 60)
	local since = os.clock()
	repeat
		Kit.step(RunService.Heartbeat:Wait())
		for _, s in active do
			sampleLevel(s)
		end
	until os.clock() - since >= duration
	Kit.stopSolo()
	for _, s in active do
		local turns = 0
		if s.bed then
			s.bed.level(0, 0.04)
			turns = s.bed.loops()
		end
		print(
			string.format(
				"METER %s %.6f %.6f %.1f %d %d %.6f %.7f %d",
				s.name,
				s.rms,
				s.peak,
				s.first * 1000,
				s.bin,
				s.bins,
				s.spectralPeak,
				s.minimum,
				turns
			)
		)
		s.meter:Destroy()
	end
	table.clear(batch)
end

function Demo.play(kit: any)
	local gui = Instance.new("ScreenGui")
	gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local panel = Instance.new("ScrollingFrame")
	panel.Size = UDim2.fromOffset(1, 1)
	panel.Parent = gui
	require(script.Parent.Listen).show(gui, panel)
	task.wait(0.25)
	kit.shot("sound-list")
	gui:Destroy()
	-- Preload runs independently in Sound. Bound startup even when the network is unavailable.
	local began = os.clock()
	while #Kit.missing() > 0 and os.clock() - began < 20 do
		task.wait(0.1)
	end
	local missing = Kit.missing()
	print("DEMO loaded", #Reel.list, "missing", #missing, table.concat(missing, ","))
	local shorts, beds = {}, {}
	for _, cue in Reel.list do
		table.insert(if cue.bed then beds else shorts, cue)
	end
	measure(beds, 5.8)
	-- A batch must never share a player, even when a random take changes.
	local batches: { { cues: { Reel.Cue }, used: { [number]: boolean } } } = {}
	for _, cue in shorts do
		local assets = Kit.sources(cue.book, cue.key)
		local index = #batches + 1
		for j, batch in batches do
			if #batch.cues == 5 then
				continue
			end
			local free = true
			for id in assets do
				if batch.used[id] then
					free = false
					break
				end
			end
			if free then
				index = j
				break
			end
		end
		local batch = batches[index] or { cues = {}, used = {} }
		table.insert(batch.cues, cue)
		for id in assets do
			batch.used[id] = true
		end
		batches[index] = batch
	end
	for _, batch in batches do
		measure(batch.cues, 1.45)
	end
	print("DEMO metered", #Reel.list)
end

return Demo
