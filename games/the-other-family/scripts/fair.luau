--!nocheck
-- Simulated families: lune run scripts/fair <mode> <from> <to>
-- modes: even (patient against patient), rattle (patient against rattle), skill (0.8 against 0.4)
local process = require("@lune/process")
local Bots = require("../src/shared/Sim/Bots")
local Config = require("../src/shared/Config")
local Round = require("../src/shared/Sim/Round")

local mode, from, to = process.args[1] or "even", tonumber(process.args[2]) or 1, tonumber(process.args[3]) or 20
local t0 = os.clock()
local wins, n, frights, gaps, firstSign, signGap, strengths, outs, all, longest =
	{ 0, 0 }, 0, 0, {}, {}, {}, {}, 0, 0, 0
local byThing, tries, hits, missed = {}, 0, 0, 0
for seed = from, to do
	local people = {}
	for f = 1, 2 do
		for i = 1, 4 do
			local o = { name = "b", family = f, bot = true, skill = 0.6, style = "patient" }
			if mode == "rattle" and f == 1 + seed % 2 then
				o.style = "rattle"
			elseif mode == "skill" then
				o.skill = if f == 1 + seed % 2 then 0.4 else 0.8
			end
			table.insert(people, o)
		end
	end
	local r = Round.new({ seed = seed * 7919, people = people, think = Bots.think })
	while not r.over do
		Round.step(r, 0.05)
		for _, e in Round.drain(r) do
			if e.k == "thing" or e.k == "throw" or e.k == "lift" then
				tries += 1
			elseif e.k == "missed" then
				missed += 1
			elseif e.k == "out" then
				outs += 1
			end
		end
	end
	n += 1
	local w = r.winner
	if mode ~= "even" and w > 0 then
		w = if w == 1 + seed % 2 then 2 else 1 -- 1 = the one that should win
	end
	if w > 0 then
		wins[w] += 1
	end
	if r.why == "out" then
		all += 1
	end
	local last, gap = 0, 0
	for _, s in r.scares do
		table.insert(strengths, s.strength)
		if s.strong then
			frights += 1
			gap = math.max(gap, s.t - last)
			last = s.t
			byThing[s.thing] = (byThing[s.thing] or 0) + 1
		end
	end
	gap = math.max(gap, r.t - last)
	table.insert(gaps, gap)
	for _, p in r.people do
		table.insert(firstSign, p.firstSign or 999)
		table.insert(signGap, p.gap)
	end
end
local function q(list, p)
	table.sort(list)
	return list[math.clamp(math.ceil(#list * p), 1, #list)]
end
print(
	string.format(
		"%s: %d rounds in %.1f s, wins %d : %d (%.0f%%), all out %d",
		mode,
		n,
		os.clock() - t0,
		wins[1],
		wins[2],
		wins[1] / n * 100,
		all
	)
)
print(
	string.format(
		"strong per round %.1f, outs %.1f, tries %.0f, missed %.0f",
		frights / n,
		outs / n,
		tries / n,
		missed / n
	)
)
print(
	string.format(
		"longest wait for a strong fright: median %.0f, 90%% %.0f, worst %.0f",
		q(gaps, 0.5),
		q(gaps, 0.9),
		q(gaps, 1)
	)
)
print(
	string.format(
		"first sign: median %.1f, 90%% %.1f, worst %.1f; longest without a sign: median %.0f, 90%% %.0f, worst %.0f",
		q(firstSign, 0.5),
		q(firstSign, 0.9),
		q(firstSign, 1),
		q(signGap, 0.5),
		q(signGap, 0.9),
		q(signGap, 1)
	)
)
print(
	string.format(
		"strength: 25%% %d, 50%% %d, 75%% %d, 90%% %d, max %d, count %d",
		q(strengths, 0.25),
		q(strengths, 0.5),
		q(strengths, 0.75),
		q(strengths, 0.9),
		q(strengths, 1),
		#strengths
	)
)
local names = {}
for k, v in byThing do
	table.insert(names, { k, v })
end
table.sort(names, function(a, b)
	return a[2] > b[2]
end)
local s = ""
for i = 1, math.min(#names, 24) do
	s ..= names[i][1] .. " " .. names[i][2] .. "  "
end
print(s)
print("COUNT", mode, n, wins[1], wins[2], Config.Strong)
