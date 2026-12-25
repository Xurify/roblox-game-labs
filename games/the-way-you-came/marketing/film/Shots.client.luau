-- The shots of the trailer. One entry per shot; Rig does the filming. Places are in studs from the house's corner.
--[[JOB]]
local Rig = require(script.Parent:WaitForChild("Rig"))
Rig.hold = HOLD
local v3, cf, ang, pi = Vector3.new, CFrame.new, CFrame.Angles, math.pi
local ease, F = Rig.ease, 60
local S, order = {}, {}
local function shot(name, night, s)
	s.name, s.night = name, night
	S[name] = s
	table.insert(order, name)
end

-- ------------------------------------------------------------------ the way in
shot("door", 5, {
	frames = 277,
	pose = function(t)
		local k = ease(t / 4.6)
		local x = Rig.plan.start.x
		Rig.at(x + 30, -60, 0)
		Rig.look(v3(x + 9 - 8.4 * k, 3 + 1.4 * k, -44 + 33 * k), v3(x + 0.2, 6.2 - 1.6 * k, 0), 46)
	end,
})
shot("find", 5, {
	frames = 140,
	pose = function(t)
		local p = Rig.plan.person
		local z = p.z - 15 + 10.2 * ease(t / 1.65)
		Rig.eyes(p.x, z, pi, -0.06, (z - p.z) / 3.4 * pi)
		if t > 1.6 and not Rig.w.carrying then
			Rig.w:hear("pick", { what = "person", by = Rig.id })
		end
	end,
})
-- you, then the doll: the same camera, the same steps
local IN = { { 15, -9 }, { 15, 3 }, { 14, 12 }, { 15.5, 21 }, { 15, 33 }, { 10, 46 }, { 6, 62 }, { 5, 80 } }
local function hallCam(since) -- looks at the door, then turns after whoever walks past
	local x, z = Rig.on(Rig.rows, math.max(since, 0))
	local k = ease((since - 1.5) / 1.1)
	Rig.look(v3(9, 5, 17), v3(15, 3.2, 2):Lerp(v3(x, 3.6, z), k), 60)
end
shot("you", 5, {
	frames = 140,
	setup = function()
		Rig.a = Rig.actor()
		Rig.rows = Rig.walk(IN, 8.5)
	end,
	pose = function(t)
		hallCam(t + 0.9)
		local x, z, yaw, ph, go = Rig.on(Rig.rows, t + 0.9)
		Rig.at(x, z, yaw)
		Rig.a:walk(cf(Rig.origin + v3(x, 0, z)) * ang(0, yaw, 0), ph, go)
	end,
})
shot("doll", 5, {
	frames = 277,
	setup = function()
		Rig.rows = Rig.walk(IN, 8.5)
		Rig.w:hear("go", { owner = Rig.id, began = Rig.t - 15 + 2.4, walk = Rig.rows })
		Rig.w:hear("line", { owner = Rig.id, list = Rig.rows })
	end,
	before = 1.2,
	pose = function(t)
		hallCam(t - 1.2)
		Rig.at(15, 60, 0)
	end,
})
-- a long hall full of them
shot("many", 1, {
	frames = 140,
	setup = function()
		Rig.crew = {}
		for i = 0, 13 do
			Rig.crew[i + 1] = Rig.actor(nil, true)
		end
	end,
	pose = function(t)
		Rig.at(-40, 25, 0)
		Rig.look(v3(9, 5.6, 27.9), v3(40, 3.4, 24.2), 44)
		for i, f in Rig.crew do
			local x = 17 + i * 5.2 - t * 6.4
			f:walk(cf(Rig.origin + v3(x, 0, 23.4 + math.sin(i * 2.4) * 0.5)) * ang(0, pi / 2, 0), x / 3.4 * pi, 1)
		end
	end,
})
-- you turn round, and it is right behind you
shot("behind", 5, {
	key = "b",
	frames = 140,
	setup = function()
		Rig.a, Rig.b, Rig.c = Rig.actor(nil, true), Rig.actor(nil, true), Rig.actor(nil, true)
		for _, f in { Rig.a, Rig.b } do
			local l = Instance.new("PointLight")
			l.Range, l.Brightness, l.Color, l.Shadows = 13, 1.6, Color3.fromRGB(255, 176, 120), false
			l.Parent = f.model:FindFirstChild("Head")
		end
		Rig.w:hear("pick", { what = "person", by = Rig.id })
	end,
	pose = function(t)
		local z = 153 + 7 * math.min(t, 0.45)
		local turn = ease((t - 0.25) / 0.55)
		Rig.eyes(5, z, pi + pi * turn, -0.02, z / 3.4 * pi, 66)
		if not Rig.torch then
			Rig.torch = Instance.new("Part")
			Rig.torch.Anchored, Rig.torch.Transparency, Rig.torch.CanCollide = true, 1, false
			local l = Instance.new("PointLight", Rig.torch)
			l.Range, l.Brightness, l.Color = 14, 0.9, Color3.fromRGB(255, 190, 150)
			Rig.torch.Parent = workspace
		end
		Rig.torch.CFrame = Rig.cam.CFrame * cf(1.6, 1.2, -1)
		for i, f in { Rig.a, Rig.b, Rig.c } do
			local far = 143.5 - (i - 1) * 7 + 4.1 * t
			f:walk(cf(Rig.origin + v3(5 + (i % 2) * 0.8, 0, far)) * ang(0, pi, 0), far / 3.4 * pi, 1)
		end
	end,
})

-- ------------------------------------------------------------------ the house lies
local function inside(state)
	local loop = Rig.plan.loop
	local s
	if state ~= false then
		s = Rig.Tricks.new(loop, 1, function()
			return 0.3
		end, Rig.t)
		if type(state) == "function" then
			state(s, loop)
		end
		Rig.w:hear("trick", { state = s, who = { name = Rig.plan.name, colour = Rig.plan.colour } })
	end
	Rig.w:hear(
		"loop",
		{ who = Rig.id, on = true, x = loop.x, z = loop.z, yaw = 0, walk = true, right = s and s.right or 3, wrong = 0 }
	)
	return loop, s
end
shot("doors", 2, {
	frames = 277,
	setup = function()
		Rig.w:hear("go", { owner = Rig.id, began = Rig.t - 5 })
		inside(false)
	end,
	pose = function(t)
		local l, k = Rig.plan.loop, ease(t / 4.8)
		Rig.at(l.x - 14, l.z1 - 10, 0)
		Rig.look(
			v3(l.x + 5 - 5 * k, 1.5 + 4.6 * k, l.z0 + 11 + 18 * k),
			v3(l.x + 5 - 5 * k, 1.6 + 2.4 * k, l.z0),
			52 + 12 * k
		)
	end,
})
shot("mirrors", 3, {
	frames = 106,
	before = 2.5,
	setup = function()
		inside(false)
		Rig.a = Rig.actor()
		Rig.w:hear("go", { owner = Rig.id, began = Rig.t })
		for i = 0, 3 do
			Rig.w:hear("dance", { owner = Rig.id, t = 2 + i * 2.1 })
		end
	end,
	pose = function(t)
		local l = Rig.plan.loop
		local x, z = l.x + 3.4, l.exits[1].z + 7.5
		Rig.at(x, z, 0)
		local k = Rig.Dance.at(Rig.w:lineOf(Rig.id).dances, t + 2.5)
		Rig.a:walk(cf(Rig.origin + v3(x, 0, z)), 0, 0, Rig.t - (Rig.w.began[Rig.id] or Rig.t), k)
		Rig.look(v3(l.x + 0.8 - t * 0.9, 4.6, z + 9.5), v3(l.x, 3.5, l.exits[1].z), 62)
	end,
})
shot("sofias", 5, {
	key = "k",
	frames = 140,
	before = 1.6,
	setup = function()
		inside()
	end,
	pose = function(t)
		local l = Rig.plan.loop
		Rig.at(l.x, l.z0 + 20, 0)
		Rig.look(v3(l.x + 1.2 - t * 1.1, 3.2, l.z0 + 23.5 - t * 1.6), v3(l.x, 2.7, l.z0 + 9), 42)
	end,
})
shot("train", 4, {
	frames = 106,
	before = 1.2,
	setup = function()
		Rig.a, Rig.b = Rig.actor(), Rig.actor(nil, true)
		inside(function(s)
			s.leaves, s.riders = Rig.t + 1.25, { Rig.id }
		end)
	end,
	pose = function(t)
		local l = Rig.plan.loop
		local put = Rig.w.elsewhere.room and Rig.w.elsewhere.room.put
		local z = if put then put.Z else l.z0 + 37
		Rig.z = z
		Rig.at(l.exits[1].x, z, 0)
		Rig.a:walk(cf(Rig.origin + v3(l.exits[1].x, 1.9, z)), 0, 0)
		local p = Rig.w.elsewhere.room.state
		if p then
			Rig.b:walk(cf(Rig.origin + v3(p.pedals[1].x, 0.6, p.pedals[1].z)) * ang(0, 0.5, 0), 0, 0)
		end
		Rig.look(v3(l.exits[1].x + 2.4, 3.6, l.z0 + 52 - t * 2.4), v3(l.exits[1].x + 0.9, 6.2, l.z0 + 30), 60)
	end,
})
shot("ceiling", 7, {
	frames = 106,
	before = 1.4,
	setup = function()
		inside()
		local l = Rig.plan.loop
		local rows = {}
		for i = 0, 400 do
			table.insert(rows, { i * 0.05, l.x0 + 4 + i * 0.36, l.z0 + 9 + math.sin(i * 0.05) * 2, -pi / 2 })
		end
		Rig.w:hear("go", { owner = Rig.id, began = Rig.t - 15 - 10, walk = rows })
		Rig.w:hear("line", { owner = Rig.id, list = rows })
	end,
	pose = function(t)
		local l = Rig.plan.loop
		local x = l.x0 + 32.4 + t * 4.8
		local z = l.z0 + 20
		Rig.eyes(x, z, -pi / 2 + 0.3, 0.12, x / 3.4 * pi, 78)
	end,
})
shot("dark", 6, {
	frames = 106,
	before = 1,
	setup = function()
		inside()
		local l = Rig.plan.loop
		local pts =
			{ { l.x + 6, l.z0 + 34 }, { l.x - 4, l.z0 + 22 }, { l.exits[2].x, l.z0 + 9 }, { l.exits[2].x, l.z0 - 6 } }
		local rows = Rig.walk(pts, 8.5)
		local long = {}
		for k = 0, 7 do
			for _, r in rows do
				table.insert(long, { r[1] + k * (15 / 4) + 0, r[2], r[3], r[4] })
			end
		end
		Rig.lamps = {}
		for i = 0, 3 do
			Rig.lamps[i] = { Rig.actor(nil, true), 0.9 + i * 0.85 }
		end
		Rig.rows = rows
	end,
	pose = function(t)
		local l = Rig.plan.loop
		Rig.at(l.x + 26, l.z0 + 34, 0)
		Rig.look(v3(l.x + 4 - t, 6.4, l.z0 + 34), v3(l.x - 4, 4, l.z0 + 6), 52)
		if not Rig.fill then -- a little light on their backs, or they are black shapes
			local p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.Transparency, p.Size = true, false, 1, v3(1, 1, 1)
			p.CFrame = cf(Rig.origin + v3(l.x + 7, 9, l.z0 + 36))
			local glow = Instance.new("PointLight")
			glow.Range, glow.Brightness, glow.Color, glow.Shadows = 34, 1.1, Color3.fromRGB(150, 175, 255), false
			glow.Parent = p
			p.Parent = workspace
			Rig.fill = p
		end
	end,
	after = function(t)
		local bits = Rig.w.elsewhere.room.bits
		for i, a in Rig.lamps do
			local x, z, yaw, ph, go = Rig.on(Rig.rows, t + 0.2 + a[2])
			a[1]:walk(cf(Rig.origin + v3(x, 0, z)) * ang(0, yaw, 0), ph, go)
			bits.lamps[i + 1].CFrame = cf(Rig.origin + v3(x, 5.6, z))
			local glow = bits.lamps[i + 1]:FindFirstChildOfClass("PointLight")
			if glow then
				glow.Brightness = 1.5
			end
		end
	end,
})
shot("hand", 1, {
	opts = { block = true },
	frames = 140,
	before = 1.5,
	pose = function(t)
		Rig.at(38, 9, 0)
		if t > 0 and not Rig.lifted then
			Rig.lifted = true
			Rig.w:hear("lift", {})
		end
		Rig.look(v3(47.5, 3.4, 3.4), v3(44.4, 5.2 + ease(t / 2.4) * 2, 18), 72)
	end,
})
shot("giant", 1, {
	key = "g",
	frames = 140,
	before = 0.25,
	setup = function()
		Rig.w.little.looked = 99
	end,
	pose = function(t)
		local p = Rig.plan.block and Rig.plan.block.little or { x = 34, z = 11 }
		Rig.w.little.looked = 99
		Rig.at(p.x + 4, p.z, 0)
		Rig.look(v3(45, 2.8, 19), v3(45, 7 + 17 * ease((t - 0.15) / 1.5), -14), 80)
	end,
})

-- ------------------------------------------------------------------ with a friend
local FRIEND = 156
shot("dance", 5, {
	key = "d",
	frames = 277,
	before = 0.3,
	setup = function()
		Rig.w.person:hide(true)
		Rig.crew = { { Rig.actor(), -2.1, 0, 0 }, { Rig.actor(FRIEND), 2.1, 0, 0 } }
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color = 44, 2.2, Color3.fromRGB(255, 205, 150)
		Rig.sun = Instance.new("Part")
		Rig.sun.Anchored, Rig.sun.Transparency, Rig.sun.CanCollide = true, 1, false
		Rig.sun.CFrame = cf(Rig.origin + v3(7, 8.6, 255))
		l.Parent, Rig.sun.Parent = Rig.sun, workspace
		local rows = { { -7.6, 0, 7.6 }, { -12, -4.4, 4.4, 12 }, { -15, -8.6, 0, 8.6, 15 } }
		for r, row in rows do
			for i, x in row do
				-- they join in two by two, a beat apart
				local at = 4 + (r - 1) * 2 + (if math.abs(x) > 7 then 1 else 0)
				table.insert(Rig.crew, {
					Rig.actor(if if x == 0 then r == 1 else x < 0 then nil else FRIEND, true),
					x,
					r * 4.4 - 0.6,
					at * 0.5712,
				})
			end
		end
	end,
	pose = function(t)
		Rig.at(10, 251, 0)
		local k = ease((t - 0.9) / 1.6)
		for _, c in Rig.crew do
			local on = math.clamp((t - c[4]) / 0.2, 0, 1)
			c[1]:walk(cf(Rig.origin + v3(10 + c[2], 0, 262.5 + c[3])), 0, 0, t, on)
		end
		Rig.look(v3(10.6 - 0.6 * k, 4 + 4.6 * k, 253.6 - 2.4 * k), v3(10, 3.4 - 1.4 * k, 263 + 3 * k), 50 + 14 * k)
	end,
	done = function()
		Rig.sun:Destroy()
	end,
})

-- ------------------------------------------------------------------ the title, and one more
local function garden(t)
	local x, k = Rig.plan.start.x, ease((t - 4.8) / 0.9)
	Rig.look(
		v3(x + 13 - t * 0.5, 3, -40 + t * 0.7):Lerp(v3(x + 3.5, 4, -17), k),
		v3(x - 8 + t * 0.2, 9, 0):Lerp(v3(x, 4.2, 0), k),
		52 - 8 * k
	)
end
shot("title", 5, {
	key = "t",
	frames = 414,
	setup = function()
		Rig.w.staged = true
		Rig.w.front:door(false)
		Rig.b = Rig.actor(nil, true)
		Rig.b:walk(cf(0, -200, 0), 0, 0)
	end,
	before = 3,
	pose = function(t)
		Rig.at(Rig.plan.start.x + 40, -90, 0)
		garden(t)
		local out = t - 4.571 - 0.15
		if out > 0 and not Rig.opened then
			Rig.opened = true
			Rig.w.front:door(true)
		end
		if out > 0.25 then
			local z = 4 - math.min((out - 0.25) * 7.5, 7)
			local on = math.clamp((out - 1.25) / 0.2, 0, 1)
			Rig.b:walk(
				cf(Rig.origin + v3(Rig.plan.start.x, Rig.w.built:height(Rig.plan.start.x, z), z)),
				z / 3.4 * pi,
				if on > 0 then 0 else 1,
				t,
				on
			)
		end
	end,
})

task.spawn(function()
	local ok, err = xpcall(function()
		Rig.ready()
		local night
		for _, name in order do
			if (" " .. WANT .. " "):find(" " .. name .. " ", 1, true) then
				local s = S[name]
				local key = s.night .. (s.key or "")
				if key ~= night or s.fresh then
					Rig.night(s.night, s.opts)
					night = key
				end
				print("SAY", name, "parts", #workspace:GetDescendants())
				Rig.shoot(s, STILLS)
			end
		end
	end, debug.traceback)
	if not ok then
		print("LAB_DRIVER_ERR", err)
	end
	task.wait(1)
	print("LAB_CMD end")
end)
