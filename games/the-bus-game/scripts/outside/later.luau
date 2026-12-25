--!nocheck
--[[ What came last (src/client/Later), drawn without Studio: the real modules run inside the real bus. The stand-ins are those of
`live.luau`.
  lune run scripts/outside/later "$PWD/src" out.js <scene ...>        scenes: copycat, panel ...
Then `node scripts/outside/later.mjs out.js <folder of three.min.js> <folder for the pictures>`.
Missing: cloth, painted pictures, the light of the game. ]]
local fs, luau, process, R, serde =
	require("@lune/fs"),
	require("@lune/luau"),
	require("@lune/process"),
	require("@lune/roblox"),
	require("@lune/serde")
local live = fs.readFile("scripts/outside/live.luau")
local head = string.sub(live, 1, (string.find(live, "local cf, v3 = R.CFrame.new")) - 1)
-- what a Model can do in Roblox and the stand-in of live.luau cannot
local MORE = [[
	function P:Destroy()
		self.Parent, self.gone = nil, true
		for _, q in if class == "Model" then parts else {} do
			if q.Parent == self then
				q.gone = true
			end
		end
	end
	function P:GetBoundingBox()
		local a, b = R.Vector3.new(1e9, 1e9, 1e9), R.Vector3.new(-1e9, -1e9, -1e9)
		for _, q in parts do
			if q.Parent == self and q.CFrame then
				for i = 0, 7 do
					local s = q.Size / 2
					local at = q.CFrame * R.Vector3.new(
						if i % 2 == 0 then s.X else -s.X,
						if i // 2 % 2 == 0 then s.Y else -s.Y,
						if i // 4 == 0 then s.Z else -s.Z
					)
					a = R.Vector3.new(math.min(a.X, at.X), math.min(a.Y, at.Y), math.min(a.Z, at.Z))
					b = R.Vector3.new(math.max(b.X, at.X), math.max(b.Y, at.Y), math.max(b.Z, at.Z))
				end
			end
		end
		return R.CFrame.new((a + b) / 2), b - a
	end
	if class == "Part" or class == "MeshPart" then]]
head = string.gsub(head, '\n\tif class == "Part" or class == "MeshPart" then', function()
	return "\n" .. MORE
end)
local kit = luau.load(
	head .. "\nreturn { req = req, node = node, obj = obj, parts = parts, SRC = SRC, camera = CAMERA }",
	{ debugName = "live", environment = { require = require, process = process } }
)()
local OUT = process.args[2]
local v3, cf = R.Vector3.new, R.CFrame.new
local function client(path)
	return kit.req(kit.node(kit.SRC .. "/client/" .. path))
end
local BusPlan = kit.req(kit.node(kit.SRC .. "/shared/BusPlan"))

local function inside(part, model)
	local p = part
	for _ = 1, 12 do
		if p == model then
			return true
		end
		p = p and rawget(p, "Parent")
	end
	return false
end
local function put(list, part)
	local at = rawget(part, "CFrame")
	local clear = rawget(part, "Transparency") or 0
	if part.gone or not rawget(part, "Parent") or not at or at.Position.Y < -30 or clear > 0.97 then
		return
	end
	local col = rawget(part, "Color")
	local mat = tostring(rawget(part, "Material") or "")
	if not part.geo then
		local size = rawget(part, "Size")
		if size then
			local a = { at:GetComponents() }
			table.insert(list, {
				name = part.Name,
				box = { size.X, size.Y, size.Z },
				at = a,
				t = clear,
				col = if col then { col.R, col.G, col.B } else { 0.7, 0.7, 0.7 },
				mat = mat,
				round = rawget(part, "Shape") ~= nil and string.find(tostring(part.Shape), "Ball") ~= nil or nil,
				roll = rawget(part, "Shape") ~= nil and string.find(tostring(part.Shape), "Cylinder") ~= nil or nil,
			})
		end
		return
	end
	local g, pos, c, k = part.geo, {}, {}, part.Size / part.full
	for i, q in g.p do
		local w = at * ((q - part.mid) * k)
		for _, x in { w.X, w.Y, w.Z } do
			table.insert(pos, math.round(x * 1000))
		end
		local t = g.c[i]
		if col then
			t = R.Color3.new(t.R * col.R, t.G * col.G, t.B * col.B)
		end
		for _, x in { t.R, t.G, t.B } do
			table.insert(c, math.clamp(math.round(x * 255), 0, 255))
		end
	end
	table.insert(list, { name = part.Name, smooth = part.smooth, t = clear, p = pos, c = c, f = g.f, mat = mat })
end

local WORLD = { Name = "World" }
local bus = kit.obj("Model")
bus.Parent = WORLD
local shell = client("Bus/Shell").build(bus)
local ok, room = pcall(function()
	return client("Bus/Inside").new(bus)
end)
if not ok then
	print("inside", room)
else
	pcall(room.step, room, 0.001)
end
local still = {}
for _, p in kit.parts do
	put(still, p)
end
local before = #kit.parts
local scenes = {}
local function shot(name, from, at, fov, more)
	local list = {}
	for i = before + 1, #kit.parts do
		put(list, kit.parts[i])
	end
	scenes[name] = { from = { from.X, from.Y, from.Z }, at = { at.X, at.Y, at.Z }, fov = fov or 55, parts = list }
	for k, v in more or {} do
		scenes[name][k] = v
	end
end

local SCENES = {}
local env = {
	kit = kit,
	client = client,
	BusPlan = BusPlan,
	WORLD = WORLD,
	bus = bus,
	shell = shell,
	room = room,
	shot = shot,
	v3 = v3,
	cf = cf,
	R = R,
	SCENES = SCENES,
	put = put,
	still = still,
}
for i = 3, #process.args do
	require("./later/" .. process.args[i])(env)
end
fs.writeFile(OUT, "window.STILL=" .. serde.encode("json", still) .. ";window.SCENES=" .. serde.encode("json", scenes))
local n = 0
for _, s in scenes do
	n += 1
end
print(#still .. " still pieces, " .. n .. " pictures")
