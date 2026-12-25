-- on the bus: belts, cocoa, the box, the jar, lamps, and somebody frozen stiff
trip = 4,
friends = 3,
play = function(P)
	P.drive()
	for _ = 1, 3 do
		P.stop(60)
		P.till(function() return P.phase() == "road" end, 60)
	end
	P.drive()
	local function room(name)
		P.set(name, {
			{ v3(1.5, 6, -13), v3(-1, 2.6, 8), 62 },
			{ v3(0.6, 5.6, 12), v3(-0.4, 3.4, -14), 58 },
			{ v3(3.6, 4, -13.5), v3(-7, 2.4, -2), 55 },
			{ v3(-3.6, 4, 9.5), v3(7, 2.4, -3), 55 },
		})
	end
	room("roomA")
	P.set("jar", { { v3(1.4, 5.4, -18.4), v3(2.9, 4, -22.4), 48 }, { v3(4.6, 5, -19), v3(2.4, 4, -22.6), 50 } })
	P.set("box", { { v3(1, 4.6, 14.6), v3(6.4, 1.4, 20.8), 50 } })
	for i = 1, 6 do
		P.drive(60)
		P.ask("want", if i % 2 == 0 then "cold" else "thirsty")
		local d = P.hear("care", 14)
		if d then
			local kid = P.kid(function(f) return f.id == d.id end)
			if kid then
				P.set("care" .. i, { P.front(kid, 7.5, 30, 1.7, 52, 1.6), P.front(kid, 7.5, -30, 1.7, 52), P.front(kid, 5, 0, 1.5, 52) })
			end
		end
	end
	room("roomB")
	P.drive(60)
	P.ask("frozen")
	P.set("frozen", { function()
		local k = P.kid(function(f) return f.frozen end)
		return k and P.front(k, 5, 15, 1.5, 52, 1.2)
	end })
	for i = 1, 3 do
		local at
		if P.till(function() at = P.kid(function(f) return f.arms or f.frozen end) return at end, 8) then
			P.set("lead" .. i, { P.front(at, 6.5, 25, 1.9, 58, 0.05), P.front(at, 6.5, -25, 1.9, 58, 0.05) })
			task.wait(0.8)
		end
	end
	P.set("rack", { { v3(3.8, 4.6, -3), v3(-6.6, 3.4, -10), 58 } })
end,
