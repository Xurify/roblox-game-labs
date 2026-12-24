--!strict
-- The front of the house: the door that opens by itself, its lantern, the porch, the garden, the fire where the
-- people you saved sit, and the jar of buttons. z < 0 is outside. Built once per night around the doorstep.
--   Front.load()                                 carve (yields)
--   local f = Front.new(parent, origin, doorX, opts)
--       opts = { saved = { Who, ... }, jar = 24, coat = "pine", mood = built.mood, lit = 2 }   (Who: see Person.luau)
--       turn: 1 if the way goes on to the right (+x), -1 to the left: the door folds away on the other side.
--       rooms = plan.rooms, so that rooms beside the front get an outside too
--     f:door(open)                               swings inward in 0.4 s, never pushes you, waits while you stand in it
--     f:warn(k)                                  lantern: 0 gold, 1 red. Raise it over the 2.5 s before a doll comes in
--     f:knock()                                  the door shakes twice
--     f:gold(on)                                 the way out shines: call after the pickup
--     f:seats(list)   f:fill(count)              who sits at the fire, how many buttons are in the jar (0 to 60)
--     f:arrive(who, done, from)                  a new one walks from the doorstep to the fire and sits down (2.5 s).
--                                                from = your head: they jump off your back, land in front of you, wave,
--                                                and only then run to the fire (3.4 s in all)
--     f:lid(k)                                   the cork of the jar: 0 on it, 1 lifted off
--   Front.jar()                                  the glass and nothing else, to be placed somewhere else (or nil)
--     f:coat(name)                               colour of the round button by the jar (changes the dolls' paint)
--     f:step(now, dt, me)                        me = your place in the world
--     f.open, f.lampAt, f.buttonAt, f.jarAt, f.fireAt (world places)
--     f:destroy()
local RunService = game:GetService("RunService")
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Make = require(script.Parent.Make)
local Things = require(script.Parent.Things)
local Wood = require(script.Parent.Wood)
local Person = require(script.Parent.Parent.Person)
local Doll = require(script.Parent.Parent.Doll)

local Front = {}
Front.__index = Front
local part = Make.part
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, rgb, Mat = math.pi, Color3.fromRGB, Enum.Material
local WHITE = Color3.new(1, 1, 1)
local GOLD, WARM, RED = rgb(255, 201, 74), rgb(255, 215, 138), rgb(255, 62, 40)
local BOARD, TRIM, ROOF = rgb(84, 104, 158), rgb(156, 166, 196), rgb(58, 56, 92)
local FRAME = rgb(128, 138, 172)
local LOW = -1.6 -- the garden lies this much under the porch
local WIDE = math.rad(158) -- open means flat against the wall, out of everybody's way

local made: { [string]: MeshPart } = {}
function Front.load()
	made = Mesh.all({
		lantern = function()
			local b = Mesh.new()
			local iron = rgb(56, 52, 74)
			b:lathe(
				{ v2(0.0005, 0.95), v2(0.12, 0.9), v2(0.2, 0.7), v2(0.62, 0.5), v2(0.62, 0.42), v2(0.0005, 0.42) },
				6,
				nil,
				iron
			)
			b:lathe(
				{ v2(0.0005, -0.72), v2(0.44, -0.72), v2(0.48, -0.6), v2(0.4, -0.5), v2(0.0005, -0.5) },
				6,
				nil,
				iron
			)
			for i = 0, 5 do
				local a = i / 6 * 2 * pi
				b:tube({
					v3(math.cos(a) * 0.4, -0.52, math.sin(a) * 0.4),
					v3(math.cos(a) * 0.52, 0.44, math.sin(a) * 0.52),
				}, 0.045, 5, iron)
			end
			return b:build({ smooth = 30, material = Mat.Metal, name = "Lantern" })
		end,
		tree = function()
			local b = Mesh.new()
			b:lathe({ v2(0.9, 0), v2(0.6, 3) }, 8, nil, rgb(66, 50, 60))
			for i = 0, 5 do
				local r, y = 5 - i * 0.78, 2.4 + i * 2.7
				local rim, inner = {}, {}
				for k = 0, 17 do
					local a = k / 18 * 2 * pi
					local out = r * (if k % 2 == 0 then 1 else 0.82)
					rim[k + 1] = b:vert(
						v3(math.cos(a) * out, y - (if k % 2 == 0 then 0.5 else 0), math.sin(a) * out),
						rgb(30, 52, 74)
					)
					inner[k + 1] = b:vert(v3(math.cos(a) * r * 0.2, y + 0.5, math.sin(a) * r * 0.2), rgb(18, 30, 50))
				end
				local top = b:vert(v3(0, y + 4.4 - i * 0.2, 0), rgb(54, 84, 110))
				for k = 1, 18 do
					local j = k % 18 + 1
					b:tri(top, rim[j], rim[k])
					b:quad(rim[k], rim[j], inner[j], inner[k])
				end
			end
			return b:build({ smooth = 20, material = Mat.SmoothPlastic, name = "Tree" })
		end,
		log = function()
			local b = Mesh.new()
			b:lathe(
				{ v2(0.0005, -2), v2(0.62, -2), v2(0.7, -1.85), v2(0.68, 1.85), v2(0.6, 2), v2(0.0005, 2) },
				10,
				ang(0, 0, pi / 2),
				rgb(150, 106, 74)
			)
			for s = -1, 1, 2 do
				b:lathe(
					{ v2(0.0005, 0.03), v2(0.5, 0.02), v2(0.52, 0) },
					10,
					cf(s * 2, 0, 0) * ang(0, 0, -s * pi / 2),
					rgb(226, 186, 130)
				)
			end
			b:shade({ low = 0.7, high = 1.05, grain = 0.12 })
			return b:build({ smooth = 30, material = Mat.Wood, name = "Log" })
		end,
		jar = function()
			local b = Mesh.new()
			b:lathe({
				v2(0.0005, 0),
				v2(0.72, 0),
				v2(0.84, 0.12),
				v2(0.86, 1.5),
				v2(0.62, 1.86),
				v2(0.62, 2.02),
				v2(0.72, 2.06),
				v2(0.72, 2.14),
				v2(0.56, 2.14),
			}, 24)
			return b:build({ smooth = 60, material = Mat.SmoothPlastic, name = "Jar" })
		end,
		roof = function()
			local b = Mesh.new()
			-- a gable 48 wide, 15 high, 1 deep, with rows of shingles along its edge
			b:extrude({ v2(24, 0), v2(0, 15), v2(-24, 0) }, 1, 0.1, nil, WHITE)
			return b:build({ smooth = 10, material = Mat.WoodPlanks, name = "Gable", uv = 6 })
		end,
	})
end

export type Opts = {
	saved: { Person.Who }?,
	jar: number?,
	coat: string?,
	mood: any?,
	lit: number?,
	turn: number?,
	rooms: { any }?,
}
export type Front = typeof(setmetatable(
	{} :: {
		folder: Folder,
		origin: Vector3,
		x: number,
		open: boolean,
		angle: number,
		shake: number,
		leaf: Model,
		hinge: CFrame,
		sill: CFrame, -- the same corner on the doorstep
		hand: number,
		block: BasePart,
		glass: { BasePart },
		lamps: { Light },
		pool: SpotLight,
		red: number,
		shine: boolean,
		low: number, -- the lamp over the door does not reach far into a dark house
		people: { Person.Person },
		flames: { BasePart },
		fire: PointLight,
		jarIn: Folder,
		jarAt: CFrame,
		cork: BasePart,
		fireAt: Vector3,
		buttonAt: CFrame,
		lampAt: Vector3,
		knob: BasePart,
	},
	Front
))

local function seat(self: Front, i: number): CFrame
	-- half a circle round the fire, open towards the porch
	local a = ({ 0.55, 1.35, -0.25, 2.1, -1.0, 2.8, -1.7 })[(i - 1) % 7 + 1] - 0.55 + pi * 0.62
	local out = v3(math.cos(a), 0, math.sin(a)) * -(if i > 7 then 7.6 else 5.4)
	local at = self.fireAt + out + v3(0, 0.62, 0)
	return CFrame.lookAt(at, v3(self.fireAt.X, at.Y, self.fireAt.Z))
end

function Front.new(parent: Instance, origin: Vector3, doorX: number, opts: Opts?): Front
	local o: Opts = opts or {}
	local into = Instance.new("Folder")
	into.Name = "Front"
	local base = cf(origin + v3(doorX, 0, 0)) -- the middle of the doorstep; -z is the garden
	-- ------------------------------------------------ the wall of the house, with a hole for the door
	local W, H3 = 44, 27
	local function slab(x0: number, x1: number, y0: number, y1: number)
		part(into, v3(x1 - x0, y1 - y0, 0.5), base * cf((x0 + x1) / 2, (y0 + y1) / 2, -0.3), BOARD, Mat.Wood, true)
	end
	slab(-W / 2, -2.3, LOW, 7.8)
	slab(2.3, W / 2, LOW, 7.8)
	slab(-W / 2, W / 2, 7.8, H3)
	local body =
		part(into, v3(W, H3 - 12.9, 16), base * cf(0, (H3 + 12.6) / 2, 8.2), BOARD:Lerp(Color3.new(), 0.3), Mat.Wood)
	body.CastShadow = false
	-- clapboards, laid by hand
	for i = 0, 18 do
		local y = LOW + 0.8 + i * 1.5
		local tilt = ((i * 37) % 7 - 3) * 0.0006
		for s = -1, 1, 2 do
			local x0 = if y < 8.4 then 2.6 else 0
			part(
				into,
				v3(W / 2 - x0, 0.14, 0.2),
				base * cf(s * (x0 + (W / 2 - x0) / 2), y, -0.6) * ang(0.2, 0, tilt),
				BOARD:Lerp(WHITE, 0.14),
				Mat.Wood
			)
		end
	end
	for s = -1, 1, 2 do
		part(into, v3(1.1, H3 - LOW - 0.2, 0.9), base * cf(s * W / 2, (H3 + LOW) / 2, -0.4), TRIM, Mat.Wood)
	end
	for _, y in { 9.6, 18.4, H3 } do
		part(into, v3(W + 1.4, 0.5, 0.9), base * cf(0, y, -0.6), TRIM, Mat.Wood)
	end
	local gable = made.roof
	if gable then
		Mesh.place(gable, base * cf(0, H3 + 0.2, -0.3), into).Color = BOARD:Lerp(WHITE, 0.12)
	end
	for s = -1, 1, 2 do
		part(
			into,
			v3(29.4, 0.7, 20 + s * 0.05),
			base * cf(s * 12.4, H3 + 7.4, 8) * ang(0, 0, -s * math.atan2(15, 24)),
			ROOF,
			Mat.WoodPlanks
		)
	end
	-- rooms that lie further along the street get the same boards outside
	for _, r in o.rooms or {} do
		if r.z == 0 and not r.closed then
			for s = -1, 1, 2 do
				local x0, x1 = r.x * 10 - doorX, (r.x + r.w) * 10 - doorX
				x0, x1 = if s > 0 then math.max(x0, W / 2) else x0, if s > 0 then x1 else math.min(x1, -W / 2)
				if x1 - x0 > 0.5 then
					local mid, wide = (x0 + x1) / 2, x1 - x0
					part(
						into,
						v3(wide, 13.6, 0.5),
						base * cf(mid, LOW + 6.8, -0.3),
						BOARD:Lerp(Color3.new(), 0.12),
						Mat.Wood
					)
					part(into, v3(wide - 0.04, 0.5, 0.92), base * cf(mid, 12.2, -0.5), TRIM, Mat.Wood)
					part(
						into,
						v3(wide - 0.08, 0.5, 9),
						base * cf(mid, 13.6, 3.4) * ang(-0.35, 0, 0),
						ROOF,
						Mat.WoodPlanks
					)
					for i = 0, 7 do
						part(
							into,
							v3(wide - 0.04, 0.14, 0.2),
							base * cf(mid, LOW + 0.8 + i * 1.7, -0.6),
							BOARD:Lerp(WHITE, 0.1),
							Mat.Wood
						)
					end
				end
			end
		end
	end
	-- windows: one is lit for everybody you have saved
	local lit, n = o.lit or #(o.saved or {}), 0
	local order = { 7, 9, 2, 4, 6, 10, 1, 5, 3, 8 }
	local rank = {}
	for i, k in order do
		rank[k] = i
	end
	local function window(at: CFrame, on: boolean)
		local pane = part(
			into,
			v3(3.4, 4.8, 0.16),
			at,
			if on then rgb(255, 196, 112) else rgb(26, 36, 78),
			if on then Mat.Neon else Mat.SmoothPlastic
		)
		pane.CastShadow = false
		if not on then
			pane.Reflectance = 0.12
		end
		for s = -1, 1, 2 do
			part(into, v3(0.45, 5.4, 0.5), at * cf(s * 1.9, 0, -0.12), TRIM, Mat.Wood)
			part(into, v3(1.2, 5.2, 0.2), at * cf(s * 2.75, 0, 0), BOARD:Lerp(rgb(24, 30, 70), 0.6), Mat.WoodPlanks)
		end
		part(into, v3(4.6, 0.45, 0.7), at * cf(0, 2.6, -0.16), TRIM, Mat.Wood)
		part(into, v3(4.8, 0.35, 1), at * cf(0, -2.55, -0.3), TRIM, Mat.Wood)
		part(into, v3(0.16, 4.8, 0.2), at * cf(0, 0, -0.05), TRIM, Mat.Wood)
		part(into, v3(3.4, 0.16, 0.16), at * cf(0, 0.5, -0.05), TRIM, Mat.Wood)
		Make.pace()
	end
	for row = 0, 2 do
		for col = -2, 2 do
			if row == 0 and math.abs(col) < 1 then
				continue
			end
			n += 1
			local on = if row == 0 then false else (rank[(row - 1) * 5 + col + 3] or 99) <= lit
			window(base * cf(col * 8.4, 4.9 + row * 8.9, -0.62), on)
		end
	end
	-- the back, which you see from every courtyard: the same boards and windows. In the lit one somebody stands
	local back = base * cf(0, 0, 16.28) * ang(0, pi, 0)
	for i = 0, 8 do
		part(
			into,
			v3(W, 0.14, 0.2),
			back * cf(0, 13.4 + i * 1.6, 0) * ang(0.2, 0, 0),
			BOARD:Lerp(WHITE, 0.02),
			Mat.Wood
		)
	end
	for _, y in { 12.7, 19.9, H3 } do
		part(into, v3(W + 0.6, 0.5, 0.7), back * cf(0, y, -0.05), TRIM, Mat.Wood)
	end
	for s = -1, 1, 2 do
		part(into, v3(1.1, H3 - 12.6, 0.7), back * cf(s * W / 2, (H3 + 12.6) / 2, 0), TRIM, Mat.Wood)
	end
	for row = 0, 1 do
		for col = -2, 2 do
			window(back * cf(col * 8.4, 16.3 + row * 7.1, -0.06), row == 1 and col == -1)
		end
	end
	local who = back * cf(-8.4 + 0.3, 16.3 + 7.1, -0.16)
	local dark = rgb(46, 30, 34)
	local skull = part(into, v3(1.15, 1.35, 0.06), who * cf(0, 0.1, 0), dark, Mat.SmoothPlastic)
	local egg = Instance.new("SpecialMesh")
	egg.MeshType = Enum.MeshType.Sphere
	egg.Parent = skull
	local trunk = part(into, v3(1.7, 2.4, 0.05), who * cf(0, -1.6, 0), dark, Mat.SmoothPlastic)
	local soft = Instance.new("SpecialMesh")
	soft.MeshType = Enum.MeshType.Sphere
	soft.Parent = trunk
	-- ------------------------------------------------ porch: deck, posts, a little roof, steps
	local plank = rgb(150, 128, 128)
	local deck = part(into, v3(18, 1, 11), base * cf(0, -0.5, -6), plank, Mat.Wood, true)
	deck.Transparency = 1
	for i = 0, 10 do
		part(into, v3(18, 0.9, 0.94), base * cf(0, -0.45, -1 - i), plank:Lerp(TRIM, ((i * 29) % 5) * 0.06), Mat.Wood)
	end
	part(into, v3(18.4, 1, 0.3), base * cf(0, -0.7, -11.6), TRIM, Mat.Wood)
	for i = 1, 2 do
		part(
			into,
			v3(7, 0.55, 1.6),
			base * cf(0, -0.28 - i * 0.53, -11.4 - i * 1.4),
			plank:Lerp(TRIM, 0.2),
			Mat.Wood,
			true
		)
	end
	for s = -1, 1, 2 do
		part(into, v3(0.7, 9.6, 0.7), base * cf(s * 8.4, 4.8, -10.8), TRIM, Mat.Wood, true)
		part(into, v3(1.1, 0.5, 1.1), base * cf(s * 8.4, 0.27, -10.8), TRIM, Mat.Wood)
		-- railing beside the steps
		part(into, v3(4.6, 0.3, 0.4), base * cf(s * 6, 3, -10.9), TRIM, Mat.Wood)
		part(into, v3(0.4, 0.3, 10), base * cf(s * 8.6, 3, -5.8), TRIM, Mat.Wood)
		for i = 0, 3 do
			part(into, v3(0.24, 2.8, 0.24), base * cf(s * (4 + i * 1.2), 1.5, -10.9), TRIM, Mat.Wood)
		end
		for i = 0, 6 do
			part(into, v3(0.24, 2.8, 0.24), base * cf(s * 8.6, 1.5, -1.6 - i * 1.4), TRIM, Mat.Wood)
		end
		local rail = part(into, v3(4.8, 8, 0.5), base * cf(s * 6, 4, -10.9), TRIM, nil, true)
		rail.Transparency = 1
		local rail2 = part(into, v3(0.5, 8, 11), base * cf(s * 8.6, 4, -5.8), TRIM, nil, true)
		rail2.Transparency = 1
	end
	part(into, v3(20, 0.5, 13), base * cf(0, 9.9, -6) * ang(0.09, 0, 0), ROOF, Mat.WoodPlanks)
	part(into, v3(20.4, 0.7, 0.5), base * cf(0, 9.35, -12.2), TRIM, Mat.Wood)
	-- ------------------------------------------------ the door
	-- the same casing as inside, thicker. Its lining hides the edge of the wall: that edge and the old posts lay in one
	-- plane and flickered
	Wood.casing(into, base * cf(0, 0, -0.55), 2.2, 7.7, FRAME, { deep = 0.55, bold = 2, sill = false })
	for s = -1, 1, 2 do
		part(into, v3(0.2, 7.8 - LOW, 0.4), base * cf(s * 2.26, (7.8 + LOW) / 2, -0.28), FRAME, Mat.Wood)
	end
	local step = part(into, v3(4.6, 0.16, 1.6), base * cf(0, 0.02, -0.5), GOLD, Mat.Wood)
	step.Color = rgb(206, 158, 82)
	local leaf = Instance.new("Model")
	leaf.Name = "FrontDoor"
	local DW, DH = 4.3, 7.6
	local hand = if (o.turn or 1) < 0 then -1 else 1 -- the hinge is on the far side of the way in
	local sill = base * cf(-hand * DW / 2, 0, 0.1)
	-- hung on the inside of the frame, so that it swings clear of it
	local hinge = base * cf(-hand * DW / 2, 0, 0.76)
	local paint = rgb(214, 158, 56)
	local sheet = part(leaf, v3(DW, DH, 0.36), hinge * cf(hand * DW / 2, DH / 2 + 0.06, 0), paint, Mat.Wood)
	leaf.PrimaryPart = sheet
	sheet.PivotOffset = cf(-hand * DW / 2, -DH / 2 - 0.06, 0)
	for s = -1, 1, 2 do
		for _, p in { { -1, 5.3, 3.4 }, { 1, 5.3, 3.4 }, { -1, 1.9, 2.4 }, { 1, 1.9, 2.4 } } do
			part(
				leaf,
				v3(1.55, p[3], 0.06),
				hinge * cf(hand * DW / 2 + p[1], p[2], s * 0.2),
				paint:Lerp(rgb(110, 60, 20), 0.5),
				Mat.Wood
			)
			part(
				leaf,
				v3(1.2, p[3] - 0.35, 0.1),
				hinge * cf(hand * DW / 2 + p[1], p[2], s * 0.22),
				paint:Lerp(WHITE, 0.08),
				Mat.Wood
			)
		end
		local knob =
			part(leaf, Vector3.one * 0.5, hinge * cf(hand * (DW - 0.45), 3.7, s * 0.45), rgb(240, 200, 110), Mat.Metal)
		knob.Shape = Enum.PartType.Ball
	end
	leaf.Parent = into
	local block = part(into, v3(DW + 0.3, 9, 0.5), base * cf(0, 4.5, 0.1), GOLD, nil, true)
	block.Transparency = 1
	block.CastShadow = false
	block.CanQuery = false
	block.Name = "DoorBlock"
	-- ------------------------------------------------ lanterns, one on each side
	local glass: { BasePart }, lights: { Light } = {}, {}
	for s = -1, 1, 2 do
		local at = base * cf(0, if s < 0 then 9.0 else 8.9, s * 1.5)
		if made.lantern then
			Mesh.place(made.lantern, at, into, 0.95)
		end
		local g = part(into, v3(0.72, 0.86, 0.72), at, WARM, Mat.Neon)
		g.CastShadow = false
		table.insert(glass, g)
		part(into, v3(0.1, 0.1, 1.4), at * cf(0, 0.95, -s * 0.7), rgb(56, 52, 74), Mat.Metal)
		local l = Instance.new("PointLight")
		l.Color = WARM
		l.Range = if s < 0 then 22 else 24
		l.Brightness = 1.3
		l.Shadows = s < 0 -- the one outside must not shine through the wall
		l.Parent = g
		table.insert(lights, l)
	end
	-- the light that falls in through the open door: a pool on the floor of the hall
	local sun =
		part(into, v3(0.4, 0.4, 0.4), base * cf(0, 9.4, -5) * CFrame.lookAt(Vector3.zero, v3(0, -0.52, 1)), WARM)
	sun.Transparency = 1
	local pool = Instance.new("SpotLight")
	pool.Color = WARM
	pool.Angle = 58
	pool.Range = 34
	pool.Brightness = 0
	pool.Shadows = true
	pool.Face = Enum.NormalId.Front
	pool.Parent = sun
	-- ------------------------------------------------ garden
	local ground = part(into, v3(240, 2, 130), base * cf(0, LOW - 1, -64.6), rgb(40, 62, 74), Mat.Grass, true)
	ground.CastShadow = false
	for i = 0, 8 do
		local s = part(
			into,
			v3(0.3, 3 - (i % 3) * 0.35, 2.3 - (i % 2) * 0.3),
			base * cf(math.sin(i * 1.25) * 1.5, LOW + 0.02, -15.6 - i * 2.5) * ang(0, i * 0.7, pi / 2),
			rgb(124, 140, 184),
			Mat.Slate
		)
		s.Shape = Enum.PartType.Cylinder
	end
	for i = -13, 13 do
		if math.abs(i) > 1 then
			local tall = 3.6 + ((i * 53) % 5) * 0.16
			local z = -40 + math.abs(i) * 0.1
			part(
				into,
				v3(1.1, tall, 0.3),
				base * cf(i * 2.1, LOW + tall / 2, z) * ang(0, 0, ((i * 31) % 7 - 3) * 0.02),
				TRIM:Lerp(BOARD, 0.25),
				Mat.Wood
			)
		end
	end
	for s = -1, 1, 2 do
		part(into, v3(24, 0.34, 0.24), base * cf(s * 15.6, LOW + 2.5, -39.1), TRIM:Lerp(BOARD, 0.35), Mat.Wood)
		for i = 0, 13 do
			local tall = 3.6 + ((i * 47) % 5) * 0.16
			part(
				into,
				v3(0.3, tall, 1.1),
				base * cf(s * 27.4, LOW + tall / 2, -11 - i * 2.1) * ang(((i * 29) % 7 - 3) * 0.02, 0, 0),
				TRIM:Lerp(BOARD, 0.25),
				Mat.Wood
			)
		end
	end
	local tree = made.tree
	if tree then
		for i, t in
			{
				{ -30, -46, 1.5 },
				{ -19, -52, 1.9 },
				{ -40, -34, 1.7 },
				{ 24, -50, 1.8 },
				{ 36, -40, 1.4 },
				{ 12, -60, 2.1 },
				{ -8, -64, 1.7 },
				{ 42, -22, 1.8 },
				{ -40, -14, 1.4 },
				{ 50, -56, 2.2 },
				{ -52, -58, 2.2 },
				{ -31, -2, 1.1 },
				{ 31, -3, 1.2 },
			}
		do
			Mesh.place(tree, base * cf(t[1], LOW, t[2]) * ang(0, i, 0), into, t[3])
		end
	end
	-- nobody walks off: the garden ends at its fence
	for _, w in
		{ { 0, -40, 60, 1 }, { -27.8, -20, 1, 42 }, { 27.8, -20, 1, 42 }, { -25, -0.6, 8, 1 }, { 25, -0.6, 8, 1 } }
	do
		local p = part(into, v3(w[3], 24, w[4]), base * cf(w[1], 8, w[2]), WHITE, nil, true)
		p.Transparency = 1
		p.CanQuery = false
		p.CastShadow = false
	end
	-- ------------------------------------------------ the fire
	local fireAt = (base * cf(-13.5, LOW, -20)).Position
	for i = 0, 9 do
		local a = i / 10 * 2 * pi
		local s = part(
			into,
			v3(0.95, 0.7, 0.8),
			cf(fireAt + v3(math.cos(a) * 1.8, 0.2, math.sin(a) * 1.8)) * ang(0, -a, 0.2),
			rgb(112, 122, 152),
			Mat.Slate
		)
		s.CastShadow = false
	end
	if made.log then
		for i = 0, 2 do
			Mesh.place(made.log, cf(fireAt + v3(0, 0.55, 0)) * ang(0, i * 1.05, 0.28), into, 0.6)
		end
		for i, a in { 0.62, 1.45, -0.3 } do
			local out = v3(math.cos(a * pi), 0, math.sin(a * pi))
			local _ = i
			Mesh.place(
				made.log,
				CFrame.lookAt(fireAt + out * -5.9 + v3(0, 0.32, 0), fireAt + v3(0, 0.32, 0)),
				into,
				1.15
			)
		end
	end
	local flames = {}
	for i = 1, 5 do
		local f =
			part(into, v3(0.8, 1.8, 0.8), cf(fireAt), if i < 3 then rgb(255, 226, 130) else rgb(255, 160, 60), Mat.Neon)
		local round = Instance.new("SpecialMesh")
		round.MeshType = Enum.MeshType.Sphere
		round.Parent = f
		f.CastShadow = false
		table.insert(flames, f)
	end
	local fire = Instance.new("PointLight")
	fire.Color = rgb(255, 160, 84)
	fire.Range = 36
	fire.Brightness = 2
	fire.Shadows = true
	local hearth = part(into, v3(0.2, 0.2, 0.2), cf(fireAt + v3(0, 2.4, 0)), GOLD)
	hearth.Transparency = 1
	fire.Parent = hearth
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/whiteCircle.png"
	sparks.Color = ColorSequence.new(rgb(255, 220, 130), rgb(255, 120, 50))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(0.13, 0.02)
	sparks.Lifetime = NumberRange.new(1.2, 2.6)
	sparks.Speed = NumberRange.new(2, 5)
	sparks.SpreadAngle = v2(24, 24)
	sparks.Acceleration = v3(0.4, 1, 0)
	sparks.Rate = 9
	sparks.Parent = hearth
	-- ------------------------------------------------ the jar and the paint button, right of the door
	local jarAt = base * cf(5.4, 1.9, -2.6)
	local stool = part(into, v3(0.3, 2.6, 2.6), jarAt * cf(0, -0.15, 0) * ang(0, 0, pi / 2), rgb(140, 92, 62), Mat.Wood)
	stool.Shape = Enum.PartType.Cylinder
	for i = 0, 2 do
		local a = i / 3 * 2 * pi
		part(
			into,
			v3(0.26, 1.8, 0.26),
			jarAt * cf(math.cos(a) * 0.85, -1.1, math.sin(a) * 0.85) * ang(math.sin(a) * 0.12, 0, -math.cos(a) * 0.12),
			rgb(120, 78, 52),
			Mat.Wood
		)
	end
	if made.jar then
		local j = Mesh.place(made.jar, jarAt, into)
		j.Transparency = 0.72
		j.Color = rgb(190, 214, 255)
		j.Reflectance = 0.15
		j.CastShadow = false
	end
	local cork = part(into, v3(0.4, 1.2, 1.2), jarAt * cf(0, 2.2, 0) * ang(0, 0, pi / 2), rgb(196, 150, 100), Mat.Wood)
	cork.Shape = Enum.PartType.Cylinder
	local jarIn = Instance.new("Folder")
	jarIn.Name = "Buttons"
	jarIn.Parent = into
	local buttonAt = base * cf(3.55, 4.1, -0.72) * ang(-pi / 2, 0, 0)
	local knob = Things.put("button", into, buttonAt, 1.25, GOLD)
	local self: Front = setmetatable({
		folder = into,
		origin = origin,
		x = doorX,
		open = false,
		angle = 0,
		shake = 0,
		leaf = leaf,
		hinge = hinge,
		sill = sill,
		hand = hand,
		block = block,
		glass = glass,
		lamps = lights,
		pool = pool,
		red = 0,
		shine = false,
		low = 0,
		people = {},
		flames = flames,
		fire = fire,
		jarIn = jarIn,
		jarAt = jarAt,
		cork = cork,
		fireAt = fireAt,
		buttonAt = buttonAt,
		lampAt = glass[1].Position,
		knob = knob,
	}, Front) :: any
	into.Parent = parent
	self:seats(o.saved or {})
	self:fill(o.jar or 0)
	self:coat(o.coat or "pine")
	self:door(true)
	self.angle = WIDE
	self:step(0, 0, nil)
	return self
end

function Front.seats(self: Front, list: { Person.Who })
	for _, p in self.people do
		p:destroy()
	end
	self.people = {}
	for i, who in list do
		self.people[i] = Person.new(self.folder, seat(self, i), who)
	end
end

function Front.arrive(self: Front, who: Person.Who, done: (() -> ())?, from: Vector3?)
	local goal = seat(self, #self.people + 1)
	local step = self.origin + v3(self.x, 0, -2)
	local land = self.origin + v3(self.x - 1.2, 0, -11.35)
	local fire = goal.Position * v3(1, 0, 1) + v3(0, self.fireAt.Y, 0)
	local way: { Vector3 } = if from
		then { land, step + v3(0, LOW, -14.5), fire }
		else { step, step + v3(0, 0, -9.5), step + v3(-1, LOW, -14), fire }
	local p = Person.new(self.folder, cf(step), who)
	p:stand()
	table.insert(self.people, p)
	task.spawn(function()
		if from then
			-- off your back, over your shoulder, and there they are
			local h0 = os.clock()
			local start = from + v3(-1.5, -2.4, 0.9)
			while self.folder.Parent do
				local t = os.clock() - h0
				if t > 1.3 then
					break
				end
				local k = math.min(1, t / 0.42)
				local at = start:Lerp(land, k) + v3(0, math.sin(k * pi) * 1.5, 0)
				if t > 0.42 then
					-- so glad that both feet leave the ground
					at += v3(0, math.abs(math.sin((t - 0.42) * 8.2)) * 0.7, 0)
				end
				local to = v3(from.X, at.Y, from.Z) - at
				p:place(CFrame.lookAt(at, at + (if to.Magnitude > 0.5 then to else v3(0, 0, 1))))
				p.wave = math.min(1, math.max(0, t - 0.25) * 5)
				RunService.Heartbeat:Wait()
			end
		end
		local total = 0
		for i = 1, #way - 1 do
			total += (way[i + 1] - way[i]).Magnitude
		end
		local t0 = os.clock()
		while self.folder.Parent do
			local s = (os.clock() - t0) / 2.5 * total
			if s >= total then
				break
			end
			for i = 1, #way - 1 do
				local d = way[i + 1] - way[i]
				if s <= d.Magnitude then
					local at = way[i] + d * (s / d.Magnitude) + v3(0, math.abs(math.sin(s * 1.5)) * 0.35, 0)
					p:place(CFrame.lookAt(at, at + v3(d.X, 0, d.Z)))
					break
				end
				s -= d.Magnitude
			end
			RunService.Heartbeat:Wait()
		end
		if self.folder.Parent then
			p:place(goal)
			p:sit()
		end
		if done then
			done()
		end
	end)
end

function Front.fill(self: Front, count: number)
	self.jarIn:ClearAllChildren()
	local rng = Random.new(5)
	-- the same few colours the dolls can have, most of them gold
	for i = 1, math.clamp(count, 0, 60) do
		local layer = (i - 1) // 6
		local a = i * 2.4
		local r = if i % 6 == 0 then 0.08 else 0.44
		local p = Things.put(
			"button",
			self.jarIn,
			self.jarAt
				* cf(math.cos(a) * r, 0.16 + layer * 0.155, math.sin(a) * r)
				* ang(rng:NextNumber(-0.3, 0.3), a, rng:NextNumber(-0.3, 0.3)),
			0.58,
			GOLD:Lerp(Color3.new(), 0.42 + (i % 3) * 0.05)
		)
		p.CastShadow = false
	end
end

function Front.lid(self: Front, k: number)
	self.cork.CFrame = self.jarAt * cf(k * 1.7, 2.2 + math.sin(k * pi / 2) * 0.9, 0) * ang(0, 0, pi / 2 - k * 0.9)
end
function Front.jar(): MeshPart?
	return made.jar
end

function Front.coat(self: Front, name: string)
	local c = Doll.paints[name] or Doll.paints.pine
	self.knob.Color = c.wood
end

function Front.door(self: Front, open: boolean)
	self.open = open
end
function Front.warn(self: Front, k: number)
	self.red = math.clamp(k, 0, 1)
end
function Front.gold(self: Front, on: boolean)
	self.shine = on
end
function Front.knock(self: Front)
	self.shake = 0.6
end

function Front.step(self: Front, now: number, dt: number, me: Vector3?)
	local goal = if self.open then WIDE else 0
	local inWay = false
	if me then
		local p = self.sill:PointToObjectSpace(me)
		-- on the doorstep itself. Nearer than anybody can get to the shut door, so leaning on it never opens it.
		-- The server lets exactly these people finish their step (Group.follow), nobody else
		inWay = math.abs(p.Z) < 0.9 and math.abs(p.X - self.hand * 2.15) < 2.9 and math.abs(p.Y) < 10
		-- shutting waits until nobody stands there
		if goal < self.angle and inWay and not self.block.CanCollide then
			goal = self.angle
		end
	end
	local left = goal - self.angle
	local by = WIDE / 0.4 * dt
	self.angle = if math.abs(left) <= by then goal else self.angle + math.sign(left) * by
	self.shake = math.max(0, self.shake - dt)
	local rattle = if self.shake > 0
		then math.sin(self.shake * 70) * 0.012 * (if self.shake % 0.3 > 0.14 then 1 else 0)
		else 0
	self.leaf:PivotTo(self.hinge * ang(0, self.hand * (-self.angle - rattle), 0))
	local shut = not self.open and (self.block.CanCollide or not inWay)
	if self.block.CanCollide ~= shut then
		self.block.CanCollide = shut
	end
	local pulse = if self.red > 0.02 then 0.75 + 0.25 * math.sin(now * 14) else 1
	local color = WARM:Lerp(RED, math.min(1, self.red * 1.6))
	for i, g in self.glass do
		g.Color = color:Lerp(Color3.new(), 0.25 * (1 - pulse))
		self.lamps[i].Color = color
		self.lamps[i].Brightness = (0.85 + self.red * 1.1 + (if self.shine then 0.25 else 0)) * pulse
	end
	local wide = self.angle / WIDE
	self.pool.Brightness = wide * (if self.shine then 2.1 else 1.3) * (1 - 0.7 * self.low)
	-- fire
	local f = math.noise(now * 3.1, 2) * 0.5
	self.fire.Brightness = 2 + f
	for i, p in self.flames do
		local a = i * 1.3
		local h = 1.5 + math.noise(now * 2.6, i * 3) * 1.1 + (if i < 3 then 0.9 else 0)
		p.Size = v3(0.95 - i * 0.08, h, 0.95 - i * 0.08)
		p.CFrame = cf(self.fireAt + v3(math.cos(a) * 0.4, 0.7 + h * 0.42, math.sin(a) * 0.4))
			* ang(math.noise(now * 2, i) * 0.4, 0, math.noise(i, now * 2) * 0.4)
	end
	if me and me.Z < self.origin.Z + 6 then
		for _, p in self.people do
			p:step(now, me)
		end
	end
end

function Front.destroy(self: Front)
	self.folder:Destroy()
end

return Front
