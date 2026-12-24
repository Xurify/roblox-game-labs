-- The places one looks at most, one picture each: title, bedroom, first look, the zip, the hole in the canopy, every layer.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local ask = game.ReplicatedStorage:WaitForChild("Remotes", 20):WaitForChild("Ask", 20)
	local cam = workspace.CurrentCamera
	local function reach(phase, sec)
		local t = os.clock()
		while Watch.phase ~= phase and os.clock() - t < sec do
			task.wait()
		end
		if Watch.phase ~= phase then
			Lab.log("NEVER", phase, "still", Watch.phase)
		end
	end
	local pose = nil
	game:GetService("RunService"):BindToRenderStep("Sights", Enum.RenderPriority.Camera.Value + 2, function()
		if pose then
			cam.CFrame = pose
		end
	end)
	reach("title", 90)
	task.wait(4.5)
	Lab.shot("title")
	task.wait(0.4)
	Lab.key("Space", 0.06)
	task.wait(2.2)
	Lab.key("D", 0.05)
	Lab.key("D", 0.05)
	Lab.key("D", 0.05)
	Lab.key("D", 0.05)
	Lab.key("D", 0.05)
	Lab.key("D", 0.05)
	Lab.key("D", 0.05)
	Lab.key("D", 0.05)
	Lab.key("D", 0.05)
	Lab.key("D", 0.05)
	task.wait(0.8)
	Lab.shot("home")
	Lab.key("E", 0.06)
	reach("fall", 40)
	reach("dream", 15)
	task.wait(1)
	Lab.shot("first")
	local o = Watch.origin
	local function look(name, from, to)
		pose = CFrame.lookAt(o + from, o + to)
		task.wait(0.7)
		Lab.shot(name)
		task.wait(0.3)
	end
	look("hole", Vector3.new(0, 26, 60), Vector3.new(60, 60, -120))
	look("sock", Vector3.new(-20, 60, 20), Vector3.new(-70, 120, -160))
	pose = nil
	for l = 2, 6 do
		local n = Watch.layer
		ask:FireServer("test", "layer")
		local t = os.clock()
		while Watch.layer == n and os.clock() - t < 10 do
			task.wait()
		end
		task.wait(4.6)
		if Watch.phase ~= "dream" then
			break
		end
		Lab.shot("layer" .. l)
		task.wait(0.3)
		if l == 3 then
			for _, p in workspace.Dream:GetDescendants() do
				if p:IsA("MeshPart") and p:GetAttribute("Shape") == "slider" and p.Position.Y > -300 then
					local at = p.Position - o
					local mid = Vector3.zero
					for _, q in workspace.Dream:GetDescendants() do
						if q:IsA("MeshPart") and q:GetAttribute("Shape") == "under6" and q.Position.Y > -300 then
							mid = q.Position - o
						end
					end
					look("zip", mid + (mid - at).Unit * 34 + Vector3.new(0, 17, 0), mid + (at - mid).Unit * 8)
					look("zipfar", mid * 0.2 + Vector3.new(0, 14, 0), mid)
				end
			end
			pose = nil
			task.wait(0.4)
		end
	end
	Lab.log("fps", Lab.fps(1))
	Lab.finish()
end
