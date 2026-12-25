-- Plays the lie of night NIGHT for real: tester puts the kid on your back and you in the room, the rest is walking.
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local Tricks = require(RS.Shared.Sim.Tricks)
	local ask = RS.Remotes.Ask
	local cam = workspace.CurrentCamera
	local v3 = Vector3.new
	local me = Lab.player.UserId
	local function wait(f, max) local t = os.clock() while not f() and os.clock() - t < (max or 30) do task.wait(0.03) end return f() end
	local seen = 0
	task.spawn(function() while true do while seen < #Watch.beats do seen += 1 local b = Watch.beats[seen] Lab.log("BEAT", b.what, type(b.detail) == "table" and "" or tostring(b.detail)) end task.wait(0.03) end end)
	local function here() return Lab.root().Position - Watch.world.origin end
	local function look(at) cam.CFrame = CFrame.lookAt(cam.CFrame.Position, Watch.world.origin + at) end
	local function go(x, z, max, back)
		local hum = Lab.player.Character:FindFirstChildOfClass("Humanoid")
		local t = os.clock()
		while os.clock() - t < (max or 12) do
			local d = v3(x, 0, z) - here() * v3(1, 0, 1)
			if d.Magnitude < 1 or d.Magnitude > 200 then break end
			look(if back then here() + v3(0, 0, 20) else v3(x, 4.5, z) + d.Unit * 6)
			hum:MoveTo(Lab.root().Position + d)
			task.wait(0.05)
		end
		hum:MoveTo(Lab.root().Position)
	end
	wait(function() return Watch.state == "title" end, 40)
	wait(function() return Lab.find("Play") end, 30) task.wait(0.6) Lab.click("Play")
	wait(function() return Watch.state == "in" end, 30) task.wait(0.8)
	local w = Watch.world
	ask:FireServer("test", "nights", NIGHT - 1) task.wait(0.2)
	ask:FireServer("test", "night", NIGHT)
	wait(function() return Watch.state == "in" and Watch.world ~= w end, 40) task.wait(1)
	w = Watch.world
	local loop, e = w.plan.loop, w.elsewhere
	Lab.log("KIND", loop.kind, "kid", w.plan.name)
	-- in by the front door, along the yarn into the next room, and back through the door that was not there
	go(w.plan.start.x, 5, 4)
	local f = loop.from
	local function far() local p = here() return (p.X - f.x) * f.nx + (p.Z - f.z) * f.nz end
	go(f.x + f.nx * 5, f.z + f.nz * 5, 6) go(f.x - f.nx * 9, f.z - f.nz * 9, 4)
	ask:FireServer("test", "person") wait(function() return w.carrying end, 3) task.wait(0.4)
	look(v3(f.x, 4, f.z)) task.wait(0.3) Lab.shot("0_door") task.wait(0.2)
	go(f.x, f.z, 3) go(f.x + f.nx * 8, f.z + f.nz * 8, 3)
	if not wait(function() return e.inside end, 1.5) then Lab.log("NO PASSAGE", here()) ask:FireServer("test", "loop") end
	wait(function() return e.inside and e.room.state end, 6) task.wait(0.9)
	local room = e.room
	local function s() return room.state end
	Lab.shot("1_start") task.wait(0.2)
	local x0, z0 = loop.x0, loop.z0
	if loop.kind == "train" then
		go(s().pedals[1].x, s().pedals[1].z) task.wait(0.3) look(v3(s().station.x, 5, s().station.z)) task.wait(0.2) Lab.shot("2_pedal")
		go(s().station.x, s().station.z)
		look(v3(loop.exits[1].x, 4, z0)) task.wait(1) Lab.shot("3_waiting")
		Lab.log("RIDES", wait(function() return room.put ~= nil end, 20)) task.wait(1.6) Lab.shot("4_ride")
		wait(function() return room.put == nil end, 8) Lab.log("OVER THERE", here())
	elseif loop.kind == "kids" then
		go(loop.x0 + 8, loop.z1 - 13) look(v3(loop.x0, 4, loop.z1 - 13)) task.wait(0.4) Lab.shot("2_photo")
		local k = s().kid % #s().stools + 1
		go(s().stools[k].x, s().stools[k].z + 8) look(v3(s().stools[k].x, 3, s().stools[k].z)) task.wait(0.4) Lab.shot("3_wrong")
		go(s().stools[k].x, s().stools[k].z + 2.5, 3) task.wait(0.4) Lab.shot("3b_sheets") go(loop.x, loop.z) task.wait(2.5)
		k = s().stools[s().kid] go(k.x, loop.z - 6) go(k.x, k.z + 8) look(v3(k.x, 3, k.z)) task.wait(0.3) Lab.shot("4_right")
		go(k.x, k.z + 2.8, 4) wait(function() return s().open end, 3) Lab.log("OPEN", s().open)
		go(loop.exits[1].x, z0 + 5)
	elseif loop.kind == "dark" then
		go(loop.exits[5].x, z0 + 6) go(loop.exits[1].x, z0 + 6) go(loop.exits[1].x + 3, z0 + 17)
		local t0 = os.clock()
		wait(function() for _, l in room.bits.lamps do if l.Position.Y > -100 and math.abs(l.Position.X - w.origin.X - loop.exits[s().right].x) < 5 and l.Position.Z - w.origin.Z < z0 + 12 then return true end end return false end, 24)
		look(v3(loop.exits[s().right].x, 7, z0)) task.wait(0.1) Lab.shot("2_lamp") Lab.log("SEEN after", os.clock() - t0)
	elseif loop.kind == "walls" then
		go(s().plate.x, s().plate.z) task.wait(0.4) look(v3(x0 + 30, 9, loop.z1 - 10)) task.wait(0.2) Lab.shot("2_plate") task.wait(5)
		go(x0 + 27, z0 + 17) look(v3(x0 + 40, 7, z0 + 15)) task.wait(0.3) Lab.shot("3_edge")
		go(x0 + 33, z0 + 17) Lab.shot("4_turning") task.wait(1) Lab.shot("5_turned")
		go(x0 + 56, z0 + 15) look(v3(x0 + 40, 9, z0 + 5)) task.wait(0.3) Lab.shot("6_back")
		Lab.log("BARS UP", wait(function() return s().open end, 25)) go(x0 + 66, z0 + 15) task.wait(1) look(v3(loop.exits[1].x, 5, z0)) task.wait(0.2) Lab.shot("7_ceiling")
	elseif loop.kind == "follow" then
		Lab.shot("2_before") local shots = 0
		local t0 = os.clock()
		local i = 1
		while os.clock() - t0 < 40 and e.inside and s() do
			local path = s().path
			if i >= #path then break end
			local x, z, _, _, looking = Tricks.guide(s(), workspace:GetServerTimeNow())
			local to = path[i]
			if looking == 0 and (z < to.z - 5 or z < z0) then
				if (v3(to.x, 0, to.z) - here() * v3(1, 0, 1)).Magnitude < 1.3 then i += 1 else go(to.x, to.z, 0.12) end
			else
				Lab.player.Character:FindFirstChildOfClass("Humanoid"):MoveTo(Lab.root().Position)
				if looking == 2 and shots < 2 then shots += 1 look(v3(x, 4, z)) task.wait(0.1) Lab.shot("3_looks" .. shots) end
			end
			task.wait(0.03)
		end
		Lab.log("FOLLOWED", os.clock() - t0, here())
	elseif loop.kind == "backwards" then
		go(loop.x, z0 + 12) look(v3(loop.x, 4, z0)) task.wait(0.4) Lab.shot("2_doors") look(v3(loop.x, 0, z0 + 32)) task.wait(0.4) Lab.shot("3_away")
		local x = loop.exits[e.where[me].right] go(x.x, x.z + 16) go(x.x, x.z + 9) look(v3(x.x, 1, x.z + 26)) task.wait(0.4) Lab.shot("4_lined_up")
		go(x.x, x.z - 7, 6, true)
	elseif loop.kind == "swap" then
		wait(function() return room.figure end, 8) task.wait(2) Lab.shot("2_copy")
		for i, m in s().order do
			local at, from = s().marks[m], here()
			-- between the marks, never over one
			local lane = z0 + 18.5
			if (from - v3(at.x, from.Y, at.z)).Magnitude > 14 then go(from.X, lane) go(at.x, lane) end
			go(at.x, at.z, 5)
			if s().dances[i] then print("LAB_CMD key Q 0.07") task.wait(0.6) end
			wait(function() return (s().steps[tostring(me)] or 0) >= i end, 3) Lab.log("STEP", i, s().steps[tostring(me)])
		end
		wait(function() return s().open end, 3) look(v3(loop.x, 5, z0)) task.wait(0.8) Lab.shot("3_doors") Lab.log("OPEN", s().open)
		local x = loop.exits[s().right] go(loop.x, z0 + 18.5) go(x.x, z0 + 6)
	end
	if loop.kind ~= "backwards" then
		local r = (s() and s().right) or 1
		local x = loop.exits[r]
		go(x.x, x.z + 5) look(v3(x.x, 4, x.z - 10)) task.wait(0.7) Lab.shot("8_out")
		go(x.x, x.z - 7, 5)
	end
	Lab.log("LEFT", wait(function() return not e.inside end, 4), here())
	task.wait(0.8) Lab.shot("9_hall")
	-- and home
	local i = v3(f.x + f.nx * 14, 0, f.z + f.nz * 14) go(i.X, i.Z, 3)
	go(w.plan.start.x + 8, 7, 6) 
	local t1 = os.clock()
	while not w.open and os.clock() - t1 < 45 and Watch.state == "in" do
		-- step aside for a doll that comes close
		if w.near < 8 and w.nearest then
			local p, d = here(), here() - w.nearest.pos
			local side = v3(d.X, 0, d.Z).Unit * 5
			go(math.clamp(p.X + side.X, w.plan.rooms[1].x * 10 + 3, (w.plan.rooms[1].x + w.plan.rooms[1].w) * 10 - 3), math.clamp(p.Z + side.Z, 4, w.plan.rooms[1].d * 10 - 3), 0.3)
		end
		task.wait(0.05)
	end
	go(w.plan.start.x, 3, 4) go(w.plan.start.x, -2, 3)
	wait(function() return Watch.state ~= "in" end, 4) task.wait(if NIGHT == 10 then 5 else 0.5) Lab.shot("a_home")
	Lab.log("END", Watch.state)
end
