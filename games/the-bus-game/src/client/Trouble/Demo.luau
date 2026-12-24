--!strict
-- Trouble alone: from far away, from the wheel, at work alone and with two, how it opens, how the bus drives through.
local Stage = require(script.Parent.Stage)
local Demo = {}
local v3 = Vector3.new
local SHOW = { "tyre", "boil", "tree", "mud", "tree" } -- all: tyre boil lamps door tree mud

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
	-- the bus itself is broken: seen by the one who works, from the side, and as it drives off
	local LOOK: { [string]: { { Vector3 } } } = {
		tyre = {
			{ v3(15.5, 3.6, -8.6), v3(9.4, 0.4, -8) },
			{ v3(19, 3.8, -16), v3(10, 0.6, -6) },
			{ v3(12.6, 3.4, -2.4), v3(10, 0.2, -9.4) },
			{ v3(24, 6, -9), v3(12, 2, -3) },
		},
		boil = {
			{ v3(-3, 3.6, -29.6), v3(0.2, 1.7, -25) },
			{ v3(9, 4.6, -36), v3(0, 2, -25) },
			{ v3(-5.2, 5.9, -16.6), v3(-3, 4.6, -40) },
			{ v3(0, 3, -34), v3(0, 2.4, -24) },
		},
		lamps = {
			{ v3(-5.4, 3.6, -30.2), v3(-4.6, 1.6, -25) },
			{ v3(2, 3.4, -35), v3(0, 1.8, -25) },
			{ v3(5, 3.6, -30), v3(5.2, 1.6, -25) },
			{ v3(-5.2, 5.9, -16.6), v3(-3, 4.6, -40) },
		},
		door = {
			{ v3(15.6, 3.6, -13), v3(9, 2, -15.6) },
			{ v3(3.4, 5, -11.8), v3(9.4, 1.6, -15.4) },
			{ v3(21, 5, -22), v3(9, 3, -15) },
			{ v3(-1, 5.4, -9), v3(6, 2, -18) },
		},
	}
	local STEPS: { [string]: { { number } } } = {
		-- done, which look, how long to wait before the picture
		tyre = {
			{ 0.01, 1, 0.25 },
			{ 0.04, 2, 0.6 },
			{ 0.2, 3, 0.1 },
			{ 0.4, 1, 0.1 },
			{ 0.5, 4, 0.9 },
			{ 0.55, 4, 1 },
			{ 0.56, 4, 1.4 },
			{ 0.58, 2, 0.4 },
			{ 0.72, 1, 0.1 },
			{ 0.86, 3, 0.1 },
			{ 0.95, 2, 0.1 },
			{ 1, 1, 0.35 },
			{ 1, 2, 0.6 },
		},
		boil = {
			{ 0.01, 2, 0.05 },
			{ 0.02, 4, 0.5 },
			{ 0.06, 1, 0.6 },
			{ 0.2, 3, 0.1 },
			{ 0.3, 4, 0.1 },
			{ 0.5, 2, 0.1 },
			{ 0.75, 1, 0.1 },
			{ 0.93, 4, 0.1 },
			{ 1, 4, 0.5 },
			{ 1, 4, 0.6 },
			{ 1, 2, 0.3 },
			{ 1, 4, 1 },
		},
		lamps = {
			{ 0.01, 2, 0.6 },
			{ 0.05, 1, 0.1 },
			{ 0.1, 2, 0.6 },
			{ 0.16, 1, 0.1 },
			{ 0.27, 1, 0.2 },
			{ 0.4, 2, 0.1 },
			{ 0.5, 1, 0.1 },
			{ 0.54, 2, 0.3 },
			{ 0.62, 3, 0.1 },
			{ 0.8, 2, 0.1 },
			{ 1, 3, 0.05 },
			{ 1, 2, 1.2 },
		},
		door = {
			{ 0.01, 3, 0.6 },
			{ 0.1, 1, 0.1 },
			{ 0.3, 2, 0.1 },
			{ 0.6, 1, 0.05 },
			{ 0.85, 2, 0.1 },
			{ 1, 4, 0.05 },
			{ 1, 4, 0.4 },
			{ 1, 4, 0.9 },
			{ 1, 1, 0.6 },
		},
	}
	for round, id in SHOW do
		if not STEPS[id] then
			continue
		end
		s.leg({ land = "HILL" }, 0)
		s.dist = 700 + round * 40
		s.wait(0.6)
		kit.plan().trip = round
		kit.bus:setDoor(true)
		it = Trouble.new(kit, { id = id, at = 0, seed = 1 })
		local done = 0
		for n, step in STEPS[id] do
			local eye = LOOK[id][step[2]]
			kit.look(eye[1], eye[2])
			while done < step[1] do
				done = math.min(step[1], done + 0.02)
				it:work(done, if done < 0.5 then { 1 } else { 1, 2 })
				s.wait(0.07)
			end
			s.wait(step[3])
			kit.shot(`{id}{round}-{n}`)
		end
		it:work(1, {})
		it:destroy()
		s.speed = 26
		s.wait(0.7)
		kit.shot(`{id}{round}-away`)
		s.wait(1)
		s.speed = 0
		it = nil
	end
	local seen: { [string]: number } = {}
	for _, id in SHOW do
		if STEPS[id] then
			continue
		end
		-- first the second look of it, then the first
		local seed = (seen[id] or 2) + 1
		seen[id] = seed
		s.leg({ land = "HILL", trouble = { id = id, at = 0.4, seed = seed } }, 0)
		local at = 0.4 * 60 * 46
		s.road:halt(at)
		it = Trouble.new(kit, { id = id, at = 0.4, seed = seed })
		id ..= seed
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
		-- the birch lies the other way round
		local m = if seed % 2 == 1 and string.sub(id, 1, 4) == "tree" then v3(-1, 1, 1) else Vector3.one
		kit.look(v3(9, 3.6, -29) * m, v3(-3, 0, -39) * m)
		s.wait(0.6)
		kit.shot(id .. "-0")
		kit.look(v3(6.4, 3.4, -36.4) * m, v3(-2, 0.2, -38) * m)
		for i = 1, 40 do
			it:work(i / 40, if i < 20 then { 1 } else { 1, 2 })
			task.wait(0.1)
			if i == 12 or i == 30 then
				kit.shot(id .. "-work" .. i)
			end
			if i == 18 then
				kit.look(v3(-15, 8, -24) * m, v3(0, 0, -42))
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
