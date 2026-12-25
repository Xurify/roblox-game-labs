-- the flooded town
trip = 6,
friends = 3,
play = function(P)
	P.drive()
	P.till(function() return P.now().state.mode == "boat" end, 40)
	local change = {
		{ v3(20, 5, -44), v3(1, 1, -6), 50, 2 },
		{ v3(-22, 5, -44), v3(1, 1, -6), 50 },
	}
	P.set("change", change)
	task.wait(4)
	for i = 1, 5 do
		P.set("float" .. i, {
			{ v3(26, 6, -58), v3(-2, 4, -2), 48 },
			{ v3(-26, 4, -56), v3(4, 5, 4), 48 },
			{ v3(-24, 12, 58), v3(4, 4, -20), 50 },
			{ v3(-50, 30, 50), v3(10, 0, -50), 50 },
			{ v3(2, 5.6, 8), v3(9, 5, -10), 60 },
		})
		if i % 2 == 0 and P.stop(60) then
			P.set("dock" .. i .. P.leg().stop.kind, {
				{ v3(12, 4, -26), v3(28, 2.4, -14), 50, 2 },
				{ v3(-46, 14, -50), v3(30, 10, -6), 45 },
				{ v3(28, 8, -52), v3(12, 4, -6), 52 },
			})
			P.drive(60)
		else
			task.wait(4)
		end
	end
end,
