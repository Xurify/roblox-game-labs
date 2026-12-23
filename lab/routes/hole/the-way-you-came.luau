-- Pictures of dolls that go past an old hole, at real speed, frame by frame (the picture is slowed down, not the night).
-- python lab/playtest.py the-way-you-came --routes lab/routes/hole --seconds 200 --out lab/out/hole
-- You stand in a corner of the hall. NIGHT, TRIP: where. MOST: how many passes. HIGH: camera height over the floor, NEAR: how far from the hole.
local NIGHT, TRIP, MOST, HIGH, NEAR = 2, 3, 4, 4.8, 10
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local Hole = require(RS.Shared.Sim.Hole)
	local ask = RS.Remotes.Ask
	local function wait(f, max) local t = os.clock() while not f() and os.clock() - t < (max or 30) do task.wait(0.03) end return f() end
	local function key(k, s) print("LAB_CMD key " .. k .. " " .. (s or 0.07)) end
	local function walk(s) print("LAB_CMD keydown W") task.wait(s) print("LAB_CMD keyup W") task.wait(0.2) end
	local cam = workspace.CurrentCamera
	local v3 = Vector3.new
	wait(function() return Watch.state == "title" end, 40)
	wait(function() return Lab.find("Play") end, 30) task.wait(1)
	if NIGHT > 1 then ask:FireServer("test", "nights", NIGHT - 1) task.wait(1.5) end
	Lab.click("Play")
	wait(function() return Watch.state == "in" end, 30) task.wait(1.2)
	Lab.log("NIGHT", Watch.world.plan.night)
	walk(1.2)
	ask:FireServer("test", "trip", TRIP)
	task.wait(1)
	if Watch.state == "choose" then wait(function() return Lab.find("OneMore") end, 5) task.wait(0.6) key("E") end
	wait(function() return Watch.state == "in" end, 6) task.wait(0.6)
	walk(1.1)
	local w = Watch.world
	local root = Lab.root()
	root.Anchored = true
	-- to the corner of the hall that is farthest from everybody's way
	local hall, best, spot = w.plan.rooms[1], -1, nil
	for _, x in { hall.x * 10 + 2, (hall.x + hall.w) * 10 - 2 } do for _, z in { hall.z * 10 + 2, (hall.z + hall.d) * 10 - 2 } do
		local far = 99
		for _, l in w.lines do for _, r in l.walk do far = math.min(far, math.sqrt((r[2] - x) ^ 2 + (r[3] - z) ^ 2)) end end
		if far > best then best, spot = far, v3(x, 0, z) end
	end end
	for _ = 1, 30 do
		local at = root.Position - w.origin
		local go = (spot - at) * v3(1, 0, 1)
		if go.Magnitude < 0.5 then break end
		root.CFrame += go.Unit * math.min(2, go.Magnitude)
		task.wait(0.17)
	end
	Lab.log("CORNER", spot, best)
	local seen = 0
	task.spawn(function() while true do while seen < #Watch.beats do seen += 1 local b = Watch.beats[seen] local d = b.detail
		if type(d) == "table" and (b.what == "broken" or b.what == "crack") then Lab.log("BEAT", b.what, d.k, d.other, math.floor(d.x), math.floor(d.z), d.hole and "HOLE hand " .. d.hole.hand or "") elseif type(d) ~= "table" then Lab.log("BEAT", b.what, d) end end task.wait(0.05) end end)
	local params = RaycastParams.new() params.FilterDescendantsInstances = { Lab.player.Character }
	local function place(l, k, ahead)
		local t = w.now + ahead - l.began - 15 * k
		local d = l.dolls[k]
		local i = math.max(2, d.walker.at)
		while l.path[i] and l.path[i][1] < t do i += 1 end
		local r = l.path[i]
		return r and v3(r[2], 0, r[3])
	end
	local taken, last = 0, {}
	-- while the picture is slowed down the server runs on: what it says waits until the picture has caught up
	local held = nil
	local hear = getmetatable(w).__index.hear
	w.hear = function(self, topic, d)
		if held and (topic == "broken" or topic == "leave" or topic == "crack" or topic == "heal") then table.insert(held, { topic, d }) else hear(self, topic, d) end
	end
	-- the hole alone, as you see it when you walk up to it
	local alone = {}
	local function quiet()
		for i, h in w.holes do
			local free = true
			for _, l in w.lines do for _, d in l.dolls do free = free and (d.pos - v3(h.x, 0, h.z)).Magnitude > 16 end end
			if free and not alone[i] and w.scars[i].still then
				alone[i] = true
				local a = h.yaw + math.pi / 2
				local at = w.origin + v3(h.x, 0, h.z)
				cam.CameraType = Enum.CameraType.Scriptable
				cam.FieldOfView = 70
				cam.CFrame = CFrame.lookAt(at + v3(math.sin(a), 0, math.cos(a)) * 9 + v3(0, 4.6, 0), at + v3(0, 0.5, 0))
				task.wait(0.25) Lab.shot("hole" .. i) task.wait(0.5)
				return
			end
		end
	end
	local t0 = os.clock()
	while taken < MOST and os.clock() - t0 < 150 and Watch.state == "in" do
		task.wait()
		quiet()
		for _, l in w.lines do for k, a in l.dolls do for m, b in l.dolls do
			if k < m and a.here and b.here and taken < MOST then
				local p, q = place(l, k, 1.1), place(l, m, 1.1)
				local h = p and q and (p - q).Magnitude < 5 and Hole.at(w.holes, (p.X + q.X) / 2, (p.Z + q.Z) / 2, 5)
				if h and os.clock() - (last[k .. ":" .. m] or 0) > 8 then
					last[k .. ":" .. m] = os.clock()
					taken += 1
					Lab.log("PASS", taken, k, m, "at", math.floor(h.x), math.floor(h.z), "hand", h.hand)
					local at = w.origin + v3(h.x, 0, h.z)
					local dir, far = v3(1, 0, 0), -1
					for i = 0, 23 do local d = v3(math.cos(i / 12 * math.pi), 0, math.sin(i / 12 * math.pi)) local hit = workspace:Raycast(at + v3(0, 4.5, 0), d * NEAR, params) local n = hit and hit.Distance or NEAR if n > far + 0.3 then far = n dir = d end end
					cam.CameraType = Enum.CameraType.Scriptable
					cam.FieldOfView = 66
					cam.CFrame = CFrame.lookAt(at + dir * (far - 0.8) + v3(0, HIGH, 0), at + v3(0, 2.2, 0))
					local from = w.now
					held = {}
					for i = 1, 11 do
						w.rush = { from = w.now, at = from + 0.5 + i * 0.11, t = os.clock(), over = 0.06 }
						w.frozen = from + 0.5 + i * 0.11
						task.wait(0.12)
						if i % 2 == 1 or (i >= 4 and i <= 7) then Lab.shot(string.format("p%d_%02d", taken, i)) task.wait(0.25) end
					end
					w.frozen, w.rush = nil, nil
					local list = held
					held = nil
					for _, e in list do hear(w, e[1], e[2]) end
				end
			end
		end end end
	end
	for i, h in w.holes do Lab.log("HOLES", i, math.floor(h.x), math.floor(h.z), h.hand) end
	Lab.log("END", Watch.state, taken)
end
