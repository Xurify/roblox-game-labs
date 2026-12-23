-- The cockpit for the eye, at foe 1 to 5, with the E lever, a fight and a lost part. The tester remote wrecks the foes.
return function(Lab)
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local rung, worn, over = 0, 0, false
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "climb" then
			if p.event == "foe" then rung = p.rung end
			if p.event == "bolt" then worn += 1 end
		elseif topic == "climbend" then over = true end
	end)
	-- How much of the picture is your own machine: everything of yours turns plain green for one shot (green_*.jpg, counted by
	-- lab/green.py). Works on builds with and without a dashboard.
	local function green(name)
		local was, guis = {}, {}
		local function paint(p)
			if p:IsA("BasePart") and p.LocalTransparencyModifier < 0.5 and p.Transparency < 0.9 then
				was[p] = { p.Material, p.Color }
				p.Material, p.Color = Enum.Material.Neon, Color3.new(0, 1, 0)
			end
		end
		local shells = workspace:FindFirstChild("MechShells")
		local mine
		for _, m in workspace.Mechs:GetChildren() do
			if m:GetAttribute("Owner") == Lab.player.UserId then mine = m.Name end
		end
		for _, f in { shells and mine and shells:FindFirstChild(mine), workspace:FindFirstChild("Cab") } do
			for _, d in f:GetDescendants() do
				paint(d)
				if d:IsA("SurfaceGui") then d.Enabled = false table.insert(guis, d) end
			end
		end
		for _, g in Lab.gui:GetChildren() do
			if g:IsA("ScreenGui") and g.Enabled and g.Name ~= "Cockpit" then g.Enabled = false table.insert(guis, g) end
		end
		Lab.wait(0.12) Lab.shot("green_" .. name)
		for p, w in was do p.Material, p.Color = w[1], w[2] end
		for _, g in guis do g.Enabled = true end
	end
	local e = os.clock() + 14
	repeat task.wait(0.05) until Lab.find("OpenBox") or os.clock() > e
	Lab.wait(0.6) Lab.key("Return")
	local inBay = os.clock() + 14 repeat task.wait(0.1) until Lab.find("ClimbIn") or os.clock() > inBay Lab.wait(1) Lab.key("E") -- through the garage: climb in
	e = os.clock() + 10
	repeat task.wait(0.05) until rung >= 1 or os.clock() > e
	Lab.key("V") Lab.wait(0.1) Lab.shot("boot")
	Lab.wait(1.4) Lab.shot("cab1") green("cab1")
	print("LAB_CMD keydown F") print("LAB_CMD keydown D") Lab.wait(0.6) Lab.shot("fire1") print("LAB_CMD keyup F") print("LAB_CMD keyup D")
	print("LAB_CMD keydown Up") Lab.wait(0.35) print("LAB_CMD keyup Up") Lab.wait(0.2) Lab.shot("lookup") print("LAB_CMD keydown Down") Lab.wait(0.35) print("LAB_CMD keyup Down")
	for i = 1, 5 do
		e = os.clock() + 14
		repeat task.wait(0.05) until rung >= i or os.clock() > e
		Lab.wait(1.3) if i > 1 then Lab.shot("cab" .. i) end
		if i == 5 then green("cab5") end
		if i == 5 then print("LAB_CMD keydown F") Lab.wait(0.5) Lab.shot("fire5") print("LAB_CMD keyup F") end
		remotes.Tester:FireServer("climb", "next") Lab.wait(0.7)
		local was = worn
		e = os.clock() + 6
		if i == 1 or i == 3 then task.spawn(function() Lab.wait(0.36) Lab.shot("lever" .. i) end) end
		repeat Lab.key("E") Lab.wait(0.3) until worn > was or over or os.clock() > e
		if i == 1 then Lab.wait(1.5) Lab.shot("plugged") end
	end
	Lab.finish()
end
