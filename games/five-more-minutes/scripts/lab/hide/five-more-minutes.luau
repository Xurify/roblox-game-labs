-- Walks to the nearest fold, keeps still, and one of them comes by. Pictures of hiding.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	task.spawn(function() -- past the title
		local Title = require(client.Ui.Title)
		while Watch.phase ~= "title" do
			task.wait(0.1)
		end
		task.wait(3)
		Title.play()
	end)
	local Dreamland = require(client.Look.Dreamland)
	local Tuckers = require(client.Look.Tuckers)
	local cam = workspace.CurrentCamera
	local ask = game.ReplicatedStorage:WaitForChild("Remotes", 20):WaitForChild("Ask", 20)
	local down = {}
	local function hold(k, on)
		if (down[k] or false) ~= on then
			down[k] = on
			print("LAB_CMD " .. (on and "keydown " or "keyup ") .. k)
		end
	end
	local function reach(phase, max)
		for _ = 1, max * 20 do
			if Watch.phase == phase then
				return true
			end
			task.wait(0.05)
		end
		Lab.log("NEVER", phase, "still", Watch.phase)
		return false
	end
	reach("home", 60)
	ask:FireServer("test", "guest", true)
	task.wait(3)
	for _, s in workspace:GetDescendants() do
		if s:IsA("Sound") and s.SoundId:find("1840385420") then
			Lab.log("HUM at home", s.IsPlaying, string.format("%.2f", s.Volume))
		end
	end
	Lab.key("E", 0.08)
	reach("dream", 14)
	ask:FireServer("test", "hold", "teapot")
	task.wait(0.5)
	local goal
	for _ = 1, 260 do
		local r = Lab.root()
		local at = r.Position - Watch.origin
		local best = 1e9
		if not goal then
			for _, f in Dreamland.folds do
				local d = Vector3.new(f.x - at.X, 0, f.z - at.Z).Magnitude
				if d < best then
					best, goal = d, f
				end
			end
		end
		local to = Watch.origin + Vector3.new(goal.x, 0, goal.z)
		if Vector3.new(goal.x - at.X, 0, goal.z - at.Z).Magnitude < 3.4 then
			break
		end
		local rel = cam.CFrame:PointToObjectSpace(Vector3.new(to.X, cam.CFrame.Y, to.Z))
		local yaw = math.atan2(rel.X, -rel.Z)
		hold("Right", yaw > 0.12)
		hold("Left", yaw < -0.12)
		hold("W", math.abs(yaw) < 0.9)
		task.wait(0.05)
	end
	for k in down do
		hold(k, false)
	end
	task.wait(0.4)
	ask:FireServer("test", "come")
	for i = 1, 6 do
		task.wait(1.5)
		local r = Lab.root()
		local k = Tuckers.list[1]
		local far = k and (Vector3.new(k.x, 0, k.z) - (r.Position - Watch.origin) * Vector3.new(1, 0, 1)).Magnitude
			or -1
		Lab.log(
			"HIDE",
			i,
			"hidden",
			tostring(Watch.hidden),
			"caught",
			tostring(Watch.caught),
			"she is",
			math.round(far),
			"studs away"
		)
		Lab.shot("hide-" .. i)
	end
end
