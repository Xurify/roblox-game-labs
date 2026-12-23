-- Eight dolls at once: what a frame of the world costs, the hand that holds the trap, a trap that snaps, pause.
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local function need(n) return require(client:WaitForChild(n, 20)) end
	local V, C = Vector3.new, CFrame.new
	local Plan, World = require(RS.Shared.Sim.Night), need("World")
	task.wait(1.5) need("Title").close()
	for _, g in Lab.gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
	local id = Lab.player.UserId
	World.load()
	local body = need("Behind").copy(id, false)
	body.Parent = workspace Lab.player.Character = body
	local root = body:WaitForChild("HumanoidRootPart", 5)
	local plan, O = Plan.make(4), V(0, 500, 0)
	local w = World.build(plan, O, { me = id, coat = "china", gifts = { "scarf", "hat", "lantern", "wings" } })
	local r, list, t = plan.route, {}, 0
	for i = 2, #r do
		local a, b = V(r[i - 1].x, 0, r[i - 1].z), V(r[i].x, 0, r[i].z)
		local n = math.max(1, math.floor((b - a).Magnitude / 0.6))
		for k = 0, n - 1 do local p = a:Lerp(b, k / n) t += 0.05 table.insert(list, { t, p.X, p.Z, math.atan2(a.X - b.X, a.Z - b.Z) }) end
	end
	Lab.log("walk of", t, "s")
	local spot = r[4]
	local now, cost, frames, worst = 128, 0, 0, 0
	w:hear("go", { owner = id, began = 0 }) w:hear("line", { owner = id, list = list }) w.prints:feed(id, list)
	w:hear("pick", { by = id, what = "trap", id = 1 })
	local run = true
	local cam = workspace.CurrentCamera
	local at, to = O + V(spot.x + 6, 4.6, spot.z), O + V(plan.start.x, 3, 2)
	game:GetService("RunService"):BindToRenderStep("Eight", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if not run then return end
		now += dt
		for _, d in body:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 end end
		root.CFrame = C(at - V(0, 1.6, 0))
		cam.CameraType = Enum.CameraType.Scriptable cam.FieldOfView = 66 cam.CFrame = CFrame.lookAt(at, to)
		local c = os.clock()
		w:step(now, dt)
		c = os.clock() - c
		cost += c frames += 1 worst = math.max(worst, c)
	end)
	task.wait(4)
	cost, frames, worst = 0, 0, 0
	task.wait(5)
	local n = 0
	for _, d in w.lines[id].dolls do if d.here then n += 1 end end
	Lab.log("dolls", n, "step ms", cost / frames * 1000, "worst", worst * 1000, "prints", #w.prints.walks[id].list, "parts of a doll", #w.lines[id].mould:GetDescendants())
	Lab.shot("hand")
	local g = w.ghost
	Lab.log("ghost", g ~= nil)
	local p = list[60]
	w:hear("trap", { id = 1, x = p[2], z = p[3], yaw = p[4], by = id, snapped = false })
	at, to = O + V(p[2], 5, p[3]) + V(5, 0, 6), O + V(p[2], 0.5, p[3])
	task.wait(0.4) Lab.shot("trap_set")
	w:hear("pause", { on = true }) local before = w.now task.wait(1) Lab.log("paused moved", w.now - before)
	w:hear("pause", { on = false, shift = now - before }) task.wait(0.3) Lab.log("next door in", w.next)
	local k = next(w.lines[id].dolls)
	w:hear("broken", { owner = id, k = k, x = p[2], z = p[3], by = "trap", pay = 0 })
	w:hear("trap", { id = 1, x = p[2], z = p[3], yaw = 0, by = id, snapped = true })
	task.wait(0.25) Lab.shot("trap_snapped")
	w:hear("again", {}) task.wait(0.5)
	Lab.log("after again: lines", next(w.lines[id].dolls) == nil, "trap lies", w.traps[1] ~= nil and w.traps[1].what)
	run = false
	w:destroy()
	Lab.log("left over", workspace:FindFirstChild("Night") == nil, workspace:FindFirstChild("OnYourBack") == nil)
end
