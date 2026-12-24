--!strict
--!native
--[[ Big: what all grown-ups share. A grown-up is a kid's head made bigger with smaller eyes, on a tall body with knees and
elbows. 5.6 high, origin of the body between the hips. ]]
local Mesh = require(script.Parent.Kit.Mesh)
local Carve = require(script.Parent.Carve)
local Shape = require(script.Parent.Shape)
local Dress = require(script.Parent.Dress)

local Big = {}
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, clamp = math.sin, math.pi, math.clamp
local hex, WHITE, BLACK = Shape.hex, Shape.WHITE, Shape.BLACK
Big.K = 1.38

function Big.scale(b: Mesh.Builder, k: number): Mesh.Builder
	for i, p in b.p do
		b.p[i] = p * k
	end
	return b
end
-- the eyes of a kid's head in the size of a grown-up
function Big.eyes(e: Shape.Eyes, k: number, small: number?): Shape.Eyes
	return {
		x = e.x * k,
		y = e.y * k,
		z = e.z * k,
		size = e.size * k * (small or 0.68),
		turn = e.turn,
		iris = e.iris,
		tip = e.tip,
		one = e.one,
		plain = e.plain,
		skull = if e.skull then Shape.grow(e.skull, k) else nil,
	}
end
-- the same eyes in the kid's own size, for whoever paints glasses on the head before it grows
function Big.small(e: Shape.Eyes, small: number?): Shape.Eyes
	return Big.eyes(e, 1, small)
end

Big.TALL = {
	{ 2.0, 0.84, 0.8 },
	{ 1.86, 1.34, 1.14 },
	{ 1.52, 1.76, 1.48 },
	{ 1.02, 2.0, 1.8, -0.05 },
	{ 0.5, 2.12, 1.98, -0.09 },
	{ 0.05, 2.0, 1.86, -0.05 },
	{ -0.2, 1.62, 1.44 },
	{ -0.28, 0.8, 0.7 },
}
Big.SKIRT = {
	{ 2.0, 0.84, 0.8 },
	{ 1.86, 1.3, 1.1 },
	{ 1.52, 1.7, 1.42 },
	{ 1.05, 1.78, 1.56, -0.03 },
	{ 0.72, 1.74, 1.54, -0.02 },
	{ 0.3, 2.12, 1.94, -0.03 },
	{ -0.3, 2.46, 2.26, -0.02 },
	{ -0.72, 2.56, 2.36 },
	{ -0.78, 1.6, 1.5 },
}

function Big.rig(more: { [string]: any }): any
	local rig: { [string]: any } = {
		trunk = Big.TALL,
		hip = 1.74,
		neck = v3(0, 1.94, -0.04),
		shoulder = v3(0.84, 1.56, -0.02),
		arm = 0.84,
		foreLong = 0.82,
		leg = { x = 0.42, long = 0.86, shin = 0.88 },
		sitUp = 0.2,
		gait = "step",
		stride = 1.7,
		swing = 0.6,
		bob = 0.12,
		waddle = 0.07,
		tall = true,
		calm = -0.28, -- the brows of a friendly person at rest
	}
	for k, v in more do
		rig[k] = v
	end
	return rig
end

function Big.body(b: Mesh.Builder, o: Dress.Outfit, skirt: boolean?): Dress.Slices
	return Dress.body(b, if skirt then Big.SKIRT else Big.TALL, o)
end

-- an apron over the front: a bib, a skirt with a pocket, a bow behind
function Big.apron(b: Mesh.Builder, s: Dress.Slices, c: Color3, trim: Color3)
	local from = #b.p
	local function edge(v: number): number -- how far around it goes
		return if v < 0.34 then 0.36 + v * 0.35 else 0.62 + 0.36 * clamp((v - 0.34) * 3, 0, 1)
	end
	local function at(u: number, v: number, out: number): Vector3
		return Dress.on(s, 1.62 - v * 2.1, (u * 2 - 1) * edge(v), out + 0.02 * sin(u * 17) * v).Position
	end
	Carve.sheet(b, 16, 14, c, function(u, v)
		return at(u, v, 0.045)
	end)
	local hem = {}
	for i = 0, 16 do
		hem[i + 1] = at(i / 16, 0.94, 0.065)
	end
	b:tube(hem, 0.03, 5, trim)
	for side = -1, 1, 2 do
		local strap = {}
		for i = 0, 7 do
			strap[i + 1] = Dress.on(s, 1.6 + 0.3 * sin(i / 7 * pi / 2), side * (0.34 + i * 0.22), 0.045).Position
		end
		b:tube(strap, 0.055, 6, c)
		local band = {}
		for i = 0, 10 do
			band[i + 1] = Dress.on(s, 0.88, side * (0.6 + i * 0.254), 0.035).Position
		end
		b:tube(band, 0.05, 6, trim)
	end
	Dress.bow(b, Dress.on(s, 0.88, pi, 0.1) * ang(0, 0, 0), trim, 2)
	local p = Dress.on(s, 0.42, 0, 0.075)
	b:box(v3(0.62, 0.42, 0.04), 0.02, p, c:Lerp(BLACK, 0.06))
	Shape.stitch(b, {
		p * v3(-0.27, 0.17, -0.03),
		p * v3(-0.27, -0.17, -0.03),
		p * v3(0.27, -0.17, -0.03),
		p * v3(0.27, 0.17, -0.03),
	}, trim, 0.1, 0.06, 0.013)
	Shape.plain(b, from)
end

function Big.arm(b: Mesh.Builder, r: number, sleeve: Color3)
	Carve.limb(b, 0.84, r, r * 0.92, r * 0.86, sleeve)
end
-- lower arm with its hand; fur = the hand
function Big.fore(b: Mesh.Builder, r: number, sleeve: Color3, cuff: Color3, fur: Color3, pad: Color3?)
	Carve.limb(b, 0.6, r * 0.88, r * 0.86, r * 0.8, sleeve)
	Shape.ring(b, -0.6, r * 0.74, r * 0.74, r * 0.24, cuff, 0, 0, 7)
	local from = #b.p
	local h = r * 1.12
	b:blob(v3(h * 1.75, h * 2.2, h * 2), 3, cf(0, -0.82, 0), fur)
	b:blob(v3(h * 0.75, h * 1.35, h * 0.75), 2, cf(0, -0.76, -h * 0.95) * ang(0.5, 0, 0), fur)
	if pad then
		b:blob(v3(h, h * 0.35, h), 2, cf(0, -0.82 - h * 0.98, 0), pad)
	end
	Shape.plain(b, from)
end
function Big.leg(b: Mesh.Builder, r: number, c: Color3)
	Carve.limb(b, 0.86, r * 1.1, r, r * 0.92, c)
end
-- lower leg and a round shoe
function Big.shin(b: Mesh.Builder, r: number, c: Color3, shoe: Color3, sole: Color3, fluffy: boolean?)
	Carve.limb(b, 0.7, r * 0.92, r * 0.86, r * 0.8, c)
	Shape.ring(b, -0.6, r * 0.86, r * 0.86, r * 0.18, c:Lerp(WHITE, 0.25), 0, 0, 7)
	b:blob(v3(r * 2.1, 0.34, r * 3.5), 3, cf(0, -0.7, -r * 0.62), shoe, if fluffy then Mesh.rough(0.05, 4, 2) else nil)
	b:blob(v3(r * 2.2, 0.11, r * 3.55), 2, cf(0, -0.835, -r * 0.62), sole)
end

-- all the jobs of eyes, lids and brows
function Big.face(
	e: Shape.Eyes,
	key: string,
	eye: Color3,
	lid: Color3,
	brow: Color3,
	thick: number?,
	fur: ((d: Vector3, p: Vector3) -> Color3)?,
	stare: Color3? -- eyes with whites: somebody you should not trust
): { [string]: Shape.Job }
	return {
		eyes = {
			key = key .. "eyes",
			make = function()
				return Shape.whites(e, stare)
			end,
		},
		iris = {
			key = key .. "iris",
			make = function()
				return Shape.iris(e, eye, stare ~= nil)
			end,
		},
		lid = {
			key = key .. "lid",
			make = function()
				return Shape.lid(e, lid)
			end,
		},
		joy = {
			key = key .. "joy",
			make = function()
				return Shape.joy(e, lid, false, fur)
			end,
		},
		nap = {
			key = key .. "nap",
			make = function()
				return Shape.joy(e, lid, true, fur)
			end,
		},
		brow = {
			key = key .. "brow",
			make = function()
				return Shape.brow(0.24, math.min(thick or 0.036, 0.046), brow)
			end,
		},
	}
end

-- clothes of one grown-up as jobs
function Big.dressed(
	key: string,
	o: Dress.Outfit,
	skirt: boolean?,
	fur: Color3,
	pad: Color3?,
	more: ((Mesh.Builder, Dress.Slices) -> ())?
): { [string]: Shape.Job }
	local trousers = o.trousers or hex("5C4A3C")
	local shoe = o.boot or hex("7A4A2E")
	return {
		body = {
			key = key .. "body",
			make = function()
				local b = Mesh.new()
				local s = Big.body(b, o, skirt)
				b:shade({ low = 0.84, high = 1.05, grain = 0.03, under = 0.25 })
				if more then
					more(b, s)
				end
				return Shape.wear(b, "Jumper", o.cloth, 1.8)
			end,
		},
		arm = {
			key = key .. "arm",
			make = function()
				local b = Mesh.new()
				Big.arm(b, 0.25, o.base)
				return Shape.wear(b, "Arm", o.cloth, 1.8)
			end,
		},
		fore = {
			key = key .. "fore",
			make = function()
				local b = Mesh.new()
				Big.fore(b, 0.25, o.base, o.trim, fur, pad)
				return Shape.wear(b, "Arm", o.cloth, 1.8)
			end,
		},
		leg = {
			key = key .. "leg",
			make = function()
				local b = Mesh.new()
				Big.leg(b, 0.29, trousers)
				return Shape.felt(b, "Leg")
			end,
		},
		shin = {
			key = key .. "shin",
			make = function()
				local b = Mesh.new()
				Big.shin(b, 0.27, trousers, shoe, shoe:Lerp(BLACK, 0.35))
				return Shape.felt(b, "Shoe")
			end,
		},
	}
end

function Big.join(...: { [string]: any }): { [string]: any }
	local out = {}
	for _, t in { ... } do
		for k, v in t do
			out[k] = v
		end
	end
	return out
end

return Big
