-- Two clients: both go to the test area. Does each see the other's Mecha there, with its parts, and can they not hurt each other?
return function(Lab)
	local Players = game:GetService("Players")
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local action = remotes:WaitForChild("Action", 5)
	local mode, tall = "?", nil
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p) if topic == "mode" then mode = p.mode end end)
	local function look(tag)
		for _, m in workspace.Mechs:GetChildren() do
			local who = Players:GetPlayerByUserId(m:GetAttribute("Owner") or 0)
			if who then
				local shell = workspace.MechShells:FindFirstChild(m.Name)
				Lab.log(tag, mode, who == Lab.player and "MINE" or "OTHER", "at", tostring(m.PrimaryPart.Position), "pieces", shell and #shell:GetChildren() or 0, "hp", tostring(m:GetAttribute("Hp") or m:GetAttribute("Hull")))
			end
		end
		Lab.log(tag, "board:", (tostring(workspace.Map:GetAttribute("Tallest")):gsub("\n", " / ")))
	end
	task.wait(10) look("LOBBY")
	action:FireServer("test") task.wait(4) look("TEST")
	action:FireServer("fit", { i = 6 }) task.wait(3) look("TEST all on")
	action:FireServer("bay") task.wait(4) look("LOBBY again")
end
