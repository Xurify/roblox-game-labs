--!nocheck
-- Faults one can see (docs/briefs/picture-faults.md), measured on the real figures while they move. alive.luau runs them
local alive = require("./alive")
local likeness = require("./likeness")
local fs = require("@lune/fs")
local Walls = require("../src/shared/Sim/Walls")

return function(t: any)
	local A = alive("src")
	local R, Folk = A.R, A.Folk
	local cf, v3 = R.CFrame.new, R.Vector3.new
	local Town, Fins, Fit = A.req("shared/Town"), A.req("client/Folk/Fins"), A.req("client/Folk/Fit")
	local BusPlan, Bowl, Wears = A.req("shared/BusPlan"), A.req("client/Folk/Bowl"), A.req("client/Folk/Wears")
	local ids = {}
	for id in Town.KIDS do
		table.insert(ids, id)
	end
	table.sort(ids)
	local function kid(id, o)
		local k = Town.KIDS[id]
		local more = o or {}
		more.home = k.home
		return A.new(k.kind, Town.look(id), more)
	end
	local function each(fn) -- one kid of every kind
		local seen = {}
		for _, id in ids do
			local kind = Town.KIDS[id].kind
			if not seen[kind] then
				seen[kind] = true
				fn(id, kind)
			end
		end
	end

	t.test("while it walks, hops, sneezes and wriggles, nothing of a kid in a bowl touches the glass", function()
		local n = 0
		for _, id in { "kid_34", "kid_37", "kid_39", "kid_53", "kid_56" } do
			local lana = id == "kid_56"
			local f = kid(id, { bowl = lana })
			if lana then
				f:bowl(true, nil, true)
			end
			local far, what = 0, ""
			local tick = 0
			local function look()
				tick += 1
				if tick % 4 ~= 0 or math.abs(f.scale.Y - 1) > 0.006 then -- squashed, glass and all
					return
				end
				n += 1
				local glass = f.J.head * Fins.MID
				A.points(f, function(p, joint, name)
					if name == "Fin" or name == "Lop" then
						local d = (p - glass).Magnitude
						if d > far then
							far, what = d, joint
						end
					end
				end, { finL = true, finR = true, head = lana })
			end
			f:place(cf())
			f:walk({ v3(0, 0, -8), v3(6, 0, -8), v3(0, 0, 0) }, nil, 9)
			A.pass({ f }, 4, look)
			f:start("sneeze")
			A.pass({ f }, 2, look)
			f:wave(1)
			A.pass({ f }, 1, look)
			f:want("scared")
			A.pass({ f }, 1.5, look)
			-- thrown about as hard as a bump can
			for _, way in { -1, 1 } do
				for _, w in f.swings do
					if w.d.parent == "head" and not lana then
						w.vx, w.vz = way * 14, way * 14
					end
				end
				A.pass({ f }, 0.4, look)
			end
			t.ok(far > 0.5, id .. ": nothing measured")
			t.ok(far < 0.905, string.format("%s: %s is %.3f from the middle of a glass of 0.92", id, what, far))
			f:destroy()
		end
		t.ok(n > 300, "too few looks: " .. n)
	end)

	t.test("Lana's bowl rises upright, clears her head and comes down over folded ears", function()
		local f = kid("kid_56", { bowl = true })
		f:sit(cf(0, BusPlan.SEAT_Y, 0), true)
		A.pass({ f }, 1)
		f:bowl(true)
		t.eq(f.bit, "airbowl")
		local top, before = 0, nil
		A.pass({ f }, Bowl.LONG + 0.4, function()
			local at = f.J.bowl
			t.ok(at.UpVector.Y > 0.9, "it turns over: " .. at.UpVector.Y)
			local u, head = f.airy.u, f.J.head
			local mid = head:PointToObjectSpace(at * Fins.MID)
			if u < Bowl.OVER then
				-- round the face, not through it
				local nose = v3(0, 0.485, -0.86)
				local gone = (mid - nose).Magnitude
				t.ok(gone > 0.86, string.format("the glass goes through her nose at %.2f: %.2f", u, gone))
			elseif u < Bowl.SITS then
				t.ok(f.airy.worn, "the ears still stand up when it comes down")
				local off = (at * Fins.MID - head * v3(0, 0.3, 0)) * v3(1, 0, 1)
				t.ok(off.Magnitude < 0.35, "it comes down beside her head: " .. off.Magnitude)
			end
			if before then
				t.ok((mid - before).Magnitude < 0.3, "it jumps")
			end
			before = mid
			top = math.max(top, mid.Y)
		end)
		t.ok(top > 2.1, "never over her head: " .. top)
		t.ok(
			f.airy.worn and f.airy.u == 1 and (f.J.bowl.Position - f.J.head.Position).Magnitude < 1e-3,
			"it does not sit"
		)
		f:destroy()
	end)

	t.test("a grown-up pats the cap and never reaches into it", function()
		local n = 0
		for _, q in
			{
				{ "kid_55", "shark", 1 },
				{ "kid_53", "shark", 2 },
				{ "kid_57", "cow", 1 },
				{ "kid_01", "hare", 1 },
			}
		do
			local small = kid(q[1])
			local big = A.new(q[2], q[3], { grown = true, home = small.home })
			big:place(cf())
			small:place(cf(0.95, 0, -1.35)) -- where Ride lets them meet
			A.pass({ big, small }, 1)
			big:pat(small, 3)
			A.pass({ big, small }, 1.5)
			local cap = small.J.cap
			local k = small.rig.capSize or 1
			local paw = big.J.foreR * v3(0, -big.rig.foreLong, 0)
			local over = cap:PointToObjectSpace(paw)
			if v3(over.X, 0, over.Z).Magnitude < 0.75 * k then
				n += 1
				t.ok(
					over.Y > 0.42 * k + 0.12,
					string.format("%s: the paw is %.2f over the band of %s", q[2], over.Y, q[1])
				)
			end
			big:destroy()
			small:destroy()
		end
		t.ok(n >= 3, "nobody reached a cap: " .. n)
	end)

	t.test("whoever sits keeps its tail, bag and ears on its own place", function()
		each(function(id, kind)
			local f = kid(id)
			f:sit(cf(-7.2, BusPlan.SEAT_Y, 0), true)
			A.pass({ f }, 2)
			f.happy = 1
			local wide, back = 0, 0
			local what, which = "", ""
			A.pass({ f }, 1, function()
				A.points(f, function(p, joint)
					local x = math.abs(p.X + 7.2)
					if p.Y < BusPlan.ARM.Y and x > wide then
						wide, what = x, joint
					end
					if p.Z > back then
						back, which = p.Z, joint
					end
				end, { tail = true, brush = true, bag = true, curl = true, quills = true })
			end)
			-- the leather between two places begins 1.11 from the middle of each, the stuffing of the back 0.7 behind it
			t.ok(wide < 1.11, string.format("%s: %s goes %.2f to the side", kind, what, wide))
			t.ok(back < 0.72, string.format("%s: %s goes %.2f back", kind, which, back))
			f:destroy()
		end)
	end)

	t.test("at the window of a row nobody turns to the wall, whoever stands where", function()
		for _, side in { -1, 1 } do
			local f = kid("kid_12")
			local seat = cf(side * 7.2, BusPlan.SEAT_Y, -2.5)
			f:sit(seat, true)
			f.nextNear = math.huge -- nobody else is there
			for _, wish in { "cold", "scared", "none" } do
				f:want(if wish == "none" then nil else wish)
				A.camera.CFrame = cf(side * 14, 5, -3) -- outside, before the window
				A.pass({ f }, 4, function()
					local ahead = f.J.body.LookVector
					t.ok(ahead.X * side < 0.45, string.format("%s: it looks at the wall, %.2f", wish, ahead.X * side))
				end)
			end
			f:destroy()
		end
		A.camera.CFrame = cf(0, 3, -30)
	end)

	t.test("the walkie-talkie stays out of Nika's bowl and scarf, close to her or held out", function()
		for _, q in { { 0, 0 }, { 1, -1 }, { 1, 1 }, { -1, 0 } } do
			local f = kid("kid_53")
			f:sit(cf(0, BusPlan.SEAT_Y, 0), true)
			A.pass({ f }, 0.5)
			f:walkie("hands", true, q[1], q[2])
			A.pass({ f }, 1.5)
			local glass, scarf, n = math.huge, math.huge, 0
			A.pass({ f }, 1.5, function()
				local mid = f.J.head * Fins.MID
				A.points(f, function(p)
					n += 1
					glass = math.min(glass, (p - mid).Magnitude)
					local b = f.J.body:PointToObjectSpace(p)
					local ring = (math.sqrt((b.X / 0.5) ^ 2 + ((b.Z + 0.03) / 0.49) ^ 2) - 1) * 0.5
					scarf = math.min(scarf, math.sqrt(ring ^ 2 + (b.Y - 0.71) ^ 2))
				end, { walkie = true })
			end)
			t.ok(n > 0, "she holds nothing")
			t.ok(glass > 0.93, string.format("lean %d: %.2f from the middle of the glass", q[1], glass))
			t.ok(scarf > 0.15, string.format("lean %d: %.2f from the middle of the wool", q[1], scarf))
			f:destroy()
		end
	end)

	t.test("a kid that draws on the window stands on its bag and hops low, its boots never far from it", function()
		local Sketch = A.req("client/Cosy/Sketch")
		local function run(id, seat, side)
			local f = kid(id)
			f:sit(cf(seat, BusPlan.SEAT_Y, 0), true)
			f.sits = Sketch.pose
			f.sketch = { what = "asks", id = 1, side = side }
			A.pass({ f }, 2)
			local gap, landed = 0, math.huge
			A.pass({ f }, 7, function()
				local boots, bag = math.huge, -math.huge
				A.points(f, function(p, joint)
					if joint == "bag" then
						bag = math.max(bag, p.Y)
					else
						boots = math.min(boots, p.Y)
					end
				end, { bag = true, legL = true, legR = true })
				gap, landed = math.max(gap, boots - bag), math.min(landed, boots - bag)
			end)
			t.ok(gap < 0.5, string.format("%s: %.2f over its bag", id, gap))
			t.ok(landed < 0.12 and landed > -0.35, string.format("%s: comes down %.2f over it", id, landed))
			f:destroy()
		end
		run("kid_12", -7.2, 1)
		run("kid_10", 7.2, -1)
	end)

	t.test("the pencil case lies on the arm between two kids, or on the free place, and in neither of them", function()
		local Sketch, Pencils = A.req("client/Cosy/Sketch"), A.req("client/Cosy/Pencils")
		for _, seat in { 5, 6, 7, 8 } do
			local other = if seat % 2 == 1 then seat + 1 else seat - 1
			local mine, theirs = BusPlan.SEATS[seat].at.Position, BusPlan.SEATS[other].at.Position
			local arm = (mine.X + theirs.X) / 2
			for _, both in { true, false } do
				local at, flat = Sketch.besides(seat, { [seat] = true, [other] = both or nil })
				t.eq(flat, both)
				local low = math.huge
				for _, p in Pencils.case({}, not flat, flat).p do
					local w = at * p
					low = math.min(low, w.Y)
					if both then
						-- 0.75: how far a belly and a bent arm come over
						t.ok(math.abs(w.X - mine.X) > 0.75 and math.abs(w.X - theirs.X) > 0.75, "it lies in a kid")
						t.ok(w.Z - mine.Z < 0.7, "it goes into the back")
					else
						t.ok(math.abs(w.X - mine.X) > 0.9, "it lies in the one who draws")
						t.ok(math.abs(w.X - arm) > 0.19 or w.Y > BusPlan.ARM.Y, "it goes through the arm")
					end
				end
				t.near(low, if both then BusPlan.ARM.Y else BusPlan.SEAT_Y + 0.1, 0.03, "it hangs in the air")
			end
		end
	end)

	-- the sun stands low: a slope of a few degrees is a dark mound (the owner's picture of 26 December 2026)
	t.test("the lawn of a stop ends under the land of the road before it gets steep", function()
		local Yard = A.req("client/Places/Kit/Yard")
		local UNDER = -0.6 -- so far below a stop lies the land beside the road
		local land = Yard.land(0, 6, 0)
		for _, side in { { 40, Yard.X1 }, { -40, Yard.X0 } } do
			local step = if side[2] > 0 then 1 else -1
			local steep, under = 0, false
			for x = side[1], side[2] - step, step do
				local y = land(x, 4)
				if y > UNDER then
					steep = math.max(steep, math.abs(land(x + step, 4) - y))
				else
					under = true
				end
			end
			t.ok(steep < 0.08, `one sees a slope of {steep}`)
			t.ok(under, "it never goes under")
			t.ok(land(side[2], 4) < -8, "its edge is not deep in the ground")
		end
	end)
	t.test("every mailbox has the number and the color of its own house", function()
		local Yard, Marks = A.req("client/Places/Kit/Yard"), A.req("client/Places/Kit/Marks")
		local Street = A.req("client/Places/Spots/Street")
		local real, seen = Yard.mailbox, nil
		Yard.mailbox = function(_, _, colour, mark)
			seen = { colour = colour, mark = mark }
		end
		local n = 0
		-- those who live behind borrowed walls, the dock, and two of the others
		for _, id in { "fam_10", "fam_11", "fam_12", "fam_16", "fam_03", "fam_17" } do
			local home = Town.HOMES[id]
			local colour = R.Color3.fromHex(home.colour)
			seen = nil
			local spot = if id == "fam_16" then A.req("client/Places/Spots/Dock") else Street
			local set = A.req("client/Places/Kit/Craft").set()
			rawset(set, "put", function() end) -- nobody looks at the rest of the house here
			local ok, why = pcall(spot.carve, set, colour, home.mark)
			t.ok(seen, `{id}: no mailbox, {ok} {why}`)
			t.ok(likeness.far(seen.colour, colour) < 1, id .. ": the mailbox has another color")
			if id ~= "fam_16" then -- (the dock writes its own, Spots/Dock)
				t.eq(Marks.text(seen.mark), tostring(home.number), id)
			end
			n += 1
		end
		Yard.mailbox = real
		t.eq(n, 6)
	end)

	t.test("the dock: the road leaves its ground out where the lake is, and one walks on the boards only", function()
		local Dock = A.req("client/Places/Spots/Dock")
		-- a piece of the bank that stays because it sticks out of the place reaches 46 into it
		local S, land = BusPlan.STOP, Dock.land()
		for x = -112, 104, 2 do
			local world = x - 16
			local sure = world > S.z0 + 46 and world < S.z1 - 46
			for z = -70, 10, 2 do
				if land(x, z) < Dock.WATER then
					t.ok(sure, `water at {x}, {z}, where the ground of the road may still lie`)
				end
			end
		end
		local g = Walls.new({ -62, Dock.back, 62, 15 })
		Dock.shut(g)
		t.ok(g:reach(0, 10, 0, -28, 1.5), "nobody gets to the end")
		t.ok(g:reach(0, 10, 8, -24, 1), "nobody gets round the square")
		t.ok(not g:reach(0, 10, 12, 0, 1), "somebody walks on the water")
		t.ok(not g:reach(0, 10, 0, -32, 1), "somebody walks off the end")
	end)

	t.test("every kid has a bag, also with a coat that came later", function()
		for _, id in ids do
			local kind = Town.KIDS[id].kind
			local model = A.req("client/Folk/Kids/" .. string.upper(string.sub(kind, 1, 1)) .. string.sub(kind, 2))
			t.ok(model.jobs(Town.look(id), {}).bag.make(), id)
		end
	end)

	t.test("no two kids look alike: another fur or another coat, seen at a glance", function()
		local pairs_ = 0
		for i, a in ids do
			for j = i + 1, #ids do
				local b = ids[j]
				local p, q = Town.KIDS[a], Town.KIDS[b]
				if p.kind == q.kind then
					pairs_ += 1
					local fur, coat = likeness.kids(Wears.of(p.kind, Town.look(a)), Wears.of(q.kind, Town.look(b)))
					local apart = coat >= 25 or fur >= 25 and p.home ~= q.home
					t.ok(apart, string.format("%s and %s, both %s: fur %.0f, coat %.0f", a, b, p.kind, fur, coat))
				end
			end
		end
		t.ok(pairs_ > 100, "pairs")
	end)
end
