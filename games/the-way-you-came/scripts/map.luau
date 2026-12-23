--!nocheck
-- Writes every night as JSON for scripts/map.py: lune run scripts/map <out.json> <night> [night ...]; night:seed for another seed
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Night = require("../src/shared/Sim/Night")
local Rooms = require("../src/shared/Sim/Rooms")
local out = {}
for i = 2, #process.args do
	local n, seed = process.args[i]:match("^(%d+):?(%d*)$")
	local t = os.clock()
	local h = Night.make(tonumber(n), tonumber(seed))
	local took = os.clock() - t
	local way = Night.way(h)
	h.way = { narrow = way.narrow, gate = way.gate, lever = way.lever }
	h.meets = Night.meets(h, 1.5)
	for _, m in h.meets do
		m.x, m.z = Night.along(way, m.s)
	end
	h.items = Rooms.items
	print(n, "seed", h.seed, "length", h.length // 1, "rooms", #h.rooms, "took", took)
	table.insert(out, h)
end
fs.writeFile(process.args[1], serde.encode("json", out))
