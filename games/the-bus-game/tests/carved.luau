-- A carved place without Studio: runs the drawing code of src/client/Places under Lune and gives back what it carved.
-- carved("School") -> { spot, set, walls }   walls = what stops people there, made as Places/init makes it
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local R = require("@lune/roblox")
local task = require("@lune/task")
local SRC = "src"

local any: any
any = setmetatable({}, {
	__index = function()
		return any
	end,
	__call = function()
		return any
	end,
})
local node
local meta = {}
function meta.__index(t, k)
	if k == "Parent" then
		return node(string.match(t.path, "^(.*)/[^/]+$"))
	elseif k == "WaitForChild" or k == "FindFirstChild" then
		return function(_, n)
			return node(t.path .. "/" .. n)
		end
	end
	return node(t.path .. "/" .. k)
end
function node(path)
	return setmetatable({ path = path }, meta)
end
local game_ = {
	GetService = function(_, name)
		return if name == "ReplicatedStorage" then { Shared = node(SRC .. "/shared") } else any
	end,
}
local cache = {}
local function req(n)
	local path = n.path
	if cache[path] == nil then
		if string.find(path, "Kit/Pace$") then
			cache[path] = { rest = function() end }
		else
			local file = if fs.isFile(path .. ".luau") then path .. ".luau" else path .. "/init.luau"
			cache[path] = luau.load(fs.readFile(file), {
				debugName = path,
				codegenEnabled = true,
				environment = {
					script = n,
					require = req,
					game = game_,
					Vector3 = R.Vector3,
					Vector2 = R.Vector2,
					CFrame = R.CFrame,
					Color3 = R.Color3,
					Enum = R.Enum,
					Instance = R.Instance,
					task = task,
					workspace = any,
					Content = any,
				},
			})()
		end
	end
	return cache[path]
end

return function(name: string): any
	local Craft = req(node(SRC .. "/client/Places/Kit/Craft"))
	local Walls = req(node(SRC .. "/shared/Sim/Walls"))
	local spot = req(node(SRC .. "/client/Places/Spots/" .. name))
	local set = Craft.set()
	spot.carve(set, R.Color3.new(1, 0.7, 0.3), "lantern")
	local g = Walls.new({ -62, spot.back or -26, 62, 15 })
	-- Solid.KNEE and Solid.HEAD
	set:solid(g, 0, 1.15, 5.2)
	return { spot = spot, set = set, walls = g }
end
