-- Walks real nights without a server: the route plays the server's part. Which nights: NIGHTS below.
return function(Lab)
	local NIGHTS = { 5 }
	local RS = game:GetService("ReplicatedStorage")
	local RunService = game:GetService("RunService")
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local function need(n) return require(client:WaitForChild(n, 20)) end
	local V, C = Vector3.new, CFrame.new
	local Plan = require(RS.Shared.Sim.Night)
	local World = need("World")
	task.wait(1.5)
	need("Title").close()
	for _, g in Lab.gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
	local id = Lab.player.UserId
	local t = os.clock()
	World.load()
	Lab.log("carved in", os.clock() - t)
	-- no server, no body: a copy of the player stands in for it, unseen
	local body = need("Behind").copy(id, false)
	for _, d in body:GetDescendants() do
		if d:IsA("Decal") then d.Transparency = 1 end
		if d:IsA("BasePart") then d.CastShadow = false end
	end
	body.Name = "Me" body.Parent = workspace
	Lab.player.Character = body
	local root = body:WaitForChild("HumanoidRootPart", 5)
	Lab.log("body", root ~= nil, Lab.player.Character ~= nil)
	local cam = workspace.CurrentCamera
	for _, n in NIGHTS do
		local plan = Plan.make(n)
		local O = V(0, 500, n * 600)
		t = os.clock()
		local w = World.build(plan, O, { me = id, saved = n > 1 and { { name = "Nell", colour = "#7FD6C2" }, { name = "Otis", colour = "#B79BE8" }, { name = "June", colour = "#F2EEE2" } } or {}, jar = 26, coat = n > 2 and "china" or "pine", gifts = n > 1 and { "scarf", "hat" } or {} })
		Lab.log("night", n, plan.name, "built in", os.clock() - t, "things", #w.folder:GetDescendants())
		w.on = function(what, at, k) if what ~= "step" and what ~= "button" then Lab.log("  on", what, k or "", string.format("%.1f", w.now)) end end
		-- walker
		local pos, yaw, pitch = V(plan.start.x, 0, plan.start.z), math.pi, 0
		local now, speed = 0, 1
		local began, list, last = nil, {}, 0
		local live = true
		local free = false
		RunService:BindToRenderStep("Walker", Enum.RenderPriority.Camera.Value + 1, function(dt)
			if not live then return end
			dt = math.min(dt, 0.1) * speed
			now += dt
			for _, d in body:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 end end
			root.CFrame = C(O + pos + V(0, 3, 0)) * CFrame.Angles(0, yaw, 0)
			if not free and live ~= "end" then
				cam.CameraType = Enum.CameraType.Scriptable
				cam.FieldOfView = 66
				cam.CFrame = C(O + pos + V(0, 4.6, 0)) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
			end
			if began and now - last > 0.05 then last = now w:hear("line", { owner = id, list = { { now - began, pos.X, pos.Z, yaw } } }) end
			w:step(now, dt)
			for _, b in plan.buttons do if not b.got and (V(b.x, 0, b.z) - pos).Magnitude < 2.4 then b.got = true w:hear("pick", { by = id, what = "button", id = b.id }) end end
			for _, b in plan.traps do if not b.got and (V(b.x, 0, b.z) - pos).Magnitude < 2.4 then b.got = true w:hear("pick", { by = id, what = "trap", id = b.id }) end end
		end)
		local function go(x, z, each)
			local goal = V(x, 0, z)
			while (goal - pos).Magnitude > 0.3 do
				local dt = math.min(task.wait(), 0.1) * speed
				local d = goal - pos
				pos += d.Unit * math.min(d.Magnitude, 12 * dt)
				local want = math.atan2(-d.X, -d.Z)
				yaw += ((want - yaw + math.pi) % (2 * math.pi) - math.pi) * math.min(1, dt * 9)
				if each and each() then return true end
			end
		end
		local function shot(name, x, z, up)
			speed = 0.12
			if x then local d = V(x, 0, z) - pos yaw = math.atan2(-d.X, -d.Z) end
			pitch = up or 0
			task.wait(0.25)
			Lab.shot("n" .. n .. "_" .. name)
			speed = 1 pitch = 0
		end
		task.wait(1)
		if n < 4 then shot("door", plan.start.x, 4) end
		pos = V(plan.start.x, 0, -9) shot("fire", plan.start.x - 14.5, -21, -0.12)
		if n < 4 then pos = V(plan.start.x - 8, -1.6, -26) shot("house", plan.start.x + 1, 0, 0.18) end
		pos = V(plan.start.x, 0, -8) yaw = math.pi
		if n == 5 then
			local list = {}
			for i = 0, 40 do table.insert(list, { i * 0.15, plan.start.x - 1 - i * 0.05, 1 + i * 0.4, 0 }) end
			w.prints:feed(99, list, Color3.fromRGB(60, 190, 90))
			pos = V(plan.start.x + 1, 0, 3) shot("friend", plan.start.x - 1.5, 9, -0.45)
			pos = V(plan.start.x, 0, -8)
		end
		go(plan.start.x, 0)
		began = now w:hear("go", { owner = id, began = now })
		local r = plan.route
		local walked, shots = 0, 0
		for i = 2, #r do
			local p = r[i]
			local before = pos
			local from = walked
			go(p.x, p.z, function()
				local s = from + (pos - before).Magnitude
				if plan.lever and not plan.pulled and (V(plan.lever.x, 0, plan.lever.z) - pos).Magnitude < 8 then
					plan.pulled = true
					shot("lever", plan.lever.x, plan.lever.z)
					w:hear("lever", { by = id, k = 0 }) w:hear("gate", { till = now + 5 })
					shot("lever_pulled", plan.lever.x, plan.lever.z, 0.3)
				end
				if plan.gate and not plan.seen and (V(plan.gate.x, 0, plan.gate.z) - pos).Magnitude < 17 then
					plan.seen = true
					local keep = pos
					local g, back = V(plan.gate.x, 0, plan.gate.z), V(plan.gate.nx, 0, plan.gate.nz)
					w.gate.till = 0
					pos = g - back * 13 task.wait(0.3) shot("gate_shut", g.X, g.Z)
					w:hear("gate", { till = now + 5 }) task.wait(1.6) shot("gate_half", g.X, g.Z)
					w:hear("gate", { till = now + 5 }) pos = keep
				end
				if s > shots * (n > 3 and 90 or 50) + 12 then shots += 1 shot("in_" .. shots) end
			end)
			walked = from + (pos - before).Magnitude
			if i == #r - 1 then shot("person", plan.person.x, plan.person.z, -0.05) end
		end
		shot("person_near", plan.person.x + 0.01, plan.person.z, -0.3)
		w:hear("pick", { by = id, what = "person", id = 1 })
		task.wait(0.8)
		local met = 0
		if w.holding then
			task.wait(0.3) shot("holding", r[#r - 2].x, r[#r - 2].z, -0.35)
			local g = w.ghost
			if g then w:hear("trap", { id = 1, x = g.x, z = g.z, yaw = g.yaw, by = id, snapped = false }) shot("set", g.x, g.z, -0.5) end
		end
		for i = #r - 1, 1, -1 do
			go(r[i].x, r[i].z, function()
				if w.near < 13 and met < 4 and w.nearest then
					met += 1
					local q = w.nearest
					shot("meet_" .. met, q.pos.X, q.pos.Z, -0.08)
					if met == 2 then
						w:hear("broken", { owner = id, k = q.k, x = q.pos.X, z = q.pos.Z, by = "crash", pay = 5 })
						for b = 1, 1 do shot("burst_" .. b, q.pos.X, q.pos.Z, -0.3) task.wait(0.1) end
					end
				end
			end)
		end
		pos = V(plan.start.x + 3, 0, 15)
		local t1 = now
		while w.next > 0.1 and now - t1 < 20 do task.wait() end
		task.wait(1) shot("lantern", plan.start.x, 0, 0.12)
		task.wait(1.6) shot("way_out", plan.start.x, 0, 0)
		if n == 5 then
			live = "end"
			local over = false
			w:ending(function() over = true end)
			task.wait(2.2) Lab.shot("n5_end_1") task.wait(2.6) Lab.shot("n5_end_2")
			local t2 = os.clock()
			while not over and os.clock() - t2 < 6 do task.wait() end
			live = true
		end
		w:hear("again", {})
		pos = V(plan.start.x, 0, 4) task.wait(0.3) shot("again", r[3] and r[3].x or 0, 30, -0.2)
		live = false
		RunService:UnbindFromRenderStep("Walker")
		w:destroy()
	end
end
