-- the tree of trip 2 where the plan has it, and the kids at the kerb in the storm
trip = 2,
friends = 2,
play = function(P)
	P.drive()
	local kerb = 0
	for _ = 1, 12 do
		if P.phase() == "over" or P.phase() == "workshop" then
			break
		end
		local leg = P.leg()
		if leg.trouble then
			if P.till(function() return P.phase() == "trouble" end, 60) then
				for i = 1, 4 do
					P.set("tree" .. i, {
						{ v3(-12, 5, -66), v3(2, 4, -30), 55, 0.6 },
						{ v3(16, 5, -64), v3(-1, 4, -30), 55 },
						{ v3(-2, 9, -70), v3(0, 3, -26), 50 },
						{ v3(-9, 3, -30), v3(4, 1.6, -40), 62 },
					})
				end
			end
		elseif leg.wave then
			P.drive(60)
			while P.phase() == "road" and kerb < 12 do
				local near
				if P.till(function()
					near = P.kid(function(f)
						local z = f.roll and f.f.model:GetPivot().Position.Z
						return z and z > -75 and z < -10
					end)
					return near or P.phase() ~= "road"
				end, 25) and near then
					kerb += 1
					P.set("kerb" .. kerb, {
						{ v3(21, 4.5, -46), v3(10, 3.4, -14), 58, 0.05 },
						{ v3(23, 5, -4), v3(12, 2, -30), 60, 0.05 },
					})
				else
					break
				end
			end
		end
		P.stop(70)
		P.till(function() return P.phase() ~= "stop" end, 60)
	end
end,
