-- One picture of every place in the chosen look: bash scripts/photos.sh lookall 900 scripts/play/photos/lookall.luau
-- Goes from trip to trip by itself. What does not come within its time is written down as MISSING and the route goes on.
trip = 1,
friends = 3,
aboard = false,
play = function(P)
	local OUT = { v3(-34, 22, 62), v3(14, 4, -60), 52, 0.4 }
	local BUS = { v3(-34, 10, -58), v3(2, 8, 0), 52, 0.3 }
	local SEAT = { v3(-5.2, 5.9, -17.4), v3(0, 5, -60), 70, 0.3 }
	local AISLE = { v3(0, 6.2, 9), v3(0, 4.4, -12), 70, 0.3 }
	local PLACE = { v3(-6, 7, -58), v3(34, 12, -8), 58, 0.8 }
	local HALL = {
		{ v3(30, 9, -44), v3(4, 7, 6), 60, 0.4 },
		{ v3(24, 7, 30), v3(4, 6, -12), 62, 0.3 },
		{ v3(24, 5, 8), v3(37, 2.2, 8), 62, 0.3 },
	}
	local function missing(what)
		P.log("LOOK", "MISSING", what)
	end
	local function trip(n)
		P.ask("trip", n)
		task.wait(3)
		P.aboard(true)
		if not P.drive(60) then
			missing("trip " .. n)
			return false
		end
		return true
	end
	P.set("workshop", HALL)
	for _, n in { 1, 2, 4 } do
		if trip(n) then
			task.wait(3)
			P.set("t" .. n .. "-road", { OUT, BUS, SEAT })
			for i = 1, 3 do
				if not P.stop(60) then
					missing("stop " .. i .. " of trip " .. n)
					break
				end
				local s = P.leg().stop
				P.set("t" .. n .. "-" .. s.kind .. tostring(s.home or ""), { PLACE, AISLE })
				P.drive(60)
				task.wait(3)
				P.set("t" .. n .. "-road" .. i, { OUT })
			end
		end
	end
	if trip(5) then
		P.stop(60)
		P.drive(60)
		local near = {
			tree = { v3(-13, 5, -66), v3(2, 3.4, -30), 52, 0.3 },
			mud = { v3(-13, 5, -62), v3(2, 2.6, -28), 52, 0.3 },
			tyre = { v3(28, 4, -30), v3(8, 3.4, -5), 48, 0.3 },
			boil = { v3(13, 4, -46), v3(-0.5, 3.6, -25), 48, 0.3 },
		}
		for _, id in { "tree", "mud", "tyre", "boil" } do
			P.drive(60)
			P.ask("lead", 40)
			P.ask(if id == "tree" or id == "mud" then "trouble" else "break", id)
			if P.till(function() return P.phase() == "trouble" or P.now().state.work end, 25) then
				task.wait(1.2)
				P.set(id, { near[id] })
			else
				missing(id)
			end
		end
		P.drive(60)
		P.ask("station")
		if P.till(function() return P.phase() == "trouble" end, 25) then
			task.wait(2)
			P.set("petrol", { { v3(0, 7, -56), v3(17, 8, 4), 55, 0.3 }, { v3(29, 4, -14), v3(14, 4, 6), 58, 0.3 } })
		else
			missing("petrol")
		end
		P.drive(60)
		P.ask("danger", "fire")
		if P.hear("danger", 25, function(d) return d.step ~= "sign" end) then
			P.set("fire", { { v3(3.2, 6, 11), v3(-5.6, 3.6, 21), 62, 0.2 } })
		else
			missing("fire")
		end
		P.ask("lead", 10)
		task.wait(5)
		P.set("storm", { OUT, SEAT, AISLE, { v3(-60, 22, -80), v3(10, 14, 30), 50, 0.3 } })
	end
	for _, q in { { 11, "dive" }, { 16, "blimp" } } do
		if trip(q[1]) then
			local there = P.till(function()
				local mode = P.now().state.mode
				return P.phase() == "road" and mode ~= "drive" and mode ~= "dry" and mode ~= "boat" and P.now().speed > 20
			end, 90)
			if there then
				task.wait(4)
				P.set(q[2], { BUS, { v3(30, 7, -52), v3(-2, 8, 0), 52, 0.3 }, OUT, SEAT, AISLE })
				if P.stop(60) then
					P.set(q[2] .. "stop", { { v3(-26, 9, -56), v3(24, 8, -8), 54, 1.5 } })
				end
			else
				missing(q[2])
			end
		end
	end
end,
