--!strict
--!native
--[[ Strangers: the two of the wrong side of town. Both are far too tall and extremely polite. From afar only a crooked
outline; close by somebody's aunt with cherries on her hat, and a gentleman who has lost one glove.
  hitchhiker: stands at the kerb with the thumb out, follows the bus with its head. f:card(model) hangs a sign on its chest
              (2.3 x 1.4), f:wave() waves goodbye. Nothing else to do.
  tapper:     stand it outside with a window in front of it, looking at the bus: f.glass = studs from its feet to the pane
              (2.2 when nobody says). It knocks three times, lifts its hat, waits. f:tap(false) lets it stop, f:tap(true) again. ]]
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Carve = require(Folk.Carve)
local Shape = require(Folk.Shape)
local Dress = require(Folk.Dress)
local Big = require(Folk.Big)
local Puff = require(Folk.Puff)
local Surface = require(script.Parent.Parent.Parent.Kit.Surface)
local hex, v2, v3, cf, ang = Shape.hex, Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, abs, max, min = math.sin, math.cos, math.pi, math.clamp, math.abs, math.max, math.min
local WHITE, BLACK = Shape.WHITE, Shape.BLACK

local list: { any } = {}

local function ease(t: number): number
	t = clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
-- a long lathe that is nobody's straight back: bent like a tree that grew in the wind
local function bend(b: Mesh.Builder, much: number, low: number, turns: number)
	for i, p in b.p do
		b.p[i] = v3(p.X + much * sin((p.Y - low) * turns), p.Y, p.Z)
	end
end
-- hanging arm piece from y 0 to -long
local function sleeve(b: Mesh.Builder, long: number, r0: number, r1: number, c: Color3)
	Carve.limb(b, long, r0, (r0 + r1) / 2, r1, c)
end

-- ---------------------------------------------------------------- the Hitchhiker
do
	local COAT, EDGE, SKIN = hex("4A3A5C"), hex("8D6F9E"), hex("CFC3D8")
	local GLOVE, LIP, SCARF = hex("F2E8D8"), hex("C8415C"), hex("D9A13C")
	local E: Shape.Eyes =
		{ x = 0.31, y = 1.16, z = -0.5, size = v3(0.36, 0.38, 0.22), turn = 0.36, iris = 0.5, tip = 0.03, full = true }
	local BODY = {
		{ 3.95, 0.66, 0.62 },
		{ 3.82, 1.16, 0.92 },
		{ 3.4, 1.78, 1.2 },
		{ 2.6, 1.6, 1.2, -0.05 },
		{ 1.3, 1.34, 1.12, -0.08 },
		{ 0, 1.46, 1.26, -0.04 },
		{ -1.6, 1.86, 1.66 },
		{ -2.9, 2.3, 2.1 },
		{ -3.25, 2.36, 2.16 },
		{ -3.3, 1.7, 1.5 },
	}
	local function lean(b: Mesh.Builder)
		bend(b, 0.17, -3.3, 0.62)
	end
	local jobs: { [string]: Shape.Job } = {
		body = {
			key = "hitchbody",
			make = function()
				local b = Mesh.new()
				local s = Carve.flow(Carve.slices(BODY), 3)
				Carve.skin(b, s, 26, COAT)
				b:shade({ low = 0.8, high = 1.1, grain = 0.02, under = 0.2 })
				local from = #b.p
				local function on(y: number, a: number, out: number?): CFrame
					return Dress.on(s, y, a, out)
				end
				-- the edge where it closes runs askew, because every button sits in the next hole
				local edge = {}
				for i = 0, 26 do
					local t = i / 26
					edge[i + 1] = on(3.6 - t * 6.75, 0.24 - 0.5 * t, 0.02).Position
				end
				b:tube(edge, 0.045, 6, EDGE)
				for i = 0, 8 do
					Shape.button(b, on(3.3 - i * 0.68, 0.06 - i * 0.05, 0.03), 0.14, hex("F0DDB0"))
				end
				-- one button too many at the top, one hole too many below
				b:box(v3(0.2, 0.035, 0.03), 0.01, on(-2.86, -0.32, 0.03), BLACK)
				for side = -1, 1, 2 do
					b:box(v3(0.6, 0.14, 0.09), 0.03, on(0.55, side * 0.95, 0.03), EDGE)
				end
				-- a patch, sewn on with big stitches
				local p = on(-1.5, 0.85, 0.02)
				b:box(v3(0.6, 0.52, 0.04), 0.02, p, hex("7E9A8C"))
				Shape.stitch(b, {
					p * v3(-0.33, 0.29, -0.03),
					p * v3(-0.33, -0.29, -0.03),
					p * v3(0.33, -0.29, -0.03),
					p * v3(0.33, 0.29, -0.03),
					p * v3(-0.33, 0.29, -0.03),
				}, GLOVE, 0.13, 0.08, 0.016)
				-- lace at the hem
				for i = 0, 27 do
					b:blob(v3(0.3, 0.26, 0.05), 1, on(-3.24, i / 28 * 2 * pi, 0.03), GLOVE)
				end
				Shape.plain(b, from)
				lean(b)
				return Shape.wear(b, "Coat", "cord", 1.6)
			end,
		},
		scarf = {
			key = "hitchscarf",
			make = function()
				local b = Mesh.new()
				Shape.ring(b, 0, 0.5, 0.48, 0.2, SCARF, 0, 0.05, 9)
				Shape.ring(b, 0.26, 0.46, 0.44, 0.17, SCARF:Lerp(LIP, 0.35), 0, -0.04, 9)
				return Shape.wear(b, "Scarf", "knit", 1)
			end,
		},
		tail = {
			key = "hitchtail",
			make = function()
				local b = Mesh.new()
				for s = -1, 1, 2 do
					local long = if s < 0 then 3.1 else 2.2
					Carve.sheet(b, 4, 16, SCARF, function(u, v)
						return v3(
							s * 0.24 + (u - 0.5) * 0.42,
							-v * long,
							-0.06 * sin(v * 9 + s) - 0.03 * sin(u * pi) - v * 0.12
						)
					end)
					for i = 1, #b.p do
						local y = b.p[i].Y
						if (y * 2.4) % 1 < 0.34 then
							b.c[i] = LIP
						end
					end
				end
				return Shape.wear(b, "Scarf", "knit", 1)
			end,
		},
		arm = {
			key = "hitcharm",
			make = function()
				local b = Mesh.new()
				sleeve(b, 1.7, 0.24, 0.17, COAT)
				return Shape.wear(b, "Sleeve", "cord", 1.6)
			end,
		},
		-- the right one: a fist in a lace glove, with a very long thumb
		foreR = {
			key = "hitchthumb",
			make = function()
				local b = Mesh.new()
				sleeve(b, 1.35, 0.17, 0.15, COAT)
				local from = #b.p
				Shape.ring(b, -1.36, 0.2, 0.2, 0.06, GLOVE, 0, 0.03, 6)
				b:blob(v3(0.4, 0.5, 0.42), 3, cf(0, -1.66, 0), GLOVE)
				for i = 0, 3 do
					b:blob(v3(0.34, 0.12, 0.2), 2, cf(-0.06, -1.5 - i * 0.12, -0.18), GLOVE:Lerp(hex("C9B8A8"), 0.25))
				end
				local thumb =
					Mesh.curve({ v3(0.1, -1.56, 0), v3(0.34, -1.5, 0), v3(0.62, -1.56, 0), v3(0.9, -1.46, 0) }, 4)
				b:tube(thumb, function(t)
					return 0.085 + 0.025 * sin(t * pi * 3) ^ 2 - 0.02 * t
				end, 8, GLOVE)
				Shape.plain(b, from)
				return Shape.wear(b, "Hand", "cord", 1.6)
			end,
		},
		foreL = {
			key = "hitchhand",
			make = function()
				local b = Mesh.new()
				sleeve(b, 1.35, 0.17, 0.15, COAT)
				local from = #b.p
				Shape.ring(b, -1.36, 0.2, 0.2, 0.06, GLOVE, 0, 0.03, 6)
				b:blob(v3(0.36, 0.5, 0.42), 3, cf(0, -1.66, 0), GLOVE)
				for i = -1, 2 do
					b:tube({
						v3(0.05, -1.8, i * 0.1 - 0.05),
						v3(0.2, -1.86, i * 0.11 - 0.05),
						v3(0.24, -1.7, i * 0.1 - 0.05),
					}, 0.05, 6, GLOVE)
				end
				Shape.plain(b, from)
				return Shape.wear(b, "Hand", "cord", 1.6)
			end,
		},
		leg = {
			key = "hitchleg",
			make = function()
				local b = Mesh.new()
				Carve.limb(b, 2.2, 0.2, 0.17, 0.15, hex("E7D9C6"))
				return Shape.felt(b, "Leg")
			end,
		},
		shin = {
			key = "hitchshin",
			make = function()
				local b = Mesh.new()
				Carve.limb(b, 1.6, 0.15, 0.14, 0.12, hex("E7D9C6"))
				-- small neat ankle boots with a heel and buttons
				local boot = hex("7A2F3E")
				b:lathe({ v2(0.1, -1.2), v2(0.2, -1.24), v2(0.19, -1.8), v2(0.14, -1.86) }, 12, nil, boot)
				b:blob(v3(0.36, 0.3, 0.82), 3, cf(0, -1.9, -0.24), boot)
				b:box(v3(0.2, 0.26, 0.2), 0.03, cf(0, -1.96, 0.1), boot:Lerp(BLACK, 0.4))
				for i = 0, 2 do
					b:blob(Vector3.one * 0.06, 1, cf(0.18, -1.36 - i * 0.17, -0.06), hex("F0DDB0"))
				end
				return Shape.shine(b, "Boot", 0.05)
			end,
		},
		head = {
			key = "hitchhead",
			make = function()
				local b = Mesh.new()
				b:tube({ v3(0, -0.35, 0.02), v3(0, 0.5, 0) }, 0.34, 10, SKIN:Lerp(COAT, 0.3))
				Shape.sculpt(b, v3(1.36, 2.0, 1.32), 4, cf(0, 1.02, 0), {
					Shape.bump(0, -0.95, -0.4, 0.1, 0.09), -- the chin
					Shape.bump(0.7, -0.3, -0.62, 0.09, 0.07),
					Shape.bump(-0.7, -0.3, -0.62, 0.09, 0.07),
				}, function(d)
					local col = SKIN:Lerp(COAT, clamp(d.Z * 1.2, 0, 0.5))
					-- two round spots of rouge, painted on without a mirror
					for s = -1, 1, 2 do
						if Shape.near(d, v3(s * 0.66, -0.3 + s * 0.03, -0.66).Unit, 0.03) > 0.4 then
							col = hex("E88FA0")
						end
						col = col:Lerp(
							hex("8E7FC0"),
							clamp(Shape.near(d, v3(s * 0.5, 0.2, -0.85).Unit, 0.045) * 0.8, 0, 0.6)
						)
					end
					return col
				end)
				-- a nose like the handle of an umbrella
				local nose = Mesh.curve(
					{ v3(0, 1.0, -0.56), v3(0.02, 0.92, -0.86), v3(0.03, 0.72, -1.0), v3(0.03, 0.58, -0.94) },
					4
				)
				b:tube(nose, function(t)
					return 0.1 + 0.05 * t
				end, 9, SKIN:Lerp(hex("E88FA0"), 0.25))
				-- earrings: a spoon and a small bell
				for s = -1, 1, 2 do
					b:tube({ v3(s * 0.68, 0.86, 0.02), v3(s * 0.71, 0.56, 0.02) }, 0.018, 4, hex("F0C668"))
				end
				b:blob(v3(0.13, 0.2, 0.06), 2, cf(-0.71, 0.47, 0.02), hex("D8DCE4"))
				b:blob(Vector3.one * 0.17, 2, cf(0.71, 0.48, 0.02), hex("F0C668"))
				return Shape.felt(b, "Head")
			end,
		},
		hat = {
			key = "hitchhat",
			make = function()
				local b = Mesh.new()
				local straw, band = hex("7B5B88"), hex("F0DDB0")
				b:lathe({
					v2(0.5, 0.1),
					v2(1.2, 0.0),
					v2(1.62, -0.12),
					v2(1.66, -0.08),
					v2(1.22, 0.08),
					v2(0.72, 0.16),
					v2(0.68, 0.5),
					v2(0.52, 0.72),
					v2(0, 0.78),
				}, 36, nil, straw)
				for i, p in b.p do -- the brim waves and droops over one eye
					local r = math.sqrt(p.X * p.X + p.Z * p.Z)
					local a = math.atan2(p.X, p.Z)
					local k = max(0, r - 0.72)
					b.p[i] = p + v3(0, (sin(a * 3 + 1) * 0.12 + cos(a + 0.8) * 0.16) * k, 0)
				end
				b:lathe({ v2(0.7, 0.14), v2(0.735, 0.16), v2(0.725, 0.36), v2(0.69, 0.38) }, 28, nil, band)
				-- two cherries, a daisy, and somebody has lived there
				for s = -1, 1, 2 do
					b:blob(Vector3.one * 0.3, 3, cf(0.52 + s * 0.15, 0.36 + s * 0.05, -0.68), hex("D9344A"))
					b:blob(Vector3.one * 0.07, 1, cf(0.46 + s * 0.15, 0.43 + s * 0.05, -0.8), WHITE)
					b:tube(
						{ v3(0.52 + s * 0.15, 0.48 + s * 0.05, -0.66), v3(0.56, 0.92, -0.5) },
						0.018,
						4,
						hex("5E8C4A")
					)
				end
				b:blob(v3(0.3, 0.07, 0.16), 2, cf(0.68, 0.95, -0.46) * ang(0, 0.5, 0.4), hex("5E8C4A"))
				for i = 0, 7 do
					local a = i / 8 * 2 * pi
					b:blob(
						v3(0.15, 0.15, 0.05),
						1,
						cf(-0.34, 0.34, -0.74) * ang(-0.1, 0.4, 0) * cf(cos(a) * 0.14, sin(a) * 0.14, 0),
						WHITE
					)
				end
				b:blob(v3(0.14, 0.14, 0.09), 2, cf(-0.34, 0.34, -0.77), hex("F2B632"))
				return Shape.felt(b, "Hat")
			end,
		},
		-- upside down, full of rain, with a passenger
		umbrella = {
			key = "hitchumbrella",
			make = function()
				local b = Mesh.new()
				local red, dark = hex("B8475A"), hex("5A3A2A")
				b:tube({ v3(0, -0.5, 0), v3(0, 1.9, 0) }, 0.045, 6, dark)
				b:tube(
					Mesh.curve({ v3(0, 1.9, 0), v3(0, 2.2, 0), v3(0.18, 2.34, 0), v3(0.34, 2.18, 0) }, 4),
					0.07,
					7,
					hex("C98A4A")
				)
				local rows = {}
				for k = 0, 6 do
					local t = k / 6
					local row = {}
					for i = 0, 31 do
						local a = -i / 32 * 2 * pi
						local r = 1.5 * sin(t * pi / 2)
						-- between two ribs the cloth hangs
						local sag = abs(sin(a * 4)) * 0.16 * t
						row[i + 1] = v3(
							cos(a) * r * (1 - sag * 0.4),
							0.02 + 0.95 * (1 - cos(t * pi / 2)) - sag * 0.4,
							sin(a) * r * (1 - sag * 0.4)
						)
					end
					rows[k + 1] = row
				end
				b:loft(rows, red, false, false)
				local inside = {}
				for k, row in rows do
					local flip = table.create(32, Vector3.zero)
					for i = 1, 32 do
						flip[i] = row[33 - i] + v3(0, 0.03, 0)
					end
					inside[k] = flip
				end
				b:loft(inside, red:Lerp(BLACK, 0.25), false, false)
				for i = 0, 7 do
					local a = i / 8 * 2 * pi
					b:blob(Vector3.one * 0.09, 1, cf(cos(a) * 1.5, 0.97, sin(a) * 1.5), hex("F0C668"))
				end
				return Shape.felt(b, "Umbrella")
			end,
		},
		pond = {
			key = "hitchpond",
			make = function()
				local b = Mesh.new()
				b:lathe({ v2(0, 0.66), v2(1.16, 0.66), v2(1.16, 0.62) }, 26, nil, hex("8FC4DA"))
				-- the duck
				local y = 0.78
				b:blob(v3(0.42, 0.3, 0.5), 3, cf(-0.5, y, -0.62), hex("FFD23F"))
				b:blob(Vector3.one * 0.3, 3, cf(-0.5, y + 0.24, -0.76), hex("FFD23F"))
				b:blob(v3(0.16, 0.06, 0.16), 2, cf(-0.5, y + 0.22, -0.93), hex("F07A2C"))
				for s = -1, 1, 2 do
					b:blob(Vector3.one * 0.05, 1, cf(-0.5 + s * 0.08, y + 0.3, -0.88), Shape.INK)
				end
				return Shape.shine(b, "Pond", 0.12)
			end,
		},
		purse = {
			key = "hitchpurse",
			make = function()
				local b = Mesh.new()
				local c = hex("D9344A")
				b:tube(
					Mesh.curve({ v3(-0.24, -0.62, 0), v3(-0.18, -0.12, 0), v3(0.18, -0.12, 0), v3(0.24, -0.62, 0) }, 4),
					0.03,
					5,
					c
				)
				b:blob(v3(0.72, 0.52, 0.28), 3, cf(0, -0.84, 0), c, function(d)
					return if d.Y > 0.5 then 0.9 else 1
				end)
				b:tube({ v3(-0.3, -0.64, 0), v3(0.3, -0.64, 0) }, 0.045, 6, hex("F0C668"))
				b:blob(Vector3.one * 0.12, 2, cf(0, -0.6, -0.04), hex("F0C668"))
				return Shape.shine(b, "Purse", 0.08)
			end,
		},
		board = {
			key = "hitchboard",
			make = function()
				local b = Mesh.new()
				local card = hex("C89A62")
				b:box(v3(2.3, 1.4, 0.06), 0.02, cf(), card)
				for s = -1, 1, 2 do
					b:tube({ v3(s * 0.8, 0.64, -0.02), v3(s * 0.34, 1.35, 0.3) }, 0.022, 4, GLOVE)
					b:box(v3(0.26, 0.12, 0.02), 0.005, cf(s * 0.8, 0.62, -0.035) * ang(0, 0, s * 0.5), hex("E9D9B0"))
				end
				return Shape.felt(b, "Board")
			end,
		},
	}
	for name, job in
		Big.face(E, "hitch", hex("E9B95A"), SKIN:Lerp(hex("8E7FC0"), 0.5), hex("5A3A4A"), 0.03, nil, hex("FFFCF5"))
	do
		if name ~= "joy" then
			jobs[name] = job
		end
	end
	local mouths = Shape.mouths(0.5, false)
	mouths.smile = function()
		local b = Mesh.new()
		local p = {}
		for i = -8, 8 do
			local t = i / 8
			p[i + 9] = v3(t * 0.44, 0.17 * t * t - 0.04, 0.2 * t * t)
		end
		b:tube(p, function(t)
			return 0.02 + 0.05 * sin(t * pi) ^ 2
		end, 7, LIP)
		return Shape.felt(b, "Mouth")
	end
	table.insert(list, {
		kind = "hitchhiker",
		voice = "hitchhiker",
		looks = 1,
		rig = Big.rig({
			trunk = false, -- he stoops, his long arms hang far away from him
			hip = 4.3,
			neck = v3(-0.16, 3.95, -0.12),
			shoulder = v3(0.8, 3.42, -0.05),
			arm = 1.7,
			foreLong = 1.7,
			leg = { x = 0.36, long = 2.2, shin = 2.08 },
			eyes = E,
			mouth = v3(0, 0.42, -0.66),
			mouthTip = 0.1,
			brow = v3(0.31, 1.5, -0.6),
			face = 1.1,
			stride = 3,
			cardAt = cf(-0.02, 2.2, -0.98) * ang(0.06, 0, 0.05),
			dangle = {
				tail = {
					parent = "body",
					at = cf(-0.15, 3.78, -0.62),
					stiff = 9,
					damp = 1.4,
					gain = 1.2,
					hang = true,
					side = 0,
				},
			},
		}),
		jobs = function()
			return jobs
		end,
		mouths = mouths,
		extra = function(self: any, P: any, dt: number)
			local t: number = self.t
			-- never quite still, always a little too slow
			P.tilt += 0.022 * sin(t * 0.7)
			P.side += 0.05 * sin(t * 0.7)
			P.roll += 0.16 + 0.07 * sin(t * 0.43)
			P.gazeCam = true
			P.browUp = 0.4
			P.L = v3(-2.3, 4.5 + 0.06 * sin(t * 1.1), -0.35)
			if self.waving > 0 then
				P.R = v3(1.5 + 0.34 * sin(t * 4), 5.6, -0.7)
				P.quick = 60
			else
				P.R = v3(2.45, 3.1 + 0.2 * sin(t * 1.5), -1.5)
				P.quick = 40
			end
			P.mouth = "smile"
			-- the umbrella is full
			self.drip = (self.drip or 0) - dt
			if self.drip < 0 and self.J.umbrella then
				self.drip = 0.28
				local a = self.rng:NextNumber(0, 2 * pi)
				Puff.drops(self.J.umbrella * v3(cos(a) * 1.5, 0.95, sin(a) * 1.5), hex("BFE0EE"), 1, 0.8, 0.13)
			end
		end,
		after = function(self: any)
			local J = self.J
			local t: number = self.t
			J.hat = J.head * cf(0.02, 1.7, 0.02) * ang(-0.05, 0, -0.12)
			J.scarf = J.body * cf(-0.15, 3.86, -0.06)
			local yaw = self.root.Rotation
			J.umbrella = cf(J.foreL * v3(0.1, -1.72, 0)) * yaw * ang(0.05 * sin(t * 1.1), 0, 0.16 + 0.05 * sin(t * 0.9))
			J.pond = J.umbrella * ang(0.02 * sin(t * 2.3), 0.12 * sin(t * 0.8), 0)
			J.purse = cf(J.foreL.Position) * yaw * ang(0.06 * sin(t * 1.7), 0, 0.12 * sin(t * 1.3))
			J.board = J.body * self.rig.cardAt * cf(0, 0, 0.06)
		end,
	})
end

-- ---------------------------------------------------------------- the Tapper
do
	local SUIT, SHIRT, SKIN, HAIR = hex("4B4766"), hex("F4EEE2"), hex("D8D2E2"), hex("2B2436")
	local E: Shape.Eyes =
		{ x = 0.38, y = 1.28, z = -0.52, size = v3(0.4, 0.42, 0.24), turn = 0.34, iris = 0.62, tip = 0.02, full = true }
	local jobs: { [string]: Shape.Job } = {
		body = {
			key = "tapbody",
			make = function()
				local b = Mesh.new()
				local s = Carve.flow(
					Carve.slices({
						{ 3.15, 0.64, 0.6 },
						{ 3.02, 1.2, 0.94 },
						{ 2.66, 1.96, 1.24 },
						{ 1.8, 1.72, 1.24, -0.04 },
						{ 0.6, 1.3, 1.08, -0.06 },
						{ 0, 1.44, 1.2, -0.03 },
						{ -1.7, 1.7, 1.44 },
						{ -2.2, 1.74, 1.46 },
						{ -2.24, 1.2, 1.0 },
					}),
					3
				)
				Carve.skin(b, s, 26, SUIT)
				b:shade({ low = 0.82, high = 1.08, grain = 0.02, under = 0.2 })
				for i, p in b.p do -- a stiff white shirt between the lapels
					local a = math.atan2(p.X, -p.Z)
					if p.Y > 1.1 and abs(a) < 0.12 + (p.Y - 1.1) * 0.2 then
						b.c[i] = SHIRT
					end
				end
				local from = #b.p
				for side = -1, 1, 2 do
					local lapel = {}
					for i = 0, 10 do
						local t = i / 10
						lapel[i + 1] = Dress.on(s, 3.0 - t * 1.95, side * (0.12 + (1 - t) * 0.42), 0.02)
					end
					Shape.strap(b, lapel, 0.34, 0.04, HAIR:Lerp(SUIT, 0.35))
					-- the wings of a very high collar
					b:box(
						v3(0.36, 0.44, 0.05),
						0.02,
						cf(side * 0.24, 3.2, -0.36) * ang(-0.1, side * -0.6, side * 0.12),
						SHIRT
					)
				end
				for i = 0, 2 do
					Shape.button(b, Dress.on(s, 2.35 - i * 0.42, 0, 0.02), 0.075, HAIR)
				end
				Shape.button(b, Dress.on(s, 0.75, 0.1, 0.03), 0.1, hex("F0C668"))
				-- the glove he still has looks out of his pocket
				local p = Dress.on(s, 1.95, 0.72, 0.03)
				for i = -1, 1 do
					b:blob(
						v3(0.11, 0.3, 0.07),
						2,
						p * cf(i * 0.1, 0.08 + abs(i) * -0.04, 0) * ang(0, 0, -i * 0.25),
						SHIRT
					)
				end
				b:box(v3(0.44, 0.08, 0.05), 0.02, p * cf(0, -0.08, -0.02), HAIR)
				Dress.bow(b, cf(0, 3.0, -0.6), hex("B4405A"), 1.9)
				Shape.plain(b, from)
				return Shape.wear(b, "Suit", "cord", 1.8)
			end,
		},
		arm = {
			key = "taparm",
			make = function()
				local b = Mesh.new()
				sleeve(b, 1.55, 0.25, 0.18, SUIT)
				return Shape.wear(b, "Sleeve", "cord", 1.8)
			end,
		},
		foreR = {
			key = "tapcuff",
			make = function()
				local b = Mesh.new()
				sleeve(b, 1.2, 0.18, 0.15, SUIT)
				local from = #b.p
				b:lathe({ v2(0.17, -1.16), v2(0.2, -1.2), v2(0.19, -1.4), v2(0.14, -1.42) }, 14, nil, SHIRT)
				Shape.plain(b, from)
				return Shape.wear(b, "Cuff", "cord", 1.8)
			end,
		},
		-- one finger too long, and one knuckle too many. Or two. Its origin is the wrist
		finger = {
			key = "tapfinger",
			make = function()
				local b = Mesh.new()
				b:blob(v3(0.42, 0.5, 0.26), 3, cf(0, -1.6, 0), SKIN)
				for i = -1, 1 do
					b:tube({
						v3(i * 0.13 - 0.06, -1.76, 0),
						v3(i * 0.13 - 0.06, -1.9, 0.12),
						v3(i * 0.13 - 0.06, -1.74, 0.2),
					}, 0.065, 6, SKIN)
				end
				local finger = {}
				for i = 0, 36 do
					local t = i / 36
					finger[i + 1] = v3(0.12 - 0.05 * sin(t * pi), -1.72 - t * 1.05, -0.04 * sin(t * pi * 2))
				end
				b:tube(finger, function(t)
					return 0.052 + 0.03 * (0.5 + 0.5 * cos(t * 6 * 2 * pi)) ^ 2
				end, 9, SKIN)
				b:blob(v3(0.1, 0.17, 0.06), 2, cf(0.12, -2.7, -0.045), SKIN:Lerp(hex("B4A0C8"), 0.4))
				for i, p in b.p do
					b.p[i] = p + v3(0, 1.4, 0)
				end
				return Shape.felt(b, "Finger")
			end,
		},
		foreL = {
			key = "tapglove",
			make = function()
				local b = Mesh.new()
				sleeve(b, 1.2, 0.18, 0.15, SUIT)
				local from = #b.p
				b:lathe({ v2(0.17, -1.16), v2(0.2, -1.2), v2(0.19, -1.4), v2(0.14, -1.42) }, 14, nil, SHIRT)
				b:blob(v3(0.42, 0.5, 0.28), 3, cf(0, -1.6, 0), SHIRT)
				for i = -1, 2 do
					b:tube({
						v3(i * 0.12 - 0.06, -1.76, 0),
						v3(i * 0.13 - 0.06, -2.0, -0.04),
						v3(i * 0.13 - 0.06, -2.1, -0.14),
					}, 0.062, 6, SHIRT)
				end
				Shape.plain(b, from)
				return Shape.wear(b, "Hand", "cord", 1.8)
			end,
		},
		leg = {
			key = "tapleg",
			make = function()
				local b = Mesh.new()
				Carve.limb(b, 2.1, 0.24, 0.2, 0.17, HAIR)
				return Shape.felt(b, "Leg")
			end,
		},
		shin = {
			key = "tapshin",
			make = function()
				local b = Mesh.new()
				Carve.limb(b, 1.7, 0.17, 0.16, 0.14, HAIR)
				b:blob(v3(0.4, 0.32, 1.1), 3, cf(0, -1.92, -0.34), hex("1C1824"))
				return Shape.shine(b, "Shoe", 0.12)
			end,
		},
		head = {
			key = "taphead",
			make = function()
				local b = Mesh.new()
				b:tube({ v3(0, -0.3, 0.02), v3(0, 0.6, 0) }, 0.32, 10, SKIN)
				Shape.sculpt(b, v3(1.5, 2.3, 1.42), 4, cf(0, 1.12, 0), {
					Shape.bump(0, -0.98, -0.35, 0.08, 0.08),
					Shape.bump(0.72, -0.2, -0.6, 0.07, 0.07),
					Shape.bump(-0.72, -0.2, -0.6, 0.07, 0.07),
					Shape.bump(0, 0.05, -1, -0.03, 0.1),
				}, function(d)
					local col = SKIN
					-- hair combed flat, with a parting as straight as a ruler
					local line = 0.62 - 0.1 * abs(d.X) + max(0, d.Z) * 0.9
					if d.Y > line - max(0, d.Z + 0.1) * 1.4 or d.Z > 0.35 then
						col = HAIR
						if abs(d.X + 0.12) < 0.035 and d.Y > 0.3 then
							col = SKIN
						end
					end
					for s = -1, 1, 2 do
						col = col:Lerp(
							hex("C99AB4"),
							clamp(Shape.near(d, v3(s * 0.7, -0.28, -0.64).Unit, 0.03) * 0.7, 0, 0.5)
						)
						col = col:Lerp(
							hex("9A8FBE"),
							clamp(Shape.near(d, v3(s * 0.5, 0.0, -0.86).Unit, 0.03) * 0.5, 0, 0.4)
						)
					end
					return col
				end)
				local nose = Mesh.curve({ v3(0, 1.22, -0.62), v3(0, 1.0, -0.86), v3(0, 0.82, -0.84) }, 4)
				b:tube(nose, function(t)
					return 0.06 + 0.055 * t
				end, 8, SKIN:Lerp(hex("C99AB4"), 0.25))
				-- a moustache like two commas
				for s = -1, 1, 2 do
					local m = Mesh.curve({
						v3(s * 0.03, 0.72, -0.84),
						v3(s * 0.2, 0.68, -0.82),
						v3(s * 0.4, 0.72, -0.7),
						v3(s * 0.46, 0.84, -0.64),
					}, 4)
					b:tube(m, function(t)
						return 0.055 * (1 - t) + 0.012
					end, 6, HAIR)
					b:blob(v3(0.12, 0.42, 0.3), 2, cf(s * 0.74, 1.12, 0.04), SKIN)
				end
				return Shape.felt(b, "Head")
			end,
		},
		hat = {
			key = "taphat",
			make = function()
				local b = Mesh.new()
				b:lathe({
					v2(0.62, 0.02),
					v2(0.98, 0.06),
					v2(1.04, 0.14),
					v2(0.98, 0.14),
					v2(0.68, 0.07),
					v2(0.72, 0.36),
					v2(0.62, 0.66),
					v2(0.36, 0.84),
					v2(0, 0.88),
				}, 30, nil, HAIR)
				b:lathe({ v2(0.69, 0.07), v2(0.735, 0.08), v2(0.735, 0.24), v2(0.7, 0.26) }, 28, nil, hex("B4405A"))
				-- it is raining on him
				for i = 0, 6 do
					local a = i * 2.4
					b:blob(Vector3.one * 0.06, 1, cf(cos(a) * 0.98, 0.13, sin(a) * 0.98), hex("CFE6F5"))
				end
				return Shape.felt(b, "Hat")
			end,
		},
	}
	for name, job in Big.face(E, "tap", hex("7A6AA8"), SKIN:Lerp(hex("9A8FBE"), 0.45), HAIR, 0.035, nil, hex("FFFCF5")) do
		if name ~= "joy" then
			jobs[name] = job
		end
	end
	local KNOCK = { 1.5, 2.3, 3.1 }
	local LONG = 8.2
	table.insert(list, {
		kind = "tapper",
		voice = "tapper",
		looks = 1,
		rig = Big.rig({
			trunk = false,
			hip = 4.2,
			neck = v3(0, 3.12, -0.12),
			shoulder = v3(0.92, 2.66, -0.06),
			arm = 1.55,
			foreLong = 1.55,
			leg = { x = 0.36, long = 2.1, shin = 2.08 },
			eyes = E,
			mouth = v3(0, 0.48, -0.66),
			mouthTip = 0.12,
			brow = v3(0.38, 1.66, -0.6),
			face = 1.2,
			stride = 2.8,
			cardAt = cf(0, 2, -0.9),
		}),
		jobs = function()
			return jobs
		end,
		mouths = Shape.mouths(0.32, false),
		setup = function(self: any)
			self.knocking, self.round = true, 0
			local fog = Instance.new("Part")
			fog.Anchored, fog.CanCollide, fog.CanTouch, fog.CanQuery, fog.CastShadow = true, false, false, false, false
			fog.Size, fog.Transparency = Vector3.one * 0.05, 1
			fog.Color = hex("EEF4FF")
			Surface.put(fog, "plain")
			local round = Instance.new("SpecialMesh")
			round.MeshType = Enum.MeshType.Sphere
			round.Parent = fog
			fog.Parent = self.model
			self.fog = fog
		end,
		extra = function(self: any, P: any, dt: number)
			local before: number = self.round
			self.round = (before + dt) % LONG
			local u: number = self.round
			local glass: number = self.glass or 2.2
			local t: number = self.t
			P.bow -= 0.1
			P.roll += 0.2 * sin(t * 0.38)
			P.shut = max(P.shut, 0.16)
			P.browUp, P.mouth = 0.7, "smile"
			P.L = v3(-1.05, 0.5, -0.5)
			P.quick = 90
			-- the elbow hangs down, the wrist is before his chest, and only the finger knocks
			local wrist = v3(1.0, 3.35, -(glass - 1.42))
			P.poleR = v3(0.45, -1, 0.1)
			local aim = -0.5 -- how the finger points: 0 straight at the pane, 1 up
			if self.knocking and u < 4 then
				P.gazeCam = u > 1
				P.R = wrist
				aim = 0.35
				for _, at in KNOCK do
					if u > at - 0.45 and u < at then
						aim = 0.35 + 0.75 * ease((u - at + 0.45) / 0.3) -- draws back
					elseif u >= at and u < at + 0.2 then
						aim = 0
						if before < at then
							self:say("knock")
							self.pitch.v -= 1.2
							self.aim = 0
						end
					end
				end
			elseif u < 6 then
				-- takes his hat off to you
				self.lift = ease((u - 4) / 0.5) * ease((6 - u) / 0.5)
				local k: number = self.lift
				P.L = v3(-1.05, 0.5, -0.5):Lerp(v3(-0.72, 4.85 + 0.5 * k, -0.5), k)
				P.bow -= 0.12 * k
				P.pitch -= 0.1 * k
				P.gazeCam = true
				P.R = v3(1.05, 1.2, -0.9)
			else
				-- waits. Tilts his head. Looks from one to the next
				P.roll += 0.34 * ease((u - 6) / 0.6) * ease((LONG - u) / 0.4)
				P.R = v3(1.05, 1.2, -0.9)
				P.shut = 0
			end
			if u >= 6 or u < 4 then
				self.lift = 0
			end
			self.aim = (self.aim or aim) + (aim - (self.aim or aim)) * min(1, dt * 14)
		end,
		after = function(self: any)
			local J = self.J
			local k: number = self.lift or 0
			local a: number = self.aim or 0
			local to = self.root:VectorToWorldSpace(v3(-0.12, sin(a), -cos(a))).Unit
			local side = self.root.RightVector
			local back = side:Cross(-to).Unit
			J.finger = CFrame.fromMatrix((J.foreR * cf(0, -1.4, 0)).Position, (-to):Cross(back), -to, back)
			local on = J.head * cf(0, 1.92, 0.04) * ang(-0.06, 0, 0)
			J.hat = on:Lerp(
				cf((J.foreL * cf(0, -1.9, 0)).Position + v3(0.55, 0.05, 0)) * self.root.Rotation * ang(-0.15, 0, 0.45),
				k
			)
			-- his breath on the pane
			local fog: BasePart = self.fog
			local glass: number = self.glass or 2.2
			local breath = 0.5 + 0.5 * sin(self.t * 1.3)
			local mouth = self.root:PointToObjectSpace(J.mouth.Position)
			fog.Size = v3(0.7 + 0.5 * breath, 0.55 + 0.4 * breath, 0.05)
			fog.CFrame = self.root * cf(mouth.X, mouth.Y, -glass - 0.06)
			fog.Transparency = 0.62 + 0.3 * (1 - breath)
		end,
	})
end

return list
