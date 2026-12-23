-- Reads the sound lists of the bus game outside of Roblox and prints them as JSON. Used by sound_hear.py.
-- lune run lab/sound_dump.luau games/nobody-got-on
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")
local ROOT = process.args[1] .. "/src/client/"

-- everything a list may ask for, without the engine
local nothing: any
nothing = setmetatable({}, {
	__index = function()
		return nothing
	end,
	__call = function()
		return nothing
	end,
})
local Vector3 = {
	new = function(x, y, z)
		return { x, y, z }
	end,
}
local function here(name: string): any
	return setmetatable({ name = name }, {
		__index = function(_, k)
			return here(k)
		end,
	})
end
local function read(path: string, give: { [string]: any }): any
	local env = {
		Vector3 = Vector3,
		script = here(""),
		-- another list next to this one is read, anything else stays empty
		require = function(what)
			return if type(what) == "table" and what.name == "Places" then read("Sounds/Places.luau", give) else give
		end,
	}
	return luau.load(fs.readFile(ROOT .. path), { debugName = path, environment = env })()
end

local out = {}
local Library = read("Sounds/Library.luau", {})
out.bus = { cuts = Library.CUTS, loops = Library.LOOPS, recipes = read("Sounds/Recipes.luau", nothing) }
read("Folk/Sounds.luau", {
	setup = function(cuts, recipes)
		out.folk = { cuts = cuts, recipes = recipes }
	end,
})
print(serde.encode("json", out))
