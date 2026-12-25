-- the storm wave, the kids at the kerb, and the covered bridge
trip = 2,
friends = 3,
play = function(P)
	P.drive()
	P.ask("wave")
	P.drive()
	P.ask("lead", 14)
	local wave = {
		{ v3(-24, 4, -64), v3(6, 11, 20), 56, 0.6 },
		{ v3(26, 4, -60), v3(-3, 11, 20), 56 },
		{ v3(-60, 22, -80), v3(10, 14, 30), 50 },
		{ v3(-34, 22, 62), v3(14, 4, -60), 52 },
	}
	for i = 1, 6 do
		P.set("wave" .. i, wave)
		local s = P.now()
		for _ = 1, 2 do
			local d = P.hear("board", 7)
			if d then
				P.set("kerb" .. i, { { v3(27, 4, -31), v3(11, 3, -14), 52, 0.02 }, { v3(6, 6, -9), v3(15, 1, -17), 62, 0.02 } })
				break
			end
		end
	end
	P.hear("gate", 40)
	for i = 1, 4 do
		P.set("bridge" .. i, { { v3(-14, 6, -60), v3(3, 7, 0), 60, 0.1 }, { v3(-9, 8, 44), v3(2, 6, -50), 62, 0.1 } })
	end
end,
