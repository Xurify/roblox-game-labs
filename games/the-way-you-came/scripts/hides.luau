--!nocheck
-- `lune run scripts/hides 1 2 3`: where the wardrobes and the second lock of a night stand.
local process = require("@lune/process")
local Night = require("../src/shared/Sim/Night")
for _, a in process.args do
	local n = Night.make(tonumber(a))
	print(`night {a}: {#n.wardrobes} wardrobes`)
	for _, w in n.wardrobes do print(`   {w.id} at {w.x},{w.z} face {w.face} in {n.rooms[w.room].kind} {w.room}`) end
	if n.gate then print("   gate", n.gate.x, n.gate.z, n.gate.nx, n.gate.nz, "lever", n.lever.x, n.lever.z, "lock", n.lock and n.lock.x, n.lock and n.lock.z, n.lock and n.lock.face) end
end
