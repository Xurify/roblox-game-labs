-- Layout sanity: the crowd must never be routed through furniture, stairs or walls.
local Maps = require("../src/shared/Sim/Maps")

local function segDist(px: number, pz: number, ax: number, az: number, bx: number, bz: number): number
	local vx, vz = bx - ax, bz - az
	local len2 = vx * vx + vz * vz
	local k = if len2 > 0 then math.clamp(((px - ax) * vx + (pz - az) * vz) / len2, 0, 1) else 0
	local dx, dz = px - (ax + vx * k), pz - (az + vz * k)
	return math.sqrt(dx * dx + dz * dz)
end

return function(t, _ctx)
	for _, map in Maps.List do
		local nav = Maps.buildNav(map)

		t.test(map.id .. ": nav graph is fully connected and every room has a way in", function()
			t.ok(Maps.navConnected(nav), "connected")
			for _, room in nav.rooms do
				t.ok(#room.neighbors > 0, room.id .. " has neighbours")
			end
		end)

		t.test(map.id .. ": vault, extracts, terminals and spawn rooms reference real rooms", function()
			t.ok(Maps.room(map, map.vault.room), "vault room")
			t.ok(Maps.room(map, map.bonusVault.room), "bonus vault room")
			for _, e in map.extracts do
				t.ok(Maps.room(map, e.room), "extract room " .. e.room)
			end
			for _, term in map.terminals do
				t.ok(Maps.room(map, term.room), "terminal room " .. term.room)
			end
			for _, id in map.spawnRooms do
				local r = Maps.room(map, id)
				t.ok(r and r.zone == "public", "spawn room is public: " .. id)
			end
			t.ok(#map.terminals >= 8, "enough terminals")
		end)

		t.test(map.id .. ": stairs sit on walls without doors", function()
			for _, s in map.stairs do
				for _, id in { s.lower, s.upper } do
					local room = Maps.room(map, id)
					assert(room)
					t.ok(not table.find(Maps.doorSides(map, room), s.side), id .. " has a door on its stair wall")
				end
			end
		end)

		t.test(map.id .. ": furniture, slots and fixtures keep clear of walkways and stairs", function()
			-- Walkway segments: nav edges on one floor level.
			local segs = {}
			for i, edges in nav.adj do
				for _, j in edges do
					local a, b = nav.nodes[i], nav.nodes[j]
					if i < j and a.y == b.y then
						table.insert(segs, { a.x, a.z, b.x, b.z, a.y })
					end
				end
			end
			local function clearance(x: number, y: number, z: number): number
				local best = math.huge
				for _, s in segs do
					if s[5] == y then
						best = math.min(best, segDist(x, z, s[1], s[2], s[3], s[4]))
					end
				end
				return best
			end
			local problems = {}
			for _, room in map.rooms do
				local stairSides = Maps.stairSidesIn(map, room)
				local function inStair(lx: number, lz: number, pad: number): boolean
					for _, side in stairSides do
						local x0, x1, z0, z1 = Maps.stairFootprint(side)
						if lx >= x0 - pad and lx <= x1 + pad and lz >= z0 - pad and lz <= z1 + pad then
							return true
						end
					end
					return false
				end
				local isBalcony = room.kind == "balcony" -- overlooks hug the rail
				for _, p in room.pois do
					local x, y, z = Maps.toWorld(map, room, p.x, p.z)
					if not isBalcony and (math.abs(p.x) > 16 or math.abs(p.z) > 16) then
						table.insert(problems, `{room.id} poi {p.kind} outside room`)
					end
					if inStair(p.x, p.z, 3) then
						table.insert(problems, `{room.id} poi {p.kind} on stairs`)
					end
					if not isBalcony and clearance(x, y, z) < 4 then
						table.insert(problems, `{room.id} poi {p.kind} blocks a walkway ({clearance(x, y, z)})`)
					end
					for _, s in Maps.poiSlots(p) do
						if inStair(s[1], s[2], 1) then
							table.insert(problems, `{room.id} slot near {p.kind} on stairs`)
						end
						if math.abs(s[1]) > 18 or (math.abs(s[2]) > 18 and not isBalcony) then
							table.insert(problems, `{room.id} slot near {p.kind} in a wall`)
						end
					end
				end
				for _, term in map.terminals do
					if term.room == room.id then
						local x, y, z = Maps.toWorld(map, room, term.x, term.z)
						if inStair(term.x, term.z, 2) then
							table.insert(problems, `{room.id} terminal on stairs`)
						end
						if clearance(x, y, z) < 3 then
							table.insert(problems, `{room.id} terminal blocks a walkway`)
						end
					end
				end
			end
			t.ok(#problems == 0, table.concat(problems, "; "))
		end)
	end
end
