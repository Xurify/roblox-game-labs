--!strict
--!native
--[[ Staff: the three grown-ups of the town everybody gets to know. The mole at the door of Lantern House in his dressing
gown, the tortoise who owns the workshop, the owl who teaches at the school. ]]
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Carve = require(Folk.Carve)
local Shape = require(Folk.Shape)
local Dress = require(Folk.Dress)
local Big = require(Folk.Big)
local hex, v2, v3, cf, ang = Shape.hex, Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, abs, max = math.sin, math.cos, math.pi, math.clamp, math.abs, math.max
local WHITE, BLACK = Shape.WHITE, Shape.BLACK

local list: { any } = {}

-- puts a thing into the right or left hand. J.fore is the lower arm; the hand is at its end
local function held(name: string, side: string, at: CFrame): (self: any) -> ()
	return function(self: any)
		local fore = self.J["fore" .. side]
		if fore then
			self.J[name] = fore * at
		end
	end
end

-- ---------------------------------------------------------------- Albert Doyle, the mole
do
	local VELVET, PALE, PINK = hex("5E5262"), hex("A08C9A"), hex("F2A3A0")
	local E: Shape.Eyes = {
		x = 0.47,
		y = 1.02,
		z = -0.985,
		size = v3(0.35, 0.4, 0.23),
		turn = 0.34,
		iris = 0.88,
		tip = 0.02,
		plain = true,
	}
	local SKULL = Shape.skull(v3(2.0, 1.66, 1.8), cf(0, 0.86, 0), {
		Shape.bump(0, -0.12, -1, 0.5, 0.055), -- the long soft nose
		Shape.bump(0, -0.2, -0.95, 0.12, 0.2),
		Shape.bump(0.7, -0.55, -0.4, 0.13, 0.13),
		Shape.bump(-0.7, -0.55, -0.4, 0.13, 0.13),
	})
	E.skull = SKULL
	local function paint(d: Vector3): Color3
		local m = Shape.near(d, v3(0, -0.45, -0.9).Unit, 0.13) * 1.2
		for s = -1, 1, 2 do
			m += Shape.near(d, v3(s * 0.45, 0.12, -0.88).Unit, 0.045) * 0.8
		end
		return VELVET:Lerp(PALE, clamp((m - 0.35) * 1.7, 0, 0.9))
	end
	local gown: Dress.Outfit = {
		cloth = "plaid",
		base = hex("A8453F"),
		second = hex("E9B95A"),
		trim = hex("E9B95A"),
		collar = "scarf",
		front = "none",
		trousers = hex("8FA3BF"),
		boot = hex("6B8A5E"),
	}
	table.insert(list, {
		kind = "mole",
		voice = "mole",
		looks = 1,
		rig = Big.rig({
			eyes = E,
			mouth = v3(0, 0.4, -1.0),
			mouthTip = 0.3,
			nose = v3(0, 0.72, -1.4),
			brow = v3(0.45, 1.375, Shape.front(SKULL, 0.45, 1.375) - 0.05),
			face = 0.9,
			dangle = {
				curl = { parent = "head", at = cf(0.06, 1.6, 0.1), stiff = 26, damp = 3.4, gain = 1.6, side = 1 },
			},
			shoulder = v3(0.9, 1.5, -0.04),
		}),
		after = function(self: any)
			-- it hangs straight down, whatever the arm does
			local swing = ang(0.09 * sin(self.t * 1.9), 0, 0.07 * sin(self.t * 1.5))
			self.J.lantern = cf(self.J.foreL * v3(0, -0.84, -0.06)) * self.root.Rotation * swing * cf(0, -0.08, 0)
		end,
		extra = function(self: any, P: any)
			-- he holds his lantern up to see who is there
			local sh: Vector3 = self.rig.shoulder
			local swing = 0.04 * sin(self.t * 1.7)
			P.L = v3(-sh.X - 0.28, sh.Y - 0.62 + swing, -0.95)
			if self.t % 7 < 1.6 then -- sniffs
				P.pitch += 0.09 * abs(sin(self.t * 9))
			end
		end,
		jobs = function()
			return Big.join(
				Big.dressed("mole", gown, false, PINK, hex("E58A8A"), function(b, s)
					-- the cord of the gown, the light edge where it closes, a pocket with a handkerchief
					local from = #b.p
					for side = -1, 1, 2 do
						local edge = {}
						for i = 0, 10 do
							local t = i / 10
							edge[i + 1] = Dress.on(
								s,
								1.93 - t * 1.2,
								side * 0.62 * (1 - t) ^ 0.8 - 0.06 * t,
								0.03 + (if side > 0 then 0.02 else 0)
							)
						end
						Shape.strap(b, edge, 0.17, 0.045, gown.trim)
					end
					local shut = {}
					for i = 0, 6 do
						shut[i + 1] = Dress.on(s, 0.72 - i / 6 * 0.78, -0.06, 0.02).Position
					end
					b:tube(shut, 0.03, 6, gown.trim)
					local cord = {}
					for i = 0, 24 do
						cord[i + 1] = Dress.on(s, 0.72 + 0.02 * sin(i), i / 24 * 2 * pi, 0.04).Position
					end
					b:tube(cord, 0.06, 6, gown.trim)
					for side = -1, 1, 2 do
						local k = Dress.on(s, 0.7, -0.1, 0.12)
						b:tube(
							{ k.Position, k * v3(side * 0.1, -0.24, 0), k * v3(side * 0.13, -0.5, 0.02) },
							0.045,
							6,
							gown.trim
						)
						b:blob(v3(0.13, 0.2, 0.13), 2, k * cf(side * 0.13, -0.56, 0.02), gown.trim)
					end
					local p = Dress.on(s, 1.22, 0.86, 0.02)
					b:box(v3(0.3, 0.2, 0.05), 0.03, p * cf(0, 0.16, 0.012) * ang(0, 0, 0.15), hex("FFF6E2"))
					b:box(v3(0.4, 0.34, 0.06), 0.02, p, gown.base:Lerp(BLACK, 0.12))
					Shape.plain(b, from)
				end),
				Big.face(E, "mole", hex("3A2A30"), VELVET:Lerp(WHITE, 0.12), hex("D8CDD2"), 0.07, paint),
				{
					shin = {
						key = "moleshin",
						make = function()
							local b = Mesh.new()
							Big.shin(b, 0.28, gown.trousers :: Color3, gown.boot :: Color3, hex("3F5238"), true)
							b:blob(v3(0.3, 0.26, 0.26), 2, cf(0, -0.52, -0.52), hex("F6E7C6"), Mesh.rough(0.1, 5, 1))
							return Shape.felt(b, "Slipper")
						end,
					},
					head = {
						key = "molehead",
						make = function()
							local b = Mesh.new()
							Shape.sculpt(b, SKULL.size, 4, SKULL.at, SKULL.bumps, paint)
							b:shade({ low = 0.92, high = 1.06, grain = 0.03, under = 0.12 })
							-- a pink nose, wet, with two nostrils and whiskers all around
							local from = #b.p
							b:blob(v3(0.44, 0.36, 0.34), 3, cf(0, 0.74, -1.33), PINK)
							Shape.gloss(b, from, v3(0, 0.74, -1.33), v3(0.44, 0.36, 0.34), 0.35)
							for s = -1, 1, 2 do
								b:blob(v3(0.09, 0.11, 0.06), 1, cf(s * 0.1, 0.72, -1.48), hex("A85A62"))
								for k = -1, 1 do
									local p = v3(s * 0.2, 0.62 + k * 0.06, -1.12)
									b:tube({
										p,
										p + v3(s * 0.4, 0.05 + k * 0.1, 0.02),
										p + v3(s * 0.66, -0.02 + k * 0.16, 0.14),
									}, 0.01, 4, hex("E9DDE2"))
								end
								-- small ears
								b:blob(
									v3(0.3, 0.3, 0.14),
									2,
									cf(s * 0.86, 1.2, 0.1) * ang(0, s * 0.4, 0),
									VELVET:Lerp(PINK, 0.25)
								)
							end
							-- glasses as thick as the bottom of a bottle
							Dress.glasses(b, E, hex("E9B95A"), 1.06)
							-- the band of his night cap
							Shape.ring(b, 1.47, 0.62, 0.58, 0.12, hex("FFF3D9"), 0.08, 0.012, 9)
							return Shape.felt(b, "Head")
						end,
					},
					-- the night cap falls to one side, with a pompon
					curl = {
						key = "molecap",
						make = function()
							local b = Mesh.new()
							local path = Mesh.curve({
								v3(-0.06, -0.26, 0),
								v3(-0.04, 0.1, 0.02),
								v3(0.24, 0.42, 0.06),
								v3(0.7, 0.28, 0.12),
								v3(0.95, -0.16, 0.16),
							}, 5)
							local rings, colours = {}, {}
							for i, p in path do
								local t = (i - 1) / (#path - 1)
								local d = (path[math.min(i + 1, #path)] - path[max(i - 1, 1)]).Unit
								local r = 0.72 * (1 - t) ^ 0.75 + 0.07
								rings[i] = Mesh.ring(CFrame.lookAt(p, p + d, v3(0, 0, 1)), r * 2, r * 1.86, 18)
								colours[i] = if (i // 2) % 2 == 0 then hex("5B78A0") else hex("F6E7C6")
							end
							b:loft(rings, colours)
							b:shade({ low = 0.9, high = 1.05, grain = 0.03, under = 0.15 })
							b:blob(Vector3.one * 0.34, 3, cf(0.97, -0.26, 0.17), hex("FFF3D9"), Mesh.rough(0.09, 5, 3))
							return Shape.felt(b, "NightCap")
						end,
					},
					lantern = {
						key = "molelantern",
						make = function()
							local b = Mesh.new()
							local brass, glow = hex("C9923E"), hex("FFD873")
							b:tube({
								v3(-0.2, -0.24, 0),
								v3(-0.14, 0.02, 0),
								v3(0, 0.08, 0),
								v3(0.14, 0.02, 0),
								v3(0.2, -0.24, 0),
							}, 0.025, 6, brass)
							-- his fingers go round the handle
							Shape.grip(
								b,
								cf(0, 0.075, 0) * ang(0, 0, pi / 2) * ang(0, -pi / 2, 0),
								0.03,
								PINK,
								3,
								0.075
							)
							b:lathe(
								{ v2(0, -0.12), v2(0.1, -0.14), v2(0.3, -0.3), v2(0.3, -0.36), v2(0.24, -0.36) },
								16,
								nil,
								brass
							)
							b:lathe({ v2(0.2, -0.36), v2(0.27, -0.6), v2(0.2, -0.84) }, 16, nil, glow)
							b:lathe({ v2(0.22, -0.82), v2(0.32, -0.86), v2(0.32, -0.96), v2(0, -0.98) }, 16, nil, brass)
							for i = 0, 3 do
								local a = i * pi / 2 + 0.6
								b:tube({
									v3(cos(a) * 0.24, -0.34, sin(a) * 0.24),
									v3(cos(a) * 0.3, -0.6, sin(a) * 0.3),
									v3(cos(a) * 0.24, -0.86, sin(a) * 0.24),
								}, 0.018, 5, brass)
							end
							return Shape.shine(b, "Lantern", 0.05)
						end,
					},
				}
			)
		end,
		setup = function(self: any)
			for _, p in self.pieces do
				if p.joint == "lantern" then
					local at = Instance.new("Attachment")
					at.Position = v3(0, -0.12, 0)
					at.Parent = p.part
					local light = Instance.new("PointLight")
					light.Color, light.Range, light.Brightness = hex("FFC766"), 11, 0.9
					light.Shadows = false
					light.Parent = at
				end
			end
		end,
		mouths = Shape.mouths(0.42, false, nil, nil, { skull = SKULL, at = v3(0, 0.4, -1.0), tip = 0.3, high = 0.7 }),
	})
end

-- ---------------------------------------------------------------- Lou Carter, the tortoise
do
	local SKIN, PALE = hex("A3AD6B"), hex("E3DCAE")
	local E: Shape.Eyes = {
		x = 0.42,
		y = 1.0,
		z = -0.83,
		size = v3(0.35, 0.4, 0.23),
		turn = 0.36,
		iris = 0.84,
		tip = 0.01,
		plain = true,
	}
	local SKULL = Shape.skull(v3(1.7, 1.36, 1.72), cf(0, 0.92, -0.08), {
		Shape.bump(0, -0.2, -1, 0.24, 0.1),
		Shape.bump(0.72, -0.45, -0.45, 0.13, 0.14),
		Shape.bump(-0.72, -0.45, -0.45, 0.13, 0.14),
		Shape.bump(0, 1, 0, -0.07, 0.3),
	})
	E.skull = SKULL
	local function paint(d: Vector3): Color3
		local col = SKIN:Lerp(PALE, clamp((-d.Y - 0.02) * 1.8, 0, 1))
		-- a few large scales on the crown
		local n = math.noise(d.X * 3.4, d.Y * 3.4 + 5, d.Z * 3.4)
		if d.Y > 0.1 and abs(n) < 0.05 then
			col = col:Lerp(BLACK, 0.16)
		end
		for s = -1, 1, 2 do
			col = col:Lerp(hex("E79A6C"), clamp(Shape.near(d, v3(s * 0.8, -0.32, -0.6).Unit, 0.035), 0, 0.5))
		end
		return col
	end
	local overall: Dress.Outfit = {
		cloth = "cord",
		base = hex("E8D9B4"),
		second = hex("4C6E94"),
		trim = hex("E9B95A"),
		collar = "none",
		front = "bib",
		trousers = hex("4C6E94"),
		boot = hex("8A5A33"),
	}
	table.insert(list, {
		kind = "tortoise",
		voice = "tortoise",
		looks = 1,
		rig = Big.rig({
			eyes = E,
			neck = v3(0, 2.02, -0.3),
			mouth = v3(0, 0.5, -0.98),
			mouthTip = 0.25,
			nose = v3(0, 0.8, -1.2),
			brow = v3(0.43, 1.33, Shape.front(SKULL, 0.43, 1.33) - 0.1),
			face = 1,
			shoulder = v3(0.92, 1.5, -0.1),
			slow = true,
			stride = 1.3,
			swing = 0.45,
		}),
		after = held("wrench", "R", cf(0, -0.86, -0.06) * ang(-1.2, 0, 0)),
		extra = function(self: any, P: any)
			-- never in a hurry: head pushed forward, now and then it all goes in for a moment
			P.browUp += 0.25
			local u = self.t % 17
			if u < 1.6 and self.pace < 0.1 then
				local k = math.sin(u / 1.6 * pi)
				self.deep = k
				P.shut = max(P.shut, k)
			else
				self.deep = 0
			end
			if self.bit == nil and self.waving <= 0 then
				P.R = P.R:Lerp(v3(0.72, 0.82, -0.98), 0.9)
				P.L = P.L:Lerp(v3(-1.08, 0.66, -0.3), 0.8)
			end
		end,
		before = function(self: any)
			-- how far the neck is in
			self.neckIn = (self.neckIn or 0) + ((self.deep or 0) - (self.neckIn or 0)) * 0.2
			return v3(0, -0.36, 0.42) * self.neckIn
		end,
		jobs = function()
			return Big.join(
				Big.dressed("lou", overall, false, SKIN, nil, function(b, s)
					-- a belt with tools
					local from = #b.p
					local belt = {}
					for i = 0, 24 do
						belt[i + 1] = Dress.on(s, 0.22, i / 24 * 2 * pi, 0.05).Position
					end
					b:tube(belt, 0.09, 7, hex("8A5733"))
					b:box(v3(0.3, 0.24, 0.08), 0.03, Dress.on(s, 0.22, 0, 0.13), hex("F0C668"))
					local p = Dress.on(s, 0.02, -0.85, 0.12)
					b:box(v3(0.46, 0.5, 0.2), 0.05, p, hex("9C6438"))
					b:tube({ p * v3(-0.1, 0.1, 0), p * v3(-0.1, 0.6, 0) }, 0.045, 6, hex("D9483A"))
					b:tube({ p * v3(0.1, 0.1, 0), p * v3(0.13, 0.52, 0) }, 0.03, 6, hex("B9C0C8"))
					-- a rag in the pocket on the other side
					local r = Dress.on(s, 0.0, 1.0, 0.09)
					Carve.sheet(b, 4, 5, hex("D9604B"), function(u, v)
						return r * v3((u - 0.5) * (0.24 + v * 0.18), 0.12 - v * 0.6, -0.03 - 0.05 * sin(u * 9) * v)
					end)
					Shape.plain(b, from)
				end),
				Big.face(E, "lou", hex("6B4A22"), SKIN:Lerp(PALE, 0.25), hex("F6F0E2"), 0.08, paint),
				{
					head = {
						key = "louhead",
						make = function()
							local b = Mesh.new()
							-- a wrinkled neck
							local rings: { { number } } = {}
							for i = 0, 7 do
								local t = i / 7
								table.insert(rings, {
									-0.62 + t * 1.0,
									0.86 - 0.16 * sin(t * pi) + (i % 2) * 0.07,
									0.84 - 0.14 * sin(t * pi) + (i % 2) * 0.07,
									0.24 - t * 0.2,
								})
							end
							table.sort(rings, function(p: { number }, q: { number })
								return p[1] > q[1]
							end)
							Carve.skin(b, Carve.flow(Carve.slices(rings), 2), 18, SKIN:Lerp(PALE, 0.3))
							Shape.sculpt(b, SKULL.size, 4, SKULL.at, SKULL.bumps, paint)
							b:shade({ low = 0.88, high = 1.05, grain = 0.03, under = 0.15 })
							for s = -1, 1, 2 do
								b:blob(v3(0.05, 0.07, 0.05), 1, cf(s * 0.1, 0.9, -1.1), SKIN:Lerp(BLACK, 0.55))
								-- laughter lines
								for k = 0, 1 do
									b:tube({
										v3(s * 0.7, 0.9 - k * 0.1, -0.52),
										v3(s * 0.78, 0.88 - k * 0.12, -0.38),
										v3(s * 0.82, 0.92 - k * 0.14, -0.22),
									}, 0.014, 4, SKIN:Lerp(BLACK, 0.35))
								end
							end
							-- a mechanic's flat cap, oil on the peak, and a pencil behind the ear
							local wool, dark = hex("6B5A4C"), hex("4E4038")
							b:blob(v3(1.72, 0.5, 1.7), 3, cf(0, 1.64, 0.08) * ang(-0.06, 0, 0), wool, function(d)
								return if d.Y < 0 then 0.96 + d.Y * 0.3 else 1
							end)
							Shape.ring(b, 1.52, 0.74, 0.76, 0.07, dark, 0.04, 0, 7)
							b:blob(v3(1.16, 0.13, 0.76), 3, cf(0, 1.62, -0.8) * ang(0.05, 0, 0), dark)
							b:blob(v3(0.16, 0.08, 0.16), 2, cf(0, 1.9, 0.04), dark)
							-- it lies on the skin, under the edge of the cap
							local function lean(y: number, z: number): Vector3
								return v3(Shape.beside(SKULL, y, z) + 0.035, y, z)
							end
							local p, q = lean(1.24, -0.2), lean(1.32, 0.46)
							b:tube({ p, q }, 0.042, 6, hex("F0B33C"))
							b:tube({ p, p + (p - q).Unit * 0.09 }, function(t)
								return 0.045 + 0 * t
							end, 6, hex("E58A8A"))
							return Shape.felt(b, "Head")
						end,
					},
					shell = {
						key = "loushell",
						make = function()
							local b = Mesh.new()
							local at = cf(0, 0.86, 0.72) * ang(-0.08, 0, 0)
							b:blob(v3(2.5, 2.7, 1.6), 4, at, hex("7A5A38"), function(d)
								return if d.Z < 0 then 0.96 + d.Z * 0.4 else 1
							end)
							-- plates with light seams, and a sticker or two from old buses
							for i, p in b.p do
								local q = at:PointToObjectSpace(p)
								local best, second = 9, 9
								for _, c in
									{
										{ 0, 0 },
										{ 0, 0.92 },
										{ 0, -0.92 },
										{ 0.82, 0.46 },
										{ 0.82, -0.46 },
										{ -0.82, 0.46 },
										{ -0.82, -0.46 },
									}
								do
									local m = math.sqrt((q.X - c[1]) ^ 2 + (q.Y - c[2]) ^ 2)
									if m < best then
										best, second = m, best
									elseif m < second then
										second = m
									end
								end
								local seam = clamp((second - best) * 6, 0, 1)
								if q.Z > -0.05 then
									b.p[i] = p + at.LookVector * -0.09 * seam * clamp(q.Z * 2, 0, 1)
									b.c[i] = hex("C9A25E")
										:Lerp(hex("6E7F42"), seam * clamp(1.1 - best * 1.1, 0, 1))
										:Lerp(hex("8A6A3E"), 0.25)
									if seam < 0.3 then
										b.c[i] = hex("E3C488")
									end
								end
							end
							Shape.ring(b, 0, 1.24, 1.34, 0.12, hex("E3C488"), 0, 0, 7)
							for i = #b.p - 21 * 7 - 30, #b.p do
								if i > 0 and b.p[i] and abs(b.p[i].Y) < 0.14 then
									local p = b.p[i]
									b.p[i] = at * v3(p.X, p.Z, p.Y)
								end
							end
							b:shade({ low = 0.82, high = 1.06, grain = 0.04, under = 0.25 })
							return Shape.shine(b, "Shell", 0.04)
						end,
					},
					wrench = {
						key = "louwrench",
						make = function()
							local b = Mesh.new()
							local steel = hex("AEB7C2")
							b:box(v3(0.13, 1.1, 0.09), 0.03, cf(0, 0.3, 0), steel)
							b:tube(
								(function()
									local p = {}
									for i = 0, 12 do
										local a = 0.75 + i / 12 * (2 * pi - 1.5)
										p[i + 1] = v3(sin(a) * 0.17, 1.0 + cos(a) * 0.17, 0)
									end
									return p
								end)(),
								0.075,
								7,
								steel
							)
							Shape.ring(b, -0.34, 0.1, 0.1, 0.06, steel, 0, 0, 7)
							-- his fingers close around it
							Shape.grip(b, cf(0, 0.02, 0) * ang(0, pi, 0), 0.075, SKIN, 3, 0.08)
							return Shape.shine(b, "Wrench", 0.2)
						end,
					},
				}
			)
		end,
		mouths = Shape.mouths(0.5, false, nil, nil, { skull = SKULL, at = v3(0, 0.5, -0.98), tip = 0.25, high = 0.85 }),
	})
end

-- ---------------------------------------------------------------- Mrs. Park, the owl
do
	local FEATHER, PALE, DARK, BEAK = hex("B58A62"), hex("F6E6C8"), hex("6E4A36"), hex("EDB04A")
	local E: Shape.Eyes =
		{ x = 0.44, y = 0.98, z = -0.66, size = v3(0.42, 0.46, 0.26), turn = 0.3, iris = 0.86, tip = 0 }
	local SKULL = Shape.skull(v3(2.06, 1.7, 1.7), cf(0, 0.88, 0), {
		Shape.bump(0.45, 0.06, -0.9, -0.05, 0.09),
		Shape.bump(-0.45, 0.06, -0.9, -0.05, 0.09),
	})
	E.skull = SKULL
	-- a pale heart around the eyes like the owl kids have, and dark hair combed back from it into her bun
	local function paint(d: Vector3): Color3
		local x, y = abs(d.X), d.Y
		local h = -1
		if d.Z < -0.05 then
			local k = clamp((y + 0.74) / 0.8, 0, 1)
			h = max(0.5 - math.sqrt((x - 0.38) ^ 2 + (y - 0.12) ^ 2), math.min(0.84 * k ^ 0.7 - x, 0.1 - y))
		end
		local hair = clamp((y - 0.22 + 0.16 * clamp(d.Z, -1, 1)) * 7, 0, 1)
		local col = FEATHER:Lerp(DARK, 0.85 * hair)
		col = col:Lerp(DARK, 0.5 * clamp(1 - abs(h + 0.03) / 0.075, 0, 1))
		col = col:Lerp(PALE, clamp(h / 0.05, 0, 1))
		for s = -1, 1, 2 do
			col = col:Lerp(hex("EBA58C"), clamp(Shape.near(d, v3(s * 0.7, -0.38, -0.7).Unit, 0.024) * 1.1, 0, 0.6))
		end
		return col
	end
	local wear: Dress.Outfit = {
		cloth = "knit",
		bare = true,
		base = hex("7E6AA0"),
		second = hex("FFF0CF"),
		trim = hex("F6E7C6"),
		collar = "round",
		front = "buttons",
		button = hex("F0C668"),
		trousers = hex("E0A348"),
		boot = hex("6B4335"),
	}
	table.insert(list, {
		kind = "teacher",
		voice = "owl",
		looks = 1,
		rig = Big.rig({
			trunk = Big.SKIRT,
			eyes = E,
			mouth = v3(0, 0.62, -0.86),
			nose = v3(0, 0.72, -1.0),
			brow = v3(0.44, 1.38, Shape.front(SKULL, 0.44, 1.38) - 0.03),
			jaw = cf(0, 0.7, -0.8),
			face = 0.95,
			stride = 1.4,
			dangle = {
				earL = {
					parent = "head",
					at = cf(-0.62, 1.5, -0.06),
					stiff = 90,
					damp = 7,
					gain = 0.6,
					droop = 0.4,
					side = -1,
				},
				earR = {
					parent = "head",
					at = cf(0.62, 1.5, -0.06),
					stiff = 90,
					damp = 7,
					gain = 0.6,
					droop = 0.4,
					side = 1,
				},
			},
		}),
		-- her register stands on her wing and leans against the cardigan
		after = function(self: any)
			self.J.book = self.J.body * cf(-0.27, 1.3, -0.93) * ang(-0.16, 0.12, 0.04)
		end,
		extra = function(self: any, P: any)
			-- holds her register, looks over her glasses, turns only her head
			if self.waving <= 0 then
				P.L = v3(-0.16, 0.62, -1.06)
			end
			P.pitch -= 0.05
			P.frown -= 0.2
			P.browUp += 0.35
		end,
		jobs = function()
			local function tuft(s: number): Mesh.Builder
				local b = Mesh.new()
				-- two round feathers, one in front of the other: soft, and they grow out of the hair
				for i = 0, 1 do
					b:blob(
						v3(0.3 - i * 0.05, 0.62 - i * 0.14, 0.2),
						3,
						ang(0, 0, -s * (0.42 + i * 0.5)) * cf(0, 0.12, i * 0.05),
						DARK:Lerp(FEATHER, i * 0.45)
					)
				end
				b:shade({ low = 0.95, high = 1.03, grain = 0.02, under = 0.06 })
				return b
			end
			return Big.join(
				Big.dressed("owl", wear, true, FEATHER, nil, function(b, s)
					-- a long skirt under the cardigan, chalk on the pocket
					local from = #b.p
					for i, p in b.p do
						if p.Y < 0.62 and b.c[i] then
							b.c[i] = hex("4E5E7E"):Lerp(BLACK, clamp((0.62 - p.Y) * 0.12, 0, 0.3))
						end
					end
					local hem = {}
					for i = 0, 28 do
						hem[i + 1] = Dress.on(s, 0.62, i / 28 * 2 * pi, 0.05).Position
					end
					b:tube(hem, 0.07, 7, wear.trim)
					local p = Dress.on(s, 0.98, 0.72, 0.05)
					b:box(v3(0.38, 0.34, 0.05), 0.02, p, wear.base:Lerp(BLACK, 0.12))
					b:tube({ p * v3(-0.08, 0.1, -0.02), p * v3(-0.1, 0.3, -0.03) }, 0.035, 6, hex("FFFDF4"))
					b:tube({ p * v3(0.05, 0.1, -0.02), p * v3(0.07, 0.26, -0.03) }, 0.035, 6, hex("F2A3A0"))
					Shape.plain(b, from)
				end),
				Big.face(E, "owl", hex("E9A53A"), FEATHER:Lerp(PALE, 0.4), DARK, 0.08, paint),
				{
					head = {
						key = "owlhead",
						make = function()
							local b = Mesh.new()
							Shape.sculpt(b, SKULL.size, 4, SKULL.at, SKULL.bumps, paint)
							b:shade({ low = 0.92, high = 1.05, grain = 0.03, under = 0.12 })
							-- a small hooked beak between the eyes
							b:blob(v3(0.3, 0.42, 0.42), 3, cf(0, 0.78, -0.94) * ang(0.35, 0, 0), BEAK, function(d)
								return 1 - 0.25 * max(0, -d.Y) * (1 + abs(d.X))
							end)
							-- half glasses on the tip of it, with a chain
							for s = -1, 1, 2 do
								local rim = {}
								local at = cf(s * 0.42, 0.72, -1.02) * ang(-0.12, -s * 0.24, 0)
								for i = 0, 14 do
									local a = pi + i / 14 * pi
									rim[i + 1] = at * v3(cos(a) * 0.27, sin(a) * 0.24, 0)
								end
								table.insert(rim, rim[1])
								b:tube(rim, 0.026, 5, hex("F0C668"))
								b:tube(
									Mesh.curve(
										{
											at * v3(s * 0.27, 0, 0),
											v3(s * 1.0, 0.56, -0.4),
											v3(s * 0.96, 0.24, 0.12),
											v3(s * 0.6, 0.0, 0.42),
											v3(0, -0.06, 0.52),
										},
										6
									),
									0.018,
									5,
									hex("F0C668")
								)
							end
							b:tube(
								{ v3(-0.16, 0.73, -1.08), v3(0, 0.79, -1.15), v3(0.16, 0.73, -1.08) },
								0.024,
								5,
								hex("F0C668")
							)
							-- a bun with a pencil through it
							b:blob(v3(0.7, 0.6, 0.66), 4, cf(0, 1.84, 0.16), DARK:Lerp(FEATHER, 0.12))
							Shape.ring(b, 1.66, 0.27, 0.25, 0.05, wear.trim, 0.16, 0, 7)
							b:tube({ v3(-0.52, 1.76, 0.12), v3(0.52, 1.98, 0.16) }, 0.045, 6, hex("D9604B"))
							b:tube({ v3(0.52, 1.98, 0.16), v3(0.62, 2.0, 0.164) }, 0.035, 6, hex("F6E0B8"))
							return Shape.felt(b, "Head")
						end,
					},
					jaw = {
						key = "owljaw",
						make = function()
							local b = Mesh.new()
							b:blob(v3(0.2, 0.12, 0.26), 2, cf(0, -0.06, -0.1), BEAK:Lerp(BLACK, 0.2))
							return Shape.shine(b, "Beak", 0.01)
						end,
					},
					earL = {
						key = "owlearL",
						make = function()
							return Shape.felt(tuft(-1), "Ear")
						end,
					},
					earR = {
						key = "owlearR",
						make = function()
							return Shape.felt(tuft(1), "Ear")
						end,
					},
					book = {
						key = "owlbook",
						make = function()
							local b = Mesh.new()
							b:box(v3(0.78, 1.02, 0.07), 0.02, cf(0, 0, 0.09), hex("B4483A"))
							b:box(v3(0.78, 1.02, 0.07), 0.02, cf(0, 0, -0.09), hex("B4483A"))
							b:box(v3(0.72, 0.96, 0.14), 0.01, cf(0.02, 0, 0), hex("FFF6E0"))
							b:box(v3(0.5, 0.22, 0.02), 0.008, cf(0, 0.2, -0.13), hex("FFF0CF"))
							b:tube({ v3(0.16, -0.5, 0), v3(0.18, -0.72, 0) }, 0.03, 4, hex("E9B95A"))
							return Shape.felt(Big.scale(b, 0.86), "Book")
						end,
					},
				}
			)
		end,
		mouths = {},
	})
end

return list
