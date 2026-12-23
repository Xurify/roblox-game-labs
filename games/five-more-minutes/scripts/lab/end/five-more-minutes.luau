-- Straight to the end of a round: holds a sheep, lets the alarm ring, and takes pictures of home.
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
	local ask = game.ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask")
	local function wait(phase, max)
		local t0 = os.clock()
		while Watch.phase ~= phase and os.clock() - t0 < max do
			task.wait(0.05)
		end
		Lab.log("PHASE", Watch.phase)
	end
	wait("home", 60)
	task.wait(2.5)
	Lab.shot("home0")
	for _ = 1, 4 do
		Lab.key("D", 0.06)
	end
	task.wait(0.5)
	Lab.shot("turned")
	Lab.key("E", 0.08)
	wait("dream", 20)
	task.wait(0.6)
	Lab.shot("dream")
	ask:FireServer("test", "hold", "sheep")
	task.wait(1.2)
	ask:FireServer("test", "ring")
	task.wait(6)
	Lab.shot("ring")
	wait("home", 25)
	task.wait(0.5)
	Lab.shot("sewn")
	task.wait(1.6)
	Lab.shot("end")
	Lab.audit("end")
	Lab.click("Settings")
	task.wait(1.6)
	Lab.shot("settings")
	Lab.click("Back")
	task.wait(1)
	Lab.finish()
end
