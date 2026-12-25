-- cards, a fake that is stopped, home, and a sleeper walked to the door
trip = 3,
friends = 2,
play = function(P)
	P.drive()
	P.stop(90)
	P.set("shelter", { { v3(-34, 9, -52), v3(28, 10, -8), 50, 0.6 }, { v3(-4, 5, -48), v3(30, 8, -12), 58 } })
	local function cards(name)
		P.set(name, {
			{ v3(11.6, 3, -16.2), v3(19, 0.5, -16), 58, 0.1 },
			{ v3(13.5, 1.6, -23.5), v3(19.5, 0.9, -15), 55, 0.1 },
			{ v3(23.5, 2.6, -25), v3(16, 1.2, -15), 55, 0.1 },
		})
	end
	cards("cards")
	task.spawn(function()
		for n = 1, 3 do
			local d = P.hear("refuse", 240, function(d) return d.fake end)
			if d then
				P.set("goo" .. n, {
					{ v3(23.5, 3, -25), v3(15.5, 1.6, -15), 55, 0.02 },
					{ v3(23.5, 3, -25), v3(15.5, 1.6, -15), 55, 0.25 },
					{ v3(21, 3.4, -9), v3(14, 2, -17), 55, 0.1 },
					{ v3(23.5, 3, -25), v3(15.5, 1.6, -15), 55, 0.3 },
				})
			end
		end
	end)
	for i = 1, 5 do
		P.drive(60)
		if i % 2 == 0 then
			P.ask("sleeper")
		end
		if P.stop(60) then
			local kind = P.leg().stop.kind
			if kind == "home" or kind == "lantern" then
				local d = P.hear("lay", 18, function(d) return d.how == "door" end)
				if d then
					P.set("hand" .. i, {
						{ v3(16.6, 3.4, -13), v3(28, 1.7, -15.8), 46, 2.4 },
						{ v3(17.5, 2.4, -15.8), v3(28, 1.7, -15.8), 50, 0.1 },
						{ v3(19.6, 2.4, -20.6), v3(28, 1.7, -15.6), 50, 0.1 },
						{ v3(21, 2, -14.6), v3(28, 1.6, -15.6), 50, 0.3 },
					})
				end
			else
				task.wait(1.5)
				P.set("yard" .. i, { { v3(4, 6, -46), v3(24, 3, -10), 55, 0.1 } })
				cards("cards" .. i)
			end
			P.till(function() return P.phase() == "road" end, 45)
		end
	end
end,
