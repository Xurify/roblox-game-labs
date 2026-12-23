--!nocheck
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
for n = 6, 60 do
	local t = os.clock()
	local h, try = Night.make(n)
	t = os.clock() - t
	local w = Night.way(h)
	local sum = 0
	for _, q in w.narrow do
		sum += q[2] - q[1]
	end
	local lane = Bots.lane(h)
	local c = ""
	for i = 1, 6 do
		local o = Bots.play(h, "wait", i, lane)
		if o.caught then
			c ..= ` {o.caught.s // 1}k{o.caught.k}{lane.narrow[math.max(1, o.caught.s * 2 // 1)] and "N" or ""}`
		end
	end
	print(
		n,
		"s",
		t // 0.01 / 100,
		"try",
		try,
		"score",
		Night.lastScore // 0.1 / 10,
		"len",
		h.length // 1,
		"/",
		Night.plan(n).length,
		"narrow",
		sum / w.length // 0.01 / 100,
		"gate",
		w.gate,
		"caught",
		c
	)
end
