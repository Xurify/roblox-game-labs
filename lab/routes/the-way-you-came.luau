-- Plays with real keys: arrows turn, W walks, Shift runs, E uses. A calm player who finds the key, watches it walk
-- across the courtyard, takes the other way back, climbs, and does the next floor too.
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local Walk = require(RS.Shared.Sim.Walk)
	local House = require(RS.Shared.Sim.House)
	local Config = require(RS.Shared.Config)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local cam = workspace.CurrentCamera
	local function mark(...) Lab.log("T", ...) end
	local down = {}
	local function hold(k, on)
		if (down[k] or false) ~= on then
			down[k] = on
			print("LAB_CMD " .. (on and "keydown " or "keyup ") .. k)
		end
	end
	local function free() for k in down do hold(k, false) end end
	local function state(want, max)
		local t = os.clock()
		while Watch.state ~= want and os.clock() - t < (max or 30) do task.wait(0.05) end
		return Watch.state == want
	end
	local function face(at, tol, max)
		local t = os.clock()
		while os.clock() - t < (max or 2.5) do
			local rel = cam.CFrame:PointToObjectSpace(Vector3.new(at.X, cam.CFrame.Y, at.Z))
			local yaw = math.atan2(rel.X, -rel.Z)
			hold("Right", yaw > (tol or 0.06)) hold("Left", yaw < -(tol or 0.06))
			if math.abs(yaw) <= (tol or 0.06) then break end
			task.wait()
		end
		hold("Left", false) hold("Right", false)
	end
	local R = { mark = mark, hold = hold, free = free, state = state, face = face, Watch = Watch, Config = Config, shots = {} }
	local lastE = 0
	local function press()
		if os.clock() - lastE > 0.5 then lastE = os.clock() print("LAB_CMD key E 0.07") return true end
	end
	R.press = press
	-- walks to a spot in the house, switching on lamps on the way and opening doors
	local function to(w, opt)
		local t, lastP, stuckAt = os.clock(), nil, os.clock()
		while os.clock() - t < 14 do
			if Watch.state ~= "floor" or not Watch.built then free() return false end
			local root = Lab.root()
			if not root then return false end
			local goal = Watch.built.origin + Vector3.new(w.x, 0, w.z)
			local flat = (goal - root.Position) * Vector3.new(1, 0, 1)
			if flat.Magnitude < (opt and opt.near or 1.3) then break end
			local rel = cam.CFrame:PointToObjectSpace(Vector3.new(goal.X, cam.CFrame.Y, goal.Z))
			local yaw = math.atan2(rel.X, -rel.Z)
			hold("Right", yaw > 0.07) hold("Left", yaw < -0.07)
			hold("W", math.abs(yaw) < 0.55)
			local tg = Watch.target
			if tg and tg.what == "lamp" and not Watch.built.lamps[tg.id].on and not (opt and opt.dark) then
				if press() then R.lamps = (R.lamps or 0) + 1 if R.lamps == 1 then mark("first action") end end
			end
			if lastP and (root.Position - lastP).Magnitude > 0.5 then stuckAt = os.clock() lastP = root.Position end
			lastP = lastP or root.Position
			if os.clock() - stuckAt > 2.5 then mark("STUCK", w.x, w.z, "at", root.Position - Watch.built.origin) stuckAt = os.clock() hold("S", true) task.wait(0.4) hold("S", false) end
			task.wait()
		end
		return true
	end
	R.to = to
	local function here()
		local p = Lab.root().Position - Watch.built.origin
		return { x = p.X, z = p.Z }
	end
	R.here = here
	local function open(id)
		local b = Watch.built
		local leaf = b and b.doors[id]
		if not leaf or leaf.open then return end
		hold("W", false)
		face(leaf.at, 0.2)
		for _ = 1, 5 do
			local tg = Watch.target
			if tg and tg.what == "door" and tg.id == id then print("LAB_CMD key E 0.07") end
			local t = os.clock()
			while os.clock() - t < 0.7 and not leaf.open do task.wait() end
			if leaf.open then break end
			face(leaf.at, 0.1)
		end
		if not leaf.open then mark("door would not open", id) end
		task.wait(0.25)
	end
	-- follows the solver's route
	local function follow(toRoom, spot, cost, opt)
		local b = Watch.built
		local h = b.house
		local p = here()
		local room = House.roomAt(h, p.x, p.z)
		local route = room and Walk.route(h, room.id, p, toRoom, spot, cost)
		if not route then mark("no route") return false end
		local n = 0
		for i, w in route.ways do
			for _, id in route.doors do
				local d = h.doors[id]
				if d.style == "door" and math.abs(d.x - w.x) < 0.1 and math.abs(d.z - w.z) < 0.1 then open(id) n += 1 end
			end
			if opt and opt.each then opt.each(i, w, #route.ways) end
			-- the last spot is the thing itself: stop in front of it
			local o = { near = if i == #route.ways then 3.2 else nil, dark = opt and opt.dark }
			if not to(w, o) then return false, route end
		end
		hold("W", false)
		return true, route
	end
	R.follow = follow
	function R.key()
		local b = Watch.built
		local h = b.house
		if b.lift then
			face(b.lift.cord, 0.1)
			for _ = 1, 4 do
				if b.lift.pulled then break end
				print("LAB_CMD key E 0.07") task.wait(0.6)
			end
			mark("cord pulled", tostring(b.lift.pulled), "clock", workspace:GetServerTimeNow() - Watch.began)
			local s = b.origin + Vector3.new(h.start.x, 0, h.start.z)
			face(s, 0.05)
			local t, n = os.clock(), 0
			while not b.lift.here and os.clock() - t < 60 do
				task.wait(0.1)
				local it
				for _, x in Watch.behind do it = x end
				if it and it.here and n < 4 and os.clock() - (R.sawAt or 0) > 2.2 then
					R.sawAt = os.clock() n += 1
					mark("across", it.pos)
					Lab.shot("across_" .. n)
				end
			end
			mark("lift here", workspace:GetServerTimeNow() - Watch.began)
		end
		for _ = 1, 6 do
			if Watch.hasKey then break end
			local k = b.key and b.key.PrimaryPart
			if k then face(k.Position, 0.1) end
			print("LAB_CMD key E 0.07") task.wait(0.5)
		end
		mark("key", tostring(Watch.hasKey), "clock", workspace:GetServerTimeNow() - Watch.began)
	end
	function R.finish(route)
		local h = Watch.built.house
		local cost = {}
		for _, id in route.doors do if not h.doors[id].wing then cost[id] = 300 end end
		follow(h.exit.room, h.exit, cost)
		if Watch.state ~= "floor" then return end
		local door
		for _, d in h.doors do if d.lock == "stairs" then door = d end end
		Lab.shot("stairdoor" .. Watch.floor)
		open(door.id)
		hold("W", true)
		to({ x = door.x + door.nx * 5, z = door.z + door.nz * 5 }, { dark = true })
		free()
		local t = os.clock()
		while Watch.state == "floor" and os.clock() - t < 5 do task.wait(0.05) end
		mark("floor done", Watch.floor, "clock", workspace:GetServerTimeNow() - Watch.began)
	end
	function R.landing(tag)
		if not state("replay", 12) then mark("no replay, state", Watch.state) end
		task.wait(3.2) Lab.shot("replay_" .. tag .. "a")
		state("line", 14) task.wait(1.6) Lab.shot("replay_" .. tag .. "b")
		local l = Lab.find("Line")
		mark("LINE", l and l.Text)
		if not state("climb", 14) then return end
		local land = Watch.landing
		task.wait(0.3) Lab.shot("landing_" .. tag)
		local function walk(x, z)
			local t = os.clock()
			while os.clock() - t < 9 and Watch.state == "climb" do
				local goal = land.origin + Vector3.new(x, 0, z)
				local flat = (goal - Lab.root().Position) * Vector3.new(1, 0, 1)
				if flat.Magnitude < 1.4 then break end
				local rel = cam.CFrame:PointToObjectSpace(Vector3.new(goal.X, cam.CFrame.Y, goal.Z))
				local yaw = math.atan2(rel.X, -rel.Z)
				hold("Right", yaw > 0.07) hold("Left", yaw < -0.07) hold("W", math.abs(yaw) < 0.5)
				task.wait()
			end
		end
		local p = Lab.root().Position - land.origin
		if p.X > 15 then walk(25, 26) end
		walk(5, 27) walk(2.6, 35) walk(12, 35) walk(23, 35) walk(26, 36) walk(26, 46)
		free()
		state("floor", 6)
		mark("on floor", Watch.floor, Watch.state)
	end
	function R.signs()
		local from, last, worst, first = Watch.began + 60, nil, 0, nil
		local kinds = {}
		for _, s in Watch.signs do
			kinds[s.kind] = (kinds[s.kind] or 0) + 1
			if s.t >= Watch.began then first = first or s.t - Watch.began if last then worst = math.max(worst, s.t - last) end last = s.t end
		end
		local k = {}
		for a, n in kinds do table.insert(k, a .. "=" .. n) end
		mark("SIGNS floor", Watch.floor, "first", first, "longest gap", worst, table.concat(k, " "))
	end
	local t0 = os.clock()
	task.wait(2) Lab.shot("title")
	print("LAB_CMD key Return 0.1")
	if not state("floor", 25) then print("LAB_CMD key E 0.1") state("floor", 20) end
	local started = os.clock()
	mark("in the house after", started - t0, "load s", Watch.loads[1])
	task.spawn(function()
		local Furniture = require(client:WaitForChild("House", 5):WaitForChild("Furniture", 5))
		while not Furniture.loaded do task.wait(0.2) end
		mark("all furniture carved, longest slice ms", Furniture.longest * 1000)
	end)
	task.wait(1.2) Lab.shot("start")
	-- The lab keeps the mouse free, so it can't feel this one: a Modal button frees it even inside a hidden list.
	for _, d in Lab.gui:GetDescendants() do
		if d:IsA("GuiButton") and d.Modal and d.Visible then error("the mouse can't turn you: " .. d:GetFullName() .. " is Modal") end
	end
	local b = Watch.built
	-- the stairs are seen first
	local ok, route = follow(b.house.key.room, b.house.key, nil, { each = function(i, _, n)
		if i == 4 or i == 6 then Lab.shot("hall_" .. i) end
		-- the key's room, from its door
		if i == n then
			hold("W", false)
			face(b.origin + Vector3.new(b.house.key.x, 0, b.house.key.z), 0.08)
			Lab.shot("keyroom")
		end
	end })
	mark("at the key", ok, "clock", workspace:GetServerTimeNow() - Watch.began)
	R.key()
	R.finish(route)
	R.signs()
	mark("floor 1 took", os.clock() - started)
	R.landing("1")
	-- second floor: the same, in the dark places too
	b = Watch.built
	if b and Watch.state == "floor" then
		mark("floor", Watch.floor, b.house.plan, b.house.mood, "load s", Watch.loads[#Watch.loads])
		local n = 0
		ok, route = follow(b.house.key.room, b.house.key, nil, { each = function(i)
			if i % 6 == 3 and n < 4 then n += 1 Lab.shot("two_" .. n) end
		end })
		Lab.shot("two_key")
		R.key()
		R.finish(route)
		R.landing("2")
	end
	free()
	mark("end, state", Watch.state, "floor", Watch.floor)
end
