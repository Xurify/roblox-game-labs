-- Same-spot looks capture across all 6 required scenes:
-- title, workshop, first road, first stop, storm wave, and boat (trip 6).
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local me = Players.LocalPlayer
	while not me:GetAttribute("Ready") do
		task.wait(0.1)
	end
	local client = me:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	local Ride = require(client.Ride)
	local ask = RS:WaitForChild("Remotes", 20).Ask
	local gui = me:WaitForChild("PlayerGui", 20)
	local cam = workspace.CurrentCamera
	local v3 = Vector3.new

	-- Wait for title and full outside road (so before/after compare complete worlds)
	local t0 = os.clock()
	while os.clock() - t0 < 35 do
		local go = gui:FindFirstChild("Go", true)
		local full = me:GetAttribute("OutsideFull")
		if go and me:GetAttribute("Outside") ~= nil and (full == true or os.clock() - t0 > 20) then
			break
		end
		task.wait(0.1)
	end
	task.wait(1.2)
	Lab.shot("01_title")

	-- Enter workshop
	for _ = 1, 12 do
		if Ride.playing then
			break
		end
		local go = gui:FindFirstChild("Go", true)
		if go and go:IsA("GuiButton") and Lab.shown(go) then
			Lab.click(go)
		else
			print("LAB_CMD key E 0.07")
		end
		task.wait(0.4)
	end
	task.wait(1.5)
	local hold = nil
	RunService:BindToRenderStep("SpeedLooks", 3000, function()
		if hold then
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = CFrame.lookAt(hold[1], hold[2])
			cam.FieldOfView = hold[3] or 70
		end
	end)
	local function snap(name, from, to, fov, waitSec)
		hold = { from, to, fov }
		task.wait(waitSec or 0.9)
		Lab.shot(name)
	end

	-- 02 Workshop
	snap("02_workshop", v3(20, 6, -42), v3(-2, 6, -6), 68, 1.0)
	-- 03 Workshop inside bus
	snap("02b_bus_inside", v3(0, 5.2, -16), v3(0, 4.5, 16), 72, 0.7)

	-- 04 First road (jump road deterministically so before/after match exactly)
	local road = Ride.kit and Ride.kit.road
	local world = workspace:FindFirstChild("World")
	local shop = world and world:FindFirstChild("Place_workshop")
	if shop then
		shop.Parent = nil
	end
	if road and road.jump then
		Ride.view(false)
		if shop then
			shop.Parent = nil
		end
		pcall(function()
			road:jump("HILL", 14, 2400, 600)
		end)
		snap("03_first_road", v3(-3.6, 6.2, -17.2), v3(0, 4.8, -90), 70, 1.5)
		snap("03b_first_road_ext", v3(24, 9, -46), v3(0, 5, -6), 66, 1.0)
	end

	-- 05 First stop (Shelter)
	local Places = require(client.Places)
	if Places and Places.new and Ride.kit then
		local ok, place = pcall(Places.new, Ride.kit, { kind = "shelter", place = "shelter", level = "dry", waiting = {} }, nil)
		if ok and place and place.model then
			place.model:PivotTo(CFrame.identity)
			pcall(function()
				road:jump("HILL", 14, 2400, 1200)
			end)
			snap("04_first_stop", v3(3.4, 4.8, -16), v3(32, 3.0, -17), 70, 1.8)
			pcall(function()
				place:destroy()
			end)
		end
	end

	-- 06 Storm wave
	if Ride.hear then
		pcall(Ride.hear, "wave", { on = true })
	end
	if road and road.setLight then
		pcall(function()
			road:setLight(1)
		end)
	end
	snap("05_storm_wave", v3(-3.6, 6.2, -17.2), v3(0, 4.8, -90), 70, 2.0)

	-- 07 Boat (trip 6)
	ask:FireServer("test", "trip", 6)
	task.wait(1.2)
	if shop then
		shop.Parent = nil
	end
	if road and road.setLight then
		pcall(function()
			road:setLight(0)
		end)
	end
	if Ride.hear then
		pcall(Ride.hear, "wave", { on = false })
	end
	local bus = Ride.kit and Ride.kit.bus
	if bus and bus.mode then
		pcall(function()
			bus:mode("boat", 1)
		end)
	end
	snap("06_boat", v3(28, 10, -44), v3(0, 4, -6), 66, 2.0)

	RunService:UnbindFromRenderStep("SpeedLooks")
	Lab.log("LOOKS_DONE")
end
