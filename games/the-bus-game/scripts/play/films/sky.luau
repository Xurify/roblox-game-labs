-- the sky stage, filmed for the trailer
trip = 16,
friends = 3,
play = function(P)
	P.drive()
	P.till(function() return P.phase() == "road" and P.now().speed > 20 end, 60)
	P.film("sky-start", 5, function(k)
		return v3(-30 + 6 * k, 9 + 3 * k, -62 + 10 * k), v3(2, 7, 0), 50
	end)
	P.till(function() return P.now().state.mode == "air" end, 25)
	task.wait(5)
	for i = 1, 2 do
		P.film("sky-front" .. i, 5, function(k)
			return v3(40 - 10 * k, 40 - 6 * k, -70 + 6 * k), v3(-2, 14, 4), 54
		end)
		P.film("sky-back" .. i, 5, function(k)
			return v3(44 - 10 * k, 30 - 6 * k, 62 - 6 * k), v3(-4, 13, -30), 56
		end)
		P.shoot("sky-still" .. i, { v3(-44, 12, -70), v3(0, 15, 0), 54, 0.5 })
		P.film("sky-seat" .. i, 4, function(k)
			return v3(-5.2 + 0.4 * k, 5.9, -17.2), v3(0, 5.2, -60), 68
		end)
	end
end,
