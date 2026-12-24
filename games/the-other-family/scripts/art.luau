--!nocheck
-- Paints pieces of the interface without Studio: lune run scripts/art <folder> <name> [<name> ...], then
-- python scripts/art.py <folder> puts them on one sheet.
local fs = require("@lune/fs")
local process = require("@lune/process")
local Art = require("../src/client/Ui/Art")
local dir = process.args[1]
if not fs.isDir(dir) then
	fs.writeDir(dir)
end
for i = 2, #process.args do
	local name = process.args[i]
	local t = os.clock()
	local p = Art.Pieces[name]()
	fs.writeFile(string.format("%s/%s_%dx%d.rgba", dir, name, p.w, p.h), buffer.tostring(p.data))
	print(name, p.w, p.h, string.format("%.2f s", os.clock() - t))
end
