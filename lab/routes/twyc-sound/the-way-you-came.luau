-- Plays every sound of The Way You Came once and logs what really came out: which files loaded, whether each sound
-- starts, how long until it is heard, whether the cut ends in time, and whether music, pulse, pause and ducking work.
-- python lab/playtest.py the-way-you-came --routes lab/routes/twyc-sound --seconds 170 --out lab/out/twyc-sound
return function(Lab)
	local SoundService = game:GetService("SoundService")
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Sound = require(client:WaitForChild("Sound", 20))
	Lab.wait(2)
	local stage = workspace:WaitForChild("SoundStage", 10)
	local function all()
		local out = {}
		for _, root in { stage, SoundService } do
			for _, d in root:GetDescendants() do
				if d:IsA("Sound") then table.insert(out, d) end
			end
		end
		return out
	end
	local t = os.clock()
	local missing = {}
	repeat
		missing = {}
		for _, s in all() do if not s.IsLoaded then table.insert(missing, s.SoundId) end end
		Lab.wait(0.25)
	until #missing == 0 or os.clock() - t > 25
	Lab.log("SND files", #all(), "not loaded", #missing, "after", string.format("%.1f", Lab.time()), table.concat(missing, " ", 1, math.min(#missing, 8)))
	for _, s in all() do
		if s.Looped then Lab.log("SND loop", s.SoundId, "len", string.format("%.1f", s.TimeLength), "playing", s.IsPlaying, "vol", string.format("%.3f", s.Volume), "loudness", math.floor(s.PlaybackLoudness)) end
	end
	-- the game sets these every frame; hold it off while they are tested
	local music, near, place = Sound.music, Sound.near, Sound.place
	Sound.music = function() end
	Sound.near = function() end
	Sound.place = function() end
	place("off") music(nil, 0.2)
	Lab.wait(1.2)
	local cam = workspace.CurrentCamera
	for _, name in Sound.names do
		for try = 1, 2 do
			local before = {}
			for _, s in all() do if s.IsPlaying then before[s] = true end end
			if try == 1 then Sound.play(name) else Sound.at(name, cam.CFrame.Position + cam.CFrame.LookVector * 8, 1, 1) end
			local t0, heard, best, n, seen = os.clock(), nil, 0, 0, {}
			while os.clock() - t0 < (if try == 1 then 0.9 else 0.25) do
				for _, s in all() do
					if s.IsPlaying and not before[s] and not s.Looped then
						if not seen[s] then seen[s] = true n += 1 end
						if s.PlaybackLoudness > 4 and not heard then heard = os.clock() - t0 end
						best = math.max(best, s.PlaybackLoudness)
					end
				end
				task.wait()
			end
			Lab.log("SND", name, if try == 1 then "2d" else "3d+wall", "voices", n, "heard after", heard and string.format("%.2f", heard) or "NEVER", "loudness", math.floor(best))
			Lab.wait(0.35)
		end
	end
	Lab.wait(5)
	local left = 0
	for _, s in all() do if s.IsPlaying and not s.Looped then left += 1 end end
	Lab.log("SND still playing after 5 s", left)
	-- music: every mood, the doll coming near, pause
	for _, mood in { "porch", "alone", "carry", "out" } do
		music(mood, 0.5)
		Lab.wait(2.2)
		local a = {}
		for _, s in all() do if s.Looped and s.Volume > 0.01 then table.insert(a, string.format("%s v%.2f loud%d", string.match(s.SoundId, "%d+"), s.Volume, s.PlaybackLoudness)) end end
		Lab.log("SND music", mood, table.concat(a, " | "))
	end
	music("alone", 0.5) place("house")
	Lab.wait(3)
	near(1)
	Lab.wait(2.5)
	for _, s in all() do
		if s.Looped and s.Volume > 0.01 then
			local e = s:FindFirstChildOfClass("EqualizerSoundEffect")
			Lab.log("SND near", s.SoundId, "vol", string.format("%.2f", s.Volume), "low", math.floor(e.LowGain), "mid", math.floor(e.MidGain))
		end
	end
	Sound.pause(true)
	Lab.wait(0.6)
	local on = 0
	for _, s in all() do if s.IsPlaying then on += 1 end end
	Sound.pause(false)
	Lab.wait(0.6)
	local back = 0
	for _, s in all() do if s.IsPlaying then back += 1 end end
	Lab.log("SND pause leaves", on, "after pause", back)
	near(0)
	-- eight dolls step in the same frame, the nearest one last: it must still be heard
	music(nil, 0.1)
	Lab.wait(1)
	for i = 8, 1, -1 do Sound.at("doll", cam.CFrame.Position + Vector3.new(0, 0, i * 4), 1, 0) end
	local close = math.huge
	for _, s in all() do
		if s.IsPlaying and not s.Looped and s.Parent and s.Parent:IsA("Attachment") then
			close = math.min(close, ((s.Parent :: any).WorldPosition - cam.CFrame.Position).Magnitude)
		end
	end
	Lab.log("SND nearest of eight dolls heard at", string.format("%.1f", close), "studs, it stands at 4")
	Lab.wait(1)
	-- files that do not load: the other layer still plays, and a sound with nothing left is silent without an error
	for _, s in all() do
		if table.find({ "9114001863", "9114001801", "9114001273", "9114001365", "9120880067", "9120880314", "9120880810", "9120880071" }, string.match(s.SoundId, "%d+")) then s.SoundId = "" end
	end
	for _, name in { "snap", "press" } do
		local n = 0
		Sound.play(name)
		for _, s in all() do if s.IsPlaying and not s.Looped then n += 1 end end
		Lab.log("SND", name, "with missing files, voices", n)
		Lab.wait(0.8)
	end
	-- forty at once: the limit holds
	for i = 1, 60 do Sound.at(Sound.names[i % #Sound.names + 1], cam.CFrame.Position + Vector3.new(i, 0, 0), 1, 0, 1) end
	Lab.wait(0.4)
	local many = 0
	for _, s in all() do if s.IsPlaying and not s.Looped then many += 1 end end
	Lab.log("SND crowd voices", many, "sound objects", #all())
	Lab.wait(2)
end
