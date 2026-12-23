-- The title, the way to the clock and falling asleep, with the path of the camera in the log. Stops when you land.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local cam = workspace.CurrentCamera
	local t0 = os.clock()
	while Watch.phase ~= "title" and os.clock() - t0 < 60 do
		task.wait(0.05)
	end
	task.wait(4)
	Lab.shot("title")
	-- every frame of the camera
	local last, speed, at = cam.CFrame, Vector3.zero, os.clock()
	local lines = {}
	local start = os.clock()
	local c = game:GetService("RunService").PreRender:Connect(function()
		local now = os.clock()
		local dt = now - at
		at = now
		if dt > 0 then
			local v = (cam.CFrame.Position - last.Position) / dt
			local _, ang = (last.Rotation:Inverse() * cam.CFrame.Rotation):ToAxisAngle()
			table.insert(
				lines,
				string.format(
					"%.3f %.1f %.1f %.1f v=%.1f dv=%.1f turn=%.0f fov=%.0f %s",
					now - start,
					cam.CFrame.X,
					cam.CFrame.Y,
					cam.CFrame.Z,
					v.Magnitude,
					(v - speed).Magnitude,
					math.deg(ang) / dt,
					cam.FieldOfView,
					Watch.phase
				)
			)
			last, speed = cam.CFrame, v
		end
	end)
	Lab.key("Space", 0.06)
	task.wait(2.2)
	Lab.shot("clock")
	Lab.key("E", 0.06)
	while Watch.phase ~= "fall" do
		task.wait()
	end
	local f0 = os.clock()
	local n = 0
	while Watch.phase == "fall" or os.clock() - f0 < 8 do
		n += 1
		task.spawn(Lab.shot, string.format("f%02d_%03d", n, (os.clock() - f0) * 100))
		task.wait(0.27)
		if n > 40 then
			break
		end
	end
	c:Disconnect()
	for _, l in lines do
		print("CAM " .. l)
	end
	task.wait(1)
	Lab.finish()
end
