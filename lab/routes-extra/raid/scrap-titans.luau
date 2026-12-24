-- Title, climb, yard, raid: does the old raid still start from the yard, with its own controls?
return function(Lab)
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "mode" then Lab.log("MODE", p.mode) end
	end)
	local e = os.clock() + 14
	repeat task.wait(0.05) until Lab.find("OpenBox") or os.clock() > e
	Lab.wait(0.6) Lab.key("Return") Lab.wait(5)
	-- V must do nothing outside the climb, so leave from the cockpit.
	Lab.key("V") Lab.wait(0.6)
	remotes.Action:FireServer("hub") Lab.wait(4) Lab.shot("yard")
	remotes.Tester:FireServer("stage", "mid") Lab.wait(1)
	remotes.Action:FireServer("raid") Lab.wait(6) Lab.shot("raid1")
	print("LAB_CMD keydown W") print("LAB_CMD keydown F") Lab.wait(6) Lab.shot("raid2")
	print("LAB_CMD keyup W") Lab.key("V") Lab.wait(6) print("LAB_CMD keyup F") Lab.shot("raid3")
	Lab.finish()
end
