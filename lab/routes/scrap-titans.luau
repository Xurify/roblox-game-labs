-- THE CLIMB, played with real keys: tear the big arm off, press E, wear it, next foe. Logs every step with its time.
-- workspace attribute or OPT below: skill = how well it plays, runs = how many climbs.
return function(Lab)
	local OPT = { skill = 0.75, runs = 1, maxRun = 270, fp = false }
	local t0 = os.clock()
	local function T() return os.clock() - t0 end
	local function mark(n, ...) Lab.log("T", string.format("%.1f", T()), n, ...) end
	local plr, cam = Lab.player, workspace.CurrentCamera
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local control, runStart = nil, nil
	local ended, again, shots = nil, nil, {}
	local function once(n, delay) if shots[n] then return end shots[n] = true if delay then task.delay(delay, function() Lab.shot(n) end) else Lab.shot(n) end end
	local st = { rung = 0, height = 0, loose = false }
	local most, robotsMost = 0, 0
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "mode" then
			mark("MODE", p.mode)
			if p.mode == "climb" then
				if control then again = os.clock() end
				control = os.clock() + 0.0 runStart = os.clock()
			end
		elseif topic == "climb" then
			st.rung, st.height = p.rung, p.height
			local since = control and string.format("%.1f", os.clock() - control) or "-"
			mark("CLIMB", p.event, "foe", p.rung, "height", p.height, "since start", since, p.loot or p.name or "", p.own and "OWN" or "", p.socket or "")
			if p.event == "foe" then once("foe" .. p.rung, 1.9) end
			if p.event == "torn" and not p.own then once("tear" .. p.rung) once("tear" .. p.rung .. "b", 0.35) end
			if p.event == "bolt" then once("bolt" .. p.rung .. "a", 0.03) once("bolt" .. p.rung .. "b", 0.25) once("bolt" .. p.rung .. "c", 1.3) end
			if p.event == "wreck" then once("wreck" .. p.rung, 0.4) end
			if p.event == "torn" and p.own then once("lostarm", 0.3) end
		elseif topic == "climbend" then
			ended = os.clock()
			mark("END", "won", p.won, "wrecks", p.wrecks, "height", p.height, "best", p.best, "cards", #p.cards, "seconds", string.format("%.0f", p.seconds))
		end
	end)
	local function mech(pred)
		for _, m in workspace.Mechs:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("Climb") and pred(m) then return m end
		end
	end
	local function core(m) return m and (m.PrimaryPart or m:FindFirstChild("Core")) end
	local down, last = {}, {}
	local function hold(k, on)
		if on and not down[k] or on and os.clock() - (last[k] or 0) > 0.8 then down[k] = true last[k] = os.clock() print("LAB_CMD keydown " .. k)
		elseif not on and down[k] then down[k] = nil print("LAB_CMD keyup " .. k) end
	end
	local function letGo() for k in pairs(table.clone(down)) do hold(k, false) end end
	local function texts(tag)
		local o = {}
		for _, d in Lab.gui:GetDescendants() do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.ContentText ~= "" and Lab.shown(d) then table.insert(o, d.ContentText) end
		end
		Lab.log("TEXTS " .. tag .. ": " .. string.sub(table.concat(o, " | "), 1, 900))
	end
	Lab.shot("title")
	local e = os.clock() + 14
	repeat task.wait(0.05) until Lab.find("OpenBox") or os.clock() > e
	Lab.wait(0.6) Lab.shot("title2") Lab.key("Return") mark("pressed the big button")
	local function me() return mech(function(m) return m:GetAttribute("Owner") == plr.UserId end) end
	local function foe() return mech(function(m) return m:GetAttribute("Owner") == 0 end) end
	for run = 1, OPT.runs do
		repeat task.wait(0.1) until me() or T() > 40
		mark("run", run, "has a robot")
		Lab.wait(0.7) once("start" .. run)
		local limit = os.clock() + OPT.maxRun
		ended = nil
		local eAt, strafe, side, looseSince, walkUntil = 0, 0, "A", nil, 0
		local cueAt = 0
		while not ended and os.clock() < limit do
			task.wait(0.05)
			local m, f = me(), foe()
			local alive = 0
			for _, x in workspace.Mechs:GetChildren() do if x:GetAttribute("Climb") then alive += 1 end end
			robotsMost = math.max(robotsMost, alive)
			local c = core(m)
			if not c then letGo() continue end
			local limb
			for _, d in workspace.Debris:GetChildren() do
				if d:IsA("Model") and d:GetAttribute("Stay") and not d:GetAttribute("BoltTo") and d.PrimaryPart and (d.PrimaryPart.Position - c.Position).Magnitude < 75 + st.height then limb = d end
			end
			looseSince = limb and (looseSince or os.clock()) or nil
			if limb and os.clock() - looseSince > 1.1 - 0.6 * OPT.skill and os.clock() > eAt then eAt = os.clock() + 0.8 Lab.key("E") end
			local fc = core(f)
			if fc then
				local aimAt = fc.Position
				for _, p in f:GetChildren() do
					if p:IsA("BasePart") and p:GetAttribute("Socket") == "armR" and p.Name ~= "frame" then aimAt = p.Position end
				end
				local rel = cam.CFrame:PointToObjectSpace(aimAt)
				local yaw = math.atan2(rel.X, -rel.Z)
				local pit = math.atan2(rel.Y, Vector2.new(rel.X, rel.Z).Magnitude)
				local slack = 0.05 - 0.025 * OPT.skill
				hold("Right", yaw > slack) hold("Left", yaw < -slack) hold("Up", pit > slack) hold("Down", pit < -slack)
				local d = (fc.Position - c.Position).Magnitude
				hold("W", d > 60) hold("S", d < 32)
				if os.clock() > strafe then strafe = os.clock() + 1.2 + math.random() * 1.6 side = side == "A" and "D" or "A" if math.random() < 0.3 * OPT.skill then Lab.key("LeftShift") end end
				hold("A", side == "A") hold("D", side == "D")
				hold("F", math.abs(yaw) < 0.16 and math.abs(pit) < 0.2)
			else
				hold("F", false) hold("Left", false) hold("Right", false) hold("Up", false) hold("Down", false)
				hold("A", false) hold("D", false) hold("W", false)
			end
			if os.clock() > cueAt then cueAt = os.clock() + 5 mark("state foe", st.rung, "my hull", m:GetAttribute("Health"), "his", f and f:GetAttribute("Health"), "height", st.height, "robots", alive) end
		end
		letGo()
		mark("run over", "seconds", string.format("%.0f", os.clock() - (runStart or os.clock())), "most robots", robotsMost)
		Lab.wait(1.6) once("end" .. run) texts("END" .. run)
		local clicked = os.clock()
		Lab.key("One") mark("kept part 1")
		local mm
		repeat task.wait(0.05) mm = me() until mm or os.clock() - clicked > 12
		local c = core(mm)
		if c then
			local from = c.Position
			Lab.keyDown("W")
			repeat task.wait(0.05) until (c.Position - from).Magnitude > 3 or os.clock() - clicked > 12
			Lab.keyUp("W")
			mark("moving again after", string.format("%.1f", os.clock() - clicked))
		end
		Lab.wait(0.8) once("next" .. run)
	end
	pcall(function() local a, b = require(plr.PlayerScripts.Client.Kit.Sfx).report() Lab.log("SFX " .. tostring(a)) end)
	Lab.finish()
end
