--!strict
--!native
--[[ Depot: the warm hall at the end of the line. The bus drives right into it and stands inside, the platform is outside the
door. Built where it stands when the bus is there. Attachments in depot.Spots: Spot1 to Spot10 on the platform for the people who
got off, Exit where they walk to, Board for the one big number. ]]
local Kit = script.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local Types = require(script.Parent.Types)

local Depot = {}
local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local pi, cos, sin = math.pi, math.cos, math.sin
local c = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local BRICK, WOOD, CREAM = c(176, 84, 66), c(134, 84, 56), c(244, 226, 188)
local TEAL, BRASS, WARM = c(38, 112, 118), c(226, 170, 78), c(255, 190, 110)

local L, R = -17, 47 -- the hall from left to right wall
local FRONT, BACK = -62, 58
local MID = (L + R) / 2
local HALF = (R - L) / 2
local WALL = 17 -- height of the walls, the roof is an arch above them
local FLOOR = -1.5

local function arch(k: number, z: number, grow: number): Vector3
	local t = k * pi
	return v3(MID - cos(t) * (HALF + grow), WALL + sin(t) ^ 0.8 * (19 + grow), z)
end

local function hall(model: Model)
	local b, w, g = Mesh.new(), Mesh.new(), Mesh.new()
	-- floors: cobbles for the bus, boards for the platform
	b:box(v3(27, 0.6, BACK - FRONT), 0.1, cf(-3.6, FLOOR - 0.32, (FRONT + BACK) / 2), c(116, 100, 104))
	for i = 0, 11 do
		w:box(
			v3(2.92, 0.7, BACK - FRONT),
			0.06,
			cf(11.5 + i * 3, FLOOR - 0.3, (FRONT + BACK) / 2),
			if i % 2 == 0 then c(168, 112, 74) else c(156, 100, 66)
		)
	end
	b:box(v3(0.8, 0.9, BACK - FRONT), 0.15, cf(9.7, FLOOR - 0.34, (FRONT + BACK) / 2), c(236, 190, 96))
	for _, x in { -5.6, 5.6 } do
		b:box(v3(0.7, 0.1, BACK - FRONT), 0.03, cf(x, FLOOR + 0.01, (FRONT + BACK) / 2), c(200, 170, 130))
	end
	-- walls of brick with tall round windows
	for _, side in { L, R } do
		local out = if side == L then -1 else 1
		b:box(v3(1.6, WALL + 2, BACK - FRONT), 0.2, cf(side + out * 1.1, (WALL + FLOOR) / 2, (FRONT + BACK) / 2), BRICK)
		w:box(v3(0.5, 5.2, BACK - FRONT), 0.1, cf(side, FLOOR + 2.6, (FRONT + BACK) / 2), TEAL)
		w:box(v3(0.9, 0.5, BACK - FRONT), 0.12, cf(side, FLOOR + 5.4, (FRONT + BACK) / 2), CREAM)
		for i = 0, 5 do
			local z = FRONT + 10 + i * 20
			local pose = cf(side + out * 0.22, 9.8, z) * ang(0, if out > 0 then pi / 2 else -pi / 2, 0)
			g:extrude(Carve.rounded(-3.2, 3.2, -4.4, 4.6, 3.1, 6), 0.2, 0.04, pose * cf(0, 0, 0.1), c(70, 104, 190))
			local path = {}
			for k, q in Carve.rounded(-3.2, 3.2, -4.4, 4.6, 3.1, 6) do
				local mid = v2(0, 0)
				local u = (q - mid).Unit
				path[k] =
					{ p = pose * v3(q.X, q.Y, 0), u = pose:VectorToWorldSpace(v3(u.X, u.Y, 0)), v = pose.LookVector }
			end
			Carve.sweep(w, path, Carve.bar(-0.1, 0.55, -0.1, 0.5, 0.1), CREAM, true)
			w:box(v3(0.22, 8.8, 0.3), 0.05, pose * cf(0, 0, -0.1), CREAM)
			w:box(v3(6.2, 0.22, 0.3), 0.05, pose * cf(0, 0.6, -0.1), CREAM)
		end
	end
	-- the arched roof: boards, and wooden ribs you can count from the driver's seat
	local rows: { { number } } = {}
	local n = 26
	for i = 0, 12 do
		local z = FRONT + (BACK - FRONT) * i / 12
		rows[i + 1] = {}
		for k = 0, n do
			local tone = 0.8 + ((k * 7) % 5) * 0.05
			rows[i + 1][k + 1] = b:vert(arch(k / n, z, 0.4), Color3.new(0.86 * tone, 0.7 * tone, 0.5 * tone))
		end
	end
	for i = 1, 12 do
		for k = 1, n do
			Carve.face(
				b,
				rows[i][k],
				rows[i][k + 1],
				rows[i + 1][k + 1],
				rows[i + 1][k],
				v3(0, -1, 0) + v3(MID - b.p[rows[i][k]].X, 0, 0) * 0.02
			)
			Carve.face(
				b,
				rows[i][k],
				rows[i][k + 1],
				rows[i + 1][k + 1],
				rows[i + 1][k],
				v3(0, 1, 0) - v3(MID - b.p[rows[i][k]].X, 0, 0) * 0.02
			)
		end
	end
	for i = 0, 6 do
		local z = FRONT + 0.6 + i * 19.8
		local path = {}
		for k = 0, 20 do
			local p, q = arch(k / 20, z, 0), arch(math.min(k / 20 + 0.01, 1), z, 0)
			local along = if k == 20 then (p - arch(0.99, z, 0)).Unit else (q - p).Unit
			path[k + 1] = { p = p, u = v3(0, 0, 1), v = along:Cross(v3(0, 0, 1)).Unit }
		end
		Carve.sweep(w, path, Carve.bar(-0.6, 0.6, -0.8, 0.8, 0.15), WOOD)
		for _, x in { L + 0.5, R - 0.5 } do
			w:box(v3(1.2, WALL + 2.6, 1.3), 0.2, cf(x, (WALL + FLOOR) / 2, z), WOOD)
		end
		if i % 2 == 1 then
			w:box(v3(R - L, 0.8, 0.8), 0.15, cf(MID, WALL + 0.6, z), WOOD)
		end
	end
	-- the back wall with a big fan window, and the gate in front of it all
	for z, open in { [FRONT] = true, [BACK] = true } do
		local out = if z == FRONT then -1 else 1
		local pts = {}
		for k = 0, 20 do
			pts[k + 1] = arch(k / 20, z, 0.4)
		end
		-- the wall leaves a round-topped gate for the bus
		local gate = {}
		for k = 0, 20 do
			local t = k / 20 * pi
			gate[k + 1] = v3(-cos(t) * 11.5, 12 + sin(t) * 5.4, z)
		end
		if open then
			local one, two = {}, {}
			for k = 1, 21 do
				one[k] = b:vert(gate[k], BRICK)
				two[k] = b:vert(pts[k], c(150, 70, 58))
			end
			for k = 1, 20 do
				for _, dir in { 1, -1 } do
					Carve.face(b, one[k], one[k + 1], two[k + 1], two[k], v3(0, 0, dir))
				end
			end
			for _, s in { { gate[1], pts[1], L - 1 }, { gate[21], pts[21], R + 1 } } :: { { any } } do
				local p, q = s[1] :: Vector3, s[2] :: Vector3
				local ids = {
					b:vert(p, BRICK),
					b:vert(q, BRICK),
					b:vert(v3(q.X, FLOOR, z), BRICK),
					b:vert(v3(p.X, FLOOR, z), BRICK),
				}
				for _, dir in { 1, -1 } do
					Carve.face(b, ids[1], ids[2], ids[3], ids[4], v3(0, 0, dir))
				end
			end
			local path = { { p = v3(-11.5, FLOOR, z), u = v3(-1, 0, 0), v = v3(0, 0, out) } }
			for k = 1, 21 do
				local t = (k - 1) / 20 * pi
				path[k + 1] = { p = gate[k], u = v3(-cos(t), sin(t), 0), v = v3(0, 0, out) }
			end
			table.insert(path, { p = v3(11.5, FLOOR, z), u = v3(1, 0, 0), v = v3(0, 0, out) })
			Carve.sweep(w, path, Carve.bar(-0.2, 1.5, -0.8, 0.9, 0.2), CREAM)
		end
	end
	b:shade({ low = 0.72, high = 1, under = 0.1, grain = 0.14 })
	w:shade({ low = 0.75, high = 1.02, under = 0.25, grain = 0.12 })
	Carve.set(b, model, CFrame.identity, { smooth = 40, name = "Hall", material = Enum.Material.Brick })
	Carve.set(w, model, CFrame.identity, { smooth = 40, name = "Timber", material = Enum.Material.Wood })
	Carve.set(g, model, CFrame.identity, { smooth = 20, name = "NightGlass", material = Enum.Material.Neon })
end

local function furniture(model: Model): CFrame
	local b = Mesh.new()
	-- benches along the wall
	for i = 0, 2 do
		local at = cf(R - 4.4, FLOOR, -38 + i * 26) * ang(0, pi / 2, 0)
		b:box(v3(9, 0.35, 2.4), 0.1, at * cf(0, 2, 0), WOOD)
		b:box(v3(9, 2, 0.3), 0.1, at * cf(0, 3.8, 1.3) * ang(0.16, 0, 0), WOOD)
		for _, x in { -3.8, 3.8 } do
			b:box(v3(0.4, 2, 2.2), 0.1, at * cf(x, 1, 0), c(60, 58, 80))
		end
		for k = 0, 2 do
			Carve.cushion(
				b,
				v3(2.6, 0.6, 2.2),
				at * cf(-2.8 + k * 2.8, 2.45, 0) * ang(0, 0.1 * (k - 1), 0),
				({ c(214, 74, 56), c(238, 160, 60), c(52, 132, 130) })[(i + k) % 3 + 1],
				3.4,
				18
			)
		end
	end
	-- a round stove with a long pipe
	local stove = cf(27, FLOOR, 24)
	b:lathe(
		{ v2(2, 0), v2(2.4, 0.4), v2(2.6, 2.6), v2(2.2, 4.6), v2(1.1, 5.4), v2(0.55, 5.8), v2(0.5, 24) },
		18,
		stove,
		c(58, 60, 84)
	)
	for i = 0, 2 do
		b:lathe(
			{ v2(2.62 - math.abs(i - 1) * 0.16, 0), v2(2.62 - math.abs(i - 1) * 0.16, 0.18) },
			18,
			stove * cf(0, 1.4 + i * 1.3, 0),
			BRASS
		)
	end
	-- trunks and parcels, a trolley, potted trees
	for i, q in { v3(16, 0, 34), v3(20, 0, 37), v3(17.4, 2.6, 35.4) } do
		local color = ({ c(214, 74, 56), c(52, 112, 132), c(238, 160, 60) })[i]
		local at = cf(q.X, FLOOR + 1.3 + q.Y, q.Z) * ang(0, i * 0.5, 0)
		b:box(v3(4.4, 2.6, 2.8), 0.3, at, color)
		b:box(v3(0.4, 2.7, 2.9), 0.08, at * cf(-1.2, 0, 0), WOOD)
		b:box(v3(0.4, 2.7, 2.9), 0.08, at * cf(1.2, 0, 0), WOOD)
	end
	for _, q in { v3(14, 0, -50), v3(40, 0, -52), v3(41, 0, 50) } do
		b:lathe(
			{ v2(1.3, 0), v2(1.8, 2.4), v2(2, 2.5), v2(2, 3), v2(1.6, 3), v2(0, 2.8) },
			14,
			cf(q.X, FLOOR, q.Z),
			c(200, 96, 70)
		)
		b:tube({ v3(q.X, FLOOR + 2.6, q.Z), v3(q.X + 0.3, FLOOR + 7, q.Z) }, 0.3, 7, WOOD)
		b:blob(v3(5.4, 5, 5.4), 2, cf(q.X + 0.3, FLOOR + 8.6, q.Z), c(78, 140, 108), Mesh.rough(0.18, 2.4, q.X))
	end
	-- the clock over the platform
	local clock = cf(30, 15.4, -30)
	b:lathe(
		{ v2(3.2, -0.5), v2(3.4, 0), v2(3.2, 0.5), v2(2.9, 0.5), v2(2.85, 0.3), v2(0, 0.3) },
		28,
		clock * ang(-pi / 2, 0, 0) * ang(pi, 0, 0),
		CREAM
	)
	b:box(v3(0.26, 2.2, 0.2), 0.05, clock * cf(0, 1, 0.45), c(40, 36, 70))
	b:box(v3(0.26, 1.5, 0.2), 0.05, clock * ang(0, 0, -1.05) * cf(0, 0.7, 0.45), c(40, 36, 70))
	b:tube({ v3(30, 18.4, -30), v3(30, 31, -30) }, 0.14, 6, c(60, 58, 80))
	-- the board for the number: a big slate in a round frame
	local board = cf(28, 9.6, -44) * ang(0, pi + 0.32, 0)
	b:box(v3(17, 8.4, 0.6), 0.6, board, WOOD)
	b:box(v3(15.8, 7.2, 0.8), 0.4, board, c(34, 50, 74))
	for _, x in { -6.5, 6.5 } do
		b:box(v3(0.7, 9, 0.7), 0.15, board * cf(x, -6, 0.4), WOOD)
	end
	b:shade({ low = 0.75, high = 1.03, under = 0.25, grain = 0.1 })
	Carve.set(b, model, CFrame.identity, { smooth = 45, name = "Things" })
	return board
end

local function lamps(model: Model)
	local b, g = Mesh.new(), Mesh.new()
	local spots = {}
	for i = 0, 4 do
		for _, x in { 0, 22, 38 } do
			if x ~= 38 or i % 2 == 0 then
				local at = v3(x, if x == 0 then 17.6 else 14, -48 + i * 23)
				b:tube({ at + v3(0, 1.2, 0), v3(at.X, 33, at.Z) }, 0.07, 5, c(60, 58, 80))
				b:lathe({ v2(2.3, 0), v2(1.9, 0.7), v2(0.6, 1.2), v2(0, 1.5) }, 16, cf(at), TEAL)
				g:lathe({ v2(0, -0.6), v2(0.7, -0.45), v2(0.95, 0.1), v2(0, 0.2) }, 12, cf(at), WHITE)
				table.insert(spots, at)
			end
		end
	end
	-- bunting from side to side
	local colors = { c(214, 74, 56), c(238, 160, 60), CREAM, TEAL, c(92, 90, 160) }
	for i = 0, 2 do
		local z = -36 + i * 34
		local pts = {}
		for k = 0, 20 do
			local t = k / 20
			pts[k + 1] = v3(L + 1 + t * (R - L - 2), 21 - sin(t * pi) * 4, z + sin(t * 9) * 0.3)
		end
		b:tube(pts, 0.06, 4, CREAM)
		for k = 1, 19 do
			b:extrude(
				{ v2(-0.95, 0), v2(0, -2.1), v2(0.95, 0) },
				0.08,
				0.02,
				cf(pts[k + 1]) * ang(0.08 * sin(k), 0.2 * sin(k * 2), 0),
				colors[(k + i) % 5 + 1]
			)
		end
	end
	b:shade({ low = 0.92, high = 1.04, under = 0.1 })
	Carve.set(b, model, CFrame.identity, { smooth = 50, name = "Shades" })
	Carve.set(
		g,
		model,
		CFrame.identity,
		{ smooth = 60, name = "Bulbs", material = Enum.Material.Neon, color = c(158, 120, 84) }
	)
	for i, at in spots do
		if i % 2 == 1 then
			local p = Carve.part(model, Vector3.one * 0.2, cf(at - v3(0, 1.6, 0)), WHITE)
			p.Transparency = 1
			p.Name = "HallLight"
			local l = Instance.new("PointLight")
			l.Color = WARM
			l.Range = 44
			l.Brightness = 1.5
			l.Shadows = i % 6 == 1
			l.Parent = p
		end
	end
end

local made: Model? = nil
function Depot.build(): Model
	if made and made.Parent then
		return made
	end
	local model = Instance.new("Model")
	model.Name = "Depot"
	local board = CFrame.identity
	Types.all({
		function()
			hall(model)
		end,
		function()
			board = furniture(model)
		end,
		function()
			lamps(model)
		end,
	})
	local floor = Carve.solid(model, v3(R - L, 1, BACK - FRONT), cf(MID, FLOOR - 0.5, (FRONT + BACK) / 2))
	floor.Name = "Ground"
	Carve.solid(model, v3(1, 30, BACK - FRONT), cf(R, 13, (FRONT + BACK) / 2))
	Carve.solid(model, v3(1, 30, BACK - FRONT), cf(L, 13, (FRONT + BACK) / 2))
	local spots = Carve.part(model, Vector3.one, CFrame.identity, WHITE)
	spots.Transparency = 1
	spots.Name = "Spots"
	local function spot(name: string, at: CFrame)
		local a = Instance.new("Attachment")
		a.Name = name
		a.CFrame = at
		a.Parent = spots
	end
	for i = 1, 10 do
		spot("Spot" .. i, cf(17 + ((i - 1) % 5) * 5, FLOOR, -22 + math.floor((i - 1) / 5) * 8) * ang(0, pi / 2, 0))
	end
	spot("Exit", cf(R - 3, FLOOR, 40))
	spot("Board", board * cf(0, 0, -0.45))
	local fire = Carve.part(model, v3(1.8, 1, 0.2), cf(27, FLOOR + 2, 21.5), c(150, 84, 46), Enum.Material.Neon)
	fire.Name = "Fire"
	local glow = Instance.new("PointLight")
	glow.Color = c(255, 140, 66)
	glow.Range = 20
	glow.Brightness = 1.6
	glow.Parent = fire
	model:SetAttribute("Free", Rect.new(-22, -74, 64, 70)) -- x and z of the ground that must be empty
	model.Parent = workspace
	made = model
	return model
end

return Depot
