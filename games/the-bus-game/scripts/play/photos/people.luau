-- the hall with Marge, Lou and the stove, then the boss and Nikita on the bus
trip = 5,
friends = 3,
aboard = false,
play = function(P)
	local hall = {
		{ v3(20, 8, -34), v3(34, 7.4, -46.2), 34 },
		{ v3(26, 8, -32), v3(34, 7.6, -46.2), 34 },
		{ v3(27, 4, -24), v3(37, 3, -31.6), 40 },
		{ v3(29, 3.4, -31), v3(37, 2.6, -31.6), 44 },
		{ v3(20, 5, 16), v3(37, 3, 4), 52 },
		{ v3(24, 7, -8), v3(37, 2.4, 10), 58 },
		{ v3(27, 3, 24), v3(35, 1.4, 10), 55 },
	}
	P.set("hall", hall)
	P.aboard(true)
	P.drive()
	P.ask("boss", "nikita")
	for i = 1, 3 do
		P.stop(60)
		P.drive(60)
		P.ask("ride")
		local d = P.hear("boss", 14, function(d) return d.step == "check" end)
		if d then
			task.wait(1.5)
			for _, name in { "heron", "nikita" } do
				for _, m in workspace:GetDescendants() do
					if m:IsA("Model") and string.find(string.lower(m.Name), name) then
						P.log("VISITOR", m:GetFullName(), tostring(m:GetPivot().Position))
					end
				end
			end
			P.set("boss" .. i, {
				{ v3(0, 6.4, 18), v3(0, 4.6, -14), 45 },
				{ v3(-3, 6, -19), v3(1, 4.6, 6), 60 },
				{ v3(4, 6, 6), v3(0, 5, -8), 55 },
			})
		end
	end
	-- to the end of the trip: the mist, the gate, the report, the break
	for _ = 1, 8 do
		local leg = P.leg()
		if leg and leg.stop.kind == "workshop" then
			break
		end
		P.stop(60)
		P.drive(60)
	end
	P.ask("skip")
	for i = 1, 5 do
		P.set("gate" .. i, {
			{ v3(-24, 7, -64), v3(6, 7, -4), 52, 0.1 },
			{ v3(10, 14, 52), v3(2, 7, -40), 50, 0.1 },
			{ v3(24, 5, -56), v3(-2, 7, 0), 50, 0.1 },
		})
	end
	P.till(function() return P.phase() == "workshop" end, 40)
	task.wait(4)
	P.set("break", hall)
	P.set("break2", { { v3(30, 9, -44), v3(4, 7, 6), 60 }, { v3(-26, 8, -40), v3(12, 7, 8), 62 }, { v3(24, 7, 30), v3(4, 6, -12), 62 } })
end,
