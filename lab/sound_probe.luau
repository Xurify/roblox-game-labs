-- Writes down what sounds: every short sound that starts, and four times a second how loud every channel is and which beds run.
-- sound_play.py puts this in front of a route; sound_chart.py draws it.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	for _ = 1, 300 do
		if Lab.player:GetAttribute("Ready") then break end
		task.wait(0.1)
	end
	local ok, Sound = pcall(require, client:WaitForChild("Sound", 20))
	if not ok then Lab.log("SOUND BROKEN", Sound) return end
	local Ride = require(client.Ride)
	local Kit, Desk, Night = Sound.kit, Sound.desk, Sound.night
	local t0 = os.clock()
	Kit.watch = function(name, loud, channel, info)
		if info then
			Lab.log(
				"SND",
				string.format(
					"%.2f %s %.2f %s %.3f %d %s %.2f",
					os.clock() - t0,
					name,
					loud,
					channel,
					info.pitch or 1,
					info.cut or 0,
					info.bus or "?",
					info.underwater or 0
				)
			)
		else
			Lab.log("SND", string.format("%.2f %s %.2f %s", os.clock() - t0, name, loud, channel))
		end
	end
	local meters = {}
	for _, n in { "cabin", "out", "roof", "flat", "music", "mix" } do meters[n] = Desk.meter(n) end
	local tick = 0
	task.spawn(function()
		for _ = 1, 4 * (Lab.cfg.seconds + 60) do
			task.wait(0.25)
			tick += 1
			local s = {}
			for n, m in meters do table.insert(s, string.format("%s=%.4f/%.3f", n, m.RmsLevel, m.PeakLevel)) end
			local beds = {}
			for n, b in Night.beds do
				local v, at, on = b.now()
				if on then table.insert(beds, string.format("%s:%.3f:%.1f:%d", n, v, at, b.loops())) end
			end
			local st = {}
			for k, v in Night.state() do table.insert(st, string.format("%s=%.2f", k, v)) end
			local ear = workspace.CurrentCamera.CFrame.Position
			for k, v in { earx = ear.X, eary = ear.Y, earz = ear.Z } do table.insert(st, string.format("%s=%.1f", k, v)) end
			local now = Ride.now()
			local live, top = Kit.count()
			Lab.log("MET", string.format("%.2f", os.clock() - t0), "phase=" .. now.phase, "voices=" .. live, "top=" .. top, "duck=" .. string.format("%.2f", Kit.ducked()), table.concat(s, " "), table.concat(st, " "), "BEDS", table.concat(beds, " "))
		end
	end)
	task.delay(25, function()
		local gone = Kit.missing()
		Lab.log("MISSING", #gone, table.concat(gone, " "))
	end)
	-- how long the short sounds and beds take in a frame, over 300 frames
	task.delay(30, function()
		local sum, most, n = 0, 0, 0
		local step = Sound.step
		Sound.step = function(...)
			local a = os.clock()
			step(...)
			local d = os.clock() - a
			sum += d most = math.max(most, d) n += 1
			if n == 300 then Lab.log("COST", string.format("%.3f ms mean, %.3f ms most, over 300 frames", sum / n * 1000, most * 1000)) end
		end
	end)
	task.delay(Lab.cfg.seconds - 12, function()
		local a, b = Sound.report()
		Lab.log("PLAYED", a)
		Lab.log("NEVER", b)
	end)
end
