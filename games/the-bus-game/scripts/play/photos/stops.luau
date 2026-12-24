-- cards, a fake that is stopped, home, and a sleeper walked to the door
trip = 3,
friends = 2,
play = function(P)
	P.drive()
	P.stop(60)
	P.set("cards", {
		{ v3(9, 4, -18.5), v3(19, 0.6, -15.6), 50, 2 },
		{ v3(13, 2, -21), v3(19.5, 0.8, -15), 52 },
		{ v3(24, 3.4, -28), v3(16, 1.6, -14), 50 },
	})
	local function goo()
		local d = P.hear("refuse", 60, function(d) return d.fake end)
		if d then
			P.set("goo", { { v3(12, 3.6, -26), v3(16.5, 1.6, -15), 50, 0.02 }, { v3(24, 3, -24), v3(15, 2, -15), 50, 0.02 }, { v3(24, 3, -24), v3(15, 2, -15), 50, 0.3 } })
		end
	end
	goo()
	for i = 1, 5 do
		P.drive(60)
		if i == 2 then
			P.ask("sleeper")
		end
		if P.stop(60) then
			local kind = P.leg().stop.kind
			if kind == "home" or kind == "lantern" then
				P.set("home" .. i, { { v3(12, 4, -24), v3(28, 2.4, -14), 50, 0.6 }, { v3(-46, 14, -50), v3(30, 12, -6), 45 } })
				local d = P.hear("lay", 14, function(d) return d.how == "door" end)
				if d then
					P.set("hand" .. i, {
						{ v3(18, 2, -19), v3(28, 1.4, -15.6), 45, 1.2 },
						{ v3(17, 3, -11), v3(28, 1.4, -15.8), 45, 0.5 },
						{ v3(18, 2, -19), v3(28, 1.4, -15.6), 45, 0.5 },
					})
				end
			else
				P.set("other" .. i .. kind, { { v3(9, 4, -18.5), v3(19, 0.6, -15.6), 50, 2 }, { v3(-46, 14, -50), v3(30, 12, -6), 45 } })
			end
			P.till(function() return P.phase() == "road" end, 45)
		end
	end
end,
