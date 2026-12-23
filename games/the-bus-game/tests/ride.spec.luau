-- The rules of one night, one at a time.
local Ride = require("../src/shared/Sim/Ride")
local Rng = require("../src/shared/Sim/Rng")

local function new(night, players)
	local stops = {}
	for k = 1, 8 do
		stops[k] = { id = "S", leg = "sea" }
	end
	return Ride.new({ seed = 77, night = night, players = players or 1, stops = stops })
end
local function run(n, seconds, input, each)
	for _ = 1, math.floor(seconds / 0.1) do
		local news = Ride.step(n, 0.1, input or {})
		if each and each(news) then
			return
		end
	end
end
local function toStop(n)
	while n.phase == "road" do
		Ride.step(n, 0.1, { steer = math.clamp(-n.x * 3, -1, 1) })
	end
end
local function riding(night, players, many)
	local n = new(night, players)
	Ride.go(n)
	toStop(n)
	for i = 1, many or 2 do
		Ride.board(n, { kind = "moth", seed = i, version = 1 })
	end
	Ride.go(n)
	return n
end

return function(t)
	t.test("first action, first passenger, first pay in time", function()
		local n = new(1)
		Ride.go(n)
		toStop(n)
		t.eq(n.phase, "stop")
		t.ok(n.t < 20, "at the first stop after " .. n.t)
	end)
	t.test("the bus holds its lane alone for about 12 s, then leaves the road", function()
		local n = riding(2)
		local off
		run(n, 25, {}, function()
			if math.abs(n.x) > Ride.EDGE then
				off = n.t - n.since
				return true
			end
		end)
		t.ok(off and off > 12 and off < 18, "off the road after " .. tostring(off))
	end)
	t.test("off the road it bumps, and the passengers mind", function()
		local n = riding(2)
		local bumps = 0
		local before = n.riders[1].mood
		run(n, 24, {}, function(news)
			for _, x in news do
				bumps += if x.what == "bump" then 1 else 0
			end
		end)
		t.ok(bumps >= 2, "bumps " .. bumps)
		t.ok(n.riders[1].mood < before)
	end)
	t.test("care tells the truth: honest for passengers, not for the wrong one", function()
		local n = riding(2, 1, 2)
		local yes, no = false, false
		run(n, 45, {
			seen = function()
				return true
			end,
		}, function()
			for _, r in table.clone(n.riders) do
				if r.want then
					local news = Ride.give(n, r.id, Ride.BRINGS[r.want])
					t.eq(news.honest, not r.wrong)
					yes, no = yes or news.honest, no or not news.honest
				end
			end
		end)
		t.ok(yes and no, "both kinds asked for something")
		t.eq(Ride.give(n, n.riders[1].id, "tea"), nil, "nothing without a wish")
	end)
	t.test("it moves only when nobody looks, one row at a time, and never into an occupied seat", function()
		for seed = 1, 60 do
			local n = riding(5, 1, 2)
			n.rng = Rng.new(seed)
			local watching = false
			local rng = Rng.new(seed * 3)
			local rows = {}
			for _ = 1, 500 do
				if rng:chance(0.05) then
					watching = not watching
				end
				local blink = false
				local news = Ride.step(n, 0.1, {
					steer = 0,
					seen = function()
						return watching
					end,
				})
				for _, x in news do
					blink = blink or x.what == "blink"
				end
				local taken = {}
				for _, r in n.riders do
					local key = r.row .. r.side
					t.ok(not taken[key], "two in one seat")
					taken[key] = true
					if r.wrong then
						local was = rows[r.id]
						if was and was ~= r.row then
							t.eq(r.row, was - 1, "one row")
							t.ok(not watching or blink, "moved while somebody looked")
						end
						rows[r.id] = r.row
					end
				end
				if n.phase ~= "road" then
					break
				end
			end
		end
	end)
	t.test("night 1: nobody wrong on the first leg, one on the second", function()
		local n = new(1)
		Ride.go(n)
		toStop(n)
		Ride.board(n, { kind = "hare", seed = 1, version = 1 })
		Ride.go(n)
		toStop(n)
		t.eq(n.phase, "stop", "no fork before the second stop")
		t.eq(#n.riders, 1)
		Ride.go(n)
		run(n, 5)
		t.eq(#n.riders, 2)
		t.ok(n.riders[2].wrong and n.riders[2].row == 5)
	end)
	t.test("the cord: brakes, a free row, one may be put off, then it drives on", function()
		local n = riding(3, 1, 3)
		run(n, 5)
		local wrong
		for _, r in n.riders do
			if r.wrong then
				wrong = r
			end
		end
		t.eq(wrong.row, 5)
		t.ok(Ride.cord(n))
		run(n, 1.2)
		t.eq(wrong.row, 4, "a row for nothing")
		local news = Ride.off(n, n.riders[1].id)
		t.ok(news and not news.right)
		t.eq(Ride.off(n, wrong.id), nil, "only one")
		run(n, Ride.WALK_OFF + 0.5)
		t.eq(n.phase, "road")
		t.eq(n.putOff.wrong, 1)
	end)
	t.test("the fork: left goes on, right goes home, nobody at the wheel goes home", function()
		for _, c in { { -1, "stop" }, { 1, "home" } } do
			local n = riding(3)
			while n.phase == "road" do
				Ride.step(n, 0.1, {
					steer = math.clamp(-n.x * 3, -1, 1),
					seen = function()
						return true
					end,
				})
			end
			t.eq(n.phase, "fork")
			run(n, 1, {
				steer = c[1],
				seen = function()
					return true
				end,
			})
			t.eq(n.phase, "road")
			run(n, 14, {
				steer = 0,
				seen = function()
					return true
				end,
			})
			t.eq(n.phase, c[2])
		end
		local n = riding(3)
		while n.phase == "road" do
			Ride.step(n, 0.1, {
				steer = math.clamp(-n.x * 3, -1, 1),
				seen = function()
					return true
				end,
			})
		end
		run(n, Ride.FORK_WAIT + 14, {
			seen = function()
				return true
			end,
		})
		t.eq(n.phase, "home")
	end)
	t.test("happy passengers pay more, the wrong one never pays", function()
		local n = riding(3)
		local r = n.riders[1]
		r.mood = 0
		local low = Ride.pay(n, r)
		r.mood = 1
		t.ok(Ride.pay(n, r) > low)
		r.wrong = true
		t.eq(Ride.pay(n, r), 0)
	end)
	t.test("eight people at most, and every stop gives somebody until then", function()
		for _, players in { 1, 2, 4 } do
			local n = new(4, players)
			Ride.go(n)
			for i = 1, 5 do
				toStop(n)
				local most = Ride.most(n)
				t.ok(most >= 1 and most <= 3, players .. " players, stop " .. i .. ": " .. most)
				for k = 1, most do
					t.ok(Ride.board(n, { kind = "moth", seed = k, version = 1 }))
				end
				n.phase = "stop"
				Ride.go(n)
				n.ending = "stop"
				n.due = 0
				n.dist = n.length - 1
			end
			t.eq(Ride.real(n), 8)
			t.eq(Ride.board(n, { kind = "moth", seed = 9, version = 1 }), nil)
		end
	end)
end
