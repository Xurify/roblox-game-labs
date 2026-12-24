-- Pictures of single places, without playing: for whoever works on the look.
-- SPOTS="hall1 end" bash games/the-other-family/lab/look.sh <out>      the names are in PLACES below
-- eye = you stand there with your lantern (cell, x, z, yaw, pitch); cam = a free camera in house studs (from, to, fov)
return function(Lab)
	local RunService = game:GetService("RunService")
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local Walk = require(client:WaitForChild("Walk", 20))
	local PLACES = {
		hall1 = { eye = { "hall", 43, 3, math.pi, -0.02 } },
		hall2 = { eye = { "hall", 54, 6.5, 2.2, -0.02 } },
		hall3 = { eye = { "hall", 33, 18, -0.75, 0 } },
		hall4 = { eye = { "hall", 36, 13, -math.pi / 2, 0 } },
		kitchen1 = { eye = { "kitchen", 24, 6, 2.2, -0.05 } },
		kitchen2 = { eye = { "kitchen", 5, 18, -0.7, 0 } },
		parlour1 = { eye = { "parlour", 62, 4, -2.3, -0.03 } },
		parlour2 = { eye = { "parlour", 80, 18, 0.7, 0 } },
		nursery1 = { eye = { "nursery", 24, 5, 2.2, 0 } },
		nursery2 = { eye = { "nursery", 5, 19, -0.7, 0 } },
		landing1 = { eye = { "landing", 53, 5, 2.2, 0 } },
		landing2 = { eye = { "landing", 45, 18, 0.5, 0 } },
		bedroom1 = { eye = { "bedroom", 62, 6, -2.2, 0 } },
		bedroom2 = { eye = { "bedroom", 76, 17, 0.4, 0 } },
		attic1 = { eye = { "attic", 53, 4, 2.3, 0 } },
		attic2 = { eye = { "attic", 33, 19, -0.7, 0 } },
		stairs = { eye = { "mainstairs", 33, 26, -math.pi / 2, 0.25 } },
		title = { cam = { Vector3.new(41, 9, -78), Vector3.new(43, 6, 21), 38 } },
		front = { cam = { Vector3.new(20, 8, -46), Vector3.new(44, 20, 0), 60 } },
		open = { cam = { Vector3.new(43, 24, -84), Vector3.new(43, 21, 10), 40 }, front = 1, all = true },
		folk1 = { cam = { Vector3.new(36, 4.6, 3), Vector3.new(36, 3.1, 14), 52 }, folk = true },
		folk2 = { cam = { Vector3.new(50, 4.6, 3), Vector3.new(50, 3.1, 14), 52 }, folk = true },
		face1 = { cam = { Vector3.new(34, 4.9, 9.4), Vector3.new(34, 4.5, 14), 50 }, folk = true },
		face2 = { cam = { Vector3.new(39, 4.7, 9.4), Vector3.new(39, 4.3, 14), 50 }, folk = true },
		face3 = { cam = { Vector3.new(47, 5, 9.4), Vector3.new(47, 4.6, 14), 50 }, folk = true },
		face4 = { cam = { Vector3.new(52, 4.7, 9.4), Vector3.new(52, 4.3, 14), 50 }, folk = true },
		walk = { cam = { Vector3.new(43, 4, 2), Vector3.new(43, 2.9, 14), 50 }, walk = true },
		both = {
			cam = { Vector3.new(43, 24, -84), Vector3.new(43, 21, 10), 40 },
			front = 1,
			all = true,
			merge = true,
			crowd = true,
		},
	}
	local want = string.split("%SPOTS%", " ")
	local t = os.clock()
	while Watch.state ~= "title" and os.clock() - t < 90 do
		task.wait(0.2)
	end
	Lab.log("TITLE after", math.floor((os.clock() - t) * 10) / 10)
	local Shape = require(client.Look.Shape)
	local took = require(client.Look.World).took
	Lab.log("seconds: skins", took.skins, "house", took.house)
	Lab.log("meshes", Shape.count.parts, "triangles", Shape.count.faces)
	task.wait(1.5)
	local now = nil
	RunService:BindToRenderStep("LookBefore", Enum.RenderPriority.Camera.Value - 1, function()
		if now and now.eye then
			local e = now.eye
			Walk.cell, Walk.x, Walk.z, Walk.yaw, Walk.pitch = e[1], e[2], e[3], e[4], e[5]
		end
	end)
	RunService:BindToRenderStep("LookAfter", Enum.RenderPriority.Last.Value, function()
		if now and now.cam then
			local cam = workspace.CurrentCamera
			local o = Watch.world:at(0, 0, 0)
			cam.FieldOfView = now.cam[3]
			cam.CFrame = CFrame.lookAt(o + now.cam[1], o + now.cam[2])
		end
	end)
	local dolls = nil
	local function round(playing)
		for _, name in want do
			local cold = string.sub(name, -1) == "w" -- hall1w = the same place in the snow
			local p = PLACES[if cold then string.sub(name, 1, -2) else name]
			if p and (p.eye ~= nil) == playing then
				now = p
				if not p.merge then
					require(client.Look.Season).set(if cold then 2 else 1)
					Watch.world:paint(if cold then 2 else 1)
				end
				if p.cam then
					Lab.player.PlayerGui.Title.Enabled = name == "title"
				end
				Watch.world:front(p.front or 0)
				if p.merge then
					local Season = require(client.Look.Season)
					for i = 0, 40 do
						Season.merge(1, i / 40)
						Watch.world:merge(1, i / 40)
						task.wait()
					end
				end
				local crowd = nil
				if p.crowd then
					crowd = {}
					local Folk = require(client.Look.Folk)
					for i, q in
						{
							{ "Ada", 17, 7, 0, -1.2 },
							{ "Uncle Bo", 36, 6, 0, -1.2 },
							{ "Grandma", 37, 7, 13, -1.2 },
							{ "Theo", 21, 6, 13, -1.2 },
							{ "Mr. Frost", 68, 6, 0, 1.2 },
							{ "Olga", 65, 6, 13, 1.2 },
							{ "Old Nils", 49.5, 6, 0, 1.2 },
							{ "Freya", 48, 6, 26, 0.9 },
						}
					do
						local d = Folk.new(q[1], if i > 4 then 2 else 1, workspace)
						d:light(false)
						d:look(-q[5] * 0.3, 0)
						d:wave(q[1] == "Uncle Bo" or q[1] == "Old Nils")
						table.insert(crowd, d)
						local link
						link = RunService.RenderStepped:Connect(function(dt)
							if not d.rig.model.Parent then
								link:Disconnect()
								return
							end
							d:place(Watch.world:at(q[2], q[3], q[4]), q[5] * 0.7, 0, dt)
						end)
					end
					task.wait(4)
				end
				if p.folk and not dolls then
					dolls = {}
					local Folk = require(client.Look.Folk)
					for i, n in { "Ada", "Uncle Bo", "Grandma", "Theo", "Mr. Frost", "Olga", "Old Nils", "Freya" } do
						local d = Folk.new(n, if i > 4 then 2 else 1, workspace)
						local x = 32.4 + (i - 1) * 2.7 + (if i > 4 then 2.6 else 0)
						table.insert(dolls, d)
						d:light(false)
						RunService.RenderStepped:Connect(function(dt)
							d:place(Watch.world:at(x, 14, 0), 0, 0, dt)
						end)
					end
					task.wait(8)
				end
				if p.walk then
					local Folk = require(client.Look.Folk)
					local d = Folk.new("Uncle Bo", 1, workspace)
					local e = Folk.new("Grandma", 1, workspace)
					e:light(false)
					task.wait(5)
					for i = 1, 12 do
						for _ = 1, 4 do
							d:place(Watch.world:at(37 + i * 0.9, 12, 0), -math.pi / 2, 8, 1 / 60)
							e:place(Watch.world:at(34 + i * 0.5, 9, 0), -math.pi / 2, 4.5, 1 / 60)
						end
						task.wait(0.4)
						Lab.shot(string.format("walk%02d", i))
						task.wait(0.9)
					end
					continue
				end
				task.wait(1.2)
				Lab.shot(name)
				task.wait(0.4)
				for _, d in crowd or {} do
					d:destroy()
				end
			end
		end
	end
	round(false)
	local need = false
	for _, name in want do
		local p = PLACES[name] or PLACES[string.sub(name, 1, -2)]
		need = need or (p ~= nil and p.eye ~= nil)
	end
	if need then
		now = nil
		Watch.world:front(0)
		game:GetService("ReplicatedStorage").Remotes.Ask:FireServer("play")
		t = os.clock()
		while Watch.state ~= "play" and os.clock() - t < 20 do
			task.wait()
		end
		task.wait(1.5)
		round(true)
	end
	Lab.log("DONE")
	Lab.finish()
end
