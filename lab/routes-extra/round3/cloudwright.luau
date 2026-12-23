local function _drv()
return function(Lab)
	local SC = require(Lab.player.PlayerScripts.Client.ShipCarry)
	local Things = require(Lab.player.PlayerScripts.Client.Things)
	local t0 = os.clock()
	local remotes = game.ReplicatedStorage.Remotes
	local st = {}
	local function mark(...) Lab.log(string.format("T %.1f", os.clock() - t0), ...) end
	local lastHeld, lastG, lastRank = 0, nil, nil
	remotes.State.OnClientEvent:Connect(function(s)
		st = s
		if s.holdCount ~= lastHeld then mark("hold", s.holdCount, "worth", s.holdValue) lastHeld = s.holdCount end
		if s.wallet.gleam ~= lastG then mark("gleam", s.wallet.gleam, "goal", s.goal and s.goal.label, s.goal and s.goal.progress) lastG = s.wallet.gleam end
		if s.rank ~= lastRank then mark("rank", s.rank) lastRank = s.rank end
	end)
	remotes.Announce.OnClientEvent:Connect(function(p) mark("say", p.text) end)
	remotes.Fx.OnClientEvent:Connect(function(p) if p.kind == "charted" or p.kind == "bank" or p.kind == "leap" or p.kind == "lantern" or p.kind == "voyage" or p.kind == "breach" then mark("fx", p.kind, p.stage or p.name or p.gleam or "", p.text or p.who or "") end end)
	local hc = 0
	remotes.Fx.OnClientEvent:Connect(function(p) if p.kind == "aimed" then hc += 1 local k = hc mark("aimed", k, "hp", st.hp) task.delay(0.35, function() if k <= 6 then Lab.shot("aim" .. k) end end) end end)
	local n = 0
	local function shot() n += 1 Lab.shot(string.format("p%02d", n)) mark("shot", n) end
	local held = {}
	local function set(k, on) if (held[k] or false) ~= on then held[k] = on if on then Lab.keyDown(k) else Lab.keyUp(k) end end end
	local function stop() for k in held do set(k, false) end end
	local nextShot = 0
	local function sail(get, near, limit, grab)
		local began = os.clock()
		while os.clock() - began < limit do
			local cf = SC.read()
			local to = get()
			if not cf or not to then break end
			local d = to - cf.Position
			local flat = Vector3.new(d.X, 0, d.Z)
			if flat.Magnitude < near then break end
			local loc = cf:VectorToObjectSpace(flat.Unit)
			local a = math.deg(math.atan2(loc.X, -loc.Z))
			set("D", a > 7) set("A", a < -7) set("W", math.abs(a) < 60 and flat.Magnitude > near)
			set("Space", d.Y > 8) set("LeftShift", d.Y < -14)
			if grab then Lab.key("F", 0.03) end
			if os.clock() > nextShot then nextShot = os.clock() + 14 shot() end
			Lab.wait(0.15)
		end
		stop()
	end
	Lab.wait(2.5) Lab.shot("title") Lab.audit("title")
	Lab.key("Space", 0.1)
	while not Lab.player.PlayerGui:FindFirstChild("CloudwrightFlight") and os.clock() - t0 < 5 do Lab.wait(0.1) end
	local Hud = require(Lab.player.PlayerScripts.Client.Hud)
	while not Hud.presented() do Lab.wait(0.05) end
	mark("presented")
	t0 = os.clock()
	local C = Lab.player.PlayerScripts.Client
	local Page = require(C.ui.Page)
	local Input = require(C.Input)
	local function texts(root)
		local out = {}
		for _, d in root:GetDescendants() do if d:IsA("TextLabel") and d.Visible and d.Text ~= "" and #d.Text > 2 then table.insert(out, d.Text) end end
		return table.concat(out, " | ")
	end
	local function page() local g = Lab.player.PlayerGui:FindFirstChild("CloudwrightPage") return g and g:FindFirstChild("VoyagePage", true) end
	Lab.wait(2.4) shot()
	Lab.key("G", 0.05) mark("swing")
	Lab.wait(2.62) Lab.key("G", 0.05) Lab.wait(1.6)
	for i = 1, 9 do Lab.key("F", 0.05) Lab.wait(0.6) end
	shot()
	local function voyage(limit)
		local began = os.clock()
		while (st.holdCount or 0) < 5 and os.clock() - began < limit do
			local c = Things.nearest(SC.read().Position, 1400)
			if not c then break end
			Lab.wait(0.1)
			sail(function() return c.part.Parent and c.part.Position end, 40, 14, true)
		end
	end
	local function bank(tag)
		mark(tag .. " home")
		sail(function() return Vector3.new(0, 122, 0) end, 70, 60, true)
		local before = st.wallet.gleam
		mark("holding", st.holdCount, "purse", before)
		Lab.key("B", 0.05)
		local rang = os.clock()
		Lab.wait(0.7) shot()
		while not page() and os.clock() - rang < 5 do Lab.wait(0.05) end
		mark("page up after", string.format("%.2f", os.clock() - rang))
		Lab.wait(2.4) shot()
		if page() then mark("PAGE", texts(page())) end
		mark("purse grew by", st.wallet.gleam - before)
	end
	voyage(45)
	bank("first")
	local t = os.clock()
	Lab.key("Return", 0.05)
	Lab.wait(1.3) shot()
	local fit
	for _, b in Lab.gui:GetDescendants() do if b:IsA("GuiButton") and b.Name == "BuildPart" then fit = b end end
	mark("yard fit button", fit ~= nil)
	if fit then Lab.click(fit) Lab.wait(1.6) shot() end
	Lab.key("H", 0.05) Lab.wait(0.8)
	mark("back at helm after", string.format("%.1f", os.clock() - t))
	-- second voyage: leave the lantern out by a wreck
	local wreck, wd = nil, math.huge
	for _, w in workspace.World.Wrecks:GetChildren() do if w:IsA("BasePart") then local d = (w.Position - SC.read().Position).Magnitude if d < wd and d > 220 then wreck, wd = w, d end end end
	mark("wreck at", wd)
	sail(function() return wreck.Position + Vector3.new(0, 10, 0) end, 120, 50, true)
	Lab.wait(0.6) shot()
	Lab.key("L", 0.05) Lab.wait(1.6) shot()
	voyage(40)
	bank("second")
	t = os.clock()
	local from = SC.read().Position
	Lab.key("Return", 0.05)
	Lab.wait(3) shot()
	mark("casting off: course", Input.holdingCourse(), "moved", (SC.read().Position - from).Magnitude, "in", string.format("%.1f", os.clock() - t))
	Lab.wait(4) mark("moved", (SC.read().Position - from).Magnitude) shot()
	Lab.log("fps", Lab.fps(3))
	do
		local ps = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerScripts")
		local Sfx = require(ps.Client.Kit.Sfx) :: any
		local a, b = Sfx.report()
		Lab.log("PLAYED " .. a)
		Lab.log("SILENT " .. b)
	end
	Lab.finish()
end

end
return function(Lab)
	local rs = game:GetService("RunService")
	local n, worst, t0, last, wt = 0, 0, os.clock(), os.clock(), 0
	rs.RenderStepped:Connect(function()
		local now = os.clock()
		if now - last > worst then worst = now - last wt = Lab.time() end
		last = now
		n += 1
		if now - t0 >= 3 then
			print(string.format("FPSW %.0f avg %.0f worst %.0fms at %.1f parts %d", Lab.time(), n / (now - t0), worst * 1000, wt, #workspace:GetDescendants()))
			n, worst, t0 = 0, 0, now
		end
	end)
	task.spawn(function()
		local bad = 0
		local cp = RaycastParams.new() cp.FilterType = Enum.RaycastFilterType.Exclude
		while true do
			task.wait(0.25)
			local cam = workspace.CurrentCamera
			local ch = Lab.player.Character
			local r = ch and ch:FindFirstChild("Head")
			if r and cam.CameraType ~= Enum.CameraType.Scriptable then
				cp.FilterDescendantsInstances = { ch }
				local h = workspace:Raycast(cam.CFrame.Position, r.Position - cam.CFrame.Position, cp)
				if h and h.Instance.Transparency < 0.5 then bad += 1 if bad == 4 or bad % 20 == 0 then print("CAMBLOCK", string.format("%.1f", Lab.time()), bad / 4, h.Instance:GetFullName()) end else bad = 0 end
			end
		end
	end)
	task.spawn(function()
		while true do task.wait(20)
			pcall(function()
				local Sfx = require(Lab.player.PlayerScripts.Client.Kit.Sfx)
				local a, b = Sfx.report()
				print("SFXR", string.format("%.0f", Lab.time()), "PLAYED", a, "SILENT", b)
			end)
		end
	end)
	return _drv()(Lab)
end
