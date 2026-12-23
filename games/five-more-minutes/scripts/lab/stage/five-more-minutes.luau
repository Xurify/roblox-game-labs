-- The first look over the dream, again and again: the end of the way down, then the land from where you stand, in several
-- directions. Quick: about a minute. Change `tries` to compare light side by side in one run.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local Eye = require(client.Eye)
	local ask = game.ReplicatedStorage:WaitForChild("Remotes", 20):WaitForChild("Ask", 20)
	local t0 = os.clock()
	while Watch.phase ~= "home" and os.clock() - t0 < 90 do
		task.wait()
	end
	Lab.log("HOME after", string.format("%.1f", os.clock()))
	ask:FireServer("turn", 180)
	task.wait(2.5)
	Lab.shot("home")
	Lab.key("E", 0.08)
	while Watch.phase ~= "fall" and os.clock() - t0 < 120 do
		task.wait()
	end
	local f0 = os.clock()
	for i, s in { 4.4, 5.2, 6, 6.8 } do
		while os.clock() - f0 < s do
			task.wait()
		end
		task.spawn(Lab.shot, "sink-" .. i)
	end
	while Watch.phase ~= "dream" and os.clock() - t0 < 140 do
		task.wait()
	end
	task.wait(0.6)
	local function look(name, yaw, pitch, far)
		Eye.yaw, Eye.pitch, Eye.far = yaw, pitch or -0.2, far or 15
		task.wait(0.9)
		Lab.shot(name)
	end
	look("north", 0, -0.12)
	look("lamp", 0.55, -0.02)
	look("west", 1.5, -0.12)
	look("south", 3.14, -0.12)
	look("east", -1.4, -0.12)
	look("near", 0.4, -0.8, 12)
	local L = game:GetService("Lighting")
	local air, grade = L:FindFirstChildOfClass("Atmosphere"), L:FindFirstChildOfClass("ColorCorrectionEffect")
	local rgb = Color3.fromRGB
	local tries = {
		{ L, "Brightness", 2 },
		{ L, "Brightness", 5 },
		{ L, "OutdoorAmbient", rgb(110, 116, 200) },
		{ air, "Density", 0.1 },
		{ air, "Density", 0.3 },
		{ grade, "TintColor", rgb(230, 236, 255) },
	}
	game:GetService("RunService").RenderStepped:Wait()
	for i, q in tries do
		local was = q[1][q[2]]
		local c = q[1]:GetPropertyChangedSignal(q[2]):Connect(function()
			if q[1][q[2]] ~= q[3] then
				q[1][q[2]] = q[3]
			end
		end)
		q[1][q[2]] = q[3]
		Lab.log("try", i, q[2], tostring(q[3]))
		look("try-" .. i, 0.35, -0.1)
		c:Disconnect()
		q[1][q[2]] = was
	end
	Lab.log("fps", Lab.fps(3))
end
