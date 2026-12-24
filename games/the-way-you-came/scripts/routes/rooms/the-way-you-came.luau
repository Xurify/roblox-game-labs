-- Pictures of the architecture: the front door from both sides, one room of every kind, corners and doorways close up.
-- python lab/playtest.py the-way-you-came --routes games/the-way-you-came/scripts/routes/rooms --seconds 120 --out lab/out/rooms
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local ask = RS.Remotes.Ask
	local cam = workspace.CurrentCamera
	local function wait(f, max) local t = os.clock() while not f() and os.clock() - t < (max or 30) do task.wait(0.03) end return f() end
	wait(function() return Watch.state == "title" end, 40)
	wait(function() return Lab.find("Play") end, 30) task.wait(1) Lab.click("Play")
	wait(function() return Watch.state == "in" end, 30)
	local function look(name, x, y, z, tx, ty, tz)
		local o = Watch.world.origin
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 66
		cam.CFrame = CFrame.lookAt(o + Vector3.new(x, y, z), o + Vector3.new(tx, ty, tz))
		task.wait(0.35)
		Lab.shot(name)
		task.wait(0.35)
	end
	for _, n in { 1, 3 } do
		if n > 1 then
			ask:FireServer("test", "night", n)
			wait(function() return Watch.plan and Watch.plan.night == n and Watch.state == "in" end, 30)
		end
		task.wait(3)
		local p = Watch.plan
		local sx = p.start.x
		look(n .. "_front", sx, 4.8, -6.5, sx, 4.6, 5)
		look(n .. "_front_near", sx + 0.8, 4.8, -2.4, sx - 1.5, 4.6, 2)
		look(n .. "_door_in", sx + 5, 4.8, 12, sx, 4.4, 0)
		local seen = {}
		for _, r in p.rooms do
			if not r.closed and not seen[r.kind] then
				seen[r.kind] = true
				local x0, z0, x1, z1 = r.x * 10, r.z * 10, (r.x + r.w) * 10, (r.z + r.d) * 10
				local d = p.doors[r.doors[1]]
				look(n .. "_" .. r.kind, if d.x > (x0 + x1) / 2 then x0 + 2.2 else x1 - 2.2, 5.4, if d.z > (z0 + z1) / 2 then z0 + 2.2 else z1 - 2.2, d.x, 4.2, d.z)
			end
		end
		local d = p.doors[p.rooms[1].doors[1]]
		look(n .. "_arch", d.x - d.nx * 7 + 1, 4.8, d.z - d.nz * 7 + 1, d.x, 4.8, d.z)
		if p.gate then
			local g = p.gate
			look(n .. "_gate", g.x - g.nx * 12, 4.8, g.z - g.nz * 12, g.x, 5, g.z)
		end
	end
	Lab.log("END")
end
