-- Movement in rows of twelve: the way down, how she walks and picks you up, how the things move.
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
	local Tuckers = require(client.Look.Tuckers)
	local ask = game.ReplicatedStorage:WaitForChild("Remotes", 20):WaitForChild("Ask", 20)
	local function reach(phase, sec)
		local t = os.clock()
		while Watch.phase ~= phase and os.clock() - t < sec do
			task.wait()
		end
		return os.clock()
	end
	local function row(name, from, every)
		for i = 1, 12 do
			local left = from + (i - 1) * every - os.clock()
			if left > 0 then
				task.wait(left)
			end
			task.spawn(Lab.shot, string.format("%s-%02d", name, i))
		end
	end
	reach("home", 90)
	ask:FireServer("turn", 180)
	task.wait(3)
	Lab.key("E", 0.08)
	row("down", reach("fall", 30) + 0.2, 0.62)
	reach("dream", 30)
	task.wait(0.5)
	-- she comes; the camera turns with her
	ask:FireServer("test", "come")
	local live = true
	task.spawn(function()
		while live and Watch.phase == "dream" and not Watch.caught do
			local k, r = Tuckers.list[1], Lab.root()
			if k and r then
				local d = Vector3.new(k.x, 0, k.z) - (r.Position - Watch.origin)
				Eye.yaw, Eye.pitch, Eye.far = math.atan2(-d.X, -d.Z) + 0.45, 0.04, 17
			end
			task.wait()
		end
	end)
	row("her", os.clock() + 0.6, 0.5)
	live = false
	reach("home", 25)
	task.wait(4)
	Lab.log("fps", Lab.fps(1))
end
