-- Pictures of a crack in the floor, from 13 and from 24 studs away (change `far`), from the first jerk to the burst.
-- python lab/playtest.py the-way-you-came --routes lab/routes/crack --seconds 70 --out lab/out/crack
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local ask = RS.Remotes.Ask
	local function wait(f, max) local t = os.clock() while not f() and os.clock() - t < (max or 30) do task.wait(0.03) end return f() end
	local function key(k, s) print("LAB_CMD key " .. k .. " " .. (s or 0.07)) end
	local function walk(s) print("LAB_CMD keydown W") task.wait(s) print("LAB_CMD keyup W") task.wait(0.2) end
	local function beat(what) return Watch.beats[#Watch.beats].what == what end
	local seen = 0
	task.spawn(function() while true do while seen < #Watch.beats do seen += 1 local b = Watch.beats[seen] local d = b.detail local s = ""
		if type(d) == "table" then for _, k in { "night", "how", "k", "other", "by", "pay", "out", "have", "lose", "lost", "trip", "most", "x", "z", "top", "mark", "name", "at" } do if d[k] ~= nil then s ..= " " .. k .. "=" .. tostring(d[k]) end end else s = tostring(d) end
		Lab.log("BEAT", b.what, s) end task.wait(0.03) end end)
	local cam = workspace.CurrentCamera
	local function trip(n)
		ask:FireServer("test", "trip", n)
		task.wait(1)
		if Watch.state == "choose" then wait(function() return Lab.find("OneMore") end, 5) task.wait(0.6) key("E") end
		wait(function() return Watch.state == "in" end, 6) task.wait(0.6)
		walk(1.7)
	end
	local function out(name)
		cam.CFrame = CFrame.new(cam.CFrame.Position) * CFrame.Angles(0, 0.15, 0)
		ask:FireServer("test", "win")
		wait(function() return Watch.state == "choose" end, 6)
		task.wait(0.62) Lab.shot(name .. "_wave")
		wait(function() return Lab.find("Stop") end, 6)
		task.wait(1.5) Lab.shot(name .. "_choice")
	end
	wait(function() return Watch.state == "title" end, 40)
	wait(function() return Lab.find("Play") end, 30) task.wait(1) Lab.click("Play")
	wait(function() return Watch.state == "in" end, 30) task.wait(1.2)
	walk(1.7)
	trip(3)
	Watch.world.near = 99
	local w = Watch.world
	Lab.root().Anchored = true
	for try = 1, 2 do
		ask:FireServer("test", "crash")
		local n = #Watch.beats
		local spot
		wait(function() for i = n, #Watch.beats do local b = Watch.beats[i] if b.what == "crack" then spot = b.detail end end return spot end, 4)
		if not spot then Lab.log("NO CRACK") break end
		local at = w.origin + Vector3.new(spot.x, 0, spot.z)
		local r = Lab.root().Position - w.origin
		cam.CameraType = Enum.CameraType.Scriptable
		local dir = Vector3.new(1, 0, 0)
		local far = try == 1 and 13 or 24
		local params = RaycastParams.new() params.FilterDescendantsInstances = { Lab.player.Character }
		local best = -1
		for i = 0, 15 do local d = Vector3.new(math.cos(i / 8 * math.pi), 0, math.sin(i / 8 * math.pi)) local hit = workspace:Raycast(at + Vector3.new(0, 4.5, 0), d * far, params) local l = hit and hit.Distance or far if l > best then best = l dir = d end end
		Lab.log("CAMERA", best, "of", far)
		cam.CFrame = CFrame.lookAt(at + dir * (best - 0.6) + Vector3.new(0, 4.6, 0), at + Vector3.new(0, 1.5, 0))
		task.wait(0.3)
		for i = 1, 6 do Lab.shot("c" .. try .. "_" .. i) task.wait(0.75) end
		task.wait(1)
	end
	Lab.log("END", Watch.state)
end
