-- THE CLIMB, played with real keys: tear the big arm off, press E, wear it, next foe. Logs every step with its time.
-- OPT: skill = how well it plays, runs = how many climbs, view = "third" or "cockpit", both = same moment in both views,
-- wander = how far the aim drifts off the arm (radians), rest = share of the time it stands still. 0.13 and 0.5 play like a person new to it.
-- from = the first foe it really fights; the ones before it are wrecked through the tester.
return function(Lab)
	local OPT = { skill = 0.75, runs = 1, maxRun = 270, view = "third", both = true, wander = 0, rest = 0, from = 1 }
	local t0 = os.clock()
	local function T() return os.clock() - t0 end
	local function mark(n, ...) Lab.log("T", string.format("%.1f", T()), n, ...) end
	local plr, cam = Lab.player, workspace.CurrentCamera
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local control, runStart = nil, nil
	local ended, again, shots = nil, nil, {}
	local function once(n, delay) if shots[n] then return end shots[n] = true if delay then task.delay(delay, function() Lab.shot(n) end) else Lab.shot(n) end end
	local st = { rung = 0, height = 0, loose = false }
	local robotsMost = 0
	local seen = { n = 0, tall = 0, on = 0, aimed = 0 } -- what the view shows of the foe, sampled twice a second
	local bornAt, tears = 0, {}
	local swapped = {}
	local sizeShot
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
			if p.event == "foe" then bornAt = os.clock() end
			if p.event == "torn" and not p.own then table.insert(tears, string.format("%d:%.1f", p.rung, os.clock() - bornAt)) end
			if p.event == "foe" then once("foe" .. p.rung, 1.9) end
			if p.event == "torn" and not p.own then once("tear" .. p.rung) once("tear" .. p.rung .. "b", 0.35) end
			if p.event == "bolt" then once("bolt" .. p.rung .. "a", 0.03) once("bolt" .. p.rung .. "b", 0.25) once("bolt" .. p.rung .. "c", 1.3) end
			if p.event == "wreck" and p.rung == 5 then st.wrecked = true end
			if p.event == "wreck" then once("wreck" .. p.rung, 0.4) end
			if p.event == "torn" and p.own then once("lostarm", 0.3) end
			if p.event == "charge" then once("charge" .. p.rung, 0.7) once("charge" .. p.rung .. "b", 1.45) end
			if p.event == "dizzy" then once("dizzy" .. p.rung, 0.5) end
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
	-- Do words, cards or buttons cover a head, a driver or the arm to shoot? Compares what is really drawn, four times a second.
	local cover = { n = 0, bad = {}, shots = 0 }
	task.spawn(function()
		local ui = plr.PlayerScripts:WaitForChild("Client", 20):WaitForChild("Ui", 20)
		local ok, clear = pcall(function() return require(ui.Clear) end)
		if not ok then Lab.log("COVER no Clear module") return end
		local function texts()
			local out = {}
			for _, layer in { "BattleTop", "Battle", "Climb" } do
				local g = Lab.gui:FindFirstChild(layer)
				for _, d in if g and g.Enabled then g:GetDescendants() else {} do
					if d:IsA("TextLabel") and d.ContentText ~= "" and d.TextTransparency < 0.5 and Lab.shown(d) then table.insert(out, d) end
				end
			end
			return out
		end
		local room = workspace.CurrentCamera.ViewportSize.Y * 0.02 -- Clear adds this much around a face; do not count it
		local inset = game:GetService("GuiService"):GetGuiInset()
		while not Lab.over do
			task.wait(0.25)
			if #workspace.Mechs:GetChildren() == 0 then continue end
			local keep = clear.keep()
			cover.n += 1
			if cover.n % 80 == 0 then local sum = 0 for _, n in cover.bad do sum += n end Lab.log("COVER samples", cover.n, "covered", sum) end
			for _, d in texts() do
				local p, s = d.AbsolutePosition + inset, d.AbsoluteSize
				for _, k in keep do
					if k.weight >= 10 and k.live and k.x + room < p.X + s.X and p.X < k.x + k.w - room and k.y + room < p.Y + s.Y and p.Y < k.y + k.h - room then
						local what = k.live .. " under " .. string.sub(d.Name .. ":" .. d.ContentText, 1, 28)
						cover.bad[what] = (cover.bad[what] or 0) + 1
						if cover.bad[what] == 2 and cover.shots < 8 then cover.shots += 1 Lab.shot("cover" .. cover.shots) Lab.log("COVER shot", cover.shots, what) end
					end
				end
			end
		end
	end)
	local function letGo() for k in pairs(table.clone(down)) do hold(k, false) end end
	local function texts(tag)
		local o = {}
		for _, d in Lab.gui:GetDescendants() do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.ContentText ~= "" and Lab.shown(d) then table.insert(o, d.ContentText) end
		end
		Lab.log("TEXTS " .. tag .. ": " .. string.sub(table.concat(o, " | "), 1, 900))
	end
	-- The camera stands 60 studs from the feet both times, on the first side with a clear view.
	function sizeShot(c, name)
		local feet = Vector3.new(c.Position.X, 1, c.Position.Z)
		local eye
		for i = 0, 11 do
			local a = math.rad(200 + i * 30)
			local at = feet + (c.CFrame * CFrame.Angles(0, a, 0)).LookVector * Vector3.new(60, 0, 60) + Vector3.new(0, 14, 0)
			local from = feet + Vector3.new(0, 5, 0)
			local p = RaycastParams.new() p.FilterType = Enum.RaycastFilterType.Include p.FilterDescendantsInstances = { workspace:FindFirstChild("Map"), workspace:FindFirstChild("Scenery") }
			if not workspace:Raycast(from, at - from, p) then eye = at break end
		end
		Lab.cam(eye or feet + Vector3.new(0, 40, 45), feet + Vector3.new(0, 11, 0), 44) Lab.shot(name) Lab.wait(0.15) Lab.cam()
	end
	Lab.shot("title")
	local e = os.clock() + 14
	repeat task.wait(0.05) until Lab.find("OpenBox") or os.clock() > e
	Lab.wait(0.6) Lab.shot("title2") Lab.key("Return") mark("pressed the big button")
	local inBay = os.clock() + 14 repeat task.wait(0.1) until Lab.find("ClimbIn") or os.clock() > inBay Lab.wait(1) Lab.key("E") -- through the garage: climb in
	local function me() return mech(function(m) return m:GetAttribute("Owner") == plr.UserId end) end
	local function foe() return mech(function(m) return m:GetAttribute("Owner") == 0 and not m:GetAttribute("Empty") end) end
	for run = 1, OPT.runs do
		repeat task.wait(0.1) until (control and me()) or T() > 40 -- not the empty one in its bay
		mark("run", run, "has a robot")
		Lab.wait(0.7) once("start" .. run)
		do -- the whole robot from a fixed distance, to compare the start with the end
			local c0 = core(me())
			if c0 and run == 1 then sizeShot(c0, "size_start") end
		end
		if OPT.view == "cockpit" and run == 1 then Lab.key("V") mark("cockpit on") end
		local limit = os.clock() + OPT.maxRun
		ended = nil
		local eAt, strafe, side, looseSince, walkUntil = 0, 0, "A", nil, 0
		local cueAt, seeAt = 0, 0
		while not ended and os.clock() < limit do
			task.wait(0.05)
			local m, f = me(), foe()
			if OPT.from > 1 and f and st.rung > 0 and st.rung < OPT.from then
				letGo() Lab.wait(2.2) remotes.Tester:FireServer("climb", "next") Lab.wait(0.8)
				for _ = 1, 5 do if st.height < 9.1 + st.rung then remotes.Action:FireServer("grab") end Lab.wait(0.35) end
				continue
			end
			local alive = 0
			for _, x in workspace.Mechs:GetChildren() do if x:GetAttribute("Climb") then alive += 1 end end
			robotsMost = math.max(robotsMost, alive)
			local c = core(m)
			if not c then letGo() continue end
			if st.rung == 5 and st.wrecked and not shots.size_end then shots.size_end = true letGo() Lab.wait(1.5) sizeShot(c, "size_end") end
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
				local trueYaw, truePit = yaw, pit
				if OPT.wander > 0 then
					local n = os.clock()
					yaw += OPT.wander * (math.sin(n * 0.9) + 0.6 * math.sin(n * 2.3 + 1))
					pit += OPT.wander * 0.5 * math.sin(n * 1.3 + 2)
				end
				hold("Right", yaw > slack) hold("Left", yaw < -slack) hold("Up", pit > slack) hold("Down", pit < -slack)
				local d = (fc.Position - c.Position).Magnitude
				-- keeps the whole foe in the picture, like a person would
				local tall = f:GetExtentsSize().Y
				hold("W", d > 44 + tall * 0.7) hold("S", d < 22 + tall * 0.7)
				if os.clock() > strafe then strafe = os.clock() + 1.2 + math.random() * 1.6 side = side == "A" and "D" or "A" if math.random() < 0.3 * OPT.skill then Lab.key("LeftShift") end end
				local still = (os.clock() % 5) < 5 * OPT.rest
				hold("A", side == "A" and not still) hold("D", side == "D" and not still)
				hold("F", math.abs(yaw) < 0.16 and math.abs(pit) < 0.2)
				if os.clock() > seeAt then
					seeAt = os.clock() + 0.5
					local n, on, low, high = 0, 0, math.huge, -math.huge
					for _, p in f:GetChildren() do
						if p:IsA("BasePart") then
							local v = cam:WorldToViewportPoint(p.Position)
							n += 1
							if v.Z > 0 then
								low, high = math.min(low, v.Y), math.max(high, v.Y)
								if v.X > 0 and v.Y > 0 and v.X < cam.ViewportSize.X and v.Y < cam.ViewportSize.Y then on += 1 end
							end
						end
					end
					if high > low then
						seen.n += 1 seen.tall += (high - low) / cam.ViewportSize.Y seen.on += on / n
						if math.abs(trueYaw) < 0.05 and math.abs(truePit) < 0.06 then seen.aimed += 1 end
					end
				end
				local r0 = st.rung
				if OPT.both and r0 >= 2 and not swapped[r0] and os.clock() - bornAt > 3.2 then
					swapped[r0] = true
					local a, b = OPT.view == "third" and "third" or "cockpit", OPT.view == "third" and "cockpit" or "third"
					task.spawn(function()
						Lab.shot("view" .. r0 .. "_" .. a) Lab.key("V") Lab.wait(0.42) Lab.shot("view" .. r0 .. "_" .. b) Lab.wait(0.1) Lab.key("V")
					end)
				end
			else
				hold("F", false) hold("Left", false) hold("Right", false) hold("Up", false) hold("Down", false)
				hold("A", false) hold("D", false) hold("W", false)
			end
			if os.clock() > cueAt then cueAt = os.clock() + 5 mark("state foe", st.rung, "my hull", m:GetAttribute("Health"), "his", f and f:GetAttribute("Health"), "height", st.height, "robots", alive) end
		end
		letGo()
		mark("run over", "seconds", string.format("%.0f", os.clock() - (runStart or os.clock())), "most robots", robotsMost)
		if seen.n > 0 then
			mark("VIEW", OPT.view, "samples", seen.n, "foe share of picture height", string.format("%.2f", seen.tall / seen.n), "foe on screen", string.format("%.2f", seen.on / seen.n), "aim on the arm", string.format("%.2f", seen.aimed / seen.n), "seconds to tear", table.concat(tears, " "))
		end
		Lab.wait(1.6) once("end" .. run) texts("END" .. run)
		local clicked = os.clock()
		again = nil
		Lab.key("One") mark("kept part 1")
		local home = os.clock() + 8 repeat task.wait(0.1) until Lab.find("ClimbIn") or os.clock() > home
		mark("home after", string.format("%.1f", os.clock() - clicked)) Lab.wait(1.4) once("home" .. run) Lab.key("E")
		repeat task.wait(0.05) until again or os.clock() - clicked > 16
		local mm
		repeat task.wait(0.05) mm = me() until mm or os.clock() - clicked > 20
		local c = core(mm)
		if c then
			local from = c.Position
			Lab.keyDown("W")
			repeat task.wait(0.05) until (c.Position - from).Magnitude > 3 or os.clock() - clicked > 20
			Lab.keyUp("W")
			mark("moving again after", string.format("%.1f", os.clock() - clicked))
		end
		local left = 0
		for _, d in workspace.Debris:GetChildren() do if d:IsA("Model") then left += 1 end end
		mark("pieces of the last climb in the new yard", left)
		Lab.wait(0.8) once("next" .. run)
	end
	Lab.over = true
	Lab.log("COVER samples", cover.n)
	for what, n in cover.bad do Lab.log("COVER", n, what) end
	pcall(function() local a, b = require(plr.PlayerScripts.Client.Kit.Sfx).report() Lab.log("SFX " .. tostring(a)) end)
	Lab.finish()
end
