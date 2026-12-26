-- the flooded town, filmed for the trailer
trip = 6,
friends = 3,
play = function(P)
	P.drive()
	P.till(function() return P.now().state.mode == "boat" end, 100)
	local road = require(game:GetService("Players").LocalPlayer.PlayerScripts.Client.Road) :: any
	P.till(function() return road.now.scene ~= nil end, 60)
	P.film("boat-change", 5, function(k)
		return v3(24 - 4 * k, 6 + k, -48), v3(0, 3, -6), 50
	end)
	task.wait(2)
	P.film("boat-front", 5, function(k)
		return v3(-30 + 5 * k, 5 + 4 * k, -60 + 6 * k), v3(3, 5, 0), 50
	end)
	P.shoot("boat-still", { v3(-26, 6, -56), v3(4, 6, 0), 50, 0.5 })
	P.film("boat-back", 5, function(k)
		return v3(-46 + 12 * k, 28 - 4 * k, 54), v3(8, 2, -40), 52
	end)
	if P.stop(60) then
		P.film("boat-stop", 5, function(k)
			return v3(-40 + 8 * k, 12 - 2 * k, -54), v3(26, 9, -8), 50
		end)
		P.shoot("boat-stopstill", { v3(-34, 11, -56), v3(24, 9, -8), 50, 0.5 })
	end
end,
