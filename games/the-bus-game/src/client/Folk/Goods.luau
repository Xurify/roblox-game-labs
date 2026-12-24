--!strict
--!native
--[[ Goods: what the crew hands out and what stands around. An alien that turns into a thing is a copy of the same template,
so nobody can tell it by its looks. A thing's foot is at its pivot, its front looks along -Z. ]]
local Mesh = require(script.Parent.Kit.Mesh)
local Paint = require(script.Parent.Kit.Paint)
local Carve = require(script.Parent.Carve)
local Shape = require(script.Parent.Shape)
local Dress = require(script.Parent.Dress)

local Goods = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local hex, smooth = Shape.hex, Paint.smooth
local WHITE, BLACK = Shape.WHITE, Shape.BLACK

local made: { [string]: BasePart } = {}
local busy: { [string]: boolean } = {}

local PATCH = { "D9604B", "F6E7C6", "4F8C86", "EBB454", "7A5A8E", "8FBAD3", "F0977A", "5E8C67" }
local quilt: Content? = nil
local sewing = false
function Goods.quilt(): Content?
	while sewing do
		task.wait()
	end
	if quilt then
		return quilt
	end
	sewing = true
	local cols = {}
	for i, h in PATCH do
		cols[i] = hex(h)
	end
	local n = 224
	quilt = Paint.image(n, n, function(px, py)
		local u, v = px / n * 7, py / n * 7
		local i, j = math.floor(u), math.floor(v)
		local x, y = u - i, v - j
		local pick = (i * 3 + j * 5 + (i * j) % 3) % #cols + 1
		local c = cols[pick]
		local k = 0.93 + math.noise(px * 0.5, py * 0.5, 3) * 0.14 + math.noise(px * 0.05, py * 0.05, 9) * 0.1
		local kind = (i + j * 2) % 5
		if kind == 0 and (x - 0.5) ^ 2 + (y - 0.5) ^ 2 < 0.045 then
			c = cols[2]
		elseif kind == 2 and (x * 4) % 1 < 0.45 then
			c = c:Lerp(WHITE, 0.3)
		elseif kind == 3 and ((x * 4) % 1 < 0.5) ~= ((y * 4) % 1 < 0.5) then
			c = c:Lerp(BLACK, 0.18)
		end
		-- each patch is a little cushion, sewn along its edge
		local edge = math.min(x, 1 - x, y, 1 - y)
		k *= 0.72 + 0.28 * smooth(0, 0.12, edge)
		local along = if math.min(x, 1 - x) < math.min(y, 1 - y) then y else x
		if edge > 0.055 and edge < 0.1 and (along * 6) % 1 < 0.55 then
			c, k = hex("FFF6E0"), 1
		end
		return c.R * k, c.G * k, c.B * k, 1
	end)
	sewing = false
	return quilt
end

-- around the shoulders and over the lap, open at the front. Origin: between the hips, like a body
local function wrapped(): BasePart?
	local b = Mesh.new()
	local nu, nv = 30, 12
	local function skin(u: number, v: number, out: number): Vector3
		-- u: from the left edge in front, around the back, to the right edge in front
		-- pulled together at the chin, a little open over the knees
		local gap = 0.03 + 0.045 * v
		local a = (gap + u * (1 - 2 * gap)) * 2 * pi -- 0 = front
		local front = (1 + cos(a)) / 2
		local r = 0.5 + 0.3 * smooth(0, 0.35, v) + 0.12 * v
		local fold = sin(a * 7 + v * 1.5) * 0.04 * v + sin(a * 3 - 1) * 0.02
		local y = 0.86 - v * 1.02 - (if v < 0.12 then -(0.12 - v) * 0.4 else 0)
		r += fold + out
		local x, z = sin(a) * r * 1.02, -cos(a) * r * 0.96
		-- the lower front lies over the knees
		z -= front ^ 2 * smooth(0.45, 1, v) * 0.34
		y += front ^ 2 * smooth(0.6, 1, v) * 0.16
		return v3(x, y, z)
	end
	for side = 0, 1 do
		local ids = {}
		for i = 0, nu do
			ids[i] = {}
			for j = 0, nv do
				local id = b:vert(
					skin(i / nu, j / nv, if side == 0 then 0.045 else -0.035),
					if side == 0 then WHITE else hex("E9D8BC")
				)
				b.u[id] = if side == 0 then v2(i / nu * 1.5, j / nv * 0.62) else v2(0.21, 0.07)
				ids[i][j] = id
			end
		end
		for i = 0, nu - 1 do
			for j = 0, nv - 1 do
				local p, q, r, s = ids[i][j], ids[i + 1][j], ids[i + 1][j + 1], ids[i][j + 1]
				if side == 0 then
					b:quad(p, q, r, s)
				else
					b:quad(p, s, r, q)
				end
			end
		end
	end
	-- a thick bound edge all around
	local edge = {}
	for i = 0, nu do
		table.insert(edge, skin(i / nu, 0, 0))
	end
	for j = 1, nv do
		table.insert(edge, skin(1, j / nv, 0))
	end
	for i = nu - 1, 0, -1 do
		table.insert(edge, skin(i / nu, 1, 0))
	end
	for j = nv - 1, 0, -1 do
		table.insert(edge, skin(0, j / nv, 0))
	end
	local from = #b.p
	b:tube(edge, 0.058, 7, hex("D9604B"))
	for i = from + 1, #b.p do
		b.u[i] = v2(0.21, 0.07) -- a light spot
	end
	return Shape.bake(b, { smooth = 70, material = Enum.Material.Fabric, name = "Blanket" }, Goods.quilt())
end

local MUG = hex("F7EFDC")
local MAKE: { [string]: () -> BasePart? } = {
	wrapped = wrapped,
	folded = function()
		local b = Mesh.new()
		for i = 0, 2 do
			local y = 0.1 + i * 0.17
			local from = #b.p
			b:box(v3(1.05 - i * 0.03, 0.18, 0.74 - i * 0.02), 0.085, cf(0, y, 0), WHITE)
			for k = from + 1, #b.p do
				local p = b.p[k]
				b.u[k] = v2((p.X + 0.6) * 0.42 + i * 0.13, (p.Z + 0.4 + p.Y * 0.8) * 0.42)
			end
		end
		return Shape.bake(b, { smooth = 60, material = Enum.Material.Fabric, name = "Folded" }, Goods.quilt())
	end,
	mug = function()
		-- enamel with a blue rim. Origin: the middle of the mug
		local b = Mesh.new()
		local blue = hex("3D6FA0")
		b:lathe({ v2(0, -0.19), v2(0.17, -0.19), v2(0.195, -0.17), v2(0.205, 0.16) }, 18, nil, MUG)
		b:lathe(
			{ v2(0.205, 0.15), v2(0.222, 0.165), v2(0.222, 0.19), v2(0.19, 0.195), v2(0.18, 0.05), v2(0, 0.05) },
			18,
			nil,
			{ blue, blue, blue, blue, MUG:Lerp(BLACK, 0.2), MUG:Lerp(BLACK, 0.3) }
		)
		b:tube(
			Mesh.curve({ v3(0.19, 0.1, 0), v3(0.32, 0.09, 0), v3(0.33, -0.06, 0), v3(0.19, -0.1, 0) }, 4),
			0.032,
			6,
			blue
		)
		-- a small hand-painted bus on the front
		b:box(v3(0.17, 0.08, 0.02), 0.008, cf(0, 0, -0.2), hex("F2B632"))
		b:box(v3(0.13, 0.03, 0.022), 0.008, cf(0, 0.018, -0.2), hex("DDF1F5"))
		for s = -1, 1, 2 do
			b:blob(v3(0.045, 0.045, 0.03), 1, cf(s * 0.05, -0.045, -0.2), Shape.INK)
		end
		return Shape.shine(b, "Mug", 0.05)
	end,
	cocoa = function()
		local b = Mesh.new()
		b:blob(v3(0.36, 0.2, 0.36), 3, cf(0, 0.1, 0), hex("7A4428"), function(d)
			return if d.Y < -0.5 then 0.75 else 1
		end)
		for i = 0, 2 do
			local a = i * 2.2
			b:box(v3(0.1, 0.08, 0.1), 0.03, cf(cos(a) * 0.08, 0.2, sin(a) * 0.08) * ang(0.3 * i, a, 0.2), hex("FFF4EC"))
		end
		return Shape.shine(b, "Cocoa", 0.05)
	end,
	float = function()
		-- cocoa that has left its mug: a fat wobbly drop with a tail, marshmallows and small drops around it
		local b = Mesh.new()
		local brown = hex("7E4629")
		b:blob(v3(0.5, 0.42, 0.5), 3, cf(0, 0.2, 0), brown, function(d)
			local wave = 1 + 0.09 * sin(d.X * 5 + 1) * cos(d.Z * 4) + 0.07 * sin(d.Y * 6)
			return wave * (if d.Y < -0.55 then 1 + (-0.55 - d.Y) * 1.3 else 1)
		end)
		for i, p in b.p do
			b.c[i] = brown:Lerp(hex("B8794A"), math.clamp((p.Y - 0.2) * 1.8, 0, 0.6))
		end
		for _, d in
			{
				{ 0.1, -0.2, 0.05, 0.12 },
				{ 0.34, 0.12, -0.1, 0.09 },
				{ -0.33, 0.38, 0.08, 0.1 },
				{ -0.12, -0.34, -0.03, 0.07 },
			}
		do
			b:blob(Vector3.one * d[4], 2, cf(d[1], d[2], d[3]), brown)
		end
		for i = 0, 2 do
			local a = i * 2.2
			b:box(
				v3(0.15, 0.12, 0.15),
				0.045,
				cf(cos(a) * 0.13, 0.42 - i * 0.02, sin(a) * 0.13) * ang(0.35 * i, a, 0.25),
				hex("FFF4EC")
			)
		end
		return Shape.shine(b, "Float", 0.12)
	end,
	beard = function() -- cocoa on the upper lip
		local b = Mesh.new()
		for s = -1, 1, 2 do
			b:blob(v3(0.2, 0.09, 0.07), 2, cf(s * 0.085, 0.075, 0.0) * ang(0, 0, -s * 0.25), hex("8A5232"))
		end
		return Shape.shine(b, "Beard", 0.02)
	end,
	extinguisher = function()
		local b = Mesh.new()
		local red, brass, black = hex("D83A2E"), hex("E9B95A"), hex("2A2630")
		b:lathe({
			v2(0, 0),
			v2(0.3, 0),
			v2(0.34, 0.03),
			v2(0.34, 0.09),
			v2(0.325, 0.1),
			v2(0.325, 1.02),
			v2(0.3, 1.14),
			v2(0.2, 1.24),
			v2(0.12, 1.28),
			v2(0.12, 1.34),
		}, 22, nil, { black, black, black, black, red, red, red, red, red, red })
		b:lathe({ v2(0.15, 1.3), v2(0.15, 1.42), v2(0.1, 1.46), v2(0, 1.46) }, 14, nil, brass)
		-- the handle, a pin on a ring, the hose that hangs down in front of the bottle
		b:box(v3(0.12, 0.07, 0.5), 0.03, cf(0, 1.56, -0.1) * ang(0.14, 0, 0), black)
		b:box(v3(0.11, 0.06, 0.42), 0.025, cf(0, 1.45, -0.12) * ang(-0.12, 0, 0), brass)
		local pin = {}
		for i = 0, 12 do
			local a = i / 12 * 2 * pi
			pin[i + 1] = v3(0.17, 1.44 + sin(a) * 0.07, cos(a) * 0.07)
		end
		b:tube(pin, 0.014, 5, hex("F4EBD6"))
		b:tube(
			Mesh.curve({ v3(-0.1, 1.38, 0), v3(-0.36, 1.36, -0.05), v3(-0.44, 0.95, -0.1), v3(-0.4, 0.55, -0.12) }, 5),
			0.05,
			7,
			black
		)
		b:lathe({ v2(0.05, 0), v2(0.09, -0.26), v2(0.06, -0.26) }, 10, cf(-0.4, 0.58, -0.12), black)
		-- the label: a cream field with a flame
		for i = 0, 6 do
			local a = -0.55 + i / 6 * 1.1
			b:box(v3(0.075, 0.42, 0.02), 0.008, ang(0, a, 0) * cf(0, 0.62, -0.328), hex("FFF3D9"))
		end
		b:blob(v3(0.2, 0.25, 0.04), 2, cf(0, 0.6, -0.338), hex("F0702C"), function(d)
			return if d.Y > 0 then 1 - abs(d.X) * 0.5 else 1
		end)
		b:blob(v3(0.1, 0.13, 0.04), 2, cf(0, 0.555, -0.35), hex("FFD45E"))
		for _, y in { 0.24, 0.98 } do
			Shape.ring(b, y, 0.327, 0.327, 0.02, hex("F6E7C6"), 0, 0, 5)
		end
		b:shade({ low = 0.86, high = 1.05, grain = 0.03, under = 0.2 })
		return Shape.shine(b, "Extinguisher", 0.06)
	end,
	mop = function()
		local b = Mesh.new()
		local wood = hex("C08A54")
		b:tube({ v3(0, 0.5, 0), v3(0, 4.3, 0) }, 0.075, 8, wood)
		b:lathe({ v2(0.07, 0.75), v2(0.16, 0.7), v2(0.17, 0.48), v2(0.06, 0.45) }, 12, nil, hex("4F8C86"))
		for i = 1, 26 do
			local a = i * 2.4
			local r = 0.12 + (i % 5) * 0.075
			b:tube(
				Mesh.curve({
					v3(cos(a) * 0.06, 0.56, sin(a) * 0.06),
					v3(cos(a) * r * 0.8, 0.36, sin(a) * r * 0.8),
					v3(cos(a) * r * 1.35, 0.05, sin(a) * r * 1.35),
				}, 2),
				0.052,
				5,
				hex("F1E6CF"):Lerp(hex("C9BFAE"), (i % 3) * 0.3)
			)
		end
		return Shape.felt(b, "Mop")
	end,
	broom = function()
		local b = Mesh.new()
		b:tube({ v3(0, 0.8, 0), v3(0.02, 4.4, 0) }, 0.075, 8, hex("A9713F"))
		Carve.skin(
			b,
			Carve.slices({
				{ 1.05, 0.16, 0.16 },
				{ 0.86, 0.34, 0.22, 0, 3 },
				{ 0.5, 0.86, 0.3, 0, 3 },
				{ 0, 1.12, 0.36, 0, 3 },
			}),
			18,
			hex("E3B45F")
		)
		for i = -7, 7 do
			b:tube({ v3(i * 0.024, 0.86, -0.12), v3(i * 0.074, 0.02, -0.19) }, 0.014, 4, hex("BE8A3C"))
			b:tube({ v3(i * 0.024, 0.86, 0.12), v3(i * 0.074, 0.02, 0.19) }, 0.014, 4, hex("BE8A3C"))
		end
		for _, y in { 0.76, 0.62 } do
			Shape.ring(b, y, 0.22 + (0.76 - y) * 0.7, 0.13, 0.025, hex("D9604B"), 0, 0, 5)
		end
		return Shape.felt(b, "Broom")
	end,
	plank = function()
		local b = Mesh.new()
		b:box(v3(1.1, 0.2, 5), 0.05, cf(0, 0.1, 0), hex("C79459"))
		for i = -2, 2 do
			b:tube(
				{ v3(i * 0.2, 0.205, -2.4), v3(i * 0.2 + 0.06, 0.205, 0), v3(i * 0.2 - 0.03, 0.205, 2.4) },
				0.012,
				4,
				hex("8F6236")
			)
		end
		for s = -1, 1, 2 do
			b:box(v3(1.14, 0.24, 0.3), 0.03, cf(0, 0.1, s * 2.2), hex("D9604B"))
		end
		return Shape.felt(b, "Plank")
	end,
	part = function() -- something new from the workshop, in brown paper
		local b = Mesh.new()
		b:box(v3(1.7, 1.2, 1.2), 0.12, cf(0, 0.6, 0), hex("C99A66"))
		b:box(v3(1.74, 0.09, 0.12), 0.02, cf(0, 1.18, 0), hex("D9604B"))
		b:box(v3(0.12, 0.09, 1.24), 0.02, cf(0, 1.18, 0), hex("D9604B"))
		b:box(v3(0.12, 1.24, 1.24), 0.02, cf(0, 0.6, 0), hex("D9604B"))
		Dress.bow(b, cf(0, 1.32, 0) * ang(-pi / 2 + 0.4, 0, 0), hex("D9604B"), 1.9)
		return Shape.felt(b, "Parcel")
	end,
}

local function template(name: string): BasePart?
	while busy[name] do
		task.wait()
	end
	if not made[name] and MAKE[name] then
		busy[name] = true
		local ok, part = pcall(MAKE[name])
		if ok and part then
			made[name] = part
		elseif not ok then
			warn("[Folk] " .. name .. ": " .. tostring(part))
		end
		busy[name] = false
	end
	return made[name]
end

function Goods.part(name: string): (BasePart?, CFrame)
	local t = template(name)
	if not t then
		return nil, CFrame.identity
	end
	return t:Clone(), cf((t:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
end
function Goods.wrapped(): (BasePart?, CFrame)
	return Goods.part("wrapped")
end
function Goods.load()
	for _, name in { "wrapped", "mug", "cocoa", "float", "beard", "extinguisher", "folded" } do
		template(name)
	end
end

-- a model of its own, foot at the pivot
local OF: { [string]: { string } } =
	{ blanket = { "folded" }, cocoa = { "mug", "cocoa" }, extinguisher = { "extinguisher" } }
function Goods.thing(what: string): Model
	local m = Instance.new("Model")
	m.Name = what
	for _, name in OF[what] or { if MAKE[what] then what else "part" } do
		local p, off = Goods.part(name)
		if p then
			p.CFrame = off * cf(0, if what == "cocoa" then 0.19 else 0, 0)
			p.CastShadow = name ~= "cocoa"
			p.Parent = m
			m.PrimaryPart = m.PrimaryPart or p
		end
	end
	m.WorldPivot = CFrame.identity
	if m.PrimaryPart then
		m.PrimaryPart.PivotOffset = m.PrimaryPart.CFrame:Inverse()
	end
	return m
end

return Goods
