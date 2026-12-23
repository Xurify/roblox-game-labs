-- The ways to put a pilot inside a Mecha, side by side: every cabin from the play camera, the front, the back and close up,
-- small at the start and big at foe 5. The tester remote wrecks the foes.
local KINDS = { "chest", "doors", "cage" }
return function(Lab)
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local Look = require(Lab.player.PlayerScripts:WaitForChild("Client", 5).Mech.Look)
	local rung, worn = 0, 0
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "climb" then
			if p.event == "foe" then rung = p.rung end
			if p.event == "bolt" then worn += 1 end
		end
	end)
	local function me()
		for _, m in workspace.Mechs:GetChildren() do
			if m:GetAttribute("Climb") and m:GetAttribute("Owner") == Lab.player.UserId then return m end
		end
	end
	local function dress(kind, open)
		Look.Kind, Look.Doors = kind, open or 0
		local m = me()
		local rev = (m:GetAttribute("Rev") or 0) + 1
		for _, c in m:GetChildren() do if c:GetAttribute("Rev") then c:SetAttribute("Rev", rev) end end
		m:SetAttribute("Rev", rev)
		Lab.wait(1.5)
	end
	local function around(name, side, up, far, lift, fov)
		local c = me().PrimaryPart
		local k = me():GetAttribute("Cell") / 2
		local h = c.Position + Vector3.new(0, lift * k, 0)
		Lab.cam(h + (c.CFrame * CFrame.Angles(0, math.rad(side), 0)).LookVector * far * k + Vector3.new(0, up * k, 0), h, fov or 40)
		Lab.wait(0.05) Lab.shot(name)
	end
	local function foe(i) local e = os.clock() + 14 repeat task.wait(0.05) until rung >= i or os.clock() > e end
	local function all(tag)
		for _, kind in KINDS do
			dress(kind)
			Lab.cam() Lab.wait(0.1) Lab.shot(kind .. tag .. "_play")
			around(kind .. tag .. "_front", 28, 4, 24, -1) around(kind .. tag .. "_back", 205, 5, 24, -1)
			around(kind .. tag .. "_near", 12, 1.5, 12, 1)
			if kind == "doors" then dress(kind, 1) around(kind .. tag .. "_open", 28, 4, 24, -1) end
		end
		Lab.cam()
	end
	local e = os.clock() + 14
	repeat task.wait(0.05) until Lab.find("OpenBox") or os.clock() > e
	Lab.wait(0.6) Lab.key("Return")
	local inBay = os.clock() + 14 repeat task.wait(0.1) until Lab.find("ClimbIn") or os.clock() > inBay Lab.wait(1) Lab.key("E") -- through the garage: climb in
	-- pictures while the wreck lies there and nobody shoots
	for i = 1, 5 do
		foe(i) Lab.wait(0.9)
		remotes.Tester:FireServer("climb", "next") Lab.wait(0.7)
		if i == 1 or i == 5 then Lab.wait(1.2) all(tostring(i)) end
		if i == 5 then break end
		local was, t = worn, os.clock() + 6
		repeat Lab.key("E") Lab.wait(0.3) until worn > was or os.clock() > t
	end
	Lab.finish()
end
