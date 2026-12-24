-- How heavy you look: the same run seen from the side, at the start and with every part on, dust and all.
return function(Lab)
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local mode, rung, worn, height = "", 0, 0, 0
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "mode" then mode = p.mode end
		if topic == "climb" then
			height = p.height
			if p.event == "foe" then rung = p.rung end
			if p.event == "bolt" then worn += 1 end
		end
	end)
	local function until_(fn, s) local e = os.clock() + s repeat task.wait(0.05) until fn() or os.clock() > e return fn() end
	local function me()
		for _, m in workspace.Mechs:GetChildren() do
			if m:GetAttribute("Climb") and m:GetAttribute("Owner") == Lab.player.UserId then return m end
		end
	end
	local function run(tag)
		print("LAB_CMD keydown A") Lab.wait(0.9)
		for i = 1, 3 do
			local c = me().PrimaryPart
			local k = me():GetAttribute("Cell") / 2
			local h = c.Position - Vector3.new(0, 4 * k, 0) + c.AssemblyLinearVelocity * 0.12
			Lab.cam(h + c.CFrame.LookVector * -26 * k + Vector3.new(0, 7 * k, 0), h, 45)
			Lab.wait(0.16) Lab.shot(tag .. i)
		end
		print("LAB_CMD keyup A") Lab.cam()
		Lab.log("W", tag, "height", height, "fps", math.floor(1 / game:GetService("RunService").RenderStepped:Wait()))
	end
	until_(function() return Lab.find("OpenBox") end, 14) Lab.wait(0.6) Lab.key("Return")
	until_(function() return mode == "bay" end, 9) Lab.wait(1.5)
	if Lab.player.Character == nil then Lab.wait(1.5) end
	Lab.key("E") until_(function() return mode == "climb" end, 8)
	until_(function() return rung >= 1 end, 8) Lab.wait(0.6) run("small")
	for i = 1, 4 do
		until_(function() return rung >= i end, 14) Lab.wait(0.9)
		remotes.Tester:FireServer("climb", "next") Lab.wait(0.7)
		local was, t = worn, os.clock() + 6
		repeat Lab.key("E") Lab.wait(0.3) until worn > was or os.clock() > t
		if i == 2 then run("mid") end
	end
	until_(function() return rung >= 5 end, 12) Lab.wait(0.6) run("large")
	Lab.finish()
end
