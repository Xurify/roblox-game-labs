	do -- one line a second: the phase, the engine's counters, the longest frame and the longest heartbeat (background building)
		local St: any = game:GetService("Stats")
		local me = game:GetService("Players").LocalPlayer
		local longest, beat, builders = 0, 0, 0
		local last = os.clock()
		game:GetService("RunService").PostSimulation:Connect(function()
			local now = os.clock()
			longest = math.max(longest, now - last)
			beat = math.max(beat, St.HeartbeatTime)
			builders += St.HeartbeatTime
			last = now
		end)
		task.spawn(function()
			local client = me:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
			while not me:GetAttribute("Ready") do
				task.wait(0.1)
			end
			print(string.format("TL ready %.1f", Lab.time()))
			local mesh = require(client.Kit.Mesh)
			local pace = require(client.Kit.Pace)
			local full = false
			while true do
				task.wait(1)
				local phase = "?"
				pcall(function()
					phase = require(client.Ride).now().state.phase
				end)
				if not full and me:GetAttribute("OutsideFull") then
					full = true
					print(string.format("TL outside full %.1f", Lab.time()))
				end
				print(string.format("TL %.0f|%s|scene %d|shadow %d|ui %d|triScene %d|triShadow %d|frame %.0f|beat %.0f|busy %.0f|pieces %d|line %d|hurry %s|built %.0f|late %d|long %.0f", Lab.time(), phase, St.SceneDrawcallCount, St.ShadowsDrawcallCount, St.UI2DDrawcallCount, St.SceneTriangleCount, St.ShadowsTriangleCount, longest * 1000, beat * 1000, builders * 1000, mesh.spent.pieces, pace.waiting(), tostring(pace.hurry), pace.spent.work * 1000, pace.spent.late, pace.spent.longest * 1000))
				pace.spent.work, pace.spent.late, pace.spent.longest = 0, 0, 0
				longest, beat, builders = 0, 0, 0
			end
		end)
	end
