-- What the live carpet costs with fewer corners, and what that looks like. Writes the numbers to the log.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Stage = require(client:WaitForChild("Stage", 20))
	local Carpet = require(client:WaitForChild("Carpet", 20))
	local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared", 20):WaitForChild("Config", 20))
	-- Roblox lowers its own graphics when a machine is busy; the picture means nothing without this number
	local function level(): string
		local ok, n = pcall(function()
			return (settings() :: any).Rendering.AutoFRMLevel
		end)
		return tostring(ok and n)
	end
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
		-- the lab draws more slowly than the game thinks, so only count the frames that were drawn
		local until_ = os.clock() + 20
		while #all < 45 and os.clock() < until_ do
			Carpet.sent = 0
			task.wait()
			if Carpet.sent > 0 then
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
				all[#all // 2],
				all[1],
				sent[#sent // 2]
			)
		)
		Stage.frozen = 4.8
		task.wait(2)
		Lab.log("graphics level", level())
		Lab.shot("cell-" .. tostring(cell))
	end
end
