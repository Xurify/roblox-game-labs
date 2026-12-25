--!strict
--!native
-- The kid in the costume (docs/wear.md, 3): a bed sheet with two holes over the whole kid, its own eyes behind them, shoes and
-- a pumpkin bag in its paw. Takes one of the kinds in Kids and gives back the same kid under a sheet.
-- f:bag(what) puts something into the bag: it bulges and the thing sticks out.
local Folk = script.Parent
local Mesh = require(Folk.Kit.Mesh)
local Carve = require(Folk.Carve)
local Shape = require(Folk.Shape)
local Goods = require(Folk.Goods)
local hex, v2, v3, cf, ang = Shape.hex, Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, sqrt, max, min = math.sin, math.cos, math.pi, math.abs, math.sqrt, math.max, math.min

local Costume = {}
local SHEET, SEAM, PRINT = hex("F7F3EA"), hex("C9BFAF"), hex("8FB4DA")
local HOLE = hex("2B2233")

-- what lies under the sheet pushes it out: the ears of a hare, the beak of a duck, the bristles of a hedgehog
local PUSH: { [string]: (list: { Shape.Bump }) -> () } = {
	hare = function(list)
		Shape.pair(list, 0.34, 0.93, 0.08, 0.4, 0.022)
	end,
	hedgehog = function(list)
		for i = 0, 8 do
			local a = i * 2.4
			table.insert(list, Shape.bump(0.5 * cos(a), 0.45 + 0.4 * sin(a * 1.7), 0.75, 0.09, 0.012))
		end
	end,
	fox = function(list)
		Shape.pair(list, 0.42, 0.85, -0.3, 0.2, 0.012)
	end,
	goldfish = function(list)
		Shape.pair(list, 0.94, 0.06, 0.02, 0.09, 0.03)
	end,
	pufferfish = function(list)
		Shape.pair(list, 0.94, 0.1, 0.02, 0.12, 0.03)
		Shape.pair(list, 0.5, 0.78, 0.2, 0.05, 0.018)
	end,
	seahorse = function(list)
		table.insert(list, Shape.bump(0, -0.2, -0.98, 0.2, 0.035))
		table.insert(list, Shape.bump(0, 1, 0, 0.12, 0.018))
	end,
	cat = function(list)
		Shape.pair(list, 0.62, 0.76, -0.05, 0.17, 0.012)
	end,
	mouse = function(list)
		Shape.pair(list, 0.8, 0.6, 0.05, 0.26, 0.03)
	end,
	owl = function(list)
		Shape.pair(list, 0.55, 0.82, 0.02, 0.11, 0.009)
		table.insert(list, Shape.bump(0, -0.12, -1, 0.1, 0.012))
	end,
	cow = function(list)
		Shape.pair(list, 0.86, 0.38, 0.05, 0.16, 0.016)
		Shape.pair(list, 0.5, 0.86, 0.02, 0.09, 0.006)
		table.insert(list, Shape.bump(0, -0.26, -0.97, 0.13, 0.05))
	end,
	frog = function(list)
		Shape.pair(list, 0.5, 0.8, -0.3, 0.2, 0.03)
	end,
	shark = function(list)
		table.insert(list, Shape.bump(0, 1, 0.06, 0.24, 0.02)) -- the fin
		Shape.pair(list, 0.96, -0.12, 0.1, 0.06, 0.03)
	end,
	duckling = function(list)
		table.insert(list, Shape.bump(0, -0.16, -1, 0.24, 0.045))
		table.insert(list, Shape.bump(0.06, 1, -0.1, 0.13, 0.012))
	end,
}

local RX, RZ = 0.84, 0.79
-- folds: hardly any at the shoulders, deep at the hem. a = 0 behind
local function fold(a: number, k: number): number
	return k * (0.06 * cos(a * 9 + 1.1) + 0.035 * cos(a * 5 - 0.6) + 0.014 * cos(a * 17))
end
local function around(a: number, y: number, r: number): Vector3
	return v3(sin(a) * RX * r, y, cos(a) * RZ * r)
end

-- a small star printed on the cloth
local function star(b: Mesh.Builder, at: CFrame, r: number, turn: number)
	local mid = b:vert(at * v3(0, 0, -0.012), PRINT)
	local ids = {}
	for i = 0, 9 do
		local a, m = i * pi / 5 + turn, if i % 2 == 0 then r else r * 0.48
		ids[i + 1] = b:vert(at * v3(cos(a) * m, sin(a) * m, -0.009), PRINT)
	end
	for i = 1, 10 do
		b:quad(mid, ids[i % 10 + 1], ids[i], ids[i])
		b:quad(mid, ids[i], ids[i % 10 + 1], ids[i % 10 + 1])
	end
end

local function dome(k: Shape.Skull, e: Shape.Eyes): BasePart?
	local b = Mesh.new()
	Shape.sculpt(b, k.size, 4, k.at, k.bumps, function()
		return SHEET
	end)
	b:shade({ low = 0.93, high = 1.02, grain = 0.02, under = 0.12 })
	local from = #b.p
	for s = -1, 1, 2 do
		-- cut with scissors and hemmed by somebody who is seven: a thick edge, long crooked stitches
		local edge, seam = {}, {}
		for i = 0, 32 do
			local a = i / 32 * 2 * pi
			local wob = 1 + 0.035 * sin(a * 3 + s) + 0.02 * sin(a * 7)
			local x, y = s * e.x + cos(a) * e.size.X * 0.64 * wob, e.y + sin(a) * e.size.Y * 0.63 * wob
			edge[i + 1] = Shape.spot(k, x, y, 0.004).Position
			local x2, y2 = s * e.x + cos(a) * e.size.X * 0.755, e.y + sin(a) * e.size.Y * 0.76
			seam[i + 1] = Shape.spot(k, x2, y2, 0.022).Position
		end
		b:tube(edge, 0.021, 6, SHEET:Lerp(SEAM, 0.35))
		Shape.stitch(b, seam, hex("5B7FA8"), 0.13, 0.075, 0.011)
	end
	for i = 1, 20 do
		local y = 1 - (i - 0.5) / 20 * 1.12
		local a = i * 2.39996
		local d = v3(cos(a) * sqrt(max(0, 1 - y * y)), y, sin(a) * sqrt(max(0, 1 - y * y))).Unit
		-- not where the eyes are
		if not (d.Z < -0.55 and d.Y > -0.35 and d.Y < 0.45) then
			local r = 1
			for _, u in k.bumps do
				r += u.a * Shape.near(d, u.d, u.w)
			end
			local p = k.at * (d * r * k.size / 2)
			local n = (d / (k.size / 2)).Unit
			star(b, CFrame.lookAt(p, p + n, if abs(n.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis), 0.075, i)
		end
	end
	Shape.plain(b, from)
	return Shape.felt(b, "Head", 1.2)
end

-- The rest of the sheet hangs from the ball of the head, always straight down, whichever way the head is turned.
-- Origin = the middle of the ball; long = how far down the hem is
local function sheet(long: number): BasePart?
	local b = Mesh.new()
	local function at(u: number, v: number): Vector3
		local a = u * 2 * pi * 1.015 -- the two ends lie over each other
		local behind = max(0, cos(a)) ^ 8
		local y = -0.27 - (long - 0.27) * v
		return around(
			a,
			y + v ^ 4 * (0.035 * cos(a * 9 + 1.1) + 0.03 * behind),
			0.945 + 0.15 * v ^ 1.2 + fold(a, 1.1 * v ^ 1.1) + 0.1 * behind * v ^ 4
		)
	end
	Carve.sheet(b, 48, 10, SHEET, at)
	b:shade({ low = 0.88, high = 1.0, grain = 0.02, under = 0.2 })
	local from = #b.p
	-- the hem of a real bed sheet: two blue lines
	for _, v in { 0.93, 0.972 } do
		local path = {}
		for i = 0, 48 do
			local p = at(i / 48, v)
			path[i + 1] = p + (p * v3(1, 0, 1)).Unit * 0.012
		end
		b:tube(path, 0.012, 4, PRINT)
	end
	for i = 0, 26 do
		local u = (i % 9 + 0.25 + (i // 9) * 0.37) / 9 % 1
		local v = 0.16 + 0.27 * (i // 9) + 0.06 * sin(i * 2.7)
		local p = at(u, v)
		local n = (at(u + 0.004, v) - at(u - 0.004, v)):Cross(Vector3.yAxis).Unit
		n *= if n:Dot(p * v3(1, 0, 1)) > 0 then 1 else -1
		star(b, CFrame.lookAt(p + n * 0.01, p + n), 0.075, i * 1.3)
	end
	-- a pillow case for the head and a sheet for the rest, sewn together by a kid
	local seam = {}
	for i = 0, 64 do
		local u = i / 64 / 1.015
		local p = at(u, 0.05)
		-- behind, where the ends lie over each other, a little higher
		seam[i + 1] = p + (p * v3(1, 0, 1)).Unit * (0.02 + 0.03 * max(0, cos(u * 2 * pi)) ^ 4)
	end
	Shape.stitch(b, seam, hex("5B7FA8"), 0.15, 0.085, 0.011)
	-- and down the back, where the two ends meet
	local back = {}
	for i = 0, 16 do
		local p = at(0.012, 0.09 + i / 16 * 0.8)
		back[i + 1] = p + (p * v3(1, 0, 1)).Unit * 0.05
	end
	Shape.stitch(b, back, hex("5B7FA8"), 0.15, 0.085, 0.011)
	-- a patch: somebody mended it
	local mid = 0.41
	local patch: { { Vector3 } } = {}
	Carve.sheet(b, 5, 5, hex("E58A7B"), function(u, v)
		local p = at(mid + (u - 0.5) * 0.055, 0.6 + v * 0.19)
		return p + (p * v3(1, 0, 1)).Unit * 0.018
	end)
	for i = 0, 20 do
		local s, t = i / 20 * 4, 0
		t = s % 1
		local side = math.floor(s) % 4
		local x = if side == 0 then t elseif side == 1 then 1 elseif side == 2 then 1 - t else 0
		local y = if side == 0 then 0 elseif side == 1 then t elseif side == 2 then 1 else 1 - t
		local p = at(mid + (x - 0.5) * 0.047, 0.616 + y * 0.158)
		patch[i + 1] = { p + (p * v3(1, 0, 1)).Unit * 0.042 }
	end
	local line = {}
	for i, p in patch do
		line[i] = p[1]
	end
	Shape.stitch(b, line, hex("FFF6E2"), 0.07, 0.04, 0.009)
	Shape.plain(b, from)
	return Shape.felt(b, "Sheet", 1.2)
end

-- the sheet over an arm, open in front: the paw comes out
local function sleeve(long: number, fur: Color3, pad: Color3): BasePart?
	local b = Mesh.new()
	Carve.skin(
		b,
		Carve.flow(
			Carve.slices({
				{ 0.12, 0.2 },
				{ 0, 0.52 },
				{ -long * 0.4, 0.44 },
				{ -long * 0.76, 0.4 },
				{ -long * 0.8, 0.41 },
				{ -long * 0.76, 0.3 },
			}),
			2
		),
		14,
		SHEET
	)
	b:shade({ low = 0.92, high = 1.02, grain = 0.02, under = 0.15 })
	local from = #b.p
	Shape.ring(b, -long * 0.74, 0.205, 0.205, 0.013, PRINT, 0, 0, 5)
	b:blob(v3(0.27, 0.36, 0.28), 3, cf(0, -long * 0.9, 0), fur)
	b:blob(v3(0.12, 0.19, 0.12), 2, cf(0, -long * 0.88, -0.14) * ang(0.5, 0, 0), fur)
	b:blob(v3(0.16, 0.16, 0.05), 2, cf(0, -long * 0.97, 0) * ang(pi / 2, 0, 0), pad)
	Shape.plain(b, from)
	return Shape.felt(b, "Arm", 1.2)
end

-- ---------------------------------------------------------------- the bag. Origin = where the paw holds it
local MID, PX, PY = v3(0, -0.52, 0), 0.31, 0.25
local function rib(d: Vector3): number
	local a = math.atan2(d.Z, d.X)
	local r = 1 - 0.075 * (1 - abs(cos(a * 4.5 + pi / 4))) ^ 2.2 * (1 - d.Y * d.Y)
	return if d.Y > 0.72 then r * 0.72 / d.Y else r
end
local function skin(x: number, y: number): Vector3
	local a, b = -0.6, 0
	for _ = 1, 12 do
		local z = (a + b) / 2
		local q = v3(x / PX, y / PY, z / PX)
		if q.Magnitude > rib(q.Unit) then
			a = z
		else
			b = z
		end
	end
	return MID + v3(x, y, (a + b) / 2)
end
-- cut out of the pumpkin: outlines that lie on its skin
local function cut(b: Mesh.Builder, line: { Vector2 }, c: Color3, inner: Color3)
	local mid = Vector2.zero
	for _, p in line do
		mid += p / #line
	end
	local ring: { Vector2 } = {}
	for i, p in line do
		local q = line[i % #line + 1]
		for t = 0, 3 do
			table.insert(ring, p:Lerp(q, t / 4))
		end
	end
	local rows: { { number } } = {}
	for k = 0, 3 do
		rows[k + 1] = {}
		for j, p in ring do
			local q = mid:Lerp(p, k / 3)
			local at = skin(q.X, q.Y)
			rows[k + 1][j] = b:vert(at + v3(0, 0, -0.019), if k == 3 then c else inner)
		end
	end
	for k = 1, 3 do
		for j = 1, #ring do
			local n = j % #ring + 1
			b:quad(rows[k][j], rows[k][n], rows[k + 1][n], rows[k + 1][j])
			b:quad(rows[k][j], rows[k + 1][j], rows[k + 1][n], rows[k][n])
		end
	end
end
local FACE = {
	{ v2(-0.17, 0.02), v2(-0.045, 0.02), v2(-0.1, 0.12) },
	{ v2(0.045, 0.02), v2(0.17, 0.02), v2(0.1, 0.12) },
	{
		v2(-0.19, -0.05),
		v2(-0.1, -0.075),
		v2(-0.07, -0.045),
		v2(-0.02, -0.085),
		v2(0.06, -0.085),
		v2(0.09, -0.05),
		v2(0.13, -0.07),
		v2(0.19, -0.05),
		v2(0.12, -0.135),
		v2(0.0, -0.16),
		v2(-0.12, -0.135),
	},
}
local function pumpkin(): BasePart?
	local b = Mesh.new()
	local skinned = hex("F0832B")
	b:blob(v3(PX, PY, PX) * 2, 3, cf(MID), skinned, rib)
	for i, p in b.p do
		local d = (p - MID) / v3(PX, PY, PX)
		b.c[i] = skinned:Lerp(hex("C9561B"), max(0, 1 - d.Magnitude) * 5)
	end
	b:shade({ low = 0.8, high = 1.06, grain = 0.03, under = 0.3 })
	-- open on top: a dark inside, a rolled rim, a strap to carry it by
	local y = MID.Y + PY * 0.71
	b:blob(v3(PX * 1.36, 0.03, PX * 1.36), 3, cf(0, y, 0), hex("4A2414"))
	Shape.ring(b, y, PX * 0.7, PX * 0.7, 0.026, hex("D96A1E"), 0, 0, 7)
	local way = {}
	for i = 0, 14 do
		local a = i / 14 * pi
		way[i + 1] = v3(cos(a) * PX * 0.72, y + sin(a) ^ 0.8 * -y, 0)
	end
	b:tube(way, 0.024, 7, hex("3E6B3A"))
	for s = -1, 1, 2 do
		b:blob(v3(0.07, 0.07, 0.05), 2, cf(s * PX * 0.72, y, 0), hex("E9B95A"))
	end
	return Shape.shine(b, "Pumpkin", 0.03)
end
local function carved(lit: boolean): BasePart?
	local b = Mesh.new()
	for _, line in FACE do
		cut(b, line, if lit then hex("FFB347") else hex("7A3412"), if lit then hex("FFE9A8") else hex("3B1A10"))
	end
	return Shape.bake(b, {
		smooth = 60,
		material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		name = if lit then "Glow" else "Face",
	})
end

-- ---------------------------------------------------------------- what may stick out of it. Origin = on the floor of the bag
local RED = hex("D83A2E")
local LOOT: { [string]: (b: Mesh.Builder) -> () } = {
	lamp = function(b) -- a ceiling lamp: brass plate, frosted bowl, two cut wires
		b:blob(v3(0.44, 0.36, 0.44), 3, cf(0, 0.44, 0), hex("FFF1C4"))
		b:lathe({ v2(0, 0.3), v2(0.23, 0.3), v2(0.25, 0.33), v2(0.23, 0.38), v2(0, 0.38) }, 16, nil, hex("D9A441"))
		for s = -1, 1, 2 do
			b:tube(
				{ v3(s * 0.05, 0.6, 0), v3(s * 0.09, 0.72, 0.02), v3(s * 0.17, 0.76, 0) },
				0.016,
				5,
				if s < 0 then RED else hex("3F6FB0")
			)
		end
	end,
	can = function(b)
		b:box(v3(0.4, 0.5, 0.2), 0.05, cf(0, 0.42, 0), RED)
		b:box(v3(0.26, 0.07, 0.08), 0.025, cf(0.04, 0.74, 0), RED:Lerp(Shape.BLACK, 0.2))
		b:tube({ v3(-0.13, 0.64, 0), v3(-0.2, 0.76, 0), v3(-0.3, 0.8, 0) }, 0.035, 7, hex("E9B95A"))
	end,
	thermos = function(b)
		b:lathe(
			{ v2(0, 0.1), v2(0.13, 0.1), v2(0.14, 0.14), v2(0.14, 0.62), v2(0.1, 0.7), v2(0.1, 0.72) },
			16,
			nil,
			hex("3E7A6B")
		)
		b:lathe({ v2(0.12, 0.7), v2(0.125, 0.88), v2(0.1, 0.9), v2(0, 0.9) }, 16, nil, hex("E8DCC2"))
		b:lathe({ v2(0.143, 0.5), v2(0.143, 0.58) }, 16, nil, hex("E8DCC2"))
	end,
	bread = function(b)
		for i = -1, 1, 2 do
			local at = cf(i * 0.09, 0.5, 0) * ang(0, 0, -i * 0.2)
			b:blob(v3(0.17, 0.86, 0.17), 3, at, hex("D8984A"))
			for k = -1, 2 do
				b:blob(v3(0.12, 0.03, 0.04), 1, at * cf(0, k * 0.13 + 0.08, -0.078) * ang(0, 0, 0.5), hex("F6DDA6"))
			end
		end
	end,
	bell = function(b)
		b:lathe({
			v2(0, 0.72),
			v2(0.06, 0.72),
			v2(0.14, 0.66),
			v2(0.17, 0.5),
			v2(0.2, 0.4),
			v2(0.26, 0.34),
			v2(0.26, 0.31),
			v2(0, 0.31),
		}, 18, nil, hex("E9B95A"))
		b:tube({ v3(-0.06, 0.7, 0), v3(-0.05, 0.8, 0), v3(0.05, 0.8, 0), v3(0.06, 0.7, 0) }, 0.02, 6, hex("B07F2C"))
	end,
}
local BORROWED: { [string]: { any } } = {
	extinguisher = { "extinguisher", 0.5, 0.1 },
	mug = { "mug", 0.62, 0.36 },
	blankets = { "folded", 0.42, 0.34 },
	spare = { "part", 0.5, 0.3 },
}
local kept: { [string]: BasePart } = {}
local function loot(what: string): (BasePart?, CFrame)
	local far = BORROWED[what]
	if far then
		local p, off = Goods.part(far[1])
		if p then
			p.Size *= far[2]
			return p, cf(off.Position * far[2] + v3(0, far[3], 0)) * off.Rotation
		end
		return nil, CFrame.identity
	end
	if not kept[what] and LOOT[what] then
		local b = Mesh.new()
		LOOT[what](b)
		b:shade({ low = 0.88, high = 1.04, grain = 0.03, under = 0.15 })
		local p = Shape.shine(b, "Loot", 0.04)
		if p then
			kept[what] = p
		end
	end
	local p = kept[what]
	if not p then
		return nil, CFrame.identity
	end
	return p:Clone(), cf((p:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
end

-- something goes in: the bag bulges, the thing sticks out, a stolen lamp shines through the face. nil: empty again
function Costume.fill(f: any, what: string?)
	f:drop("lootin")
	for _, p in f.pieces do
		if p.joint == "loot" then
			if p.part.Name == "Glow" then
				f:show(p, what == "lamp")
			else
				if p.part.Name == "Face" then
					f:show(p, what ~= "lamp")
				end
			end
		end
	end
	if what then
		local part, off = loot(what)
		if part and not f.gone and f.loot == what then
			f:add(part, "lootin", off)
		end
	end
	f.bulge = what ~= nil
end

local wrapped: { [string]: any } = {}
function Costume.wrap(kid: any): any
	if wrapped[kid.kind] then
		return wrapped[kid.kind]
	end
	local bumps: { Shape.Bump } = {}
	local push = PUSH[kid.kind]
	if push then
		push(bumps)
	end
	local k = Shape.skull(v3(RX, 0.78, RZ) * 2, cf(0, 0.6, 0), bumps)
	local size = v3(0.29, 0.35, 0.2)
	local x, y = 0.34, 0.66
	local e: Shape.Eyes = {
		x = x,
		y = y,
		z = Shape.front(k, x, y) + size.Z / 2 - 0.015,
		size = size,
		turn = 0.36,
		iris = 0.86,
		full = true, -- a small bead would get lost in the hole
		tip = -0.05,
		skull = Shape.skull(k.size * 1.018, k.at, bumps),
	}
	-- the hole itself: the same shape a little bigger, right on the cloth
	local hole: Shape.Eyes = {
		x = x,
		y = y,
		z = e.z + 0.3,
		size = v3(size.X * 1.28, size.Y * 1.26, size.Z),
		turn = e.turn,
		iris = 1,
		full = true,
		tip = e.tip,
		skull = k,
	}
	local new = table.clone(kid)
	local rig = table.clone(kid.rig)
	new.rig = rig
	rig.cap, rig.bag, rig.brow, rig.tip, rig.jaw = nil, nil, nil, nil, nil
	rig.eyes = e
	rig.shoulder = v3(0.52, 0.42, -0.16)
	rig.arm, rig.foreLong = 0.9, nil
	rig.wingArm = nil
	rig.capBall = nil -- a bowl would be under the sheet: nobody sees it
	rig.trunk = nil -- its arms come out from under a sheet
	rig.mouth = v3(0, 0.3, -0.85)
	rig.nose = v3(0.03, 0.42, -0.86)
	rig.cardAt = cf(0, 0.3, -1.12) * ang(0.16, 0, 0)
	rig.fear = "ears"
	rig.dangle = {}
	new.mouths = nil
	new.jobs = function(look: number, o: any): { [string]: Shape.Job }
		local was = kid.jobs(look, o)
		local c = kid.coat(look)
		local f = "ghost" .. was.leg.key
		local lid = c.fur:Lerp(c.pale, 0.3)
		local function under(): Color3
			return c.fur
		end
		return {
			leg = was.leg,
			head = {
				key = "ghosthead" .. kid.kind,
				make = function()
					return dome(k, e)
				end,
			},
			head_holes = {
				key = "ghosthole" .. kid.kind,
				make = function()
					local p = Shape.whites(hole, HOLE, HOLE)
					if p then
						p:SetAttribute(
							"Offset",
							((p:GetAttribute("Offset") :: Vector3?) or Vector3.zero) + v3(0, y, hole.z)
						)
					end
					return p
				end,
			},
			sheet = {
				key = f .. "sheet",
				make = function()
					return sheet(rig.neck.Y + 0.6 + 0.16)
				end,
			},
			arm = {
				key = f .. "arm",
				make = function()
					return sleeve(rig.arm, c.fur, c.inner or c.pale)
				end,
			},
			eyes = {
				key = "ghosteyes" .. kid.kind,
				make = function()
					return Shape.whites(e)
				end,
			},
			iris = {
				key = f .. "iris",
				make = function()
					return Shape.iris(e, c.eye)
				end,
			},
			lid = {
				key = f .. "lid",
				make = function()
					return Shape.lid(e, lid)
				end,
			},
			joy = {
				key = f .. "joy",
				make = function()
					return Shape.joy(e, lid, false, under)
				end,
			},
			nap = {
				key = f .. "nap",
				make = function()
					return Shape.joy(e, lid, true, under)
				end,
			},
			loot = { key = "pumpkinbag", make = pumpkin },
			loot_face = {
				key = "pumpkinface",
				make = function()
					return carved(false)
				end,
			},
			loot_glow = {
				key = "pumpkinglow",
				make = function()
					return carved(true)
				end,
			},
		}
	end
	new.setup = function(self: any)
		Costume.fill(self, self.loot)
	end
	-- arms that hang stay under the sheet; everything else comes out in front of it. The right paw carries the bag
	new.hold = function(self: any, P: any)
		for _, n in { "L", "R" } do
			local p: Vector3 = P[n]
			local side = if n == "L" then -1 else 1
			if p.Y < 0.14 then
				p = if n == "R" and not self.lying then v3(0.56, 0.36, -0.98) else v3(side * 0.42, 0.16, -0.3)
			else
				local q = sqrt((p.X / RX) ^ 2 + (p.Z / RZ) ^ 2)
				if q < 1.16 and q > 0.05 then
					p = v3(p.X * 1.16 / q, p.Y, p.Z * 1.16 / q)
				end
			end
			P[n] = p
		end
	end
	new.after = function(self: any)
		local J = self.J
		local ball: Vector3 = J.head * k.at.Position
		if self.lying then
			J.sheet = cf(ball) * J.body.Rotation
		else
			local way: Vector3 = J.body.LookVector + J.head.LookVector
			J.sheet = CFrame.lookAlong(ball, v3(way.X, 0, way.Z).Unit)
		end
		local grip: Vector3 = J.armR * v3(0, -rig.arm * 0.92, 0)
		-- it hangs, and it is heavier when something is in it
		local a = self.lootAt
		local rest = grip - v3(0, 0.5, 0)
		if not a or self.fresh or (a.p - rest).Magnitude > 2 then
			a = { p = rest, v = Vector3.zero, t = self.t }
			self.lootAt = a
		end
		local dt = min(0.1, max(0, self.t - a.t))
		a.t = self.t
		local n = math.ceil(dt / 0.008)
		for _ = 1, n do
			a.v += ((rest - a.p) * 110 - a.v * (if self.bulge then 5 else 7)) * dt / n
			a.p += a.v * dt / n
		end
		local up = (grip - a.p).Unit
		local look: Vector3 = J.body.LookVector
		local back = -(look - up * look:Dot(up)).Unit
		local at = CFrame.fromMatrix(grip, up:Cross(back), up, back)
		J.loot = at
		J.lootin = at * cf(0.07, -0.73, 0.06) * ang(0.16, 0.5, -0.36)
	end
	wrapped[kid.kind] = new
	return new
end

return Costume
