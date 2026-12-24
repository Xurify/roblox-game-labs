-- Is the camera ever squeezed against the back of your head? Puts a body on every free spot of both rooms, looks in eight
-- directions at four sizes, and lists what pushes the camera in. ROUTE=views bash lab/go.sh views x 60
return function(Lab)
	local Sim = game:GetService("ReplicatedStorage"):WaitForChild("Shared", 20).Sim
	local Room, Size = require(Sim.Room), require(Sim.Size)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Eye = require(client:WaitForChild("Eye", 20))
	local Watch = require(client:WaitForChild("Watch", 20))
	Watch.wait()
	while Watch.state ~= "play" or not Watch.round do
		print("LAB_CMD key Enter 0.07")
		task.wait(3)
	end
	local world = workspace:WaitForChild("World")
	local view = RaycastParams.new()
	view.FilterType = Enum.RaycastFilterType.Include
	view.FilterDescendantsInstances = { world:WaitForChild("House") }
	local function free(x, z, h)
		local r = Size.radius(h)
		for _, s in Room.Solids do
			local there = s.need == nil and (not s.minH or h > s.minH)
			if there and s.y0 < h and s.y1 > Size.step(h) and x > s.x0 - r and x < s.x1 + r and z > s.z0 - r and z < s.z1 + r then
				return false
			end
		end
		return true
	end
	local yaw0, pitch0 = Eye.yaw, Eye.pitch
	for _, h in { 48, 30, 12, 2 } do
		local n, bad, by, at = 0, 0, {}, {}
		for _, room in { Room.Living, Room.Hall } do
			local step = if h > 20 then 10 else 8
			for x = room.x0 + 6, room.x1 - 6, step do
				for z = room.z0 + 6, room.z1 - 6, step do
					if free(x, z, h) and (h < 20 or room == Room.Living) then
						for k = 0, 7 do
							Eye.yaw, Eye.pitch = k * math.pi / 4, -0.12
							Eye.jump()
							for _ = 1, 3 do
								Eye.step(Vector3.new(x, 0, z), h, 10, false)
							end
							n += 1
							if Eye.gap < 0.75 then
								bad += 1
								local dist, high, side = Size.camera(h)
								local rot = CFrame.Angles(0, Eye.yaw, 0) * CFrame.Angles(Eye.pitch, 0, 0)
								local from = Vector3.new(x, high, z)
								local r = math.clamp(h * 0.09, 0.3, 2.5)
								local a = if side > 0.05 then workspace:Spherecast(from, r, rot.RightVector * side, view) else nil
								local b = workspace:Spherecast(from + rot.RightVector * (if a then a.Distance else side), r, -rot.LookVector * dist, view)
								local name = (if a then "side " .. a.Instance.Name .. " " else "") .. (if b then "back " .. b.Instance.Name else "")
								by[name] = (by[name] or 0) + 1
								at[name] = string.format("%.0f,%.0f yaw %d", x, z, k * 45)
							end
						end
					end
				end
			end
			task.wait()
		end
		local list = {}
		for name, c in by do
			table.insert(list, { name, c })
		end
		table.sort(list, function(p, q)
			return p[2] > q[2]
		end)
		local out = {}
		for i = 1, math.min(6, #list) do
			table.insert(out, `{list[i][1]} {list[i][2]} (at {at[list[i][1]]})`)
		end
		Lab.log("VIEWS", string.format("size %.0f: %d of %d views squeezed, %.1f %%", h, bad, n, bad / n * 100), table.concat(out, " | "))
	end
	-- along the three ways, thumb-sized, looking where you go: here are the tunnels and the little door
	local ways = table.clone(Room.Ways) :: { any }
	table.insert(ways, { id = "door", line = { { 440, 0.5, 150 }, { Room.Door.inside, 0.5, 150 } } })
	for _, way in ways do
		local step = if way.id == "door" then 0.5 else 1.5
		local n, squeezed, through, out = 0, 0, 0, {}
		for i = 1, #way.line - 1 do
			local a = Vector3.new(way.line[i][1], way.line[i][2], way.line[i][3])
			local b = Vector3.new(way.line[i + 1][1], way.line[i + 1][2], way.line[i + 1][3])
			for k = 0, (b - a).Magnitude // step do
				local at = a + (b - a).Unit * k * step - Vector3.new(0, 0.5, 0)
				Eye.yaw, Eye.pitch = math.atan2(a.X - b.X, a.Z - b.Z), -0.12
				Eye.jump()
				for _ = 1, 3 do
					Eye.step(at, 2, 10, false)
				end
				n += 1
				local head = at + Vector3.new(0, 1.6, 0)
				local eye = workspace.CurrentCamera.CFrame.Position
				local wall = workspace:Raycast(head, eye - head, view)
				if wall then -- something solid between the camera and the head
					through += 1
					table.insert(out, string.format("%s %.0f,%.0f,%.0f", wall.Instance.Name, at.X, at.Y, at.Z))
				elseif Eye.gap < 0.75 then
					squeezed += 1
				end
			end
		end
		Lab.log("WAY", way.id, string.format("%d places, squeezed %d, a wall in between %d", n, squeezed, through), table.concat(out, " | "))
	end
	Eye.yaw, Eye.pitch = yaw0, pitch0
end
