-- the first trip: street, school, the kids inside, filmed for the trailer
trip = 1,
friends = 3,
play = function(P)
	P.drive()
	task.wait(3)
	P.film("town-front", 5, function(k)
		return v3(-30 + 6 * k, 6 + 3 * k, -62 + 6 * k), v3(3, 6, 0), 48
	end)
	P.film("town-back", 5, function(k)
		return v3(-30, 26 - 6 * k, 60 - 6 * k), v3(12, 4, -60), 52
	end)
	P.shoot("town-still", { v3(-26, 7, -58), v3(3, 6, 0), 48, 0.5 })
	for i = 1, 3 do
		if P.stop(70) then
			local kind = P.leg().stop.kind
			task.wait(2)
			P.film(kind .. i, 5, function(k)
				return v3(-36 + 10 * k, 12 - 3 * k, -56), v3(26, 9, -8), 48
			end)
			P.shoot(kind .. i .. "-still", { v3(8, 5, -42), v3(30, 6, -10), 58, 0.5 })
			task.wait(6)
			P.film(kind .. i .. "-inside", 5, function(k)
				return v3(0.5, 5.2, 13 - 4 * k), v3(-0.3, 3.6, -14), 58
			end)
			P.drive(70)
			task.wait(2)
			P.film("ride" .. i, 4, function(k)
				return v3(0.3, 4.8, -9 + 2 * k), v3(0, 3.4, 8), 62
			end)
			P.shoot("ride" .. i .. "-still", { v3(0.3, 4.9, -8), v3(0, 3.4, 8), 62, 0.4 })
		end
	end
end,
