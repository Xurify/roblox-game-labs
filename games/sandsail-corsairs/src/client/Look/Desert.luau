--!strict
--!native
-- Desert: dune tiles that follow the crests exactly, streamed around the camera, plus rock formations,
-- bones and cactus scattered in composed clusters.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mesh = require(script.Parent.Parent.Kit.Mesh)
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
			local row = {}
			Mesh.breathe()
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
				local c = ci * LEN + s / (STEPS * 2) * LEN
				if s % 16 == 0 then
					Mesh.breathe()
				end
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

function Desert.jobs(): { [string]: () -> MeshPart? }
	return {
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
local cells: { [string]: Model } = {}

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
	cells[cx .. "," .. cz] = model
end

-- Streaming ----------------------------------------------------------------------------------------
local TILE_R, CELL_R = 1500, 2300
local pending = 0

local function sweep(pos: Vector3, limit: number)
	local c, w = Dunes.toCrest(pos.X, pos.Z)
	local span = ROWS * Dunes.SPACING
	local ci0, ki0 = math.floor(c / LEN), math.floor(w / span)
	local want: { { number } } = {}
	local r = math.ceil(TILE_R / LEN)
	for i = -r, r do
		for j = -r, r do
			local ci, ki = ci0 + i, ki0 + j
			local d = math.sqrt(((ci + 0.5) * LEN - c) ^ 2 + ((ki + 0.5) * span - w) ^ 2)
			local have = tiles[ci .. "," .. ki]
			if d < 620 and typeof(have) ~= "Instance" then
				bare = true
			end
			if d < TILE_R and have == nil then
				table.insert(want, { d, ci, ki })
			end
		end
	end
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
	for key, part in tiles do
		if typeof(part) == "Instance" then
			local d =
				math.sqrt(((part:GetAttribute("C") :: number) - c) ^ 2 + ((part:GetAttribute("W") :: number) - w) ^ 2)
			if d > TILE_R + 900 and dropped < 2 then
				dropped += 1
				part:Destroy()
				tiles[key] = nil
			end
		end
	end
	local x0, z0 = math.floor(pos.X / CELL), math.floor(pos.Z / CELL)
	local cr = math.ceil(CELL_R / CELL)
	local made = 0
	for ring = 0, cr do
		for i = -ring, ring do
			for j = -ring, ring do
				if math.max(math.abs(i), math.abs(j)) ~= ring then
					continue
				end
				local key = (x0 + i) .. "," .. (z0 + j)
				if made < (if Mesh.calm then 1 else limit) and not cells[key] then
					buildCell(x0 + i, z0 + j)
					made += 1
				end
			end
		end
	end
	for key, model in cells do
		local parts = string.split(key, ",")
		local dx, dz = tonumber(parts[1]) :: number - x0, tonumber(parts[2]) :: number - z0
		if swept < 1 and math.max(math.abs(dx), math.abs(dz)) > cr + 1 then
			swept += 1
			model:Destroy()
			cells[key] = nil
		end
	end
end

function Desert.start(templates: { [string]: MeshPart })
	Desert.t = templates
	folder = Instance.new("Folder")
	folder.Name = "Desert"
	folder.Parent = workspace
	local focus = V(150, 0, 0)
	sweep(focus, 14)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.12 then
			return
		end
		acc = 0
		local cam = workspace.CurrentCamera
		if cam then
			sweep(cam.CFrame.Position, 5)
		end
	end)
end

-- Build the ground around a place before the camera gets there.
function Desert.warm(pos: Vector3)
	sweep(pos, 16)
end

function Desert.ready(pos: Vector3): boolean
	local c, w = Dunes.toCrest(pos.X, pos.Z)
	local t = tiles[math.floor(c / LEN) .. "," .. math.floor(w / (ROWS * Dunes.SPACING))]
	return typeof(t) == "Instance"
end

return Desert
	local bare = false
	-- ground missing right under the camera (a jump to another sea) outranks a smooth frame
	Mesh.budget = if bare then 0.022 else 0.004
	local dropped = 0
	-- nearest first, one per pass once the game runs: a cell is about fifteen clones
	local swept = 0
