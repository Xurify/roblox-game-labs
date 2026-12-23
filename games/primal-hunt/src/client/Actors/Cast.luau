--!strict
-- Everyone on stage. The server speaks eight times a second; the cast plays the frames in between.
local Players = game:GetService("Players")

local Client = script.Parent.Parent
local Beast = require(script.Parent.Beast)
local BeastMesh = require(script.Parent.BeastMesh)
local Hunter = require(script.Parent.Hunter)
local HunterMesh = require(script.Parent.HunterMesh)
local Wildlife = require(script.Parent.Wildlife)
local Scene = require(Client.World.Scene)
local State = require(Client.State)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared", 20) :: any
local Catalog = require(Shared.Sim.Catalog) :: any
local Layout = require(Shared.Sim.Layout) :: any

local v3 = Vector3.new
local exp = math.exp
local DELAY = 0.17 -- how far behind the last word we play

type Track = {
	kind: string, -- hunter | monster | wild
	id: string,
	key: string,
	rig: any,
	info: any,
	seen: number,
	t0: number,
	a: Vector3,
	t1: number,
	b: Vector3,
	pos: Vector3,
	vel: Vector3,
	yaw: number,
	user: number?,
	clawAt: number,
	podAt: number?,
	loading: boolean,
	mine: boolean,
}

local Cast = {}
Cast.tracks = {} :: { [string]: Track }
Cast.monsters = {} :: { [string]: Track }
Cast.lodge = {} :: { [Player]: Track }
Cast.me = nil :: Track?
Cast.feet = Vector3.zero
Cast.air = 0
Cast.view = { yaw = 0, aim = nil :: Vector3?, combat = false }
Cast.scripted = {} :: { [any]: (number, { BasePart }, { CFrame }) -> () }
Cast.hidden = false -- cinematics may hide my own rig
Cast.busy = {} :: { [string]: boolean } -- ids a cinematic is moving itself
Cast.onStep = nil :: ((Vector3, number, boolean) -> ())?

local folder = Instance.new("Folder")
folder.Name = "Cast"
folder.Parent = workspace
Cast.folder = folder

-- Trunks near a point, so bots slide around trees instead of walking through them.
local grid: { [number]: { any } } = {}
local function cell(x: number, z: number): number
	return (x // 28) * 4096 + (z // 28)
end
local function plant()
	for _, p in Scene.layout do
		local r = Layout.girth(p.kind, p.s, 2.5)
		if r > 0 or p.kind == "log" then
			for dx = -1, 1 do
				for dz = -1, 1 do
					local k = cell(p.x + dx * 28, p.z + dz * 28)
					grid[k] = grid[k] or {}
					table.insert(grid[k], { p.x, p.z, r, p, Scene.ground(p.x, p.z) })
				end
			end
		end
	end
end
-- True when a point is inside a trunk, boulder or stump. The camera asks before it backs up.
function Cast.solid(p: Vector3, pad: number): boolean
	for _, t in grid[cell(p.X, p.Z)] or {} do
		local dx, dz = p.X - t[1], p.Z - t[2]
		local far = dx * dx + dz * dz
		if far < 400 then
			local prop = t[4]
			if prop.kind == "log" then
				local c, s = math.cos(prop.r), math.sin(prop.r)
				local up = p.Y - t[5] - 1.5 * prop.s
				local across = dz * c - dx * s
				local fat = 2.5 * prop.s + pad
				if math.abs(dx * c + dz * s) < 10 * prop.s + pad and across * across + up * up < fat * fat then
					return true
				end
				continue
			end
			local r = Layout.girth(prop.kind, prop.s, p.Y - t[5])
			if r > 0 and far < (r + pad) ^ 2 then
				return true
			end
		end
	end
	return false
end

-- Trunks and boulders between the lens and what it looks at turn to smoke, and so does one it leans on.
local smoky: { [BasePart]: number } = {}
local wantSmoky: { [BasePart]: boolean } = {}
function Cast.unveil(eye: Vector3, focus: Vector3, dt: number, film: boolean?)
	table.clear(wantSmoky)
	local ray = v3(focus.X - eye.X, 0, focus.Z - eye.Z)
	local mag = ray.Magnitude
	if mag > 0.01 then
		local dir = ray / mag
		-- Measured at the lower end of the view: a lens above a stump still looks down through it.
		local low = math.min(eye.Y, focus.Y)
		for i = 0, math.min(3, mag // 24 + 1) do
			local p = eye + dir * math.min(mag, i * 24)
			for _, t in grid[cell(p.X, p.Z)] or {} do
				local prop = t[4]
				local part = prop.part
				if part and not wantSmoky[part] then
					local dx, dz = t[1] - eye.X, t[2] - eye.Z
					local wide = if prop.kind == "log" then 0 else Layout.girth(prop.kind, prop.s, low - t[5])
					local along = dx * dir.X + dz * dir.Z
					local off = math.abs(dx * dir.Z - dz * dir.X)
					local leaning = dx * dx + dz * dz < (wide * 1.35 + 2.6) ^ 2
					-- A film is about something large: a trunk standing right beside it still hides half of it.
					local between = along > 0
						and along < mag + (if film then wide * 0.5 else -wide * 0.6)
						and off < wide * (if film then 1.6 else 1.15)
					if wide > 0 and (leaning or between) then
						wantSmoky[part] = true
					end
				end
			end
		end
	end
	for part in wantSmoky do
		smoky[part] = smoky[part] or 0
	end
	if next(smoky) == nil then
		return
	end
	local k = 1 - math.exp(-dt * 14)
	for part, now in smoky do
		local to = if wantSmoky[part] then 0.86 else 0
		now += (to - now) * k
		if to == 0 and now < 0.02 then
			part.Transparency = 0
			smoky[part] = nil
		else
			part.Transparency = now
			smoky[part] = now
		end
	end
end

-- My own body thins out when the lens is nearly inside it, and leaves the picture for the drawing at the end.
local ghost = 0
function Cast.veil(eye: Vector3)
	local t = Cast.me
	if not (t and t.kind == "hunter" and t.rig) then
		return
	end
	local gap = (eye - t.pos - v3(0, 3.4, 0)).Magnitude
	local want = if State.place == "results" then 1 elseif gap < 6 then 0.75 else 0
	if want ~= ghost or t.rig.veiled ~= want then
		ghost = want
		t.rig.veiled = want
		t.rig:setShown(want)
	end
end

local function around(p: Vector3, body: number): Vector3
	for _, t in grid[cell(p.X, p.Z)] or {} do
		local dx, dz = p.X - t[1], p.Z - t[2]
		local need = t[3] + body
		local d = math.sqrt(dx * dx + dz * dz)
		if d < need and d > 0.01 then
			p = v3(t[1] + dx / d * need, p.Y, t[2] + dz / d * need)
		end
	end
	return p
end

function Cast.itemColor(id: string?): Color3?
	local item = id and Catalog.ById[id]
	return if item then State.color3(item.Color) else nil
end

local function mutationColor(name: string?): Color3?
	for _, m in State.Config.Mutations.List do
		if m.Id == name then
			return State.color3(m.Color)
		end
	end
	return nil
end
Cast.mutationColor = mutationColor

-- Where a character's soles are, and how high above anything solid.
local soleCache: { [Player]: { char: Model, hum: Humanoid?, root: BasePart? } } = {}
local function soles(player: Player): (Vector3?, boolean)
	local char = player.Character
	if not char then
		soleCache[player] = nil
		return nil, false
	end
	local entry = soleCache[player]
	if not entry or entry.char ~= char or not entry.hum or not entry.root then
		local hum = char:FindFirstChildOfClass("Humanoid")
		local rootInst = char:FindFirstChild("HumanoidRootPart")
		local root = if rootInst and rootInst:IsA("BasePart") then rootInst else nil
		entry = { char = char, hum = hum, root = root }
		soleCache[player] = entry
	end
	local hum, root = entry.hum, entry.root
	if not hum or not root or not root.Parent then
		soleCache[player] = nil
		return nil, false
	end
	local p = root.Position
	return v3(p.X, p.Y - hum.HipHeight - root.Size.Y / 2, p.Z), hum.FloorMaterial ~= Enum.Material.Air
end
Cast.soles = soles

local function blank(kind: string, id: string): Track
	return {
		kind = kind,
		id = id,
		key = "",
		rig = nil,
		info = nil,
		seen = os.clock(),
		t0 = 0,
		a = Vector3.zero,
		t1 = 0,
		b = Vector3.zero,
		pos = Vector3.zero,
		vel = Vector3.zero,
		yaw = 0,
		user = nil,
		clawAt = 0,
		loading = false,
		mine = false,
	}
end

local function feed(kind: string, id: string, info: any, x: number, z: number)
	local now = os.clock()
	local t = Cast.tracks[id]
	local at = Scene.at(x, z)
	if not t then
		t = blank(kind, id)
		t.a, t.b, t.pos = at, at, at
		t.t0, t.t1 = now - 0.1, now
		t.yaw = math.random() * 6
		Cast.tracks[id] = t
		if kind == "monster" then
			Cast.monsters[id] = t
		end
	else
		t.t0, t.a = t.t1, t.b
		t.t1, t.b = now, at
		if (t.a - t.b).Magnitude > 45 then
			t.a = at
			if (t.pos - at).Magnitude > 70 then
				t.pos = at
			end
		end
	end
	t.info = info
	t.seen = now
	t.user = info.user
end

local function drop(t: Track)
	if t.rig then
		t.rig:destroy()
		t.rig = nil
	end
	if t.kind == "monster" then
		Cast.monsters[t.id] = nil
	end
	if Cast.me == t then
		Cast.me = nil
	end
end

local function build(t: Track)
	local info = t.info
	local key
	if t.kind == "hunter" then
		key = info.role .. tostring(info.paint)
	elseif t.kind == "monster" then
		key = info.species .. info.stage .. tostring(info.mutation) .. tostring(info.skin)
	else
		key = info.kind
	end
	if t.key == key or t.loading or t.info.evolving then
		return
	end
	t.loading = true
	task.spawn(function()
		local rig: any
		local ground = Scene.ground
		if t.kind == "hunter" then
			rig = Hunter.new(info.role, folder, function(x: number, z: number): number
				local y = ground(x, z)
				-- On planks and steps the feet follow the body, not the soil under the floor.
				return if math.abs(t.pos.Y - y) > 0.5 then t.pos.Y else y
			end, Cast.itemColor(info.paint))
		elseif t.kind == "monster" then
			rig = (Beast :: any).new(
				info.species,
				info.stage,
				folder,
				ground,
				mutationColor(info.mutation) or Cast.itemColor(info.skin)
			)
			if info.scars then
				(rig :: any):scar(info.scars, info.worst)
			end
		else
			rig = Wildlife.new(info.kind, folder)
		end
		local grown = t.kind == "monster" and t.key ~= ""
		if t.rig then
			t.rig:destroy()
		end
		t.rig = rig
		t.key = key
		t.loading = false
		if t.kind == "monster" then
			(rig :: any):settle(t.pos, t.yaw)
			rig.onFoot = function(pos: Vector3, front: boolean)
				State.emit("footfall", { pos = pos, stage = info.stage, id = t.id, front = front })
			end
			if grown then
				(rig :: any):act("burst")
			end
		end
	end)
end

local function turn(from: number, to: number, k: number): number
	local d = (to - from + math.pi) % (2 * math.pi) - math.pi
	return from + d * k
end

function Cast.beast(id: string?): (any, Track?)
	if id ~= nil then
		local t = Cast.monsters[id]
		if t then
			return t.rig, t
		end
		return nil, nil
	end
	for _, t in Cast.monsters do
		return t.rig, t
	end
	return nil, nil
end

local function snapshot(snap: any)
	for _, h in snap.hunters do
		feed("hunter", h.id, h, h.x, h.z)
	end
	for _, m in snap.monsters do
		feed("monster", m.id, m, m.x, m.z)
	end
	local w = snap.wild
	for i = 1, #w, 5 do
		feed("wild", w[i], { kind = w[i + 1], dead = w[i + 4] == 2 }, w[i + 2], w[i + 3])
	end
	local now = os.clock()
	for id, t in Cast.tracks do
		if now - t.seen > 0.6 then
			drop(t)
			Cast.tracks[id] = nil
		end
	end
end

function Cast.clear()
	for id, t in Cast.tracks do
		drop(t)
		Cast.tracks[id] = nil
	end
	table.clear(Cast.monsters)
	Cast.me = nil
end

local parts: { BasePart } = {}
local cfs: { CFrame } = {}

local function drive(t: Track, dt: number, now: number)
	local info = t.info
	local mine = t.user == Players.LocalPlayer.UserId
	t.mine = mine
	local before = t.pos
	local air = 0
	local player = if t.user then Players:GetPlayerByUserId(t.user) else nil
	if player and (t.kind ~= "wild") then
		local at, grounded = soles(player)
		if at then
			local floor = Scene.ground(at.X, at.Z)
			if grounded and t.kind == "hunter" then
				t.pos = at
			else
				air = math.max(0, at.Y - floor)
				t.pos = v3(at.X, floor, at.Z)
				if not grounded and t.kind == "hunter" and before.Y - floor > 0.5 and at.Y > before.Y - 0.5 then
					-- Hopping on the lodge floor: keep measuring from the planks.
					t.pos = v3(at.X, before.Y, at.Z)
					air = math.max(0, at.Y - before.Y)
				end
			end
		end
	else
		local when = now - DELAY
		local span = math.max(t.t1 - t.t0, 0.05)
		local k = math.clamp((when - t.t0) / span, 0, 1.6)
		local goal = around(t.a:Lerp(t.b, k), if t.kind == "monster" then 1 + info.stage else 0.8)
		local p = t.pos:Lerp(goal, 1 - exp(-dt * 14))
		t.pos = v3(p.X, Scene.ground(p.X, p.Z), p.Z)
	end
	local v = (t.pos - before) / math.max(dt, 1e-3)
	if v.Magnitude < 160 then
		t.vel = t.vel:Lerp(v3(v.X, 0, v.Z), 1 - exp(-dt * 10))
	end
	local speed = t.vel.Magnitude
	if mine then
		Cast.me = t
		Cast.feet = t.pos
		Cast.air = air
	end
	if not t.rig then
		return
	end

	if t.kind == "hunter" then
		local aim: Vector3? = nil
		if mine then
			if Cast.view.combat then
				t.yaw = turn(t.yaw, Cast.view.yaw, 1 - exp(-dt * 16))
				aim = Cast.view.aim
			elseif speed > 1.5 then
				t.yaw = turn(t.yaw, math.atan2(-t.vel.X, -t.vel.Z), 1 - exp(-dt * 12))
			end
		else
			local prey = info.target and Cast.tracks[info.target]
			if prey and prey.rig then
				aim = if prey.kind == "monster" then prey.rig.headCF.Position else prey.pos + v3(0, 2, 0)
				local to = (aim :: Vector3) - t.pos
				t.yaw = turn(t.yaw, math.atan2(-to.X, -to.Z), 1 - exp(-dt * 9))
			elseif speed > 1.5 then
				t.yaw = turn(t.yaw, math.atan2(-t.vel.X, -t.vel.Z), 1 - exp(-dt * 9))
			end
		end
		local down = info.state == "downed" or info.state == "dead"
		t.rig:step(dt, {
			pos = t.pos,
			yaw = t.yaw,
			aim = aim,
			air = air,
			jet = air > 1.2 and State.gliding and mine or (not mine and air > 3),
			down = down,
		}, parts, cfs)
	elseif t.kind == "monster" then
		if mine and Cast.view.combat then
			t.yaw = turn(t.yaw, Cast.view.yaw, 1 - exp(-dt * 8))
		elseif State.coils[t.id] then
			local to = State.coils[t.id].at - t.pos
			t.yaw = turn(t.yaw, math.atan2(-to.X, -to.Z), 1 - exp(-dt * 12))
		elseif speed > 2 then
			t.yaw = turn(t.yaw, math.atan2(-t.vel.X, -t.vel.Z), 1 - exp(-dt * 7))
		end
		local look: Vector3? = nil
		if info.clawing then
			local best = 40
			for _, o in Cast.tracks do
				if o.kind == "hunter" and (o.pos - t.pos).Magnitude < best then
					best = (o.pos - t.pos).Magnitude
					look = o.pos + v3(0, 3, 0)
				end
			end
			if now > t.clawAt then
				t.clawAt = now + 0.75
				t.rig:act(if math.random() < 0.6 then "swipe" else "bite")
				State.emit("claw", { pos = t.pos, stage = info.stage, id = t.id })
			end
		end
		if not info.evolving then
			t.podAt = nil
		elseif t.podAt == nil then
			t.podAt = now
		end
		local hiding = info.burrowed and info.species == "Thornmaw"
		t.rig:step(dt, {
			pos = t.pos,
			yaw = t.yaw,
			speed = speed,
			eating = info.eating,
			held = info.staggered or info.trapped or info.evolving or info.slowed and speed < 3,
			stealth = info.stealth or (info.burrowed and info.species ~= "Thornmaw"),
			buried = hiding or info.evolving and now > (t.podAt or 0) + 0.7,
			look = look,
			air = air,
		}, parts, cfs)
	else
		if speed > 1.5 then
			t.yaw = turn(t.yaw, math.atan2(-t.vel.X, -t.vel.Z), 1 - exp(-dt * 8))
		end
		t.rig:step(dt, t.pos, t.yaw, speed, info.dead, parts, cfs)
	end
end

local me = Players.LocalPlayer

local userInMatch: { [number]: boolean } = {}
function Cast.step(dt: number)
	local now = os.clock()
	table.clear(parts)
	table.clear(cfs)
	table.clear(userInMatch)
	local eye = (workspace.CurrentCamera :: Camera).CFrame.Position
	table.clear(Scene.movers)
	if State.place ~= "yard" then
		for _, t in Cast.tracks do
			build(t)
			if t.user then
				userInMatch[t.user] = true
			end
			if not Cast.busy[t.id] then
				drive(t, dt, now)
			end
			if t.kind ~= "wild" and (t.pos - eye).Magnitude < 90 then
				local big = t.kind == "monster"
				table.insert(
					Scene.movers,
					{ pos = t.pos, r = if big then 4 + (t.info.stage or 1) * 2 else 2.5, heavy = big }
				)
			end
		end
	end
	-- Anyone standing around the lodge.
	for _, player in Players:GetPlayers() do
		local inTeam = userInMatch[player.UserId] == true
		local l = Cast.lodge[player]
		if inTeam or not player.Character then
			if l then
				drop(l)
				Cast.lodge[player] = nil
			end
		else
			local role = if player == me then State.mask() else (player:GetAttribute("Role") or "Warden") :: string
			if not l then
				l = blank("hunter", "lodge" .. player.UserId)
				Cast.lodge[player] = l
			end
			local worn = if player == me and State.profile then State.profile.equipped else nil
			l.user = player.UserId
			l.info = { role = role, state = "up", paint = worn and worn.HunterPaint, user = player.UserId }
			build(l)
			drive(l, dt, now)
			if l.rig then
				table.insert(Scene.movers, { pos = l.pos, r = 2.5, heavy = false })
			end
		end
	end
	for player, l in Cast.lodge do
		if not player.Parent then
			drop(l)
			Cast.lodge[player] = nil
		end
	end
	for _, fn in Cast.scripted do
		fn(dt, parts, cfs)
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Sculpt what the next minute needs before anyone sees it, sliced gently across frames.
local warmed = false
function Cast.warm()
	if warmed then
		return
	end
	warmed = true
	HunterMesh.get(State.mask(), true)
	Wildlife.sculpt(true)
	BeastMesh.get("Thornmaw", 1, true)
	for _, role in State.Config.RoleOrder do
		HunterMesh.get(role, true)
	end
	BeastMesh.get("Thornmaw", 2, true)
end

-- Sculpt a beast nobody has met yet, a piece at a time, while the players look at something else.
function Cast.expect(species: string)
	task.spawn(function()
		BeastMesh.get(species, 1, true)
	end)
end

function Cast.start()
	task.spawn(function()
		-- The forest is planted over many frames. Until it stands there is nothing to walk round or see through.
		while not Scene.ready do
			task.wait(0.1)
		end
		plant()
	end)
	State.on("snapshot", snapshot)
	State.on("joinedMatch", function()
		task.spawn(function()
			-- The first snapshot says which beast this is. Its later shapes and old wounds are sculpted
			-- quietly now, so the moment it evolves only has to put them on.
			local since = os.clock()
			while not (State.snap and #State.snap.monsters > 0) and os.clock() - since < 6 do
				task.wait(0.1)
			end
			local beasts = table.clone((State.snap and State.snap.monsters) or {})
			for stage = 1, 3 do
				for _, m in beasts do
					BeastMesh.get(m.species, stage, stage > 1)
					for zone, share in m.scars or {} do
						if share >= 0.08 or zone == m.worst then
							BeastMesh.wound(m.species, stage, zone, zone == m.worst)
							task.wait(0.05)
						end
					end
				end
			end
		end)
	end)
	State.on("returnedToLodge", Cast.clear)
end

return Cast
