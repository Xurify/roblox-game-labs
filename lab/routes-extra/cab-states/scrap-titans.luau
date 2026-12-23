-- The cockpit's rarer moments, one picture each: the hint about V during foe 2, cracks after hard hits, the warning lamp, a module
-- that goes when its part is shot off, and the repair that comes with the next bolt-on. Damage and the lost part are faked on
-- the client; the foes are wrecked through the tester remote.
return function(Lab)
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local rung, worn, over = 0, 0, false
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "climb" then
			if p.event == "foe" then rung = p.rung end
			if p.event == "bolt" then worn += 1 end
		elseif topic == "climbend" then over = true end
	end)
	local function mine()
		for _, m in workspace.Mechs:GetChildren() do
			if m:GetAttribute("Climb") and m:GetAttribute("Owner") == Lab.player.UserId then return m end
		end
	end
	local function foe(i)
		local e = os.clock() + 14
		repeat task.wait(0.05) until rung >= i or os.clock() > e
	end
	local function take()
		remotes.Tester:FireServer("climb", "next") Lab.wait(0.7)
		local was, e = worn, os.clock() + 6
		repeat Lab.key("E") Lab.wait(0.3) until worn > was or over or os.clock() > e
	end
	local e = os.clock() + 14
	repeat task.wait(0.05) until Lab.find("OpenBox") or os.clock() > e
	Lab.wait(0.6) Lab.key("Return")
	local inBay = os.clock() + 14 repeat task.wait(0.1) until Lab.find("ClimbIn") or os.clock() > inBay Lab.wait(1) Lab.key("E") -- through the garage: climb in
	foe(1) Lab.wait(1.3) take()
	foe(2)
	local since, seen = os.clock(), nil
	repeat
		task.wait(0.1)
		for _, d in Lab.gui:GetDescendants() do
			if d:IsA("TextLabel") and d.ContentText:upper():find("COCKPIT") and Lab.shown(d) then seen = os.clock() - since end
		end
	until seen or os.clock() - since > 12
	Lab.log("HINT", seen and string.format("shown %.1f s after foe 2", seen) or "never shown")
	Lab.wait(0.4) Lab.shot("hint")
	local t = os.clock()
	Lab.key("V")
	repeat task.wait() until workspace:FindFirstChild("Cab") or os.clock() - t > 2
	Lab.log("V", string.format("cockpit up after %.0f ms", (os.clock() - t) * 1000))
	Lab.wait(1.6) Lab.shot("dash")
	take() foe(3) Lab.wait(1.6)
	local m = mine()
	m:SetAttribute("Health", 0.74) Lab.wait(0.15) Lab.shot("hit") Lab.wait(0.4)
	m:SetAttribute("Health", 0.55) Lab.wait(0.5)
	m:SetAttribute("Health", 0.24) Lab.wait(0.75) Lab.shot("danger")
	for i = 1, 4 do Lab.wait(0.17) Lab.shot("danger" .. i) end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("Socket") == "armL" then p.Parent = workspace.Debris end
	end
	Lab.wait(0.12) Lab.shot("drop") Lab.wait(0.25) Lab.shot("drop2") Lab.wait(1) Lab.shot("empty")
	take() Lab.wait(2.2) Lab.shot("repaired")
	Lab.finish()
end
