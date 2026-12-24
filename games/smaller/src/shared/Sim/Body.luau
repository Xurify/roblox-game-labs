--!strict
-- Your body at every size: walking, steps, jumping, climbing wool, wind, riding. One simple upright cylinder against
-- plain boxes, the same code for real and for simulated players. No physics engine: it cannot jitter or fall through.
local Room = require("./Room")
local Size = require("./Size")

local Body = {}

export type Pose = { x: number, z: number, dx: number, dz: number, v: number } -- something that moves on the floor; d = forward
export type Env = {
	t: number, -- seconds of the evening, for the wind
	weight: number, -- 0 = empty hands, 1 light, 2, 3 heavy
	wagon: Pose?,
	loco: Pose?,
	vac: Pose?,
}
export type Input = { x: number, z: number, jump: boolean, held: boolean }
export type Body = {
	x: number,
	y: number,
	z: number,
	vx: number,
	vy: number,
	vz: number,
	h: number,
	ground: boolean,
	climb: boolean,
	over: number, -- seconds left to get over the edge at the top of the wool
	ride: boolean,
	lf: number, -- place in the wagon: forward, sideways
	ls: number,
	coyote: number,
	buffer: number,
	stun: number,
	floor: string, -- what you stand on
	wind: number, -- 0..1 how hard it blows on you
	-- what happened in this step, for sounds and rules
	jumped: boolean,
	landed: number, -- speed of the landing, 0 if none
	bump: string?, -- "vac", "train"
}

Body.WagonFloor = 1.6
Body.WagonLong = 3.6
Body.WagonWide = 1.9
Body.VacR = 5.5
Body.VacH = 3

function Body.new(x: number, y: number, z: number, h: number): Body
	return {
		x = x,
		y = y,
		z = z,
		vx = 0,
		vy = 0,
		vz = 0,
		h = h,
		ground = true,
		climb = false,
		over = 0,
		ride = false,
		lf = 0,
		ls = 0,
		coyote = 0,
		buffer = 0,
		stun = 0,
		floor = "",
		wind = 0,
		jumped = false,
		landed = 0,
		bump = nil,
	}
end

function Body.speed(h: number, weight: number): number
	return Size.speed(h) * (1 - 0.1 * weight * Size.down(h))
end

local solids: { Room.Solid } = {}

-- pushes the circle out of the boxes that are in its way; true when it leans against wool
local function push(b: Body, r: number, allow: number, mx: number, mz: number): boolean
	local wool = false
	local lo, hi = b.y + allow + 1e-3, b.y + b.h * 0.98
	for _ = 1, 3 do
		local moved = false
		for _, s in solids do
			if s.y1 > lo and s.y0 < hi and (not s.minH or b.h > s.minH) and not (s.back and b.x > 243.5) then
				local nx, nz, deep = 0, 0, 0
				if s.r then
					local cx, cz = (s.x0 + s.x1) / 2, (s.z0 + s.z1) / 2
					local dx, dz = b.x - cx, b.z - cz
					local d = math.sqrt(dx * dx + dz * dz)
					deep = s.r + r - d
					if deep > 0 then
						if d < 1e-4 then
							dx, d = 1, 1
						end
						nx, nz = dx / d, dz / d
					end
				else
					local px, pz = math.clamp(b.x, s.x0, s.x1), math.clamp(b.z, s.z0, s.z1)
					local dx, dz = b.x - px, b.z - pz
					local d2 = dx * dx + dz * dz
					if d2 < r * r then
						if d2 > 1e-8 then
							local d = math.sqrt(d2)
							nx, nz, deep = dx / d, dz / d, r - d
						else -- the middle is inside: out by the nearest side
							local a, c = b.x - s.x0, s.x1 - b.x
							local e, f = b.z - s.z0, s.z1 - b.z
							local m = math.min(a, c, e, f)
							deep = m + r
							if m == a then
								nx = -1
							elseif m == c then
								nx = 1
							elseif m == e then
								nz = -1
							else
								nz = 1
							end
						end
					end
				end
				if deep > 0 then
					if s.climb and b.h < 12 and -(mx * nx + mz * nz) > 0.25 then
						wool = true
					end
					b.x += nx * deep
					b.z += nz * deep
					local into = b.vx * nx + b.vz * nz
					if into < 0 then
						b.vx -= nx * into
						b.vz -= nz * into
					end
					moved = true
				end
			end
		end
		if not moved then
			break
		end
	end
	return wool
end

local function under(b: Body, s: Room.Solid, r: number): boolean
	if s.r then
		local dx, dz = b.x - (s.x0 + s.x1) / 2, b.z - (s.z0 + s.z1) / 2
		return dx * dx + dz * dz < (s.r + r) * (s.r + r)
	end
	local dx, dz = b.x - math.clamp(b.x, s.x0, s.x1), b.z - math.clamp(b.z, s.z0, s.z1)
	return dx * dx + dz * dz < r * r
end

-- pushed aside by something on wheels
local function shove(b: Body, p: Pose, long: number, wide: number, r: number): boolean
	local rx, rz = b.x - p.x, b.z - p.z
	local f, s = rx * p.dx + rz * p.dz, -rx * p.dz + rz * p.dx
	if math.abs(f) < long + r and math.abs(s) < wide + r then
		local side = if s >= 0 then 1 else -1
		local to = side * (wide + r)
		b.x += -p.dz * (to - s)
		b.z += p.dx * (to - s)
		return true
	end
	return false
end

local function ride(b: Body, inp: Input, dt: number, p: Pose, speed: number, jumpV: number, g: number)
	local f = inp.x * p.dx + inp.z * p.dz
	local s = -inp.x * p.dz + inp.z * p.dx
	local k = 1 - math.exp(-12 * dt)
	b.vx += (f * speed - b.vx) * k -- while riding, vx and vz are forward and sideways in the wagon
	b.vz += (s * speed - b.vz) * k
	b.lf = math.clamp(b.lf + b.vx * dt, -Body.WagonLong + 0.3, Body.WagonLong - 0.3)
	b.ls += b.vz * dt
	local onFloor = b.y <= Body.WagonFloor + 1e-3
	if onFloor and b.buffer > 0 then
		b.vy, b.buffer, b.jumped, onFloor = jumpV, 0, true, false
	end
	if not onFloor or b.vy > 0 then
		b.vy -= g * dt
		b.y += b.vy * dt
		if b.y <= Body.WagonFloor and b.vy <= 0 then
			b.landed = -b.vy
			b.y, b.vy = Body.WagonFloor, 0
		end
	end
	b.ground = b.y <= Body.WagonFloor + 1e-3
	b.floor = "wagon"
	b.x = p.x + p.dx * b.lf - p.dz * b.ls
	b.z = p.z + p.dz * b.lf + p.dx * b.ls
	if math.abs(b.ls) > Body.WagonWide then -- off over the side
		local vf, vs = b.vx, b.vz
		b.ride = false
		b.vx = p.dx * (vf + p.v * 0.5) - p.dz * vs
		b.vz = p.dz * (vf + p.v * 0.5) + p.dx * vs
		b.ground = false
	end
end

local function once(b: Body, inp: Input, dt: number, w: Room.World, env: Env)
	local h = b.h
	local r, step = Size.radius(h), Size.step(h)
	local speed = Body.speed(h, env.weight)
	local lift = Size.jump(h) * (1 - 0.11 * env.weight * Size.down(h))
	local air = Size.air(h)
	local jumpV, g = 4 * lift / air, 8 * lift / (air * air)
	b.buffer = math.max(0, b.buffer - dt)
	b.coyote = math.max(0, b.coyote - dt)
	b.wind = 0

	if b.ride then
		local p = env.wagon
		if p and h < 4.4 then
			ride(b, inp, dt, p, speed, jumpV, g)
			if b.ride then
				return
			end
		else
			b.ride = false
		end
	end

	local small = h < 6
	local wool = Room.Wool
	local inWool = b.y < 1 and h < 7 and b.x > wool.x0 and b.x < wool.x1 and b.z > wool.z0 and b.z < wool.z1
	if inWool then
		speed *= 0.84
	end
	-- walking
	local k = 1 - math.exp(-(if b.ground then 13 else 6) * dt)
	b.vx += (inp.x * speed - b.vx) * k
	b.vz += (inp.z * speed - b.vz) * k
	b.x += b.vx * dt
	b.z += b.vz * dt
	if small then
		for _, wind in Room.Winds do
			if
				b.x > wind.x0
				and b.x < wind.x1
				and b.z > wind.z0
				and b.z < wind.z1
				and b.y >= wind.y0
				and b.y < wind.y1
			then
				local s = Room.blow(wind, env.t)
				if s > 0 then
					local v = wind.push * s * (2 / h) ^ 0.35
					b.x += wind.dx * v * dt
					b.z += wind.dz * v * dt
					b.wind = s
				end
			end
		end
	end
	if h < 9 and b.y < 2.4 then
		for _, p in { env.loco or false, env.wagon or false } :: { any } do
			if p and not (p == env.wagon and h < 4.4 and b.y > Body.WagonFloor - step) then
				if shove(b, p, 4.2, 2, r) then
					b.bump = "train"
				end
			end
		end
	end
	local onVac = false
	local vac = env.vac
	if vac and h < 9 then
		local dx, dz = b.x - vac.x, b.z - vac.z
		local d = math.sqrt(dx * dx + dz * dz)
		if d < Body.VacR + r and b.y < Body.VacH + 0.1 then
			if b.y > Body.VacH - step then
				onVac = d < Body.VacR + r * 0.5
			else
				local to = Body.VacR + r + 0.05
				if d < 1e-3 then
					dx, d = 1, 1
				end
				b.x, b.z = vac.x + dx / d * to, vac.z + dz / d * to
				b.bump = "vac"
			end
		end
	end

	w:near(b.x, b.z, r + 1, solids)
	local pushing = inp.x ~= 0 or inp.z ~= 0
	b.over = if pushing then math.max(0, b.over - dt) else 0
	local allow = if b.ground or b.climb or b.over > 0 then step else step * 0.5
	local lean = push(b, r, allow, inp.x, inp.z)
	if b.climb and not lean and pushing then
		b.over = 0.3
	end
	b.climb = lean and b.stun <= 0

	-- up and down
	local was = b.ground
	local ceiling = math.huge
	local floor, on = 0, if inWool then "carpet" elseif b.x < 240 then "wood" else "tiles"
	for _, s in solids do
		if not s.climb and (not s.minH or h > s.minH) then
			if s.y1 <= b.y + allow + 1e-3 then
				if s.y1 > floor and under(b, s, r * 0.6) then
					floor, on = s.y1, s.kind
				end
			elseif s.y0 >= b.y + h * 0.9 and s.y0 < ceiling and under(b, s, r * 0.9) then
				ceiling = s.y0
			end
		end
	end
	if onVac and vac and Body.VacH > floor then
		floor, on = Body.VacH, "vacuum"
		if b.ground then
			b.x += vac.dx * vac.v * dt
			b.z += vac.dz * vac.v * dt
		end
	end
	if b.climb then
		b.vy = 5.6 * math.sqrt(h / 2) * (1 - 0.14 * env.weight)
		b.y = math.min(b.y + b.vy * dt, math.max(b.y, ceiling - h))
		b.ground = false
		b.coyote = 0.1
	else
		if b.buffer > 0 and (b.ground or b.coyote > 0) and b.stun <= 0 then
			b.vy = jumpV
			b.buffer, b.coyote = 0, 0
			b.ground, b.jumped = false, true
		end
		if b.ground and b.y - floor <= step * 1.05 then
			b.y, b.vy = floor, 0
		else
			if b.over > 0 then
				b.vy = 0
			else
				b.vy -= g * (if b.vy > 0 and not inp.held then 1.9 else 1) * dt
			end
			b.vy = math.max(b.vy, -1.9 * jumpV)
			local y = b.y + b.vy * dt
			if b.vy > 0 and y + h > ceiling then
				y, b.vy = math.max(b.y, ceiling - h), 0
			end
			if y <= floor and b.vy <= 0 then
				b.over = 0
				b.landed = math.max(b.landed, -b.vy)
				y, b.vy = floor, 0
				b.ground = true
			else
				b.ground = false
			end
			b.y = y
		end
	end
	if was and not b.ground and not b.jumped and not b.climb then
		b.coyote = 0.1
	end
	if b.ground then
		b.floor = on
	end

	-- into the wagon
	local p = env.wagon
	if p and h < 3.8 and b.y > Body.WagonFloor - step and b.y < Body.WagonFloor + 1 and b.vy <= 0 then
		local rx, rz = b.x - p.x, b.z - p.z
		local f, s = rx * p.dx + rz * p.dz, -rx * p.dz + rz * p.dx
		if math.abs(f) < Body.WagonLong and math.abs(s) < Body.WagonWide then
			b.ride = true
			b.lf, b.ls, b.vy = f, s, 0
			b.vx, b.vz = b.vx * p.dx + b.vz * p.dz, -b.vx * p.dz + b.vz * p.dx
			b.y = math.max(b.y, Body.WagonFloor)
		end
	end
end

function Body.step(b: Body, inp: Input, dt: number, w: Room.World, env: Env)
	b.jumped, b.landed, b.bump = false, 0, nil
	if inp.jump then
		b.buffer = 0.13
	end
	local i = inp
	if b.stun > 0 then
		b.stun -= dt
		i = { x = 0, z = 0, jump = false, held = false }
	end
	local fast = math.max(Size.speed(b.h), math.abs(b.vy)) * dt
	local n = math.clamp(math.ceil(fast / (Size.radius(b.h) * 0.6)), 1, 8)
	for _ = 1, n do
		once(b, i, dt / n, w, env)
	end
end

-- the train or the vacuum shoved you out of a place that is not free: used after a teleport
function Body.free(b: Body, w: Room.World)
	w:near(b.x, b.z, Size.radius(b.h) + 1, solids)
	push(b, Size.radius(b.h), Size.step(b.h), 0, 0)
end

return Body
