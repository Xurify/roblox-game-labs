-- Goes through every command of the tester panel once and logs what the client sees afterwards, with a picture of each.
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local BusPlan = require(RS:WaitForChild("Shared", 20).BusPlan)
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	while not Lab.player:GetAttribute("Ready") do task.wait(0.1) end
	task.wait(3)
	local Ride = require(client.Ride)
	local Hands = require(client.Hands)
	local cam = workspace.CurrentCamera
	local seen = {}
	RS.Remotes.Tell.OnClientEvent:Connect(function(what) if what ~= "moods" then table.insert(seen, what) end end)
	local look = nil
	task.spawn(function()
		while true do
			task.wait()
			if look then
				local eye = cam.CFrame.Position
				cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(eye, look), 0.3)
			end
		end
	end)
	local aisle = Vector3.new(0, 3.4, 20)
	local function test(name, what, value, wait_, at)
		table.clear(seen)
		look = at
		RS.Remotes.Ask:FireServer("test", what, value)
		task.wait(wait_)
		local s = Ride.now()
		local n = 0
		for _ in s.figures do n += 1 end
		Lab.log("TEST", name, "phase", s.phase, "figures", n, string.format("dist %.0f/%.0f", s.dist, s.leg and s.leg.length or 0), "words", table.concat(seen, " "):sub(1, 120))
		Lab.shot(name)
	end
	-- stand in the aisle near the driver and look back
	test("01-leg", "leg", nil, 4, aisle)
	test("02-wrong", "wrong", nil, 4, aisle)
	test("03-row", "row", nil, 3, Vector3.new(-3.6, 4.5, -60))
	test("04-row-again", "row", nil, 3, aisle)
	test("05-blink", "blink", nil, 1.2, aisle)
	test("06-offright", "offright", nil, 3.4, Vector3.new(4, 4, -12))
	task.wait(1.2)
	Lab.shot("06b-offright")
	task.wait(5)
	test("07-leg", "leg", nil, 3, aisle)
	test("08-offwrong", "offwrong", nil, 4.2, Vector3.new(4, 4, -12))
	task.wait(6)
	test("09-fork", "fork", nil, 3.5, Vector3.new(-3.6, 4.5, -60))
	test("10-stop", "stop", { id = "Shelter", hard = 0.6, most = 3 }, 9, Vector3.new(31, 2, -17))
	test("11-leave", "leave", nil, 3, Vector3.new(-3.6, 4.5, -60))
	test("12-home", "home", nil, 5, Vector3.new(16, 3, -16))
	task.wait(6)
	test("13-end", "nothing", nil, 1, Vector3.new(16, 3, -16))
	test("14-night", "night", 2, 3, aisle)
	test("15-kinds", "kinds", nil, 2, Vector3.new(0, 7, 20))
	test("16-parts", "parts", nil, 2, Vector3.new(0, 5, 20))
	test("17-coins", "coins", 500, 1, Vector3.new(6, 4, -10))
	test("18-forget", "forget", nil, 3, aisle)
	RS.Remotes.Tell.OnClientEvent:Connect(function(what)
		if what == "lost" then
			look = BusPlan.DRIVER.Position + Vector3.new(0, 2.5, 0)
			for i = 1, 5 do task.wait(0.45) task.spawn(Lab.shot, "19-lost" .. i) end
		end
	end)
	test("19-lose", "lose", nil, 6, aisle)
	task.wait(1)
	look = BusPlan.DRIVER.Position + Vector3.new(0, 2, 0)
	for i = 1, 5 do task.wait(1.5) Lab.shot("20-lost" .. i) end
	Lab.log("RESULT", "phase", Ride.now().phase, "words", table.concat(seen, " "):sub(1, 160), "free", Hands.isFree())
end
