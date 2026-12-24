--!strict
-- The whole storm: far away, near, the wave with its kids, the bridge, caught and out again.
local Stage = require(script.Parent.Parent.Trouble.Stage)
local Demo = {}
local v3 = Vector3.new

function Demo.play(kit: any)
	local s = Stage.new(kit)
	kit.bus:setHeadlights(1)
	local storm = (require :: any)(script.Parent).new(kit)
	kit.state().leg = 1
	table.insert(s.steps, function(dt: number)
		storm:step(dt)
	end)
	local kids = {}
	for i, at in { 0.14, 0.28, 0.45, 0.6, 0.74 } do
		kids[i] =
			{ at = at, wait = { rider = { id = 100 + i, kid = "kid_03", kind = "hare", look = i, home = "fam_01" } } }
	end
	local leg = { land = "HILL", seconds = 60, bridge = true, wave = { from = 0.08, to = 0.9, kids = kids } }
	s.leg(leg, 0)
	local L = 60 * 46
	local wheel, door, back =
		{ v3(-5.2, 5.6, -16.6), v3(0.5, 5, -60) },
		{ v3(3, 5.4, -15), v3(20, 4.6, -30) },
		{ v3(12, 7, -34), v3(6, 26, 60) }
	local function view(q: { Vector3 })
		kit.look(q[1], q[2])
	end
	while #storm.things == 0 do
		task.wait()
	end
	s.wait(1)
	-- far and near, as somebody at the kerb sees it
	for _, lead in { 75, 25, 5 } do
		storm:lead(lead)
		s.light = math.clamp((25 - lead) / 25, 0, 1) * 0.8
		view(back)
		s.wait(3.4)
		kit.shot("lead" .. lead)
	end
	storm:lead(30)
	-- the wave
	s.dist, s.speed = 0.06 * L, 40
	storm:wave(1)
	s.light = 1
	view(wheel)
	local shots = 0
	while s.dist < 0.9 * L do
		s.wait(3.1)
		shots += 1
		view(({ wheel, door, wheel, back })[shots % 4 + 1])
		s.wait(0.15)
		kit.shot("wave" .. string.format("%02d", shots))
	end
	view(wheel)
	storm:wave(0)
	s.light = 0.2
	storm:bridge()
	for i = 1, 6 do
		kit.shot("bridge" .. i)
		s.wait(0.55)
	end
	s.speed = 0
	kit.look(v3(40, 20, -70), v3(0, 8, 60))
	s.wait(0.4)
	kit.shot("bridge-out")
	-- strike, seen from the wheel
	s.dist, s.speed = 0.3 * L, 34
	view(wheel)
	s.light = 1
	storm:caught(1)
	kit.state().phase = "caught"
	for i = 1, 5 do
		s.wait(1.4)
		if i == 3 then
			storm:strike(nil)
			task.wait()
		end
		kit.shot("caught" .. i)
	end
	kit.look(v3(60, 30, 60), v3(0, 10, 0))
	s.wait(0.4)
	kit.shot("caught-outside")
	view(wheel)
	storm:caught(0)
	storm:lead(20)
	kit.state().phase = "road"
	s.light = 0.2
	for i = 1, 3 do
		s.wait(0.7)
		kit.shot("free" .. i)
	end
end

return Demo
