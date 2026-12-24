-- Every layer in two directions, and the alarm.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	task.spawn(function() -- past the title
		while Watch.phase ~= "title" do
			task.wait(0.1)
		end
		task.wait(3)
		require(client.Ui.Title).play()
	end)
	local Eye = require(client.Eye)
	local ask = game.ReplicatedStorage:WaitForChild("Remotes", 20):WaitForChild("Ask", 20)
	local t0 = os.clock()
	while Watch.phase ~= "home" and os.clock() - t0 < 90 do
		task.wait()
	end
	Lab.log("HOME after", string.format("%.1f", os.clock()))
	ask:FireServer("turn", 180)
	task.wait(2.5)
	Lab.shot("home")
	for name, sec in require(client.Look.Cloth).took do
		Lab.log("PAINT", name, string.format("%.1f", sec))
	end
	Lab.key("E", 0.08)
	while Watch.phase ~= "fall" and os.clock() - t0 < 120 do
		task.wait()
	end
	local f0 = os.clock()
	for i, s in { 4.4, 5.2, 6, 6.8 } do
		while os.clock() - f0 < s do
			task.wait()
		end
		task.spawn(Lab.shot, "sink-" .. i)
	end
	while Watch.phase ~= "dream" and os.clock() - t0 < 140 do
		task.wait()
	end
	task.wait(0.6)
	local function look(name, yaw, pitch, far)
		Eye.yaw, Eye.pitch, Eye.far = yaw, pitch or -0.2, far or 15
		task.wait(0.9)
		Lab.shot(name)
	end
	look("north", 0, -0.12)
	look("lamp", 0.55, -0.02)
	local function reach(phase, sec)
		local t1 = os.clock()
		while Watch.phase ~= phase and os.clock() - t1 < sec do
			task.wait()
		end
	end
	for i = 2, 5 do
		if Watch.phase ~= "dream" then
			-- somebody tucked you in: sleep again and go straight back down
			reach("home", 25)
			task.wait(3)
			ask:FireServer("turn", 180)
			Lab.key("E", 0.08)
			reach("dream", 40)
			for _ = 3, i do
				ask:FireServer("test", "layer")
				task.wait(0.4)
			end
		end
		ask:FireServer("test", "layer")
		task.wait(1.3)
		look("roll-" .. i, i * 1.1, -0.35)
		task.wait(2.4)
		look("deep" .. i .. "-a", i * 1.1, -0.1)
		look("deep" .. i .. "-b", i * 1.1 + 2.2, -0.12)
		if Watch.phase ~= "dream" then
			Lab.log("woke early in layer", i)
		end
	end
	ask:FireServer("test", "hold", "teapot")
	task.wait(0.3)
	ask:FireServer("test", "ring")
	task.wait(3)
	look("ring-1", 2.6, -0.05)
	look("ring-2", 0.6, 0)
	Lab.log("fps", Lab.fps(1))
end
