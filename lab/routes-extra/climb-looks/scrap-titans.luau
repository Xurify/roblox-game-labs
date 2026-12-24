-- THE CLIMB for the eye: the tester remote wrecks each foe, E bolts its arm on, and every stage is seen in both views.
-- Nothing here counts as a measurement of play. Use lab/routes/scrap-titans.luau for that.
return function(Lab)
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local rung, over, worn = 0, false, 0
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "climb" then
			if p.event == "foe" then rung = p.rung end
			if p.event == "bolt" then worn += 1 end
		elseif topic == "climbend" then over = true end
	end)
	Lab.shot("title")
	local e = os.clock() + 14
	repeat task.wait(0.05) until Lab.find("OpenBox") or os.clock() > e
	Lab.wait(0.8) Lab.shot("title2") Lab.key("Return")
	local inBay = os.clock() + 14 repeat task.wait(0.1) until Lab.find("ClimbIn") or os.clock() > inBay Lab.wait(1) Lab.key("E") -- through the garage: climb in
	for i = 1, 5 do
		e = os.clock() + 15
		repeat task.wait(0.05) until rung >= i or os.clock() > e
		Lab.wait(1.9) Lab.shot("look" .. i .. "_third")
		Lab.key("V") Lab.wait(0.6) Lab.shot("look" .. i .. "_cockpit")
		print("LAB_CMD keydown F") Lab.wait(0.5) Lab.shot("fire" .. i .. "_cockpit") print("LAB_CMD keyup F")
		if i % 2 == 1 then Lab.key("V") Lab.wait(0.4) end
		if i == 1 then -- back to the wall: the view must stay clear of the scrap heaps
			print("LAB_CMD keydown S") Lab.wait(3.2) Lab.shot("wall") print("LAB_CMD keyup S")
		end
		remotes.Tester:FireServer("climb", "next")
		Lab.wait(0.9)
		local was = worn
		e = os.clock() + 8
		repeat Lab.key("E") Lab.wait(0.5) until worn > was or over or os.clock() > e
		Lab.wait(0.5) Lab.shot("on" .. i)
		if i % 2 == 0 then Lab.wait(1.6) Lab.key("V") end
	end
	e = os.clock() + 10
	repeat task.wait(0.1) until over or os.clock() > e
	Lab.wait(1.8) Lab.shot("end")
	Lab.finish()
end
