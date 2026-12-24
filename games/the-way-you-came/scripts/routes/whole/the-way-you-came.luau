-- A careful player with real keys plays night 3 (gate with two locks) and night 1 from the porch to the result.
-- Copied from lab/routes/the-way-you-came.luau; new here: the second lock, and every line the game says ("STEP").
local PLAN = {
	{ night = 3, people = 1 },
	{ night = 1, people = 1 },
}
return function(Lab)
	-- ------------------------------------------------ the same hands for every route: W, S and the arrow keys
	local RS = game:GetService("ReplicatedStorage")
	local Sim = RS:WaitForChild("Shared", 20).Sim
	local Config = require(RS.Shared.Config)
	local Bots, Way, Trips = require(Sim.Bots), require(Sim.Night), require(Sim.Trips)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local cam = workspace.CurrentCamera
	local turnedAt = 0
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
					for _, k in { "night", "how", "owner", "k", "other", "by", "pay", "row", "seconds", "buttons", "gift", "goalHave", "goalNeed", "trip", "name", "out", "have", "lose", "lost", "same", "last", "top", "showTop", "newTop", "mark", "x", "z" } do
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
		local trip = Watch.trip
		local key = plan.night .. ":" .. (trip and trip.trip or 1)
		lanes[key] = lanes[key] or Bots.lane(trip and Trips.view(plan, trip.person) or plan)
		return lanes[key]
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
			local lk = plan.lock
			local atLock = lk and dir == 1 and g and w.gate.up < 0.5 and math.abs(g - s) < 9
			if atLock then
				go, hide = false, false
				if Watch.target == "lock" and w.gate.lit[1] - os.clock() > 0.3 and os.clock() - turnedAt > 2 and press() then turnedAt = os.clock() end
			end
			if dir == -1 and s < 11 then local phase = now % 15 if not w.open or phase > 10 or phase < 0.25 then go, hide = false, true end end
			if not o.blind and (dir == -1 or Watch.trip) then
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
				if atLock then
					local F = { [0] = { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 } }
					tx, tz = lk.x + F[lk.face][1] * 3, lk.z + F[lk.face][2] * 3
				end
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
	-- ------------------------------------------------ one night, from the porch to the result
	local said = nil
	task.spawn(function() while true do
		local s = Lab.player.PlayerGui:FindFirstChild("Step", true)
		local l = s and s.Visible and s:FindFirstChildOfClass("TextLabel")
		local x = l and l.Text or ""
		local kind = x:gsub("%d+", "")
		if kind ~= said then said = kind Lab.log("STEP", x) if x ~= "" then shot("say_" .. kind:sub(1, 22):gsub("%W+", "_")) end end
		task.wait(0.05) end end)
	local round = 0
	local function night(job)
		if not wait("in", 40) then return false end
		round += 1
		local w, plan = Watch.world, Watch.plan
		local tag = "r" .. round .. "n" .. plan.night .. "_"
		local start = os.clock()
		Lab.log("NIGHT", plan.night, plan.name, "most", plan.most)
		task.wait(0.7)
		shot(tag .. "porch")
		task.wait(0.5)
		local out, try = 0, 0
		while Watch.state ~= "out" and try < 12 do
			if Watch.state == "choose" then
				local t = os.clock()
				while not Lab.find("OneMore") and os.clock() - t < 5 do task.wait(0.1) end
				out += 1
				Lab.log("CHOICE", out, "people out, asked after", string.format("%.2f", os.clock() - t))
				task.wait(1.2)
				shot(tag .. "choice" .. out)
				task.wait(0.8)
				if out == 1 then Lab.audit(tag .. "choice") end
				local go = out < job.people or job.catch
				press(go and "E" or "Q")
				t = os.clock()
				while Watch.state == "choose" and os.clock() - t < 5 do task.wait(0.05) end
				if Watch.state == "choose" then Lab.log("NOTHING CAME OF IT") return false end
				Lab.log("ANSWER", go and "more" or "stop", "->", Watch.state, string.format("%.2f", os.clock() - t))
				task.wait(0.3)
				continue
			end
			local tag2 = tag .. "t" .. (out + 1) .. "_"
			local function tick(s)
				if Watch.target == "trap" and s > 20 and w.carrying then press() end
				if w.near < 9 then shot(tag2 .. "doll_near") end
				if w.gate and w.gate.up > 0.6 then shot(tag2 .. "gate_open") end
			end
			local lane = laneOf(plan)
			Lab.log("TRIP", out + 1, Watch.trip and Watch.trip.person.name or plan.name, "yarn", math.floor(lane.length))
			try += 1
			shot(tag2 .. "start")
			if job.catch and out >= job.people then
				local r = follow({ dir = 1, stop = 50, blind = true })
				free()
				Lab.log("STANDING STILL", r)
				local t = os.clock()
				while Watch.state == "in" and os.clock() - t < 40 do
					if w.near < 9 then shot(tag2 .. "doll_near") end
					task.wait(0.05)
				end
				task.wait(0.25) shot(tag2 .. "caught1") task.wait(1) shot(tag2 .. "caught2")
				t = os.clock()
				while Watch.state == "caught" and os.clock() - t < 8 do task.wait(0.05) end
				Lab.log("AFTER CAUGHT", Watch.state, string.format("%.2f", os.clock() - t + 1.25))
				if Watch.state == "in" then return false end
				continue
			end
			local shotAt = { [math.floor(lane.length * 0.3)] = "in1", [math.floor(lane.length * 0.65)] = "in2" }
			local r = follow({ dir = 1, stop = lane.length - 1.5, each = function(s)
				for at, name in shotAt do if s > at then shotAt[at] = nil shot(tag2 .. name) end end
				if s > lane.length - 12 then shot(tag2 .. "person") end
				tick(s)
				if w.carrying then return false end
			end })
			if r == "there" then
				if not w.carrying then Lab.log("AT THE PERSON, NOT CARRYING") hold("W", true) task.wait(0.5) hold("W", false) end
				task.wait(0.4)
				r = follow({ dir = -1, stop = -9, each = function(s)
					tick(s)
					if s < 16 then shot(tag2 .. "back_door") end
				end })
			end
			free()
			if r == "caught" or Watch.state == "caught" then
				local c = os.clock()
				task.wait(0.25) shot(tag2 .. "caught1") task.wait(1) shot(tag2 .. "caught2")
				while Watch.state == "caught" and os.clock() - c < 8 do task.wait(0.05) end
				Lab.log("AFTER CAUGHT", Watch.state, string.format("%.2f", os.clock() - c))
			elseif r == "stuck" or r == "there" then
				Lab.log("ENDED", r, Watch.state) task.wait(1.5)
				if Watch.state == "in" then break end
			end
		end
		Lab.log("NIGHT", plan.night, Watch.state, "after", string.format("%.1f", os.clock() - start), "s, tries", try)
		if Watch.state ~= "out" then return false end
		local t = os.clock()
		while not (Lab.find("Next") or Lab.find("Again")) and os.clock() - t < 12 do task.wait(0.1) end
		task.wait(3.2) shot(tag .. "result")
		task.wait(1)
		return true
	end
	-- ------------------------------------------------ title
	wait("title", 40)
	local t = os.clock()
	while not Lab.find("Play") and os.clock() - t < 30 do task.wait(0.1) end
	task.wait(2.5)
	Lab.shot("title")
	Lab.audit("title")
	Lab.log("T play pressed")
	Lab.click("Play")
	if PLAN[1].night > 1 then
		wait("in", 30)
		local old = Watch.plan
		RS.Remotes.Ask:FireServer("test", "night", PLAN[1].night)
		local c = os.clock()
		while (Watch.plan == old or Watch.state ~= "in") and os.clock() - c < 15 do task.wait(0.1) end
	end
	for i, job in PLAN do
		if not night(job) then break end
		local on = PLAN[i + 1]
		if on then
			local w = Watch.world
			for _ = 1, 4 do
				if on.night == job.night then
					-- the round button beside Next: the same night
					Lab.click("Again")
				else
					press("Return")
				end
				local c = os.clock()
				while (Watch.world == w or Watch.state ~= "in") and os.clock() - c < 8 do task.wait(0.1) end
				if Watch.world ~= w then break end
			end
		end
	end
	free()
	Lab.log("FALLS", falls, "BEATS", #Watch.beats)
end
