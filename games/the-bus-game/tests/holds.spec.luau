-- A job that takes time has to be held on the screen too: a tap is a different question, and the server only says no.
-- "Sit" beside the kid who packs its bag was missing here once, and nobody could calm it that way
local fs = require("@lune/fs")
return function(t)
	t.test("every job the rules want held is held by the button", function()
		local ride = fs.readFile("src/client/Ride.luau")
		local list = string.match(ride, "local HOLDS = {(.-)\n}") or ""
		local found = 0
		for _, name in fs.readDir("src/shared/Sim") do
			if string.sub(name, -5) == ".luau" then
				local text = "\n" .. string.gsub(fs.readFile("src/shared/Sim/" .. name), "\r", "")
				for _, head in { "\n\tfunction %u%a*%.hold(%b())(.-)\n\tend\n", "\nlocal function (holdOf)(.-)\nend\n" } do
					for _, body in string.gmatch(text, head) do
						for kind in string.gmatch(body, 'kind == "(%a+)"') do
							found += 1
							t.ok(string.find(list, "\t" .. kind .. " = true", 1, true) ~= nil, name .. ": " .. kind)
						end
					end
				end
			end
		end
		t.ok(found >= 11, "the search still finds the jobs: " .. found)
	end)
end
