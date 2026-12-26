--!nocheck
--[[ My own two paws without Studio: the real Crew/Paws runs here, frame by frame, before the real wheel, and a moment of it becomes a
picture. The stand-ins are those of `live.luau`.
  lune run scripts/outside/paws "$PWD/src" out.js [animal]          every moment of MOMENTS
Then `node scripts/outside/paws.mjs out.js <folder for the pictures> [1600x900] [name ...]`. ]]
local fs, luau, process, R, serde, task =
	require("@lune/fs"),
	require("@lune/luau"),
	require("@lune/process"),
	require("@lune/roblox"),
	require("@lune/serde"),
	require("@lune/task")
local live = fs.readFile("scripts/outside/live.luau")
local head = string.sub(live, 1, (string.find(live, "%-%- %-+ SCENES")) - 1)
local kit = luau.load(
	head .. "\nreturn { req = req, node = node, obj = obj, parts = parts, SRC = SRC }",
	{ debugName = "live", environment = { require = require, process = process } }
)()
local OUT, ANIMAL = process.args[2], process.args[3] or "bear"
local v3, cf, ang = R.Vector3.new, R.CFrame.new, R.CFrame.Angles
local function client(path)
	return kit.req(kit.node(kit.SRC .. "/client/" .. path))
end
local WIDE = R.Vector2.new(tonumber(process.args[4]) or 1600, tonumber(process.args[5]) or 900)
local DRIVER = cf(-5.2, 5.9, -17.1) -- the eyes on the driver's seat
local STAND = cf(4, 4.9, 60)

-- ten times as big: a paw before the eyes is only a tenth of a stud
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

local WORLD = { Name = "World" }
local cab = kit.obj("Model")
local wheel = client("Bus/Inside/Cab").build(cab).wheel
local still = {}
for _, p in kit.parts do
	if p.Parent == cab and p ~= wheel.part then
		put(still, p)
	end
end

local Paws = client("Crew/Paws")
local ME = { UserId = 1, FindFirstChildOfClass = function() end }
local state = { crew = { { user = 1, animal = ANIMAL, stripe = 1 } }, driver = nil }
local BUS = { steer = 0, inside = { wheel = wheel } }
Paws.kit = {
	me = ME,
	parent = WORLD,
	state = function()
		return state
	end,
	bus = BUS,
}
Paws.item_ = function(_, what)
	local ok, m = pcall(function()
		return client("Cosy/Sketch").thing(what) or client("Folk/Goods").thing(what)
	end)
	if not ok then
		print("no thing", what, m)
		return nil
	end
	return m
end
Paws.outside(0)

local camera = { CFrame = STAND, FieldOfView = 70, ViewportSize = WIDE }
local steer = 0
local moments = {}
local function pass(seconds, each)
	for i = 1, math.round(seconds * 60) do
		if each then
			each(i / 60)
		end
		Paws.wheel(steer, false)
		-- (as Bus/init follows the keys)
		BUS.steer += (steer - BUS.steer) * (1 - math.exp(-9 / 60))
		wheel.part.CFrame = wheel.home * ang(0, 0, -BUS.steer * 1.5) * wheel.off
		Paws.step(camera, 1 / 60)
	end
end
local function shot(name)
	local list = {}
	for _, p in kit.parts do
		if p.Parent and p.Parent ~= cab and (p.Parent.Parent == WORLD or p.Parent == WORLD) then
			put(list, p)
		end
	end
	if camera.CFrame.Z < 0 then
		put(list, wheel.part)
	end
	local at, look = camera.CFrame.Position * 10, camera.CFrame.LookVector
	local to = at + look * 10
	moments[name] = {
		from = { at.X, at.Y, at.Z },
		at = { to.X, to.Y, to.Z },
		fov = camera.FieldOfView,
		parts = list,
	}
end
local function stand(pitch)
	state.driver = nil
	camera.CFrame = STAND * ang(math.rad(pitch or 0), 0, 0)
end
local function sit(yaw, pitch)
	state.driver = 1
	camera.CFrame = DRIVER * ang(0, math.rad(yaw or 0), 0) * ang(math.rad(pitch or 0), 0, 0)
end
local function walk(seconds)
	local from = camera.CFrame
	pass(seconds, function(t)
		camera.CFrame = from * cf(0, 0, -13 * t)
	end)
end

-- ---------------------------------------------------------------- MOMENTS
local MOMENTS = {}
local THINGS = {
	"cocoa",
	"water",
	"candy",
	"bread",
	"blanket",
	"extinguisher",
	"mop",
	"can",
	"case",
	"pencil",
	"lunchbox",
	"part",
	"kidmug",
}
function MOMENTS.rest()
	stand()
	pass(1.5)
	shot("rest")
	walk(0.33)
	shot("walk1")
	walk(0.27)
	shot("walk2")
	stand(-35)
	pass(1)
	shot("rest_down")
end
function MOMENTS.stances()
	for _, name in { "now", "low", "ready", "together", "sides", "walk" } do
		Paws.stance = name
		stand()
		pass(1.5)
		shot("stance_" .. name)
		walk(0.45)
		shot("stance_" .. name .. "_step")
	end
	Paws.stance = "now"
	stand()
	pass(1)
end
function MOMENTS.drive()
	sit()
	pass(1.5)
	shot("drive0")
	for name, to in { left = -1, right = 1, bit = 0.35 } do
		steer = 0
		pass(2)
		steer = to
		for n = 1, 5 do
			pass(0.1)
			shot("drive_" .. name .. n)
		end
		pass(0.8)
		shot("drive_" .. name .. "_held")
	end
	steer = 0
	pass(1.2)
	sit(0, -22)
	pass(0.8)
	shot("drive_down")
	sit()
	pass(9)
	shot("drive_long")
	Paws.horn()
	pass(0.2)
	shot("drive_horn")
	pass(1)
	Paws.reach(v3(-1.5, 3.8, -20.6))
	pass(0.3)
	shot("drive_reach")
	pass(1)
	state.driver = nil
	stand()
	pass(1)
end
function MOMENTS.things()
	stand()
	for _, what in THINGS do
		Paws.item(what)
		pass(1.6)
		shot("thing_" .. what)
		Paws.item(nil)
		pass(1)
	end
end
function MOMENTS.gestures()
	stand()
	pass(1)
	for _, what in { "reach", "grab", "pour", "blind_shut", "give", "up" } do
		Paws.action(what, (camera.CFrame * cf(0.6, -0.6, -4)).Position)
		pass(0.12)
		shot("do_" .. what .. "_1")
		pass(0.12)
		shot("do_" .. what .. "_2")
		pass(1.2)
	end
	Paws.point()
	pass(0.35)
	shot("do_point")
	pass(1.2)
	Paws.arms(true)
	pass(0.8)
	shot("do_arms")
	Paws.arms(false)
	pass(1)
	Paws.sticky(2)
	pass(0.6)
	shot("do_goo")
	pass(3)
	for _, what in { "mess", "up", "sing", "lamp", "kid", "work" } do
		Paws.work(what)
		pass(1.1)
		shot("job_" .. what)
		Paws.work(nil)
		pass(1)
	end
end

for _, what in THINGS do
	task.spawn(Paws.item_, nil, what)
end
pass(0.1)
task.wait(1)
for _, name in if process.args[6] then { process.args[6] } else { "rest", "stances", "drive", "things", "gestures" } do
	local ok, err = pcall(MOMENTS[name])
	if not ok then
		print("FAILS", name, err)
	end
end
fs.writeFile(OUT, "STILL=" .. serde.encode("json", still) .. ";\nMOMENTS=" .. serde.encode("json", moments))
local n = 0
for _ in moments do
	n += 1
end
print("moments", n)
