local function _drv()
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local me = game:GetService("Players").LocalPlayer
	local remotes = RS:WaitForChild("Remotes", 10)
	local notify = remotes and remotes:WaitForChild("Notify", 10)
	local last = Lab.time()
	if notify then
		notify.OnClientEvent:Connect(function(p)
			if p.kind == "announce" then return end
			Lab.log("NOTE", string.format("%.1f +%.1f", Lab.time(), Lab.time() - last), p.kind, p.text, p.steps and table.concat(p.steps, ">") or "")
			last = Lab.time()
		end)
	end
	local cam = workspace.CurrentCamera
	local function root() return Lab.root() end
	local function aim(at)
		local c = cam.CFrame.Position
		local r = root()
		if not r then return end
		local d = (at - r.Position) * Vector3.new(1, 0, 1)
		cam.CFrame = CFrame.lookAt(c, c + d.Unit * 50 + Vector3.new(0, -16, 0))
	end
	do
		local pg = me:WaitForChild("PlayerGui")
		local z = Lab.time()
		while not pg:FindFirstChild("Title") and Lab.time() - z < 25 do Lab.wait(0.1) end
		local n = 0
		while pg:FindFirstChild("Title") and Lab.time() - z < 60 do
			if cam.CameraType == Enum.CameraType.Scriptable and n < 6 then n += 1 Lab.shot("t" .. n) end
			if n > 0 and cam.CameraType == Enum.CameraType.Custom then break end
			Lab.wait(0.15)
		end
	end
	Lab.log("control at", Lab.time())
	Lab.shot("a-land")
	local urn = Vector3.new(14, 0, -14)
	local t0 = os.clock()
	Lab.keyDown("W")
	repeat
		aim(urn)
		Lab.wait(0.05)
		local r = root()
	until (r and ((urn - r.Position) * Vector3.new(1, 0, 1)).Magnitude < 19) or os.clock() - t0 > 12
	Lab.keyUp("W")
	aim(urn)
	Lab.log("at urn", Lab.time())
	Lab.wait(0.25)
	Lab.shot("b-urn")
	aim(urn)
	Lab.key("One", 0.05)
	for i = 1, 9 do
		Lab.wait(0.03)
		Lab.shot("c-chain" .. i)
	end
	Lab.wait(2.5)
	Lab.shot("d-after")
	local function nearest()
		local r = root()
		local best, bd = nil, 1e9
		if not r then return nil, 1e9 end
		for _, m in workspace:GetDescendants() do
			if m:IsA("Model") and m:GetAttribute("HP") and m ~= me.Character and (m:GetAttribute("HP") or 0) > 0 then
				local p = m:GetPivot().Position
				local d = (p - r.Position).Magnitude
				if d < bd and d > 0.5 and p.Y > -5 then best, bd = p, d end
			end
		end
		return best, bd
	end
	local shots, nextShot = 0, Lab.time() + 4
	local el = 1
	local walking = false
	local nextCast = 0
	local stop = Lab.time() + 45
	while Lab.time() < stop do
		local p, d = nearest()
		if p then
			aim(p)
			local want = d > 13
			if want ~= walking then
				walking = want
				if want then Lab.keyDown("W") else Lab.keyUp("W") end
			end
			if d < 22 and os.clock() > nextCast then
				Lab.key(el == 1 and "Two" or "One", 0.04)
				el = 1 - el
				nextCast = os.clock() + 0.75
				if el == 1 and shots < 14 and Lab.time() > nextShot then
					shots += 1
					Lab.wait(0.12)
					Lab.shot("e-fight" .. shots)
					nextShot = Lab.time() + 5
				end
			end
		end
		Lab.wait(0.05)
	end
	if walking then Lab.keyUp("W") end
	Lab.log("fps", Lab.fps(1.5))
	local shrine = Vector3.new(-60, 0, -8)
	Lab.keyDown("W")
	local t1 = os.clock()
	repeat
		aim(shrine) Lab.wait(0.05)
		local r = root()
	until (r and ((shrine - r.Position) * Vector3.new(1, 0, 1)).Magnitude < 6) or os.clock() - t1 > 14
	Lab.keyUp("W")
	for i = 1, 3 do Lab.wait(0.8) Lab.shot("g-bank" .. i) end
	Lab.audit("hud")
	Lab.shot("f-end")
	do
		local SP = game:GetService("Players").LocalPlayer:WaitForChild("PlayerScripts")
		local m = SP:FindFirstChild("Sfx", true)
		if m then
			local a, b = require(m).report()
			Lab.log("SFXA", if type(a) == "table" then table.concat(a, " ") else tostring(a))
			Lab.log("SFXB", if type(b) == "table" then table.concat(b, " ") else tostring(b))
		else Lab.log("no sfx") end
	end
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
