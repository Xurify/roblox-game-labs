-- the grass beside the road and at a stop: from the driver's seat, from the pavement, from above
trip = 1,
friends = 2,
play = function(P)
	local seat = { v3(-5.2, 5.9, -21.5), v3(12, 2, -60), 70, 0.4 }
	local right = { v3(-5.2, 5.9, -21.5), v3(30, 0, -50), 70, 0.2 }
	local kerb = { v3(15, 4.4, -20), v3(40, 0, -60), 60, 0.2 }
	local high = { v3(-20, 40, 20), v3(40, 0, -70), 60, 0.2 }
	P.drive()
	P.till(function() return P.phase() == "road" end, 60)
	for i = 1, 3 do
		P.set("road" .. i, { seat, right, kerb, high })
		task.wait(4)
	end
	if P.stop(60) then
		task.wait(1)
		P.set("stop", { seat, right, kerb, high })
	end
end,
