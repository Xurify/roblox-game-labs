--!nocheck
--[[ The badges without Studio: the four of them large, all five animals with all of them on, and the newest on my own sleeve.
  lune run scripts/outside/badges "$PWD/src" out.js [animal]     then `node scripts/outside/paws.mjs out.js <folder>` ]]
local fs, luau, process, R, serde =
	require("@lune/fs"),
	require("@lune/luau"),
	require("@lune/process"),
	require("@lune/roblox"),
	require("@lune/serde")
local live = fs.readFile("scripts/outside/live.luau")
local head = string.sub(live, 1, (string.find(live, "%-%- %-+ SCENES")) - 1)
local kit = luau.load(
	head .. "\nreturn { req = req, node = node, obj = obj, parts = parts, SRC = SRC }",
	{ debugName = "live", environment = { require = require, process = process } }
)()
local v3, cf, ang = R.Vector3.new, R.CFrame.new, R.CFrame.Angles
local function client(path)
	return kit.req(kit.node(kit.SRC .. "/client/" .. path))
end
local moments = {}
local function put(list, part)
	if not part.geo or not part.CFrame or part.CFrame.Position.Y < -30 or (part.Transparency or 0) > 0.98 then
		return
	end
	local g, pos, col, k = part.geo, {}, {}, part.Size / part.full
	for i, q in g.p do
		local w = part.CFrame * ((q - part.mid) * k)
		for _, x in { w.X, w.Y, w.Z } do
			table.insert(pos, math.round(x * 10000))
		end
		local c = g.c[i]
		if part.Color and part.Color ~= R.Color3.new(1, 1, 1) then
			c = R.Color3.new(c.R * part.Color.R, c.G * part.Color.G, c.B * part.Color.B)
		end
		for _, x in { c.R, c.G, c.B } do
			table.insert(col, math.clamp(math.round(x * 255), 0, 255))
		end
	end
	table.insert(list, { smooth = part.smooth, t = part.Transparency or 0, p = pos, c = col, f = g.f })
end
local function shot(name, from, to, fov, within)
	local list = {}
	for _, p in kit.parts do
		local top = p.Parent
		while top and top.Parent and top ~= within do
			top = top.Parent
		end
		if top == within then
			put(list, p)
		end
	end
	from, to = from * 10, to * 10
	moments[name] = { from = { from.X, from.Y, from.Z }, at = { to.X, to.Y, to.Z }, fov = fov, parts = list }
end

local Badge = client("Crew/Badge")
local FLAT = { Name = "Flat" }
for n = 1, Badge.COUNT do
	local m = Badge.model(n, cf((n - 2.5) * -1.25, 2, 0))
	m.Parent = FLAT
	print("badge", n, #Badge.get(n).geo.f // 3, "triangles")
end
shot("flat", v3(0, 2.2, -7.5), v3(0, 2, 0), 26, FLAT)
shot("flat_side", v3(-3.6, 2.6, -5.2), v3(0, 2, 0), 26, FLAT)

local CREW = { Name = "Crew" }
local Figure = client("Crew/Figure")
for i, animal in { "bear", "goose", "toad", "badger", "goat" } do
	local f = Figure.new(CREW, animal, i)
	f:sew(if i == 1 then 1 elseif i == 2 then 2 else 4)
	for _ = 1, 90 do
		f:step(1 / 30, cf((3 - i) * 3.6, 0, 0) * ang(0, if i % 2 == 0 then 0.7 else -0.7, 0), {})
	end
end
shot("crew", v3(0, 4.2, -21), v3(0, 2.6, 0), 34, CREW)
shot("crew_near", v3(-1.2, 3.4, -9), v3(-1.6, 2.3, 0), 34, CREW)

local MINE = { Name = "World" }
local Paws = client("Crew/Paws")
local ME = { UserId = 1, FindFirstChildOfClass = function() end }
local state = { crew = { { user = 1, animal = process.args[3] or "bear", stripe = 1, badge = 4 } }, driver = nil }
Paws.kit = {
	me = ME,
	parent = MINE,
	state = function()
		return state
	end,
	bus = { steer = 0, inside = {} },
}
Paws.outside(0)
for n = 1, 4 do
	state.crew[1].badge = n
	local camera = { CFrame = cf(4, 4.9, 60), FieldOfView = 70, ViewportSize = R.Vector2.new(1600, 900) }
	for _ = 1, 90 do
		Paws.step(camera, 1 / 60)
	end
	shot("mine" .. n, camera.CFrame.Position, camera.CFrame.Position + v3(0, 0, -1), 70, MINE)
end
fs.writeFile(process.args[2], "STILL=[];\nMOMENTS=" .. serde.encode("json", moments))
