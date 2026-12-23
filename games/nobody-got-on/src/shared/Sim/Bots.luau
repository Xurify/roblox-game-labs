--!strict
--[[ Simulated players for Ride. They walk, look, forget and get tired like people, roughly.
  careful   watches the mirror, looks after everybody, puts one off when two signs agree
  blind     drives, never looks after anybody, never uses the mirror
  guess     drives a bit, looks after some, and pulls the cord on a feeling
Bots.night(setup, { style, players, stops }) -> result ]]
local BusPlan = { ROW_Z = { -9, -2.5, 4, 10.5, 17 }, WHEEL = -17.5, TEA = 22, LAMP = -12.6 }
local Ride = require("./Ride")
local Rng = require("./Rng")

local Bots = {}
Bots.WALK = 13 -- studs a second
Bots.REACH = 5
Bots.MISS = 0.1 -- a careful player overlooks a sign this often each time they look
Bots.SEAT = 0.5 -- chance to notice that somebody sits somewhere else

Bots.ATTENTION = 0.3 -- part of the time somebody with nothing to do watches the seats, when friends are there

export type Style = "careful" | "blind" | "guess"
type Body = {
	z: number,
	face: number, -- 1 looks to the back, -1 to the front
	item: Ride.Item?,
	goal: string, -- "wheel", "fetch", "give", "check", "off", "idle"
	who: number?,
	busy: number,
	mirror: boolean,
	up: boolean,
	glance: number,
	want: Ride.Item?,
}
type Mind = { given: number, slow: number, honest: boolean, proof: number, looked: number, row: number, sure: boolean }

export type Result = {
	home: number,
	earned: number,
	won: boolean,
	right: number,
	wrong: number,
	seconds: number,
	stops: number,
	idle: number, -- longest stretch in which nothing new happened and nobody asked for anything
	cares: number,
	expired: number,
	mood: number,
	bumps: number,
	met: number, -- wrong ones that came
	fair: boolean,
}

function Bots.night(setup: Ride.Setup, how: { style: Style, players: number, stops: number, seed: number }): Result
	local night = Ride.new(setup)
	local rng = Rng.new(how.seed)
	local DT = 0.1
	local minds: { [number]: Mind } = {}
	local bodies: { Body } = {}
	for _ = 1, how.players do
		table.insert(bodies, {
			z = -14,
			face = -1,
			item = nil,
			goal = "idle",
			who = nil,
			busy = 0,
			mirror = false,
			up = false,
			glance = 0,
			want = nil,
		})
	end
	local result: Result = {
		home = 0,
		earned = 0,
		won = false,
		right = 0,
		wrong = 0,
		seconds = 0,
		stops = 0,
		idle = 0,
		cares = 0,
		expired = 0,
		mood = 0,
		bumps = 0,
		met = 0,
		fair = true,
	}
	local quiet = 0
	local suspect: number? = nil
	local nextGuess = 25 + rng:next() * 40

	local function seen(row: number, _side: string): boolean
		if how.style == "blind" then
			return false
		end
		local z = BusPlan.ROW_Z[row]
		for _, b in bodies do
			if b.mirror then
				return true
			elseif b.face > 0 and z > b.z + 2 then
				return true
			elseif b.face < 0 and z < b.z - 2 then
				return true
			end
		end
		return false
	end

	local function count(right: boolean)
		if right then
			result.right += 1
		else
			result.wrong += 1
		end
	end

	local function go(b: Body, z: number): boolean
		local d = z - b.z
		if math.abs(d) < 1.5 then
			return true
		end
		b.face = if d > 0 then 1 else -1
		b.z += math.clamp(d, -Bots.WALK * DT, Bots.WALK * DT)
		return false
	end

	local function look(b: Body)
		-- how the ones near you look: is the cup still full?
		for _, r in night.riders do
			local m = minds[r.id]
			if not m then
				m = { given = -1, slow = 0, honest = true, proof = 0, looked = -9, row = r.row, sure = false }
				minds[r.id] = m
			end
			local d = BusPlan.ROW_Z[r.row] - b.z
			local visible = (d * b.face > -1 and math.abs(d) < 15) and not b.mirror
			if visible and night.t - m.looked > 2.5 then
				if m.given >= 0 and r.has and night.t - m.given > m.slow + 1.5 then
					m.looked = night.t
					m.sure = m.honest
					local ghost = m.honest and m.slow > 3 and rng:chance(0.02) -- sees what is not there
					if ghost or (not m.honest and not rng:chance(Bots.MISS)) then
						m.proof += 1
					end
				end
			end
			if (visible or b.mirror) and m.row ~= r.row then
				if rng:chance(Bots.SEAT) then
					m.proof += 1
				end
				m.row = r.row
			end
		end
	end

	local taken: { [number]: boolean } = {}
	local lastCord = -99
	while night.t < 1500 do
		local phase = night.phase
		if phase == "depot" then
			Ride.go(night)
		elseif phase == "stop" then
			local most = Ride.most(night)
			local n = if rng:chance(if how.style == "careful" then 0.9 else 0.7) then most else math.max(1, most - 1)
			for _ = 1, math.min(n, most) do
				Ride.board(night, { kind = "k" .. rng:int(1, 6), seed = rng:int(1, 9999), version = 1 })
			end
			result.seconds += 38
			Ride.go(night)
			for _, b in bodies do
				b.z, b.item, b.goal, b.busy = -14, nil, "idle", 0
			end
		elseif phase == "home" or phase == "lost" then
			break
		end

		-- who does what
		local driver = bodies[1]
		local alone = how.players == 1
		local steer: number? = nil
		taken = {}
		for _, b in bodies do
			if b.who and (b.goal == "fetch" or b.goal == "give") then
				taken[b.who] = true
			end
		end
		if how.style == "careful" and not suspect then
			for _, r in night.riders do
				local m = minds[r.id]
				if m and m.proof >= 2 then
					suspect = r.id
				end
			end
		end
		if suspect and not Ride.rider(night, suspect) then
			suspect = nil
		end
		for i, b in bodies do
			b.mirror = false
			local drives = i == 1 and (not alone or night.hold < 4.5 or b.goal == "wheel" or phase == "fork")
			if phase == "cord" then
				drives = false
			end
			if b.busy > 0 then
				b.busy -= DT
			elseif suspect and (phase == "road" or phase == "cord") and (alone or i == #bodies) and night.hold > 2 then
				b.goal = "off"
				if phase == "road" then
					if night.t - lastCord > 3 and Ride.cord(night) then
						lastCord = night.t
						b.busy = 1.2
					end
				else
					local r = Ride.rider(night, suspect)
					if r and go(b, BusPlan.ROW_Z[r.row]) then
						local news = Ride.off(night, suspect)
						if news then
							count(news.right)
							suspect = nil
							b.goal = "idle"
							b.busy = 1
						end
					end
				end
			elseif drives then
				b.goal = "wheel"
				if go(b, BusPlan.WHEEL) then
					b.face = -1
					steer = if phase == "fork"
						then (if night.stops < how.stops then 1 else -1)
						else math.clamp(-night.x * 3, -1, 1)
					-- a look in the mirror, then the road again, never quite the same length
					b.glance -= DT
					if b.glance <= 0 then
						b.up = not b.up
						b.glance = if b.up then 0.8 + rng:next() * 1.2 else 0.6 + rng:next() * 2.4
					end
					b.mirror = b.up and how.style ~= "blind"
					local worry = how.style ~= "careful" or not next(night.riders)
					if alone and night.taken > (if worry then 4 else 1.4) and phase ~= "fork" then
						b.goal = "idle"
						b.busy = 0
					end
				end
			elseif how.style ~= "blind" then
				if b.goal == "idle" or b.goal == "wheel" then
					-- the most patient one first
					local best: Ride.Rider? = nil
					local odd: Ride.Rider? = nil
					local first = 1e9
					for _, r in night.riders do
						local m = minds[r.id]
						-- something was wrong there, or there was no time to wait for it: look again
						if m and r.has and not m.sure and not taken[-r.id] then
							local unsure = m.looked < 0 and night.t - m.given > m.slow + 1.5
							if m.proof == 1 or unsure then
								odd = r
							end
						end
						-- those not tested yet come first, then who waits longest
						local rank = r.since + (if m and m.sure then 100 else 0)
						if r.want and not taken[r.id] and rank < first then
							first = rank
							best = r
						end
					end
					if odd and how.style == "careful" then
						taken[-odd.id] = true
						b.goal = "idle"
						local z = BusPlan.ROW_Z[odd.row]
						if math.abs(z - b.z) < 10 then
							b.face = if z >= b.z then 1 else -1
							b.busy = 0.5
						else
							go(b, z)
						end
					elseif best and (how.style == "careful" or rng:chance(0.02)) then
						b.goal, b.who = "fetch", best.id
						b.want = Ride.BRINGS[best.want :: string]
						taken[best.id] = true
					else
						-- walks along the seats and looks at them. With friends in the bus people mostly talk and look out
						if not alone and (night.t // 5 + i * 3 + how.seed) % 10 >= Bots.ATTENTION * 10 then
							b.face = 0
						elseif go(b, if night.t % 9 < 4.5 then -8 else 12) then
							b.face = -b.face
						end
					end
				elseif b.goal == "fetch" then
					if go(b, if b.want == "lamp" then BusPlan.LAMP else BusPlan.TEA) then
						b.item = b.want
						b.goal = "give"
						b.busy = 0.5
					end
				elseif b.goal == "give" then
					local r = Ride.rider(night, b.who :: number)
					if not r or not r.want then
						b.goal, b.who = "idle", nil
					elseif go(b, BusPlan.ROW_Z[r.row]) then
						local news = Ride.give(night, r.id, b.item :: Ride.Item)
						if news then
							local m = minds[r.id]
							if m then
								m.given, m.slow, m.honest, m.looked = night.t, news.slow, news.honest, -9
							end
							result.cares += 1
							b.busy = 0.6
							-- stays to see what happens, when there is time
							if night.hold > news.slow + 5 or not alone then
								b.busy = news.slow + 1.8
							end
						end
						b.goal, b.who = "idle", nil
					end
				end
			end
			if how.style ~= "blind" then
				look(b)
			end
		end
		if how.style == "guess" and phase == "road" and night.t > nextGuess and #night.riders > 1 then
			if Ride.cord(night) then
				nextGuess = night.t + 40 + rng:next() * 40
				lastCord = night.t
			end
		elseif how.style == "guess" and night.phase == "cord" and night.t - night.since > 2 then
			local r: Ride.Rider = rng:pick(night.riders)
			local news = if #night.riders > 0 then Ride.off(night, r.id) else nil
			if news then
				count(news.right)
			end
		end

		local drove = driver and steer or nil
		local before = night.phase
		local news = Ride.step(night, DT, { steer = drove, seen = seen })
		if before == "road" or before == "fork" then
			local open = false
			for _, r in night.riders do
				open = open or r.want ~= nil
			end
			if #news > 0 or open or math.abs(Ride.bend(night.legSeed, night.dist)) > 0.55 and steer ~= nil then
				quiet = 0
			else
				quiet += DT
				result.idle = math.max(result.idle, quiet)
			end
		end
		for _, n in news do
			if n.what == "want" and not n.want then
				result.expired += 1
			elseif n.what == "bump" then
				result.bumps += 1
			elseif n.what == "sit" then
				result.met += 1
			elseif n.what == "near" then
				for _, r in night.riders do
					if r.wrong and r.row == 1 and r.steps + r.asked < 2 then
						result.fair = false
					end
				end
			end
		end
	end
	result.won = night.phase == "home"
	result.home = night.home
	result.earned = night.earned
	result.seconds += night.t
	result.stops = night.stops
	local n = 0
	for _, r in night.riders do
		if not r.wrong then
			result.mood += r.mood
			n += 1
		end
	end
	result.mood /= math.max(n, 1)
	return result
end

return Bots
