-- the drowned town, filmed for the trailer
trip = 11,
friends = 3,
play = function(P)
	P.drive()
	if P.till(function() return P.now().state.mode == "dive" end, 60) then
		P.log("STATE", "mode", P.now().state.mode)
	else
		P.log("STATE", "never dived", P.now().state.mode)
	end
	task.wait(4)
	for i = 1, 2 do
		P.film("dive-front" .. i, 5, function(k)
			return v3(-28 + 5 * k, 6 + 3 * k, -54 + 6 * k), v3(3, 6, 0), 52
		end)
		P.shoot("dive-still" .. i, { v3(-25, 7, -52), v3(3, 6, 0), 52, 0.5 })
		P.film("dive-back" .. i, 5, function(k)
			return v3(30 - 6 * k, 14, 50), v3(-4, 6, -30), 54
		end)
		P.film("dive-seat" .. i, 4, function(k)
			return v3(-5.2 + 0.4 * k, 5.9, -17.2), v3(0, 5.2, -60), 68
		end)
	end
end,
