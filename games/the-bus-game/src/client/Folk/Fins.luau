--!strict
--!native
-- Fins: what all fish kids share. A felt head with fins for ears, school clothes and boots like everybody else, and a glass
-- bowl of water over the head with the cap on top. Kids/Goldfish, Pufferfish and Seahorse only say what is their own.
local Folk = script.Parent
local Mesh = require(Folk.Kit.Mesh)
local Carve = require(Folk.Carve)
local Shape = require(Folk.Shape)
local Dress = require(Folk.Dress)
local hex, v3, cf, ang = Shape.hex, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, abs, sqrt = math.sin, math.cos, math.pi, math.clamp, math.abs, math.sqrt

local Fins = {}
-- the bowl, in the frame of the head: 1.84 wide, a bench has 2.8 for everybody
local R, MID = 0.92, v3(0, 0.66, -0.02)
Fins.MID = MID
Fins.CAP, Fins.CAP_SIZE = cf(MID) * ang(-0.03, 0, -0.07) * cf(0, 0.8, 0), 0.88 -- on top of the glass
local FLOOR = 0.17 - R -- where the scarf closes it
Fins.SWING = 0.25 -- so far the fins of a head may swing before they touch the glass
-- how high the water stands, from the middle of the bowl: nearly gone, half, full
Fins.LEVELS = { -0.44, 0.02, 0.62 }

-- a fan of soft feathers in the plane of `at` that opens along its Y: ears, crests and tails are all made of it
function Fins.fan(
	b: Mesh.Builder,
	at: CFrame,
	n: number,
	long: number,
	wide: number,
	open: number,
	c: Color3,
	tip: Color3
)
	local from = #b.p
	for i = 1, n do
		local k = if n == 1 then 0 else (i - 1) / (n - 1) * 2 - 1
		local l = long * (1 - 0.16 * k * k)
		b:blob(v3(wide, l, 0.1), 3, at * cf(0, 0, abs(k) * 0.02) * ang(0, 0, -k * open) * cf(0, l * 0.44, 0), c)
	end
	for i = from + 1, #b.p do
		local p = at:PointToObjectSpace(b.p[i])
		b.c[i] = c:Lerp(tip, clamp((p.Magnitude / long - 0.35) * 1.3, 0, 1))
	end
end

local function round(y: number, r: number): number
	return 2 * sqrt(math.max(0.0004, r * r - y * y))
end
local function ball(b: Mesh.Builder, r: number, top: number, low: number, c: Color3)
	local rows = {}
	for i = 0, 16 do
		-- closer together at the ends, where it bends most
		local y = low + (top - low) * (0.5 + 0.5 * cos(i / 16 * pi))
		rows[i + 1] = { y, round(y, r), round(y, r) }
	end
	Carve.skin(b, Carve.slices(rows), 32, c, cf(MID))
end
local function hoop(b: Mesh.Builder, y: number, r: number, thick: number, c: Color3)
	local path = {}
	for i = 0, 36 do
		local a = i / 36 * 2 * pi
		path[i + 1] = MID + v3(sin(a) * r, y, cos(a) * r)
	end
	b:tube(path, function()
		return thick
	end, 8, c)
end

local function clear(part: BasePart?, name: string, k: number): BasePart?
	if part then
		part.Name, part.Transparency, part.CastShadow = name, k, false
	end
	return part
end
local function bowl(air: boolean?): { [string]: Shape.Job }
	local jobs: { [string]: Shape.Job } = {
		head_bowl = {
			key = "fishbowl",
			make = function()
				local b = Mesh.new()
				ball(b, R, R * 0.999, FLOOR, hex("CFF1F8"))
				return clear(Shape.shine(b, "Bowl", 0), "Bowl", 0.92)
			end,
		},
		-- the light on the glass, always at the same side as the light in their eyes
		head_light = {
			key = "fishbowllight",
			make = function()
				local b = Mesh.new()
				for _, s in { { 0.5, 1.22, 0.62, 0.034 }, { 1.36, 1.5, 0.62, 0.03 } } do
					local path = {}
					for i = 0, 10 do
						local up = s[1] + (s[2] - s[1]) * i / 10
						local a = -s[3]
						local d = v3(sin(a) * cos(up - 0.25), sin(up - 0.25), -cos(a) * cos(up - 0.25))
						path[i + 1] = MID + d * (R + 0.004)
					end
					b:tube(path, function(t)
						return s[4] * sqrt(math.max(0.03, 1 - (2 * t - 1) ^ 2))
					end, 8, hex("FFFFFF"))
				end
				-- the thick lip the cap rests on: without it the cap seems to hang in the air
				hoop(b, 0.76, 0.5, 0.035, hex("E9FAFC"))
				return clear(Shape.shine(b, "Light", 0), "Light", 0.25)
			end,
		},
	}
	for i, y in if air then {} else Fins.LEVELS do
		-- in front of the face the water is hardly there, or orange cheeks turn green
		jobs["head_water" .. i] = {
			key = "fishwater" .. i,
			make = function()
				local b = Mesh.new()
				ball(b, R - 0.035, y, FLOOR + 0.01, hex("A9E3F2"))
				return clear(Shape.shine(b, "Water" .. i, 0), "Water" .. i, 0.9)
			end,
		}
		-- ... its colour is behind the head: the same ball turned inside out, of which one only ever sees the far side
		jobs["head_deep" .. i] = {
			key = "fishdeep" .. i,
			make = function()
				local b = Mesh.new()
				ball(b, R - 0.045, y, FLOOR + 0.02, hex("2FA9CC"))
				for k = 1, #b.f, 3 do
					b.f[k], b.f[k + 1] = b.f[k + 1], b.f[k]
				end
				return clear(Shape.shine(b, "Deep" .. i, 0), "Deep" .. i, 0.5)
			end,
		}
		jobs["head_top" .. i] = {
			key = "fishtop" .. i,
			make = function()
				local b = Mesh.new()
				hoop(b, y, round(y, R - 0.03) / 2, 0.02, hex("E9FCFF"))
				return clear(Shape.shine(b, "Top" .. i, 0), "Top" .. i, 0.2)
			end,
		}
	end
	return jobs
end
-- The same bowl without water. Then nothing would show that there is glass, only a cap in the air: so its far side is a little
-- milky and it has a second light
function Fins.glass(): { [string]: Shape.Job }
	local jobs = bowl(true)
	jobs.head_air = {
		key = "airbowlback",
		make = function()
			local b = Mesh.new()
			ball(b, R - 0.02, R * 0.98, FLOOR + 0.01, hex("DDF6FB"))
			for k = 1, #b.f, 3 do
				b.f[k], b.f[k + 1] = b.f[k + 1], b.f[k]
			end
			return clear(Shape.shine(b, "Back", 0), "Back", 0.62)
		end,
	}
	return jobs
end
-- The bowl is in the way: paws that want to the face stop at the glass
function Fins.hold(neck: Vector3): (any, any) -> ()
	local mid = neck + MID
	return function(_: any, P: any)
		for _, n in { "L", "R" } do
			local d: Vector3 = P[n] - mid
			if d.Magnitude < R + 0.06 then
				P[n] = mid + (if d.Magnitude > 0.05 then d.Unit else -Vector3.zAxis) * (R + 0.06)
			end
		end
	end
end
-- shows the water at level 1 to 3
function Fins.fill(figure: any, level: number)
	for _, p in figure.pieces do
		local what, n = string.match(p.part.Name, "^(%a+)(%d)$")
		if what == "Water" or what == "Deep" or what == "Top" then
			figure:show(p, tonumber(n) == level)
		end
	end
end

local TRUNK = {
	{ 0.76, 0.5, 0.48, 0.0 },
	{ 0.66, 0.8, 0.74, 0.0 },
	{ 0.42, 1.02, 0.96, -0.01 },
	{ 0.14, 1.14, 1.08, -0.03 },
	{ -0.06, 1.12, 1.04, -0.02 },
	{ -0.18, 0.92, 0.82 },
	{ -0.23, 0.48, 0.42 },
}

export type Kind = {
	kind: string,
	size: Vector3, -- of the skull
	bumps: { Shape.Bump },
	eyes: Shape.Eyes,
	mouth: Vector3,
	wide: number, -- the mouth
	colours: { { [string]: Color3 } }, -- fur pale inner fin tip deep eye
	paint: (c: any, d: Vector3, col: Color3) -> Color3,
	head: (b: Mesh.Builder, c: any, k: Shape.Skull, extra: string, grown: boolean) -> (),
	extras: { string }?, -- one small thing per look: "glasses", "bow", or something the kind draws itself in `head`
	fin: (b: Mesh.Builder, c: any) -> (), -- the right ear; the left one is its mirror
	finAt: Vector3,
	tail: (c: any) -> Mesh.Builder,
	coats: { Dress.Outfit },
	scarves: { Color3 },
	voice: string,
	lids: number?, -- how pale closed eyes are, 0 like the skin
}

function Fins.kid(o: Kind): any
	local K: any = { kind = o.kind, voice = o.voice, looks = #o.coats }
	local skull = Shape.skull(o.size, cf(0, 0.62, 0), o.bumps)
	local eyes = o.eyes
	eyes.skull = skull
	K.EYES, K.SKULL = eyes, skull
	K.rig = {
		trunk = TRUNK,
		hip = 0.46,
		neck = v3(0, 0.76, -0.03),
		shoulder = v3(0.44, 0.48, -0.06),
		arm = 0.31,
		foreLong = 0.38,
		soft = { 0.155, 0.135 },
		leg = { x = 0.22, long = 0.46 },
		sitUp = 0.17,
		eyes = eyes,
		mouth = o.mouth,
		nose = o.mouth + v3(0.03, 0.1, -0.05),
		tip = { at = Shape.spot(skull, 0, o.mouth.Y + 0.1, 0.004), size = v3(0.05, 0.03, 0.03), drip = 0.02 },
		brow = v3(eyes.x * 0.92, eyes.y + 0.34, -0.42),
		cap = Fins.CAP,
		capSize = Fins.CAP_SIZE,
		capBall = { R / 0.88, 0.83 / 0.88 },
		bag = cf(0, 0.3, 0.56),
		gait = "waddle",
		stride = 0.8,
		waddle = 0.1,
		dangle = {
			finL = {
				parent = "head",
				at = cf(-o.finAt.X, o.finAt.Y, o.finAt.Z),
				stiff = 40,
				damp = 4,
				gain = 1.3,
				droop = 0.3,
				side = -1,
				most = Fins.SWING,
			},
			finR = {
				parent = "head",
				at = cf(o.finAt),
				stiff = 40,
				damp = 4,
				gain = 1.3,
				droop = 0.3,
				side = 1,
				most = Fins.SWING,
			},
			tail = { parent = "body", at = cf(0, 0.0, 0.46), stiff = 50, damp = 5, wag = 0.4 },
		},
	}
	local function paint(c: any): (Vector3, Vector3) -> Color3
		return function(d, _)
			local col = o.paint(c, d, c.fur)
			for s = -1, 1, 2 do
				col = col:Lerp(c.inner, clamp(Shape.near(d, v3(s * 0.82, -0.36, -0.6).Unit, 0.03) * 1.1, 0, 0.8))
			end
			return col
		end
	end
	function K.wears(look: number): any -- Folk/Wears
		return {
			fur = K.coat(look),
			coat = o.coats[(look - 1) % #o.coats + 1],
			scarf = o.scarves[(look - 1) % #o.scarves + 1],
			extra = if o.extras then o.extras[(look - 1) % #o.extras + 1] else "",
		}
	end
	function K.coat(look: number): any
		return o.colours[(look - 1) % #o.colours + 1]
	end
	K.paint = paint
	-- the pieces of a head one by one: a kid and its parents are cut from the same cloth (Grown/Parents)
	K.FUR = o.colours
	function K.head(c: any, extra: string?, small: Shape.Eyes?): Mesh.Builder
		local b = Mesh.new()
		Shape.sculpt(b, skull.size, 4, skull.at, skull.bumps, paint(c))
		local with = extra or ""
		o.head(b, c, skull, with, small ~= nil)
		Shape.fur(b, c.deep, 0.35)
		if with == "glasses" then
			Dress.glasses(b, small or eyes, hex("4A2F2A"))
		elseif with == "bow" then
			Dress.bow(b, Shape.spot(skull, -0.34, skull.at.Position.Y + skull.size.Y * 0.36, 0.05), hex("E8674F"), 1.1)
		end
		return b
	end
	function K.fin(c: any, s: number): Mesh.Builder
		local b = Mesh.new()
		o.fin(b, c)
		if s < 0 then
			for i, p in b.p do
				b.p[i] = v3(-p.X, p.Y, p.Z)
			end
			for i = 1, #b.f, 3 do -- a mirror turns every triangle inside out
				b.f[i], b.f[i + 1] = b.f[i + 1], b.f[i]
			end
		end
		return b
	end
	K.tail = o.tail
	local cached: { [number]: { [string]: Shape.Job } } = {}
	function K.jobs(look: number): { [string]: Shape.Job }
		if cached[look] then
			return cached[look]
		end
		local c: any, coat = K.coat(look), o.coats[(look - 1) % #o.coats + 1]
		local f = o.kind .. (look - 1) % #o.colours
		local k = o.kind .. "c" .. look
		local scarf = o.scarves[(look - 1) % #o.scarves + 1]
		local jobs: { [string]: Shape.Job } = bowl()
		local function job(name: string, key: string, make: () -> BasePart?)
			jobs[name] = { key = key .. name, make = make }
		end
		local extra = if o.extras then o.extras[(look - 1) % #o.extras + 1] else ""
		job("head", f .. extra, function()
			return Shape.felt(K.head(c, extra), "Head")
		end)
		for _, s in { -1, 1 } do
			job(if s < 0 then "finL" else "finR", f, function()
				return Shape.felt(K.fin(c, s), "Fin")
			end)
		end
		job("tail", f, function()
			return Shape.felt(o.tail(c), "Tail")
		end)
		job("body", k, function()
			local b = Mesh.new()
			Dress.body(b, TRUNK, coat)
			b:shade({ low = 0.86, high = 1.05, grain = 0.03, under = 0.22 })
			-- a thick scarf where the glass ends, with one end hanging down in front
			local wool = #b.p
			local path = {}
			for i = 0, 40 do
				local a = i / 40 * 2 * pi
				path[i + 1] = v3(sin(a) * 0.5, 0.7 + 0.015 * sin(a * 3), cos(a) * 0.49 - 0.03)
			end
			b:tube(path, function()
				return 0.135
			end, 12, scarf)
			b:tube(
				Mesh.curve(
					{ v3(0.2, 0.66, -0.5), v3(0.25, 0.48, -0.63), v3(0.24, 0.24, -0.66), v3(0.22, 0.08, -0.65) },
					6
				),
				function(t)
					return 0.1 + 0.02 * t
				end,
				10,
				scarf
			)
			for i = wool + 1, #b.p do
				local p = b.p[i]
				local rib = if p.Y < 0.5 and p.Z < -0.4 then sin(p.Y * 40) else sin(math.atan2(p.X, p.Z) * 14)
				b.c[i] = scarf:Lerp(Shape.WHITE, 0.1 + 0.1 * rib)
			end
			Shape.plain(b, wool)
			return Shape.wear(b, "Jumper", coat.cloth, 1.1)
		end)
		job("arm", k, function()
			local b = Mesh.new()
			Shape.upper(b, 0.31, 0.155, 0.135, coat.base)
			b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.1 })
			return Shape.wear(b, "Arm", coat.cloth, 1.1)
		end)
		job("fore", k, function()
			local b = Mesh.new()
			Shape.fore(b, 0.38, 0.135, coat.base, coat.trim, c.fur, c.tip)
			b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.1 })
			return Shape.wear(b, "Fore", coat.cloth, 1.1)
		end)
		job("leg", k, function()
			local b = Mesh.new()
			local boot = coat.boot or hex("D9483A")
			Shape.boot(b, 0.46, 0.17, coat.trousers or c.fur, boot, boot:Lerp(Shape.BLACK, 0.2))
			b:shade({ low = 0.95, high = 1.03, grain = 0.02, under = 0.05 })
			return Shape.shine(b, "Leg", 0.05)
		end)
		job("eyes", o.kind, function()
			return Shape.whites(eyes)
		end)
		job("iris", f, function()
			return Shape.iris(eyes, c.eye)
		end)
		job("lid", f, function()
			return Shape.lid(eyes, c.fur:Lerp(c.pale, 0.3))
		end)
		job("joy", f, function()
			return Shape.joy(eyes, c.fur:Lerp(c.pale, o.lids or 0.5), false, paint(c))
		end)
		job("nap", f, function()
			return Shape.joy(eyes, c.fur:Lerp(c.pale, o.lids or 0.5), true, paint(c))
		end)
		job("brow", f, function()
			return Shape.brow(0.13, 0.026, c.deep:Lerp(Shape.BLACK, 0.3))
		end)
		job("bag", k, function()
			local b = Mesh.new()
			local bag = coat.bag or hex("8A5733")
			Dress.bag(b, bag, bag:Lerp(Shape.WHITE, 0.12))
			return Shape.wear(b, "Bag", "leather", 1)
		end)
		cached[look] = jobs
		return jobs
	end
	K.mouths = Shape.mouths(o.wide, false, nil, nil, { skull = skull, at = o.mouth, high = 0.6, proud = 0.015 })
	K.fill = Fins.fill
	K.hold = Fins.hold(K.rig.neck)
	function K.setup(figure: any)
		for _, p in figure.pieces do
			if p.part.Name == "Head" then
				figure.model.PrimaryPart = p.part
			elseif p.joint == "head" then
				p.part.CastShadow = false -- glass and water
			end
		end
		Fins.fill(figure, 3)
	end
	return K
end

return Fins
