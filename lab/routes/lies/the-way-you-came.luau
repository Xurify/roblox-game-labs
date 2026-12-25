-- The lies: the little house and the giant, the dance and the doll that repeats it, a room that changes, the false garden.
-- python lab/playtest.py the-way-you-came --routes lab/routes/lies --seconds 110 --out lab/out/lies
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local ask = RS.Remotes.Ask
	local cam = workspace.CurrentCamera
	local v3 = Vector3.new
	local function wait(f, max) local t = os.clock() while not f() and os.clock() - t < (max or 30) do task.wait(0.03) end return f() end
	local function key(k, s) print("LAB_CMD key " .. k .. " " .. (s or 0.07)) end
	local seen = 0
	task.spawn(function() while true do while seen < #Watch.beats do seen += 1 local b = Watch.beats[seen] Lab.log("BEAT", b.what, type(b.detail) == "table" and "" or tostring(b.detail)) end task.wait(0.03) end end)
	local function here() return Lab.root().Position - Watch.world.origin end
	local function look(at) cam.CFrame = CFrame.lookAt(cam.CFrame.Position, Watch.world.origin + at) end
	-- walks there by itself: real steps, the server checks them
	local function go(x, z, max)
		local hum = Lab.player.Character:FindFirstChildOfClass("Humanoid")
		local t = os.clock()
		while os.clock() - t < (max or 12) do
			local d = v3(x, 0, z) - here() * v3(1, 0, 1)
			if d.Magnitude < 1 then break end
			look(v3(x, 4.5, z) + d.Unit * 6)
			hum:MoveTo(Lab.root().Position + d)
			task.wait(0.05)
		end
		hum:MoveTo(Lab.root().Position)
		Lab.log("AT", math.floor(here().X), math.floor(here().Z), "want", x, z)
	end
	wait(function() return Watch.state == "title" end, 40)
	wait(function() return Lab.find("Play") end, 30) task.wait(1) Lab.click("Play")
	wait(function() return Watch.state == "in" end, 30) task.wait(1.5)
	local w = Watch.world
	local little = w.little
	Lab.log("LITTLE", little ~= nil, "pieces", little and #little.pieces, "shift", w.shift and #w.shift.rooms)
	go(45, 4) look(little.at - w.origin) task.wait(0.2) Lab.shot("1_hall") task.wait(0.3)
	local at = little.at - w.origin
	go(at.X, at.Z - 5.6) look(at) task.wait(0.4) Lab.shot("2_table") task.wait(0.5)
	key("E") task.wait(0.8) Lab.shot("3_dance")
	wait(function() return little.lid == 1 end, 5)
	Lab.log("LID", little.lid, "giant", little.giant ~= nil, "me", little.me ~= nil)
	look(v3(at.X + 5, 36, -13)) task.wait(0.3) Lab.shot("4_giant") task.wait(0.4)
	key("E") task.wait(0.9) Lab.shot("5_giant_dance") task.wait(1)
	go(50, 5) look(v3(45, 4, 0)) wait(function() return w.near < 9 end, 16) Lab.shot("6_doll_in")
	go(52, 8) look(at)
	wait(function() for _, l in w.lines do for _, d in l.dolls do if d.dancing then return true end end end return false end, 14)
	task.wait(0.8) Lab.shot("7_doll_dances")
	for _, p in { { 45, 25 }, { 5, 25 }, { 5, 68 }, { 5, 78 } } do go(p[1], p[2]) end
	look(v3(5, 5, 110)) task.wait(0.2) Lab.shot("8_library") task.wait(2)
	look(v3(5, 5, 60)) task.wait(0.5) look(v3(5, 5, 110)) task.wait(0.3) Lab.shot("9_library_again")
	look(v3(-15, 9, 95)) task.wait(0.3) Lab.shot("9b_ceiling")
	Lab.log("TURNED", w.shift and w.shift.turned)
	-- night 2
	ask:FireServer("test", "nights", 1) task.wait(0.3)
	ask:FireServer("test", "night", 2)
	wait(function() return Watch.state == "in" and Watch.world ~= w end, 40) task.wait(1.2)
	w = Watch.world
	go(w.plan.start.x, 6, 4)
	ask:FireServer("test", "fool")
	wait(function() return Watch.fooled end, 5)
	cam.CFrame = CFrame.lookAt(cam.CFrame.Position, w.origin + v3(w.plan.start.x - 8, 1, -30))
	task.wait(1) Lab.shot("a_out") task.wait(1.6) Lab.shot("b_dark") task.wait(1) Lab.shot("c_walls") task.wait(1.6) Lab.shot("d_room")
	Lab.log("GARDEN", w.garden ~= nil, here())
	go(w.plan.start.x, -20) look(v3(w.plan.start.x, 3, -40)) task.wait(0.2) Lab.shot("e_way") task.wait(0.3)
	go(w.plan.start.x, -35.5, 5)
	wait(function() return Watch.state == "choose" end, 6)
	task.wait(1.2) Lab.shot("f_real") task.wait(1.5) Lab.shot("g_choice") task.wait(1.5) Lab.shot("h_door")
	Lab.log("END", Watch.state, "fooled", Watch.fooled, "garden", w.garden ~= nil)
end
