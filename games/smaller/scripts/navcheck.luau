local Room = require("../src/shared/Sim/Room")
local Town = require("../src/shared/Sim/Town")
local Nav = require("../src/shared/Sim/Nav")
for _, d in
	{ {}, { drawers = true, ruler = true }, { biscuit = true }, { drawers = true, ruler = true, biscuit = true } }
do
	local w = Room.world(d, Town.solids())
	for _, h in { 2, 2.6 } do
		local t = os.clock()
		local n = Nav.build(w, h, 452, 0, 150, 3)
		local lost = 0
		local ex = {}
		for _, q in n.nodes do
			if q.cost == math.huge then
				lost += 1
				if #ex < 12 then
					table.insert(ex, `{q.x},{q.y},{q.z}`)
				end
			end
		end
		local s = Nav.at(n, 58, 0, 85)
		print(h, #n.nodes, "lost", lost, "from start", s and s.cost, os.clock() - t, table.concat(ex, " "))
		local q, k = s, 0
		local line = {}
		while q and q.to do
			if k % 12 == 0 then
				table.insert(line, `{q.x},{math.floor(q.y * 10) / 10},{q.z}`)
			end
			k += 1
			q = n.nodes[q.to]
		end
		if h == 2 then
			print(table.concat(line, "  "))
		end
	end
end
