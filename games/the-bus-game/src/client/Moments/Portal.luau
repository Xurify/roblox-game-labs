--!strict
--!native
--[[ Portal: what the bus drives through when one landscape becomes another. A brick bridge into the town, a rock into the sea,
a book of paper arches into the paper land, a quilt over hoops into the fields. Lamps slide past, and in the middle, where
nothing of the outside can be seen, the landscapes change places. Is the new one not carved yet, the tunnel simply goes on.

Road asks for it (Road.portal) when a leg begins in another landscape:
  local p = Portal.open(road, kind)     -- kind = the new landscape, "SEA" "PAPER" "WIRES" "TOWN"
  p.at, p.swap, p.last                  studs after the start of the leg: entrance, change, and where the road may bend again
  p:zones(from)                         ground that must stay empty, for Road.zones
  p:veil(distance)                      0 to 1, the mist in the middle of it
  p:wait(distance)                      the new landscape is not ready: moves the way out further away, unseen
  p:step(pose, distance) -> boolean     pose = the road at the entrance, seen from the bus. false = far behind, forget it
  p:roof(distance)                      true while no rain falls on the bus
  Portal.load(kind)                     carves it (yields); open() does it by itself ]]
local Kit = script.Parent.Parent.Road.Kit
local Carve = require(Kit.Carve)
local Mesh = require(Kit.Mesh)

local Portal = {}
Portal.__index = Portal

local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos, exp, abs, noise, floor = math.pi, math.sin, math.cos, math.exp, math.abs, math.noise, math.floor
local WHITE = Color3.new(1, 1, 1)

local START, LONG, EVERY = 152, 180, 30 -- studs. A stop's own ground ends 130 studs ahead of the bus
local HALF, SIDE, FLOOR = 13, 8, -1.42 -- half width, height of the straight walls
local WIDE = 52 -- half width that has to stay empty for the front
local DEEP = -9 -- it stands on the ground of the sea

type Skin = {
	wall: (p: Vector3, u: number, z: number) -> (Color3, number), -- colour, and how far it comes in
	front: (p: Vector3, k: number) -> (Color3, number), -- colour, and how far it comes out
	top: (x: number) -> number, -- height of the front
	material: Enum.Material,
	rib: ((b: any, z: number) -> ())?,
	ribs: number,
	lip: Color3,
	path: Color3, -- the floor
	bulb: Color3,
	light: Color3,
	extra: ((b: any, g: any) -> ())?, -- what stands at the front. g = what glows there
	smooth: number,
	wide: number, -- half width of the front
	hull: Color3, -- the outside of the tunnel
	flood: { { number } }, -- lamps on the ground that light the front: x, brightness, and x it looks at
}

local function hash(a: number, b: number): number
	local x = sin(a * 127.1 + b * 311.7) * 43758.5
	return x - floor(x)
end
local function mul(col: Color3, k: number): Color3
	return Color3.new(math.min(col.R * k, 1), math.min(col.G * k, 1), math.min(col.B * k, 1))
end

-- once around, from the floor on the left to the floor on the right
local ROUND = 26
local function arch(k: number, grow: number): Vector3
	local up = SIDE - FLOOR
	local len = up * 2 + pi * HALF
	local s = k * len
	if s < up then
		return v3(-HALF - grow, FLOOR + s, 0)
	elseif s > len - up then
		return v3(HALF + grow, FLOOR + len - s, 0)
	end
	local a = (s - up) / HALF
	return v3(-cos(a) * (HALF + grow), SIDE + sin(a) * (HALF * 0.86 + grow), 0)
end

local BRICK, CREAM, WOOD = c(150, 74, 62), c(236, 214, 176), c(128, 80, 56)
local QUILT = { c(74, 138, 92), c(214, 164, 62), c(48, 104, 84), c(196, 92, 62), c(232, 212, 160), c(98, 158, 104) }
local TILE = c(62, 132, 138)
local BULBS = { c(196, 146, 74), c(186, 86, 66), c(92, 156, 146), c(200, 164, 96) }
local PAPER = { c(120, 74, 168), c(170, 92, 172), c(92, 60, 150), c(214, 128, 164), c(236, 188, 172) }

local SKINS: { [string]: Skin } = {
	TOWN = {
		wall = function(p, _, z)
			local tone = 0.86 + noise(p.Y * 0.4, z * 0.21, 3) * 0.3
			return if p.Y < 2.6 then mul(c(52, 86, 98), tone) else mul(BRICK, tone), 0
		end,
		front = function(p, k)
			local course = if floor(p.Y / 6.2) % 2 == 0 then 1 else 0.93
			return mul(BRICK, (0.92 + noise(p.X * 0.12, p.Y * 0.16, 8) * 0.3) * course * (1 - k * 0.1)), 0
		end,
		top = function()
			return 30
		end,
		wide = 25,
		hull = c(92, 56, 66),
		flood = { { -17, 5, -22 }, { 17, 5, 22 }, { -40, 3.4, -30 }, { 40, 3.4, 30 } },
		material = Enum.Material.Brick,
		ribs = 15,
		rib = function(b, z)
			local path = {}
			for i = 0, ROUND do
				local p = arch(i / ROUND, 0)
				local out = (p - v3(0, math.min(p.Y, SIDE), 0)) * v3(1, 1, 0)
				path[i + 1] = { p = p + v3(0, 0, z), u = out.Unit, v = v3(0, 0, 1) }
			end
			Carve.sweep(b, path, Carve.bar(-0.7, 0.4, -0.8, 0.8, 0.2), c(196, 158, 122))
		end,
		lip = CREAM,
		path = c(96, 92, 116),
		bulb = c(170, 118, 66),
		light = c(255, 178, 96),
		smooth = 30,
		extra = function(b, g)
			-- a town gate: two round towers with pointed hats, and steps up to a clock between them
			for i = 0, 3 do
				local w = 34 - i * 8.6
				b:box(v3(w, 4.6, 2.6), 0.2, cf(0, 32 + i * 4.2, 0), mul(BRICK, 1.02 - i * 0.03))
				b:box(v3(w + 1, 0.8, 3.4), 0.2, cf(0, 34.4 + i * 4.2, 0), CREAM)
			end
			b:box(v3(36, 1.2, 3.2), 0.25, cf(0, 29.6, 0.5), CREAM)
			b:lathe({ v2(3.5, 0), v2(3.9, 0.5), v2(3.5, 1), v2(3, 0.7) }, 26, cf(0, 37.4, 1) * ang(pi / 2, 0, 0), CREAM)
			g:lathe(
				{ v2(3.1, 0), v2(3.1, 0.1), v2(0, 0.12) },
				26,
				cf(0, 37.4, 1.5) * ang(pi / 2, 0, 0),
				c(176, 140, 88)
			)
			b:box(v3(0.4, 2.6, 0.3), 0.1, cf(0, 38.4, 1.9), c(44, 36, 60))
			b:box(v3(0.4, 1.9, 0.3), 0.1, cf(0.7, 37.1, 1.9) * ang(0, 0, 1.1), c(44, 36, 60))
			for _, s in { -1, 1 } do
				local at = cf(s * 26, 0, 1)
				local r = 9.4
				b:lathe({
					v2(r + 1, DEEP),
					v2(r + 1, 2.2),
					v2(r, 3),
					v2(r, 15),
					v2(r, 15),
					v2(r + 0.5, 15.2),
					v2(r + 0.5, 16.2),
				}, 28, at, { c(70, 82, 104), c(86, 96, 118), CREAM, BRICK, CREAM, CREAM, CREAM })
				b:lathe({
					v2(r, 16.2),
					v2(r, 29),
					v2(r + 0.2, 29.2),
					v2(r + 1.7, 31.4),
					v2(r + 1.7, 33.4),
					v2(r + 0.6, 33.6),
				}, 28, at, { BRICK, mul(BRICK, 1.06), CREAM, CREAM, CREAM, CREAM })
				b:lathe(
					{ v2(r + 2.6, 32.8), v2(r + 1.6, 34.6), v2(6.6, 43), v2(2.6, 53), v2(0.25, 61), v2(0, 61.2) },
					28,
					at,
					{ TILE, mul(TILE, 1.15), mul(TILE, 0.95), mul(TILE, 1.1), mul(TILE, 1.2), CREAM }
				)
				g:blob(v3(1.3, 1.3, 1.3), 2, at * cf(0, 61.6, 0), c(196, 150, 84))
				-- small windows, some of them still awake
				for row, y in { 8.4, 21.5 } do
					for i = -2, 2 do
						local out = at * ang(0, i * 0.62, 0) * cf(0, y, r)
						local pts = { v2(-1.15, -2.1), v2(1.15, -2.1) }
						for k = 0, 6 do
							local a = k / 6 * pi
							table.insert(pts, v2(cos(a) * 1.15, 0.9 + sin(a) * 1.15))
						end
						b:box(v3(3.2, 0.6, 1.1), 0.12, out * cf(0, -2.5, 0.1), CREAM)
						b:tube({
							(out * cf(-1.35, -2.2, 0.1)).Position,
							(out * cf(-1.35, 1, 0.1)).Position,
							(out * cf(-0.7, 2.2, 0.1)).Position,
							(out * cf(0.7, 2.2, 0.1)).Position,
							(out * cf(1.35, 1, 0.1)).Position,
							(out * cf(1.35, -2.2, 0.1)).Position,
						}, 0.26, 5, CREAM)
						if hash(i * s, row) > 0.42 then
							g:extrude(pts, 0.3, 0.03, out, c(188, 132, 62))
						else
							b:extrude(pts, 0.3, 0.03, out, c(36, 44, 82))
						end
						b:box(v3(0.18, 4.4, 0.2), 0.04, out * cf(0, -0.1, 0.24), CREAM)
						b:box(v3(2.3, 0.18, 0.2), 0.04, out * cf(0, 0, 0.24), CREAM)
					end
				end
			end
		end,
	},
	SEA = {
		wall = function(p, u, z)
			local n = noise(p.X * 0.13, p.Y * 0.13, z * 0.11) + noise(p.X * 0.33, p.Y * 0.33, z * 0.3) * 0.5
			local wet = if p.Y < 1.5 then 0.72 else 1
			local vein = if noise(u * 9, z * 0.05, 4) > 0.34 then 1.35 else 1
			return mul(c(74, 88, 128), (0.9 + n * 0.5) * wet * vein), 0.7 + n * 1.5
		end,
		front = function(p, k)
			local n = noise(p.X * 0.07, p.Y * 0.09, 2) + noise(p.X * 0.21, p.Y * 0.2, 5) * 0.5
			local grass = p.Y > 33 + noise(p.X * 0.11, 1, 1) * 8
			return if grass then mul(c(58, 122, 118), 0.9 + n * 0.5) else mul(c(82, 94, 136), 0.85 + n * 0.6),
				k * (2 + n * 9) * (1 - k * 0.6)
		end,
		top = function(x)
			return math.max(0, 1 - (x / 51) ^ 2) ^ 0.62 * 40 + noise(x * 0.06, 3, 3) * 15
		end,
		wide = 50,
		hull = c(62, 78, 118),
		flood = { { -19, 4, -20 }, { 19, 4, 20 }, { -42, 2.4, -34 }, { 42, 2.4, 34 } },
		extra = function(b, g)
			-- a small lighthouse on top of the rock
			local at = cf(-29, 31, -5)
			local red, cream = c(198, 74, 62), c(240, 226, 200)
			b:lathe(
				{ v2(4.4, -8), v2(3.9, 3), v2(3.9, 3), v2(3.4, 9), v2(3.4, 9), v2(2.9, 15), v2(2.9, 15), v2(2.6, 20) },
				20,
				at,
				{ cream, cream, red, red, cream, cream, red, red }
			)
			b:lathe({ v2(2.6, 20), v2(4, 20.6), v2(4, 21.3), v2(1.9, 21.4) }, 20, at, c(52, 58, 92))
			g:lathe({ v2(1.8, 21.3), v2(1.9, 24.6), v2(0, 24.8) }, 16, at, c(214, 170, 96))
			b:lathe({ v2(3.1, 24.4), v2(2.4, 26), v2(0.2, 28.6), v2(0, 28.8) }, 20, at, red)
			for i = 0, 4 do
				local a = i / 5 * 2 * pi
				b:tube(
					{ at * v3(cos(a) * 2.2, 21.2, sin(a) * 2.2), at * v3(cos(a) * 2.2, 24.6, sin(a) * 2.2) },
					0.14,
					5,
					red
				)
			end
			g:box(v3(1.1, 1.8, 0.3), 0.05, at * cf(0, 6, 3.7), c(190, 134, 66))
			g:box(v3(1, 1.6, 0.3), 0.05, at * cf(0.3, 13, 3.1), c(190, 134, 66))
			-- grass that hangs over the edge
			for i = 1, 46 do
				local x = (hash(i, 1) - 0.5) * 78
				local y = math.max(0, 1 - (x / 51) ^ 2) ^ 0.62 * 40 + noise(x * 0.06, 3, 3) * 15
				local h = 1.6 + hash(i, 2) * 2.4
				local lean = (hash(i, 3) - 0.5) * 2.4
				b:tube(
					{ v3(x, y - 0.9, 1.4), v3(x + lean * 0.4, y + h * 0.6, 2), v3(x + lean, y + h, 2.6) },
					function(k: number): number
						return 0.3 * (1 - k) + 0.03
					end,
					4,
					mul(c(70, 146, 124), 0.8 + hash(i, 4) * 0.5)
				)
			end
		end,
		material = Enum.Material.Slate,
		ribs = 0,
		lip = c(104, 114, 150),
		path = c(92, 100, 132),
		bulb = c(162, 116, 70),
		light = c(255, 186, 104),
		smooth = 24,
	},
	PAPER = {
		wall = function(p, u, z)
			-- a lantern: light comes through the paper, brighter near the lamps, with hills cut out of it
			local hill = 7 + noise(z * 0.045, u * 2 // 1, 2) * 9 + noise(z * 0.16, u * 2 // 1, 5) * 3
			local tone = 0.95 + noise(p.Y * 0.3, z * 0.3, 6) * 0.12
			if p.Y < hill * 0.62 then
				return mul(PAPER[3], 0.72 * tone), -1.6
			elseif p.Y < hill then
				return mul(PAPER[1], 0.95 * tone), -1.6
			end
			return mul(c(226, 138, 150):Lerp(c(248, 196, 160), math.clamp((p.Y - 6) / 16, 0, 1)), tone), -1.6
		end,
		front = function(p, k)
			local line = if floor((p.Y + sin(p.X * 0.05) * 3) / 5.5) % 2 == 0 then 1 else 0.965
			return mul(PAPER[4], (1.05 - k * 0.2) * line), 0
		end,
		top = function(x)
			return 24 + noise(x * 0.07, 2, 1) * 9 + noise(x * 0.35, 1, 1) * 1.4
		end,
		wide = 40,
		hull = c(96, 60, 142),
		flood = { { -18, 3.6, -20 }, { 18, 3.6, 20 }, { -38, 2.4, -32 }, { 38, 2.4, 32 } },
		material = Enum.Material.SmoothPlastic,
		ribs = 15,
		rib = function(b, z)
			-- one sheet with a waved edge, cut by hand, a little different every time
			local n = floor(-z / 15 + 0.5)
			local col = PAPER[n % #PAPER + 1]
			local inner, outer, back = {}, {}, {}
			for i = 0, ROUND * 2 do
				local k = i / (ROUND * 2)
				local wave = abs(sin(k * pi * (7 + n % 3) + n)) * 1.5 + noise(k * 22, n, 1) * 0.5
				local p, q = arch(k, -0.6 + wave * 0.75), arch(k, 4)
				inner[i + 1] = b:vert(p + v3(0, 0, z), mul(col, 1.18))
				back[i + 1] = b:vert(p + (q - p) * 0.12 + v3(0, 0, z), col)
				outer[i + 1] = b:vert(q + v3(0, 0, z), mul(col, 0.6))
			end
			for i = 1, ROUND * 2 do
				for _, side in { 1, -1 } do
					Carve.face(b, inner[i], inner[i + 1], back[i + 1], back[i], v3(0, 0, side))
					Carve.face(b, back[i], back[i + 1], outer[i + 1], outer[i], v3(0, 0, side))
				end
			end
		end,
		lip = c(246, 224, 214),
		path = c(104, 66, 146),
		bulb = c(170, 128, 86),
		light = c(255, 190, 130),
		smooth = 10,
		extra = function(b, g)
			-- behind the first sheet two more, each cut a little higher: hills behind hills
			local function sheet(z: number, wide: number, col: Color3, top: (number) -> number)
				local low, high = {}, {}
				local n = 60
				for i = 0, n do
					local x = (i / n * 2 - 1) * wide
					local y = top(x)
					local hole = if abs(x) < HALF then SIDE + math.sqrt(1 - (x / HALF) ^ 2) * HALF * 0.86 else DEEP
					low[i] = b:vert(v3(x, math.min(hole, y), z), mul(col, 0.8))
					high[i] = b:vert(v3(x, y, z), mul(col, 1.1))
				end
				for i = 0, n - 1 do
					Carve.face(b, low[i], low[i + 1], high[i + 1], high[i], v3(0, 0, 1))
					Carve.face(b, low[i], low[i + 1], high[i + 1], high[i], v3(0, 0, -1))
				end
			end
			sheet(-2.4, 47, PAPER[2], function(x)
				return 35 + noise(x * 0.055, 4, 2) * 13 + abs(noise(x * 0.24, 2, 7)) * 3
			end)
			sheet(-5, 51, PAPER[1], function(x)
				-- pointed fir trees
				local t = abs((x / 7.5) % 1 - 0.5) * 2
				local tall = 6 + hash(floor(x / 7.5), 4) * 9
				return 38 - (x / 51) ^ 2 * 12 + tall * math.max(0, 1 - t * 1.3)
			end)
			-- stars on threads, and a moon
			for i, q in { v3(-33, 49, -1), v3(-22, 57, -1), v3(24, 53, -1), v3(36, 45, -1), v3(6, 60, -1) } do
				local pts = {}
				local r = 1.5 + hash(i, 2) * 1.1
				for k = 0, 9 do
					local a = k / 10 * 2 * pi + i
					local d = if k % 2 == 0 then r else r * 0.45
					pts[k + 1] = v2(cos(a) * d, sin(a) * d)
				end
				g:extrude(pts, 0.3, 0.04, cf(q), c(206, 168, 104))
				b:tube({ q - v3(0, 24, 0), q - v3(0, r * 0.4, 0) }, 0.07, 4, c(246, 224, 214))
			end
		end,
	},
	WIRES = {
		wall = function(_, u, z)
			local i, j = floor(u * 11), floor(z / 5)
			local col = QUILT[floor(hash(i, j) * #QUILT) + 1]
			-- cushions between the seams
			local a, d = u * 11 % 1 - 0.5, z / 5 % 1 - 0.5
			local puff = (1 - (a * 2) ^ 4) * (1 - (d * 2) ^ 4)
			return mul(col, 0.62 + puff * 0.42), puff * 0.8 - 0.3
		end,
		front = function(p, k)
			local i, j = floor(p.X / 7.5 + 100), floor(p.Y / 7.5 + 100)
			local a, d = p.X / 7.5 % 1 - 0.5, p.Y / 7.5 % 1 - 0.5
			local puff = (1 - (a * 2) ^ 4) * (1 - (d * 2) ^ 4)
			return mul(QUILT[floor(hash(i, j) * #QUILT) + 1], 0.6 + puff * 0.45), puff * 1.6 + sin(k * pi) * 5
		end,
		top = function(x)
			return 41 * math.sqrt(math.max(0.02, 1 - (x / 45) ^ 2))
		end,
		wide = 44,
		hull = c(64, 112, 88),
		flood = { { -18, 5, -20 }, { 18, 5, 20 }, { -40, 3, -30 }, { 40, 3, 30 } },
		extra = function(b, g)
			-- a string of small bulbs over the way in, pegs along the edge of the blanket
			for row, grow in { 3, 9.5 } do
				local n = if row == 1 then 15 else 21
				local pts = {}
				for i = 0, n * 4 do
					local k = 0.13 + i / (n * 4) * 0.74
					local sag = abs(sin(i / 4 * pi)) ^ 0.6 * 1.3 - 1.3
					pts[i + 1] = arch(k, grow + sag) + v3(0, 0, 5.2)
				end
				b:tube(pts, 0.1, 4, c(44, 40, 60))
				for i = 0, n do
					local p = arch(0.13 + i / n * 0.74, grow - 2) + v3(0, 0, 5.4)
					g:blob(v3(0.95, 1.2, 0.95), 2, cf(p), BULBS[i % #BULBS + 1])
				end
			end
			for i = 0, 12 do
				local x = -36 + i * 6
				local y = 41 * math.sqrt(math.max(0.02, 1 - (x / 45) ^ 2))
				b:box(v3(0.9, 3.4, 1.2), 0.2, cf(x, y + 0.4, 1.4) * ang(0, 0, -x * 0.012), WOOD)
			end
		end,
		material = Enum.Material.Fabric,
		ribs = 15,
		rib = function(b, z)
			local pts = {}
			for i = 0, ROUND do
				pts[i + 1] = arch(i / ROUND, -0.5) + v3(0, 0, z)
			end
			b:tube(pts, 0.36, 7, WOOD)
		end,
		lip = c(232, 190, 96),
		path = c(108, 118, 88),
		bulb = c(166, 122, 70),
		light = c(255, 196, 112),
		smooth = 50,
	},
}

local function glowAt(z: number): number
	local d = -z % EVERY
	d = math.min(d, EVERY - d)
	return exp(-(d / 7.5) ^ 2)
end

local function wallPart(skin: Skin): MeshPart?
	local b = Mesh.new()
	local rows = {}
	local deep = floor(LONG / 2.5)
	for i = 0, deep do
		local z = -i * 2.5
		local g = glowAt(z)
		rows[i] = {}
		for k = 0, ROUND do
			local p = arch(k / ROUND, 0)
			local col, come = skin.wall(p, k / ROUND, z)
			local mid = v3(0, math.min(p.Y, SIDE), 0)
			local q = p + (mid - p).Unit * come
			-- a pool of light around every lamp, dark under the roof between them
			local high = math.clamp((q.Y - 11) / 12, 0, 1)
			local k2 = 0.4 + g * (0.95 - high * 0.35) - high * 0.1
			local warm = Color3.new(
				math.min(col.R * k2 * (1 + g * 0.2), 1),
				math.min(col.G * k2, 1),
				math.min(col.B * k2 * (1 - g * 0.22), 1)
			)
			rows[i][k] = b:vert(v3(q.X, q.Y, z), warm)
		end
	end
	for i = 0, deep - 1 do
		for k = 0, ROUND - 1 do
			local p = b.p[rows[i][k]]
			Carve.face(b, rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], v3(-p.X, SIDE - p.Y, 0))
		end
	end
	-- the floor: a road in the middle, a raised edge on both sides
	local line = {
		{ -HALF - 1, 0.95 },
		{ -9.4, 0.95 },
		{ -9.1, 0.86 },
		{ -9.1, 0 },
		{ 0, 0.05 },
		{ 9.1, 0 },
		{ 9.1, 0.86 },
		{ 9.4, 0.95 },
		{ HALF + 1, 0.95 },
	}
	local before: { number }? = nil
	for i = 0, floor(LONG / 5) do
		local z = -i * 5
		local g = glowAt(z)
		local row = {}
		for k, q in line do
			local edge = if k <= 3 or k >= 7 then 1.12 else 0.84
			row[k] =
				b:vert(v3(q[1], FLOOR + q[2], z), mul(skin.path, (0.5 + g * 0.6) * edge * (0.94 + hash(i, k) * 0.12)))
		end
		local was = before
		if was then
			for k = 1, #line - 1 do
				local side = if k == 3 then v3(1, 0.2, 0) elseif k == 6 then v3(-1, 0.2, 0) else v3(0, 1, 0)
				Carve.face(b, was[k], was[k + 1], row[k + 1], row[k], side)
			end
		end
		before = row
	end
	return b:build({ smooth = skin.smooth, name = "Tunnel", material = skin.material, uv = 6 })
end
-- its own mesh: one alone would have too many corners
local function ribPart(skin: Skin): MeshPart?
	if not skin.rib then
		return nil
	end
	local b = Mesh.new()
	for z = 0, LONG, skin.ribs do
		skin.rib(b, -z)
	end
	return b:build({ smooth = skin.smooth, name = "Ribs", material = skin.material, uv = 6 })
end

local function frontPart(skin: Skin): (MeshPart?, MeshPart?)
	local b, glow = Mesh.new(), Mesh.new()
	local rows = {}
	local n, deep = ROUND * 2, 9
	for i = 0, n do
		local p = arch(i / n, 0)
		local d = (p - v3(0, FLOOR, 0)).Unit
		-- from the arch outwards until the edge of the front
		local far = math.min(if abs(d.X) > 1e-3 then skin.wide / abs(d.X) else 1e3, 200)
		for _ = 1, 12 do
			local x, y = d.X * far, FLOOR + d.Y * far
			if y > skin.top(x) then
				far -= (y - skin.top(x)) * 0.7 / math.max(d.Y, 0.2)
			end
		end
		local q = v3(d.X * far, FLOOR + d.Y * far, 0)
		rows[i] = {}
		for k = 0, deep do
			local t = k / deep
			local at = p:Lerp(q, t)
			local col, out = skin.front(at, t)
			rows[i][k] = b:vert(v3(at.X, at.Y, if k == 0 then 0.3 else 0.3 + out), mul(col, 0.62 + 0.4 * (1 - t) ^ 2))
		end
	end
	for i = 0, n - 1 do
		for k = 0, deep - 1 do
			Carve.face(b, rows[i][k], rows[i + 1][k], rows[i + 1][k + 1], rows[i][k + 1], v3(0, 0, 1))
		end
	end
	local path = {}
	for i = 0, ROUND do
		local p = arch(i / ROUND, 0)
		path[i + 1] =
			{ p = p + v3(0, 0, 0.4), u = ((p - v3(0, math.min(p.Y, SIDE), 0)) * v3(1, 1, 0)).Unit, v = v3(0, 0, 1) }
	end
	Carve.sweep(b, path, Carve.bar(-0.5, 1.7, -0.9, 0.9, 0.25), skin.lip)
	for _, side in { -1, 1 } do
		-- down to the ground, whatever that is
		local w = skin.wide - HALF
		local col = skin.front(v3(side * (HALF + w / 2), 1, 0), 0.5)
		b:box(v3(w, FLOOR - DEEP, 2), 0.1, cf(side * (HALF + w / 2), (FLOOR + DEEP) / 2, -0.7), mul(col, 0.7))
	end
	if skin.extra then
		skin.extra(b, glow)
	end
	return b:build({ smooth = skin.smooth, name = "Front", material = skin.material, uv = 6 }),
		if #glow.f > 0 then glow:build({ smooth = 40, name = "Windows", material = Enum.Material.Neon }) else nil
end

-- What you see of the tunnel from the side and from behind.
local function hullPart(skin: Skin): MeshPart?
	local b = Mesh.new()
	local rows = {}
	for i = 0, 12 do
		rows[i] = {}
		for k = 0, ROUND do
			local p = arch(k / ROUND, 2.6 + noise(k * 0.4, i, 5) * 1.6)
			rows[i][k] = b:vert(
				v3(p.X, if k == 0 or k == ROUND then DEEP else p.Y, -i / 12 * LONG),
				mul(skin.hull, 0.8 + noise(k * 0.5, i * 0.7, 2) * 0.4)
			)
		end
	end
	for i = 0, 11 do
		for k = 0, ROUND - 1 do
			local p = b.p[rows[i][k]]
			Carve.face(b, rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], v3(p.X, p.Y - SIDE, 0))
		end
	end
	return b:build({ smooth = 60, name = "Hull", material = skin.material, uv = 6 })
end

local function lampPart(skin: Skin): (MeshPart?, MeshPart?)
	local b, g = Mesh.new(), Mesh.new()
	for z = 0, LONG, EVERY do
		for _, s in { -1, 1 } do
			local at = v3(s * (HALF - 1.7), 9.4, -z)
			b:tube({ at + v3(s * 1.9, 1.1, 0), at + v3(s * 0.7, 1.6, 0), at + v3(0, 1.1, 0) }, 0.14, 6, c(60, 54, 78))
			b:lathe({ v2(1.05, 0.2), v2(0.85, 0.75), v2(0.25, 1.05), v2(0, 1.1) }, 14, cf(at), c(38, 104, 108))
			g:blob(v3(1.15, 1.3, 1.15), 2, cf(at), WHITE)
		end
	end
	b:shade({ low = 0.8, high = 1, grain = 0.05 })
	return b:build({ smooth = 50, name = "Arms" }),
		g:build({ smooth = 80, name = "Bulbs", material = Enum.Material.Neon, color = skin.bulb })
end

type Made = { parts: { BasePart }, homes: { CFrame }, model: Model, floods: { SpotLight } }
local made: { [string]: Made } = {}
local loading: { [string]: boolean } = {}
function Portal.load(kind: string)
	if made[kind] then
		return
	end
	while loading[kind] do
		task.wait()
	end
	if made[kind] then
		return
	end
	loading[kind] = true
	local skin = SKINS[kind] or SKINS.TOWN
	local model = Instance.new("Model")
	model.Name = "Portal"
	local m: Made = { parts = {}, homes = {}, model = model, floods = {} }
	local function add(p: BasePart?, at: CFrame?)
		if p then
			p.Anchored = true
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			p.Parent = model
			local off = p:GetAttribute("Offset")
			table.insert(m.parts, p)
			table.insert(
				m.homes,
				(at or CFrame.identity) * (if typeof(off) == "Vector3" then cf(off) else CFrame.identity)
			)
		end
	end
	local left = 5
	for _, make in { wallPart, ribPart, hullPart } do
		task.spawn(function()
			add(make(skin))
			left -= 1
		end)
	end
	task.spawn(function()
		local f, windows = frontPart(skin)
		for _, p in { f, windows } :: { MeshPart } do
			if p == windows then
				p.CastShadow = false
			end
			add(p:Clone(), cf(0, 0, -LONG) * ang(0, pi, 0))
			add(p)
		end
		left -= 1
	end)
	task.spawn(function()
		local arms, bulbs = lampPart(skin)
		add(arms)
		add(bulbs)
		if bulbs then
			bulbs.CastShadow = false
		end
		left -= 1
	end)
	while left > 0 do
		task.wait()
	end
	for z = 0, LONG - 1, EVERY do
		-- left and right in turn, so that the light swings through the bus
		local p = Carve.part(nil, Vector3.one * 0.2, CFrame.identity, WHITE)
		p.Transparency = 1
		p.CastShadow = false
		p.Name = "TunnelLight"
		local l = Instance.new("PointLight")
		l.Color = skin.light
		l.Range = 27
		l.Brightness = 1.35
		l.Shadows = false
		l.Parent = p
		add(p, cf(if z / EVERY % 2 == 0 then -10.4 else 10.4, 9, -z))
	end
	-- light from the ground up the front, so that it stands there like something on a stage
	for _, q in skin.flood do
		local p = Carve.part(nil, Vector3.one * 0.2, CFrame.identity, WHITE)
		p.Transparency = 1
		p.CastShadow = false
		p.Name = "Flood"
		local l = Instance.new("SpotLight")
		l.Face = Enum.NormalId.Front
		l.Color = skin.light
		l.Range, l.Angle, l.Brightness, l.Shadows = 60, 84, q[2], false
		l.Parent = p
		add(p, CFrame.lookAt(v3(q[1], -1, 21), v3(q[3], 21, 1)))
		table.insert(m.floods, l)
	end
	loading[kind] = nil
	made[kind] = m
end

export type Portal = typeof(setmetatable(
	{} :: {
		at: number,
		swap: number,
		last: number,
		kind: string,
		made: Made?,
		goals: { CFrame },
		shift: number,
		swapped: boolean,
		lit: boolean?,
	},
	Portal
))

function Portal.open(_: any, kind: string): Portal
	local self: Portal = setmetatable({
		at = START,
		swap = START + 78,
		last = START + LONG + 24,
		kind = kind,
		made = made[kind],
		goals = {},
		shift = 0,
		swapped = false,
	}, Portal)
	if not self.made then
		task.spawn(function()
			Portal.load(kind)
			self.made = made[kind]
		end)
	end
	return self
end

function Portal.zones(self: Portal, from: number): { { x0: number, x1: number, z0: number, z1: number, s: number } }
	local s = from + self.at
	return {
		{ x0 = -18, x1 = 18, z0 = -LONG - 10, z1 = 10, s = s },
		{ x0 = -WIDE, x1 = WIDE, z0 = -9, z1 = 12, s = s },
		{ x0 = -WIDE, x1 = WIDE, z0 = -LONG - 12, z1 = -LONG + 9, s = s },
	}
end

function Portal.veil(self: Portal, distance: number): number
	local u = distance - self.at
	-- it closes when the walls are around us, and lifts when the new light has come
	local close = math.clamp((u - 2) / 66, 0, 1)
	local open = if self.swapped then math.clamp((u - 112) / 82, 0, 1) else 0
	local k = close * (1 - open)
	return k * k * (3 - 2 * k) * 0.92
end

function Portal.wait(self: Portal, distance: number)
	-- the lamps repeat every EVERY studs, so nobody sees that the tunnel stays where it is
	while distance > self.swap + EVERY do
		self.at += EVERY
		self.swap += EVERY
		self.last += EVERY
	end
end

function Portal.roof(self: Portal, distance: number): boolean
	local u = distance - self.at
	return u > -12 and u < LONG + 12
end

function Portal.step(self: Portal, pose: CFrame, distance: number, folder: Instance): boolean
	local m = self.made
	local u = distance - self.at
	if not m then
		return true
	end
	if u > LONG + 420 then
		m.model.Parent = nil
		return false
	end
	if u > -900 then
		if m.model.Parent ~= folder then
			m.model.Parent = folder
		end
		for i, home in m.homes do
			self.goals[i] = pose * home
		end
		workspace:BulkMoveTo(m.parts, self.goals, Enum.BulkMoveMode.FireCFrameChanged)
		local lit = u > -420 and u < 0
		if lit ~= self.lit then
			self.lit = lit
			for _, l in m.floods do
				l.Enabled = lit
			end
		end
	end
	return true
end

function Portal.close(self: Portal)
	if self.made then
		self.made.model.Parent = nil
	end
end

return Portal
