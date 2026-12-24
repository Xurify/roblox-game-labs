--!strict
-- Simulated players. They walk with the same body, in the same room, with the same cat, and make human mistakes:
-- they wait before they act, they see late, they turn too late. Only what they prepare differs.
local Body = require("./Body")
local Cat = require("./Cat")
local Nav = require("./Nav")
local Rng = require("./Rng")
local Room = require("./Room")
local Round = require("./Round")
local Size = require("./Size")
local Train = require("./Train")

local Bots = {}

export type Kind = {
	preps: { string }, -- in this order, as far as the time goes
	hurry: number, -- 1 = a brisk child, 2 = looks at everything twice
	dodge: number, -- how often they notice the crouch and turn away in time
	kept: { string }?, -- prepared the evening before
	soft: number?, -- it is their first evening (1), or their second (0.5)
	drinks: boolean?, -- knows the cup
	random: number?, -- presses any key for so many seconds, then goes to the door with empty hands: is there a way?
}
export type Result = {
	got: boolean,
	inTown: boolean,
	t: number, -- when they came through the door
	first: number, -- when the first thing was in the hand
	did: { string },
	caught: number,
	bulbs: number,
	idle: number, -- the longest stretch in which nothing happened to them and they did not get on
	way: string,
	stuck: boolean,
	at: { number },
}

local fields: { [string]: Nav.Nav } = {}
local function field(r: Round.Round, h: number, goal: string, gx: number, gy: number, gz: number): Nav.Nav
	local d = r.done
	local size = if h > 6 then 9 elseif h > 3.2 then 4.4 else 2.4
	local key = `{size}{goal}{d.drawers and 1 or 0}{d.ruler and 1 or 0}{d.biscuit and 1 or 0}{d.flap and 1 or 0}`
	local f = fields[key]
	if not f then
		f = Nav.build(r.world, size, gx, gy, gz, 3)
		fields[key] = f
	end
	return f
end

local DT = 1 / 30

function Bots.play(
	seed: number,
	kind: Kind,
	thing: string?,
	late: number?,
	watch: ((Round.Round, Body.Body) -> ())?
): Result
	local r = Round.new(seed, { thing or "lamp", "cake", "globe", "music" }, kind.kept or {})
	Round.kind(r, kind.soft or 0)
	local rng = Rng.new(seed * 7 + 3)
	local p = Round.join(r, 1, late or 0)
	if kind.random then
		r.close = 900
	end
	local b = Body.new(p.x, 0, p.z, Size.Big)
	local inp: Body.Input = { x = 0, z = 0, jump = false, held = true }
	local wait = 1.6 + 2.5 * rng:next() * kind.hurry -- looks around first
	local todo = table.clone(kind.preps)
	local res: Result = {
		got = false,
		inTown = false,
		t = Round.Close,
		first = math.huge,
		did = {},
		caught = 0,
		bulbs = 0,
		idle = 0,
		way = "floor",
		stuck = false,
		at = {},
	}
	local lastX, lastZ, still = b.x, b.z, 0
	local side, sideLeft = 0, 0
	local dodge, dodgeLeft, saw = 0, 0, false
	local awayX, awayZ = 0, 0
	local rx = 0 -- where the random one runs
	local rz = 0
	local quiet, lastBest = 0, math.huge
	local onTrain = false
	local patience = 16 -- seconds they are ready to wait for the cat to go away, all in all
	-- the cat sits where they want to go, and they are somewhere it cannot reach
	local function wary(): boolean
		local c = r.cat
		if patience <= 0 or c.x < 300 or c.state == "nap" or c.state == "carry" then
			return false
		end
		patience -= DT
		return true
	end

	local function toward(x: number, z: number, near: number): boolean
		local dx, dz = x - b.x, z - b.z
		local d = math.sqrt(dx * dx + dz * dz)
		if d < near then
			inp.x, inp.z = 0, 0
			return true
		end
		inp.x, inp.z = dx / d, dz / d
		if sideLeft > 0 then
			sideLeft -= DT
			inp.x, inp.z = inp.x * 0.3 - inp.z * side, inp.z * 0.3 + inp.x * side
		end
		return false
	end
	local function follow(goal: string, gx: number, gy: number, gz: number): boolean
		local f = field(r, b.h, goal, gx, gy, gz)
		local n = Nav.at(f, b.x, b.y, b.z)
		if not n and goal ~= "arch" then
			-- no way there now: hide by the sofa, or beside the flap, until the cat or the train opens it
			gx, gz = if b.x < 244 then 228 else 254, if b.x < 244 then 55 else 80
			f = field(r, b.h, if b.x < 244 then "arch" else "arch2", gx, 0, gz)
			n = Nav.at(f, b.x, b.y, b.z)
		end
		if not n then
			return toward(gx, gz, 1)
		end
		if n.cost < 3 then
			return toward(gx, gz, 0.6)
		end
		-- look a few squares ahead as long as the way is flat
		local to = f.nodes[n.to :: number]
		local ahead = to
		for _ = 1, 3 do
			local q = ahead.to and f.nodes[ahead.to]
			if not q or math.abs(q.y - b.y) > 0.2 or math.abs(to.y - b.y) > 0.2 or b.y > 4 then
				break
			end
			ahead = q
		end
		local rise = to.y - b.y
		local far = math.max(math.abs(to.x - n.x), math.abs(to.z - n.z))
		toward(ahead.x, ahead.z, 0.05)
		inp.jump = false
		if b.ground and not b.climb then
			if rise > Size.step(b.h) and rise < Size.jump(b.h) then
				inp.jump = true
			elseif far > 2.5 then
				-- run up to the edge first
				local d = math.sqrt((b.x - n.x) ^ 2 + (b.z - n.z) ^ 2)
				inp.jump = d > 0.35 or true
			end
		end
		return false
	end

	local function tryAct(verb: string, arg: any): boolean
		local ok = Round.act(r, 1, verb, arg)
		return ok
	end

	while not r.over do
		p.h = Round.height(r, p)
		b.h = p.h
		inp.jump, inp.held = false, true
		local x0: number, z0: number = inp.x, inp.z
		inp.x, inp.z = 0, 0
		local busy = true
		if b.h < 9 and wait <= 0 and not b.climb and b.ground and rng:next() < DT / 8 then
			wait = (0.4 + 1.1 * rng:next()) * kind.hurry -- looks where to go
		end
		if wait > 0 then
			wait -= DT
		elseif kind.random and r.t < kind.random then
			if rng:next() < DT * 2 then
				local a = rng:next() * math.pi * 2
				rx = math.cos(a)
				rz = math.sin(a)
			end
			inp.x = rx
			inp.z = rz
			inp.jump = rng:next() < DT * 1.2
			if rng:next() < DT then
				for _, q in Room.Preps do
					if rng:next() < 0.4 then
						if q.tool then
							tryAct("tool", q.tool)
						end
						tryAct("prep", q.id)
					end
				end
				for i in r.items do
					tryAct("take", i)
				end
			end
		elseif not p.hold and (not kind.random or not p.first) then
			-- fetch it: from the shelf, the floor or the basket. Without it nothing goes on
			local it = r.items[1]
			if it.state == "cat" then
				follow("wool", 176, 0, 50)
			elseif it.state == "shelf" and b.h > 24 then
				toward(it.x + 28, it.z, 2)
				if tryAct("take", 1) then
					res.first = math.min(res.first, r.t)
					wait = (0.5 + rng:next()) * kind.hurry
				end
			elseif it.state == "shelf" then
				break -- took nothing while there was time
			else
				local g = if it.state == "basket"
					then field(r, b.h, "basket", 176, 0.9, 32)
					else field(r, b.h, `{it.x // 8}_{it.z // 8}`, it.x, 0, it.z)
				local _ = g
				if it.state == "basket" then
					follow("basket", 176, 0.9, 32)
				else
					follow(`{it.x // 8}_{it.z // 8}`, it.x, 0, it.z)
				end
				if tryAct("take", 1) then
					wait = 0.3
				end
			end
			onTrain = false
		elseif #todo > 0 and b.h > 8 then
			local s = Room.PrepOf[todo[1]]
			if r.done[s.id] or b.h < s.minH or (s.id == "cat" and r.cat.state ~= "sleep") then
				table.remove(todo, 1)
			else
				local tool = s.tool
				if tool and p.tool ~= tool then
					local q = r.tools[tool]
					toward(q.x, q.z, 1)
					if tryAct("tool", tool) then
						wait = (0.3 + 0.7 * rng:next()) * kind.hurry
					end
				else
					toward(s.x, s.z, 1)
					if Round.can(r, p, "prep", s.id) then
						tryAct("prep", s.id)
						table.insert(res.did, s.id)
						table.remove(todo, 1)
						wait = s.hold + (0.6 + 1.3 * rng:next()) * kind.hurry
					end
				end
			end
		else
			local d = r.done
			local wagon = d.wagon and d.points
			local door = Room.Door
			if b.h > 20 and not p.drunk and kind.drinks then
				toward(205, 100, 4)
				if tryAct("drink", 0) then
					wait = 0.8
				end
			elseif b.ride then
				onTrain = true
				-- stay in until it stands at the far end
				if r.train.wait > 0 and r.train.s > Train.Long - 1 then
					if r.train.wait < 1.5 or not wary() then
						inp.x = 1 -- the platform is on this side
					end
				else
					busy = r.train.v < 1
				end
			elseif wagon and not onTrain and b.x < 236 and b.y < 6 then
				res.way = "train"
				if b.h > 3.3 then
					local close = follow("platform", 94, 0, 125)
					busy = not close
				elseif b.y > 1.5 and b.x > 82 and b.x < 90 then
					local stands = r.train.wait > 0.6 and math.abs(r.train.s - Train.Home) < 1
					if stands then
						toward(80, 125, 0.1)
					else
						toward(86.5, 125, 0.5)
						busy = false
					end
				else
					follow("platform2", 87, 1.6, 125)
				end
			else
				if d.drawers and d.ruler then
					res.way = if onTrain then "train" else "high"
				elseif d.biscuit then
					res.way = if onTrain then "train" else "wall"
				end
				local small = b.h < Room.Door.tall / 0.98
				if small or b.x < 400 then
					-- too tall for the first opening of the way: wait in front of it
					local gx = if small then door.x + 10 else 441
					local goal = if small then "door" else "front"
					local f = field(r, b.h, goal, gx, 0, door.z)
					local n = Nav.at(f, b.x, b.y, b.z)
					local ledge = b.y > 20 and b.x > 428
					local crack = b.x > 346 and b.x < 356 and b.z > 40 and b.z < 62
					if n and n.to then
						if not ((ledge or crack) and wary()) then
							follow(goal, gx, 0, door.z)
						end
					elseif b.h > 6 and d.drawers and d.ruler and b.y < 27 then
						-- the medium one jumps up the open drawers
						if b.y < 2 and b.z > 128 and b.x > 188 then
							toward(180, 140, 1)
						elseif b.y > 25 then
							toward(229, 120, 1)
						elseif b.y < 2 and (b.x > 198 or b.x < 190) then
							toward(192, 113, 1)
						else
							inp.x = 1
							inp.jump = b.ground
						end
						busy = b.y < 25
					elseif d.biscuit then
						follow("sofa", 206, 0, 26)
						busy = false
					else
						-- no way of their own: hide by the sofa and slip through behind the cat
						local close = follow("arch", 228, 0, 55)
						busy = not close
					end
				else
					toward(441, 160, 2)
					busy = false
				end
			end
			-- wind: wait for the pause, if they thought of it
			for _, w in Room.Winds do
				local blows, soon = Room.blow(w, r.t)
				local nx, nz = b.x + inp.x * 4, b.z + inp.z * 4
				local inside = b.x > w.x0 and b.x < w.x1 and b.z > w.z0 and b.z < w.z1 and b.y >= w.y0 and b.y < w.y1
				local will = nx > w.x0 and nx < w.x1 and nz > w.z0 and nz < w.z1 and b.y >= w.y0 and b.y < w.y1
				if will and not inside and (blows > 0 or soon < 1.6) then
					inp.x, inp.z, inp.jump = 0, 0, false
				elseif inside and blows > 0 and w.dz ~= 0 then
					inp.x, inp.z, inp.jump = inp.x * 0.3, 1, false -- hold on to the wall
				end
			end
		end
		-- the cat
		local c = r.cat
		if c.target == 1 and c.state == "crouch" then
			if not saw then
				saw = true
				awayX, awayZ = 0, 0
				dodge = if rng:next() < kind.dodge then 1 else 0
				dodgeLeft = 0.45 + 0.6 * rng:next()
			end
		elseif c.state ~= "leap" then
			saw = false
			if dodge == 1 and dodgeLeft <= 0 then
				dodge = 0
			end
		end
		if saw and dodge == 1 then
			dodgeLeft -= DT
			-- on until the last moment, then back and to the side
			if c.state == "leap" or (c.state == "crouch" and c.left < Cat.Lock - 0.3) then
				if awayX == 0 and awayZ == 0 then
					local dx, dz = b.x - c.x, b.z - c.z
					local l = math.max(0.1, math.sqrt(dx * dx + dz * dz))
					awayX, awayZ = -dz / l, dx / l
					if awayX * x0 + awayZ * z0 > 0 then
						awayX, awayZ = -awayX, -awayZ
					end
				end
				inp.x, inp.z, inp.jump = awayX, awayZ, false
			end
		end
		-- not getting on? try around it
		if inp.x ~= 0 or inp.z ~= 0 then
			if
				(b.x - lastX) ^ 2 + (b.z - lastZ) ^ 2 < (Size.speed(b.h) * DT * 0.25) ^ 2
				and b.wind == 0
				and not b.climb
			then
				still += DT
				if still > 0.4 and sideLeft <= 0 then
					still = 0
					side = if rng:next() < 0.5 then 1 else -1
					sideLeft = 0.5 + rng:next()
					inp.jump = true
				end
			else
				still = 0
			end
		end
		lastX, lastZ = b.x, b.z
		Body.step(b, inp, DT, r.world, Round.env(r, p))
		if b.bump == "vac" and p.hold and r.t > p.hold.free then
			Round.bump(r, 1)
			b.stun = 0.5
		end
		local vx, vz = (b.x - lastX) / DT, (b.z - lastZ) / DT
		Round.moved(r, 1, b.x, b.y, b.z, vx, vz, b.ride)
		local had = p.caught
		Round.tick(r, DT)
		if p.caught > had then
			b.stun = 1
		end
		if watch then
			watch(r, b)
		end
		if kind.random and r.t > kind.random and p.hold then
			Round.act(r, 1, "put", nil)
		end
		if #r.out > 0 then
			table.clear(r.out)
			quiet = 0
		end
		quiet = if busy or c.target == 1 then 0 else quiet + DT
		res.idle = math.max(res.idle, quiet)
		if b.y < -0.01 or b.x ~= b.x then
			error(`fell through at {b.x},{b.y},{b.z} size {b.h}`)
		end
		local _ = lastBest
	end
	res.got = p.got ~= nil
	res.inTown = p.town
	res.t = r.t
	res.caught = p.caught
	res.bulbs = p.bulbs
	res.stuck = kind.random ~= nil and not p.town
	res.at = { b.x, b.y, b.z, b.h }
	return res
end

return Bots
