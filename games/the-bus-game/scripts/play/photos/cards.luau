-- the cards, held up in front of the bus, and a fake that is stopped
trip = 3,
friends = 1,
play = function(P)
	P.drive()
	task.spawn(function()
		while true do
			local d = P.hear("refuse", 300)
			if d then
				P.goo = os.clock()
				P.fake = d.fake
			end
		end
	end)
	for i = 1, 6 do
		local n = 0
		task.spawn(function()
			P.stop(80)
		end)
		P.till(function() return P.phase() == "stop" end, 80)
		-- the scenery of the first stop is still being built when the bus gets there
		local kind = P.leg().stop.kind
		if i > 1 and (#P.leg().stop.waiting > 0 or kind == "school" or kind == "shelter" or kind == "rescue") then
			while P.phase() == "stop" and n < 9 do
				n += 1
				P.goo = nil
				P.set("card" .. i .. n, {
					{ v3(13.2, 3.4, -24.5), v3(18.4, 0.7, -15), 52, 0.1 },
					{ v3(12, 3.6, -8), v3(18.8, 0.6, -17), 55, 0.1 },
					{ v3(12.6, 2, -17), v3(19, 0.7, -16), 62, 0.1 },
				})
				for k = 1, 4 do
					if P.till(function() return P.goo end, 0.6) then
						P.set("goo" .. i .. n .. (if P.fake then "fake" else "kid"), {
							{ v3(13.2, 3.4, -24.5), v3(18, 1.2, -15), 55, 0 },
							{ v3(13.2, 3.4, -24.5), v3(18, 1.2, -15), 55, 0 },
							{ v3(13.2, 3.4, -24.5), v3(18, 1.2, -15), 55, 0 },
						})
						P.goo = nil
					end
				end
			end
		end
		P.till(function() return P.phase() == "road" end, 60)
	end
end,
