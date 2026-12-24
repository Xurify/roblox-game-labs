-- June: first lock, the lock at the gate with the double, through, June, back, out. Real keys.
-- python lab/playtest.py the-way-you-came --routes games/the-way-you-came/scripts/routes/locks --seconds 170 --out lab/out/locks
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
	start(3)
	local n = Watch.plan
	local g, a, b = n.gate, n.lever, n.lock
	local F = { [0] = { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 } }
	local w = Watch.world
	go(n.start.x, 4)
	path(a.x + F[a.face][1] * 3, a.z + F[a.face][2] * 3)
	face(a.x, a.z) task.wait(0.2) Lab.shot("1_first_lock")
	key("E") task.wait(0.25) Lab.shot("2_turned") task.wait(0.4)
	path(b.x + F[b.face][1] * 4.5, b.z + F[b.face][2] * 4.5)
	face((b.x + g.x) / 2, b.z) task.wait(0.4) Lab.shot("3_gate_waiting")
	key("E") task.wait(0.6) Lab.shot("4_too_early")
	wait(function() local t = w:again(w.pulls) return w.gate.lit[1] - os.clock() > 0.3 end, 16) task.wait(0.35) Lab.shot("5_now")
	key("E") wait(function() return w.gate.up > 0.5 end, 3) Lab.shot("6_open")
	go(g.x - g.nx * 3, g.z - g.nz * 3) go(g.x + g.nx * 5, g.z + g.nz * 5)
	path(n.person.x, n.person.z)
	wait(function() return w.carrying end, 3) Lab.log("CARRYING", w.carrying)
	face(g.x, g.z) task.wait(0.3) Lab.shot("7_way_out")
	path(g.x + g.nx * 6, g.z + g.nz * 6) face(g.x, g.z) task.wait(0.2) Lab.shot("8_behind")
	wait(function() return w.gate.up > 0.4 end, 20) Lab.shot("9_reopens")
	go(g.x - g.nx * 6, g.z - g.nz * 6)
	Lab.log("OUTSIDE GATE", here())
	path(n.start.x + 8, 9)
	Lab.log("ENTRY", here())
	face(n.start.x, 0) task.wait(0.3) Lab.shot("10_front_door")
	wait(function() return w.open and w.next < 99 and w.near > 6 end, 14)
	go(n.start.x, 3) go(n.start.x, -4)
	wait(function() return Watch.state == "choose" end, 6) task.wait(2) Lab.shot("11_out")
	Lab.log("END", Watch.state)
end
