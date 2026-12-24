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
	lastQuiet: number,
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
		lastQuiet = 0,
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
	if s.first < 0 then
		if peak > 0.0001 then
			s.first = age
		else
			s.lastQuiet = age
		end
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

local retest: { Reel.Cue } = {}
local function measure(batch: { Reel.Cue }, duration: number, repeatTest: boolean?)
	local active: { Sample } = {}
	for _, cue in batch do
		table.insert(active, open(cue))
	end
	-- The test seeks near the join instead of the random position already
	-- prepared in the game. Allow the same silent standby before dispatch.
	if batch[1].bed then
		task.wait(0.32)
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
	for i, s in active do
		local turns = 0
		if s.bed then
			s.bed.level(0, 0.04)
			turns = s.bed.loops()
		end
		if not repeatTest and (s.first < 0 or s.first > 0.05 or s.bin == 0) then
			-- Bracket the first signal. A stalled Heartbeat can straddle the
			-- target without observing a single silent sample after it.
			print(string.format("ONSET_WINDOW %s %.1f %.1f", s.name, s.lastQuiet * 1000, s.first * 1000))
			table.insert(retest, batch[i])
		end
		print(
			string.format(
				"%s %s %.6f %.6f %.1f %d %d %.6f %.7f %d",
				if repeatTest then "RECHECK" else "METER",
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
	-- Let both halves of any bed stop before the next measurement.
	Kit.step(0.08)
	Kit.step(1 / 60)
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
	-- Sort by longest possible take. Never let two simultaneous cues fight over
	-- an AudioPlayer or exceed the live voice budget. Let every tail finish.
	type Entry = { cue: Reel.Cue, assets: { [number]: boolean }, length: number, voices: number }
	type Batch = { cues: { Reel.Cue }, used: { [number]: boolean }, length: number, voices: number }
	local entries: { Entry } = {}
	local beds: { Reel.Cue } = {}
	-- SHOW=_fox bash scripts/demo.sh Sounds 90 measures only the names with that in them (more with commas)
	local only = workspace:GetAttribute("FolkShow")
	for _, cue in Reel.list do
		if type(only) == "string" then
			local wanted = false
			for _, name in string.split(only, ",") do
				wanted = wanted or string.find(cue.name, name, 1, true) ~= nil
			end
			if not wanted then
				continue
			end
		end
		if cue.bed then
			table.insert(beds, cue)
			if #beds == 5 then
				measure(beds, 5.8)
				beds = {}
			end
		else
			local assets, length, voices = Kit.sources(cue.book, cue.key)
			table.insert(entries, { cue = cue, assets = assets, length = length, voices = voices })
		end
	end
	if #beds > 0 then
		measure(beds, 5.8)
	end
	table.sort(entries, function(a: Entry, b: Entry)
		return a.length > b.length
	end)
	local batches: { Batch } = {}
	for _, entry in entries do
		local index = #batches + 1
		for j, batch in batches do
			if #batch.cues >= 5 or batch.voices + entry.voices > Kit.MOST then
				continue
			end
			local free = true
			for id in entry.assets do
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
		local batch: Batch = batches[index] or { cues = {}, used = {}, length = entry.length, voices = 0 }
		table.insert(batch.cues, entry.cue)
		batch.voices += entry.voices
		for id in entry.assets do
			batch.used[id] = true
		end
		batches[index] = batch
	end
	for _, batch in batches do
		measure(batch.cues, math.max(0.48, batch.length + 0.13))
	end
	-- Keep every first reading. Separately record one warm, isolated onset for
	-- outliers, including any which still miss the target.
	for _, cue in retest do
		measure({ cue }, 0.6, true)
	end
	print("DEMO metered", #Reel.list)
end

return Demo
