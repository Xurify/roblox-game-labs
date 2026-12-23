--!nocheck
local Bots = require("../src/shared/Sim/Bots")
local Round = require("../src/shared/Sim/Round")
local House = require("../src/shared/Sim/House")
local Config = require("../src/shared/Config")
local n, withLight, noneInRoom, quietSum, facing = 0, 0, 0, 0, 0
local room, litroom = 0, 0
local dur, near = 0, 0
for seed = 1, 30 do
	local people = {}
	for f = 1, 2 do
		for _ = 1, 4 do
			table.insert(people, { name = "b", family = f, bot = true, skill = 0.6 })
		end
	end
	local r = Round.new({ seed = seed * 7919, people = people, think = Bots.think })
	while not r.over do
		Round.step(r, 0.05)
		if r.ticks % 10 == 0 then
			for _, p in r.people do
				local m = p.mind
				if m and m.mode == "wait" and not p.out then
					n += 1
					quietSum += math.min(20, Round.quiet(r, p.family, p.cell))
					local any, l2 = false, false
					for _, q in r.people do
						if q.family ~= p.family and q.cell == p.cell and not q.out then
							any = true
							if q.lantern then
								l2 = true
								local d, deg = Round.sees(r, q, m.thing)
								if d and deg < 40 then
									facing += 1
									break
								end
							end
						end
					end
					if any then
						room += 1
					end
					if l2 then
						litroom += 1
					end
					if r.t - m.seen < 0.7 then
						near += 1
					end
				end
			end
		end
		Round.drain(r)
	end
end
print(
	"samples",
	n,
	"other in room",
	room / n,
	"with light",
	litroom / n,
	"seen by bot",
	near / n,
	"and it looks at the thing",
	facing / n,
	"quiet",
	quietSum / n
)
