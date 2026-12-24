-- lune run lab/art <out folder> [piece ...]: paints the pieces of the interface to raw files, art.py makes a page of them
local fs, process, luau = require("@lune/fs"), require("@lune/process"), require("@lune/luau")
local function load(p)
	return luau.load(luau.compile((fs.readFile(p):gsub("%-%-!strict", "")), { optimizationLevel = 2 }), { debugName = p, codegenEnabled = true })()
end
local Draw = load("src/client/Ui/Draw.luau")
local Art = load("src/client/Ui/Art.luau")
local Glyphs = load("src/client/Ui/Glyphs.luau")
Art.title = "Thimble Town"
local out = process.args[1]
local want = {}
for i = 2, #process.args do
	want[process.args[i]] = true
end
local total = 0
for name in Art.pieces do
	if next(want) == nil or want[name] then
		local t = os.clock()
		local c = Art.paint(Draw, Glyphs, name)
		local b = Draw.bytes(c)
		local s = os.clock() - t
		total += s
		print(string.format("%-14s %4d x %-4d %.2f s", name, c.w, c.h, s))
		fs.writeFile(`{out}/{name}.{c.w}x{c.h}.raw`, b)
	end
end
print(string.format("all %.2f s", total))
