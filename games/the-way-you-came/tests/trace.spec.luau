--!nocheck
local Config = require("../src/shared/Config")
local House = require("../src/shared/Sim/House")
local Walk = require("../src/shared/Sim/Walk")
local Trace = require("../src/shared/Sim/Trace")
local Check = require("../src/shared/Sim/Check")
local Signs = require("../src/shared/Sim/Signs")
local Verdict = require("../src/shared/Sim/Verdict")

-- A calm walk through a real floor, looked up by time.
local function walk(house)
	local steps = house.solved.steps
	return function(t)
		local i = math.clamp(math.floor(t / 0.25) + 1, 1, #steps)
		local a, b = steps[i], steps[math.min(i + 1, #steps)]
		local k = math.clamp((t - a.t) / 0.25, 0, 1)
		return { x = a.x + (b.x - a.x) * k, z = a.z + (b.z - a.z) * k }
	end,
		steps[#steps].t
end
local function make(seed, floor)
	return House.generate({
		seed = seed,
		floor = floor,
		speed = Config.Walk,
		delay = Config.Delay,
		touch = Config.Touch,
	})
end
local function record(house, owner, t0)
	local at, len = walk(house)
	local tr = Trace.new(owner, Config.Delay, t0)
	-- uneven frames, as on a real server
	local t, n = 0, 0
	while t < len do
		local p = at(t)
		Trace.add(tr, { t = t0 + t, x = p.x, y = 0, z = p.z, yaw = math.sin(t), pitch = 0 })
		n += 1
		t += 0.04 + (n % 3) * 0.01
	end
	return tr, at, len
end

return function(t)
	t.test("the replay is the same walk, one minute later, within half a stud", function()
		local worst, worstSpeed = 0, 0
		for i = 1, 60 do
			local tr, at, len = record(make(i * 7919, 1 + i % 30), 1, 1000)
			local before
			for s = 0, len - 0.3, 1 / 60 do
				local it = Trace.behind(tr, 1000 + Config.Delay + s)
				local p = at(s)
				t.ok(it, "missing at " .. s)
				worst = math.max(worst, math.sqrt((it.x - p.x) ^ 2 + (it.z - p.z) ^ 2))
				if before then
					worstSpeed = math.max(worstSpeed, math.sqrt((it.x - before.x) ^ 2 + (it.z - before.z) ^ 2) * 60)
				end
				before = it
			end
		end
		t.ok(worst < 0.5, "off by " .. worst)
		t.ok(worstSpeed < Config.Walk * 1.2, "too fast: " .. worstSpeed)
	end)
	t.test("it is not there before its minute, and gone after the last step", function()
		local tr, _, len = record(make(5, 4), 1, 50)
		t.eq(Trace.behind(tr, 50 + Config.Delay - 0.1), nil)
		t.eq(Trace.behind(tr, 50 + Config.Delay + len + 1), nil)
	end)
	t.test("switches and doors come back in order, once, on time", function()
		local tr = Trace.new(1, 60, 0)
		Trace.use(tr, 3, "lamp", 1, true)
		Trace.use(tr, 5, "door", 2, true)
		t.eq(#Trace.due(tr, 62.9), 0)
		t.eq(Trace.due(tr, 63).what, nil)
		local all = Trace.due(tr, 66)
		t.eq(#all, 1)
		t.eq(all[1].what, "door")
		t.eq(#Trace.due(tr, 99), 0)
	end)
	t.test("the closest moment is found, also with two behind you", function()
		local a, b = Trace.new(1, 60, 0), Trace.new(2, 60, 0)
		for i = 0, 1200 do
			local s = i / 10
			Trace.add(a, { t = s, x = s, y = 0, z = 0, yaw = 0, pitch = 0 })
			Trace.add(b, { t = s, x = s + 50, y = 0, z = 4, yaw = 0, pitch = 0 })
		end
		local alone = Trace.closest(a, { a }, 0.1)
		t.near(alone.d, 60, 0.2)
		local both = Trace.closest(a, { a, b }, 0.1)
		t.eq(both.owner, 2)
		t.near(both.d, math.sqrt(100 + 16), 0.2)
	end)
	t.test("the line under the dollhouse is honest", function()
		t.eq(
			Verdict.line({ metres = 1.83, caught = false, walls = 0, looking = "the key", speed = 0, stopped = 1 }),
			"1.8 metres. You were looking at the key."
		)
		t.eq(
			Verdict.line({ metres = 2, caught = false, walls = 1, looking = "the key", speed = 0, stopped = 1 }),
			"2.0 metres. There was a wall between you."
		)
		local seen = function()
			return true
		end
		local things = { { x = 0, y = 4, z = -10, say = "the key" }, { x = 10, y = 4, z = 0, say = "a lamp" } }
		t.eq(Verdict.looking(0, 4, 0, 0, 0, things, seen), "the key")
		t.eq(Verdict.looking(0, 4, 0, -math.pi / 2, 0, things, seen), "a lamp")
		t.eq(Verdict.looking(0, 4, 0, math.pi, 0, things, seen), nil)
	end)
	t.test("the server believes a real walk and nothing else", function()
		for i = 1, 30 do
			local h = make(i * 31337, 1 + i % 30)
			local at, len = walk(h)
			local last = { x = h.start.x, z = h.start.z, t = 0, room = h.start.room }
			local open = function()
				return true
			end
			for s = 0.05, len, 0.05 do
				local p = at(s)
				local room = Check.step(h, last, p.x, p.z, s, Config.Run, open)
				t.ok(room, `refused at {s} on seed {i}`)
				last = { x = p.x, z = p.z, t = s, room = room }
			end
			t.eq(Check.step(h, last, last.x + 40, last.z, last.t + 0.05, Config.Run, open), nil, "teleport")
		end
	end)
	t.test("after the first sign there is never more than 45 s without one", function()
		local worst, late = 0, 0
		for i = 1, 60 do
			local h = make(i * 50021, 1 + i % 30)
			-- somebody who looks into every room before finding the key
			local ways, from, room = {}, h.start, h.start.room
			for n, r in h.rooms do
				if not r.closed and n % 2 == i % 2 then
					local c = House.centre(r)
					local route = Walk.route(h, room, from, r.id, c)
					if route then
						table.move(route.ways, 1, #route.ways, #ways + 1, ways)
						ways[#ways] = { x = c.x, z = c.z, wait = 1.5 }
						from, room = c, r.id
					end
				end
			end
			local steps = Walk.timed(h.start, ways, Config.Walk, 0.25)
			local len = steps[#steps].t
			if len < Config.Delay + 20 then
				continue
			end
			local tr = Trace.new(1, Config.Delay, 0)
			for _, s in steps do
				Trace.add(tr, { t = s.t, x = s.x, y = 0, z = s.z, yaw = 0, pitch = 0 })
			end
			local me = function(s)
				return steps[math.clamp(math.floor(s / 0.25) + 1, 1, #steps)]
			end
			local it = function(s)
				return Trace.behind(tr, s)
			end
			local last = Config.Delay
			local list = Signs.list(Config.Delay, len, Config.CarryAfter, me, it)
			t.ok(#list > 0, "never heard on seed " .. i)
			late = math.max(late, list[1].t)
			for _, s in list do
				worst = math.max(worst, s.t - last)
				last = s.t
			end
			worst = math.max(worst, len - last)
		end
		t.ok(worst <= 45, "quiet for " .. worst)
		t.ok(late <= 75, "first sign at " .. late)
	end)
end
