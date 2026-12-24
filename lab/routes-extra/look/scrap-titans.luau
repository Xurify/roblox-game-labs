-- Look development: the Mecha and its world from every side that matters, with nobody shooting.
-- start_* is the 9 m Mecha, full_* wears the parts of four foes, foe* is an enemy, world_* is the place.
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
	-- a storm comes every hour; the pictures are taken in plain weather
	workspace.Map:SetAttribute("Storm", false) workspace.Map:SetAttribute("Rampage", false)
	around(mech(false), "foe1", 24, 2, 29, -1.4)
	remotes.Tester:FireServer("climb", "next") Lab.wait(1.3) hud(false)
	local m = mech(true)
	around(m, "start_front", 28, 3, 25, -1) around(m, "start_side", 88, 2, 25, -1) around(m, "start_back", 205, 4, 25, -1)
	around(m, "start_near", 16, 1.5, 11, 1) around(m, "start_low", 32, -5, 19, 0, 50)
	hud(true) Lab.cam() Lab.wait(0.2) Lab.shot("play_start")
	hud(false)
	local mid = Vector3.new(-4800, 0, -6000)
	Lab.cam(mid + Vector3.new(-30, 7, 66), mid + Vector3.new(-60, 4, 38), 50) Lab.wait(0.15) Lab.shot("world_prop")
	Lab.cam(mid + Vector3.new(-66, 7, 22), mid + Vector3.new(-84, 8, -26), 55) Lab.wait(0.15) Lab.shot("world_head")
	Lab.cam(mid + Vector3.new(52, 8, 14), mid + Vector3.new(84, 8, -32), 55) Lab.wait(0.15) Lab.shot("world_boot")
	Lab.cam(mid + Vector3.new(-26, 9, -40), mid + Vector3.new(-62, 8, -66), 55) Lab.wait(0.15) Lab.shot("world_knee")
	Lab.cam(mid + Vector3.new(0, 14, -120), mid + Vector3.new(-4, 34, -260), 55) Lab.wait(0.15) Lab.shot("world_hands")
	workspace.Map:SetAttribute("Storm", true) Lab.wait(3.2) Lab.cam(mid + Vector3.new(20, 9, 92), mid + Vector3.new(-20, 14, -40), 65) Lab.wait(0.2) Lab.shot("storm")
	workspace.Map:SetAttribute("Storm", false)
	hud(true) Lab.cam()
	for i = 1, 4 do
		within(14, function() return rung >= i end)
		if i > 1 then
			Lab.wait(0.9)
			if i == 4 then Lab.wait(1.6) hud(false) around(mech(false), "foe4", 24, 3, 30, -1.4) end
			remotes.Tester:FireServer("climb", "next") Lab.wait(0.7)
		end
		local was = worn
		for _ = 1, 18 do
			if worn > was then break end
			Lab.key("E") Lab.wait(0.25)
		end
	end
	within(12, function() return rung >= 5 end) Lab.wait(0.6)
	remotes.Tester:FireServer("climb", "next") Lab.wait(0.8) hud(false)
	m = mech(true)
	around(m, "full_front", 28, 3, 27, 0) around(m, "full_back", 205, 4, 27, 0) around(m, "full_near", 20, 2, 13, 1.5)
	hud(true) Lab.cam() Lab.wait(0.2) Lab.shot("play_full") hud(false)
	Lab.cam(mid + Vector3.new(70, 9, 92), mid + Vector3.new(-20, 14, -40), 65) Lab.wait(0.3) Lab.shot("world_eye")
	Lab.cam(mid + Vector3.new(120, 70, 130), mid, 55) Lab.wait(0.3) Lab.shot("world_high")
	Lab.finish()
end
