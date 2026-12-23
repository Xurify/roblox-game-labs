--!nocheck
local process = require("@lune/process")
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local night, how, a, b =
	tonumber(process.args[1]), process.args[2], tonumber(process.args[3]), tonumber(process.args[4])
local h = Night.make(night, tonumber(process.args[5]), nil, tonumber(process.args[6]))
local lane = Bots.lane(h)
local w = Night.way(h)
local s = "narrow "
for _, n in w.narrow do
	s ..= `{n[1] // 1}-{n[2] // 1} `
end
print(s, "gate", w.gate, "lever", w.lever, "len", w.length)
for i = a, b do
	local o = Bots.play(h, how, i, lane)
	local c = o.caught
	print(
		i,
		o.out,
		o.seconds // 0.1 / 10,
		c
				and `caught s {c.s // 1} at {c.x // 1},{c.z // 1} k {c.k} narrow {lane.narrow[math.max(1, c.s * 2 // 1)]} right {lane.right[math.max(
					1,
					c.s * 2 // 1
				)]} left {lane.left[math.max(1, c.s * 2 // 1)]}`
			or "",
		"wait",
		o.waited // 0.1 / 10
	)
end
