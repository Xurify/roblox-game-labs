-- Do your best height, the part you kept and the view you chose survive leaving and coming back? Is the new yard clean?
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
	local function state(tag)
		local left = 0
		for _, d in workspace.Debris:GetChildren() do if d:IsA("Model") then left += 1 end end
		Lab.log("STATE", tag, "cockpit", workspace:FindFirstChild("Cab") ~= nil, "pieces of an older climb", left)
	end
	local e = os.clock() + 14
	repeat task.wait(0.05) until Lab.find("OpenBox") or os.clock() > e
	Lab.wait(0.6) Lab.key("Return")
	local inBay = os.clock() + 14 repeat task.wait(0.1) until Lab.find("ClimbIn") or os.clock() > inBay Lab.wait(1) Lab.key("E") -- through the garage: climb in
	e = os.clock() + 10
	repeat task.wait(0.05) until rung >= 1 or os.clock() > e
	Lab.key("V") Lab.wait(0.8) state("after V")
	for i = 1, 2 do
		e = os.clock() + 12
		repeat task.wait(0.05) until rung >= i or os.clock() > e
		Lab.wait(2) remotes.Tester:FireServer("climb", "next") Lab.wait(1)
		for _ = 1, 4 do Lab.key("E") Lab.wait(0.5) end
	end
	Lab.wait(1) remotes.Tester:FireServer("climb", "lose")
	e = os.clock() + 10
	repeat task.wait(0.1) until over or os.clock() > e
	Lab.wait(1.5) Lab.shot("lose") Lab.key("One") Lab.wait(1.6) state("next climb") Lab.wait(0.8)
	remotes.Tester:FireServer("rejoin", "overnight") Lab.wait(4) state("after rejoining") Lab.shot("back")
	remotes.Action:FireServer("climb") Lab.wait(3) state("again") Lab.shot("again")
	Lab.finish()
end
