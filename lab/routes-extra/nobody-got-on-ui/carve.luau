-- shapes without Studio: lune run carve.luau <out.json>. Builds what I hold and the sign, writes corners, colours and
-- triangles for carve.py, which draws them. For the shape only: light and wool are the engine's.
local fs, process, serde, luau, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local C = process.cwd .. "games/nobody-got-on/src/client/"
local V3, V2, CF, C3 = roblox.Vector3, roblox.Vector2, roblox.CFrame, roblox.Color3
local function load(path, req, script)
	return luau.load(fs.readFile(C .. path), { debugName = path, environment = {
		Vector3 = V3, Vector2 = V2, CFrame = CF, Color3 = C3, Enum = roblox.Enum, script = script, require = req, workspace = { CurrentCamera = nil },
		game = { GetService = function() return {} end }, task = { spawn = function(f) f() end, wait = function() end }, Font = { new = function() return nil end },
	} })()
end
local Mesh = load("Kit/Mesh.luau", function() end)
local built = {}
function Mesh.build(self, o)
	local part = { name = o.name, p = self.p, c = self.c, f = self.f, color = o.color }
	function part:GetAttribute() return nil end
	table.insert(built, part)
	return part
end
local any = setmetatable({}, { __index = function() return function() return nil end end })
local node = setmetatable({}, { __index = function(s) return s end })
local kit = { Mesh = "Mesh" }
local script = { Parent = { Parent = { Kit = kit }, Move = "Move", Goods = "Goods", Look = "Look" } }
local Look = load("Ui/Look.luau", function() end)
local Move = { spring = function(x) return { x = x } end, calm = function() return true end }
local function req(w) return if w == "Mesh" then Mesh elseif w == "Move" then Move elseif w == "Look" then Look else any end
local out = { scenes = {} }
local function add(scene, part, at, k)
	local v, c = {}, {}
	for i, p in part.p do
		local q = at * (p * k)
		table.insert(v, { q.X, q.Y, q.Z })
		local col = part.c[i]
		local m = part.color or C3.new(1, 1, 1)
		table.insert(c, { col.R * m.R, col.G * m.G, col.B * m.B })
	end
	table.insert(scene, { v = v, c = c, f = part.f })
end
local Held = load("Ui/Held.luau", req, script)
Held.load()
local names = {}
for i, n in { "cup", "ring", "edgeR", "edgeL", "blanket" } do names[n] = built[i] end
local function scaled(cf, k) return CF.new(cf.Position * k) * (cf - cf.Position) end
for item, grips in Held.plan.grips do
	local at, k = Held.plan.at[item][1], Held.plan.at[item][2]
	local scene = {}
	for _, g in grips do add(scene, names[g[1]], at * scaled(g[2], k), k) end
	if item == "blanket" then add(scene, names.blanket, at, k) else
		local b = Mesh.new()
		if item == "tea" then
			b:lathe({ V2.new(0, -0.5), V2.new(0.4, -0.5), V2.new(0.38, 0.5), V2.new(0, 0.5) }, 20, nil, C3.fromRGB(170, 40, 20))
			b:tube({ V3.new(0.38, 0.25, 0), V3.new(0.62, 0.22, 0), V3.new(0.66, 0, 0), V3.new(0.62, -0.22, 0), V3.new(0.38, -0.25, 0) }, 0.05, 6, C3.fromRGB(230, 190, 90))
		else
			b:lathe({ V2.new(0, -0.6), V2.new(0.5, -0.6), V2.new(0.42, 0.5), V2.new(0.5, 0.52), V2.new(0, 0.9) }, 12, nil, C3.fromRGB(40, 110, 110))
			b:tube({ V3.new(-0.18, 1.0, 0), V3.new(-0.1, 1.14, 0), V3.new(0.1, 1.14, 0), V3.new(0.18, 1.0, 0) }, 0.03, 6, C3.fromRGB(230, 190, 90))
		end
		add(scene, { p = b.p, c = b.c, f = b.f }, at, k)
	end
	out.scenes[item] = { fov = 70, parts = scene }
end
local Roll = load("Ui/Roll.luau", req, script)
local scene = {}
local at = CF.new(0, 0.6, -13) * CF.Angles(-0.22, math.pi - 0.3, 0)
add(scene, Roll.shapes.case(), at, 1)
add(scene, Roll.shapes.lamps(true), at, 1)
add(scene, Roll.shapes.lamps(false), at, 1)
out.scenes.sign = { fov = 50, parts = scene }
fs.writeFile(process.args[1], serde.encode("json", out))
