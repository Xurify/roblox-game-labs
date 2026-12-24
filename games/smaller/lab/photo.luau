-- Takes pictures from fixed places, without playing. ROUTE=photo bash lab/go.sh photo "town0 town12 small" 60
-- Every word is a set of views below; "name:count" fills the town with that many things first.
return function(Lab)
	local PLAN = string.split("@PLAN@", " ")
	local RS = game:GetService("ReplicatedStorage")
	local Run = game:GetService("RunService")
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 60))
	local Weave = require(client:WaitForChild("Kit"):WaitForChild("Weave"))
	local ask = RS:WaitForChild("Ask", 60)
	local t0 = os.clock()
	local gui = Lab.player:WaitForChild("PlayerGui")
	local Make = require(client:WaitForChild("Kit"):WaitForChild("Make"))
	while Make.progress < 1 and os.clock() - t0 < 150 do
		task.wait(0.2)
	end
	task.wait(1)
	local list = {}
	for k, v in Weave.took do
		table.insert(list, string.format("%s %.2f", k, v))
	end
	Lab.log("PAINTED", table.concat(list, ", "))
	local n, parts = 0, 0
	for _, d in workspace:GetDescendants() do
		n += 1
		parts += if d:IsA("BasePart") then 1 else 0
	end
	Lab.log("MADE after", string.format("%.1f s, %d instances, %d parts, %d meshes", os.clock(), n, parts, Make.built))
	local V = Vector3.new
	local VIEWS = {
		town = {
			{ "gate", V(489, 7, 150), V(530, 9, 150), 70 },
			{ "title", V(500, 14, 146), V(530, 4.5, 150), 62 },
			{ "square", V(507, 3.4, 141), V(545, 9, 158), 70 },
			{ "house", V(520, 5.4, 163), V(516, 7, 184), 62 },
			{ "back", V(572, 24, 150), V(500, 4, 150), 70 },
		},
		look = { { "look", V(500, 14, 146), V(530, 4.5, 150), 62 }, { "gate", V(489, 7, 150), V(530, 9, 150), 70 } },
		big = {
			{ "shelf", V(66, 50, 118), V(4, 34, 84), 70 },
			{ "room", V(20, 52, 60), V(190, 18, 110), 70 },
			{ "fire", V(70, 44, 130), V(140, 14, 20), 70 },
			{ "back", V(228, 50, 60), V(40, 26, 120), 70 },
			{ "chair", V(100, 36, 100), V(190, 20, 160), 60 },
		},
		small = {
			{ "cat", V(48, 2.6, 34), V(24, 7, 14), 70 },
			{ "train", V(140, 2.6, 112), V(150, 4, 104), 70 },
			{ "rug", V(92, 2.6, 92), V(150, 8, 60), 76 },
			{ "floor", V(84, 2.6, 118), V(46, 20, 140), 76 },
			{ "sofa", V(196, 2.4, 60), V(226, 3, 20), 76 },
			{ "chair", V(118, 2.6, 118), V(150, 14, 156), 76 },
			{ "door", V(214, 2.6, 84), V(244, 6, 70), 76 },
			{ "hall", V(262, 2.6, 80), V(440, 14, 140), 76 },
			{ "sill", V(268, 28, 178), V(400, 24, 160), 76 },
			{ "alley", V(302, 1.9, 24.6), V(280, 1.7, 25.6), 70 },
			{ "high", V(330, 29.5, 174), V(400, 26, 172), 76 },
			{ "glass", V(376, 3, 132), V(440, 16, 76), 76 },
			{ "wall", V(262, 2.4, 24), V(340, 2, 24), 76 },
			{ "entry", V(424, 2.6, 142), V(449, 2, 150), 76 },
		},
	}
	do
		local l = Instance.new("SpotLight")
		l.Range = 200
		Lab.log("LIGHT reaches", l.Range)
	end
	local at, fov = nil, 70
	Run:BindToRenderStep("LabPhoto", Enum.RenderPriority.Camera.Value + 5, function()
		if at then
			workspace.CurrentCamera.CFrame = at
			workspace.CurrentCamera.FieldOfView = fov
		end
	end)
	local cat, train, vacuum
	local function pose(state: string, yaw: number, v: number, n: number, dt: number)
		local Toys = require(client:WaitForChild("Toys"))
		if not cat then
			cat = Toys.cat(workspace)
			train = Toys.train(workspace)
			vacuum = Toys.vacuum(workspace)
		end
		for _ = 1, n do
			cat.step(96, 0.4, 66, yaw, state, 1, v, dt)
			train.step(
				{ x = 120, z = 74, dx = 0.5, dz = 0.86, v = 5 },
				{ x = 114.6, z = 64.8, dx = 0.5, dz = 0.86, v = 5 },
				dt
			)
			vacuum.step({ x = 128, z = 92, dx = 0.3, dz = 0.95, v = 5 }, dt)
		end
	end
	for _, word in PLAN do
		if word == "stuff" then -- how light the engine's own surfaces are, all in the same colour
			for i, m in { "SmoothPlastic", "Fabric", "Carpet", "Rubber", "Leather", "Cardboard", "Plaster", "Wood" } do
				local p = Instance.new("Part")
				p.Anchored, p.Size = true, V(4, 4, 4)
				p.Color, p.Material = Color3.fromRGB(228, 164, 62), (Enum.Material :: any)[m]
				p.Position = V(84 + i * 5, 3, 70)
				p.Parent = workspace
			end
			at, fov = CFrame.lookAt(V(106, 9, 98), V(106, 3, 70)), 70
			task.wait(1.5)
			Lab.shot("stuff")
		end
		if word == "cat" then
			local Air = require(client:WaitForChild("Air"))
			Air.test = 2
			for _, o in gui:GetChildren() do
				if o:IsA("ScreenGui") then
					o.Enabled = false
				end
			end
			for i, q in
				{
					{ "stand", 0.9, 0 },
					{ "sit", 0.7, 0 },
					{ "crouch", 0.9, 0 },
					{ "run", 1.9, 40 },
					{ "leap", 1.6, 60 },
					{ "sleep", 0.6, 0 },
				}
			do
				pose(q[1], q[2], q[3], 90, 0.034)
				at, fov = CFrame.lookAt(V(118, 5, 92), V(96, 6, 66)), 50
				Air.from = V(100, 3, 72)
				task.wait(1.5)
				Lab.shot("cat-" .. i .. q[1])
			end
			at, fov = CFrame.lookAt(V(133, 3, 92), V(119, 3, 72)), 50
			task.wait(1)
			Lab.shot("toy-train")
			at, fov = CFrame.lookAt(V(136, 6, 112), V(127, 1.6, 92)), 46
			task.wait(1)
			Lab.shot("toy-vacuum")
			for f = 1, 12 do -- one step of a walk, from the side
				pose("walk", 0, 12, 1, 0.1)
				at, fov = CFrame.lookAt(V(96, 6, 100), V(96, 5, 66)), 40
				task.wait(0.25)
				Lab.shot("walk-" .. string.format("%02d", f))
			end
		end
		local name, count = string.match(word, "^(%a+):?(%d*)$")
		local size = if name == "small" then 2 elseif name == "big" then 50 else nil
		if size then
			local Air = require(client:WaitForChild("Air"))
			Lab.log("SIZE", size, Air.test ~= nil)
			Air.test = size
		end
		if count ~= "" then
			ask:FireServer("tester", "town", tonumber(count))
			task.wait(1)
		end
		for _, o in gui:GetChildren() do
			if o:IsA("ScreenGui") then
				o.Enabled = false
			end
		end
		for _, v in VIEWS[name] or {} do
			at, fov = CFrame.lookAt(v[2], v[3]), v[4]
			local Air = require(client:WaitForChild("Air"))
			Air.from = v[2] + (v[3] - v[2]).Unit * (size or 6) * 4.6 * (if size == 50 then 0.25 else 1)
			task.wait(1.6)
			Lab.shot(word:gsub(":", "") .. "-" .. v[1])
			local ok, cost = pcall(function()
				local st = game:GetService("Stats") :: any
				return string.format(
					"%d draws, %d thousand triangles, shadows %d draws %d thousand, gpu %.1f ms, render %.1f ms",
					st.SceneDrawcallCount,
					st.SceneTriangleCount // 1000,
					st.ShadowsDrawcallCount,
					st.ShadowsTriangleCount // 1000,
					st.RenderGPUFrameTime * 1000,
					st.RenderCPUFrameTime * 1000
				)
			end)
			Lab.log("COST", word, v[1], cost, if ok then "" else "?")
			task.wait(0.4)
		end
	end
	Lab.log("PHOTO done")
end
