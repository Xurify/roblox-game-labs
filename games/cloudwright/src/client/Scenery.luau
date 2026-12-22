--!strict
--!native
-- Sculpted templates for the sky: cloud sea, floating isles, Haven's lighthouse mill, cottages, trees, quay.
-- Every function returns a cached MeshPart template (or nil if the engine refuses to build meshes).
local Mesh = require(script.Parent.Kit.Mesh)
local Paint = require(script.Parent.Kit.Paint)
local ShipArt = require(script.Parent.ShipArt)

local C = Color3.fromRGB
local V = Vector3.new
local V2 = Vector2.new
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local noise = math.noise
local template = ShipArt.template

local Scenery = {}

local CREAM = C(250, 232, 212)
local PEACH = C(246, 206, 180)
local LILAC = C(176, 156, 200)
local DEEP = C(124, 112, 168)
local OAK = C(156, 104, 66)
local OAK_DARK = C(98, 62, 48)
local PLASTER = C(244, 226, 196)
local COPPER = C(198, 104, 62)
local VERDI = C(72, 142, 142)
local BRASS = C(226, 172, 84)
local ROPE = C(212, 184, 138)
local RED = C(206, 72, 52)
local TEAL = C(42, 112, 122)

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

------------------------------------------------------------------ clouds

Scenery.SeaTile = 1200

-- Brushwork for every cloud: small curls with lilac in the folds. Tiles without a seam.
local VAPOUR = 320
local vapour: Content? = nil
local vapourBusy = false
local function brushed(part: MeshPart?): MeshPart?
	while vapourBusy do
		task.wait()
	end
	if not vapour then
		vapourBusy = true
		local function curl(x: number, y: number): number
			local wx = noise(x * 0.016, y * 0.016, 3.3) * 26
			local wy = noise(x * 0.016, y * 0.016, 9.1) * 26
			local a = 1 - abs(noise((x + wx) * 0.03, (y + wy) * 0.036, 1.7)) * 2
			local b = 1 - abs(noise((x + wy) * 0.075, (y + wx) * 0.085, 5.2)) * 2
			local c = noise((x + y * 0.4) * 0.02 + wx * 0.02, (y - x * 0.4) * 0.22, 7.7)
			return a * 0.58 + b * 0.3 + c * 0.16
		end
		local n = VAPOUR
		vapour = Paint.image(n, n, function(x, y)
			local u, v = smooth(0.72, 1, x / n), smooth(0.72, 1, y / n)
			local h = curl(x, y)
			if u > 0 then
				h = h * (1 - u) + curl(x - n, y) * u
			end
			if v > 0 then
				local h2 = curl(x, y - n)
				if u > 0 then
					h2 = h2 * (1 - u) + curl(x - n, y - n) * u
				end
				h = h * (1 - v) + h2 * v
			end
			local t = smooth(0.12, 0.82, h)
			return 0.9 + 0.1 * t, 0.84 + 0.16 * t, 0.92 + 0.08 * t, 1
		end)
		vapourBusy = false
	end
	if part and vapour then
		part.TextureContent = vapour
	end
	return part
end

-- Periodic billows: |sin| gives round tops with creases between, like whipped cream.
local function sea(x: number, z: number): (number, Color3)
	local k = 2 * pi / Scenery.SeaTile
	local wx = x + 34 * sin(z * k * 3 + 1) + 15 * sin(z * k * 7)
	local wz = z + 34 * sin(x * k * 2 + 2.4) + 15 * sin(x * k * 6 + 1)
	local a = abs(sin(wx * k * 2.5 + wz * k * 1.5)) * abs(sin(wz * k * 2.5 - wx * k * 1.5 + 0.7))
	local b = abs(sin(wx * k * 7 + 0.4)) * abs(sin(wz * k * 7 + 1.9))
	local c = abs(sin(wx * k * 13 + wz * k * 4)) * abs(sin(wz * k * 14 - wx * k * 5))
	local h = a * 0.52 + b * 0.34 + c * 0.14
	local col =
		DEEP:Lerp(LILAC, smooth(0, 0.16, h)):Lerp(PEACH, smooth(0.12, 0.38, h)):Lerp(CREAM, smooth(0.32, 0.62, h))
	return h * 46 - 22, col
end

function Scenery.cloudSea(fine: boolean): MeshPart?
	return template("sea" .. tostring(fine), function()
		local b = Mesh.new()
		local n = if fine then 72 else 24
		b:sheet(Scenery.SeaTile, Scenery.SeaTile, n, n, sea)
		return brushed(
			b:build({ smooth = 80, material = Enum.Material.SmoothPlastic, name = "CloudSea", uv = Scenery.SeaTile / 5 })
		)
	end)
end

local PUFFS = {
	{
		{ 0, 0, 0, 74 },
		{ -46, -6, 8, 56 },
		{ 44, -4, -6, 60 },
		{ 6, 26, 4, 54 },
		{ -20, 18, -18, 42 },
		{ 74, -14, 10, 34 },
		{ -78, -14, 0, 36 },
		{ 26, 14, 24, 40 },
	},
	{
		{ 0, 0, 0, 60 },
		{ 38, 6, 6, 52 },
		{ 24, 38, 0, 46 },
		{ -36, -6, -4, 48 },
		{ 70, -10, -4, 36 },
		{ 10, 62, 4, 32 },
		{ -10, 22, 18, 40 },
	},
	{
		{ 0, 0, 0, 46 },
		{ 50, -4, 4, 40 },
		{ -48, -2, -4, 42 },
		{ 92, -10, 0, 26 },
		{ -92, -8, 4, 28 },
		{ 20, 12, 10, 34 },
		{ -24, 10, -8, 30 },
	},
}
Scenery.PuffKinds = #PUFFS

-- Where vapour should fray from a puff: the tops of its three tallest lobes, and how wide each is.
function Scenery.crowns(kind: number): { { at: Vector3, width: number } }
	local balls = table.clone(PUFFS[kind])
	table.sort(balls, function(a: { number }, b: { number }): boolean
		return a[2] + a[4] * 0.5 > b[2] + b[4] * 0.5
	end)
	local out = {}
	for i = 1, 3 do
		local q = balls[i]
		out[i] = { at = V(q[1], q[2] + q[4] * 0.3, q[3]), width = q[4] }
	end
	return out
end

-- One soft skin over a handful of spheres: marches in from outside until it meets their smooth union.
type Ball = { number } -- x, y, z, diameter
local function field(balls: { Ball }, melt: number, x: number, y: number, z: number): number
	local d = math.huge
	for _, p in balls do
		local e = math.sqrt((x - p[1]) ^ 2 + (y - p[2]) ^ 2 + (z - p[3]) ^ 2) - p[4] / 2
		if d == math.huge then
			d = e
		else
			local h = math.clamp(0.5 + 0.5 * (e - d) / melt, 0, 1)
			d = d * h + e * (1 - h) - melt * h * (1 - h)
		end
	end
	return d
end
local function reachOut(balls: { Ball }, melt: number, from: Vector3, dir: Vector3, far: number): number
	local t = far
	for _ = 1, 22 do
		local p = from + dir * t
		local d = field(balls, melt, p.X, p.Y, p.Z)
		if d < 0.4 then
			break
		end
		t -= d
		if t <= 0 then
			return 0
		end
	end
	return math.max(t, 0)
end

-- Every lobe carries a crowd of smaller ones on its back, which is what makes a cumulus read as cloud.
local function crowd(balls: { Ball }, seed: number, each: number, small: number): { Ball }
	local out = table.clone(balls)
	for i, q in balls do
		for j = 1, each do
			local t = (j - 0.5) / each
			local a = j * 2.39996 + i * 1.7 + seed
			local up = -0.25 + 1.2 * t
			local flat = math.sqrt(math.max(0, 1 - up * up))
			local r = q[4] / 2 * 0.86
			local d = q[4] * small * (0.8 + 0.5 * abs(noise(i * 1.7, j * 0.61, seed + 0.5)))
			table.insert(out, { q[1] + cos(a) * flat * r, q[2] + math.min(up, 1) * r, q[3] + sin(a) * flat * r, d })
		end
	end
	return out
end

-- How deep in a fold a surface point sits: 0 where two lobes meet, 1 on the back of one.
local function onLobe(balls: { Ball }, p: Vector3): number
	local d1, d2 = math.huge, math.huge
	for _, q in balls do
		local e = math.sqrt((p.X - q[1]) ^ 2 + (p.Y - q[2]) ^ 2 + (p.Z - q[3]) ^ 2) - q[4] / 2
		if e < d1 then
			d1, d2 = e, d1
		elseif e < d2 then
			d2 = e
		end
	end
	return smooth(0, 7, d2 - d1)
end

function Scenery.puff(kind: number): MeshPart?
	return template("puff" .. kind, function()
		local b = Mesh.new()
		local balls = crowd(PUFFS[kind], kind, 8, 0.42)
		local cols, rows = 64, 24
		local grid: { { number } } = {}
		local from = V(0, -12, 0)
		for r = 0, rows do
			-- From just under the sea line up to the crown; the skirt flares so it melts into the sea.
			local lift = -0.1 + (r / rows) ^ 1.1 * (pi / 2 + 0.1)
			local row = {}
			for c = 0, cols - 1 do
				local a = -c / cols * 2 * pi
				local dir = V(cos(a) * cos(lift), sin(lift), sin(a) * cos(lift))
				local p = from + dir * reachOut(balls, 5, from, dir, 170)
				local fold = onLobe(balls, p)
				local skirt = 1 + 0.22 * (1 - smooth(0, 0.2, r / rows))
				local up = C(240, 206, 206)
					:Lerp(C(255, 230, 210), smooth(-14, 10, p.Y))
					:Lerp(C(255, 246, 230), smooth(4, 34, p.Y))
				row[c + 1] = b:vert(V(p.X * skirt, p.Y, p.Z * skirt), C(222, 186, 206):Lerp(up, 0.2 + 0.8 * fold))
			end
			grid[r + 1] = row
			if r % 4 == 3 then
				task.wait()
			end
		end
		for r = 1, rows do
			for c = 1, cols do
				local n = c % cols + 1
				b:quad(grid[r][c], grid[r][n], grid[r + 1][n], grid[r + 1][c])
			end
		end
		return b:build({ smooth = 180, material = Enum.Material.SmoothPlastic, name = "Puff" })
	end)
end

function Scenery.anvil(kind: number): MeshPart?
	return template("anvil" .. kind, function()
		local b = Mesh.new()
		local seed = kind * 13
		-- A thunderhead: broad boiling shoulders, a tower, and a crown the high wind has flattened.
		local balls = crowd({
			{ 0, 0, 0, 440 },
			{ -190, 10, 20, 300 },
			{ 200, 0, -20, 320 },
			{ 30, 170, 0, 380 },
			{ -110, 210, 30, 270 },
			{ 130, 250, -20, 260 },
			{ 0, 350, 0, 330 },
			{ -100, 440, 20, 230 },
			{ 100, 450, 0, 250 },
			{ -190, 520, 0, 170 },
			{ 200, 530, 0, 180 },
			{ -60, 550, 0, 230 },
			{ 80, 560, 10, 230 },
			{ kind * 300 - 450, 545, 0, 150 },
		}, seed, 7, 0.4)
		local cols, rows = 60, 38
		local grid: { { number } } = {}
		for r = 0, rows do
			local y = -60 + r / rows * 740
			local row = {}
			for c = 0, cols - 1 do
				local a = -c / cols * 2 * pi
				local dir = V(cos(a), 0, sin(a))
				local far = math.max(reachOut(balls, 14, V(0, y, 0), dir, 480), 1)
				local at = dir * far + V(0, y, 0)
				local fold = onLobe(balls, at)
				local h = y + noise(at.X * 0.01, y * 0.012, seed) * 80
				local up = C(240, 200, 190)
					:Lerp(C(196, 160, 190), smooth(-30, 170, h))
					:Lerp(C(232, 190, 192), smooth(220, 400, h))
					:Lerp(C(255, 232, 210), smooth(400, 560, h))
				row[c + 1] = b:vert(V(at.X, y, at.Z * 0.7), C(158, 130, 178):Lerp(up, 0.25 + 0.75 * fold))
			end
			grid[r + 1] = row
			if r % 4 == 3 then
				task.wait()
			end
		end
		for r = 1, rows do
			for c = 1, cols do
				local n = c % cols + 1
				b:quad(grid[r][c], grid[r][n], grid[r + 1][n], grid[r + 1][c])
			end
		end
		return b:build({ smooth = 180, material = Enum.Material.SmoothPlastic, name = "Anvil" })
	end)
end

-- Pale peaks for the skyline: a floating spire with a trailing root.
function Scenery.farIsle(kind: number): MeshPart?
	return template("farIsle" .. kind, function()
		local b = Mesh.new()
		local peaks = if kind == 1
			then { { 0, 0, 150, 250 }, { 120, 0, 100, 130 }, { -110, 10, 90, 90 } }
			else { { -40, 0, 130, 150 }, { 70, 0, 110, 290 }, { 170, -10, 70, 80 } }
		for i, p in peaks do
			b:blob(
				V(p[3] * 2, p[4], p[3]),
				3,
				CFrame.new(p[1], p[2] + p[4] * 0.22, 0),
				CREAM,
				Mesh.rough(0.22, 2.1, i + kind * 5)
			)
			b:blob(
				V(p[3] * 1.5, p[4] * 1.1, p[3]),
				3,
				CFrame.new(p[1] * 0.8, p[2] - p[4] * 0.34, 0),
				CREAM,
				Mesh.rough(0.3, 2.6, i + kind * 9)
			)
		end
		b:paint(function(q)
			return C(246, 206, 194):Lerp(C(214, 172, 192), smooth(-60, 120, q.Y))
		end)
		return b:build({ smooth = 60, material = Enum.Material.SmoothPlastic, name = "FarIsle" })
	end)
end

function Scenery.bolt(kind: number): MeshPart?
	return template("bolt" .. kind, function()
		local b = Mesh.new()
		local path = {}
		local x = 0
		for i = 0, 12 do
			x += noise(i * 1.7, kind * 3.1, 0) * 60
			table.insert(path, V(x, 420 - i * 34, 0))
		end
		b:tube(path, function(t)
			return 3.4 * (1 - t * 0.7)
		end, 5, C(255, 255, 255))
		local mid = path[5]
		b:tube({ mid, mid + V(40, -50, 0), mid + V(54, -110, 0) }, function(t)
			return 2 - t * 1.6
		end, 5, C(255, 255, 255))
		return b:build({ material = Enum.Material.Neon, color = C(206, 220, 255), name = "Bolt" })
	end)
end

------------------------------------------------------------------ isles (radius 100, top at y 0)

local function isleEdge(a: number, seed: number): number
	return 1 + 0.13 * noise(cos(a) * 1.4 + seed, sin(a) * 1.4, seed * 0.7) * 2 + 0.05 * sin(a * 5 + seed)
end

function Scenery.isleRock(kind: number): MeshPart?
	return template("isleRock" .. kind, function()
		local b = Mesh.new()
		local seed = kind * 5.3
		local sides, rows = 44, 17
		local ids: { { number } } = {}
		local deep = 104
		for j = 0, rows do
			local t = j / rows
			local row = {}
			for i = 0, sides - 1 do
				local a = i / sides * 2 * pi
				local ca, sa = cos(a), sin(a)
				local ledge = 0.07 * sin(t * 26 + noise(ca * 2, sa * 2, seed) * 5)
				local crag = noise(ca * 3.1 + seed, sa * 3.1, t * 4) * 0.24 + noise(ca * 7, sa * 7 + seed, t * 9) * 0.1
				local r = 100
					* isleEdge(a, seed)
					* ((1 - t ^ 1.25) * 0.96 + 0.02)
					* (1 + ledge * (1 - t) + crag * (0.3 + t))
				local y = -t * deep * (1 + noise(ca * 2.2, sa * 2.2, seed + 9) * 0.5 * t) - 2
				local strata = 0.5 + 0.5 * sin(y * 0.42 + crag * 16)
				local col = C(196, 142, 112):Lerp(C(158, 106, 96), strata):Lerp(C(92, 80, 128), smooth(0.25, 1, t))
				row[i + 1] = b:vert(V(ca * r, y, sa * r), col)
			end
			ids[j + 1] = row
		end
		local tip = b:vert(V(0, -deep * 1.12, 0), C(84, 74, 124))
		for j = 1, rows do
			for i = 1, sides do
				local n = i % sides + 1
				b:quad(ids[j + 1][i], ids[j][i], ids[j][n], ids[j + 1][n])
			end
		end
		for i = 1, sides do
			b:tri(tip, ids[rows + 1][i], ids[rows + 1][i % sides + 1])
		end
		-- Hanging spurs and roots.
		for i = 1, 6 do
			local a = i / 6 * 2 * pi + kind
			local r = 34 + 10 * (i % 3)
			local x, z = cos(a) * r, sin(a) * r
			local rings = {}
			for s = 0, 6 do
				local t = s / 6
				rings[s + 1] = Mesh.ring(
					CFrame.new(x * (1 - t * 0.2), -48 - t * (44 + 9 * (i % 4)), z * (1 - t * 0.2))
						* CFrame.Angles(-pi / 2, 0, 0),
					26 * (1 - t) + 0.8,
					26 * (1 - t) + 0.8,
					7
				)
			end
			b:loft(rings, C(124, 96, 122))
			local e = 96 * isleEdge(a, seed)
			b:tube(
				Mesh.curve({
					V(cos(a) * e, -3, sin(a) * e),
					V(cos(a) * (e + 3), -14, sin(a) * (e + 3)),
					V(cos(a + 0.05) * (e - 5), -28 - 4 * (i % 3), sin(a + 0.05) * (e - 5)),
				}, 4),
				function(t)
					return 1.5 * (1 - t * 0.85)
				end,
				5,
				C(112, 82, 70)
			)
		end
		b:shade({ low = 0.72, high = 1.05, under = 0.3, grain = 0.07, tint = C(74, 62, 120), seed = kind })
		return b:build({ smooth = 34, material = Enum.Material.Slate, uv = 26, name = "IsleRock" })
	end)
end

function Scenery.isleTop(kind: number): MeshPart?
	return template("isleTop" .. kind, function()
		local b = Mesh.new()
		local seed = kind * 5.3
		local sides, rows = 56, 13
		local ids: { { number } } = {}
		local centre = b:vert(V(0, 0.6, 0), C(150, 168, 92))
		for j = 1, rows + 2 do
			local row = {}
			for i = 0, sides - 1 do
				local a = i / sides * 2 * pi
				local ca, sa = cos(a), sin(a)
				local t = math.min(1, j / rows)
				local r = 104 * isleEdge(a, seed) * t
				local x, z = ca * r, sa * r
				local y = noise(x * 0.03, z * 0.03, seed) * 2.4 * t + 0.4
				local lush = noise(x * 0.022 + 4, z * 0.022, seed + 2)
				local col = C(136, 160, 84)
					:Lerp(C(214, 186, 96), smooth(-0.1, 0.45, lush))
					:Lerp(C(92, 136, 88), smooth(0.05, 0.5, -lush))
				if j >= rows then
					-- The turf lip curls over and drips down the rock.
					local over = j - rows
					local drip = 4 + 9 * math.max(0, noise(a * 9, seed, 1)) + 5 * abs(sin(a * 17 + seed))
					y -= if over == 0 then 1.2 else if over == 1 then drip * 0.55 else drip
					r *= if over == 0 then 1.01 else if over == 1 then 1.015 else 0.965
					x, z = ca * r, sa * r
					col = col:Lerp(C(84, 116, 78), 0.35 + 0.25 * over)
				end
				row[i + 1] = b:vert(V(x, y, z), col)
			end
			ids[j] = row
		end
		for i = 1, sides do
			local n = i % sides + 1
			b:tri(centre, ids[1][n], ids[1][i])
			for j = 1, rows + 1 do
				b:quad(ids[j + 1][i], ids[j][i], ids[j][n], ids[j + 1][n])
			end
		end
		return b:build({ smooth = 60, material = Enum.Material.Grass, uv = 18, name = "IsleTop" })
	end)
end

function Scenery.tree(kind: number): MeshPart?
	return template("tree" .. kind, function()
		local b = Mesh.new()
		local leaf = ({ C(238, 158, 128), C(120, 150, 92), C(240, 188, 104), C(82, 132, 112) })[kind]
		local lean = if kind % 2 == 0 then 1.4 else -1.8
		b:tube(Mesh.curve({ V(0, -1, 0), V(lean * 0.4, 4, 0.3), V(lean, 8, 0), V(lean * 1.5, 11, 0.4) }, 4), function(t)
			return 1.05 - t * 0.6
		end, 7, C(120, 82, 66))
		b:tube({ V(lean * 0.7, 6.4, 0), V(-lean * 1.4, 9.6, 1) }, 0.36, 5, C(120, 82, 66))
		local clumps = {
			{ lean * 1.6, 13.6, 0, 10 },
			{ lean * 1.6 + 4.2, 11.8, 1.4, 7.4 },
			{ lean * 1.6 - 4.6, 11.4, -1, 7.8 },
			{ lean * 1.2, 12, 4.4, 7 },
			{ lean * 1.6 + 1, 11.6, -4.4, 6.8 },
			{ lean * 1.8, 17, 0.4, 6.4 },
		}
		for i, c in clumps do
			b:blob(
				V(c[4], c[4] * 0.78, c[4]),
				2,
				CFrame.new(c[1], c[2], c[3]),
				leaf,
				Mesh.rough(0.26, 2.6, i + kind * 9)
			)
		end
		b:shade({ low = 0.6, high = 1.12, under = 0.35, grain = 0.12, tint = C(96, 66, 120), seed = kind })
		return b:build({ smooth = 30, material = Enum.Material.SmoothPlastic, name = "Tree" })
	end)
end

function Scenery.rock(): MeshPart?
	return template("rock", function()
		local b = Mesh.new()
		b:blob(V(7, 5, 6), 2, CFrame.new(0, 1.4, 0), C(188, 158, 150), Mesh.rough(0.36, 1.6, 3))
		b:blob(V(4, 3, 4), 2, CFrame.new(4, 0.7, 1.6), C(176, 144, 142), Mesh.rough(0.36, 1.6, 8))
		b:shade({ low = 0.62, high = 1.1, grain = 0.08, tint = C(80, 66, 120) })
		return b:build({ smooth = 24, material = Enum.Material.Slate, name = "Rock" })
	end)
end

------------------------------------------------------------------ Haven's lighthouse mill (about 168 tall)

function Scenery.tower(): MeshPart?
	return template("tower", function()
		local b = Mesh.new()
		-- Stone skirt, banded plaster shaft, corbelled gallery.
		b:lathe({
			V2(23, -6),
			V2(22, 0),
			V2(19.5, 5),
			V2(18.4, 9),
			V2(18.8, 9.4),
			V2(18.8, 11),
			V2(17.6, 11.4),
		}, 26, nil, C(172, 146, 142))
		local prof, cols = {}, {}
		local bands = {
			{ 11.4, 34, PLASTER },
			{ 34, 52, RED },
			{ 52, 72, PLASTER },
			{ 72, 88, RED },
			{ 88, 104, PLASTER },
		}
		for _, band in bands do
			for s = 0, 3 do
				local y = band[1] :: number + ((band[2] :: number) - (band[1] :: number)) * s / 3
				table.insert(prof, V2(17.4 - 7.4 * ((y - 11.4) / 92.6) ^ 0.72, y))
				table.insert(cols, band[3])
			end
		end
		b:lathe(prof, 26, nil, cols :: any)
		b:lathe({
			V2(10, 104),
			V2(11.6, 105),
			V2(12.6, 107.6),
			V2(16.4, 110.4),
			V2(16.6, 112),
			V2(10, 112),
		}, 26, nil, COPPER)
		-- Brackets, railing.
		for i = 0, 12 do
			local a = i / 13 * 2 * pi
			local d = V(cos(a), 0, sin(a))
			b:tube({ d * 10 + V(0, 99, 0), d * 13 + V(0, 105, 0), d * 15.8 + V(0, 110.4, 0) }, 0.42, 5, OAK_DARK)
			b:tube({ d * 15.8 + V(0, 112, 0), d * 15.8 + V(0, 115.6, 0) }, 0.28, 5, BRASS)
		end
		for _, y in { 113.8, 115.6 } do
			local ring = {}
			for i = 0, 26 do
				local a = i / 26 * 2 * pi
				table.insert(ring, V(cos(a) * 15.8, y, sin(a) * 15.8))
			end
			b:tube(ring, 0.26, 5, BRASS)
		end
		-- Lantern room frame and a verdigris dome.
		b:lathe({ V2(8.6, 112), V2(8.6, 114.4), V2(7.8, 114.6), V2(0, 114.7) }, 16, nil, PLASTER)
		for i = 0, 7 do
			local a = i / 8 * 2 * pi
			local d = V(cos(a), 0, sin(a))
			b:tube({ d * 7.6 + V(0, 114, 0), d * 7.6 + V(0, 125, 0) }, 0.44, 5, OAK_DARK)
		end
		b:lathe({
			V2(10.6, 124.6),
			V2(10.8, 125.6),
			V2(9.6, 127),
			V2(8.8, 131),
			V2(6, 136),
			V2(2.4, 139.4),
			V2(1.2, 141),
			V2(1.6, 142.4),
			V2(0.7, 144),
			V2(0.4, 152),
			V2(0, 152.4),
		}, 20, nil, VERDI)
		b:blob(V(2.6, 2.6, 2.6), 2, CFrame.new(0, 146, 0), BRASS)
		-- Buttress sheds and a round door facing the quay (+Z).
		for _, x in { -1, 1 } do
			b:box(V(9, 13, 11), 0.5, CFrame.new(x * 17, 6, 6) * CFrame.Angles(0, x * -0.3, 0), PLASTER)
			b:box(V(11, 1.2, 13.4), 0.3, CFrame.new(x * 17.6, 13.4, 6) * CFrame.Angles(0, x * -0.3, x * -0.34), COPPER)
		end
		b:lathe(
			{ V2(0, 0), V2(5.6, 0), V2(5.6, 1), V2(4.6, 1.2), V2(0, 1.2) },
			18,
			CFrame.new(0, 6.6, 17.6) * CFrame.Angles(pi / 2 - 0.1, 0, 0),
			OAK_DARK
		)
		b:lathe(
			{ V2(0, 0), V2(4.2, 0), V2(4.1, 0.6), V2(0, 0.6) },
			18,
			CFrame.new(0, 6.6, 18.7) * CFrame.Angles(pi / 2 - 0.1, 0, 0),
			TEAL
		)
		-- Arched windows spiral up the shaft.
		for i = 0, 6 do
			local y = 22 + i * 12
			local a = pi / 2 + (i - 3) * 0.62
			local r = 17.4 - 7.4 * ((y - 11.4) / 92.6) ^ 0.72
			local cf = CFrame.lookAt(V(cos(a) * r, y, sin(a) * r), V(cos(a) * 40, y, sin(a) * 40))
			b:box(V(3.4, 5.6, 1), 0.3, cf, OAK_DARK)
			b:box(V(2.3, 4.4, 1.3), 0.2, cf, C(255, 214, 128))
		end
		-- The mill head: a timber housing that carries the great sails.
		b:box(V(9, 10, 12), 1, CFrame.new(0, 92, 10), OAK)
		b:box(V(11, 1.4, 14), 0.5, CFrame.new(0, 97.6, 10), COPPER)
		b:shade({ low = 0.82, high = 1.05, under = 0.2, grain = 0.06, tint = C(110, 80, 130) })
		return b:build({ smooth = 38, material = Enum.Material.Plaster, uv = 14, name = "Tower" })
	end)
end

function Scenery.millSails(): MeshPart?
	return template("mill", function()
		local b = Mesh.new()
		b:lathe(
			{ V2(0, -3), V2(2.4, -3), V2(3, 0), V2(2.6, 2), V2(1.2, 3.4), V2(0, 4) },
			16,
			CFrame.Angles(pi / 2, 0, 0),
			BRASS
		)
		for i = 0, 5 do
			local spin = CFrame.Angles(0, 0, i / 6 * 2 * pi)
			local function at(x: number, y: number, z: number): Vector3
				return (spin:PointToWorldSpace(V(x, y, z)))
			end
			b:tube({ at(0, 2, 1), at(0, 47, 1) }, function(t)
				return 0.7 - t * 0.4
			end, 6, OAK)
			-- Billowing jib from boom tip to hub, striped.
			local rows: { { number } } = {}
			for s = 0, 9 do
				local t = s / 9
				local row = {}
				for u = 0, 4 do
					local k = u / 4
					local w = (1 - t) * 3 + sin(t * pi * 0.94) ^ 0.8 * 15
					local col = if s % 4 < 2 then C(255, 236, 206) else C(226, 96, 66)
					row[u + 1] =
						b:vert(at(0.4 + k * w, 6 + t * 40 - k * k * 3, 1 + sin(k * pi) * 3.2 * sin(t * pi)), col)
				end
				rows[s + 1] = row
			end
			for s = 1, 9 do
				for u = 1, 4 do
					b:quad(rows[s][u], rows[s][u + 1], rows[s + 1][u + 1], rows[s + 1][u])
					b:quad(rows[s][u + 1], rows[s][u], rows[s + 1][u], rows[s + 1][u + 1])
				end
			end
			local n = CFrame.Angles(0, 0, (i + 1) / 6 * 2 * pi)
			b:tube({ at(0, 46, 1), n:PointToWorldSpace(V(0, 46, 1)) }, 0.18, 4, ROPE)
		end
		b:shade({ low = 0.9, high = 1.02, under = 0 })
		return b:build({ smooth = 60, material = Enum.Material.SmoothPlastic, uv = 8, name = "MillSails" })
	end)
end

-- The wheel the falls turn: radius 25.
function Scenery.waterWheel(): MeshPart?
	return template("waterwheel", function()
		local b = Mesh.new()
		for _, z in { -4, 4 } do
			for _, r in { 24, 19 } do
				local rim = {}
				for i = 0, 30 do
					local a = i / 30 * 2 * pi
					table.insert(rim, V(cos(a) * r, sin(a) * r, z))
				end
				b:tube(rim, if r == 24 then 0.95 else 0.6, 6, OAK)
			end
			for i = 0, 9 do
				local a = i / 10 * 2 * pi
				b:tube({ V(0, 0, z * 0.6), V(cos(a) * 24, sin(a) * 24, z) }, 0.6, 5, OAK_DARK)
			end
		end
		for i = 0, 19 do
			local a = i / 20 * 2 * pi
			b:box(
				V(6.4, 0.6, 8.6),
				0.15,
				CFrame.Angles(0, 0, a) * CFrame.new(22, 0, 0) * CFrame.Angles(0, 0, 0.5),
				if i % 2 == 0 then OAK else C(176, 122, 78)
			)
		end
		b:lathe({ V2(0, -7), V2(2.4, -7), V2(2.4, 7), V2(0, 7) }, 12, CFrame.Angles(pi / 2, 0, 0), BRASS)
		b:shade({ low = 0.86, high = 1.04, grain = 0.08 })
		return b:build({ smooth = 40, material = Enum.Material.Wood, name = "WaterWheel" })
	end)
end

function Scenery.cottage(kind: number): MeshPart?
	return template("cottage" .. kind, function()
		local b = Mesh.new()
		local w, d, h = 14 + kind * 2, 11 + (kind % 2) * 3, 9 + (kind % 3) * 2.4
		local roof = ({ TEAL, COPPER, C(196, 92, 70) })[kind]
		b:box(V(w + 1.4, 2.4, d + 1.4), 0.5, CFrame.new(0, 0.6, 0), C(170, 146, 146))
		b:box(V(w, h, d), 0.4, CFrame.new(0, 1 + h / 2, 0), PLASTER)
		-- Swaybacked roof with a flared eave.
		local rings = {}
		for i = 0, 8 do
			local t = i / 8
			local sag = 1.1 * sin(t * pi)
			local z = (d / 2 + 2) * (1 - 2 * t)
			local top = 1 + h
			local ring = {}
			for _, p in
				{
					{ w / 2 + 3, -1.8 },
					{ w / 2 + 0.4, 0.8 },
					{ w * 0.24, 5.2 },
					{ 0, 8.6 },
					{ -w * 0.24, 5.2 },
					{ -w / 2 - 0.4, 0.8 },
					{ -w / 2 - 3, -1.8 },
					{ -w / 2 - 2.4, -2.5 },
					{ 0, 1 },
					{ w / 2 + 2.4, -2.5 },
				}
			do
				table.insert(ring, V(p[1], top + p[2] - sag, z))
			end
			rings[i + 1] = ring
		end
		b:loft(rings, roof)
		for i = 1, 5 do
			local z = (d / 2 + 2) * (1 - 2 * i / 6)
			for _, s in { -1, 1 } do
				b:tube(
					{ V(s * (w / 2 + 2.6), h - 0.9, z), V(s * w * 0.24, h + 5.4, z), V(0, h + 8.6, z) },
					0.2,
					4,
					roof:Lerp(C(255, 230, 200), 0.25)
				)
			end
		end
		-- Frame, door, lit windows, chimney.
		for _, z in { 1, -1 } do
			for _, x in { -w / 2 + 0.4, 0, w / 2 - 0.4 } do
				b:box(V(0.8, h, 0.6), 0.1, CFrame.new(x, 1 + h / 2, z * (d / 2 + 0.05)), OAK_DARK)
			end
			b:box(V(w, 0.8, 0.7), 0.1, CFrame.new(0, h + 0.4, z * (d / 2 + 0.05)), OAK_DARK)
			b:box(V(w, 0.7, 0.7), 0.1, CFrame.new(0, 1 + h * 0.52, z * (d / 2 + 0.05)), OAK_DARK)
			for _, x in { -w / 4, w / 4 } do
				b:box(V(2.8, 2.8, 0.7), 0.2, CFrame.new(x, 1 + h * 0.76, z * (d / 2 + 0.1)), C(255, 214, 128))
			end
			b:box(V(3, 4.2, 0.8), 0.3, CFrame.new(-w / 4, 3.1, z * (d / 2 + 0.1)), if kind == 2 then TEAL else OAK)
		end
		for _, x in { -1, 1 } do
			b:box(V(0.7, 2.8, 2.8), 0.2, CFrame.new(x * (w / 2 + 0.1), 1 + h * 0.6, 0), C(255, 214, 128))
		end
		b:box(V(2.6, 8, 2.6), 0.3, CFrame.new(w * 0.28, h + 6, -d * 0.2), C(186, 140, 128))
		b:box(V(3.2, 0.9, 3.2), 0.2, CFrame.new(w * 0.28, h + 10.2, -d * 0.2), C(150, 110, 110))
		b:shade({ low = 0.74, high = 1.06, under = 0.25, grain = 0.07, tint = C(100, 74, 130), seed = kind })
		return b:build({ smooth = 32, material = Enum.Material.Plaster, uv = 9, name = "Cottage" })
	end)
end

------------------------------------------------------------------ the quay (deck top at y 1.5, half width 32)

function Scenery.quay(): MeshPart?
	return template("quay", function()
		local b = Mesh.new()
		local n = 18
		for i = 0, n - 1 do
			local x = -32 + (i + 0.5) * 64 / n
			local tone = 0.88 + 0.2 * (noise(i * 3.7, 1.3) + 0.5)
			local over = noise(i * 5.1, 7) * 3
			local col = Color3.new(math.min(1, 0.74 * tone), 0.5 * tone, 0.34 * tone)
			b:box(V(64 / n - 0.12, 0.8, 64 + over), 0.12, CFrame.new(x, 1.12, 0), col)
		end
		for _, z in { -24, -8, 8, 24 } do
			b:box(V(66, 1.8, 2), 0.2, CFrame.new(0, -0.2, z), OAK_DARK)
		end
		for _, x in { -30, 0, 30 } do
			b:box(V(2, 1.8, 64), 0.2, CFrame.new(x, -1.6, 0), OAK_DARK)
		end
		-- Raking struts gather under the deck into one great boss, like the ribs of an umbrella.
		for _, x in { -30, 0, 30 } do
			for _, z in { -22, 22 } do
				b:tube({ V(x, -1, z), V(x * 0.5, -20, z * 0.4), V(0, -36, -14) }, function(t)
					return 1.5 - t * 0.4
				end, 7, OAK_DARK)
			end
		end
		b:lathe({ V2(0, -46), V2(2.4, -43), V2(4.6, -37), V2(3.4, -33), V2(0, -32) }, 12, CFrame.new(0, 0, -14), BRASS)
		-- Rail posts with rope swags on the west and south-west sides; east side stays open for mooring.
		local function rail(from: Vector3, to: Vector3, count: number)
			for i = 0, count do
				local p = from:Lerp(to, i / count)
				b:lathe({ V2(0.7, 1.4), V2(0.6, 4), V2(0.9, 4.4), V2(0.9, 5), V2(0, 5.6) }, 8, CFrame.new(p), OAK)
				if i < count then
					local q = from:Lerp(to, (i + 1) / count)
					for _, y in { 4.6, 3 } do
						b:tube({
							p + V(0, y, 0),
							p:Lerp(q, 0.25) + V(0, y - 0.7, 0),
							p:Lerp(q, 0.5) + V(0, y - 0.95, 0),
							p:Lerp(q, 0.75) + V(0, y - 0.7, 0),
							q + V(0, y, 0),
						}, 0.2, 5, ROPE)
					end
				end
			end
		end
		rail(V(-31, 0, -14), V(-31, 0, 31), 5)
		rail(V(-31, 0, 31), V(-14, 0, 31), 2)
		rail(V(14, 0, 31), V(31, 0, 31), 2)
		-- Mooring bollards.
		for _, z in { -14, 6, 24 } do
			b:lathe(
				{ V2(1.6, 1.4), V2(1.2, 2.4), V2(1.2, 3.8), V2(1.9, 4.2), V2(1.9, 4.8), V2(0, 5.4) },
				10,
				CFrame.new(30, 0, z),
				C(84, 78, 96)
			)
			b:tube(
				{ V(28.9, 2.6, z), V(30, 2.8, z + 1.3), V(31.2, 2.6, z), V(30, 3, z - 1.3), V(28.9, 3.1, z) },
				0.3,
				5,
				ROPE
			)
		end
		-- The bell gantry over the south edge.
		for _, x in { -10, 10 } do
			b:tube({ V(x, 1, 31), V(x * 0.92, 14, 31), V(x * 0.72, 23, 31) }, function(t)
				return 1.15 - t * 0.25
			end, 8, OAK)
			b:tube({ V(x, 1.4, 24), V(x * 0.9, 13, 30.6) }, 0.6, 6, OAK_DARK)
			b:box(V(3, 1.6, 3), 0.3, CFrame.new(x, 2, 31), C(150, 126, 128))
		end
		b:tube(
			Mesh.curve({ V(-13, 21.4, 31), V(-7, 24, 31), V(0, 25, 31), V(7, 24, 31), V(13, 21.4, 31) }, 4),
			1.1,
			8,
			OAK
		)
		b:lathe(
			{ V2(0, -1.4), V2(1.2, -1), V2(1.2, 1), V2(0, 1.4) },
			10,
			CFrame.new(0, 23.4, 31) * CFrame.Angles(0, 0, pi / 2),
			BRASS
		)
		-- Cargo: barrels and crates that belong to the place.
		for i, p in { V(-24, 1.5, -20), V(-20, 1.5, -22), V(-23, 1.5, -15.5), V(22, 1.5, -22) } do
			b:lathe(
				{ V2(1.5, 0), V2(1.95, 1.2), V2(2, 2.4), V2(1.5, 3.8), V2(1.2, 3.8), V2(0, 3.7) },
				12,
				CFrame.new(p),
				if i % 2 == 0 then C(178, 116, 72) else OAK
			)
			for _, y in { 0.8, 3 } do
				b:lathe({ V2(1.86, y - 0.2), V2(2.05, y), V2(1.86, y + 0.2) }, 12, CFrame.new(p), C(92, 84, 100))
			end
		end
		b:box(V(5, 4.4, 5), 0.3, CFrame.new(-17, 3.7, -23) * CFrame.Angles(0, 0.3, 0), C(180, 124, 78))
		b:box(V(4, 3.6, 4), 0.3, CFrame.new(-17.4, 7.7, -23) * CFrame.Angles(0, 0.8, 0), C(196, 138, 86))
		b:shade({ low = 0.8, high = 1.05, under = 0.25, grain = 0.08, tint = C(80, 58, 110) })
		return b:build({ smooth = 36, material = Enum.Material.Wood, uv = 8, name = "Quay" })
	end)
end

function Scenery.bell(): MeshPart?
	return template("bell", function()
		local b = Mesh.new()
		b:lathe({
			V2(0, 0),
			V2(0.9, -0.1),
			V2(1.2, -0.6),
			V2(2.4, -1.4),
			V2(2.9, -3.2),
			V2(3.2, -5.6),
			V2(4.1, -7.4),
			V2(4.5, -8),
			V2(4.2, -8.3),
			V2(3.6, -7.8),
			V2(2.8, -5.4),
			V2(0, -2.4),
		}, 24, nil, BRASS)
		b:lathe({ V2(3.05, -4.6), V2(3.35, -4.4), V2(3.35, -4), V2(3.05, -3.8) }, 24, nil, C(255, 216, 132))
		b:tube({ V(0, -2, 0), V(0, -8.4, 0) }, 0.25, 6, OAK_DARK)
		b:blob(V(1.7, 1.7, 1.7), 2, CFrame.new(0, -8.8, 0), C(110, 90, 88))
		b:lathe({ V2(0, 0), V2(0.6, 0), V2(0.6, 1.2), V2(0, 1.2) }, 8, nil, OAK_DARK)
		b:shade({ low = 0.7, high = 1.1, grain = 0.02 })
		return b:build({ smooth = 60, material = Enum.Material.Metal, reflectance = 0.12, name = "Bell" })
	end)
end

-- Bunting along +X, 40 long, pennants hanging.
function Scenery.bunting(): MeshPart?
	return template("bunting", function()
		local b = Mesh.new()
		local colors = { RED, C(250, 214, 130), TEAL, CREAM, COPPER }
		local path = {}
		local function sag(x: number): number
			return -5 * (1 - (x / 20) ^ 2)
		end
		for i = 0, 12 do
			local x = -20 + i * 40 / 12
			table.insert(path, V(x, sag(x), 0))
		end
		b:tube(path, 0.14, 4, ROPE)
		for i = 0, 12 do
			local x = -18.6 + i * 3.1
			local y = sag(x)
			local col = colors[i % #colors + 1]
			local z = sin(i * 2.1) * 0.5
			local a, c, d =
				b:vert(V(x - 1.1, y, 0), col),
				b:vert(V(x + 1.1, y, 0), col),
				b:vert(V(x, y - 3.2, z), col:Lerp(C(80, 40, 80), 0.15))
			b:tri(a, d, c)
			b:tri(a, c, d)
		end
		return b:build({ smooth = 30, material = Enum.Material.SmoothPlastic, name = "Bunting" })
	end)
end

-- Rope bridge along -Z, 60 long, sagging. Pure scenery.
function Scenery.bridge(): MeshPart?
	return template("bridge", function()
		local b = Mesh.new()
		local function at(t: number): number
			return -7 * sin(t * pi)
		end
		for i = 0, 22 do
			local t = i / 22
			b:box(
				V(6, 0.5, 2),
				0.1,
				CFrame.new(0, at(t), -t * 60) * CFrame.Angles(cos(t * pi) * 0.34, 0, noise(i * 2.3, 1) * 0.12),
				if i % 3 == 0 then OAK_DARK else OAK
			)
		end
		for _, x in { -3, 3 } do
			local low, high = {}, {}
			for i = 0, 12 do
				local t = i / 12
				table.insert(low, V(x, at(t), -t * 60))
				table.insert(high, V(x * 1.1, at(t) * 0.9 + 4.4, -t * 60))
				b:tube({ V(x, at(t), -t * 60), V(x * 1.1, at(t) * 0.9 + 4.4, -t * 60) }, 0.12, 4, ROPE)
			end
			b:tube(low, 0.24, 5, ROPE)
			b:tube(high, 0.26, 5, ROPE)
		end
		b:shade({ low = 0.8 })
		return b:build({ smooth = 30, material = Enum.Material.Wood, name = "Bridge" })
	end)
end

function Scenery.lantern(): MeshPart?
	return template("lantern", function()
		local b = Mesh.new()
		b:lathe({ V2(0.9, 0), V2(0.5, 0.8), V2(0.34, 1.4), V2(0.3, 9), V2(0, 9.2) }, 8, nil, OAK_DARK)
		b:tube(Mesh.curve({ V(0, 8.6, 0), V(0.8, 9.8, 0), V(2, 9.8, 0), V(2.4, 9, 0) }, 4), 0.18, 5, BRASS)
		b:lathe({
			V2(0.2, 8.9),
			V2(1.1, 8.3),
			V2(1.1, 8.1),
			V2(0.9, 8.1),
			V2(0.9, 6.4),
			V2(1.1, 6.3),
			V2(0.4, 5.8),
			V2(0, 5.8),
		}, 8, CFrame.new(2.4, 0, 0), C(255, 206, 116))
		b:lathe({ V2(0, 9.2), V2(1.3, 8.2), V2(1.2, 8), V2(0, 8) }, 8, CFrame.new(2.4, 0, 0), BRASS)
		return b:build({ smooth = 36, material = Enum.Material.SmoothPlastic, name = "Lantern" })
	end)
end

------------------------------------------------------------------ things that fly

function Scenery.birdWing(): MeshPart?
	return template("wing", function()
		local b = Mesh.new()
		local col, tip = C(255, 250, 240), C(92, 88, 130)
		local rows = {}
		for i = 0, 6 do
			local t = i / 6
			local x = t * 5
			local back = t * t * 2.2
			local w = 1.5 * (1 - t) ^ 0.6 + 0.05
			local y = sin(t * pi * 0.8) * 0.7
			local c = col:Lerp(tip, smooth(0.66, 0.95, t))
			rows[i + 1] = { b:vert(V(x, y, back - w * 0.5), c), b:vert(V(x, y - 0.1, back + w), c) }
		end
		for i = 1, 6 do
			b:quad(rows[i][1], rows[i][2], rows[i + 1][2], rows[i + 1][1])
			b:quad(rows[i][2], rows[i][1], rows[i + 1][1], rows[i + 1][2])
		end
		b:blob(V(1.1, 1, 3.6), 1, CFrame.new(0, 0, 0), col)
		return b:build({ smooth = 70, material = Enum.Material.SmoothPlastic, name = "BirdWing" })
	end)
end

function Scenery.kite(kind: number): MeshPart?
	return template("kite" .. kind, function()
		local b = Mesh.new()
		local a = if kind == 1 then RED else TEAL
		local c = C(255, 226, 164)
		local top, l, r, bot, mid = V(0, 5, 0), V(-4, 0.5, 0.8), V(4, 0.5, 0.8), V(0, -7, 0), V(0, 0.5, -0.8)
		for _, f in { { top, l, mid, a }, { r, top, mid, c }, { l, bot, mid, c }, { bot, r, mid, a } } do
			local i, j, k =
				b:vert(f[1] :: Vector3, f[4] :: Color3),
				b:vert(f[2] :: Vector3, f[4] :: Color3),
				b:vert(f[3] :: Vector3, f[4] :: Color3)
			b:tri(i, j, k)
			b:tri(i, k, j)
		end
		for i = 0, 5 do
			local y = -9 - i * 2.6
			local x = sin(i * 1.3) * 1.4
			for s = -1, 1, 2 do
				local p, q, w =
					b:vert(V(x, y, 0), a), b:vert(V(x + s * 1.3, y + 0.8, 0), c), b:vert(V(x + s * 1.3, y - 0.8, 0), c)
				b:tri(p, q, w)
				b:tri(p, w, q)
			end
		end
		return b:build({ smooth = 10, material = Enum.Material.SmoothPlastic, name = "Kite" })
	end)
end

------------------------------------------------------------------ leviathan: head, body segment, tail (all face -Z)

local BACK, SIDE, BELLY = C(44, 56, 104), C(62, 98, 140), C(236, 208, 196)

local function skin(p: Vector3, half: number): Color3
	local h = p.Y / half
	local spot = smooth(0.38, 0.5, noise(p.X * 0.22, p.Y * 0.22, p.Z * 0.2) + 0.12)
	local c = BACK:Lerp(SIDE, smooth(0.55, -0.1, h) :: number):Lerp(BELLY, smooth(-0.15, -0.42, h) :: number)
	return if h > -0.1 then c:Lerp(C(126, 232, 220), spot * 0.8) else c
end

function Scenery.levHead(): MeshPart?
	return template("levHead", function()
		local b = Mesh.new()
		-- Broad whale skull with a dragon's brow. 30 long, 20 wide; neck joint at the origin.
		local rings = {}
		local prof = {
			{ 2, 18, 17, 0 },
			{ -5, 20, 17.6, 0 },
			{ -12, 20.4, 16, -0.6 },
			{ -19, 17.6, 12.6, -1.6 },
			{ -25, 13, 8.8, -2.6 },
			{ -29.4, 7, 5, -3.2 },
			{ -31, 2, 1.6, -3.4 },
		}
		for i, p in prof do
			rings[i] = Mesh.ring(CFrame.new(0, p[4], p[1]), p[2], p[3], 22, 2.4)
		end
		b:loft(rings, SIDE)
		b:paint(function(p)
			local c = skin(p, 8.4)
			-- Mouth line.
			local lip = abs(p.Y + 3.4 - math.max(0, (p.Z + 18) * 0.12))
			return if p.Z < -8 and lip < 0.7 then C(30, 28, 60) else c
		end)
		local HORN = C(255, 240, 208)
		for _, s in { -1, 1 } do
			-- Brow ridge sweeping into a horn.
			b:tube(
				Mesh.curve({
					V(s * 5.6, 3.2, -20),
					V(s * 8.4, 6.6, -12),
					V(s * 11, 9.4, -4),
					V(s * 12.4, 11.6, 4),
					V(s * 11.4, 14.6, 10),
				}, 5),
				function(t)
					return 1.6 * (1 - t) ^ 0.8 * math.min(1, 0.25 + t * 5) + 0.12
				end,
				8,
				HORN
			)
			-- Cheek frills.
			for k = 0, 2 do
				b:tube(
					Mesh.curve(
						{ V(s * 9, -1 - k * 2, 0), V(s * 13, -1.4 - k * 3, 5), V(s * 15 - s * k, -1 - k * 3.6, 12) },
						4
					),
					function(t)
						return 0.9 * (1 - t) + 0.06
					end,
					6,
					C(126, 232, 220)
				)
			end
			b:blob(V(3.6, 3.6, 3.6), 2, CFrame.new(s * 8.7, 1.6, -15), C(255, 226, 130))
			b:blob(V(2.2, 2.4, 2.2), 2, CFrame.new(s * 9.6, 1.6, -15.5), C(36, 22, 48))
			b:blob(V(0.8, 0.8, 0.8), 1, CFrame.new(s * 10.5, 2.3, -15.9), C(255, 255, 255))
		end
		-- The horn grows out of the hide: indigo at the brow, ivory at the tip.
		b:paint(function(p, c)
			return if c == HORN then BACK:Lerp(HORN, smooth(-17, 3, p.Z) :: number) else c
		end)
		b:shade({ low = 0.86, high = 1.05, under = 0.1, grain = 0.04 })
		return b:build({ smooth = 55, material = Enum.Material.SmoothPlastic, name = "LevHead" })
	end)
end

function Scenery.levBody(fins: boolean): MeshPart?
	return template("levBody" .. tostring(fins), function()
		local b = Mesh.new()
		local rings = {}
		for i = 0, 6 do
			local t = i / 6
			local w = 18 + sin(t * pi) * 1.6
			rings[i + 1] = Mesh.ring(CFrame.new(0, 0, 10 - 20 * t), w, w * 0.95, 20, 2.2)
		end
		b:loft(rings, SIDE)
		b:paint(function(p)
			local c = skin(p, 8.4)
			local pleat = abs(((p.X + 40) / 2.6) % 1 - 0.5) * 2
			return if p.Y < -3.6 then c:Lerp(C(196, 156, 176), pleat * 0.6) else c
		end)
		-- Dorsal plates.
		for i = 0, 1 do
			local z = 5 - i * 10
			b:extrude(
				{ V2(-3.2, 0), V2(3.4, 0), V2(4.6, 7.2), V2(1, 4.6) },
				1,
				0.3,
				CFrame.new(0, 7.4, z) * CFrame.Angles(0, -pi / 2, 0),
				C(126, 232, 220)
			)
		end
		if fins then
			for _, s in { -1, 1 } do
				local wing: { { Vector3 } } = {}
				for i = 0, 7 do
					local t = i / 7
					local cf = CFrame.new(V(s * (7 + t * 28), -2 + sin(t * 2.4) * 6, t * t * 14))
						* CFrame.Angles(0, -s * pi / 2, 0)
					wing[i + 1] = Mesh.ring(cf, 13 * (1 - t) ^ 0.7 + 0.6, 1.8 * (1 - t) + 0.2, 10)
				end
				if s < 0 then
					for _, ring in wing do
						for j = 1, #ring // 2 do
							ring[j], ring[#ring + 1 - j] = ring[#ring + 1 - j], ring[j]
						end
					end
				end
				b:loft(wing, { BACK, BACK, SIDE, SIDE, SIDE, C(90, 150, 180), C(126, 232, 220), C(126, 232, 220) })
			end
		end
		b:shade({ low = 0.84, high = 1.05, under = 0.1, grain = 0.04 })
		return b:build({ smooth = 55, material = Enum.Material.SmoothPlastic, name = "LevBody" })
	end)
end

function Scenery.levTail(): MeshPart?
	return template("levTail", function()
		local b = Mesh.new()
		local rings = {}
		for i = 0, 6 do
			local t = i / 6
			rings[i + 1] = Mesh.ring(CFrame.new(0, 0, 22 - 32 * t), 3 + 15 * t, 2.6 + 14.4 * t, 16, 2.2)
		end
		b:loft(rings, SIDE)
		b:paint(function(p)
			return skin(p, 8)
		end)
		for _, s in { -1, 1 } do
			local fl: { { Vector3 } } = {}
			for i = 0, 7 do
				local t = i / 7
				local cf = CFrame.new(V(s * t * 20, sin(t * 2) * 1.6, 20 + t * t * 13))
					* CFrame.Angles(0, -s * pi / 2, 0)
				fl[i + 1] = Mesh.ring(cf, 12 * (1 - t) ^ 0.6 + 0.5, 1.6 * (1 - t) + 0.2, 10)
			end
			b:loft(fl, { BACK, BACK, SIDE, SIDE, SIDE, C(90, 150, 180), C(126, 232, 220), C(126, 232, 220) })
		end
		b:shade({ low = 0.84, high = 1.05, under = 0.1, grain = 0.04 })
		return b:build({ smooth = 55, material = Enum.Material.SmoothPlastic, name = "LevTail" })
	end)
end

------------------------------------------------------------------ sky-whale: gentle, round, star-freckled (faces -Z)

local WB, WS, WU = C(38, 92, 120), C(74, 148, 164), C(255, 236, 214)

local function whaleSkin(p: Vector3): Color3
	local h = p.Y / 5
	local c = WB:Lerp(WS, smooth(0.6, -0.1, h) :: number):Lerp(WU, smooth(-0.1, -0.34, h) :: number)
	local star = smooth(0.4, 0.5, noise(p.X * 0.6, p.Y * 0.6, p.Z * 0.6) + 0.06)
	return if h > 0 then c:Lerp(C(196, 250, 236), star * 0.85) else c
end

function Scenery.whaleBody(): MeshPart?
	return template("whaleBody", function()
		local b = Mesh.new()
		local rings = {}
		local prof = {
			{ 11, 5.4, 5, 0.6 },
			{ 7, 8, 7.4, 0.3 },
			{ 1, 10.6, 9.4, 0 },
			{ -5, 11.6, 9.8, -0.2 },
			{ -10, 10.8, 8.6, -0.5 },
			{ -14, 8.2, 6.2, -1 },
			{ -16.4, 4.6, 3.4, -1.5 },
			{ -17.2, 1.2, 1, -1.6 },
		}
		for i, p in prof do
			rings[i] = Mesh.ring(CFrame.new(0, p[4], p[1]), p[2], p[3], 22, 2.2)
		end
		b:loft(rings, WS)
		b:paint(function(p)
			local c = whaleSkin(p)
			local pleat = abs(((p.X + 40) / 1.5) % 1 - 0.5) * 2
			if p.Y < -2 then
				c = c:Lerp(C(226, 186, 186), pleat * 0.55)
			end
			local lip = abs(p.Y + 1.3 - math.max(0, (p.Z + 9) * 0.2))
			return if p.Z < -5 and lip < 0.35 then C(26, 40, 66) else c
		end)
		for _, s in { -1, 1 } do
			b:blob(V(1.7, 1.7, 1.7), 2, CFrame.new(s * 5, 0.2, -8.6), C(250, 244, 230))
			b:blob(V(1.15, 1.3, 1.2), 2, CFrame.new(s * 5.45, 0.2, -8.8), C(30, 26, 52))
			b:blob(V(0.4, 0.4, 0.4), 1, CFrame.new(s * 5.95, 0.6, -9.1), C(255, 255, 255))
		end
		b:extrude(
			{ V2(-2, 0), V2(2.4, 0), V2(3.4, 2.6), V2(0.8, 1.9) },
			0.7,
			0.2,
			CFrame.new(0, 3.6, 7) * CFrame.Angles(0, -pi / 2, 0),
			WB
		)
		b:shade({ low = 0.86, high = 1.05, under = 0.08, grain = 0.03 })
		return b:build({ smooth = 60, material = Enum.Material.SmoothPlastic, name = "WhaleBody" })
	end)
end

function Scenery.whaleTail(): MeshPart?
	return template("whaleTail", function()
		local b = Mesh.new()
		local rings = {}
		for i = 0, 5 do
			local t = i / 5
			rings[i + 1] = Mesh.ring(CFrame.new(0, 0.6, 12 - 13 * t), 1 + 4.6 * t, 0.9 + 4.2 * t, 16, 2.2)
		end
		b:loft(rings, WS)
		b:paint(whaleSkin)
		for _, s in { -1, 1 } do
			local fl: { { Vector3 } } = {}
			for i = 0, 7 do
				local t = i / 7
				local cf = CFrame.new(V(s * t * 9, 0.6 + sin(t * 2) * 0.8, 11 + t * t * 6))
					* CFrame.Angles(0, -s * pi / 2, 0)
				fl[i + 1] = Mesh.ring(cf, 5.6 * (1 - t) ^ 0.6 + 0.3, 0.9 * (1 - t) + 0.12, 10)
			end
			b:loft(fl, { WB, WB, WS, WS, WS, C(130, 200, 200), C(196, 250, 236), C(196, 250, 236) })
		end
		b:shade({ low = 0.86, high = 1.05, under = 0.08, grain = 0.03 })
		return b:build({ smooth = 60, material = Enum.Material.SmoothPlastic, name = "WhaleTail" })
	end)
end

-- A flipper reaching out along +X (side 1) or -X (side -1) from the shoulder.
function Scenery.whaleFin(side: number): MeshPart?
	return template("whaleFin" .. side, function()
		local b = Mesh.new()
		local wing: { { Vector3 } } = {}
		for i = 0, 7 do
			local t = i / 7
			local cf = CFrame.new(V(side * t * 13, -sin(t * 2) * 1.6, t * t * 6)) * CFrame.Angles(0, -side * pi / 2, 0)
			wing[i + 1] = Mesh.ring(cf, 5 * (1 - t) ^ 0.6 + 0.4, 0.9 * (1 - t) + 0.14, 10)
		end
		b:loft(wing, { WB, WB, WS, WS, WS, C(130, 200, 200), C(196, 250, 236), C(196, 250, 236) })
		b:shade({ low = 0.86, high = 1.05, under = 0.08, grain = 0.03 })
		return b:build({ smooth = 60, material = Enum.Material.SmoothPlastic, name = "WhaleFin" })
	end)
end

return Scenery
