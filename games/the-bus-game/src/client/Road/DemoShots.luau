--!strict
-- DemoShots: which pictures the demo takes. Change it as you like while you work.
local v3 = Vector3.new
local Shots = { LANDS = { "HILL" } }

function Shots.play(s: any)
	local eye = s.eye
	s.go("HILL", 14, 2400, 60)
	s.look(eye, eye + v3(0.04, -0.02, -1) * 30)
	s.drive(46)
	for i = 0, 8 do
		task.wait(4.4)
		s.shot("tour" .. i)
	end
	s.drive(0)
	for i = 0, 2 do
		s.go("HILL", 14, 2400, 360 + i * 240)
		s.shot("jump" .. i)
	end
end

return Shots
