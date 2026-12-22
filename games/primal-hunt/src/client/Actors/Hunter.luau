--!strict
-- A hunter in motion: strides that match the ground speed, a weapon that points where they look, a cloak that lags.
local HunterMesh = require(script.Parent.HunterMesh)
local Beast = require(script.Parent.Beast)

local v3 = Vector3.new
local pi, sin, exp = math.pi, math.sin, math.exp
local HIP = 2.72

export type Input = {
	pos: Vector3, -- ground point under the hunter
	yaw: number,
	aim: Vector3?,
	air: number?,
	jet: boolean?,
	down: boolean?,
	slow: boolean?,
}

local Hunter = {}
Hunter.__index = Hunter

local function spring(state: { number }, goal: number, freq: number, damp: number, dt: number): number
	local w = freq * 2 * pi
	state[2] += ((goal - state[1]) * w * w - state[2] * 2 * damp * w) * dt
	state[1] += state[2] * dt
	return state[1]
end

function Hunter.new(role: string, parent: Instance, ground: (number, number) -> number, paint: Color3?)
	local set = HunterMesh.get(role)
	local look = HunterMesh.Looks[role]
	local model = Instance.new("Model")
	model.Name = role
	local self = setmetatable({}, Hunter)
	self.model = model
	self.role = role
	self.look = look
	self.ground = ground
	self.time = math.random() * 9
	self.phase = 0
	self.pos = Vector3.zero
	self.vel = Vector3.zero
	self.placed = false
	self.pieces = {} :: { [string]: { part: MeshPart, offset: CFrame } }
	self.lift = { 0, 0 }
	self.capeA = { 0, 0 }
	self.capeB = { 0, 0 }
	self.capeSide = { 0, 0 }
	self.squat = { 0, 0 }
	self.recoil = 0
	self.aimK = 0
	self.downK = 0
	self.throwT = 9
	self.hit = 0
	self.root = CFrame.identity
	self.muzzle = Vector3.zero
	self.gunLook = Vector3.zAxis
	self.chest = Vector3.zero
	self.aimYaw = 0
	self.aimPitch = 0
	self.wasAir = 0

	local function add(name: string, template: MeshPart?)
		if not template then
			return
		end
		local part = template:Clone()
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = name == "torso" or name == "head"
		if paint and (name == "capeUpper" or name == "capeLower") then
			part.Color = paint
		elseif paint and (name == "torso" or name == "pack" or string.find(name, "Upper")) then
			part.Color = Color3.new(1, 1, 1):Lerp(paint, 0.7)
		end
		part.Parent = model
		self.pieces[name] =
			{ part = part, offset = CFrame.new((template:GetAttribute("Offset") :: Vector3?) or Vector3.zero) }
	end
	for _, name in { "torso", "head", "eyes", "pack", "weapon", "capeUpper", "capeLower" } do
		add(name, set[name])
	end
	for _, name in { "armUpper", "armLower", "legUpper", "legLower" } do
		add(name .. "L", set[name])
		add(name .. "R", set[name])
	end
	local rim = Instance.new("Highlight")
	rim.FillTransparency = 1
	rim.FillColor = Color3.fromHex("FF5A3C")
	rim.OutlineColor = look.trim
	rim.OutlineTransparency = 0.5
	rim.DepthMode = Enum.HighlightDepthMode.Occluded
	rim.Parent = model
	self.rim = rim

	local torso = self.pieces.torso
	self.flames = {} :: { ParticleEmitter }
	if torso then
		local lamp = Instance.new("PointLight")
		lamp.Color = look.glow:Lerp(Color3.fromHex("FFD9A0"), 0.6)
		lamp.Brightness = 0.7 -- four of them around one beast add up
		lamp.Range = 17
		lamp.Parent = torso.part
		for side = -1, 1, 2 do
			local at = Instance.new("Attachment")
			at.Position = v3(side * 0.33, 0.45, 0.72) - torso.offset.Position
			at.Parent = torso.part
			local fire = Instance.new("ParticleEmitter")
			fire.Texture = "rbxasset://textures/particles/fire_main.dds"
			fire.Color = ColorSequence.new(look.glow:Lerp(Color3.new(1, 1, 1), 0.5), look.glow)
			fire.LightEmission = 0.9
			fire.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.9),
				NumberSequenceKeypoint.new(0.4, 0.6),
				NumberSequenceKeypoint.new(1, 0.1),
			})
			fire.Lifetime = NumberRange.new(0.18, 0.32)
			fire.Speed = NumberRange.new(16, 24)
			fire.EmissionDirection = Enum.NormalId.Bottom
			fire.SpreadAngle = Vector2.new(9, 9)
			fire.Rate = 70
			fire.Transparency = NumberSequence.new(0.1, 1)
			fire.Enabled = false
			fire.Parent = at
			table.insert(self.flames, fire)
		end
	end
	model.Parent = parent
	return self
end

export type Hunter = typeof(Hunter.new("", workspace, function(): number
	return 0
end))

function Hunter.shoot(self: Hunter)
	self.recoil = 1
end

function Hunter.throw(self: Hunter)
	self.throwT = 0
end

function Hunter.hurt(self: Hunter)
	self.hit = 1
end

function Hunter.step(self: Hunter, dt: number, o: Input, parts: { BasePart }, cfs: { CFrame })
	dt = math.min(dt, 0.05)
	self.time += dt
	if not self.placed or (o.pos - self.pos).Magnitude > 40 then
		self.pos = o.pos
		self.placed = true
	end
	local moved = (o.pos - self.pos) / math.max(dt, 1e-3)
	self.vel = self.vel:Lerp(v3(moved.X, 0, moved.Z), 1 - exp(-dt * 14))
	self.pos = o.pos
	local face = CFrame.Angles(0, o.yaw, 0)
	local localVel = face:VectorToObjectSpace(self.vel)
	local speed = self.vel.Magnitude
	local run = math.clamp(speed / 20, 0, 1.2)
	local air = o.air or 0
	local flying = math.clamp(air / 1.2, 0, 1)

	self.downK += ((if o.down then 1 else 0) - self.downK) * (1 - exp(-dt * 8))
	self.recoil = math.max(self.recoil - dt * 9, 0)
	self.hit = math.max(self.hit - dt * 5, 0)
	self.throwT += dt
	self.aimK += ((if o.aim and not o.down then 1 else 0) - self.aimK) * (1 - exp(-dt * 12))
	if self.wasAir > 1.5 and air < 0.4 then
		self.squat[2] -= math.min(self.wasAir, 8) * 1.4
	end
	self.wasAir = air

	-- One full cycle covers about 9 studs at a run, so planted feet stay planted.
	local cycle = 5.2 + run * 4
	self.phase = (self.phase + speed * dt / cycle) % 1
	local ph = self.phase * 2 * pi
	local squat = spring(self.squat, 0, 2.6, 0.55, dt)
	local bob = math.abs(sin(ph)) * 0.2 * run * (1 - flying)
	local breathe = sin(self.time * 2.2) * 0.025
	local down = self.downK
	local lean = math.clamp(-localVel.Z / 20, -1, 1) * 0.24 * (1 - flying * 0.4) + flying * 0.14
	local tilt = math.clamp(localVel.X / 20, -1, 1) * 0.12
	local hipY = (HIP + squat + bob + breathe - 0.12 * run) * (1 - down * 0.52) + air
	local root = CFrame.new(o.pos + v3(0, hipY, 0))
		* face
		* CFrame.Angles(-lean - down * 0.75, sin(ph) * 0.1 * run, -tilt + down * 0.18 * sin(self.time * 1.5))
	self.root = root

	local function put(name: string, cf: CFrame)
		local piece = self.pieces[name]
		if piece then
			table.insert(parts, piece.part)
			table.insert(cfs, cf * piece.offset)
		end
	end

	-- Aim: the chest twists part of the way, the head and weapon go all the way.
	local wantYaw, wantPitch = 0, -0.12
	local chestAt = root:PointToWorldSpace(v3(0, 1.5, 0))
	if o.aim then
		local rel = face:VectorToObjectSpace(o.aim - chestAt)
		wantYaw = math.clamp(math.atan2(-rel.X, -rel.Z), -1.5, 1.5)
		wantPitch = math.clamp(math.atan2(rel.Y, math.sqrt(rel.X * rel.X + rel.Z * rel.Z)), -0.9, 1.1)
	end
	self.aimYaw += (wantYaw - self.aimYaw) * (1 - exp(-dt * 18))
	self.aimPitch += (wantPitch - self.aimPitch) * (1 - exp(-dt * 18))
	local chest = root
		* CFrame.Angles(0, self.aimYaw * 0.55 - sin(ph) * 0.16 * run, 0)
		* CFrame.Angles(lean * 0.45 * self.aimK + self.recoil * 0.05, 0, 0)
	self.chest = (chest * CFrame.new(0, 1.3, 0)).Position
	put("torso", chest)
	put("pack", chest)
	local head = chest * CFrame.new(0, 2.05, 0)
	local gaze = CFrame.new(head.Position)
		* face
		* CFrame.Angles(0, self.aimYaw, 0)
		* CFrame.Angles(self.aimPitch * 0.7 - down * 0.5 + sin(self.time * 0.9) * 0.03, 0, -tilt)
	put("head", gaze)
	put("eyes", gaze)

	-- Weapon at the shoulder when aiming, across the body when running.
	local throw = math.clamp(1 - self.throwT / 0.4, 0, 1)
	local held = chest * CFrame.new(0.42, 1.0 + sin(ph * 2) * 0.05 * run, -0.62) * CFrame.Angles(-0.28, 0.75, 0.25)
	local aimed = CFrame.new((chest * CFrame.new(0.46, 1.5, -0.55)).Position)
		* face
		* CFrame.Angles(0, self.aimYaw, 0)
		* CFrame.Angles(self.aimPitch + self.recoil * 0.1 + throw * 0.5, 0, 0)
		* CFrame.new(0, 0, self.recoil * 0.28 + throw * 0.6)
	local gun = held:Lerp(aimed, self.aimK)
	if down > 0.4 then
		gun = CFrame.new(o.pos + face:VectorToWorldSpace(v3(1.1, 0.35, -0.8))) * face * CFrame.Angles(0, 0.9, 1.3)
	end
	put("weapon", gun)
	self.muzzle = gun:PointToWorldSpace(HunterMesh.Muzzle[self.role])
	self.gunLook = gun.LookVector

	local function limbs(
		upperName: string,
		lowerName: string,
		from: Vector3,
		to: Vector3,
		a: number,
		b: number,
		pole: Vector3
	)
		local u, l = Beast.solve(from, to, a, b, pole)
		put(upperName, u)
		put(lowerName, l)
	end
	local rightHand = gun:PointToWorldSpace(v3(0, -0.16, 0.12))
	local leftHand = gun:PointToWorldSpace(v3(-0.05, -0.14, -0.95))
	if down > 0.4 then
		rightHand = o.pos + face:VectorToWorldSpace(v3(0.7, 0.15, -1.5 + sin(self.time * 2) * 0.12))
		leftHand = chest:PointToWorldSpace(v3(-0.15, 0.5, -0.55))
	end
	local armPole = -chest.UpVector * 0.9 + chest.LookVector * -0.4
	limbs(
		"armUpperR",
		"armLowerR",
		chest:PointToWorldSpace(v3(0.78, 1.66, 0)),
		rightHand,
		0.95,
		1.05,
		armPole + chest.RightVector * 0.7
	)
	limbs(
		"armUpperL",
		"armLowerL",
		chest:PointToWorldSpace(v3(-0.78, 1.66, 0)),
		leftHand,
		0.95,
		1.05,
		armPole - chest.RightVector * 0.7
	)

	-- Legs: the planted foot slides back under the body exactly as fast as the body goes forward.
	local dir = if speed > 0.5 then self.vel.Unit else face.LookVector
	for i, side in { -1, 1 } do
		local p = (self.phase + (if i == 1 then 0 else 0.5)) % 1
		local along, up
		local half = cycle * 0.25
		if p < 0.5 then
			along, up = half * (1 - p * 4), 0
		else
			local t = (p - 0.5) * 2
			along, up = -half + 2 * half * (t * t * (3 - 2 * t)), sin(t * pi) * (0.35 + 0.65 * run)
		end
		local moving = math.clamp(speed / 3, 0, 1)
		along *= moving
		up *= moving
		local under = o.pos
			+ face:VectorToWorldSpace(v3(side * (0.34 + 0.14 * (1 - moving)), 0, (1 - moving) * side * -0.32))
			+ dir * along
		local sole = v3(under.X, self.ground(under.X, under.Z) + 0.16 + up, under.Z)
		if flying > 0.05 then
			local trail =
				root:PointToWorldSpace(v3(side * 0.34, -2.1 + 0.4 * sin(self.time * 3 + side), 0.9 + side * 0.35))
			sole = sole:Lerp(trail, flying)
		end
		if down > 0.02 then
			sole = sole:Lerp(o.pos + face:VectorToWorldSpace(v3(side * 0.45, 0.25, 1.1 + side * 0.3)), down)
		end
		local hip = root:PointToWorldSpace(v3(side * 0.3, -0.1, 0))
		limbs(
			if side < 0 then "legUpperL" else "legUpperR",
			if side < 0 then "legLowerL" else "legLowerR",
			hip,
			sole,
			1.3,
			1.36,
			root.LookVector + root.RightVector * side * 0.18
		)
	end

	-- The cape swings out with speed and slaps back on a stop.
	local pull = math.clamp(-localVel.Z / 20, -0.3, 1.2)
	local a = spring(
		self.capeA,
		0.1 + pull * 0.75 + flying * 0.5 + sin(self.time * 8) * 0.05 * run + down * 0.5,
		1.9,
		0.35,
		dt
	)
	local b2 = spring(self.capeB, 0.02 + pull * 0.35 + sin(self.time * 6.3 + 1) * (0.04 + 0.13 * run), 1.5, 0.28, dt)
	local c = spring(self.capeSide, -localVel.X / 20 * 0.35, 1.6, 0.4, dt)
	local hook = chest * CFrame.new(0, 1.82, 0.14) * CFrame.Angles(math.clamp(a, -0.1, 1.5), 0, c)
	put("capeUpper", hook)
	local drop = if self.role == "Mender" then 1.75 elseif self.role == "Warden" then 1.3 else 1.5
	put("capeLower", hook * CFrame.new(0, -drop + 0.03, 0.02) * CFrame.Angles(math.clamp(b2, -0.7, 0.9), 0, c * 0.7))

	local rim = self.rim
	rim.FillTransparency = 1 - self.hit * 0.6
	local jet = o.jet == true
	for _, f in self.flames do
		if f.Enabled ~= jet then
			f.Enabled = jet
		end
	end
end

function Hunter.setShown(self: Hunter, transparency: number)
	for _, piece in self.pieces do
		piece.part.LocalTransparencyModifier = transparency
	end
	self.rim.Enabled = transparency < 1
end

function Hunter.destroy(self: Hunter)
	self.model:Destroy()
end

return Hunter
