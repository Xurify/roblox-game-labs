-- All the changes of an evening, one after the other, each with pictures in quick order and the path of the camera in the log:
-- eyes open, falling asleep, a layer deeper, under a fold, tucked in, the alarm. ONLY = "layer hide" runs some of them.
return function(Lab)
	local ONLY = nil
	local function want(name)
		return ONLY == nil or string.find(ONLY, name, 1, true) ~= nil
	end
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local Lids = require(client.Moments.Lids)
	-- the pictures leave out signs that float above everything
	task.spawn(function()
		local tag = Lab.player.PlayerGui:WaitForChild("Offer", 60)
		if tag then
			tag.AlwaysOnTop = false
		end
	end)
	local ask = game.ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask")
	local cam = workspace.CurrentCamera
	local last, at, start = cam.CFrame, os.clock(), os.clock()
	local lines = {}
	local moment = "boot"
	game:GetService("RunService").PreRender:Connect(function()
		local now = os.clock()
		local dt = now - at
		if dt > 0 then
			at = now
			local _, ang = (last.Rotation:Inverse() * cam.CFrame.Rotation):ToAxisAngle()
			table.insert(
				lines,
				string.format(
					"%.4f %.2f %.2f %.2f x turn=%.0f fov=%.1f %s",
					now - start,
					cam.CFrame.X,
					cam.CFrame.Y,
					cam.CFrame.Z,
					math.deg(ang) / dt,
					cam.FieldOfView,
					moment
				)
			)
			last = cam.CFrame
		end
	end)
	local function shots(name, seconds, gap)
		moment = name
		local t0 = os.clock()
		local n = 0
		while os.clock() - t0 < seconds do
			n += 1
			task.spawn(Lab.shot, string.format("%s_%02d_%03d", name, n, (os.clock() - t0) * 100))
			task.wait(gap)
		end
	end
	local function wait(phase, max)
		local t0 = os.clock()
		while Watch.phase ~= phase and os.clock() - t0 < max do
			task.wait()
		end
		if Watch.phase ~= phase then
			Lab.log("NEVER", phase, "still", Watch.phase)
		end
	end
	local t0 = os.clock()
	while Watch.phase ~= "title" and os.clock() - t0 < 60 do
		task.wait()
	end
	if want("open") then
		while Lids.closed and os.clock() - t0 < 60 do
			task.wait()
		end
		shots("open", 3.4, 0.28)
	else
		task.wait(4)
	end
	Lab.key("Space", 0.06)
	moment = "toclock"
	task.wait(1.4)
	for _ = 1, 4 do
		Lab.key("D", 0.05)
	end
	task.wait(0.8)
	Lab.key("E", 0.06)
	wait("fall", 5)
	if want("fall") then
		shots("fall", 7.6, 0.3)
	else
		task.wait(1)
		moment = "skip"
		Lab.key("Space", 0.06)
	end
	wait("dream", 12)
	moment = "walk"
	task.wait(0.8)
	if want("hide") then
		ask:FireServer("test", "fold")
		moment = "hide"
		local h0 = os.clock()
		while not Watch.hidden and os.clock() - h0 < 0.9 do
			task.wait()
		end
		shots("hide", 2.4, 0.19)
		ask:FireServer("test", "come")
		task.wait(2.6)
		Lab.shot("hidden")
		moment = "walk"
		Lab.key("S", 0.5)
		task.wait(1)
	end
	if want("layer") then
		ask:FireServer("test", "layer")
		local n = Watch.layer
		local l0 = os.clock()
		while Watch.layer == n and os.clock() - l0 < 20 do
			task.wait()
		end
		shots("layer", 3, 0.2)
		moment = "walk"
	end
	if want("tuck") then
		task.wait(0.4)
		-- one of them really comes; pictures from the moment it has you
		ask:FireServer("test", "come")
		moment = "tuck"
		local c0 = os.clock()
		while not Watch.caught and os.clock() - c0 < 14 do
			task.wait()
		end
		shots("tuck", 5.6, 0.25)
		wait("home", 12)
		moment = "home"
		task.wait(1.2)
		Lab.shot("empty")
		Lab.key("E", 0.06)
		wait("dream", 12)
		moment = "walk"
	end
	if want("alarm") then
		task.wait(0.6)
		ask:FireServer("test", "hold", "sheep")
		task.wait(1)
		Lab.key("E", 0.06)
		task.wait(1)
		Lab.shot("offer")
		Lab.key("E", 0.06)
		task.wait(0.6)
		ask:FireServer("test", "ring")
		task.wait(3)
		Lab.shot("ringing")
		wait("wake", 20)
		shots("alarm", 5.4, 0.2)
		moment = "home"
		task.wait(1.6)
		Lab.shot("end")
		Lab.key("P", 0.06)
		shots("settings", 1.1, 0.2)
		task.wait(0.8)
		Lab.shot("settings")
		Lab.key("P", 0.06)
		task.wait(1)
		local gear = require(client.Ui.Home).settings
		local p, s = gear.AbsolutePosition, gear.AbsoluteSize
		local inset = game:GetService("GuiService"):GetGuiInset()
		Lab.clickAt(p.X + s.X / 2, p.Y + s.Y / 2 + inset.Y, 0.1)
		task.wait(1)
		Lab.log("SETTINGS by mouse", require(client.Ui.Pause).open)
	end
	task.wait(0.5)
	for _, l in lines do
		print("CAM " .. l)
	end
	task.wait(1)
	Lab.finish()
end
