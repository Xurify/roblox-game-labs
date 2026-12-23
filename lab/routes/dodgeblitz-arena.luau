local function _drv()
return function(Lab)
	local C0 = Lab.player.PlayerScripts.Client
	local T = require(C0.World)
	local Fx = require(C0.Fx)
	local R = require(C0.Results)
	local V = require(C0.Versus)
	local Cam = require(C0.Cam)
	while not T.ready do task.wait(0.1) end
	Lab.wait(1.5)
	Lab.shot("t0") Lab.texts("title")
	Lab.key("Space", 0.05)
	local t0 = os.clock()
	local function t() return math.floor((os.clock() - t0) * 10) / 10 end
	local cb = Fx.callout
	Fx.callout = function(a, b, c, d) Lab.log("say", a, c, t()) return cb(a, b, c, d) end
	local server = nil
	local rounds, pressedAt = 0, nil
	game:GetService("ReplicatedStorage").Remotes.Hud.OnClientEvent:Connect(function(kind, d)
		if kind == "results" then server = d end
	end)
	local maxRally = 0
	local BA = require(C0.BallArt)
	local cnt = BA.count
	BA.count = function(b, n) maxRally = math.max(maxRally, n) if n >= 3 then Lab.log("rally", n, t()) task.delay(0.12, Lab.shot, "rally" .. n) end return cnt(b, n) end
	task.spawn(function()
		local i = 0
		while true do task.wait(9) i += 1 if not R.open then Lab.shot(string.format("t%02d", i)) if i == 2 then Lab.texts("play") Lab.audit("play") end end end
	end)
	local throws, catches = 0, 0
	local cam = workspace.CurrentCamera
	local stop = Lab.long or 200
	local handled = false
	while os.clock() - t0 < stop and rounds < 3 do
		local c = Lab.player.Character
		local h = c and c:GetAttribute("Holding") or ""
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if R.open then
			if not handled then
				handled = true
				rounds += 1
				Lab.wait(2.4)
				local l = server.loop
				local mine, other = 0, 0
				Lab.log("SERVER", rounds, "won", server.won, "drawn", server.drawn, "kos", server.kos, "catches", server.catches, "run", server.run.now, server.run.best, "rally", server.rally.n, server.rally.best, "truth", l.truth.kind, l.truth.name, l.truth.n, "back", l.truth.back, "feud", l.feud and (l.feud.me .. "-" .. l.feud.them), "next", l.next.kind)
				for k, n in server.scores do Lab.log("SERVER score", k, n) end
				Lab.log("SCREEN", R.said.headline, R.said.score, "|", R.said.truth, "|", R.said.number, "|", R.said.button)
				Lab.log("mine", Fx.stats.kos, Fx.stats.catches, "maxRally", maxRally)
				Lab.shot("res" .. rounds)
				Lab.wait(0.3)
				pressedAt = os.clock()
				Lab.key("Space", 0.05)
			end
			task.wait(0.05)
		elseif pressedAt then
			if V.open and handled then Lab.wait(1.3) Lab.shot("vs" .. rounds) handled = false end
			if c:GetAttribute("InMatch") and Cam.owner == "play" and not V.open and h ~= "" then
				Lab.log("PLAYING AGAIN after", math.floor((os.clock() - pressedAt) * 100) / 100)
				pressedAt = nil handled = false
			end
			task.wait(0.03)
		elseif h ~= "" then
			Lab.clickAt(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2, 0.4)
			throws += 1
			if throws == 1 then Lab.log("first throw", t()) end
		else
			if Fx.incomingId then
				local w = Fx.incomingAt - workspace:GetServerTimeNow()
				if w < 0.35 then task.wait(math.max(0, w - 0.06)) Lab.key("F", 0.05) task.wait(0.2) end
			elseif root then
				local best, bd = nil, 1e9
				for _, b in workspace:GetDescendants() do
					if b:IsA("BasePart") and b:GetAttribute("BallId") and b:GetAttribute("State") == "loose" then
						local d = (b.Position - root.Position).Magnitude
						if d < bd then best, bd = b, d end
					end
				end
				if best then
					local v = cam.CFrame:VectorToObjectSpace(best.Position - root.Position)
					local k = if math.abs(v.X) > math.abs(v.Z) then (if v.X > 0 then "D" else "A") else (if v.Z > 0 then "S" else "W")
					Lab.key(k, 0.25)
				end
			end
			task.wait(0.03)
		end
	end
	Lab.log("throws", throws, "fps", Lab.fps(2))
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
