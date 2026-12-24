trip = 3,
friends = 3,
play = function(P)
	P.drive()
	P.ask("trouble", "tree")
	P.till(function() return P.phase() == "trouble" end, 20)
	task.wait(5)
	P.set("tree", {
		{ v3(-14, 5, -72), v3(1, 4, -28), 48 },
		{ v3(16, 4, -66), v3(-1, 5, -24), 48 },
		{ v3(-26, 8, -40), v3(2, 3, -36), 45 },
	})
	for _, id in { "tyre", "boil" } do
		P.drive(60)
		P.ask("break", id)
		P.till(function() return P.phase() ~= "road" or P.now().speed < 2 end, 20)
		task.wait(5)
		P.set(id, {
			{ v3(34, 5, -34), v3(3, 4.6, -9), 40 },
			{ v3(20, 6, -64), v3(0.5, 5, -24), 40 },
			{ v3(24, 4, -8), v3(8, 3, -6), 45 },
		})
	end
	P.drive(60)
	P.ask("danger", "fire")
	P.hear("spray", 25)
	P.set("fire", { { v3(1.5, 5.6, 10.5), v3(-6, 5.4, 22), 54, 0.2 }, { v3(5, 6, 13), v3(-5, 4, 21), 60 } })
	P.drive(30)
	P.ask("wave")
	for i = 1, 4 do
		P.set("wave" .. i, {
			{ v3(-22, 5, -62), v3(4, 12, 20), 58, 1.5 },
			{ v3(30, 6, -58), v3(-2, 13, 20), 58 },
			{ v3(24, 3.4, -46), v3(8, 13, 10), 58 },
			{ v3(-50, 20, -70), v3(6, 12, 30), 50 },
		})
	end
end,
