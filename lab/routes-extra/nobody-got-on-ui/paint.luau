-- pictures without Studio: lune run paint.luau <dir> <name>... Paints pictures of Ui/Shelf as raw files for paint.py
local fs, process, luau, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/luau"), require("@lune/roblox")
local C = process.cwd .. "games/nobody-got-on/src/client/Ui/"
local made = {}
local node = { Parent = {} }
for _, n in { "Canvas", "Look", "Places", "Picto", "Goods", "Shelf" } do node.Parent[n] = n end
local env = {
	Vector2 = roblox.Vector2, Color3 = roblox.Color3, Enum = roblox.Enum, script = node,
	Random = { new = function(seed)
		local s = seed or 1
		local function n() s = (s * 16807 + 11) % 2147483647 return s / 2147483647 end
		return { NextNumber = function(_, a, b) return (a or 0) + n() * ((b or 1) - (a or 0)) end, NextInteger = function(_, a, b) return a + math.floor(n() * (b - a + 1)) end }
	end },
	game = { GetService = function() return {} end }, task = { spawn = function() end, defer = function() end, wait = function() end }, os = os,
	Font = { new = function() return {} end },
}
env.require = function(w)
	if not made[w] then made[w] = luau.load(fs.readFile(C .. w .. ".luau"), { debugName = w, environment = env, codegenEnabled = true })() end
	return made[w]
end
local Canvas, Goods = env.require("Canvas"), env.require("Goods")
local jobs = {}
Goods.paint = function(name, w, h, k, fn) jobs[name] = { w, h, k, fn } end
local Shelf = env.require("Shelf")
Canvas.slice = 1e9
Shelf.fill()
local args = process.args
for i = 2, #args do
	local j = jobs[args[i]]
	local c = Canvas.new(j[1], j[2], j[3])
	j[4](c)
	fs.writeFile(args[1] .. "/" .. args[i] .. ".raw", c.buf)
	fs.writeFile(args[1] .. "/" .. args[i] .. ".txt", c.pw .. " " .. c.ph)
end
