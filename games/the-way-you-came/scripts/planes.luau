--!nocheck
-- `lune run scripts/planes 1 3`: every place where two faces lie in one plane and flicker, grouped by what they look like.
local process = require("@lune/process")
local Bricks = require("../tests/bricks")
for _, n in process.args do
	local list = Bricks.house(tonumber(n))
	local t = os.clock()
	local fights = Bricks.fights(list)
	print(`night {n}: {#list} parts, {#fights} overlaps ({math.floor((os.clock() - t) * 1000)} ms)`)
	local kinds = {}
	for _, f in fights do
		local function s(p)
			local v = { p.Size.X, p.Size.Y, p.Size.Z }
			table.sort(v)
			return string.format("%.2fx%.2f", v[1], v[2])
		end
		local k = `{s(f.a)} | {s(f.b)} | n {math.round(f.n.X)},{math.round(f.n.Y)},{math.round(f.n.Z)}`
		kinds[k] = kinds[k] or { 0, f }
		kinds[k][1] += 1
	end
	local names = {}
	for k in kinds do table.insert(names, k) end
	table.sort(names, function(a, b) return kinds[a][1] > kinds[b][1] end)
	for i = 1, math.min(#names, 30) do
		local f = kinds[names[i]][2]
		print(string.format("%4d  %s  e.g. %.2f,%.2f,%.2f  %.2fx%.2f", kinds[names[i]][1], names[i], f.at.X, f.at.Y, f.at.Z, f.w, f.h))
	end
end
