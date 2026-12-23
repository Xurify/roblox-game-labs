--!strict
--!native
--[[ DepotHall: the great hall itself. Iron ribs, a glass roof you see the sky through, brick walls with tall windows,
a gate with a rolling door at both ends (the bus comes in at the back and leaves at the front), and the wet stone floor.
Built where it stands when the bus is there: the bus at the origin, facing -Z. ]]
local Kit = script.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local Pools = require(script.Parent.Pools)
local Skins = require(script.Parent.Skins)
local Types = require(script.Parent.Types)

local Hall = {}
local TINT: { [string]: Color3 } = { WallTiles = Color3.fromRGB(58, 132, 132) }
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, cos, sin = math.pi, math.cos, math.sin
local c = Color3.fromRGB
local Mat = Enum.Material

Hall.HALF = 44 -- the walls stand at x = -44 and 44
Hall.FRONT, Hall.BACK = -62, 58
Hall.FLOOR = -1.5
Hall.BAY = 20 -- from rib to rib
Hall.GATE = { w = 21, h = 17, rows = 10 } -- the opening for the bus
local HALF, FRONT, BACK, FLOOR, BAY = Hall.HALF, Hall.FRONT, Hall.BACK, Hall.FLOOR, Hall.BAY
local SPRING, RISE = 12, 26 -- the roof starts here and climbs so high
local GLASS0, GLASS1 = 0.2, 0.8 -- the part of the arch that is glass

local IRON, IRON2, CREAM = c(34, 92, 96), c(24, 66, 74), c(232, 210, 168)
local BRICK, BRICK2 = c(150, 74, 66), c(112, 54, 60)

-- k: 0 at the left wall, 1 at the right wall. grow: so much outside the roof
function Hall.arch(k: number, z: number, grow: number?): Vector3
	local t, g = k * pi, grow or 0
	return v3(-cos(t) * (HALF + g), SPRING + sin(t) ^ 0.86 * (RISE + g), z)
end
local arch = Hall.arch

local function around(k: number, z: number, grow: number): { p: Vector3, u: Vector3, v: Vector3 }
	local a, b = arch(math.max(k - 0.004, 0), z, grow), arch(math.min(k + 0.004, 1), z, grow)
	return { p = arch(k, z, grow), u = v3(0, 0, 1), v = (b - a).Unit:Cross(v3(0, 0, 1)).Unit }
end

-- one iron rib with its posts: two bows and a lattice between them
local function rib(): Mesh.Builder
	local b = Mesh.new()
	local n = 34
	for i, grow in { -0.5, -3.1 } do
		local path = {}
		for k = 0, n do
			path[k + 1] = around(k / n, 0, grow)
		end
		local w = if i == 1 then 0.55 else 0.42
		Carve.sweep(b, path, Carve.bar(-w, w, -0.24, 0.24, 0.1), IRON)
	end
	for k = 1, n - 1 do
		local a, d = arch(k / n, 0, -0.5), arch((k + 1) / n, 0, -3.1)
		local e, f = arch(k / n, 0, -3.1), arch((k + 1) / n, 0, -0.5)
		b:tube({ a, d }, 0.13, 4, IRON2)
		b:tube({ e, f }, 0.13, 4, IRON2)
	end
	for _, s in { -1, 1 } do
		for _, x in { HALF - 0.8, HALF - 3.4 } do
			b:lathe({
				v2(0.95, 0),
				v2(0.95, 1.4),
				v2(0.6, 1.9),
				v2(0.5, 2.4),
				v2(0.42, 10.8),
				v2(0.6, 11.4),
				v2(0.9, 12.4),
				v2(0.9, 13.6),
			}, 10, cf(s * x, FLOOR, 0), { IRON2, IRON2, CREAM, IRON, IRON, CREAM, IRON, IRON })
		end
	end
	b:shade({ low = 0.8, high = 1.06, under = 0.2, grain = 0.08 })
	return b
end

-- between two ribs: boards low down, bars of the glass roof above them, with a few mended panes
local function roof(seed: number): (Mesh.Builder, Mesh.Builder, Mesh.Builder)
	local wood, bars, panes = Mesh.new(), Mesh.new(), Mesh.new()
	local rng = Random.new(seed)
	local STEPS = 9
	for _, range in { { 0, GLASS0 }, { GLASS1, 1 } } do
		for i = 0, STEPS - 1 do
			local k0 = range[1] + (range[2] - range[1]) * i / STEPS
			local k1 = range[1] + (range[2] - range[1]) * (i + 1) / STEPS
			local tone = rng:NextNumber(0.8, 1.1)
			local col = Color3.new(0.3 * tone, 0.36 * tone, 0.44 * tone)
			local a, d = around((k0 + k1) / 2, 0, 0.2), (arch(k1, 0, 0) - arch(k0, 0, 0)).Magnitude
			wood:box(
				v3(d - 0.05, 0.3, BAY),
				0.06,
				CFrame.fromMatrix(a.p, a.v:Cross(v3(0, 0, 1)).Unit, a.v, v3(0, 0, 1)),
				col
			)
		end
	end
	local LINES, CELLS = 5, 12
	for i = 0, CELLS do
		local k = GLASS0 + (GLASS1 - GLASS0) * i / CELLS
		local a = around(k, 0, 0)
		local big = i % 4 == 0
		local s = if big then 0.42 else 0.2
		bars:box(
			v3(s, if big then 0.7 else 0.36, BAY),
			0.05,
			CFrame.fromMatrix(a.p, a.v:Cross(v3(0, 0, 1)).Unit, a.v, v3(0, 0, 1)),
			if big then IRON else IRON2
		)
	end
	for j = 0, LINES - 1 do
		local z = -BAY / 2 + (j + 0.5) * BAY / LINES
		local path = {}
		for i = 0, CELLS do
			path[i + 1] = around(GLASS0 + (GLASS1 - GLASS0) * i / CELLS, z, 0.05)
		end
		Carve.sweep(bars, path, Carve.bar(-0.09, 0.09, -0.16, 0.16, 0.04), IRON2)
	end
	for i = 0, CELLS - 1 do
		for j = 0, LINES do
			local z0 = math.max(-BAY / 2, -BAY / 2 + (j - 0.5) * BAY / LINES)
			local z1 = math.min(BAY / 2, -BAY / 2 + (j + 0.5) * BAY / LINES)
			local k0 = GLASS0 + (GLASS1 - GLASS0) * i / CELLS
			local k1 = GLASS0 + (GLASS1 - GLASS0) * (i + 1) / CELLS
			local tone = rng:NextNumber(0.75, 1)
			local col = Color3.new(0.55 * tone, 0.7 * tone, 0.98 * tone)
			local lost = rng:NextNumber()
			local out = if lost > 0.965 then wood else panes
			if lost > 0.93 and lost <= 0.965 then
				continue
			end
			if out == wood then
				col = c(120, 86, 62)
			end
			local ids = {
				out:vert(arch(k0, z0, 0.02), col),
				out:vert(arch(k0, z1, 0.02), col),
				out:vert(arch(k1, z1, 0.02), col),
				out:vert(arch(k1, z0, 0.02), col),
			}
			local inner = v3(0, SPRING, 0) - out.p[ids[1]]
			Carve.face(out, ids[1], ids[2], ids[3], ids[4], inner)
			if out == wood then
				Carve.face(out, ids[1], ids[2], ids[3], ids[4], -inner)
			end
		end
	end
	wood:shade({ low = 0.72, high = 1, under = 0.1, grain = 0.12 })
	return wood, bars, panes
end

-- a wall in the XY plane with a round-topped hole: seen from both sides, thick where it is cut
local function holed(
	b: Mesh.Builder,
	at: CFrame,
	x0: number,
	x1: number,
	y0: number,
	y1: number,
	w: number, -- half width of the hole
	from: number, -- lower edge of the hole
	spring: number, -- where its bow starts
	bow: number, -- height of the bow
	thick: number,
	paint: (x: number, y: number) -> Color3
)
	local n = 14
	local hole: { Vector2 } = { v2(-w, from) }
	for i = 0, n do
		local t = i / n * pi
		table.insert(hole, v2(-cos(t) * w, spring + sin(t) * bow))
	end
	table.insert(hole, v2(w, from))
	for _, s in { -1, 1 } do
		local z = s * thick / 2
		local out = at:VectorToWorldSpace(v3(0, 0, s))
		local function quad(ax: number, ay: number, bx: number, by: number)
			local nx, ny = math.max(1, math.ceil((bx - ax) / 3)), math.max(1, math.ceil((by - ay) / 3))
			for i = 0, nx - 1 do
				for j = 0, ny - 1 do
					local xa, xb = ax + (bx - ax) * i / nx, ax + (bx - ax) * (i + 1) / nx
					local ya, yb = ay + (by - ay) * j / ny, ay + (by - ay) * (j + 1) / ny
					Carve.face(
						b,
						b:vert(at * v3(xa, ya, z), paint(xa, ya)),
						b:vert(at * v3(xb, ya, z), paint(xb, ya)),
						b:vert(at * v3(xb, yb, z), paint(xb, yb)),
						b:vert(at * v3(xa, yb, z), paint(xa, yb)),
						out
					)
				end
			end
		end
		quad(x0, y0, -w, y1)
		quad(w, y0, x1, y1)
		if from > y0 then
			quad(-w, y0, w, from)
		end
		for i = 2, #hole - 2 do
			local p, q = hole[i], hole[i + 1]
			Carve.face(
				b,
				b:vert(at * v3(p.X, p.Y, z), paint(p.X, p.Y)),
				b:vert(at * v3(q.X, q.Y, z), paint(q.X, q.Y)),
				b:vert(at * v3(q.X, y1, z), paint(q.X, y1)),
				b:vert(at * v3(p.X, y1, z), paint(p.X, y1)),
				out
			)
		end
	end
	for i = 1, #hole - 1 do
		local p, q = hole[i], hole[i + 1]
		local mid = v2(0, spring) - (p + q) / 2
		local col = paint(p.X, p.Y):Lerp(Color3.new(0, 0, 0), 0.25)
		Carve.face(
			b,
			b:vert(at * v3(p.X, p.Y, -thick / 2), col),
			b:vert(at * v3(p.X, p.Y, thick / 2), col),
			b:vert(at * v3(q.X, q.Y, thick / 2), col),
			b:vert(at * v3(q.X, q.Y, -thick / 2), col),
			at:VectorToWorldSpace(v3(mid.X, mid.Y, 0))
		)
	end
end

local function brick(x: number, y: number): Color3
	local n = math.noise(x * 0.16, y * 0.2, 4.2)
	return BRICK:Lerp(BRICK2, math.clamp(0.4 + n * 1.3 + (y - 6) * 0.03, 0, 1))
end

-- one piece of the long walls, 20 studs, with a tall window. It looks along +Z
local function wall(): (Mesh.Builder, Mesh.Builder, Mesh.Builder)
	local b, w, t = Mesh.new(), Mesh.new(), Mesh.new()
	holed(b, CFrame.identity, -10, 10, 3.6, SPRING + 2, 4.6, 5.4, 9, 3.4, 1.4, brick)
	t:box(v3(20, 5.4, 1.5), 0.1, cf(0, 1.05, 0.06), c(46, 116, 118))
	t:box(v3(20, 0.7, 1.64), 0.12, cf(0, 3.95, 0.1), c(206, 170, 96))
	t:box(v3(20, 1.1, 1.8), 0.14, cf(0, FLOOR + 0.5, 0.1), c(30, 60, 70))
	-- the window: a frame and thin bars
	local path = { { p = v3(-4.6, 5.4, 0.5), u = v3(-1, 0, 0), v = v3(0, 0, 1) } }
	for i = 0, 14 do
		local a = i / 14 * pi
		path[i + 2] = { p = v3(-cos(a) * 4.6, 9 + sin(a) * 3.4, 0.5), u = v3(-cos(a), sin(a), 0), v = v3(0, 0, 1) }
	end
	table.insert(path, { p = v3(4.6, 5.4, 0.5), u = v3(1, 0, 0), v = v3(0, 0, 1) })
	Carve.sweep(w, path, Carve.bar(-0.3, 0.45, -0.2, 0.55, 0.1), CREAM)
	w:box(v3(10.6, 0.5, 1.7), 0.12, cf(0, 5.3, 0.8), CREAM)
	for _, x in { -1.55, 1.55 } do
		w:box(v3(0.2, 6.6, 0.24), 0.05, cf(x, 8.6, 0.3), CREAM)
	end
	for _, y in { 7.2, 9.1 } do
		w:box(v3(9, 0.2, 0.24), 0.05, cf(0, y, 0.3), CREAM)
	end
	b:shade({ low = 0.8, high = 1, under = 0.1, grain = 0.14 })
	w:shade({ low = 0.82, high = 1.02, under = 0.25, grain = 0.08 })
	t:shade({ low = 0.8, high = 1.05, under = 0.2, grain = 0.12 })
	return b, w, t
end

-- the wall across the hall: a gate for the bus, and a fan of glass over it up to the roof. Looks along +Z
local function gable(clock: boolean): (Mesh.Builder, Mesh.Builder)
	local b, w = Mesh.new(), Mesh.new()
	local G = Hall.GATE
	local top = 19
	holed(b, CFrame.identity, -HALF, HALF, FLOOR, top, G.w / 2, FLOOR, G.h + FLOOR - 4, 4, 1.6, brick)
	-- the gate in cream stone
	local path = { { p = v3(-G.w / 2, FLOOR, 0), u = v3(-1, 0, 0), v = v3(0, 0, 1) } }
	for i = 0, 18 do
		local a = i / 18 * pi
		path[i + 2] = {
			p = v3(-cos(a) * G.w / 2, G.h + FLOOR - 4 + sin(a) * 4, 0),
			u = v3(-cos(a), sin(a), 0).Unit,
			v = v3(0, 0, 1),
		}
	end
	table.insert(path, { p = v3(G.w / 2, FLOOR, 0), u = v3(1, 0, 0), v = v3(0, 0, 1) })
	Carve.sweep(w, path, Carve.bar(-0.1, 1.7, -1.1, 1.1, 0.25), CREAM)
	w:box(v3(HALF * 2, 0.9, 2.4), 0.2, cf(0, top + 0.2, 0), CREAM)
	-- the fan: bars from the middle outwards and two bows
	local function up(x: number): number
		local k = math.acos(math.clamp(-x / HALF, -1, 1)) / pi
		return arch(k, 0, 0).Y
	end
	for i = -6, 6 do
		local x = i * 6.2
		local y = up(x)
		if y > top + 1 and not (clock and math.abs(x) < 9) then
			w:box(v3(0.4, y - top, 0.6), 0.08, cf(x, (top + y) / 2, 0), IRON)
		end
	end
	for _, y in { 24.4, 29.6, 34.4 } do
		local x = 0
		while up(x) > y do
			x += 0.5
		end
		if clock and math.abs(y - 28) < 8.5 then
			local r = math.sqrt(81 - (y - 28) ^ 2)
			for _, s in { -1, 1 } do
				w:box(v3(x - r, 0.3, 0.5), 0.06, cf(s * (x + r) / 2, y, 0), IRON)
			end
		else
			w:box(v3(x * 2, 0.3, 0.5), 0.06, cf(0, y, 0), IRON)
		end
	end
	b:shade({ low = 0.78, high = 1, under = 0.1, grain = 0.14 })
	w:shade({ low = 0.85, high = 1.02, under = 0.2, grain = 0.08 })
	return b, w
end

-- one slat of the rolling door, with a row of panes you can look through
local function slat(windows: boolean): Mesh.Builder
	local b = Mesh.new()
	local G = Hall.GATE
	local h = G.h / G.rows
	local TEAL = c(38, 104, 108)
	if windows then
		b:box(v3(G.w + 1, 0.42, 0.5), 0.1, cf(0, -h / 2 + 0.2, 0), TEAL)
		b:box(v3(G.w + 1, 0.42, 0.5), 0.1, cf(0, h / 2 - 0.2, 0), TEAL)
		for i = 0, 7 do
			b:box(v3(0.44, h, 0.5), 0.1, cf(-G.w / 2 + i * G.w / 7, 0, 0), TEAL)
		end
	else
		b:box(v3(G.w + 1, h - 0.04, 0.5), 0.12, nil, TEAL)
		for i = 0, 6 do
			b:box(v3(2.3, h - 0.62, 0.62), 0.1, cf(-G.w / 2 + (i + 0.5) * G.w / 7, 0, 0), c(48, 124, 124))
		end
	end
	b:shade({ low = 0.78, high = 1.04, grain = 0.12 })
	return b
end

-- pools: puddles as in Pools.floor
function Hall.build(model: Model, pools: { { number } }): { [string]: { BasePart } }
	local made: { [string]: MeshPart | false } = {}
	local function job(name: string, make: () -> Mesh.Builder, o: Mesh.BuildOptions, skin: string?)
		return function()
			local p = make():build(o)
			if p and skin then
				Skins.wear(p, skin, TINT[name])
			end
			if p then
				p.Name = name
			end
			made[name] = p or false
		end
	end
	local function split(names: { string }, make: () -> ...Mesh.Builder, os: { Mesh.BuildOptions }, skins: { string }?)
		return function()
			local list = { make() }
			for i, b in list do
				task.spawn(job(names[i], function()
					return b
				end, os[i], if skins then (skins :: { string })[i] else nil))
			end
			for _, name in names do
				while made[name] == nil do
					task.wait()
				end
			end
		end
	end
	Types.all({
		job("Rib", rib, { smooth = 40, material = Mat.Metal }),
		split({ "RoofWood", "RoofBars", "Panes" }, function()
			return roof(3)
		end, {
			{ smooth = 30, material = Mat.WoodPlanks, uv = 7 },
			{ smooth = 30, material = Mat.Metal },
			{ smooth = 20, material = Mat.SmoothPlastic },
		}),
		split({ "Wall", "WallTrim", "WallTiles" }, wall, {
			{ smooth = 30, material = Mat.Brick, uv = 9 },
			{ smooth = 40, material = Mat.Wood, uv = 6 },
			{ smooth = 30, material = Mat.SmoothPlastic, uv = 8 },
		}, { "", "", "glaze" }),
		split({ "Gable", "GableTrim" }, function()
			return gable(false)
		end, { { smooth = 30, material = Mat.Brick, uv = 9 }, { smooth = 35, material = Mat.Metal } }),
		split({ "Gable2", "GableTrim2" }, function()
			return gable(true)
		end, { { smooth = 30, material = Mat.Brick, uv = 9 }, { smooth = 35, material = Mat.Metal } }),
		job("Slat", function()
			return slat(false)
		end, { smooth = 30, material = Mat.Metal }),
		job("SlatOpen", function()
			return slat(true)
		end, { smooth = 30, material = Mat.Metal }),
		split({ "Floor", "Water", "Damp" }, function()
			return Pools.floor({ x0 = -HALF, x1 = HALF, z0 = FRONT, z1 = BACK }, FLOOR, pools)
		end, {
			{ smooth = 60, material = Mat.Slate, uv = 22 },
			{ smooth = 60, material = Mat.SmoothPlastic },
			{ smooth = 60, material = Mat.SmoothPlastic, color = c(10, 10, 20) },
		}, { "slabs", "", "" }),
		job("Apron", function()
			-- the yard before each gate, over the place where the road is taken away
			local b = Mesh.new()
			b:box(v3(46, 3, 27), 0.3, cf(0, FLOOR - 1.52, 0), c(150, 150, 176))
			return b
		end, { smooth = 30, material = Mat.Cobblestone, uv = 8 }),
	})
	local out: { [string]: { BasePart } } = { front = {}, back = {} }
	local panes: { [Instance]: boolean } = {}
	local function put(name: string, at: CFrame): MeshPart?
		local t = made[name]
		return if t then Mesh.place(t, at, model) else nil
	end
	for i = 0, 6 do
		put("Rib", cf(0, 0, FRONT + i * BAY + (if i == 0 then 0.9 elseif i == 6 then -0.9 else 0)))
	end
	for i = 0, 5 do
		local z = FRONT + (i + 0.5) * BAY
		local turn = if i % 2 == 0 then CFrame.identity else ang(0, pi, 0)
		put("RoofWood", cf(0, 0, z) * turn)
		put("RoofBars", cf(0, 0, z))
		local p = put("Panes", cf(0, 0, z) * turn)
		if p then
			p.Transparency = 0.86
			p.CastShadow = false
			p.Reflectance = 0.1
			panes[p] = true
		end
		for _, s in { -1, 1 } do
			local at = cf(s * (HALF + 0.4), 0, z) * ang(0, -s * pi / 2, 0)
			put("Wall", at)
			put("WallTrim", at)
			put("WallTiles", at)
		end
	end
	-- the same hall upside down under the floor: this is what the puddles show
	local under: { BasePart } = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and not panes[p] then
			table.insert(under, p :: BasePart)
		end
	end
	put("Gable", cf(0, 0, FRONT))
	put("GableTrim", cf(0, 0, FRONT))
	put("Gable2", cf(0, 0, BACK) * ang(0, pi, 0))
	put("GableTrim2", cf(0, 0, BACK) * ang(0, pi, 0))
	for _, name in { "Gable", "Gable2", "GableTrim", "GableTrim2" } do
		table.insert(under, model:FindFirstChild(name) :: BasePart)
	end
	for _, p in under do
		Pools.under(p, FLOOR).Parent = model
	end
	put("Floor", CFrame.identity)
	Pools.wet(put("Water", CFrame.identity))
	local damp = put("Damp", CFrame.identity)
	if damp then
		damp.Transparency = 0.5
		damp.CastShadow = false
	end
	put("Apron", cf(0, 0, FRONT - 13))
	put("Apron", cf(0, 0, BACK + 13))
	local G = Hall.GATE
	for side, z in { front = FRONT - 1.1, back = BACK + 1.1 } :: { [string]: number } do
		for i = 0, G.rows - 1 do
			local open = i >= 3
			local p = put(if open then "SlatOpen" else "Slat", cf(0, FLOOR + (i + 0.5) * G.h / G.rows, z))
			if p then
				p:SetAttribute("Own", true)
				table.insert(out[side], p)
			end
		end
	end
	return out
end

return Hall
