local function _drv()
return function(Lab)
	local pg = Lab.player:WaitForChild("PlayerGui")
	while pg:FindFirstChild("Cover") and not pg.Cover:GetAttribute("Taken") do Lab.wait(0.1) end
	local C = Lab.player.PlayerScripts:WaitForChild("Client")
	local ok, State = pcall(require, C.State)
	local ok2, View = pcall(require, C.View.Camera)
	local ok3, Scene = pcall(require, C.World.Scene)
	local ok4, Cast = pcall(require, C.Actors.Cast)
	Lab.log("req", tostring(ok), tostring(ok2), tostring(State and State.place), tostring(State and State.profile ~= nil))
	Lab.wait(1) Lab.shot("00-title") Lab.audit("title") Lab.key("Space",0.1) Lab.wait(3.2) Lab.shot("00-yard") Lab.audit("yard")
	local t0 = os.clock()
	local function T() return string.format("%.1f", os.clock()-t0) end
	State.on("announce", function(m) Lab.log(T(), "ANN", m.text) end)
	State.on("toast", function(m) Lab.log(T(), "TOAST", m.text) end)
	for _, k in {"hitmark","firstBlood","wildSpawn","contact","downed","revived","evolveStart","evolved","harpoon","wildKill","ate","trail","monsterDead","out","respawn","stealth"} do
		local last = 0
		State.on(if k=="hitmark" then k else "fx:"..k, function(m) if k~="hitmark" or os.clock()-last>4 then last=os.clock() Lab.log(T(), "FX", k, type(m)=="table" and tostring(m.text or m.value or "") or tostring(m)) end end)
	end
	State.send("tester",{cmd="triggerEvent", event="BloodMoon"}) Lab.wait(1.5)
	Lab.key("H",0.1)
	while State.place ~= "hunt" do Lab.wait(0.1) end
	Lab.log(T(), "in hunt") 
	local lastResults = nil
	local shots = 0
	local function snap(n) shots += 1 Lab.log(T(), "SHOT", n) Lab.shot(string.format("%02d-%s", shots, n)) end
	task.spawn(function() for _, at in {5,16,30,45,60,75,90,105,120,135,150} do while os.clock()-t0 < at do Lab.wait(0.1) end snap("t"..at) end end)
	local got = {}
	local function on(kind, wait, name) State.on("fx:"..kind, function() if got[name] then return end got[name]=true task.delay(wait, function() snap(name) end) end) end
	on("harpoon",0.35,"harpoon") on("evolveStart",3.2,"cocoon") on("evolved",0.45,"burst") on("evolved",1.5,"burst2") on("evolved",2.2,"burst3") on("evolved",6,"after") on("monsterDead",0.8,"dead") on("downed",1.5,"downed") on("orbitalCall",1.6,"orbital")
	State.on("results", function(m) lastResults = m end)
	State.on("results", function() task.delay(1.2,function() snap("results1") end) task.delay(5,function() snap("results2") end) end)
	
	local stuckAt, stuckT = Cast.feet, os.clock()
	local function target()
		local s = State.snap if not s then return end
		local me = State.mine() if not me then return end
		local best, bd, kind = nil, 1e9, nil
		for _, m in s.monsters do if m.hp > 0 and not m.burrowed then local d = math.sqrt((m.x-me.x)^2+(m.z-me.z)^2) if d < 160 and m.seenAgo < 3 then best, bd, kind = m, d, "m" end end end
		if not best then for i = 1, #s.wild, 5 do local x,z,al = s.wild[i+2], s.wild[i+3], s.wild[i+4] if al == 1 then local d = math.sqrt((x-me.x)^2+(z-me.z)^2) if d < bd then best, bd, kind = {x=x,z=z}, d, "w" end end end end
		if kind ~= "m" then for _, m in s.monsters do if m.intelX and bd > 40 then best={x=m.intelX,z=m.intelZ} bd=math.sqrt((m.intelX-me.x)^2+(m.intelZ-me.z)^2) kind="i" end end end
		return best, bd, kind, me
	end
	task.spawn(function()
		local close, bl = 0, 0
		local rp = RaycastParams.new()
		while true do Lab.wait(0.2)
			if State.place == "hunt" and Cast.feet then
				local c = workspace.CurrentCamera.CFrame.Position
				local head = Cast.feet + Vector3.new(0, 4, 0)
				local d = (c - head).Magnitude
				if d < 4.5 then close += 1 if close == 3 or close % 25 == 0 then Lab.log(T(), "CAMCLOSE", string.format("%.1f", d), close * 0.2) snap("camclose") end else close = 0 end
				local h = workspace:Raycast(c, (head - c) * 0.85, rp)
				if h and d > 4.5 then bl += 1 if bl == 5 then Lab.log(T(), "CAMHIDDEN", h.Instance:GetFullName(), string.format("%.1f", d)) snap("camhidden") end else bl = 0 end
			end
		end
	end)
	local w, fire, lastlog = false, false, 0
	while os.clock()-t0 < 170 and State.place == "hunt" do
		if w and os.clock()-stuckT > 1.2 then if (Cast.feet-stuckAt).Magnitude < 6 then Lab.key("Space",0.7) Lab.key("D",0.5) end stuckAt, stuckT = Cast.feet, os.clock() end
		local t, d, kind, me = target()
		if t and me and me.state == "up" then
			local p = Scene.at(t.x, t.z, 3) p = typeof(p)=="CFrame" and p.Position or p
			local cam = workspace.CurrentCamera.CFrame.Position
			local dir = (p - cam)
			View.face(math.atan2(-dir.X, -dir.Z), math.atan2(dir.Y, math.sqrt(dir.X^2+dir.Z^2)))
			local wantW = d > 28
			if wantW ~= w then w = wantW if w then Lab.keyDown("W") else Lab.keyUp("W") end end
			local wantF = d < 75 and kind ~= "i"
			if kind == "m" and d < 70 and State.cooldown("Harpoon") <= 0 and State.cooldown("harpoon") <= 0 then Lab.log(T(),"try harpoon") game.ReplicatedStorage.Remotes.Action:FireServer({action="ability",name="Harpoon",target=t.id}) Lab.wait(0.5) end
			if wantF ~= fire then fire = wantF require(C.Input).trigger(fire) end
			if os.clock()-lastlog > 8 then lastlog=os.clock() Lab.log(T(), "near", kind, math.floor(d), "hp", math.floor(me.hp), "fuel", math.floor(State.fuel)) end
		elseif me and os.clock()-lastlog > 8 then lastlog=os.clock() Lab.log(T(), "state", me.state, "target", tostring(t)) end
		Lab.wait(0.12)
	end
	if State.place == "hunt" then Lab.log(T(), "FORCED WIN by tester") State.send("tester",{cmd="beastFalls"}) end
	Lab.log(T(), "left", State.place) if w then Lab.keyUp("W") end require(C.Input).trigger(false)
	local tr = os.clock()
	Lab.wait(5.6) Lab.audit("results")
	local r = lastResults
	if r then local q = r.quarry local z = "" for k, v in q.scars do z ..= k.."="..v.." " end
	Lab.log("RES won", tostring(r.won), "name", q.name, "|", q.truth, "|", q.detail, "|", q.number, q.label, "|", q.next, "| best", tostring(q.best), "worst", tostring(q.worst), z, "again", tostring(r.again), "bones", r.bones) end
	Lab.key("H", 0.1)
	local tp = os.clock()
	while State.place ~= "hunt" and os.clock()-tp < 8 do Lab.wait(0.05) end
	Lab.log(T(), "again after press", string.format("%.1f", os.clock()-tp), State.place)
	Lab.wait(3.5) snap("again")
	if State.snap then local m = State.snap.monsters[1] Lab.log("again beast", tostring(m.name), tostring(m.worst), m.scars and "scars" or "none") end
	Lab.wait(12) snap("again2")
	do local a,b=require(C.Kit.Sfx).report() Lab.log('PLAYED', tostring(a)) Lab.log('NEVER', tostring(b)) end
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
