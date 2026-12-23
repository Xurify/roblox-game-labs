local function _drv()
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local RI, AI = RS:WaitForChild("RoundInfo", 10), RS:WaitForChild("ActorInfo", 10)
	local PS = Lab.player.PlayerScripts
	local function me(k) local a = AI:FindFirstChild("P" .. Lab.player.UserId) return a and a:GetAttribute(k) end
	local function say(...) Lab.log(string.format("%.1f", Lab.time()), ...) end
	local function phase() return RI:GetAttribute("Phase") end
	local okk, Keys = pcall(function() return require(PS.Client.House.Keys) end)
	say("keys module", okk)
	local net = RS:WaitForChild("Remotes")
	net:FindFirstChild("Notify").OnClientEvent:Connect(function(kind, d)
		d = d or {}
		if kind == "results" then
			local s = d.story or {}
			say("RESULTS won", d.won, "coins", d.coins, "xp", d.xp, "metres", s.metres, "passes", s.passes, "stamp", s.stamp, "mark", s.mark, "caught", s.caught, "cap", s.caption, "next", s.nextKind, "turn", d.turn)
		elseif kind == "toast" or kind == "announce" or kind == "unlock" then say(kind, d.text) end
	end)
	local lastP = ""
	task.spawn(function() while true do task.wait(0.05) local p = phase() if p ~= lastP then lastP = p say("PHASE", p, "kind", me("Kind"), "role", me("Role")) end end end)
	local held = {}
	local function set(k, on) if (held[k] or false) ~= on then held[k] = on if on then Lab.keyDown(k) else Lab.keyUp(k) end end end
	local function stop() for _, k in { "W", "A", "S", "D" } do set(k, false) end end
	local function go(at, near, cap)
		local t = os.clock()
		while os.clock() - t < cap do
			local r = Lab.root()
			if not r then break end
			local d = (at - r.Position) * Vector3.new(1, 0, 1)
			if d.Magnitude < near then break end
			local l = workspace.CurrentCamera.CFrame:VectorToObjectSpace(d.Unit)
			set("W", l.Z < -0.38) set("S", l.Z > 0.38) set("D", l.X > 0.38) set("A", l.X < -0.38)
			Lab.wait(0.06)
		end
		stop()
	end
	Lab.shot("t1") say("t1") Lab.wait(0.5) Lab.shot("t2") say("t2") Lab.wait(1) Lab.shot("t3") say("t3")
	local t0 = os.clock()
	while not Lab.find("Prompt") and os.clock() - t0 < 12 do Lab.wait(0.1) end
	Lab.wait(4)
	local n = 0
	local nextShot = 0
	local function shot() n += 1 Lab.shot(string.format("s%02d", n)) say("shot", n, phase(), RI:GetAttribute("Clock"), "fps", math.floor(Lab.fps(0.5))) end
	shot()
	while phase() ~= "Hide" do Lab.wait(0.1) end
	Lab.wait(1.5) Lab.key("E") Lab.wait(1) shot()
	Lab.key("W", 1) Lab.wait(0.3) Lab.key("E") Lab.wait(1.2) shot() Lab.key("Q")
	while phase() == "Hide" do Lab.wait(0.1) end
	Lab.wait(2) shot()
	local wound = 0
	local hunt = os.clock()
	while phase() == "Hunt" and os.clock() - hunt < 235 do
		if os.clock() > nextShot then nextShot = os.clock() + 18 shot() end
		local r = Lab.root()
		local hunter = math.huge
		if okk and wound < 1 and os.clock() - hunt > 25 and r and me("State") == "free" then
			local best, at = math.huge, nil
			for _, p in Keys.at do local d = (p - r.Position).Magnitude if d < best then best, at = d, p end end
			if at and best < 90 then
				if me("Locked") then Lab.key("Q") end
				say("walking to key", best)
				go(at, 5, 9)
				Lab.wait(0.2) Lab.key("E") Lab.wait(1.5) shot() Lab.wait(4)
				wound += 1
				say("key done; keys", RI:GetAttribute("KeysDone"))
				Lab.key("Q")
			end
		end
		if (me("Tickle") or 0) > 0.3 then Lab.key("Z") end
		Lab.wait(0.15)
	end
	Lab.wait(0.6) shot() Lab.wait(3.4) shot() Lab.audit("results")
	Lab.wait(0.3)
	local kind = me("Kind")
	say("press E on results, was", kind)
	local p0 = os.clock()
	Lab.key("E")
	while phase() ~= "Hide" and os.clock() - p0 < 20 do Lab.wait(0.05) end
	say(string.format("playing again %.2f s after press; kind %s", os.clock() - p0, tostring(me("Kind"))))
	Lab.wait(1.5) shot() say("kind now", me("Kind"))
	do
		local PS: any = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerScripts")
		local Kit = PS and PS:FindFirstChild("Client") and PS.Client:FindFirstChild("Kit")
		if Kit then
			local Sfx = require(Kit.Sfx) :: any
			local a, b = Sfx.report() -- Sfx.report
			Lab.log("PLAYED " .. a) Lab.log("SILENT " .. b)
		end
	end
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
