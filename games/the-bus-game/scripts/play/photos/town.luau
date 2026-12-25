-- the dry town in the evening, before the storm is near
trip = 1,
friends = 3,
play = function(P)
	P.drive()
	local function views(name)
		P.ask("lead", 95)
		P.set(name, {
			{ v3(-34, 22, 62), v3(14, 4, -60), 52, 0.8 },
			{ v3(-26, 9, 46), v3(8, 6, -60), 56 },
			{ v3(-24, 4, -58), v3(6, 7, 2), 48 },
			{ v3(-70, 26, -10), v3(20, 8, -20), 52 },
		})
	end
	for i = 1, 5 do
		for k = 1, 3 do
			task.wait(3)
			if P.phase() == "road" and P.now().speed > 15 then
				views("town" .. i .. k)
			end
		end
		if P.stop(60) then
			local leg = P.leg()
			P.set("place" .. i .. leg.stop.kind, {
				{ v3(-40, 13, -56), v3(28, 13, -8), 46, 2 },
				{ v3(-6, 7, -58), v3(34, 12, -8), 58 },
				{ v3(6, 5, -44), v3(34, 9, -10), 62 },
				{ v3(26, 8, -56), v3(10, 6, 0), 55 },
			})
			P.drive(70)
		end
	end
end,
