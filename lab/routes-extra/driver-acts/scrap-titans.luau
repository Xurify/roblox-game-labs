-- Is a person clearly driving? Takes the normal play view behind the Mecha standing, turning and walking, at the start,
-- half built and fully built. Each moment is frozen and shot three times: *_a as the player sees it, *_b with head,
-- shoulders and arms painted in one loud colour, *_c the same with everything else hidden. lab/driver.py counts the pixels.
return function(Lab)
	local cam = workspace.CurrentCamera
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Rig = require(client:WaitForChild("Mech"):WaitForChild("Rig"))
	local mode, rung, worn, over, tall = "", 0, 0, false, 0
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "mode" then mode = p.mode end
		if topic == "climb" then
			if p.event == "foe" then rung = p.rung end
			if p.event == "bolt" then worn += 1 end
			tall = tonumber(p.height) or tall
		elseif topic == "climbend" then over = true end
	end)
	local function within(s, fn)
		local e = os.clock() + s
		repeat task.wait(0.05) until fn() or os.clock() > e
		return fn()
	end
	local function mine()
		for _, r in Rig.All do if r.side == "own" and not r.still and r.seat and r.model.Parent then return r end end
	end
	local LOUD = Color3.fromRGB(255, 0, 255)
	local BODY = { Head = true, UpperTorso = true, LeftUpperArm = true, RightUpperArm = true }
	local was = {}
	local function hud(on)
		for _, g in Lab.gui:GetChildren() do
			if g:IsA("ScreenGui") then
				if on then g.Enabled = was[g] == true else was[g] = g.Enabled g.Enabled = false end
			end
		end
	end
	local function measure(tag)
		local r = mine()
		local body = r and r.seat.body
		if not body then Lab.log("DRIVER", tag, "no pilot") return end
		Lab.shot(tag .. "_a")
		local cf = cam.CFrame
		Rig.hold(60)
		Lab.cam(cf.Position, cf.Position + cf.LookVector * 50, cam.FieldOfView)
		local gui = {}
		for _, g in Lab.gui:GetChildren() do if g:IsA("ScreenGui") and g.Enabled then gui[g] = true g.Enabled = false end end
		local back, fake = {}, {}
		for _, p in body.all do
			local on = BODY[p.Name]
			local cloth = p:FindFirstChildOfClass("WrapLayer") ~= nil
			for _, h in body.hats do if h.part == p and h.on.Name == "Head" and not cloth then on = true end end
			if cloth then p.LocalTransparencyModifier = 1 back[p] = 0 end
			if on then
				local f = p:Clone()
				for _, d in f:GetDescendants() do if not d:IsA("DataModelMesh") then d:Destroy() end end
				if f:IsA("MeshPart") then f.TextureID = "" end
				for _, d in f:GetDescendants() do if d:IsA("SpecialMesh") then d.TextureId = "" end end
				f.Material = Enum.Material.Neon f.Color = LOUD f.LocalTransparencyModifier = 0 f.Transparency = 0
				f.Size *= 1.004 f.CastShadow = false f.CFrame = p.CFrame f.Parent = workspace
				table.insert(fake, f)
				p.LocalTransparencyModifier = 1 back[p] = 0
			end
		end
		local low, high = math.huge, -math.huge
		for _, n in { "Head", "UpperTorso" } do
			local b = body.model:FindFirstChild(n)
			for _, s in { -0.5, 0.5 } do
				if n == "UpperTorso" and s < 0 then s = 0.2 end -- the top quarter of the chest: the shoulders
				local v = cam:WorldToViewportPoint((b.CFrame * CFrame.new(0, b.Size.Y * s, 0)).Position)
				low, high = math.min(low, v.Y), math.max(high, v.Y)
			end
		end
		Lab.wait(0.7) Lab.shot(tag .. "_b")
		local hid = {}
		for _, d in r.folder:GetDescendants() do
			if d:IsA("BasePart") and back[d] == nil then hid[d] = d.LocalTransparencyModifier d.LocalTransparencyModifier = 1 end
			if d:IsA("SurfaceGui") then d.Enabled = false hid[d] = true end
		end
		Lab.wait(0.15) Lab.shot(tag .. "_c")
		for d, t in hid do if d:IsA("SurfaceGui") then d.Enabled = true else d.LocalTransparencyModifier = t end end
		for p, t in back do p.LocalTransparencyModifier = t end
		for _, f in fake do f:Destroy() end
		for g in gui do g.Enabled = true end
		Lab.log("DRIVER", tag, "m", string.format("%.1f", tall), "k", string.format("%.2f", r.k), "px", string.format("%.0f", high - low), "real", tostring(body.real), "shoulders", string.format("%.4f", high / cam.ViewportSize.Y))
		Lab.cam()
		Rig.release()
	end
	local function around(name, side, up, far, lift, fov)
		local r = mine() if not r then return end
		local k, c = r.k, r.root
		local h = c.Position + Vector3.new(0, lift * k, 0)
		hud(false)
		Lab.cam(h + (c.CFrame * CFrame.Angles(0, math.rad(side), 0)).LookVector * far * k + Vector3.new(0, up * k, 0), h, fov or 38)
		Lab.wait(0.1) Lab.shot(name) Lab.cam() hud(true)
	end
	local function moments(tag)
		Lab.wait(0.3) measure(tag .. "_stand")
		print("LAB_CMD keydown Right") Lab.wait(0.7) measure(tag .. "_turn") print("LAB_CMD keyup Right")
		print("LAB_CMD keydown Left") Lab.wait(0.75) print("LAB_CMD keyup Left")
		print("LAB_CMD keydown W") Lab.wait(0.6) measure(tag .. "_walk") print("LAB_CMD keyup W")
	end
	-- what the game itself asks of the pilot
	task.spawn(function()
		local last
		while true do
			task.wait()
			local r = mine()
			local a = r and r.seat.act
			if a ~= last then last = a if a then Lab.log("ACT", a) end end
		end
	end)
	local function moment(name, what, wait)
		local r = mine() if not r then return end
		Rig.act(r, what) task.wait(wait) Rig.hold(60) Lab.shot(name) Rig.release()
	end
	within(14, function() return Lab.find("OpenBox") end) Lab.wait(0.6) Lab.key("Return")
	within(14, function() return Lab.find("ClimbIn") end) Lab.wait(0.4) Lab.key("E")
	within(12, function() return rung >= 1 end) Lab.wait(0.6)
	moment("act_fist", "fist", 0.35) Lab.wait(1.5) moment("act_lever", "lever", 0.24) Lab.wait(1.2) moment("act_cheer", "cheer", 0.35) Lab.wait(2) moment("act_duck", "duck", 0.25)
	remotes.Tester:FireServer("climb", "next") Lab.wait(0.7)
	within(6, function() Lab.key("E") Lab.wait(0.2) return worn > 0 end) Lab.wait(2) Lab.shot("doll")
	remotes.Tester:FireServer("climb", "lose")
	for i = 1, 6 do Lab.wait(0.3) Lab.shot("out" .. i) end
	within(6, function() return over end) Lab.shot("end_face") Lab.wait(2) Lab.shot("end")
	Lab.finish()
end
