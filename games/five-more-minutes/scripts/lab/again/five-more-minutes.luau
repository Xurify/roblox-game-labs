-- How long from her arms to walking again, when E is pressed on the way up. Half a minute.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	task.spawn(function() -- past the title
		local Title = require(client.Ui.Title)
		while Watch.phase ~= "title" do
			task.wait(0.1)
		end
		task.wait(3)
		Title.play()
	end)
	local ask = game.ReplicatedStorage:WaitForChild("Remotes", 20):WaitForChild("Ask", 20)
	local function reach(phase, max)
		for _ = 1, max * 20 do
			if Watch.phase == phase then
				return true
			end
			task.wait(0.05)
		end
		Lab.log("NEVER", phase, "still", Watch.phase)
		return false
	end
	game:GetService("UserInputService").InputBegan:Connect(function(i, taken)
		if i.KeyCode == Enum.KeyCode.E then
			local act = Lab.player.PlayerGui:FindFirstChild("HomeKeys")
			Lab.log("E arrives", "taken", tostring(taken), "context on", tostring(act and act.Enabled), Watch.phase)
		end
	end)
	reach("home", 60)
	task.wait(1)
	for i = 1, 8 do -- which of these early presses counts?
		if Watch.phase == "home" then
			Lab.log("press", i)
			Lab.key("E", 0.08)
			task.wait(0.4)
		end
	end
	reach("dream", 14)
	task.wait(3.5)
	ask:FireServer("test", "caught")
	local t0 = os.clock()
	reach("wake", 8)
	task.wait(2.3)
	Lab.key("E", 0.08)
	reach("fall", 4)
	Lab.shot("again")
	reach("dream", 12)
	Lab.log("AGAIN", string.format("%.1f s from her arms to walking", os.clock() - t0))
end
