--!nocheck
-- A standing bus: the player reaches both ends of it, and a stop that was called late never slides over the pavement
return function(t)
	local fake = require("../scripts/start/fake")(1280, 760, { world = true })

	t.test("the invisible edge of every stop leaves the whole bus free", function()
		local Solid = fake.req("client/Solid")
		local seen = 0
		for name, edge in Solid.EDGE do
			seen += 1
			t.ok(edge.Max.Y >= 26, `{name}: ends {edge.Max.Y} to the back, the bus ends at 24`)
			t.ok(edge.Min.Y <= -26, `{name}: ends {edge.Min.Y} to the front`)
			t.ok(edge.Min.X <= -9 and edge.Max.X >= 9, `{name}: {edge.Min.X} to {edge.Max.X} across`)
		end
		t.ok(seen >= 10, `{seen} stops`)
	end)

	t.test("a late stop comes up at its own spot and never slides along the road", function()
		local Road = fake.req("client/Road")
		local CFrame = fake.env.CFrame
		local asked, heights = {}, {}
		local place = { s = 300, late = 1, still = false, parts = {}, homes = { CFrame.identity }, frames = {} }
		local road = {
			sink = 0,
			sinkTo = 0,
			speed = 46,
			frame = CFrame.identity,
			scene = {
				path = {
					pose = function(_, s)
						table.insert(asked, s)
						return CFrame.new(0, 0, -s)
					end,
				},
			},
		}
		for i = 1, 90 do
			Road.ride(road, place, true, 100 + i, 1 / 60)
			table.insert(heights, place.frames[1].Y)
		end
		for _, s in asked do
			t.ok(s == 300, `it was laid at {s}, its spot is 300`)
		end
		t.ok(heights[1] < -40, `it starts under the ground: {heights[1]}`)
		for i = 2, #heights do
			t.ok(heights[i] >= heights[i - 1], "it only goes up")
		end
		t.ok(math.abs(heights[#heights]) < 0.001, `and is there after 1.5 s: {heights[#heights]}`)
	end)
end
