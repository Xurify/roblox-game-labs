-- Pieces of the world on an empty stage: dolls, paints, gifts, burst, prints, trap, people, mittens.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local function need(n) return require(client:WaitForChild(n, 20)) end
	local Doll, Wear, Behind, Prints, Person, Night = need("Doll"), need("Wear"), need("Behind"), need("Prints"), need("Person"), need("Night")
	local Trap = require(client:WaitForChild("House"):WaitForChild("Trap"))
	local V, C = Vector3.new, CFrame.new
	task.wait(2)
	need("Title").close()
	local t0 = os.clock()
	while not Doll.loaded do task.wait() end
	for n, m in { Wear = Wear, Prints = Prints, Person = Person, Trap = Trap } do m.load() Lab.log("loaded", n, os.clock() - t0) end
	local O = V(0, 400, 0)
	local stage = Instance.new("Folder") stage.Parent = workspace
	local function slab(size, at, color, mat)
		local p = Instance.new("Part") p.Anchored = true p.Size = size p.CFrame = C(O + at) p.Color = color p.Material = mat p.Parent = stage return p
	end
	slab(V(80, 1, 80), V(0, -0.5, 0), Color3.fromRGB(150, 104, 68), Enum.Material.WoodPlanks)
	slab(V(80, 30, 1), V(0, 15, 24), Color3.fromRGB(74, 132, 124), Enum.Material.Plaster)
	for i = -1, 1 do
		local p = slab(V(0.6, 0.6, 0.6), V(i * 14, 10, -2), Color3.fromRGB(255, 200, 130), Enum.Material.Neon)
		local l = Instance.new("PointLight") l.Range = 26 l.Brightness = 1.4 l.Color = Color3.fromRGB(255, 190, 116) l.Shadows = true l.Parent = p
	end
	local function light() Night.mood(nil, 2) end
	light()
	for _, g in Lab.gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
	local id = Lab.player.UserId
	-- 1. paints and gifts
	local gifts = { {}, { "scarf" }, { "scarf", "hat" }, { "scarf", "hat", "lantern" }, { "scarf", "hat", "lantern", "wings", "hands" } }
	local mould = Behind.copy(id, true)
	Lab.log("mould", mould ~= nil, #mould:GetDescendants())
	for _, n in { "LeftElbow", "LeftWrist" } do
		local j = mould:FindFirstChild(n, true)
		Lab.log(n, j.C0.Position, j.C1.Position, j.Part0.Name, j.Part1.Name, j.Part0.Size)
	end
	local row = {}
	for i, coat in { "pine", "china", "gold", "moss", "lacquer" } do
		local m = mould:Clone()
		Wear.put(m, gifts[i], false)
		Doll.paint(m, coat)
		m.HumanoidRootPart.CFrame = C(O + V(-10 + i * 3.4, 2.9, 4)) * CFrame.Angles(0, 0.2, 0)
		m.Parent = stage
		Doll.turn(m, 0.28)
		row[i] = m
	end
	Lab.cam(O + V(0, 4, -8), O + V(0, 2.8, 4), 60) task.wait(0.4) light() Lab.shot("paints_front")
	Lab.cam(O + V(1, 5, 14), O + V(0, 2.8, 4), 60) task.wait(0.3) Lab.shot("paints_back")
	Lab.cam(O + V(-5.4, 3, 1.4), O + V(-6.2, 2.2, 4), 40) task.wait(0.3) Lab.shot("wrist")
	do local m = row[1]
		local arm, palm, w = m.LeftLowerArm, m.LeftHand, m:FindFirstChild("LeftWrist", true)
		Lab.log("hand from arm", arm.CFrame:PointToObjectSpace(palm.Position), "joint", w.C0.Position, w.C1.Position)
		for _, d in palm:GetChildren() do if d:IsA("BasePart") then Lab.log(d.Name, palm.CFrame:PointToObjectSpace(d.Position), d.Size) end end
		for _, d in arm:GetChildren() do if d:IsA("BasePart") then Lab.log("arm", d.Name, arm.CFrame:PointToObjectSpace(d.Position), d.Size) end end
	end
	for _, m in row do m:Destroy() end
	-- 2. people
	local names = { "Nell", "Otis", "June", "Pip" }
	local people = {}
	for i, n in names do people[i] = Person.new(stage, C(O + V(-7 + i * 2.6, 0, 4)), { name = n }) if i % 2 == 0 then people[i]:stand() end end
	people[5] = Person.new(stage, C(O + V(8, 0, 4)), { name = "", owner = id })
	local a = row[1]
	task.wait(1)
	for i = 1, 40 do for _, p in people do p:step(os.clock(), O + V(0, 0, -4)) end task.wait() end
	Lab.cam(O + V(0, 3.4, -5), O + V(0, 1.8, 4), 60) task.wait(0.2) Lab.shot("people")
	Lab.cam(O + V(-4.2, 2.6, -0.6), O + V(-4.2, 1.7, 4), 50) task.wait(0.2) Lab.shot("nell")
	for _, p in people do p:destroy() end
	-- 3. a walk with prints and a line
	local prints = Prints.new(stage, O)
	prints.height = function() return 0 end
	local line = Behind.line(id, stage, O)
	line:dress("pine", { "scarf" })
	local began = os.clock() - 34
	line:go(began)
	local list = {}
	for i = 0, 400 do
		local t = i * 0.1
		local a = t * 0.16
		table.insert(list, { t, 2 + math.sin(a) * 14, 4 - math.cos(a) * 12, -a - math.pi / 2 })
	end
	line:feed(list) prints:feed(id, list)
	local trap = Trap.new(stage, C(O + V(-3, 0, -13)) * CFrame.Angles(0, 0.6, 0), "lying")
	local ghost = Trap.new(stage, C(O + V(1, 0, -13)) * CFrame.Angles(0, 0.3, 0), "ghost")
	local set = Trap.new(stage, C(O + V(5, 0, -13)) * CFrame.Angles(0, -0.2, 0), "set")
	local run = true
	local offset = 0
	task.spawn(function()
		while run do
			local dt = task.wait()
			local now = os.clock() + offset
			line:step(now, dt, V(2, 0, -10))
			prints:step({ [id] = { now - began - 15, now - began - 30 } })
			trap:step(now)
		end
	end)
	task.wait(1.5)
	for k, d in line.dolls do Lab.log("doll", k, d.here, d.pos, d.speed) end
	Lab.cam(O + V(-2, 5, -26), O + V(2, 1, -6), 60) task.wait(0.3) Lab.shot("line")
	Lab.cam(O + V(-3, 4.5, -19), O + V(0, 0, -10), 60) task.wait(0.3) Lab.shot("traps")
	local d1 = line.dolls[1]
	Lab.cam(O + d1.pos + V(-5, 4.5, -7), O + d1.pos + V(0, 1.6, 0), 60) task.wait(0.05)
	line:snap(1) task.wait(0.12) Lab.shot("snap")
	line:burst(1) set:snap()
	for i = 1, 4 do Lab.shot("burst_" .. i) task.wait(0.15) end
	task.wait(1) Lab.shot("burst_late")
	-- 4. mittens
	for _, n in names do
		local r = Person.ride({ name = n })
		task.wait(0.6)
		if n == "Nell" then
			Lab.cam(O + V(-2, 4.6, -26), O + V(2, 3.6, -6), 66) task.wait(0.2) Lab.shot("ride_far")
			r:near(3) task.wait(0.8) Lab.shot("ride_near")
		else Lab.shot("ride_" .. n) end
		r:destroy()
	end
	prints:chalk() task.wait(0.2) Lab.shot("chalk")
	run = false
end
