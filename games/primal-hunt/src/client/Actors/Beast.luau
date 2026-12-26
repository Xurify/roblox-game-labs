--!strict
-- A living beast: plants its own feet, leans into turns, drags its tail, breathes, bites, roars and dies.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Combat = require(ReplicatedStorage.Shared.Sim.Combat)
local BeastMesh = require(script.Parent.BeastMesh)

local v3 = Vector3.new
local pi, sin, exp = math.pi, math.sin, math.exp

type Piece = { part: MeshPart, offset: CFrame, shown: number, glow: boolean }
type Foot = {
	leg: BeastMesh.Leg,
	home: Vector3, -- body space, on the ground
	hip: Vector3,
	at: Vector3,
	from: Vector3,
	to: Vector3,
	t: number, -- 1 when planted
	dur: number,
	pair: number,
	front: boolean,
	side: number,
	lift: number,
}
type Key = { number | { [string]: number } }

export type Input = {
	pos: Vector3, -- point on the ground
	yaw: number,
	speed: number,
	eating: boolean?,
	held: boolean?, -- staggered or trapped
	stealth: boolean?,
	buried: boolean?,
	look: Vector3?,
	air: number?, -- height above the ground while leaping
}

local Beast = {}
Beast.__index = Beast

-- Poses over time. Angles in radians, `y`/`z` in body heights. Springs smooth everything between keys.
local ACTIONS: { [string]: { any } } = {
	bite = {
		{ 0, { head = 0, jaw = 0 } },
		{ 0.13, { head = 0.5, jaw = 0.75, z = 0.16, y = 0.05 } },
		{ 0.24, { head = -0.45, jaw = 0.02, z = -0.42, y = -0.08, pitch = -0.1 } },
		{ 0.34, { head = -0.3, jaw = 0, z = -0.25 } },
		{ 0.55, { head = 0, jaw = 0.1 } },
	},
	swipe = {
		{ 0, {} },
		{ 0.16, { pitch = 0.16, roll = 0.14, paw = 0.9, head = 0.2, jaw = 0.4 } },
		{ 0.27, { pitch = -0.14, roll = -0.18, paw = -0.7, z = -0.25, jaw = 0.5 } },
		{ 0.5, { jaw = 0.1 } },
	},
	roar = {
		{ 0, {} },
		{ 0.25, { head = -0.35, y = -0.16, pitch = -0.08, jaw = 0.1 } },
		{ 0.6, { head = 0.62, jaw = 1, pitch = 0.2, y = 0.12, shake = 1 } },
		{ 1.5, { head = 0.5, jaw = 1.05, pitch = 0.17, y = 0.1, shake = 1 } },
		{ 1.95, { head = 0, jaw = 0.2 } },
	},
	pounce = {
		{ 0, {} },
		{ 0.18, { y = -0.3, pitch = -0.08, head = 0.25, z = 0.2 } },
		{ 0.34, { y = 0.1, pitch = 0.32, head = -0.1, jaw = 0.9, reach = 1 } },
		{ 0.62, { pitch = -0.2, jaw = 0.9, reach = 1 } },
		{ 0.78, { y = -0.28, pitch = -0.1, jaw = 0, head = -0.35 } },
		{ 1.05, {} },
	},
	coil = {
		{ 0, {} },
		{ 0.3, { y = -0.34, pitch = -0.1, z = 0.3, head = 0.12, jaw = 0.25 } },
		{ 1.1, { y = -0.44, pitch = -0.13, z = 0.46, head = 0.28, jaw = 0.6, shake = 0.7 } },
		{ 1.5, { y = -0.44, pitch = -0.13, z = 0.46, head = 0.28, jaw = 0.6, shake = 0.7 } },
		{ 1.7, {} },
	},
	fell = {
		{ 0, { y = -0.2, pitch = 0.1, head = 0.3, jaw = 0.8 } },
		{ 0.14, { y = 0.16, pitch = 0.42, roll = 0.2, head = 0.7, jaw = 1.1, reach = 0.7 } },
		{ 0.42, { y = -0.6, roll = 0.95, head = -0.35, jaw = 0.8, turn = 0.3 } },
		{ 0.56, { y = -0.52, roll = 0.8, head = -0.1, jaw = 0.6 } },
		{ 2, { y = -0.58, roll = 0.84, head = -0.2, jaw = 0.5, shake = 0.2 } },
		{ 2.6, {} },
	},
	breath = {
		{ 0, {} },
		{ 0.3, { head = 0.6, jaw = 0.2, z = 0.14, swell = 1 } },
		{ 0.45, { head = -0.18, jaw = 0.95, z = -0.12, turn = -0.35, swell = 0.4 } },
		{ 1.05, { head = -0.18, jaw = 0.95, z = -0.12, turn = 0.35 } },
		{ 1.3, {} },
	},
	hurt = {
		{ 0, {} },
		{ 0.07, { roll = 0.13, head = 0.35, turn = 0.3, y = -0.07, jaw = 0.5 } },
		{ 0.3, {} },
	},
	knock = {
		{ 0, {} },
		{ 0.12, { roll = 0.4, y = -0.35, head = 0.5, jaw = 0.8, turn = 0.4 } },
		{ 1.6, { roll = 0.34, y = -0.42, head = -0.2, jaw = 0.5 } },
		{ 2.2, {} },
	},
	burst = {
		{ 0, { y = -0.5, head = -0.6, pitch = -0.2 } },
		{ 0.25, { y = 0.1, head = 0.2, pitch = 0.3, jaw = 0.6, reach = 0.6 } },
		{ 0.6, { head = 0.68, jaw = 1.1, pitch = 0.26, y = 0.14, shake = 1 } },
		{ 1.9, { head = 0.55, jaw = 1.1, pitch = 0.2, y = 0.1, shake = 1 } },
		{ 2.4, {} },
	},
	die = {
		{ 0, {} },
		{ 0.2, { head = 0.7, jaw = 1.1, pitch = 0.24, y = 0.06, shake = 0.6 } },
		{ 0.9, { head = 0.4, jaw = 0.8, pitch = 0.1, y = -0.12, roll = 0.12 } },
		{ 1.5, { head = -0.5, jaw = 0.4, y = -0.62, roll = 0.62, pitch = -0.1 } },
		{ 99, { head = -0.5, jaw = 0.35, y = -0.66, roll = 0.66, pitch = -0.1 } },
	},
}
local CHANNELS = { "head", "jaw", "z", "y", "pitch", "roll", "paw", "turn", "shake", "reach", "swell" }

local function solve(hip: Vector3, ankle: Vector3, a: number, b: number, pole: Vector3): (CFrame, CFrame)
	local to = ankle - hip
	local d = math.clamp(to.Magnitude, 0.05, (a + b) * 0.999)
	local dir = if to.Magnitude > 1e-3 then to.Unit else v3(0, -1, 0)
	ankle = hip + dir * d
	local x = (a * a - b * b + d * d) / (2 * d)
	local h = math.sqrt(math.max(a * a - x * x, 0))
	local out = pole - dir * pole:Dot(dir)
	out = if out.Magnitude > 1e-3 then out.Unit else v3(1, 0, 0)
	local knee = hip + dir * x + out * h
	return CFrame.lookAt(hip, knee, out), CFrame.lookAt(knee, ankle, out)
end
Beast.solve = solve

local function ease(t: number): number
	return t * t * (3 - 2 * t)
end

function Beast.new(species: string, stage: number, parent: Instance, ground: (number, number) -> number, tint: Color3?)
	local spec = BeastMesh.Specs[species][stage]
	local look = BeastMesh.Looks[species]
	local set = BeastMesh.get(species, stage)
	local model = Instance.new("Model")
	model.Name = species .. stage
	local self = setmetatable({}, Beast)
	self.model = model
	self.spec = spec
	self.look = look
	self.stage = stage
	self.species = species
	self.ground = ground
	self.k = spec.stand / 3.6
	self.time = math.random() * 10
	self.pos = Vector3.zero
	self.yaw = 0
	self.turn = 0
	self.vel = Vector3.zero
	self.root = CFrame.identity
	self.headCF = CFrame.identity
	self.mouth = Vector3.zero
	self.pose = {} :: { [string]: number }
	self.rate = {} :: { [string]: number }
	for _, c in CHANNELS do
		self.pose[c] = 0
		self.rate[c] = 0
	end
	self.action = nil :: string?
	self.actionAt = 0
	self.pawSide = 1
	self.alive = true
	self.fade = 0
	self.hit = 0
	self.hot = 0 -- how far its edge has turned to warning orange
	self.still = 0
	self.edge = Color3.new(1, 1, 1)
	self.placed = false
	self.sink = 0
	self.lookYaw = 0
	self.lookPitch = 0
	self.lean = 0
	self.pieces = {} :: { [string]: Piece }
	self.onFoot = nil :: ((Vector3, boolean) -> ())?

	local function add(name: string, template: MeshPart?, glow: boolean?)
		if not template then
			return
		end
		local part = template:Clone()
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = not glow and (name == "body" or name == "head")
		if tint and not glow then
			part.Color = Color3.new(1, 1, 1):Lerp(tint, 0.55)
		elseif tint and glow then
			part.Color = tint
		end
		part.Name = "Piece_" .. name
		part.Parent = model
		self.pieces[name] = {
			part = part,
			offset = CFrame.new((template:GetAttribute("Offset") :: Vector3?) or Vector3.zero),
			shown = 0,
			glow = glow == true,
		}
	end
	self.fit = add
	self.cuts = {} :: { string }
	self.sore = nil :: PointLight?
	add("body", set.body)
	add("head", set.head)
	add("jaw", set.jaw)
	add("headGlow", set.headGlow, true)
	add("bodyGlow", set.bodyGlow, true)
	for _, side in { "L", "R" } do
		add("frontUpper" .. side, set.frontUpper)
		add("frontLower" .. side, set.frontLower)
		add("frontFoot" .. side, set.frontFoot)
		add("backUpper" .. side, set.backUpper)
		add("backLower" .. side, set.backLower)
		add("backFoot" .. side, set.backFoot)
	end
	self.tail = {} :: { any }
	local size = 1
	for i = 1, spec.tail.count do
		add("tail" .. i, set.tail)
		local piece = self.pieces["tail" .. i]
		if piece then
			piece.part.Size *= size
			piece.offset = CFrame.new(piece.offset.Position * size)
		end
		self.tail[i] = { cf = CFrame.identity, len = spec.tail.seg * size, size = size }
		size *= 0.8
	end
	add("club", set.club)
	local club = self.pieces.club
	if club then
		local s = if spec.tail.club then 1 else size * 1.25
		club.part.Size *= s
		club.offset = CFrame.new(club.offset.Position * s)
	end
	add("wingL", set.wingL)
	add("wingR", set.wingR)

	-- The throat lights whatever it is about to eat.
	local head = self.pieces.head
	if head then
		local light = Instance.new("PointLight")
		light.Color = tint or look.glow
		light.Brightness = 1.4
		light.Range = math.min(10 + 9 * self.k, 44)
		light.Shadows = false
		light.Parent = head.part
		self.light = light
	end
	local rim = Instance.new("Highlight")
	rim.FillTransparency = 1
	rim.OutlineColor = (tint or look.glow):Lerp(Color3.new(1, 0.95, 0.85), 0.35)
	self.edge = rim.OutlineColor
	rim.OutlineTransparency = 0.3 -- moonlight on its edge, so it reads against black trunks
	rim.DepthMode = Enum.HighlightDepthMode.Occluded
	rim.Adornee = model
	rim.Parent = model
	self.rim = rim

	self.feet = {} :: { Foot }
	for i, front in { true, true, false, false } do
		local leg = if front then spec.front else spec.back
		local side = if i % 2 == 1 then -1 else 1
		local spread = leg.thick * 0.35
		self.feet[i] = {
			leg = leg,
			hip = v3(leg.hip.X * side, leg.hip.Y, leg.hip.Z),
			home = v3((leg.hip.X + spread) * side, 0, leg.hip.Z - (if front then 0.25 else -0.1) * self.k),
			at = Vector3.zero,
			from = Vector3.zero,
			to = Vector3.zero,
			t = 1,
			dur = 0.3,
			pair = if i == 1 or i == 4 then 1 else 2,
			front = front,
			side = side,
			lift = 0,
		}
	end
	model.Parent = parent
	return self
end

export type Beast = typeof(Beast.new("", 1, workspace, function(): number
	return 0
end))

-- Wear the wounds of earlier hunts. The worst one never closed: it glows, and hits there hurt more.
function Beast.scar(self: Beast, scars: { [string]: number }, worst: string?)
	for zone, share in scars do
		local open = zone == worst
		if share < 0.08 and not open then
			continue
		end
		local name = "wound_" .. zone
		self.fit(name, BeastMesh.wound(self.species, self.stage, zone, open), true)
		local piece = self.pieces[name]
		if not piece then
			continue
		end
		piece.part.Color = Color3.new(1, 1, 1)
		table.insert(self.cuts, zone)
		if open then
			local light = Instance.new("PointLight")
			light.Color = Color3.fromHex("FFB43A")
			light.Range = 7 + 5 * self.k
			light.Brightness = 2
			light.Shadows = false
			light.Parent = piece.part
			self.sore = light
			local drip = Instance.new("ParticleEmitter")
			drip.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			drip.Color = ColorSequence.new(Color3.fromHex("FFD36B"), Color3.fromHex("E4572E"))
			drip.LightEmission = 1
			drip.Size = NumberSequence.new(0.34 * self.k, 0)
			drip.Lifetime = NumberRange.new(0.7, 1.3)
			drip.Rate = 14
			drip.Speed = NumberRange.new(0.5, 2)
			drip.SpreadAngle = Vector2.new(180, 180)
			drip.Acceleration = v3(0, -9, 0)
			drip.Parent = piece.part
		end
	end
end

-- Hit-stop: the whole body hangs for a moment.
function Beast.hang(self: Beast, time: number)
	self.still = time
end

function Beast.act(self: Beast, name: string)
	if not self.alive and name ~= "die" then
		return
	end
	if name == "hurt" and self.action and self.action ~= "hurt" then
		return
	end
	if (self.action == "coil" or self.action == "fell") and (name == "swipe" or name == "bite") then
		return
	end
	if name == "die" then
		self.alive = false
	end
	if name == "swipe" then
		self.pawSide = -self.pawSide
	end
	self.action = name
	self.actionAt = self.time
end

function Beast.flash(self: Beast, k: number?)
	self.hit = math.max(self.hit, k or 1)
end

local function sample(keys: { any }, t: number, channel: string): number
	for i = #keys, 1, -1 do
		if t >= keys[i][1] then
			local a = keys[i][2][channel] or 0
			local nextKey = keys[i + 1]
			if not nextKey then
				return a
			end
			local b = nextKey[2][channel] or 0
			return a + (b - a) * ease(math.clamp((t - keys[i][1]) / (nextKey[1] - keys[i][1]), 0, 1))
		end
	end
	return 0
end

-- Snaps every foot under the body, for spawns and cuts.
function Beast.settle(self: Beast, pos: Vector3, yaw: number)
	self.pos, self.yaw = pos, yaw
	local base = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	for _, foot in self.feet do
		local p = base:PointToWorldSpace(foot.home)
		foot.at = v3(p.X, self.ground(p.X, p.Z), p.Z)
		foot.to, foot.from, foot.t = foot.at, foot.at, 1
	end
	for _, seg in self.tail do
		seg.cf = base * CFrame.Angles(0, pi, 0)
	end
	self.placed = true
end

function Beast.step(self: Beast, dt: number, o: Input, parts: { BasePart }, cfs: { CFrame })
	dt = math.min(dt, 0.1)
	self.still = math.max(0, self.still - dt)
	self.time += if self.still > 0 then dt * 0.04 else dt
	local spec, k, pose = self.spec, self.k, self.pose
	if not self.placed or (o.pos - self.pos).Magnitude > 60 * k then
		self:settle(o.pos, o.yaw)
	end
	local moved = (o.pos - self.pos) / math.max(dt, 1e-3)
	self.vel = self.vel:Lerp(v3(moved.X, 0, moved.Z), 1 - exp(-dt * 12))
	self.pos = o.pos
	local dyaw = (o.yaw - self.yaw + pi) % (2 * pi) - pi
	self.turn += (math.clamp(dyaw / math.max(dt, 1e-3), -4, 4) - self.turn) * (1 - exp(-dt * 8))
	self.yaw += dyaw
	local speed = self.vel.Magnitude

	-- Pose channels chase their keys.
	local keys = self.action and ACTIONS[self.action]
	local at = self.time - self.actionAt
	if keys and at > keys[#keys][1] then
		self.action = nil
		keys = nil
	end
	for _, c in CHANNELS do
		local goal = if keys then sample(keys, at, c) else 0
		if c == "head" and o.eating and self.alive then
			goal = -0.95 + 0.14 * sin(self.time * 9)
		elseif c == "jaw" and self.alive then
			if o.eating then
				goal = 0.35 + 0.35 * sin(self.time * 13)
			elseif not keys then
				goal = 0.07 + 0.05 * sin(self.time * 1.9) + math.clamp(speed / (30 * k), 0, 0.2)
			end
		elseif c == "y" and o.held and self.alive then
			goal = -0.2
		end
		local stiff = if c == "jaw" then 26 else 20
		pose[c] += (goal - pose[c]) * (1 - exp(-dt * stiff))
	end

	local base = CFrame.new(o.pos) * CFrame.Angles(0, o.yaw, 0)
	local air = o.air or 0
	self.sink += ((if o.buried then 1 else 0) - self.sink) * (1 - exp(-dt * 7))

	-- Feet. Diagonal pairs trade places; a foot steps when it falls too far behind.
	local stride = spec.stride
	local lead = self.vel * 0.5 * math.clamp(stride / math.max(speed, 6), 0.12, 0.5)
	local busy = { false, false }
	for _, f in self.feet do
		if f.t < 1 then
			busy[f.pair] = true
		end
	end
	for pair = 1, 2 do
		if not busy[3 - pair] and not busy[pair] and air < 0.5 then
			local far = 0
			for _, f in self.feet do
				if f.pair == pair then
					local want = base:PointToWorldSpace(f.home)
					far = math.max(far, (v3(want.X, 0, want.Z) - v3(f.at.X, 0, f.at.Z)).Magnitude)
				end
			end
			if far > stride * (if speed > 2 then 0.3 else 0.22) then
				busy[pair] = true
				for _, f in self.feet do
					if f.pair == pair then
						f.from, f.t = f.at, 0
						f.dur = math.clamp(stride * 0.62 / math.max(speed, 5), 0.1, 0.42)
					end
				end
			end
		end
	end
	local frontY, backY, sideY = 0, 0, 0
	for _, f in self.feet do
		local want = base:PointToWorldSpace(f.home) + lead
		local goal = v3(want.X, self.ground(want.X, want.Z), want.Z)
		f.lift = 0
		if air > 0.5 or pose.reach > 0.3 then
			-- In the air: front claws out, back legs trailing.
			local p = base:PointToWorldSpace(f.home + v3(0, 0, (if f.front then -1.1 else 0.9) * stride * 0.4))
			f.at = f.at:Lerp(
				v3(p.X, self.ground(p.X, p.Z) + air + (if f.front then 0.3 else 0.12) * spec.stand, p.Z),
				1 - exp(-dt * 18)
			)
			f.t, f.from, f.to = 1, f.at, f.at
		elseif f.t < 1 then
			f.t = math.min(f.t + dt / f.dur, 1)
			local e = ease(f.t)
			f.to = goal
			f.lift = sin(f.t * pi)
			f.at = f.from:Lerp(f.to, e) + v3(0, f.lift * (0.16 * spec.stand + 0.1 * math.min(speed * 0.1, k * 2)), 0)
			if f.t >= 1 and self.onFoot and self.sink < 0.5 then
				self.onFoot(f.at, f.front)
			end
		elseif f.at.Y > goal.Y + 0.4 then
			f.at = f.at:Lerp(v3(f.at.X, self.ground(f.at.X, f.at.Z), f.at.Z), 1 - exp(-dt * 20))
		end
		local y = f.at.Y - o.pos.Y
		if f.front then
			frontY += y / 2
		else
			backY += y / 2
		end
		sideY += y * f.side / 4
	end

	-- The body rides on its feet.
	local breathe = sin(self.time * (if self.stage == 3 then 1.3 else 2.1)) * 0.016
	local gallop = math.clamp(speed / (14 + 6 * k), 0, 1)
	local bob = sin(self.time * (7 + 5 / k)) * 0.05 * gallop
	self.lean += (math.clamp(self.turn * 0.1, -0.22, 0.22) * gallop - self.lean) * (1 - exp(-dt * 6))
	local pitch = math.atan2(frontY - backY, spec.front.hip.Z * -1 + spec.back.hip.Z) * 0.75 + pose.pitch + bob * 0.7
	local shake = if pose.shake > 0.1
		then v3(math.random() - 0.5, math.random() - 0.5, 0) * 0.045 * pose.shake * spec.stand
		else Vector3.zero
	local ride = (frontY + backY) / 2 * 0.8 + air
	local root = CFrame.new(
		o.pos + v3(0, ride + spec.stand * (1 + pose.y + breathe + bob - gallop * 0.07 - self.sink * 2.6), 0)
	) * CFrame.Angles(0, o.yaw, 0) * CFrame.new(shake + v3(0, 0, pose.z * spec.stand)) * CFrame.Angles(pitch, 0, 0) * CFrame.Angles(
		0,
		0,
		pose.roll * self.pawSide + self.lean - math.clamp(sideY / (4 * k), -0.2, 0.2)
	)
	self.root = root

	local function put(name: string, cf: CFrame)
		local piece = self.pieces[name]
		if piece then
			table.insert(parts, piece.part)
			table.insert(cfs, cf * piece.offset)
		end
	end
	put("body", root)
	put("bodyGlow", root)

	-- The head hunts: it turns toward what it wants, ahead of the body.
	local neck = root * CFrame.new(spec.head.at)
	local wantYaw, wantPitch = self.turn * 0.12, 0
	if o.look and self.alive and not o.eating then
		local rel = neck:PointToObjectSpace(o.look)
		if rel.Magnitude > 1 then
			wantYaw = math.clamp(math.atan2(-rel.X, -rel.Z), -0.95, 0.95)
			wantPitch = math.clamp(math.atan2(rel.Y, math.sqrt(rel.X ^ 2 + rel.Z ^ 2)), -0.7, 0.5)
		end
	elseif self.alive and speed < 2 then
		wantYaw = sin(self.time * 0.7) * 0.4 + sin(self.time * 1.7) * 0.12
	end
	self.lookYaw += (wantYaw - self.lookYaw) * (1 - exp(-dt * 7))
	self.lookPitch += (wantPitch - self.lookPitch) * (1 - exp(-dt * 7))
	local eatDrop = if o.eating then -spec.stand * 0.35 else 0
	local head = neck
		* CFrame.new(0, eatDrop * 0.6, eatDrop * 0.35)
		* CFrame.Angles(0, self.lookYaw + pose.turn, 0)
		* CFrame.Angles(self.lookPitch + pose.head - pitch * 0.5 + bob * -1.2, 0, sin(self.time * 1.1) * 0.03)
	self.headCF = head
	self.mouth = (head * CFrame.new(0, -0.08 * spec.head.len, -0.8 * spec.head.len)).Position
	put("head", head)
	put("headGlow", head)
	for _, zone in self.cuts do
		put("wound_" .. zone, if zone == "snout" then head else root)
	end
	local sore = self.sore :: PointLight?
	if sore then
		sore.Brightness = (1.6 + 1.4 * sin(self.time * 5) ^ 2) * (1 - self.fade)
	end
	put(
		"jaw",
		head
			* CFrame.new(0, -0.15 * spec.head.len, 0.02 * spec.head.len)
			* CFrame.Angles(-math.max(pose.jaw, 0) * 0.62, 0, 0)
	)

	-- Legs.
	for _, f in self.feet do
		local leg = f.leg
		local tag = (if f.front then "front" else "back")
		local side = if f.side < 0 then "L" else "R"
		local hip = root:PointToWorldSpace(f.hip)
		local ground = f.at
		local curl = f.lift * 0.7
		if f.front and f.side == self.pawSide and math.abs(pose.paw) > 0.03 then
			local up = math.max(pose.paw, 0)
			ground += root.LookVector * (0.25 - pose.paw * 0.35) * spec.stand * 0.9 + v3(
				0,
				(0.1 + up) * spec.stand * 0.75,
				0
			) + root.RightVector * -f.side * (0.5 - up) * spec.stand * 0.35
			curl = up
		end
		if self.sink > 0.05 then
			ground -= v3(0, self.sink * spec.stand * 2, 0)
		end
		if not self.alive then
			ground += (root:PointToWorldSpace(f.hip + v3(f.side * leg.upper * 0.8, -leg.lower * 0.3, 0)) - ground) * math.clamp(
				-pose.y * 0.7,
				0,
				0.5
			)
		end
		local footCF = CFrame.new(ground + v3(0, leg.ankle, 0))
			* CFrame.Angles(0, o.yaw + f.side * -0.12, 0)
			* CFrame.Angles(-curl * 0.9, 0, 0)
		footCF *= CFrame.new(0, 0, leg.back)
		local pole = root.LookVector * leg.knee
			+ root.UpVector * 0.25
			+ root.RightVector * f.side * (if f.front then 0.55 else 0.25)
		local upper, lower = solve(hip, footCF.Position, leg.upper, leg.lower, pole)
		put(tag .. "Upper" .. side, upper)
		put(tag .. "Lower" .. side, lower)
		put(tag .. "Foot" .. side, footCF.Rotation + (lower * CFrame.new(0, 0, -leg.lower)).Position)
	end

	-- Tail: each joint follows the one before it, a little late.
	local joint = root * CFrame.new(spec.tail.at)
	local dir = -root.LookVector * 1 + v3(0, -0.12 + 0.1 * gallop, 0)
	local up = root.UpVector
	for i, seg in self.tail do
		local sway = root.RightVector
			* sin(self.time * (2.2 + 4 * gallop) - i * 0.75)
			* (0.1 + 0.16 * gallop)
			* (i * 0.35)
		local lift = v3(0, i * 0.055, 0)
		local want = (dir + sway + lift - root.RightVector * self.turn * 0.05 * i).Unit
		local old = seg.cf.LookVector
		local follow = old:Lerp(want, 1 - exp(-dt * (15 - i * 1.6)))
		if follow.Magnitude > 0.05 then
			local start = joint.Position
			seg.cf = CFrame.lookAt(start, start + follow, up)
		end
		put("tail" .. i, seg.cf)
		joint = seg.cf * CFrame.new(0, 0, -seg.len * 0.92)
		dir = seg.cf.LookVector
	end
	put("club", joint)

	if spec.wings then
		local flap = if air > 0.5 or pose.reach > 0.3
			then sin(self.time * 16) * 0.7 + 0.35
			else 0.25 + sin(self.time * 1.8) * 0.07 + pose.shake * 0.7 + gallop * 0.12
		local folded = 1 - math.clamp(gallop * 0.4 + pose.shake + pose.reach, 0, 1)
		for _, side in { -1, 1 } do
			local at2 = v3(spec.front.hip.X * 0.6 * side, spec.body[5][3] * 0.85, spec.front.hip.Z + 0.6 * k)
			put(
				if side < 0 then "wingL" else "wingR",
				root * CFrame.new(at2) * CFrame.Angles(0, -side * folded * 0.75, side * flap) * CFrame.Angles(0.1, 0, 0)
			)
		end
	end

	-- Skin: hidden, struck, or plain.
	local fadeGoal = if o.stealth then 0.86 else 0
	self.fade += (fadeGoal - self.fade) * (1 - exp(-dt * 5))
	self.hit = math.max(self.hit - dt * 6, 0)
	for _, piece in self.pieces do
		if math.abs(piece.shown - self.fade) > 0.01 then
			piece.shown = self.fade
			piece.part.Transparency = self.fade
		end
	end
	local rim = self.rim :: Highlight
	rim.Enabled = self.fade < 0.5
	-- Far off it would be a dark blob between dark trunks, so its own glow lifts it out of them.
	local cam = workspace.CurrentCamera
	local camDist = if cam then (cam.CFrame.Position - o.pos).Magnitude else 0
	local fillT, outlineT = Combat.distantGlow(camDist, self.hit)
	rim.FillTransparency = fillT
	rim.FillColor = if self.hit > 0.1 then Color3.fromHex("FFE6C4") else self.edge
	rim.OutlineTransparency = outlineT
	local hot = if self.action == "coil" then math.clamp((self.time - self.actionAt) / 0.35, 0, 1) else 0
	self.hot += (hot - self.hot) * (1 - exp(-dt * 14))
	rim.OutlineColor = self.edge:Lerp(Color3.fromHex("FF6A2B"), self.hot)
	local light = self.light :: PointLight?
	if light then
		light.Brightness = (0.7 + pose.jaw * 1.3 + pose.swell * 3 + sin(self.time * 5) * 0.15)
			* (1 - self.fade)
			* (if self.alive then 1 else 0.2)
	end
end

function Beast.destroy(self: Beast)
	self.model:Destroy()
end

return Beast
