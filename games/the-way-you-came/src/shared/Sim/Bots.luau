--!strict
--!optimize 2
--!native
--[[ Players for the tests. They walk the yarn in and back out and play against the real Run.

Bots.play(night, how, seed, lane?, people?, blind?) -> Outcome
  people: how many to get out before they stop (1). They say "One more" every time until then
  how: "right"   keeps to the right and never looks
       "bold"    like "wait" on the first trip, like "right" from trip `blind` (2) on
       "wait"    looks ahead (lit prints: 3 s) and waits beside the way until the narrow piece is free
       "clumsy"  like "wait", but reacts late, wobbles and dawdles
       "slow"    like "wait" at 8.5 studs a second, with stops
Outcome: { out, saved, caught, seconds, waited, gateWait, doorWait, close, crashes, meets, events, gap, run }
  waited = seconds spent waiting for a doll; gap = longest time without a doll near, a pickup, a knock or a gate
Bots.lane(night) -> Lane                        the yarn as a line of points with the free width on both sides
]]
local Config = require("../Config")
local Contract = require("../Contract")
local Night = require("./Night")
local Rng = require("./Rng")
local Rooms = require("./Rooms")
local Run = require("./Run")
local Trips = require("./Trips")

local Bots = {}
local STEP = 0.5
Bots.watch = nil :: { string }? -- scripts/dbg3.luau: a line for every tick

export type Lane = {
	n: number,
	x: { number },
	z: { number },
	nx: { number }, -- to the right when walking in
	nz: { number },
	right: { number }, -- how far a body's middle may stand off to that side
	left: { number },
	narrow: { boolean },
	gate: number?,
	lever: number?,
	length: number,
}
export type Outcome = {
	out: boolean,
	saved: number, -- people
	caught: { s: number, z: number, x: number, k: number }?,
	seconds: number,
	waited: number,
	gateWait: number,
	doorWait: number,
	close: number,
	crashes: number,
	gap: number,
	first: number, -- when the first doll came in
	events: { Run.Event },
	run: Run.Run,
}

function Bots.lane(night: Contract.Night): Lane
	local way = Night.way(night)
	local n = math.floor(way.length / STEP) + 1
	local lane: Lane = {
		n = n,
		x = {},
		z = {},
		nx = {},
		nz = {},
		right = {},
		left = {},
		narrow = {},
		gate = way.gate,
		lever = way.lever,
		length = way.length,
	}
	-- everything solid, as boxes
	local boxes: { { number } } = {}
	for _, b in night.blocks do
		table.insert(boxes, { b.x - b.w / 2, b.z - b.d / 2, b.x + b.w / 2, b.z + b.d / 2 })
	end
	for _, r in night.rooms do
		for _, it in r.items do
			local size = Rooms.items[it.what]
			local w, d = size.w, size.d
			if it.face % 2 == 1 then
				w, d = d, w
			end
			table.insert(boxes, { it.x - w / 2, it.z - d / 2, it.x + w / 2, it.z + d / 2 })
		end
	end
	local function free(x: number, z: number): boolean
		if z < 0 then
			return math.abs(x - night.start.x) < 3.5
		end
		local inside = false
		for _, r in night.rooms do
			if
				not r.closed
				and x > r.x * 10 + 0.4
				and x < (r.x + r.w) * 10 - 0.4
				and z > r.z * 10 + 0.4
				and z < (r.z + r.d) * 10 - 0.4
			then
				inside = true
				break
			end
		end
		if not inside then
			for _, d in night.doors do
				local across = math.abs((x - d.x) * d.nx + (z - d.z) * d.nz)
				local side = math.abs((x - d.x) * d.nz) + math.abs((z - d.z) * d.nx)
				if across < 0.8 and side < (if d.style == "open" then 4.5 else 3) then
					inside = true
				end
			end
			if z < 1 and math.abs(x - night.start.x) < 3.5 then
				inside = true
			end
		end
		if not inside then
			return false
		end
		for _, b in boxes do
			if x > b[1] and x < b[3] and z > b[2] and z < b[4] then
				return false
			end
		end
		return true
	end
	for i = 1, n do
		local x, z, dx, dz = Night.along(way, (i - 1) * STEP)
		lane.x[i], lane.z[i] = x, z
		lane.nx[i], lane.nz[i] = -dz, dx
	end
	-- round the corners a little, so that a step to the side does not jump
	local sx, sz = table.clone(lane.nx), table.clone(lane.nz)
	for i = 1, n do
		local ax, az = 0, 0
		for j = math.max(1, i - 5), math.min(n, i + 5) do
			ax += sx[j]
			az += sz[j]
		end
		local l = math.max(math.sqrt(ax * ax + az * az), 1e-6)
		lane.nx[i], lane.nz[i] = ax / l, az / l
	end
	for i = 1, n do
		for side = -1, 1, 2 do
			local w = 0
			while
				w < 9 and free(lane.x[i] + lane.nx[i] * side * (w + 0.25), lane.z[i] + lane.nz[i] * side * (w + 0.25))
			do
				w += 0.25
			end
			w = math.max(0, w - 1)
			if side == 1 then
				lane.right[i] = w
			else
				lane.left[i] = w
			end
		end
		local s = (i - 1) * STEP
		lane.narrow[i] = false
		for _, q in way.narrow do
			if s >= q[1] - 0.5 and s <= q[2] + 0.5 then
				lane.narrow[i] = true
			end
		end
	end
	return lane
end

type Body = { s: number, off: number, x: number, z: number, yaw: number }

-- The ways of the later trips are the same for everybody: made once.
local later: { [Contract.Night]: { [string]: Lane } } = setmetatable({}, { __mode = "k" }) :: any
local function laneTo(night: Contract.Night, who: Contract.Person): Lane
	local have = later[night] or {}
	later[night] = have
	local key = `{who.room}:{who.x}:{who.z}`
	local lane = have[key] or Bots.lane(Trips.view(night, who))
	have[key] = lane
	return lane
end

function Bots.play(
	night: Contract.Night,
	how: string,
	seed: number,
	lane_: Lane?,
	people: number?,
	blind: number?
): Outcome
	local rng = Rng.new(seed * 977 + 13)
	local lane = lane_ or Bots.lane(night)
	local want_ = people or 1
	local DT = 0.05
	local run = Run.new(night)
	local looks = how ~= "right"
	local bold = how == "bold"
	local pace = if how == "slow"
		then 0.71
		elseif how == "clumsy" then 0.9 + rng:next() * 0.1
		else 0.96 + rng:next() * 0.04
	local dwell = if how == "slow"
		then 1 + rng:next() * 3
		elseif how == "clumsy" then 0.5 + rng:next() * 3
		else 0.3 + rng:next() * 2.4
	local react = if how == "clumsy" then 0.5 elseif how == "slow" then 0.4 else 0.2
	local out: Outcome = {
		out = false,
		saved = 0,
		caught = nil,
		seconds = 0,
		waited = 0,
		gateWait = 0,
		doorWait = 0,
		close = 0,
		crashes = 0,
		gap = 0,
		first = 0,
		events = {},
		run = run,
	}
	Run.join(run, 1, 0)
	local t = 0
	local me: Body = { s = -8, off = 0, x = night.start.x, z = -8, yaw = math.pi }
	local dir = 1
	local pulled = false
	local stopTill, nextStop = 0, 4 + rng:next() * 6
	local blockedSince: number? = nil
	local think = 0
	local plan: { number }? = nil -- 1 go on, 0 stand, -1 back; how far to the side; how near a doll comes
	local lastThing = 0
	local arrived: number? = nil

	local function idx(s: number): number
		return math.clamp(math.floor(s / STEP) + 1, 1, lane.n)
	end
	-- which doll will walk through studs a..b of the way within `within` seconds, seen by its lit prints
	local function coming(a: number, b: number, within: number): number?
		local line = Run.line(run, 1)
		if not line then
			return nil
		end
		local ax, az, bx, bz = lane.x[idx(a)], lane.z[idx(a)], lane.x[idx(b)], lane.z[idx(b)]
		local mx, mz = lane.x[idx((a + b) / 2)], lane.z[idx((a + b) / 2)]
		for k = 1, line.entered + 1 do
			-- the next one too: you hear it knock
			local doll = line.dolls[k]
			if not doll or doll.state == "in" then
				for ahead = 0, within, 0.25 do
					local x, z =
						Run.at(line.samples, t + ahead - line.began - k * Config.Delay, if doll then doll.cursor else 1)
					if
						(x - mx) ^ 2 + (z - mz) ^ 2 < 90
						or (x - ax) ^ 2 + (z - az) ^ 2 < 9
						or (x - bx) ^ 2 + (z - bz) ^ 2 < 9
					then
						return k
					end
				end
			end
		end
		return nil
	end

	-- on later trips dolls come from both sides: is this piece free while I walk through it? The prints show 3 s
	local function free(from: number, dir_: number, v: number): boolean
		local line = Run.line(run, 1)
		if not line then
			return true
		end
		for k = 1, line.entered + 1 do
			local doll = line.dolls[k]
			if not doll or doll.state == "in" then
				for ahead = 0, 3, 0.15 do
					local j = idx(from + v * ahead * dir_)
					local x, z =
						Run.at(line.samples, t + ahead - line.began - k * Config.Delay, if doll then doll.cursor else 1)
					if (x - lane.x[j]) ^ 2 + (z - lane.z[j]) ^ 2 < 3.2 ^ 2 then
						return false
					end
					if ahead > 0.3 and not lane.narrow[j] and not lane.narrow[idx(from + v * (ahead - 0.3) * dir_)] then
						if math.abs(v * ahead) > 12 then
							break
						end
					end
				end
			end
		end
		return true
	end

	local limit = 400 * want_
	local decide: number? = nil -- on the porch: when they have made up their mind
	while t < limit do
		t += DT
		if run.state == "choose" then
			Run.tick(run, t)
			for _, e in Run.take(run) do
				table.insert(out.events, e)
			end
			if run.asked and not decide then
				decide = t + 0.4 + rng:next() * 6.6
			end
			if decide and t >= decide then
				decide = nil
				if #run.saved >= want_ then
					out.out = true
					break
				end
				Run.choose(run, 1, true, t)
				lane = laneTo(night, run.who)
				me = { s = -8, off = 0, x = night.start.x, z = -8, yaw = math.pi }
				dir, pulled, arrived, plan, blockedSince = 1, false, nil, nil, nil
				lastThing = t
				looks = looks and not (bold and run.trip >= (blind or 2))
			end
			continue
		end
		local line = Run.line(run, 1)
		local carrying = run.person.by == 1
		if carrying and dir == 1 then
			if not arrived then
				arrived = t
			end
			if t - (arrived :: number) >= dwell then
				dir = -1
			end
		end
		local v = (if carrying then Config.Carry else Config.Walk) * pace
		local go = me.s < lane.length - 1.5 or dir == -1
		if how == "slow" or how == "clumsy" then
			if t > nextStop then
				stopTill = t + (if how == "slow" then 0.8 else 0.4) + rng:next()
				nextStop = t + 6 + rng:next() * 6
			end
		end
		local i = idx(me.s)
		local hide = 0
		if t < stopTill and not lane.narrow[i] then
			go = false
		end
		-- the lever is on the way
		if lane.lever and lane.gate and not pulled and me.s > (lane.lever :: number) and line then
			pulled = Run.use(run, 1, "lever", t)
		end
		-- the second lock: at the moment the double turns the first one again
		local lock = night.lock
		if lock and dir == 1 and run.leverAt and t - run.leverAt < 1.5 and not Run.gateOpen(run, t) then
			local p = Run.player(run, 1)
			if p and (p.x - lock.x) ^ 2 + (p.z - lock.z) ^ 2 < 14 ^ 2 then
				-- whoever waits here waits beside the lock, not in the middle of the gate
				local x, z = p.x, p.z
				p.x, p.z = lock.x, lock.z
				Run.use(run, 1, "lock", t)
				p.x, p.z = x, z
			end
		end
		-- a shut gate
		local g = lane.gate
		if g and not Run.gateOpen(run, t) then
			local ahead = ((g :: number) - me.s) * dir
			if ahead > 0 and ahead < 3.5 then
				go = false
				out.gateWait += DT
				if looks then
					hide = 1
				end
			end
		end
		-- the front door
		if dir == -1 and me.s < 9 and not Run.front(run, t) then
			go = false
			out.doorWait += DT
			hide = 1
		end
		if looks and line and dir ~= 0 then
			-- in front of a narrow piece: is somebody in it, or about to be?
			local a: number? = nil
			for ahead = 0, 9 do
				local j = i + ahead * dir
				if j >= 1 and j <= lane.n and lane.narrow[j] and not lane.narrow[i] then
					a = (j - 1) * STEP
					break
				end
			end
			if a then
				local s0 = a :: number
				local e = s0
				while e > 0 and e < lane.length and lane.narrow[idx(e)] do
					e += dir * STEP
				end
				local shut = if run.trip == 1 then dir == -1 and coming(s0, e, 3) ~= nil else not free(me.s, dir, v)
				if shut then
					if not blockedSince then
						blockedSince = t
					end
				elseif blockedSince and t - (blockedSince :: number) > react then
					blockedSince = nil
				end
				if blockedSince then
					go = false
					hide = 1
					out.waited += DT
				end
			else
				blockedSince = nil
			end
			-- dolls close by: every tenth of a second think 2.6 s ahead, as far as the lit prints show
			if t >= think then
				think = t + 0.1
				plan = nil
				local paths: { { number } } = {}
				for k, doll in line.dolls do
					if doll.state == "in" and (doll.x - me.x) ^ 2 + (doll.z - me.z) ^ 2 < 60 ^ 2 then
						local list = {}
						for q = 0, 13 do
							local x, z, yaw =
								Run.at(line.samples, t + q * 0.2 - line.began - k * Config.Delay, doll.cursor)
							table.insert(list, x)
							table.insert(list, z)
							table.insert(list, yaw)
						end
						table.insert(paths, list)
					end
				end
				-- after the knock everybody knows who stands behind the front door. Only on later trips: the houses of
				-- the nights were picked with players who find out when it opens
				local soon = line.began + (line.entered + 1) * Config.Delay - t
				if run.trip > 1 and dir == -1 and me.s < 16 and soon < Config.DoorKnock then
					local list = {}
					for q = 0, 13 do
						local x, z, yaw = Run.at(line.samples, q * 0.2 - soon, 1)
						table.insert(list, x)
						table.insert(list, z)
						table.insert(list, yaw)
					end
					table.insert(paths, list)
				end
				if #paths > 0 then
					local value = -math.huge
					for _, move in { 1, 0, -1 } do
						if move == 1 and not go then
							continue
						end
						for o = -7, 7 do
							if o < -lane.left[i] - 0.9 or o > lane.right[i] + 0.9 then
								continue
							end
							local least = 9
							for q = 0, 13 do
								local ahead = q * 0.2
								local js = idx(me.s + v * ahead * dir * move)
								local off = me.off + math.clamp(o - me.off, -8 * ahead, 8 * ahead)
								off = math.clamp(off, -lane.left[js], lane.right[js])
								local x, z = lane.x[js] + lane.nx[js] * off, lane.z[js] + lane.nz[js] * off
								for _, l in paths do
									local dx, dz = x - l[q * 3 + 1], z - l[q * 3 + 2]
									local d2 = dx * dx + dz * dz
									if d2 < least * least then
										least = math.sqrt(d2)
									end
								end
							end
							local worth = math.min(least, 4) * 3
								- math.abs(o - me.off) * 0.1
								- (if move == 1 then 0 elseif move == 0 then 2 else 5)
								- (if hide == 1 and math.abs(o) < 3 then 1 else 0)
							if worth > value then
								value = worth
								plan = { move, o, least }
							end
						end
					end
				end
			end
		end
		if plan and plan[3] < 9 then
			if plan[1] <= 0 then
				go = false
				if plan[1] < 0 and not lane.narrow[idx(me.s - 4 * dir)] then
					me.s -= v * DT * dir
				end
			end
		end
		if go then
			me.s = math.clamp(me.s + v * DT * dir, -9, lane.length)
		end
		-- off to the right, as far as there is room; the far side when hiding
		local j = idx(me.s)
		local r = if dir == 1 then lane.right[j] else -lane.left[j]
		local want = if math.abs(r) > 3 then math.sign(r) * 3 else r
		if plan and plan[3] < 9 then
			want = plan[2]
		elseif looks and hide == 1 then
			want = if lane.right[j] > lane.left[j] then math.min(lane.right[j], 5) else -math.min(lane.left[j], 5)
		end
		if how == "clumsy" then
			want += math.sin(t * 1.3 + seed) * 0.6
		end
		if dir == 1 and me.s > lane.length - 10 and (run.trip == 1 or not looks or not plan or plan[3] > 4) then
			want = 0 -- to the person
		end
		local lever = night.lever
		if
			lever
			and lane.lever
			and lane.gate
			and not pulled
			and dir == 1
			and math.abs(me.s - (lane.lever :: number)) < 12
		then
			local side = (lever.x - lane.x[j]) * lane.nx[j] + (lever.z - lane.z[j]) * lane.nz[j]
			want = if side > 0 then math.min(side, lane.right[j]) else math.max(side, -lane.left[j])
		end
		local step = math.clamp(want - me.off, -9 * DT, 9 * DT)
		me.off += step
		-- never through furniture
		me.off = math.clamp(me.off, -lane.left[j], lane.right[j])
		if me.s < 0 then
			me.x, me.z = night.start.x, me.s
			me.off = 0
		else
			-- round a corner a step to the side can be a long one: never faster than legs
			local tx, tz = lane.x[j] + lane.nx[j] * me.off, math.max(lane.z[j] + lane.nz[j] * me.off, -1)
			local far = math.sqrt((tx - me.x) ^ 2 + (tz - me.z) ^ 2)
			local most = 14 * DT
			if far > most then
				if far > 3 and go then
					me.s -= v * DT * dir -- wait for the body
				end
				tx, tz = me.x + (tx - me.x) / far * most, me.z + (tz - me.z) / far * most
			end
			me.x, me.z = tx, tz
		end
		if dir == -1 and me.s <= 0.5 and Run.front(run, t) then
			me.z = -0.6
			me.x = night.start.x
		end
		me.yaw = math.atan2(-lane.nz[j] * dir, lane.nx[j] * dir)
		Run.step(run, 1, me.x, me.z, me.yaw, t)
		Run.tick(run, t)
		local owner, k = Run.touching(run, 1, t)
		local watch = Bots.watch
		if watch then
			local text = string.format(
				"%.2f s %.1f off %.1f want %.1f at %.1f,%.1f go %s hide %d",
				t,
				me.s,
				me.off,
				want,
				me.x,
				me.z,
				tostring(go),
				hide
			)
			if plan then
				text ..= string.format(" plan %d %d %.1f", plan[1], plan[2], plan[3])
			end
			if line then
				for q, doll in line.dolls do
					if doll.state == "in" and (doll.x - me.x) ^ 2 + (doll.z - me.z) ^ 2 < 900 then
						text ..= string.format(" | %d %.1f,%.1f", q, doll.x, doll.z)
					end
				end
			end
			table.insert(watch, text)
		end
		local events = Run.take(run)
		for _, e in events do
			table.insert(out.events, e)
			if e.topic == "close" then
				out.close += 1
			elseif e.topic == "broken" and e.data.by == "crash" then
				out.crashes += 1
			end
			lastThing = t
		end
		local began = run.began
		if began then
			local since = t - began
			if since >= Config.Delay - Config.DoorKnock and (since + Config.DoorKnock) % Config.Delay < DT then
				lastThing = t -- a knock
			end
			if out.first == 0 and line and line.entered > 0 then
				out.first = since
			end
			if out.first > 0 and line then
				for _, doll in line.dolls do
					if doll.state == "in" and (doll.x - me.x) ^ 2 + (doll.z - me.z) ^ 2 < 144 then
						lastThing = t
					end
				end
			end
			out.gap = math.max(out.gap, t - math.max(lastThing, began))
		end
		if run.state == "out" then
			out.out = true
			break
		end
		if owner and k then
			out.caught = { s = me.s, x = me.x, z = me.z, k = k }
			break
		end
	end
	out.seconds = t - (run.began or 0)
	out.saved = #run.saved
	return out
end

return Bots
