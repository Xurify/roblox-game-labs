-- Two or more players climb at once, each in a yard of their own (mp.py --driver). Checks that nobody sees a second foe,
-- and that both finish. The foes are wrecked through the tester remote, because the test server has no keyboard.
return function(Lab)
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local action, tester = remotes:WaitForChild("Action", 5), remotes:WaitForChild("Tester", 5)
	local rung, worn, height, over = 0, 0, 0, false
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "climb" then
			height = p.height or height
			if p.event == "foe" then rung = p.rung end
			if p.event == "bolt" then worn += 1 end
		elseif topic == "climbend" then over = true Lab.log("END won", p.won, "height", p.height, "cards", #p.cards) end
	end)
	task.wait(8)
	action:FireServer("climb")
	local most = 0
	for i = 1, 5 do
		local e = os.clock() + 15
		repeat task.wait(0.05) until rung >= i or os.clock() > e
		task.wait(3.2) -- the foe shoots for a while
		local me, near, all = nil, 0, 0
		for _, m in workspace.Mechs:GetChildren() do
			if m:GetAttribute("Climb") and m:GetAttribute("Owner") == Lab.player.UserId then me = m.PrimaryPart end
		end
		for _, m in workspace.Mechs:GetChildren() do
			if m:GetAttribute("Climb") and m.PrimaryPart then
				all += 1
				if me and (m.PrimaryPart.Position - me.Position).Magnitude < 350 then near += 1 end
			end
		end
		most = math.max(most, near)
		Lab.log("foe", rung, "height", height, "robots in my yard, most", most, "climbing on the server", all)
		tester:FireServer("climb", "next")
		task.wait(0.9)
		local was = worn
		e = os.clock() + 8
		repeat action:FireServer("grab") task.wait(0.4) until worn > was or over or os.clock() > e
	end
	local e = os.clock() + 12
	repeat task.wait(0.1) until over or os.clock() > e
	task.wait(3)
	action:FireServer("keep", { i = 1 })
	task.wait(4)
	Lab.log("second run: foe", rung, "height", height)
end
