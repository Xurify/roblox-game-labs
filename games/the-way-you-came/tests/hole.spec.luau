--!nocheck
-- A spot where two dolls broke breaks nobody again that night: the others go round the hole, on its two sides.
local Config = require("../src/shared/Config")
local Bots = require("../src/shared/Sim/Bots")
local Hole = require("../src/shared/Sim/Hole")
local House = require("../src/shared/Sim/House")
local Night = require("../src/shared/Sim/Night")
local Run = require("../src/shared/Sim/Run")

-- One long night of a careful player, and what the dolls did at every tick
local function night(n, seed, people)
	local h = Night.make(n)
	local seen = { passes = 0, least = 99, holes = {}, at = {}, run = nil, house = h }
	local tick = Run.tick
	local close = {}
	Run.tick = function(run, t)
		tick(run, t)
		for _, e in run.events do
			local d = e.data
			if e.topic == "broken" and d.other and not d.hole then
				-- which way did the two go?
				local l = run.lines[1]
				local a, b = l.dolls[d.k], l.dolls[d.other]
				local ax, az = Hole.heading(l.samples, a.cursor)
				local bx, bz = Hole.heading(l.samples, b.cursor)
				assert(ax * bx + az * bz > -0.5, "two that met face to face broke at an old hole")
			end
		end
		seen.run = run
		for i, a in run.lines[1] and run.lines[1].dolls or {} do
			for j, b in run.lines[1].dolls do
				if i < j and a.state == "in" and b.state == "in" and a.z > 0 and b.z > 0 then
					local d = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
					local key = i .. ":" .. j
					if d < Config.Close and House.between(h, a.x, a.z, b.x, b.z) == 0 then
						close[key] = true
						seen.least = math.min(seen.least, d)
						assert(
							Hole.at(run.holes, (a.x + b.x) / 2, (a.z + b.z) / 2, Config.HoleNear),
							"close, and no hole"
						)
					elseif close[key] then
						close[key] = nil
						seen.passes += 1
					end
				end
			end
		end
	end
	local ok, o = pcall(Bots.play, h, "wait", seed, nil, people)
	Run.tick = tick
	assert(ok, o)
	seen.o = o
	return seen
end

return function(t)
	t.big("nobody hops: a doll never moves aside in one jump, not beside a door post either", function()
		for _, n in { 1, 2, 4, 6 } do
			local s = night(n, 902, 3)
			local l = s.run.lines[1]
			for i = 2, #l.path do
				local a, b, p, q = l.path[i - 1], l.path[i], l.samples[i - 1], l.samples[i]
				if b[3] > 1 and b[1] - a[1] < 0.06 then
					local hop = math.sqrt((b[2] - q[2] - a[2] + p[2]) ^ 2 + (b[3] - q[3] - a[3] + p[3]) ^ 2)
					t.ok(hop < 1.1, `night {n}: {hop} studs aside in one step at {q[2]}, {q[3]}`)
				end
			end
		end
	end)
	t.big("a hole stays, and later dolls get past each other there", function()
		local passes, breaks, again = 0, 0, 0
		for _, n in { 2, 4, 6, 12 } do
			for seed = 1, 2 do
				local s = night(n, seed, 3)
				passes += s.passes
				t.ok(s.least >= Config.Bump - 0.01, "stood in one another: " .. s.least)
				local spots = {}
				for _, e in s.o.events do
					local d = e.data
					if e.topic == "broken" and d.other then
						breaks += 1
						again += if d.hole then 0 else 1
						if d.hole then
							for _, p in spots do
								t.ok((p.x - d.hole.x) ^ 2 + (p.z - d.hole.z) ^ 2 > 1, "two holes in one place")
							end
							table.insert(spots, d.hole)
						end
					elseif e.topic == "broken" then
						t.eq(d.hole, nil, "a trap makes no hole")
					end
				end
				t.eq(#s.run.holes, #spots, "every hole is still there")
			end
		end
		t.ok(passes >= 40, "only " .. passes .. " passes")
		-- only two that walk the same way in the same second
		t.ok(again <= breaks * 0.1, `{again} of {breaks} broke at an old hole`)
	end)

	t.test("the way round: only near a hole, never through a wall, never faster than somebody can walk", function()
		for _, n in { 1, 2, 3 } do
			local h = Night.make(n)
			local way = Night.way(h)
			local samples = {}
			for i = 0, math.floor(way.length / 0.6) * 2 do
				local s = if i * 0.6 <= way.length then i * 0.6 else way.length * 2 - i * 0.6
				local x, z = Night.along(way, math.clamp(s, 0, way.length))
				table.insert(samples, { i * 0.05, x, z, 0 })
			end
			for part = 0.05, 0.95, 0.09 do
				local x, z, dx, dz = Night.along(way, way.length * part)
				local a, b =
					{ x = x - dx * 2, z = z - dz * 2, dx = dx, dz = dz },
					{ x = x + dx * 2, z = z + dz * 2, dx = -dx, dz = -dz }
				local hole = Hole.make(h, a, b)
				local path = {}
				Hole.bend(h, { hole }, samples, path, 0)
				t.eq(#path, #samples)
				for i, p in path do
					local s = samples[i]
					t.eq(p[1], s[1], "time stays")
					local off = math.sqrt((p[2] - s[2]) ^ 2 + (p[3] - s[3]) ^ 2)
					t.ok(off < 5.5, "too far aside " .. off)
					if (s[2] - hole.x) ^ 2 + (s[3] - hole.z) ^ 2 > 16 ^ 2 then
						t.eq(p, s, "far away nothing changes")
					end
					if s[3] > 1 then
						t.eq(
							House.between(h, s[2], s[3], p[2], p[3]),
							0,
							string.format(
								"night %d wall %.2f,%.2f -> %.2f,%.2f hole %.1f,%.1f start %.1f",
								n,
								s[2],
								s[3],
								p[2],
								p[3],
								hole.x,
								hole.z,
								h.start.x
							)
						)
					end
					if i > 1 then
						local q = path[i - 1]
						local v = math.sqrt((p[2] - q[2]) ^ 2 + (p[3] - q[3]) ^ 2) / 0.05
						t.ok(v < 26, `night {n}: {v} studs a second`)
					end
				end
			end
		end
	end)

	t.test("the server and a client that hears the walk in pieces send the dolls the same way", function()
		local s = night(2, 3, 2)
		local line = s.run.lines[1] or s.run.old[1]
		local whole = {}
		Hole.bend(s.house, s.run.holes, line.samples, whole, 0)
		local some, path, done = {}, {}, 0
		for i, row in line.samples do
			some[i] = row
			if i % 7 == 0 or i == #line.samples then
				done = Hole.bend(s.house, s.run.holes, some, path, done)
			end
		end
		t.ok(#s.run.holes > 0)
		for i = 1, #whole do
			t.near(path[i][2], whole[i][2], 1e-6, "x " .. i)
			t.near(path[i][3], whole[i][3], 1e-6, "z " .. i)
		end
	end)

	t.test("holes: a friend who comes late hears of them before the walk, starting over closes them", function()
		local s = night(2, 1, 2)
		local run = s.run
		t.ok(#run.holes > 0)
		Run.take(run)
		Run.catchUp(run, 7)
		local first, holes = nil, 0
		for i, e in Run.take(run) do
			if e.topic == "hole" then
				holes += 1
				t.eq(e.to, 7)
			elseif e.topic == "line" then
				first = first or i
				t.eq(holes, #run.holes, "all before the walk")
			end
		end
		t.eq(holes, #run.holes)
		Run.again(run, 1e4)
		t.eq(#run.holes, 0)
	end)

	t.test("a mousetrap that lies where the floor breaks jumps aside into the room", function()
		local h = Night.make(2)
		local trap = h.traps[1]
		local hole = Hole.make(
			h,
			{ x = trap.x - 2, z = trap.z, dx = 1, dz = 0 },
			{ x = trap.x + 2, z = trap.z, dx = -1, dz = 0 }
		)
		local x, z = Hole.clear(h, hole)
		t.ok((x - hole.x) ^ 2 + (z - hole.z) ^ 2 >= 8.9, "beside it")
		t.eq(House.between(h, hole.x, hole.z, x, z), 0)
	end)
end
