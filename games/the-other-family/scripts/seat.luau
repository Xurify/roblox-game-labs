--!nocheck
-- One real player among bots (played by a bot that the others treat as a real player): lune run scripts/seat <from> <to> <player skill> <level>
-- Measures what that player notices: first sign, longest time without a sign, frights given and taken.
local process = require("@lune/process")
local Bots = require("../src/shared/Sim/Bots")
local Config = require("../src/shared/Config")
local Profile = require("../src/shared/Sim/Profile")
local Round = require("../src/shared/Sim/Round")

local from, to = tonumber(process.args[1]) or 1, tonumber(process.args[2]) or 40
local mine, level = tonumber(process.args[3]) or 0.4, tonumber(process.args[4]) or 1
local first, gap, given, taken, wait, best, scared, wins, outs = {}, {}, {}, {}, {}, {}, {}, 0, 0
for seed = from, to do
	local people = {}
	local side = 1 + seed % 2
	for f = 1, 2 do
		for i = 1, 4 do
			local s = if f == side then 0.5 else Profile.skill(level)
			table.insert(people, { name = "b", family = f, bot = not (f == side and i == 1), skill = s })
		end
	end
	local r = Round.new({ seed = seed * 7919, people = people, think = Bots.think })
	local me = r.people[(side - 1) * 4 + 1]
	me.skill = mine
	while not r.over do
		if not me.out then
			Bots.think(r, me, 0.05)
		end
		Round.step(r, 0.05)
		for _, e in Round.drain(r) do
			if e.k == "out" and e.id == me.id then
				outs += 1
			end
		end
	end
	if r.winner == side then
		wins += 1
	end
	table.insert(first, me.firstSign or 999)
	table.insert(gap, me.gap)
	table.insert(given, me.given)
	table.insert(taken, me.taken)
	table.insert(best, me.best)
	local last, w = 0, 0
	for _, s in r.scares do
		if s.strong then
			w = math.max(w, s.t - last)
			last = s.t
		end
	end
	table.insert(wait, math.max(w, r.t - last))
	last, w = 0, 0
	for _, s in r.scares do
		if s.strong and s.victim == me.id then
			w = math.max(w, s.t - last)
			last = s.t
		end
	end
	table.insert(scared, math.max(w, r.t - last))
end
local function q(list, name)
	table.sort(list)
	local function at(p)
		return list[math.clamp(math.ceil(#list * p), 1, #list)]
	end
	print(
		string.format("%-34s 10%% %3.0f  median %3.0f  90%% %3.0f  worst %3.0f", name, at(0.1), at(0.5), at(0.9), at(1))
	)
end
print(`rounds {to - from + 1}, player {mine}, level {level}: won {wins}, ran out {outs}`)
q(first, "first sign after (s)")
q(gap, "longest without a sign (s)")
q(wait, "longest without a strong fright (s)")
q(scared, "longest without being frightened (s)")
q(given, "strong frights given")
q(taken, "strong frights taken")
q(best, "best fright given")
print(Config.Build)
