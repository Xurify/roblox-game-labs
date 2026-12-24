--!strict
-- One evening: who is how big, who holds what, what is prepared, what the cat has, who is through the little door.
-- The server runs it. Players report where they are (Round.moved) and ask for things (Round.act). Everything that
-- happens is put into r.out as { kind, ... }; the server passes it on and the client shows it.
local Body = require("./Body")
local Cat = require("./Cat")
local Rng = require("./Rng")
local Room = require("./Room")
local Size = require("./Size")
local Town = require("./Town")
local Train = require("./Train")
local Vacuum = require("./Vacuum")

local Round = {}

Round.Close = 240 -- the little door is shut for the night
Round.Wait = 75 -- once the first of several friends is in the town, the others have this long
Round.Way = 133 -- from the first thing in the hand to the little door: 98 s to be small enough, 35 s to walk
Round.Flap = 2.2 -- seconds the flap still swings after the cat or the train
Round.Bulbs = 9 -- lit every evening
Round.Late = 55 -- with friends one of you stays big this much longer

export type Item = {
	uid: number,
	what: string,
	state: string, -- shelf, held, ground, cat, basket, town
	x: number,
	y: number,
	z: number,
	size: number, -- the body height it fits to; it shrinks with whoever holds it
	by: number?,
	free: number, -- not to be taken by the vacuum again before this second
}
export type Player = {
	id: number,
	came: number, -- the second they joined this evening
	born: number,
	late: number,
	x: number,
	y: number,
	z: number,
	vx: number,
	vz: number,
	h: number,
	ride: boolean,
	hold: Item?,
	tool: string?,
	town: boolean,
	got: string?,
	bulbs: number,
	did: { string },
	first: number?, -- when the first thing was in the hand; from then on you shrink
	caught: number,
	inHand: number?, -- of this friend
	carries: number?,
	via: string?, -- the way they came through to the hall
	drunk: boolean, -- drank the cup: the way down goes five times as fast
	bad: number, -- impossible moves in a row, see the server
}
export type Round = {
	t: number,
	rng: Rng.Rng,
	seed: number,
	done: { [string]: boolean },
	kept: { [string]: boolean },
	gone: string?, -- this tool is not there tonight, so its way stays closed
	world: Room.World,
	items: { Item },
	tools: { [string]: { x: number, y: number, z: number, by: number?, used: boolean } },
	bulbs: { [number]: boolean },
	cat: Cat.Cat,
	soft: number, -- how kind the cat is, see Cat
	begun: boolean, -- somebody has taken something
	train: Train.Train,
	vacStart: number,
	flap: number, -- the flap in the door is open until this second
	players: { [number]: Player },
	order: { number },
	out: { any },
	over: boolean,
	close: number, -- the second at which the little door shuts
}

-- gone = a tool that is not there tonight
function Round.new(seed: number, shelf: { string }, kept: { string }, gone: string?): Round
	local rng = Rng.new(seed)
	for _ = 1, 3 do
		rng:next()
	end
	local done: { [string]: boolean } = {}
	local keep = {}
	for _, k in kept do
		done[k], keep[k] = true, true
	end
	local tools = {}
	for _, id in { "ruler", "wagon", "biscuit" } do
		local places = Room.Tools[id]
		local p = places[rng:int(1, #places)]
		tools[id] = { x = p.x, y = p.y, z = p.z, by = nil, used = done[id] == true or id == gone }
	end
	local items: { Item } = {}
	for i, what in shelf do
		table.insert(items, {
			uid = i,
			what = what,
			state = "shelf",
			x = Room.Shelf.x,
			y = Room.Shelf.y,
			z = Room.Shelf.z[(i - 1) % 4 + 1],
			size = Size.Big,
			by = nil,
			free = 0,
		})
	end
	local bulbs = {}
	local n = 0
	while n < Round.Bulbs do
		local i = rng:int(1, #Room.Bulbs)
		if not bulbs[i] then
			bulbs[i] = true
			n += 1
		end
	end
	return {
		t = 0,
		rng = rng,
		seed = seed,
		done = done,
		kept = keep,
		gone = if gone and not done[gone] then gone else nil,
		world = Room.world(done, Town.solids()),
		items = items,
		tools = tools,
		bulbs = bulbs,
		cat = Cat.new(),
		soft = 0,
		begun = false,
		train = Train.new(),
		vacStart = rng:next(),
		flap = 0,
		players = {},
		order = {},
		out = {},
		over = false,
		close = Round.Close,
	}
end

function Round.join(r: Round, id: number, late: number): Player
	local n = #r.order
	local p: Player = {
		id = id,
		came = r.t,
		born = r.t,
		late = late,
		x = Room.Spawn.x + (n % 2) * 14,
		y = 0,
		z = Room.Spawn.z - (n % 4) * 15,
		vx = 0,
		vz = 0,
		h = Size.Big,
		ride = false,
		hold = nil,
		tool = nil,
		town = false,
		got = nil,
		bulbs = 0,
		did = {},
		first = nil,
		caught = 0,
		inHand = nil,
		carries = nil,
		drunk = false,
		bad = 0,
	}
	r.players[id] = p
	table.insert(r.order, id)
	return p
end

-- Somebody comes in when the evening is already running. They get a whole way down, and they are the big one: friends
-- hardly ever press Play in the same second. The two sizes are never further apart than Round.Late.
function Round.late(r: Round, id: number): Player
	local late = if #r.order > 0 then Round.Late else 0
	for _, other in r.order do
		local q = r.players[other]
		late = math.min(late, if q.late > 0 then 0 else math.max(0, Round.Late - (r.t - q.born)))
	end
	local p = Round.join(r, id, late)
	r.close = math.max(r.close, r.t + 200 + late)
	return p
end

-- how long the others still have when the first of several friends is in the town. Nobody loses the way down they
-- have begun; who has done nothing since they came does not hold the others up
local function rest(r: Round): number
	local t = r.t + Round.Wait
	for _, id in r.order do
		local q = r.players[id]
		if not q.town then
			t = math.max(t, (if q.first then q.born else q.came) + q.late + Round.Way)
		end
	end
	return t
end

-- the first thing is in the hand: from now on you shrink, and the door closes so long after that
function Round.start(r: Round, p: Player)
	p.first, p.born = r.t, r.t
	if not r.begun then
		r.begun = true
		r.close = math.max(r.close, r.t + Round.Close + 60 * r.soft)
		table.insert(r.out, { kind = "close", close = r.close })
	end
end

local function drop(r: Round, p: Player, x: number, y: number, z: number)
	local it = p.hold
	if it then
		it.state, it.by, it.x, it.y, it.z = "ground", nil, x, y, z
		it.free = r.t + 2
		p.hold = nil
		table.insert(r.out, { kind = "drop", id = p.id, uid = it.uid, x = x, y = y, z = z })
	end
end

function Round.leave(r: Round, id: number)
	local p = r.players[id]
	if not p then
		return
	end
	if p.hold and not p.town then
		drop(r, p, p.x, p.y, p.z)
	end
	if p.tool then
		r.tools[p.tool].by = nil
	end
	if p.inHand then
		local q = r.players[p.inHand]
		if q then
			q.carries = nil
		end
	end
	if p.carries then
		local q = r.players[p.carries]
		if q then
			q.inHand = nil
		end
	end
	r.players[id] = nil
	table.remove(r.order, table.find(r.order, id) or 0)
	table.insert(r.out, { kind = "left", id = id })
end

function Round.height(r: Round, p: Player): number
	return Size.at(r.t - p.born, p.late)
end

-- how heavy the thing in your hands is for you right now
function Round.weight(p: Player): number
	local it = p.hold
	if not it then
		return 0
	end
	return Town.Of[it.what].weight + math.clamp((it.size / p.h - 1.08) * 2.4, 0, 2.6)
end

function Round.env(r: Round, p: Player): Body.Env
	local v = r.train.v * Train.dir(r.train)
	return {
		t = r.t,
		weight = Round.weight(p),
		loco = Train.pose(r.train.s, v),
		wagon = if r.done.wagon then Train.pose(r.train.s - Train.Gap, v) else nil,
		vac = Vacuum.pose(r.t, r.vacStart),
	}
end

local function dist(p: Player, x: number, z: number): number
	return math.sqrt((p.x - x) ^ 2 + (p.z - z) ^ 2)
end

-- can this player do it from here? The client asks the same question to know what to show.
function Round.can(r: Round, p: Player, verb: string, arg: any): boolean
	if p.town or r.over or p.inHand then
		return false
	end
	local reach = Size.reach(p.h)
	local function high(y: number): boolean
		return y > p.y - p.h * 0.6 - 1.5 and y < p.y + p.h * 1.25 + 1
	end
	if verb == "take" then
		local it = r.items[arg]
		if not it or not (it.state == "shelf" or it.state == "ground" or it.state == "basket") then
			return false
		end
		if p.hold and not (p.hold.state == "held" and it.state == "shelf" and p.h > 20) then
			return false
		end
		local slack = if it.state == "shelf" then 6 else it.size * 0.3
		return dist(p, it.x, it.z) < reach + slack and high(it.y)
	elseif verb == "tool" then
		local t = r.tools[arg]
		return t ~= nil
			and not t.used
			and not t.by
			and p.tool ~= arg
			and p.h >= Room.PrepOf[arg].minH
			and dist(p, t.x, t.z) < reach + 12 -- from every side of the table
			and high(t.y)
	elseif verb == "prep" then
		local s = Room.PrepOf[arg]
		if not s or r.done[arg] or p.h < s.minH or (s.tool and p.tool ~= s.tool) then
			return false
		end
		if arg == "cat" and r.cat.state ~= "sleep" then
			return false
		end
		return dist(p, s.x, s.z) < reach + 8 and (high(s.y) or p.h > 16)
	elseif verb == "pet" then
		local c = r.cat
		return p.h > 16
			and dist(p, c.x, c.z) < reach + 6
			and (c.state == "walk" or c.state == "sit" or c.state == "run" or c.state == "nap")
	elseif verb == "drink" then
		return not p.drunk and p.h > 4 and dist(p, Room.Cup.x, Room.Cup.z) < reach + 10 and high(Room.Cup.y)
	elseif verb == "lift" then
		local q = r.players[arg]
		return q ~= nil
			and q.id ~= p.id
			and not p.carries
			and not q.inHand
			and not q.town
			and p.h > 12
			and q.h < p.h * 0.3
			and dist(p, q.x, q.z) < reach + 3
			and q.y < p.h * 1.2
	elseif verb == "set" then
		return p.carries ~= nil
	elseif verb == "put" then
		return p.hold ~= nil
	end
	return false
end

-- the highest free surface under a point that somebody can put a friend on
local surface: { Room.Solid } = {}
function Round.top(r: Round, x: number, z: number, below: number): number
	r.world:near(x, z, 1, surface)
	local y = 0
	for _, s in surface do
		if s.y1 > y and s.y1 <= below and x > s.x0 and x < s.x1 and z > s.z0 and z < s.z1 and not s.minH then
			y = s.y1
		end
	end
	return y
end

-- where a friend from your hand comes to stand when you look that way: on the table if one is within your arm's length
function Round.spot(r: Round, p: Player, yaw: number): (number, number, number)
	local bx, by, bz = 0, -1, 0
	for i = 0, 3 do
		local f = Size.radius(p.h) + p.h * (0.32 + 0.09 * i)
		local x, z = p.x + math.cos(yaw) * f, p.z + math.sin(yaw) * f
		local y = Round.top(r, x, z, p.h * 0.95)
		if y > by + 0.5 then
			bx, by, bz = x, y, z
		end
	end
	return bx, by, bz
end

function Round.act(r: Round, id: number, verb: string, arg: any): boolean
	local p = r.players[id]
	if not p or not Round.can(r, p, verb, arg) then
		return false
	end
	if verb == "take" then
		local it = r.items[arg]
		local old = p.hold
		if old then -- back on the shelf where the new one stood
			old.state, old.by, old.x, old.y, old.z, old.size = "shelf", nil, it.x, it.y, it.z, Size.Big
			table.insert(
				r.out,
				{ kind = "drop", id = id, uid = old.uid, x = old.x, y = old.y, z = old.z, shelf = true }
			)
		end
		it.state, it.by = "held", id
		p.hold = it
		table.insert(r.out, { kind = "take", id = id, uid = it.uid })
		if not p.first then
			Round.start(r, p)
		end
	elseif verb == "tool" then
		local t = r.tools[arg]
		if p.tool then
			local o = r.tools[p.tool]
			o.by, o.x, o.y, o.z = nil, t.x, t.y, t.z
		end
		t.by, p.tool = id, arg
		table.insert(r.out, { kind = "tool", id = id, tool = arg })
	elseif verb == "prep" then
		r.done[arg] = true
		table.insert(p.did, arg)
		local s = Room.PrepOf[arg]
		if s.tool then
			r.tools[s.tool].used, r.tools[s.tool].by, p.tool = true, nil, nil
		end
		if arg == "cat" then
			Cat.pet(r.cat, r.t)
		end
		table.insert(r.out, { kind = "prep", id = id, prep = arg })
	elseif verb == "pet" then
		Cat.pet(r.cat, r.t)
		table.insert(r.out, { kind = "pet", id = id })
	elseif verb == "drink" then
		p.drunk = true
		table.insert(r.out, { kind = "drink", id = id })
	elseif verb == "lift" then
		local q = r.players[arg]
		p.carries, q.inHand = q.id, id
		table.insert(r.out, { kind = "lift", id = id, other = arg })
	elseif verb == "set" then
		local q = r.players[p.carries :: number]
		p.carries = nil
		if q then
			q.inHand = nil
			local yaw = if type(arg) == "number" then arg else 0
			q.x, q.y, q.z = Round.spot(r, p, yaw)
			table.insert(r.out, { kind = "set", id = id, other = q.id, x = q.x, y = q.y, z = q.z })
		end
	elseif verb == "put" then
		drop(r, p, p.x, p.y, p.z)
	end
	return true
end

-- a friend jumps out of the hand
function Round.hop(r: Round, id: number)
	local p = r.players[id]
	local q = p and p.inHand and r.players[p.inHand]
	if p and q then
		p.inHand, q.carries = nil, nil
		table.insert(r.out, { kind = "set", id = q.id, other = id, x = p.x, y = p.y, z = p.z, hop = true })
	end
end

function Round.moved(r: Round, id: number, x: number, y: number, z: number, vx: number, vz: number, ride: boolean)
	local p = r.players[id]
	if p then
		p.x, p.y, p.z, p.vx, p.vz, p.ride = x, y, z, vx, vz, ride
	end
end

-- Can somebody have come d studs further since dt seconds ago? left = what they have in hand from the seconds before, so
-- that a hitch of a second, after which the train catches up in one jump, is no reason to pull anybody back.
-- Gives back the new rest. Fill it with math.huge at the start.
function Round.fair(p: Player, left: number, d: number, dt: number): (boolean, number)
	local v = math.max(Size.speed(p.h), 32) * 1.5 + 30 -- the wagon and a fall are the quickest
	left = math.min(left + v * dt, v + p.h * 0.6 + 6)
	if d > left then
		return false, left
	end
	return true, left - d
end

-- the vacuum ran into a player: what they carried is on the floor
function Round.bump(r: Round, id: number)
	local p = r.players[id]
	local v = Vacuum.pose(r.t, r.vacStart)
	if p and p.hold and not p.town and r.t > p.hold.free and p.h < 9 and dist(p, v.x, v.z) < Body.VacR + 4 then
		local dx, dz = p.x - v.x, p.z - v.z
		local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
		local hall = Room.Hall
		drop(
			r,
			p,
			math.clamp(p.x + dx / d * 5, hall.x0 + 3, hall.x1 - 3),
			0,
			math.clamp(p.z + dz / d * 5, hall.z0 + 18, hall.z1 - 3)
		)
		table.insert(r.out, { kind = "vacuum", id = id })
	end
end

-- somebody's first evening (1) or second (0.5): a kinder cat and up to a minute more
function Round.kind(r: Round, soft: number)
	r.soft = soft
	r.close = Round.Close + 60 * soft
end

-- the wagon is on the train and nobody rides
function Round.empty(r: Round): boolean
	if not r.done.wagon then
		return false
	end
	for _, id in r.order do
		if r.players[id].ride then
			return false
		end
	end
	return true
end

-- can this preparation still lead anywhere tonight?
function Round.may(r: Round, id: string): boolean
	local way = Room.PrepOf[id].way
	return r.gone == nil or way == nil or Room.ToolOf[way] ~= r.gone
end

-- is one of the three ways whole?
function Round.open(r: Round): boolean
	for _, way in Room.Ways do
		local whole = true
		for _, n in way.need do
			whole = whole and r.done[n] == true
		end
		if whole then
			return true
		end
	end
	return false
end

local prey: { Cat.Prey } = {}
function Round.tick(r: Round, dt: number)
	if r.over then
		return
	end
	r.t += dt
	Train.step(r.train, r.done.points == true, dt, Round.empty(r))
	local engine = Train.at(r.train.s)
	local c = r.cat
	-- without a way you need the cat: then it may not sleep for long
	c.soft = if r.soft > 0 and Round.open(r) then r.soft else 0
	if (math.abs(c.x - 244) < 10 and math.abs(c.z - 70) < 8) or (r.train.goal and math.abs(engine - 5 - 244) < 13) then
		r.flap = r.t + Round.Flap
	end
	r.done.flap = r.t < r.flap
	table.clear(prey)
	local allIn = #r.order > 0
	for _, id in r.order do
		local p = r.players[id]
		if not p.first then
			p.born = r.t -- you stay big until you take something
		end
		if p.drunk and Round.height(r, p) > 2.4 then
			p.born -= dt * 5
		end
		p.h = Round.height(r, p)
		if not p.town then
			local it = p.hold
			if it then
				it.x, it.y, it.z = p.x, p.y, p.z
				it.size = if it.size <= p.h * 1.04 then p.h else math.max(p.h, it.size * math.exp(-0.42 * dt))
			end
			local q = p.inHand and r.players[p.inHand]
			if q then
				p.x, p.y, p.z = q.x, q.y + q.h * 0.62, q.z
			end
			if p.tool and p.h < Room.PrepOf[p.tool].minH then
				local t = r.tools[p.tool]
				t.by, t.x, t.y, t.z = nil, p.x, 0.3, p.z
				p.tool = nil
			end
			if p.x > 252 then
				if p.ride then
					p.via = "train"
				elseif p.y > 20 then
					p.via = "high"
				elseif p.z < 45 then
					p.via = "wall"
				end
			end
			if p.h < 9 then
				for i in r.bulbs do
					local b = Room.Bulbs[i]
					if math.abs(p.y - b.y) < p.h + 1 and dist(p, b.x, b.z) < p.h * 0.5 + 1.4 then
						r.bulbs[i] = nil
						p.bulbs += 1
						table.insert(r.out, { kind = "bulb", id = id, bulb = i })
						break
					end
				end
			end
			if p.x > Room.Door.inside and math.abs(p.z - Room.Door.z) < 4 and p.y < 5 then
				p.town = true
				if p.hold then
					p.got = p.hold.what
					p.hold.state = "town"
				end
				table.insert(r.out, { kind = "town", id = id, got = p.got, t = r.t })
				local last = rest(r)
				if #r.order > 1 and r.close > last then
					r.close = last
					table.insert(r.out, { kind = "close", close = r.close })
				end
			end
		end
		allIn = allIn and p.town
		local hold = p.hold
		table.insert(prey, {
			id = id,
			x = p.x,
			y = p.y,
			z = p.z,
			vx = p.vx,
			vz = p.vz,
			h = p.h,
			holds = hold ~= nil,
			loud = if hold then Town.Of[hold.what].loud else 1,
			safe = p.town or p.inHand ~= nil or (p.ride and r.train.v > 6) or (p.x > Room.Door.x - 3 and math.abs(
				p.z - Room.Door.z
			) < 3), -- in the little door
		})
	end
	local was = r.cat.state
	local caught = Cat.step(r.cat, r.world, prey, r.t, dt, function()
		return r.rng:next()
	end)
	if caught then
		local p = r.players[caught]
		local it = p.hold
		if it then
			it.state, it.by, p.hold = "cat", nil, nil
			p.caught += 1
			table.insert(r.out, { kind = "caught", id = caught, uid = it.uid })
		end
	end
	if was ~= r.cat.state then
		table.insert(r.out, { kind = "cat", state = r.cat.state, id = r.cat.target })
	end
	for _, it in r.items do
		if it.state == "cat" then
			it.x, it.y, it.z = r.cat.x, 4, r.cat.z
			if r.cat.state == "nap" then
				it.state, it.x, it.y, it.z = "basket", Room.Basket.x, Room.Basket.y, Room.Basket.z
				table.insert(r.out, { kind = "basket", uid = it.uid })
			end
		end
	end
	if not r.begun then
		r.close = math.max(r.close, r.t + Round.Close)
	end
	if allIn or r.t >= r.close then
		r.over = true
		table.insert(r.out, { kind = "over" })
	end
end

-- how far the thing still was from the little door, in studs; nil if this player never held one
function Round.missing(r: Round, id: number): (string?, number)
	local best: Item?, bd = nil, math.huge
	for _, it in r.items do
		if it.state ~= "shelf" and it.state ~= "town" then
			local d = math.sqrt((it.x - Room.Door.x) ^ 2 + (it.z - Room.Door.z) ^ 2)
			if (it.by == id or it.by == nil) and d < bd then
				best, bd = it, d
			end
		end
	end
	return best and best.what, bd
end

return Round
