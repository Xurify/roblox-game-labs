-- the kids at the kerb in the storm: the camera is there first and waits for the kid. Then somebody frozen stiff
trip = 4,
friends = 3,
play = function(P)
	P.drive()
	for _ = 1, 8 do
		if P.leg().wave then
			break
		end
		P.stop(60)
		P.till(function() return P.phase() == "road" end, 60)
	end
	P.drive()
	local from = {
		{ v3(7, 4.4, -56), v3(10.5, 3.2, -14), 48, 0.05 },
		{ v3(17.5, 4.6, -48), v3(10.5, 3, -14), 50, 0.05 },
		{ v3(3, 6, -52), v3(12, 2.4, -16), 50, 0.05 },
	}
	local function place(z0, z1)
		return P.kid(function(f)
			local at = f.roll and f.f.model:GetPivot().Position
			return at and at.X > 10 and at.X < 18 and at.Z > z0 and at.Z < z1
		end)
	end
	for i = 1, 9 do
		if P.phase() ~= "road" then
			break
		end
		P.shoot("wait" .. i, from[(i - 1) % 3 + 1])
		if P.till(function() return place(-34, -8) or P.phase() ~= "road" end, 25) then
			P.shoot("kid" .. i .. "-a")
			P.shoot("kid" .. i .. "-b")
			P.shoot("kid" .. i .. "-c")
		end
	end
	P.stop(60)
	P.till(function() return P.phase() == "road" end, 60)
	P.drive(60)
	local id
	task.spawn(function()
		local d = P.hear("frozen", 20)
		id = d and d.id
	end)
	task.wait(0.2)
	P.ask("frozen")
	if P.till(function() return id end, 20) then
		for i = 1, 5 do
			local k = P.kid(function(f) return f.id == id end)
			if k then
				P.set("frozen" .. i, { P.front(k, 6, 20, 1.5, 55, 0.1), P.front(k, 6, -20, 1.5, 55, 0.1) })
			end
			task.wait(1)
		end
	end
end,
