-- Plays whole rounds with real keys: W and the arrow keys walk, E uses, Q hides the light. It plays like a sensible person:
-- goes to a thing near a light, waits for the quiet and for the look, strikes, moves on. Logs every beat.
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local Shared = RS:WaitForChild("Shared", 20)
	local House, Config = require(Shared.Sim.House), require(Shared.Config)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local ROUNDS = _G.__rounds or 2 -- autumn, then winter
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
	local lastE = 0
	local function press(k)
		if os.clock() - lastE > 0.5 then
			lastE = os.clock()
			print("LAB_CMD key " .. (k or "E") .. " 0.07")
			return true
		end
	end
	local shots = {}
	local function shot(name)
		if not shots[name] then
			shots[name] = true
			task.spawn(Lab.shot, name)
		end
	end
	local function wait(want, max)
		local t = os.clock()
		while Watch.state ~= want and os.clock() - t < (max or 30) do
			task.wait(0.05)
		end
		if Watch.state ~= want then
			Lab.log("NEVER", want, "still", Watch.state)
		end
		return Watch.state == want
	end
	local t0, list, seen = os.clock(), nil, 0
	task.spawn(function()
		while true do
			if Watch.beats ~= list then
				list, seen = Watch.beats, 0
			end
			while seen < #list do
				seen += 1
				local b = list[seen]
				Lab.log(
					"BEAT",
					b.what,
					b.detail == nil and "" or tostring(b.detail),
					string.format(
						"in %s %.0f,%.0f yaw %.2f quiet %.2f left %.0f",
						Watch.cell,
						Watch.x,
						Watch.z,
						Watch.yaw,
						Watch.quiet,
						Watch.left
					)
				)
				if b.what == "scared" then
					task.delay(0.12, shot, "scared" .. Watch.family)
				end
				if b.what == "got" then
					task.delay(0.3, shot, "got" .. Watch.family)
				end
				if b.what == "stage" then
					task.delay(1.2, shot, "stage1" .. Watch.family)
					task.delay(3.4, shot, "stage2" .. Watch.family)
					task.delay(4.4, shot, "stage3" .. Watch.family)
				end
			end
			task.wait(0.05)
		end
	end)
	local function turn(x, z, tol)
		local want = math.atan2(-(x - Watch.x), -(z - Watch.z))
		local d = (want - Watch.yaw + math.pi) % (2 * math.pi) - math.pi
		hold("Left", d > (tol or 0.09))
		hold("Right", d < -(tol or 0.09))
		return math.abs(d)
	end
	local function alive()
		return Watch.state == "play" and Watch.left > 0.3
	end
	-- the nearest light of the others: id, position, yaw, cell
	local function light()
		local best, id, pos, cell = 1e9, nil, nil, nil
		for k, p in Watch.lights do
			for _, c in House.list do
				if House.inside(c.id, p.X, p.Z, 0.6) and math.abs(p.Y - 3.3 - House.floor(c.id, p.X)) < 2.5 then
					local d = (House.steps[Watch.cell][c.id] or 9) * 26
						+ math.abs(p.X - Watch.x)
						+ math.abs(p.Z - Watch.z)
					if d < best then
						best, id, pos, cell = d, k, p, c.id
					end
				end
			end
		end
		return id, pos, cell
	end
	local function walk(cell, x, z, max)
		local t = os.clock()
		local path = House.path(Watch.cell, Watch.x, Watch.z, cell, x, z)
		local i, stuck, lx, lz = 1, os.clock(), Watch.x, Watch.z
		while alive() and path[i] and os.clock() - t < (max or 14) do
			local w = path[i]
			local d = math.sqrt((w.x - Watch.x) ^ 2 + (w.z - Watch.z) ^ 2)
			if d < 1 then
				i += 1
				continue
			end
			local off = turn(w.x, w.z, 0.12)
			hold("W", off < 0.5)
			if (Watch.x - lx) ^ 2 + (Watch.z - lz) ^ 2 > 1 then
				stuck, lx, lz = os.clock(), Watch.x, Watch.z
			end
			if os.clock() - stuck > 2.5 then
				Lab.log("STUCK", Watch.cell, Watch.x // 1, Watch.z // 1, "to", w.cell, w.x // 1, w.z // 1)
				path = House.path(Watch.cell, Watch.x, Watch.z, cell, x, z)
				i, stuck = 1, os.clock()
			end
			task.wait()
		end
		hold("W", false)
		hold("Left", false)
		hold("Right", false)
		return path[i] == nil
	end
	local function strike(id, patience)
		local def = House.thing[id]
		local t = os.clock()
		while alive() and os.clock() - t < patience do
			-- hand on the thing first, then turn round and watch the light
			local _, p = light()
			if Watch.focus ~= id or not p then
				turn(def.x, def.z, 0.12)
			else
				turn(p.X, p.Z, 0.2)
			end
			-- like a person: the ring is full (or I lose patience) and the outline is gold
			if
				Watch.focus == id
				and Watch.now
				and Watch.quiet > (if os.clock() - t > patience * 0.6 then 0.5 else 0.85)
			then
				hold("Left", false)
				hold("Right", false)
				if Watch.quiet > 0.95 then
					shot("gold" .. Watch.family)
				end
				task.wait(0.15)
				Lab.log("STRIKE", id, "after", (os.clock() - t) // 0.1 / 10, "s")
				press("E")
				task.wait(0.8)
				return true
			end
			task.wait()
		end
		hold("Left", false)
		hold("Right", false)
		return false
	end

	wait("title", 40)
	do -- the hand wipes the window first
		local t0 = os.clock()
		while not Lab.find("Play") and os.clock() - t0 < 60 do
			task.wait(0.1)
		end
		task.wait(1)
	end
	task.wait(2.5)
	shot("0-title")
	task.wait(1)
	for n = 1, ROUNDS do
		if n == 1 then
			for _ = 1, 5 do -- the lab's window may still change its size
				Lab.click("Play")
				task.wait(1.5)
				if Watch.state == "play" then
					break
				end
			end
		else
			print("LAB_CMD key Return 0.1")
		end
		if not wait("play", 25) then
			return
		end
		Lab.log("ROUND", n, "family", Watch.family)
		task.wait(0.8)
		shot("1-start" .. n)
		task.delay(3, shot, "1-visit" .. n)
		task.delay(6, shot, "1-visit2" .. n)
		local used = {}
		local first = Watch.family == 1 and "rocking" or "horse"
		used[first] = os.clock()
		strike(first, 14)
		while Watch.state == "play" or Watch.state == "out" do
			if Watch.state == "out" then
				shot("out")
				free()
				task.wait(0.3)
				continue
			end
			if Watch.left < 0.5 then
				task.wait(0.2)
				continue
			end
			local id, p, cell = light()
			if id and not House.cells[cell].stairs then
				-- the strongest thing in that room that I did not use lately
				local best, pick = -1, nil
				for _, def in House.things do
					local m = Config.Moments[def.kind]
					local here = def.cell == cell
					if
						here
						and not def.extra
						and def.kind ~= "carry"
						and def.kind ~= "lamp"
						and def.kind ~= "bell"
						and def.kind ~= "flour"
						and os.clock() - (used[def.id] or -99) > 45
					then
						local v = m[2] - math.abs(def.x - p.X) - math.abs(def.z - p.Z)
						if v > best then
							best, pick = v, def
						end
					end
				end
				if pick then
					used[pick.id] = os.clock()
					local c, x, z = House.stand(pick, Watch.cell)
					Lab.log("PLAN", pick.id, "for light in", cell)
					if walk(c, x, z, 12) then
						if not strike(pick.id, 11) then
							Lab.log("GAVE UP", pick.id)
						end
					end
				else
					task.wait(0.5)
				end
			else
				-- nobody seen: go somewhere
				local rooms = House.rooms
				local c = rooms[math.random(#rooms)]
				local k = House.cells[c]
				Lab.log("SEARCH", c)
				walk(c, (k.x0 + k.x1) / 2, 15, 9)
			end
			if Watch.left < 200 then
				shot("mid" .. n)
			end
			if Watch.left < 100 then
				shot("late" .. n)
			end
			task.wait()
		end
		free()
		if not wait("end", 10) then
			return
		end
		Lab.log("END")
		task.wait(1.6)
		shot("5-end-a" .. n)
		task.wait(2.2)
		shot("5-end-b" .. n)
		task.wait(2.8)
		shot("5-end-c" .. n)
		task.wait(11)
		shot("5-end-d" .. n)
	end
	Lab.log("DONE")
end
