--!strict
-- The house from outside at night: title and porch are one set with two camera positions.
--   Title.open(info, acts)     info: see Info below, acts: { play = fn(night), paint = fn(name) }
--                              nothing won yet: the name and Play. After the first win the camera goes on to the porch:
--                              the night on a tape with arrows, its three stars, the jar and the paint button
--   Title.close()              takes the words and the camera away, the set stays
--   Title.pack()               throws the set away (while you are inside)
--   Title.isOpen()
--   Title.from(profile, newest?): Info    from what the server remembers (Sim/Profile)
--   Title.load()               carves the people and pegs; yields; open() does it if nobody has. Title.ready = true if
--                              Wear.load() and Person.load() ran elsewhere
-- You walk the button path to the door, and wooden copies of you follow on the same steps, red prints ahead of them.
-- A lit window for everybody who is out; they sit at the fire. Uses Person.luau for them if it is there, else Pegs.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Night = require(RS.Shared.Sim.Night)
local Profile = require(RS.Shared.Sim.Profile)
local Hud = require(script.Parent.Hud)
local Doll = require(script.Parent.Doll)
local Person = require(script.Parent.Person)
local Wear = require(script.Parent.Wear)
local Figure = require(script.Parent.Figure)
local Mesh = require(script.Parent.Kit.Mesh)
local Motion = require(script.Parent.Kit.Motion)
local Screen = require(script.Parent.Kit.Screen)
local Sewing = require(script.Parent.Kit.Sewing)
local Make = require(script.Parent.House.Make)
local Pegs = require(script.Parent.Pegs)
local Settings = require(script.Parent.Settings)
local Words = require(script.Parent.Words)

export type Info = {
	night: number, -- the one on offer
	most: number, -- the highest you may play
	stars: { [number]: { boolean } }, -- per night: person, treasure, goal
	saved: { string }, -- who sits at the fire, in order; "" = you
	first: number, -- the night of the first of them
	newest: string?, -- just came out: walks to the fire, a window lights up
	buttons: number, -- in the jar
	paint: string, -- one of paints
	paints: { string }, -- what you own
	gifts: { string }, -- what you wear, and so do your dolls
	best: number?, -- the most people out in one night. nil: nothing to say yet
}
export type Acts = { play: (number) -> (), paint: (string) -> () }

local Title = {}
local part = Make.part
local v2, v3, cf = Vector2.new, Vector3.new, CFrame.new
local rgb = Color3.fromRGB
local Mat = Enum.Material

-- turned so that the moon lights the front from the left
local AT = cf(-3000, 0, -3000)
do
	Lighting.ClockTime = 9.2
	local sun = Lighting:GetSunDirection()
	AT *= CFrame.Angles(0, math.atan2(sun.X, sun.Z) - math.atan2(0.72, -0.7), 0)
end
local WIDE, DEEP, STOREY = 34, 20, 9
local ACROSS = 5
local LIT = { rgb(196, 126, 58), rgb(202, 118, 50), rgb(196, 134, 74), rgb(190, 112, 50) }
local BLIND = rgb(24, 34, 66)
-- which window belongs to the first, second ... person
local WINDOWS = { 8, 6, 12, 10, 14, 5, 11, 9, 13, 7 }
Title.paints = {
	wood = rgb(214, 164, 110),
	china = rgb(214, 228, 250),
	gold = rgb(255, 201, 74),
	moss = rgb(112, 160, 92),
	lacquer = rgb(38, 32, 44),
} :: { [string]: Color3 }

local world: Folder? = nil
local panes: { { pane: BasePart, curtain: BasePart?, light: PointLight? } } = {}
local storeys = 0
local conn: RBXScriptConnection? = nil
local ui: Frame? = nil
local inputs: { RBXScriptConnection } = {}
local hinge: Model? = nil
local hingeAt = CFrame.identity
local people: { any } = {}
local figures: { [number]: Figure.Figure } = {} -- 1 you, 2 and 3 wooden
local current: Info? = nil
local acts: Acts? = nil
local walkFrom = 0 -- when the first of them was there
local glowing: { BasePart } = {}
local fireAt = AT * cf(10.5, 0, -DEEP / 2 - 11)
local fireParts: { BasePart } = {}
local fireLight: PointLight? = nil
local fill: BasePart? = nil

local function window(into: Instance, at: CFrame, w: number, h: number, trim: Color3): BasePart
	local pane = part(into, v3(w, h, 0.2), at * cf(0, 0, 0.1), BLIND, Mat.SmoothPlastic)
	pane.CastShadow = false
	part(into, v3(w + 1.1, 0.4, 0.7), at * cf(0, h / 2 + 0.3, -0.2), trim, Mat.Wood)
	part(into, v3(w + 1.4, 0.3, 1), at * cf(0, -h / 2 - 0.1, -0.35), trim, Mat.Wood)
	for s = -1, 1, 2 do
		part(into, v3(0.42, h + 0.4, 0.5), at * cf(s * (w / 2 + 0.15), 0, -0.12), trim, Mat.Wood)
	end
	part(into, v3(0.16, h, 0.24), at * cf(0, 0, -0.02), trim, Mat.Wood)
	part(into, v3(w, 0.16, 0.24), at * cf(0, h * 0.12, -0.02), trim, Mat.Wood)
	return pane
end

local function light(i: number, on: boolean)
	local w = panes[i]
	if not w then
		return
	end
	w.pane.Color = if on then LIT[i * 7 % #LIT + 1] else BLIND
	w.pane.Material = if on then Mat.Neon else Mat.SmoothPlastic
	if w.curtain then
		w.curtain.Transparency = if on then 0 else 1
	end
	if on and not w.light and i % 2 == 1 then
		local l = Instance.new("PointLight")
		l.Color = rgb(255, 180, 100)
		l.Range = 13
		l.Brightness = 0.8
		local spot = part(w.pane.Parent :: Instance, v3(0.1, 0.1, 0.1), w.pane.CFrame * cf(0, 0, -2.4), LIT[1])
		spot.Transparency = 1
		l.Parent = spot
		w.light = l
	elseif w.light then
		(w.light :: PointLight).Enabled = on
	end
end

local function carved(b: Mesh.Builder, at: CFrame, into: Instance, mat: Enum.Material, low: number?)
	task.spawn(function()
		b:shade({ low = low or 0.6, high = 1.05, grain = 0.05 })
		local t = b:build({ smooth = 40, material = mat, name = "Set" })
		if t then
			Mesh.place(t, at, into)
		end
	end)
end

local PATHX = function(i: number): number
	return math.sin(i * 0.42) * 3.4 + i * 0.5
end
local dress: (Instance) -> ()
local function build()
	if world then
		return
	end
	storeys = 3
	panes = {}
	local into = Instance.new("Folder")
	into.Name = "Outside"
	into.Parent = workspace
	world = into
	local wood, trim, roof = rgb(74, 88, 118), rgb(196, 200, 206), rgb(44, 40, 62)
	local tall = storeys * STOREY
	part(into, v3(WIDE, tall, DEEP), AT * cf(0, tall / 2, 0), wood, Mat.Wood)
	-- clapboards: laid by hand, not quite level
	local n = math.floor(tall / 1.5)
	for i = 0, n - 1 do
		local tilt = ((i * 37) % 7 - 3) * 0.0006
		part(
			into,
			v3(WIDE + 0.3, 1.52, 0.3),
			AT * cf(0, (i + 0.5) * 1.5, -DEEP / 2 - 0.08) * CFrame.Angles(0.14, 0, tilt),
			wood:Lerp(rgb(100, 116, 150), ((i * 53) % 9) / 14),
			Mat.Wood
		)
	end
	for s = -1, 1, 2 do
		part(into, v3(1.1, tall, 1.1), AT * cf(s * WIDE / 2, tall / 2, -DEEP / 2), trim, Mat.Wood)
	end
	for f = 0, storeys - 1 do
		if f > 0 then
			part(into, v3(WIDE + 1.6, 0.5, 1.1), AT * cf(0, f * STOREY, -DEEP / 2 - 0.3), trim, Mat.Wood)
		end
		for i = 1, ACROSS do
			local x = (i - (ACROSS + 1) / 2) * 6.3
			if not (f == 0 and i == 3) then
				local at = AT * cf(x, f * STOREY + 4.9, -DEEP / 2 - 0.42)
				local pane = window(into, at, 2.9, 5, trim)
				local curtain = part(into, v3(2.7, 1.1, 0.06), at * cf(0, 1.8, -0.02), rgb(226, 120, 66), Mat.Neon)
				curtain.CastShadow = false
				curtain.Transparency = 1
				table.insert(panes, { pane = pane, curtain = curtain, light = nil })
			end
		end
		Make.pace()
	end
	-- the roof
	local gable = Mesh.new()
	gable:extrude(
		{ v2(-WIDE / 2 - 2, 0), v2(WIDE / 2 + 2, 0), v2(0, 17) },
		DEEP + 3,
		0.1,
		cf(0, 0, 0),
		Color3.new(1, 1, 1)
	)
	for i = 1, 11 do
		for s = -1, 1, 2 do
			-- courses of shingles
			local k = (i - 0.5) / 11
			local x, y = s * (WIDE / 2 + 2) * (1 - k), 17 * k
			local a = math.atan2(17, WIDE / 2 + 2)
			gable:box(
				v3(2.6, 0.24, DEEP + 3.6),
				0.04,
				cf(x, y + 0.24, 0) * CFrame.Angles(0, 0, -s * a - s * 0.06),
				Color3.new(1, 1, 1)
			)
		end
	end
	carved(gable, AT * cf(0, tall, 0), into, Mat.Wood, 0.8)
	local face = part(into, v3(1, 1, 1), AT * cf(0, tall, 0), roof)
	face.Transparency = 1
	part(into, v3(WIDE + 5, 0.9, DEEP + 4), AT * cf(0, tall + 0.1, 0), trim, Mat.Wood)
	local eye = part(
		into,
		v3(0.4, 5, 5),
		AT * cf(0, tall + 7, -DEEP / 2 - 1.9) * CFrame.Angles(0, math.pi / 2, 0),
		trim,
		Mat.Wood
	)
	eye.Shape = Enum.PartType.Cylinder
	local round = part(
		into,
		v3(0.4, 3.8, 3.8),
		AT * cf(0, tall + 7, -DEEP / 2 - 2.02) * CFrame.Angles(0, math.pi / 2, 0),
		BLIND,
		Mat.SmoothPlastic
	)
	round.Shape = Enum.PartType.Cylinder
	for _, x in { -9, 11 } do
		part(into, v3(3, 13, 3), AT * cf(x, tall + 11, 3), rgb(112, 66, 60), Mat.Brick)
		part(into, v3(3.8, 0.7, 3.8), AT * cf(x, tall + 17.6, 3), trim, Mat.Wood)
	end
	-- porch and door
	local d = AT * cf(0, 0, -DEEP / 2)
	for i = 0, 2 do
		part(into, v3(9 - i, 0.6, 5.4 - i * 1.3), d * cf(0, 0.3 + i * 0.6, -3), trim:Lerp(wood, 0.4), Mat.Wood)
	end
	-- a warm hall behind the door, and the door on a hinge
	local hall = part(into, v3(4, 7, 0.1), d * cf(0, 5, -0.36), rgb(150, 92, 44), Mat.Neon)
	hall.CastShadow = false
	local leaf = Instance.new("Model")
	leaf.Name = "Door"
	local slab = part(leaf, v3(4, 7, 0.4), d * cf(0, 5, -0.6), rgb(196, 48, 38), Mat.Wood)
	for _, p in { { -0.95, 6.4 }, { 0.95, 6.4 }, { -0.95, 3.4 }, { 0.95, 3.4 } } do
		part(leaf, v3(1.4, 2.3, 0.12), d * cf(p[1], p[2], -0.84), rgb(150, 34, 30), Mat.Wood)
	end
	part(leaf, v3(0.4, 0.4, 0.4), d * cf(-1.5, 4.8, -1), rgb(210, 164, 84), Mat.Metal).Shape = Enum.PartType.Ball
	leaf.PrimaryPart = slab
	slab.PivotOffset = cf(2, 0, 0)
	leaf.Parent = into
	hinge = leaf
	hingeAt = leaf:GetPivot()
	for s = -1, 1, 2 do
		part(into, v3(0.7, 8, 0.7), d * cf(s * 3.8, 5.2, -4.6), trim, Mat.Wood)
		part(into, v3(0.6, 7.6, 0.6), d * cf(s * 2.4, 5.2, -0.6), trim, Mat.Wood)
	end
	part(into, v3(9.6, 0.6, 6), d * cf(0, 9.4, -2.6), trim, Mat.Wood)
	part(into, v3(5.2, 0.6, 0.7), d * cf(0, 8.9, -0.6), trim, Mat.Wood)
	local lantern = part(into, v3(0.8, 1.1, 0.8), d * cf(0, 8.2, -3.4), rgb(255, 196, 110), Mat.Neon)
	lantern.CastShadow = false
	local ll = Instance.new("PointLight")
	ll.Color = rgb(255, 184, 104)
	ll.Range = 30
	ll.Brightness = 2.4
	ll.Shadows = true
	ll.Parent = lantern
	-- felt hill, a path of buttons
	local hill = part(into, v3(700, 90, 700), AT * cf(0, -45, 0), rgb(52, 74, 82), Mat.Grass)
	hill.CastShadow = false
	for i = 0, 18 do
		local z = -DEEP / 2 - 7 - i * 3.4
		local x = PATHX(i)
		for s = -1, 1 do
			local r = 1.5 + ((i * 3 + s) % 3) * 0.24
			local stone = part(
				into,
				v3(0.24, r, r),
				AT * cf(x + s * 1.7, 0.06, z + (s % 2) * 0.9) * CFrame.Angles(0, 0, math.pi / 2),
				rgb(150, 158, 178):Lerp(rgb(104, 112, 140), ((i * 5 + s) % 4) / 4),
				Mat.SmoothPlastic
			)
			stone.Shape = Enum.PartType.Cylinder
			-- four holes: it is a path of buttons
			for h = 0, 3 do
				local a = h * math.pi / 2 + i
				local hole = part(
					into,
					v3(0.26, r * 0.16, r * 0.16),
					stone.CFrame * cf(0, math.cos(a) * r * 0.17, math.sin(a) * r * 0.17),
					rgb(38, 46, 78),
					Mat.SmoothPlastic
				)
				hole.Shape = Enum.PartType.Cylinder
				hole.CastShadow = false
			end
		end
	end
	-- fence of clothes pegs
	for i = -26, 26 do
		if math.abs(i - 1) > 2 then
			local x = i * 2.1
			local z = -DEEP / 2 - 42 + math.abs(i) * 0.24
			local lean = ((i * 31) % 9 - 4) * 0.02
			part(into, v3(0.7, 5, 0.4), AT * cf(x, 2.4, z) * CFrame.Angles(lean, 0, lean), rgb(150, 156, 172), Mat.Wood)
			part(into, v3(2.2, 0.3, 0.3), AT * cf(x, 3.4, z + 0.3), rgb(126, 132, 150), Mat.Wood)
		end
	end
	-- paper trees
	local pine = Mesh.new()
	pine:lathe({ v2(0.5, 0), v2(0.4, 3) }, 8, nil, rgb(84, 62, 54))
	for i = 0, 5 do
		local r = 5.4 - i * 0.86
		local ring, tip = {}, {}
		for k = 0, 23 do
			local a = k / 24 * 2 * math.pi
			local q = r * (if k % 2 == 0 then 1 else 0.82)
			table.insert(ring, v3(math.cos(a) * q, 2.4 + i * 2.7, -math.sin(a) * q))
			table.insert(tip, v3(math.cos(a) * r * 0.24, 6.2 + i * 2.7, -math.sin(a) * r * 0.24))
		end
		pine:loft({ ring, tip }, rgb(66, 104, 100), true, true)
	end
	task.spawn(function()
		pine:shade({ low = 0.5, high = 1.05, grain = 0.06 })
		local t = pine:build({ smooth = 20, material = Mat.Fabric, name = "Pine" })
		if not t then
			return
		end
		for i = 1, 34 do
			local s = if i % 2 == 0 then 1 else -1
			local x = s * (26 + (i * 17) % 90)
			local z = -26 + (i * 41) % 110
			if z < 0 then
				x += s * 12
			end
			Mesh.place(t, AT * cf(x, -0.3, z) * CFrame.Angles(0, i * 1.7, 0), into, 1.1 + ((i * 13) % 10) * 0.12)
		end
	end)
	-- the moon is a disc of paper on a thread
	local moon = part(
		into,
		v3(0.6, 19, 19),
		AT * cf(62, tall * 0.5 + 50, 96) * CFrame.Angles(0, math.pi / 2, 0),
		rgb(150, 164, 200),
		Mat.Neon
	)
	moon.Shape = Enum.PartType.Cylinder
	moon.CastShadow = false
	part(into, v3(0.12, 200, 0.12), AT * cf(62, tall * 0.5 + 159, 96), rgb(140, 154, 190), Mat.Fabric)
	dress(into)
end

-- ---------------------------------------------------------------- the fire, the jar, the prints
dress = function(into: Instance)
	local dark = rgb(84, 56, 44)
	for i = 0, 7 do
		local a = i * math.pi / 4
		local stone = part(
			into,
			v3(1.3, 0.8, 0.9),
			fireAt * cf(math.cos(a) * 2, 0.3, math.sin(a) * 2) * CFrame.Angles(0, -a, 0.1 * (i % 3)),
			rgb(108, 116, 142),
			Mat.Slate
		)
		stone.CastShadow = false
	end
	for i = 0, 3 do
		local log = part(
			into,
			v3(3.2, 0.55, 0.55),
			fireAt * CFrame.Angles(0, i * 0.8, 0) * cf(0.2, 0.75, 0) * CFrame.Angles(0, 0, 0.45),
			dark,
			Mat.Wood
		)
		log.Shape = Enum.PartType.Cylinder
	end
	table.clear(fireParts)
	for i, f in
		{ { 1.9, 3.7, rgb(214, 74, 16) }, { 1.3, 2.7, rgb(236, 122, 24) }, { 0.8, 1.7, rgb(250, 190, 84) } } :: { any }
	do
		local b = Mesh.new()
		b:lathe({
			v2(0, 0),
			v2(f[1] * 0.42, f[2] * 0.12),
			v2(f[1] * 0.5, f[2] * 0.3),
			v2(f[1] * 0.3, f[2] * 0.62),
			v2(0, f[2]),
		}, 9)
		task.spawn(function()
			local t = b:build({ smooth = 30, material = Mat.Neon, color = f[3] :: Color3, name = "Flame" })
			if t and into.Parent then
				local p = Mesh.place(t, fireAt * cf(0, 0.6, -i * 0.12), into)
				p.CastShadow = false
				p.Transparency = ({ 0.55, 0.3, 0 })[i]
				p:SetAttribute("Rest", p.CFrame)
				p:SetAttribute("Tall", p.Size)
				table.insert(fireParts, p)
			end
		end)
	end
	local glow = part(into, v3(0.2, 0.2, 0.2), fireAt * cf(0, 3.4, -0.6), rgb(255, 180, 90))
	glow.Transparency = 1
	local l = Instance.new("PointLight")
	l.Color = rgb(255, 158, 76)
	l.Range = 26
	l.Brightness = 2.2
	l.Shadows = true
	l.Parent = glow
	fireLight = l
	local sparks = Instance.new("ParticleEmitter")
	sparks.Rate = 7
	sparks.Lifetime = NumberRange.new(1.2, 2.4)
	sparks.Speed = NumberRange.new(2.5, 4.5)
	sparks.SpreadAngle = Vector2.new(16, 16)
	sparks.Size = NumberSequence.new(0.13, 0)
	sparks.Color = ColorSequence.new(rgb(255, 210, 120), rgb(255, 110, 50))
	sparks.LightEmission = 1
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.EmissionDirection = Enum.NormalId.Top
	sparks.Parent = glow
	-- logs to sit on, round the side you can see
	for i = 1, 5 do
		local seat = Title.seat(i)
		local log = part(into, v3(2.6, 1.1, 1.1), seat * cf(0, 0.5, 0.1), rgb(104, 72, 56), Mat.Wood)
		log.Shape = Enum.PartType.Cylinder
	end
	-- the jar on the porch step
	local jar = AT * cf(-7.2, 0, -DEEP / 2 - 5.6)
	local stand = part(
		into,
		v3(0.7, 3.4, 3.4),
		jar * cf(0, 0.35, 0) * CFrame.Angles(0, 0, math.pi / 2),
		rgb(120, 84, 62),
		Mat.Wood
	)
	stand.Shape = Enum.PartType.Cylinder
	local glass = part(
		into,
		v3(3.2, 2.6, 2.6),
		jar * cf(0, 2.3, 0) * CFrame.Angles(0, 0, math.pi / 2),
		rgb(200, 226, 255),
		Mat.Glass
	)
	glass.Shape = Enum.PartType.Cylinder
	glass.Transparency = 0.72
	glass.CastShadow = false
	local lid = part(
		into,
		v3(0.4, 2.2, 2.2),
		jar * cf(0, 4.1, 0) * CFrame.Angles(0, 0, math.pi / 2),
		rgb(210, 164, 84),
		Mat.Metal
	)
	lid.Shape = Enum.PartType.Cylinder
	local pile = part(into, v3(0.1, 2.2, 2.2), jar, rgb(214, 158, 52), Mat.SmoothPlastic)
	pile.Shape = Enum.PartType.Cylinder
	pile:SetAttribute("Foot", jar * cf(0, 0.75, 0))
	fill = pile
	local shine = Instance.new("PointLight")
	shine.Color = rgb(255, 200, 110)
	shine.Range = 9
	shine.Brightness = 1.2
	shine.Parent = lid
	table.clear(glowing)
	for _ = 1, 14 do
		local p = part(into, v3(0.07, 0.95, 1.7), cf(0, -400, 0), Sewing.red, Mat.Neon)
		p.Shape = Enum.PartType.Cylinder
		p.CastShadow = false
		table.insert(glowing, p)
	end
end

-- Buttons lying in the jar, up to where the next paint is
local function fillJar(n: number)
	local pile = fill
	if not pile then
		return
	end
	pile:ClearAllChildren()
	local k = Profile.glass(n)
	local foot = pile:GetAttribute("Foot") :: CFrame
	local h = math.max(0.05, 2.9 * k)
	pile.Size = v3(h, 2.2, 2.2)
	pile.CFrame = foot * cf(0, h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
	pile.Transparency = if n > 0 then 0 else 1
	local colours = { Sewing.gold, Sewing.goldLight, rgb(236, 172, 58), rgb(255, 214, 110) }
	for i = 1, math.min(34, n) do
		local a, r = i * 2.4, 0.28 + (i % 5) * 0.19
		local y = if i <= 10 then h else (i % 8) / 8 * h
		if i > 10 then
			r = 1.12
		end
		local b = part(
			pile,
			v3(0.16, 0.62, 0.62),
			foot
				* CFrame.Angles(0, a, 0)
				* cf(r, y, 0)
				* CFrame.Angles(0, 0, if i > 10 then 0.15 else math.pi / 2 + math.sin(i) * 0.5),
			colours[i % 4 + 1],
			Mat.SmoothPlastic
		)
		b.Shape = Enum.PartType.Cylinder
		b.CastShadow = false
	end
end

-- Where the i-th person sits: on the far side of the fire, facing it and you.
function Title.seat(i: number): CFrame
	local a = ({ 0.15, 0.95, -0.65, 1.75, -1.45 })[(i - 1) % 5 + 1]
	local r = 5.2 + (if i > 5 then 2 else 0)
	local p = fireAt * cf(math.sin(a) * r, 0, math.cos(a) * r * 0.8)
	return CFrame.lookAt(p.Position, p.Position:Lerp((fireAt * cf(0, 0, -5)).Position, 1))
end

local function clearPeople()
	for _, p in people do
		p.go()
	end
	table.clear(people)
end

-- One of them: { place(cframe, sitting, phase), step(), go() }
local function person(name: string, night: number): any
	local into = world :: Folder
	local p = Person.new(into, cf(0, -400, 0), {
		name = name,
		colour = Night.colour(night),
		owner = if name == "" then Players.LocalPlayer.UserId else nil,
	})
	return {
		place = function(at: CFrame, sitting: boolean, phase: number)
			if sitting then
				p:sit()
			else
				p:stand()
			end
			local hop = if sitting then 0.75 else math.abs(math.sin(phase)) * 0.3
			p:place(at * cf(0, hop, 0) * CFrame.Angles(0, 0, if sitting then 0 else math.sin(phase) * 0.06))
		end,
		step = function()
			-- they wave at whoever looks
			p:step(os.clock(), if os.clock() % 9 < 3 then (fireAt * cf(0, 0, -12)).Position else nil)
		end,
		go = function()
			p:destroy()
		end,
	}
end

-- ---------------------------------------------------------------- the walk to the door
local DOOR = -DEEP / 2 - 1.2
-- u: studs still to go, 0 at the door
local function spot(u: number): Vector3
	local i = (u - 5.8) / 3.4
	if i <= 0 then
		local z = DOOR - u
		local d = -DEEP / 2 - z -- in front of the wall
		local y = if d < 1.7 + 2.7 then 1.8 elseif d < 5.1 then 1.2 elseif d < 5.8 then 0.6 else 0.15
		return v3(PATHX(0) * math.clamp(u / 5.8, 0, 1), y, z)
	end
	return v3(PATHX(i), 0.15, -DEEP / 2 - 7 - i * 3.4)
end
local LONG = 70
local PACE = 5
local EVERY = 6 -- a copy every six seconds
local function stepFigures()
	local t = os.clock() - walkFrom
	local open = 0
	local used = 0
	for n, f in figures do
		local mine = t + 2.6 - (n - 1) * EVERY
		local u = LONG - (mine % (EVERY * 3)) * PACE
		if mine < 0 or u < 0.4 then
			f:hide()
		else
			local p, q = spot(u), spot(math.max(0, u - 0.6))
			local flat = (q - p) * v3(1, 0, 1)
			local dir = if flat.Magnitude > 0.05 then flat.Unit else v3(0, 0, 1)
			f:walk(AT * CFrame.lookAt(p, p + dir), (LONG - u) / 3.4 * math.pi, 1)
			if u < 7 then
				open = math.max(open, math.clamp((7 - u) / 3, 0, 1))
			end
			if n > 1 then
				-- the prints it is about to step on
				local first = math.floor(u / 1.75)
				for k = 0, 5 do
					local s = (first - k) * 1.75
					if s < 5.5 or used >= #glowing then
						break
					end
					used += 1
					local g = glowing[used]
					local a, b = spot(s), spot(math.max(0, s - 0.6))
					local side = if (first - k) % 2 == 0 then 0.52 else -0.52
					local at = CFrame.lookAt(a, v3(b.X, a.Y, b.Z)) * cf(side, 0.06, 0)
					g.CFrame = AT * at * CFrame.Angles(0, 0, math.pi / 2) * CFrame.Angles(0, 0, 0)
					g.Transparency = 0.05 + k * 0.14
					g.Color = Sewing.redCore:Lerp(Sewing.red, k / 5)
				end
			end
		end
	end
	for i = used + 1, #glowing do
		glowing[i].CFrame = cf(0, -400, 0)
	end
	local h = hinge
	if h then
		h:PivotTo(hingeAt * CFrame.Angles(0, open * open * (3 - 2 * open) * 1.45, 0))
	end
end

local cast = 0
local function clothe(gifts: { string }, paint: string)
	for n, f in figures do
		pcall(function()
			Wear.put(f.model, gifts, false)
			if n > 1 then
				Doll.paint(f.model, paint)
			end
		end)
	end
end
local function hire()
	cast += 1
	local mine = cast
	local into = world
	for n = 1, 3 do
		if not figures[n] then
			task.spawn(function()
				local t0 = os.clock()
				while n > 1 and not Doll.loaded and os.clock() - t0 < 10 do
					task.wait()
				end
				local f = if into then Figure.new(into, Players.LocalPlayer.UserId, n > 1) else nil
				if not f then
					return
				end
				if cast ~= mine or figures[n] or world ~= into then
					f:destroy()
					return
				end
				-- from behind and above, where we look from
				local back = Instance.new("Attachment")
				back.Position = v3(-1.5, 2.5, 4.5)
				back.Parent = f.root
				local l = Instance.new("PointLight")
				l.Color = if n > 1 then rgb(255, 196, 150) else rgb(200, 212, 255)
				l.Range = 9
				l.Brightness = if n > 1 then 1.8 else 2.2
				l.Parent = back
				if next(figures) == nil then
					walkFrom = os.clock()
				end
				figures[n] = f
				if current then
					clothe(current.gifts, current.paint)
				end
			end)
		end
	end
end

-- ---------------------------------------------------------------- words
local px = Sewing.px
local function name(f: Instance)
	local k = if Screen.compact() then 62 / 108 * Sewing.scale() else 1.5 * Sewing.scale()
	local lower = if Screen.compact() then 6 else 0
	for n, half in
		{
			{
				mid = 162,
				words = { { "The", 86, 212 }, { "You", 84, 328 } },
				threads = { { 112, 0, 136 }, { 214, 0, 160 }, { 116, 212, 250 }, { 226, 212, 262 } },
			},
			{
				mid = 402,
				words = { { "Way", 288, 212 }, { "Came", 290, 328 } },
				threads = { { 322, 0, 138 }, { 432, 0, 160 }, { 340, 212, 250 }, { 440, 212, 270 } },
			},
		} :: { any }
	do
		-- it turns about the top edge of the screen, where the threads come from
		local h = Sewing.frame(
			f,
			"Name" .. n,
			UDim2.fromOffset(300 * k, 800 * k),
			UDim2.fromOffset(half.mid * k, lower),
			Vector2.new(0.5, 0.5)
		)
		local function X(x: number): number
			return (x - half.mid + 150) * k
		end
		for _, t in half.threads do
			local s = Sewing.frame(
				h,
				"Thread",
				UDim2.fromOffset(math.max(1, 1.8 * k), (t[3] - t[2]) * k),
				UDim2.fromOffset(X(t[1]), (400 + t[2]) * k)
			)
			s.BackgroundTransparency = 0.25
			s.BackgroundColor3 = rgb(198, 207, 236)
		end
		for _, w in half.words do
			for layer = 1, 3 do
				local l = Sewing.text(
					h,
					w[1],
					108 * k,
					if layer == 1 then rgb(5, 8, 24) elseif layer == 2 then rgb(141, 153, 201) else rgb(248, 240, 220)
				)
				l.TextTransparency = if layer == 1 then 0.62 else 0
				l.ZIndex = layer + 1
				l.TextXAlignment = Enum.TextXAlignment.Left
				l.TextYAlignment = Enum.TextYAlignment.Bottom
				l.Size = UDim2.fromOffset(300 * k, 130 * k)
				local drop = if layer == 1 then 11 elseif layer == 2 then 5 else 0
				Sewing.big(l, 108 * k)
				l.Position = UDim2.fromOffset(
					X(w[2]) + (if layer == 1 then 3 * k else 0),
					(400 + w[3] - 130 + 108 * Title.base + drop) * k
				)
			end
		end
		if not GuiService.ReducedMotionEnabled then
			h.Rotation = -1.1
			local t = TweenService:Create(
				h,
				TweenInfo.new(3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, 0),
				{ Rotation = 1.1 }
			)
			task.delay((n - 1) * 1.3, function()
				t:Play()
			end)
		end
	end
end
Title.base = 0.24 -- the line's foot below the letters' foot

local function starts(k: Enum.KeyCode): boolean
	return k == Enum.KeyCode.Return
		or k == Enum.KeyCode.Space
		or k == Enum.KeyCode.E
		or k == Enum.KeyCode.KeypadEnter
		or k == Enum.KeyCode.ButtonR2
end

local onPorch = false
local begun = false
local words: () -> () = function() end

local function start()
	local info, a = current, acts
	if begun or not info or not a or Settings.isOpen() then
		return
	end
	begun = true
	a.play(info.night)
	-- if nobody answers, the next press asks again
	task.delay(4, function()
		begun = false
	end)
end

local function nightTape(f: Frame, info: Info)
	local old = f:FindFirstChild("Night")
	if old then
		old:Destroy()
	end
	local h = Sewing.frame(f, "Night", UDim2.new(1, 0, 0, px(160, 330)), UDim2.fromOffset(0, px(6, 22)))
	local tape =
		Sewing.tape(h, { text = "Night " .. info.night, h = px(46, 96), size = px(28, 58), width = px(170, 350) })
	tape.root.AnchorPoint = Vector2.new(0.5, 0)
	tape.root.Position = UDim2.fromScale(0.5, 0)
	local size = px(56, 92)
	for side = -1, 1, 2 do
		local to = info.night + side
		if info.most > 1 then
			local b = Sewing.coat(h, if side < 0 then "prev" else "next", size)
			b.Name = if side < 0 then "Earlier" else "Later"
			b.AnchorPoint = Vector2.new(0.5, 0.5)
			b.Position = UDim2.new(0.5, side * px(126, 250), 0, px(23, 48))
			b.Visible = to >= 1 and to <= info.most
			b.Activated:Connect(function()
				Sewing.sound("page")
				info.night = to
				nightTape(f, info)
			end)
		end
	end
	local who, goal = Words.person(info.night)
	local got = info.stars[info.night] or {}
	local star, step = px(52, 104), px(116, 230)
	local sheet = Sewing.felt(h, step * 3 + px(16, 30), px(108, 232))
	sheet.AnchorPoint = Vector2.new(0.5, 0)
	sheet.Position = UDim2.new(0.5, 0, 0, px(38, 78))
	sheet.ZIndex = 0
	sheet.ImageTransparency = 0.08
	tape.root.ZIndex = 3
	for i, w in Words.goals(info.night, who, goal) do
		local x = (i - 2) * step
		local s = Sewing.star(h, star, got[i] == true)
		s.AnchorPoint = Vector2.new(0.5, 0)
		s.Position = UDim2.new(0.5, x, 0, px(50, 104))
		s.ZIndex = 2
		local t = Sewing.text(h, w, px(16, 30), Sewing.cotton)
		t.ZIndex = 2
		t.TextWrapped = true
		t.LineHeight = 0.84
		t.AnchorPoint = Vector2.new(0.5, 0)
		t.Position = UDim2.new(0.5, x, 0, px(101, 208))
		t.Size = UDim2.fromOffset(step - px(8, 14), px(36, 72))
		Motion.enter(s, 0.7, 6, 0.55)
	end
end

local function paintButton(f: Frame, info: Info)
	local size = px(64, 116)
	local b = Sewing.coat(f, "paint", size)
	b.Name = "Paint"
	b.AnchorPoint = Vector2.new(1, 1)
	b.Position = UDim2.new(1, -px(22, 50), 1, -px(20, 46))
	local dab = Sewing.frame(b, "Dab", UDim2.fromScale(0.34, 0.34), UDim2.fromScale(0.86, 0.82), Vector2.new(0.5, 0.5))
	dab.BackgroundTransparency = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = dab
	local rim = Instance.new("UIStroke")
	rim.Color = Sewing.cotton
	rim.Thickness = math.max(2, size * 0.03)
	rim.Parent = dab
	local plain = rgb(214, 164, 110)
	local function show()
		dab.BackgroundColor3 = Title.paints[info.paint] or plain
	end
	show()
	b.Activated:Connect(function()
		-- round the ones you own
		local i = table.find(info.paints, info.paint) or 0
		info.paint = info.paints[i % #info.paints + 1]
		show()
		clothe(info.gifts, info.paint)
		Motion.pop(dab, 1.4)
		if acts then
			acts.paint(info.paint)
		end
	end)
end

words = function()
	local info = current
	if not info then
		return
	end
	if ui then
		ui:Destroy()
	end
	local f = Sewing.frame(Hud.menu, "Title", UDim2.fromScale(1, 1))
	ui = f
	if Settings.isOpen() then
		Settings.covered(true) -- drawn again behind the open sheet
	end
	local play = Sewing.patch(f, "Play", px(180, 375), px(64, 126))
	play.Name = "Play"
	play.Modal = true -- frees the mouse; gone with the title
	play.Activated:Connect(start)
	if onPorch then
		play.AnchorPoint = Vector2.new(0.5, 1)
		play.Position = UDim2.new(0.5, 0, 1, -px(20, 54))
		nightTape(f, info)
		if info.best then
			-- under the house, over the button: the number to beat
			local tag = Sewing.tape(f, { text = Words.best(info.best), h = px(30, 66), size = px(20, 42) })
			tag.root.Name = "Best"
			tag.root.AnchorPoint = Vector2.new(0.5, 1)
			tag.root.Position = UDim2.new(0.5, 0, 1, -px(92, 200))
			tag.root.Rotation = -1.4
		end
		if #info.paints > 1 then
			paintButton(f, info)
		end
		local coin = Sewing.button(f, px(34, 66))
		coin.AnchorPoint = Vector2.new(1, 0)
		coin.Position = UDim2.new(1, -px(130, 256), 0, px(18, 33))
		local n = Sewing.text(f, tostring(info.buttons), px(27, 51), Sewing.cotton, true)
		n.Name = "Count"
		n.TextXAlignment = Enum.TextXAlignment.Left
		n.AnchorPoint = Vector2.new(1, 0)
		n.Size = UDim2.fromOffset(px(50, 98), px(34, 66))
		n.Position = UDim2.new(1, -px(74, 150), 0, px(17, 32))
	else
		play.AnchorPoint = Vector2.new(0, 1)
		play.Position = UDim2.new(0, px(50, 132), 1, -px(28, 78))
		name(f)
	end
	local set = Sewing.coat(f, "settings", px(56, 96))
	set.Name = "Settings"
	set.AnchorPoint = Vector2.new(1, 0)
	set.Position = UDim2.new(1, -px(10, 30), 0, px(8, 27))
	set.Activated:Connect(function()
		Settings.open("title")
	end)
	Sewing.focus(play)
end
Screen.Changed:Connect(function()
	if ui then
		words()
	end
end)

function Title.isOpen(): boolean
	return ui ~= nil
end

-- ---------------------------------------------------------------- open and close
local function eyes(porch: boolean, t: number): (Vector3, Vector3, number)
	local v = workspace.CurrentCamera.ViewportSize
	local slim = v.X < v.Y * 1.2
	local drift = if GuiService.ReducedMotionEnabled then 0 else 1
	if porch then
		return v3(
			-3.5 + math.sin(t * 0.09) * 1.2 * drift,
			7.6 + math.sin(t * 0.13) * 0.3 * drift,
			-47 * (if slim then 1.6 else 1)
		),
			v3(2.4, 7.4, -DEEP / 2),
			46
	end
	local tall = storeys * STOREY
	local far = 74 + tall * 0.5
	local inn = 1 - math.exp(-t / 14)
	return v3(
		-13 + math.sin(t * 0.07) * 3 * drift,
		5.5 + math.sin(t * 0.11) * 0.7 * drift,
		-(far * (if slim then 1.5 else 1) + 16) + inn * 10 * drift
	),
		v3(if slim then 0 else tall * 0.16 + 13, tall * 0.44 + 6, 0),
		46
end

Title.ready = false
local carving = false
function Title.load()
	while carving do
		task.wait()
	end
	if not Title.ready then
		carving = true
		pcall(Wear.load)
		pcall(Person.load)
		carving = false
		Title.ready = true
	end
	if not Pegs.loaded then
		Pegs.load()
	end
end

-- profile: Sim/Profile.Data. newest: the night that was just won, or nil
function Title.from(profile: any, newest: number?): Info
	local saved: { string }, stars: { [number]: { boolean } } = {}, {}
	local won = profile.nights or 0
	-- the last five: everybody you get out sits here for a while
	for i = math.max(1, won - 4), won do
		table.insert(saved, (Words.person(i)))
	end
	for i, n in profile.stars or {} do
		stars[i] = { bit32.band(n, 1) > 0, bit32.band(n, 2) > 0, bit32.band(n, 4) > 0 }
	end
	return {
		night = won + 1,
		most = won + 1,
		stars = stars,
		saved = saved,
		first = math.max(1, won - 4),
		newest = if newest and newest == won then saved[#saved] else nil,
		buttons = profile.jar or 0,
		paint = profile.paint or "wood",
		paints = profile.paints or { "wood" },
		gifts = profile.gifts or {},
		best = if (profile.ended or 0) >= 2 and (profile.top or 0) > 0 then profile.top else nil,
	}
end

local opened, building = 0, false
-- show the name first, then go to the porch; a night that was just won goes there at once
function Title.open(info: Info, does: Acts)
	Title.close()
	opened += 1
	local token = opened
	Title.load()
	while building do
		task.wait()
	end
	building = true
	build()
	building = false
	if opened ~= token then
		return -- closed or opened again while the set was being built
	end
	current, acts = info, does
	begun = false
	-- one window for each night, while there are windows
	local lit, sits = info.most - 1, #info.saved
	if info.newest then
		lit -= 1
		sits -= 1
	end
	for i = 1, #panes do
		light(i, false)
	end
	for i = 1, math.min(lit, #WINDOWS) do
		light(WINDOWS[i], true)
	end
	fillJar(info.buttons)
	clearPeople()
	local won = #info.saved > 0
	onPorch = won and info.newest ~= nil
	for i, who in info.saved do
		local p = person(who, info.first + i - 1)
		table.insert(people, p)
		if i > sits then
			-- comes out of the door and sits down
			task.spawn(function()
				local from, to = AT * cf(0, 1.8, DOOR), Title.seat(i)
				local t0 = os.clock()
				while os.clock() - t0 < 1.2 do
					p.place(AT * cf(0, -400, 0), false, 0)
					task.wait()
				end
				t0 = os.clock()
				while os.clock() - t0 < 2.5 and people[i] == p do
					local k = (os.clock() - t0) / 2.5
					local a = from.Position:Lerp(to.Position, k)
					local y = math.max(AT.Y, from.Position.Y + (AT.Y - from.Position.Y) * math.clamp(k * 3.4, 0, 1))
					local at = v3(a.X, y, a.Z)
					local look = v3(to.Position.X, y, to.Position.Z)
					p.place(if (look - at).Magnitude > 0.2 then CFrame.lookAt(at, look) else to, false, k * 22)
					RunService.RenderStepped:Wait()
				end
				if people[i] == p then
					p.place(to, true, 0)
					if WINDOWS[lit + 1] then
						light(WINDOWS[lit + 1], true)
						Sewing.sound("star")
					end
				end
			end)
		else
			p.place(Title.seat(i), true, 0)
		end
	end
	words()
	hire()
	clothe(info.gifts, info.paint)
	local mine = ui
	UserInputService.MouseIconEnabled = true
	table.insert(
		inputs,
		UserInputService.InputBegan:Connect(function(i, taken)
			if taken or GuiService.MenuIsOpen or Settings.isOpen() then
				return
			end
			if starts(i.KeyCode) then
				start()
			elseif onPorch and (i.KeyCode == Enum.KeyCode.Left or i.KeyCode == Enum.KeyCode.Right) then
				local to = info.night + (if i.KeyCode == Enum.KeyCode.Left then -1 else 1)
				if to >= 1 and to <= info.most and ui then
					info.night = to
					Sewing.sound("page")
					nightTape(ui, info)
				end
			end
		end)
	)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local t0 = os.clock()
	local moved = if onPorch then -10 else math.huge -- when the camera left for the porch
	if won and not onPorch then
		task.delay(2.2, function()
			if ui == mine and current == info then
				-- the name is pulled up on its threads
				for n = 1, 2 do
					local h = ui and ui:FindFirstChild("Name" .. n) :: Frame?
					if h then
						Motion.tween(
							h,
							0.5,
							{ Position = h.Position - UDim2.fromOffset(0, px(230, 620)) },
							Enum.EasingStyle.Back,
							Enum.EasingDirection.In
						)
					end
				end
				moved = os.clock() + 0.25
				task.wait(1.1)
				if current == info and ui == mine then
					onPorch = true
					words()
				end
			end
		end)
	end
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local k = math.clamp((os.clock() - moved) / 1.6, 0, 1)
		k = if k < 0.5 then 4 * k ^ 3 else 1 - (-2 * k + 2) ^ 3 / 2
		local e0, l0, f0 = eyes(false, t)
		local e1, l1, f1 = eyes(true, t)
		cam.CFrame = CFrame.lookAt(AT * e0:Lerp(e1, k), AT * l0:Lerp(l1, k))
		cam.FieldOfView = f0 + (f1 - f0) * k
		stepFigures()
		for _, p in people do
			p.step()
		end
		for i, p in fireParts do
			local tall = p:GetAttribute("Tall") :: Vector3
			local w = 1 + math.sin(t * (7 + i * 2.3) + i) * 0.09 + math.sin(t * 13.7 + i * 2) * 0.05
			p.Size = v3(tall.X * (2 - w), tall.Y * w, tall.Z * (2 - w))
			p.CFrame = (p:GetAttribute("Rest") :: CFrame)
				* cf(0, (w - 1) * tall.Y / 2, 0)
				* CFrame.Angles(0, t * 0.6 * i, 0)
		end
		if fireLight then
			fireLight.Brightness = 2.2 + math.sin(t * 9) * 0.18 + math.sin(t * 23) * 0.12
		end
	end)
end

Settings.covered = function(on)
	if ui then
		ui.Visible = not on
	end
end

function Title.close()
	for _, c in inputs do
		c:Disconnect()
	end
	table.clear(inputs)
	current, acts = nil, nil
	opened += 1
	cast += 1
	if conn then
		conn:Disconnect()
		conn = nil
	end
	if ui then
		ui:Destroy()
		ui = nil
	end
	GuiService.SelectedObject = nil
end

function Title.pack()
	clearPeople()
	table.clear(figures)
	table.clear(fireParts)
	table.clear(glowing)
	fireLight, fill, hinge = nil, nil, nil
	if world then
		world:Destroy()
		world = nil
	end
end

return Title
