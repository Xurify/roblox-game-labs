local function _drv()
return function(Lab)
	local start = Lab.time()
	Lab.shot("t0") Lab.texts("title0")
	for _ = 1, 60 do local t = Lab.gui:FindFirstChild("Title") if t and t:FindFirstChildWhichIsA("GuiButton", true) then break end Lab.wait(0.3) end
	Lab.log("title button at", Lab.time()) Lab.wait(1.5) Lab.shot("t1") Lab.texts("title1")
	for _ = 1, 20 do if not Lab.gui:FindFirstChild("Title") then break end Lab.key("Space", 0.1) Lab.wait(0.8) end
	Lab.log("in game", Lab.time())
	Lab.wait(1.2) Lab.shot("s0") Lab.texts("spawn") Lab.audit("spawn")
	local held = {}
	local function set(k, on) if (held[k] or false) ~= on then held[k] = on if on then Lab.keyDown(k) else Lab.keyUp(k) end end end
	local function stop() for _, k in { "W", "A", "S", "D" } do set(k, false) end end
	local function goal() local g = workspace:FindFirstChild("Goal", true) return g and g.Position.Y > -100 and g.Position or nil end
	local cur, seenP = nil, {}
	local PPS = game:GetService("ProximityPromptService")
	PPS.PromptShown:Connect(function(p) cur = p end)
	PPS.PromptHidden:Connect(function(p) if cur == p then cur = nil end end)
	local wins = 0
	PPS.PromptTriggered:Connect(function(p) wins += 1 Lab.log("TRIGGERED", p.ActionText, p.ObjectText, wins) end)
	local last, t0, n, ns, stuckAt, lastPos = "", Lab.time(), 0, Lab.time(), Lab.time(), nil
	local side = "A"
	task.spawn(function()
		while true do
			local hud = Lab.gui:FindFirstChild("Hud") or Lab.gui
			local out = {}
			for _, o in Lab.gui:GetChildren() do if o:IsA("ScreenGui") and o.Enabled and Lab.shown and #o:GetChildren() > 0 then table.insert(out, o.Name) end end
			local s = table.concat(out, ",") if s ~= last then last = s Lab.log("SCREENS", s) end
			task.wait(0.5)
		end
	end)
	while Lab.time() - t0 < (Lab.long or 125) do
		local r = Lab.root()
		if Lab.time() > ns then ns = Lab.time() + 9 n += 1 stop() Lab.shot(string.format("p%02d", n)) if n % 3 == 1 then Lab.texts("p" .. n) end end
		if cur and cur.Enabled then
			stop() Lab.log("prompt", cur.ActionText, cur.ObjectText, cur.HoldDuration) Lab.key("E", cur.HoldDuration + 0.25) Lab.wait(0.3)
			local g = goal()
			if g and r and ((g - r.Position) * Vector3.new(1, 0, 1)).Magnitude > 9 then cur = nil end
		else
			local g = goal()
			if g and r then
				local d = (g - r.Position) * Vector3.new(1, 0, 1)
				local cam = workspace.CurrentCamera.CFrame
				local u = d.Magnitude > 0.1 and d.Unit or Vector3.zAxis
				local f = (cam.LookVector * Vector3.new(1, 0, 1)).Unit:Dot(u)
				local s = (cam.RightVector * Vector3.new(1, 0, 1)).Unit:Dot(u)
				if lastPos and (r.Position - lastPos).Magnitude > 3 then lastPos = r.Position stuckAt = Lab.time() end
				lastPos = lastPos or r.Position
				if Lab.time() - stuckAt > 3 then
					Lab.log("stuck at", r.Position, "goal", g) stop() side = side == "A" and "D" or "A" Lab.key(side, 0.7) Lab.key("Space", 0.1) stuckAt = Lab.time()
				end
				set("W", f > 0.38) set("S", f < -0.38) set("D", s > 0.38) set("A", s < -0.38)
			else stop() end
		end
		Lab.wait(0.08)
	end
	stop()
	Lab.key("M", 0.05) Lab.wait(1.4) Lab.shot("m1") Lab.texts("casebook") Lab.key("M", 0.05) Lab.wait(0.6)
	Lab.key("H", 0.05) Lab.wait(1.4) Lab.shot("m2") Lab.key("H", 0.05) Lab.wait(0.6)
	Lab.sfx("end") Lab.finish()
end

end
return function(Lab)
	local rs = game:GetService("RunService")
	local n, worst, t0, last = 0, 0, os.clock(), os.clock()
	rs.RenderStepped:Connect(function()
		local now = os.clock()
		worst = math.max(worst, now - last)
		last = now
		n += 1
		if now - t0 >= 3 then
			Lab.log(string.format("FPSW %.0f avg %.0f worst %.0fms", Lab.time(), n / (now - t0), worst * 1000))
			n, worst, t0 = 0, 0, now
		end
	end)
	function Lab.texts(tag)
		local o = {}
		for _, d in Lab.gui:GetDescendants() do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.ContentText ~= "" and d.TextTransparency < 0.9 and Lab.shown(d) then
				local p, s = d.AbsolutePosition, d.AbsoluteSize
				if p.X < workspace.CurrentCamera.ViewportSize.X and p.Y < workspace.CurrentCamera.ViewportSize.Y and p.X + s.X > 0 and p.Y + s.Y > 0 then
					table.insert(o, string.format("%s[%d]", string.sub(d.ContentText, 1, 70), math.floor(d.TextBounds.Y / math.max(1, select(2, string.gsub(d.ContentText, "\n", "")) + 1))))
				end
			end
		end
		Lab.log("TEXTS " .. tag .. ": " .. string.sub(table.concat(o, " | "), 1, 1800))
	end
	function Lab.sfx(tag)
		for _, d in Lab.player.PlayerScripts:GetDescendants() do
			if d.Name == "Sfx" and d:IsA("ModuleScript") then
				local ok, r = pcall(function() return require(d).report() end)
				if type(r) == "table" then local t = {} for k, v in r do table.insert(t, tostring(k) .. "=" .. tostring(type(v) == "table" and (v.n or v[1]) or v)) end r = table.concat(t, " ") end
				Lab.log("SFX " .. tag .. " " .. tostring(ok) .. " " .. string.sub(tostring(r), 1, 1800))
				return
			end
		end
		Lab.log("SFX none")
	end
	return _drv()(Lab)
end
