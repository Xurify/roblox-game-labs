-- what the friends do on the bus while it drives
trip = 4,
friends = 3,
play = function(P)
	P.drive()
	for _ = 1, 2 do
		P.stop(60)
		P.till(function() return P.phase() == "road" end, 60)
	end
	P.drive()
	P.set("cabin", {
		{ v3(0, 6.4, 18), v3(0, 3.6, -14), 60, 6 },
		{ v3(-3, 5.4, -13), v3(4, 3, 10), 58 },
		{ v3(4.4, 5, 12), v3(-7, 2.6, 0), 55 },
		{ v3(-4.6, 4.6, -4), v3(7.6, 2.6, 4), 55 },
		{ v3(1.5, 4.8, -14), v3(3, 3.6, -23), 50 },
		{ v3(1.4, 5.6, 17.4), v3(6.8, 1.9, 20.6), 60 },
	})
	local wants = { "cold", "thirsty", "scared", "thirsty", "cold" }
	for i, w in wants do
		if P.phase() ~= "road" then
			P.drive(60)
		end
		P.ask("want", w)
		local d = P.hear("care", 14)
		if d then
			local at = P.friend(function(c) return not c.wheel and c.item end) or P.friend(function(c) return c.item end)
			local kid = P.kid(function(f) return f.id == d.id end)
			if kid then
				P.set("care" .. i .. w, { P.front(kid, 6.5, 25, 1.6, 55), P.front(kid, 6.5, -25, 1.6, 55), P.front(kid, 3.6, 10, 1.1, 50) })
			end
			if at then
				P.set("carer" .. i, { P.front(at, 6.5, 25, 0.6, 55) })
			end
		end
	end
	-- two at work: one drives, another one carries a mug
	for i = 1, 3 do
		P.ask("want", "thirsty")
		if P.till(function() return P.friend(function(c) return c.item == "cocoa" end) end, 15) then
			P.set("duo" .. i, {
				{ v3(3.6, 6, -20), v3(-3.4, 4, -6), 66, 0.1 },
				function()
					local at = P.friend(function(c) return c.item == "cocoa" end)
					return at and P.front(at, 6, 20, 0.6, 55, 0.05)
				end,
				function()
					local at = P.friend(function(c) return c.item == "cocoa" end)
					return at and P.front(at, 6, -20, 0.6, 55, 0.05)
				end,
			})
		end
	end
	P.ask("frozen")
	P.set("frozen", { function()
		local k = P.kid(function(f) return f.frozen end)
		return k and P.front(k, 4, 15, 1.3, 50, 1)
	end })
	for i = 1, 2 do
		local at
		if P.till(function() at = P.kid(function(f) return f.arms end) return at end, 12) then
			task.wait(1 * i)
			at = P.kid(function(f) return f.arms or f.frozen end) or at
			P.set("lead" .. i, { P.front(at, 6, 25, 1.8, 55, 0.05), P.front(at, 6, -25, 1.8, 55, 0.05) })
		end
	end
	P.set("night", { { v3(0, 6.4, 18), v3(0, 3.6, -14), 60 } })
end,
