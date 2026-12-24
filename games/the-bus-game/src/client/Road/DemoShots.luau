--!strict
--[[ DemoShots: which pictures the demo takes. The attribute `Only` of the workspace picks some of the sets by name, with commas
between them; without it all of them are taken. Every set is a list of pictures: from the wheel, from a seat, from outside. ]]
local Carve = require(script.Parent.Kit.Carve)
local Homes = require(script.Parent.Kit.Homes)
local v3 = Vector3.new
local Shots = { LANDS = { "HILL", "LOW" } }

local sets: { [string]: (any) -> () } = {}

local function wheel(s: any, turn: number?, up: number?)
	s.look(s.eye, s.eye + v3(turn or 0.02, up or -0.02, -1) * 30)
end
-- places along a leg, each at once and without driving there
local function places(
	s: any,
	land: string,
	seed: number,
	length: number,
	name: string,
	list: { number },
	settle: number?
)
	for i, d in list do
		s.go(land, seed, length, d)
		if land == "LOW" then
			-- with the bus behind the eye: its headlights belong to the picture
			s.look(s.eye, s.eye + v3(0.02, -0.02, -1) * 30, true)
		else
			wheel(s)
		end
		task.wait(settle or 0.8)
		s.shot(string.format("%s%02d", name, i))
	end
end
local function outside(s: any, name: string, from: Vector3, to: Vector3)
	s.look(from, to, true)
	task.wait(0.6)
	s.shot(name)
end

function sets.hill(s: any)
	task.wait(2)
	local list = {}
	for i = 1, 12 do
		list[i] = 40 + (i - 1) * 205
	end
	places(s, "HILL", 14, 2600, "hill", list)
end

-- the cats close up, then the first one that sits on a wall, as the driver sees it
function sets.cat(s: any)
	task.wait(1)
	s.go("HILL", 14, 2600, 480)
	local mine = {}
	for i = 1, 3 do
		local b, g = Homes.cat(i)
		local at = CFrame.new(-6 + i * 3, 12, -40) * CFrame.Angles(0, math.pi + (i - 2) * 0.75, 0)
		table.insert(mine, Carve.set(b, workspace, at, { smooth = 60 }))
		table.insert(
			mine,
			Carve.set(g, workspace, at, { material = Enum.Material.Neon, color = Color3.fromRGB(140, 132, 74) })
		)
	end
	task.wait(1)
	outside(s, "cat1", v3(0, 14, -32.5), v3(0, 13.3, -40))
	outside(s, "cat2", v3(-9, 13.5, -40), v3(0, 13.2, -40))
	for _, x in mine do
		x:Destroy()
	end
	for d = 100, 1100, 60 do
		s.go("HILL", 14, 2600, d)
		for _, x in workspace:GetDescendants() do
			if x:IsA("MeshPart") and string.match(x.Name, "^cat%d$") and x.Position.Z < -12 and x.Position.Z > -75 then
				s.look(s.eye, x.Position)
				task.wait(0.6)
				s.shot("cat3")
				outside(s, "cat4", x.Position + v3(9, 3, 5), x.Position)
				return
			end
		end
	end
end

-- the Lost and Found box: shut, open, just when it swallows; then the same bus with its curtains drawn
function sets.box(s: any)
	task.wait(1)
	s.go("HILL", 14, 2600, 480)
	local inside = s.kit.bus.inside
	local run = game:GetService("RunService").Heartbeat:Connect(function(dt: number)
		s.kit.bus:step(dt)
	end)
	local function near(name: string)
		outside(s, name, v3(1.4, 5.6, 17.4), v3(6.8, 1.9, 20.6))
	end
	near("box1")
	inside:hungry(true)
	task.wait(0.8)
	near("box2")
	outside(s, "box3", v3(4, 6.4, 19.4), v3(6.8, 1.6, 20.6))
	inside:gulp()
	inside:hungry(false)
	task.wait(0.06)
	s.shot("box4")
	for n = 1, 10 do
		inside:curtain(n, 0)
	end
	outside(s, "room1", v3(0, 6, 16), v3(0, 5.4, -12))
	for n = 1, 10 do
		inside:curtain(n, 1)
	end
	s.road:setRoom(1)
	task.wait(0.8)
	outside(s, "room2", v3(0, 6, 16), v3(0, 5.4, -12))
	s.road:setRoom(0)
	s.kit.bus:window(2, 1)
	s.kit.bus:window(7, 1)
	inside:curtain(2, 0)
	inside:curtain(7, 0)
	task.wait(1)
	outside(s, "window1", v3(1, 6, 2), v3(-9, 6.4, -4))
	run:Disconnect()
end

function sets.hillbus(s: any)
	task.wait(1)
	s.go("HILL", 14, 2600, 480)
	outside(s, "hb1", v3(-13, 5, -46), v3(6, 7, 10))
	outside(s, "hb2", v3(-24, 13, 48), v3(8, 6, -60))
	s.go("HILL", 14, 2600, 1290)
	outside(s, "hb3", v3(-36, 24, -70), v3(20, 4, 20))
	outside(s, "hb4", v3(-60, 34, 60), v3(20, 0, -60))
	s.look(v3(5, 5.4, 2), v3(-60, 7, -26), true)
	task.wait(0.5)
	s.shot("hb5")
end

-- which picture stands behind the name of the game
function sets.title(s: any)
	task.wait(1)
	local cam = workspace.CurrentCamera :: Camera
	local function long(name: string, from: Vector3, to: Vector3, fov: number)
		s.look(from, to, true)
		cam.FieldOfView = fov
		task.wait(0.6)
		cam.FieldOfView = fov
		s.shot(name)
	end
	for i, d in { 0, 480, 1290 } do
		s.go("HILL", 14, 2600, d)
		s.road:setLight(if i == 2 then 0.35 else 0)
		long("t" .. i .. "a", v3(22, 5, -66), v3(-7, 9, -8), 42)
		long("t" .. i .. "b", v3(-20, 4, -64), v3(9, 9, -6), 42)
		long("t" .. i .. "c", v3(34, 9, 2), v3(-10, 9, -12), 50)
	end
	s.road:setLight(0)
end

function sets.storm(s: any)
	task.wait(1)
	for i, k in { 0.3, 0.55, 0.8, 1 } do
		s.go("HILL", 14, 2600, 40 + i * 205)
		s.road:setLight(k)
		wheel(s)
		task.wait(1.6)
		s.shot("storm" .. i)
	end
	s.look(v3(-3, 6, 0), v3(-60, 9, -30))
	task.wait(0.4)
	s.shot("storm5")
	s.go("HILL", 14, 2600, 480)
	outside(s, "storm6", v3(-13, 5, -46), v3(6, 7, 10))
	s.road:setLight(0)
end

local LEG = 2392 -- 52 s

function sets.low(s: any)
	task.wait(2)
	local list = {}
	for i = 1, 12 do
		list[i] = 60 + (i - 1) * 200
	end
	places(s, "LOW", 14, LEG, "low", list)
end
-- the places somebody would tell a friend about
function sets.lowbest(s: any)
	task.wait(1)
	places(s, "LOW", 14, LEG, "best", {
		0.2 * LEG - 110,
		0.28 * LEG - 60,
		0.35 * LEG - 80,
		0.44 * LEG - 100,
		0.44 * LEG - 20,
		0.52 * LEG - 80,
		0.7 * LEG - 340,
		0.7 * LEG - 250,
		0.7 * LEG - 170,
		0.7 * LEG - 70,
		0.83 * LEG - 70,
		0.92 * LEG - 50,
	})
end
function sets.lowbus(s: any)
	task.wait(1)
	s.go("LOW", 14, LEG, 0.44 * LEG - 70)
	outside(s, "lb1", v3(-11, 4, -44), v3(5, 9, 10))
	outside(s, "lb2", v3(13, 6, 40), v3(-9, 12, -70))
	s.go("LOW", 14, LEG, 0.2 * LEG - 70)
	outside(s, "lb3", v3(11, 5, -40), v3(-4, 8, 10))
	s.go("LOW", 14, LEG, 0.7 * LEG - 60)
	outside(s, "lb4", v3(-14, 6, 36), v3(30, 34, -70))
	s.look(v3(5, 5.4, 2), v3(60, 24, -46), true)
	task.wait(0.5)
	s.shot("lb5")
	s.look(v3(-5, 5.4, 2), v3(-60, 7, -26), true)
	task.wait(0.5)
	s.shot("lb6")
end
function sets.lowstorm(s: any)
	task.wait(1)
	s.go("LOW", 14, LEG, 800)
	s.look(s.eye, s.eye + v3(0.02, -0.02, -1) * 30, true)
	for i, k in { 0.4, 0.8, 1 } do
		s.road:setLight(k)
		task.wait(if i == 1 then 1.5 else 5)
		s.shot("lows" .. i)
	end
	s.road:setLight(0)
end

-- from one land into the next at full speed, the way the game does it: a picture about every half second
local function across(s: any, name: string, a: string, b: string, n: number)
	s.go(a, 14, LEG, LEG - 90)
	s.look(s.eye, s.eye + v3(0.02, -0.02, -1) * 30, true)
	s.drive(46)
	task.wait(1.6)
	s.road:setLeg(b, 21, LEG)
	s.start()
	for i = 1, n do
		s.shot(string.format("%s%02d", name, i))
		task.wait(0.3)
	end
	s.drive(0)
end
function sets.up(s: any)
	task.wait(1)
	across(s, "up", "LOW", "HILL", 18)
end
function sets.down(s: any)
	task.wait(1)
	across(s, "down", "HILL", "LOW", 12)
end
-- twelve quick pictures of one stretch at full speed
local function drive(s: any, name: string, land: string, from: number, n: number)
	s.go(land, 14, LEG, from)
	s.look(s.eye, s.eye + v3(0.02, -0.02, -1) * 30, true)
	s.drive(46)
	for i = 1, n do
		s.shot(string.format("%s%02d", name, i))
		task.wait(0.2)
	end
	s.drive(0)
end
function sets.lowdrive(s: any)
	task.wait(1)
	drive(s, "arch", "LOW", 0.2 * LEG - 110, 12)
	drive(s, "tall", "LOW", 0.7 * LEG - 340, 18)
end
function sets.hilldrive(s: any)
	task.wait(1)
	drive(s, "ride", "HILL", 300, 12)
end

function Shots.play(s: any)
	local only = workspace:GetAttribute("Only") or workspace:GetAttribute("FolkShow")
	local wanted: { [string]: boolean }? = nil
	if typeof(only) == "string" and only ~= "" then
		wanted = {}
		for _, name in string.split(only, ",") do
			(wanted :: { [string]: boolean })[name] = true
		end
	end
	local light = s.kit.bus.setHeadlights
	if light ~= nil then
		(light :: any)(s.kit.bus, 1)
	end
	for _, name in
		{
			"cat",
			"box",
			"hill",
			"title",
			"hillbus",
			"storm",
			"low",
			"lowbest",
			"lowbus",
			"lowstorm",
			"lowdrive",
			"up",
			"down",
			"hilldrive",
		}
	do
		if not wanted or wanted[name] then
			sets[name](s)
		end
	end
end

return Shots
