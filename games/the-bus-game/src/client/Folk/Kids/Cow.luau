--!strict
--!native
-- Cow: a broad pale muzzle, a big patch over one eye, soft ears that hang to the sides, two round buds for horns, a tail with a tuft.
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Cub = require(Folk.Cub)
local Dress = require(Folk.Dress)
local Shape = require(Folk.Shape)
local hex, v2, v3, cf, ang = Shape.hex, Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, max = math.sin, math.cos, math.pi, math.clamp, math.max

local EYES: Shape.Eyes =
	{ x = 0.4, y = 0.67, z = -0.47, size = v3(0.29, 0.36, 0.2), turn = 0.46, iris = 0.9, tip = 0.05 }
local bumps: { Shape.Bump } = {}
Shape.pair(bumps, 0.3, -0.4, -0.86, 0.21, 0.065) -- the muzzle: broad, soft, in two halves that run into each other
Shape.pair(bumps, 0.74, -0.3, -0.45, 0.05, 0.1) -- cheeks
Shape.pair(bumps, 0.48, 0.14, -0.84, -0.05, 0.05) -- where the eyes lie
EYES.skull = Shape.skull(v3(1.42, 1.22, 1.18), cf(0, 0.6, 0), bumps)
local SKULL = EYES.skull :: Shape.Skull

-- patch: the colour of its patches. side: over which eye the big one lies, 1 = its right
local FUR: { Cub.Fur } = {
	{ -- Elfi
		fur = hex("B9794F"),
		pale = hex("FBE6D6"),
		inner = hex("F0A898"),
		deep = hex("7E4A30"),
		eye = hex("5A3A24"),
		patch = hex("FFF3DF"),
		side = 1,
	},
	{ -- Benno: the same patch on the other side
		fur = hex("B9794F"),
		pale = hex("FBE6D6"),
		inner = hex("F0A898"),
		deep = hex("7E4A30"),
		eye = hex("5A3A24"),
		patch = hex("FFF3DF"),
		side = -1,
	},
	{ -- Josie
		fur = hex("FBEFDB"),
		pale = hex("F9C6B6"),
		inner = hex("F2AB9E"),
		deep = hex("9A6242"),
		eye = hex("5A3A24"),
		patch = hex("A9694A"),
		side = -1,
	},
	{
		fur = hex("F6EFE6"),
		pale = hex("F6C3BC"),
		inner = hex("F0A9A2"),
		deep = hex("6B6470"),
		eye = hex("3F4A5E"),
		patch = hex("7C7480"),
		side = 1,
	},
}
local COATS: { Dress.Outfit } = {
	{
		cloth = "plaid",
		base = hex("7FA6C4"),
		second = hex("FFF0CF"),
		trim = hex("FFF3D6"),
		collar = "round",
		front = "buttons",
		button = hex("F0C668"),
		bag = hex("C98B3C"),
		trousers = hex("54657F"),
		boot = hex("D9483A"),
	},
	{
		cloth = "stripe",
		base = hex("FFF6E2"),
		second = hex("5E86AE"),
		trim = hex("FFF3D6"),
		collar = "roll",
		front = "bib",
		bag = hex("6E9C5C"),
		trousers = hex("5E86AE"),
		boot = hex("E9B33C"),
	},
	{
		cloth = "knit",
		base = hex("6E9C6A"),
		second = hex("F6E7C6"),
		trim = hex("F6E7C6"),
		collar = "roll",
		front = "bands",
		bag = hex("B4543A"),
		trousers = hex("6B4A34"),
		boot = hex("4F8C86"),
	},
	{
		cloth = "cord",
		base = hex("E6B34F"),
		second = hex("7A4632"),
		trim = hex("FFF0CF"),
		collar = "hood",
		front = "toggles",
		bag = hex("7A5A8E"),
		trousers = hex("5C4A3C"),
		boot = hex("7C5B45"),
	},
}
-- A kid is look number * 7 + 3: Benno is row 1, Elfi row 6, Josie row 8. Nobody else has Benno's fur: he is missing
local LOOKS: { { any } } = {
	{ 2, 4, "plaster" },
	{ 4, 1, "" },
	{ 3, 2, "" },
	{ 1, 3, "" },
	{ 4, 3, "bow" },
	{ 1, 2, "bow" },
	{ 3, 4, "glasses" },
	{ 3, 3, "", true },
	{ 4, 2, "plaster" },
	{ 1, 1, "glasses" },
	{ 4, 4, "" },
	{ 3, 1, "bow" },
}

local TRUNK = {
	{ 0.76, 0.56, 0.52, 0.0 },
	{ 0.66, 0.82, 0.76, 0.0 },
	{ 0.42, 1.06, 0.98, -0.01 },
	{ 0.15, 1.2, 1.1, -0.03 },
	{ -0.05, 1.18, 1.08, -0.02 },
	{ -0.18, 0.96, 0.86 },
	{ -0.23, 0.5, 0.42 },
}

-- a patch with a soft crooked edge
local function blot(d: Vector3, x: number, y: number, z: number, size: number): number
	local to = v3(x, y, z).Unit
	local wave = 0.05 * sin(d.X * 7 + d.Y * 4 + 1) + 0.04 * sin(d.Y * 9 - d.Z * 5)
	local k = clamp((d:Dot(to) - (1 - size) + wave) * 7, 0, 1)
	return k * k * (3 - 2 * k)
end
local function paint(c: Cub.Fur): (Vector3, Vector3) -> Color3
	return function(d, _)
		local s: number = c.side
		local patch = max(
			blot(d, s * 0.62, 0.36, -0.7, 0.2),
			blot(d, -s * 0.5, 0.25, 0.83, 0.26),
			blot(d, s * 0.95, -0.35, 0.3, 0.09)
		)
		local col: Color3 = c.fur:Lerp(c.patch, patch)
		-- the whole muzzle, from cheek to cheek and under the chin
		local m = (d.X / 0.76) ^ 2 + ((d.Y + 0.52) / 0.48) ^ 2
		if d.Z < 0 then
			local k = clamp((1 - m) * 1.9, 0, 1)
			col = col:Lerp(c.pale, k * k * (3 - 2 * k))
		end
		for e = -1, 1, 2 do
			col = col:Lerp(c.inner, clamp(Shape.near(d, v3(e * 0.84, -0.2, -0.56).Unit, 0.024) * 1.1, 0, 0.6))
		end
		return col
	end
end

local function face(b: Mesh.Builder, c: Cub.Fur)
	-- nostrils: two soft dimples, no shine
	for s = -1, 1, 2 do
		b:blob(
			v3(0.085, 0.06, 0.03),
			2,
			Shape.spot(SKULL, s * 0.135, 0.435, 0.0) * ang(0, 0, -s * 0.45),
			c.inner:Lerp(c.deep, 0.5)
		)
	end
	-- the buds: round as peas, beside the cap
	for s = -1, 1, 2 do
		local at = cf(s * 0.5, 1.05, 0.1) * ang(0, 0, -s * 0.58)
		b:blob(v3(0.2, 0.27, 0.2), 3, at * cf(0, 0.05, 0), hex("F3DDB4"), function(d)
			return 1 - 0.08 * max(0, d.Y)
		end)
	end
end

-- a leaf of felt that hangs to the side: narrow at its foot, broad in the middle, round at its end
local function ear(c: Cub.Fur, s: number): Mesh.Builder
	local b = Mesh.new()
	local path = Mesh.curve(
		{ v3(-s * 0.1, 0.02, 0), v3(s * 0.16, 0.03, 0), v3(s * 0.36, -0.1, -0.01), v3(s * 0.47, -0.34, -0.03) },
		9
	)
	local rows = {}
	local n = #path
	for i, p in path do
		local t = (i - 1) / (n - 1)
		local a = path[max(i - 1, 1)]
		local z = path[math.min(i + 1, n)]
		local broad = (0.17 + 0.2 * sin(pi * clamp(t * 0.92 + 0.02, 0, 1)) ^ 0.8) * math.sqrt(max(0.002, 1 - t ^ 3.4))
		rows[i] = Mesh.ring(
			CFrame.lookAt(p, p + (z - a), v3(0, 0, 1)),
			broad,
			0.13 * (1 - 0.45 * t) * math.min(1, broad / 0.16),
			16
		)
	end
	b:loft(rows, if c.side == s then c.patch else c.fur)
	Shape.lining(b, path, 0.22, 0.82, function(t)
		return 0.2 * sin(pi * clamp(t, 0.1, 0.9)) ^ 0.6
	end, 0.05, 0.05, c.inner)
	b:shade({ low = 0.95, high = 1.03, grain = 0.02, under = 0.08 })
	return b
end

-- thin, comes round beside the bag and hangs; the tuft is one soft drop
local function tail(c: Cub.Fur): Mesh.Builder
	local b = Mesh.new()
	b:tube(
		Mesh.curve({
			v3(0, 0, -0.1),
			v3(-0.28, 0.04, 0.12),
			v3(-0.62, 0.16, 0.16),
			v3(-0.86, 0.1, 0.1),
			v3(-0.96, -0.12, 0.04),
		}, 6),
		function(t)
			return 0.066 - 0.016 * t
		end,
		9,
		c.fur
	)
	b:blob(v3(0.32, 0.42, 0.32), 3, cf(-0.99, -0.27, 0.03) * ang(0, 0, -0.16), c.deep, function(d)
		return 1 - 0.3 * max(0, d.Y) + 0.07 * sin(math.atan2(d.Z, d.X) * 5) * (1 - d.Y * d.Y)
	end)
	b:shade({ low = 0.92, high = 1.04, grain = 0.02, under = 0.1 })
	return b
end

-- lashes: one soft line along the upper edge of the eye. It lies on the fur, nothing stands off the face
local function lash(b: Mesh.Builder, e: Shape.Eyes)
	local rx, ry, m = e.size.X / 2, e.size.Y / 2, e.size.X / EYES.size.X
	for s = -1, 1, 2 do
		local function on(a: number, k: number): Vector3
			local x, y = s * (e.x + cos(a) * rx * k), e.y + sin(a) * ry * k
			return v3(x, y, (Shape.front(e.skull :: Shape.Skull, x, y)) - 0.012)
		end
		-- thin at the inner corner, full at the outer one, and there it runs out in one soft stroke
		local line = {}
		for i = 0, 12 do
			line[i + 1] = on(pi * (0.84 - 0.72 * i / 12), 1.0)
		end
		line[14], line[15] = on(pi * 0.1, 1.12), on(pi * 0.13, 1.26)
		b:tube(Mesh.curve(line, 2), function(t)
			return m * (0.006 + 0.017 * sin(pi * clamp(t, 0, 1) ^ 1.7))
		end, 6, Shape.INK)
	end
end

local MOUTH = v3(0, 0.31, -0.76)
local on: Shape.On = { skull = SKULL, at = MOUTH, tip = 0.06, high = 0.6, proud = 0.008 }
local mouths = Shape.mouths(0.34, false, nil, nil, on)
mouths.smile = Cub.line(on, 0.34, 0.021, function(t)
	return 0.075 * t * t - 0.055
end)

local Cow = Cub.new({
	kind = "cow",
	key = "cow",
	fur = FUR,
	coats = COATS,
	looks = LOOKS,
	tall = 0.1,
	eyes = EYES,
	lash = lash,
	lid = 0.25,
	paint = paint,
	face = face,
	pieces = {
		earL = function(c)
			return ear(c, -1)
		end,
		earR = function(c)
			return ear(c, 1)
		end,
		brush = tail,
	},
	mouths = mouths,
	frame = hex("B4483A"),
	bow = { on = cf(0.6, 0.93, -0.3) * ang(0.2, -0.72, -0.3), colour = hex("E04436"), size = 0.86 }, -- tied to the horn,
	plaster = v2(-0.42, 0.36),
	rig = {
		trunk = TRUNK,
		hip = 0.48,
		neck = v3(0, 0.73, -0.02),
		shoulder = v3(0.45, 0.52, -0.05),
		arm = 0.33,
		foreLong = 0.39,
		soft = { 0.17, 0.145 },
		leg = { x = 0.24, long = 0.48 },
		sitUp = 0.16,
		mouth = MOUTH,
		mouthTip = 0.06,
		nose = v3(0.12, 0.42, -0.78),
		tip = { at = Shape.spot(SKULL, 0, 0.42, 0.004), size = v3(0.34, 0.15, 0.05), drip = 0.04 },
		brow = v3(0.33, 0.96, -0.41),
		cap = cf(0, 1.16, -0.04) * ang(-0.05, 0, 0.03),
		capSize = 0.74,
		bag = cf(0, 0.32, 0.5),
		gait = "step",
		stride = 0.86,
		swing = 0.62,
		waddle = 0.1,
		dangle = {
			earL = {
				parent = "head",
				at = cf(-0.62, 0.88, 0.16),
				stiff = 60,
				damp = 5,
				gain = 1.1,
				droop = 0.5,
				side = -1,
			},
			earR = {
				parent = "head",
				at = cf(0.62, 0.88, 0.16),
				stiff = 60,
				damp = 5,
				gain = 1.1,
				droop = 0.5,
				side = 1,
			},
			brush = { parent = "body", at = cf(0, 0.02, 0.42), stiff = 40, damp = 4.5, wag = 0.22 },
		},
	},
})

-- In every curve Elfi reaches for Josie's paw, and Josie's is there already. f:paws(seconds): now, without a curve
local ELFI, JOSIE = 57 * 7 + 3, 59 * 7 + 3 -- looks, as in Sim/Plan
local MATE: { [number]: number } = { [ELFI] = JOSIE, [JOSIE] = ELFI }
function Cow.extra(self: any, P: any, dt: number)
	local mate = MATE[self.look]
	if not mate then
		return
	end
	local other, side = nil, 0
	if self.s > 0.9 and not (self.wish or self.item or self.radio or self.holder or self.cardModel or self.sulking) then
		other, side = self.neighbour(self)
	end
	local near = other ~= nil
		and other.kind == "cow"
		and other.look == mate
		and not (other.wish or other.item or other.radio)
	local grip: any = self.grip or { k = 0, side = 1, till = 0 }
	self.grip = grip
	if near then
		grip.side = side
		if math.abs(self.bend) > 0.3 or self.t < (self.pawsTill or 0) then
			grip.till = self.t + 1.4 -- not let go at once
		end
	end
	local held = near and self.t < grip.till
	grip.k = clamp(grip.k + (if held then dt * 3.5 else -dt * 2.5), 0, 1)
	if grip.k > 0 then
		local k = grip.k * grip.k * (3 - 2 * grip.k)
		local n = if grip.side > 0 then "R" else "L"
		if other and self.J.body then
			-- the same place for both, half way between the two seats, Josie's paw from below
			local mid = self.root.Position:Lerp(other.root.Position, 0.5)
				+ v3(0, BusPlan.SEAT_Y + (if self.look == JOSIE then 0.4 else 0.52), 0)
				+ self.root.LookVector * 0.42
			grip.at = self.J.body:PointToObjectSpace(mid)
		end
		P[n] = P[n]:Lerp(grip.at or P[n], k)
		P.side += grip.side * 0.34 * k
		P.tilt *= 1 - 0.7 * k
		if self.look == ELFI then
			P.gazeAt = P.gazeAt or (other and other:head().Position)
			P.browUp = math.max(P.browUp, 0.5 * k)
		end
	end
end

return Cow
