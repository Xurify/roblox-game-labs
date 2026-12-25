--!strict
--!native
--[[ Alien: a soft jelly with one enormous eye, noodle arms and flat feet, still wearing the school cap it stole. Very bad at
being a kid. And the things it can turn into: exactly the same model as the real one, until it squeaks. ]]
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Carve = require(Folk.Carve)
local Shape = require(Folk.Shape)
local Dress = require(Folk.Dress)
local Goods = require(Folk.Goods)
local hex, v3, cf, ang = Shape.hex, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, abs, exp, max = math.sin, math.cos, math.pi, math.clamp, math.abs, math.exp, math.max

local v2, min, BLACK = Vector2.new, math.min, Shape.BLACK
local TOP, MID, LOW, SPOT = hex("B9F07C"), hex("5FCBA0"), hex("7A6BD0"), hex("E4FFB4")
-- one flow of colour from the tip down to the feet. y in the space of the whole figure
local function jelly(y: number): Color3
	return if y > 1.2 then MID:Lerp(TOP, clamp((y - 1.2) / 0.9, 0, 1)) else LOW:Lerp(MID, clamp((y - 0.1) / 1.1, 0, 1))
end

local EYE: Shape.Eyes =
	{ x = 0, y = 0.77, z = -0.42, size = v3(0.8, 0.82, 0.58), turn = 0, iris = 0.76, one = true, tip = 0.03 }

local SIZE = v3(1.5, 1.34, 1.36)
local SKULL = Shape.skull(SIZE, cf(0, 0.64, 0), {
	Shape.bump(0.75, -0.5, -0.3, 0.1, 0.12),
	Shape.bump(-0.75, -0.5, -0.3, 0.1, 0.12),
	Shape.bump(0, 0.16, -1, -0.06, 0.12), -- the hollow the eye lies in
	Shape.bump(-0.1, 1, 0, 0.12, 0.06),
})
EYE.skull = SKULL
local TRUNK = {
	{ 0.78, 0.5, 0.46, 0.02 },
	{ 0.7, 0.74, 0.68, 0.02 },
	{ 0.58, 0.96, 0.9, 0.01 },
	{ 0.36, 1.12, 1.06, -0.02 },
	{ 0.1, 1.28, 1.2, -0.03 },
	{ -0.1, 1.34, 1.24, -0.01 },
	{ -0.24, 1.12, 1.02 },
	{ -0.28, 0.5, 0.45 },
}
local RIG = {
	trunk = TRUNK,
	hip = 0.4,
	neck = v3(0, 0.62, 0),
	shoulder = v3(0.5, 0.5, -0.04),
	arm = 0.42,
	foreLong = 0.46,
	leg = { x = 0.27, long = 0.4 },
	sitUp = 0.12,
	eyes = EYE,
	mouth = v3(0, 0.245, -0.6),
	mouthTip = 0.5,
	nose = v3(0.1, 0.3, -0.8),
	brow = v3(0.2, 1.17, -0.62),
	cap = cf(0.24, 1.2, 0.03) * ang(0.04, 0.35, -0.38),
	capSize = 0.66,
	gait = "step",
	stride = 0.6,
	swing = 0.9,
	waddle = 0.24,
	bob = 0.2,
	dangle = {
		curl = { parent = "head", at = cf(-0.14, 1.26, 0.02), stiff = 45, damp = 3, gain = 2.2, droop = 0.6, side = -1 },
	},
}

local function dots(b: Mesh.Builder, list: { { number } }, size: Vector3, at: CFrame)
	for _, d in list do
		local n = v3(d[1], d[2], d[3]).Unit
		local p = at * (n * size / 2)
		b:blob(v3(d[4], d[4], 0.035), 2, CFrame.lookAt(p, p + n), SPOT:Lerp(MID, 0.25))
	end
end

local JOBS = {
	head = {
		key = "alienhead",
		make = function()
			local b = Mesh.new()
			local size = SIZE
			Shape.sculpt(b, size, 4, SKULL.at, SKULL.bumps, function(_, p)
				return jelly(p.Y + 0.64 + 1.0)
			end)
			dots(b, {
				{ -0.8, 0.45, -0.35, 0.17 },
				{ -0.92, 0.1, -0.25, 0.1 },
				{ 0.88, -0.1, -0.35, 0.13 },
				{ 0.6, 0.6, 0.5, 0.2 },
				{ -0.5, 0.4, 0.8, 0.24 },
				{ 0.2, -0.1, 1, 0.16 },
				{ -0.8, -0.3, 0.4, 0.13 },
			}, size, cf(0, 0.64, 0))
			Shape.gloss(b, 0, v3(0, 0.64, 0), size, 0.3)
			return Shape.shine(b, "Head", 0.09)
		end,
	},
	curl = {
		key = "aliencurl",
		make = function()
			local b = Mesh.new()
			-- a stalk like the tip of soft ice, with a drop on its end
			local path = Mesh.curve({ v3(0.02, -0.12, 0), v3(-0.02, 0.12, 0), v3(-0.14, 0.3, 0), v3(-0.3, 0.33, 0) }, 4)
			b:tube(path, function(t)
				return 0.15 - 0.105 * t
			end, 9, TOP)
			b:blob(Vector3.one * 0.19, 3, cf(-0.35, 0.29, 0), SPOT)
			return Shape.shine(b, "Curl", 0.09)
		end,
	},
	body = {
		key = "alienbody",
		make = function()
			local b = Mesh.new()
			local skin = Carve.flow(Carve.slices(TRUNK), 3)
			Carve.skin(b, skin, 26, Shape.WHITE)
			-- the hem runs down in drops
			for i, p in b.p do
				local a = math.atan2(p.X, p.Z)
				local k = clamp((0.12 - p.Y) * 4, 0, 1) * clamp((p.Y + 0.27) * 12, 0, 1)
				b.p[i] = v3(p.X, p.Y - 0.075 * k * (0.5 + 0.5 * sin(a * 7 + 1)), p.Z) * (1 + 0.03 * k * sin(a * 7 + 1))
			end
			for i, p in b.p do
				b.c[i] = jelly(p.Y + 0.4)
			end
			-- a tummy a little lighter, with a badge made of tape
			for i, p in b.p do
				local m = exp(-((p.X / 0.36) ^ 2 + ((p.Y - 0.16) / 0.3) ^ 2)) * clamp(-p.Z * 3, 0, 1)
				b.c[i] = b.c[i]:Lerp(SPOT, 0.4 * m)
			end
			-- it lies on the tummy, well away from the arm
			local at = Dress.on(skin, 0.3, 0.22, 0.02) * ang(0, 0, 0.12)
			b:box(v3(0.34, 0.2, 0.025), 0.01, at, hex("FFF6E0"))
			b:box(v3(0.13, 0.07, 0.03), 0.01, at * cf(-0.17, 0.09, -0.004) * ang(0, 0, 0.7), hex("E9C98A"))
			b:box(v3(0.13, 0.07, 0.03), 0.01, at * cf(0.17, -0.09, -0.004) * ang(0, 0, 0.7), hex("E9C98A"))
			-- on it, somebody has drawn a kid: two ears and a smile
			b:blob(v3(0.085, 0.085, 0.02), 1, at * cf(0.09, -0.015, -0.015), hex("D9604B"))
			for i = -1, 1, 2 do
				b:blob(v3(0.03, 0.08, 0.02), 1, at * cf(0.09 + i * 0.025, 0.05, -0.015), hex("D9604B"))
			end
			b:tube({ at * v3(-0.12, 0.03, -0.018), at * v3(0.0, 0.035, -0.018) }, 0.009, 4, Shape.INK)
			b:tube({ at * v3(-0.12, -0.03, -0.018), at * v3(-0.02, -0.035, -0.018) }, 0.009, 4, Shape.INK)
			return Shape.shine(b, "Body", 0.09)
		end,
	},
	arm = {
		key = "alienarm",
		make = function()
			local b = Mesh.new()
			Carve.limb(b, 0.42, 0.13, 0.11, 0.105, jelly(1.0))
			return Shape.shine(b, "Arm", 0.09)
		end,
	},
	fore = {
		key = "alienfore",
		make = function()
			local b = Mesh.new()
			Carve.limb(b, 0.38, 0.105, 0.09, 0.09, jelly(0.95))
			-- three round fingers like a frog
			for i = -1, 1 do
				b:tube({ v3(0, -0.36, 0), v3(0, -0.47, i * 0.09), v3(0, -0.5, i * 0.13) }, 0.045, 6, jelly(1.1))
				b:blob(Vector3.one * 0.13, 2, cf(0, -0.52, i * 0.14), SPOT:Lerp(TOP, 0.4))
			end
			return Shape.shine(b, "Arm", 0.09)
		end,
	},
	leg = {
		key = "alienleg",
		make = function()
			local b = Mesh.new()
			Carve.limb(b, 0.24, 0.2, 0.18, 0.17, LOW)
			b:blob(v3(0.42, 0.17, 0.62), 3, cf(0, -0.32, -0.14), LOW, function(d)
				return 1 + 0.12 * max(0, -d.Z) + 0.05 * cos(math.atan2(d.X, -d.Z) * 8) * max(0, -d.Z)
			end)
			for i = -1, 1 do
				b:blob(Vector3.one * 0.12, 1, cf(i * 0.12, -0.33, -0.45 + abs(i) * 0.05), SPOT:Lerp(LOW, 0.4))
			end
			return Shape.shine(b, "Leg", 0.09)
		end,
	},
	eyes = {
		key = "alieneyes",
		make = function()
			return Shape.whites(EYE, nil, hex("1E4F4A"))
		end,
	},
	iris = {
		key = "alieniris",
		make = function()
			return Shape.iris(EYE, hex("46C46A"))
		end,
	},
	lid = {
		key = "alienlids",
		make = function()
			return Shape.lid(EYE, hex("8FDF86"), hex("1E4F4A"))
		end,
	},
	nap = {
		key = "aliennap",
		make = function()
			return Shape.joy(EYE, hex("8FDF86"), true, function(_, p)
				return jelly(p.Y + 0.77 + 1.0)
			end)
		end,
	},
	joy = {
		key = "alienjoy",
		make = function()
			return Shape.joy(EYE, hex("8FDF86"), false, function(_, p)
				return jelly(p.Y + 0.77 + 1.0)
			end)
		end,
	},
	brow = {
		key = "alienbrow",
		make = function()
			return Shape.brow(0.22, 0.045, hex("2F6B5A"))
		end,
	},
}

local mouths = Shape.mouths(0.4, false, hex("4B2A5E"), nil, {
	skull = SKULL,
	at = RIG.mouth,
	tip = RIG.mouthTip,
	high = 0.6,
})
-- out of breath: wide open, with a long tongue hanging out
mouths.pant = function()
	local b = Mesh.new()
	b:blob(v3(0.34, 0.24, 0.08), 3, cf(0, -0.02, 0.0), hex("4B2A5E"))
	local rim = {}
	for i = 0, 20 do
		local a = i / 20 * 2 * pi
		rim[i + 1] = v3(cos(a) * 0.17, -0.02 + sin(a) * 0.12, -0.02)
	end
	b:tube(rim, 0.022, 5, Shape.INK)
	b:tube(
		Mesh.curve(
			{ v3(0.02, -0.06, -0.02), v3(0.05, -0.12, -0.13), v3(0.06, -0.26, -0.15), v3(0.07, -0.36, -0.12) },
			3
		),
		function(t)
			return 0.07 + 0.02 * sin(t * pi)
		end,
		8,
		hex("F58CB4")
	)
	return Shape.shine(b, "Mouth", 0.05)
end

local Alien = {
	kind = "alien",
	voice = "alien",
	looks = 1,
	rig = RIG,
	paper = { TOP, MID, LOW, SPOT },
	jobs = function()
		return JOBS
	end,
	mouths = mouths,
	extra = function(self: any, P: any, dt: number)
		local t: number = self.t
		-- jelly is never quite still
		P.tilt += sin(t * 3.1 + self.n) * 0.035
		P.roll += sin(t * 2.3) * 0.05
		if self.panting then
			local beat = (t * 2.1) % 1
			if beat < dt * 2.1 then
				self.sq.v += 2.6
				self:say("pant", 0.8)
			end
			P.bow -= 0.24
			P.pitch += 0.2 + 0.08 * sin(t * 2.1 * 2 * pi)
			P.down += 0.06
			P.mouth, P.open = "pant", 1
			P.shut, P.browUp, P.frown = 0.32, 0.7, -0.5
			P.L, P.R = v3(-0.5, 0.0, -0.5), v3(0.5, 0.0, -0.5)
			P.gazeCam = true
		elseif self.shock and self.shock > 0 then
			-- caught: looks left, looks right, looks at you
			self.shock -= dt
			local u = 1.6 - self.shock
			P.browUp, P.shut, P.mouth, P.open = 1, -0.15, "o", 0.6
			if u < 1 then
				P.gazeYaw, P.gazePitch = (if (u * 3) % 1 < 0.5 then -1 else 1) * 1.1, 0.05
			else
				P.gazeCam = true
				P.mouth = "smile"
			end
			P.L, P.R = v3(-0.66, 0.66, -0.4), v3(0.66, 0.66, -0.4)
			P.rise += abs(sin(t * 18)) * 0.05
		elseif self.rim then
			-- in the box: both hands on its edge
			local body: CFrame = self.J.body or self.root
			local side: Vector3 = self.rimSide * 0.44
			P.L = P.L:Lerp(body:PointToObjectSpace(self.rim - side), self.grip)
			P.R = P.R:Lerp(body:PointToObjectSpace(self.rim + side), self.grip)
			P.quick = 400
		elseif self.holder then
			P.gazeCam = (t % 4) < 2
			P.mouth = if (t % 4) < 2 then "sad" else "wavy"
			P.browUp, P.frown = 0.8, -0.6
		end
	end,
}

-- ---------------------------------------------------------------- things
local function thing(what: string, high: number)
	local eyeAt = v3(0, high * 0.62, -0.36)
	return {
		kind = what,
		voice = "alien",
		looks = 1,
		thing = true,
		rig = {
			hip = 0,
			neck = v3(0, high * 0.6, 0),
			shoulder = v3(0.3, high * 0.5, 0),
			arm = 0.3,
			leg = { x = 0.1, long = 0.1 },
			mouth = v3(0, 0, 0),
			eyes = EYE,
			sitFwd = 0,
		},
		jobs = function()
			return {
				body = {
					key = "thing" .. what,
					make = function()
						return (Goods.part(what))
					end,
				},
				-- what comes out of it for half a second when it gets a fright: an eye and two feet
				peep = {
					key = "thingpeep",
					make = function()
						local b = Mesh.new()
						b:blob(v3(0.42, 0.44, 0.2), 3, cf(), hex("FFFBF2"))
						b:blob(v3(0.28, 0.3, 0.12), 3, cf(0, 0, -0.07), hex("46C46A"))
						b:blob(v3(0.17, 0.19, 0.08), 2, cf(0, 0, -0.11), Shape.INK)
						b:blob(v3(0.07, 0.08, 0.05), 1, cf(-0.05, 0.06, -0.14), Shape.WHITE)
						local ring = {}
						for i = 0, 18 do
							local a = i / 18 * 2 * pi
							ring[i + 1] = v3(cos(a) * 0.21, sin(a) * 0.22, 0.02)
						end
						b:tube(ring, 0.03, 5, MID)
						return Shape.shine(b, "Peep", 0.05)
					end,
				},
				toes = {
					key = "thingtoes",
					make = function()
						local b = Mesh.new()
						for s = -1, 1, 2 do
							b:blob(v3(0.3, 0.14, 0.42), 2, cf(s * 0.18, -0.1, -0.16), LOW)
							b:blob(v3(0.18, 0.24, 0.18), 2, cf(s * 0.18, 0.02, 0), LOW)
						end
						return Shape.shine(b, "Toes", 0.09)
					end,
				},
			}
		end,
		setup = function(self: any)
			for _, p in self.pieces do
				if p.joint == "peep" or p.joint == "toes" then
					self.lit[p.joint] = p
					self:show(p, false)
				end
			end
		end,
		pose = function(self: any, dt: number)
			local J = self.J
			local hop, tilt, peep = 0, 0, false
			if self.bit then
				self.bitT += dt
				local u = self.bitT / self.bitLong
				if u >= 1 then
					self.bit = nil
				else
					local k = (1 - u) ^ 1.5
					hop = abs(sin(u * pi * 3)) * 0.34 * k
					tilt = sin(self.t * 46) * 0.13 * k
					peep = u < 0.72
				end
			end
			for _, n in { "peep", "toes" } do
				self:show(self.lit[n], peep)
			end
			self.pivot = self.root
			local body = self.root * cf(0, self.air + hop, 0) * ang(0, 0, tilt)
			J.body, J.head = body, body * cf(0, high * 0.6, 0)
			J.peep = body * cf(eyeAt) * ang(sin(self.t * 9) * 0.15, sin(self.t * 13) * 0.3, 0)
			J.toes = self.root * cf(0, self.air + hop * 0.6 + 0.1, 0)
		end,
	}
end

-- ---------------------------------------------------------------- Nikita
--[[ The alien with the worst disguises, who wants to be a bus driver (docs/people.md). f = Folk.new(parent, "nikita", look):
1 rubber boots for ears and two paper teeth, 2 on duty: a coat of shopping bags, a cardboard cap, a paper plate to steer with,
3 a pile of lunch boxes, 4 the spare raincoat, 5 the assistant of the boss: grey paper coat, paper beak, a tiny clipboard.
f:start("salute", 1.6) at every stop. ]]
local TAPE, CARD, CARD2 = hex("C9CDD2"), hex("C99B63"), hex("A87A45")
local function on(k: Shape.Skull, x: number, y: number, out: number): CFrame
	return Shape.spot(k, x, y, out)
end
-- a place on the skin of his head in the direction d
local function skin(d: Vector3, out: number): Vector3
	local n = d.Unit
	local r = 1
	for _, u in SKULL.bumps do
		r += u.a * Shape.near(n, u.d, u.w)
	end
	return SKULL.at * (n * r * SIZE / 2 + n * out)
end
-- a strip of tape along a path
local function tape(b: Mesh.Builder, path: { CFrame }, wide: number, c: Color3?)
	Shape.strap(b, path, wide, 0.02, c or TAPE)
end
local COAT = {
	{ 0.8, 0.6, 0.56, 0.02 },
	{ 0.72, 0.9, 0.84, 0.02 },
	{ 0.58, 1.1, 1.04, 0.01 },
	{ 0.36, 1.26, 1.2, -0.02 },
	{ 0.06, 1.44, 1.36, -0.02 },
	{ -0.14, 1.6, 1.52, -0.01 },
	{ -0.18, 1.3, 1.22 },
}
local function sleeve(c: Color3, cuff: Color3): BasePart?
	local b = Mesh.new()
	Carve.limb(b, 0.42, 0.19, 0.165, 0.16, c)
	Shape.ring(b, -0.36, 0.15, 0.15, 0.035, cuff, 0, 0, 6)
	return Shape.shine(b, "Sleeve", 0.03)
end
local function badge(b: Mesh.Builder, at: CFrame)
	-- made of cardboard and tape: his own little bus, drawn in crayon. No wheel with three spokes: that is the star of a car maker
	b:box(v3(0.36, 0.27, 0.03), 0.012, at, hex("FFF6E0"))
	for i = -1, 1, 2 do
		b:box(v3(0.15, 0.07, 0.03), 0.01, at * cf(i * 0.17, i * 0.12, -0.006) * ang(0, 0, 0.7), hex("E9C98A"))
	end
	local red, blue, ink = hex("D9443A"), hex("3F6FB0"), hex("2F3547")
	b:box(v3(0.25, 0.115, 0.024), 0.011, at * cf(0, 0.012, -0.018), red)
	b:box(v3(0.21, 0.03, 0.02), 0.009, at * cf(0, 0.078, -0.018), blue)
	for i = -1, 1 do
		b:box(v3(0.054, 0.046, 0.012), 0.005, at * cf(i * 0.072, 0.03, -0.031), hex("FFF6E0"))
	end
	for i = -1, 1, 2 do
		b:blob(v3(0.074, 0.074, 0.03), 2, at * cf(i * 0.07, -0.05, -0.026), ink)
		b:blob(v3(0.028, 0.028, 0.012), 1, at * cf(i * 0.07, -0.05, -0.042), hex("F6C52F"))
	end
end

local WEAR: { { [string]: () -> BasePart? } } = {}
WEAR[1] = {
	head_teeth = function()
		local b = Mesh.new()
		for i = -1, 1, 2 do
			b:box(v3(0.105, 0.17, 0.018), 0.008, on(SKULL, i * 0.058, 0.135, 0.02) * ang(0, 0, i * 0.06), hex("FFFDF2"))
		end
		b:box(v3(0.3, 0.05, 0.02), 0.008, on(SKULL, 0, 0.2, 0.028) * ang(0, 0, 0.07), hex("E9C98A"))
		-- the string that holds the boots, tied under the chin
		local way = {}
		for i = 0, 24 do
			-- from boot to boot, round the cheeks and under the chin, always in front of the ears
			local a = pi * (-0.24 + 1.48 * i / 24)
			way[i + 1] = skin(v3(cos(a), -sin(a), 0.1), 0.012)
		end
		b:tube(way, 0.02, 5, hex("F4E8CE"))
		return Shape.felt(b, "Teeth")
	end,
	body_badge = function()
		local b = Mesh.new()
		badge(
			b,
			Dress.on(Carve.slices({ { 0.58, 0.96, 0.9 }, { 0.36, 1.12, 1.06 }, { 0.1, 1.28, 1.2 } }), 0.32, 0.25, 0.05)
				* ang(0, 0, 0.16)
		)
		return Shape.felt(b, "Badge")
	end,
}
for s = -1, 1, 2 do
	WEAR[1][if s < 0 then "earL" else "earR"] = function()
		local b = Mesh.new()
		local c = if s < 0 then hex("DB4A3E") else hex("3F86C4")
		b:lathe({
			v2(0, -0.12),
			v2(0.185, -0.12),
			v2(0.2, -0.1),
			v2(0.185, -0.05),
			v2(0.165, 0.05),
			v2(0.155, 0.35),
			v2(0.17, 0.5),
			v2(0.12, 0.62),
			v2(0, 0.66),
		}, 18, nil, c)
		b:blob(v3(0.35, 0.33, 0.7), 3, cf(0, 0.52, -0.17) * ang(0.1, 0, 0), c)
		b:blob(v3(0.38, 0.12, 0.76), 3, cf(0, 0.68, -0.18) * ang(0.1, 0, 0), hex("F4E8CE"))
		for i = 0, 4 do
			b:box(v3(0.3, 0.04, 0.05), 0.015, cf(0, 0.735, -0.44 + i * 0.13) * ang(0.1, 0, 0), hex("D8C9A6"))
		end
		Shape.ring(b, -0.02, 0.18, 0.18, 0.022, hex("F4E8CE"), 0, 0, 6)
		return Shape.shine(b, "Boot", 0.08)
	end
end
WEAR[2] = {
	-- two shopping bags, a yellow and a white one, held together with a lot of tape
	body_coat = function()
		local b = Mesh.new()
		local yellow, white = hex("F6C52F"), hex("F5F1E6")
		local s = Carve.flow(Carve.slices(COAT), 3)
		Carve.skin(b, s, 40, yellow)
		for i, p in b.p do
			local a = math.atan2(p.X, -p.Z)
			local crease = 0.02 * sin(a * 13 + p.Y * 9) + 0.016 * sin(a * 7 - p.Y * 17)
			local out = v3(p.X, 0, p.Z)
			b.p[i] = p + (if out.Magnitude > 0.05 then out.Unit * crease else Vector3.zero)
			b.c[i] = (if a > 0.05 and a < pi - 0.05 then white else yellow):Lerp(BLACK, clamp(-crease * 5, 0, 0.14))
		end
		-- the seam in front and behind, taped
		for side = 0, 1 do
			local path = {}
			for i = 0, 8 do
				path[i + 1] = Dress.on(s, 0.66 - i * 0.095, 0.06 + side * pi, 0.03)
			end
			tape(b, path, 0.12)
		end
		for i, q in { { 0.5, 0.55, 0.5 }, { 0.16, 0.9, -0.4 }, { 0.02, -0.75, 0.3 }, { 0.42, -1.2, 0.8 } } do
			b:box(v3(0.32, 0.09, 0.02), 0.008, Dress.on(s, q[1], q[2], 0.035) * ang(0, 0, q[3] + i * 0.01), TAPE)
		end
		-- the handles stand up at the shoulders
		for _, x in { -1, 1 } do
			local way = {}
			for i = 0, 12 do
				local a = i / 12 * pi
				way[i + 1] = v3(x * (0.42 + 0.1 * sin(a)), 0.62 + 0.27 * sin(a), cos(a) * 0.2)
			end
			b:tube(way, 0.024, 6, if x > 0 then white else yellow)
		end
		-- what is printed on the bag: an apple
		local p = Dress.on(s, 0.2, -0.52, 0.035)
		b:blob(v3(0.3, 0.27, 0.02), 3, p, hex("D9443A"))
		b:blob(v3(0.11, 0.055, 0.02), 2, p * cf(0.05, 0.17, 0) * ang(0, 0, 0.5), hex("4F9A54"))
		badge(b, Dress.on(s, 0.36, 0.44, 0.06) * ang(0, 0, 0.2))
		return Shape.shine(b, "Bags", 0.06)
	end,
	-- a cap like the ones of the kids, but out of a box, with a gold star of sweet paper
	head_cap = function()
		local b = Mesh.new()
		local at = cf(0.05, 1.2, 0.02) * ang(0.05, 0, -0.14)
		b:lathe({
			v2(0, 0.36),
			v2(0.56, 0.36),
			v2(0.58, 0.33),
			v2(0.565, 0.26),
			v2(0.47, 0.17),
			v2(0.46, 0),
			v2(0.44, 0),
		}, 26, at, CARD)
		for i = 0, 25 do -- the waves of the cardboard show at the edge
			local a = i / 26 * 2 * pi
			b:blob(
				v3(0.05, 0.05, 0.03),
				1,
				at * cf(cos(a) * 0.578, 0.325, sin(a) * 0.578) * ang(0, -a + pi / 2, 0),
				CARD2
			)
		end
		Carve.sheet(b, 16, 4, CARD2, function(u, v)
			local a = pi * (1.12 + 0.76 * u)
			local r = 0.44 + 0.27 * v * sin(pi * u) ^ 0.5
			return at * v3(cos(a) * r, 0.03 - 0.09 * v, sin(a) * r)
		end)
		local path = {}
		for i = 0, 26 do
			local a = i / 26 * 2 * pi
			path[i + 1] = at * CFrame.lookAt(v3(cos(a) * 0.475, 0.08, sin(a) * 0.475), v3(cos(a), 0.08, sin(a)))
		end
		tape(b, path, 0.1, hex("D9443A"))
		local p = at * cf(0, 0.16, -0.545) * ang(0.35, 0, 0)
		local mid = p.Position + p.LookVector * 0.03
		local rim = {}
		for i = 0, 9 do
			local a, m = i * pi / 5 + pi / 2, if i % 2 == 0 then 0.17 else 0.08
			rim[i + 1] = p * v3(cos(a) * m, sin(a) * m, 0)
		end
		for i = 1, 10 do
			local c0, c1, c2 =
				b:vert(mid, hex("FFE08A")), b:vert(rim[i], hex("E5B23C")), b:vert(rim[i % 10 + 1], hex("E5B23C"))
			b:quad(c0, c1, c2, c2)
			b:quad(c0, c2, c1, c1)
		end
		return Shape.felt(b, "Cardboard")
	end,
	-- a paper plate with a steering wheel painted on it
	wheel = function()
		local b = Mesh.new()
		b:lathe({
			v2(0, 0.0),
			v2(0.3, 0.0),
			v2(0.36, 0.035),
			v2(0.44, 0.05),
			v2(0.445, 0.035),
			v2(0.36, 0.01),
			v2(0.3, -0.02),
			v2(0, -0.02),
		}, 30, cf() * ang(-pi / 2, 0, 0), hex("FFFBF0"))
		for side = -1, 1, 2 do
			local z = if side < 0 then -0.012 else 0.03
			local ring = {}
			for i = 0, 28 do
				local a = i / 28 * 2 * pi
				ring[i + 1] = v3(cos(a) * 0.29, sin(a) * 0.29 + 0.008 * sin(a * 5), z)
			end
			b:tube(ring, 0.034, 5, hex("2F3547"))
			-- six spokes, like a wagon wheel
			for i = 0, 5 do
				local a = i * pi / 3 + pi / 6
				b:tube({ v3(0, 0, z), v3(cos(a) * 0.28, sin(a) * 0.28, z) }, 0.021, 5, hex("2F3547"))
			end
			b:blob(v3(0.18, 0.18, 0.09), 2, cf(0, 0, z), hex("D9443A"))
		end
		return Shape.felt(b, "Plate")
	end,
	arm = function()
		return sleeve(hex("F6C52F"), TAPE)
	end,
}
-- one lunch box: rounded tin, a lid with an edge, a latch and a handle
local function tin(b: Mesh.Builder, at: CFrame, size: Vector3, c: Color3, stripe: Color3)
	-- round corners and a round edge above and below
	local rows, r = {}, 0.15
	for i = 0, 9 do
		local a = (if i < 5 then i / 4 else (i - 5) / 4) * pi / 2
		local inset = r * (1 - (if i < 5 then sin(a) else cos(a)))
		local y = if i < 5 then -size.Y / 2 + r * (1 - cos(a)) else size.Y / 2 - r * (1 - sin(a))
		rows[i + 1] = Mesh.ring(at * cf(0, y, 0) * ang(pi / 2, 0, 0), size.X - inset * 2, size.Z - inset * 2, 36, 5)
	end
	b:loft(rows, c, true, true)
	b:box(v3(size.X + 0.035, 0.05, size.Z + 0.035), 0.022, at * cf(0, size.Y * 0.16, 0), stripe)
	b:box(v3(0.17, 0.2, 0.06), 0.025, at * cf(0, size.Y * 0.16, -size.Z / 2 - 0.02), hex("B9BEC8"))
	local way = {}
	for i = 0, 10 do
		local a = i / 10 * pi
		way[i + 1] = at * v3(cos(a) * 0.24, size.Y / 2 - 0.02 + sin(a) ^ 0.6 * 0.15, 0)
	end
	b:tube(way, 0.032, 6, stripe)
end
WEAR[3] = {
	body_box = function()
		local b = Mesh.new()
		tin(b, cf(0, 0.2, 0), v3(1.56, 0.84, 1.46), hex("DB4A3E"), hex("F4E8CE"))
		badge(b, cf(0.44, 0.12, -0.76) * ang(0, 0, 0.18))
		return Shape.shine(b, "Tin", 0.1)
	end,
	head_boxes = function()
		local b = Mesh.new()
		tin(b, cf(0.05, 1.42, 0.02) * ang(0, 0.12, 0.05), v3(1.5, 0.56, 1.36), hex("3E8F88"), hex("F6C52F"))
		local top = cf(-0.05, 1.92, 0) * ang(0, -0.16, -0.07)
		tin(b, top, v3(1.26, 0.52, 1.14), hex("F6C52F"), hex("DB4A3E"))
		-- paper eyes, so that nobody notices; one of them is coming off
		for i = -1, 1, 2 do
			local p = top * cf(i * 0.3, if i < 0 then 0.06 else -0.02, -0.59) * ang(if i < 0 then 0 else 0.22, 0, 0)
			b:blob(v3(0.32, 0.32, 0.025), 3, p, hex("FFFDF2"))
			b:blob(v3(0.15, 0.15, 0.03), 2, p * cf(i * -0.03, -0.03, -0.008), Shape.INK)
		end
		local grin = {}
		for i = 0, 10 do
			local t = i / 10 * 2 - 1
			grin[i + 1] = top * v3(t * 0.24, -0.17 + 0.07 * t * t, -0.578)
		end
		b:tube(grin, 0.02, 5, hex("D9443A"))
		return Shape.shine(b, "Tins", 0.1)
	end,
}
WEAR[4] = {
	body_coat = function()
		local b = Mesh.new()
		local yellow = hex("F2BE2C")
		local s = Dress.body(b, COAT, {
			cloth = "leather",
			base = yellow,
			second = yellow,
			trim = hex("D99A1E"),
			collar = "none",
			front = "buttons",
			button = hex("3F6FB0"),
			bare = true,
		})
		b:shade({ low = 0.86, high = 1.05, grain = 0.02, under = 0.2 })
		badge(b, Dress.on(s, 0.36, 0.5, 0.05) * ang(0, 0, 0.18))
		return Shape.shine(b, "Raincoat", 0.12)
	end,
	-- the hood, far too big
	head_hood = function()
		local b = Mesh.new()
		local yellow, size, mid = hex("F2BE2C"), SIZE * 1.13, v3(0, 0.68, 0.05)
		b:blob(size, 4, cf(mid), yellow)
		local keep: { number } = {}
		for i = 1, #b.f, 3 do
			local d = ((b.p[b.f[i]] + b.p[b.f[i + 1]] + b.p[b.f[i + 2]]) / 3 - mid) / (size / 2)
			if d.Z > -0.36 and d.Y > -0.95 then
				table.insert(keep, b.f[i])
				table.insert(keep, b.f[i + 1])
				table.insert(keep, b.f[i + 2])
			end
		end
		b.f = keep
		-- the lining, a little darker
		local whole = #keep
		local lining: { [number]: number } = {}
		for i = 1, whole, 3 do
			local three = {}
			for j = 0, 2 do
				local from = keep[i + j]
				if not lining[from] then
					lining[from] = b:vert(mid + (b.p[from] - mid) * 0.965, yellow:Lerp(hex("8A5A1E"), 0.35))
				end
				three[j + 1] = lining[from]
			end
			for _, id in { three[1], three[3], three[2] } do
				table.insert(b.f, id)
			end
		end
		local rim = {}
		for i = 0, 36 do
			local a = i / 36 * 2 * pi
			rim[i + 1] = mid + v3(cos(a) * 0.925, max(-0.8, sin(a) * 0.925), -0.36) * size / 2
		end
		b:tube(rim, 0.055, 7, yellow:Lerp(hex("D99A1E"), 0.4))
		b:tube(
			{ mid + v3(0, 0.5, 0) * size, mid + v3(0, 0.55, 0.12) * size, mid + v3(0, 0.5, 0.26) * size },
			function(t)
				return 0.12 * (1 - t) + 0.02
			end,
			8,
			yellow
		)
		return Shape.shine(b, "Hood", 0.12)
	end,
	arm = function()
		return sleeve(hex("F2BE2C"), hex("D99A1E"))
	end,
}
WEAR[5] = {
	body_coat = function()
		local b = Mesh.new()
		local grey = hex("8B919E")
		local s = Dress.body(b, COAT, {
			cloth = "cord",
			base = grey,
			second = grey,
			trim = hex("565C6B"),
			collar = "none",
			front = "none",
			bare = true,
		})
		b:shade({ low = 0.84, high = 1.05, grain = 0.03, under = 0.2 })
		local from = #b.p
		-- buttons, pockets and a tie: all of them painted on paper and stuck on
		local k = Dress.on(s, 0.66, 0, 0.05)
		b:blob(v3(0.15, 0.12, 0.06), 2, k, hex("A83A44"))
		b:box(v3(0.17, 0.4, 0.025), 0.01, k * cf(0.02, -0.22, -0.03) * ang(0.1, 0, 0.06), hex("A83A44"))
		for side = -1, 1, 2 do
			local edge = {}
			for i = 0, 5 do
				edge[i + 1] = Dress.on(s, 0.72 - i * 0.07, side * (0.75 - 0.1 * i), 0.03)
			end
			Shape.strap(b, edge, 0.14, 0.03, hex("565C6B"))
		end
		for i = 0, 1 do
			b:blob(v3(0.1, 0.1, 0.03), 2, Dress.on(s, 0.2 - i * 0.18, 0.05, 0.03), hex("E0B054"))
		end
		badge(b, Dress.on(s, 0.34, 0.62, 0.05) * ang(0, 0, 0.2))
		Shape.plain(b, from)
		return Shape.wear(b, "Coat", "cord", 1.2)
	end,
	-- a paper beak on a string and two paper feathers: just like the boss
	head_beak = function()
		local b = Mesh.new()
		local p = Shape.spot(SKULL, 0, 0.35, 0)
		local rows, colors = {}, {}
		for i = 0, 5 do
			local t = i / 5
			rows[i + 1] = Mesh.ring(
				cf(p.Position + v3(0, -0.02 * t, 0.04 - t * 0.72)),
				0.27 * (1 - t) + 0.012,
				0.21 * (1 - t) + 0.012,
				14
			)
			colors[i + 1] = hex("F2A33A"):Lerp(hex("E08226"), t * 0.5)
		end
		b:loft(rows, colors, true, true)
		b:tube({
			v3(0.03, 0.43, p.Position.Z + 0.02),
			v3(0.02, 0.365, p.Position.Z - 0.38),
			v3(0, 0.34, p.Position.Z - 0.66),
		}, 0.008, 4, hex("B9641C"))
		for side = -1, 1, 2 do
			local way = {}
			for i = 0, 12 do
				local a = i / 12 * pi
				way[i + 1] = skin(v3(side * sin(a), -0.4 + 0.5 * (i / 12), -cos(a)), 0.008)
			end
			b:tube(way, 0.014, 5, hex("F4E8CE"))
		end
		for i = -1, 1, 2 do
			local at = cf(i * 0.1, 1.24, 0.28) * ang(0.95, i * 0.25, 0)
			b:blob(v3(0.17, 0.85, 0.025), 3, at * cf(0, 0.36, 0), hex("2F3547"))
			b:tube({ at * v3(0, 0, -0.016), at * v3(0, 0.7, -0.016) }, 0.01, 4, hex("6F7890"))
		end
		b:box(v3(0.36, 0.09, 0.02), 0.008, cf(0, 1.32, 0.24) * ang(-1.2, 0, 0.06), hex("E9C98A"))
		return Shape.felt(b, "Paper")
	end,
	arm = function()
		return sleeve(hex("8B919E"), hex("565C6B"))
	end,
	board = function()
		local b = Mesh.new()
		b:box(v3(0.36, 0.46, 0.035), 0.015, cf(0, 0.1, 0), hex("8A5733"))
		b:box(v3(0.31, 0.38, 0.02), 0.006, cf(0, 0.085, -0.02), hex("FFFDF2"))
		b:box(v3(0.15, 0.05, 0.05), 0.015, cf(0, 0.3, -0.02), hex("B9BEC8"))
		-- a sun and a bus, in crayon
		b:tube({
			v3(-0.1, 0.0, -0.034),
			v3(-0.1, 0.09, -0.034),
			v3(0.09, 0.09, -0.034),
			v3(0.1, 0.0, -0.034),
			v3(-0.1, 0.0, -0.034),
		}, 0.01, 4, hex("D9443A"))
		for i = -1, 1, 2 do
			b:blob(v3(0.045, 0.045, 0.02), 1, cf(i * 0.055, -0.01, -0.034), hex("2F3547"))
		end
		b:blob(v3(0.07, 0.07, 0.02), 2, cf(0.08, 0.2, -0.03), hex("F6C52F"))
		return Shape.felt(b, "TinyBoard")
	end,
	crayon = function()
		local b = Mesh.new()
		b:tube({ v3(0, 0.2, 0), v3(0, -0.09, 0) }, 0.036, 8, hex("D9443A"))
		b:tube({ v3(0, -0.09, 0), v3(0, -0.15, 0) }, function(t)
			return 0.034 * (1 - t) + 0.008
		end, 8, hex("D9443A"))
		b:tube({ v3(0, 0.12, 0), v3(0, -0.03, 0) }, 0.039, 8, hex("F4E8CE"))
		return Shape.felt(b, "Crayon")
	end,
}

local NRIG = table.clone(RIG) :: any
NRIG.cap, NRIG.capSize = nil, nil
NRIG.trunk = table.clone(COAT) :: { { number } }
table.insert(NRIG.trunk, { -0.6, 1.3, 1.22 }) -- no paw goes in under the hem
NRIG.dangle = {
	curl = RIG.dangle.curl,
	earL = {
		parent = "head",
		at = cf(-0.37, 1.2, 0.04) * ang(0, 0.2, 0.2),
		stiff = 44,
		damp = 4,
		gain = 1.2,
		droop = 0.5,
		side = -1,
	},
	earR = {
		parent = "head",
		at = cf(0.37, 1.2, 0.04) * ang(0, -0.2, -0.2),
		stiff = 36,
		damp = 3.6,
		gain = 1.4,
		droop = 0.5,
		side = 1,
	},
}
local Nikita = {
	kind = "nikita",
	voice = "alien",
	looks = 5,
	rig = NRIG,
	paper = Alien.paper,
	mouths = mouths,
	mouthKey = "alien",
	long = { salute = 1.6 },
	jobs = function(look: number): { [string]: Shape.Job }
		local out: { [string]: Shape.Job } = table.clone(JOBS :: any)
		if look ~= 1 then
			out.curl = nil :: any
		end
		for name, fn in WEAR[look] do
			out[name] = { key = "nikita" .. look .. name, make = fn }
		end
		return out
	end,
	extra = function(self: any, P: any, dt: number)
		Alien.extra(self, P, dt)
		if self.panting or self.holder or self.rim or (self.shock or 0) > 0 or self.item then
			return
		end
		local t: number = self.t
		if self.bit == "salute" then
			-- as straight as jelly can stand
			local k = clamp(min(self.bitT * 5, (self.bitLong - self.bitT) * 5), 0, 1)
			P.R = P.R:Lerp(v3(0.64, 1.14, -0.62), k)
			if self.look == 5 then
				P.L = v3(-0.3, 0.42, -0.72)
			end
			P.rise += 0.06 * k
			P.pitch += 0.12 * k
			P.browUp, P.mouth, P.gazeCam = 0.6, "grin", true
			P.quick = 240
		elseif self.look == 2 and self.waving <= 0 then
			-- drives: both hands on the plate, leans into the bends, and the motor is his mouth
			local turn = 0.55 * sin(t * 0.9) + 0.25 * sin(t * 2.3)
			self.steer = turn
			local c, s = cos(turn) * 0.42, sin(turn) * 0.42
			P.L, P.R = v3(-c, 0.44 - s, -0.88), v3(c, 0.44 + s, -0.88)
			P.quick = 200
			P.tilt += turn * 0.09
			P.roll += turn * 0.12
			if t % 6 < 3.2 then
				P.mouth, P.roll = "wavy", P.roll + sin(t * 60) * 0.012
			end
		elseif self.look == 5 and self.waving <= 0 then
			P.L = v3(-0.3, 0.42, -0.72)
			P.R = v3(0.36, 0.4, -0.66)
			P.frown = 0.4 -- as strict as the boss
			if (t + self.n) % 7 < 2 then
				P.R = v3(0.0 + 0.07 * sin(t * 11), 0.52 + 0.05 * cos(t * 17), -0.8)
				P.quick, P.gazeYaw, P.gazePitch = 260, 0.25, -0.4
			end
		end
	end,
	after = function(self: any)
		local J = self.J
		local body: CFrame = J.body
		if self.look == 2 then
			local l: Vector3, r: Vector3 = J.foreL * v3(0, -0.46, 0), J.foreR * v3(0, -0.46, 0)
			local x = r - l
			x = if x.Magnitude > 0.1 then x.Unit else body.RightVector
			local back = -body.LookVector
			back = (back - x * back:Dot(x)).Unit
			J.wheel = if self.waving > 0 or self.bit == "salute"
				then cf(l) * body.Rotation * cf(0.3, 0.1, 0)
				else CFrame.fromMatrix((l + r) / 2, x, back:Cross(x), back) * ang(-0.25, 0, 0)
		elseif self.look == 5 then
			J.board = cf(J.foreL * v3(0, -0.46, 0))
				* body.Rotation
				* ang(-0.6, -0.15, 0)
				* ang(0, pi, 0)
				* cf(0, 0, 0.03)
			J.crayon = cf(J.foreR * v3(0, -0.47, -0.03)) * body.Rotation * ang(0.7, 0, 0.4)
		end
	end,
}

return { Alien, thing("extinguisher", 1.56), Nikita }
