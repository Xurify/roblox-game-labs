-- houses seen from the boat, and the flooded street
trip = 7,
friends = 3,
play = function(P)
	P.drive()
	for i = 1, 7 do
		if P.stop(80) then
			local kind = P.leg().stop.kind
			P.ask("lead", 30)
			P.set("dock" .. i .. kind, {
				{ v3(-40, 11, -52), v3(24, 8, -8), 48, 1.6 },
				{ v3(-8, 5, -50), v3(20, 6, -10), 58 },
				{ v3(13, 5, -26), v3(28, 3.4, -13), 58 },
				{ v3(2, 5.4, -12), v3(20, 3.6, -16.6), 62 },
			})
			P.till(function() return P.phase() == "road" end, 60)
			P.drive(60)
			task.wait(3)
			P.set("sail" .. i, {
				{ v3(-50, 30, 50), v3(10, 0, -50), 50 },
				{ v3(-26, 4, -56), v3(4, 5, 4), 48 },
				{ v3(26, 5, -56), v3(-3, 5, 4), 50 },
				{ v3(-28, 11, 46), v3(8, 4, -40), 55 },
			})
		end
	end
end,
