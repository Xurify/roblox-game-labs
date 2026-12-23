-- Look development: all five foes from the front, close up and from behind, once their dust has settled.
return function(Lab)
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local mode, rung, worn = "", 0, 0
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "mode" then mode = p.mode end
		if topic == "climb" then
			if p.event == "foe" then rung = p.rung end
			if p.event == "bolt" then worn += 1 end
		end
	end)
	local function within(seconds, fn)
		for _ = 1, seconds * 20 do
			if fn() then return true end
			Lab.wait(0.05)
		end
		return false
	end
	local function mech(own)
		for _, m in workspace.Mechs:GetChildren() do
			local r = m.PrimaryPart
			if m:GetAttribute("Climb") and r and r.Position.Z < 4000 and (m:GetAttribute("Owner") == Lab.player.UserId) == own then return m end
		end
	end
	local function around(m, name, side, up, far, lift, fov)
		if not (m and m.PrimaryPart) then return end
		local c, k = m.PrimaryPart, m:GetAttribute("Cell") / 2
		local h = c.Position + Vector3.new(0, lift * k, 0)
		Lab.cam(h + (c.CFrame * CFrame.Angles(0, math.rad(side), 0)).LookVector * far * k + Vector3.new(0, up * k, 0), h, fov or 38)
		Lab.wait(0.08) Lab.shot(name)
	end
	local function hud(on)
		for _, g in Lab.gui:GetChildren() do
			if g:IsA("ScreenGui") and (g.Name == "Climb" or g.Name == "Hud" or g.Name == "BattleTop") then g.Enabled = on end
		end
	end
	within(14, function() return Lab.find("OpenBox") end) Lab.wait(0.6) Lab.key("Return")
	within(14, function() return Lab.find("ClimbIn") end) Lab.wait(1.2) Lab.shot("garage") Lab.key("E")
	within(9, function() return mode == "climb" end) within(12, function() return rung >= 1 end) Lab.wait(1.3)
	hud(false)
for i = 1, 5 do
		within(14, function() return rung >= i end) Lab.wait(1.8) hud(false) workspace.Map:SetAttribute("Storm", false)
		around(mech(false), "foe" .. i, 24, 2, 29, -1.4)
		around(mech(false), "foe" .. i .. "_near", -20, 1, 26, 1, 20)
		around(mech(false), "foe" .. i .. "_legs", 34, 0, 26, -6.5, 24)
		around(mech(false), "foe" .. i .. "_back", 200, 4, 25, -1)
		remotes.Tester:FireServer("climb", "next") Lab.wait(0.7)
		if i == 5 then break end
		if i == 1 then
			local m = mech(true)
			around(m, "pilot", 4, 0.6, 8, 0.6) around(m, "legs", 40, 1, 14, -7) around(m, "gun", 30, 1, 12, -1)
		end
		local was = worn
		for _ = 1, 18 do
			if worn > was then break end
			Lab.key("E") Lab.wait(0.25)
		end
	end
	Lab.finish()
end
