-- Can a LocalScript load an avatar, and what is it made of? Prints joints, parts and times. Not a play test.
return function(Lab)
	local Players = game:GetService("Players")
	Lab.log("ME", Lab.player.UserId, Lab.player.Name)
	local function try(tag, fn)
		local t = os.clock()
		local ok, r = pcall(fn)
		Lab.log("TRY", tag, ok, ok and typeof(r) or tostring(r), string.format("%.2f s", os.clock() - t))
		return ok and r or nil
	end
	local function dump(tag, m)
		if not m then return end
		m.Parent = workspace
		local joints, n = {}, 0
		for _, d in m:GetDescendants() do
			if d:IsA("JointInstance") or d:IsA("Constraint") then joints[d.ClassName] = (joints[d.ClassName] or 0) + 1 end
			if d:IsA("BasePart") then n += 1 end
		end
		local o = {}
		for k, v in joints do table.insert(o, k .. "=" .. v) end
		local hum = m:FindFirstChildOfClass("Humanoid")
		Lab.log("MODEL", tag, "parts", n, table.concat(o, " "), "rig", hum and hum.RigType, "size", m:GetExtentsSize())
		for _, name in { "Head", "UpperTorso", "LowerTorso", "RightUpperArm", "RightLowerArm", "RightHand", "RightUpperLeg", "HumanoidRootPart" } do
			local p = m:FindFirstChild(name)
			local j = p and p:FindFirstChildWhichIsA("Motor6D")
			if p then Lab.log(" ", name, p.ClassName, p.Size, j and j.Name or "-", j and j.C0 or "", j and j.C1 or "") end
		end
		for _, c in m:GetChildren() do if not c:IsA("BasePart") then Lab.log("   child", c.ClassName, c.Name) end end
		m:Destroy()
	end
	for _, id in { Lab.player.UserId, 1, 156 } do
		local d = try("GetHumanoidDescriptionFromUserIdAsync " .. id, function() return Players:GetHumanoidDescriptionFromUserIdAsync(id) end)
		if d then
			dump("description " .. id, try("CreateHumanoidModelFromDescriptionAsync " .. id, function() return Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15) end))
		end
	end
	dump("user 1", try("CreateHumanoidModelFromUserIdAsync 1", function() return Players:CreateHumanoidModelFromUserIdAsync(1) end))
	Lab.finish()
end
