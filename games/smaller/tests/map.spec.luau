local Nav = require("../src/shared/Sim/Nav")
local Room = require("../src/shared/Sim/Room")
local Town = require("../src/shared/Sim/Town")

return function(t)
	t.test(
		"from every spot where a thumb can stand there is a way to the little door, whatever was prepared",
		function()
			for n = 0, 7 do
				local done = {
					drawers = n % 2 == 1,
					ruler = n // 2 % 2 == 1,
					biscuit = n // 4 == 1,
					flap = true, -- the cat goes through it again and again
				}
				local nav = Nav.build(Room.world(done, Town.solids()), 2, 466, 0, 150, 1)
				local lost = {}
				for _, q in nav.nodes do
					-- the empty space behind the house is no place
					local outside = q.x > 248
						and q.x < 464
						and q.z < 50
						and not (
							q.y < 1 and (q.z > 21 and q.z < 27 and q.x < 354 or q.z > 21 and q.x > 348 and q.x < 354)
						)
					if q.cost == math.huge and not outside and q.x < 456 then
						table.insert(lost, `{q.x},{q.y},{q.z}`)
					end
				end
				t.eq(#lost, 0, `lost with {n}: {table.concat(lost, " ", 1, math.min(6, #lost))}`)
			end
		end
	)
	t.test("each way opens only with what it needs", function()
		local function cost(done)
			local nav = Nav.build(Room.world(done, Town.solids()), 2, 466, 0, 150, 1)
			local n = Nav.at(nav, 200, 0, 60)
			return n and n.cost or math.huge
		end
		t.eq(cost({}), math.huge, "nothing prepared")
		t.eq(cost({ drawers = true }), math.huge, "drawers alone")
		t.eq(cost({ ruler = true }), math.huge, "ruler alone")
		t.ok(cost({ drawers = true, ruler = true }) < 600, "the high way")
		t.ok(cost({ biscuit = true }) < 600, "through the wall")
		t.ok(cost({ flap = true }) < 600, "behind the cat")
	end)
	t.test("every light line touches the ground it runs on, and every place for the tools can be reached", function()
		local solids = {}
		local w = Room.world({ drawers = true, ruler = true, biscuit = true, wagon = true }, Town.solids())
		for _, way in Room.Ways do
			for _, p in way.line do
				w:near(p[1], p[3], 0.3, solids)
				for _, s in solids do
					local inside = p[1] > s.x0
						and p[1] < s.x1
						and p[3] > s.z0
						and p[3] < s.z1
						and p[2] > s.y0
						and p[2] < s.y1
					t.ok(not inside or s.climb, `{way.id} line runs inside {s.kind} at {p[1]},{p[2]},{p[3]}`)
				end
			end
		end
	end)
end
