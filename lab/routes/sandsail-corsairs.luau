local function _drv()
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local T = RS:WaitForChild("Remotes", 20) and RS:FindFirstChild("Tester", true)
	local Fx = RS:FindFirstChild("Fx", true)
	local got
	Fx.OnClientEvent:Connect(function(k, d)
		if k == "haul" then got = d
			Lab.log(string.format("SERVER haul %s value=%s lying=%s left=%s best=%s mark=%s next=%s %s", d.outcome, tostring(d.value), tostring(d.lying), tostring(d.leftValue), tostring(d.result.best), tostring(d.result.mark), d.next.kind, tostring(d.next.value)))
		elseif k == "rival" or k == "reclaim" then
			Lab.log("SERVER " .. k .. " " .. tostring(d.name or d.value) .. " " .. tostring(d.them) .. ":" .. tostring(d.you)) end
	end)
	local function texts(name)
		local out = {}
		for _, o in Lab.gui:GetDescendants() do if o.Name == name and o:IsA("TextLabel") then table.insert(out, o.Text) end end
		return table.concat(out, "|")
	end
	local function sailing() local s = Lab.gui:FindFirstChild("Beacon", true) return s ~= nil and Lab.shown(s) end
	local function untilTrue(f, max) local t = Lab.time() while not f() and Lab.time() - t < max do Lab.wait(0.1) end return Lab.time() - t, f() end
	while not Lab.find("SET SAIL") do Lab.wait(0.2) end
	Lab.log("title ready at " .. Lab.time())
	Lab.wait(0.8) Lab.shot("t1") Lab.wait(0.4) Lab.shot("t2")
	Lab.audit("title")
	Lab.key("F") local t0 = Lab.time()
	Lab.wait(1.8) Lab.shot("n00") Lab.log("sailing " .. tostring(sailing()))
	Lab.wait(5) Lab.shot("n01") Lab.audit("spawn")
	local cam = workspace.CurrentCamera
	Lab.keyDown("W")
	local keyTurn = { "", "D", "", "A", "" }
	for i = 1, 16 do
		local k = keyTurn[(i % 5) + 1]
		if k ~= "" then Lab.key(k, 0.5) end
		for _ = 1, 3 do Lab.key("F", 0.05) Lab.wait(1) end
		if i % 2 == 0 then Lab.shot(string.format("n%02d", i)) end
	end
	Lab.keyUp("W")
	do local out = {} for _, m in workspace:GetDescendants() do if m:IsA("Model") and m:GetAttribute("Team") == "raider" then table.insert(out, m.Name) end end Lab.log("raiders", table.concat(out, ",")) end
	T:FireServer("signalTower") Lab.wait(1.6) Lab.shot("o1") Lab.audit("offer")
	Lab.key("One")
	Lab.log("offer to page " .. untilTrue(function() return Lab.gui:FindFirstChild("HaulPage", true) ~= nil end, 15))
	Lab.wait(1) Lab.shot("h1") Lab.wait(2.2) Lab.shot("h2") Lab.audit("haul")
	Lab.log("SCREEN number " .. texts("HaulNumber") .. " / " .. texts("HaulMark"))
	Lab.key("F") local a = Lab.time()
	Lab.log("sail again after " .. untilTrue(sailing, 10))
	Lab.wait(3) T:FireServer("sunkBy")
	untilTrue(function() return Lab.gui:FindFirstChild("HaulPage", true) ~= nil end, 15)
	Lab.wait(3) Lab.shot("w1") Lab.audit("wreck")
	Lab.log("SCREEN number " .. texts("HaulNumber") .. " / " .. texts("HaulMark") .. " / " .. texts("Truth"))
	Lab.key("F") Lab.log("sail back after " .. untilTrue(sailing, 10))
	Lab.wait(3) Lab.shot("b1")
	local took = false
	Fx.OnClientEvent:Connect(function(k) if k == "reclaim" then took = true end end)
	for i = 1, 12 do
		Lab.wait(4) Lab.shot(string.format("b_%02d", i))
		if i > 2 then Lab.key("F") end
		Lab.key("E")
		if took then Lab.wait(0.6) Lab.shot("r1") Lab.log("reclaimed") break end
	end
	Lab.wait(2)
	T:FireServer("lastSeconds") Lab.wait(5) Lab.shot("l1") Lab.wait(3.5) Lab.shot("l2")
	untilTrue(function() return Lab.gui:FindFirstChild("HomePage", true) ~= nil end, 12) Lab.wait(0.4) Lab.shot("l3")
	untilTrue(function() return Lab.gui:FindFirstChild("HaulPage", true) ~= nil end, 15)
	Lab.wait(3) Lab.shot("l4")
	Lab.log("SCREEN number " .. texts("HaulNumber") .. " / " .. texts("HaulMark"))
	local ok, a, b = pcall(function() return require(Lab.player.PlayerScripts.Client.Kit.Sfx).report() end)
	local function s(x) if typeof(x) ~= "table" then return tostring(x) end local o = {} for k, v in x do table.insert(o, if typeof(k) == "number" then tostring(v) else tostring(k) .. "=" .. tostring(v)) end return table.concat(o, " ") end
	Lab.log("SOUND A: " .. s(a)) Lab.log("SOUND B: " .. s(b))
	Lab.finish()
end

end
return function(Lab)
	local rs = game:GetService("RunService")
	local shotAt = -99
	local rawShot = Lab.shot
	Lab.shot = function(name) shotAt = os.clock() print("SHOTAT", string.format("%.1f", Lab.time()), name) rawShot(name) shotAt = os.clock() end
	local n, worst, t0, last, wt = 0, 0, os.clock(), os.clock(), 0
	rs.RenderStepped:Connect(function()
		local now = os.clock()
		if now - last > worst then worst = now - last wt = Lab.time() end
		if now - last > 0.12 then print("STALL", string.format("%.0fms at %.1f, %.1fs after last shot, place %s", (now - last) * 1000, Lab.time(), now - shotAt, tostring(Lab.player:GetAttribute("Mode")))) end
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
