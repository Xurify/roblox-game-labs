--!strict
-- Corsairs: every person in the desert. Long coats, wound scarves, goggles and ridiculous hats, drawn in the
-- same ink as the walkers. The server moves plain invisible roots; this module dresses and animates them.
-- Players wear the captain's coat over a hidden avatar so the whole cast belongs to one comic.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Client = script.Parent.Parent
local Dress = require(Client.Kit.Dress)
local Mesh = require(Client.Kit.Mesh)
local Theme = require(Client.Theme)
local Ink = require(script.Parent.Ink)
local Dunes = require(game:GetService("ReplicatedStorage").Shared.Sim.Dunes)
local Walkers = require(script.Parent.Walkers)

local Corsairs = {}
local K = Ink.C
local V, CN, CA, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local UP = CA(rad(90), 0, 0) -- ring frame that lofts upwards

type Look = {
	coat: Color3,
	vest: Color3,
	scarf: Color3,
	trouser: Color3,
	skin: Color3,
	hair: Color3,
	hat: string,
	hatColor: Color3,
	trim: Color3,
	beard: boolean?,
	blade: boolean?,
	wide: number?,
}

local rgb = Color3.fromRGB
local LOOKS: { [string]: Look } = {
	captain = {
		coat = K.indigo,
		vest = K.cream,
		scarf = K.coral,
		trouser = K.plumDeep,
		skin = rgb(236, 172, 128),
		hair = K.woodDark,
		hat = "tricorne",
		hatColor = K.indigoDeep,
		trim = K.saffron,
		blade = true,
	},
	mate = {
		coat = K.teal,
		vest = K.saffron,
		scarf = K.cream,
		trouser = K.indigoDeep,
		skin = rgb(196, 124, 88),
		hair = K.ink,
		hat = "tricorne",
		hatColor = K.leafDark,
		trim = K.saffron,
		blade = true,
	},
	Kesk = {
		coat = K.saffron,
		vest = K.woodDark,
		scarf = K.teal,
		trouser = K.plumDeep,
		skin = rgb(150, 92, 70),
		hair = K.cream,
		hat = "bandana",
		hatColor = K.coral,
		trim = K.cream,
		beard = true,
		wide = 1.16,
	},
	Veyla = {
		coat = K.coral,
		vest = K.cream,
		scarf = K.saffron,
		trouser = K.indigoDeep,
		skin = rgb(240, 186, 146),
		hair = K.rust,
		hat = "wide",
		hatColor = K.bone,
		trim = K.teal,
		wide = 0.92,
	},
	Orrin = {
		coat = K.leaf,
		vest = K.rope,
		scarf = K.indigo,
		trouser = K.woodDark,
		skin = rgb(206, 140, 100),
		hair = K.ink,
		hat = "cap",
		hatColor = K.plum,
		trim = K.brass,
	},
	raider = {
		coat = K.plumDeep,
		vest = K.rust,
		scarf = K.coral,
		trouser = K.ink,
		skin = rgb(190, 120, 96),
		hair = K.ink,
		hat = "hood",
		hatColor = K.coral,
		trim = K.bone,
		blade = true,
		wide = 1.08,
	},
	guardian = {
		coat = K.iron,
		vest = K.sky,
		scarf = K.teal,
		trouser = K.indigoDeep,
		skin = K.brass,
		hair = K.iron,
		hat = "crown",
		hatColor = K.sky,
		trim = K.sky,
		blade = true,
		wide = 1.2,
	},
	trader = {
		coat = K.plum,
		vest = K.rope,
		scarf = K.sky,
		trouser = K.woodDark,
		skin = rgb(166, 106, 78),
		hair = K.cream,
		hat = "wide",
		hatColor = K.sun,
		trim = K.saffron,
		beard = true,
		wide = 1.18,
	},
}

local function up(y: number, w: number, d: number, sides: number, z: number?, shape: number?): { Vector3 }
	return Mesh.ring(CN(0, y, z or 0) * UP, w, d, sides, shape)
end

local function coat(l: Look): MeshPart?
	local b = Mesh.new()
	local k = l.wide or 1
	-- skirt flares wide behind, so the walk has something to swing
	b:loft({
		up(1.1, 2.5 * k, 2.05, 18, 0.12, 2.4),
		up(1.75, 2.12 * k, 1.7, 18, 0.08, 2.4),
		up(2.6, 1.66 * k, 1.26, 18, 0, 2.4),
		up(3.3, 1.86 * k, 1.28, 18, 0, 2.4),
		up(4.05, 2.08 * k, 1.24, 18, 0, 2.6),
		up(4.42, 1.6 * k, 1.05, 18, 0, 2.4),
		up(4.62, 0.9, 0.8, 18),
	}, l.coat)
	-- waistcoat strip, lapels, buttons
	b:loft({
		Mesh.ring(CN(0, 1.5, -0.8) * UP, 0.72, 0.5, 8, 4),
		Mesh.ring(CN(0, 2.6, -0.52) * UP, 0.72, 0.42, 8, 4),
		Mesh.ring(CN(0, 4.1, -0.5) * UP, 0.95, 0.42, 8, 4),
	}, l.vest)
	for _, s in { -1, 1 } do
		Ink.beam(b, V(s * 0.62, 4.3, -0.56), V(s * 0.42, 2.8, -0.7), 0.3, 0.12, l.trim)
		Ink.beam(b, V(s * 0.44, 2.4, -0.7), V(s * 0.72, 1.12, -0.96), 0.16, 0.1, l.trim)
		b:blob(V(0.86, 0.42, 0.86), 1, CN(s * 0.98 * k, 4.2, 0), l.trim)
	end
	-- belt, buckle and pouch
	b:loft({ up(2.42, 1.86 * k, 1.44, 18, 0, 2.4), up(2.78, 1.84 * k, 1.42, 18, 0, 2.4) }, K.ink)
	b:box(V(0.5, 0.44, 0.16), 0.05, CN(0, 2.6, -0.76), K.brass)
	b:box(V(0.42, 0.5, 0.34), 0.1, CN(0.72 * k, 2.4, -0.5), K.wood)
	-- scarf, wound twice
	for i = 0, 1 do
		local path = {}
		for j = 0, 14 do
			local a = j / 14 * math.pi * 2
			path[j + 1] =
				V(math.cos(a) * (0.62 - i * 0.06), 4.5 + i * 0.26 + math.sin(a * 2 + i) * 0.06, math.sin(a) * 0.56)
		end
		b:tube(path, 0.22, 7, l.scarf)
	end
	return Ink.done(b, { line = 0.05, name = "Coat", low = 0.78 })
end

local function curl(b: Ink.Builder, from: number, fn: (p: Vector3) -> Vector3)
	for i = from, #b.p do
		b.p[i] = fn(b.p[i])
	end
end

-- origin: the neck
local function head(l: Look): MeshPart?
	local b = Mesh.new()
	b:blob(V(1.5, 1.56, 1.46), 2, CN(0, 0.72, 0), l.skin, function(d)
		return if d.Y < -0.2 then 1 + 0.06 * -d.Z else 1
	end)
	b:blob(V(0.3, 0.34, 0.4), 1, CN(0, 0.62, -0.78), l.skin)
	if l.hat ~= "crown" then
		-- goggles: the whole gang squints through teal glass
		local ring = {}
		for j = 0, 14 do
			local a = j / 14 * math.pi * 2
			ring[j + 1] = V(math.cos(a) * 0.77, 0.88, math.sin(a) * 0.75)
		end
		b:tube(ring, 0.1, 5, K.ink)
		for _, s in { -1, 1 } do
			local at = CN(s * 0.33, 0.88, -0.62) * CA(rad(-90), 0, 0) * CA(0, 0, rad(-s * 14))
			b:lathe(
				{ Vector2.new(0, 0), Vector2.new(0.34, 0), Vector2.new(0.34, 0.2), Vector2.new(0.26, 0.26) },
				12,
				at,
				K.brass
			)
			b:lathe({ Vector2.new(0.26, 0.2), Vector2.new(0.24, 0.3), Vector2.new(0, 0.34) }, 12, at, K.sky)
			b:blob(V(0.1, 0.1, 0.06), 1, at * CN(-0.08, 0.34, -0.08), K.cream)
		end
	else
		for _, s in { -1, 1 } do
			b:blob(V(0.3, 0.14, 0.14), 1, CN(s * 0.3, 0.86, -0.7) * CA(0, 0, rad(-s * 14)), K.cream)
		end
	end
	if l.beard then
		b:blob(V(1.1, 1.05, 0.7), 1, CN(0, 0.12, -0.46), l.hair, function(d)
			return if d.Y < 0 then 1.15 - 0.2 * math.abs(d.X) else 0.8
		end)
	else
		Ink.beam(b, V(-0.16, 0.36, -0.72), V(0.18, 0.4, -0.72), 0.07, 0.07, K.plumDeep)
	end
	if l.hat ~= "hood" and l.hat ~= "crown" then
		b:blob(V(1.62, 1.3, 1.3), 1, CN(0, 0.78, 0.22), l.hair)
	end
	local c = l.hatColor
	if l.hat == "tricorne" then
		b:blob(V(1.62, 1.15, 1.6), 2, CN(0, 1.42, 0.02), c)
		local from = #b.p + 1
		b:lathe({
			Vector2.new(0.7, 1.3),
			Vector2.new(1.2, 1.28),
			Vector2.new(1.66, 1.3),
			Vector2.new(1.72, 1.38),
			Vector2.new(1.62, 1.44),
			Vector2.new(1.2, 1.4),
			Vector2.new(0.7, 1.44),
		}, 30, nil, { c, c, c, l.trim, l.trim, c, c })
		curl(b, from, function(p)
			local r = math.sqrt(p.X * p.X + p.Z * p.Z)
			local a = math.atan2(p.X, -p.Z)
			local lift = (0.5 - 0.5 * math.cos(a * 3)) ^ 1.4
			local f = math.max(0, r - 0.75)
			return V(p.X * (1 - 0.3 * lift * f), p.Y + lift * f * 0.95 - f * 0.1, p.Z * (1 - 0.3 * lift * f))
		end)
		b:blob(V(0.42, 0.42, 0.16), 1, CN(0.52, 1.72, -0.72) * CA(0, rad(-30), 0), l.trim)
		-- plume
		local plume = {
			V(0.7, 1.7, -0.3),
			V(1.05, 2.4, 0.1),
			V(1.0, 2.75, 0.75),
			V(0.7, 2.6, 1.35),
		}
		b:tube(Mesh.curve(plume, 4), function(t)
			return 0.1 + math.sin(t * math.pi) * 0.2
		end, 6, l.scarf)
	elseif l.hat == "bandana" then
		b:blob(V(1.7, 1.2, 1.66), 2, CN(0, 1.12, 0.04), c, function(d)
			return if d.Y < -0.1 then 0.72 else 1
		end)
		b:blob(V(0.36, 0.32, 0.32), 1, CN(0.5, 1.1, 0.8), c)
		Ink.beam(b, V(0.55, 1.05, 0.85), V(0.95, 0.4, 1.15), 0.3, 0.08, c)
		Ink.beam(b, V(0.5, 1.05, 0.88), V(0.5, 0.25, 1.2), 0.28, 0.08, c)
		for i = -1, 1 do
			b:blob(V(0.18, 0.18, 0.1), 1, CN(i * 0.4, 1.38, -0.7 + math.abs(i) * 0.1), l.trim)
		end
	elseif l.hat == "wide" then
		b:lathe(
			{ Vector2.new(0.86, 1.2), Vector2.new(0.8, 1.7), Vector2.new(0.6, 2.05), Vector2.new(0, 2.1) },
			16,
			nil,
			c
		)
		b:lathe({ Vector2.new(0.9, 1.26), Vector2.new(0.9, 1.5), Vector2.new(0.84, 1.52) }, 16, nil, l.trim)
		local from = #b.p + 1
		b:lathe({
			Vector2.new(0.6, 1.2),
			Vector2.new(1.3, 1.16),
			Vector2.new(1.9, 1.2),
			Vector2.new(1.86, 1.3),
			Vector2.new(0.6, 1.32),
		}, 26, nil, c)
		curl(b, from, function(p)
			local r = math.sqrt(p.X * p.X + p.Z * p.Z)
			return p + V(0, math.max(0, r - 0.8) * (math.abs(p.X) / 1.9 * 0.42 - 0.18), 0)
		end)
	elseif l.hat == "cap" then
		b:blob(V(1.72, 0.96, 1.72), 2, CN(-0.1, 1.42, 0.06) * CA(0, 0, rad(7)), c)
		b:loft({ up(1.1, 1.62, 1.6, 16), up(1.36, 1.64, 1.62, 16) }, l.trim)
		b:blob(V(0.3, 0.3, 0.3), 1, CN(-0.16, 1.92, 0.06), l.trim)
	elseif l.hat == "hood" then
		b:blob(V(1.86, 1.9, 1.7), 2, CN(0, 0.86, 0.26), c, function(d)
			return if d.Y > 0.5 then 1 + 0.18 * (d.Y - 0.5) else 1
		end)
		b:loft({ up(-0.05, 1.5, 1.44, 14, -0.1), up(0.58, 1.56, 1.6, 14, -0.1) }, l.scarf)
		b:blob(V(0.34, 0.34, 0.12), 1, CN(0, 1.52, -0.52), l.trim)
		for _, s in { -1, 1 } do
			b:tube(Mesh.curve({ V(s * 0.7, 1.5, 0.1), V(s * 1.15, 1.75, 0), V(s * 1.3, 2.3, -0.15) }, 3), function(t)
				return 0.2 * (1 - t) + 0.02
			end, 6, l.trim)
		end
	else
		for i = 0, 6 do
			local a = i / 7 * math.pi * 2
			local h = if i % 2 == 0 then 1.5 else 0.95
			b:lathe(
				{ Vector2.new(0, 0), Vector2.new(0.24, 0.2), Vector2.new(0.17, h * 0.7), Vector2.new(0, h) },
				5,
				CN(math.sin(a) * 0.58, 1.1, math.cos(a) * 0.58) * CA(math.cos(a) * 0.3, 0, -math.sin(a) * 0.3),
				c
			)
		end
	end
	return Ink.done(b, { line = 0.05, name = "Head", low = 0.84 })
end

-- origin: the hip
local function leg(l: Look): MeshPart?
	local b = Mesh.new()
	b:loft({ up(-1.15, 0.66, 0.7, 10), up(-0.4, 0.86, 0.9, 10), up(0.1, 0.84, 0.86, 10) }, l.trouser)
	b:loft({
		up(-2.28, 0.8, 1.2, 10, -0.2, 3),
		up(-1.95, 0.8, 1.16, 10, -0.18, 3),
		up(-1.66, 0.66, 0.74, 10),
		up(-1.0, 0.9, 0.94, 10),
		up(-0.86, 0.9, 0.94, 10),
	}, K.ink)
	b:loft({ up(-1.06, 1, 1.04, 10), up(-0.84, 1, 1.04, 10) }, l.trim)
	return Ink.done(b, { line = 0.05, name = "Leg" })
end

-- origin: the shoulder
local function arm(l: Look, blade: boolean): MeshPart?
	local b = Mesh.new()
	b:loft({ up(-1.36, 0.62, 0.62, 10), up(-0.7, 0.62, 0.64, 10), up(0.12, 0.72, 0.76, 10) }, l.coat)
	b:loft({ up(-1.5, 0.84, 0.84, 10), up(-1.12, 0.78, 0.78, 10) }, l.trim)
	b:blob(V(0.6, 0.62, 0.66), 1, CN(0, -1.7, 0), K.woodDark)
	if blade then
		-- a broad curved cutlass, held forward
		local pts = {}
		for i = 0, 6 do
			local t = i / 6
			pts[i + 1] = V(0, -1.74 + t * t * 0.62, -0.3 - t * 2.5)
		end
		for i = 1, 6 do
			local w = if i < 5 then 0.42 else 0.42 - (i - 4) * 0.12
			Ink.beam(b, pts[i], pts[i + 1], 0.09, w, K.cream)
		end
		b:box(V(0.24, 0.76, 0.18), 0.06, CN(0, -1.7, -0.36), K.brass)
	end
	return Ink.done(b, { line = 0.05, name = "Arm" })
end

-- origin: where the scarf leaves the neck; flies along +Z
local function tail(l: Look): MeshPart?
	local b = Mesh.new()
	local path = {}
	for i = 0, 8 do
		local t = i / 8
		path[i + 1] = Mesh.ring(
			CN(math.sin(t * 5) * 0.16, math.sin(t * 6) * 0.2 - t * 0.3, t * 2.7) * CA(0, rad(180), 0),
			0.34 + t * 0.4,
			0.1,
			6,
			4
		)
	end
	b:loft(path, l.scarf)
	return Ink.done(b, { line = 0.045, name = "Tail" })
end

local t: { [string]: MeshPart } = {}

function Corsairs.jobs(): { [string]: () -> MeshPart? }
	local out: { [string]: () -> MeshPart? } = {}
	for id, l in LOOKS do
		out["c_coat_" .. id] = function()
			return coat(l)
		end
		out["c_head_" .. id] = function()
			return head(l)
		end
		out["c_leg_" .. id] = function()
			return leg(l)
		end
		out["c_arm_" .. id] = function()
			return arm(l, false)
		end
		if l.blade then
			out["c_blade_" .. id] = function()
				return arm(l, true)
			end
		end
		out["c_tail_" .. id] = function()
			return tail(l)
		end
	end
	return out
end

type Piece = { part: MeshPart, offset: CFrame }
type Doll = {
	pieces: { Piece },
	folder: Folder,
	look: string,
	phase: number,
	speed: number,
	slash: number,
	air: number,
	face: number,
	scale: number,
	seed: number,
	cf: CFrame,
	alive: boolean,
}

local world = Instance.new("Folder")
world.Name = "Corsairs"

local function newDoll(look: string, scale: number): Doll?
	local l = LOOKS[look] or LOOKS.captain
	local names = { "coat", "head", "leg", "leg", "arm", if l.blade then "blade" else "arm", "tail" }
	local pieces: { Piece } = {}
	local folder = Instance.new("Folder")
	folder.Name = look
	for i, n in names do
		local tpl = t["c_" .. n .. "_" .. look]
		if not tpl then
			folder:Destroy()
			return nil
		end
		local p = tpl:Clone()
		p.Size *= scale
		p.CastShadow = i <= 2
		p.Parent = folder
		local off = (tpl:GetAttribute("Offset") :: Vector3?) or Vector3.zero
		pieces[i] = { part = p, offset = CN(off * scale) }
	end
	return {
		pieces = pieces,
		folder = folder,
		look = look,
		phase = math.random() * 6,
		speed = 0,
		slash = 1,
		air = 0,
		face = 0,
		scale = scale,
		seed = math.random() * 10,
		cf = CFrame.identity,
		alive = true,
	}
end

local parts: { BasePart } = {}
local frames: { CFrame } = {}
local count = 0
local function put(p: Piece, cf: CFrame)
	count += 1
	parts[count] = p.part
	frames[count] = cf * p.offset
end

-- Poses a doll with its feet at cf (facing -Z).
local function pose(d: Doll, cf: CFrame, now: number)
	local k = d.scale
	local run = math.clamp(d.speed / 14, 0, 1)
	local s = math.sin(d.phase)
	local bob = math.abs(math.cos(d.phase)) * 0.22 * run + math.sin(now * 2 + d.seed) * 0.03
	local lean = -0.2 * run
	local sway = s * 0.07 * run
	local base = cf * CN(0, bob * k, 0)
	local torso = base * CA(lean, sway, s * 0.04 * run)
	put(d.pieces[1], torso)
	local look = math.sin(now * 0.7 + d.seed * 3) * 0.28 * (1 - run)
	put(d.pieces[2], torso * CN(0, 4.62 * k, 0) * CA(-lean * 0.8 + math.sin(now * 1.3 + d.seed) * 0.03, look - sway, 0))
	local swing = s * 0.95 * run
	local tuck = d.air
	put(d.pieces[3], base * CN(-0.42 * k, 2.3 * k, 0) * CA(swing * (1 - tuck) + tuck * 0.9, 0, -0.03))
	put(d.pieces[4], base * CN(0.42 * k, 2.3 * k, 0) * CA(-swing * (1 - tuck) - tuck * 0.5, 0, 0.03))
	put(d.pieces[5], torso * CN(-1.02 * k, 4.12 * k, 0) * CA(-swing * 0.8 + tuck * 2.2, 0, -0.16 - tuck * 0.5))
	local a = CA(swing * 0.8 + tuck * 1.6, 0, 0.16)
	if d.slash < 1 then
		-- wind up over the shoulder, then through and across
		local f = d.slash
		local e = if f < 0.22 then f / 0.22 else 1 - ((f - 0.22) / 0.78) ^ 0.35
		a = CA(0.4 + e * 2.3, -0.9 + e * 1.3, 0.2)
	end
	put(d.pieces[6], torso * CN(1.02 * k, 4.12 * k, 0) * a)
	put(
		d.pieces[7],
		torso
			* CN(0.3 * k, 4.6 * k, 0.5 * k)
			* CA(-0.5 + run * 0.5 + math.sin(now * 5 + d.seed) * 0.12, math.sin(now * 3.1 + d.seed) * 0.3 - 0.25, 0)
	)
end

local portraitCache: { [string]: Model } = {}

-- A still figure for a comic panel, built once per look and cloned on demand.
function Corsairs.portrait(name: string): Model?
	local key = if LOOKS[name] then name else "captain"
	local cached = portraitCache[key]
	if cached then
		return cached:Clone()
	end
	local d = newDoll(key, 1)
	if not d then
		return nil
	end
	count = 0
	pose(d, CFrame.identity, d.seed)
	local m = Instance.new("Model")
	for i = 1, count do
		parts[i].CFrame = frames[i]
		parts[i].Parent = m
	end
	count = 0
	d.folder:Destroy()
	portraitCache[key] = m
	return m:Clone()
end

function Corsairs.warmPortraits(names: { string })
	for _, name in names do
		local m = Corsairs.portrait(name)
		if m then
			m:Destroy()
		end
	end
end

local PLATE = { raider = "skull", guardian = "skull" }
local function plate(root: BasePart, name: string, team: string, height: number): (BillboardGui, (number) -> ())
	local bill = Instance.new("BillboardGui")
	bill.Name = "Plate"
	bill.Adornee = root
	bill.LightInfluence = 0
	bill.Size = UDim2.fromOffset(220, 58)
	bill.StudsOffsetWorldSpace = V(0, height, 0)
	bill.MaxDistance = if PLATE[team] then 160 else 46
	local C = Theme.C
	local bar: Frame? = nil
	if PLATE[team] then
		local back = Theme.frame(bill, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromOffset(104, 14),
			BackgroundTransparency = 0,
			BackgroundColor3 = C.ink,
		})
		local fill = Theme.frame(back, {
			Position = UDim2.fromOffset(3, 3),
			Size = UDim2.new(1, -6, 1, -6),
			BackgroundTransparency = 0,
			BackgroundColor3 = C.coral,
		})
		bar = fill
	else
		local short = (name:gsub(" %(bot%)", ""))
		local l = Theme.text(bill, short, 19, C.cream, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.new(1, 0, 0, 30),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		Theme.stroke(l, 3.5, C.ink)
	end
	bill.Parent = world
	return bill,
		function(f: number)
			local b = bar
			if b then
				b.Size = UDim2.new(math.clamp(f, 0, 1), if f >= 1 then -6 else -3, 1, -6)
			end
		end
end

local MATES = { "Kesk", "Veyla", "Orrin" }
local HUB: { [string]: string } = {
	["Shipwright Hal"] = "Kesk",
	["Drifting Merchant"] = "trader",
	["Postmaster Vey"] = "Orrin",
	["Harbor Master"] = "mate",
	["Corsair Mara (bot)"] = "Veyla",
	["Corsair Dax (bot)"] = "mate",
}

type Live = { doll: Doll, step: (dt: number) -> CFrame?, stepped: boolean, checkAt: number }
local live: { [any]: Live } = {}
local swings: { [Player]: Doll } = {}

function Corsairs.slash(player: Player)
	local d = swings[player]
	if d then
		d.slash = 0
	end
end

-- deck that a root rides, drawn where its walker is drawn
local function drawn(base: BasePart): CFrame
	local ship = base.Parent
	local rig = ship and Walkers.rigs[ship]
	if rig then
		return rig.body
	end
	return base.CFrame
end

local function dressFigure(model: Instance, keep: Dress.Keep)
	local root = model:WaitForChild("Root", 10)
	if not root or not root:IsA("BasePart") then
		return
	end
	local weld = root:WaitForChild("Weld", 10)
	if not weld or not weld:IsA("Weld") or not weld.Part0 then
		return
	end
	local team = tostring(model:GetAttribute("Team") or "crew")
	local name = tostring(model:GetAttribute("Title") or "")
	local scale = root.Size.X / 2
	local look = if LOOKS[team] then team else HUB[name]
	if not look then
		look = MATES[#name % 3 + 1]
	end
	local d = newDoll(look, scale)
	if not d then
		return
	end
	d.folder.Parent = world
	keep(d.folder)
	local bill, setHp = plate(root, name, team, 4.6 * scale)
	keep(bill)
	setHp((model:GetAttribute("Hp") :: number?) or 1)
	keep(model:GetAttributeChangedSignal("Hp"):Connect(function()
		setHp((model:GetAttribute("Hp") :: number?) or 1)
	end))
	local function seat(): (Vector3, number)
		local c0 = weld.C0
		local _, y = c0:ToEulerAnglesYXZ()
		return V(c0.X, c0.Y - 3.2 * scale, c0.Z), y
	end
	local pos, face = seat()
	local hitAt = 0
	live[model] = {
		doll = d,
		stepped = false,
		checkAt = 0,
		step = function(dt: number): CFrame?
			local base = weld.Part0
			if not base or not root:IsDescendantOf(workspace) then
				return nil
			end
			local goal, want = seat()
			local dead = model:GetAttribute("Dead") == true
			local flat = V(goal.X - pos.X, 0, goal.Z - pos.Z)
			local move = flat * math.min(1, dt * 9)
			d.speed += (math.min(16, move.Magnitude / math.max(dt, 0.001)) - d.speed) * math.min(1, dt * 10)
			pos = V(pos.X + move.X, base.Size.Y / 2, pos.Z + move.Z)
			face += math.atan2(math.sin(want - face), math.cos(want - face)) * math.min(1, dt * 10)
			local cf = drawn(base) * CN(pos) * CA(0, face, 0)
			if dead then
				hitAt = math.min(1, hitAt + dt * 3)
				cf *= CN(0, hitAt * (1 - hitAt) * 5, hitAt * 3) * CA(hitAt * 1.5, 0, 0)
			end
			return cf
		end,
	}
	keep(function()
		live[model] = nil
	end)
end

-- Players: hide the avatar, drive a captain from the humanoid.
local function dressPlayer(player: Player, char: Model)
	local hrp = char:WaitForChild("HumanoidRootPart", 10)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hrp or not hrp:IsA("BasePart") or not hum or not hum:IsA("Humanoid") then
		return
	end
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	local d = newDoll(if player == Players.LocalPlayer then "captain" else "mate", 0.92)
	if not d then
		return
	end
	local function hide(x: Instance)
		if x:IsA("BasePart") or x:IsA("Decal") then
			x.Transparency = 1
			if x:IsA("BasePart") then
				x.CastShadow = false
			end
		elseif x:IsA("ParticleEmitter") then
			x.Enabled = false
		end
	end
	for _, x in char:GetDescendants() do
		hide(x)
	end
	local c = char.DescendantAdded:Connect(function(x)
		task.defer(hide, x)
	end)
	d.folder.Parent = world
	swings[player] = d
	local bill: BillboardGui? = nil
	if player ~= Players.LocalPlayer then
		bill = plate(hrp, player.DisplayName, "player", 4.4)
	end
	live[char] = {
		doll = d,
		stepped = false,
		checkAt = 0,
		step = function(dt: number): CFrame?
			if not char:IsDescendantOf(workspace) then
				live[char] = nil
				c:Disconnect()
				d.folder:Destroy()
				if bill then
					bill:Destroy()
				end
				return nil
			end
			local ride = char:GetAttribute("Riding") == true
			local floor = hum:GetState()
			local flying = floor == Enum.HumanoidStateType.Freefall or floor == Enum.HumanoidStateType.Jumping
			local want = if ride then 0 else hum.MoveDirection.Magnitude * hum.WalkSpeed
			d.speed += (want - d.speed) * math.min(1, dt * 10)
			d.air += ((if flying and not ride then 1 else 0) - d.air) * math.min(1, dt * 10)
			local feet = hrp.CFrame * CN(0, -hum.HipHeight - hrp.Size.Y / 2, 0)
			-- Ashore the floor is flat and the drawn sand is not: the boots stand on what you see.
			local sand = Dunes.height(feet.X, feet.Z)
			local under = sand - feet.Y
			return if under > 0 and under < 6 then feet + Vector3.new(0, under, 0) else feet
		end,
	}
end

function Corsairs.start(all: { [string]: MeshPart })
	for name, part in all do
		if name:sub(1, 2) == "c_" then
			t[name] = part
		end
	end
	world.Parent = workspace
	Dress.on("Figure", dressFigure)
	local function onPlayer(p: Player)
		p.CharacterAdded:Connect(function(char)
			dressPlayer(p, char)
		end)
		if p.Character then
			task.spawn(dressPlayer, p, p.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	RunService:BindToRenderStep("Corsairs", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local now = os.clock()
		local eye = cam.CFrame.Position
		count = 0
		for _, l in live do
			local d = l.doll
			if l.stepped and (d.cf.Position - eye).Magnitude > 480 and now < l.checkAt then
				continue
			end
			local cf = l.step(dt)
			if cf then
				l.stepped = true
				d.cf = cf
				local dist = (cf.Position - eye).Magnitude
				if dist > 480 then
					l.checkAt = now + 0.4
					continue
				end
				d.phase += dt * (4 + d.speed * 0.62) * math.min(1, d.speed / 2)
				d.slash = math.min(1, d.slash + dt * 3)
				if dist < 420 then
					pose(d, cf, now)
				end
			end
		end
		if count > 0 then
			for i = #parts, count + 1, -1 do
				parts[i] = nil
				frames[i] = nil
			end
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Corsairs
