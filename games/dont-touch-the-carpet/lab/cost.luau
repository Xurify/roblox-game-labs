-- What the live carpet costs with fewer corners, and what that looks like. Writes the numbers to the log.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Stage = require(client:WaitForChild("Stage", 20))
	local Carpet = require(client:WaitForChild("Carpet", 20))
	local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared", 20):WaitForChild("Config", 20))
	for k, cell in { 0.55, 0.8, 1.1 } do
		Config.Carpet.cell = cell
		-- another scene in between, so the room is built again
		for _, name in if k == 1 then { "first" } else { "bell", "first" } do
			Stage.ask = name
			local t = os.clock()
			while (Stage.scene ~= name or not Stage.ready or Stage.ask) and os.clock() - t < 60 do
				task.wait(0.05)
			end
		end
		task.wait(1.5)
		Stage.frozen = nil
		local all, sent = {}, {}
		for n = 1, 60 do
			Carpet.sent = 0
			task.wait()
			if n > 5 then
				table.insert(all, Stage.cost * 1000)
				table.insert(sent, Carpet.sent * 1000)
			end
		end
		table.sort(all)
		table.sort(sent)
		Lab.log(
			string.format(
				"one corner every %.2f studs: %d triangles, middle %.1f ms per frame, best %.1f, of that handing over %.1f",
				cell,
				Stage.triangles,
				all[28],
				all[1],
				sent[28]
			)
		)
		Stage.frozen = 4.8
		task.wait(0.4)
		Lab.shot("cell-" .. tostring(cell))
	end
end
