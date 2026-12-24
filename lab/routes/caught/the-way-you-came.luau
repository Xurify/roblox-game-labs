-- The awkward moments: caught and back, turning and standing in the front door, a shut door, standing in the gate while it
-- sinks, pause, the tester list, nights 4 and 5, the ending. Counts falls and pushes; both must be zero.
return function(Lab)
	-- ------------------------------------------------ the same hands for every route: W, S and the arrow keys
	local RS = game:GetService("ReplicatedStorage")
	local Sim = RS:WaitForChild("Shared", 20).Sim
	local Config = require(RS.Shared.Config)
	local Bots, Way = require(Sim.Bots), require(Sim.Night)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local cam = workspace.CurrentCamera
	local meId = Lab.player.UserId
	local down = {}
	local function hold(k, on)
		if (down[k] or false) ~= on then down[k] = on print("LAB_CMD " .. (on and "keydown " or "keyup ") .. k) end
	end
	local function free() for k in down do hold(k, false) end end
	local lastE = 0
	local function press(k)
		if os.clock() - lastE > 0.5 then lastE = os.clock() print("LAB_CMD key " .. (k or "E") .. " 0.07") return true end
	end
	local shots = {}
	local function shot(name) if not shots[name] then shots[name] = true task.spawn(Lab.shot, name) end end
	local function wait(want, max)
		local t = os.clock()
		while Watch.state ~= want and os.clock() - t < (max or 30) do task.wait(0.05) end
		if Watch.state ~= want then Lab.log("NEVER", want, "still", Watch.state) end
		return Watch.state == want
	end
	local function here()
		local r, w = Lab.root(), Watch.world
		return r and w and r.Position - w.origin or nil
	end
	-- turns to a spot in the house; true when it is in front
	local function turn(x, z, tol)
		local at = Watch.world.origin + Vector3.new(x, 0, z)
		local rel = cam.CFrame:PointToObjectSpace(Vector3.new(at.X, cam.CFrame.Y, at.Z))
		local yaw = math.atan2(rel.X, -rel.Z)
		hold("Right", yaw > (tol or 0.09)) hold("Left", yaw < -(tol or 0.09))
		return math.abs(yaw)
	end
	-- every beat of the game with its time, falls and pushes
	local t0, seen, falls = os.clock(), 0, 0
	task.spawn(function()
		while true do
			while seen < #Watch.beats do
				seen += 1
				local b = Watch.beats[seen]
				local d = b.detail
				if type(d) == "table" then
					local s = {}
					for _, k in { "night", "how", "owner", "k", "other", "by", "pay", "row", "seconds", "buttons", "gift", "goalHave", "goalNeed" } do
						if d[k] ~= nil and k ~= "owner" then table.insert(s, k .. "=" .. tostring(d[k])) end
					end
					if d.stars then table.insert(s, "stars=" .. tostring(d.stars[1]) .. "," .. tostring(d.stars[2]) .. "," .. tostring(d.stars[3])) end
					d = table.concat(s, " ")
				elseif type(d) == "number" then d = string.format("%.2f", d) end
				local p = here()
				Lab.log("BEAT", b.what, d == nil and "" or d, p and string.format("at %.0f,%.0f", p.X, p.Z) or "")
			end
			local r = Lab.root()
			if r and r.Position.Y < -6 then falls += 1 Lab.log("FALL", r.Position) task.wait(1) end
			task.wait(0.05)
		end
	end)
	-- your own walk at any time, so where doll k is now and in a moment
	local function walked(t)
		local p = Watch.path
		local n = #p
		if n == 0 or t < p[1][1] or t > p[n][1] then return nil end
		local a, b = 1, n
		while b - a > 1 do local m = (a + b) // 2 if p[m][1] <= t then a = m else b = m end end
		local q = p[b][1] > p[a][1] and (t - p[a][1]) / (p[b][1] - p[a][1]) or 0
		return p[a][2] + (p[b][2] - p[a][2]) * q, p[a][3] + (p[b][3] - p[a][3]) * q
	end
	local lanes = {}
	local function laneOf(plan)
		lanes[plan.night] = lanes[plan.night] or Bots.lane(plan)
		return lanes[plan.night]
	end
	local function idx(lane, s) return math.clamp(math.floor(s / 0.5) + 1, 1, lane.n) end
	-- Walks the yarn. o = { dir = 1 or -1, stop = studs of yarn to stop at, each = fn(s, state), blind = true: never looks }
	-- Ends with "there", "caught", "out" or "stuck".
	local function follow(o)
		local w, plan = Watch.world, Watch.plan
		local lane = laneOf(plan)
		local dir = o.dir
		local s, lastS, since = dir == 1 and -8 or lane.length, -99, os.clock()
		local p0 = here()
		if p0 then
			local best = 1e9
			for i = 1, lane.n do
				local d = (lane.x[i] - p0.X) ^ 2 + (lane.z[i] - p0.Z) ^ 2
				if d < best then best = d s = (i - 1) * 0.5 end
			end
			if p0.Z < -1 then s = p0.Z end
		end
		local blocked, off, plan2, think, waited, pulled = false, 0, nil, 0, 0, -99
		while true do
			local dt = task.wait()
			if Watch.state ~= "in" or Watch.world ~= w then free() return Watch.state end
			local p = here()
			if not p then free() return "stuck" end
			-- where on the yarn am I
			if p.Z < -0.5 then s = p.Z else
				local best, from = 1e9, idx(lane, s)
				for i = math.max(1, from - 24), math.min(lane.n, from + 24) do
					local d = (lane.x[i] - p.X) ^ 2 + (lane.z[i] - p.Z) ^ 2
					if d < best then best = d s = (i - 1) * 0.5 end
				end
			end
			if o.each and o.each(s, p) == false then free() return "there" end
			if (dir == 1 and s >= o.stop) or (dir == -1 and s <= o.stop) then free() return "there" end
			local i = idx(lane, s)
			local began = Watch.began
			local now = began and w.now - began or 0
			local dolls = {}
			if began and w.lines[meId] then
				for k = 1, math.floor(now / 15) + 1 do
					local d = w.lines[meId].dolls[k]
					if (d and d.here) or (now - 15 * k > -2.6 and now - 15 * k < 0) then table.insert(dolls, k) end
				end
			end
			local go, hide = true, false
			-- the lever once in passing; after that the dolls pull it
			if dir == 1 and Watch.target == "lever" and os.clock() - pulled > 12 and press() then pulled = os.clock() end
			local g = lane.gate
			if g and w.gate and w.gate.up < 0.8 then
				local ahead = (g - s) * dir
				if ahead > -0.5 and ahead < 4 then
					go, hide = false, dir == -1
				end
			end
			if dir == -1 and s < 11 and not w.open then go, hide = false, true end
			if not o.blind and dir == -1 then
				-- in front of a narrow piece: is somebody in it, or about to be?
				local a
				for ahead = 0, 12 do
					local j = i + ahead * dir
					if j >= 1 and j <= lane.n and lane.narrow[j] and not lane.narrow[i] then a = (j - 1) * 0.5 break end
				end
				blocked = false
				if a then
					local e = a
					while e > 0 and e < lane.length and lane.narrow[idx(lane, e)] do e += dir * 0.5 end
					local mx, mz = lane.x[idx(lane, (a + e) / 2)], lane.z[idx(lane, (a + e) / 2)]
					for _, k in dolls do
						for q = 0, 3.2, 0.25 do
							local x, z = walked(now + q - 15 * k)
							if x and (x - mx) ^ 2 + (z - mz) ^ 2 < 100 then blocked = true end
						end
					end
					if blocked then go, hide = false, true waited += dt end
				end
			end
			if not o.blind and os.clock() > think then
				think = os.clock() + 0.1
				plan2 = nil
				local paths = {}
				for _, k in dolls do
					local list, near = {}, false
					for q = 0, 13 do
						local x, z = walked(now + q * 0.2 - 15 * k)
						list[q] = x and { x, z } or false
						if x and (x - p.X) ^ 2 + (z - p.Z) ^ 2 < 900 then near = true end
					end
					if near then table.insert(paths, list) end
				end
				if #paths > 0 then
					local v, best = 10.5, -1e9
					for _, move in { 1, 0, -1 } do
						if move == 1 and not go then continue end
						for q2 = -7, 7 do
							if q2 < -lane.left[i] - 0.9 or q2 > lane.right[i] + 0.9 then continue end
							local least = 9
							for q = 0, 13 do
								local ahead = q * 0.2
								local js = idx(lane, s + v * ahead * dir * move)
								local f = math.clamp(off + math.clamp(q2 - off, -7 * ahead, 7 * ahead), -lane.left[js], lane.right[js])
								local x, z = lane.x[js] + lane.nx[js] * f, lane.z[js] + lane.nz[js] * f
								for _, l in paths do
									if l[q] then least = math.min(least, math.sqrt((x - l[q][1]) ^ 2 + (z - l[q][2]) ^ 2)) end
								end
							end
							local worth = math.min(least, 4.2) * 3 - math.abs(q2 - off) * 0.1 - (move == 1 and 0 or move == 0 and 2 or 5)
							if worth > best then best = worth plan2 = { move, q2, least } end
						end
					end
				end
			end
			-- where the feet should go
			local want = dir == 1 and math.min(lane.right[i], 2.5) or -math.min(lane.left[i], 2.5)
			if o.off then want = math.clamp(o.off, -lane.left[i], lane.right[i]) end
			local back = false
			if plan2 and plan2[3] < 9 then
				want = plan2[2]
				if plan2[1] <= 0 then go = false back = plan2[1] < 0 end
			elseif hide then
				want = lane.right[i] > lane.left[i] and math.min(lane.right[i], 5) or -math.min(lane.left[i], 5)
			end
			if dir == 1 and s > lane.length - 10 then want = 0 end
			local lv = plan.lever
			if dir == 1 and lv and lane.lever and math.abs(s - lane.lever) < 8 and w.gate and w.gate.up < 0.5 and Watch.target ~= "lever" then
				local side = (lv.x - lane.x[i]) * lane.nx[i] + (lv.z - lane.z[i]) * lane.nz[i]
				want = math.clamp(side, -lane.left[i], lane.right[i])
			end
			off += math.clamp(want - off, -9 * dt, 9 * dt)
			if s < 0 then
				-- the porch: straight through the door
				local yaw = turn(plan.start.x, p.Z + 6 * dir, 0.09)
				hold("W", yaw < 0.5) hold("S", false)
			else
				local step = go and 4 or 0
				local j = idx(lane, s + step * dir)
				local f = math.clamp(off, -lane.left[j], lane.right[j])
				local tx, tz = lane.x[j] + lane.nx[j] * f, lane.z[j] + lane.nz[j] * f
				local far = math.sqrt((tx - p.X) ^ 2 + (tz - p.Z) ^ 2)
				if go then
					if s < 4 and dir == -1 then tx, tz = plan.start.x, -6 end
					local yaw = turn(tx, tz)
					hold("W", yaw < 0.7) hold("S", false) hold("A", false) hold("D", false)
				else
					-- stand aside, eyes on the way ahead
					local q = idx(lane, s + 8 * dir)
					turn(lane.x[q], lane.z[q], 0.2)
					local rel = cam.CFrame:VectorToObjectSpace(Vector3.new(tx - p.X, 0, tz - p.Z))
					hold("D", far > 0.7 and rel.X > 0.5) hold("A", far > 0.7 and rel.X < -0.5)
					hold("W", far > 0.7 and rel.Z < -0.6) hold("S", back or (far > 0.7 and rel.Z > 0.6))
				end
				if go or far > 1 then
					if math.abs(s - lastS) > 1 then lastS, since = s, os.clock() end
				else since = os.clock() end
				if os.clock() - since > 4 then
					Lab.log("STUCK at", string.format("%.0f,%.0f yarn %.0f", p.X, p.Z, s))
					since = os.clock()
					hold("W", false) hold("S", true) task.wait(0.5) hold("S", false)
				end
			end
		end
	end
	local ask = RS:WaitForChild("Remotes", 20).Ask
	-- stands still for a while and says how far something moved it
	local pushes = 0
	local function still(name, seconds, keys)
		local a = here()
		local t, last, jump = os.clock(), a, 0
		while os.clock() - t < seconds and Watch.state == "in" do
			task.wait()
			local p = here()
			if p and last then jump = math.max(jump, (p - last).Magnitude) last = p end
		end
		local p = here() or a
		local moved = ((p - a) * Vector3.new(1, 0, 1)).Magnitude
		if not keys and moved > 0.4 or jump > 3 then pushes += 1 Lab.log("PUSH", name, string.format("%.2f jump %.2f", moved, jump)) end
		Lab.log("STILL", name, string.format("moved %.2f biggest step %.2f z %.2f", moved, jump, p.Z), "state", Watch.state)
		return p
	end
	local function walkTo(x, z, near, max)
		local t = os.clock()
		while os.clock() - t < (max or 6) and Watch.state == "in" do
			local p = here()
			if not p or ((Vector3.new(x, 0, z) - p) * Vector3.new(1, 0, 1)).Magnitude < near then break end
			hold("W", turn(x, z) < 0.5)
			task.wait()
		end
		free()
		task.wait(0.3)
	end
	wait("title", 40)
	local t = os.clock()
	while not Lab.find("Play") and os.clock() - t < 30 do task.wait(0.1) end
	task.wait(1)
	Lab.click("Play")
	wait("in", 40)
	task.wait(0.5)
	-- 1. walk in, stand in your own way, get caught, come back
	local lane = laneOf(Watch.plan)
	follow({ dir = 1, stop = 60, blind = true, off = 0 })
	free()
	Lab.log("WAITING FOR THE DOLL")
	turn(lane.x[1], lane.z[1])
	for _ = 1, 40 do if turn(lane.x[60], lane.z[60], 0.1) < 0.12 then break end task.wait() end
	free()
	t = os.clock()
	while Watch.state == "in" and os.clock() - t < 25 do
		if Watch.world.near < 7 then shot("doll_comes") end
		task.wait()
	end
	local c = os.clock()
	Lab.log("CAUGHT", Watch.state)
	task.spawn(function() task.wait(0.35) shot("caught_face") task.wait(0.9) shot("caught_above") end)
	wait("in", 8)
	Lab.log("BACK AFTER", string.format("%.2f", os.clock() - c))
	task.wait(0.6)
	shot("back_on_porch")
	-- 2. stand in the doorway and turn round once; the door wants to shut
	local x = Watch.plan.start.x
	walkTo(x, 0.6, 0.5)
	Lab.log("IN THE DOORWAY", here())
	hold("Right", true) still("turning in the front door", 2.8) hold("Right", false)
	still("standing in the front doorway while it shuts", 3)
	shot("doorway")
	-- 3. step in, turn, and walk against the shut door
	walkTo(x, 9, 1)
	task.wait(0.8)
	for _ = 1, 60 do if turn(x, -9, 0.06) < 0.08 then break end task.wait() end
	free()
	shot("shut_door")
	hold("W", true)
	local p = still("walking against the shut door", 2.5, true)
	hold("W", false)
	Lab.log("SHUT DOOR HOLDS", p.Z > 0.2, "open", Watch.world.open)
	-- 4. night 3: stand in the gate while it sinks
	free()
	ask:FireServer("test", "night", 3)
	local old = Watch.plan
	t = os.clock()
	while (Watch.plan == old or Watch.state ~= "in") and os.clock() - t < 15 do task.wait(0.1) end
	task.wait(0.6)
	lane = laneOf(Watch.plan)
	local w = Watch.world
	follow({ dir = 1, stop = lane.gate, each = function(s) return s < lane.gate - 0.3 end })
	free()
	local g = Watch.plan.gate
	walkTo(g.x, g.z, 0.5, 3)
	Lab.log("IN THE GATE", here(), "gate", g.x, g.z, "up", w.gate.up)
	t = os.clock()
	still("standing in the gate while it sinks", 6)
	Lab.log("GATE up", w.gate.up, "solid", w.gate.solid.CanCollide)
	shot("in_gate")
	still("still standing in it", 3)
	-- and against it when it is down
	walkTo(g.x - g.nx * 6, g.z - g.nz * 6, 1, 3)
	task.wait(1.5)
	hold("W", true) turn(g.x, g.z) task.wait(0.2) free()
	for _ = 1, 60 do if turn(g.x + g.nx * 9, g.z + g.nz * 9, 0.06) < 0.08 then break end task.wait() end
	free()
	shot("gate_down")
	-- 5. pause, and the hands come back
	press("P")
	task.wait(1)
	shot("pause")
	local frozen = w.now
	task.wait(1)
	Lab.log("PAUSE stands still", w.now == frozen or math.abs(w.now - frozen) < 0.2)
	press("P")
	task.wait(0.8)
	local modal = 0
	for _, d in Lab.gui:GetDescendants() do if d:IsA("GuiButton") and d.Modal then modal += 1 end end
	Lab.log("AFTER PAUSE modal buttons", modal, "icon", game:GetService("UserInputService").MouseIconEnabled, "state", Watch.state)
	-- 6. the tester list takes the mouse and gives it back
	press("F2") task.wait(0.8) shot("tester") task.wait(1.2) press("F2") task.wait(0.8)
	modal = 0
	for _, d in Lab.gui:GetDescendants() do if d:IsA("GuiButton") and d.Modal then modal += 1 end end
	Lab.log("AFTER TESTER modal buttons", modal, "icon", game:GetService("UserInputService").MouseIconEnabled)
	-- 7. nights 4 and 5 can be walked
	for n = 4, 5 do
		old = Watch.plan
		ask:FireServer("test", "night", n)
		t = os.clock()
		while (Watch.plan == old or Watch.state ~= "in") and os.clock() - t < 15 do task.wait(0.1) end
		task.wait(0.6)
		shot("n" .. n .. "_porch")
		local l = laneOf(Watch.plan)
		local half = l.length * 0.45
		local r = follow({ dir = 1, stop = half, each = function(s) if s > 45 then shot("n" .. n .. "_in") end end })
		free()
		shot("n" .. n .. "_half")
		Lab.log("NIGHT", n, "walked in", math.floor(half), "studs:", r)
		task.wait(0.5)
	end
	-- 8. the end of night 5
	ask:FireServer("test", "win")
	task.wait(1.6) shot("n5_end1") task.wait(3.6) shot("n5_end2")
	t = os.clock()
	while not Lab.find("Next") and os.clock() - t < 12 do task.wait(0.1) end
	task.wait(4) shot("n5_result")
	-- 9. leave, and the porch with everybody you saved
	require(client:WaitForChild("Settings", 5)).onLeave()
	wait("title", 10)
	task.wait(4) shot("title_saved")
	Lab.audit("title_saved")
	Lab.click("Play")
	wait("in", 15)
	Lab.log("PLAY AGAIN", Watch.state, "night", Watch.plan and Watch.plan.night)
	task.wait(1) shot("next_porch")
	Lab.log("FALLS", falls, "PUSHES", pushes)
	task.wait(1)
end
