-- The real server and the real character, but no Main.client: World draws what Tell says.
-- Build a copy of the game without src/client/Main.client.luau into lab/out/noclient, then add --builds lab/out/noclient
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	require(client:WaitForChild("Night", 10)).load()
	local World = require(client:WaitForChild("World", 20))
	World.load()
	local remotes = RS:WaitForChild("Remotes", 10)
	local ask, tell = remotes:WaitForChild("Ask", 5), remotes:WaitForChild("Tell", 5)
	local w, counts, waiting = nil, {}, {}
	local id = Lab.player.UserId
	tell.OnClientEvent:Connect(function(topic, data)
		counts[topic] = (counts[topic] or 0) + 1
		if topic ~= "line" and topic ~= "pick" and topic ~= "buttons" then Lab.log("tell", topic, type(data) == "table" and (data.k or data.how or data.what or "") or "") end
		if topic == "night" then
			if w then w:destroy() w = nil end
			w = World.build(data.plan, data.origin, { me = id })
			for _, m in waiting do w:hear(m[1], m[2]) end
			waiting = {}
			ask:FireServer("built")
		elseif w then w:hear(topic, data) else table.insert(waiting, { topic, data }) end
	end)
	local cam = workspace.CurrentCamera
	game:GetService("RunService"):BindToRenderStep("W4", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local r = Lab.root()
		if r then
			cam.CameraType = Enum.CameraType.Scriptable cam.FieldOfView = 66
			local dir = r.CFrame.LookVector * Vector3.new(1, 0, 1)
			cam.CFrame = CFrame.lookAlong(r.Position + Vector3.new(0, 1.6, 0), dir.Magnitude > 0.1 and dir or Vector3.zAxis)
			for _, d in r.Parent:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 end end
		end
		if w then w:step(workspace:GetServerTimeNow(), dt) end
	end)
	ask:FireServer("begin", 1)
	local t0 = os.clock()
	while not (w and Lab.root()) and os.clock() - t0 < 20 do task.wait() end
	task.wait(2.5)
	Lab.shot("porch")
	local hum = Lab.root().Parent:FindFirstChildOfClass("Humanoid")
	local function go(x, z, near)
		local goal, t = w.origin + Vector3.new(x, 0, z), os.clock()
		while os.clock() - t < 12 do
			local d = (goal - Lab.root().Position) * Vector3.new(1, 0, 1)
			if d.Magnitude < (near or 1.2) then return true end
			hum:Move(d.Unit, false)
			task.wait()
		end
		Lab.log("STUCK at", Lab.root().Position - w.origin, "to", x, z)
	end
	local r = w.plan.route
	for i, p in r do go(p.x, p.z) if i == 5 or i == 9 then Lab.shot("in_" .. i) end end
	Lab.log("at the person, carrying", w.carrying, "clock", w.now - (w.began[id] or w.now))
	task.wait(0.4)
	for i = #r, 2, -1 do go(r[i].x, r[i].z, 1.6) if i == 10 or i == 5 then Lab.shot("back_" .. i) end if not w.carrying then break end end
	Lab.log("near", w.near, "next door", w.next, "open", w.open)
	task.wait(1) Lab.shot("end")
	local c = {}
	for k, n in counts do table.insert(c, k .. "=" .. n) end
	Lab.log(table.concat(c, " "))
end
