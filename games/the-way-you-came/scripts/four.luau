--!nocheck
--[[ Four players who only know what a person knows: what is in front of their eyes (100 degrees, no walls between), the red
prints they can see, steps within 12 studs. One night: lune run scripts/four [runs] [night] [people] [who, or all]
All nights: bash scripts/side.sh four "1 2 3 4 6 7 8 9 10 11 12 20" 30
  careful  waits for red prints and dolls, looks over the shoulder every few seconds
  hasty    never waits and never looks back, dodges a doll that is close in front
  waits    like careful, but stops for 5 to 18 s every now and then, for the first two minutes
  behind   walks with the eyes on what comes from behind, hears only steps from the front
For every trip: out of all runs | dolls in the house, of them in sight | share of the time with one in sight | runs with a
quiet stretch over 20 s (no doll in sight or within 12 studs, no pickup) | runs that see a doll go past
a hole, and two at once. Then what must never happen: stuck, shut in. ]]
local process = require("@lune/process")
local Config = require("../src/shared/Config")
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local Trips = require("../src/shared/Sim/Trips")
local Run = require("../src/shared/Sim/Run")
local Rng = require("../src/shared/Sim/Rng")
local g = require("./gauge")
local RUNS = tonumber(process.args[1]) or 30
local NIGHT = tonumber(process.args[2]) or 1
local PEOPLE = tonumber(process.args[3]) or 3
local WHO = process.args[4]
if WHO == "rooms" then -- for scripts/rooms.sh
	for _, p in Trips.places(Night.make(NIGHT)) do
		print(p.room)
	end
	process.exit(0)
end
local DT, STEP = 0.05, 0.5
local night = Night.make(NIGHT)
if WHO == "all" then
	WHO = nil
end
if process.args[7] then -- to try other rooms: ... careful x <room of person 2> <room of person 3>
	Trips.pinned[NIGHT] = { tonumber(process.args[6]), tonumber(process.args[7]) }
end

local function plain(ax, az, bx, bz)
	return g.plain(night, ax, az, bx, bz)
end
local lanes = {}
local function laneTo(who)
	local key = if who then `{who.room}:{who.x}:{who.z}` else "first"
	lanes[key] = lanes[key] or Bots.lane(if who then Trips.view(night, who) else night)
	if not lanes[key].gate then
		lanes[key].lever = nil -- nothing to pull it for: this person sits before the gate
	end
	return lanes[key]
end

local all = {}
local function trip(how, n)
	all[how] = all[how] or {}
	local c = all[how][n]
	if not c then
		c = {
			started = 0,
			out = 0,
			ticks = 0,
			house = 0,
			seen = 0,
			any = 0,
			over = 0,
			secs = 0,
			quiet = {},
			edge = 0,
			pair = 0,
		}
		all[how][n] = c
	end
	return c
end

local function play(how, seed)
	local rng = Rng.new(seed * 7919 + NIGHT * 31)
	local run = Run.new(night)
	Run.join(run, 1, 0)
	local lane = laneTo(nil)
	local s, off, dir, x, z = -8, 0, 1, night.start.x, -8
	local side = (rng:next() - 0.5) * 3 -- where on the way this one likes to walk
	local gaze = 0
	local stopTill, nextStop = 0, 6 + rng:next() * 14
	local glance = 3 + rng:next() * 2
	local decide, pulled = nil, false
	local known = {} -- doll -> until when, with its prints or only its direction
	local plan, think = nil, 0
	local stood, stoodMost, moved = 0, 0, 0
	local hush, hushFrom = 0, 0
	local edge, pair = false, false -- seen on this trip: a doll beside a hole, two of them
	local cracks, noCrack, again, crashes, since = {}, 0, 0, 0, 0
	local pace = 0.93 + rng:next() * 0.07
	local t = 0
	local function idx(at)
		return math.clamp(math.floor(at / STEP) + 1, 1, lane.n)
	end
	local c = trip(how, 1)
	c.started += 1
	local result, why = "time", nil
	local function endTrip()
		table.insert(c.quiet, hush)
		c.over += if hush > 20 then 1 else 0
		hush, hushFrom = 0, t
		c.edge += if edge then 1 else 0
		c.pair += if pair then 1 else 0
		edge, pair = false, false
	end
	while t < 260 * PEOPLE do
		t += DT
		if run.state == "choose" then
			Run.tick(run, t)
			for _, e in Run.take(run) do
				if e.topic == "crack" then
					cracks[e.data.k .. ":" .. e.data.other] = t
				end
			end
			if run.asked and not decide then
				decide = t + 0.5 + rng:next() * 5
			end
			if decide and t > decide then
				decide = nil
				c.out += 1
				endTrip()
				if #run.saved >= PEOPLE then
					result = "out"
					break
				end
				Run.choose(run, 1, true, t)
				lane = laneTo(run.who)
				s, off, dir, x, z, pulled, plan, known = -8, 0, 1, night.start.x, -8, false, nil, {}
				c = trip(how, run.trip)
				c.started += 1
				hush, hushFrom, stood, since = 0, t, 0, t
			end
			continue
		end
		local line = Run.line(run, 1)
		if run.person.by == 1 then
			dir = -1
		end
		local i = idx(s)
		local fx, fz = -lane.nz[i], lane.nx[i] -- the way in, along the yarn
		fx, fz = lane.nz[i] * dir, -lane.nx[i] * dir
		do -- ahead along the lane, not along its normal: true round corners
			local j = idx(s + 6 * dir)
			local ax, az = lane.x[j] - x, lane.z[j] - z
			local l = math.sqrt(ax * ax + az * az)
			if l > 1 then
				fx, fz = ax / l, az / l
			end
		end
		glance -= DT
		local back = how == "behind" or (how ~= "hasty" and glance < 0)
		if glance < -0.7 then
			glance = 3 + rng:next() * 2
		end
		if s < 6 and dir == 1 then
			back = false
		end
		local gx, gz = if back then -fx else fx, if back then -fz else fz
		local function sees(px, pz, far)
			local dx, dz = px - x, pz - z
			local d = math.sqrt(dx * dx + dz * dz)
			return d < far and (d < 1 or (dx * gx + dz * gz) / d > 0.64) and plain(x, z, px, pz)
		end
		-- what this one knows, ten times a second
		if line and t >= think then
			think = t + 0.1
			local seen, inside = 0, 0
			local at = {}
			local lists = {}
			for k = 1, line.entered + 1 do
				local d = line.dolls[k]
				if d and d.state ~= "in" then
					known[k] = nil
					continue
				end
				local rel = t - line.began - k * Config.Delay
				if not d and rel < -Config.DoorKnock then
					continue
				end
				local cur = if d then d.cursor else 1
				local px, pz = Run.at(line.path, rel, cur)
				if d and pz > 0 then
					inside += 1
				end
				local near = (px - x) ^ 2 + (pz - z) ^ 2
				local eye = d and pz > 0 and sees(px, pz, 60)
				if eye then
					seen += 1
					for h, hole in run.holes or {} do
						if near < 45 ^ 2 and (px - hole.x) ^ 2 + (pz - hole.z) ^ 2 < 30 then
							pair = pair or at[h] ~= nil
							edge, at[h] = true, true
						end
					end
				end
				if (eye or near < 144) and d then
					hushFrom = t
				end
				local prints = eye
				if how ~= "hasty" and not eye then
					for q = 0.5, 3, 0.5 do
						local qx, qz = Run.at(line.path, rel + q, cur)
						if qz > 0 and sees(qx, qz, 40) then
							prints = true
							break
						end
					end
				end
				if how == "hasty" then
					if eye and near < 16 ^ 2 then
						known[k] = { t + 0.3, false }
					end
				elseif prints then
					known[k] = { t + 1.2, true }
				elseif near < 144 or (s < 14 and pz < 1 and rel < 1) then
					known[k] = { t + 0.3, known[k] and known[k][2] or false }
				end
				local kn = known[k]
				if kn and kn[1] > t then
					local vx, vz = Run.at(line.path, rel - 0.2, cur)
					vx, vz = (px - vx) / 0.2, (pz - vz) / 0.2
					local l = {}
					for q = 0, 13 do
						if kn[2] or not d then
							local qx, qz = Run.at(line.path, rel + q * 0.2, cur)
							table.insert(l, { qx, qz })
						else
							local far = math.min(q * 0.2, 1.4)
							table.insert(l, { px + vx * far, pz + vz * far })
						end
					end
					table.insert(lists, l)
				end
			end
			if run.state == "run" and z > 0 then
				c.ticks += 1
				c.house += inside
				c.seen += seen
				c.any += if seen > 0 then 1 else 0
			end
			hush = math.max(hush, t - hushFrom)
			plan = nil
			if #lists > 0 then
				local v = if dir == -1 then Config.Carry * pace else Config.Walk * pace
				local best = -math.huge
				for move = 1, -1, -1 do
					if move < 1 and how == "hasty" and move ~= 1 then
						continue
					end
					for o = -7, 7 do
						if o < -lane.left[i] - 0.9 or o > lane.right[i] + 0.9 then
							continue
						end
						local least = 9
						for q = 0, 13 do
							local ahead = q * 0.2
							local j = idx(s + v * ahead * dir * move)
							local f = off + math.clamp(o - off, -8 * ahead, 8 * ahead)
							f = math.clamp(f, -lane.left[j], lane.right[j])
							local mx, mz = lane.x[j] + lane.nx[j] * f, lane.z[j] + lane.nz[j] * f
							for _, l in lists do
								local dd = (l[q + 1][1] - mx) ^ 2 + (l[q + 1][2] - mz) ^ 2
								if dd < least * least then
									least = math.sqrt(dd)
								end
							end
						end
						-- after two minutes in the same house even the careful ones squeeze past
						local worth = math.min(least, if t - since > 120 then 2.7 else 4) * 3
							- math.abs(o - off) * 0.12
							- (if move == 1 then 0 elseif move == 0 then 2.2 else 4.5)
						if worth > best then
							best = worth
							plan = { move, o, least }
						end
					end
				end
			end
		end
		-- the feet
		local go = 1
		if dir == 1 and s >= lane.length - 1 then
			go = 0
		end
		if how == "waits" and t - since < 120 and t > nextStop and line and not lane.narrow[i] then
			stopTill = t + 5 + rng:next() * 13
			nextStop = stopTill + 8 + rng:next() * 14
		end
		if t < stopTill then
			go = 0
		end
		if lane.lever and line and not pulled and s > lane.lever then
			pulled = Run.use(run, 1, "lever", t)
		end
		local want = math.clamp(side, -lane.left[i], lane.right[i])
		if how == "hasty" then
			want = math.clamp(side * 0.5, -lane.left[i], lane.right[i])
		end
		local shut = false
		if lane.gate and not Run.gateOpen(run, t) then
			local a = (lane.gate - s) * dir
			if a > 0 and a < 3.5 then
				go, shut = 0, true
			end
		end
		if dir == -1 and s < (if how == "hasty" then 3 else 8) and s > 0 and not Run.front(run, t) then
			go, shut = 0, true
		end
		if shut and how ~= "hasty" then
			want = if lane.right[i] > lane.left[i] then math.min(lane.right[i], 5) else -math.min(lane.left[i], 5)
		end
		-- in front of a narrow piece they look first: is anything known that comes through it?
		if plan and plan[3] < 9 then
			want = plan[2]
			if plan[1] < 1 then
				go = plan[1]
			end
		end
		if dir == 1 and s > lane.length - 9 and not (plan and plan[3] < 4) then
			want = 0
		end
		local lv = night.lever
		if
			lv
			and lane.lever
			and not pulled
			and dir == 1
			and math.abs(s - lane.lever) < 10
			and not (plan and plan[3] < 3)
		then
			local o = (lv.x - lane.x[i]) * lane.nx[i] + (lv.z - lane.z[i]) * lane.nz[i]
			want = math.clamp(o, -lane.left[i], lane.right[i])
		end
		if lane.lever and not pulled and dir == 1 and line and s > lane.lever + 6 then
			go = -1 -- missed it
		end
		local v = (if dir == -1 then Config.Carry else Config.Walk) * pace
		s = math.clamp(s + v * DT * dir * go, -9, lane.length)
		i = idx(s)
		off += math.clamp(want - off, -9 * DT, 9 * DT)
		off = math.clamp(off, -lane.left[i], lane.right[i])
		if s < 0 then
			off = 0
			x, z = night.start.x, s
		else
			local tx, tz = lane.x[i] + lane.nx[i] * off, math.max(lane.z[i] + lane.nz[i] * off, -1)
			local far = math.sqrt((tx - x) ^ 2 + (tz - z) ^ 2)
			if far > 14 * DT then
				if far > 3 then
					s -= v * DT * dir * go
				end
				tx, tz = x + (tx - x) / far * 14 * DT, z + (tz - z) / far * 14 * DT
			end
			stood = if math.abs(tx - x) + math.abs(tz - z) > 0.05 then 0 else stood + DT
			x, z = tx, tz
			if t > stopTill then
				stoodMost = math.max(stoodMost, stood)
			else
				stood = 0
			end
		end
		if dir == -1 and s <= 0.5 and Run.front(run, t) then
			x, z = night.start.x, -0.6
		end
		Run.step(run, 1, x, z, math.atan2(-fx, -fz), t)
		Run.tick(run, t)
		local owner = Run.touching(run, 1, t)
		for _, e in Run.take(run) do
			if e.topic == "pick" or e.topic == "lever" or e.topic == "close" or e.topic == "trap" then
				hushFrom = t
			elseif e.topic == "crack" then
				cracks[e.data.k .. ":" .. e.data.other] = t
			elseif e.topic == "broken" and e.data.other then
				crashes += 1
				if process.args[5] == "bare" and not cracks[e.data.k .. ":" .. e.data.other] then
					local l = Run.line(run, 1)
					print(
						"bare",
						how,
						seed,
						"trip",
						run.trip,
						string.format(
							"%.1f s into it, dolls %d %d of %d, at %.1f,%.1f, clock %.2f, hole %s",
							t - since,
							e.data.k,
							e.data.other,
							l.entered,
							e.data.x,
							e.data.z,
							(t - l.began) % 15,
							tostring(e.data.hole ~= nil)
						)
					)
				end
				if not cracks[e.data.k .. ":" .. e.data.other] then
					noCrack += 1
				end
				if not e.data.hole then
					again += 1
				end
			end
		end
		if owner then
			result = "caught"
			why = string.format("%s trip %d at %.0f,%.0f %s", how, run.trip, x, z, if dir == 1 then "in" else "back")
			break
		end
	end
	if result ~= "out" then
		endTrip()
	end
	return result, why, stoodMost, noCrack, again, run, x, z, crashes, t - since
end

for _, how in { "careful", "hasty", "waits", "behind" } do
	if WHO and WHO ~= how then
		continue
	end
	local time, most, bare, again, crashes, where = 0, 0, 0, 0, 0, {}
	local spots = {}
	for i = 1, RUNS do
		local r, why, stood, noCrack, ag, run, x, z, cr, last = play(how, i + 40)
		crashes += cr
		most = math.max(most, stood)
		bare += noCrack
		again += ag
		if r == "time" then
			time += 1
			table.insert(where, string.format("trip %d for %.0f s, %.0f,%.0f", run.trip, last, x, z))
		elseif why then
			table.insert(spots, why)
		end
	end
	local text = string.format("night %2d %-7s", NIGHT, how)
	for n, c in all[how] do
		text ..= string.format(
			" | %d: %3.0f%% dolls %.1f seen %.2f any %2.0f%% quiet %3.0f%% hole %2.0f/%.0f%%",
			n,
			c.out / RUNS * 100,
			c.house / math.max(c.ticks, 1),
			c.seen / math.max(c.ticks, 1),
			c.any / math.max(c.ticks, 1) * 100,
			c.over / math.max(1, #c.quiet) * 100,
			c.edge / math.max(1, #c.quiet) * 100,
			c.pair / math.max(1, #c.quiet) * 100
		)
	end
	print(
		text
			.. string.format(
				" | stuck %d%s, longest stop %.0f s, crashes %d, without crack %d, broke at a hole %.1f",
				time,
				if time > 0 then " (" .. table.concat(where, "; ") .. ")" else "",
				most,
				crashes,
				bare,
				again / RUNS
			)
	)
	if process.args[5] then
		print("   " .. table.concat(spots, "; "))
	end
end
