--!strict
--!native
--[[ Alien: a soft jelly with one enormous eye, noodle arms and flat feet, still wearing the school cap it stole. Very bad at
being a kid. And the things it can turn into: exactly the same model as the real one, until it squeaks. ]]
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Carve = require(Folk.Carve)
local Shape = require(Folk.Shape)
local Goods = require(Folk.Goods)
local hex, v3, cf, ang = Shape.hex, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, abs, exp, max = math.sin, math.cos, math.pi, math.clamp, math.abs, math.exp, math.max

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
local RIG = {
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
			Carve.skin(
				b,
				Carve.flow(
					Carve.slices({
						{ 0.78, 0.5, 0.46, 0.02 },
						{ 0.7, 0.74, 0.68, 0.02 },
						{ 0.58, 0.96, 0.9, 0.01 },
						{ 0.36, 1.12, 1.06, -0.02 },
						{ 0.1, 1.28, 1.2, -0.03 },
						{ -0.1, 1.34, 1.24, -0.01 },
						{ -0.24, 1.12, 1.02 },
						{ -0.28, 0.5, 0.45 },
					}),
					3
				),
				26,
				Shape.WHITE
			)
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
			local at = CFrame.lookAt(v3(0.13, 0.2, -0.56), v3(0.13 + 0.24, 0.2 + 0.08, -1.56)) * ang(0, 0, 0.12)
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

return { Alien, thing("extinguisher", 1.56) }
