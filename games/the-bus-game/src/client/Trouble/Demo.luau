--!strict
-- Trouble alone: from far away, from the wheel, at work alone and with two, how it opens, how the bus drives through.
local Stage = require(script.Parent.Stage)
local Demo = {}
local v3 = Vector3.new

function Demo.play(kit: any)
	local Trouble = (require :: any)(script.Parent)
	local s = Stage.new(kit)
	kit.bus:setHeadlights(1)
	local it: any = nil
	table.insert(s.steps, function(dt: number)
		if it then
			it:step(dt)
		end
	end)
	Trouble.load()
	for _, id in { "tree", "mud" } do
		s.leg({ land = "HILL", trouble = { id = id, at = 0.4, seed = 3 } }, 0)
		local at = 0.4 * 60 * 46
		s.road:halt(at)
		it = Trouble.new(kit, { id = id, at = 0.4, seed = 3 })
		s.dist = at - 230
		kit.look(v3(-5.2, 5.6, -16.6), v3(-1, 4, -60))
		s.wait(1.2)
		kit.shot(id .. "-far")
		s.dist = at - 40
		s.wait(0.5)
		kit.shot(id .. "-near")
		s.dist = at
		s.wait(0.6)
		kit.shot(id .. "-wheel")
		kit.look(v3(9, 3.6, -29), v3(-3, 0, -39))
		s.wait(0.6)
		kit.shot(id .. "-0")
		kit.look(v3(6.4, 3.4, -36.4), v3(-2, 0.2, -38))
		for i = 1, 40 do
			it:work(i / 40, if i < 20 then { 1 } else { 1, 2 })
			task.wait(0.1)
			if i == 12 or i == 30 then
				kit.shot(id .. "-work" .. i)
			end
			if i == 18 then
				kit.look(v3(-15, 8, -24), v3(0, 0, -42))
			end
		end
		kit.shot(id .. "-over")
		it:done()
		for i = 1, 3 do
			s.wait(0.28)
			kit.shot(id .. "-open" .. i)
		end
		s.wait(0.8)
		kit.look(v3(-5.2, 5.6, -16.6), v3(-1, 3, -60))
		s.wait(0.3)
		kit.shot(id .. "-clear")
		kit.look(v3(30, 24, 10), v3(0, 0, -36))
		s.wait(0.3)
		kit.shot(id .. "-above")
		-- past it with the wheel turned all the way, to either side
		for i, side in { -1, 1 } do
			s.dist = at + (i - 1) * 4
			s.sway = side
			s.wait(0.4)
			s.speed = 30
			s.wait(0.5)
			kit.shot(id .. "-past" .. i)
			s.speed = 0
		end
		s.sway = 0
		s.speed = 40
		s.wait(0.5)
		kit.shot(id .. "-through")
		s.speed = 0
		it:destroy()
		it = nil
	end
end

return Demo
