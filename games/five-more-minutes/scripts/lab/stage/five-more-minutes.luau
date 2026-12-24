-- The first look over the dream, again and again: the end of the way down, then the land from where you stand, in several
-- directions, then she comes. About a minute and a half.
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
	look("west", 1.5, -0.12)
	look("south", 3.14, -0.12)
	look("east", -1.4, -0.12)
	look("near", 0.4, -0.8, 12)
	-- she comes: from far, close, and what her hands do
	local Tuckers = require(client.Look.Tuckers)
	ask:FireServer("test", "come")
	task.wait(1.4)
	local function her(name, side, pitch, far)
		local k, r = Tuckers.list[1], Lab.root()
		if k and r then
			local d = Vector3.new(k.x, 0, k.z) - (r.Position - Watch.origin)
			Eye.yaw, Eye.pitch, Eye.far = math.atan2(-d.X, -d.Z) + side, pitch, far or 15
			task.wait(0.25)
			Lab.shot(name)
		end
	end
	her("her-1", 0.3, 0)
	her("her-2", 0.35, 0.02)
	her("her-3", 0.4, 0.05)
	for i = 1, 6 do
		if Watch.phase == "dream" then
			her("arms-" .. i, 0.4, 0.02, 17)
		end
	end
	Lab.log("fps with her", Lab.fps(1))
end
