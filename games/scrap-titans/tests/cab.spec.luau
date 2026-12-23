--!nocheck
-- The cockpit: the dashboard tells what you wear, and every gauge tells the truth.
local Cab = require("../src/shared/Sim/Cab")
local Climb = require("../src/shared/Sim/Climb")
local Graft = require("../src/shared/Sim/Graft")

local function seen(worn)
	local out, n = {}, 0
	for _, s in Cab.slots(worn, Graft.Sockets) do
		out[s.socket] = s
		n += if s.state == "on" then 1 else 0
	end
	return out, n
end

return function(t)
	t.test("cab: a new climb shows one module and one empty slot that asks for a part", function()
		local s, n = seen(Climb.startWorn())
		t.eq(n, 1)
		t.eq(s.armR.gun, "blaster")
		t.eq(s.armL.state, "next")
		for _, k in { "shoulderL", "shoulderR", "back" } do
			t.eq(s[k].state, "blank", k)
		end
	end)

	t.test("cab: every bolt-on plugs in a module in the paint of its old owner", function()
		local worn = Climb.startWorn()
		local before = Cab.slots(worn, Graft.Sockets)
		for i = 1, 4 do
			local foe = Climb.foe(i, 0, 0.5)
			local socket
			worn, socket = Graft.bolt(worn, foe.part)
			local s, n = seen(worn)
			t.eq(n, i + 1)
			t.eq(s[socket].paint, foe.paint)
			t.eq(s[socket].gun, foe.part.gun)
			local after = Cab.slots(worn, Graft.Sockets)
			local c = Cab.changes(before, after)
			t.eq(#c, 1)
			t.eq(c[1].what, "plug")
			t.eq(c[1].socket, socket)
			before = after
		end
		for _, s in before do
			t.eq(s.state, "on", s.socket)
		end
	end)

	t.test("cab: a lost part leaves its slot empty, and a swap counts as a new module", function()
		local worn = Graft.bolt(Climb.startWorn(), Climb.foe(1, 0, 0.5).part)
		local before = Cab.slots(worn, Graft.Sockets)
		local after = Cab.slots(Graft.lose(worn, "armR"), Graft.Sockets)
		local c = Cab.changes(before, after)
		t.eq(#c, 1)
		t.eq(c[1].what, "drop")
		local s = seen(Graft.lose(worn, "armR"))
		t.eq(s.armR.state, "next")
		t.eq(s.armL.gun, "rail")
		local swapped = Graft.copy(worn)
		swapped.armR = Climb.foe(3, 0, 0.5).part
		t.eq(Cab.changes(before, Cab.slots(swapped, Graft.Sockets))[1].what, "plug")
	end)

	t.test("cab: the counter reads the height in metres, and only turns the next drum at the end", function()
		local function read(m)
			local d = Cab.drums(m)
			return math.floor(d[1]) .. math.floor(d[2]) .. "." .. math.floor(d[3])
		end
		t.eq(read(9), "09.0")
		t.eq(read(10.6), "10.6")
		t.eq(read(23.9), "23.9")
		t.eq(read(0), "00.0")
		for i = 0, 400 do
			local d = Cab.drums(i / 10)
			t.near(d[1] * 10 + d[2] + d[3] / 10, i / 10, 0.001)
		end
		local d = Cab.drums(10.55)
		t.near(d[3], 5.5, 0.001)
		t.eq(d[2], 0)
	end)

	t.test("cab: needles, scope and cracks", function()
		t.ok(Cab.needle(0) > 0 and Cab.needle(1) < 0, "empty is left, full is right")
		t.near(Cab.needle(0.5), 0, 1e-6)
		t.near(Cab.needle(3), Cab.needle(1), 1e-6)
		local x, y = Cab.blip(0, 50, 200)
		t.near(x, 0, 1e-6)
		t.near(y, 0.5, 1e-6)
		x, y = Cab.blip(-900, 0, 200)
		t.near(x, -1, 1e-6)
		t.eq(Cab.crack(0, 1, 0.95), 0)
		t.eq(Cab.crack(0, 1, 0.8), 1)
		t.eq(Cab.crack(3, 1, 0.1), 3)
	end)

	t.test("cab: all lamps are on within 1.5 s, one after the other", function()
		t.eq(Cab.lit(1, 0), 0)
		for i = 1, Cab.Lamps do
			t.eq(Cab.lit(i, 1.5), 1, "lamp " .. i)
			if i > 1 then
				local mid = (i - 1) / (Cab.Lamps - 1) * (Cab.Boot - 0.2)
				t.ok(Cab.lit(i - 1, mid) > Cab.lit(i, mid), "lamp order " .. i)
			end
		end
	end)

	t.test("cab: the machine outgrows its pilot", function()
		local small, big = Climb.cell(9) / 2, Climb.cell(24) / 2
		t.near(Cab.pilot(small), 0.92, 0.01)
		local grew = Cab.pilot(big) / Cab.pilot(small)
		t.ok(grew > 1.3 and grew < 1.6, "pilot grows " .. grew)
		t.ok((big / small) / grew > 1.7, "the machine grows at least 1.7 times as much")
	end)

	t.test("cab: the driver is under life size at the start, and stays as large in the picture as you grow", function()
		local small = Climb.cell(9) / 2
		t.ok(Cab.inside(small) >= 0.8 and Cab.inside(small) <= 0.95)
		for _, tall in { 15, 24 } do
			local k = Climb.cell(tall) / 2
			-- the camera moves back with size ^ 0.86 (CameraDrive)
			local seen = Cab.inside(k) / Cab.inside(small) / (k / small) ^ 0.86
			t.ok(seen > 0.95 and seen < 1.15, "size in the picture at " .. tall .. " m: " .. seen)
			t.ok(Cab.inside(k) / k <= Cab.inside(small) / small, "never outgrows the cabin at " .. tall)
		end
	end)

	t.test("cab: the hint about V shows once, during foe 2", function()
		t.ok(Cab.hint(false, 2, 4, false, false))
		t.ok(not Cab.hint(true, 2, 4, false, false))
		t.ok(not Cab.hint(false, 1, 4, false, false))
		t.ok(not Cab.hint(false, 2, 1, false, false))
		t.ok(not Cab.hint(false, 2, 4, true, false))
		t.ok(not Cab.hint(false, 2, 4, false, true))
	end)
end
