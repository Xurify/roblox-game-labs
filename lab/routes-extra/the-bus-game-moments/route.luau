-- Shows one or more moments of the bus game and films each of them as single pictures. PART is put in by run.sh.
-- Beside it a watcher looks at the camera in every frame and complains when it moves further than a camera can.
return function(Lab)
	local PART = "@PART@"
	local RS, Run = game:GetService("ReplicatedStorage"), game:GetService("RunService")
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	local cam = workspace.CurrentCamera
	pcall(function() game:GetService("TextChatService").ChatWindowConfiguration.Enabled = false end)
	local function test(what, v) RS.Remotes.Ask:FireServer("test", what, v) end
	local function ask(...) RS.Remotes.Ask:FireServer(...) end

	-- the watcher
	local MOVE, TURN = 75, 9 -- studs and radians a second; a cut would be hundreds
	local last, lastAt, jumps, n = nil, nil, 0, 0
	local mark, top, topTurn, frames = "", 0, 0, {}
	local moments, watching
	local mine = 0 -- frames in which the test itself turned the head
	Run:BindToRenderStep("watch", 5000, function(dt)
		local at = cam.CFrame
		mine = math.max(0, mine - 1)
		-- when nothing at all can be seen the picture may be somewhere else
		if moments and moments.mood.now("tint") < 0.06 then mine = 2 end
		if last and watching and mine == 0 then
			local step = (at.Position - last.Position).Magnitude
			local turn = math.acos(math.clamp(at.LookVector:Dot(last.LookVector), -1, 1))
			n += 1
			top, topTurn = math.max(top, step / dt), math.max(topTurn, turn / dt)
			if step > 0.6 + MOVE * dt or turn > 0.12 + TURN * dt then
				jumps += 1
				Lab.log("JUMP", mark, moments.playing() or "-", string.format("%.2f studs %.0f deg in %.3f s, from %s to %s", step, math.deg(turn), dt, tostring(last.Position), tostring(at.Position)))
			end
			local roll = math.deg(math.asin(math.clamp(at.RightVector.Y, -1, 1)))
			if math.abs(roll) > 3 then Lab.log("ROLL", mark, string.format("%.1f", roll)) end
			if mark ~= "" then
				table.insert(frames, string.format("%.2f:%.1f,%.1f,%.1f v%.0f", os.clock() - lastAt, at.X, at.Y, at.Z, step / dt))
			end
		end
		last = at
	end)
	-- `count` pictures, one every `gap` seconds
	local function film(name, count, gap)
		mark, top, topTurn, frames, lastAt = name, 0, 0, {}, os.clock()
		local t0 = os.clock()
		for i = 1, count do
			while os.clock() - t0 < (i - 1) * gap do task.wait() end
			-- one after the other, so that the pictures are in the right order
			Lab.shot(string.format("%s-%02d", name, i))
		end
		task.wait(0.4)
		Lab.log("FILM", name, string.format("fastest %.0f studs/s, %.1f rad/s", top, topTurn))
		local out = {}
		for i = 1, #frames, 3 do table.insert(out, frames[i]) end
		Lab.log("PATH", name, table.concat(out, " "))
		mark = ""
	end
	local function wait_(f, most) local t = os.clock() while not f() and os.clock() - t < (most or 20) do task.wait() end return f() end
	local function has(what) return string.find(" " .. PART .. " ", " " .. what .. " ", 1, true) ~= nil end

	local ready = false
	task.spawn(function()
		while not Lab.player:GetAttribute("Ready") do task.wait() end
		ready = true
	end)
	if has("glass") then
		require(client:WaitForChild("Moments", 20):WaitForChild("Glass", 20)).speed = 0.24
		task.wait(1.5)
		Lab.shot("load-1")
		wait_(function() return ready end, 60)
		film("glass", 12, 0.45)
	end
	wait_(function() return ready end, 90)
	moments = require(client.Moments)
	local Ride, Rig, Scenes = require(client.Ride), require(client.Moments.Rig), require(client.Moments.Scenes)
	wait_(function() return require(client.Ui.Title).isOpen() end, 20)
	task.wait(1.3) -- the button comes a moment later
	watching = true -- before that the camera was put in place behind the wet glass
	task.wait(1.2)
	if has("title") then Lab.shot("title") end
	if has("enter") then
		print("LAB_CMD key E 0.1")
		wait_(function() return moments.playing() == "enter" end, 3)
		film("enter", 12, 0.48)
	else
		Scenes.enter()
		task.wait(0.5)
		moments.skip()
	end
	task.wait(1)
	-- a driver who keeps to the lane
	local Rules = require(RS.Shared.Sim.Ride)
	local hand = client:FindFirstChild("Hands") and require(client.Hands)
	hand.steer = function()
		local s = Ride.now()
		if s.phase == "fork" then return 1 end -- right is home
		if s.phase ~= "road" then return 0 end
		return math.clamp(-(s.x * 1.6 + Rules.bend(s.leg.seed, s.dist) * 0.42 * s.speed) / Rules.STEER, -1, 1)
	end
	local function phase() return Ride.now().phase end
	local function face(at) mine = 3 cam.CFrame = CFrame.lookAt(cam.CFrame.Position, at) end
	-- on the road, with the landscape there and the depot out of sight
	local function onRoad(kind)
		wait_(function() return Lab.player:GetAttribute("Loaded") end, 60)
		test("leg", kind)
		task.wait(0.3)
		ask("wheel", true)
		wait_(function() return phase() == "road" and Ride.now().dist > 7 and Ride.now().studs > 220 end, 30)
	end
	if has("quick") then
		-- somebody who runs to the wheel before anything outside is built
		ask("wheel", true)
		local t0 = os.clock()
		wait_(function() return phase() == "road" end, 3)
		local Gate = require(client.Moments.Gate)
		wait_(Gate.clear, 60)
		Lab.log("QUICK", string.format("%.1f s from the lever to the open gate", os.clock() - t0))
		film("quick", 12, 0.5)
	end
	if has("leave") or has("arrive") then
		wait_(function() return Lab.player:GetAttribute("Loaded") end, 60)
		task.wait(0.5)
		ask("wheel", true)
		wait_(function() return phase() == "road" end, 3)
		task.delay(0.6, face, Vector3.new(-2, 6, -60))
		if has("leave") then film("leave", 12, 0.42) end
	end
	if has("arrive") then
		wait_(function() local s = Ride.now() return s.leg.length - s.dist < 6 end, 20)
		film("arrive", 20, 0.45)
	end
	for _, kind in { "town", "sea", "paper", "wires" } do
		if has(kind) then
			test("leg", kind == "sea" and "town" or "sea")
			task.wait(0.4)
			if string.lower(require(client.Moments).kindOf()) ~= (kind == "sea" and "town" or "sea") then task.wait(9) end
			test("leg", kind)
			task.wait(0.2)
			ask("wheel", true)
			task.wait(0.3)
			face(Vector3.new(-2, 6, -60))
			task.wait(1.4)
			film(kind, 16, 0.4)
		end
	end
	for _, kind in { "town", "sea", "paper", "wires" } do
		if has("fronts") then
			-- what the bus is going to drive through, seen without the bus
			test("leg", kind == "sea" and "town" or "sea")
			task.wait(0.4)
			if string.lower(require(client.Moments).kindOf()) ~= (kind == "sea" and "town" or "sea") then task.wait(9) end
			test("leg", kind)
			task.wait(0.3)
			ask("wheel", true)
			local road = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("Road")
			local gate = nil
			wait_(function() gate = road and road:FindFirstChild("Portal") local f = gate and gate:FindFirstChild("Front") return f and math.abs(f.Position.X) < 60 and f.Position.Z > -118 end, 8)
			watching = false
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = CFrame.lookAt(Vector3.new(-9, 7, -34), Vector3.new(0, 19, -110))
			cam.FieldOfView = 70
			task.wait(0.12)
			Lab.shot("front-" .. kind)
			cam.CameraType = Enum.CameraType.Custom
			task.wait(1.2)
			watching = true
			task.wait(6)
		end
	end
	if has("off") or has("offwrong") then
		onRoad("sea")
		test("wrong")
		task.wait(2.5)
		ask("wheel", false)
		task.wait(1)
		face(Vector3.new(0, 4, 10))
		test(has("off") and "offright" or "offwrong")
		task.wait(1.2)
		film("off", 16, 0.62)
		wait_(function() return moments.playing() == "tail" end, 8)
		film("tail", 12, 0.5)
	end
	if has("lost") then
		onRoad("sea")
		test("lose")
		wait_(function() return phase() == "lost" end, 20)
		film("lost", 16, 0.32)
		task.wait(1)
		Lab.shot("lost-after")
	end
	if has("home") or has("again") then
		onRoad("sea")
		test("fork")
		wait_(function() return phase() == "fork" end, 10)
		task.wait(0.5)
		wait_(function() return phase() == "road" end, 8)
		if has("home") then
			wait_(function() local s = Ride.now() return s.leg.length - s.dist < 5.2 end, 20)
			film("home", 20, 0.5)
		end
	end
	if has("again") then
		local HudEnd = require(client.HudEnd)
		wait_(function() return HudEnd.isOpen() end, 30)
		task.wait(2.6)
		print("LAB_CMD key E 0.1")
		wait_(function() return phase() ~= "home" end, 4)
		film("again", 12, 0.4)
	end
	Lab.log("WATCH", n, "frames,", jumps, "jumps")
	if jumps > 0 then print("LAB_DRIVER_ERR the camera jumped " .. jumps .. " times") end
end
