-- The rows of the bus: everybody can be seen, everything can be reached, nobody sits in a bench or gets stuck between two
local fs = require("@lune/fs")
local Crews = require("../src/shared/Sim/Crews")
local Plain = require("./plain")
local Reach = require("../src/shared/Sim/Reach")
local Walls = require("../src/shared/Sim/Walls")
local P = Plain.BusPlan
local v3 = vector.create

local EYE = 4.9 -- Hands.EYE above Roblox's own: a standing crew animal
local HEAD, AHEAD = 3.17, 0.83 -- the middle of the head of the smallest seated kid over the floor, and before its place
local WISH = 5.05 -- as low as a wish ever hangs in the bus (Ui/Over)
local ROOM = 0.8 -- half as wide as a kid with its elbows

-- the boxes of the server's bus (Body): what is folded up is never bigger than what is down
local function floor()
	local g = Walls.new({ -10, -26, 10, 26 })
	for _, b in P.benches() do
		g:block(b.x0, b.z0, b.x1, b.z1)
	end
	g:block(-10, -26, -8.7, 26)
	g:block(8.7, -26, 10, 26)
	g:block(-10, 23.7, 10, 26)
	g:block(-10, -26, 10, -21)
	g:block(P.TEA.X - 2.1, 20.9, P.TEA.X + 2.1, 23.5)
	g:block(P.BLANKETS.X - 2.1, -14.1, P.BLANKETS.X + 2.1, -12.7)
	g:block(P.CASE.X - 0.75, -14.55, P.CASE.X + 0.75, -13.49)
	g:block(P.LOST_BOX.X - 1.6, 18.8, P.LOST_BOX.X + 1.6, 22.4)
	return g
end

-- does the line from a to b meet the back of a bench?
local function hidden(a, b): boolean
	for _, k in P.benches() do
		if k.high < P.BENCH.TOP then
			continue
		end
		for _, z in { k.z0, k.z1 } do
			if (a.Z - z) * (b.Z - z) < 0 then
				local at = a + (b - a) * ((z - a.Z) / (b.Z - a.Z))
				if at.X > k.x0 and at.X < k.x1 and at.Y < k.high then
					return true
				end
			end
		end
	end
	return false
end
-- how many of all looks from the aisle, up to two rows before and behind, do not arrive
local function lost(high: number): (number, number)
	local n, all = 0, 0
	for i = 1, 18 do
		local s = P.SEATS[i].at.Position
		for x = -2, 2 do
			for dz = -13, 13, 0.5 do
				local z = s.Z + dz
				if z > -14 and z < 20.5 then
					all += 1
					n += if hidden(v3(x, EYE, z), v3(s.X, high, s.Z - AHEAD)) then 1 else 0
				end
			end
		end
	end
	return n, all
end

return function(t)
	t.test("the aisle keeps 6.4 studs, and the carpet lies in it", function()
		for _, b in P.benches() do
			local inner = math.min(math.abs(b.x0), math.abs(b.x1))
			t.ok(inner * 2 >= 6.4, "aisle " .. inner * 2)
			t.ok(inner >= P.AISLE_X - 1e-6, "a bench stands on the free floor")
			t.ok(math.max(math.abs(b.x0), math.abs(b.x1)) <= P.INNER_X, "a bench stands in the wall")
		end
		local wide = tonumber(
			string.match(
				fs.readFile("src/client/Bus/Inside/Fittings.luau"),
				"local x, z = %(i / cols %- 0.5%) %* ([%d.]+)"
			)
		)
		t.ok(wide and wide + 0.4 < P.AISLE_X * 2, "carpet " .. tostring(wide))
	end)
	t.test("no back hides a kid or its wish, from two rows away either", function()
		for what, high in { head = HEAD, wish = WISH } do
			local n, all = lost(high)
			t.ok(all > 4000, "looked only " .. all .. " times")
			t.eq(n, 0, what .. " hidden")
		end
		-- the check can fail: with the backs of the mock-up it does
		local was = P.BENCH.TOP
		P.BENCH.TOP = 4.6
		local n = lost(HEAD)
		P.BENCH.TOP = was
		t.ok(n > 500, "backs of 4.6 hide only " .. n)
	end)
	t.test("the driver sees every kid over the backs in the mirror", function()
		-- the stage of Bus/Mirror: each row stands so far back that all five have the same distance on the glass
		local source = fs.readFile("src/client/Bus/Mirror.luau")
		local cam = tonumber(string.match(source, "local CAM_Y, HALF = ([%d.]+)")) or 0
		local first, less = string.match(source, "FAR%[r%] = (%d+) / %(1 %- ([%d.]+) %* %(r %- 1%)%)")
		t.ok(cam > 6 and first and less, "the numbers of the mirror have moved")
		for r = 2, 5 do
			local mine = tonumber(first) / (1 - tonumber(less) * (r - 1)) - AHEAD
			local before = tonumber(first) / (1 - tonumber(less) * (r - 2))
			for _, z in { before + P.BENCH.BACK, before + P.BENCH.END } do
				local y = cam + (HEAD - cam) * z / mine
				t.ok(y > P.BENCH.TOP, string.format("row %d: %.2f", r, y))
			end
		end
	end)
	t.test("everybody looks ahead and has a place of their own on the bench", function()
		for n = 1, 18 do
			local s, o = P.SEATS[n], P.SEATS[if n % 2 == 1 then n + 1 else n - 1]
			local at = s.at.Position
			t.near(at.Z, P.ROW_Z[s.row], 1e-6, "seat " .. n)
			t.eq(s.bench, o.bench)
			t.ok(vector.magnitude(at - o.at.Position) >= ROOM * 2 + 0.5, "two on one lap: " .. n)
			local mid = if s.side == "L" then -P.BENCH.X else P.BENCH.X
			t.ok(math.abs(at.X - mid) + ROOM <= P.BENCH.WIDE / 2, "an elbow in the cheek: " .. n)
			t.ok(math.abs(at.X) + ROOM <= P.INNER_X, "an elbow in the wall: " .. n)
			t.ok(P.BENCH.BACK >= 0.9 and P.BENCH.FRONT <= -1.2, "no room for a school bag or for legs")
			local window = n % 2 == 1
			t.eq(math.abs(at.X) > math.abs(o.at.Position.X), window, "odd numbers sit at the window")
		end
	end)
	t.test("on foot from the door to every place, and back out from between the rows", function()
		-- an animal is two wide: so much and a bit is free between the board behind the driver, the rows and the counter
		local edges = { -12.7 }
		for _, b in P.benches() do
			if b.x0 < 0 then
				table.insert(edges, if b.high < P.BENCH.TOP then b.z0 else b.z1)
			end
		end
		table.insert(edges, 20.9)
		t.eq(#edges, 12)
		for i = 1, #edges, 2 do
			t.ok(edges[i + 1] - edges[i] >= 2.25, "too narrow before row " .. (i + 1) / 2)
		end
		local size = Walls.SIZE
		Walls.SIZE = 0.25 -- finer than for the houses: between the rows it is narrower
		local g = floor()
		for n = 1, 18 do
			local way = P.way(n)
			local last, aisle = way[#way], way[#way - 1]
			t.ok(g:reach(P.IN.X, P.IN.Z, last.X, last.Z, 0.75), "nobody gets to seat " .. n)
			t.ok(g:reach(last.X, last.Z, 0, 19, 0.75), "stuck between the rows at " .. n)
			t.ok(math.abs(last.X - P.SEATS[n].at.Position.X) < 1e-6 and aisle.X == 0, "seat " .. n)
			-- a kid that walks this way never touches a bench
			for i = 2, #way - 1 do
				for k = 0, 40 do
					local at = way[i] + (way[i + 1] - way[i]) * (k / 40)
					for _, b in P.benches() do
						t.ok(
							at.X < b.x0 - 0.7 or at.X > b.x1 + 0.7 or at.Z < b.z0 - 0.7 or at.Z > b.z1 + 0.7,
							"through a bench on the way to " .. n
						)
					end
				end
			end
		end
		g:block(-3.3, -5.9, 3.3, -5.4)
		t.ok(not g:reach(0, -13, 0, 19, 0.75), "the check does not see a barrier")
		Walls.SIZE = size
	end)
	t.test("every window, seat, leak and thing is in reach from the aisle", function()
		local ride = fs.readFile("src/client/Ride.luau")
		local from = string.find(ride, "for n, w in if within then state.windows", 1, true) :: number
		local till = string.find(ride, 'add("wipe"', from, true) :: number
		local range, count = math.huge, 0
		for r in string.gmatch(string.sub(ride, from, till), "range = (%d+)") do
			range, count = math.min(range, tonumber(r) :: number), count + 1
		end
		t.ok(count >= 5, "ranges of the windows found: " .. count)
		local function near(at, most: number, what: string)
			local feet = P.stand(at)
			t.ok(math.abs(feet.X) <= 3.91, what)
			-- as in Hands.step: from the hips, height counts less
			local d = (at - (feet + v3(0, 2.8, 0))) * v3(1, 0.4, 1)
			t.ok(vector.magnitude(d) < most, string.format("%s: %.1f of %.1f", what, vector.magnitude(d), most))
			t.ok(Reach.canReach(P, feet, at, false, false), what .. " is behind a wall")
		end
		for n, w in P.WINDOWS do
			near(w.at.Position, range, "window " .. n)
		end
		for n = 1, 18 do
			near(P.SEATS[n].at.Position + v3(0, 0.3, 0), 6, "seat " .. n)
		end
		for n, at in P.LEAKS do
			near(at, 8, "leak " .. n)
		end
		for n, at in P.THINGS do
			near(at + v3(0, 1.4, 0), 7.5, "thing " .. n)
		end
	end)
	t.test("leaks and loose things are between the rows, not in a bench", function()
		for _, list in { P.LEAKS, P.THINGS } do
			for n, at in list do
				for _, b in P.benches() do
					t.ok(
						at.X < b.x0 - 0.4 or at.X > b.x1 + 0.4 or at.Z < b.z0 - 0.4 or at.Z > b.z1 + 0.4,
						n .. " is in bench " .. b.bench
					)
				end
			end
		end
	end)
	t.test("an empty bench fills up from the window, and what is spilt can be wiped", function()
		local alone, spilt = 0, 0
		for seed = 1, 6 do
			Crews.play({
				bus = P,
				sample = Plain.Sample.plan,
				styles = { "careful", "careless" },
				trips = 3,
				seed = seed * 17,
				from = 3,
				hear = function(e, run)
					local d = e[2]
					if e[1] == "board" and d.seat % 2 == 0 then
						local taken = false
						for _, r in run.trip.riders do
							taken = taken or r.seat == d.seat - 1
						end
						for _, m in run.trip.members do
							taken = taken or m.seat == d.seat - 1
						end
						taken = taken or run.trip:lies()[d.seat - 1] ~= nil -- something lies there
						t.ok(taken, "somebody sits at the aisle and the window is free: " .. d.seat)
						alone += 1
					elseif e[1] == "mess" and not d.seat then
						t.ok(math.abs(d.at.X) <= 3.91, "a puddle at x " .. d.at.X)
						if d.at.Z > P.ROW_Z[1] and d.at.Z < P.ROW_Z[5] then
							t.ok(math.abs(d.at.X) + 1.05 <= P.AISLE_X, "a puddle under a bench: x " .. d.at.X)
							spilt += 1
						end
					end
				end,
			})
		end
		t.ok(alone > 3, "second places taken: " .. alone)
		t.ok(spilt > 0, "nothing was spilt between the rows")
	end)
end
