-- Marge, Lou, the boss and Benno, and the break by the stove
trip = 5,
friends = 3,
aboard = false,
play = function(P)
	local function hall(name)
		P.till(function() return P.who("hound") and P.who("tortoise") end, 40)
		local marge, lou = P.who("hound"), P.who("tortoise")
		P.log("WHO", marge and tostring(marge.Position), lou and tostring(lou.Position))
		if marge then
			P.set(name .. "marge", { P.front(marge, 5, 0, 0.9, 55), P.front(marge, 9, 12, 0.6, 40), P.front(marge, 9, -14, 0.6, 40), P.front(marge, 14, 0, 0.6, 30) })
		end
		if lou then
			P.set(name .. "lou", { P.front(lou, 5.4, 20, 0.7, 55), P.front(lou, 5.4, -20, 0.7, 55), P.front(lou, 9, 8, 0.9, 42), P.front(lou, 9, -20, 0.9, 42) })
		end
	end
	local function stove(name)
		P.set(name .. "stove", {
			{ v3(22, 6, 22), v3(36, 2.4, 9), 56 },
			{ v3(24, 5, 8), v3(37, 2.2, 8), 62 },
			{ v3(30, 4.5, 27), v3(34, 1.4, 12), 58 },
			{ v3(30, 9, -44), v3(4, 7, 6), 60 },
		})
	end
	task.wait(6)
	hall("a")
	stove("a")
	P.aboard(true)
	P.drive()
	P.ask("boss", "trainee")
	P.stop(60)
	P.till(function() return P.phase() == "road" end, 60)
	P.drive(60)
	P.ask("ride")
	for i = 1, 3 do
		if P.till(function() return P.who("heron") and P.who("trainee") end, 25) then
			task.wait(4)
			local boss, trainee = P.who("heron"), P.who("trainee")
			if trainee then
				P.set("trainee" .. i, { P.front(trainee, 4.5, 0, 0.3, 50), P.front(trainee, 4.5, 35, 0.3, 50), P.front(trainee, 4.5, -35, 0.3, 50), P.front(trainee, 7, 12, 0.8, 52) })
			end
			if boss then
				P.set("boss" .. i, { P.front(boss, 8, 0, 1.2, 55), P.front(boss, 8, 25, 1.2, 55), P.front(boss, 8, -25, 1.2, 55) })
			end
		end
	end
	for _ = 1, 9 do
		local leg = P.leg()
		if leg and leg.stop.kind == "workshop" or P.phase() == "workshop" then
			break
		end
		P.stop(60)
		P.till(function() return P.phase() == "road" end, 60)
	end
	P.aboard(false)
	P.till(function()
		if P.phase() == "road" and P.now().dist > 300 and os.clock() % 2 < 0.05 then
			P.ask("skip")
		end
		return P.phase() == "workshop"
	end, 70)
	for _ = 1, 3 do
		P.ask("nobot")
	end
	task.wait(1.5)
	stove("b")
	hall("b")
end,
