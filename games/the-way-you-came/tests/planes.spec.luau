--!nocheck
-- Nothing flickers: no two faces in one plane, looking the same way, one over the other, where you can see them.
-- The parts come from the real builders. One night per process, beside the endless ones.
local Bricks = require("./bricks")

return function(t, ctx)
	local nights = if ctx.part then { ctx.part } else { 1, 2, 3, 4, 5, 6 }
	for _, n in nights do
		t.test("no two faces fight in the house of night " .. n, function()
			local list = Bricks.house(n)
			t.ok(#list > 1000, "the house is there")
			local fights = Bricks.fights(list)
			local f = fights[1]
			t.eq(
				#fights,
				0,
				if f
					then `{f.w} x {f.h} studs at {f.at}, facing {f.n}: parts of {f.a.Size} and {f.b.Size}, overlaps`
					else "overlaps"
			)
		end)
	end
	if ctx.part == nil or ctx.part == 1 then
		t.test("the search finds a fight when there is one", function()
			local roblox = require("@lune/roblox")
			local V, C = roblox.Vector3, roblox.CFrame
			local function b(x, y, z, w, h, d)
				return { Size = V.new(w, h, d), CFrame = C.new(x, y, z), Transparency = 0 }
			end
			t.eq(#Bricks.fights({ b(0, 0, 0, 2, 2, 2), b(1, 0, 0, 2, 1, 2) }), 2, "front and back")
			t.eq(#Bricks.fights({ b(0, 0, 0, 2, 2, 2), b(2, 0, 0, 2, 2, 2) }), 0, "side by side")
			t.eq(#Bricks.fights({ b(0, 0, 0, 2, 2, 2), b(1, 0, 0, 2, 1, 1.9) }), 0, "one stands out")
			t.eq(#Bricks.fights({ b(0, 0, 0, 2, 2, 2), b(1, 0, 0, 2, 1, 2), b(0, 0, 0, 9, 9, 9) }), 0, "inside a third")
		end)
	end
end
