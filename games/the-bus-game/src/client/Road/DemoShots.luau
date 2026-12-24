--!strict
-- DemoShots: which pictures the demo takes. Change it as you like while you work.
local v3 = Vector3.new
local Shots = { LANDS = { "HILL" } }

function Shots.play(s: any)
	local eye = s.eye
	for i, d in { 60, 262, 700, 1060, 1500, 1900 } do
		s.go("HILL", 14, 2400, d)
		s.look(eye, eye + v3(0.04, -0.02, -1) * 30)
		task.wait(3)
		s.shot("tour" .. i)
	end
	s.go("HILL", 14, 2400, 520)
	s.look(v3(60, 26, 50), v3(-20, 6, -60), true)
	task.wait(3)
	s.shot("above")
	s.look(v3(-4, 5.6, 0), v3(-60, 4, -40))
	s.shot("left")
end

return Shots
