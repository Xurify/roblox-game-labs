-- Tests the server alone: draws each night with plain parts and walks a real character through it.
-- Build without the client first: rojo build lab/out/rules/build/rules.project.json -o lab/out/rules/build/the-way-you-came.rbxl
-- python lab/playtest.py the-way-you-came --routes lab/routes/rules --builds lab/out/rules/build --seconds 260 --out lab/out/rules/run
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local RunService = game:GetService("RunService")
	local Shared = RS:WaitForChild("Shared", 20)
	local Bots = require(Shared.Sim.Bots)
	local Run = require(Shared.Sim.Run)
	local Night = require(Shared.Sim.Night)
	local Config = require(Shared.Config)
	local remotes = RS:WaitForChild("Remotes", 20)
	local ask, tell = remotes:WaitForChild("Ask", 10), remotes:WaitForChild("Tell", 10)
	local me = Lab.player
	local log, S = {}, { lines = {}, gate = 0, taken = {} }
	local function now() return workspace:GetServerTimeNow() end
	local folder
	local function part(x, y, z, w, h, d, c, solid)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.Size, p.Position, p.Color = true, solid ~= false, Vector3.new(w, h, d), S.origin + Vector3.new(x, y, z), c
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = folder
		return p
	end
	local function draw(n)
		if folder then folder:Destroy() end
		folder = Instance.new("Folder")
		folder.Parent = workspace
		part(n.start.x, -0.5, -20, 60, 1, 40, Color3.fromRGB(120, 90, 70))
		local grid = {}
		for _, r in n.rooms do
			for x = r.x, r.x + r.w - 1 do for z = r.z, r.z + r.d - 1 do grid[x * 1000 + z] = r.id end end
			part((r.x + r.w / 2) * 10, -0.5, (r.z + r.d / 2) * 10, r.w * 10, 1, r.d * 10, if r.kind == "court" then Color3.fromRGB(70, 120, 80) elseif r.id == n.person.room then Color3.fromHex(n.colour) else Color3.fromRGB(150, 130, 150))
		end
		local wall = Color3.fromRGB(230, 220, 200)
		local function gap(x, z)
			if math.abs(z) < 0.1 and math.abs(x - n.start.x) < 1 then return 3.5 end
			for _, d in n.doors do if math.abs(d.x - x) + math.abs(d.z - z) < 1 then return if d.style == "open" then 4.5 else 3 end end
			return 0
		end
		for key, id in grid do
			local x, z = key // 1000, key % 1000
			for _, s in { { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 } } do
				local o = grid[(x + s[1]) * 1000 + z + s[2]]
				if o ~= id and (not o or id < o) then
					local wx, wz = (x + 0.5 + s[1] / 2) * 10, (z + 0.5 + s[2] / 2) * 10
					local g = gap(wx, wz)
					for _, side in if g > 0 then { -1, 1 } else { 0 } do
						local len = if g > 0 then 5 - g else 10
						local mid = side * (g + len / 2)
						if s[1] ~= 0 then part(wx, 2, wz + mid, 1, 4, len, wall) else part(wx + mid, 2, wz, len, 4, 1, wall) end
					end
				end
			end
		end
		for _, b in n.blocks do part(b.x, b.h / 2, b.z, b.w, b.h, b.d, Color3.fromRGB(90, 60, 45)) end
		for _, l in { n.buttons, n.treasures, n.traps } do for _, b in l do part(b.x, 0.3, b.z, 1, 0.6, 1, Color3.fromRGB(240, 190, 60), false) end end
		if n.lever then part(n.lever.x, 3, n.lever.z, 1, 2, 1, Color3.fromRGB(255, 160, 0), false) end
		S.dolls = {}
	end
	tell.OnClientEvent:Connect(function(topic, d)
		table.insert(log, { topic = topic, d = d, t = now() })
		if topic ~= "line" and topic ~= "buttons" and topic ~= "players" and not (topic == "pick" and d.what == "button") then
			local s = topic
			if type(d) == "table" then for _, k in { "who", "owner", "k", "by", "what", "id", "pay", "row", "how", "most", "other", "snapped" } do if d[k] ~= nil then s ..= " " .. k .. "=" .. tostring(d[k]) end end end
			if d and d.back then s ..= string.format(" back in %.2f", d.back - now()) end
			Lab.log("TELL", s)
		end
		if topic == "hello" then S.hello = d
		elseif topic == "night" then
			S.plan, S.origin, S.lines, S.gate, S.out, S.person = d.plan, d.origin, {}, 0, nil, false
			local size = #game:GetService("HttpService"):JSONEncode(d.plan)
			Lab.log("night", d.plan.night, d.plan.name, "bytes", size)
			draw(d.plan)
			S.lane = Bots.lane(d.plan)
			S.way = Night.way(d.plan)
			S.s, S.off = -8, 0
			task.wait(0.2)
			ask:FireServer("built")
		elseif topic == "again" then S.lines, S.gate, S.person, S.s = {}, 0, false, -8 S.again = now()
		elseif topic == "go" then S.lines[d.owner] = { began = d.began, list = {}, gone = {} }
		elseif topic == "line" then local l = S.lines[d.owner] if l then for _, s in d.list do table.insert(l.list, s) end end
		elseif topic == "leave" then if S.lines[d.owner] then S.lines[d.owner].gone[d.k] = true end
		elseif topic == "broken" then S.lines[d.owner].gone[d.k] = true if d.other then S.lines[d.owner].gone[d.other] = true end
		elseif topic == "pick" and d.what == "person" then S.person = true
		elseif topic == "gate" then S.gate = d.till
		elseif topic == "caught" then S.caught = d S.caughtAt = now()
		elseif topic == "out" then S.out = d end
	end)
	-- dolls as red posts, and the touch rule
	local touched = 0
	S.near = 99
	RunService.Heartbeat:Connect(function()
		if not S.plan or not folder then return end
		local r = Lab.root()
		if not r then return end
		local p = r.Position - S.origin
		for owner, l in S.lines do
			for k = 1, 30 do
				local rel = now() - l.began - k * 15
				if rel < -0.6 then break end
				local post = S.dolls[k]
				if l.gone[k] or #l.list == 0 then
					if post then post:Destroy() S.dolls[k] = nil end
				else
					local x, z, yaw, i = Run.at(l.list, rel, l["c" .. k] or 1)
					l["c" .. k] = i
					if not post then post = part(x, 2.5, z, 2, 5, 1, Color3.fromRGB(220, 50, 40), false) S.dolls[k] = post end
					post.CFrame = CFrame.new(S.origin + Vector3.new(x, 2.5, z)) * CFrame.Angles(0, yaw, 0)
					if rel > 0 then S.near = math.min(S.near, math.sqrt((p.X - x) ^ 2 + (p.Z - z) ^ 2)) end
					if rel > 0 and Run.reached(p.X - x, p.Z - z, yaw) and now() - touched > 0.5 then
						touched = now()
						Lab.log("touch doll", k, "sent")
						ask:FireServer("touch", owner, k)
					end
				end
			end
		end
	end)
	-- walks along the yarn, `off` studs to the right of the way it goes
	local function walk(goal, dir, off, stop)
		local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
		local lane = S.lane
		local t0, last, lastAt = os.clock(), nil, os.clock()
		local start = S.again
		while os.clock() - t0 < 60 do
			local r = Lab.root()
			if not r or S.out or S.again ~= start or (stop and stop()) then break end
			if (dir == 1 and S.s >= goal) or (dir == -1 and S.s <= goal) then break end
			local i = math.clamp(math.floor(S.s * 2) + 1, 1, lane.n)
			local o = if dir == 1 then math.min(off, lane.right[i]) else -math.min(off, lane.left[i])
			local x, z = lane.x[i] + lane.nx[i] * o, lane.z[i] + lane.nz[i] * o
			if S.s < 0 then x, z = S.plan.start.x, S.s end
			local to = S.origin + Vector3.new(x, 0, z) - r.Position
			local flat = Vector3.new(to.X, 0, to.Z)
			if flat.Magnitude < 2.5 then S.s = math.clamp(S.s + dir * 0.5, -9, lane.length) end
			hum:Move(if flat.Magnitude > 0.2 then flat.Unit else Vector3.zero, false)
			if not last or (r.Position - last).Magnitude > 0.5 then last, lastAt = r.Position, os.clock() end
			if os.clock() - lastAt > 4 then Lab.log("STUCK at s", S.s, r.Position - S.origin) break end
			RunService.Heartbeat:Wait()
		end
		hum:Move(Vector3.zero, false)
	end
	local function above(name, high)
		local r = Lab.root()
		if r then Lab.cam(r.Position + Vector3.new(0, high or 90, -30), r.Position, 60) Lab.shot(name) Lab.cam() end
	end
	local function until_(f, max) local t = os.clock() while not f() and os.clock() - t < max do task.wait() end return f() end
	local function door() -- waits for the rhythm
		until_(function() local l = S.lines[me.UserId] return S.out or not l or Run.rhythm(l.began, now()) end, 16)
	end
	until_(function() return S.hello end, 20)
	Lab.log("hello nights", S.hello.profile.nights, "paint", S.hello.profile.paint, "home", S.hello.home)

	-- night 1: in, pick up, out, always on the right
	ask:FireServer("begin")
	until_(function() return S.plan end, 20)
	task.wait(1)
	local r = Lab.root()
	Lab.log("on the porch at", r.Position - S.origin, "looks", r.CFrame.LookVector, "speed", me.Character.Humanoid.WalkSpeed)
	above("n1_porch")
	walk(S.lane.length, 1, 1.5, function() return S.person end)
	Lab.log("person", tostring(S.person), "carry speed", me.Character.Humanoid.WalkSpeed, "after", now() - S.lines[me.UserId].began)
	above("n1_person")
	walk(100, -1, 3) above("n1_middle")
	walk(8, -1, 3) door() walk(-3, -1, 0)
	until_(function() return S.out end, 5)
	if S.out then Lab.log("OUT seconds", S.out.seconds, "buttons", S.out.buttons, "stars", tostring(S.out.stars[1]), tostring(S.out.stars[2]), tostring(S.out.stars[3]), "gift", S.out.gift, "best", tostring(S.out.best), "path", #S.out.routes[1].path, "nearest", S.near) end
	-- night 2: never looks. Caught, and back on the porch in 2.4 s
	S.plan = nil
	ask:FireServer("next")
	until_(function() return S.plan and S.lane end, 20) task.wait(0.8)
	walk(S.lane.length, 1, 1.5, function() return S.person end)
	ask:FireServer("use", "trap")
	S.caught = nil
	walk(6, -1, 3, function() return S.caught end)
	if not S.caught then Lab.log("not caught by itself") ask:FireServer("test", "caught") until_(function() return S.caught end, 3) end
	local from, again = S.caughtAt, S.again
	until_(function() return S.again ~= again end, 6)
	task.wait(0.15)
	Lab.log("back on the porch after", S.again - from, "at", Lab.root().Position - S.origin, "anchored", tostring(Lab.root().Anchored))
	walk(40, 1, 1.5)
	Lab.log("walked in again, s", S.s, "lines", tostring(S.lines[me.UserId] ~= nil))
	-- pause
	local began = S.lines[me.UserId].began
	ask:FireServer("pause", true) task.wait(3) ask:FireServer("pause", false) task.wait(0.4)
	for i = #log, 1, -1 do if log[i].topic == "pause" and not log[i].d.on then Lab.log("pause shift", log[i].d.shift) break end end
	-- caught and skipped
	ask:FireServer("test", "caught") until_(function() return S.caughtAt ~= from end, 3)
	again = S.again
	ask:FireServer("again") until_(function() return S.again ~= again end, 3)
	Lab.log("skip took", S.again - S.caughtAt)
	-- a cheat: jumps ahead, has to be put back
	task.wait(0.3) walk(20, 1, 1)
	local c = Lab.root()
	c.CFrame += Vector3.new(0, 0, 60) task.wait(1.2)
	Lab.log("after a jump of 60 the server has me at z", (Lab.root().Position - S.origin).Z)
	-- falls through the world
	c = Lab.root() c.CFrame += Vector3.new(0, -14, 0) task.wait(1)
	Lab.log("after a fall y", (Lab.root().Position - S.origin).Y)
	-- night 3: lever, wait, in
	S.plan, S.lane = nil, nil
	ask:FireServer("test", "night", 3)
	until_(function() return S.plan and S.lane end, 20) task.wait(0.8)
	local lever = S.way.lever
	walk(lever, 1, 0)
	local lp = S.origin + Vector3.new(S.plan.lever.x, 0, S.plan.lever.z)
	until_(function() local d = (lp - Lab.root().Position) * Vector3.new(1, 0, 1) if d.Magnitude < 5 then return true end me.Character.Humanoid:Move(d.Unit, false) return false end, 3)
	ask:FireServer("use", "lever") task.wait(0.2)
	Lab.log("lever pulled, gate open for", S.gate - now())
	local pulled = now()
	walk(S.way.gate - 5, 1, 1)
	Lab.log("at the gate after", now() - pulled)
	above("n3_gate")
	until_(function() return S.gate > now() end, 14)
	Lab.log("gate opened by my doll after", now() - pulled)
	walk(S.lane.length, 1, 1.5, function() return S.person end)
	above("n3_june")
	ask:FireServer("test", "win") until_(function() return S.out end, 4)
	if S.out then Lab.log("night 3 won by the tester, gift", S.out.gift, "jar", S.out.jar) end
	-- endless: how long does the server search?
	S.plan, S.lane = nil, nil
	local t = os.clock()
	ask:FireServer("test", "night", 8)
	until_(function() return S.plan and S.lane end, 30)
	Lab.log("night 8 there after", os.clock() - t)
	task.wait(0.6) above("n8_porch", 160)
	ask:FireServer("test", "gifts") ask:FireServer("test", "jar", 130) ask:FireServer("test", "rejoin") task.wait(0.6)
	Lab.log("after rejoin: nights", S.hello.profile.nights, "gifts", #S.hello.profile.gifts, "jar", S.hello.profile.jar, "paint", S.hello.profile.paint)
	ask:FireServer("test", "forget") task.wait(0.5)
	Lab.log("forgotten: nights", S.hello.profile.nights, "jar", S.hello.profile.jar)
end
