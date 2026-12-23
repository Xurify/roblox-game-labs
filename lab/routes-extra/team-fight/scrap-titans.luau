local function _drv()
return function(Lab)
	local t0 = os.clock()
	local function T() return os.clock() - t0 end
	local function mark(n, ...) Lab.log("T", string.format("%.1f", T()), n, ...) end
	local plr = Lab.player
	local cam = workspace.CurrentCamera
	game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20):WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "results" then
			local q = {}
			for _, w in { "own", "foe" } do if p[w] then local z, sum = {}, 0 for _, r in p[w].report.parts do sum += r.share table.insert(z, r.zone .. "=" .. r.share .. (r.first and "*first" or "")) end table.insert(q, w .. "(" .. tostring(p[w].pilot) .. " " .. sum .. "): " .. table.concat(z, ",")) end end
			mark("SERVER", "won", p.won, "score", p.scoreBlue, p.scoreRed, "team", p.myTeam, "scrap", p.scrap, "xp", p.xp, "coins", p.coins, "mark", p.mark and p.mark.kind, p.mark and p.mark.value, table.concat(q, "; "), "refit", p.refit and p.refit.kind, p.refit and p.refit.zone, "rival", p.rival and p.rival.pilot, p.rival and p.rival.you, p.rival and p.rival.them)
		elseif topic == "mode" then mark("MODE", p.mode) end
	end)
	local function seen(n, max)
		local e = os.clock() + max
		repeat task.wait(0.05) local o = Lab.find(n) until o or os.clock() > e
		mark("see " .. n, tostring(Lab.find(n)))
	end
	Lab.shot("t0") Lab.texts("title") seen("OpenBox", 12) Lab.wait(0.5) Lab.key("Return") mark("open") Lab.wait(5)
	-- The title starts the climb. The yard is behind its house button; the 5 v 5 starts from there.
	local action = game:GetService("ReplicatedStorage").Remotes.Action
	action:FireServer("hub") Lab.wait(4) Lab.shot("yard") Lab.texts("yard") action:FireServer("battle") mark("battle")
	local function mine()
		for _, m in workspace:GetDescendants() do
			if m:IsA("Model") and m:GetAttribute("Owner") == plr.UserId and m:GetAttribute("Id") then return m end
		end
	end
	local me
	repeat Lab.wait(0.2) me = mine() until me or T() > 40
	mark("spawned")
	local folder = me and me.Parent
	local function core(m) return m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart") end
	local down = {}
	local ups, upAt = {}, {}
	local function hold(k, on)
		if on and os.clock() - (down[k] or 0) > 0.7 then down[k] = os.clock() print("LAB_CMD keydown " .. k) end
		if on then ups[k] = 2 end
		if not on and (down[k] or ((ups[k] or 0) > 0 and os.clock() - (upAt[k] or 0) > 0.5)) then
			if not down[k] then ups[k] -= 1 end
			down[k] = nil upAt[k] = os.clock() print("LAB_CMD keyup " .. k)
		end
	end
	local fightAt = os.clock()
	local lim, grabbed, swung, first, kills = 0, false, false, false, 0
	local lefts = {}
	local shotAt, nshot = os.clock() + 2, 0
	local ended = false
	local pg = plr:WaitForChild("PlayerGui")
	local tEnd = os.clock() + 100
	local lastE = 0
	local side, sideUntil, offSince, clubLog
	local hpWas, target, posAt, lastPos, stuck
	local fpsMin, fr, frT = 999, 0, os.clock()
	local rc = game:GetService("RunService").RenderStepped:Connect(function()
		fr += 1
		if os.clock() - frT > 2 then
			local f = fr / (os.clock() - frT)
			if f < fpsMin then fpsMin = f end
			fr = 0 frT = os.clock()
		end
	end)
	while os.clock() < tEnd do
		task.wait(0.06)
		me = mine()
		if not me then
			for k in pairs(table.clone(down)) do hold(k, false) end
		else
			local c = core(me)
			if c then
				local best, bd = nil, 1e9
				for _, m in folder:GetChildren() do
					if m:IsA("Model") and m ~= me and m:GetAttribute("Team") ~= me:GetAttribute("Team") and (m:GetAttribute("Health") or 0) > 0 then
						local p = core(m)
						if p then
							local d = (p.Position - c.Position).Magnitude
							if m == target then d *= 0.6 end
							local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Include rp.FilterDescendantsInstances = { workspace:FindFirstChild("Map") }
							if workspace:Raycast(c.Position + Vector3.new(0, 4, 0), p.Position - c.Position - Vector3.new(0, 4, 0), rp) then d += 60 end
							if d < bd then bd = d best = m end
						end
					end
				end
				if target ~= best then if target and not target.Parent or target and target.Parent ~= folder then kills += 1 mark("target wrecked", kills, "my hp", me:GetAttribute("Health")) end target = best mark("target", best and best:GetAttribute("Kit"), math.floor(bd)) end
				if best then
					local aimAt = core(best).Position
					for _, p in best:GetChildren() do
						if p:IsA("BasePart") and math.abs(p:GetAttribute("GridX") or 0) >= 2 then aimAt = p.Position break end
					end
					local l = best:GetAttribute("Left")
					if lefts[best] and l < lefts[best] and not first then first = true mark("first hit part lost") end
					local hs = me:GetAttribute("Health")
					lefts[best] = l
					if best:GetAttribute("Health") ~= hpWas then hpWas = best:GetAttribute("Health") end
					local rel = cam.CFrame:PointToObjectSpace(aimAt)
					local yaw = math.atan2(rel.X, -rel.Z)
					local pit = math.atan2(rel.Y, Vector2.new(rel.X, rel.Z).Magnitude)
					hold("Right", yaw > 0.03) hold("Left", yaw < -0.03)
					if math.abs(yaw) > 0.5 then offSince = offSince or os.clock() if os.clock() - offSince > 3 then mark("camera not turning, repress") for k in pairs(table.clone(down)) do hold(k, false) end offSince = nil end else offSince = nil end
					hold("Up", pit > 0.03) hold("Down", pit < -0.03)
					local real = (core(best).Position - c.Position).Magnitude
					local club = me:GetAttribute("Club")
					hold("W", real > (club and 12 or 45))
					if os.clock() - (posAt or 0) > 1.5 then
						stuck = lastPos ~= nil and (c.Position - lastPos).Magnitude < 4 and down.W
						lastPos = c.Position posAt = os.clock()
						if stuck then mark("stuck", c.Position, "up", string.format("%.2f", c.CFrame.UpVector.Y)) end
					end
					if stuck and os.clock() > (sideUntil or 0) then stuck = false sideUntil = os.clock() + 1.6 side = if side == "D" then "A" else "D" end
					local off = os.clock() < (sideUntil or 0)
					hold("D", off and side == "D") hold("A", off and side == "A")
					if club then hold("F", real < 24 and (os.clock() % 1) < 0.6) else hold("F", math.abs(yaw) < 0.15) end
					if club and not grabbed then grabbed = true mark("CLUB in hand") Lab.shot("club") task.delay(0.9, function() Lab.shot("club2") end) task.delay(2, function() Lab.shot("club3") end) end
					if (me:GetAttribute("Swing") or 0) > 0 and not swung then swung = true mark("first swing") Lab.shot("swing") task.delay(0.15, function() Lab.shot("swing2") end) end
				end
				if os.clock() - lastE > 1.2 and not me:GetAttribute("Club") then
					for _, d in workspace:GetDescendants() do
						if d:IsA("Model") and d:GetAttribute("Limb") and not d:GetAttribute("HeldBy") then
							if lim == 0 then lim = 1 mark("first limb on the ground") Lab.shot("limb") end
							if (d:GetPivot().Position - c.Position).Magnitude < 40 then
								lastE = os.clock() Lab.key("E") break
							end
						end
					end
				end
			end
		end
		if me and me:GetAttribute("Club") and os.clock() > (clubLog or 0) then
			clubLog = os.clock() + 5
			local mid, found = me:GetAttribute("Id"), "limb gone"
			for _, d in workspace.Debris:GetChildren() do if d:GetAttribute("HeldBy") == mid then
				local pp = d:GetPivot().Position
				local near, nd = 0, 1e9
				for _, q in workspace.MechShells:GetDescendants() do if q:IsA("BasePart") and (q.Position - pp).Magnitude < 14 then near += 1 end end
				found = string.format("limb parts %d d %.0f shells near %d", #d:GetChildren(), (pp - core(me).Position).Magnitude, near)
			end end
			mark("held", me:GetAttribute("Club"), "swings", me:GetAttribute("Swing"), found)
		end
		if os.clock() > shotAt and nshot < 9 then nshot += 1 shotAt = os.clock() + 9 Lab.shot("p" .. nshot) mark("shot p" .. nshot) end
		local r = Lab.find("Again")
		if r and Lab.shown(r) and r.AbsoluteSize.X > 30 then mark("results up") break end
	end
	for k in pairs(table.clone(down)) do hold(k, false) end
	rc:Disconnect()
	mark("fps min 2s window", math.floor(fpsMin))
	Lab.wait(3) Lab.shot("res1")
	local g = pg:FindFirstChild("Results")
	local function texts(tag) local o = {} for _, l in pg.Results:GetDescendants() do if l:IsA("TextLabel") and l.Text ~= "" and l.Visible then table.insert(o, l.Text) end end mark(tag, table.concat(o, " | ")) end
	texts("SCREEN")
	local n = 0
	while pg:FindFirstChild("Results") and n < 4 do n += 1 mark("press B on", (function() for _, l in Lab.find("Again"):GetDescendants() do if l:IsA("TextLabel") then return l.Text end end end)()) Lab.key("B") Lab.wait(2.2) Lab.shot("res" .. (n + 1)) if pg:FindFirstChild("Results") then texts("SCREEN" .. (n+1)) end end
	repeat task.wait(0.05) me = mine() until me or T() > 220
	mark("playing again") Lab.wait(1.5) Lab.shot("again")
	Lab.keyDown("W") Lab.wait(2) Lab.keyUp("W") Lab.shot("again2")
	pcall(function() local x = require(Lab.player.PlayerScripts.Client.Kit.Sfx) local a, b = x.report() local function j(t) if type(t) ~= "table" then return tostring(t) end local o = {} for k, v in t do table.insert(o, tostring(k) .. "=" .. tostring(v)) end return table.concat(o, " ") end Lab.log("SFX played " .. j(a)) Lab.log("SFX never " .. j(b)) end)
	Lab.finish()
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
