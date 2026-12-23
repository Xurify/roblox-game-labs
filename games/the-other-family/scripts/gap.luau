--!nocheck
-- What happens in the longest stretch without a strong fright? lune run scripts/gap <seed>
local process = require("@lune/process")
local Bots = require("../src/shared/Sim/Bots")
local Round = require("../src/shared/Sim/Round")
local function play(seed, from, to)
	local people = {}
	for f = 1, 2 do
		for _ = 1, 4 do
			table.insert(people, { name = "b", family = f, bot = true, skill = 0.6 })
		end
	end
	local r = Round.new({ seed = seed * 7919, people = people, think = Bots.think })
	local n, last = 0, 0
	local g, a, b = 0, 0, 0
	while not r.over do
		Round.step(r, 0.05)
		local ev = Round.drain(r)
		if from and r.t >= from and r.t <= to then
			for _, e in ev do
				if e.k == "fright" then
					print(
						string.format(
							"  %.0f fright %s by %d on %d: %d %s",
							r.t,
							e.thing,
							e.by,
							e.victim,
							e.strength,
							e.why
						)
					)
				end
				if e.k == "missed" then
					print(string.format("  %.0f missed %s by %d", r.t, e.thing, e.by))
				end
			end
			if r.t - last > 4 then
				last = r.t
				local s = ""
				for _, p in r.people do
					s ..= if p.out
						then "out "
						elseif
							p.mind
						then `{p.id}{p.mind.mode}{p.lantern and "*" or ""}@{string.sub(p.cell, 1, 4)}{p.mind.thing and "(" .. p.mind.thing .. (p.mind.mode == "wait" and " q" .. Round.quiet(
							r,
							p.family,
							p.cell
						) // 1 or "") .. ")" or ""}  `
						else ""
				end
				print(string.format("%.0f %s", r.t, s))
			end
		end
	end
	local at = 0
	for _, s in r.scares do
		if s.strong then
			if s.t - at > g then
				g, a, b = s.t - at, at, s.t
			end
			at = s.t
		end
	end
	if r.t - at > g then
		g, a, b = r.t - at, at, r.t
	end
	return g, a, b
end
if process.args[1] then
	local seed = tonumber(process.args[1])
	local g, a, b = play(seed)
	print("gap", g, a, b)
	play(seed, a, b)
else
	for seed = 1, 60 do
		local g, a, b = play(seed)
		if g > 60 then
			print(seed, g, a, b)
		end
	end
end
