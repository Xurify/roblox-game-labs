--!nocheck
-- What happens to the plans of good and clumsy bots
local Bots = require("../src/shared/Sim/Bots")
local Config = require("../src/shared/Config")
local Round = require("../src/shared/Sim/Round")
local S = { {}, {} }
local function add(f, k, v)
	S[f][k] = (S[f][k] or 0) + (v or 1)
end
local N = 80
for seed = 1, N do
	local people = {}
	for f = 1, 2 do
		for _ = 1, 4 do
			table.insert(people, { name = "b", family = f, bot = true, skill = if f == 1 then 0.4 else 0.8 })
		end
	end
	local r = Round.new({ seed = seed * 7919, people = people, think = Bots.think })
	local mode, lamp = {}, {}
	while not r.over do
		Round.step(r, 0.05)
		for _, p in r.people do
			local m = p.mind
			add(p.family, "in_" .. m.mode, 0.05)
			if not p.lantern then
				add(p.family, "darktime", 0.05)
			end
			if mode[p.id] ~= m.mode then
				add(p.family, "to_" .. m.mode)
				mode[p.id] = m.mode
			end
		end
		for _, e in Round.drain(r) do
			if e.k == "fright" then
				add(e.family, "hits")
				add(e.family, "sum", e.strength)
				if e.strong then
					add(e.family, "strong")
					if not e.fell then
						add(3 - e.family, "takenDark")
					end
				end
			elseif e.k == "missed" then
				add(e.family, "missed")
			end
		end
	end
end
local keys = {}
for f = 1, 2 do
	for k in S[f] do
		keys[k] = true
	end
end
local list = {}
for k in keys do
	table.insert(list, k)
end
table.sort(list)
for _, k in list do
	print(string.format("%-14s %8.1f %8.1f", k, (S[1][k] or 0) / N, (S[2][k] or 0) / N))
end
