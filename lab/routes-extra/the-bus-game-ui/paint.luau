-- pictures without Studio: lune run paint.luau <dir> <name>... Paints pictures of Ui/Shelf as raw files for paint.py
local fs, process, luau, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/luau"), require("@lune/roblox")
local C = process.cwd .. "games/the-bus-game/src/client/Ui/"
local made = {}
local node = { Parent = {} }
for _, n in { "Canvas", "Look", "Places", "Marks", "Picto", "Goods", "Shelf", "Faces", "StockMore", "Stock" } do node.Parent[n] = n end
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
local Shelf, Stock = env.require("Shelf"), env.require("Stock")
Canvas.slice = 1e9
Shelf.fill()
Stock.fill()
local args = process.args
if args[1] == "time" then -- how long each one takes
	local list = {}
	local sum = 0
	for name, j in jobs do
		local t = os.clock()
		j[4](Canvas.new(j[1], j[2], j[3]))
		t = os.clock() - t
		sum += t
		table.insert(list, { name, t, j[1] * j[2] * j[3] * j[3] })
	end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	for i = 1, 30 do local l = list[i] print(string.format("%-14s %6.2f s %8d px", l[1], l[2], l[3])) end
	print(#list, "pictures", string.format("%.1f s", sum))
	return
end
for i = 2, #args do
	local j = assert(jobs[args[i]], args[i])
	local c = Canvas.new(j[1], j[2], j[3])
	j[4](c)
	fs.writeFile(args[1] .. "/" .. args[i] .. ".raw", c.buf)
	fs.writeFile(args[1] .. "/" .. args[i] .. ".txt", c.pw .. " " .. c.ph)
end
