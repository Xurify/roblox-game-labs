-- Pictures of the porch: the person waves, the choice, the buttons go into the jar, the result with three people, then the
-- next night caught on the second trip, and the title with the best. The tester list does the walking.
-- python lab/playtest.py the-way-you-came --routes lab/routes/porch --seconds 130 --out lab/out/porch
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
	if Watch.state == "in" then
		out("a")
		key("Q")
		for i = 1, 4 do task.wait(0.3) Lab.shot("a_pour" .. i) end
	end
	wait(function() return beat("result") end, 12)
	task.wait(0.9) Lab.shot("a_result1") task.wait(2.2) Lab.shot("a_result2") task.wait(4) Lab.shot("a_result3") task.wait(4) Lab.shot("a_result4")
	-- the next night: caught on trip 2
	local old = Watch.plan
	key("Return") wait(function() return Watch.plan ~= old and Watch.state == "in" end, 20) task.wait(1.2)
	walk(1.7)
	trip(2)
	ask:FireServer("test", "caught") task.wait(1.4) Lab.shot("b_caught")
	wait(function() return beat("result") end, 12)
	for i = 1, 6 do task.wait(0.35) Lab.shot("b_result" .. i) end
	task.wait(3) Lab.shot("b_result7")
	-- and the title
	Watch.state = "title" ask:FireServer("title") wait(function() return Watch.state == "title" end, 10) task.wait(5) Lab.shot("c_title")
	Lab.log("END", Watch.state)
end
