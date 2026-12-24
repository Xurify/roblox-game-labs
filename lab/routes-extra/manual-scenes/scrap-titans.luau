-- Scenes for the illustrated manual: garage, valley, every foe next to you, end screen, test area, square and yard.
-- Pictures are printed without the lab's stand-ins for Roblox's own buttons, and the tester tab is switched off.
return function(Lab)
	local OPT = { side = 26, far = 25 }
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local Capture = game:GetService("CaptureService")
	local mode, test, rung, worn = "", false, 0, 0
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "mode" then mode, test = p.mode, p.test == true end
		if topic == "climb" then
			if p.event == "foe" then rung = p.rung end
			if p.event == "bolt" then worn += 1 end
		end
	end)
	local function within(s, fn) local e = os.clock() + s repeat task.wait(0.05) until fn() or os.clock() > e return fn() end
	local function snap(name)
		local id
		Capture:CaptureScreenshot(function(c) id = c end)
		within(4, function() return id end)
		print("LAB_CMD shot " .. name .. " " .. tostring(id))
	end
	local hidden = {}
	local function hud(on)
		for _, g in Lab.gui:GetChildren() do
			if g:IsA("ScreenGui") then
				if not on and g.Enabled then hidden[g] = true g.Enabled = false
				elseif on and hidden[g] and g.Name ~= "Tester" then hidden[g] = nil g.Enabled = true end
			end
		end
	end
	local function noTester() local g = Lab.gui:FindFirstChild("Tester") if g then g.Enabled = false end end
	local function calm() workspace.Map:SetAttribute("Storm", false) workspace.Map:SetAttribute("Rampage", false) end
	local function mech(own)
		for _, m in workspace.Mechs:GetChildren() do
			local r = m.PrimaryPart
			if m:GetAttribute("Climb") and r and r.Position.Z < 4000 and (m:GetAttribute("Owner") == Lab.player.UserId) == own then return m end
		end
	end
	local function look(name, eye, at, fov) Lab.cam(eye, at, fov) Lab.wait(0.35) snap(name) end

	within(14, function() return Lab.find("OpenBox") end) Lab.wait(1) noTester() snap("title") Lab.key("Return")
	within(14, function() return Lab.find("ClimbIn") end) within(5, function() return Lab.player.Character end)
	Lab.wait(3) noTester() calm() snap("garage_play")
	local c = Vector3.new(0, 0, 5200)
	hud(false)
	look("garage_a", c + Vector3.new(0, 14, 74), c + Vector3.new(0, 12, 0), 62)
	look("garage_f", c + Vector3.new(0, 13, 130), c + Vector3.new(0, 10, 50), 62)
	look("garage_g", c + Vector3.new(-3, 8, 122), c + Vector3.new(-2, 11, 40), 70)
	look("garage_h", c + Vector3.new(0, 26, 142), c + Vector3.new(0, 6, 50), 50)
	look("garage_i", c + Vector3.new(6, 10, 96), c + Vector3.new(-18, 9, 34), 64)
	look("garage_j", c + Vector3.new(-6, 10, 118), c + Vector3.new(16, 10, 50), 62)
	for _, m in workspace.Mechs:GetChildren() do
		local r = m.PrimaryPart
		if r and r.Position.Z > 4000 then
			Lab.log("BAY", m.Name, "parked", m:GetAttribute("Parked"), "owner", m:GetAttribute("Owner"), r.Position)
			local h = r.Position + Vector3.new(0, 1, 0)
			look("bay_" .. m.Name, h + (r.CFrame * CFrame.Angles(0, math.rad(22), 0)).LookVector * 30 + Vector3.new(0, 3, 0), h, 46)
		end
	end
	look("square_a", c + Vector3.new(0, 7, -30), c + Vector3.new(0, 9, -112), 65)
	look("square_d", c + Vector3.new(24, 12, -34), c + Vector3.new(-22, 18, -96), 62)
	local pole = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("ScrapPole", true)
	for _, p in game:GetService("CollectionService"):GetTagged("ScrapPole") do pole = p end
	if pole then
		local q = pole.Position * Vector3.new(1, 0, 1)
		Lab.log("POLE", pole.Position, pole.Size)
		local v = pole.CFrame:VectorToWorldSpace(Vector3.new(0.35, 0, 1)).Unit
		look("pole", q + v * 62 + Vector3.new(0, 16, 0), q + Vector3.new(0, 23, 0), 50)
	end
	Lab.cam() hud(true) Lab.wait(0.4)

	Lab.key("T") within(9, function() return mode == "climb" and test end) Lab.wait(3) noTester() calm() snap("test_start")
	Lab.key("Six") Lab.wait(2.2) snap("test_all")
	Lab.keyDown("F") for i = 1, 6 do Lab.wait(0.45) snap("test_fire" .. i) end Lab.keyUp("F")
	hud(false)
	local own for _, m in workspace.Mechs:GetChildren() do if m:GetAttribute("Owner") == Lab.player.UserId then own = m end end
	if own and own.PrimaryPart then
		local r = own.PrimaryPart
		look("test_look1", r.Position + (r.CFrame * CFrame.Angles(0, math.rad(-150), 0)).LookVector * 62 + Vector3.new(0, 14, 0), r.Position + r.CFrame.LookVector * 24, 55)
		look("test_look2", r.Position + (r.CFrame * CFrame.Angles(0, math.rad(150), 0)).LookVector * 62 + Vector3.new(0, 20, 0), r.Position + r.CFrame.LookVector * 30, 60)
	end
	Lab.cam() hud(true) Lab.wait(0.2)
	Lab.key("G") within(5, function() return mode == "bay" end) Lab.wait(2)
	-- in you go
	-- from the side on which the driver's hair does not hide his eyes, once further away and once close
	hud(false)
	local mine for _, m in workspace.Mechs:GetChildren() do if m:GetAttribute("Owner") == Lab.player.UserId and m.PrimaryPart then mine = m.PrimaryPart.CFrame end end
	if mine then
		local h = mine.Position + Vector3.new(0, 1.2, 0)
		Lab.cam(h + (mine * CFrame.Angles(0, math.rad(-OPT.side), 0)).LookVector * OPT.far + Vector3.new(0, 2.4, 0), h, 46)
	end
	Lab.key("E") for i = 1, 16 do snap("climbin" .. i) end
	Lab.cam() hud(true)
	within(9, function() return mode == "climb" end) calm()
	local mid = Vector3.new(-4800, 0, -6000)
	hud(false)
	within(12, function() return rung >= 1 end)
	look("valley_a", mid + Vector3.new(0, 16, 70), mid + Vector3.new(-4, 34, -260), 55)
	look("valley_b", mid + Vector3.new(26, 9, 30), mid + Vector3.new(-6, 40, -260), 50)
	look("valley_c", mid + Vector3.new(-60, 22, 60), mid + Vector3.new(20, 26, -240), 60)
	look("valley_d", mid + Vector3.new(0, 14, -90), mid + Vector3.new(-4, 46, -260), 62)
	look("valley_e", mid + Vector3.new(120, 70, 130), mid + Vector3.new(0, 0, -60), 60)
	Lab.cam() hud(true) noTester()
	for i = 1, 5 do
		if i >= 4 then
			-- the seat, in the moment before the first shot
			Lab.key("V") within(16, function() return rung >= i end) calm() noTester()
			for n = 1, 6 do snap("seat" .. i .. "_" .. n) Lab.wait(0.22) end
			Lab.key("V") Lab.wait(0.3)
		else
			within(16, function() return rung >= i end) Lab.wait(1.6) calm() noTester()
		end
		snap("play" .. i)
		hud(false)
		-- both side by side, seen across the line between them
		local a, b = mech(true), mech(false)
		if a and b and a.PrimaryPart and b.PrimaryPart then
			local p, q = a.PrimaryPart.Position, b.PrimaryPart.Position
			local tall = b:GetExtentsSize().Y
			for n, s in { 1, -1 } do
				local way = (q - p) * Vector3.new(1, 0, 1)
				local across = way.Unit:Cross(Vector3.yAxis) * s
				local far = math.max(way.Magnitude * 0.95, tall * 1.7)
				local at = (p + q) / 2 * Vector3.new(1, 0, 1) + Vector3.new(0, tall * 0.42, 0)
				look("meet" .. i .. "_" .. n, at + across * far - way.Unit * far * 0.25 + Vector3.new(0, tall * 0.12, 0), at, 52)
			end
		end
		Lab.cam() hud(true) noTester()
		remotes.Tester:FireServer("climb", "next") Lab.wait(0.8)
		local was, e = worn, os.clock() + 6
		repeat Lab.key("E") Lab.wait(0.3) until worn > was or os.clock() > e
		Lab.wait(0.5)
	end
	within(14, function() return mode == "climbend" end) noTester()
	Lab.wait(2.6) for i = 1, 8 do Lab.wait(0.7) noTester() snap("end" .. i) end
	Lab.key("One") within(8, function() return mode == "bay" end) Lab.wait(3) noTester() snap("home")

	Lab.key("H") within(6, function() return mode == "hub" end) Lab.wait(3) noTester() calm() snap("yard_play")
	hud(false)
	look("yard_a", Vector3.new(0, 34, 150), Vector3.new(0, 6, -10), 60)
	look("yard_b", Vector3.new(90, 40, 110), Vector3.new(0, 6, 0), 60)
	look("yard_c", Vector3.new(0, 12, 110), Vector3.new(0, 12, -80), 65)
	Lab.log("DONE") Lab.finish()
end
