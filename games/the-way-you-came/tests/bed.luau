--!nocheck
-- A night to try things in: people that walk the yarn at a given speed, against the real Run.
-- w.join(id)  w.tick({ [id] = studs a second })  w.go(id, v, seconds)  w.to(id, s, speed?)  w.log, w.find(topic), w.count
local Config = require("../src/shared/Config")
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local Run = require("../src/shared/Sim/Run")
local Trips = require("../src/shared/Sim/Trips")

local DT = 0.05

local function bed(n)
	local night = Night.make(n)
	local lane = Bots.lane(night)
	local w = { night = night, lane = lane, run = Run.new(night), t = 100, log = {}, who = {} }
	function w.join(id)
		Run.join(w.run, id, w.t)
		w.who[id] = { s = -8, off = 0 }
	end
	function w.place(id)
		local p = w.who[id]
		if p.s < 0 then
			return night.start.x, p.s
		end
		local i = math.clamp(math.floor(p.s * 2) + 1, 1, lane.n)
		return lane.x[i] + lane.nx[i] * p.off, lane.z[i] + lane.nz[i] * p.off
	end
	-- one tick; move = { [id] = studs a second along the yarn }
	function w.tick(move)
		w.t += DT
		for id, p in w.who do
			local v = move and move[id] or 0
			p.s = math.clamp(p.s + v * DT, -9, lane.length)
			local x, z = w.place(id)
			Run.step(w.run, id, x, z, if v < 0 then 0 else math.pi, w.t)
		end
		Run.tick(w.run, w.t)
		for _, e in Run.take(w.run) do
			e.t = w.t
			table.insert(w.log, e)
			if e.topic == "again" or e.topic == "wait" then
				w.again = true
				for _, p in w.who do
					p.s, p.off = -8, 0 -- as the server does
				end
			elseif e.topic == "trip" and not e.to then
				lane = Bots.lane(Trips.view(night, e.data.person))
				w.lane = lane
			end
		end
	end
	function w.go(id, v, seconds)
		for _ = 1, math.floor(seconds / DT + 0.5) do
			w.tick({ [id] = v })
		end
	end
	function w.to(id, s, speed)
		local p = w.who[id]
		local v = if s > p.s then speed or Config.Walk else -(speed or Config.Walk)
		local n = 0
		w.again = false
		while math.abs(p.s - s) > math.abs(v) * DT and not w.again do
			n += 1
			assert(n < 4000, "never got there")
			local move = { [id] = v }
			for other, o in w.who do
				if other ~= id and o.s > 0 then
					move[other] = 0.6 -- nobody stands still: that gets you caught
				end
			end
			w.tick(move)
		end
	end
	function w.find(topic, from)
		for i = from or 1, #w.log do
			if w.log[i].topic == topic then
				return w.log[i], i
			end
		end
		return nil
	end
	function w.count(topic, test)
		local n = 0
		for _, e in w.log do
			if e.topic == topic and (not test or test(e.data)) then
				n += 1
			end
		end
		return n
	end
	return w
end

return bed
