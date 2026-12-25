--!nocheck
-- A sheet of the kids' drawings without Studio: lune run scripts/draw_sheet out.ppm. Rows: families; columns: the six things to draw
local fs = require("@lune/fs")
local process = require("@lune/process")
local Draw = require("../src/client/Cosy/Draw")
local Town = require("../src/shared/Town")
local W, H, GAP = 160, 128, 8
-- one kid of each of the 15 families
local kids, seen = {}, { lantern = true }
for n = 1, 99 do
	local id = string.format("kid_%02d", n)
	local k = Town.KIDS[id]
	if k and not seen[k.home] then
		seen[k.home] = true
		table.insert(kids, id)
	end
end
table.sort(kids, function(a, b)
	return Town.KIDS[a].home < Town.KIDS[b].home
end)
local cols = 7
local wide, high = cols * (W + GAP) + GAP, #kids * (H + GAP) + GAP
local out = buffer.create(wide * high * 3)
buffer.fill(out, 0, 110)
local since = os.clock()
for r, kid in kids do
	local k = Town.KIDS[kid]
	for c = 1, cols do
		local f = if c < cols
			then Draw.make({ kid = kid, home = k.home, kind = k.kind, look = c }, W, H)
			else Draw.badge(k.kind, Town.HOMES[k.home].colour, H)
		for y = 0, H - 1 do
			for x = 0, (if c < cols then W else H) - 1 do
				local a, b, d = f(x + 0.5, y + 0.5)
				local i = (((r - 1) * (H + GAP) + GAP + y) * wide + (c - 1) * (W + GAP) + GAP + x) * 3
				buffer.writeu8(out, i, math.clamp(a, 0, 1) * 255)
				buffer.writeu8(out, i + 1, math.clamp(b, 0, 1) * 255)
				buffer.writeu8(out, i + 2, math.clamp(d, 0, 1) * 255)
			end
		end
	end
end
print(string.format("%.2f s a picture", (os.clock() - since) / #kids / cols))
fs.writeFile(process.args[1] or "drawings.ppm", string.format("P6\n%d %d\n255\n", wide, high) .. buffer.tostring(out))
