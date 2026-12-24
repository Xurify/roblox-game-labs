-- Paints the surfaces of Look/Skins without Roblox and writes them as raw pictures; scripts/skins.py puts them on one sheet.
-- lune run scripts/skins <out folder> [name ...]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local out = process.args[1]
local pictures = {}
local content = {
	fromObject = function(o)
		return o
	end,
}
local service = {}
function service:CreateEditableImage(o)
	local img = { n = o.Size.X }
	function img:WritePixelsBuffer(_, _, b)
		self.b = b
	end
	return img
end
function service:CreateSurfaceAppearanceAsync(maps)
	table.insert(pictures, maps)
	return { maps = maps }
end
local Skins = luau.load(luau.compile(fs.readFile("src/client/Look/Skins.luau"), { optimizationLevel = 2 }), {
	debugName = "Skins",
	environment = {
		game = {
			GetService = function()
				return service
			end,
		},
		Color3 = roblox.Color3,
		Vector2 = roblox.Vector2,
		Content = content,
		task = { wait = function() end },
		warn = print,
	},
})()
local names = {}
for i = 2, #process.args do
	table.insert(names, process.args[i])
end
if #names == 0 then
	names = Skins.names
end
for _, name in names do
	local t = os.clock()
	Skins.load({ name })
	local maps = Skins.get(name).maps
	fs.writeFile(out .. "/" .. name .. "_" .. maps.ColorMap.n .. ".raw", maps.ColorMap.b)
	fs.writeFile(out .. "/" .. name .. "-relief_" .. maps.NormalMap.n .. ".raw", maps.NormalMap.b)
	print(name, math.floor((os.clock() - t) * 1000) .. " ms")
end
