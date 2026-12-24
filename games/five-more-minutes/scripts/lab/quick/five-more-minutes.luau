-- One question at a time: the shapes in a row, seen in the light of the dream.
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
	local Things = require(client.Look.Things)
	local Make = require(client.Look.Make)
	local Kinds = require(game.ReplicatedStorage.Shared.Sim.Things)
	local t0 = os.clock()
	while Watch.phase ~= "home" and os.clock() - t0 < 90 do
		task.wait()
	end
	Lab.log("HOME after", string.format("%.1f", os.clock()))
	task.wait(2)
	Lab.shot("home")
	Lab.key("E", 0.08)
	while Watch.phase ~= "dream" and os.clock() - t0 < 120 do
		task.wait()
	end
	t0 = os.clock()
	Things.prepare()
	Lab.log("THINGS took", string.format("%.2f", os.clock() - t0))
	local cam = workspace.CurrentCamera
	game:GetService("RunService"):UnbindFromRenderStep("Evening")
	for page = 0, 2 do
		local shown = {}
		for i = 1, 5 do
			local kind = Kinds.list[page * 5 + i]
			if kind then
				local m = Things.build(kind.id)
				Make.move(m, CFrame.new(Watch.origin + Vector3.new((i - 3) * 7, 40, 60)) * CFrame.Angles(0, 0.5, 0))
				m.Parent = workspace
				table.insert(shown, m)
			end
		end
		cam.CFrame = CFrame.lookAt(Watch.origin + Vector3.new(0, 44, 38), Watch.origin + Vector3.new(0, 39.5, 60))
		cam.FieldOfView = 50
		task.wait(1)
		Lab.shot("things-" .. page + 1)
		task.wait(0.3)
		for _, m in shown do
			m:Destroy()
		end
	end
end
