-- You, close by: from behind, from the front, and twelve pictures while you run.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local Eye = require(client.Eye)
	local t0 = os.clock()
	local function reach(phase)
		while Watch.phase ~= phase and os.clock() - t0 < 140 do
			task.wait()
		end
	end
	reach("home")
	task.wait(2)
	Lab.key("E", 0.08)
	reach("dream")
	Eye.yaw = 2.2 -- open land, no pillow in the way
	Eye.far = 10
	Eye.pitch = -0.3
	task.wait(1.2)
	print("LAB_CMD keydown W")
	task.wait(1.4)
	for i = 1, 12 do
		task.spawn(Lab.shot, string.format("run-%02d", i))
		task.wait(0.4)
	end
	print("LAB_CMD keyup W")
	task.wait(0.8)
	Lab.shot("behind")
	Eye.yaw += 2.6
	task.wait(0.8)
	Lab.shot("front")
end
