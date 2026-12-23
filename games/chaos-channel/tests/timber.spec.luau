-- Falling set walls: the push goes away from the mallet, the shadow is where it lands, and there is time to run.
local fs = require("@lune/fs")

local Config = require("../src/shared/Config")
local Domino = require("../src/shared/Sim/Domino")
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
	t.test("one bonk takes the whole countdown run and the wall at the end", function()
		local layout = fs.readFile("src/shared/Layout.luau")
		local h = tonumber(layout:match("Count = Vector3%.new%([%d%.]+, ([%d%.]+)")) :: number
		local spots = Domino.run(Domino.Plan, 0)
		t.ok(#spots == Domino.Plan.count + 1 and spots[#spots].n == 0, "nine cards and a wall")
		local total = 0
		for i = 1, #spots - 1 do
			local a, b = spots[i], spots[i + 1]
			local yaw = math.rad(a.yaw)
			local dx, dz = b.x - a.x, b.z - a.z
			local ahead = dx * math.sin(yaw) + dz * math.cos(yaw)
			local aside = math.abs(dx * math.cos(yaw) - dz * math.sin(yaw))
			local touch = Fall.touches(Fall.timing(C, true, i - 1), h, ahead)
			t.ok(touch ~= nil and aside < 2, `piece {i} reaches the next one`)
			total += touch or 99
		end
		t.ok(total > 1.5 and total < 4, `the run takes {total} s`)
	end)
	t.test("a run is the same shape wherever it is turned", function()
		local a, b = Domino.run(Domino.Plan, 0), Domino.run(Domino.Plan, 120)
		for i in a do
			local ra, rb = a[i].x ^ 2 + a[i].z ^ 2, b[i].x ^ 2 + b[i].z ^ 2
			t.ok(math.abs(ra - rb) < 1e-3, "same distance from the middle")
		end
		t.ok(Domino.distance(a[1], 4, a[1].x, a[1].z) < 1e-6, "on the spot")
	end)
	t.test("a card leans on the next one and never lies in it", function()
		local cfg = Fall.timing(C, true, 1)
		local rest = Fall.tip(cfg, Fall.landsAt(cfg) + 2)
		t.ok(rest < math.pi / 2 - 0.1 and rest > math.pi / 2 - 0.3, "leaning")
		t.ok(Fall.touches(cfg, 10, 11) == nil, "too short to reach")
	end)
end
