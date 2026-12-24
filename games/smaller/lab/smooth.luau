-- Does the picture move evenly? Walks straight over the carpet at five sizes, once while shrinking fast, and measures how
-- much the speed of the camera changes from one frame to the next. ROUTE=smooth bash lab/go.sh smooth x 60
return function(Lab)
	local Run = game:GetService("RunService")
	local Ask = game:GetService("ReplicatedStorage"):WaitForChild("Ask", 20)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	Watch.wait()
	task.wait(2.5)
	while Watch.state ~= "play" or not Watch.round do
		print("LAB_CMD key Enter 0.07") -- a busy PC may swallow the first one
		task.wait(3)
	end
	local list, on, lastAt = {}, false, nil
	Run:BindToRenderStep("LabSmooth", Enum.RenderPriority.Last.Value, function(dt)
		local at = workspace.CurrentCamera.CFrame.Position
		if on and lastAt and dt < 0.1 then
			table.insert(list, { v = (at - lastAt).Magnitude / dt, h = Watch.body.h, dt = dt })
		end
		lastAt = at
	end)
	local function walk(name, x, z, secs)
		local b = Watch.body
		Watch.eye.yaw = math.atan2(b.x - x, b.z - z)
		task.wait(0.5)
		print("LAB_CMD keydown W")
		task.wait(0.8)
		table.clear(list)
		on = true
		task.wait(secs)
		on = false
		print("LAB_CMD keyup W")
		local n, sum, worst, dts = #list, 0, 0, 0
		for _, f in list do
			sum += f.v / f.h ^ 0.462
			dts += f.dt
		end
		local mean, dev = sum / n, 0
		for _, f in list do
			local d = math.abs(f.v / f.h ^ 0.462 / mean - 1)
			dev += d
			worst = math.max(worst, d)
		end
		Lab.log(
			"EVEN",
			name,
			string.format(
				"size %.1f, %.0f fps, speed changes by %.1f %% on average, %.1f %% at worst, %d frames, ends at %.0f,%.2f,%.0f",
				b.h,
				n / dts,
				dev / n * 100,
				worst * 100,
				n,
				b.x,
				b.y,
				b.z
			)
		)
		task.wait(0.4)
	end
	walk("to the carpet", 100, 48, 0.3)
	local far, near = Vector3.new(196, 0, 48), Vector3.new(96, 0, 48) -- north of the low table
	for i, s in { 49, 20, 8, 4.4, 2 } do
		Ask:FireServer("tester", "size", s)
		task.wait(0.6)
		local to = if i % 2 == 1 then far else near
		walk("straight", to.X, to.Z, if s > 30 then 0.7 elseif s > 10 then 1.4 else 3)
	end
	Ask:FireServer("tester", "size", 34)
	task.wait(0.4)
	walk("while shrinking fast", Watch.body.x < 146 and far.X or near.X, 48, 1.4)
	task.spawn(Lab.shot, "end")
	task.wait(1)
end
