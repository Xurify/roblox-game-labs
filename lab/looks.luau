-- Photographs the world from fixed spots, without the interface. The first build picks the spots and prints them;
-- the second build is photographed from exactly the same ones. Used by lab/looks.py.
return function(Lab, spots: { { any } }?)
	local RunService = game:GetService("RunService")
	local Players = game:GetService("Players")
	local me = Players.LocalPlayer
	local char = me.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local cam = workspace.CurrentCamera
	local home = if root then root.Position else cam.CFrame.Position

	local list: { { any } } = spots or {}
	if not spots then
		for i = 0, 5 do
			local yaw = math.rad(i * 60)
			local at = home + Vector3.new(math.sin(yaw), 0, math.cos(yaw)) * 6 + Vector3.new(0, 7, 0)
			local to = home + Vector3.new(-math.sin(yaw), 0, -math.cos(yaw)) * 60 + Vector3.new(0, 4, 0)
			table.insert(list, { "view" .. i, CFrame.lookAt(at, to), 70 })
		end
		table.insert(list, { "over", CFrame.lookAt(home + Vector3.new(70, 65, 70), home), 70 })
		-- one close picture of every kind of sculpt near the player, largest first
		local kinds: { [string]: BasePart } = {}
		local dist: { [string]: number } = {}
		for _, d in workspace:GetDescendants() do
			if d:IsA("MeshPart") and d.Transparency < 0.5 and not (char and d:IsDescendantOf(char)) then
				local s = d.Size.Magnitude
				local far = (d.Position - home).Magnitude
				if s > 3 and s < 90 and far < 320 then
					local k = string.format("%s_%d_%d", d.Name, math.round(d.Size.X), math.round(d.Size.Y))
					if not dist[k] or far < dist[k] then
						kinds[k], dist[k] = d, far
					end
				end
			end
		end
		local order = {}
		for k, d in kinds do
			-- what looks largest from where people play
			table.insert(order, { k = k, d = d, w = d.Size.Magnitude / (dist[k] + 25) })
		end
		table.sort(order, function(a, b)
			return a.w > b.w
		end)
		local seen: { [string]: number } = {}
		for _, o in order do
			if #list >= 21 then
				break
			end
			local n = o.d.Name
			if (seen[n] or 0) < 3 then
				seen[n] = (seen[n] or 0) + 1
				local p, s = o.d.Position, o.d.Size.Magnitude
				local dir = (home - p) * Vector3.new(1, 0, 1)
				dir = if dir.Magnitude > 1 then dir.Unit else Vector3.zAxis
				local at = p + dir * (s * 0.95 + 2) + Vector3.new(0, s * 0.3 + 1, 0)
				table.insert(list, { "near" .. #list .. "_" .. string.gsub(n, "%W", ""), CFrame.lookAt(at, p), 60 })
			end
		end
	end

	local now: { any } = list[1]
	RunService:BindToRenderStep("LabLooks", 1000000, function()
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = now[2]
		cam.FieldOfView = now[3]
		for _, g in me.PlayerGui:GetChildren() do
			if g:IsA("ScreenGui") then
				g.Enabled = false
			end
		end
	end)
	for _, s in list do
		now = s
		if not spots then
			local c = { s[2]:GetComponents() }
			for i, v in c do
				c[i] = string.format("%.3f", v)
			end
			print(string.format("LAB_LOOK %s|%s|%d", s[1], table.concat(c, ","), s[3]))
		end
		task.wait(0.35)
		Lab.shot(s[1])
	end
end
