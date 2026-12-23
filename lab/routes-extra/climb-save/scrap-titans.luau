-- Does your best height and the part you kept survive leaving and coming back?
return function(Lab)
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local rung, over, last = 0, false, {}
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "mode" then Lab.log("MODE", p.mode) end
		if topic == "climb" then
			if p.event == "foe" then rung = p.rung end
			if p.event == "start" then last = p Lab.log("CLIMB start height", p.height, "best", p.best) end
		elseif topic == "climbend" then over = true Lab.log("END height", p.height, "best", p.best) end
	end)
	local e = os.clock() + 14
	repeat task.wait(0.05) until Lab.find("OpenBox") or os.clock() > e
	Lab.wait(0.6) Lab.key("Return")
	for i = 1, 2 do
		e = os.clock() + 12
		repeat task.wait(0.05) until rung >= i or os.clock() > e
		Lab.wait(2) remotes.Tester:FireServer("climb", "next") Lab.wait(1)
		for _ = 1, 4 do Lab.key("E") Lab.wait(0.5) end
	end
	Lab.wait(1) remotes.Tester:FireServer("climb", "lose")
	e = os.clock() + 10
	repeat task.wait(0.1) until over or os.clock() > e
	Lab.wait(1.5) Lab.shot("lose") Lab.key("One") Lab.wait(3)
	remotes.Tester:FireServer("rejoin", "overnight") Lab.wait(4) Lab.shot("back")
	remotes.Action:FireServer("climb") Lab.wait(3) Lab.shot("again")
	Lab.finish()
end
