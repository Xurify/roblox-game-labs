-- Test only (friends.py): plays one night with a friend, by itself, and says what happened.
local Players = game:GetService("Players")
local remotes = game.ReplicatedStorage:WaitForChild("Remotes", 30)
local ask, say = remotes:WaitForChild("Ask"), remotes:WaitForChild("Tell")
local me = Players.LocalPlayer
local origin, phase, folk, hold = Vector3.zero, "home", {}, nil
local began, caught = 0, {}
local function log(...)
	print("FRIENDS", me.Name, ...)
end
-- What the server says is kept for the first who listens. That has to be the game, or it never hears "hello".
local Watch = require(me:WaitForChild("PlayerScripts"):WaitForChild("Client", 30):WaitForChild("Watch", 30))
for _ = 1, 600 do
	if Watch.phase ~= "none" then
		break
	end
	task.wait(0.1)
end
origin = Watch.origin
log("the game is up", Watch.phase)
say.OnClientEvent:Connect(function(topic, d)
	if topic == "people" then
		folk = d.list
	elseif topic == "dream" then
		began = d.began
	elseif topic == "phase" and d.id == me.UserId then
		phase = d.phase
		local r = d.result
		log("phase", phase, r and tostring(r.kind) or "", r and "count " .. r.count or "")
	elseif topic == "thing" then
		if table.find(d.by, me.UserId) then
			if hold ~= d.id or #d.by > 1 then
				log("holds", d.id, "together with", #d.by - 1)
			end
			hold = d.id
		end
	elseif topic == "caught" or topic == "free" then
		caught[d.id] = topic == "caught"
		log(topic, d.id == me.UserId and "me" or "my friend")
	elseif topic == "back" then
		log("BACK")
	end
end)
local function root(p)
	return p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
end
local function other()
	for _, p in Players:GetPlayers() do
		if p ~= me then
			return p
		end
	end
	return nil
end
local function leader()
	local list = Players:GetPlayers()
	table.sort(list, function(a, b)
		return a.UserId > b.UserId
	end)
	return list[1] == me
end
local function reach(target, near, limit)
	local t0 = os.clock()
	repeat
		local r, o = root(me), root(target)
		if r and o then
			me.Character.Humanoid:MoveTo(o.Position)
			if (r.Position - o.Position).Magnitude < near then
				return true
			end
		end
		task.wait(0.1)
	until os.clock() - t0 > limit
	return false
end
task.spawn(function()
	ask:FireServer("turn", 60) -- makes the server tell everybody who is there
	repeat
		task.wait(0.5)
	until #folk >= 2 and root(me)
	task.wait(4)
	log("in one room", #folk, "slot", folk[1].slot, folk[2].slot, "leader", leader())
	if leader() then
		ask:FireServer("turn", 60)
		task.wait(0.5)
		ask:FireServer("sleep") -- the other one falls asleep by the deadline
	end
	repeat
		task.wait(0.1)
	until phase == "dream"
	task.wait(1)
	log("lands at", tostring((root(me).Position - origin) // 1))
	if leader() then
		ask:FireServer("test", "hold", "door")
	else
		task.wait(1)
		log("reached", reach(other(), 5, 15))
		ask:FireServer("use")
	end
	task.wait(3)
	if leader() then
		ask:FireServer("test", "caught")
	end
	local t0 = os.clock()
	repeat -- whoever stands nearer is the one that gets tucked in
		task.wait(0.1)
	until next(caught) or os.clock() - t0 > 6
	local friend = other().UserId
	if caught[friend] and not caught[me.UserId] then
		task.wait(0.8)
		log("reached my tucked friend", reach(other(), 6, 9))
		ask:FireServer("use", "pull")
	end
	task.wait(3)
	log(
		"still in the dream",
		phase == "dream",
		"I am free",
		caught[me.UserId] ~= true,
		"friend free",
		caught[friend] ~= true
	)
	if leader() then
		ask:FireServer("test", "ring")
	end
	repeat
		task.wait(0.2)
	until phase == "home"
	log("both woke")
	-- second night: one is tucked in and nobody helps; lies down again and falls back into the same dream
	local function into(want)
		for _ = 1, 400 do
			if phase == want then
				return true
			end
			task.wait(0.1)
		end
		log("never", want)
		return false
	end
	task.wait(6)
	if leader() then
		ask:FireServer("sleep")
	end
	into("dream")
	task.wait(3)
	if leader() then -- runs round in a wide circle, faster than her, so that the dream goes on
		for i = 1, 60 do
			local a = i * 0.16
			local r = root(me)
			if r and phase == "dream" then
				me.Character.Humanoid:MoveTo(
					origin + Vector3.new(math.sin(a) * 90, r.Position.Y - origin.Y, math.cos(a) * 90)
				)
			end
			task.wait(0.7)
		end
		return
	end
	local first = began
	ask:FireServer("test", "caught")
	into("wake")
	into("home")
	log("woke alone")
	task.wait(0.5)
	ask:FireServer("sleep")
	into("dream")
	log("back in the same dream", phase == "dream" and began == first)
end)
-- the way of the camera, for path.py: no change may jump with friends either
local cam = workspace.CurrentCamera
local last, at, first, lines = cam.CFrame, os.clock(), os.clock(), {}
game:GetService("RunService").PreRender:Connect(function()
	local now = os.clock()
	local dt = now - at
	if dt > 0 then
		at = now
		local p = cam.CFrame.Position
		local _, ang = (last.Rotation:Inverse() * cam.CFrame.Rotation):ToAxisAngle()
		last = cam.CFrame
		table.insert(
			lines,
			string.format(
				"CAM %.4f %.2f %.2f %.2f x turn=%.0f fov=%.1f %s",
				now - first,
				p.X,
				p.Y,
				p.Z,
				math.deg(math.abs(ang)) / dt,
				cam.FieldOfView,
				phase
			)
		)
		if #lines >= 8 then -- more in one go is cut off in the log
			print(table.concat(lines, "\n"))
			table.clear(lines)
		end
	end
end)
