--!strict
-- Turns a copy of a player into a jointed wooden doll: a turned body with ball joints, carved hands and shoes, an
-- egg of a head with its eyes painted shut. Your own shirt and trousers are painted round the wood, and your own
-- hair sits on top. The rig underneath stays the player's, so a doll is exactly as tall as the person it copies.
--   Doll.load()                    carve everything once (yields); Doll.loaded says when it is there
--   Doll.dress(model): boolean     model: a copy of an R15 character with Motor6Ds named after its joints
--   Doll.paint(model, name)        "pine", "china", "gold", "moss", "lacquer"; again later to change it
--   Doll.eyes(model, open)         black glass eyes over the shut lids, or the lids again
--   Doll.turn(model, t)            turns the brass key in the back; t = seconds
--   Doll.burst(model, into, push, floor): Model   the doll falls apart into its own pieces (they clean up after
--                                  themselves). They glow red through the walls for the first second
--   Doll.glow(model, seconds, edge?)   red through every wall; edge = only its outline
--   Doll.hand(color): MeshPart?    one loose wooden hand, for gifts and for the hand that holds the trap
local Mesh = require(script.Parent.Kit.Mesh)

local Doll = {}
Doll.loaded = false
Doll.made = {} :: { [string]: MeshPart }

local v2, v3, cf = Vector2.new, Vector3.new, CFrame.new
-- The wood is carved in greys and coloured by the part, so that one carving takes every paint.
local WOOD = Color3.fromRGB(214, 164, 110)
local PINE = Color3.new(1, 1, 1)
local STAIN = Color3.fromRGB(142, 122, 106) -- grooves, balls, the ends of every limb
local INK = Color3.fromRGB(38, 34, 48)
local BRASS = Color3.fromRGB(226, 172, 70)

export type Coat = { wood: Color3, ball: Color3, material: Enum.Material, shine: number }
Doll.paints = {
	pine = { wood = WOOD, ball = Color3.fromRGB(160, 111, 70), material = Enum.Material.Wood, shine = 0 },
	china = {
		wood = Color3.fromRGB(212, 222, 238),
		ball = Color3.fromRGB(52, 92, 186),
		material = Enum.Material.SmoothPlastic,
		shine = 0.06,
	},
	gold = {
		wood = Color3.fromRGB(226, 176, 78),
		ball = Color3.fromRGB(150, 98, 34),
		material = Enum.Material.Metal,
		shine = 0.12,
	},
	moss = {
		wood = Color3.fromRGB(126, 158, 84),
		ball = Color3.fromRGB(84, 62, 44),
		material = Enum.Material.Grass,
		shine = 0,
	},
	lacquer = {
		wood = Color3.fromRGB(46, 42, 54),
		ball = Color3.fromRGB(214, 164, 72),
		material = Enum.Material.SmoothPlastic,
		shine = 0.16,
	},
} :: { [string]: Coat }
local SHOE = Color3.fromRGB(46, 34, 32)

-- One slice through a limb, top to bottom. round 2 is a circle, 3 and more goes towards a rounded box.
type Slice = { y: number, w: number, d: number, round: number?, x: number?, z: number?, c: Color3? }

local function around(s: Slice, a: number): Vector3
	local e = 2 / (s.round or 2)
	local x, z = math.cos(a), math.sin(a)
	return v3(
		(s.x or 0) + math.sign(x) * math.abs(x) ^ e * s.w / 2,
		s.y,
		(s.z or 0) + math.sign(z) * math.abs(z) ^ e * s.d / 2
	)
end

-- A closed skin through the slices.
local function turned(b: Mesh.Builder, slices: { Slice }, sides: number, color: Color3)
	local rows = {}
	for r, s in slices do
		local row = {}
		for i = 0, sides - 1 do
			row[i] = b:vert(around(s, math.pi / 2 - i / sides * 2 * math.pi), s.c or color)
		end
		rows[r] = row
	end
	for r = 1, #rows - 1 do
		for i = 0, sides - 1 do
			local j = (i + 1) % sides
			b:quad(rows[r][i], rows[r + 1][i], rows[r + 1][j], rows[r][j])
		end
	end
	local first, last = slices[1], slices[#slices]
	local top = b:vert(v3(first.x or 0, first.y, first.z or 0), first.c or color)
	local foot = b:vert(v3(last.x or 0, last.y, last.z or 0), last.c or color)
	for i = 0, sides - 1 do
		local j = (i + 1) % sides
		b:tri(top, rows[1][i], rows[1][j])
		b:tri(foot, rows[#rows][j], rows[#rows][i])
	end
end

-- Roblox's own pattern for shirts and trousers, 585 by 559: left edge and width of the four sides, going round
-- from behind over the right hand side, the front and the left hand side.
local PATTERN = {
	body = { top = 74, sides = { { 427, 128 }, { 165, 64 }, { 231, 128 }, { 361, 64 } } },
	right = { top = 355, sides = { { 85, 64 }, { 151, 64 }, { 217, 64 }, { 19, 64 } } },
	left = { top = 355, sides = { { 440, 64 }, { 506, 64 }, { 308, 64 }, { 374, 64 } } },
}

-- The coat of paint: the same slices, a hair further out, cut into four sides that each know their part of the
-- pattern. from, to: how far down the pattern this piece reaches, 0 at the shoulder and 1 at the hem.
local function coat(slices: { Slice }, pattern: any, from: number, to: number): MeshPart?
	local b = Mesh.new()
	local y0, y1 = slices[1].y, slices[#slices].y
	for side = 0, 3 do
		local place = pattern.sides[side + 1]
		local rows = {}
		for r, s in slices do
			local wide: Slice = { y = s.y, w = s.w + 0.022, d = s.d + 0.022, round = s.round, x = s.x, z = s.z }
			local row = {}
			for i = 0, 6 do
				local off = math.rad(-45 + i * 15)
				local a = math.pi / 2 - side * math.pi / 2 - off
				local id = b:vert(around(wide, a), Color3.new(1, 1, 1))
				-- straight on from each side, the way the picture is drawn
				local across = 0.5 + 0.5 * math.tan(off)
				local down = from + (to - from) * (s.y - y0) / (y1 - y0)
				b.u[id] = v2((place[1] + 1 + across * (place[2] - 2)) / 585, (pattern.top + 1 + down * 126) / 559)
				row[i] = id
			end
			rows[r] = row
		end
		for r = 1, #rows - 1 do
			for i = 0, 5 do
				b:quad(rows[r][i], rows[r + 1][i], rows[r + 1][i + 1], rows[r][i + 1])
			end
		end
	end
	return b:build({ smooth = 60, name = "Paint" })
end

-- Limbs hang from their upper joint (y 0) to the lower one (y -1); the length is stretched to fit the player.
local function limb(list: { { number } }): { Slice }
	local out: { Slice } = {}
	for _, p in list do
		table.insert(out, { y = p[1], w = p[2] * 2, d = p[2] * 2, z = p[3], c = if p[4] == 1 then STAIN else nil })
	end
	return out
end
-- height, radius, how far it bulges backwards, stained
local UPPER_ARM = limb({
	{ -0.14, 0.109, 0, 1 },
	{ -0.17, 0.168, 0, 1 },
	{ -0.24, 0.181 },
	{ -0.42, 0.185 },
	{ -0.6, 0.164 },
	{ -0.72, 0.143 },
	{ -0.735, 0.126, 0, 1 },
	{ -0.755, 0.126, 0, 1 },
	{ -0.77, 0.143 },
	{ -0.83, 0.144 },
	{ -0.86, 0.109, 0, 1 },
})
local LOWER_ARM = limb({
	{ -0.14, 0.103, 0, 1 },
	{ -0.165, 0.142, 0, 1 },
	{ -0.24, 0.155 },
	{ -0.4, 0.153 },
	{ -0.6, 0.127 },
	{ -0.78, 0.103 },
	{ -0.79, 0.089, 0, 1 },
	{ -0.81, 0.089, 0, 1 },
	{ -0.825, 0.105 },
	{ -0.88, 0.107 },
	{ -0.905, 0.077, 0, 1 },
})
local UPPER_LEG = limb({
	{ -0.13, 0.176, 0, 1 },
	{ -0.16, 0.251, 0, 1 },
	{ -0.25, 0.264 },
	{ -0.42, 0.255 },
	{ -0.62, 0.216 },
	{ -0.75, 0.189 },
	{ -0.765, 0.169, 0, 1 },
	{ -0.785, 0.169, 0, 1 },
	{ -0.8, 0.19 },
	{ -0.85, 0.192 },
	{ -0.875, 0.141, 0, 1 },
})
local LOWER_LEG = limb({
	{ -0.12, 0.141, 0, 1 },
	{ -0.145, 0.187, 0, 1 },
	{ -0.22, 0.204, 0.02 },
	{ -0.34, 0.211, 0.035 },
	{ -0.5, 0.187, 0.03 },
	{ -0.68, 0.145, 0.01 },
	{ -0.8, 0.125 },
	{ -0.812, 0.107, 0, 1 },
	{ -0.83, 0.107, 0, 1 },
	{ -0.845, 0.128 },
	{ -0.89, 0.13 },
	{ -0.91, 0.097, 0, 1 },
})
-- Measured from the middle of the player's upper body, 1.6 tall.
local CHEST: { Slice } = {
	{ y = 0.8, w = 0.372, d = 0.38, c = STAIN },
	{ y = 0.785, w = 0.521, d = 0.48, round = 2.1 },
	{ y = 0.72, w = 0.911, d = 0.6, round = 2.3 },
	{ y = 0.6, w = 1.228, d = 0.72, round = 2.6, z = 0.01 },
	{ y = 0.42, w = 1.321, d = 0.82, round = 2.7 },
	{ y = 0.16, w = 1.302, d = 0.88, round = 2.7, z = -0.02 },
	{ y = -0.12, w = 1.181, d = 0.82, round = 2.6, z = -0.02 },
	{ y = -0.36, w = 1.023, d = 0.74, round = 2.4 },
	{ y = -0.5, w = 0.958, d = 0.72, round = 2.3 },
	{ y = -0.54, w = 0.874, d = 0.66, round = 2.2, c = STAIN },
	{ y = -0.6, w = 0.558, d = 0.5, c = STAIN },
}
-- Measured from the joint at the waist.
local HIPS: { Slice } = {
	{ y = 0, w = 0.577, d = 0.5, c = STAIN },
	{ y = -0.05, w = 0.911, d = 0.68, round = 2.2, c = STAIN },
	{ y = -0.09, w = 1.004, d = 0.74, round = 2.3 },
	{ y = -0.24, w = 1.135, d = 0.84, round = 2.5 },
	{ y = -0.4, w = 1.153, d = 0.84, round = 2.6 },
	{ y = -0.52, w = 1.023, d = 0.74, round = 2.5 },
	{ y = -0.6, w = 0.67, d = 0.52, round = 2.3, c = STAIN },
}

local function slices(from: { Slice }, first: number, last: number): { Slice }
	return table.move(from, first, last, 1, {})
end

local function head(): MeshPart?
	local b = Mesh.new()
	-- an egg: full at the crown, narrow at the chin
	local function egg(y: number): number
		return if y < 0 then 1 - 0.2 * (y / 0.66) ^ 2 else 1
	end
	b:blob(v3(1.14, 1.32, 1.12), 3, CFrame.identity, PINE, function(dir)
		local k = egg(dir.Y * 0.66)
		return 1 / math.sqrt((dir.X ^ 2 + dir.Z ^ 2) / k ^ 2 + dir.Y ^ 2)
	end)
	local function on(x: number, y: number, out: number?): Vector3
		local k = 0.985
		if y < 0 then
			k = math.min(k, 1 - 0.2 * (y / 0.66) ^ 2)
		end
		local z = math.sqrt(math.max(0.02, 1 - (x / (0.57 * k)) ^ 2 - (y / 0.66) ^ 2))
		return v3(x, y, -0.56 * k * z) * (out or 1.012)
	end
	local function stroke(
		from: number,
		to: number,
		steps: number,
		f: (number) -> (number, number),
		r: number,
		c: Color3
	)
		local line = {}
		for k = 0, steps do
			local x, y = f(from + (to - from) * k / steps)
			table.insert(line, on(x, y))
		end
		b:tube(line, r, 5, c)
	end
	for side = -1, 1, 2 do
		local ex, ey = side * 0.225, if side == 1 then 0.01 else -0.03
		local function lid(d: number): number
			return ey - 0.06 * (1 - (d / 0.125) ^ 2)
		end
		stroke(-0.125, 0.125, 9, function(d)
			return ex + d, lid(d)
		end, 0.015, INK)
		for k = -2, 2 do
			local d = k * 0.046
			b:tube({ on(ex + d, lid(d)), on(ex + d * 1.35, lid(d) - 0.075, 1.02) }, 0.009, 4, INK)
		end
		stroke(-0.11, 0.11, 6, function(d)
			return ex + d, ey + 0.19 + (if side == 1 then 0.035 else 0) - 1.9 * d * d
		end, 0.009, INK)
		local cheek = on(side * 0.27, -0.24, 0.99)
		b:blob(v3(0.2, 0.18, 0.05), 2, CFrame.lookAt(cheek, cheek * 2), Color3.fromRGB(228, 138, 160))
	end
	-- a peg for a nose
	local nose = on(0, -0.13, 0.96)
	b:lathe(
		{ v2(0.052, 0), v2(0.05, 0.12), v2(0.036, 0.165), v2(0.0005, 0.175) },
		10,
		CFrame.lookAt(nose, nose + v3(0, -0.12, -1)) * CFrame.Angles(-math.pi / 2, 0, 0),
		PINE:Lerp(STAIN, 0.35)
	)
	-- the wood has split from the crown down past one eye
	stroke(0.6, -0.12, 14, function(y)
		return -0.09 - 0.05 * math.sin(y * 11) - (0.6 - y) * 0.05, y
	end, 0.007, Color3.fromRGB(100, 87, 92))
	b:shade({ low = 0.8, high = 1.05, grain = 0.04, under = 0.3 })
	return b:build({ smooth = 50, material = Enum.Material.Wood, name = "WoodenHead", uv = 3 })
end

-- The eyes nobody sees until it notices you: two black glass beads that stand out over the shut lids, each in a dark
-- ring of wood, with a hard point of light on them. what: "glass", "ring", "glint"
local function eyes(what: string): MeshPart?
	local b = Mesh.new()
	for side = -1, 1, 2 do
		local x, y = side * 0.222, if side == 1 then -0.015 else -0.05
		local z = -0.56 * math.sqrt(1 - (x / 0.57) ^ 2 - (y / 0.66) ^ 2)
		local at = CFrame.lookAt(v3(x, y, z * 0.985), v3(x * 1.25, y * 1.1, z * 2))
		if what == "glass" then
			b:blob(v3(0.28, 0.3, 0.2), 3, at, Color3.fromRGB(4, 3, 7))
		elseif what == "ring" then
			local ring = {}
			for i = 0, 24 do
				local a = i / 24 * 2 * math.pi
				table.insert(ring, at * v3(math.cos(a) * 0.155, math.sin(a) * 0.165, -0.012))
			end
			b:tube(ring, 0.03, 6, Color3.fromRGB(44, 26, 22))
		else
			-- one hard point, on the same side in both
			b:blob(v3(0.032, 0.036, 0.02), 2, at * cf(-0.036, 0.05, -0.091), PINE)
		end
	end
	return b:build({
		smooth = 60,
		-- the glass is Neon in black: no lamp ever makes it grey
		material = if what == "ring" then Enum.Material.Wood else Enum.Material.Neon,
		name = "Eye",
	})
end

-- Hangs from the wrist: a flat palm, four stiff fingers a little bent, a thumb towards the front.
local function hand(): MeshPart?
	local b = Mesh.new()
	turned(b, {
		{ y = -0.07, w = 0.12, d = 0.14, c = STAIN },
		{ y = -0.1, w = 0.17, d = 0.2, c = STAIN },
		{ y = -0.16, w = 0.17, d = 0.28, round = 2.6 },
		{ y = -0.27, w = 0.165, d = 0.35, round = 3 },
		{ y = -0.35, w = 0.14, d = 0.34, round = 3 },
		{ y = -0.38, w = 0.1, d = 0.3, round = 3 },
	}, 16, PINE)
	for i = 0, 3 do
		local z = -0.124 + i * 0.083
		local long = if i == 0 then 0.21 elseif i == 3 then 0.16 else 0.235
		b:tube(
			Mesh.curve({
				v3(0, -0.33, z),
				v3(0.005, -0.36 - long * 0.5, z * 1.08),
				v3(-0.035, -0.36 - long, z * 1.1),
			}, 3),
			function(t)
				return 0.039 - 0.012 * t
			end,
			7,
			PINE
		)
	end
	b:tube(Mesh.curve({ v3(0, -0.17, -0.1), v3(-0.02, -0.25, -0.2), v3(-0.03, -0.36, -0.235) }, 3), function(t)
		return 0.046 - 0.013 * t
	end, 7, PINE)
	b:shade({ low = 0.84, high = 1.02, grain = 0.05, under = 0.25 })
	return b:build({ smooth = 50, material = Enum.Material.Wood, name = "WoodenHand", uv = 2 })
end

-- Hangs from the ankle: a round-toed shoe, painted on. The sole is at -1.
local function shoe(): MeshPart?
	local b = Mesh.new()
	turned(b, {
		{ y = -0.28, w = 0.2, d = 0.22, z = 0.04 },
		{ y = -0.34, w = 0.3, d = 0.34, z = 0.02 },
		{ y = -0.5, w = 0.35, d = 0.5, z = -0.06, round = 2.2 },
		{ y = -0.68, w = 0.4, d = 0.74, z = -0.16, round = 2.3 },
		{ y = -0.84, w = 0.43, d = 0.86, z = -0.2, round = 2.4 },
		{ y = -0.86, w = 0.45, d = 0.89, z = -0.2, round = 2.4, c = STAIN },
		{ y = -0.985, w = 0.45, d = 0.89, z = -0.2, round = 2.4, c = STAIN },
		{ y = -1, w = 0.42, d = 0.86, z = -0.2, round = 2.4, c = STAIN },
	}, 20, SHOE)
	b:shade({ low = 0.85, high = 1.15, grain = 0.06, under = 0.2 })
	return b:build({ smooth = 40, material = Enum.Material.Wood, name = "WoodenShoe", uv = 2 })
end

-- The wind-up key, as big as its back. Turns about its own z, which points out of the back.
local function key(): MeshPart?
	local b = Mesh.new()
	local along = CFrame.Angles(math.pi / 2, 0, 0)
	b:lathe({
		v2(0.17, -0.12),
		v2(0.17, 0),
		v2(0.09, 0.06),
		v2(0.075, 0.42),
		v2(0.13, 0.46),
		v2(0.13, 0.56),
		v2(0.0005, 0.6),
	}, 14, along, BRASS)
	for side = -1, 1, 2 do
		local ring = {}
		for i = 0, 22 do
			local a = i / 22 * 2 * math.pi
			table.insert(ring, v3(side * 0.5 + math.cos(a) * 0.4, math.sin(a) * 0.33, 0.52))
		end
		b:tube(ring, 0.105, 8, BRASS)
	end
	b:shade({ low = 0.86, high = 1.1, grain = 0.03, under = 0.25 })
	return b:build({ smooth = 60, material = Enum.Material.Metal, reflectance = 0.12, name = "Key" })
end

local made: { [string]: MeshPart } = {}
function Doll.load()
	local function wood(name: string, list: { Slice }): () -> MeshPart?
		return function()
			local b = Mesh.new()
			turned(b, list, 24, PINE)
			b:shade({ low = 0.86, high = 1.04, grain = 0.05, under = 0.3 })
			return b:build({ smooth = 42, material = Enum.Material.Wood, name = name, uv = 2.2 })
		end
	end
	local jobs: { [string]: () -> MeshPart? } = {
		head = head,
		hand = hand,
		shoe = shoe,
		key = key,
		eyeGlass = function()
			return eyes("glass")
		end,
		eyeRing = function()
			return eyes("ring")
		end,
		eyeGlint = function()
			return eyes("glint")
		end,
		chest = wood("Chest", CHEST),
		hips = wood("Hips", HIPS),
		upperArm = wood("UpperArm", UPPER_ARM),
		lowerArm = wood("LowerArm", LOWER_ARM),
		upperLeg = wood("UpperLeg", UPPER_LEG),
		lowerLeg = wood("LowerLeg", LOWER_LEG),
		chestPaint = function()
			return coat(slices(CHEST, 2, 9), PATTERN.body, 0, 0.8)
		end,
		hipsPaint = function()
			return coat(slices(HIPS, 3, 6), PATTERN.body, 0.8, 1)
		end,
	}
	for _, side in { "left", "right" } do
		local p = (PATTERN :: any)[side]
		jobs["upperArmPaint" .. side] = function()
			return coat(slices(UPPER_ARM, 3, 10), p, 0, 0.5)
		end
		jobs["lowerArmPaint" .. side] = function()
			return coat(slices(LOWER_ARM, 3, 10), p, 0.5, 0.88)
		end
		jobs["upperLegPaint" .. side] = function()
			return coat(slices(UPPER_LEG, 3, 10), p, 0, 0.5)
		end
		jobs["lowerLegPaint" .. side] = function()
			return coat(slices(LOWER_LEG, 3, 11), p, 0.5, 0.9)
		end
	end
	made = Mesh.all(jobs)
	Doll.made = made
	Doll.loaded = true
end

-- A piece hung on a hidden part of the player's own rig.
local function hang(template: MeshPart?, on: BasePart, at: CFrame, size: Vector3): MeshPart?
	if not template then
		return nil
	end
	local p = template:Clone()
	p.Size = template.Size * size
	p.Anchored = false
	p.Massless = true
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = on, p
	w.C0 = at * cf((template:GetAttribute("Offset") :: Vector3) * size)
	w.Parent = p
	p.Parent = on
	return p
end

local function ball(on: BasePart, at: Vector3, across: number)
	local p = Instance.new("Part")
	p.Name = "Joint"
	p:SetAttribute("Ball", true)
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * across
	p.Color = Doll.paints.pine.ball
	p.Material = Enum.Material.Wood
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Massless = true
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = on, p
	w.C0 = cf(at)
	w.Parent = p
	p.Parent = on
end

local WOODEN = {
	Chest = true,
	Hips = true,
	UpperArm = true,
	LowerArm = true,
	UpperLeg = true,
	LowerLeg = true,
	WoodenHead = true,
	WoodenHand = true,
}

-- model: a copy of an R15 character with Motor6Ds named after its joints.
function Doll.dress(model: Model): boolean
	local function get(name: string): BasePart?
		local p = model:FindFirstChild(name)
		return if p and p:IsA("BasePart") then p else nil
	end
	local chest, hips, own = get("UpperTorso"), get("LowerTorso"), get("Head")
	if not Doll.loaded or not made.chest or not chest or not hips or not own then
		return false
	end
	local shirt = model:FindFirstChildOfClass("Shirt")
	local pants = model:FindFirstChildOfClass("Pants")
	local colors = model:FindFirstChildOfClass("BodyColors")
	local art: { [string]: string } = {
		top = if shirt then shirt.ShirtTemplate else "",
		legs = if pants then pants.PantsTemplate else "",
	}
	local function joint(name: string): Motor6D?
		local j = model:FindFirstChild(name, true)
		return if j and j:IsA("Motor6D") then j else nil
	end
	local waist, neck = joint("Waist"), joint("Neck")
	if not waist or not neck then
		return false
	end
	-- 1.6 studs from waist to neck in an ordinary player
	local k = (neck.C0.Y - waist.C1.Y) / 1.6
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			p.Transparency = 1
			for _, d in p:GetChildren() do
				if d:IsA("Decal") or d:IsA("SurfaceAppearance") or d:IsA("FaceControls") or d:IsA("SpecialMesh") then
					d:Destroy()
				end
			end
		elseif p:IsA("Shirt") or p:IsA("Pants") or p:IsA("ShirtGraphic") then
			p:Destroy()
		end
	end

	-- a picture has holes where skin would show; there the wood below shows
	local function paint(template: MeshPart?, on: BasePart, at: CFrame, size: Vector3, picture: string, plain: Color3?)
		if picture == "" and not plain then
			return
		end
		local c = hang(template, on, at, size)
		if not c then
			return
		end
		c.CastShadow = false
		if picture ~= "" then
			c.TextureID = picture
			c.Color = Color3.fromRGB(236, 226, 212) -- old varnish
			c.Transparency = 0.02 -- a little above zero makes Roblox respect the holes
		else
			c.Color = (plain :: Color3):Lerp(WOOD, 0.2)
		end
	end
	-- A jacket or skirt that is a real thing (layered clothing) keeps the shape of your own body: under it the wood is as
	-- slim as you are, and the shirt nobody sees on you is not painted on
	local over = { top = false, legs = false }
	for _, a in model:GetChildren() do
		if a:IsA("Accessory") and a:FindFirstChildWhichIsA("WrapLayer", true) then
			local kind = a.AccessoryType
			if
				kind == Enum.AccessoryType.Shirt
				or kind == Enum.AccessoryType.TShirt
				or kind == Enum.AccessoryType.Jacket
				or kind == Enum.AccessoryType.Sweater
			then
				over.top = true
			elseif
				kind == Enum.AccessoryType.Pants
				or kind == Enum.AccessoryType.Shorts
				or kind == Enum.AccessoryType.DressSkirt
			then
				over.legs = true
			end
		end
	end
	local function slim(body: BasePart, template: MeshPart, on: boolean): Vector3
		local full = Vector3.one * k
		if not on then
			return full
		end
		return v3(
			math.min(k, body.Size.X * 0.76 / template.Size.X),
			k,
			math.min(k, body.Size.Z * 0.7 / template.Size.Z)
		)
	end
	local tops = if colors then colors.TorsoColor3 else nil
	local legs = if colors then colors.LeftLegColor3 else nil

	local one = Vector3.one * k
	local at = cf(0, waist.C1.Y + 0.65 * k, waist.C1.Z)
	local trunk = slim(chest, made.chest, over.top)
	hang(made.chest, chest, at, trunk)
	if not over.top then
		paint(made.chestPaint, chest, at, one, art.top, tops)
	end
	local low = cf(waist.C0.Position)
	ball(hips, low * v3(0, 0.1 * k, 0), 0.58 * k)
	local seat = slim(hips, made.hips, over.top or over.legs)
	hang(made.hips, hips, low, seat)
	paint(made.hipsPaint, hips, low, seat, art.legs, legs)
	if art.top ~= "" and not over.top then
		paint(made.hipsPaint, hips, low, one * 1.012, art.top, nil)
	end

	-- straight limbs, whatever shape yours have, and closer to the body
	for _, side in { "Left", "Right" } do
		local out = if side == "Left" then -1 else 1
		local shoulder, hip = joint(side .. "Shoulder"), joint(side .. "Hip")
		if shoulder then
			shoulder.C0 = cf(out * 0.76 * k, shoulder.C0.Y, shoulder.C0.Z)
		end
		if hip then
			hip.C0 = cf(out * 0.3 * k, hip.C0.Y, hip.C0.Z)
		end
		local function piece(
			name: string,
			upper: string,
			lower: string,
			what: string,
			across: number,
			picture: string,
			plain: Color3?
		)
			local p, j, below = get(side .. name), joint(side .. upper), joint(side .. lower)
			if not p or not j or not below then
				return
			end
			local long = j.C1.Y - below.C0.Y
			j.C1, below.C0 = cf(0, long / 2, 0), cf(0, -long / 2, 0)
			local size = v3(k, long, k)
			hang(made[what], p, j.C1, size)
			paint(made[what .. "Paint" .. side:lower()], p, j.C1, size, picture, plain)
			ball(p, j.C1.Position, across * k)
		end
		piece("UpperArm", "Shoulder", "Elbow", "upperArm", 0.4, art.top, tops)
		piece("LowerArm", "Elbow", "Wrist", "lowerArm", 0.29, art.top, nil)
		piece("UpperLeg", "Hip", "Knee", "upperLeg", 0.5, art.legs, legs)
		piece("LowerLeg", "Knee", "Ankle", "lowerLeg", 0.38, art.legs, legs)
		local palm, wrist = get(side .. "Hand"), joint(side .. "Wrist")
		if palm and wrist then
			-- the hidden hand can sit anywhere: only the joint counts, and that is straight below the arm
			wrist.C1 = CFrame.identity
			hang(made.hand, palm, cf(0, 0.045 * k, 0) * CFrame.Angles(0, -out * 0.25, 0), one * 0.92)
			ball(palm, v3(0, 0.02 * k, 0), 0.25 * k)
		end
		local foot, ankle = get(side .. "Foot"), joint(side .. "Ankle")
		if foot and ankle then
			ankle.C1 = cf(0, ankle.C1.Y, ankle.C1.Z)
			ball(foot, ankle.C1.Position, 0.24 * k)
			hang(made.shoe, foot, ankle.C1, v3(k, ankle.C1.Y + foot.Size.Y / 2, k))
		end
	end

	local s = own.Size.Y / 1.2
	hang(made.head, own, CFrame.identity, Vector3.one * s)
	for _, name in { "eyeGlass", "eyeRing", "eyeGlint" } do
		local e = hang(made[name], own, CFrame.identity, Vector3.one * s)
		if e then
			e:SetAttribute("Eye", true)
			e.CastShadow = false
			e.Transparency = 1
		end
	end
	ball(own, neck.C1.Position + v3(0, 0.02 * s, 0), 0.4 * s)
	local back = hang(made.key, chest, at * cf(0, 0.12 * k, 0.42 * k), one)
	if back then
		back.Name = "WindUpKey"
	end
	local glow = Instance.new("PointLight")
	glow.Name = "Glow"
	glow.Color = Color3.fromRGB(255, 122, 77)
	glow.Range = 9
	glow.Brightness = 0.6
	glow.Enabled = false
	glow.Parent = chest
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") and WOODEN[d.Name] then
			d:SetAttribute("Wood", true)
		end
	end
	Doll.paint(model, "pine")
	-- Roblox puts a rig together again from its attachments when it enters the world: move those along with the joints
	for _, j in model:GetDescendants() do
		if j:IsA("Motor6D") then
			for p, c in { [j.Part0 :: any] = j.C0, [j.Part1 :: any] = j.C1 } do
				local a = p:FindFirstChild(j.Name .. "RigAttachment")
				if a and a:IsA("Attachment") then
					a.CFrame = c
				end
			end
		end
	end
	return true
end

function Doll.paint(model: Instance, name: string)
	local c: Coat = Doll.paints[name] or Doll.paints.pine
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			if d:GetAttribute("Wood") then
				d.Color, d.Material, d.Reflectance = c.wood, c.material, c.shine
			elseif d:GetAttribute("Ball") then
				d.Color, d.Material, d.Reflectance = c.ball, c.material, c.shine
			end
		end
	end
end

function Doll.eyes(model: Instance, open: boolean)
	local h = model:FindFirstChild("Head")
	for _, d in if h then h:GetChildren() else {} do
		if d:IsA("BasePart") and d:GetAttribute("Eye") then
			d.Transparency = if open then 0 else 1
		end
	end
end

function Doll.glow(model: Instance, seconds: number, edge: boolean?)
	local h = Instance.new("Highlight")
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.FillColor = Color3.fromRGB(255, 52, 34)
	h.OutlineColor = Color3.fromRGB(255, 84, 52)
	h.FillTransparency = if edge then 1 else 0.25
	h.OutlineTransparency = 0
	h.Adornee = model
	h.Parent = model
	local slow = TweenInfo.new(seconds * 0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.In, 0, false, seconds * 0.5)
	game:GetService("TweenService"):Create(h, slow, { FillTransparency = 1, OutlineTransparency = 1 }):Play()
	task.delay(seconds, function()
		h:Destroy()
	end)
end

function Doll.turn(model: Model, t: number)
	local chest = model:FindFirstChild("UpperTorso")
	local p: Instance? = chest and chest:FindFirstChild("WindUpKey")
	local w = if p then p:FindFirstChildOfClass("Weld") else nil
	if p and w then
		local out = cf(0, 0, (p:GetAttribute("Offset") :: Vector3).Z)
		local rest = p:GetAttribute("Rest") :: CFrame?
		if not rest then
			rest = w.C0 * out:Inverse()
			p:SetAttribute("Rest", rest)
		end
		w.C0 = (rest :: CFrame) * CFrame.Angles(0, 0, t * math.pi) * out
	end
end

function Doll.hand(color: Color3?): MeshPart?
	local t = made.hand
	if not t then
		return nil
	end
	local p = t:Clone()
	p.Color = color or WOOD
	return p
end

local GOLDEN = Color3.fromRGB(255, 201, 74)
-- near: you see it happen, so it keeps its own colours under a red edge; otherwise it glows red through the walls.
-- into: a folder in the world. push: the way the parts fly (studs per second). floor: height of the floor there.
function Doll.burst(model: Model, parent: Instance, push: Vector3, floor: number, near: boolean?): Model
	local rng = Random.new()
	local into = Instance.new("Model")
	into.Name = "Wreck"
	into.Parent = parent
	Doll.glow(into, if near then 0.5 else 1, near)
	task.delay(7, function()
		into:Destroy()
	end)
	local wood = WOOD
	local middle = model:GetPivot().Position
	local parts: { BasePart } = {}
	local function free(p: BasePart, speed: number, spin: number)
		p.CanCollide = true
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = false
		p.Anchored = false
		p.CustomPhysicalProperties = PhysicalProperties.new(1.1, 0.5, 0.42, 1, 1)
		p.Parent = into
		local out = (p.Position - middle) * v3(1, 0.4, 1)
		out = if out.Magnitude > 0.05 then out.Unit else rng:NextUnitVector()
		p.AssemblyLinearVelocity = push * rng:NextNumber(0.5, 1.1)
			+ out * speed * rng:NextNumber(0.6, 1.3)
			+ v3(0, rng:NextNumber(10, 24), 0)
		p.AssemblyAngularVelocity = rng:NextUnitVector() * spin
		table.insert(parts, p)
	end
	-- every carved piece flies on its own and takes its coat of paint and its ball along
	for _, rig in model:GetChildren() do
		if not rig:IsA("BasePart") then
			continue
		end
		local lead: BasePart? = nil
		local rest: { BasePart } = {}
		for _, d in rig:GetChildren() do
			if d:IsA("BasePart") and d.Name ~= "WindUpKey" and not d:GetAttribute("Eye") then
				if d:GetAttribute("Wood") or d.Name == "WoodenShoe" then
					lead = d
				else
					table.insert(rest, d)
				end
			end
		end
		if lead then
			local l = lead :: BasePart
			local copy = l:Clone()
			copy:ClearAllChildren()
			copy.CFrame = l.CFrame
			for _, d in rest do
				local c = d:Clone()
				c:ClearAllChildren()
				c.CFrame = d.CFrame
				c.CanCollide = false
				c.Massless = true
				c.Anchored = false
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = copy, c
				w.Parent = c
				c.Parent = copy
			end
			if rig.Name == "Head" then
				-- the hair stays on the head
				for _, a in model:GetChildren() do
					local h = a:IsA("Accessory") and a:FindFirstChild("Handle")
					if h and h:IsA("BasePart") and (h.Position - l.Position).Magnitude < 2.4 then
						local c = h:Clone()
						for _, x in c:GetChildren() do
							if not x:IsA("SpecialMesh") and not x:IsA("SurfaceAppearance") then
								x:Destroy()
							end
						end
						c.CFrame = h.CFrame
						c.CanCollide, c.Massless, c.Anchored = false, true, false
						local w = Instance.new("WeldConstraint")
						w.Part0, w.Part1 = copy, c
						w.Parent = c
						c.Parent = copy
					end
				end
			end
			if rig.Name == "Head" then
				wood = l.Color
				-- an egg does not roll by itself: there is a ball in it that does
				local round = Instance.new("Part")
				round.Shape = Enum.PartType.Ball
				round.Size = Vector3.one * math.min(l.Size.X, l.Size.Y, l.Size.Z)
				round.Transparency = 1
				round:SetAttribute("Hidden", true)
				round.CFrame = copy.CFrame
				copy.CanCollide, copy.CanTouch, copy.CanQuery = false, false, false
				copy.Massless, copy.Anchored = true, false
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = round, copy
				w.Parent = copy
				copy.Parent = round
				free(round, 11, 18)
			else
				free(copy, 15, 14)
			end
		end
	end
	-- long splinters, pale where the wood broke
	for _ = 1, 16 do
		local p = Instance.new("WedgePart")
		p.Size = v3(rng:NextNumber(0.05, 0.11), rng:NextNumber(0.35, 1.05), rng:NextNumber(0.07, 0.16))
		p.Color = wood:Lerp(Color3.fromRGB(246, 214, 160), rng:NextNumber(0.3, 1))
		p.Material = Enum.Material.Wood
		p.CFrame = cf(middle + rng:NextUnitVector() * v3(0.7, 1.4, 0.7))
			* CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
		free(p, 24, 40)
	end
	for _ = 1, 6 do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Cylinder
		p.Size = v3(0.14, 0.62, 0.62)
		p.Color = GOLDEN
		p.Material = Enum.Material.SmoothPlastic
		p.CFrame = cf(middle + rng:NextUnitVector() * 0.6)
			* CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
		free(p, 12, 30)
	end
	-- the key spins on the floor like a coin, slower and flatter, then drops
	local t = made.key
	if t then
		local spin = t:Clone()
		spin.Parent = into
		local ahead = push * v3(1, 0, 1)
		local from = middle
		local goal = v3(middle.X, floor, middle.Z)
			+ (if ahead.Magnitude > 1 then ahead.Unit else v3(1, 0, 0)) * -2.2
			+ v3(rng:NextNumber(-0.6, 0.6), 0, rng:NextNumber(-0.6, 0.6))
		task.spawn(function()
			local clock, turn = 0, 0
			while spin.Parent and clock < 2.4 do
				local dt = game:GetService("RunService").Heartbeat:Wait()
				clock += dt
				if clock < 0.45 then
					local k = clock / 0.45
					spin.CFrame = cf(from:Lerp(goal + v3(0, 0.9, 0), k) + v3(0, math.sin(k * math.pi) * 3, 0))
						* CFrame.Angles(clock * 16, clock * 9, 0)
				else
					-- 1.2 s upright, then it topples
					local k = (clock - 0.45) / 1.6
					local lean = if k < 1 then 0.06 + 0.5 * k ^ 3 else math.min(math.pi / 2, 0.56 + (k - 1) * 9)
					turn += dt * (26 - 15 * math.min(k, 1)) * (if k > 1.12 then 0 else 1)
					local up = math.max(0.12, 0.9 * math.cos(lean))
					spin.CFrame = cf(goal + v3(0, up, 0))
						* CFrame.Angles(0, turn, 0)
						* CFrame.Angles(lean, 0, 0)
						* CFrame.Angles(0, 0, math.pi / 2)
				end
			end
		end)
		task.delay(6.5, function()
			spin:Destroy()
		end)
	end
	-- one hard flash, so that the pieces are lit while they fly
	local bang = Instance.new("Part")
	bang.Size = Vector3.one * 0.1
	bang.Transparency = 1
	bang.Anchored = true
	bang.CanCollide, bang.CanQuery, bang.CanTouch = false, false, false
	bang.Position = middle + v3(0, 1, 0)
	local flash = Instance.new("PointLight")
	flash.Color = Color3.fromRGB(255, 170, 96)
	flash.Range = 24
	flash.Brightness = 5
	flash.Parent = bang
	bang.Parent = parent
	game:GetService("TweenService"):Create(flash, TweenInfo.new(0.45), { Brightness = 0 }):Play()
	task.delay(0.5, function()
		bang:Destroy()
	end)
	local dust = Instance.new("Attachment")
	dust.WorldPosition = middle
	dust.Parent = workspace.Terrain
	for _, set in
		{
			{ 26, 0.9, Color3.fromRGB(232, 210, 176), 9, 0.55 },
			{ 18, 0.12, WOOD, 20, 0 },
		}
	do
		local e = Instance.new("ParticleEmitter")
		e.Texture = if set[4] == 9
			then "rbxasset://textures/particles/smoke_main.dds"
			else "rbxasset://textures/whiteCircle.png"
		e.Color = ColorSequence.new(set[3] :: Color3)
		e.Size = NumberSequence.new(set[2] :: number, (set[2] :: number) * (if set[4] == 9 then 3 else 0.6))
		e.Transparency = NumberSequence.new(set[5] :: number, 1)
		e.Lifetime = NumberRange.new(0.35, 0.8)
		e.Speed = NumberRange.new((set[4] :: number) * 0.4, set[4] :: number)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Drag = 4
		e.Acceleration = v3(0, if set[4] == 9 then 2 else -40, 0)
		e.Rate = 0
		e.Rotation = NumberRange.new(0, 360)
		e.Parent = dust
		e:Emit(set[1] :: number)
	end
	task.delay(1.5, function()
		dust:Destroy()
	end)
	task.delay(4.5, function()
		for i = 1, 20 do
			for _, p in parts do
				if not p:GetAttribute("Hidden") then
					p.Transparency = i / 20
				end
				for _, d in p:GetDescendants() do
					if d:IsA("BasePart") then
						d.Transparency = i / 20
					end
				end
			end
			task.wait(0.04)
		end
		for _, p in parts do
			p:Destroy()
		end
	end)
	return into
end

return Doll
