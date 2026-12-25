-- Night 2, played with real steps: the hall of doors: a wrong one, then the right one. bash lab/routes/lies1/run.sh plays all three side by side.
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

	ask:FireServer("test", "nights", 1) task.wait(0.3)
	ask:FireServer("test", "night", 2)
	wait(function() return Watch.state == "in" and Watch.world ~= w end, 40) task.wait(1.2)
	w = Watch.world
	local loop, e = w.plan.loop, w.elsewhere
	fetch(3)
	go(w.plan.start.x + 9, 7) look(v3(w.plan.start.x, 4, -5)) wait(function() return w.open end, 15)
	task.wait(1.6) go(w.plan.start.x + 1, 3) go(w.plan.start.x + 0.5, -1.5, 4)
	wait(function() return e.inside end, 5) task.wait(0.8)
	Lab.log("INSIDE", e.inside, here(), "right", e.where[Lab.player.UserId] and e.where[Lab.player.UserId].right)
	Lab.shot("2_hall") task.wait(0.3)
	local function right() local d = e.where[Lab.player.UserId] return d and d.right end
	-- a wrong one first
	local r = right() local x = loop.exits[r % 4 + 1]
	go(x.x, x.z + 8) look(v3(x.x, 3, x.z)) task.wait(0.4) Lab.shot("3_wrong")
	go(x.x, x.z + 1, 4) wait(function() return right() ~= r end, 3) task.wait(0.9)
	Lab.log("AGAIN", "was", r, "now", right(), here(), "trails", #e.trails) Lab.shot("4_again") task.wait(0.3)
	go(loop.x - 19, loop.z - 5) wait(function() return w.near < 21 end, 15) if w.nearest then look(w.nearest.pos + v3(0, 3, 0)) end task.wait(0.1) Lab.shot("5_doll") Lab.log("DOLL IN HERE", w.near)
	x = loop.exits[right()]
	go(x.x + 1, x.z + 13) look(v3(x.x, 1, x.z + 4)) task.wait(0.3) Lab.shot("6_right") task.wait(0.3)
	go(x.x, x.z + 1, 5)
	wait(function() return Watch.state == "choose" end, 6) task.wait(0.8) Lab.shot("7_out") task.wait(1)
	Lab.log("END", Watch.state)
end
