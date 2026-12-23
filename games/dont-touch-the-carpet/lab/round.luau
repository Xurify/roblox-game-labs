-- Goes through all scenes twice, the way somebody does who presses the keys 1 to 8, and counts what is missing.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Stage = require(client:WaitForChild("Stage", 20))
	local Scenes = require(client:WaitForChild("Scenes", 20))
	for round = 1, 2 do
		for _, name in Scenes.list do
			Stage.ask = name
			local t = os.clock()
			while (Stage.scene ~= name or not Stage.ready or Stage.ask) and os.clock() - t < 60 do
				task.wait(0.05)
			end
			local scene = workspace:FindFirstChild("Scene")
			local n = 0
			for _, d in if scene then scene:GetDescendants() else {} do
				if d:IsA("MeshPart") then
					n += 1
				end
			end
			Lab.log("round", round, name, "mesh parts", n)
			task.wait(0.7)
			if round == 2 then
				Lab.shot("round-" .. name)
			end
		end
	end
end
