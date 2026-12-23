--!nocheck
-- Who may know what: reads every message of whole rounds and looks for the place of somebody who is hidden.
local Bots = require("../src/shared/Sim/Bots")
local House = require("../src/shared/Sim/House")
local Post = require("../src/shared/Sim/Post")
local Round = require("../src/shared/Sim/Round")

-- all numbers of one table (not of the tables inside it), then the tables inside it
local function walk(v, visit)
	if type(v) ~= "table" then
		return
	end
	local list = {}
	for _, x in v do
		if type(x) == "number" then
			table.insert(list, x)
		else
			walk(x, visit)
		end
	end
	visit(list, v)
end

return function(t)
	t.test("nobody learns where a hidden one of the others is before the end", function()
		local messages, lights, leaks, checked = 0, 0, {}, 0
		for seed = 1, 3 do
			local people = {}
			for f = 1, 2 do
				for i = 1, 4 do
					table.insert(people, { name = "b", family = f, bot = i > 1, skill = 0.6 })
				end
			end
			local r = Round.new({ seed = seed * 7919, people = people, think = Bots.think })
			local seats = { { id = 1, family = 1 }, { id = 5, family = 2 } }
			local function check(seat, topic, data)
				messages += 1
				local me = r.people[seat.id]
				local hidden = {}
				for _, q in r.people do
					if q.family ~= seat.family and not q.out and not q.lantern and not q.carry then
						table.insert(hidden, q)
					end
				end
				if topic == "print" then
					return -- a footprint in the flour is a thing they moved
				end
				checked += #hidden
				walk(data, function(numbers, raw)
					for _, q in hidden do
						-- own people may happen to stand there too
						local same = false
						for _, o in r.people do
							if o.family == seat.family and (o.x - q.x) ^ 2 + (o.z - q.z) ^ 2 < 9 then
								same = true
							end
						end
						for i = 1, #numbers - 1 do
							for j = i + 1, #numbers do
								if
									not same
									and math.abs(numbers[i] - q.x) < 0.06
									and math.abs(numbers[j] - q.z) < 0.06
								then
									-- a thing at rest there says nothing about them
									if raw.thing == nil and House.thing[raw[1]] == nil then
										leaks[topic] = (leaks[topic] or 0) + 1
									end
								end
							end
						end
					end
				end)
				if topic == "flow" then
					for _, o in data.own do
						t.eq(r.people[o[1]].family, seat.family, "only relatives are sent as people")
					end
					for _, l in data.lights do
						lights += 1
						local q = r.people[l[1]]
						t.ok(q.lantern, "only a burning lantern is sent")
						t.ok(House.steps[me.cell][q.cell] <= 2, "and only if it can be in sight")
					end
				end
			end
			for _, s in seats do
				local d = Post.start(r, s.id)
				check(s, "round", d)
				t.eq(#d.people, 4, "you are told your own family only")
			end
			local n = 0
			while not r.over do
				for _, s in seats do
					local p = r.people[s.id]
					if not p.out then
						Bots.think(r, p, 0.05)
					end
				end
				Round.step(r, 0.05)
				local events = Round.drain(r)
				Post.events(r, events, seats, check)
				n += 1
				if n % 5 == 0 and not r.over then
					for _, s in seats do
						check(s, "flow", Post.flow(r, s))
					end
				end
			end
		end
		local text = ""
		for k, v in leaks do
			text ..= `{k} {v} `
		end
		t.eq(text, "", "leaks")
		t.ok(
			messages > 3000 and checked > 5000 and lights > 2000,
			`{messages} messages, {checked} hidden people, {lights} lights`
		)
	end)
	t.test("at the end everybody is shown, and the bots as bots", function()
		local people = {}
		for f = 1, 2 do
			for i = 1, 4 do
				table.insert(people, { name = "n" .. i, family = f, bot = i > 1 })
			end
		end
		local r = Round.new({ seed = 3, people = people, think = Bots.think, seconds = 5, record = true })
		while not r.over do
			Round.step(r, 0.05)
		end
		local d = Post.over(r, 1)
		t.eq(#d.people, 8)
		local bots = 0
		for _, p in d.people do
			t.ok(p.x and p.z and p.name)
			bots += if p.bot then 1 else 0
		end
		t.eq(bots, 6)
	end)
end
