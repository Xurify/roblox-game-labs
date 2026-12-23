local function _drv()
local CS = game:GetService("CollectionService")
return function(Lab)
	local P = {}
	local start = Lab.time()
	local function lg(...) Lab.log(string.format("[%.1fs]", Lab.time() - start), ...) end
	for _ = 1, 100 do
		local t = Lab.gui:FindFirstChild("Title")
		local b = t and t:FindFirstChild("Light the forge", true)
		if b and Lab.shown(b) then break end
		Lab.wait(0.2)
	end
	lg("title ready") 
	Lab.wait(1)
	Lab.key("Return", 0.1)
	start = Lab.time()
	Lab.wait(1)
	-- log every change of the goal line, purse and pit banner
	local hud = Lab.gui:WaitForChild("Hud", 5)
	task.spawn(function()
		local seen = {}
		while true do
			for _, d in hud:GetDescendants() do
				if d:IsA("TextLabel") and #d.Text > 7 and not seen[d.Text] and not d.Text:find("Fever") then
					seen[d.Text] = true
					P.said = (P.said or '') .. '|' .. d.Text
					lg("HUD", d.Text)
				end
			end
			task.wait(0.2)
		end
	end)
	local function root() return Lab.player.Character and Lab.player.Character:FindFirstChild("HumanoidRootPart") end
	local held = {}
	local function set(k, on)
		if on and not held[k] then held[k] = true Lab.keyDown(k) elseif not on and held[k] then held[k] = nil Lab.keyUp(k) end
	end
	function P.stop() for _, k in {"W","A","S","D"} do set(k, false) end end
	function P.walk(get, near, secs, each)
		local t0 = Lab.time()
		while Lab.time() - t0 < secs do
			local r, goal = root(), get()
			if not r or not goal then break end
			local d = (goal - r.Position) * Vector3.new(1,0,1)
			if d.Magnitude < near then break end
			local cam = workspace.CurrentCamera.CFrame
			local u = d.Unit
			local f = (cam.LookVector * Vector3.new(1,0,1)).Unit:Dot(u)
			local s = (cam.RightVector * Vector3.new(1,0,1)).Unit:Dot(u)
			set("W", f > 0.38) set("S", f < -0.38) set("D", s > 0.38) set("A", s < -0.38)
			if each then each() end
			task.wait(0.06)
		end
		P.stop()
	end
	function P.foe(kind)
		local r = root() if not r then return nil end
		local best, bd = nil, 90
		for _, m in CS:GetTagged("AnvilFoe") do
			if m:IsA("Model") and m.PrimaryPart and (not kind or m:GetAttribute("Kind") == kind) then
				local h = m:FindFirstChildOfClass("Humanoid")
				local d = (m.PrimaryPart.Position - r.Position).Magnitude
				if h and h.Health > 0 and d < bd then best, bd = m, d end
			end
		end
		return best, bd
	end
	function P.saw(text) return string.find(P.said or "", text, 1, true) ~= nil end
	function P.train()
		local t0 = Lab.time()
		while not P.saw("Bolt a rocket") and Lab.time() - t0 < 30 do P.fight(1, "dummy") end
		P.stop()
	end
	function P.fight(secs, kind, onTick)
		local t0 = Lab.time()
		while Lab.time() - t0 < secs do
			local m = P.foe(kind)
			if not m then break end
			P.walk(function() return m.PrimaryPart and m.PrimaryPart.Position end, 5.5, 2.5)
			Lab.clickAt(806, 330)
			if onTick then onTick(Lab.time() - t0) end
			Lab.wait(0.1)
		end
		P.stop()
	end
	P.log, P.root = lg, root

	
	local RS = game:GetService("ReplicatedStorage")
	local intent = RS.Remotes.Intent
	local H = game:GetService("HttpService")
	local Net = require(Lab.player.PlayerScripts.Client.Net) :: any
	local function bye() local r = Lab.gui:FindFirstChild("Result") return r ~= nil and #r:GetChildren() > 0 end
	local function texts() local r = Lab.gui:FindFirstChild("Result") local o = {} if r then for _, d in r:GetDescendants() do if d:IsA("TextLabel") and d.Text ~= "" then table.insert(o, d.Text) end end end return table.concat(o, " | ") end
	local function until_(fn, secs) local t0 = Lab.time() while not fn() and Lab.time() - t0 < secs do task.wait(0.03) end return Lab.time() - t0 end
	for _, k in {"pitResult","bell","duelResult"} do Net.on(k, function(d) lg("SERVER", k, H:JSONEncode(d)) end) end
	P.train() lg("trained")
	Lab.key("B", 0.1) Lab.wait(1) Lab.click("Drawer_hammer") Lab.wait(0.3) Lab.click("Drawer_rocket") Lab.wait(0.4) Lab.key("Return", 0.1) Lab.wait(2.6) lg("forged")
	Lab.wait(2) Lab.key("C", 0.1) Lab.wait(2)
	-- a rookie's own duel, no stage jump
	Lab.key("M", 0.1) Lab.wait(1.2) Lab.shot("m0") lg("menu find rival", Lab.click("Find a rival"))
	lg("ring wait", until_(function() return P.root() and P.root().Position.X < -80 end, 8))
	local function hp() local c = Lab.player.Character local h = c and c:FindFirstChildOfClass("Humanoid") return h and math.floor(h.Health) or -1 end
	local function duel(tag)
		local t0, n = Lab.time(), 0
		local shotAt = 3
		while Lab.time() - t0 < 45 and not bye() do
			local m = P.foe()
			local h = m and m:FindFirstChildOfClass("Humanoid")
			if m and h then
				P.walk(function() return m.PrimaryPart and m.PrimaryPart.Position end, 5.5, 0.8)
				Lab.clickAt(806, 330)
			end
			local t = Lab.time() - t0
			if t > shotAt then shotAt = t + 5 n += 1 if n <= 4 then Lab.shot(tag .. n) end lg("DUEL", tag, "me", hp(), "foe", m and m.Name, h and math.floor(h.Health), h and h.MaxHealth) end
			Lab.wait(0.12)
		end
		P.stop() lg("duel over", tag, Lab.time() - t0) Lab.wait(2.4) Lab.shot(tag .. "r") lg("plaque", texts())
	end
	duel("d")
	local t0 = Lab.time() Lab.key("E", 0.05) until_(function() return not bye() end, 5) until_(function() return P.foe() ~= nil end, 8) lg("again foe after", Lab.time() - t0)
	duel("e")
	Lab.key("C", 0.05) Lab.wait(1.5)
	-- boss: a level 5 stage
	intent:FireServer("t.stage", {id = "lv5"}) Lab.wait(2)
	Lab.key("M", 0.1) Lab.wait(0.9) Lab.click("EnterBoss")
	t0 = Lab.time() local nextS, k = 3, 0
	while Lab.time() - t0 < 42 do
		local t = Lab.time() - t0
		local m = P.foe()
		if m then P.walk(function() return m.PrimaryPart and m.PrimaryPart.Position end, 7, 0.8) Lab.clickAt(806, 330) end
		if t > nextS then nextS = t + 4 k += 1 Lab.shot("b" .. k) end
		Lab.wait(0.1)
	end
	P.stop() lg("boss end", texts())
	Lab.sfx("end")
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
