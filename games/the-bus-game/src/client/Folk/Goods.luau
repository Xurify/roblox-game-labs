--!strict
--!native
--[[ Goods: what the crew hands out and what stands around. An alien that turns into a thing is a copy of the same template,
so nobody can tell it by its looks. A thing's foot is at its pivot, its front looks along -Z. ]]
local Mesh = require(script.Parent.Kit.Mesh)
local Paint = require(script.Parent.Kit.Paint)
local Carve = require(script.Parent.Carve)
local Shape = require(script.Parent.Shape)
local Dress = require(script.Parent.Dress)
local Own = require(script.Parent.Own)
local Walkie = require(script.Parent.Walkie)
local Town = require(game:GetService("ReplicatedStorage").Shared.Town)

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
		-- a small hand-painted bus on both front (-Z) and holder-facing (+Z) sides
		for side = -1, 1, 2 do
			b:box(v3(0.17, 0.08, 0.02), 0.008, cf(0, 0, side * 0.2), hex("F2B632"))
			b:box(v3(0.13, 0.03, 0.022), 0.008, cf(0, 0.018, side * 0.2), hex("DDF1F5"))
			for s = -1, 1, 2 do
				b:blob(v3(0.045, 0.045, 0.03), 1, cf(s * 0.05, -0.045, side * 0.2), Shape.INK)
			end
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
	medicine = function()
		-- a teal bottle with a cork and a heart on its label, the spoon leans on it
		local b = Mesh.new()
		b:lathe({
			v2(0, 0),
			v2(0.15, 0),
			v2(0.17, 0.03),
			v2(0.17, 0.3),
			v2(0.07, 0.4),
			v2(0.07, 0.48),
			v2(0, 0.48),
		}, 18, nil, hex("3E9C94"))
		b:lathe({ v2(0, 0.46), v2(0.075, 0.46), v2(0.085, 0.58), v2(0, 0.59) }, 12, nil, hex("C99B63"))
		for side = -1, 1, 2 do
			b:box(v3(0.22, 0.18, 0.02), 0.01, cf(0, 0.16, side * 0.165), hex("FFF6E0"))
			b:blob(v3(0.1, 0.09, 0.02), 1, cf(0, 0.17, side * 0.178), hex("D9443A"))
		end
		b:tube({ v3(0.22, 0.02, 0), v3(0.24, 0.3, 0.01), v3(0.25, 0.44, 0.02) }, 0.02, 6, hex("E5B23C"))
		b:blob(v3(0.12, 0.17, 0.05), 2, cf(0.255, 0.52, 0.02), hex("E5B23C"))
		return Shape.shine(b, "Medicine", 0.06)
	end,
	jug = function()
		-- the jug for the bowls of the fish: enamel like the mugs, a lip to pour from at -X, the handle at +X, a fish on both sides
		local b = Mesh.new()
		local blue = hex("3D6FA0")
		b:lathe(
			{ v2(0, 0), v2(0.2, 0), v2(0.25, 0.05), v2(0.265, 0.2), v2(0.215, 0.4), v2(0.17, 0.5), v2(0.19, 0.6) },
			20,
			nil,
			MUG
		)
		b:lathe(
			{ v2(0.19, 0.59), v2(0.21, 0.605), v2(0.208, 0.63), v2(0.18, 0.635), v2(0.158, 0.53), v2(0, 0.53) },
			20,
			nil,
			{ blue, blue, blue, blue, hex("7CC8DC"), hex("9BDDEA") }
		)
		b:blob(v3(0.16, 0.12, 0.15), 2, cf(-0.2, 0.585, 0) * ang(0, 0, -0.5), MUG)
		b:blob(v3(0.13, 0.035, 0.12), 2, cf(-0.225, 0.64, 0) * ang(0, 0, -0.3), blue)
		b:tube(
			Mesh.curve({ v3(0.17, 0.55, 0), v3(0.38, 0.54, 0), v3(0.42, 0.3, 0), v3(0.24, 0.15, 0) }, 5),
			0.036,
			7,
			blue
		)
		for side = -1, 1, 2 do
			local at = cf(0, 0.21, side * 0.262)
			b:blob(v3(0.19, 0.12, 0.03), 2, at, hex("F2914A"))
			for s = -1, 1, 2 do
				b:blob(v3(0.1, 0.055, 0.025), 1, at * cf(0.115, s * 0.028, 0) * ang(0, 0, s * 0.5), hex("F6A65E"))
			end
			b:blob(v3(0.026, 0.026, 0.02), 1, at * cf(-0.052, 0.018, side * 0.012), Shape.INK)
		end
		return Shape.shine(b, "Jug", 0.05)
	end,
	waterfloat = function()
		-- water that will not go into a bowl: a clear wobbly drop with small ones round it
		local b = Mesh.new()
		local blue = hex("4FB7D6")
		b:blob(v3(0.52, 0.44, 0.52), 3, cf(0, 0.2, 0), blue, function(d)
			return 1 + 0.09 * sin(d.X * 5 + 1) * cos(d.Z * 4) + 0.07 * sin(d.Y * 6)
		end)
		for _, d in
			{
				{ 0.32, -0.08, 0.05, 0.13 },
				{ 0.36, 0.3, -0.1, 0.09 },
				{ -0.35, 0.4, 0.08, 0.1 },
				{ -0.2, -0.16, -0.1, 0.08 },
			}
		do
			b:blob(Vector3.one * d[4], 2, cf(d[1], d[2], d[3]), blue)
		end
		b:blob(v3(0.1, 0.07, 0.04), 1, cf(-0.13, 0.31, -0.22) * ang(0.5, 0.5, 0.4), WHITE)
		local part = Shape.shine(b, "WaterFloat", 0.1)
		if part then
			part.Transparency = 0.25
		end
		return part
	end,
	candy = function()
		-- a wrapped storybook candy with twisted cream paper ends and warm coral stripes (matches Inside/Jar)
		local b = Mesh.new()
		local coral, cream, berry = hex("E05E49"), hex("FFF3DC"), hex("C6433A")
		b:blob(v3(0.34, 0.28, 0.28), 3, cf(0, 0.16, 0), coral)
		for _, offX in { -0.075, 0.075 } do
			b:lathe(
				{ v2(0.125, -0.024), v2(0.145, 0), v2(0.125, 0.024) },
				16,
				cf(offX, 0.16, 0) * ang(0, 0, pi / 2),
				cream
			)
		end
		b:lathe({ v2(0.138, -0.018), v2(0.148, 0), v2(0.138, 0.018) }, 16, cf(0, 0.16, 0) * ang(0, 0, pi / 2), berry)
		for side = -1, 1, 2 do
			b:lathe(
				{ v2(0.028, 0.14), v2(0.13, 0.3), v2(0.03, 0.27) },
				10,
				cf(0, 0.16, 0) * ang(0, 0, side * -pi / 2),
				coral:Lerp(cream, 0.45)
			)
		end
		b:shade({ low = 0.88, high = 1.06, under = 0.16, grain = 0.03 })
		return Shape.shine(b, "Candy", 0.05)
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
		local red, brass, black, cream = hex("D83A2E"), hex("E9B95A"), hex("2A2630"), hex("FFF3D9")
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
		}, 24, nil, { black, black, black, black, red, red, red, red, red, red })
		b:lathe({ v2(0.15, 1.3), v2(0.15, 1.44), v2(0.1, 1.48), v2(0, 1.48) }, 16, nil, brass)
		-- Carry handle & squeeze trigger mounted high and clear above the pressure dial
		b:box(v3(0.1, 0.072, 0.44), 0.028, cf(0, 1.63, 0.08) * ang(-0.12, 0, 0), black)
		b:box(v3(0.09, 0.052, 0.34), 0.022, cf(0, 1.52, 0.06) * ang(0.1, 0, 0), brass)
		local pin = {}
		for i = 0, 12 do
			local a = i / 12 * 2 * pi
			pin[i + 1] = v3(0.17, 1.48 + sin(a) * 0.06, cos(a) * 0.06)
		end
		b:tube(pin, 0.014, 5, hex("F4EBD6"))
		-- Hose sweeps smoothly out on -X and curves forward (-Z) so the nozzle aims ahead and left paw cradles it cleanly
		b:tube(
			Mesh.curve({
				v3(-0.1, 1.38, -0.02),
				v3(-0.34, 1.34, -0.06),
				v3(-0.44, 0.96, -0.14),
				v3(-0.42, 0.72, -0.26),
				v3(-0.4, 0.66, -0.44),
			}, 6),
			0.052,
			8,
			black
		)
		-- Nozzle horn aimed cleanly forward along -Z
		b:lathe(
			{ v2(0.055, 0), v2(0.095, -0.24), v2(0.072, -0.24), v2(0.04, -0.04) },
			12,
			cf(-0.4, 0.66, -0.42) * ang(pi / 2, 0, 0),
			black
		)
		-- Front cream label with warm flame
		for i = 0, 6 do
			local a = -0.55 + i / 6 * 1.1
			b:box(v3(0.075, 0.42, 0.02), 0.008, ang(0, a, 0) * cf(0, 0.62, -0.328), cream)
		end
		b:blob(v3(0.2, 0.25, 0.04), 2, cf(0, 0.6, -0.338), hex("F0702C"), function(d)
			return if d.Y > 0 then 1 - abs(d.X) * 0.5 else 1
		end)
		b:blob(v3(0.1, 0.13, 0.04), 2, cf(0, 0.555, -0.35), hex("FFD45E"))
		-- Physical pressure dial mounted cleanly on the upper tank shoulder (0.28 studs below trigger — zero overlap!)
		local dial = cf(0, 1.24, 0.28) * ang(-0.52, -0.14, 0)
		b:tube({ v3(0, 1.24, 0.16), v3(0, 1.24, 0.27) }, 0.055, 10, brass)
		b:lathe(
			{ v2(0.16, -0.025), v2(0.172, 0.025), v2(0.146, 0.048), v2(0.134, 0.03), v2(0, 0.03) },
			18,
			dial * ang(pi / 2, 0, 0),
			{ brass, brass, brass, cream, cream }
		)
		-- Red / amber / green pressure arc ticks on the dial face
		for i = 0, 6 do
			local angle = (i - 3) * 0.36
			local tickCol = if i <= 1 then hex("E04A38") elseif i <= 3 then hex("EBB448") else hex("4CB572")
			b:box(v3(0.024, 0.044, 0.012), 0.004, dial * ang(0, 0, -angle) * cf(0, 0.094, 0.036), tickCol)
		end
		-- Recessed brass sight-window frame angled slightly toward -X so it faces squarely toward the holder!
		local sight = ang(0, -0.18, 0) * cf(0, 0.62, 0.328)
		b:box(v3(0.17, 0.68, 0.045), 0.014, sight, brass)
		b:box(v3(0.105, 0.6, 0.052), 0.008, sight * cf(0, 0, 0.006), hex("22262E"))
		for i = 1, 3 do
			local tickY = -0.3 + i * 0.15
			b:box(v3(0.15, 0.016, 0.062), 0.004, sight * cf(0, tickY, 0.006), brass)
		end
		for _, y in { 0.24, 0.98 } do
			Shape.ring(b, y, 0.327, 0.327, 0.02, hex("F6E7C6"), 0, 0, 5)
		end
		b:shade({ low = 0.86, high = 1.05, grain = 0.03, under = 0.2 })
		return Shape.shine(b, "Extinguisher", 0.04)
	end,
	rag = function()
		-- Plush folded organic bus wiping cloth with cozy coral/teal woven stripes (zero hard brick corners!)
		local b = Mesh.new()
		local cloth, coral, teal = hex("F6EAD0"), hex("D85A46"), hex("4F8C86")
		-- Soft bottom fold + upper tucked fold with gentle organic ripple
		b:blob(v3(0.76, 0.13, 0.7), 3, cf(0, 0.065, 0), cloth, function(d)
			return 1 + 0.08 * sin(d.X * 6 + d.Z * 5) + 0.06 * cos(d.Z * 7)
		end)
		b:blob(v3(0.64, 0.11, 0.56), 3, cf(-0.02, 0.12, -0.02) * ang(0, 0.14, 0.04), cloth, function(d)
			return 1 + 0.07 * cos(d.X * 5 - d.Z * 6)
		end)
		-- Woven coral & teal cloth stripes following the top surface
		for _, stripe in { { z = -0.14, col = coral }, { z = 0.14, col = coral }, { z = 0.0, col = teal } } do
			b:tube(
				Mesh.curve({
					v3(-0.28, 0.145, stripe.z - 0.01),
					v3(0, 0.175, stripe.z + 0.01),
					v3(0.28, 0.145, stripe.z - 0.01),
				}, 4),
				0.026,
				6,
				stripe.col
			)
		end
		b:shade({ low = 0.86, high = 1.04, under = 0.18, grain = 0.09 })
		return Shape.bake(b, { smooth = 72, material = Enum.Material.Fabric, name = "Rag" })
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

-- what rolls into the aisle when somebody drives wildly (the satchel is the bag of the kid's own house, below)
MAKE.lunchbox = function()
	local b = Mesh.new()
	b:box(v3(1.1, 0.62, 0.62), 0.12, cf(0, 0.34, 0), hex("D9604B"))
	b:box(v3(1.14, 0.14, 0.66), 0.05, cf(0, 0.6, 0), hex("F7EBD0"))
	b:tube(
		Mesh.curve({ v3(-0.26, 0.66, 0), v3(-0.2, 0.86, 0), v3(0.2, 0.86, 0), v3(0.26, 0.66, 0) }, 4),
		0.055,
		6,
		hex("1F6E6C")
	)
	for s = -1, 1, 2 do
		b:box(v3(0.16, 0.2, 0.06), 0.025, cf(s * 0.3, 0.53, 0.33), hex("F0AC36"))
	end
	-- an apple somebody has painted on it
	b:blob(v3(0.26, 0.25, 0.05), 1, cf(0, 0.27, 0.31), hex("F7EBD0"))
	b:blob(v3(0.1, 0.06, 0.04), 1, cf(0.07, 0.42, 0.31) * ang(0, 0, 0.5), hex("7FAE5A"))
	return Shape.felt(b, "Lunchbox")
end
MAKE.kidmug = function()
	local b = Mesh.new()
	b:lathe({
		Vector2.new(0.26, 0),
		Vector2.new(0.3, 0.06),
		Vector2.new(0.3, 0.52),
		Vector2.new(0.33, 0.58),
		Vector2.new(0.28, 0.58),
		Vector2.new(0.26, 0.1),
		Vector2.new(0, 0.08),
	}, 18, nil, hex("8FC9D6"))
	b:lathe({ Vector2.new(0.31, 0.2), Vector2.new(0.31, 0.34) }, 18, nil, hex("F7EBD0"))
	b:tube(
		Mesh.curve({ v3(0.28, 0.46, 0), v3(0.5, 0.42, 0), v3(0.5, 0.2, 0), v3(0.28, 0.14, 0) }, 4),
		0.05,
		6,
		hex("8FC9D6")
	)
	return Shape.felt(b, "KidMug")
end
function MAKE.walkie()
	return Walkie.part(false)
end
function MAKE.walkie_nika()
	return Walkie.part(true)
end

-- "bag_fam_01": the school bag of a kid from that house
for home in Town.HOMES do
	MAKE["bag_" .. home] = function()
		return Dress.satchel(home)
	end
end

for name, make in Own.MAKE do
	MAKE[name] = make
end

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
	for _, name in { "wrapped", "mug", "cocoa", "candy", "float", "beard", "extinguisher", "folded", "rag" } do
		template(name)
	end
end

-- Live physical charge indicator for any fire extinguisher model (works at any ScaleTo size).
local EXT_DIAL_LOCAL = cf(0, 1.24, 0.28) * ang(-0.52, -0.14, 0)
local EXT_SIGHT_LOCAL = ang(0, -0.18, 0) * cf(0, 0.62, 0.355)
local EXT_NOZZLE_LOCAL = cf(-0.4, 0.66, -0.66)

local function buildExtinguisherExtras(model: Model, body: BasePart)
	body:SetAttribute("BaseSizeY", body.Size.Y)
	body:SetAttribute("BodyOff", body.CFrame.Position)

	local fill = Instance.new("Part")
	fill.Name = "ChargeFill"
	fill.Material = Enum.Material.Neon
	fill.Color = Color3.fromRGB(142, 232, 202)
	fill.Size = v3(0.082, 0.58, 0.034)
	fill.Anchored, fill.CanCollide, fill.CanTouch, fill.CanQuery, fill.CastShadow = true, false, false, false, false
	fill.CFrame = EXT_SIGHT_LOCAL
	fill.Parent = model

	local glass = Instance.new("Part")
	glass.Name = "ChargeGlass"
	glass.Material = Enum.Material.Glass
	glass.Color = Color3.fromRGB(224, 246, 250)
	glass.Transparency = 0.62
	glass.Size = v3(0.095, 0.6, 0.018)
	glass.Anchored, glass.CanCollide, glass.CanTouch, glass.CanQuery, glass.CastShadow =
		true, false, false, false, false
	glass.CFrame = EXT_SIGHT_LOCAL * cf(0, 0, 0.022)
	glass.Parent = model

	local needle = Instance.new("Part")
	needle.Name = "GaugeNeedle"
	needle.Material = Enum.Material.SmoothPlastic
	needle.Color = Color3.fromRGB(42, 34, 42)
	needle.Size = v3(0.022, 0.11, 0.016)
	needle.Anchored, needle.CanCollide, needle.CanTouch, needle.CanQuery, needle.CastShadow =
		true, false, false, false, false
	needle.CFrame = EXT_DIAL_LOCAL * ang(0, 0, -1.08) * cf(0, 0.04, 0.04)
	needle.Parent = model

	local nozzle = Instance.new("Part")
	nozzle.Name = "NozzleTip"
	nozzle.Transparency = 1
	nozzle.Size = Vector3.one * 0.05
	nozzle.Anchored, nozzle.CanCollide, nozzle.CanTouch, nozzle.CanQuery, nozzle.CastShadow =
		true, false, false, false, false
	nozzle.CFrame = EXT_NOZZLE_LOCAL
	nozzle.Parent = model
end

function Goods.setCharge(model: Model?, level: number)
	if not model then
		return
	end
	local body = model:FindFirstChild("Extinguisher") :: BasePart?
	if not body then
		return
	end
	local baseY = (body:GetAttribute("BaseSizeY") :: number?) or body.Size.Y
	local scale = if baseY > 1e-4 then body.Size.Y / baseY else 1
	local bodyOff = (body:GetAttribute("BodyOff") :: Vector3?) or Vector3.zero
	local rootCF = body.CFrame * cf(-bodyOff * scale)
	local k = math.clamp(level, 0, 1)

	local fill = model:FindFirstChild("ChargeFill") :: BasePart?
	if fill then
		local fullH = 0.58 * scale
		local h = math.max(0.015 * scale, fullH * k)
		fill.Size = v3(0.082 * scale, h, 0.034 * scale)
		local sightCF = rootCF * cf(EXT_SIGHT_LOCAL.Position * scale) * EXT_SIGHT_LOCAL.Rotation
		fill.CFrame = sightCF * cf(0, -fullH / 2 + h / 2, 0)
		fill.Transparency = if k < 0.02 then 0.85 else 0
		fill.Color = if k > 0.45
			then Color3.fromRGB(142, 232, 202)
			elseif k > 0.18 then Color3.fromRGB(246, 186, 68)
			else Color3.fromRGB(232, 74, 58)
	end
	local glass = model:FindFirstChild("ChargeGlass") :: BasePart?
	if glass then
		local sightCF = rootCF * cf(EXT_SIGHT_LOCAL.Position * scale) * EXT_SIGHT_LOCAL.Rotation
		glass.Size = v3(0.095 * scale, 0.6 * scale, 0.018 * scale)
		glass.CFrame = sightCF * cf(0, 0, 0.022 * scale)
	end
	local needle = model:FindFirstChild("GaugeNeedle") :: BasePart?
	if needle then
		local dialCF = rootCF * cf(EXT_DIAL_LOCAL.Position * scale) * EXT_DIAL_LOCAL.Rotation
		-- +1.08 = empty (left red), -1.08 = full (right green)
		local angle = (1 - 2 * k) * 1.08
		needle.Size = v3(0.022 * scale, 0.11 * scale, 0.016 * scale)
		needle.CFrame = dialCF * ang(0, 0, angle) * cf(0, 0.04 * scale, 0.04 * scale)
	end
	local nozzle = model:FindFirstChild("NozzleTip") :: BasePart?
	if nozzle then
		nozzle.CFrame = rootCF * cf(EXT_NOZZLE_LOCAL.Position * scale)
	end
end

-- a model of its own, foot at the pivot
local OF: { [string]: { string } } = {
	blanket = { "folded" },
	cocoa = { "mug", "cocoa" },
	candy = { "candy" },
	medicine = { "medicine" },
	water = { "jug" },
	extinguisher = { "extinguisher" },
	rag = { "rag" },
}
function Goods.thing(what: string): Model
	local m = Instance.new("Model")
	m.Name = what
	-- something that belongs to a kid: "kite_fam_01"
	local own = Own.pieces(what)
	for _, x in own or {} do
		local p, off = Goods.part(x.name)
		if p then
			local k = x.size or 1
			p.Size *= k
			p.CFrame = x.at * cf(off.Position * k)
			if x.home then
				p.Color = Own.colour(what)
			end
			p.Parent = m
			m.PrimaryPart = m.PrimaryPart or p
		end
	end
	for _, name in if own then {} else OF[what] or { if MAKE[what] then what else "part" } do
		local p, off = Goods.part(name)
		if p then
			p.CFrame = off * cf(0, if what == "cocoa" then 0.19 else 0, 0)
			p.CastShadow = name ~= "cocoa"
			p.Parent = m
			m.PrimaryPart = m.PrimaryPart or p
			if what == "extinguisher" and name == "extinguisher" then
				buildExtinguisherExtras(m, p)
			end
		end
	end
	m.WorldPivot = CFrame.identity
	if m.PrimaryPart then
		m.PrimaryPart.PivotOffset = m.PrimaryPart.CFrame:Inverse()
	end
	return m
end

return Goods
