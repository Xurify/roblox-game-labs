-- Walks to every parked robot in the garage, climbs in, and looks where that leads.
return function(Lab)
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local t0, mode, test = os.clock(), "", false
	local function log(...) Lab.log("P", string.format("%.1f", os.clock() - t0), ...) end
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "mode" then mode, test = p.mode, p.test == true log("MODE", mode, test) end
	end)
	local function until_(fn, s) local e = os.clock() + s repeat task.wait(0.05) until fn() or os.clock() > e return fn() end
	local function button()
		local b = Lab.player.PlayerGui.Bay:FindFirstChild("ClimbIn", true)
		return b ~= nil and b.Visible
	end
	until_(function() return Lab.find("OpenBox") end, 14)
	Lab.wait(0.6) Lab.key("Return")
	until_(function() return mode == "bay" and Lab.player.Character ~= nil end, 8)
	Lab.wait(2) log("own: button", button()) Lab.shot("p0_own")
	local y = Lab.player.PlayerGui.Bay:FindFirstChild("GoYard", true)
	log("yard button from", tostring(y.AbsolutePosition), "Roblox's own end at", tostring(game:GetService("GuiService").TopbarInset))
	for _, bay in { 3, 4, 6 } do
		until_(function() return mode == "bay" and Lab.player.Character ~= nil end, 8) Lab.wait(1)
		local char = Lab.player.Character
		local hum, root = char.Humanoid, char.HumanoidRootPart
		local rig
		for _, m in workspace.Mechs:GetChildren() do
			if m:GetAttribute("Parked") == bay then rig = m end
		end
		log("BAY", bay, "robot", rig and rig.Name)
		if rig then
			local pad = rig.PrimaryPart.CFrame
			root.CFrame = CFrame.new(0, root.Position.Y, 5200 + 44) -- the middle of the hall
			Lab.wait(0.6) log("middle of the hall: button", button())
			if bay == 3 then Lab.shot("p1_middle") end
			local goal = (pad * CFrame.new(3, 0, -11)).Position
			local s = os.clock()
			repeat hum:MoveTo(goal) Lab.wait(0.2) until ((root.Position - goal) * Vector3.new(1, 0, 1)).Magnitude < 3 or os.clock() - s > 6
			Lab.wait(0.4) log("next to it: button", button(), "gap", ((root.Position - pad.Position) * Vector3.new(1, 0, 1)).Magnitude)
			Lab.shot("p" .. bay .. "a_beside")
			Lab.key("E") Lab.wait(1.6) Lab.shot("p" .. bay .. "b_in")
			log("test area", until_(function() return mode == "climb" and test end, 5))
			Lab.wait(2.2) Lab.shot("p" .. bay .. "c_test")
			local mine
			for _, m in workspace.Mechs:GetChildren() do if m:GetAttribute("Owner") == Lab.player.UserId then mine = m end end
			log("driving", mine and mine.Name, "blocks", mine and #mine:GetDescendants())
			remotes.Action:FireServer("bay")
		end
	end
	until_(function() return mode == "bay" end, 6) Lab.wait(2) Lab.shot("p9_home")
	local n = 0
	for _, m in workspace.Mechs:GetChildren() do if m:GetAttribute("Parked") then n += 1 end end
	log("parked again", n, "own button", button())
	Lab.key("E") until_(function() return mode == "climb" end, 6) Lab.wait(0.5) log("own robot starts a climb", mode, "test", test)
	log("DONE") Lab.finish()
end
