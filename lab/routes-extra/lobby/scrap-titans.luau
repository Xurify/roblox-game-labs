-- The lobby and the test area: look round the square, try parts on moving targets, go home, walk through a gate.
return function(Lab)
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local mode, test, dps, height = "", false, 0, 0
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "mode" then mode, test = p.mode, p.test == true Lab.log("L MODE", mode, "test", test) end
		if topic == "proving" then dps = math.max(dps, p.dps or 0) height = p.height or height end
	end)
	local function within(seconds, fn)
		for _ = 1, seconds * 20 do
			if fn() then return true end
			Lab.wait(0.05)
		end
		Lab.log("L TIMED OUT") return false
	end
	local function fps() local n, t = 0, os.clock() while os.clock() - t < 1.5 do task.wait() n += 1 end return math.floor(n / 1.5) end
	within(14, function() return Lab.find("OpenBox") end) Lab.wait(0.6) Lab.key("Return")
	within(14, function() return Lab.find("ClimbIn") end) within(5, function() return Lab.player.Character end) Lab.wait(1.5) Lab.shot("l01_bay")
	local c = Vector3.new(0, 0, 5200)
	Lab.cam(c + Vector3.new(0, 7, -30), c + Vector3.new(0, 9, -112), 65) Lab.wait(0.3) Lab.shot("l02_square")
	Lab.cam(c + Vector3.new(-14, 5, -66), c + Vector3.new(-40, 11, -86), 60) Lab.wait(0.3) Lab.shot("l03_gate")
	Lab.cam(c + Vector3.new(70, 60, -150), c + Vector3.new(0, 5, -20), 55) Lab.wait(0.3) Lab.shot("l04_above")
	Lab.cam(c + Vector3.new(0, 8, -80), c + Vector3.new(0, 10, 60), 60) Lab.wait(0.3) Lab.shot("l05_hall")
	Lab.log("L fps lobby", fps()) Lab.cam()
	Lab.key("T") within(9, function() return mode == "climb" and test end) Lab.wait(3.2) Lab.shot("l10_test")
	Lab.key("One") Lab.wait(1.6) Lab.log("L rail", height) Lab.shot("l11_rail")
	Lab.key("Six") Lab.wait(1.8) Lab.log("L all", height)
	print("LAB_CMD keydown F") Lab.wait(1.2) Lab.shot("l12_fire") Lab.wait(2) Lab.shot("l13_fire") print("LAB_CMD keyup F")
	Lab.log("L best damage a second", dps, "fps", fps())
	Lab.key("0") Lab.wait(1.5) Lab.log("L none", height)
	Lab.key("G") within(5, function() return mode == "bay" end) within(5, function() return Lab.player.Character end) Lab.wait(1.6)
	local char = Lab.player.Character
	local from = char:GetPivot().Position
	Lab.keyDown("W") Lab.wait(1) Lab.keyUp("W") Lab.log("L walked by key", string.format("%.1f", (char:GetPivot().Position - from).Magnitude))
	char:PivotTo(CFrame.new(c + Vector3.new(-28, 3.5, -82))) Lab.wait(0.6) Lab.shot("l20_walk")
	char:FindFirstChildOfClass("Humanoid"):MoveTo(c + Vector3.new(-37, 1, -93))
	print("LAB_CMD keydown W") Lab.wait(0.1) print("LAB_CMD keyup W")
	char:PivotTo(CFrame.new(c + Vector3.new(-36, 3.5, -92)))
	Lab.log("L gate took me there", within(4, function() return mode == "climb" and test end))
	Lab.wait(2) Lab.finish()
end
