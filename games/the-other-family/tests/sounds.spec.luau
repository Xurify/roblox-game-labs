--!nocheck
-- Reads the sound list as text: every layer names takes that exist, every number has a line in docs/sounds.md.
local fs = require("@lune/fs")

return function(t)
	local text = fs.readFile("src/client/Sound.luau")
	local from = assert(text:find("local TAKES", 1, true))
	local to = assert(text:find("local LOOPS", from, true))
	local last = assert(text:find("Sfx.setup(TAKES", to, true))
	local takes, recipes = {}, {}
	for name in text:sub(from, to):gmatch("\n\t(%w+) = {") do
		takes[name] = true
	end
	for name in text:sub(to, last):gmatch("\n\t(%w+) = {") do
		recipes[name] = true
	end
	t.test("every layer names takes that exist", function()
		local n = 0
		for name in text:sub(to, last):gmatch('s = "(%w+)"') do
			n += 1
			t.ok(takes[name], "no takes called " .. name)
		end
		t.ok(n > 60, "layers found: " .. n)
	end)
	t.test("every sound the game asks for exists", function()
		for _, file in
			{
				"Main.client",
				"Hud",
				"Stage",
				"Moments/init",
				"Moments/Pane",
				"Ui/Key",
				"Ui/Sign",
				"Ui/Score",
				"Ui/Nerves",
				"Ui/Settings",
			}
		do
			for name in fs.readFile("src/client/" .. file .. ".luau"):gmatch('Sound%.play%("(%w+)"') do
				t.ok(recipes[name], file .. " plays " .. name)
			end
			for name in fs.readFile("src/client/" .. file .. ".luau"):gmatch('hear%("(%w+)"') do
				t.ok(recipes[name], file .. " plays " .. name)
			end
		end
	end)
	t.test("every number has a line in docs/sounds.md and stands in this file only", function()
		local doc = fs.readFile("docs/sounds.md")
		for id in text:sub(from, last):gmatch("%f[%d](%d%d%d%d%d%d%d%d%d+)%f[%D]") do
			t.ok(doc:find(id, 1, true), "no line for " .. id)
		end
		for _, dir in { "src/client", "src/client/Look", "src/client/Kit", "src/server", "src/shared" } do
			for _, file in fs.readDir(dir) do
				if file:find("%.luau$") and file ~= "Sound.luau" then
					t.ok(not fs.readFile(dir .. "/" .. file):find("%f[%d]%d%d%d%d%d%d%d%d%d%d%f[%D]"), file)
				end
			end
		end
	end)
	t.test("no built-in sounds", function()
		t.ok(not text:find("rbxasset://sounds", 1, true))
	end)
end
