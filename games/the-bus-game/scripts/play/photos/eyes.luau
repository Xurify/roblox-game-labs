-- through the player's own eyes: at the wheel with the green eye in the mirror, and the shift report
trip = 3,
friends = 2,
play = function(P)
	P.drive()
	for _ = 1, 2 do
		P.stop(60)
		P.till(function() return P.phase() == "road" end, 60)
	end
	P.drive()
	if P.wheel() then
		P.eyes("wheel1")
		P.ask("alien", "copy")
		for i = 1, 3 do
			if P.hear("eye", 25) then
				P.eyes("eye" .. i)
				task.wait(0.4)
				P.eyes("eye" .. i .. "b")
			end
		end
	end
	for _ = 1, 9 do
		if P.phase() == "workshop" then
			break
		end
		P.ask("skip")
		P.hear("phase", 25)
	end
	P.till(function() return P.phase() == "workshop" end, 60)
	task.wait(3)
	for i = 1, 5 do
		P.eyes("report" .. i)
		task.wait(1.5)
	end
end,
