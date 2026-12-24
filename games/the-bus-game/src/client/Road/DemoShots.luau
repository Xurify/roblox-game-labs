--!strict
--[[ DemoShots: which pictures the demo takes. The attribute `Only` of the workspace picks some of the sets by name, with commas
between them; without it all of them are taken. Every set is a list of pictures: from the wheel, from a seat, from outside. ]]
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
		0.29 * LEG - 60,
		0.36 * LEG - 80,
		0.47 * LEG - 100,
		0.47 * LEG - 20,
		0.58 * LEG - 80,
		0.68 * LEG - 330,
		0.68 * LEG - 220,
		0.68 * LEG - 130,
		0.68 * LEG - 70,
		0.8 * LEG - 70,
		0.9 * LEG - 50,
	})
end
function sets.lowbus(s: any)
	task.wait(1)
	s.go("LOW", 14, LEG, 0.47 * LEG - 70)
	outside(s, "lb1", v3(-11, 4, -44), v3(5, 9, 10))
	outside(s, "lb2", v3(13, 6, 40), v3(-9, 12, -70))
	s.go("LOW", 14, LEG, 0.2 * LEG - 70)
	outside(s, "lb3", v3(11, 5, -40), v3(-4, 8, 10))
	s.go("LOW", 14, LEG, 0.68 * LEG - 60)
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
	for i, k in { 0.4, 0.8, 1 } do
		s.go("LOW", 14, LEG, 200 + i * 300)
		s.road:setLight(k)
		wheel(s)
		task.wait(1.6)
		s.shot("lows" .. i)
	end
	s.road:setLight(0)
end

function Shots.play(s: any)
	local only = workspace:GetAttribute("Only")
	local wanted: { [string]: boolean }? = nil
	if typeof(only) == "string" and only ~= "" then
		wanted = {}
		for _, name in string.split(only, ",") do
			(wanted :: { [string]: boolean })[name] = true
		end
	end
	if s.kit.bus.setHeadlights then
		s.kit.bus:setHeadlights(1)
	end
	for _, name in { "hill", "hillbus", "storm", "low", "lowbest", "lowbus", "lowstorm" } do
		if not wanted or wanted[name] then
			sets[name](s)
		end
	end
end

return Shots
