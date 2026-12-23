-- The garage from start to finish: arrive, walk, climb in, fight, go home with G, take a part home, put it on.
return function(Lab)
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local t0, mode, at = os.clock(), "", 0
	local rung, worn = 0, 0
	local function log(...) Lab.log("H", string.format("%.1f", os.clock() - t0), ...) end
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "mode" then mode, at = p.mode, os.clock() log("MODE", mode) end
		if topic == "climb" then
			if p.event == "foe" then rung = p.rung end
			if p.event == "bolt" then worn += 1 end
		end
	end)
	local function until_(fn, s) local e = os.clock() + s repeat task.wait(0.05) until fn() or os.clock() > e return fn() end
	local function body(tag)
		local c = Lab.player.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		local h = c and c:FindFirstChildOfClass("Humanoid")
		log(tag, "me", r and tostring(r.Position) or "none", "size", c and tostring(c:GetExtentsSize()) or "-", "state", h and h:GetState().Name or "-", "cam", workspace.CurrentCamera.CameraType.Name)
		return r
	end
	until_(function() return Lab.find("OpenBox") end, 14)
	Lab.wait(0.6) Lab.key("Return") log("PLAY")
	until_(function() return mode == "bay" end, 6)
	until_(function() return Lab.player.Character ~= nil end, 6) log("BODY HERE")
	Lab.wait(1.2) body("arrived") Lab.shot("g01_arrive")
	Lab.wait(1.5) Lab.shot("g02_settled")
	local p0 = body("before walk")
	local from = p0 and p0.Position
	print("LAB_CMD keydown A") Lab.wait(0.8) Lab.shot("g03_walk") print("LAB_CMD keyup A")
	local p1 = body("after walk") if from and p1 then log("WALKED", (p1.Position - from).Magnitude) end
	for _, v in { 9, 15, 24 } do
		local w = require(game:GetService("ReplicatedStorage").Shared.Sim.Weight).stomp(v / 6.5 / 2, 1, true)
		log("STOMP", v, "pitch", string.format("%.2f", w.pitch), "vol", string.format("%.2f", w.vol), "puffs", w.puffs, "size", string.format("%.1f", w.size), "push", string.format("%.1f", w.push), "shake", string.format("%.3f", w.shake))
	end
	-- the hall itself
	local c = Vector3.new(0, 0, 5200)
	Lab.cam(c + Vector3.new(0, 14, 74), c + Vector3.new(0, 14, 0), 70) Lab.wait(0.3) Lab.shot("g04_hall")
	Lab.cam(c + Vector3.new(90, 46, 120), c + Vector3.new(0, 14, 0), 50) Lab.wait(0.3) Lab.shot("g05_outside")
	Lab.cam(c + Vector3.new(-2, 7, 36), c + Vector3.new(-25, 7, 18), 55) Lab.wait(0.3) Lab.shot("g06_bay")
	Lab.cam() Lab.wait(0.3)
	Lab.key("E") log("E")
	for i = 1, 4 do Lab.wait(0.2) Lab.shot("g1" .. i .. "_in") end
	until_(function() return mode == "climb" end, 6) log("IN THE FIGHT")
	until_(function() return rung >= 1 end, 12) Lab.wait(1.5) Lab.shot("g20_fight")
	Lab.key("G") Lab.wait(0.3) Lab.shot("g21_ask") Lab.key("G")
	until_(function() return mode == "bay" end, 5) Lab.wait(2.2) body("home again") Lab.shot("g22_home")
	-- a climb that brings a part home
	Lab.key("E") until_(function() return mode == "climb" end, 8)
	rung = 0
	for i = 1, 2 do
		until_(function() return rung >= i end, 14) Lab.wait(0.9)
		remotes.Tester:FireServer("climb", "next") Lab.wait(0.7)
		local was, t = worn, os.clock() + 6
		repeat Lab.key("E") Lab.wait(0.3) until worn > was or os.clock() > t
	end
	log("WORN", worn)
	remotes.Tester:FireServer("climb", "lose")
	if until_(function() return mode == "climbend" end, 9) then
		Lab.wait(2.6) Lab.shot("g30_end")
		Lab.key("One")
		until_(function() return mode == "bay" end, 5) Lab.wait(2.4) body("home with a part") Lab.shot("g31_worn")
	end
	Lab.key("H") until_(function() return mode == "hub" end, 5) Lab.wait(2) body("yard") Lab.shot("g40_yard")
	Lab.key("H") until_(function() return mode == "bay" end, 5) Lab.wait(2) body("back") Lab.shot("g41_back")
	log("DONE")
	Lab.finish()
end
