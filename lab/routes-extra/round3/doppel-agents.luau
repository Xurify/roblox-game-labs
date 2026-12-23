local function _drv()
return function(Lab)
	local END = 330
	local ended = false
	local function ask(tag) Lab.player:SetAttribute("SoundAsk", os.clock()) Lab.wait(0.2) Lab.log(tag, tostring(Lab.player:GetAttribute("SoundReport"))) end
	local EVERY = 15
	local PFS = game:GetService("PathfindingService")
	local RS = game:GetService("RunService")
	local st, t0 = nil, os.clock()
	local function T() return string.format("%.1f", os.clock() - t0) end
	local rem = game.ReplicatedStorage:WaitForChild("Remotes")
	local lastGoal, lastPrompt = "", ""
	rem.State.OnClientEvent:Connect(function(s)
		st = s
		local g = s.goal and (s.goal.kind .. ":" .. s.goal.title .. "|" .. s.goal.detail .. (s.goal.kind == "intel" and s.goal.pos and math.floor(s.goal.pos[1]) or "")) or "-"
		if g ~= lastGoal then lastGoal = g Lab.log(T(), "GOAL", g, "at", s.goal and s.goal.pos and (math.floor(s.goal.pos[1])..","..math.floor(s.goal.pos[2])..","..math.floor(s.goal.pos[3])) or "-", "me", Lab.root() and tostring(Lab.root().Position // 1), "room", s.roomName, "heat", math.floor(s.heat)) end
	end)
	rem.Event.OnClientEvent:Connect(function(e)
		Lab.log(T(), "EVENT", tostring(e.kind), tostring(e.text))
		local snap = { ghosted = 0.7, spotted = 0.5, intel = 0.4, copy = 0.3, rank = 0.6, vaultOpen = 0.6, exposed = 0.4, crack = 0.5, escaped = 0.5 }
		local d = snap[tostring(e.kind)] or (string.find(string.lower(tostring(e.kind)), "rank") and 0.6)
		if d then task.delay(d, function() Lab.shot("e" .. math.floor(os.clock() - t0) .. "_" .. tostring(e.kind)) end) end
	end)
	local res = rem:FindFirstChild("Results")
	rem.State.OnClientEvent:Connect(function(s) if s.phase ~= rem:GetAttribute("p") then rem:SetAttribute("p", s.phase) Lab.log(T(), "PHASE", s.phase) end end)
	res.OnClientEvent:Connect(function(r)
		if ended then return end
		ended = true
		Lab.log(T(), "RESULTS won", tostring(r.won), "cover", r.cover, "best", r.best, "mark", r.mark, "newBest", tostring(r.newBest), "first", tostring(r.first), "winner", tostring(r.winner), "progress", tostring(r.progress))
		for _, u in r.unmask or {} do Lab.log("  WHO", u.who, tostring(u.name), u.seconds) end
		if r.rival then Lab.log("  RIVAL", r.rival.name, r.rival.you, r.rival.them, r.rival.how, table.concat(r.rival.habits, " / ")) end
	end)
	Lab.wait(6) Lab.shot("title")
	Lab.key("Space")
	t0 = os.clock()
	Lab.wait(1.2) Lab.shot("arrive1") Lab.wait(2.4) Lab.shot("arrive2")
	Lab.log("control at", T())
	local look = nil
	local down = false
	local asked = false
	RS:BindToRenderStep("LabLook", 2000, function()
		local cam = workspace.CurrentCamera
		if look and cam.CameraType == Enum.CameraType.Custom then
			local f = cam.CFrame.LookVector
			local g = f:Lerp(look, 0.12)
			local dir = Vector3.new(g.X, -0.22, g.Z)
			if dir.Magnitude > 0.1 then cam.CFrame = CFrame.lookAt(cam.CFrame.Position, cam.CFrame.Position + dir) end
		end
	end)
	local function go(on) if on ~= down then down = on if on then Lab.keyDown("W") else Lab.keyUp("W") end end end
	local goalPos, path, idx, planned, lastE, lastShot = nil, {}, 1, 0, 0, os.clock() - 5
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local function hidden(from, p)
		params.FilterDescendantsInstances = { Lab.player.Character, workspace:FindFirstChild("Crowd") }
		local h = workspace:Raycast(from + Vector3.new(0, 1.6, 0), p + Vector3.new(0, 0.6, 0) - from - Vector3.new(0, 1.6, 0), params)
		return h ~= nil and h.Instance.CanCollide
	end
	local hide, hideAt = nil, 0
	local stuckAt, stuckPos = os.clock(), Vector3.zero
	while os.clock() - t0 < END and not ended do
		if not asked and os.clock() - t0 > 40 then asked = true task.spawn(ask, 'SOUND40') end
		task.wait(0.05)
		local root = Lab.root()
		if root and st then
			if os.clock() - lastShot > EVERY then lastShot = os.clock() Lab.log(T(), "ME", tostring(root.Position // 1), "goal", g and g.pos and table.concat(g.pos, ",") or "-") Lab.shot("p" .. math.floor(os.clock() - t0)) end
			local want = nil
			local g = st.goal
			if g and g.pos then want = Vector3.new(g.pos[1], g.pos[2], g.pos[3]) end
			if g and g.kind == "hide" and not g.pos and st.chase and st.chase.seen and st.chase.guard then
				local gr = st.chase.guard:FindFirstChild("HumanoidRootPart")
				if gr then
					if not hide or os.clock() - hideAt > 2.5 or not hidden(gr.Position, hide) then
						hide = nil
						local bd = 1e9
						for i = 1, 60 do
							local a = math.random() * 6.28
							local r = 5 + math.random() * 26
							local p = root.Position + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
							local d = (p - root.Position).Magnitude
							if d < bd and hidden(gr.Position, p) and not workspace:Raycast(p + Vector3.new(0,2,0), Vector3.new(0.1,-3,0), params) then hide, bd = p, d end
						end
						hideAt = os.clock()
					end
					want = hide
				end
			else hide = nil end
			local close = want and (want - root.Position).Magnitude < 5
			if want and not close then
				if os.clock() - planned > 1.2 or not goalPos or (goalPos - want).Magnitude > 6 then
					planned = os.clock() goalPos = want
					local pa = PFS:CreatePath({ AgentRadius = 1.6, AgentHeight = 5, AgentCanJump = false })
					local ok = pcall(function() pa:ComputeAsync(root.Position, want) end)
					if not (ok and pa.Status == Enum.PathStatus.Success) then
						for i = 1, 8 do
							local a = i * math.pi / 4
							pa = PFS:CreatePath({ AgentRadius = 1.6, AgentHeight = 5, AgentCanJump = false })
							ok = pcall(function() pa:ComputeAsync(root.Position, want + Vector3.new(math.cos(a) * 4, 0, math.sin(a) * 4)) end)
							if ok and pa.Status == Enum.PathStatus.Success then break end
						end
					end
					if ok and pa.Status == Enum.PathStatus.Success then path = {} for _, w in pa:GetWaypoints() do table.insert(path, w.Position) end idx = 2
					else path = { root.Position, want } idx = 2 end
				end
				local w = path[idx]
				while w and ((w - root.Position) * Vector3.new(1, 0, 1)).Magnitude < 2 do idx += 1 w = path[idx] end
				if w then
					local d = (w - root.Position) * Vector3.new(1, 0, 1)
					if d.Magnitude > 0.1 then look = d.Unit end
					go(true)
				else go(false) end
				if (root.Position - stuckPos).Magnitude > 2 then stuckPos = root.Position stuckAt = os.clock() end
				if os.clock() - stuckAt > 5 then Lab.log(T(), "STUCK at", tostring(root.Position), "want", tostring(want), g and g.kind) Lab.shot("stuck" .. T()) stuckAt = os.clock() Lab.key("Space") end
			else
				go(false) stuckAt = os.clock()
			end
			local p = st.prompt or ""
			local kind = g and g.kind or ""
			local press = (kind == "copy" and p == "STEAL THIS LOOK") or (kind == "intel" and p == "LIFT THE INTEL") or (kind == "vault" and p == "CRACK THE VAULT") or (kind == "case" and p == "GRAB THE CASE") or (kind == "extract" and p == "SLIP OUT") or (kind == "hide" and st.chase and not st.chase.seen and p == "STEAL THIS LOOK")
			if press and not st.channel and os.clock() - lastE > 0.9 then lastE = os.clock() go(false) Lab.log(T(), "PRESS E:", p) Lab.key("E", 0.08) end
			if st.channel then go(false) end
		end
	end
	go(false)
	RS:UnbindFromRenderStep("LabLook")
	Lab.fps(1)
	if not ended then Lab.log("NO RESULTS") Lab.finish() return end
	for i = 1, 10 do Lab.wait(0.5) Lab.shot(string.format("u%02d", i)) end
	local pg = Lab.player.PlayerGui
	local w0 = os.clock()
	repeat task.wait() until pg:FindFirstChild("Results", true) or os.clock() - w0 > 15
	Lab.wait(0.5) Lab.shot("gazette")
	local r = pg:FindFirstChild("Results", true)
	local words = {}
	if r then for _, l in r:GetDescendants() do if l:IsA("TextLabel") and l.Text ~= "" then table.insert(words, l.Text) end end end
	Lab.log("ON SCREEN", table.concat(words, " | "))
	local p0 = os.clock() Lab.key("E") Lab.log(T(), "PRESSED")
	repeat task.wait() until not pg:FindFirstChild("Results", true) or os.clock() - p0 > 40
	Lab.log("RESULTS GONE after", os.clock() - p0)
	local at = Lab.root().Position
	Lab.keyDown("W") Lab.wait(0.6) Lab.keyUp("W")
	Lab.log("WALKED", (Lab.root().Position - at).Magnitude, "after", os.clock() - p0)
	Lab.wait(1) Lab.shot("again") Lab.wait(8) Lab.shot("again2")
	ask("SOUNDEND")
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
