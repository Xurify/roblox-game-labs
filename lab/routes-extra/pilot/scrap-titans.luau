-- The person in the machine, for the eye: at the start, after each bolt-on, and close up. The tester remote wrecks the foes.
-- PIX lines give the height in pixels of the pilot's head and shoulders in the normal shoulder view.
return function(Lab)
	local cam = workspace.CurrentCamera
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local rung, worn, over = 0, 0, false
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "climb" then
			if p.event == "foe" then rung = p.rung end
			if p.event == "bolt" then worn += 1 end
		elseif topic == "climbend" then over = true end
	end)
	local function me()
		for _, m in workspace.Mechs:GetChildren() do
			if m:GetAttribute("Climb") and m:GetAttribute("Owner") == Lab.player.UserId then return m.PrimaryPart end
		end
	end
	local function pilot()
		for _, d in workspace.MechShells:GetDescendants() do
			if d.Name == "Pilot" and d:IsA("Model") and d:FindFirstChild("Head") then return d end
		end
	end
	local function pix(tag)
		local p = pilot()
		if not p then Lab.log("PIX", tag, "no pilot") return end
		local low, high = math.huge, -math.huge
		for _, n in { "Head", "UpperTorso" } do
			local b = p:FindFirstChild(n)
			for _, s in { -0.5, 0.5 } do
				-- shoulders: the top quarter of the chest counts
				if n == "UpperTorso" and s < 0 then s = 0.2 end
				local v = cam:WorldToViewportPoint((b.CFrame * CFrame.new(0, b.Size.Y * s, 0)).Position)
				low, high = math.min(low, v.Y), math.max(high, v.Y)
			end
		end
		Lab.log("PIX", tag, "head and shoulders", string.format("%.0f px", high - low), "real avatar", p:FindFirstChildOfClass("Humanoid") ~= nil)
	end
	local function close(name, side, up, far)
		local c, p = me(), pilot()
		if not (c and p) then return end
		local h = p.Head.Position
		Lab.cam(h + (c.CFrame * CFrame.Angles(0, math.rad(side), 0)).LookVector * far + Vector3.new(0, up, 0), h - Vector3.new(0, 0.6, 0), 40)
		Lab.shot(name) Lab.cam()
	end
	local e = os.clock() + 14
	repeat task.wait(0.05) until Lab.find("OpenBox") or os.clock() > e
	Lab.wait(0.6) Lab.key("Return")
	local inBay = os.clock() + 14 repeat task.wait(0.1) until Lab.find("ClimbIn") or os.clock() > inBay Lab.wait(1) Lab.key("E") -- through the garage: climb in
	e = os.clock() + 10
	repeat task.wait(0.05) until rung >= 1 or os.clock() > e
	Lab.wait(1.6) Lab.shot("start") pix("start")
	close("near_back", 160, 2, 11) close("near_front", 35, 1.5, 11)
	print("LAB_CMD keydown D") Lab.wait(0.7) Lab.shot("strafe") print("LAB_CMD keyup D")
	for i = 1, 5 do
		e = os.clock() + 14
		repeat task.wait(0.05) until rung >= i or os.clock() > e
		Lab.wait(1.1)
		remotes.Tester:FireServer("climb", "next") Lab.wait(0.7)
		local was = worn
		e = os.clock() + 6
		repeat Lab.key("E") Lab.wait(0.3) until worn > was or over or os.clock() > e
		if i == 2 then Lab.wait(0.7) Lab.shot("two") pix("after foe 2") end
		if i == 4 then Lab.wait(0.7) Lab.shot("four") pix("after foe 4") close("big_back", 155, 6, 26) close("big_front", 30, 3, 26) end
	end
	e = os.clock() + 8
	repeat task.wait(0.1) until over or os.clock() > e
	Lab.wait(0.35) Lab.shot("end_face") Lab.wait(0.5) Lab.shot("end_mid") Lab.wait(1.6) Lab.shot("end")
	Lab.finish()
end
