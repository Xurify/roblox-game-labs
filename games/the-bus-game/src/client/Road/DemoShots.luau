--!strict
--[[ DemoShots: which pictures the demo takes. The attribute `Only` of the workspace picks some of the sets by name, with commas
between them; without it all of them are taken. Every set is a list of pictures: from the wheel, from a seat, from outside. ]]
local v3 = Vector3.new
local Shots = { LANDS = { "HILL" } }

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
		wheel(s)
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
	outside(s, "hb1", v3(40, 15, -58), v3(-14, 7, 10))
	outside(s, "hb2", v3(-30, 9, 52), v3(12, 8, -60))
	s.go("HILL", 14, 2600, 1290)
	outside(s, "hb3", v3(-36, 24, -70), v3(20, 4, 20))
	outside(s, "hb4", v3(34, 7, 44), v3(-30, 12, -80))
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
	outside(s, "storm6", v3(40, 15, -58), v3(-14, 7, 10))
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
	for _, name in { "hill", "hillbus", "storm" } do
		if not wanted or wanted[name] then
			sets[name](s)
		end
	end
end

return Shots
