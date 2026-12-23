-- Takes the pictures named in PLAN. A line: scene, frozen second, picture name, optional other camera.
local V = Vector3.new
local PLAN = {
	{ "title", 1, "1-title" },
	{ "first", 1.5, "2-first-a" },
	{ "first", 1.95, "2-first-b" },
	{ "first", 2.3, "2-first-c" },
	{ "throw", 0.2, "3-throw" },
	{ "friends", 0.5, "4-friends" },
	{ "bell", 0.8, "5-bell" },
	{ "lift", 0.5, "6-lift" },
	{ "firstday", 1.95, "7-day" },
	{
		"firstday",
		1.95,
		"7-day-nosky",
		nil,
		function()
			for _, d in workspace:GetDescendants() do
				if d.Name == "Sky" then
					d:Destroy()
				end
			end
		end,
	},
	{
		"firstday",
		1.95,
		"7-day-high",
		{ eye = Vector3.new(0, 60, 20), look = Vector3.new(0, 0, 0), fov = 60 },
		function()
			for _, d in workspace:GetDescendants() do
				if d.Name == "ceiling" then
					d:Destroy()
				end
			end
			local L = game:GetService("Lighting")
			print("LAB_LOG", tostring(L:GetSunDirection()), L.ClockTime, L.Brightness, L.GlobalShadows)
		end,
	},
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
		if p[5] then
			p[5]()
			task.wait(0.4)
		end
		Lab.shot(p[3])
	end
end
