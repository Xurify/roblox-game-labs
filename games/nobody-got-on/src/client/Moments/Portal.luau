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
local WIDE = 52 -- half width of the front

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
	extra: ((b: any) -> ())?,
	smooth: number,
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
local PAPER = { c(120, 74, 168), c(170, 92, 172), c(92, 60, 150), c(214, 128, 164), c(236, 188, 172) }

local SKINS: { [string]: Skin } = {
	TOWN = {
		wall = function(p, _, z)
			local tone = 0.86 + noise(p.Y * 0.4, z * 0.21, 3) * 0.3
			return if p.Y < 2.6 then mul(c(52, 86, 98), tone) else mul(BRICK, tone), 0
		end,
		front = function(p, k)
			local course = if floor(p.Y / 6.2) % 2 == 0 then 1 else 0.93
			return mul(BRICK, (0.82 + noise(p.X * 0.12, p.Y * 0.16, 8) * 0.3) * course * (1 - k * 0.12)), 0
		end,
		top = function(x)
			return if abs(x) > 34 and abs(x) < 46 then 40 else 33
		end,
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
		extra = function(b)
			-- the parapet, and a line of stone under it
			for x = -48, 48, 6 do
				b:box(
					v3(3.6, 2.6, 3),
					0.3,
					cf(x, (if abs(x) > 34 and abs(x) < 46 then 41 else 34), 0.6),
					mul(BRICK, 0.95)
				)
			end
			b:box(v3(106, 1.2, 3), 0.25, cf(0, 30, 0.9), CREAM)
			for _, x in { -40, 40 } do
				b:box(v3(13, 1.2, 3.4), 0.25, cf(x, 38, 0.9), CREAM)
				b:lathe(
					{ v2(3.6, 0), v2(4, 0.5), v2(3.6, 1), v2(3.2, 0.7), v2(0, 0.7) },
					22,
					cf(x, 24, 0.2) * ang(pi / 2, 0, 0),
					CREAM
				)
				b:lathe({ v2(3.2, 0), v2(0, 0.05) }, 18, cf(x, 24, 1.05) * ang(pi / 2, 0, 0), c(196, 148, 84))
				b:box(v3(0.35, 6.2, 0.4), 0.1, cf(x, 24, 1.2), CREAM)
				b:box(v3(6.2, 0.35, 0.4), 0.1, cf(x, 24, 1.2), CREAM)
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
			return 37 + noise(x * 0.06, 3, 3) * 18 - (x / WIDE) ^ 2 * 9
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
		wall = function(p, _, z)
			return mul(PAPER[3], 0.62 + noise(p.X * 0.1, p.Y * 0.1, z * 0.06) * 0.2), -2.4
		end,
		front = function(p, k)
			local line = if floor((p.Y + sin(p.X * 0.05) * 3) / 5.5) % 2 == 0 then 1 else 0.965
			return mul(PAPER[2], (1 - k * 0.3) * line), 0
		end,
		top = function(x)
			-- torn
			return 36 + noise(x * 0.35, 1, 1) * 2.4 + noise(x * 0.05, 2, 1) * 9
		end,
		material = Enum.Material.SmoothPlastic,
		ribs = 7.5,
		rib = function(b, z)
			-- one sheet with a waved edge, cut by hand, a little different every time
			local n = floor(-z / 7.5 + 0.5)
			local col = PAPER[n % #PAPER + 1]
			local inner, outer, back = {}, {}, {}
			for i = 0, ROUND * 3 do
				local k = i / (ROUND * 3)
				local wave = abs(sin(k * pi * (7 + n % 3) + n)) * 1.5 + noise(k * 22, n, 1) * 0.5
				local p, q = arch(k, -0.6 + wave * 0.75), arch(k, 4)
				inner[i + 1] = b:vert(p + v3(0, 0, z), mul(col, 1.18))
				back[i + 1] = b:vert(p + (q - p) * 0.12 + v3(0, 0, z), col)
				outer[i + 1] = b:vert(q + v3(0, 0, z), mul(col, 0.6))
			end
			for i = 1, ROUND * 3 do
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
		extra = function(b)
			-- the corner of the page turns over, and stars are cut out of it
			for i, q in { v3(-34, 26, 0), v3(-24, 32, 0), v3(27, 29, 0), v3(37, 21, 0), v3(40, 32, 0) } do
				local pts = {}
				local r = 1.3 + hash(i, 2) * 1.1
				for k = 0, 9 do
					local a = k / 10 * 2 * pi + i
					local d = if k % 2 == 0 then r else r * 0.45
					pts[k + 1] = v2(cos(a) * d, sin(a) * d)
				end
				b:extrude(pts, 0.3, 0.04, cf(q + v3(0, 0, 0.4)), c(250, 226, 170))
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
			return 15 + 25 * math.sqrt(math.max(0, 1 - (x / (WIDE + 6)) ^ 2))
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
	if skin.rib then
		for z = 0, LONG, skin.ribs do
			skin.rib(b, -z)
		end
	end
	return b:build({ smooth = skin.smooth, name = "Tunnel", material = skin.material, uv = 6 })
end

local function frontPart(skin: Skin): MeshPart?
	local b = Mesh.new()
	local rows = {}
	local n, deep = ROUND * 2, 9
	for i = 0, n do
		local p = arch(i / n, 0)
		local d = (p - v3(0, FLOOR, 0)).Unit
		-- from the arch outwards until the edge of the front
		local far = math.min(if abs(d.X) > 1e-3 then WIDE / abs(d.X) else 1e3, 200)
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
	if skin.extra then
		skin.extra(b)
	end
	return b:build({ smooth = skin.smooth, name = "Front", material = skin.material, uv = 6 })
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

type Made = { parts: { BasePart }, homes: { CFrame }, model: Model }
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
	local m: Made = { parts = {}, homes = {}, model = model }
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
	local left = 3
	task.spawn(function()
		add(wallPart(skin))
		left -= 1
	end)
	task.spawn(function()
		local f = frontPart(skin)
		if f then
			add(f:Clone(), cf(0, 0, -LONG) * ang(0, pi, 0))
			add(f)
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
		l.Brightness = 1.7
		l.Shadows = false
		l.Parent = p
		add(p, cf(if z / EVERY % 2 == 0 then -10.4 else 10.4, 9, -z))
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
	local close = math.clamp((u + 34) / 66, 0, 1)
	local open = if self.swapped then math.clamp((u - 82) / 100, 0, 1) else 0
	local k = close * (1 - open)
	return k * k * (3 - 2 * k) * 0.9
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
	end
	return true
end

function Portal.close(self: Portal)
	if self.made then
		self.made.model.Parent = nil
	end
end

return Portal
