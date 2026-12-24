-- Takes deterministic postcard shots from fixed spots in workshop, HILL, LOW, and RIVER.
-- Used to build before/after comparison pairs under games/the-bus-game/docs/pictures/solid/.
return function(Lab)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local RunService = game:GetService("RunService")
	local Lighting = game:GetService("Lighting")
	local Shared = ReplicatedStorage:WaitForChild("Shared", 30)
	local BusPlan = require(Shared:WaitForChild("BusPlan", 20))
	local client = Lab.player:WaitForChild("PlayerScripts", 30):WaitForChild("Client", 20)
	local ask = ReplicatedStorage:WaitForChild("Remotes", 30):WaitForChild("Ask", 20)
	local v3, cf = Vector3.new, CFrame.new

	local t0 = os.clock()
	while not Lab.player:GetAttribute("Ready") do
		if os.clock() - t0 > 120 then
			return
		end
		task.wait(0.1)
	end
	local Ride = require(client.Ride)
	local Road = require(client.Road)
	task.wait(0.8)
	Ride.play()
	ask:FireServer("test", "nobot")
	task.wait(0.5)

	-- Wait in workshop
	ask:FireServer("test", "trip", 1)
	task.wait(1.8)

	local cam = workspace.CurrentCamera
	local view = nil
	RunService:BindToRenderStep("SolidLooks", 100000, function()
		if view then
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = view
			cam.FieldOfView = 70
		end
		for _, g in Lab.player.PlayerGui:GetChildren() do
			if g:IsA("ScreenGui") then
				g.Enabled = false
			end
		end
	end)
	local function shot(name: string, from: Vector3, to: Vector3)
		view = CFrame.lookAt(from, to)
		task.wait(0.35)
		Lab.shot(name)
	end

	-- Workshop shots (including real player arrival facing from Trip.luau:begins())
	local root = Lab.root()
	if root then
		local eye = root.Position + v3(0, 1.5, 0)
		shot("workshop_arrival", eye, eye + root.CFrame.LookVector * 20)
	end
	shot("workshop_hall", v3(20, 4, 10), v3(-6, 8, -55))
	shot("workshop_office", v3(16, 4, -10), v3(34, 6, -46))

	-- Hide workshop and freeze Ride road updates to photograph pure worlds cleanly
	local world = workspace:FindFirstChild("World")
	local shopModel = world and world:FindFirstChild("Place_workshop")
	local savedParent = shopModel and shopModel.Parent
	if shopModel then
		shopModel.Parent = nil
	end
	local road = Road.now
	local origSetTravel = road.setTravel
	local origHold = road.hold
	local savedHolds = road.holds
	road.setTravel = function() end
	road.hold = function() end
	road.holds = {}

	local function shootWorld(kind: string, dist: number, name: string, from: Vector3, to: Vector3)
		road:jump(kind, 42, 1600, dist)
		for _ = 1, 20 do
			road:step(0.016)
		end
		-- Force streaming of nearby scenery at exact dist
		task.wait(0.5)
		for _ = 1, 10 do
			road:step(0.016)
		end
		-- For RIVER, run land.each() once so road.sink matches Shore.road(dist)
		if road.scene and road.scene.land and road.scene.land.each then
			pcall(road.scene.land.each, road, road.scene, road.distance, 0.016)
			road:step(0.016)
		end
		shot(name, from, to)
	end

	shootWorld("HILL", 420, "hill_road", v3(0, 7, -25), v3(0, 6, -120))
	shootWorld("HILL", 420, "hill_side", v3(-6, 5, -10), v3(-35, 3, -55))
	shootWorld("LOW", 420, "low_road", v3(0, 7, -25), v3(0, 8, -120))
	shootWorld("RIVER", 720, "river_road", v3(0, 9, -25), v3(0, 2, -130))

	-- Also capture a close-up of a cat on the stone wall in HILL (playtest-1 B6)
	road:jump("HILL", 42, 1600, 420)
	for _ = 1, 20 do
		road:step(0.016)
	end
	task.wait(0.3)
	local catPart: BasePart? = nil
	local rFolder = world and world:FindFirstChild("Road")
	if rFolder then
		for _, d in rFolder:GetDescendants() do
			if d:IsA("BasePart") and string.find(string.lower(d.Name), "cat", 1, true) and not string.find(string.lower(d.Name), "lit", 1, true) and d.Position.Y < 4000 then
				if not catPart or d.Position.Magnitude < catPart.Position.Magnitude then
					catPart = d
				end
			end
		end
	end
	if catPart then
		local cp = catPart.Position
		shot("hill_cat", cp + v3(6, 2.2, 5), cp + v3(0, 0.2, 0))
	end
	-- Restore
	road.setTravel = origSetTravel
	road.hold = origHold
	road.holds = savedHolds
	if shopModel then
		shopModel.Parent = savedParent
	end
	view = nil
	print("SOLID_LOOKS DONE")
	task.wait(0.4)
end
