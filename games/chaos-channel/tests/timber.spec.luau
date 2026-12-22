-- Falling set walls: the push goes away from the mallet, the shadow is where it lands, and there is time to run.
local fs = require("@lune/fs")

local Config = require("../src/shared/Config")
local Fall = require("../src/shared/Sim/Fall")

return function(t, _ctx)
	local C = Config.Timber
	t.test("a wall falls away from whoever hits it", function()
		t.ok(Fall.push(0, 5, 14, C.Reach) == -1, "hit from the front")
		t.ok(Fall.push(0, -5, 14, C.Reach) == 1, "hit from behind")
		t.ok(Fall.push(0, C.Reach + 1, 14, C.Reach) == nil, "out of reach")
		t.ok(Fall.push(20, 3, 14, C.Reach) == nil, "past the end")
	end)
	t.test("only the far side is flattened", function()
		t.ok(Fall.under(0, -8, -1, 14, 15), "standing under it")
		t.ok(not Fall.under(0, 5, -1, 14, 15), "the one who pushed it is safe")
		t.ok(not Fall.under(0, -20, -1, 14, 15), "beyond the top edge")
		t.ok(Fall.between(0, 4, 1, -4, 14), "wall between two people")
		t.ok(not Fall.between(30, 4, 30, -4, 14), "open ground between them")
	end)
	t.test("the shadow leaves time to run out from the middle of the tallest wall", function()
		local land = Fall.landsAt(C)
		t.ok(land >= 0.9 and land <= 1.3, `lands after {land} s`)
		local tallest = 20 -- the moon, in Layout.Props
		t.ok(tallest / 2 <= Config.Combat.WalkSpeed * land, "half a wall is a run you can make")
	end)
	t.test("it tips over once and comes back up", function()
		t.ok(Fall.tip(C, 0) == 0, "starts upright")
		t.ok(math.abs(Fall.tip(C, Fall.landsAt(C) + 2) - math.pi / 2) < 1e-6, "lies flat")
		t.ok(Fall.tip(C, Fall.landsAt(C) + C.DownSeconds + C.RaiseSeconds) < 1e-6, "stands again")
		local worst = 0
		for i = 0, 100 do
			worst = math.max(worst, math.abs(Fall.tip(C, i / 100 * C.WarnSeconds)))
		end
		t.ok(worst < 0.2, "only wobbles during the warning")
	end)
	t.test("every wall that can fall has a size and a two-sided mesh", function()
		local meshes = fs.readFile("src/client/Set/PropMeshes.luau")
		local layout = fs.readFile("src/shared/Layout.luau")
		for kind in C.Kinds do
			t.ok(meshes:find(`\t{kind}Face = `, 1, true), kind .. "Face mesh")
			t.ok(layout:find(`\t{kind} = Vector3.new(`, 1, true), kind .. " size")
		end
	end)
end
