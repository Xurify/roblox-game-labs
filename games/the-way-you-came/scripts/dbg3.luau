--!nocheck
-- the last two seconds before a careful bot is caught: lune run scripts/dbg3 <night> <try>
local process = require("@lune/process")
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local h = Night.make(tonumber(process.args[1]))
Bots.watch = {}
local o = Bots.play(h, "wait", tonumber(process.args[2]))
local n = #Bots.watch
for i = math.max(1, n - 50), n, 3 do
	print(Bots.watch[i])
end
print("gate", h.gate and h.gate.x, h.gate and h.gate.z, o.caught and o.caught.k)
