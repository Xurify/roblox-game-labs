-- trip 16 from outside and from the seat, to lay beside docs/pictures/blimp
trip = 16,
friends = 3,
play = function(P)
	P.drive()
	-- until the bus really is what this trip is about
	local ok = P.till(function()
		local mode = P.now().state.mode
		return P.phase() == "road" and mode ~= "drive" and mode ~= "dry" and mode ~= "boat" and P.now().speed > 20
	end, 90)
	P.log("STATE", "mode", P.now().state.mode, ok)
	task.wait(4)
	for i = 1, 2 do
		P.set("blimp" .. i, {
			{ v3(-34, 10, -58), v3(2, 8, 0), 52, 0.6 },
			{ v3(30, 7, -52), v3(-2, 8, 0), 52, 0.4 },
			{ v3(-40, 26, 50), v3(4, 6, -40), 52, 0.4 },
			{ v3(-5.2, 5.9, -17.4), v3(0, 5, -60), 70, 0.4 },
			{ v3(0.6, 5.6, 12), v3(-0.4, 3.4, -14), 58, 0.4 },
		})
		if P.stop(60) then
			P.set("blimpstop" .. i, { { v3(-26, 9, -56), v3(24, 8, -8), 54, 1.5 }, { v3(8, 5, -40), v3(30, 6, -12), 60, 0.4 } })
			P.drive(60)
			task.wait(3)
		end
	end
end,
