local function _drv()
-- plays the first three minutes with real keys and clicks
return function(Lab)
	local P = Lab.player
	local RS = game:GetService("ReplicatedStorage")
	local sync = RS:WaitForChild("Remotes", 10):WaitForChild("Sync", 10)
	local kills, wood, hits = 0, 0, 0
	local combat = {}
	local t0, resAt
	local function T() return string.format("%.1f", os.clock() - (t0 or os.clock())) end
	sync.OnClientEvent:Connect(function(kind, d)
		if kind == "hud" then
			if (d.kills or 0) > kills then Lab.log("KO " .. d.kills .. " at " .. T()) task.delay(0.12, function() Lab.shot("ko" .. d.kills) end) end
			kills = d.kills or 0 combat = d
		elseif kind == "hit" and not d.taken then hits += 1 if hits == 1 then Lab.log("first hit " .. T()) Lab.shot("hit1") end
		elseif kind == "lootPop" then Lab.log("loot " .. tostring(d.text) .. " " .. T()) if wood == 0 then wood = 1 task.delay(0.1, function() Lab.shot("loot1") end) end
		elseif kind == "directorEvent" then Lab.log("event " .. tostring(d.id or d.event or d.name) .. " " .. T())
		elseif kind == "results" then
			resAt = os.clock()
			local H = game:GetService("HttpService")
			Lab.log("RESULTS " .. T() .. " " .. H:JSONEncode({ place = d.placement, kills = d.kills, exit = d.exit, marks = d.marks, rival = d.rival, pay = d.payout }))
		elseif kind == "crate" or kind == "levelUp" then Lab.log(kind .. " " .. T()) end
	end)
	for _ = 1, 100 do if P:GetAttribute("SetReady") then break end Lab.wait(0.2) end
	Lab.wait(1.9) Lab.shot("title")
	Lab.audit("title")
	for try = 1, 4 do Lab.log("GOCLICK try", try, "found", Lab.find("GoOnAir") ~= nil) Lab.click("GoOnAir") local c0 = os.clock() for _ = 1, 40 do if P:GetAttribute("Playing") then break end Lab.wait(0.1) end Lab.log("GOCLICK result", try, tostring(P:GetAttribute("Playing")), os.clock() - c0) if P:GetAttribute("Playing") then break end Lab.shot("miss" .. try) end
	t0 = os.clock()
	Lab.wait(1.2) Lab.shot("spawn")
	for _ = 1, 400 do if P:GetAttribute("InMatch") then break end Lab.wait(0.1) end
	Lab.log("inmatch " .. T())
	task.spawn(function() Lab.wait(1.2) Lab.shot("onair") Lab.wait(1.8) Lab.shot("arena") end)
	local down = {}
	local function keys(want)
		for _, k in { "W", "A", "S", "D" } do
			if want[k] and not down[k] then Lab.keyDown(k) down[k] = true
			elseif down[k] and not want[k] then Lab.keyUp(k) down[k] = nil end
		end
	end
	local function target()
		local ch = P.Character
		local me = ch and ch:FindFirstChild("HumanoidRootPart")
		local f = workspace:FindFirstChild("MatchRuntime")
		if not me or not f then return nil end
		local best, bd, isChest = nil, 1e9, false
		for _, x in f:GetChildren() do
			if x:IsA("Model") and x:GetAttribute("ContestantId") and not x.Name:find("Co%-Star") then
				local r = x:FindFirstChild("HumanoidRootPart")
				local d = r and (r.Position - me.Position).Magnitude or 1e9
				if x.Name ~= "Stagehand" and d > 14 and (kills == 0 or not combat.hasBow) then d += 70 end
				if d < bd then best, bd, isChest = r, d, false end
			elseif x.Name == "LootChest" and x:GetAttribute("Open") ~= true then
				local d = (x.Position - me.Position).Magnitude + (hits == 0 and 60 or 0)
				if d < bd and not combat.hasBow then best, bd, isChest = x, d, true end
			end
		end
		return me, best, isChest
	end
	local start, lastShot, n, made, votes = os.clock(), os.clock() + 4, 0, false, 0
	local lastClick, stuck, lastPos = 0, 0, nil
	while os.clock() - start < 150 and P:GetAttribute("InMatch") do
		local me, goal, isChest = target()
		if me and goal then
			local d = goal.Position - me.Position
			local dist = Vector3.new(d.X, 0, d.Z).Magnitude
			-- turn the lens with the arrow keys as a player would with the mouse
			local cam = workspace.CurrentCamera
			local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
			look = Vector3.new(look.X, 0, look.Z).Unit
			local u = Vector3.new(d.X, 0, d.Z).Unit
			local f, r = u:Dot(look), u:Dot(right)
			if r > 0.25 or f < 0 then Lab.keyDown("Right") Lab.wait(0.05) Lab.keyUp("Right") elseif r < -0.25 then Lab.keyDown("Left") Lab.wait(0.05) Lab.keyUp("Left") end
			local want = {}
			if dist > (isChest and 1 or 6) then
				if f > 0.35 then want.W = true elseif f < -0.35 then want.S = true end
				if r > 0.35 then want.D = true elseif r < -0.35 then want.A = true end
			end
			keys(want)
			if lastPos and dist > 7 and (me.Position - lastPos).Magnitude < 0.3 then stuck += 1 if stuck > 8 then Lab.key("Space", 0.1) stuck = 0 end end
			lastPos = me.Position
			if not isChest and dist < 9 and os.clock() - lastClick > 0.8 then lastClick = os.clock() Lab.clickAt(800, 420) end
		end
		if not made and (combat.wood or 0) >= 3 then made = true Lab.key("2") Lab.wait(0.5) Lab.log("made bow " .. tostring(combat.hasBow) .. " " .. T()) Lab.shot("made") end
		if os.clock() - lastShot > 11 then lastShot = os.clock() n += 1 Lab.shot("s" .. n) Lab.log("s" .. n .. " " .. T() .. " hp " .. tostring(combat.hp) .. " k " .. kills) end
		Lab.wait(0.1)
	end
	keys({})
	Lab.log("out " .. T() .. " kills " .. kills .. " elim " .. tostring(P:GetAttribute("Eliminated")))
	local outAt = os.clock()
	Lab.wait(3.4) Lab.shot("aud1") Lab.key("2") Lab.wait(1) Lab.shot("aud2")
	while not resAt and os.clock() - outAt < 120 do Lab.wait(0.1) end
	local function words(tag)
		local g = Lab.gui:FindFirstChild("Results") local out = {}
		if g then for _, x in g:GetDescendants() do if x:IsA("TextLabel") and x.Text ~= "" and x.Visible then out[x.Text] = true end end end
		local l = {} for w in out do table.insert(l, w) end table.sort(l) Lab.log(tag .. " " .. table.concat(l, " | "))
	end
	Lab.wait(1.6) Lab.shot("r1") Lab.wait(2) Lab.shot("r2") Lab.wait(1.6) Lab.shot("r3") words("SCREEN")
	Lab.wait(2) Lab.shot("r4") words("SCREEN2")
	local press = os.clock()
	Lab.log("roll pressed " .. string.format("%.1f", press - resAt) .. " s after results")
	Lab.click("RollIt")
	Lab.wait(0.7) Lab.shot("t0") Lab.wait(0.9) Lab.shot("t1") Lab.wait(1.6) Lab.shot("t2") Lab.wait(1) Lab.shot("t3")
	local seen = false
	for _ = 1, 300 do if P:GetAttribute("InMatch") and not P:GetAttribute("Eliminated") then seen = true break end Lab.wait(0.05) end
	Lab.log("playing again " .. tostring(seen) .. " " .. string.format("%.1f", os.clock() - press) .. " s after the press")
	Lab.wait(1.5) Lab.shot("n1") Lab.wait(2.5) Lab.shot("n2") Lab.wait(3) Lab.shot("n3")
	Lab.fps(2)
	do local ok, Sfx = pcall(require, P.PlayerScripts.Client.Kit.Sfx) if ok then local a, b = Sfx.report() Lab.log("PLAYED " .. a) Lab.log("SILENT " .. b) end end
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
