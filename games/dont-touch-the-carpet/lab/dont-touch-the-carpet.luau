-- Takes the pictures named in PLAN. A line: scene, frozen second, picture name, optional other camera.
local PLAN = {
	{ "first", 0.4, "first-a" },
	{ "first", 4.9, "first-b" },
	{ "first", 5.6, "first-c" },
	{ "first", 5.6, "first-1p", { eye = Vector3.new(-8, 7.6, 15.8), look = Vector3.new(0, 1.5, -4), fov = 78 } },
}
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Stage = require(client:WaitForChild("Stage", 20))
	local last = nil
	for _, p in PLAN do
		if last ~= p[1] then
			last = p[1]
			Stage.ask = p[1]
			local t = os.clock()
			while (Stage.scene ~= p[1] or not Stage.ready or Stage.ask) and os.clock() - t < 60 do
				task.wait(0.05)
			end
			task.wait(1.2)
			Stage.frozen = nil
			local sum = 0
			for _ = 1, 20 do
				task.wait()
				sum += Stage.cost
			end
			Lab.log(p[1], "carpet ms per frame", string.format("%.2f", sum / 20 * 1000), "triangles", Stage.triangles)
		end
		Stage.frozen, Stage.view = p[2], p[4]
		task.wait(0.35)
		Lab.shot(p[3])
	end
end
