-- Every stop that is built: its rule keeps to docs/stop-interface.md. New stops are found by themselves.
local fs = require("@lune/fs")
local Shelter = require("../src/shared/Sim/Stops/Shelter")

return function(t)
	local numbers = {}
	for _, file in fs.readDir("src/shared/Sim/Stops") do
		local name = string.match(file, "^(%w+)%.luau$")
		local ok, rule = pcall(require, "../src/shared/Sim/Stops/" .. tostring(name))
		if ok and type(rule) == "table" and rule.number then
			t.test(name .. " keeps to the interface", function()
				t.eq(rule.id, name)
				t.ok(rule.number >= 1 and rule.number <= 20 and not numbers[rule.number], "its own number")
				numbers[rule.number] = true
				t.ok(rule.seconds >= 45 and rule.seconds <= 90, "45 to 90 seconds")
				t.ok(table.find({ "sea", "paper", "wires", "town" }, rule.leg), "a road that exists")
				for players = 1, 4 do
					for _, hard in { 0, 0.5, 1 } do
						t.ok(rule.plan({ seed = 5, players = players, hard = hard, most = 2 }))
					end
				end
				t.ok(fs.isFile("src/server/Stops/" .. name .. ".luau"), "server part")
				t.ok(fs.isFile("src/client/Stops/" .. name .. ".luau"), "client part")
			end)
		elseif not ok then
			t.test(name .. " loads", function()
				error(rule)
			end)
		end
	end

	-- the shelter with a simulated player who walks to each, asks, and walks back
	local function fetch(hard, most, seed, run)
		local plan = Shelter.plan({ seed = seed, players = 1, hard = hard, most = most })
		local state = Shelter.start(plan)
		local x, z, time, on, i = 12, -16, 0, 0, 1
		while on < most and time < 200 do
			local one = state.list[i]
			local tx, tz = one.x, one.z
			if one.with then
				tx, tz = Shelter.HOME.x, Shelter.HOME.z
			end
			local d = math.sqrt((tx - x) ^ 2 + (tz - z) ^ 2)
			if d > 1 then
				local go = math.min((if one.with then run or 8 else 14) * 0.1, d)
				x += (tx - x) / d * go
				z += (tz - z) / d * go
			end
			if not one.with and d < Shelter.ASK then
				Shelter.ask(state, i, 1, x, z)
			end
			for _, n in Shelter.step(state, 0.1, { [1] = { x = x, z = z } }) do
				if n.what == "on" then
					on += 1
					i += 1
				end
			end
			time += 0.1
		end
		return on, time
	end
	t.test("the shelter: 40 s the first time, inside its time when hard", function()
		local on, time = fetch(0, 2, 1)
		t.eq(on, 2)
		t.ok(time < 40, "first time " .. time)
		for seed = 1, 60 do
			local n, long = fetch(1, 3, seed, 9)
			t.eq(n, 3)
			t.ok(long < Shelter.seconds, "seed " .. seed .. " needs " .. long)
		end
	end)
	t.test("the shelter: run too far ahead and they sit down", function()
		local plan = Shelter.plan({ seed = 1, players = 1, hard = 0, most = 1 })
		local state = Shelter.start(plan)
		t.ok(not Shelter.ask(state, 1, 1, 200, 0), "too far to ask")
		t.ok(Shelter.ask(state, 1, 1, 30, -17))
		local lost
		for _, n in Shelter.step(state, 0.1, { [1] = { x = 80, z = 40 } }) do
			lost = n.what
		end
		t.eq(lost, "lost")
		t.ok(Shelter.ask(state, 1, 1, 30, -17), "ask again")
	end)
end
