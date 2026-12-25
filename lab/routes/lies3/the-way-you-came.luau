-- Night 3, played with real steps: the mirrors: dance, a wrong one, the open one. bash lab/routes/lies1/run.sh plays all three side by side.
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
			if d.Magnitude < 1 or d.Magnitude > 200 then break end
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
		for i = steps - 1, 1, -1 do if w.elsewhere and w.elsewhere.inside then break end go(list[i].x, list[i].z, 5) end
		if w.elsewhere and w.elsewhere.inside then return end
		go(w.plan.start.x, 5, 5)
	end

	ask:FireServer("test", "nights", 2) task.wait(0.3)
	ask:FireServer("test", "night", 3)
	wait(function() return Watch.state == "in" and Watch.world ~= w end, 40) task.wait(1.2)
	w = Watch.world
	local loop, e = w.plan.loop, w.elsewhere
	task.spawn(function()
		local f = loop.from
		local function far() local p = here() return (p.X - f.x) * f.nx + (p.Z - f.z) * f.nz end
		wait(function() return w.carrying and far() > -8 end, 20) Lab.shot("0a_door")
		wait(function() return far() > 1 and far() < 4 end, 9) Lab.shot("0b_before")
		wait(function() return e.inside end, 6) Lab.shot("0c_after")
	end)
	fetch(3)
	wait(function() return e.inside end, 6) task.wait(0.8)
	go(loop.x, loop.z - 1, 5)
	Lab.log("INSIDE", e.inside, here(), "figures", #e.panes, e.panes[1].figure ~= nil)
	Lab.shot("1_mirrors") task.wait(0.3)
	local r = e.where[Lab.player.UserId].right
	go(loop.exits[3].x, loop.exits[3].z + 11) look(v3(loop.exits[3].x, 4, loop.exits[3].z)) task.wait(1.7)
	key("Q") task.wait(0.7) Lab.shot("2_dance") task.wait(1.9) Lab.shot("3_late") task.wait(0.3)
	local x = loop.exits[r % 5 + 1]
	go(x.x, x.z + 0.5, 4) task.wait(0.3) Lab.shot("4_wrong") Lab.log("WRONG", e.inside, "hit", e.panes[r % 5 + 1].hit > 0)
	x = loop.exits[r] go(x.x, x.z + 8) look(v3(x.x, 4, x.z)) task.wait(0.3) Lab.shot("5_right")
	go(x.x, x.z + 0.5, 5)
	wait(function() return not e.inside end, 4) task.wait(0.8) Lab.log("BACK", e.inside, here()) Lab.shot("6_back") task.wait(0.3)
	wait(function() return w.open end, 15) go(w.plan.start.x, -1.5, 6)
	wait(function() return Watch.state == "choose" end, 8) Lab.log("END", Watch.state)
end
