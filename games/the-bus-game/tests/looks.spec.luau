--!strict
-- No two kids of the class look the same. The looks live in client files that Lune cannot run, so their table is read as text.
local fs = require("@lune/fs")
local Town = require("../src/shared/Town")
return function(t: any)
	for _, kind in { "Hare", "Fox", "Duckling", "Hedgehog" } do
		t.test(`every {string.lower(kind)} looks different`, function()
			local text = fs.readFile("src/client/Folk/Kids/" .. kind .. ".luau")
			local block = string.match(text, "local LOOKS.-= {(.-)\r?\n}")
			assert(block, kind .. " has no table of looks")
			local rows: { string } = {}
			for row in string.gmatch(block, "{ ([^{}]+) }") do
				table.insert(rows, row)
			end
			local seen: { [string]: string } = {}
			for id, kid in Town.KIDS :: { [string]: any } do
				if kid.kind == string.lower(kind) then
					local look = (tonumber(string.sub(id, 5)) :: number) * 7 + 3 -- as in Sim/Plan
					local fur, coat = string.match(rows[(look - 1) % #rows + 1], "^(%d), (%d)")
					local wears = `{fur}/{coat}`
					t.eq(if seen[wears] then `{id} looks like {seen[wears]}` else "", "")
					seen[wears] = id
				end
			end
		end)
	end
end
