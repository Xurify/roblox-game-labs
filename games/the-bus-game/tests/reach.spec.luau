-- Fuzz test: tries to grab every item from 500 positions inside and outside the bus.
-- Baseline before Reach: 1,181 server grab-throughs and 8 client clear() leaks across 9,995 blocked trials.
-- Target: zero grabs through a wall, floor, roof or closed door, with legitimate grabs intact.
local Plain = require("./plain")
local Reach = require("../src/shared/Sim/Reach")
local Rng = require("../src/shared/Sim/Rng")
local Trip = require("../src/shared/Sim/Trip")
local BusPlan = Plain.BusPlan

local HALF, LONG = BusPlan.WIDTH / 2, BusPlan.LENGTH / 2

local function generatePositions(seed: number, count: number)
	local rng = Rng.new(seed)
	local list = {}
	for i = 1, count do
		local bucket = i % 7
		local position
		if bucket == 0 then
			-- Outside left wall
			position = vector.create(-HALF - 0.8 - rng:next() * 4.5, -1.5, -LONG + rng:next() * (2 * LONG))
		elseif bucket == 1 then
			-- Outside right wall (including beside doorway)
			position = vector.create(HALF + 0.8 + rng:next() * 4.5, -1.5, -LONG + rng:next() * (2 * LONG))
		elseif bucket == 2 then
			-- Outside front wall
			position = vector.create(-HALF + rng:next() * (2 * HALF), -1.5, -LONG - 0.8 - rng:next() * 4.5)
		elseif bucket == 3 then
			-- Outside back wall
			position = vector.create(-HALF + rng:next() * (2 * HALF), -1.5, LONG + 0.8 + rng:next() * 4.5)
		elseif bucket == 4 then
			-- On roof / upper deck
			position = vector.create(
				-HALF + 1 + rng:next() * (2 * HALF - 2),
				BusPlan.ROOF_Y + rng:next() * 1.0,
				-LONG + 2 + rng:next() * (2 * LONG - 4)
			)
		elseif bucket == 5 then
			-- Underneath the floor
			position = vector.create(
				-HALF + 1 + rng:next() * (2 * HALF - 2),
				-2.5 - rng:next() * 1.5,
				-LONG + 2 + rng:next() * (2 * LONG - 4)
			)
		else
			-- Inside the bus
			position =
				vector.create(-HALF + 1.2 + rng:next() * (2 * HALF - 2.4), 0, -LONG + 2 + rng:next() * (2 * LONG - 4))
		end
		table.insert(list, position)
	end
	return list
end

local ITEMS = {
	{ job = "ext:101", at = BusPlan.THINGS[1], kind = "extinguisher" },
	{ job = "blanket", at = BusPlan.BLANKETS.Position, kind = "blanket" },
	{ job = "mop", at = BusPlan.BROOM.Position, kind = "mop" },
	{ job = "broom", at = BusPlan.BROOM.Position, kind = "broom" },
	{ job = "mug:1", at = BusPlan.MUGS[1], kind = "mug1" },
	{ job = "mug:2", at = BusPlan.MUGS[2], kind = "mug2" },
	{ job = "damp:1", at = BusPlan.SEATS[1].at.Position, kind = "damp" },
	{
		job = "rack",
		at = (BusPlan.SEATS[1].at.Position + BusPlan.SEATS[2].at.Position) / 2,
		kind = "rack",
	},
	{ job = "box", at = BusPlan.LOST_BOX.Position, kind = "box" },
	{ job = "curtain:3", at = BusPlan.WINDOWS[3].at.Position, kind = "curtain" },
	{ job = "window:3", at = BusPlan.WINDOWS[3].at.Position, kind = "window" },
	{ job = "grab:1", at = BusPlan.SEATS[1].at.Position, kind = "grab_kid" },
	{ job = "mess:1", at = vector.create(0, 0, 10), kind = "mess" },
	{ job = "wave:99", at = BusPlan.CARD_SPOTS[2], kind = "wave_outside" },
}

return function(t)
	t.test("zero grabs through a wall, floor, roof or closed door across 500 positions", function()
		local positions = generatePositions(42, 500)
		local plan, secret = Plain.Sample.show()
		local serverThrough = 0
		local clientThrough = 0
		local blockedTrials = 0

		for _, doorOpen in { false, true } do
			for _, pos in positions do
				local eye = pos + vector.create(0, 4.9, 0)
				for _, spec in ITEMS do
					local blocked = not Reach.canReach(BusPlan, pos, spec.at, doorOpen, false)
					if not blocked then
						continue
					end
					blockedTrials += 1
					-- Client check: both eye and feet checks must reject
					if
						Reach.clear(BusPlan, eye, spec.at, doorOpen, false)
						and Reach.canReach(BusPlan, pos, spec.at, doorOpen, false)
					then
						clientThrough += 1
					end

					local crew = { { user = 1, animal = "bear", stripe = 1, at = pos } }
					local trip = Trip.new(plan, secret, crew, { bus = BusPlan, now = 10, seed = 5 })
					trip.leg = 1
					trip.phase = if spec.kind == "wave_outside" then "stop" else "road"
					trip.door = doorOpen
					trip.mugs = { 1, 1 }
					trip.cups = 6
					trip.rack = { dry = 4, hang = {}, damp = { 1 }, asideTill = 0, told = 0, most = 4 }
					trip.mess = { { id = 1, at = vector.create(0, 0, 10) } } :: any
					trip.windows[3].open = true
					trip.riders[1] = {
						rider = { id = 1, kid = "kid_01", kind = "hare", look = 1, home = "fam_01" },
						seat = 1,
						mood = 0.8,
						since = 0,
						busy = 0,
					} :: any
					if spec.kind == "wave_outside" then
						trip.spots = {
							[2] = {
								w = {
									rider = { id = 99, kid = "kid_02", kind = "fox", look = 2, home = "fam_01" },
									card = {},
								},
								since = 0,
								stopped = false,
							},
						}
						trip.queue = {}
					end
					trip:place(1, pos)
					if spec.kind == "rack" then
						trip.members[1].item = "wet"
					elseif spec.kind == "box" then
						trip.members[1].item = "alien"
						trip.members[1].itemId = trip.aliens[1].id
						trip.aliens[1].mode = "held"
						trip.aliens[1].by = 1
					end

					local succeeded = false
					if spec.kind == "mess" then
						trip:act(1, "hold", "mess:1", true)
						succeeded = trip.holds["mess:1"] ~= nil
					else
						local beforeItem = trip.members[1].item
						local beforeCurtain = trip.windows[3].curtain
						local beforeOpen = trip.windows[3].open
						local beforeSticky = trip.members[1].sticky
						local beforeBoxed = trip.boxed
						local beforeHang = #trip.rack.hang
						local beforeRiders = trip.riders[99] ~= nil
						trip:act(1, "use", spec.job)
						if spec.kind == "curtain" then
							succeeded = trip.windows[3].curtain ~= beforeCurtain
						elseif spec.kind == "window" then
							succeeded = trip.windows[3].open ~= beforeOpen
						elseif spec.kind == "grab_kid" then
							succeeded = trip.members[1].sticky > beforeSticky
						elseif spec.kind == "box" then
							succeeded = trip.boxed > beforeBoxed
						elseif spec.kind == "rack" then
							succeeded = #trip.rack.hang > beforeHang
						elseif spec.kind == "wave_outside" then
							succeeded = trip.riders[99] ~= nil and not beforeRiders
						else
							succeeded = trip.members[1].item ~= beforeItem
						end
					end
					if succeeded then
						serverThrough += 1
					end
				end
			end
		end

		t.ok(blockedTrials > 9000, "expected >9000 blocked trials, got " .. blockedTrials)
		t.eq(serverThrough, 0, "server allowed grab-throughs: " .. serverThrough)
		t.eq(clientThrough, 0, "client allowed grab-throughs: " .. clientThrough)
	end)

	t.test("legitimate grabs inside the bus and outside through the open door still work", function()
		-- Inside aisle to every interior fixture
		local aisle = vector.create(0, 0, 18)
		t.ok(Reach.canReach(BusPlan, aisle, BusPlan.THINGS[1], false, false), "extinguisher from inside")
		t.ok(Reach.canReach(BusPlan, aisle, BusPlan.MUGS[1], false, false), "mug from inside")
		t.ok(Reach.canReach(BusPlan, vector.create(0, 0, -10), BusPlan.BLANKETS.Position, false, false), "blanket")
		t.ok(Reach.canReach(BusPlan, vector.create(0, 0, -10), BusPlan.WINDOWS[1].at.Position, false, false), "window")
		-- Outside step to card spots
		t.ok(Reach.canReach(BusPlan, BusPlan.STEP_OUT.Position, BusPlan.CARD_SPOTS[2], true, false), "wave from step")
		-- Inside doorway to card spot: allowed when door open, blocked when closed
		t.ok(Reach.canReach(BusPlan, BusPlan.IN, BusPlan.CARD_SPOTS[2], true, false), "wave through open door")
		t.ok(not Reach.canReach(BusPlan, BusPlan.IN, BusPlan.CARD_SPOTS[2], false, false), "blocked by closed door")
		-- Outside back wall to extinguisher inside: always blocked
		t.ok(
			not Reach.canReach(BusPlan, vector.create(-3.2, -1.5, 25.5), BusPlan.THINGS[1], true, false),
			"back wall blocks extinguisher"
		)
		-- Roof to extinguisher inside: always blocked
		t.ok(
			not Reach.canReach(BusPlan, vector.create(-3.2, BusPlan.ROOF_Y, 22.6), BusPlan.THINGS[1], true, false),
			"roof blocks extinguisher"
		)
		-- Under floor to extinguisher inside: always blocked
		t.ok(
			not Reach.canReach(BusPlan, vector.create(-3.2, -2.5, 22.6), BusPlan.THINGS[1], true, false),
			"floor blocks extinguisher"
		)
		-- Outside left to outside right through bus: blocked
		t.ok(
			not Reach.canReach(BusPlan, vector.create(-11, 2, 0), vector.create(11, 2, 0), true, false),
			"cannot reach across bus hull"
		)
	end)
end
