--!strict
-- Crowd brain shared by NPCs, bot spies and the player's loiter autopilot.
-- Every walker runs the same schedule: pick a room (role-gated, mostly local), pick a
-- free POI slot, walk the nav graph there at a sampled pace, pause for a log-normal
-- dwell. A spy on autopilot is "just another agent" with a leash, which is why the
-- signature spec can show its motion statistics match the crowd's.
-- Pure: nav data, randomness and tunables are injected. No Roblox globals.

export type Role = "guest" | "staff" | "security" | "vip"
export type Zone = "public" | "staff" | "security" | "vip"
export type State = "walk" | "pause" | "flee" | "stun" | "hold"

-- Mirrors Maps.Nav (structurally); injected so this module requires nothing.
export type NavNode = { x: number, y: number, z: number, room: string, kind: string }
export type NavSlot = { x: number, y: number, z: number, lookX: number, lookZ: number }
export type NavRoom = {
	index: number,
	id: string,
	zone: Zone,
	floor: number,
	kind: string,
	center: number,
	cx: number,
	cy: number,
	cz: number,
	slots: { NavSlot },
	spreadX: number?,
	spreadZ: number?,
	neighbors: { number },
}
export type Nav = {
	nodes: { NavNode },
	nextHop: { { number } },
	dist: { { number } },
	rooms: { NavRoom },
	roomById: { [string]: NavRoom },
}

export type Tuning = {
	speedMean: number,
	speedSd: number,
	speedMin: number,
	speedMax: number,
	pauseMedian: number,
	pauseSigma: number,
	pauseMin: number,
	pauseMax: number,
	arriveRadius: number,
	fleeSpeed: number,
	fleeSeconds: number,
	stayChance: number,
	neighborChance: number,
}

export type Agent = {
	id: number,
	role: Role,
	kind: string, -- "npc" | "spy"
	x: number,
	y: number,
	z: number,
	room: number,
	state: State,
	speed: number,
	timer: number,
	path: { number },
	pathAt: number,
	onFinal: boolean,
	fx: number,
	fy: number,
	fz: number,
	wx: number,
	wy: number,
	wz: number,
	lookX: number,
	lookZ: number,
	serial: number, -- bumps whenever the waypoint changes (server re-issues MoveTo)
	slotRoom: number,
	slotIdx: number,
	leash: { [number]: boolean }?,
	stuckT: number,
	lastD: number,
	stuckCount: number,
	snap: boolean, -- server should teleport to the waypoint (hopelessly stuck)
}

export type Crowd = {
	nav: Nav,
	rand: () -> number,
	tun: Tuning,
	integrate: boolean,
	agents: { Agent },
	byId: { [number]: Agent },
	nextId: number,
	taken: { { number } }, -- [roomIndex][slotIndex] -> agent id or 0
	allRooms: { number },
	toastRoom: number,
	spareNormal: number?,
}

local Crowd = {}

function Crowd.tuning(
	movement: {
		NpcSpeedMean: number,
		NpcSpeedSd: number,
		NpcSpeedMin: number,
		NpcSpeedMax: number,
		PauseMedian: number,
		PauseSigma: number,
		PauseMin: number,
		PauseMax: number,
	},
	crowd: { ArriveRadius: number, FleeSpeed: number, FleeSeconds: number }
): Tuning
	return {
		speedMean = movement.NpcSpeedMean,
		speedSd = movement.NpcSpeedSd,
		speedMin = movement.NpcSpeedMin,
		speedMax = movement.NpcSpeedMax,
		pauseMedian = movement.PauseMedian,
		pauseSigma = movement.PauseSigma,
		pauseMin = movement.PauseMin,
		pauseMax = movement.PauseMax,
		arriveRadius = crowd.ArriveRadius,
		fleeSpeed = crowd.FleeSpeed,
		fleeSeconds = crowd.FleeSeconds,
		stayChance = 0.4,
		neighborChance = 0.45,
	}
end

function Crowd.new(nav: Nav, rand: () -> number, tun: Tuning, integrate: boolean): Crowd
	local taken, allRooms = {}, {}
	for i, room in nav.rooms do
		taken[i] = table.create(#room.slots, 0)
		allRooms[i] = i
	end
	return {
		nav = nav,
		rand = rand,
		tun = tun,
		integrate = integrate,
		agents = {},
		byId = {},
		nextId = 1,
		taken = taken,
		allRooms = allRooms,
		toastRoom = 0,
		spareNormal = nil,
	}
end

local function normal(c: Crowd): number
	local spare = c.spareNormal
	if spare then
		c.spareNormal = nil
		return spare
	end
	local u1 = math.max(c.rand(), 1e-12)
	local u2 = c.rand()
	local r = math.sqrt(-2 * math.log(u1))
	c.spareNormal = r * math.sin(2 * math.pi * u2)
	return r * math.cos(2 * math.pi * u2)
end

function Crowd.sampleSpeed(c: Crowd): number
	local t = c.tun
	return math.clamp(t.speedMean + t.speedSd * normal(c), t.speedMin, t.speedMax)
end

function Crowd.samplePause(c: Crowd): number
	local t = c.tun
	return math.clamp(t.pauseMedian * math.exp(t.pauseSigma * normal(c)), t.pauseMin, t.pauseMax)
end

function Crowd.zoneAllowed(role: Role, zone: Zone): boolean
	if zone == "public" or role == "security" then
		return true
	end
	return (role == "staff" and zone == "staff") or (role == "vip" and zone == "vip")
end

local function allowed(a: Agent, room: NavRoom): boolean
	if not Crowd.zoneAllowed(a.role, room.zone) then
		return false
	end
	local leash = a.leash
	return leash == nil or leash[room.index] == true
end

local function preferWeight(role: Role, zone: Zone): number
	if zone ~= "public" and Crowd.zoneAllowed(role, zone) then
		return 2.5 -- staff linger in staff rooms, security patrols its own, vips their lounges
	end
	return 1
end

local function pickWeighted(c: Crowd, a: Agent, list: { number }, exclude: number): number
	local total = 0
	for _, idx in list do
		local room = c.nav.rooms[idx]
		if idx ~= exclude and allowed(a, room) then
			total += preferWeight(a.role, room.zone)
		end
	end
	if total <= 0 then
		return 0
	end
	local r = c.rand() * total
	for _, idx in list do
		local room = c.nav.rooms[idx]
		if idx ~= exclude and allowed(a, room) then
			r -= preferWeight(a.role, room.zone)
			if r <= 0 then
				return idx
			end
		end
	end
	return 0
end

function Crowd.pickRoom(c: Crowd, a: Agent): number
	local cur = c.nav.rooms[a.room]
	if c.toastRoom ~= 0 and a.role ~= "security" and a.leash == nil and c.rand() < 0.5 then
		local toast = c.nav.rooms[c.toastRoom]
		if allowed(a, toast) then
			return toast.index
		end
	end
	local r = c.rand()
	local pick = 0
	if r < c.tun.stayChance and allowed(a, cur) then
		pick = cur.index
	elseif r < c.tun.stayChance + c.tun.neighborChance then
		pick = pickWeighted(c, a, cur.neighbors, 0)
	end
	if pick == 0 then
		pick = pickWeighted(c, a, c.allRooms, cur.index)
	end
	if pick == 0 then
		pick = cur.index
	end
	return pick
end

local function releaseSlot(c: Crowd, a: Agent)
	if a.slotIdx ~= 0 then
		local row = c.taken[a.slotRoom]
		if row[a.slotIdx] == a.id then
			row[a.slotIdx] = 0
		end
		a.slotIdx = 0
		a.slotRoom = 0
	end
end

-- Choose a standing point in a room: a free POI slot if possible, else open floor.
local function chooseSpot(c: Crowd, a: Agent, roomIdx: number)
	local room = c.nav.rooms[roomIdx]
	releaseSlot(c, a)
	local n = #room.slots
	if n > 0 then
		local row = c.taken[roomIdx]
		for _ = 1, 4 do
			local i = math.floor(c.rand() * n) + 1
			if row[i] == 0 then
				row[i] = a.id
				a.slotRoom, a.slotIdx = roomIdx, i
				local s = room.slots[i]
				a.fx, a.fy, a.fz = s.x, s.y, s.z
				a.lookX, a.lookZ = s.lookX, s.lookZ
				return
			end
		end
	end
	local ox, oz
	if room.spreadX and room.spreadZ then
		ox, oz = (c.rand() * 2 - 1) * room.spreadX, (c.rand() * 2 - 1) * room.spreadZ
	else
		local ang = c.rand() * 2 * math.pi
		local rad = 3 + c.rand() * 4
		ox, oz = math.cos(ang) * rad, math.sin(ang) * rad
	end
	a.fx, a.fy, a.fz = room.cx + ox, room.cy, room.cz + oz
	a.lookX, a.lookZ = room.cx + ox * 2, room.cz + oz * 2
end

local function setWaypoint(a: Agent, x: number, y: number, z: number)
	a.wx, a.wy, a.wz = x, y, z
	a.serial += 1
	a.stuckT = 0
	a.lastD = math.huge
end

local function routeTo(c: Crowd, a: Agent, roomIdx: number)
	table.clear(a.path)
	a.pathAt = 1
	local nav = c.nav
	if roomIdx ~= a.room then
		local from = nav.rooms[a.room].center
		local to = nav.rooms[roomIdx].center
		table.insert(a.path, from)
		local cur, guard = from, 0
		while cur ~= to and nav.dist[cur][to] < math.huge and guard < 64 do
			cur = nav.nextHop[cur][to]
			table.insert(a.path, cur)
			guard += 1
		end
	end
	a.onFinal = false
	if #a.path > 0 then
		local node = nav.nodes[a.path[1]]
		a.pathAt = 2
		setWaypoint(a, node.x, node.y, node.z)
	else
		a.onFinal = true
		setWaypoint(a, a.fx, a.fy, a.fz)
	end
end

function Crowd.beginTrip(c: Crowd, a: Agent)
	local dest = Crowd.pickRoom(c, a)
	chooseSpot(c, a, dest)
	a.speed = Crowd.sampleSpeed(c)
	a.state = "walk"
	routeTo(c, a, dest)
end

local function startPause(c: Crowd, a: Agent, seconds: number?)
	a.state = "pause"
	a.timer = seconds or Crowd.samplePause(c)
end

-- Directed trip for a bot spy: walk the nav graph to a chosen point at a crowd-typical
-- speed (so the walk itself is no tell), then pause like anyone else on arrival.
function Crowd.goTo(c: Crowd, a: Agent, roomId: string, x: number, y: number, z: number, speed: number?)
	local room = c.nav.roomById[roomId]
	if not room then
		return
	end
	releaseSlot(c, a)
	a.fx, a.fy, a.fz = x, y, z
	a.lookX, a.lookZ = x + (x - a.x), z + (z - a.z)
	a.speed = speed or Crowd.sampleSpeed(c)
	a.state = "walk"
	routeTo(c, a, room.index)
end

local function arrive(c: Crowd, a: Agent)
	if a.onFinal then
		startPause(c, a, if a.state == "flee" then 1 + c.rand() * 2 else nil)
		return
	end
	local nav = c.nav
	local reached = nav.nodes[a.path[a.pathAt - 1]]
	if reached.kind ~= "door" then
		local r = nav.roomById[reached.room]
		if r then
			a.room = r.index
		end
	end
	if a.pathAt <= #a.path then
		local node = nav.nodes[a.path[a.pathAt]]
		a.pathAt += 1
		setWaypoint(a, node.x, node.y, node.z)
	else
		a.onFinal = true
		setWaypoint(a, a.fx, a.fy, a.fz)
	end
end

export type AddOptions = { kind: string?, leashHome: string?, x: number?, y: number?, z: number? }

function Crowd.add(c: Crowd, role: Role, roomId: string, opts: AddOptions?): Agent
	local room = c.nav.roomById[roomId] or c.nav.rooms[1]
	local o: AddOptions = opts or {}
	local a: Agent = {
		id = c.nextId,
		role = role,
		kind = o.kind or "npc",
		x = room.cx,
		y = room.cy,
		z = room.cz,
		room = room.index,
		state = "pause",
		speed = c.tun.speedMean,
		timer = 0,
		path = {},
		pathAt = 1,
		onFinal = true,
		fx = room.cx,
		fy = room.cy,
		fz = room.cz,
		wx = room.cx,
		wy = room.cy,
		wz = room.cz,
		lookX = room.cx,
		lookZ = room.cz + 1,
		serial = 0,
		slotRoom = 0,
		slotIdx = 0,
		leash = nil,
		stuckT = 0,
		lastD = math.huge,
		stuckCount = 0,
		snap = false,
	}
	c.nextId += 1
	table.insert(c.agents, a)
	c.byId[a.id] = a
	if o.x and o.y and o.z then
		a.x, a.y, a.z = o.x, o.y, o.z
		a.fx, a.fy, a.fz = o.x, o.y, o.z
	else
		chooseSpot(c, a, room.index)
		a.x, a.y, a.z = a.fx, a.fy, a.fz
	end
	if o.leashHome then
		Crowd.setLeash(c, a, o.leashHome)
	end
	startPause(c, a, c.rand() * 3)
	return a
end

function Crowd.remove(c: Crowd, a: Agent)
	releaseSlot(c, a)
	c.byId[a.id] = nil
	local i = table.find(c.agents, a)
	if i then
		table.remove(c.agents, i)
	end
end

-- Leash a walker to its home room plus the rooms one door or stair away.
function Crowd.setLeash(c: Crowd, a: Agent, homeId: string)
	local home = c.nav.roomById[homeId]
	if not home then
		a.leash = nil
		return
	end
	local leash = { [home.index] = true }
	for _, n in home.neighbors do
		leash[n] = true
	end
	a.leash = leash
end

function Crowd.setRole(a: Agent, role: Role)
	a.role = role
end

-- Server mode: the physical body moved; adopt its position (feet).
function Crowd.sync(a: Agent, x: number, y: number, z: number)
	a.x, a.y, a.z = x, y, z
end

function Crowd.hold(c: Crowd, a: Agent)
	releaseSlot(c, a)
	a.state = "hold"
end

-- Resume scheduling from wherever the agent stands now (e.g. autopilot takes over).
function Crowd.resume(c: Crowd, a: Agent, roomIdx: number?, pauseFirst: number?)
	if roomIdx then
		a.room = roomIdx
	end
	a.fx, a.fy, a.fz = a.x, a.y, a.z
	startPause(c, a, pauseFirst or 0)
end

function Crowd.stun(a: Agent, seconds: number)
	a.state = "stun"
	a.timer = seconds
end

-- Panic: walkers near (x, z) on this floor bolt to a neighbouring room.
function Crowd.alarm(c: Crowd, x: number, y: number, z: number, radius: number): number
	local count = 0
	local r2 = radius * radius
	for _, a in c.agents do
		if a.kind == "npc" and a.state ~= "stun" and math.abs(a.y - y) < 6 then
			local dx, dz = a.x - x, a.z - z
			if dx * dx + dz * dz <= r2 then
				count += 1
				local cur = c.nav.rooms[a.room]
				local best, bestD = cur.index, -1
				for _, n in cur.neighbors do
					local nr = c.nav.rooms[n]
					local ex, ez = nr.cx - x, nr.cz - z
					local d = ex * ex + ez * ez + c.rand() * 200
					if d > bestD then
						best, bestD = n, d
					end
				end
				chooseSpot(c, a, best)
				a.state = "flee"
				a.speed = c.tun.fleeSpeed
				a.timer = c.tun.fleeSeconds
				routeTo(c, a, best)
			end
		end
	end
	return count
end

function Crowd.setToast(c: Crowd, roomId: string?)
	local r = if roomId then c.nav.roomById[roomId] else nil
	c.toastRoom = if r then r.index else 0
end

function Crowd.countNear(c: Crowd, x: number, y: number, z: number, radius: number, role: Role?): number
	local n = 0
	local r2 = radius * radius
	for _, a in c.agents do
		if (role == nil or a.role == role) and a.state ~= "stun" and math.abs(a.y - y) < 6 then
			local dx, dz = a.x - x, a.z - z
			if dx * dx + dz * dz <= r2 then
				n += 1
			end
		end
	end
	return n
end

function Crowd.nearest(c: Crowd, x: number, y: number, z: number, radius: number, kind: string?): (Agent?, number)
	local best: Agent? = nil
	local bestD = radius * radius
	for _, a in c.agents do
		if (kind == nil or a.kind == kind) and math.abs(a.y - y) < 6 then
			local dx, dz = a.x - x, a.z - z
			local d = dx * dx + dz * dz
			if d <= bestD then
				best, bestD = a, d
			end
		end
	end
	return best, math.sqrt(bestD)
end

local function stepWalker(c: Crowd, a: Agent, dt: number)
	local arriveR = c.tun.arriveRadius
	if c.integrate then
		local budget = a.speed * dt
		for _ = 1, 4 do
			local dx, dy, dz = a.wx - a.x, a.wy - a.y, a.wz - a.z
			local d = math.sqrt(dx * dx + dy * dy + dz * dz)
			if budget >= d then
				a.x, a.y, a.z = a.wx, a.wy, a.wz
				budget -= d
				arrive(c, a)
				if a.state ~= "walk" and a.state ~= "flee" then
					return
				end
			else
				local k = budget / d
				a.x += dx * k
				a.y += dy * k
				a.z += dz * k
				return
			end
		end
		return
	end
	local dx, dz = a.wx - a.x, a.wz - a.z
	local dh = math.sqrt(dx * dx + dz * dz)
	local final = a.onFinal
	if dh <= (if final then arriveR else arriveR * 1.6) then
		a.stuckCount = 0
		arrive(c, a)
		return
	end
	if dh < a.lastD - 0.75 then
		a.lastD = dh
		a.stuckT = 0
	else
		a.stuckT += dt
		if a.stuckT > 2.5 then
			a.stuckCount += 1
			if a.stuckCount >= 3 then
				a.snap = true
				a.stuckCount = 0
			end
			arrive(c, a)
		end
	end
end

function Crowd.updateAgent(c: Crowd, a: Agent, dt: number)
	local state = a.state
	if state == "walk" then
		stepWalker(c, a, dt)
	elseif state == "flee" then
		a.timer -= dt
		stepWalker(c, a, dt)
	elseif state == "pause" then
		a.timer -= dt
		if a.timer <= 0 then
			Crowd.beginTrip(c, a)
		end
	elseif state == "stun" then
		a.timer -= dt
		if a.timer <= 0 then
			a.fx, a.fy, a.fz = a.x, a.y, a.z
			startPause(c, a, 1 + c.rand() * 2)
		end
	end
end

function Crowd.update(c: Crowd, dt: number)
	for _, a in c.agents do
		Crowd.updateAgent(c, a, dt)
	end
end

return Crowd
