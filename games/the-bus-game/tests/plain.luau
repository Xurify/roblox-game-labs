-- BusPlan and Sample for tests and simulations, with Luau's own fast vectors instead of Roblox's.
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local CF = {}
CF.__index = CF
CF.__mul = function(a, _)
	return a
end
local function cf(at)
	return setmetatable({ Position = at, X = at.X, Y = at.Y, Z = at.Z }, CF)
end
local zero = vector.create(0, 0, 0)
local env = {
	Vector3 = { new = vector.create, zero = zero },
	Vector2 = {
		new = function(x, y)
			return { X = x, Y = y }
		end,
	},
	CFrame = {
		new = function(x, y, z)
			return cf(if type(x) == "number" then vector.create(x, y, z) else x or zero)
		end,
		lookAt = cf,
		Angles = function()
			return cf(zero)
		end,
	},
}

local Plain = {}
Plain.BusPlan = luau.load(
	fs.readFile("src/shared/BusPlan.luau"),
	{ debugName = "BusPlan", environment = env, codegenEnabled = true }
)()
Plain.Sample = luau.load(fs.readFile("src/shared/Sample.luau"), {
	debugName = "Sample",
	environment = {
		script = { Parent = {} },
		require = function()
			return {}
		end,
	},
})()
return Plain
