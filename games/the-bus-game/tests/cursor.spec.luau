--!nocheck
-- The arrow of the mouse: there as long as anybody needs it, and only src/client/Cursor.luau switches it
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local function fresh()
	local input = { MouseIconEnabled = false }
	local game = {
		GetService = function()
			return input
		end,
	}
	local C = luau.load(fs.readFile("src/client/Cursor.luau"), { environment = { game = game, next = next } })()
	return C, input
end
return function(t)
	t.test("a menu shows the arrow while one walks, and closing one leaves it to the other", function()
		local C, input = fresh()
		C.need("start", false)
		t.ok(not input.MouseIconEnabled, "walking has an arrow")
		C.need("desk", true)
		C.need("settings", true)
		t.ok(input.MouseIconEnabled, "a menu without an arrow")
		C.need("settings", false)
		t.ok(input.MouseIconEnabled, "one menu took it from the other")
		C.need("desk", false)
		t.ok(not input.MouseIconEnabled, "it stayed")
	end)
	t.test("nobody else switches it", function()
		local function walk(dir)
			for _, name in fs.readDir(dir) do
				local path = dir .. "/" .. name
				if fs.isDir(path) then
					walk(path)
				elseif string.find(name, "%.luau$") and name ~= "Cursor.luau" then
					local s = fs.readFile(path)
					t.ok(not string.find(s, "MouseIconEnabled%s*=[^=]"), path .. " switches the arrow itself")
				end
			end
		end
		walk("src/client")
	end)
end
