-- Plays whole rounds with real keys like a person who looks and listens: E lies down, D turns the clock, W and the arrow keys walk,
-- E takes. Logs every beat of the game, where it was caught, and takes the pictures.
return function(Lab)
	local ROUNDS = { 30, 60, 90 }
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	task.spawn(function() -- past the title
		local Title = require(client.Ui.Title)
		while Watch.phase ~= "title" do
			task.wait(0.1)
		end
		task.wait(3.6)
		Lab.shot("title")
		task.wait(0.3)
		Lab.key("Space", 0.06)
		task.wait(1.5)
		if Watch.phase == "title" then
			Lab.log("KEY LOST at the title")
			Title.play()
		end
	end)
	local Dreamland = require(client.Look.Dreamland)
	local Tuckers = require(client.Look.Tuckers)
	local Kinds = require(game.ReplicatedStorage.Shared.Sim.Things)
	local cam = workspace.CurrentCamera
	-- the pictures leave out signs that float above everything
	task.spawn(function()
		local tag = Lab.player.PlayerGui:WaitForChild("Offer", 60)
		if tag then
			tag.AlwaysOnTop = false
		end
	end)
	local down = {}
	local function hold(k, on)
		if (down[k] or false) ~= on then
			down[k] = on
			print("LAB_CMD " .. (on and "keydown " or "keyup ") .. k)
		end
	end
	local function free()
		for k in down do
			hold(k, false)
		end
	end
	local shots = {}
	local function shot(name)
		if not shots[name] then
			shots[name] = true
			task.spawn(Lab.shot, name)
		end
	end
	local seen = 0
	task.spawn(function()
		while true do
			while seen < #Watch.beats do
				seen += 1
				local b = Watch.beats[seen]
				local d = b.detail
				if type(d) == "table" then
					local s = {}
					for k, v in d do
						table.insert(s, k .. "=" .. tostring(v))
					end
					table.sort(s)
					d = table.concat(s, " ")
				end
				Lab.log("BEAT", b.what, d == nil and "" or d, string.format("t=%.1f", Watch.t))
			end
			task.wait(0.05)
		end
	end)
	local function wait(phase, max)
		local t0 = os.clock()
		while Watch.phase ~= phase and os.clock() - t0 < max do
			task.wait(0.05)
		end
		if Watch.phase ~= phase then
			Lab.log("NEVER", phase, "still", Watch.phase)
		end
		return Watch.phase == phase
	end
	local function me()
		local r = Lab.root()
		return r and r.Position - Watch.origin or Vector3.zero
	end
	local function flat(a, b)
		return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
	end
	-- turns towards a spot and walks when it is roughly in front
	local function go(to, quiet)
		local at = Watch.origin + Vector3.new(to.X, 0, to.Z)
		local rel = cam.CFrame:PointToObjectSpace(Vector3.new(at.X, cam.CFrame.Y, at.Z))
		local yaw = math.atan2(rel.X, -rel.Z)
		hold("Right", yaw > 0.12)
		hold("Left", yaw < -0.12)
		hold("W", math.abs(yaw) < 0.9)
	end
	local function near()
		local best, list = 1e9, {}
		for _, k in Tuckers.list do
			local v = Vector3.new(k.x, 0, k.z)
			local d = flat(v, me())
			table.insert(list, v)
			best = math.min(best, d)
		end
		return best, list
	end
	local function round(alarm)
		if not wait("home", 30) then
			return
		end
		task.wait(1.2)
		shot("home-" .. alarm)
		if alarm == 90 then -- with the mouse on the dial, as people will
			local Room = require(client.Look.Room)
			local a = Room.angle(90)
			local at = Room.clock.face * CFrame.new(math.sin(a) * 1.6, math.cos(a) * 1.6, 0.2)
			local p = cam:WorldToViewportPoint(at.Position)
			Lab.clickAt(p.X, p.Y)
			task.wait(0.3)
			Lab.log("MOUSE on 1:30 gives", Watch.alarm)
		end
		for _ = 1, 12 do
			if Watch.alarm < alarm then
				Lab.key("D", 0.06)
			end
		end
		task.wait(0.6)
		if alarm > 30 then
			shot("clock-" .. alarm)
			task.wait(0.4)
		end
		Lab.key("E", 0.08)
		if not wait("fall", 30) then
			return
		end
		local t0 = os.clock()
		if alarm == 30 then
			for i = 1, 14 do
				task.wait(math.max(0, i * 0.5 - 0.3 - (os.clock() - t0)))
				task.spawn(Lab.shot, string.format("fall_%02d_%03d", i, (os.clock() - t0) * 100))
			end
		end
		if not wait("dream", 12) then
			return
		end
		task.wait(0.3)
		shot("dream-" .. alarm)
		local wander, since, under = nil, 0, 0
		while Watch.phase == "dream" do
			local at = me()
			local dist, list = near()
			local chased = false
			for _, k in Tuckers.list do
				chased = chased or k.mode == 1
			end
			hold("LeftShift", dist < 45 and not chased and Watch.t > 6)
			if Watch.caught then
				free()
				task.wait(1.3)
				shot("caught-" .. alarm)
			elseif Watch.hidden and dist < 34 then
				free()
				under += 0.06
				if under > 1 then
					shot("hidden-" .. alarm)
				end
			elseif dist < 26 and Watch.t > 3 then
				-- away from all of them, or under a fold when there is time
				shot("near-" .. alarm)
				local fold, fd = nil, 15
				for _, f in Dreamland.folds do
					local d = flat(Vector3.new(f.x, 0, f.z), at)
					if not f.flat and f.used < 5 and d < fd then
						fold, fd = f, d
					end
				end
				if fold and dist > 15 then
					if fd < 2.5 then
						free()
					else
						go(Vector3.new(fold.x, 0, fold.z))
					end
				else
					local best, to = -1e9, at
					for i = 1, 12 do
						local a = i / 12 * 6.283
						local p = at + Vector3.new(math.cos(a) * 25, 0, math.sin(a) * 25)
						local s = -math.max(0, p.Magnitude - 95)
						for _, v in list do
							s += math.min(flat(p, v), 45)
						end
						if s > best then
							best, to = s, p
						end
					end
					go(to)
				end
			else
				local want, score = nil, -1e9
				local mine = Watch.hold and Kinds.by[Watch.hold].from or -1
				for _, t in Dreamland.things do
					local k = Kinds.by[t.id]
					if
						#t.by == 0
						and not t.gone
						and not t.tucker
						and k.from > mine
						and (k.weight ~= "great" or Watch.alarm - Watch.t < 14)
					then
						local s = k.from * 14 - flat(Vector3.new(t.x, 0, t.z), at)
						if s > score then
							want, score = t, s
						end
					end
				end
				if want then
					local p = Vector3.new(want.x, 0, want.z)
					go(p)
					if Watch.offer == "take" and Watch.offerThing == want and os.clock() - since > 0.6 then
						since = os.clock()
						if alarm == 60 and not shots["offer-60"] then -- stands still, so that the word is in the picture
							free()
							task.wait(0.7)
						end
						shot("offer-" .. alarm)
						task.wait(0.1)
						print("LAB_CMD key E 0.07")
						task.wait(0.4)
						shot("held-" .. alarm)
					end
				else
					if not wander or flat(wander, at) < 8 then
						wander = Vector3.new((math.random() - 0.5) * 150, 0, (math.random() - 0.5) * 150)
					end
					if dist > 60 then
						go(wander)
					else
						free()
					end
				end
			end
			for _, b in Dreamland.things do
				if b.beam and Watch.t > 14 then
					shot("early-" .. alarm)
				end
			end
			if Watch.t > Watch.alarm - 4 then
				shot("ring-" .. alarm)
			elseif Watch.t > 33 and Watch.t < 34 then
				shot("layer2-" .. alarm)
			elseif Watch.t > 63 and Watch.t < 64 then
				shot("layer3-" .. alarm)
			end
			task.wait(0.06)
		end
		free()
		Lab.log("ROUND", alarm, "ended at", string.format("%.1f", Watch.t), "hold", tostring(Watch.hold))
		if alarm == 30 then
			local w0 = os.clock()
			for i = 1, 14 do
				task.wait(math.max(0, i * 0.4 - 0.3 - (os.clock() - w0)))
				task.spawn(Lab.shot, string.format("wake_%02d_%03d", i, (os.clock() - w0) * 100))
			end
		end
		wait("home", 12)
		task.wait(1)
		shot("back-" .. alarm)
		task.wait(1.5)
	end
	wait("home", 60)
	for _, alarm in ROUNDS do
		round(alarm)
	end
	-- the tester list, and a room full of things
	Lab.key("F2", 0.08)
	task.wait(0.8)
	shot("tester")
	task.wait(0.5)
	Lab.key("F2", 0.08)
	local ask = game.ReplicatedStorage.Remotes.Ask
	ask:FireServer("test", "guest", true)
	ask:FireServer("test", "all")
	task.wait(2.5)
	shot("all")
	task.wait(3)
	shot("all-2")
	task.wait(0.5)
	local a, b = require(client.Sound).report()
	Lab.log("SOUNDS", a)
	Lab.log("SILENT", b)
	Lab.log("FPS", Lab.fps(2))
end
