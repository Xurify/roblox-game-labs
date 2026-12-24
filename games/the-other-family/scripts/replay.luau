--!nocheck
-- Is there a replay at the end of every round, and in which places? lune run scripts/replay <from> <to>
-- Counts, for the clip a real player gets, where the two people of the fright stood.
local process = require("@lune/process")
local Bots = require("../src/shared/Sim/Bots")
local House = require("../src/shared/Sim/House")
local Post = require("../src/shared/Sim/Post")
local Round = require("../src/shared/Sim/Round")

local from, to = tonumber(process.args[1]) or 1, tonumber(process.args[2]) or 40
local none, porch, stairs, fine = 0, 0, 0, 0
for seed = from, to do
	local people = {}
	local side = 1 + seed % 2
	for f = 1, 2 do
		for i = 1, 4 do
			table.insert(people, { name = "b", family = f, bot = not (f == side and i == 1), skill = 0.5 })
		end
	end
	local r = Round.new({ seed = seed * 7919, people = people, think = Bots.think, record = true })
	local me = r.people[(side - 1) * 4 + 1]
	while not r.over do
		if not me.out then
			Bots.think(r, me, 0.05)
		end
		Round.step(r, 0.05)
		Round.drain(r)
	end
	local clip = Post.over(r, me.id).clip
	if not clip then
		none += 1
		continue
	end
	local a, b = clip.spots[1][8], clip.spots[2][8]
	if a == "porch" or b == "porch" then
		porch += 1
	elseif House.cells[a].stairs or House.cells[b].stairs then
		stairs += 1
	else
		fine += 1
	end
end
print(`rounds {to - from + 1}: in rooms {fine}, on the porch {porch}, on the stairs {stairs}, no clip {none}`)
