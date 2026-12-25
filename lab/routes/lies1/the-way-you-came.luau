-- Night 1, played with real steps: the crate, the giant hand, Leah out. bash lab/routes/lies1/run.sh plays all three side by side.
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local ask = RS.Remotes.Ask
	local cam = workspace.CurrentCamera
	local v3 = Vector3.new
	local function wait(f, max) local t = os.clock() while not f() and os.clock() - t < (max or 30) do task.wait(0.03) end return f() end
	local function key(k, s) print("LAB_CMD key " .. k .. " " .. (s or 0.07)) end
	local seen = 0
	task.spawn(function() while true do while seen < #Watch.beats do seen += 1 local b = Watch.beats[seen] Lab.log("BEAT", b.what, type(b.detail) == "table" and "" or tostring(b.detail)) end task.wait(0.03) end end)
	local function here() return Lab.root().Position - Watch.world.origin end
	local function look(at) cam.CFrame = CFrame.lookAt(cam.CFrame.Position, Watch.world.origin + at) end
	-- walks there by itself: real steps, the server checks them
	local function go(x, z, max)
		local hum = Lab.player.Character:FindFirstChildOfClass("Humanoid")
		local t = os.clock()
		while os.clock() - t < (max or 12) do
			local d = v3(x, 0, z) - here() * v3(1, 0, 1)
			if d.Magnitude < 1 then break end
			look(v3(x, 4.5, z) + d.Unit * 6)
			hum:MoveTo(Lab.root().Position + d)
			task.wait(0.05)
		end
		hum:MoveTo(Lab.root().Position)
		Lab.log("AT", math.floor(here().X), math.floor(here().Z), "want", x, z)
	end
	wait(function() return Watch.state == "title" end, 40)
	wait(function() return Lab.find("Play") end, 30) task.wait(1) Lab.click("Play")
	wait(function() return Watch.state == "in" end, 30) task.wait(1.2)
	local w = Watch.world
	-- a few steps into the house, somebody on your back, and home again before the first doll
	local function fetch(steps)
		go(w.plan.start.x, 6, 4)
		local r, n = w.plan.route, 0
		local list = {}
		for i = 1, #r do if r[i].z > 7 or math.abs(r[i].x - w.plan.start.x) > 8 then table.insert(list, r[i]) end end
		for i = 1, steps do go(list[i].x, list[i].z, 5) end
		ask:FireServer("test", "person")
		wait(function() return w.carrying end, 3) Lab.log("CARRYING", w.carrying)
		for i = steps - 1, 1, -1 do go(list[i].x, list[i].z, 5) end
		if w.elsewhere and w.elsewhere.inside then return end
		go(w.plan.start.x, 5, 5)
	end

	local little, b = w.little, w.plan.block
	Lab.log("CRATE", b ~= nil, w.crate ~= nil, "in little", little.crate ~= nil)
	go(w.plan.start.x, 4) look(v3(b.x, 4, b.z)) task.wait(0.3) Lab.shot("1_way") task.wait(0.3)
	go(b.x, b.z - 3, 3) Lab.log("HELD UP", here().Z < b.z)
	local at = little.at - w.origin
	go(at.X, at.Z - 5.6) look(at) task.wait(0.5) Lab.shot("2_table") task.wait(0.4)
	Lab.log("TARGET", Watch.target, "began", Watch.began)
	key("E") look(v3(b.x, 5, b.z)) task.wait(1.35) Lab.shot("3_hand") task.wait(0.35) Lab.shot("4_grab") task.wait(0.35) Lab.shot("5_up")
	look(v3(at.X + 5, 36, -13)) task.wait(0.6) Lab.shot("6_giant")
	Lab.log("LIFTED", Watch.lifted, "began", w.now - (Watch.began or 0), "crate done", w.crate.done)
	fetch(3)
	wait(function() return w.open end, 15) go(w.plan.start.x, -1.5, 5)
	wait(function() return Watch.state == "choose" end, 6) Lab.log("END", Watch.state)
end
