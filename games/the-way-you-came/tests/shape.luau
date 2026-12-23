--!nocheck
-- What every night has to be, whoever made it. Used by night.spec and endless.spec.
local House = require("../src/shared/Sim/House")
local Night = require("../src/shared/Sim/Night")
local Rooms = require("../src/shared/Sim/Rooms")
local Walk = require("../src/shared/Sim/Walk")

return function(t, h, plan)
	local way = Night.way(h)
	t.near(way.length, plan.length, if h.night == 1 then 15 else 30, "length")
	-- no loops: doors of a tree
	local open = 0
	for _, r in h.rooms do
		if not r.closed then
			open += 1
		end
	end
	t.eq(#h.doors, open - 1, "one way in and back")
	for _, d in h.doors do
		t.ok(d.style == "arch" or d.style == "open", "nothing that opens and shuts")
	end
	local seen = {}
	for _, r in h.rooms do
		t.ok(r.z >= 0, "in front of the house")
		for x = r.x, r.x + r.w - 1 do
			for z = r.z, r.z + r.d - 1 do
				t.ok(not seen[x * 1000 + z], "rooms overlap")
				seen[x * 1000 + z] = true
			end
		end
	end
	local e, p = h.rooms[1], h.rooms[h.person.room]
	t.ok(e.w >= 3 and e.d >= 2, "entrance hall")
	t.ok(p.w >= 2 and p.d >= 2, "person's room")
	t.eq(#h.treasures, plan.treasure, "treasure")
	t.eq(#h.buttons, plan.buttons, "buttons")
	t.eq(#h.traps, plan.traps, "traps")
	for _, tr in h.treasures do
		t.eq(#h.rooms[tr.room].doors, 1, "treasure in a dead end")
	end
	-- narrow pieces: 20 long, wide pockets on both sides
	local sum = 0
	for _, n in way.narrow do
		t.near(n[2] - n[1], 20, 0.5, "narrow length")
		sum += 20
	end
	if plan.narrow > 0 then
		t.ok(sum / way.length > 0.18 and sum / way.length < 0.42, "narrow share " .. sum / way.length)
	else
		t.eq(sum, 0)
	end
	for _, d in h.doors do
		t.ok(not (h.rooms[d.a].narrow and h.rooms[d.b].narrow), "no pocket between two narrow pieces")
	end
	local court = false
	for _, r in h.rooms do
		court = court or r.kind == "court"
	end
	if plan.gate then
		t.ok(h.gate and h.lever, "gate and lever")
		t.eq(h.gate.width, 8)
		t.eq(h.doors[h.gate.door].style, "open")
		t.near(way.gate - way.lever, 85, 22, "lever to gate")
	else
		t.eq(h.gate, nil)
	end
	-- nothing stands on the yarn, on the way to a treasure, or on a button
	local solid = {}
	for _, b in h.blocks do
		table.insert(solid, { x0 = b.x - b.w / 2, z0 = b.z - b.d / 2, x1 = b.x + b.w / 2, z1 = b.z + b.d / 2 })
	end
	for _, r in h.rooms do
		for _, it in r.items do
			local s = Rooms.items[it.what]
			local w, d = s.w, s.d
			if it.face % 2 == 1 then
				w, d = d, w
			end
			table.insert(solid, { x0 = it.x - w / 2, z0 = it.z - d / 2, x1 = it.x + w / 2, z1 = it.z + d / 2 })
		end
	end
	for i = 2, #h.route do
		for _, b in solid do
			t.ok(not Walk.hits(h.route[i - 1], h.route[i], b, 1.3), "furniture on the yarn")
		end
	end
	for _, tr in h.treasures do
		local r = Walk.route(h, 1, { x = h.start.x, z = 0 }, tr.room, tr)
		local at = { x = h.start.x, z = 0 }
		for _, w in r.ways do
			for _, b in solid do
				t.ok(not Walk.hits(at, w, b, 1.1), "furniture on the way to a treasure")
			end
			at = w
		end
	end
	for _, list in { h.buttons, h.traps, { h.person } } do
		for _, o in list do
			for _, b in solid do
				t.ok(
					not (o.x > b.x0 - 0.3 and o.x < b.x1 + 0.3 and o.z > b.z0 - 0.3 and o.z < b.z1 + 0.3),
					"something inside the furniture"
				)
			end
		end
	end
	for _, r in h.rooms do
		local lit = r.closed or r.narrow or r.kind == "bay"
		for _, l in h.lamps do
			lit = lit or l.room == r.id
		end
		t.ok(lit, "a room without a lamp: " .. r.kind)
	end
	return court
end
