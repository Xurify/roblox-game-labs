--!strict
--[[ Draws the people: cloth dolls with wooden joints, real clothes and a face each. Drawn at size 1: feet at y = 0, they
look to -z, eyes at 4.9. Folk moves them.

  Doll.looks[name]    who looks how; strangers (players) get one of Doll.guests(family)
  Doll.parts(look)    { group -> MeshParts }; yields the first time ]]
local Make = require(script.Parent.Make)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Shape = require(script.Parent.Shape)

local Doll = {}

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos, exp, abs = math.pi, math.sin, math.cos, math.exp, math.abs
local hex = Make.hex
local INK, BRASS, WHITE, ROSE = hex("241A22"), hex("E0A04A"), hex("F6F0E4"), hex("C8584A")

export type Look = {
	id: string,
	size: number,
	wide: number,
	skin: Color3,
	hair: Color3,
	coat: Color3,
	trim: Color3,
	under: Color3, -- shirt, stockings
	cut: string, -- "dress", "coat", "vest"
	hairdo: string,
	hat: string?,
	beard: string?,
	extra: { [string]: Color3 }?, -- shawl, scarf, apron, glasses
	eye: Color3,
	nose: number, -- how long
	lid: number, -- how sleepy, 0 to 1
	smile: number, -- -1 to 1
	brow: number, -- + = worried, - = stern
	face: { number }, -- how wide, how long, how heavy the jaw is
	old: boolean?,
	gait: { bob: number, roll: number, stride: number },
}
local function dim(c: Color3, k: number): Color3
	return Color3.new(math.min(c.R * k, 1), math.min(c.G * k, 1), math.min(c.B * k, 1))
end

local PLAIN = { bob = 1, roll = 1, stride = 1 }
local LOOKS: { [string]: Look } = {
	["Ada"] = {
		id = "ada",
		face = { 0.96, 1, 0 },
		size = 0.95,
		wide = 0.95,
		skin = hex("EFB98F"),
		hair = hex("4A2A20"),
		coat = hex("C2502F"),
		trim = hex("EBC06A"),
		under = hex("F0DFBC"),
		cut = "dress",
		hairdo = "bun",
		extra = { shawl = hex("5B6B3A") },
		eye = hex("6B4A24"),
		nose = 0.8,
		lid = 0.12,
		smile = 0.5,
		brow = 0.1,
		gait = PLAIN,
	},
	["Uncle Bo"] = {
		id = "bo",
		face = { 1.1, 0.98, 0.5 },
		size = 1.08,
		wide = 1.28,
		skin = hex("E5A77D"),
		hair = hex("8A4722"),
		coat = hex("4A6B45"),
		trim = hex("D9A441"),
		under = hex("E9D6AE"),
		cut = "vest",
		hairdo = "tuft",
		beard = "full",
		eye = hex("3E5A3A"),
		nose = 1.5,
		lid = 0.3,
		smile = 0.4,
		brow = 0.2,
		gait = { bob = 1.2, roll = 1.6, stride = 0.85 },
	},
	["Grandma"] = {
		id = "grandma",
		face = { 1.04, 0.92, 0.3 },
		size = 0.84,
		wide = 1.14,
		skin = hex("F0C6A2"),
		hair = hex("E4DED6"),
		coat = hex("6E3552"),
		trim = hex("D98A4A"),
		under = hex("F0E4CC"),
		cut = "dress",
		hairdo = "bun",
		extra = { shawl = hex("C98A3A"), glasses = BRASS, apron = hex("EFE2C6") },
		eye = hex("5E7486"),
		nose = 1.15,
		lid = 0.38,
		smile = 0.6,
		brow = 0.35,
		old = true,
		gait = { bob = 0.7, roll = 1.9, stride = 0.6 },
	},
	["Theo"] = { -- the boy with the hat that is too large
		id = "theo",
		face = { 0.98, 0.96, -0.3 },
		size = 0.86,
		wide = 0.86,
		skin = hex("A56B45"),
		hair = hex("241813"),
		coat = hex("D39A36"),
		trim = hex("6E3552"),
		under = hex("B8573A"),
		cut = "coat",
		hairdo = "curls",
		hat = "big",
		extra = { scarf = hex("8E3B48") },
		eye = hex("3A2416"),
		nose = 0.6,
		lid = 0,
		smile = 0.7,
		brow = 0.4,
		gait = { bob = 1.6, roll = 0.8, stride = 1.15 },
	},
	["Mr. Frost"] = {
		id = "frost",
		face = { 0.86, 1.14, 0.1 },
		size = 1.12,
		wide = 0.92,
		skin = hex("EBC9B2"),
		hair = hex("D5DBE4"),
		coat = hex("34517C"),
		trim = hex("C9D4E2"),
		under = hex("E8EDF3"),
		cut = "coat",
		hairdo = "short",
		hat = "top",
		beard = "moustache",
		eye = hex("4C7AA0"),
		nose = 1.7,
		lid = 0.34,
		smile = -0.1,
		brow = -0.3,
		gait = { bob = 0.8, roll = 0.6, stride = 1.1 },
	},
	["Olga"] = {
		id = "olga",
		face = { 1.05, 0.97, 0.2 },
		size = 0.98,
		wide = 1.1,
		skin = hex("F3CDB4"),
		hair = hex("E0BC66"),
		coat = hex("6E9CC4"),
		trim = hex("F0F4F8"),
		under = hex("E8EDF3"),
		cut = "dress",
		hairdo = "braids",
		extra = { apron = hex("EDF2F7"), shawl = hex("3D6152") },
		eye = hex("4A7FB0"),
		nose = 0.8,
		lid = 0.1,
		smile = 0.55,
		brow = 0,
		gait = { bob = 1.1, roll = 1.2, stride = 0.9 },
	},
	["Old Nils"] = {
		id = "nils",
		face = { 0.98, 1.04, 0.2 },
		size = 0.92,
		wide = 1.12,
		skin = hex("E6B79A"),
		hair = hex("F1F3F5"),
		coat = hex("3D6152"),
		trim = hex("B9C4CE"),
		under = hex("D8DEE6"),
		cut = "coat",
		hairdo = "bald",
		beard = "long",
		hat = "cap",
		extra = { glasses = hex("B9C4CE") },
		eye = hex("51708C"),
		nose = 1.7,
		lid = 0.42,
		smile = 0.3,
		brow = 0.4,
		old = true,
		gait = { bob = 0.7, roll = 1.7, stride = 0.62 },
	},
	["Freya"] = { -- the one red scarf in the snow
		id = "freya",
		face = { 0.94, 0.99, -0.4 },
		size = 0.9,
		wide = 0.88,
		skin = hex("F2C6A8"),
		hair = hex("A5512E"),
		coat = hex("9DBFD8"),
		trim = hex("F2F6FA"),
		under = hex("5B7FA6"),
		cut = "dress",
		hairdo = "bob",
		hat = "bonnet",
		extra = { scarf = hex("C8303A") },
		eye = hex("3F7A6A"),
		nose = 0.6,
		lid = 0.05,
		smile = 0.4,
		brow = 0.3,
		gait = { bob = 1.5, roll = 0.8, stride = 1.1 },
	},
}
Doll.looks = LOOKS

-- players: two for each family
local function like(name: string, change: { [string]: any }): Look
	local look = table.clone(LOOKS[name]) :: any
	for k, v in change do
		look[k] = v
	end
	return look
end
local GUESTS: { { Look } } = {
	{
		like("Theo", {
			id = "guest1",
			size = 0.98,
			wide = 0.95,
			skin = hex("E9B48C"),
			hair = hex("7A4326"),
			coat = hex("8E4A2E"),
			hat = "cap",
			hairdo = "short",
			extra = { scarf = hex("D9A441") },
		}),
		like("Ada", {
			id = "guest2",
			size = 0.97,
			skin = hex("B87850"),
			hair = hex("2A1A18"),
			coat = hex("7A3548"),
			hairdo = "bob",
			extra = { shawl = hex("D98A3A") },
		}),
	},
	{
		like("Mr. Frost", {
			id = "guest3",
			size = 1,
			wide = 0.96,
			skin = hex("C98F68"),
			hair = hex("2E2A34"),
			coat = hex("4A6E94"),
			hat = "cap",
			beard = false,
			nose = 0.9,
			lid = 0.1,
			smile = 0.4,
			brow = 0.1,
			extra = { scarf = hex("DCE6F0") },
		}),
		like("Olga", {
			id = "guest4",
			size = 0.96,
			wide = 0.95,
			hair = hex("5A3A2C"),
			coat = hex("4F7F88"),
			hairdo = "bun",
			extra = { shawl = hex("C4D4E6") },
		}),
	},
}
function Doll.of(name: string, family: number): Look
	local look = LOOKS[name]
	if look then
		return look
	end
	local n = 0
	for i = 1, #name do
		n += string.byte(name, i)
	end
	return GUESTS[family][n % 2 + 1]
end

-- ---------------------------------------------------------------- clothes
-- a skin of cloth over rings { height, radius, how deep the folds are }; flat = depth against width
local function gown(
	b: Mesh.Builder,
	rings: { { number } },
	flat: number,
	color: (y: number, a: number, fold: number) -> Color3,
	folds: number,
	seed: number,
	cf: CFrame?
)
	local n = 40
	local at = cf or CFrame.identity
	local base = #b.p
	for _, r in rings do
		for i = 0, n - 1 do
			local a = i / n * 2 * pi
			local f = sin(a * folds + seed + sin(a * 2 + seed) * 0.7)
			local rad = r[2] * (1 + f * r[3])
			b:vert(at * V(cos(a) * rad, r[1], sin(a) * rad * flat), color(r[1], a, f * math.min(r[3] * 10, 1)))
		end
	end
	for j = 0, #rings - 2 do
		for i = 0, n - 1 do
			local k = (i + 1) % n
			local o = base + j * n + 1
			b:quad(o + i, o + n + i, o + n + k, o + k)
		end
	end
end

local function button(p: Shape.Pens, at: Vector3, r: number, c: Color3)
	Shape.turn(
		p("metal"),
		{ 0, r * 0.62, r * 0.42, r * 0.54, r * 0.72, r * 0.3, r * 0.8, r * 0.16, r, r * 0.2, r, -0.02 },
		14,
		C(at) * A(-pi / 2, 0, 0),
		c
	)
end

local function body(l: Look): (Shape.Pens) -> ()
	return function(p)
		local b, w = p("wool"), l.wide
		local dress = l.cut == "dress"
		local extra: { [string]: Color3 } = l.extra or {}
		local rings: { { number } }
		if dress then
			rings = {
				{ 0.62, 0.9, 0 },
				{ 0.55, 1.14, 0.06 },
				{ 0.72, 1.16, 0.06 },
				{ 0.86, 1.13, 0.06 },
				{ 1.2, 1.06, 0.055 },
				{ 1.7, 0.92, 0.045 },
				{ 2.2, 0.74, 0.03 },
				{ 2.55, 0.6, 0.012 },
				{ 2.7, 0.57, 0 },
				{ 2.95, 0.62, 0 },
				{ 3.35, 0.68, 0 },
				{ 3.65, 0.62, 0 },
				{ 3.85, 0.48, 0 },
				{ 4.0, 0.3, 0 },
				{ 4.12, 0.25, 0 },
			}
		elseif l.cut == "vest" then
			rings = {
				{ 1.92, 0.5, 0 },
				{ 1.9, 0.68, 0 },
				{ 2.1, 0.75, 0 },
				{ 2.5, 0.8, 0 },
				{ 2.9, 0.79, 0 },
				{ 3.3, 0.73, 0 },
				{ 3.6, 0.64, 0 },
				{ 3.85, 0.48, 0 },
				{ 4.0, 0.3, 0 },
				{ 4.12, 0.26, 0 },
			}
		else
			rings = {
				{ 1.42, 0.7, 0 },
				{ 1.34, 0.92, 0.035 },
				{ 1.5, 0.93, 0.035 },
				{ 1.62, 0.91, 0.035 },
				{ 2.0, 0.8, 0.02 },
				{ 2.4, 0.68, 0.005 },
				{ 2.75, 0.64, 0 },
				{ 3.2, 0.68, 0 },
				{ 3.6, 0.62, 0 },
				{ 3.85, 0.48, 0 },
				{ 4.0, 0.3, 0 },
				{ 4.12, 0.26, 0 },
			}
		end
		for _, r in rings do
			if r[1] < 4 then
				r[2] *= w
			end
		end
		local flat = if l.cut == "vest" then 0.84 else 0.76
		local hem = rings[2][1]
		local shirt = l.cut == "vest"
		gown(b, rings, flat, function(y, a, fold)
			local c = l.coat
			local front = math.max(0, -sin(a)) -- 1 = in front
			if y < hem + 0.34 and not shirt then
				c = l.trim
			elseif shirt and (y > 3.6 or y > 2 and front > 0.96 - (y - 2) * 0.03) then
				c = l.under
			end
			return dim(c, 0.86 + fold * 0.24 - 0.2 * exp(-(y - hem) / 0.12) * (if y <= hem + 0.02 then 1 else 0))
		end, if dress then 11 else 8, l.size * 9)
		-- collar
		if l.cut == "coat" then
			for _, s in { -1, 1 } do
				Shape.pipe(b, {
					V(s * 0.1, 3.05, -0.56 * w),
					V(s * 0.3, 3.6, -0.5 * w),
					V(s * 0.38, 4.02, -0.12),
					V(0, 4.12, 0.32),
				}, function(t)
					return 0.06 + 0.1 * sin(t * pi * 0.9)
				end, 8, l.trim, 5)
			end
			Shape.pipe(
				b,
				{ V(0, 1.4, -0.75 * w), V(0.02, 2.2, -0.62 * w), V(0, 3.1, -0.55 * w) },
				0.035,
				6,
				dim(l.coat, 0.55),
				5
			)
		elseif not extra.shawl then
			Shape.turn(
				b,
				{ 0.28, 4.2, 0.36, 4.14, 0.52, 3.94, 0.5, 3.88, 0.3, 3.98 },
				20,
				A(-0.08, 0, 0),
				if dress then l.trim else l.under
			)
		end
		-- leather along both edges of the waistcoat
		if shirt then
			for _, s in { -1, 1 } do
				local edge = {}
				for i = 2, 7 do
					local y, r = rings[i][1], rings[i][2] + 0.01
					local front = 0.94 - math.max(0, y - 2) * 0.03
					table.insert(edge, V(s * r * math.sqrt(1 - front * front), y, -r * flat * front))
				end
				Shape.pipe(b, edge, 0.055, 6, dim(l.coat, 0.62), 4)
			end
		end
		-- buttons
		local n = if dress then 3 else 4
		for i = 0, n - 1 do
			local y = if dress then 2.95 + i * 0.27 else 1.9 + i * 0.36
			local r = 0.6
			for k = 1, #rings - 1 do
				local lo, hi = rings[k], rings[k + 1]
				if lo[1] <= y and hi[1] >= y and hi[1] > lo[1] then
					r = lo[2] + (hi[2] - lo[2]) * (y - lo[1]) / (hi[1] - lo[1])
				end
			end
			button(p, V(if dress then 0 else 0.13, y, -r * flat - 0.02), 0.075, if l.old then l.trim else BRASS)
		end
		-- a belt or a ribbon
		if dress then
			gown(
				b,
				{ { 2.5, 0.63 * w, 0 }, { 2.52, 0.66 * w, 0 }, { 2.78, 0.63 * w, 0 }, { 2.8, 0.58 * w, 0 } },
				flat,
				function()
					return dim(l.trim, 0.8)
				end,
				3,
				0
			)
			for _, s in { -1, 1 } do -- its bow at the back
				b:blob(V(0.5, 0.3, 0.16), 2, C(s * 0.24, 2.66, 0.5 * w) * A(0, 0, s * 0.35), dim(l.trim, 0.9))
				Shape.pipe(
					b,
					{ V(s * 0.05, 2.6, 0.52 * w), V(s * 0.14, 2.2, 0.66 * w), V(s * 0.2, 1.7, 0.8 * w) },
					0.07,
					6,
					l.trim,
					4
				)
			end
		else
			gown(
				b,
				{ { 2.26, 0.74 * w, 0 }, { 2.28, 0.78 * w, 0 }, { 2.42, 0.76 * w, 0 }, { 2.44, 0.7 * w, 0 } },
				flat,
				function()
					return hex("3E2820")
				end,
				3,
				0
			)
			p("metal"):box(V(0.26, 0.24, 0.06), 0.03, C(-0.1, 2.35, -0.76 * w * flat), BRASS)
			for _, s in { -1, 1 } do -- pockets with flaps
				b:box(
					V(0.42, 0.4, 0.08),
					0.04,
					C(s * 0.42 * w, 1.95, -0.62 * w * flat * 1.12) * A(0.14, -s * 0.5, 0),
					dim(l.coat, 0.75)
				)
				b:box(
					V(0.46, 0.13, 0.12),
					0.04,
					C(s * 0.42 * w, 2.13, -0.62 * w * flat * 1.14) * A(0.14, -s * 0.5, 0),
					dim(l.coat, 1.1)
				)
			end
		end
		if extra.apron then
			local c = extra.apron
			local base = #b.p
			for j = 0, 9 do
				local t = j / 9
				local y = 2.55 - t * 1.6
				for i = 0, 10 do
					local a = -pi / 2 + (i / 10 - 0.5) * (1.1 + t * 0.35)
					local r = (0.62 + 0.52 * t) * w * (1.045 + 0.03 * sin(i * 2.2 + 1) * t)
					b:vert(V(cos(a) * r, y, sin(a) * r * flat * 1.02), dim(c, 0.86 + 0.12 * sin(i * 2.2 + 1) * t))
				end
			end
			for j = 0, 8 do
				for i = 0, 9 do
					local o = base + j * 11 + i + 1
					b:quad(o, o + 1, o + 12, o + 11)
				end
			end
		end
		if extra.shawl then
			local c = extra.shawl
			local n2 = 36
			local rows =
				{ { 4.1, 0.36, 0 }, { 3.98, 0.54, 0 }, { 3.7, 0.78, 0.02 }, { 3.35, 0.9, 0.04 }, { 3.05, 0.95, 0.05 } }
			local base = #b.p
			for j, r in rows do
				for i = 0, n2 - 1 do
					local a = i / n2 * 2 * pi
					local front = math.max(0, -sin(a)) ^ 3
					local back = math.max(0, sin(a))
					local rad = r[2] * w * (1 + r[3] * sin(a * 9))
					local y = r[1] - (j - 1) / 4 * (back * 0.75 + front * 0.35) + (j - 1) / 4 * 0.1
					b:vert(
						V(cos(a) * rad, y, sin(a) * rad * 0.82),
						dim(if j == 4 then l.trim else c, 0.86 + 0.16 * sin(a * 9) * (j / 5))
					)
				end
			end
			for j = 0, #rows - 2 do
				for i = 0, n2 - 1 do
					local k = (i + 1) % n2
					local o = base + j * n2 + 1
					b:quad(o + i, o + k, o + n2 + k, o + n2 + i)
				end
			end
			for i = 0, n2 - 1 do -- fringe
				local q = b.p[base + 4 * n2 + 1 + i]
				b:tube({ q, q + V(q.X * 0.03, -0.24, q.Z * 0.03) }, 0.03, 4, l.trim)
			end
			-- a brooch holds it
			button(p, V(0, 3.62, -0.66 * w), 0.13, BRASS)
		end
		if extra.scarf then
			local c = extra.scarf
			Shape.pipe(b, {
				V(-0.4, 4.02, -0.1),
				V(0, 3.98, -0.42),
				V(0.4, 4.04, -0.1),
				V(0.3, 4.12, 0.3),
				V(-0.3, 4.12, 0.3),
				V(-0.42, 4.0, -0.12),
				V(0.1, 3.86, -0.5),
			}, function(t)
				return 0.17 + 0.02 * sin(t * 40)
			end, 9, c, 5)
			for _, s in { -1, 1 } do
				Shape.pipe(b, {
					V(0.12, 3.86, -0.5),
					V(0.2 + s * 0.08, 3.4, -0.62 * w),
					V(0.26 + s * 0.14, 2.85, -0.64 * w - 0.04 * s),
				}, function(t)
					return 0.14 + 0.03 * t + 0.015 * sin(t * 26)
				end, 7, if s == 1 then c else dim(c, 0.8), 6)
			end
		end
		-- the neck
		Shape.turn(p("face"), { 0.2, 3.9, 0.19, 4.3 }, 12, nil, dim(l.skin, 0.8))
	end
end

-- one leg down to the knee and one from the knee; drawn for the left side at x = 0
local function thigh(l: Look): (Shape.Pens) -> ()
	return function(p)
		local r = if l.cut == "dress" then 0.17 else 0.25
		Shape.pipe(p("wool"), { V(0, 2.2, 0), V(0, 1.6, -0.02), V(0, 1.08, 0) }, function(t)
			return r * (1.12 - 0.2 * t)
		end, 12, if l.cut == "dress" then l.under else hex("3A2C34"))
	end
end
local function shin(l: Look): (Shape.Pens) -> ()
	return function(p)
		local dress = l.cut == "dress"
		local b = p("wool")
		local r = if dress then 0.155 else 0.225
		Shape.pipe(
			b,
			{ V(0, 1.14, 0), V(0, 0.7, 0.03), V(0, 0.36, 0.02) },
			r,
			12,
			if dress then l.under else hex("3A2C34")
		)
		if dress then
			for i = 0, 2 do
				Shape.pipe(b, { V(0, 1.06 - i * 0.2, 0.01), V(0, 0.98 - i * 0.2, 0.01) }, r + 0.012, 12, l.trim)
			end
		end
		-- boots that have walked far
		local s = p("china")
		local c = if l.old then hex("33262A") else hex("5A3422")
		s:blob(V(0.44, 0.44, 0.86), 3, C(0, 0.24, -0.16), c, function(d)
			return 1 - 0.18 * math.max(0, d.Y) * math.max(0, -d.Z) + 0.08 * math.max(0, -d.Y)
		end)
		Shape.turn(s, { 0.2, 0.2, 0.225, 0.42, 0.24, 0.66, 0.2, 0.7 }, 14, C(0, 0, 0.06), dim(c, 1.15))
		s:box(V(0.44, 0.1, 0.88), 0.045, C(0, 0.05, -0.16), hex("1E1518"))
		s:box(V(0.4, 0.12, 0.3), 0.04, C(0, 0.06, 0.14), hex("1E1518"))
		for i = 0, 2 do
			Shape.pipe(b, { V(-0.12, 0.44 + i * 0.09, -0.16), V(0.12, 0.47 + i * 0.09, -0.16) }, 0.022, 5, l.trim)
		end
	end
end
-- drawn hanging down from the shoulder at the origin
local function arm(l: Look, side: number): (Shape.Pens) -> ()
	return function(p)
		local b = p("wool")
		local sleeve = if l.cut == "vest" then l.under else l.coat
		Shape.pipe(
			b,
			{ V(-side * 0.1, 0.06, 0), V(side * 0.04, -0.35, 0.04), V(side * 0.05, -0.85, 0.03), V(0, -1.4, -0.08) },
			function(t)
				return (0.27 - 0.09 * t + 0.03 * sin(t * 9)) * (0.85 + l.wide * 0.15)
			end,
			12,
			sleeve,
			5
		)
		Shape.pipe(
			b,
			{ V(0, -1.3, -0.07), V(0, -1.5, -0.09) },
			0.23,
			12,
			if l.cut == "vest" then dim(l.under, 0.8) else l.trim
		)
		-- a mitten of a hand: a palm, a thumb, four short fingers curled round a grip
		local s = p("face")
		s:blob(V(0.3, 0.34, 0.24), 2, C(0, -1.64, -0.1), l.skin)
		for i = 0, 3 do
			local x = -0.105 + i * 0.07
			Shape.pipe(
				s,
				{ V(x, -1.7, -0.03), V(x, -1.86, -0.05), V(x, -1.9, -0.15), V(x, -1.82, -0.22) },
				0.043,
				7,
				dim(l.skin, 0.95),
				3
			)
		end
		Shape.pipe(
			s,
			{ V(-side * 0.13, -1.6, -0.12), V(-side * 0.17, -1.74, -0.2), V(-side * 0.08, -1.82, -0.25) },
			0.05,
			7,
			l.skin,
			3
		)
	end
end

-- ---------------------------------------------------------------- the head, middle at the origin
local EYE = V(0.27, 0.05, -0.66)
Doll.eye = EYE
local function head(l: Look): (Shape.Pens) -> ()
	return function(p)
		local s = p("face")
		local first = #s.p + 1
		s:blob(V(1.5 * l.face[1], 1.6 * l.face[2], 1.46), 4, nil, l.skin, function(d)
			local jaw = 1 - (0.16 - 0.2 * l.face[3]) * math.max(0, -d.Y - 0.25) - 0.1 * math.max(0, d.Y - 0.6)
			local cheek = 0.09 * exp(-((abs(d.X) - 0.55) ^ 2 + (d.Y + 0.28) ^ 2 + (d.Z + 0.75) ^ 2) / 0.12)
			local socket = -0.07 * exp(-((abs(d.X) - 0.36) ^ 2 + (d.Y - 0.07) ^ 2) / 0.05) * (if d.Z < 0 then 1 else 0)
			local chin = 0.07 * exp(-(d.X ^ 2 + (d.Y + 0.82) ^ 2 + (d.Z + 0.5) ^ 2) / 0.07)
			return jaw + cheek + socket + chin
		end)
		local rose = l.skin:Lerp(ROSE, if l.old then 0.34 else 0.42)
		for i = first, #s.p do
			local q = s.p[i]
			local near = exp(-((abs(q.X) - 0.44) ^ 2 + (q.Y + 0.2) ^ 2) / 0.035) * (if q.Z < -0.2 then 1 else 0)
			local under = math.clamp(0.5 - q.Y, 0, 1) * 0.22
			local round = 0.18 * exp(-((abs(q.X) - EYE.X) ^ 2 + (q.Y - EYE.Y) ^ 2) / 0.05) * (if q.Z < 0 then 1 else 0)
			s.c[i] = dim(l.skin:Lerp(rose, near), 1 - under - round)
		end
		-- ears
		for _, e in { -1, 1 } do
			s:blob(V(0.16, 0.4, 0.3), 2, C(e * 0.75, -0.02, 0.04) * A(0, e * 0.3, 0), dim(l.skin, 0.94))
			s:blob(V(0.08, 0.24, 0.17), 1, C(e * 0.8, -0.02, 0.01) * A(0, e * 0.3, 0), l.skin:Lerp(ROSE, 0.4))
		end
		-- the nose
		local n = l.nose
		s:blob(
			V(0.24 + n * 0.05, 0.22 + n * 0.05, 0.2 + n * 0.16),
			2,
			C(0, -0.13, -0.72 - n * 0.06) * A(-0.12 * n, 0, 0),
			l.skin:Lerp(ROSE, 0.2 + n * 0.08)
		)
		Shape.pipe(s, { V(0, 0.12, -0.68), V(0, -0.02, -0.74), V(0, -0.12, -0.76 - n * 0.05) }, function(t)
			return 0.05 + 0.05 * t
		end, 8, dim(l.skin, 0.98), 3)
		-- eyes of glass
		local g = p("china")
		for _, e in { -1, 1 } do
			local at = V(e * EYE.X, EYE.Y, EYE.Z)
			g:blob(V(0.34, 0.34, 0.26), 3, C(at), WHITE)
			local look = C(at) * A(0, -e * 0.03, 0)
			g:blob(V(0.2, 0.2, 0.06), 2, look * C(0, 0, -0.115), l.eye)
			g:blob(V(0.115, 0.115, 0.05), 2, look * C(0, 0, -0.135), INK)
			p("glow"):blob(V(0.045, 0.05, 0.02), 1, look * C(0.035, 0.045, -0.16), WHITE)
			-- brows
			local hc = if l.hairdo == "bald" or l.old then dim(l.hair, 0.92) else dim(l.hair, 0.8)
			local tilt = l.brow * 0.14
			Shape.pipe(p("hair"), {
				V(e * 0.12, 0.31 + tilt, -0.72),
				V(e * 0.28, 0.35 + tilt * 0.3, -0.7),
				V(e * 0.46, 0.27 - tilt * 0.6, -0.58),
			}, function(t)
				return (if l.old then 0.055 else 0.042) * (1.15 - 0.6 * abs(t - 0.4))
			end, 7, hc, 4)
			-- laughing lines
			if l.old then
				for i = -1, 1 do
					Shape.pipe(
						s,
						{ V(e * 0.5, 0.04 + i * 0.05, -0.53), V(e * 0.6, 0.04 + i * 0.1, -0.42) },
						0.012,
						4,
						dim(l.skin, 0.66)
					)
				end
				Shape.pipe(
					s,
					{ V(e * 0.17, -0.2, -0.7), V(e * 0.32, -0.34, -0.64), V(e * 0.34, -0.46, -0.58) },
					0.014,
					4,
					dim(l.skin, 0.68),
					3
				)
			end
		end
		-- the mouth: one stitched line with a lower lip
		if l.beard ~= "full" and l.beard ~= "long" then
			local k = l.smile
			Shape.pipe(s, {
				V(-0.22, -0.42 + k * 0.06, -0.6),
				V(-0.1, -0.45 - k * 0.02, -0.67),
				V(0.1, -0.45 - k * 0.02, -0.67),
				V(0.22, -0.42 + k * 0.06, -0.6),
			}, 0.021, 6, hex("6E2A2E"), 4)
			s:blob(V(0.2, 0.07, 0.07), 2, C(0, -0.5 - k * 0.01, -0.655), l.skin:Lerp(ROSE, 0.55))
		end
		-- hair
		local h = p("hair")
		local hair = l.hair
		local function cap(low: number, puff: number, front: number)
			h:blob(V(1.62 + puff, 1.66 + puff, 1.6 + puff), 3, C(0, 0.06, 0.05), hair, function(d)
				local edge = low + front * math.max(0, -d.Z) ^ 0.7
				local wave = 0.02 * sin(math.atan2(d.X, d.Z) * 13) * (if d.Y < 0.9 then 1 else 0)
				return (if d.Y < edge then math.max(0.55, 1 - (edge - d.Y) * 1.4) else 1) + wave
			end)
		end
		local do_ = l.hairdo
		if do_ == "bun" then
			cap(0, 0.02, 0.55)
			for _, e in { -1, 1 } do -- parted in the middle, swept to the back
				Shape.pipe(h, {
					V(0.02 * e, 0.82, -0.3),
					V(e * 0.42, 0.66, -0.5),
					V(e * 0.74, 0.26, -0.22),
					V(e * 0.72, 0.02, 0.2),
				}, function(t)
					return 0.15 * sin(0.4 + t * 2.4) + 0.02
				end, 8, dim(hair, 1.1), 5)
			end
			local up = if l.old then 0.95 else 0.85
			h:blob(V(0.72, 0.62, 0.66), 3, C(0, up, 0.28), hair, function(d)
				return 1 + 0.05 * sin(math.atan2(d.Z, d.X) * 3 + d.Y * 8)
			end)
			Shape.turn(
				p("wood"),
				{ 0, -0.5, 0.03, -0.48, 0.03, 0.5, 0.06, 0.56, 0, 0.6 },
				8,
				C(0.05, up, 0.3) * A(0.2, 0, 1.1),
				hex("B8663A")
			)
		elseif do_ == "braids" then
			cap(0, 0.02, 0.55)
			for _, e in { -1, 1 } do
				Shape.pipe(
					h,
					{ V(0.02 * e, 0.82, -0.3), V(e * 0.42, 0.64, -0.5), V(e * 0.74, 0.2, -0.2), V(e * 0.76, -0.1, 0.1) },
					function(t)
						return 0.15 * sin(0.4 + t * 2.4) + 0.03
					end,
					8,
					dim(hair, 1.1),
					5
				)
				for i = 0, 6 do
					local q = V(e * (0.8 + 0.05 * sin(i)), -0.18 - i * 0.2, 0.02 - i * 0.05)
					h:blob(
						V(0.27 - i * 0.012, 0.27, 0.25 - i * 0.012),
						2,
						C(q) * A(0, 0, (i % 2 - 0.5) * 1.1),
						dim(hair, 1.05 - i % 2 * 0.14)
					)
				end
				h:blob(V(0.24, 0.13, 0.22), 2, C(e * 0.8, -1.58, -0.3), hex("C8303A"))
				h:blob(V(0.18, 0.3, 0.17), 2, C(e * 0.8, -1.76, -0.32), hair)
			end
			-- a crown braid over the top
			for i = 0, 10 do
				local a = pi * (0.08 + i / 10 * 0.84)
				h:blob(
					V(0.26, 0.22, 0.24),
					1,
					C(cos(a) * 0.76, 0.1 + sin(a) * 0.74, -0.12) * A(0, 0, a + (i % 2 - 0.5)),
					dim(hair, 1.12 - i % 2 * 0.15)
				)
			end
		elseif do_ == "bob" then
			cap(-0.5, 0.1, 0.92)
			for i = -4, 4 do
				local x = i * 0.13
				Shape.pipe(
					h,
					{ V(x * 0.6, 0.86, -0.32), V(x * 1.05, 0.66, -0.66), V(x * 1.2, 0.36 + abs(i) * 0.012, -0.74) },
					function(t)
						return 0.1 - 0.04 * t
					end,
					6,
					dim(hair, 1 + (i % 2) * 0.1),
					4
				)
			end
		elseif do_ == "curls" then
			cap(-0.15, 0, 0.7)
			local rng = Random.new(5)
			for _ = 1, 46 do
				local a, e = rng:NextNumber(0, 2 * pi), rng:NextNumber(-0.1, 1.4)
				local d = V(cos(a) * cos(e), sin(e), sin(a) * cos(e))
				if not (d.Z < -0.35 and d.Y < 0.5) then
					h:blob(Vector3.one * rng:NextNumber(0.24, 0.36), 1, C(d * 0.8), dim(hair, rng:NextNumber(0.9, 1.5)))
				end
			end
		elseif do_ == "short" then
			cap(-0.1, 0.02, 0.62)
			for i = 0, 5 do -- combed to the side
				Shape.pipe(h, {
					V(-0.5 + i * 0.05, 0.5 + i * 0.06, -0.5 + i * 0.03),
					V(0.05, 0.72 + i * 0.04, -0.6 + i * 0.1),
					V(0.55, 0.52 + i * 0.03, -0.46 + i * 0.1),
				}, function(t)
					return 0.1 * sin(0.3 + t * 2.6) + 0.02
				end, 6, dim(hair, 0.95 + i % 2 * 0.14), 4)
			end
		elseif do_ == "tuft" then
			cap(0.05, 0, 0.75)
			for i = -2, if l.hat then -3 else 2 do -- under a cap it lies flat
				Shape.pipe(
					h,
					{ V(i * 0.12, 0.7, -0.1), V(i * 0.17, 0.95, -0.24), V(i * 0.26 + 0.1, 1.05, -0.42) },
					function(t)
						return 0.13 * (1.05 - t)
					end,
					6,
					dim(hair, 1 + i % 2 * 0.12),
					4
				)
			end
		else -- bald on top, a wreath of white round it
			for i = 0, 15 do
				local a = -0.35 + i / 15 * (pi + 0.7)
				h:blob(
					V(0.34, 0.44, 0.3),
					2,
					C(cos(a) * 0.72, 0.02 + (i % 2) * 0.07, sin(a) * 0.68 + 0.05),
					dim(hair, 0.94 + i % 2 * 0.06)
				)
			end
		end
		if l.beard == "full" or l.beard == "long" then
			local long = l.beard == "long"
			h:blob(
				V(1.2, if long then 1.35 else 0.95, 0.72),
				3,
				C(0, if long then -0.82 else -0.62, -0.34),
				hair,
				function(d)
					return 1 + 0.05 * sin(d.X * 16 + d.Y * 3) - 0.35 * math.max(0, d.Y - 0.35)
				end
			)
			for i = -3, 3 do
				local tip = if long then -1.55 + abs(i) * 0.12 else -1.1 + abs(i) * 0.06
				Shape.pipe(h, {
					V(i * 0.17, -0.45, -0.62 + abs(i) * 0.05),
					V(i * 0.17, -0.8, -0.7 + abs(i) * 0.06),
					V(i * 0.09, tip, -0.5),
				}, function(t)
					return 0.12 * (1.08 - t * 0.85)
				end, 7, dim(hair, 1 + i % 2 * 0.1), 4)
			end
			s:blob(V(0.3, 0.1, 0.1), 2, C(0, -0.44, -0.72), hex("8A3A3A"))
		end
		if l.beard then
			for _, e in { -1, 1 } do
				Shape.pipe(
					h,
					{ V(0, -0.3, -0.8), V(e * 0.22, -0.34, -0.8), V(e * 0.42, -0.36, -0.64), V(e * 0.52, -0.22, -0.58) },
					function(t)
						return 0.095 * (1 - t * 0.8) + 0.012
					end,
					7,
					dim(hair, 1.08),
					4
				)
			end
		end
		local extra: { [string]: Color3 } = l.extra or {}
		if extra.glasses then
			local m = p("metal")
			local c = extra.glasses
			for _, e in { -1, 1 } do
				local ring = {}
				for i = 0, 20 do
					local a = i / 20 * 2 * pi
					table.insert(ring, V(e * 0.27 + cos(a) * 0.21, 0.02 + sin(a) * 0.2, -0.87))
				end
				m:tube(ring, 0.018, 5, c)
				Shape.pipe(
					m,
					{ V(e * 0.48, 0.05, -0.86), V(e * 0.74, 0.06, -0.4), V(e * 0.8, 0.02, 0.05) },
					0.015,
					5,
					c,
					4
				)
			end
			Shape.pipe(m, { V(-0.06, 0.05, -0.87), V(0, 0.09, -0.89), V(0.06, 0.05, -0.87) }, 0.016, 5, c, 3)
		end
	end
end
-- eyelids: they turn round the line through both eyes
local function lids(l: Look): (Shape.Pens) -> ()
	return function(p)
		local s = p("face")
		for _, e in { -1, 1 } do
			local base = #s.p
			local n, m = 14, 5
			for j = 0, m do
				local lat = j / m * pi / 2
				for i = 0, n do
					local a = pi + i / n * pi
					-- a quarter of a ball in front of the eye, from its middle line up
					local d = V(cos(a) * cos(lat), sin(lat), sin(a) * cos(lat))
					s:vert(
						V(e * EYE.X + d.X * 0.197, d.Y * 0.197, d.Z * 0.186),
						dim(l.skin, 0.86 - 0.24 * (1 - j / m) ^ 4)
					)
				end
			end
			for j = 0, m - 1 do
				for i = 0, n - 1 do
					local o = base + j * (n + 1) + i + 1
					s:quad(o, o + n + 1, o + n + 2, o + 1)
				end
			end
			Shape.pipe(s, {
				V(e * 0.27 - 0.19, 0, -0.03),
				V(e * 0.27 - 0.1, 0, -0.165),
				V(e * 0.27, 0, -0.194),
				V(e * 0.27 + 0.1, 0, -0.165),
				V(e * 0.27 + 0.19, 0, -0.03),
			}, 0.016, 5, hex("33202A"), 4)
		end
	end
end
local function hat(l: Look): (Shape.Pens) -> ()
	return function(p)
		local b = p("wool")
		if l.hat == "big" then -- far too large, it rests on his ears
			local felt = hex("4E3A2C")
			Shape.turn(b, {
				0.7,
				-0.02,
				1.3,
				0.06,
				1.42,
				0.16,
				1.4,
				0.22,
				1.28,
				0.16,
				0.86,
				0.1,
				0.86,
				0.5,
				0.8,
				0.95,
				0.6,
				1.16,
				0.2,
				1.1,
				0,
				1.04,
			}, 28, A(-0.1, 0, 0.12), felt)
			Shape.turn(b, { 0.875, 0.12, 0.885, 0.14, 0.87, 0.38, 0.86, 0.4 }, 28, A(-0.1, 0, 0.12), hex("8E3B48"))
			Shape.pipe(p("fluff"), { V(0.8, 0.3, -0.1), V(1.02, 0.8, 0.1), V(0.98, 1.35, 0.4) }, function(t)
				return 0.1 * sin(0.3 + t * 2.7)
			end, 6, hex("C8602E"), 6)
		elseif l.hat == "top" then
			local felt = hex("262C40")
			Shape.turn(
				b,
				{ 0.6, 0, 1.02, 0.02, 1.1, 0.1, 1.06, 0.14, 0.76, 0.08, 0.7, 0.5, 0.74, 1.3, 0.72, 1.36, 0, 1.36 },
				26,
				A(0.05, 0, -0.06),
				felt
			)
			Shape.turn(b, { 0.775, 0.1, 0.78, 0.12, 0.74, 0.36, 0.72, 0.38 }, 26, A(0.05, 0, -0.06), l.trim)
			-- a sprig of holly
			for i = -1, 1 do
				p("fluff"):blob(V(0.16, 0.36, 0.06), 1, C(0.62, 0.36, -0.46) * A(0, -0.9, i * 0.8), hex("2F6A4A"))
				p("china"):blob(V(0.11, 0.11, 0.11), 1, C(0.6 + i * 0.05, 0.26, -0.54 - i * 0.04), hex("C8303A"))
			end
		elseif l.hat == "cap" then
			local tweed = dim(l.coat, 0.72)
			b:blob(V(1.76, 0.72, 1.84), 3, C(0, 0.14, 0) * A(-0.08, 0, 0), tweed, function(d)
				return if d.Y < 0 then 0.94 else 1 + 0.02 * abs(sin(math.atan2(d.Z, d.X) * 4))
			end)
			b:blob(V(1.24, 0.14, 0.9), 2, C(0, -0.02, -0.78) * A(-0.22, 0, 0), dim(tweed, 0.8))
			b:blob(V(0.2, 0.12, 0.2), 1, C(0, 0.5, 0), dim(tweed, 1.3))
		elseif l.hat == "bonnet" then -- a knitted cap with a bobble
			local wool = l.trim
			for i = 0, 5 do
				local e = i / 6 * pi / 2
				Shape.turn(b, {
					cos(e) * 0.9 - 0.05,
					sin(e) * 0.8,
					cos(e) * 0.9 + 0.03,
					sin(e) * 0.8 + 0.06,
					cos(e + 0.26) * 0.9,
					sin(e + 0.26) * 0.8,
				}, 26, nil, if i % 2 == 1 then hex("C8303A") else wool)
			end
			Shape.turn(b, { 0.82, -0.14, 0.93, -0.1, 0.96, 0.02, 0.93, 0.12, 0.84, 0.14 }, 26, nil, wool)
			b:blob(V(0.46, 0.44, 0.46), 3, C(0, 0.96, 0), WHITE, Mesh.rough(0.22, 5, 2))
		end
	end
end

-- where the hat sits on the head
Doll.brim = { big = 0.4, top = 0.56, cap = 0.56, bonnet = 0.3 } :: { [string]: number }

local SHADE: Mesh.Shade = { low = 0.74, high = 1.04, under = 0.22, grain = 0.02 }
local FACE: Mesh.Shade = { low = 0.9, high = 1.04, under = 0.12, grain = 0 }
export type Parts = { [string]: { MeshPart } }
function Doll.parts(l: Look): Parts
	local out: Parts = {}
	local jobs: { [string]: { draw: (Shape.Pens) -> (), light: Mesh.Shade } } = {
		body = { draw = body(l), light = SHADE },
		thigh = { draw = thigh(l), light = SHADE },
		shin = { draw = shin(l), light = SHADE },
		armL = { draw = arm(l, -1), light = SHADE },
		armR = { draw = arm(l, 1), light = SHADE },
		head = { draw = head(l), light = FACE },
		lids = { draw = lids(l), light = FACE },
	}
	if l.hat then
		jobs.hat = { draw = hat(l), light = SHADE }
	end
	local left = 0
	for name, job in jobs do
		left += 1
		task.spawn(function()
			out[name] = Shape.keep("doll " .. l.id .. name, job.draw, job.light)
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
	return out
end

function Doll.load()
	for _, l in LOOKS do
		Doll.parts(l)
	end
	for _, list in GUESTS do
		for _, l in list do
			Doll.parts(l)
		end
	end
end

return Doll
