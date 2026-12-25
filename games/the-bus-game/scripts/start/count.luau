--!nocheck
--[[ count: how many pieces have to be carved and baked at the start, in which order, without Studio.
  lune run scripts/start/count [list]
Runs the real code of the bus, the hall and the first landscape with stand-ins for Roblox and counts every Mesh.build. ]]
local process = require("@lune/process")
local R = require("@lune/roblox")
local fake = require("./fake")(1600, 900, { world = true })
local list = process.args[1] == "list"

local step, steps, order = "", {}, {}
local function begin(name)
	step = name
	steps[name] = { pieces = 0, triangles = 0, by = {}, same = 0, seen = {} }
	table.insert(order, name)
end
local lines = {}
fake.replace["client/Kit/Mesh"] = function(req)
	local Mesh = fake.load("client/Kit/Mesh")
	Mesh.build = function(b, o)
		if #b.f == 0 then
			return nil
		end
		local s = steps[step]
		local lo, hi = R.Vector3.one * math.huge, R.Vector3.one * -math.huge
		local sum = 0
		for i, p in b.p do
			lo, hi = lo:Min(p), hi:Max(p)
			sum += (p.X * 3 + p.Y * 7 + p.Z * 13 + b.c[i].R * 17) * (i % 97 + 1)
		end
		s.pieces += 1
		s.triangles += #b.f // 3
		local name = o and o.name or "?"
		local key = string.format("%d %.2f", #b.f, sum)
		if s.seen[key] then
			s.same += 1
			name ..= " = " .. s.seen[key]
		else
			s.seen[key] = name
		end
		table.insert(lines, string.format("%-10s %6d  %s", step, #b.f // 3, name))
		local part = fake.make("MeshPart")
		part.Size, part.CFrame, part.Name = hi - lo, R.CFrame.new(), name
		part:SetAttribute("Offset", (lo + hi) / 2)
		return part
	end
	return Mesh
end
fake.replace["client/Kit/Pace"] = function()
	return {
		rest = function() end,
		fast = true,
		waiting = function()
			return 0
		end,
		spent = {},
	}
end
for _, quiet in { "Sound", "SoundKit", "Sounds/Library", "Sounds/Desk", "Kit/Sfx", "Road/Kit/Sfx" } do
	fake.replace["client/" .. quiet] = function()
		return fake.any
	end
end
local world = fake.make("Folder")
local function part(name, fn)
	begin(name)
	local ok, why = pcall(fn)
	if not ok then
		print("FAILED " .. name .. ": " .. tostring(why))
	end
end
part("bus", function()
	fake.bus = fake.req("client/Bus").new(world)
end)
part("hall", function()
	local kit = setmetatable({ parent = world, bus = fake.bus }, {
		__index = function()
			return fake.any
		end,
	})
	fake.req("client/Places").workshop(kit)
end)
part("hill", function()
	fake.req("client/Road/Hill").load()
end)
if list then
	print(table.concat(lines, "\n"))
end
for _, name in order do
	local s = steps[name]
	print(
		string.format(
			"%-6s %4d pieces %8d triangles, %d of them the same as another one",
			name,
			s.pieces,
			s.triangles,
			s.same
		)
	)
end
