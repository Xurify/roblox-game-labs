-- The camera never jumps and the bus never rolls backwards: the arithmetic behind every change of place.
local Glide = require("../src/shared/Sim/Glide")
local Rules = require("../src/shared/Sim/Ride")
local Shots = require("../src/shared/Sim/Shots")
local Travel = require("../src/shared/Sim/Travel")

return function(t)
	local HEAD = { 0.4, 5.4, -14, 0, 3.1, 0, 72 }
	-- what the camera shows for a point of a track (Moments/Rig.pose)
	local function pose(a)
		local x, y, z = a[4] - a[1], a[5] - a[2], a[6] - a[3]
		return { a[1], a[2], a[3], math.atan2(y, math.sqrt(x * x + z * z)), math.atan2(-x, -z), 0, a[7] }
	end
	-- plays a track over a head that stands still, broken off after `cut` seconds. Returns the worst step and the worst
	-- change of speed between two frames, in studs and studs a second
	local function play(track, fps, cut, enter, leave)
		local follow = Glide.follow(7, { [4] = true, [5] = true, [6] = true })
		local dt, now, flow = 1 / fps, {}, table.create(7, 0)
		for _ = 1, 10 do
			follow:show(HEAD, dt)
		end
		follow:switch(enter)
		local last = table.clone(follow.shown)
		local step, jolt, speed = 0, 0, 0
		local home, time = false, 0
		for _ = 1, math.ceil((cut + 3) * fps) do
			if not home and time >= cut then
				home = true
				follow:switch(leave)
			end
			local v
			if home then
				v = follow:show(HEAD, dt, flow)
			else
				Glide.at(track, time, now)
				v = follow:show(pose(now), dt)
			end
			local d = math.sqrt((v[1] - last[1]) ^ 2 + (v[2] - last[2]) ^ 2 + (v[3] - last[3]) ^ 2)
			step = math.max(step, d)
			jolt = math.max(jolt, math.abs(d / dt - speed))
			speed = d / dt
			last = table.clone(v)
			time += dt
		end
		local far = 0
		for k = 1, 7 do
			local d = math.abs(last[k] - HEAD[k])
			far = math.max(far, if k == 5 then math.abs(d - math.floor(d / (2 * math.pi) + 0.5) * 2 * math.pi) else d)
		end
		return step, jolt, far
	end

	for name, shot in { enter = Shots.ENTER, tail = Shots.TAIL } do
		t.test(name .. ": no jump at any frame rate, wherever it is broken off", function()
			local track = Glide.track(shot.keys)
			for _, fps in { 15, 60, 240 } do
				for cut = 0.1, shot.length, 0.35 do
					local step, jolt, far = play(track, fps, cut, shot.enter, shot.leave)
					t.ok(
						step < 0.2 + 75 / fps,
						string.format("%.2f studs in one frame at %d fps, cut %.1f", step, fps, cut)
					)
					if fps == 240 then
						t.ok(jolt < 14, string.format("speed changes by %.1f between two frames, cut %.1f", jolt, cut))
					end
					t.near(far, 0, 0.02, "it ends exactly in the head")
				end
			end
		end)
	end

	t.test("a track stands still before its first and after its last key", function()
		local track = Glide.track({ { 0, 1, 0 }, { 1, 2, 5 }, { 2, 3, 1 } })
		t.near(Glide.at(track, -1, {})[1], 1, 1e-9)
		t.near(Glide.at(track, 9, {})[1], 3, 1e-9)
		t.near(Glide.at(track, 1, {})[2], 5, 1e-9)
	end)

	-- the bus
	local V = Rules.SPEED
	t.test("the bus arrives exactly, stands before the door opens, and never rolls backwards", function()
		for _, ending in { "stop", "fork", "depot" } do
			for _, length in { 12, 30, 45 } do
				for _, fps in { 12, 60, 240 } do
					local bus = Travel.new(V)
					bus:leg(0, length, ending)
					local d, dt, before = 0, 1 / fps, 0
					local stood = 0
					while d < length do
						d = math.min(length, d + dt)
						local s = bus:step(d, dt, true)
						t.ok(s >= before - 1e-6, "backwards")
						t.ok((s - before) / dt < V * 1.05, "too fast")
						if bus.speed < 0.3 and d > 3 then
							stood += dt
						end
						before = s
					end
					t.near(bus.studs, bus.total, 1e-3, "the end")
					if ending == "stop" then
						t.ok(stood > 0.6 and stood < 1.6, "a breath of " .. stood)
					end
				end
			end
		end
	end)

	t.test("the cord: it rolls out softly, stands, and makes it up without a jerk", function()
		for _, at in { 4, 15, 24 } do
			local bus = Travel.new(V)
			bus:leg(0, 30, "stop")
			local d, dt, speed, before = 0, 1 / 60, 0, 0
			while d < at do
				d += dt
				before = bus:step(d, dt, true)
				speed = bus.speed
			end
			for _ = 1, 60 * 6 do
				local s = bus:step(d, dt, false)
				t.ok(s >= before, "backwards")
				t.ok(math.abs(bus.speed - speed) < 2.2, "a jerk of " .. math.abs(bus.speed - speed))
				before, speed = s, bus.speed
			end
			t.near(bus.speed, 0, 1e-6, "it stands")
			while d < 30 do
				d = math.min(30, d + dt)
				local s = bus:step(d, dt, true)
				t.ok(s >= before - 1e-6, "backwards")
				t.ok(math.abs(bus.speed - speed) < 3, "a jerk of " .. math.abs(bus.speed - speed))
				before, speed = s, bus.speed
			end
			t.near(bus.studs, bus.total, 1e-3, "the end")
		end
	end)

	t.test("a gate that opens late: the bus makes it up before the next stop", function()
		for _, late in { 0.5, 2, 6 } do
			local bus = Travel.new(V)
			bus:leg(0, 32, "stop")
			local d, dt, before = 0, 1 / 60, 0
			while d < late do
				d += dt
				bus:hold(d, dt)
			end
			t.near(bus.studs, 0, 1e-6, "it waits")
			local top = 0
			while d < 32 do
				d = math.min(32, d + dt)
				local s = bus:step(d, dt, true)
				t.ok(s >= before - 1e-6, "backwards")
				top = math.max(top, bus.speed)
				before = s
			end
			t.ok(top < V * 1.75, "top speed " .. top)
			t.near(bus.studs, bus.total, 1e-2, "the end")
		end
	end)
end
