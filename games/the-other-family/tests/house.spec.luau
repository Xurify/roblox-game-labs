--!nocheck
local Config = require("../src/shared/Config")
local House = require("../src/shared/Sim/House")

local open = function()
	return false
end
local shut = function()
	return true
end

return function(t)
	t.test("six to eight rooms, and every room can be reached from every other", function()
		t.ok(#House.rooms >= 6 and #House.rooms <= 8, "rooms " .. #House.rooms)
		for _, a in House.rooms do
			for _, b in House.rooms do
				t.ok(House.steps[a][b], a .. " to " .. b)
			end
		end
	end)
	t.test("walking the path really arrives, at any thing from any room", function()
		for _, from in House.rooms do
			local k = House.cells[from]
			for _, def in House.things do
				local c, x, z = House.stand(def, from)
				local cell, px, pz = from, House.free(from, (k.x0 + k.x1) / 2, (k.z0 + k.z1) / 2)
				local path = House.path(cell, px, pz, c, x, z)
				local n = 0
				for _, w in path do
					while (w.x - px) ^ 2 + (w.z - pz) ^ 2 > 0.3 do
						local dx, dz = w.x - px, w.z - pz
						local d = math.sqrt(dx * dx + dz * dz)
						local s = math.min(0.5, d)
						cell, px, pz = House.move(cell, px, pz, dx / d * s, dz / d * s, Config.Body, open)
						n += 1
						if n > 900 then
							error(`stuck from {from} to {def.id} in {cell} at {px // 1},{pz // 1}`)
						end
					end
				end
				t.ok((x - px) ^ 2 + (z - pz) ^ 2 < 1, `arrives at {def.id} from {from}`)
			end
		end
	end)
	t.test("a shut door stops people and looks", function()
		local eye = Config.Eye
		t.ok(House.sight("kitchen", 22, 10.5, eye, "hall", 34, 10.5, eye, open), "through the open door")
		t.ok(not House.sight("kitchen", 22, 10.5, eye, "hall", 34, 10.5, eye, shut), "not through the shut one")
		local cell, x = "kitchen", 24
		local z = 10.5
		for _ = 1, 40 do
			cell, x, z = House.move(cell, x, z, 0.4, 0, Config.Body, shut)
		end
		t.eq(cell, "kitchen", "stays in the kitchen")
	end)
	t.test("nobody sees through a floor", function()
		t.ok(
			not House.sight("kitchen", 14, 12, Config.Eye, "nursery", 14, 14, House.cells.nursery.y + 4, open),
			"kitchen to nursery"
		)
	end)
end
