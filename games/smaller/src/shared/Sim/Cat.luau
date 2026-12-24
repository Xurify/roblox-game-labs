--!strict
-- The cat. For somebody big it is sweet. When you are small and carry something, it hunts, and always shows it first:
-- it looks, it runs closer, it crouches and wiggles, it leaps. It aims where you are running to, and everybody sees the spot.
-- Shortly before the leap the spot stands still: whoever turns or stops then gets away, whoever runs straight on does not.
-- It takes the thing, never you, and carries it to its basket.
local Room = require("./Room")

local Cat = {}

export type Prey = {
	id: number,
	x: number,
	y: number,
	z: number,
	vx: number,
	vz: number,
	h: number,
	holds: boolean,
	loud: number, -- 1 = quiet thing, more = the cat notices it further away
	safe: boolean, -- on a running train, in the town, in somebody's hand
}
export type Cat = {
	state: string, -- sleep, wake, walk, sit, run, crouch, leap, land, carry, nap, purr
	left: number, -- seconds left in this state
	x: number,
	y: number,
	z: number,
	yaw: number, -- where it looks: 0 = +x
	path: { number },
	node: number,
	target: number?,
	notice: number, -- 0..1 how sure it is that it saw something
	ax: number, -- where the leap goes
	az: number,
	fx: number, -- where it began
	fz: number,
	lost: number,
	wakeAt: number?,
	rest: number, -- seconds without hunting after it caught or missed something
	soft: number, -- 1 in somebody's first evening, 0 from the third: it ducks longer and naps longer
	caught: number, -- how often it got something this evening: every time it naps longer
}

-- places it walks between: { x, z, neighbours }
local N = {
	{ 146, 132, { 2 } },
	{ 180, 118, { 1, 3, 4 } },
	{ 150, 56, { 2, 5 } },
	{ 206, 82, { 2, 5, 6 } },
	{ 176, 46, { 3, 4 } },
	{ 233, 70, { 4, 7 } },
	{ 257, 70, { 6, 8 } },
	{ 284, 80, { 7, 9, 10 } },
	{ 290, 124, { 8, 11 } },
	{ 350, 92, { 8, 12 } },
	{ 356, 132, { 9, 12 } },
	{ 404, 126, { 10, 11, 13 } },
	{ 424, 156, { 12 } }, -- in front of the little door: every cat's favourite place
}
Cat.Watch = 13
Cat.Home = 5
Cat.Wake = 10 -- it wakes when somebody is smaller than this
Cat.Small = 7 -- and hunts whoever is smaller than this
Cat.Nap = 14
Cat.Soft = 60 -- and so much longer for beginners
Cat.Tired = 7 -- so much longer after every theft, so nobody loses the same thing for ever
Cat.Sees = 115
Cat.Hears = 26
Cat.Leap = 34 -- it leaps from this far
Cat.Wiggle = 1.25
Cat.Lock = 0.55 -- so long before the leap the spot stands still: time to see it and to turn
Cat.Lead = 0.75 -- it aims this many seconds ahead of you
Cat.Paw = 4.4 -- and gets whoever is this near to the spot
Cat.Eye = 7

function Cat.new(): Cat
	return {
		state = "sleep",
		left = 0,
		x = Room.Bed.x,
		y = Room.Bed.y,
		z = Room.Bed.z,
		yaw = -math.pi / 2,
		path = {},
		node = 1,
		target = nil,
		notice = 0,
		ax = 0,
		az = 0,
		fx = 0,
		fz = 0,
		lost = 0,
		wakeAt = nil,
		rest = 0,
		caught = 0,
		soft = 0,
	}
end

local function route(from: number, to: number): { number }
	local prev: { [number]: number } = { [from] = 0 }
	local q = { from }
	local i = 1
	while q[i] and not prev[to] do
		for _, n in N[q[i]][3] :: { number } do
			if not prev[n] then
				prev[n] = q[i]
				table.insert(q, n)
			end
		end
		i += 1
	end
	local out = {}
	local at = to
	while at ~= from do
		table.insert(out, 1, at)
		at = prev[at]
	end
	return out
end

local function nearest(c: Cat, w: Room.World): number
	local best, bd = 1, math.huge
	for i, n in N do
		local x, z = n[1] :: number, n[2] :: number
		local d = (x - c.x) ^ 2 + (z - c.z) ^ 2
		if d < bd and (d < 400 or Room.clear(w, c.x, Cat.Eye, c.z, x, Cat.Eye, z)) then
			best, bd = i, d
		end
	end
	return best
end

local function turn(c: Cat, yaw: number, by: number)
	local d = (yaw - c.yaw + math.pi) % (2 * math.pi) - math.pi
	c.yaw += math.clamp(d, -by, by)
end

local function go(c: Cat, x: number, z: number, v: number, dt: number): boolean
	local dx, dz = x - c.x, z - c.z
	local d = math.sqrt(dx * dx + dz * dz)
	if d < v * dt + 0.1 then
		c.x, c.z = x, z
		return true
	end
	turn(c, math.atan2(dz, dx), 7 * dt)
	c.x += dx / d * v * dt
	c.z += dz / d * v * dt
	return false
end

local function visible(c: Cat, w: Room.World, p: Prey): boolean
	if p.safe or not p.holds or p.h >= Cat.Small or p.y > 16 then
		return false
	end
	local dx, dz = p.x - c.x, p.z - c.z
	local d = math.sqrt(dx * dx + dz * dz)
	local wool = Room.Wool
	if p.h < 4 and p.y < 1 and p.x > wool.x0 and p.x < wool.x1 and p.z > wool.z0 and p.z < wool.z1 and d > 9 then
		return false
	end
	local off = math.abs((math.atan2(dz, dx) - c.yaw + math.pi) % (2 * math.pi) - math.pi)
	if d > (if off < 1.25 then Cat.Sees else Cat.Hears) * p.loud then
		return false
	end
	return Room.clear(w, c.x, Cat.Eye, c.z, p.x, p.y + p.h * 0.75, p.z)
end

-- random = function returning 0..1. Returns the id of the player whose thing it just took.
function Cat.step(c: Cat, w: Room.World, prey: { Prey }, t: number, dt: number, random: () -> number): number?
	c.left -= dt
	c.rest = math.max(0, c.rest - dt)
	local s = c.state
	if s == "sleep" then
		local small = false
		for _, p in prey do
			small = small or (p.h < Cat.Wake and not p.safe)
		end
		if small and not c.wakeAt then
			c.wakeAt = t
		end
		if c.wakeAt and t >= c.wakeAt then
			c.state, c.left = "wake", 2.5
		end
		return nil
	elseif s == "wake" or s == "nap" then
		if c.left <= 0 then
			if c.y > 0 then
				c.x, c.y, c.z = N[1][1] :: number, 0, N[1][2] :: number
			end
			c.rest = if s == "nap" then 60 else 0 -- after a nap it goes back to its place first, and lets you be
			c.state, c.node = "walk", nearest(c, w)
			c.path = route(c.node, Cat.Watch) -- first of all to its favourite place
		end
		return nil
	elseif s == "purr" then
		if c.left <= 0 then
			c.state, c.path, c.node = "walk", {}, nearest(c, w)
		end
		return nil
	elseif s == "land" then
		if c.left <= 0 then
			c.state, c.path, c.node = "walk", {}, nearest(c, w)
			c.rest = 0.4
		end
		return nil
	elseif s == "leap" then
		local total = math.max(0.2, math.sqrt((c.ax - c.fx) ^ 2 + (c.az - c.fz) ^ 2) / 95)
		local u = math.clamp(1 - c.left / total, 0, 1)
		c.x, c.z = c.fx + (c.ax - c.fx) * u, c.fz + (c.az - c.fz) * u
		c.y = 5 * math.sin(u * math.pi)
		if u >= 1 then
			c.y = 0
			for _, p in prey do
				local d = math.sqrt((p.x - c.x) ^ 2 + (p.z - c.z) ^ 2)
				if p.id == c.target and p.holds and not p.safe and d < Cat.Paw and p.y < 6 then
					c.state, c.node = "carry", nearest(c, w)
					c.path = route(c.node, Cat.Home)
					table.insert(c.path, 1, c.node)
					c.target, c.notice = nil, 0
					return p.id
				end
			end
			c.state, c.left, c.target, c.notice = "land", 1.5, nil, 0
		end
		return nil
	elseif s == "carry" then
		local n = c.path[1]
		if n then
			if go(c, N[n][1] :: number, N[n][2] :: number, 44, dt) then
				table.remove(c.path, 1)
				c.node = n
			end
		elseif go(c, Room.Basket.x + 15, Room.Basket.z + 5, 30, dt) then
			c.state, c.left, c.rest = "nap", Cat.Nap + Cat.Tired * c.caught + Cat.Soft * c.soft, 3
			c.caught += 1
			c.yaw = math.pi / 2
		end
		return nil
	end

	-- awake and looking
	local best: Prey?, bd = nil, math.huge
	if c.rest <= 0 then
		for _, p in prey do
			if visible(c, w, p) then
				local d = (p.x - c.x) ^ 2 + (p.z - c.z) ^ 2
				if d < bd then
					best, bd = p, d
				end
			end
		end
	end
	local d = math.sqrt(bd)
	if s == "walk" or s == "sit" then
		if best then
			c.notice += dt / (0.45 + d / 110)
			turn(c, math.atan2(best.z - c.z, best.x - c.x), 3 * dt)
			if c.notice >= 1 then
				c.state, c.target, c.lost = "run", best.id, 0
			end
			return nil
		end
		c.notice = math.max(0, c.notice - dt * 0.6)
		if s == "sit" then
			turn(c, c.ax, 1.6 * dt)
			if random() < dt / 2.4 then
				c.ax = c.yaw + (random() - 0.5) * 4
			end
			if c.left <= 0 then
				local r = random()
				local to = if c.node == Cat.Watch
					then (if r < 0.4 then 9 elseif r < 0.75 then 10 else 4)
					else (if r < 0.85 then Cat.Watch else 10)
				c.state, c.path = "walk", route(c.node, to)
			end
			return nil
		end
		local n = c.path[1]
		if not n then
			c.rest = math.min(c.rest, 0.5)
			c.state, c.left = "sit", if c.node == Cat.Watch then 7 + 5 * random() else 1.5 + 2.5 * random()
			c.ax = c.yaw
		elseif go(c, N[n][1] :: number, N[n][2] :: number, 27, dt) then
			table.remove(c.path, 1)
			c.node = n
		end
		return nil
	end

	local p: Prey? = nil
	for _, q in prey do
		if q.id == c.target then
			p = q
		end
	end
	if s == "run" then
		if best and p and best.id == p.id then
			c.lost = 0
			c.ax, c.az = p.x, p.z
			if d < Cat.Leap then
				c.state, c.left = "crouch", Cat.Wiggle * (1 + 0.5 * c.soft)
				c.fx, c.fz = c.x, c.z
			end
		else
			c.lost += dt
		end
		local far = go(c, c.ax, c.az, 46, dt)
		if c.lost > 1.6 or (far and c.lost > 0) then
			c.state, c.left, c.target, c.notice = "sit", 2.4, nil, 0
			c.node = nearest(c, w)
			c.ax = c.yaw
		end
	elseif s == "crouch" then
		if not p or p.safe or not p.holds then
			c.state, c.left, c.target, c.notice = "sit", 1.5, nil, 0
			c.node = nearest(c, w)
			return nil
		end
		if c.left > Cat.Lock then
			c.ax, c.az = p.x + p.vx * Cat.Lead, p.z + p.vz * Cat.Lead
			turn(c, math.atan2(c.az - c.z, c.ax - c.x), 8 * dt)
		end
		if c.left <= 0 then
			local hidden = not Room.clear(w, c.x, Cat.Eye, c.z, p.x, p.y + p.h * 0.75, p.z)
			local dist = math.sqrt((c.ax - c.x) ^ 2 + (c.az - c.z) ^ 2)
			if hidden or dist > Cat.Leap * 1.7 then
				c.state, c.lost = "run", 0.8
				return nil
			end
			c.fx, c.fz = c.x, c.z
			c.state, c.left = "leap", math.max(0.2, dist / 95)
		end
	end
	return nil
end

function Cat.pet(c: Cat, t: number)
	if c.state == "sleep" then
		c.wakeAt = t + 45 -- a happy cat sleeps on
	elseif c.state ~= "carry" and c.state ~= "leap" then
		c.state, c.left, c.target, c.notice = "purr", 8, nil, 0
	end
end

return Cat
