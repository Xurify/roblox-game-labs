--!strict
--!native
--[[ Art: colours, cloth and small shapes for everything between the walls of the bus and for the crew. One place, so that a
cushion, a curtain and a raincoat come from the same hands. ]]
local client = script.Parent.Parent.Parent
local Kit = client.Road.Kit
local Mesh = require(client.Kit.Mesh)
local Batch = require(client.Kit.Batch)
local Carve = require(Kit.Carve)
local Paint = require(Kit.Paint)
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Surface = require(script.Parent.Parent.Parent.Kit.Surface)

local Art = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos, floor, noise, abs = math.pi, math.sin, math.cos, math.floor, math.noise, math.abs
local smooth, fbm = Paint.smooth, Paint.fbm

Art.colour = {
	oak = c(148, 91, 54), -- frames, boxes
	mahogany = c(124, 68, 43), -- cupboards and long fronts
	caramel = c(158, 95, 54), -- tops and thin frames
	honey = c(166, 102, 56), -- the light wood hands have polished. In Roblox it was orange, so it is darker than it should look
	bark = c(92, 54, 36),
	brass = c(232, 176, 82),
	old = c(176, 122, 58), -- brass nobody polishes
	copper = c(214, 118, 70),
	iron = c(46, 46, 60),
	teal = c(38, 122, 120),
	petrol = c(44, 98, 132),
	moss = c(92, 126, 70),
	plum = c(124, 70, 104),
	coral = c(218, 82, 60),
	mustard = c(240, 172, 54),
	bottle = c(28, 86, 66), -- the green of the seats
	cream = c(246, 230, 194),
	navy = c(44, 54, 104),
	rose = c(226, 142, 128),
	coat = c(244, 179, 48), -- the yellow of the game
	coatDeep = c(222, 150, 28),
	burn = c(172, 156, 126), -- a lit lamp as Neon, which comes out far brighter than its colour
	out = c(62, 60, 78), -- a lamp that is out
}
local C = Art.colour
-- the six stripes a crew member can choose
Art.STRIPES = { c(226, 74, 60), c(48, 132, 196), c(62, 158, 98), c(150, 88, 178), c(240, 130, 172), c(246, 242, 230) }

local store: { [string]: Content } = {}
local busy: { [string]: { thread } } = {}
local function once(name: string, make: () -> Content?): Content?
	if store[name] then
		return store[name]
	end
	if busy[name] then
		table.insert(busy[name], coroutine.running())
		coroutine.yield()
		return store[name]
	end
	busy[name] = {}
	local ok, made = pcall(make)
	if ok and made then
		store[name] = made
	end
	local line = busy[name]
	busy[name] = nil :: any
	for _, t in line do
		task.defer(t)
	end
	return store[name]
end
Art.once = once

-- Thick woven cloth, nearly white: the colours of the mesh show through it.
function Art.weave(): Content?
	if not Surface.woven() then
		return nil -- streaks and threads belong to the old look (docs/look.md)
	end
	return once("weave", function()
		local n = 192
		return Paint.image(n, n, function(px: number, py: number)
			local cx, cy = floor(px / 6), floor(py / 6)
			local fx, fy = (px / 6) % 1 - 0.5, (py / 6) % 1 - 0.5
			local over = (cx + cy) % 2 == 0
			local bump = if over then 1 - fx * fx * 2 else 1 - fy * fy * 2
			local thread = if over then noise(cy * 0.7, 3, cx * 0.11) else noise(cx * 0.7, 4, cy * 0.11)
			local k = 0.7 + bump * 0.24 + thread * 0.16
			return k, k, k * 0.985, 1
		end)
	end)
end

-- Curtain cloth: cream, small houses, stars and leaves in rows, as if printed with potatoes. "plain" before anybody bought some.
function Art.curtain(fine: boolean): Content?
	return once(if fine then "curtainFine" else "curtainPlain", function()
		local n = 256
		local base = if fine then c(250, 226, 178) else c(240, 226, 194)
		local inks = if fine then { C.coral, C.teal, C.mustard, C.petrol } else { c(226, 206, 164), c(218, 194, 150) }
		return Paint.image(n, n, function(px: number, py: number)
			local col, k = base, 1 + noise(px * 0.5, py * 0.5, 2) * 0.05 + sin(px * 2) * 0.025 + sin(py * 2) * 0.025
			local cell = 64
			local row = floor(py / cell)
			local ox = px + (row % 2) * cell / 2
			local col0 = floor(ox / cell) % 4
			local x, y = ox % cell - cell / 2, py % cell - cell / 2
			local ink = inks[(col0 + row * 3) % #inks + 1]
			local worn = noise(px * 0.23, py * 0.23, 9) > -0.34
			local hit = false
			if not fine then
				hit = x * x + y * y < 70 or (abs(y) > 29 and abs(y) < 30.5)
			elseif (col0 + row) % 3 == 0 then -- a house with a door
				hit = (abs(x) < 11 and y > -3 and y < 14 and not (abs(x) < 3 and y > 4))
					or (y <= -5 and y > -17 and abs(x) < (y + 17) * 1.25)
			elseif (col0 + row) % 3 == 1 then -- a star
				local a = (math.atan2(x, y) / (2 * pi) * 5) % 1
				hit = x * x + y * y < (5 + 9 * abs(a - 0.5) * 2) ^ 2
			else -- two leaves
				local u, v = (x + y) * 0.7, (x - y) * 0.7
				hit = (abs(v) < 5 * (1 - (u / 15) ^ 2) and abs(v) > 0.8) or (abs(u) < 1 and abs(v) < 3)
			end
			if hit and worn then
				col = ink
			end
			return col.R * k, col.G * k, col.B * k, 1
		end)
	end)
end

-- The runner in the aisle. x across (one width), y along; it repeats along the bus.
function Art.runner(): Content?
	return once("runner", function()
		local w, h = 256, 256
		local red, deep, cream, navy, gold =
			c(172, 56, 46), c(134, 40, 42), c(216, 188, 142), c(40, 58, 96), c(208, 146, 60)
		return Paint.image(w, h, function(px: number, py: number)
			local x = abs(px - w / 2) -- 0 in the middle
			local y = py
			local col = red
			if x > 121 then
				col = deep
			elseif x > 104 then
				col = navy
				-- a row of small cream houses in the border
				local u, q = (y % 32) - 16, x - 112.5
				if (abs(u) < 6 and q > -2 and q < 5) or (q <= -2 and q > -7 and abs(u) < (q + 7) * 1.7) then
					col = cream
				end
			elseif x > 100 then
				col = cream
			else
				-- big diamonds with a star in each
				local u, v = x / 100, (y / 128) % 1 * 2 - 1
				local d = u + abs(v)
				if d < 0.95 and d > 0.86 then
					col = cream
				elseif (d < 0.78 and d > 0.7) or (d > 1.2 and d < 1.27) then
					col = gold
				elseif d <= 0.7 then
					col = deep
					local r = math.sqrt((u * 100) ^ 2 + (v * 64) ^ 2)
					local a = (math.atan2(u * 100, v * 64) / (2 * pi) * 8) % 1
					if r < 12 + 20 * abs(a - 0.5) * 2 then
						col = if r < 9 then navy else cream
					end
				elseif d > 1.5 then
					col = navy
				end
			end
			-- threads, and the middle is worn by many feet
			local k = 1 + (((px // 2 + py // 2) % 2) - 0.5) * 0.1 + noise(px * 0.9, py * 0.13, 4) * 0.12
			local worn = smooth(60, 0, x) * (0.3 + 0.3 * sin(py / h * 2 * pi)) * (0.6 + noise(px * 0.06, 0.4, 7))
			local r, g, b = col.R, col.G, col.B
			r, g, b = r + (0.72 - r) * worn * 0.5, g + (0.48 - g) * worn * 0.5, b + (0.38 - b) * worn * 0.5
			return r * k, g * k, b * k, 1
		end)
	end)
end

-- The night over the driver's head, painted with a broad brush. No small things in it: the stars are cut from tin.
function Art.night(): Content?
	return once("night", function()
		local w, h = 256, 192
		return Paint.image(w, h, function(px: number, py: number)
			local t = py / h
			local brush = fbm(px * 0.012, py * 0.05, 4, 3) * 0.22 + noise(px * 0.05, py * 0.5, 2) * 0.05
			local r, g, b = 0.1 + t * 0.1, 0.24 + t * 0.16, 0.44 + t * 0.1
			local swirl = sin(px * 0.045 + sin(py * 0.05) * 1.6 + fbm(px * 0.01, py * 0.02, 9, 2) * 3)
			local k = 1 + brush + smooth(0.72, 1, swirl) * 0.13
			return r * k, g * k, b * k, 1
		end)
	end)
end

-- A soft round light, white. For glows on glass and on the floor.
function Art.glow(): Content?
	return once("glow", function()
		return Paint.image(96, 96, function(px: number, py: number)
			local d = math.sqrt((px - 48) ^ 2 + (py - 48) ^ 2) / 48
			return 1, 1, 1, smooth(1, 0, d) ^ 1.6
		end)
	end)
end

-- ---------------------------------------------------------------- shapes
-- Lathe parts lie along Y. This turns them so that Y points at the one who looks (local -Z).
Art.FACE = ang(-pi / 2, 0, 0)

function Art.knob(b: Mesh.Builder, at: CFrame, size: number, color: Color3?)
	b:lathe({
		v2(size, 0),
		v2(size * 0.5, size * 0.4),
		v2(size * 0.95, size * 1.1),
		v2(size * 0.6, size * 1.6),
		v2(0, size * 1.7),
	}, 10, at * Art.FACE, color or C.brass)
end

function Art.screw(b: Mesh.Builder, at: CFrame, size: number?)
	local s = size or 0.05
	b:lathe({ v2(s, 0), v2(s * 0.8, s * 0.5), v2(0, s * 0.6) }, 7, at * Art.FACE, C.old)
end

-- a flat star, looking to -Z
function Art.star(b: Mesh.Builder, at: CFrame, r: number, points: number, color: Color3, deep: number?, inner: number?)
	local out = {}
	for i = 0, points * 2 - 1 do
		local a = i / (points * 2) * 2 * pi
		local q = if i % 2 == 0 then r else r * (inner or 0.46)
		out[i + 1] = v2(sin(a) * q, cos(a) * q)
	end
	b:extrude(out, deep or 0.05, 0.012, at, color)
end

-- Another piece of cloth, sewn on by hand. Lies in the plane of `at`, looks to -Z.
function Art.patch(b: Mesh.Builder, at: CFrame, w: number, h: number, color: Color3, second: Color3, style: number)
	b:box(v3(w, h, 0.07), 0.03, at, color)
	if style == 1 then
		for i = -1, 1 do
			b:box(v3(w * 0.88, h * 0.13, 0.075), 0.01, at * cf(0, i * h * 0.3, -0.005), second)
		end
	elseif style == 2 then
		Art.star(b, at * cf(0, 0, -0.04), math.min(w, h) * 0.34, 5, second, 0.03)
	elseif style == 3 then
		for i = -1, 1, 2 do
			for j = -1, 1, 2 do
				b:lathe(
					{ v2(h * 0.12, 0), v2(0, 0.02) },
					8,
					at * cf(i * w * 0.24, j * h * 0.24, -0.035) * Art.FACE,
					second
				)
			end
		end
	end
	local o = 0.02
	local p = {
		v3(-w / 2 - o, -h / 2 - o, -0.035),
		v3(w / 2 + o, -h / 2 - o, -0.035),
		v3(w / 2 + o, h / 2 + o, -0.035),
		v3(-w / 2 - o, h / 2 + o, -0.035),
	}
	for i = 1, 4 do
		local from, to = p[i], p[i % 4 + 1]
		local len = (to - from).Magnitude
		local n = floor(len / 0.2)
		local dir = (to - from).Unit
		for k = 1, n do
			local m = from + dir * ((k - 0.5) / n * len)
			b:box(v3(0.14, 0.035, 0.03), 0.008, at * CFrame.lookAt(m, m + Vector3.zAxis, dir), C.cream)
		end
	end
end

local activeBatch: Batch.Collector? = nil
local BATCH_STATIC: { [string]: string } = {
	Kept = "InsidePlastic",
	ToolRack = "InsidePlastic",
	Instruments = "InsidePlastic",
	LeverStand = "InsidePlastic",
	LogBook = "InsidePlastic",
	Switch = "InsidePlastic",
	DashThings = "InsidePlastic",
	ToyToad = "InsidePlastic",
	Cups = "InsidePlastic",
	Nets = "InsidePlastic",
	Dash = "InsidePlastic",
	Panel = "InsidePlastic",
	PanelFace = "InsidePlastic",
	FuseBox = "InsidePlastic",
	RowSigns = "InsidePlastic",
	Counter = "InsideWood",
	Rack = "InsideWood",
	LostBox = "InsideWood",
	Rods = "InsideMetal",
	Rails = "InsideMetal",
}
function Art.beginBatch()
	activeBatch = Batch.new()
end
function Art.flushBatch(parent: Instance?)
	local batch = activeBatch
	activeBatch = nil
	if batch then
		Batch.flush(batch, parent)
	end
end

-- Builds and puts it where it was modelled, dressed in cloth when asked.
function Art.set(b: Mesh.Builder, parent: Instance?, name: string, o: any?): MeshPart?
	local q = o or {}
	q.name = name
	local batchKey = BATCH_STATIC[name]
	if activeBatch and batchKey and not q.dress then
		-- the lamps of rows 2 and 4 draw all that reaches into their 15 studs six times each. What stands on the dashboard is
		-- further away than that, so it does not share a mesh with the things at the back
		local back = -math.huge
		for _, p in b.p do
			back = math.max(back, p.Z)
		end
		if back < BusPlan.ROW_Z[2] - 15 then
			batchKey ..= "Front"
		end
		Batch.add(activeBatch, batchKey, b, q)
		return nil
	end
	local part = Carve.set(b, parent, CFrame.identity, q)
	if part and q.dress then
		Carve.dress(part, q.dress)
	end
	return part
end

-- smaller or larger about a point; the part must not be turned
function Art.scale(part: BasePart?, about: Vector3, k: number)
	if part then
		part.Size *= k
		part.Position = about + (part.Position - about) * k
	end
end

-- A part that will move: gives back the part and what to multiply its frame with.
export type Loose = { part: BasePart, off: CFrame, size: Vector3 }
function Art.loose(b: Mesh.Builder, parent: Instance?, name: string, o: any?): Loose?
	local q = o or {}
	q.name = name
	local part = b:build(q)
	if not part then
		return nil
	end
	if q.dress then
		Carve.dress(part, q.dress)
	end
	part.Parent = parent
	return { part = part, off = cf(part:GetAttribute("Offset") :: Vector3), size = part.Size }
end

return Art
