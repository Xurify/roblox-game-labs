--!nocheck
-- Does the level matter? A family at 0.5 against every level: lune run scripts/level <rounds>
local process = require("@lune/process")
local Bots = require("../src/shared/Sim/Bots")
local Config = require("../src/shared/Config")
local Profile = require("../src/shared/Sim/Profile")
local Round = require("../src/shared/Sim/Round")
local n = tonumber(process.args[1]) or 60
for level = 1, Config.Levels do
	local won, ours, theirs, weak, missed = 0, 0, 0, 0, 0
	for seed = 1, n do
		local side = 1 + seed % 2
		local people = {}
		for f = 1, 2 do
			for _ = 1, 4 do
				table.insert(
					people,
					{ name = "b", family = f, bot = true, skill = if f == side then 0.5 else Profile.skill(level) }
				)
			end
		end
		local r = Round.new({ seed = seed * 7919, people = people, think = Bots.think })
		while not r.over do
			Round.step(r, 0.05)
			for _, e in Round.drain(r) do
				if e.k == "missed" and e.family ~= side then
					missed += 1
				end
			end
		end
		won += if r.winner == side then 1 else 0
		ours += r.score[side]
		theirs += r.score[3 - side]
		for _, s in r.scares do
			if s.family ~= side and not s.strong then
				weak += 1
			end
		end
	end
	print(
		string.format(
			"level %d: won %3.0f%%  ours %.1f theirs %.1f  their weak ones %.1f missed %.1f",
			level,
			won / n * 100,
			ours / n,
			theirs / n,
			weak / n,
			missed / n
		)
	)
end
