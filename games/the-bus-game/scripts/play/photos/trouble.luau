-- a tree, a tyre, a hot engine, mud, petrol, a fire
trip = 5,
friends = 3,
play = function(P)
	P.drive()
	P.stop(60)
	P.till(function() return P.phase() == "road" end, 60)
	P.drive(60)
	local at = {
		tree = { { v3(-13, 5, -66), v3(2, 3.4, -30), 52 }, { v3(15, 3.4, -62), v3(-1, 4, -28), 55 }, { v3(-13, 6, -30), v3(3, 1, -42), 58 }, { v3(10, 3, -50), v3(-3, 1.4, -37), 55 } },
		mud = { { v3(-13, 5, -62), v3(2, 2.6, -28), 52 }, { v3(15, 3.4, -58), v3(-1, 3, -28), 55 }, { v3(11, 4, -48), v3(-3, 0.6, -36), 55 } },
		tyre = { { v3(28, 4, -30), v3(8, 3.4, -5), 48 }, { v3(21, 2.4, 5), v3(9, 1.6, -7), 50 }, { v3(23, 3, -16), v3(9.5, 1.4, -6), 48 } },
		boil = { { v3(13, 4, -46), v3(-0.5, 3.6, -25), 48 }, { v3(-13, 5, -46), v3(0.5, 3.6, -25), 48 }, { v3(3, 3, -48), v3(0, 3.8, -25), 46 } },
	}
	for _, id in { "tree", "tyre", "mud", "boil" } do
		P.drive(60)
		P.ask("lead", 40)
		P.ask(if id == "tree" or id == "mud" then "trouble" else "break", id)
		if P.till(function() return P.phase() == "trouble" or P.now().state.work end, 25) then
			task.wait(1.2)
			P.set(id .. "1", at[id])
			P.set(id .. "2", at[id])
		end
	end
	P.drive(60)
	P.ask("station")
	if P.till(function() return P.phase() == "trouble" end, 25) then
		task.wait(2)
		P.set("petrol", { { v3(0, 7, -56), v3(17, 8, 4), 55 }, { v3(29, 4, -14), v3(14, 4, 6), 58 }, { v3(-30, 12, -50), v3(14, 9, 4), 50 } })
	end
	for i = 1, 3 do
		P.drive(60)
		P.ask("danger", "fire")
		local d = P.hear("danger", 25, function(d) return d.step ~= "sign" end)
		P.set("fire" .. i, { { v3(3.2, 6, 11), v3(-5.6, 3.6, 21), 62, 0.2 }, { v3(3.2, 6, 11), v3(-5.6, 3.6, 21), 62, 0.4 }, { v3(-1, 5, 11), v3(-5, 4, 21), 62, 0.2 }, { v3(3.2, 6, 11), v3(-5.6, 3.6, 21), 62, 0.3 } })
		task.wait(4)
	end
end,
