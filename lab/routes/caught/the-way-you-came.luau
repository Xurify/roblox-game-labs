-- Stands still at the end of a long hall and lets it come: its lamps go out one by one, then it is there.
-- Run with: python lab/playtest.py the-way-you-came --routes lab/routes/caught --out lab/out/play-caught
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local Shared = RS:WaitForChild("Shared", 20)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local Config = require(Shared.Config)
	local cam = workspace.CurrentCamera
	local function mark(...) Lab.log("T", ...) end
	local down = {}
	local function hold(k, on)
		if (down[k] or false) ~= on then down[k] = on print("LAB_CMD " .. (on and "keydown " or "keyup ") .. k) end
	end
	local function state(want, max)
		local t = os.clock()
		while Watch.state ~= want and os.clock() - t < max do task.wait(0.03) end
		return Watch.state == want
	end
	local lastE = 0
	local function to(x, z, lamps)
		local t = os.clock()
		while os.clock() - t < 20 and Watch.state == "floor" and Watch.built do
			local goal = Watch.built.origin + Vector3.new(x, 0, z)
			if ((goal - Lab.root().Position) * Vector3.new(1, 0, 1)).Magnitude < 1.3 then break end
			local rel = cam.CFrame:PointToObjectSpace(Vector3.new(goal.X, cam.CFrame.Y, goal.Z))
			local yaw = math.atan2(rel.X, -rel.Z)
			hold("Right", yaw > 0.07) hold("Left", yaw < -0.07) hold("W", math.abs(yaw) < 0.5)
			local tg = Watch.target
			if lamps and tg and tg.what == "lamp" and not Watch.built.lamps[tg.id].on and os.clock() - lastE > 0.5 then
				lastE = os.clock() print("LAB_CMD key E 0.07")
			end
			task.wait()
		end
		hold("W", false) hold("Left", false) hold("Right", false)
	end
	local function face(at)
		local t = os.clock()
		while os.clock() - t < 3 do
			local rel = cam.CFrame:PointToObjectSpace(Vector3.new(at.X, cam.CFrame.Y, at.Z))
			local yaw = math.atan2(rel.X, -rel.Z)
			hold("Right", yaw > 0.05) hold("Left", yaw < -0.05)
			if math.abs(yaw) <= 0.05 then break end
			task.wait()
		end
		hold("Left", false) hold("Right", false)
	end
	Lab.shot("title_first")
	task.wait(4)
	Lab.shot("title")
	for _ = 1, 6 do
		task.wait(0.5)
		if Watch.state ~= "title" then break end
		print("LAB_CMD key Return 0.1")
		if state("floor", 4) then break end
	end
	if not state("floor", 10) then mark("never started", Watch.state) return end
	task.wait(1)
	to(45, 12) to(45, 25) to(82, 25, true) to(5.5, 25, true)
	face(Watch.built.origin + Vector3.new(80, 0, 25))
	mark("standing", workspace:GetServerTimeNow() - Watch.began)
	local shots = { 74, 58, 42, 28, 16, 9, 5 }
	while Watch.state == "floor" do
		local it
		for _, x in Watch.behind do it = x end
		if it and it.here and Lab.root() then
			local d = ((Watch.built.origin + it.pos - Lab.root().Position) * Vector3.new(1, 0, 1)).Magnitude
			if shots[1] and d < shots[1] and it.pos.X < 81 and workspace:GetServerTimeNow() - Watch.began > Config.Delay + 12 then
				Lab.shot("it_" .. shots[1])
				mark("it at", math.floor(d))
				table.remove(shots, 1)
			end
		end
		if workspace:GetServerTimeNow() - Watch.began > 150 then mark("it never came") break end
		task.wait()
	end
	mark("state", Watch.state, "clock", workspace:GetServerTimeNow() - Watch.began)
	Lab.shot("caught_now")
	task.wait(0.3) Lab.shot("caught")
	if state("replay", 12) then task.wait(3) Lab.shot("caught_replay") end
	state("line", 14) task.wait(1.4) Lab.shot("caught_line")
	local l = Lab.find("Line")
	mark("LINE", l and l.Text)
	state("climb", 14) task.wait(1) Lab.shot("caught_wake")
	mark("end, state", Watch.state, "floor", Watch.floor)
end
