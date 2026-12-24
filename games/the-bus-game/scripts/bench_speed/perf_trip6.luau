-- Perf route for trip 6 (boat mode): jumps to trip 6, presses Play, drives out onto the flooded road.
-- Compatible with lab/perf.py.
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local Players = game:GetService("Players")
	local me = Players.LocalPlayer
	while not me:GetAttribute("Ready") do
		task.wait(0.1)
	end
	local client = me:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	local Ride = require(client.Ride)
	local BusPlan = require(RS:WaitForChild("Shared", 20).BusPlan)
	local ask = RS:WaitForChild("Remotes", 20).Ask
	local gui = me:WaitForChild("PlayerGui", 20)
	for _ = 1, 20 do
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
	ask:FireServer("test", "trip", 6)
	task.wait(1.5)
	local cam = workspace.CurrentCamera
	local down = {}
	local function hold(k, on)
		if (down[k] or false) ~= on then
			down[k] = on
			print("LAB_CMD " .. (on and "keydown " or "keyup ") .. k)
		end
	end
	local began = os.clock()
	local lastE = 0
	while os.clock() - began < 85 do
		task.wait(0.05)
		local st = Ride.now()
		if not st or not st.state then
			continue
		end
		local phase = st.state.phase
		if phase == "workshop" then
			local r = Lab.root()
			local target = BusPlan.DRIVER.Position + Vector3.new(0, 2, -2)
			if r then
				local d = Vector3.new(target.X - r.Position.X, 0, target.Z - r.Position.Z)
				cam.CFrame = CFrame.lookAt(cam.CFrame.Position, Vector3.new(target.X, cam.CFrame.Position.Y - 0.5, target.Z))
				if d.Magnitude < 5.5 then
					hold("W", false)
					if os.clock() - lastE > 0.8 then
						lastE = os.clock()
						print("LAB_CMD key E 0.07")
					end
				else
					hold("W", true)
				end
			end
		elseif phase == "road" then
			hold("W", false)
			local x = st.x or 0
			hold("A", x > 0.14)
			hold("D", x < -0.14)
			cam.CFrame = CFrame.lookAt(cam.CFrame.Position, Vector3.new(-3.6, 4.2, -60))
		elseif phase == "stop" then
			hold("W", false)
			hold("A", false)
			hold("D", false)
		end
	end
	for k in down do
		hold(k, false)
	end
	Lab.log("PERF_TRIP6_DONE")
end
