-- What the picture costs: triangles by shape in the dream, and how many of them throw a shadow.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	task.spawn(function() -- past the title
		while Watch.phase ~= "title" do
			task.wait(0.1)
		end
		task.wait(3)
		require(client.Ui.Title).play()
	end)
	local ask = game.ReplicatedStorage:WaitForChild("Remotes", 20):WaitForChild("Ask", 20)
	local function reach(phase, sec)
		local t = os.clock()
		while Watch.phase ~= phase and os.clock() - t < sec do
			task.wait()
		end
	end
	local function count(where)
		local all, dark = {}, {}
		local sum, shade = 0, 0
		for _, p in workspace:GetDescendants() do
			local n = p:IsA("MeshPart") and p:GetAttribute("Tris")
			if n and p.Transparency < 1 then
				local key = p:GetAttribute("Shape") or p.Name
				all[key] = (all[key] or 0) + n
				sum += n
				if p.CastShadow then
					dark[key] = (dark[key] or 0) + n
					shade += n
				end
			end
		end
		Lab.log("COUNT", where, "all", sum, "shadow", shade)
		local names = {}
		for k in dark do
			table.insert(names, k)
		end
		table.sort(names, function(a, b)
			return dark[a] > dark[b]
		end)
		for i = 1, math.min(22, #names) do
			Lab.log("COUNT", where, names[i], dark[names[i]])
		end
	end
	reach("home", 90)
	task.wait(2)
	count("home")
	ask:FireServer("turn", 180)
	task.wait(0.5)
	Lab.key("E", 0.08)
	reach("dream", 60)
	task.wait(1)
	count("dream")
	Lab.shot("count")
	Lab.log("fps", Lab.fps(1))
end
