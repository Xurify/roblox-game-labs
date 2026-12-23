--!strict
--!native
-- Desert: dune tiles that follow the crests exactly, streamed around the camera, plus rock formations,
-- bones and cactus scattered in composed clusters.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Hulls = require(script.Parent.Hulls)
local Ink = require(script.Parent.Ink)
local Dunes = require(ReplicatedStorage.Shared.Sim.Dunes)

local Desert = {}
local V, C, K = Vector3.new, Color3.fromRGB, Ink.C

export type Mood = { lit: Color3, crest: Color3, slip: Color3, low: Color3, rock: Color3, rock2: Color3 }
Desert.moods = {
	port = {
		lit = C(244, 146, 98),
		crest = C(255, 184, 124),
		slip = C(168, 86, 104),
		low = C(226, 118, 92),
		rock = C(222, 116, 88),
		rock2 = C(255, 196, 138),
	},
	shallows = {
		lit = C(246, 150, 100),
		crest = C(255, 188, 126),
		slip = C(166, 84, 106),
		low = C(226, 116, 94),
		rock = C(216, 104, 84),
		rock2 = C(255, 190, 134),
	},
	glassreach = {
		lit = C(108, 196, 186),
		crest = C(196, 240, 214),
		slip = C(74, 96, 148),
		low = C(80, 164, 172),
		rock = C(226, 128, 142),
		rock2 = C(255, 206, 190),
	},
	deep = {
		lit = C(196, 84, 88),
		crest = C(255, 164, 96),
		slip = C(84, 42, 86),
		low = C(156, 62, 86),
		rock = C(98, 52, 92),
		rock2 = C(224, 112, 88),
	},
} :: { [string]: Mood }

local CENTERS = {
	{ id = "port", x = 50 },
	{ id = "shallows", x = 4200 },
	{ id = "glassreach", x = 8600 },
	{ id = "deep", x = 13000 },
}
function Desert.regionAt(x: number): string
	local best, d = "port", math.huge
	for _, c in CENTERS do
		if math.abs(c.x - x) < d then
			best, d = c.id, math.abs(c.x - x)
		end
	end
	return best
end

-- Tiles --------------------------------------------------------------------------------------------
local LEN, STEPS, ROWS = 520, 26, 4
local folder: Folder
local tiles: { [string]: MeshPart | boolean } = {}
local TS = { 0, 0.05, 0.12, 0.2, 0.3, 0.301, 0.46, 0.62, 0.77, 0.89, 0.965, 1 }

local function buildTile(ci: number, ki: number, mood: Mood): MeshPart?
	local b = Mesh.new()
	for k = ki * ROWS, ki * ROWS + ROWS - 1 do
		local rows: { { number } } = {}
		for r, t in TS do
			Mesh.breathe()
			local row = {}
			for s = 0, STEPS do
				local c = ci * LEN + s / STEPS * LEN
				local a, e = Dunes.crest(k, c), Dunes.crest(k + 1, c)
				local w = a + (e - a) * t
				local x, z = Dunes.fromCrest(c, w)
				local h = Dunes.profile(math.min(t, 1), Dunes.crestHeight(k, c), Dunes.crestHeight(k + 1, c))
				local swell = Dunes.swell(x, z)
				local col: Color3
				if r <= 5 then
					col = mood.slip:Lerp(mood.low, (t / 0.3) ^ 3 * 0.35)
				else
					local u = (t - 0.3) / 0.7
					col = mood.low:Lerp(mood.lit, math.clamp(u * 1.6, 0, 1))
					if u > 0.93 then
						col = mood.crest
					end
				end
				row[s + 1] = b:vert(V(x, Dunes.FLOOR + h * swell, z), col)
			end
			rows[r] = row
		end
		for r = 1, #rows - 1 do
			if r == 5 then
				continue
			end
			for s = 1, STEPS do
				b:quad(rows[r][s], rows[r + 1][s], rows[r + 1][s + 1], rows[r][s + 1])
			end
		end
		-- the inked crest: a thin ribbon that swells and fades, broken now and then
		for _, line in { { 0.0, 0.62, 1 }, { 0.72, 0.26, 2 }, { 0.5, 0.2, 3 } } do
			local t, r, kind = line[1], line[2], line[3]
			local prev: { number }? = nil
			for s = 0, STEPS * 2 do
				if s % 16 == 0 then
					Mesh.breathe()
				end
				local c = ci * LEN + s / (STEPS * 2) * LEN
				local n = math.noise(c / 90, k * 1.7 + kind * 9, 2)
				local wd = r * (0.55 + n * 1.5)
				if kind > 1 and n < 0.08 then
					wd = 0
				end
				local a, e = Dunes.crest(k, c), Dunes.crest(k + 1, c)
				local x, z = Dunes.fromCrest(c, a + (e - a) * t)
				local swell = Dunes.swell(x, z)
				wd *= 0.6 + swell * 0.7
				if wd <= 0.05 then
					prev = nil
					continue
				end
				local h = Dunes.profile(t, Dunes.crestHeight(k, c), Dunes.crestHeight(k + 1, c))
				local y = Dunes.FLOOR + h * swell
				local col = if kind == 1 then K.ink else mood.slip
				local cur = {
					b:vert(V(x, y + 0.02, z) + V(0.35, 0, -0.93) * wd, col),
					b:vert(V(x, y + wd * (if kind == 1 then 0.9 else 0.12), z), col),
					b:vert(V(x, y - (if kind == 1 then 0.3 else -0.02), z) + V(-0.35, 0, 0.93) * wd, col),
				}
				if prev then
					b:quad(prev[1], prev[2], cur[2], cur[1])
					b:quad(prev[2], prev[3], cur[3], cur[2])
				end
				prev = cur
			end
		end
	end
	return b:build({ smooth = 24, name = "Dune", material = Enum.Material.Sand })
end

-- Formations ---------------------------------------------------------------------------------------
Desert.t = {} :: { [string]: MeshPart }

local function mesa(seed: number, w: number, h: number): () -> MeshPart?
	return function()
		local b = Mesh.new()
		local bands = 9
		local rings, cols = {}, {}
		for i = 0, bands * 2 + 1 do
			local lvl = math.floor(i / 2)
			local t = lvl / bands
			local y = (if i % 2 == 0 then t else t + 0.93 / bands) * h
			local grow = 1 - 0.34 * t ^ 0.7 + 0.09 * math.noise(lvl * 1.3, seed) + (if i % 2 == 0 then 0.03 else 0)
			if t < 0.15 then
				grow += 0.3 * (1 - t / 0.15)
			end
			local ring = {}
			for s = 0, 17 do
				local a = -s / 18 * math.pi * 2
				local n = 1 + 0.42 * math.noise(math.cos(a) * 1.3 + seed, math.sin(a) * 1.3, lvl * 0.12)
				table.insert(ring, V(math.cos(-a) * w * grow * n, y, -math.sin(-a) * w * 0.72 * grow * n))
			end
			table.insert(rings, ring)
			table.insert(cols, if lvl % 3 == 1 then C(255, 255, 255) else C(214, 196, 200))
		end
		b:loft(rings, cols)
		return Ink.done(b, { line = 0.7, smooth = 30, low = 0.8, high = 1.05, name = "Mesa" })
	end
end

local function arch(): MeshPart?
	local b = Mesh.new()
	local path =
		Mesh.curve({ V(-44, -8, 0), V(-38, 26, 2), V(-16, 54, 0), V(14, 56, -2), V(34, 34, 0), V(38, -8, 3) }, 7)
	b:tube(path, function(t: number)
		return 9 + 6 * math.abs(t - 0.45) * 2 + 2.4 * math.noise(t * 9, 2.2)
	end, 12, C(255, 255, 255))
	b:blob(V(26, 12, 22), 2, CFrame.new(-46, -2, 0), C(226, 210, 212), Mesh.rough(0.16, 1.6, 2))
	b:blob(V(34, 16, 26), 2, CFrame.new(42, -2, 2), C(226, 210, 212), Mesh.rough(0.16, 1.6, 7))
	return Ink.done(b, { line = 0.6, smooth = 34, name = "Arch" })
end

local function rock(seed: number): () -> MeshPart?
	return function()
		local b = Mesh.new()
		b:blob(V(12, 9, 10), 2, CFrame.new(0, 1, 0), C(255, 255, 255), Mesh.rough(0.24, 1.3, seed))
		b:blob(V(6, 5, 6), 1, CFrame.new(8, 0, 3), C(220, 206, 210), Mesh.rough(0.2, 1.3, seed + 4))
		return Ink.done(b, { line = 0.22, smooth = 20, name = "Rock" })
	end
end

local function cactus(kind: number): () -> MeshPart?
	return function()
		local b = Mesh.new()
		local function limb(pts: { Vector3 }, r: number)
			b:tube(Mesh.curve(pts, 5), function(t: number)
				return r * (if t > 0.85 then math.sqrt(math.max(0.06, 1 - ((t - 0.85) / 0.16) ^ 2)) else 1)
			end, 10, K.leaf)
		end
		if kind == 1 then
			limb({ V(0, -1, 0), V(0.2, 6, 0), V(0, 15, 0) }, 1.5)
			limb({ V(0.6, 6, 0), V(3.6, 6.4, 0), V(4, 8, 0), V(4, 12, 0) }, 1)
			limb({ V(-0.6, 4, 0), V(-3.2, 4.6, 0.3), V(-3.6, 6, 0.3), V(-3.5, 9, 0.3) }, 0.9)
			b:blob(V(1.6, 1.2, 1.6), 1, CFrame.new(0, 15.2, 0), K.coral)
			b:blob(V(1.1, 0.9, 1.1), 1, CFrame.new(4, 12.2, 0), K.saffron)
		else
			for i = 1, 5 do
				local a = i * 1.3
				b:blob(
					V(3.4, 3.8, 3.4) * (0.6 + i % 3 * 0.25),
					2,
					CFrame.new(math.cos(a) * 2.6, 1, math.sin(a) * 2.6),
					if i % 2 == 0 then K.leaf else K.leafDark
				)
				b:blob(
					V(0.9, 0.8, 0.9),
					1,
					CFrame.new(math.cos(a) * 2.6, 2.8 + i % 3 * 0.4, math.sin(a) * 2.6),
					if i % 2 == 0 then K.coral else K.saffron
				)
			end
		end
		return Ink.done(b, { line = 0.13, smooth = 40, name = "Cactus" })
	end
end

local function ribs(): MeshPart?
	local b = Mesh.new()
	b:tube(Mesh.curve({ V(0, -4, -54), V(0, 3, -30), V(0, 4, 0), V(0, 2, 34), V(0, -6, 60) }, 6), function(t: number)
		return 3 * (0.4 + math.sin(math.pi * t))
	end, 9, K.bone)
	for i = -4, 4 do
		local z = i * 11
		local s = 1 - math.abs(i) * 0.12
		for _, side in { -1, 1 } do
			if i == 2 and side == 1 then
				continue
			end
			b:tube(
				Mesh.curve({
					V(0, 4, z),
					V(side * 14 * s, 14 * s, z - 2),
					V(side * 21 * s, 30 * s, z - 3),
					V(side * 12 * s, 47 * s, z - 4),
				}, 5),
				function(t: number)
					return 2.1 * (1.1 - 0.85 * t)
				end,
				8,
				K.bone
			)
		end
	end
	-- skull
	b:blob(V(20, 14, 26), 2, CFrame.new(0, 4, -74) * CFrame.Angles(0.15, 0, 0), K.bone, Mesh.rough(0.06, 1.2, 3))
	b:blob(V(12, 7, 24), 2, CFrame.new(0, 0, -92) * CFrame.Angles(0.22, 0, 0), K.bone)
	for _, side in { -1, 1 } do
		b:blob(V(5, 6, 6), 2, CFrame.new(side * 7.6, 6, -80), K.ink)
		b:tube(
			Mesh.curve({ V(side * 8, 9, -68), V(side * 22, 16, -64), V(side * 30, 30, -72), V(side * 26, 40, -84) }, 6),
			function(t: number)
				return 2.6 * (1.05 - t)
			end,
			8,
			K.woodPale
		)
	end
	return Ink.done(b, { line = 0.34, smooth = 40, name = "Bones" })
end

local function crystal(): MeshPart?
	local b = Mesh.new()
	for i, s in
		{
			{ 0, 26, 0, 0.05 },
			{ 6, 17, 2, 0.4 },
			{ -6, 19, 1, -0.35 },
			{ 2, 13, -6, 0.1 },
			{ -3, 12, 6, -0.15 },
			{ 9, 9, -3, 0.7 },
		}
	do
		local cf = CFrame.new(s[1], -2, s[3]) * CFrame.Angles((i % 3 - 1) * 0.22, i, -s[4])
		local r = 1.5 + s[2] * 0.09
		b:lathe(
			{ Vector2.new(r * 0.7, 0), Vector2.new(r, s[2] * 0.72), Vector2.new(0, s[2]) },
			6,
			cf,
			{ C(120, 214, 220), C(190, 250, 236), C(255, 250, 230) }
		)
	end
	return Ink.done(b, { line = 0.26, smooth = 0, name = "Crystal", low = 0.9 })
end

local function spire(): MeshPart?
	local b = Mesh.new()
	for i, s in { { 0, 0, 92, 9 }, { 16, 6, 58, 7 }, { -15, 3, 70, 7 }, { 5, -13, 40, 6 } } do
		b:tube(
			Mesh.curve({ V(s[1], -10, s[2]), V(s[1] * 1.1, s[3] * 0.4, s[2]), V(s[1] * 0.9 + i, s[3], s[2] - 4) }, 6),
			function(t: number)
				return s[4] * (1.15 - t) * (1 + 0.22 * math.noise(t * 7, i * 3.3))
			end,
			9,
			C(255, 255, 255)
		)
	end
	return Ink.done(b, { line = 0.45, smooth = 26, name = "Spire" })
end

-- A signal mast somebody planted long ago: it leans, and its pennants still fly.
local function signal(): MeshPart?
	local b = Mesh.new()
	Ink.pole(b, V(0, -6, 0), V(0, 44, 0), 1.25, 0.55, K.woodPale, 8)
	Ink.pole(b, V(-9, 33, 0), V(9, 33, 0), 0.5, 0.5, K.woodDark, 7)
	b:lathe({ Vector2.new(0, 47), Vector2.new(1.5, 45.4), Vector2.new(0, 43.6) }, 8, nil, K.brass)
	for i, f in { { 40, 15, K.coral }, { 33.5, 12, K.saffron }, { 27, 9, K.teal } } do
		local y, l, col = f[1] :: number, f[2] :: number, f[3] :: Color3
		b:extrude({
			Vector2.new(0, y - 2.7),
			Vector2.new(l, y - 1.6 + i * 0.3),
			Vector2.new(l * 0.8, y),
			Vector2.new(l, y + 1.8),
			Vector2.new(0, y + 2.7),
		}, 0.5, 0.1, nil, col)
	end
	for _, side in { -1, 1 } do
		Ink.bunting(b, V(0, 41, 0), V(side * 24, 1, 13), 1.5, 7, 3, { K.cream, K.coral, K.sky })
		b:blob(V(5, 4, 5), 1, CFrame.new(side * 24, 0, 13), K.stoneShade, Mesh.rough(0.2, 1.3, side))
	end
	b:blob(V(12, 6, 11), 2, CFrame.new(0, -1, 0), K.stone, Mesh.rough(0.22, 1.2, 4))
	return Ink.done(b, { line = 0.3, smooth = 34, name = "SignalMast" })
end

-- What still stands on a buried ship: a snapped mast with a rag of sail.
local function stump(): MeshPart?
	local b = Mesh.new()
	Ink.pole(b, V(0, -2, 0), V(0, 24, 0), 1, 0.7, K.wood, 8)
	Ink.pole(b, V(-10, 17, -0.8), V(10, 19, -0.8), 0.4, 0.4, K.woodDark, 7)
	b:lathe({ Vector2.new(0.75, 23.4), Vector2.new(0.2, 26.5) }, 6, nil, K.woodPale)
	Ink.awning(b, V(-9, 17, -1), V(4, 18.3, -1), V(1, 6, 1.6), V(-8, 9, 1.6), -1.2, 5, K.cream, K.coral, 1.4)
	return Ink.done(b, { line = 0.2, smooth = 34, name = "Stump" })
end

-- Five palms leaning over a pool.
local function palms(): MeshPart?
	local b = Mesh.new()
	b:lathe(
		{ Vector2.new(25, -9), Vector2.new(27, 0.7), Vector2.new(20, 1.5), Vector2.new(18.5, 0.5) },
		20,
		CFrame.identity,
		{ K.leafDark, K.leaf, K.leaf, K.stoneShade }
	)
	b:lathe({ Vector2.new(19, 0.3), Vector2.new(19, 0.8), Vector2.new(0, 0.8) }, 20, nil, C(70, 206, 208))
	for i, p in { { 0.3, 20, 1 }, { 1.5, 26, 0.8 }, { 2.7, 17, 1.1 }, { 4.1, 23, 0.9 }, { 5.3, 15, 1 } } do
		local a, h, lean = p[1], p[2], p[3]
		local out = V(math.cos(a), 0, math.sin(a))
		local foot = out * 21
		local top = foot + out * (5 * lean) + V(0, h, 0)
		b:tube(Mesh.curve({ foot, foot + out * lean + V(0, h * 0.5, 0), top }, 4), function(t: number)
			return 1.15 - 0.5 * t
		end, 7, K.woodPale)
		for q = 1, 7 do
			local fa = q / 7 * math.pi * 2 + i
			local o = V(math.cos(fa), 0, math.sin(fa))
			local side = V(-o.Z, 0, o.X)
			local w = 1.5
			local rows: { { Vector3 } } = {}
			for s = 0, 4 do
				local t = s / 4
				local c = top + o * (11 * t) + V(0, 3.4 * t - 8.5 * t * t, 0)
				local hw = w * math.sin(math.pi * math.clamp(t * 0.85 + 0.14, 0, 1)) + 0.06
				table.insert(rows, { c + V(0, 0.25, 0), c + side * hw, c - V(0, 0.2, 0), c - side * hw })
			end
			b:loft(rows, if q % 2 == 0 then K.leaf else K.leafDark)
		end
		b:blob(V(2.6, 2, 2.6), 1, CFrame.new(top - V(0, 0.8, 0)), K.saffron)
	end
	return Ink.done(b, { line = 0.2, smooth = 40, name = "Oasis", low = 0.88 })
end

function Desert.jobs(): { [string]: () -> MeshPart? }
	return {
		signal = signal,
		stump = stump,
		palms = palms,
		hulk = Hulls.hull("corsair"),
		mesa1 = mesa(1.3, 62, 120),
		mesa2 = mesa(6.1, 40, 150),
		mesa3 = mesa(11.7, 96, 84),
		arch = arch,
		rock1 = rock(2),
		rock2 = rock(8.4),
		cactus1 = cactus(1),
		cactus2 = cactus(2),
		ribs = ribs,
		crystal = crystal,
		spire = spire,
	}
end

-- Tall rock standing in a walker's way sinks into the sand before the legs reach it: nobody ever sails
-- through stone, and the camera never ends up inside a mesa.
local tall: { [MeshPart]: number } = {}
local lastPart = Vector3.new(1e6, 0, 0)
function Desert.part(pos: Vector3)
	local jumped = (pos - lastPart).Magnitude > 200
	lastPart = pos
	for p, r in tall do
		if not p.Parent then
			tall[p] = nil
			continue
		end
		local d = V(p.Position.X - pos.X, 0, p.Position.Z - pos.Z).Magnitude
		if d < r + (if jumped then 130 else 58) then
			tall[p] = nil
			local down = p.CFrame - V(0, p.Size.Y + 12, 0)
			if jumped then
				p.CFrame = down
			else
				TweenService
					:Create(p, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = down })
					:Play()
				Desert.sank(p.Position)
			end
		end
	end
end

Desert.sank = (function() end) :: (Vector3) -> ()

-- Scatter: a handful of composed groups per 700-stud cell, chosen by hash so they never move.
local CELL = 700
type Square = { model: Model, gx: number, gz: number }
local cells: { [string]: Square } = {}

-- Rock that comes between the camera and the ship turns glassy, so the walker is never lost behind an arch.
-- Posts are the solid uprights in the part's own frame: x, radius.
type Veil = { posts: { Vector3 }, radius: number, amount: number }
local veils: { [MeshPart]: Veil } = {}
local activeVeils = 0

local function veil(p: MeshPart, name: string, scale: number)
	if name == "arch" then
		veils[p] = { posts = { V(-41 * scale, 0, 0), V(38 * scale, 0, 0) }, radius = 19 * scale, amount = 0 }
	else
		veils[p] = { posts = { Vector3.zero }, radius = math.min(p.Size.X, p.Size.Z) * 0.48, amount = 0 }
	end
end

local function unveil(dt: number)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local from, to = cam.CFrame.Position, cam.Focus.Position
	local flat = V(to.X - from.X, 0, to.Z - from.Z)
	local len = flat.Magnitude
	local live = len > 8 and len < 170
	if not live and activeVeils == 0 then
		return
	end
	for p, v in veils do
		if not p.Parent then
			if v.amount > 0 then
				activeVeils -= 1
			end
			veils[p] = nil
			continue
		end
		local want = 0
		local at = p.Position
		if live and math.abs(at.X - from.X) < 400 and math.abs(at.Z - from.Z) < 400 then
			for _, post in v.posts do
				local w = p.CFrame * post
				local rel = V(w.X - from.X, 0, w.Z - from.Z)
				local t = math.clamp(rel:Dot(flat) / (len * len), 0, 1)
				local top = at.Y + p.Size.Y / 2
				if (rel - flat * t).Magnitude < v.radius + 5 and top > from.Y + (to.Y - from.Y) * t - 6 then
					want = 0.82
				end
			end
		end
		if v.amount ~= want then
			local wasZero = v.amount == 0
			local step = dt * 4
			v.amount = if want > v.amount then math.min(want, v.amount + step) else math.max(want, v.amount - step)
			if wasZero and v.amount > 0 then
				activeVeils += 1
			elseif not wasZero and v.amount == 0 then
				activeVeils -= 1
			end
			p.LocalTransparencyModifier = v.amount
		end
	end
end

function Desert.put(
	name: string,
	x: number,
	z: number,
	yaw: number,
	scale: number,
	parent: Instance,
	tint: Color3?,
	sink: number?
): MeshPart?
	local t = Desert.t[name]
	if not t then
		return nil
	end
	local y = (Dunes.height(x, z)) - (sink or 0) * scale
	local p = Mesh.place(t, CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0), parent, scale)
	if tint then
		p.Color = tint
	end
	p.CastShadow = scale * p.Size.Y > 6
	if string.sub(name, 1, 4) == "mesa" or name == "spire" or name == "arch" or name == "ribs" then
		veil(p, name, scale)
	end
	if string.sub(name, 1, 4) == "mesa" or name == "spire" then
		tall[p] = math.max(p.Size.X, p.Size.Z) / 2
	end
	return p
end

local function clear(x: number, z: number): boolean
	if x > -200 and x < 620 and math.abs(z) < 380 then
		return false
	end
	-- leave the middle of each sea open to walk in
	for _, c in CENTERS do
		if c.id ~= "port" and math.abs(x - c.x) < 90 and math.abs(z) < 90 then
			return false
		end
	end
	return true
end

local function buildCell(cx: number, cz: number)
	local rng = Random.new(cx * 7919 + cz * 104729 + 17)
	local model = Instance.new("Model")
	model.Name = "Cell"
	local region = Desert.regionAt((cx + 0.5) * CELL)
	local mood = Desert.moods[region]
	local x0, z0 = cx * CELL, cz * CELL
	local function spot(): (number, number)
		return x0 + rng:NextNumber(60, CELL - 60), z0 + rng:NextNumber(60, CELL - 60)
	end
	local x, z = spot()
	if clear(x, z) then
		local pick = rng:NextInteger(1, 6)
		local tint = if rng:NextNumber() < 0.5 then mood.rock else mood.rock2:Lerp(mood.rock, 0.45)
		if pick <= 2 then
			Desert.put(
				"mesa" .. rng:NextInteger(1, 3),
				x,
				z,
				rng:NextNumber(0, 6),
				rng:NextNumber(0.8, 1.5),
				model,
				tint,
				4
			)
		elseif pick == 3 then
			Desert.put("arch", x, z, rng:NextNumber(0, 6), rng:NextNumber(1, 1.7), model, tint, 6)
		elseif pick == 4 then
			Desert.put("ribs", x, z, rng:NextNumber(0, 6), rng:NextNumber(0.8, 1.3), model, nil, 3)
		else
			Desert.put("spire", x, z, rng:NextNumber(0, 6), rng:NextNumber(0.8, 1.6), model, tint, 2)
		end
		for i = 1, 3 do
			local a = rng:NextNumber(0, 6.28)
			local r = rng:NextNumber(70, 130)
			Desert.put(
				"rock" .. (i % 2 + 1),
				x + math.cos(a) * r,
				z + math.sin(a) * r,
				a,
				rng:NextNumber(0.7, 2),
				model,
				mood.rock,
				1
			)
		end
	end
	for _ = 1, 2 do
		local gx, gz = spot()
		if clear(gx, gz) then
			for i = 1, rng:NextInteger(3, 5) do
				local a, r = rng:NextNumber(0, 6.28), rng:NextNumber(4, 34)
				local px, pz = gx + math.cos(a) * r, gz + math.sin(a) * r
				if region == "glassreach" then
					Desert.put("crystal", px, pz, a, rng:NextNumber(0.5, 1.5), model, nil, 0)
				else
					Desert.put(
						"cactus" .. (if i % 3 == 0 then 2 else 1),
						px,
						pz,
						a,
						rng:NextNumber(0.7, 1.6),
						model,
						nil,
						0.4
					)
				end
			end
			Desert.put("rock1", gx + 12, gz - 8, 1, rng:NextNumber(0.5, 1.1), model, mood.rock, 1)
		end
	end
	model.Parent = folder
	cells[cx .. "," .. cz] = { model = model, gx = cx, gz = cz }
end

-- Landmarks: one on every 300-stud square, so there is always something near to steer for. The kind steps
-- through the list along both axes: neighbours never match.
local MARK = 300
local MARKS = { "signal", "hulk", "palms", "ribs", "signal", "arch", "hulk", "stones" }
local marks: { [string]: Square } = {}
local OPENING_Z = -950 -- voyages start at z -1320 and walk north

local function buildMark(gx: number, gz: number)
	local rng = Random.new(gx * 92821 + gz * 68917 + 5)
	local model = Instance.new("Model")
	model.Name = "Landmark"
	marks[gx .. "," .. gz] = { model = model, gx = gx, gz = gz }
	local x = (gx + 0.5) * MARK + rng:NextNumber(-65, 65)
	local z = (gz + 0.5) * MARK + rng:NextNumber(-65, 65)
	local kind = MARKS[(gx * 3 + gz * 5) % #MARKS + 1]
	if not clear(x, z) then
		return
	end
	local mood = Desert.moods[Desert.regionAt(x)]
	-- the square every first course runs into gets one arch more, just beside the way
	for _, c in CENTERS do
		if c.id ~= "port" and gx == math.floor((c.x - 80) / MARK) and gz == math.floor(OPENING_Z / MARK) then
			Desert.put("arch", c.x - 80, OPENING_Z, 0.4, 0.75, model, mood.rock2, 6)
		end
	end
	local yaw = rng:NextNumber(0, 6.28)
	local function tilted(name: string, at: CFrame, scale: number, stands: boolean)
		local t = Desert.t[name]
		if t then
			local p = Mesh.place(t, at, model, scale)
			if stands then
				tall[p] = 14
				veil(p, name, scale)
			end
		end
	end
	local ground = CFrame.new(x, (Dunes.height(x, z)), z) * CFrame.Angles(0, yaw, 0)
	if kind == "signal" then
		local lean = CFrame.Angles(rng:NextNumber(0.1, 0.22), 0, rng:NextNumber(-0.16, 0.16))
		tilted("signal", ground * lean, rng:NextNumber(0.9, 1.6), true)
	elseif kind == "hulk" then
		local k = rng:NextNumber(1, 1.7)
		local at = ground * CFrame.new(0, -2.2 * k, 0) * CFrame.Angles(rng:NextNumber(0.2, 0.32), 0, 0.42)
		tilted("hulk", at, k, false)
		tilted("stump", at * CFrame.new(0, 0.5, -3 * k), k, true)
		Desert.put("rock2", x + 24 * k, z + 10, yaw, 0.8, model, mood.rock, 1)
	elseif kind == "palms" then
		-- water lies in a hollow: take the lowest sand nearby
		local bx, bz, low = x, z, math.huge
		for i = 0, 15 do
			local a, r = i * 2.4, 6 + i * 4.4
			local px, pz = x + math.cos(a) * r, z + math.sin(a) * r
			local h = (Dunes.height(px, pz))
			if h < low then
				bx, bz, low = px, pz, h
			end
		end
		Desert.put("palms", bx, bz, yaw, rng:NextNumber(0.9, 1.3), model, nil, -1)
	elseif kind == "ribs" then
		Desert.put("ribs", x, z, yaw, rng:NextNumber(0.5, 1), model, nil, 3)
	elseif kind == "arch" then
		Desert.put("arch", x, z, yaw, rng:NextNumber(0.45, 0.75), model, mood.rock2, 6)
	else
		for i = 1, 3 do
			local a = yaw + i * 2.1
			local r = 16 + i * 5
			local p =
				Desert.put("spire", x + math.cos(a) * r, z + math.sin(a) * r, a, 0.62 - i * 0.12, model, mood.rock, 2)
			if p then
				p.CastShadow = true
			end
		end
	end
	model.Parent = folder
end

-- Where the next voyage starts: its ground and its landmarks are laid while you are still ashore.
Desert.hold = nil :: Vector3?

local function within(sq: Square, px: number, pz: number, reach: number): boolean
	return math.max(math.abs(sq.gx - px), math.abs(sq.gz - pz)) <= reach
end

-- Builds the missing squares round a place, nearest first, at most `limit`. True when it built any.
local function fill(
	have: { [string]: Square },
	build: (number, number) -> (),
	pos: Vector3,
	size: number,
	rings: number,
	limit: number
): boolean
	local x0, z0 = math.floor(pos.X / size), math.floor(pos.Z / size)
	local made = 0
	for ring = 0, rings do
		for i = -ring, ring do
			for j = -ring, ring do
				if math.max(math.abs(i), math.abs(j)) == ring and not have[(x0 + i) .. "," .. (z0 + j)] then
					build(x0 + i, z0 + j)
					made += 1
					if made >= limit then
						return true
					end
				end
			end
		end
	end
	return made > 0
end

-- Clears one square that is far from the camera and from the next start. True when it did.
local function clearFar(have: { [string]: Square }, pos: Vector3, size: number, reach: number): boolean
	local hold = Desert.hold
	local px, pz = math.floor(pos.X / size), math.floor(pos.Z / size)
	local hx, hz = if hold then math.floor(hold.X / size) else 0, if hold then math.floor(hold.Z / size) else 0
	for key, sq in have do
		if not within(sq, px, pz, reach) and not (hold and within(sq, hx, hz, reach)) then
			sq.model:Destroy()
			have[key] = nil
			return true
		end
	end
	return false
end

-- Streaming ----------------------------------------------------------------------------------------
local TILE_R, CELL_R = 1500, 2300
local pending = 0

local HOLD_R = 1300
local span = ROWS * Dunes.SPACING
local settledTileKey: { [string]: string } = {}

-- Ask for the missing tiles round a place, nearest first. True when some close by are not there yet.
local function lay(slot: string, pos: Vector3, radius: number, limit: number): (boolean, number)
	local c, w = Dunes.toCrest(pos.X, pos.Z)
	local ci0, ki0 = math.floor(c / LEN), math.floor(w / span)
	local cellKey = ci0 .. "," .. ki0 .. "," .. radius
	if pending == 0 and settledTileKey[slot] == cellKey then
		return false, 0
	end
	local want: { { number } } = {}
	local bare = false
	local r = math.ceil(radius / LEN)
	for i = -r, r do
		for j = -r, r do
			local ci, ki = ci0 + i, ki0 + j
			local d = math.sqrt(((ci + 0.5) * LEN - c) ^ 2 + ((ki + 0.5) * span - w) ^ 2)
			local have = tiles[ci .. "," .. ki]
			if d < 620 and typeof(have) ~= "Instance" then
				bare = true
			end
			if d < radius and have == nil then
				table.insert(want, { d, ci, ki })
			end
		end
	end
	if #want == 0 then
		if pending == 0 and not bare then
			settledTileKey[slot] = cellKey
		end
		return bare, 0
	end
	settledTileKey[slot] = ""
	table.sort(want, function(a: { number }, b: { number }): boolean
		return a[1] < b[1]
	end)
	for i = 1, math.min(limit - pending, #want) do
		local ci, ki = want[i][2], want[i][3]
		local key = ci .. "," .. ki
		tiles[key] = false
		pending += 1
		task.spawn(function()
			local wx = Dunes.fromCrest((ci + 0.5) * LEN, (ki + 0.5) * span)
			local ok, part = pcall(buildTile, ci, ki, Desert.moods[Desert.regionAt(wx)])
			pending -= 1
			if ok and part then
				part.CastShadow = true
				part.CFrame = CFrame.new(part:GetAttribute("Offset") :: Vector3)
				part:SetAttribute("C", (ci + 0.5) * LEN)
				part:SetAttribute("W", (ki + 0.5) * span)
				part.Parent = folder
				tiles[key] = part
			elseif not ok then
				warn("[Desert] tile failed: " .. tostring(part))
			end
		end)
	end
	return bare, #want
end

-- The sand itself. True when the ground round the camera is complete.
local lastDropKey = ""
local function sweep(pos: Vector3, limit: number): boolean
	local tileLimit = if Mesh.calm then math.min(limit, 2) else limit
	local bare, missing = lay("cam", pos, TILE_R, tileLimit)
	-- ground missing right under the camera (a jump to another sea) gets a modest boost without stalling
	Mesh.budget = if bare then 0.008 else 0.003
	if bare and Mesh.calm and pending < 3 then
		lay("cam", pos, TILE_R, 3)
	end
	local hold = Desert.hold
	if hold and missing == 0 then
		lay("hold", hold, HOLD_R, 2)
	end
	local c, w = Dunes.toCrest(pos.X, pos.Z)
	local dropKey = math.floor(c / LEN)
		.. ","
		.. math.floor(w / span)
		.. "|"
		.. (if hold then math.floor(hold.X / LEN) .. "," .. math.floor(hold.Z / LEN) else "")
	if dropKey ~= lastDropKey then
		local hc, hw = 0, 0
		if hold then
			hc, hw = Dunes.toCrest(hold.X, hold.Z)
		end
		local dropped = 0
		for key, part in tiles do
			if typeof(part) == "Instance" then
				local pc, pw = part:GetAttribute("C") :: number, part:GetAttribute("W") :: number
				local held = hold ~= nil and math.sqrt((pc - hc) ^ 2 + (pw - hw) ^ 2) < HOLD_R + 300
				if not held and math.sqrt((pc - c) ^ 2 + (pw - w) ^ 2) > TILE_R + 900 and dropped < 2 then
					dropped += 1
					part:Destroy()
					tiles[key] = nil
				end
			end
		end
		if dropped == 0 then
			lastDropKey = dropKey
		end
	end
	return missing == 0
end

-- What stands on the sand. Once the game runs a pass does one job and stops: first the landmarks you are about
-- to walk past, then the far rocks, then the next start, and only then the clearing up.
local FAR = math.ceil(CELL_R / CELL)
local dressDoneKey = ""
local function dressSand(pos: Vector3, limit: number, laid: boolean)
	local hold = Desert.hold
	local key = math.floor(pos.X / MARK)
		.. ","
		.. math.floor(pos.Z / MARK)
		.. "|"
		.. math.floor(pos.X / CELL)
		.. ","
		.. math.floor(pos.Z / CELL)
		.. "|"
		.. (if laid then "1" else "0")
		.. "|"
		.. (if hold then math.floor(hold.X / MARK) .. "," .. math.floor(hold.Z / MARK) else "")
	if key == dressDoneKey then
		return
	end
	local n = if Mesh.calm then 1 else limit
	local didWork = fill(marks, buildMark, pos, MARK, 1, n)
		or fill(cells, buildCell, pos, CELL, 1, n)
		or fill(marks, buildMark, pos, MARK, 3, n)
		or (laid and hold ~= nil and fill(marks, buildMark, hold, MARK, 2, n))
		or (laid and hold ~= nil and fill(cells, buildCell, hold, CELL, 1, n))
		or fill(cells, buildCell, pos, CELL, FAR, n)
		or clearFar(marks, pos, MARK, 5)
		or clearFar(cells, pos, CELL, FAR + 1)
	if not didWork then
		dressDoneKey = key
	end
end

function Desert.start(templates: { [string]: MeshPart })
	Desert.t = templates
	folder = Instance.new("Folder")
	folder.Name = "Desert"
	folder.Parent = workspace
	local focus = V(150, 0, 0)
	sweep(focus, 14)
	fill(marks, buildMark, focus, MARK, 3, 49)
	fill(cells, buildCell, focus, CELL, FAR, 14)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		unveil(dt)
		acc += dt
		if acc < 0.12 then
			return
		end
		acc = 0
		local cam = workspace.CurrentCamera
		if cam then
			local at = cam.CFrame.Position
			dressSand(at, 5, sweep(at, 5))
		end
	end)
end

return Desert
