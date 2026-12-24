-- Into the first wardrobe with real keys: a doll passes, out again in time; then in again until the double opens the door.
-- python lab/playtest.py the-way-you-came --routes games/the-way-you-came/scripts/routes/hide --seconds 100 --out lab/out/hide
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local Sim = RS:WaitForChild("Shared", 20).Sim
	local Fit, Walk = require(Sim.Fit), require(Sim.Walk)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local ask = RS.Remotes.Ask
	local cam = workspace.CurrentCamera
	local function wait(f, max) local t = os.clock() while not f() and os.clock() - t < (max or 30) do task.wait(0.03) end return f() end
	local down = {}
	local function hold(k, on) if (down[k] or false) ~= on then down[k] = on print("LAB_CMD " .. (on and "keydown " or "keyup ") .. k) end end
	local function key(k) print("LAB_CMD key " .. k .. " 0.07") end
	local seen = 0
	task.spawn(function() while true do while seen < #Watch.beats do seen += 1 local b = Watch.beats[seen] local d = b.detail
		if type(d) == "table" then d = "k=" .. tostring(d.k) .. " by=" .. tostring(d.by) end
		Lab.log("BEAT", b.what, tostring(d)) end task.wait(0.03) end end)
	local said = nil
	task.spawn(function() while true do
		local s = Lab.player.PlayerGui:FindFirstChild("Step", true)
		local l = s and s.Visible and s:FindFirstChildOfClass("TextLabel")
		local x = l and l.Text or ""
		if x ~= said then said = x Lab.log("STEP", x) end
		task.wait(0.05) end end)
	local function here() local r, w = Lab.root(), Watch.world return r and w and r.Position - w.origin end
	-- walks with W and the arrow keys
	local function go(x, z, tol)
		local t = os.clock()
		while Watch.state == "in" and os.clock() - t < 12 do
			local p = here()
			if (Vector3.new(x, 0, z) - Vector3.new(p.X, 0, p.Z)).Magnitude < (tol or 1.6) then break end
			local at = Watch.world.origin + Vector3.new(x, 0, z)
			local rel = cam.CFrame:PointToObjectSpace(Vector3.new(at.X, cam.CFrame.Y, at.Z))
			local yaw = math.atan2(rel.X, -rel.Z)
			hold("Right", yaw > 0.09) hold("Left", yaw < -0.09)
			hold("W", math.abs(yaw) < 0.5)
			task.wait()
		end
		hold("W", false) hold("Left", false) hold("Right", false)
	end
	local function face(x, z)
		local e = cam.CFrame.Position
		cam.CFrame = CFrame.lookAt(e, Vector3.new(Watch.world.origin.X + x, e.Y - 0.6, Watch.world.origin.Z + z))
		task.wait(0.15)
	end
	local function path(x, z, from, to)
		local p = here()
		local n = Watch.plan
		local H = require(Sim.House)
		local r = Walk.route(n, H.roomAt(n, p.X, p.Z).id, { x = p.X, z = p.Z }, H.roomAt(n, x, z).id, { x = x, z = z })
		for _, w in r.ways do go(w.x, w.z) end
	end
	local function start(n)
		wait(function() return Watch.state == "title" end, 40)
		wait(function() return Lab.find("Play") end, 30) task.wait(1) Lab.click("Play")
		wait(function() return Watch.state == "in" end, 30) task.wait(1)
		if n > 1 then ask:FireServer("test", "night", n) wait(function() return Watch.plan.night == n and Watch.state == "in" end, 30) task.wait(2) end
	end
	start(1)
	local c = Watch.plan.wardrobes[1]
	local fx, fz = Fit.front(c)
	local sx = Watch.plan.start.x
	Lab.shot("0_porch")
	go(sx, 4)
	face(c.x, c.z) Lab.shot("1_see") task.wait(0.3)
	go(fx, fz) face(c.x, c.z) task.wait(0.2) Lab.shot("2_before")
	key("E") task.wait(1.2)
	Lab.log("HIDDEN", Watch.world.hidden, here())
	Lab.shot("3_inside")
	hold("Right", true) task.wait(1) Lab.shot("4_turned") hold("Right", false)
	wait(function() local w = Watch.world:again(Watch.world.hides) return w and w < 6 end, 15)
	key("E") task.wait(0.8) Lab.log("OUT", Watch.world.hidden, here())
	go(sx - 9, 6) face(c.x, c.z) task.wait(1.2) Lab.shot("9_double") task.wait(0.7) Lab.shot("10_double") task.wait(3)
	local ok = wait(function() return Watch.world.near > 14 end, 6)
	go(fx, fz) face(c.x, c.z) key("E") task.wait(1) Lab.log("HIDDEN", Watch.world.hidden)
	wait(function() return Watch.world.near < 9 end, 14) Lab.shot("5_doll_outside")
	wait(function() return Watch.state == "caught" end, 20) Lab.shot("11_caught") task.wait(0.3) Lab.shot("12_caught")
	wait(function() return Watch.state == "in" end, 10) task.wait(1) Lab.log("AFTER", Watch.world.hidden, here()) Lab.shot("13_after")
	Lab.log("END")
end
