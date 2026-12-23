-- The sound list is plain text as far as Lune can tell, so this reads it as text: every layer names takes that exist,
-- everything heard often has enough takes, and the built-in plastic sounds stay out for good.
local fs = require("@lune/fs")

return function(t)
	local text = fs.readFile("src/client/Sound.luau")
	local from = assert(text:find("local TAKES", 1, true))
	local to = assert(text:find("local LOOPS", from, true))
	local last = assert(text:find("Sfx.setup(TAKES", to, true))
	local takes = {}
	for name, body in text:sub(from, to):gmatch("\n\t(%w+) = {(.-)\n\t}") do
		local n = 0
		for asset, start, len, level in body:gmatch("{ (%d+), ([%d.]+), ([%d.]+), ([%d.]+) }") do
			n += 1
			t.ok(#asset >= 9 and tonumber(start) >= 0, name .. ": odd take")
			t.ok(tonumber(len) > 0.1 and tonumber(len) < 6, name .. ": odd length " .. len)
			t.ok(tonumber(level) > 0 and tonumber(level) <= 13, name .. ": odd level " .. level)
		end
		if n == 0 and body:find("%d") then
			n = 1
		end
		takes[name] = n
	end
	t.test("every layer names takes that exist", function()
		local n = 0
		for name in text:sub(to, last):gmatch('s = "(%w+)"') do
			n += 1
			t.ok(takes[name], "no takes called " .. name)
		end
		t.ok(n > 60, "layers found: " .. n)
	end)
	t.test("three takes or more of everything heard often", function()
		for _, name in
			{
				"foot",
				"plank",
				"rug",
				"wooden",
				"limbs",
				"knock",
				"bolt",
				"door",
				"windup",
				"scrape",
				"crack",
				"scatter",
			}
		do
			t.ok((takes[name] or 0) >= 3, name .. " has " .. tostring(takes[name]))
		end
		for _, name in
			{ "bell", "teeth", "snap", "lever", "whirr", "ratchet", "chip", "cloth", "pour", "strings", "press" }
		do
			t.ok((takes[name] or 0) >= 3, name .. " has " .. tostring(takes[name]))
		end
	end)
	t.test("no built-in sounds", function()
		for _, file in { "src/client/Sound.luau", "src/client/Kit/Sfx.luau", "src/client/Main.client.luau" } do
			t.ok(not fs.readFile(file):find("rbxasset://sounds", 1, true), file)
		end
	end)
end
