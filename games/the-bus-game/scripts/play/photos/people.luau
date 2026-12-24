-- Marge, Lou, the boss and Nikita, and the break by the stove
trip = 5,
friends = 3,
aboard = false,
play = function(P)
	local function hall(name)
		local marge, lou = P.who("hound"), P.who("tortoise")
		P.log("WHO", marge and tostring(marge.Position), lou and tostring(lou.Position))
		if marge then
			P.set(name .. "marge", { P.front(marge, 6, 0, 4, 48), P.front(marge, 8.5, 12, 4, 40), P.front(marge, 8.5, -14, 4, 40), P.front(marge, 13, 0, 4, 30) })
		end
		if lou then
			P.set(name .. "lou", { P.front(lou, 7, 25, 3.4, 48), P.front(lou, 7, -25, 3.4, 48), P.front(lou, 11, 8, 3.6, 40), P.front(lou, 11, -14, 3.6, 40) })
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
	P.ask("boss", "nikita")
	P.stop(60)
	P.till(function() return P.phase() == "road" end, 60)
	P.drive(60)
	P.ask("ride")
	for i = 1, 3 do
		if P.till(function() return P.who("heron") and P.who("nikita") end, 25) then
			task.wait(4)
			local boss, nikita = P.who("heron"), P.who("nikita")
			if nikita then
				P.set("nikita" .. i, { P.front(nikita, 4.5, 0, 1.6, 48), P.front(nikita, 4.5, 35, 1.6, 48), P.front(nikita, 4.5, -35, 1.6, 48), P.front(nikita, 7, 12, 2, 50) })
			end
			if boss then
				P.set("boss" .. i, { P.front(boss, 7, 0, 5.4, 55), P.front(boss, 7, 25, 5.4, 55), P.front(boss, 7, -25, 5.4, 55) })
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
