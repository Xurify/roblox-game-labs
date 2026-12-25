--!nocheck
-- writes the yard of the depot as the real code carves it: lune run scripts/start/yard <yard.js>. Drawn by yard.mjs
local fs = require("@lune/fs")
local process = require("@lune/process")
local R = require("@lune/roblox")
local serde = require("@lune/serde")
local fake = require("./fake")(1600, 900, { world = true })
fake.replace["client/Kit/Pace"] = function()
	return { rest = function() end, fast = true }
end
fake.replace["client/Kit/Mesh"] = function()
	local Mesh = fake.load("client/Kit/Mesh")
	Mesh.build = function(b, o)
		local p = fake.make("MeshPart")
		p.geo, p.smooth, p.glow = b, o.smooth or 35, o.material ~= nil
		return p
	end
	return Mesh
end
local Shapes = fake.req("client/Depot/Shapes")
local Plan = fake.req("shared/DepotPlan")
local BusPlan = fake.req("shared/BusPlan")
local made = Shapes.build()
local function pack(part)
	if not part then
		return nil
	end
	local p, c = {}, {}
	for i, v in part.geo.p do
		local k = part.geo.c[i]
		for _, x in { v.X, v.Y, v.Z } do
			table.insert(p, math.round(x * 1000))
		end
		for _, x in { k.R, k.G, k.B } do
			table.insert(c, math.clamp(math.round(x * 255), 0, 255))
		end
	end
	return { p = p, c = c, f = part.geo.f, smooth = part.smooth, mat = if part.glow then "Neon" else "" }
end
local function pair(q)
	return { body = pack(q.body), glow = pack(q.glow) }
end
local function numbers(at)
	return { at:GetComponents() }
end
local out = {
	houses = {},
	places = {},
	buses = {},
	lamps = {},
	lamp = pair(made.lamp),
	yard = pair(made.yard),
	green = pair(made.green),
	stand = {},
}
for i, h in made.house do
	out.houses[i] = pair(h)
end
for _, h in Shapes.HOUSES do
	table.insert(out.places, { n = h.n, at = numbers(h.at) })
end
for i, frame in Plan.BUS do
	table.insert(out.buses, numbers(Shapes.at(frame)))
	table.insert(out.stand, numbers(Shapes.at(Plan.before(i, 1))))
end
for _, at in Plan.LAMPS do
	table.insert(out.lamps, { at.X, 0, at.Z })
end
out.board = numbers(Shapes.at(Plan.BOARD))
out.sign = numbers(R.CFrame.new() * fake.req("client/Depot/Sign").AT)
out.x, out.z0, out.z1 = Plan.X, Plan.Z0, Plan.Z1
fs.writeFile(process.args[1], "window.YARD=" .. serde.encode("json", out))
local n = 0
for _, q in { made.yard, made.green, made.lamp, made.house[1], made.house[2], made.house[3] } do
	for _, part in { q.body, q.glow } do
		if #part.geo.f == 0 then
			continue
		end
		n += 1
		print(#part.geo.f // 3 .. " triangles")
	end
end
print(n .. " pieces")
