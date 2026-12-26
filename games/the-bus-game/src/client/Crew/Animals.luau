--!strict
--!native
--[[ Animals: heads, paws and tails of the five you can be, and how each one fills the same raincoat.
Every head has its origin where it sits on the neck, every paw at the wrist with the fingers along -Y. All look to -Z.
Eyes, brows and mouth are parts of their own, so that they can blink, worry and scream.

  Animals.SPEC[name]              numbers of its body
  Animals.get(name) -> Set        its templates; the first call builds them and yields ]]
local client = script.Parent.Parent
local Mesh = require(client.Kit.Mesh)
local Carve = require(client.Road.Kit.Carve)
local Paint = require(client.Road.Kit.Paint)
local Art = require(client.Bus.Inside.Art)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Animals = {}
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos, abs = math.pi, math.sin, math.cos, math.abs
local clamp = math.clamp
local C = Art.colour

export type Spec = {
	coat: Vector3, -- how the raincoat is stretched
	neck: Vector3, -- where the head sits
	eye: Vector3, -- of the right one, from the neck
	eyeTurn: number, -- how far the eyes look to the sides
	brow: Vector3,
	mouth: Vector3, -- a scream opens here
	cap: Vector3, -- the cap, from the neck, and its size
	capSize: number,
	hood: number, -- size of the hood when it is up
	hoodAt: Vector3, -- its foot, from the neck
	arm: number, -- length of the arms
	paw: number,
	step: number, -- 1 = as long as the bear's
	sway: number, -- how much it waddles
	face: number, -- how big the head is while it looks out of the ball
	faceAt: Vector3,
	fur: Color3,
}
export type Set = {
	head: MeshPart?,
	eye: MeshPart?,
	brow: MeshPart?,
	mouth: MeshPart?,
	right: MeshPart?,
	left: MeshPart?,
	rightShut: MeshPart?, -- the same paws around something
	leftShut: MeshPart?,
	tail: MeshPart?,
}

Animals.NAMES = { "bear", "goose", "toad", "badger", "goat" }
Animals.SPEC = {
	bear = {
		coat = v3(0.91, 1.00, 0.95),
		neck = v3(0, 3.66, -0.05),
		eye = v3(0.42, 0.9, -0.8),
		eyeTurn = 0.3,
		brow = v3(0.42, 1.22, -0.76),
		mouth = v3(0, 0.36, -1.08),
		cap = v3(0, 1.42, -0.02),
		capSize = 1.02,
		hood = 1.02,
		hoodAt = v3(0, 0.02, 0.34),
		arm = 1,
		paw = 1.08,
		step = 1,
		sway = 1,
		face = 0.62,
		faceAt = v3(0, -0.42, -0.62),
		fur = c(166, 104, 62),
	},
	goose = {
		coat = v3(0.77, 0.98, 0.90),
		neck = v3(0, 3.56, -0.04),
		eye = v3(0.33, 1.52, -0.46),
		eyeTurn = 0.75,
		brow = v3(0.2, 1.4, 0),
		mouth = v3(0, 1.27, -0.78),
		cap = v3(0, 1.72, -0.04),
		capSize = 0.7,
		hood = 0.82,
		hoodAt = v3(0, 0.72, 0.3),
		arm = 0.98,
		paw = 1.02,
		step = 0.92,
		sway = 1.5,
		face = 0.8,
		faceAt = v3(0, -1.06, -0.74),
		fur = c(250, 246, 236),
	},
	toad = {
		coat = v3(0.96, 0.93, 1.01),
		neck = v3(0, 3.36, -0.05),
		eye = v3(0.66, 1.2, -0.4),
		eyeTurn = 0.35,
		brow = v3(0.65, 1.49, -0.4),
		mouth = v3(0, 0.38, -1),
		cap = v3(0, 1.14, 0.02),
		capSize = 0.74,
		hood = 1.12,
		hoodAt = v3(0, -0.1, 0.4),
		arm = 0.94,
		paw = 1.1,
		step = 0.84,
		sway = 0.7,
		face = 0.58,
		faceAt = v3(0, -0.4, -0.62),
		fur = c(134, 172, 82),
	},
	badger = {
		coat = v3(0.84, 0.95, 0.90),
		neck = v3(0, 3.46, -0.05),
		eye = v3(0.36, 0.86, -0.66),
		eyeTurn = 0.34,
		brow = v3(0.36, 1.2, -0.66),
		mouth = v3(0, 0.28, -1.05),
		cap = v3(0, 1.28, 0.02),
		capSize = 0.9,
		hood = 0.94,
		hoodAt = v3(0, 0, 0.34),
		arm = 0.96,
		paw = 1,
		step = 0.92,
		sway = 0.85,
		face = 0.66,
		faceAt = v3(0, -0.42, -0.58),
		fur = c(74, 70, 78),
	},
	goat = {
		coat = v3(0.77, 1.02, 0.83),
		neck = v3(0, 3.72, -0.05),
		eye = v3(0.46, 0.98, -0.5),
		eyeTurn = 0.62,
		brow = v3(0.44, 1.27, -0.52),
		mouth = v3(0, 0.3, -1.1),
		cap = v3(0, 1.36, -0.26),
		capSize = 0.74,
		hood = 0.95,
		hoodAt = v3(0, 0, 0.32),
		arm = 1.03,
		paw = 0.94,
		step = 1.06,
		sway = 0.8,
		face = 0.7,
		faceAt = v3(0, -0.52, -0.62),
		fur = c(236, 220, 194),
	},
} :: { [string]: Spec }

local INK = c(38, 28, 34)
local ROSE = c(232, 142, 128)

-- short hair, painted with a fine brush downwards. Nearly white: the colours of the mesh show through
local function fur(): Content?
	if not Surface.woven() then
		return nil -- threads and hairs belong to the old look (docs/look.md)
	end
	return Art.once("fur", function()
		return Paint.image(192, 192, function(px: number, py: number)
			local bend = math.noise(px * 0.02, py * 0.02, 5) * 9
			local a = math.noise((px + bend) * 0.33, py * 0.045, 1)
			local b = math.noise((px - bend) * 0.8, py * 0.09, 2)
			local k = 0.94 + a * 0.16 + b * 0.12
			return k, k, k * 0.985, 1
		end)
	end)
end

local function both(fn: (number) -> ())
	fn(-1)
	fn(1)
end

-- a smile: a dark line under the nose, w wide
local function smile(b: Mesh.Builder, at: Vector3, w: number, drop: number, back: number)
	-- the corners go up: these are the friendliest people in town
	b:tube(
		Mesh.curve({
			at + v3(-w, drop * 1.35, back),
			at + v3(-w * 0.72, -drop * 0.35, back * 0.55),
			at + v3(-w * 0.34, -drop * 0.75, back * 0.16),
			at,
			at + v3(w * 0.34, -drop * 0.75, back * 0.16),
			at + v3(w * 0.72, -drop * 0.35, back * 0.55),
			at + v3(w, drop * 1.35, back),
		}, 4),
		0.03,
		6,
		INK
	)
	both(function(s)
		b:blob(Vector3.one * 0.08, 0, cf(at + v3(s * w, drop * 1.35, back)), INK)
	end)
end

type Maker = () -> Mesh.Builder
local HEAD: { [string]: Maker } = {}

function HEAD.bear()
	local b = Mesh.new()
	local fur_, light = Animals.SPEC.bear.fur, c(236, 196, 146)
	b:blob(v3(1.96, 1.6, 1.74), 3, cf(0, 0.76, -0.02), fur_, function(d)
		-- fat cheeks, and hair that stands off a little
		return 1 + 0.1 * math.max(0, -d.Y) * abs(d.X) + math.noise(d.X * 7, d.Y * 5, d.Z * 7) * 0.035
	end)
	b:blob(v3(0.98, 0.72, 0.78), 2, cf(0, 0.52, -0.8), light)
	b:blob(v3(0.42, 0.28, 0.24), 2, cf(0, 0.74, -1.15), INK)
	-- the wet light on a nose is only a bit brighter than the nose: never a white sticker
	b:blob(v3(0.2, 0.08, 0.06), 2, cf(-0.03, 0.835, -1.21) * ang(0.7, 0, 0), INK:Lerp(c(250, 236, 226), 0.26))
	b:tube({ v3(0, 0.62, -1.19), v3(0, 0.46, -1.19) }, 0.024, 5, INK)
	smile(b, v3(0, 0.45, -1.185), 0.27, 0.075, 0.13)
	both(function(s)
		b:blob(v3(0.66, 0.66, 0.34), 2, cf(s * 0.76, 1.4, 0.1) * ang(0, s * -0.25, 0), fur_)
		b:blob(v3(0.4, 0.4, 0.16), 2, cf(s * 0.75, 1.39, -0.06) * ang(0, s * -0.25, 0), ROSE:Lerp(light, 0.3))
		b:blob(v3(0.34, 0.2, 0.12), 1, cf(s * 0.68, 0.56, -0.66) * ang(0, s * -0.75, 0), ROSE)
	end)
	-- a tuft that no comb has ever beaten
	for i = -1, 1 do
		b:blob(v3(0.16, 0.4, 0.16), 1, cf(i * 0.1, 1.56, 0.3) * ang(0.5, 0, -i * 0.5), fur_)
	end
	return b
end

function HEAD.goose()
	local b = Mesh.new()
	local white, orange = Animals.SPEC.goose.fur, c(244, 142, 46)
	b:tube(
		Mesh.curve({ v3(0, -0.35, 0.02), v3(0, 0.2, 0.16), v3(0, 0.72, 0.1), v3(0, 1.2, -0.06), v3(0, 1.42, -0.12) }, 5),
		function(t)
			return 0.52 - 0.2 * t ^ 0.7 + 0.02 * sin(t * 40)
		end,
		22,
		white
	)
	b:blob(v3(0.94, 0.9, 1.1), 3, cf(0, 1.44, -0.14), white)
	-- the beak: upper half a little longer, with a nail at its tip
	local rows = {
		{ -0.52, 0.56, 0.44, 1.4 },
		{ -0.72, 0.5, 0.34, 1.38 },
		{ -0.95, 0.42, 0.22, 1.33 },
		{ -1.16, 0.36, 0.15, 1.31 },
		{ -1.27, 0.2, 0.08, 1.31 },
	}
	local up, low = {}, {}
	for i, q in rows do
		up[i] = Mesh.ring(cf(0, q[4] + q[3] * 0.14, q[1]), q[2], q[3] * 0.72, 16, 2.4)
		low[i] = Mesh.ring(cf(0, q[4] - q[3] * 0.34, q[1] * 0.97), q[2] * 0.88, q[3] * 0.4, 14, 2.4)
	end
	b:loft(up, orange)
	b:loft(low, orange:Lerp(C.oak, 0.25))
	b:tube(
		Mesh.curve({
			v3(-0.27, 1.38, -0.6),
			v3(-0.21, 1.3, -0.95),
			v3(0, 1.29, -1.26),
			v3(0.21, 1.3, -0.95),
			v3(0.27, 1.38, -0.6),
		}, 5),
		0.018,
		4,
		INK
	)
	both(function(s)
		b:blob(v3(0.03, 0.04, 0.12), 0, cf(s * 0.12, 1.5, -0.8), INK)
		b:blob(v3(0.12, 0.17, 0.26), 1, cf(s * 0.42, 1.34, -0.34), ROSE)
	end)
	for i = -1, 1 do
		b:blob(v3(0.1, 0.42, 0.12), 1, cf(i * 0.1, 1.88, 0.24) * ang(0.7, 0, -i * 0.5), white)
	end
	return b
end

function HEAD.toad()
	local b = Mesh.new()
	local skin, belly, dark = Animals.SPEC.toad.fur, c(238, 228, 168), c(96, 132, 60)
	b:blob(v3(2.4, 1.4, 1.96), 3, cf(0, 0.52, -0.08), skin, function(d)
		return 1 + 0.07 * abs(d.X) * math.max(0, 0.4 - abs(d.Y)) + math.noise(d.X * 5, d.Y * 5, d.Z * 5) * 0.03
	end)
	b:blob(v3(2.02, 0.86, 1.62), 3, cf(0, 0.22, -0.26), belly)
	-- the mouth goes nearly all the way round
	local line = {}
	for i = -7, 7 do
		local a = i / 7 * 1.22
		local p = v3(sin(a) * 1.14, 0.35 + (abs(i) / 7) ^ 1.9 * 0.44, -0.1 - cos(a) * 0.97)
		-- drawn on the skin, all the way: the ends must not stand off like pins
		local mid, half = v3(0, 0.52, -0.08), v3(1.2, 0.7, 0.98)
		local d = ((p - mid) / half).Unit
		line[i + 8] = mid + d * half * (1 + 0.07 * abs(d.X) * math.max(0, 0.4 - abs(d.Y)))
	end
	b:tube(line, 0.034, 6, INK)
	both(function(s)
		b:blob(Vector3.one * 0.085, 1, cf(line[if s < 0 then 1 else 15]), INK)
		b:blob(v3(0.76, 0.76, 0.74), 3, cf(s * 0.62, 1.16, -0.16), skin)
		b:blob(v3(0.07, 0.05, 0.05), 0, cf(s * 0.13, 0.74, -1), INK)
		b:blob(v3(0.36, 0.2, 0.14), 1, cf(s * 0.86, 0.5, -0.7) * ang(0, s * -0.9, 0), ROSE)
	end)
	for i, q in
		{
			{ 0.95, 0.86, -0.3, 0.2 },
			{ -0.98, 0.8, -0.24, 0.16 },
			{ 0.3, 1.18, 0.32, 0.2 },
			{ -0.42, 1.12, 0.42, 0.24 },
			{ 0.82, 0.92, 0.4, 0.22 },
			{ -0.9, 0.9, 0.36, 0.18 },
			{ 0.05, 0.98, 0.68, 0.24 },
			{ 0.26, 1.02, -0.62, 0.12 },
			{ -0.24, 1.08, -0.52, 0.1 },
		} :: { { number } }
	do
		b:blob(
			Vector3.one * q[4],
			1,
			cf(q[1], q[2], q[3]),
			if i % 2 == 0 then dark:Lerp(skin, 0.4) else skin:Lerp(belly, 0.25)
		)
	end
	return b
end

function HEAD.badger()
	local b = Mesh.new()
	local white, black, grey = c(250, 242, 228), c(48, 42, 50), c(150, 144, 148)
	b:blob(v3(1.72, 1.42, 1.56), 4, cf(0, 0.68, 0), white, function(d)
		return 1 + 0.12 * math.max(0, -d.Y) * abs(d.X) + math.noise(d.X * 8, d.Y * 6, d.Z * 8) * 0.03
	end)
	b:blob(v3(0.88, 0.7, 1.2), 3, cf(0, 0.44, -0.72) * ang(-0.1, 0, 0), white)
	b:paint(function(p, col)
		-- two black bands from the nose over the eyes to the ears, grey behind
		local x = abs(p.X)
		local mid = 0.2 + math.clamp((p.Z + 1.2) / 1.9, 0, 1) * 0.3
		local half = 0.09 + math.clamp((p.Z + 1.2) / 1.7, 0, 1) * 0.15
		local on = Paint.smooth(half + 0.05, half - 0.05, abs(x - mid)) * Paint.smooth(0.42, 0.62, p.Y)
		local back = Paint.smooth(0.3, 0.7, p.Z)
		return col:Lerp(black, on):Lerp(grey, back * (1 - on * 0.5))
	end)
	b:blob(v3(0.4, 0.3, 0.28), 2, cf(0, 0.6, -1.3), INK)
	b:blob(v3(0.2, 0.08, 0.06), 2, cf(-0.03, 0.7, -1.375) * ang(0.7, 0, 0), INK:Lerp(white, 0.26))
	b:tube({ v3(0, 0.48, -1.34), v3(0, 0.34, -1.3) }, 0.022, 5, INK)
	smile(b, v3(0, 0.34, -1.3), 0.24, 0.06, 0.16)
	both(function(s)
		b:blob(v3(0.46, 0.46, 0.24), 2, cf(s * 0.72, 1.22, 0.16) * ang(0, s * -0.3, 0), black)
		b:blob(v3(0.4, 0.2, 0.2), 1, cf(s * 0.76, 1.38, 0.12) * ang(0, 0, s * -0.5), white)
		b:blob(v3(0.24, 0.24, 0.1), 1, cf(s * 0.71, 1.19, 0.04) * ang(0, s * -0.3, 0), ROSE)
		-- small round glasses, brass, bent once and bent back
		local at = cf(s * 0.37, 0.86, -0.82) * ang(0.1, s * -0.3, 0)
		local ring = {}
		for i = 0, 18 do
			ring[i + 1] = at * v3(cos(i / 9 * pi) * 0.28, sin(i / 9 * pi) * 0.28, 0)
		end
		b:tube(ring, 0.034, 6, C.brass)
		b:tube({ at * v3(s * 0.28, 0.05, 0), v3(s * 0.86, 0.95, -0.2) }, 0.028, 5, C.brass)
		-- whiskers
		for i = -1, 1 do
			b:tube(
				{ v3(s * 0.32, 0.44, -1.08), v3(s * 0.74, 0.44 + i * 0.13, -1.1), v3(s * 0.94, 0.38 + i * 0.2, -1.02) },
				0.011,
				3,
				black
			)
		end
	end)
	b:tube(Mesh.curve({ v3(-0.12, 0.92, -0.93), v3(0, 0.98, -0.97), v3(0.12, 0.92, -0.93) }, 3), 0.034, 6, C.brass)
	return b
end

function HEAD.goat()
	local b = Mesh.new()
	local coat, brown, horn = Animals.SPEC.goat.fur, c(168, 114, 74), c(196, 168, 132)
	b:blob(v3(1.3, 1.36, 1.44), 3, cf(0, 0.8, 0), coat, function(d)
		return 1 + math.noise(d.X * 7, d.Y * 5, d.Z * 7) * 0.05
	end)
	b:blob(v3(0.92, 0.82, 1.16), 3, cf(0, 0.52, -0.66) * ang(-0.16, 0, 0), coat)
	b:paint(function(p, col)
		-- one brown patch around the left eye and a brown nose
		local d = (p - v3(-0.5, 1.05, -0.45)).Magnitude
		local e = Paint.smooth(-0.92, -1.12, p.Z)
		return col:Lerp(brown, math.max(Paint.smooth(0.55, 0.42, d), e * 0.55))
	end)
	b:blob(v3(0.44, 0.24, 0.2), 1, cf(0, 0.62, -1.18), c(214, 138, 122))
	both(function(s)
		b:blob(v3(0.08, 0.05, 0.05), 0, cf(s * 0.1, 0.65, -1.27), INK)
		-- ears that hang to the sides
		local e = cf(s * 0.98, 0.9, 0.12) * ang(0, s * 0.25, s * -0.42)
		b:blob(v3(1.02, 0.4, 0.2), 2, e, if s < 0 then brown else coat)
		b:blob(v3(0.76, 0.24, 0.12), 2, e * cf(0, -0.02, -0.08), ROSE)
		-- horns with rings, one a little shorter
		local long = if s < 0 then 0.86 else 1
		local path = Mesh.curve({
			v3(s * 0.28, 1.26, 0.06),
			v3(s * 0.36, 1.26 + 0.42 * long, 0.16),
			v3(s * 0.52, 1.26 + 0.6 * long, 0.5 * long),
			v3(s * 0.66, 1.26 + 0.42 * long, 0.86 * long),
		}, 6)
		b:tube(path, function(t)
			return (0.19 - t * 0.14) * (1 + 0.09 * sin(t * 44))
		end, 10, horn)
	end)
	b:tube({ v3(0, 0.52, -1.24), v3(0, 0.38, -1.2) }, 0.022, 5, INK)
	smile(b, v3(0, 0.37, -1.2), 0.25, 0.05, 0.18)
	-- a beard, and hair between the horns
	for i = -1, 1 do
		b:blob(
			v3(0.24, 0.62, 0.26),
			1,
			cf(i * 0.12, 0.02, -0.72 + abs(i) * 0.08) * ang(0.18, 0, i * 0.16),
			c(250, 240, 220)
		)
	end
	for i = 0, 4 do
		b:blob(
			v3(0.24, 0.4, 0.24),
			1,
			cf((i - 2) * 0.13, 1.42, -0.32 + (i % 2) * 0.16) * ang(-0.6, 0, (2 - i) * 0.25),
			c(250, 240, 220)
		)
	end
	-- it is always eating something
	b:tube(Mesh.curve({ v3(0.16, 0.36, -1.12), v3(0.42, 0.34, -1.3), v3(0.7, 0.46, -1.28) }, 4), 0.026, 5, C.moss)
	for i = 0, 6 do
		local a = i / 7 * 2 * pi
		b:blob(v3(0.13, 0.05, 0.1), 0, cf(0.74, 0.5, -1.28) * ang(0.5, 0.4, a) * cf(0.1, 0, 0), C.cream)
	end
	b:blob(Vector3.one * 0.12, 1, cf(0.74, 0.5, -1.31), C.mustard)
	return b
end

-- one eye, looking to -Z, its middle at 0,0,0. All of them dark buttons with two lights: yellow ones looked eerie
local EYE: { [string]: Maker } = {}
local function bead(b: Mesh.Builder, w: number, h: number)
	b:blob(v3(w, h, 0.2), 2, nil, INK)
	b:blob(v3(w * 0.36, h * 0.3, 0.06), 1, cf(-w * 0.17, h * 0.22, -0.085), Color3.new(1, 1, 1))
	b:blob(v3(w * 0.16, h * 0.13, 0.05), 0, cf(w * 0.18, -h * 0.2, -0.09), c(220, 206, 214))
end
function EYE.bear()
	local b = Mesh.new()
	bead(b, 0.29, 0.36)
	return b
end
function EYE.goose()
	local b = Mesh.new()
	bead(b, 0.23, 0.27)
	return b
end
function EYE.badger()
	local b = Mesh.new()
	b:blob(v3(0.42, 0.44, 0.16), 2, cf(0, 0, 0.04), c(252, 246, 232))
	bead(b, 0.27, 0.33)
	return b
end
function EYE.toad()
	local b = Mesh.new()
	b:blob(v3(0.52, 0.52, 0.34), 2, cf(0, 0, 0.06), INK)
	bead(b, 0.46, 0.5)
	return b
end
function EYE.goat()
	local b = Mesh.new()
	bead(b, 0.32, 0.38)
	return b
end

-- a right paw; the left one is its mirror image. Thumb to -Z, palm to -X. `shut` is 0 for a relaxed soft paw and 1 for a
-- closed grip around a bar/handle running along Z through Animals.HOLD. Soft, plump, storybook shapes: no sharp claws or sticks.
Animals.HOLD = v3(-0.26, -0.44, 0)
local PAW: { [string]: (number) -> Mesh.Builder } = {}
type ToeSpec = { from: Vector3, spread: number, long: number, thick: number }

-- one plump toe in one piece: relaxed it lies in a soft arch, `shut` it goes once around the bar in Animals.HOLD
local function toe(b: Mesh.Builder, spec: ToeSpec, shut: number, col: Color3, tip: Color3?, bean: Color3?)
	local r, from = spec.thick, spec.from
	local path
	if shut > 0.5 then
		local hold = Animals.HOLD
		local around = 0.19 + r
		path = { from }
		for i = 0, 4 do
			local a = 0.35 + i * 0.68
			table.insert(path, v3(hold.X + cos(a) * around * 0.92, hold.Y - sin(a) * around, from.Z * 0.94))
		end
	else
		local turn = cf(from) * ang(spec.spread, 0, 0)
		path = {
			from,
			turn * v3(-0.02, -spec.long * 0.45, 0),
			turn * v3(-0.07, -spec.long * 0.8, 0),
			turn * v3(-0.15, -spec.long * 1.08, 0),
		}
	end
	local curve = Mesh.curve(path, 4)
	local n = #curve
	b:tube(curve, function(t: number)
		-- a little fuller towards the end, as on a soft toy
		return r * (0.94 + 0.14 * sin(clamp(t, 0, 1) * pi * 0.85))
	end, 12, col)
	local last = curve[n]
	local wide = if shut > 0.5 then 2.08 else 2.3 -- seen from the back, too, the ends of the toes have their own colour
	b:blob(v3(r * wide, r * wide, r * wide), 2, cf(last), tip or col)
	if bean and shut < 0.5 then
		b:blob(v3(r * 0.7, r * 1.35, r * 1.3), 2, cf(last + v3(-r * 0.76, 0, 0)), bean)
	end
end

local function thumb(b: Mesh.Builder, shut: number, radius: number, col: Color3, tip: Color3?, bean: Color3?)
	local path = if shut > 0.5
		then { v3(-0.02, -0.08, -0.18), v3(-0.12, -0.17, -0.35), v3(-0.25, -0.21, -0.45), v3(-0.38, -0.25, -0.47) }
		else { v3(-0.02, -0.1, -0.2), v3(-0.05, -0.17, -0.31), v3(-0.08, -0.23, -0.37), v3(-0.11, -0.28, -0.4) }
	local curve = Mesh.curve(path, 4)
	b:tube(curve, function(t: number)
		return radius * (1.02 + 0.1 * sin(clamp(t, 0, 1) * pi * 0.85))
	end, 12, col)
	local last = curve[#curve]
	b:blob(v3(radius * 2.1, radius * 2.1, radius * 2.1), 2, cf(last), tip or col)
	if bean and shut < 0.5 then
		b:blob(v3(radius * 0.7, radius * 1.2, radius * 1.2), 2, cf(last + v3(-radius * 0.74, 0, 0.02)), bean)
	end
end

-- wrist, a round back and the ridge the toes grow out of, as one soft shape
local function hand(b: Mesh.Builder, col: Color3, palm: Vector3?)
	b:blob(v3(0.47, 0.7, 0.48), 3, cf(0, 0.08, 0), col)
	b:blob(palm or v3(0.5, 0.68, 0.76), 3, cf(-0.01, -0.18, 0), col)
	b:blob(v3(0.36, 0.34, 0.72), 3, cf(-0.03, -0.4, 0), col)
end

local function softPaw(b: Mesh.Builder, shut: number, col: Color3, options: any)
	-- fur that sticks out over the cuff
	if options.fluff then
		for i = 0, 11 do
			local a = i / 12 * pi * 2
			b:blob(v3(0.2, 0.2, 0.2), 2, cf(cos(a) * 0.21, 0.07 + (i % 2) * 0.035, sin(a) * 0.235), options.fluff)
		end
	end
	if shut < 0.5 then
		-- open it is a plush paw: a round back and four plump toes in a row, no thumb. With long toes and a thumb they were bald
		-- human hands right before your eyes (the owner, 25 December 2026)
		b:blob(v3(0.47, 0.7, 0.5), 3, cf(0, 0.06, 0), col)
		b:blob(v3(0.5, 0.66, 0.88), 3, cf(-0.03, -0.2, 0), col)
		local long, wide = options.long or 0.36, options.wide or 0.215
		for i = 0, 3 do
			local k = i - 1.5
			local at = cf(-0.03, -0.56 + abs(k) * abs(k) * 0.055, k * wide) * ang(k * 0.16, 0, 0)
			b:blob(v3(0.34, long, 0.265), 3, at, options.tip or col)
			if options.bean then
				b:blob(v3(0.12, 0.17, 0.15), 2, at * cf(-0.13, -0.06, 0), options.bean)
			end
			if options.web and i < 3 then
				b:blob(v3(0.12, 0.26, 0.2), 2, cf(-0.03, -0.56, (k + 0.5) * wide), options.web)
			end
		end
		if options.pad then
			b:blob(v3(0.12, 0.34, 0.44), 2, cf(-0.24, -0.2, 0.02), options.pad)
		end
		return
	end
	hand(b, col, options.palm)
	for i = -1, 1 do
		toe(b, {
			from = v3(-0.02, -0.42 + abs(i) * 0.05, i * 0.235),
			spread = i * -0.16,
			long = 0.32 * (if i == 0 then 1.08 else 0.94),
			thick = 0.128 * (if i == 0 then 1.04 else 0.98),
		}, shut, col, options.tip)
	end
	thumb(b, shut, 0.13, col, options.tip)
end

function PAW.bear(shut)
	local b = Mesh.new()
	local coat = Animals.SPEC.bear.fur:Lerp(c(236, 196, 146), 0.32) -- before your own eyes it is mostly in the shade
	local pad = ROSE:Lerp(c(236, 196, 146), 0.28)
	softPaw(
		b,
		shut,
		coat,
		{ pad = pad, bean = pad, tip = coat:Lerp(c(246, 214, 170), 0.8), fluff = coat:Lerp(c(246, 214, 170), 0.5) }
	)
	return b
end

function PAW.badger(shut)
	local b = Mesh.new()
	local coat, pad = c(68, 62, 72), c(206, 158, 148)
	softPaw(b, shut, coat, { pad = pad, bean = pad, tip = c(150, 142, 150), fluff = c(112, 106, 116) })
	return b
end

function PAW.goose(shut)
	-- broad round feathers, dove-grey at the tips
	local b = Mesh.new()
	local white, dove = Animals.SPEC.goose.fur, c(216, 220, 228)
	softPaw(b, shut, white, { tip = white:Lerp(dove, 0.45), long = 0.46, fluff = white })
	return b
end

function PAW.toad(shut)
	local b = Mesh.new()
	local skin, cream = Animals.SPEC.toad.fur, c(236, 226, 166)
	softPaw(b, shut, skin, {
		pad = cream:Lerp(skin, 0.25),
		tip = cream:Lerp(skin, 0.45),
		bean = cream:Lerp(skin, 0.18),
		web = skin:Lerp(cream, 0.12),
		long = 0.42,
		wide = 0.235,
	})
	return b
end

function PAW.goat(shut)
	-- woolly down to two round toes in caramel
	local b = Mesh.new()
	local wool, hoof = Animals.SPEC.goat.fur, c(134, 102, 84)
	hand(b, wool)
	for _, k in { -1, 1 } do
		toe(b, {
			from = v3(-0.02, -0.4, k * 0.165),
			spread = k * -0.08,
			long = if shut > 0.5 then 0.3 else 0.17,
			thick = if shut > 0.5 then 0.156 else 0.185,
		}, shut, hoof)
	end
	thumb(b, shut, 0.132, hoof)
	return b
end

-- what sticks out of the hole in the back of the coat. Its root at 0,0,0, it points to +Z
local TAIL: { [string]: Maker } = {}
function TAIL.bear()
	local b = Mesh.new()
	b:blob(v3(0.5, 0.46, 0.44), 2, cf(0, 0.02, 0.14), Animals.SPEC.bear.fur, Mesh.rough(0.06, 3, 1))
	return b
end
function TAIL.goose()
	local b = Mesh.new()
	for i = -2, 2 do
		b:blob(
			v3(0.26, 0.16, 0.86),
			1,
			cf(i * 0.13, 0.12 - abs(i) * 0.05, 0.3) * ang(-0.5, i * 0.26, 0),
			Animals.SPEC.goose.fur:Lerp(c(200, 204, 214), abs(i) * 0.2)
		)
	end
	return b
end
function TAIL.badger()
	local b = Mesh.new()
	b:blob(v3(0.42, 0.38, 0.86), 2, cf(0, -0.06, 0.34) * ang(0.35, 0, 0), c(214, 208, 206), Mesh.rough(0.1, 3, 2))
	return b
end
function TAIL.goat()
	local b = Mesh.new()
	for i = -1, 1 do
		b:blob(v3(0.16, 0.52, 0.2), 1, cf(i * 0.08, 0.22, 0.12) * ang(0.4, 0, -i * 0.25), Animals.SPEC.goat.fur)
	end
	return b
end

local made: { [string]: Set } = {}
local wait_: { [string]: boolean } = {}

function Animals.get(name: string): Set
	if made[name] then
		return made[name]
	end
	if wait_[name] then
		while not made[name] do
			task.wait()
		end
		return made[name]
	end
	wait_[name] = true
	local hair = fur()
	local spec = Animals.SPEC[name]
	local function dressed(p: MeshPart?): MeshPart?
		-- a toad has no hair: its skin is smooth
		if name == "toad" and p then
			return p
		end
		return Carve.dress(p, hair)
	end
	local function sided(side: number, shut: number): MeshPart?
		local b = PAW[name](shut)
		if side < 0 then
			local one = b
			b = Mesh.new()
			for i, p in one.p do
				b:vert(v3(-p.X, p.Y, p.Z), one.c[i])
			end
			for i = 1, #one.f, 3 do
				b:tri(one.f[i], one.f[i + 2], one.f[i + 1])
			end
		end
		b:shade({ low = 0.84, high = 1.02, under = 0.12, grain = 0.05 })
		-- cloth-like, so that a lamp makes no wet shine on fur right before the eyes
		return dressed(b:build({
			smooth = 70,
			name = "Paw",
			uv = 1.1,
			of = if name == "toad" then nil else "wool",
		}))
	end
	local jobs: { [string]: () -> MeshPart? } = {
		head = function()
			local b = HEAD[name]()
			b:shade({ low = 0.84, high = 1.05, under = 0.22, grain = 0.05 })
			return dressed(b:build({ smooth = 70, name = "Head", uv = 1.1 }))
		end,
		eye = function()
			return EYE[name]():build({ smooth = 80, name = "Eye", reflectance = 0.04 })
		end,
		brow = function()
			local b = Mesh.new()
			local dark = spec.fur:Lerp(INK, if name == "goose" or name == "goat" then 0.62 else 0.6)
			b:tube(Mesh.curve({ v3(-0.13, -0.02, 0.03), v3(0, 0.035, 0), v3(0.13, -0.02, 0.03) }, 3), 0.04, 6, dark)
			return b:build({ smooth = 70, name = "Brow" })
		end,
		mouth = function()
			local b = Mesh.new()
			b:blob(v3(0.46, 0.5, 0.16), 2, nil, c(120, 38, 48))
			b:blob(v3(0.3, 0.2, 0.12), 1, cf(0, -0.12, -0.04), c(232, 110, 108))
			return b:build({ smooth = 80, name = "Mouth" })
		end,
		right = function()
			return sided(1, 0)
		end,
		left = function()
			return sided(-1, 0)
		end,
		rightShut = function()
			return sided(1, 1)
		end,
		leftShut = function()
			return sided(-1, 1)
		end,
	}
	if TAIL[name] then
		jobs.tail = function()
			local b = TAIL[name]()
			b:shade({ low = 0.86, high = 1.04, under = 0.2, grain = 0.05 })
			return dressed(b:build({ smooth = 70, name = "Tail", uv = 1.1 }))
		end
	end
	local got = Mesh.all(jobs)
	made[name] = {
		head = got.head,
		eye = got.eye,
		brow = got.brow,
		mouth = got.mouth,
		right = got.right,
		left = got.left,
		rightShut = got.rightShut,
		leftShut = got.leftShut,
		tail = got.tail,
	}
	return made[name]
end

return Animals
