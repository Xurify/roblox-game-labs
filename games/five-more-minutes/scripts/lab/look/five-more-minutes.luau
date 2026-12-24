-- Pictures only: the room, both journeys frame by frame, every layer in several directions, the alarm.
-- Uses the tester to jump, so it plays one dream of 3:00 in a minute. Not proof that the round works (see ../five-more-minutes.luau).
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
	local Dreamland = require(client.Look.Dreamland)
	local Tuckers = require(client.Look.Tuckers)
	local ask = game.ReplicatedStorage:WaitForChild("Remotes", 20):WaitForChild("Ask", 20)
	task.spawn(function()
		local tag = Lab.player.PlayerGui:WaitForChild("Offer", 60)
		if tag then
			tag.AlwaysOnTop = false
		end
	end)
	local function reach(phase, max)
		local t0 = os.clock()
		while Watch.phase ~= phase and os.clock() - t0 < max do
			task.wait()
		end
		if Watch.phase ~= phase then
			Lab.log("NEVER", phase, "still", Watch.phase)
		end
		return Watch.phase == phase
	end
	local function film(name, list) -- pictures at these seconds from now
		local t0 = os.clock()
		for i, s in list do
			while os.clock() - t0 < s do
				task.wait()
			end
			task.spawn(Lab.shot, string.format("%s-%d", name, i))
		end
	end
	local function look(name, yaw, pitch, far)
		Eye.yaw, Eye.pitch, Eye.far = yaw, pitch or -0.2, far or 15
		task.wait(0.9)
		Lab.shot(name)
	end
	Lab.shot("boot")
	reach("home", 90)
	Lab.log("HOME after", string.format("%.1f", os.clock()))
	film("open", { 0.2, 0.9, 1.8, 3 })
	task.wait(1.5)
	ask:FireServer("test", "best", 90)
	ask:FireServer("turn", 180)
	task.wait(1)
	Lab.shot("home")
	Lab.key("E", 0.08)
	reach("fall", 12)
	film("fall", { 0.4, 0.9, 1.5, 2.1, 2.8, 3.6, 4.4, 5.2, 6, 6.8 })
	if not reach("dream", 20) then
		return
	end
	task.wait(1)
	look("d1-north", 0, -0.12)
	look("d1-west", 1.2, -0.1)
	look("d1-south", 3.14, -0.12)
	look("d1-east", -1.3, -0.1)
	look("d1-near", 0.4, -0.75, 12)
	ask:FireServer("test", "come")
	task.wait(1.2)
	do
		local k, r = Tuckers.list[1], Lab.root()
		if k and r then
			local d = Vector3.new(k.x, 0, k.z) - (r.Position - Watch.origin)
			look("tucker", math.atan2(-d.X, -d.Z) + 0.25, -0.02)
		end
	end
	ask:FireServer("test", "hold", "moon")
	look("moon", 0.5, -0.15)
	for i = 2, 6 do
		ask:FireServer("test", "layer")
		task.wait(1.6)
		look("d" .. i .. "-a", i * 1.1, -0.1)
		if i == 3 then
			ask:FireServer("test", "hold", "whale")
			look("whale", 2, -0.2, 13)
		end
		if Watch.phase ~= "dream" then
			Lab.log("woke early in layer", i)
			break
		end
	end
	ask:FireServer("test", "hold", "teapot")
	task.wait(0.3)
	ask:FireServer("test", "ring")
	task.wait(3)
	look("ring-1", 2.6, -0.05)
	look("ring-2", 0.6, 0)
	if reach("wake", 30) then
		film("rise", { 0.3, 0.8, 1.3, 1.8, 2.3, 2.7, 3.1, 3.5, 4, 4.6 })
	end
	reach("home", 20)
	task.wait(0.6)
	Lab.shot("back")
	ask:FireServer("test", "all")
	ask:FireServer("test", "guest", true)
	task.wait(5)
	Lab.shot("all")
	local mem = game:GetService("Stats"):GetTotalMemoryUsageMb()
	Lab.log("MEMORY", string.format("%.0f MB", mem))
	Lab.log("fps", Lab.fps(3))
	Lab.wait(1)
end
