--!strict
-- The floor opens where two dolls are about to break each other. Its boards splinter up along a crack (through the rug, if
-- one lies there; in tiled rooms it is tiles), light and dust come out of it, it grows in jerks with a creak each time, and it bursts when they crash. No words.
--   Crack.load()                               carve the broken boards (yields)
--   local c = Crack.new(parent, spot, look, o)  spot: on the floor, in the world. look: { colour, material } of that floor
--       o = { now, at, yaw, long }             server times: when it starts and when they crash; yaw: which way it runs
--     c:step(now)                              once per frame. c.at may be moved
--     c:burst(stays, quiet)                    they have crashed: the boards fly and the light goes out. stays: the hole is
--                                              there for the rest of the night, or it closes again. quiet: it was there before
--     c:wake(k)                                0 to 1: a doll goes past the old hole, it glows in there
--     c:heal()                                 it will not happen: everything lies down again
--     c.on = function(what, pos)               "strain" at every jerk, "mend" when it shuts
--     c.dead                                   gone, throw it away       c:destroy()
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Make = require(script.Parent.Make)

local Crack = {}
Crack.__index = Crack
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local rgb, Mat, pi = Color3.fromRGB, Enum.Material, math.pi
local clamp, abs, sin = math.clamp, math.abs, math.sin
local EMBER, HOT = rgb(255, 74, 26), rgb(255, 150, 70) -- red: a doll will be here
local JERKS = 7
local PIECE = 1.12 -- studs of crack per pair of boards
local STAY = 9 -- seconds a broken place stays when there is a hole beside it already

export type Floor = { colour: Color3, material: Enum.Material }
type Bit = {
	s: number, -- how far from the middle, 0 to 1
	wide: number,
	at: CFrame, -- on the floor, x along the crack
	long: number,
	hole: BasePart,
	ember: BasePart,
	boards: { { part: BasePart, hinge: CFrame, lift: number, off: Vector3, free: boolean } },
}
type Shaft = { beam: Beam, top: Attachment, low: Attachment?, base: Vector3, tall: number, s: number, most: number }
export type Crack = typeof(setmetatable(
	{} :: {
		folder: Folder,
		spot: Vector3,
		from: number,
		at: number,
		bits: { Bit },
		veins: { { part: BasePart, s: number, at: CFrame, long: number } },
		light: PointLight,
		shafts: { Shaft },
		dust: ParticleEmitter,
		fall: ParticleEmitter,
		rise: ParticleEmitter,
		jerk: number,
		open: number,
		state: "grow" | "broken" | "heal",
		stays: boolean,
		flat: number, -- how far the boards that are left still stand up
		glow: number,
		want: number,
		last: number,
		still: boolean, -- nothing in it moves
		since: number,
		dead: boolean,
		on: (string, Vector3) -> (),
	},
	Crack
))

local boards: { MeshPart } = {}
function Crack.load()
	if #boards > 0 then
		return
	end
	-- the hinge is at the back edge (z = 0), the broken end points to -z
	local shapes = {
		{ 1.5, 2.1, 3.05, 1.75, 2.2 },
		{ 2.75, 1.9, 1.55, 2.3, 1.6 },
		{ 1.6, 1.85, 2.2, 2.95, 1.5 },
		{ 2.2, 1.45, 2.6, 1.7, 2.75 },
		{ 1.4, 2.5, 1.7, 1.6, 2.1 },
	}
	local made = {}
	for i, teeth in shapes do
		made["b" .. i] = function()
			local b = Mesh.new()
			local half = PIECE * 0.49
			local line = { v2(-half, 0), v2(half, 0) }
			for k, y in teeth do
				table.insert(line, v2(half - (k - 1) / (#teeth - 1) * half * 2, y))
			end
			b:extrude(line, 0.2, 0.03, ang(-pi / 2, 0, 0) * cf(0, 0, 0.1), rgb(188, 188, 188))
			-- where it broke you see the raw wood
			b:paint(function(p, c)
				return if p.Z < -1.42 then rgb(255, 238, 206) else c
			end)
			return b:build({ smooth = 20, material = Mat.Wood, name = "Board", uv = 5 })
		end
	end
	for _, m in Mesh.all(made) do
		table.insert(boards, m)
	end
end

local function quick(k: number): number
	return 1 - (1 - clamp(k, 0, 1)) ^ 3
end

function Crack.new(
	parent: Instance,
	spot: Vector3,
	floor: Floor,
	o: { now: number, at: number, yaw: number, long: number, tall: number? }
): Crack
	local into = Instance.new("Folder")
	into.Name = "Crack"
	local rng = Random.new(math.floor(spot.X * 31 + spot.Z * 17))
	local base = cf(spot) * ang(0, o.yaw, 0) -- x runs along the crack
	local n = math.max(4, math.round(o.long / PIECE))
	local bits: { Bit } = {}
	local pts: { Vector3 } = {}
	for i = 0, n do
		pts[i + 1] = v3((i - n / 2) * PIECE, 0, if i == 0 or i == n then 0 else rng:NextNumber(-0.42, 0.42))
	end
	local raw = floor.colour
	local tone = Color3.new(math.min(1, raw.R * 1.3), math.min(1, raw.G * 1.22), math.min(1, raw.B * 1.12))
	for i = 1, n do
		local a, b = pts[i], pts[i + 1]
		local d = b - a
		local mid = base * CFrame.lookAt((a + b) / 2, b) * ang(0, pi / 2, 0) -- x along this piece
		local s = abs((i - 0.5) - n / 2) / (n / 2)
		local hole = Make.part(into, v3(0.1, 0.02, 0.1), cf(0, -500, 0), rgb(12, 5, 8))
		local ember = Make.part(into, v3(0.1, 0.02, 0.1), cf(0, -500, 0), EMBER, Mat.Neon)
		hole.CastShadow, ember.CastShadow = false, false
		local pair = {}
		for side = -1, 1, 2 do
			local t = if #boards > 0 then boards[rng:NextInteger(1, #boards)] else nil
			if t then
				local p = t:Clone()
				p.Color = tone:Lerp(Color3.new(), rng:NextNumber(0, 0.16))
				p.Material = floor.material
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
				p.CFrame = cf(0, -500, 0)
				p.Parent = into
				local out = 2.12 + rng:NextNumber(-0.1, 0.16)
				table.insert(pair, {
					part = p,
					hinge = mid
						* cf(rng:NextNumber(-0.12, 0.12), rng:NextNumber(0, 0.05), side * out)
						* ang(0, (if side > 0 then 0 else pi) + rng:NextNumber(-0.2, 0.2), rng:NextNumber(-0.1, 0.1)),
					lift = (rng:NextNumber(0.3, 0.62) + (if rng:NextNumber() < 0.25 then 0.4 else 0)) * (1 - s * 0.5),
					off = p:GetAttribute("Offset") :: Vector3,
					free = false,
				})
			end
		end
		bits[i] = {
			s = s,
			wide = (0.95 - 0.7 * s) * rng:NextNumber(0.8, 1.15),
			at = mid,
			long = d.Magnitude,
			hole = hole,
			ember = ember,
			boards = pair,
		}
	end
	-- thin cracks run off to the sides
	local veins = {}
	for i = 1, 6 do
		local side = if i % 2 == 0 then 1 else -1
		local x = (i / 7 - 0.5) * o.long * 0.8
		local long = rng:NextNumber(1.6, 3)
		local p = Make.part(into, v3(0.1, 0.02, 0.1), cf(0, -500, 0), rgb(14, 7, 10))
		p.CastShadow = false
		table.insert(veins, {
			part = p,
			s = abs(x) / (o.long / 2),
			at = base * cf(x, 0.02, side * 1.3) * ang(0, side * rng:NextNumber(0.7, 1.4), 0),
			long = long,
		})
	end
	local core = Make.part(into, v3(0.2, 0.2, 0.2), cf(spot + v3(0, 0.45, 0)), EMBER)
	core.Transparency = 1
	core.CastShadow = false
	local light = Instance.new("PointLight")
	light.Color = rgb(255, 104, 50)
	light.Range = 26
	light.Brightness = 0
	light.Shadows = true
	light.Parent = core
	local shafts: { Shaft } = {}
	for i = 1, 6 do
		local x = ((i - 0.5) / 6 - 0.5) * o.long * 0.86
		local low, top = Instance.new("Attachment"), Instance.new("Attachment")
		low.Parent, top.Parent = core, core
		local at = (base * cf(x, 0.05, rng:NextNumber(-0.25, 0.25))).Position
		low.WorldPosition, top.WorldPosition = at, at
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = low, top
		b.FaceCamera = true
		b.Segments = 12 -- with 1 the hidden test Studio drew nothing at all
		b.LightEmission, b.LightInfluence = 1, 0
		b.Width0 = rng:NextNumber(0.5, 1)
		b.Width1 = b.Width0 * 1.9
		b.Color = ColorSequence.new(HOT, EMBER)
		b.Transparency = NumberSequence.new(1)
		b.Parent = core
		table.insert(shafts, {
			beam = b,
			top = top,
			base = at,
			tall = rng:NextNumber(5.5, 9) * (o.tall or 1),
			s = abs(x) / (o.long / 2),
			most = 0.8,
		})
	end
	-- and a wide soft one round them, so that you see it over the head of a doll, from the other end of a hall.
	-- Its picture is a round glow: half of it is under the floor, so it is brightest where it comes out
	for i = 1, 3 do
		local x = (i - 2) * o.long * 0.24
		local low, top = Instance.new("Attachment"), Instance.new("Attachment")
		low.Parent, top.Parent = core, core
		local at = (base * cf(x, 0.05, 0)).Position
		low.WorldPosition, top.WorldPosition = at, at
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = low, top
		b.FaceCamera = true
		b.Segments = 12 -- with 1 the hidden test Studio drew nothing at all
		b.LightEmission, b.LightInfluence = 1, 0
		b.Texture = "rbxasset://textures/glow.png"
		b.TextureMode = Enum.TextureMode.Stretch
		b.TextureLength = 1
		b.TextureSpeed = 0
		b.Width0 = if i == 2 then 6.5 else 4.5
		b.Width1 = b.Width0
		b.Brightness = 3
		b.Color = ColorSequence.new(EMBER)
		b.Transparency = NumberSequence.new(1)
		b.Parent = core
		table.insert(shafts, {
			beam = b,
			top = top,
			low = low,
			base = at,
			tall = (if i == 2 then 13 else 10) * (o.tall or 1),
			s = abs(x) / (o.long / 2),
			most = 1.05,
		})
	end
	local plate = Make.part(into, v3(o.long * 0.8, 0.1, 1), base * cf(0, 0.1, 0), EMBER)
	plate.Transparency = 1
	plate.CastShadow = false
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(rgb(214, 178, 150), rgb(150, 128, 128))
	dust.LightInfluence = 0.8
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 2.6) })
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.75),
		NumberSequenceKeypoint.new(0.3, 0.7),
		NumberSequenceKeypoint.new(1, 1),
	})
	dust.Lifetime = NumberRange.new(1.4, 2.8)
	dust.Speed = NumberRange.new(1.5, 4)
	dust.SpreadAngle = v2(14, 14)
	dust.Rotation = NumberRange.new(0, 360)
	dust.RotSpeed = NumberRange.new(-30, 30)
	dust.EmissionDirection = Enum.NormalId.Top
	dust.Rate = 0
	dust.Parent = plate
	-- and crumbs jump out of it
	local fall = Instance.new("ParticleEmitter")
	fall.Texture = "rbxasset://textures/whiteCircle.png"
	fall.Color = ColorSequence.new(rgb(255, 190, 110), rgb(255, 90, 40))
	fall.LightEmission = 1
	fall.Size = NumberSequence.new(0.14, 0.03)
	fall.Lifetime = NumberRange.new(0.7, 1.5)
	fall.Speed = NumberRange.new(5, 11)
	fall.SpreadAngle = v2(26, 26)
	fall.Acceleration = v3(0, -13, 0)
	fall.EmissionDirection = Enum.NormalId.Top
	fall.Rate = 0
	fall.Parent = plate
	-- sparks that sail up to the ceiling, as over a fire: the part of it you see over somebody's head
	local rise = Instance.new("ParticleEmitter")
	rise.Texture = "rbxasset://textures/whiteCircle.png"
	rise.Color = ColorSequence.new(rgb(255, 214, 140), rgb(255, 84, 34))
	rise.LightEmission = 1
	rise.Brightness = 3
	rise.Size = NumberSequence.new(0.2, 0.05)
	rise.Lifetime = NumberRange.new(1.6, 2.6)
	rise.Speed = NumberRange.new(3, 5.5)
	rise.SpreadAngle = v2(9, 9)
	rise.Drag = 0.4
	rise.EmissionDirection = Enum.NormalId.Top
	rise.Rate = 0
	rise.Parent = plate
	into.Parent = parent
	return setmetatable({
		folder = into,
		spot = spot,
		from = o.now,
		at = o.at,
		bits = bits,
		veins = veins,
		light = light,
		shafts = shafts,
		dust = dust,
		fall = fall,
		rise = rise,
		jerk = 0,
		open = 0,
		state = "grow" :: any,
		stays = false,
		flat = 1,
		glow = 0,
		want = 0,
		last = 0,
		still = false,
		since = 0,
		dead = false,
		on = function() end,
	}, Crack) :: any
end

-- k: how far it is open, 0 to 1. glow: how bright it is in there. shake: the boards tremble
local function show(self: Crack, k: number, glow: number, shake: number)
	self.open = k
	local t = os.clock()
	for i, b in self.bits do
		local own = quick((k * 1.3 - b.s) / 0.42)
		if own <= 0.01 then
			b.hole.CFrame, b.ember.CFrame = cf(0, -500, 0), cf(0, -500, 0)
			for _, o in b.boards do
				if not o.free then
					o.part.CFrame = cf(0, -500, 0)
				end
			end
		else
			local w = b.wide * own * (1 + (1 - self.flat) * 2.4)
			b.hole.Size = v3(b.long + 0.3, 0.03, w + 0.34)
			b.hole.CFrame = b.at * cf(0, 0.012, 0)
			b.ember.Size = v3(b.long + 0.08, 0.03, math.max(0.05, w * 0.62))
			b.ember.CFrame = b.at * cf(0, 0.03, 0)
			local flick = 0.82 + 0.18 * math.noise(t * 5, i * 3.7) * 2
			b.ember.Color = rgb(30, 8, 6):Lerp(EMBER:Lerp(HOT, own * 0.6), clamp(glow * flick, 0, 1))
			for j, o in b.boards do
				if not o.free then
					local a = o.lift * own * self.flat + sin(t * 47 + i * 2.1 + j) * 0.05 * shake * own
					o.part.CFrame = o.hinge * cf(0, -0.17 * (1 - own), 0) * ang(a, 0, 0) * cf(o.off)
				end
			end
		end
	end
	for _, v in self.veins do
		local own = quick((k * 1.2 - 0.35 - v.s * 0.6) / 0.4)
		if own > 0.02 then
			v.part.Size = v3(v.long * own, 0.02, 0.13 * own)
			v.part.CFrame = v.at * cf(v.long * own / 2, 0, 0)
		else
			v.part.CFrame = cf(0, -500, 0)
		end
	end
	local flick = 0.85 + 0.3 * math.noise(t * 4.2, 9)
	self.light.Brightness = 5.5 * k * glow * flick
	self.light.Range = 18 + 20 * k
	if self.flat < 1 then
		for _, s in self.shafts do
			s.beam.Enabled = false
		end
		return -- an old hole only glows
	end
	for i, s in self.shafts do
		local own = clamp((k * 1.3 - s.s) / 0.5, 0, 1) * glow
		local tall = 0.3 + s.tall * own * (0.9 + 0.1 * sin(t * 3 + i))
		s.top.WorldPosition = s.base + v3(0, tall, 0)
		local clear = clamp(1 - s.most * own * (0.85 + 0.15 * sin(t * 5.3 + i * 2)), 0, 1)
		if s.low then
			s.low.WorldPosition = s.base - v3(0, tall, 0)
			s.beam.Transparency = NumberSequence.new(clear)
		else
			s.beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, clear),
				NumberSequenceKeypoint.new(0.35, 1 - (1 - clear) * 0.5),
				NumberSequenceKeypoint.new(1, 1),
			})
		end
		s.beam.Enabled = own > 0.02
	end
end

function Crack.step(self: Crack, now: number)
	if self.dead then
		return
	end
	if self.state == "grow" then
		local k = clamp((now - self.from) / math.max(0.4, self.at - self.from), 0, 1)
		local e = k * JERKS
		local whole = math.floor(e)
		if whole >= self.jerk and k < 1 then
			self.jerk = whole + 1
			self.on("strain", self.spot)
			self.dust:Emit(3 + whole * 2)
			self.fall:Emit(2 + whole)
		end
		local part = quick((e - whole) * 4.5)
		self.dust.Rate = 3 + 22 * k
		self.fall.Rate = 14 * k * k
		self.rise.Rate = 5 + 26 * k
		show(self, 0.1 + 0.9 * math.min(1, (whole + part) / JERKS), 0.45 + 0.55 * k, clamp((k - 0.72) / 0.2, 0, 1))
		if now > self.at + 1.5 then
			self:heal() -- it did not come, and nobody said so
		end
		return
	end
	local t = os.clock() - self.since
	if self.state == "broken" then
		-- the light goes out in there, then the floor lies down
		local flash = if t < 0.12 then 2.6 else math.max(0, 1 - (t - 0.12) / 0.7)
		if self.stays then
			if t < 0.85 then
				show(self, 1, flash, 0)
				return
			end
			self.flat = 1 - 0.6 * quick((t - 0.85) / 0.6)
			local dt = math.min(0.1, os.clock() - self.last)
			self.last = os.clock()
			self.glow += (self.want - self.glow) * math.min(1, dt * 5)
			if self.glow < 0.01 and self.want == 0 then
				self.glow = 0
			end
			local still = self.glow == 0 and t > 2
			if not still or not self.still then
				show(self, 1, self.glow * 0.5, self.glow * 0.7)
				self.light.Brightness *= 0.45 -- less than a crack that grows: this one is no warning
				self.light.Enabled = not still
				self.light.Range = 16
			end
			self.still = still
		elseif t < STAY then
			show(self, 1, flash, 0)
		else
			local k = 1 - quick((t - STAY) / 1.4)
			show(self, k, 0, 0)
			if k <= 0.01 then
				self:destroy()
			end
		end
	else
		local k = self.open * (1 - clamp(t / 0.9, 0, 1) ^ 2)
		show(self, k, clamp(1 - t / 0.5, 0, 1) * 0.6, 0)
		if t > 0.9 then
			self:destroy()
		end
	end
end

function Crack.wake(self: Crack, k: number)
	self.want = k
end

function Crack.burst(self: Crack, stays: boolean?, quiet: boolean?)
	if self.state ~= "grow" or self.dead then
		return
	end
	self.state = "broken"
	self.stays = stays == true
	self.since = os.clock()
	if quiet then
		self.since -= 5
		for i, b in self.bits do
			-- some boards are gone
			for j, o in b.boards do
				if (i * 3 + j * 5) % 9 < 6 then
					o.free = true
					o.part:Destroy()
				end
			end
		end
		return
	end
	self.dust.Rate, self.fall.Rate, self.rise.Rate = 0, 0, 0
	self.dust:Emit(46)
	self.fall:Emit(60)
	show(self, 1, 2, 0)
	local rng = Random.new()
	for _, b in self.bits do
		for _, o in b.boards do
			if rng:NextNumber() < (if self.stays then 0.7 else 0.55) then
				o.free = true
				local p = o.part
				p.Anchored = false
				p.CanCollide = true
				p.CustomPhysicalProperties = PhysicalProperties.new(0.8, 0.5, 0.3, 1, 1)
				local out = (p.Position - self.spot) * v3(1, 0, 1)
				out = if out.Magnitude > 0.1 then out.Unit else v3(1, 0, 0)
				p.AssemblyLinearVelocity = out * rng:NextNumber(5, 13) + v3(0, rng:NextNumber(18, 34), 0)
				p.AssemblyAngularVelocity = rng:NextUnitVector() * rng:NextNumber(6, 15)
				task.delay(rng:NextNumber(3.4, 5), function()
					for i = 1, 10 do
						p.Transparency = i / 10
						task.wait(0.04)
					end
					p:Destroy()
				end)
			end
		end
	end
end

function Crack.heal(self: Crack)
	if self.state == "grow" and not self.dead then
		self.state = "heal"
		self.since = os.clock()
		self.dust.Rate, self.fall.Rate, self.rise.Rate = 0, 0, 0
		self.on("mend", self.spot)
	end
end

function Crack.destroy(self: Crack)
	self.dead = true
	self.folder:Destroy()
end

return Crack
