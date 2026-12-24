-- Takes the pictures named in PLAN. A line: scene, frozen second, picture name, optional other camera.
local V = Vector3.new
local EYES = { eye = V(-8.2, 8, 16.2), look = V(3, 1.5, -4), fov = 76, first = true }
local PLAN = {
	{ "title", 1, "1-title" },
	{ "first", 4.8, "2-first" },
	{ "first", 4.4, "2-b" },
	{ "first", 4.8, "2-eyes", EYES },
	{ "throw", 0.2, "3-throw" },
	{ "friends", 0.5, "4-friends" },
	{ "bell", 0.8, "5-bell" },
	{ "lift", 0.5, "6-lift" },
	{ "firstday", 4.8, "7-second-look" },
}
if game:GetService("UserInputService").TouchEnabled then
	PLAN = { { "first", 4.8, "8-phone" } }
end
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Stage = require(client:WaitForChild("Stage", 20))
	local Carpet = require(client:WaitForChild("Carpet", 20))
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
			-- what the live carpet costs, first with sleeping patches, then working out every corner
			local ms = {}
			for k, lazy in { true, false } do
				Carpet.lazy = lazy
				local list = {}
				for n = 1, 24 do
					task.wait()
					if n > 4 then
						table.insert(list, Stage.cost * 1000)
					end
				end
				table.sort(list)
				ms[k] = list[10]
			end
			Carpet.lazy = true
			Lab.log(
				p[1],
				Stage.triangles,
				"triangles, middle ms per frame",
				string.format("%.1f, all %.1f", ms[1], ms[2])
			)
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
