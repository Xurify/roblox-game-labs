-- Do shots leave from where the gun is drawn, and land where you point? In the test area, for every gun at every size.
-- For each shot, in studs: "start" = drawn muzzle to the start of the drawn shot, "server" = drawn muzzle to where the
-- server fires from, "line" = how far the drawn muzzle lies beside the line that does the damage, "barrel" = degrees
-- between the drawn barrel and the shot, "cross" = degrees between the crosshair and the hit. lab/guns.py sums it up.
return function(Lab)
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Rig = require(client:WaitForChild("Mech"):WaitForChild("Rig"))
	local Drive = require(client:WaitForChild("CameraDrive"))
	local cam = workspace.CurrentCamera
	-- where the holes are in the sculpts, read off Mecha.luau and Foes.luau on purpose and not from the game's own table
	local up = 0.62
	local TIP = {
		blaster = { Vector3.new(0.36, 1.1, -3.3), Vector3.new(-0.36, 1.1, -3.3) },
		twin = { Vector3.new(0.56, 0.05, -4.52), Vector3.new(-0.56, 0.05, -4.52) },
		rail = { Vector3.new(0, 0, -5.8) }, railKing = { Vector3.new(0, 0, -5.62) }, arc = { Vector3.new(0, 0, -4.7) },
		mortar = { Vector3.new(0, 0.1 + 2.75 * math.sin(up), 0.35 - 2.75 * math.cos(up)) },
	}
	local mode, test, height = "", false, 0
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "mode" then mode, test = p.mode, p.test == true end
		if topic == "proving" then height = p.height or height end
	end)
	local function within(s, fn) local e = os.clock() + s repeat task.wait(0.05) until fn() or os.clock() > e return fn() end
	local function own() for _, r in Rig.All do if r.side == "own" and not r.still and r.model.Parent then return r end end end
	local function drawn(rig, key)
		for _, s in rig.shells do
			local name = string.gsub(s.piece.name, "L$", "")
			if not s.free and TIP[name] and s.part:GetAttribute("Key") == key then
				local mid = s.mesh:GetAttribute("Offset") or s.offset1.Position / s.piece.scale
				local scale = s.piece.scale * s.mesh.Size.X / s.size1.X
				local out = {}
				for _, t in TIP[name] do table.insert(out, (s.mesh.CFrame * CFrame.new((t - mid) * scale)).Position) end
				return name, out, s.mesh.CFrame.LookVector, s.piece.group, scale
			end
		end
	end
	local on = false
	remotes:WaitForChild("Fx", 5).OnClientEvent:Connect(function(batch)
		local rig = own()
		if not on or not rig then return end
		for _, i in batch do
			local origin, hit, id, key = i[2], i[3], i[6], i[7]
			if i[1] == "lob" then id, key = i[5], i[6] elseif i[1] == "zap" then id, key = i[4], i[5] elseif i[1] ~= "tr" then continue end
			if id ~= rig.id then continue end
			local name, tips, look, group = drawn(rig, key)
			if not name then Lab.log("GUN hidden", height) continue end
			local start = Rig.muzzle(id, key, 0.42)
			local a, b, line = math.huge, math.huge, math.huge
			local way = (hit - origin).Unit
			for _, t in tips do
				a, b = math.min(a, (start - t).Magnitude), math.min(b, (origin - t).Magnitude)
				line = math.min(line, ((t - origin) - way * (t - origin):Dot(way)).Magnitude)
			end
			local s = Drive.aimScreen()
			local ray = cam:ViewportPointToRay(s.X, s.Y)
			local cross = math.deg(ray.Direction.Unit:Angle((hit - ray.Origin).Unit))
			local barrel = math.deg(look:Angle((hit - tips[1]).Unit))
			Lab.log("GUN", string.format("%.1f", height), group, name, string.format("start %.2f server %.2f line %.2f barrel %.1f cross %.2f far %.0f", a, b, line, barrel, cross, (hit - origin).Magnitude))
		end
	end)
	local e = os.clock() + 14
	repeat task.wait(0.05) until Lab.find("OpenBox") or os.clock() > e
	Lab.wait(0.6) Lab.key("Return")
	within(14, function() return Lab.find("ClimbIn") end) Lab.wait(1)
	local function volley(tag, keys)
		for _, k in keys do Lab.key(k) Lab.wait(0.9) end
		Lab.wait(0.4) on = true
		print("LAB_CMD keydown F") Lab.wait(2.4) Lab.shot("gun_" .. tag) Lab.wait(0.2) print("LAB_CMD keyup F")
		on = false Lab.log("GUNS", tag, height)
	end
	local function visit() Lab.key("T") within(9, function() return mode == "climb" and test and own() end) Lab.wait(2.4) end
	visit()
	volley("start", {}) volley("rail", { "One" }) volley("arc", { "One", "Two" }) volley("mortar", { "Two", "Three" })
	volley("twin", { "Three", "Four" }) volley("cannon", { "Four", "Five" })
	volley("mid", { "Two" }) volley("all", { "Six" })
	for i, n in { "front", "side" } do
		local r = own()
		local dir = i == 1 and r.look or r.look:Cross(Vector3.yAxis)
		Lab.cam(r.pos + (dir * 1.0 + r.look * 0.3).Unit * 38 + Vector3.new(0, 4, 0), r.pos + Vector3.new(0, -1, 0), 44) Lab.wait(0.3) Lab.shot("tall_" .. n)
	end
	Lab.cam() Lab.wait(0.4) Lab.finish()
end
