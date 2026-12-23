-- How long from her arms to walking again, when E is pressed on the way up. Half a minute.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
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
	reach("home", 60)
	task.wait(2)
	Lab.key("E", 0.08)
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
