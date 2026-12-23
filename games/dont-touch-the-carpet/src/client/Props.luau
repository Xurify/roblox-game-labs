--!strict
-- Furniture and valuables, sculpted in code. Each builder draws into one mesh per kind of material.
--   local props = Props.new(look)   props:load({ "sofa", "lamp" })   props:put("sofa", at, parent)
local Mesh = require(script.Parent.Kit.Mesh)
local Weave = require(script.Parent.Weave)
local Looks = require(script.Parent.Looks)

local Props = {}
Props.__index = Props
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos, rad = math.pi, math.sin, math.cos, math.rad

type Pen = (kind: string) -> Mesh.Builder
export type Drawing = Pen
local draw: { [string]: (Pen) -> () } = {}

local function ball(b: Mesh.Builder, r: number, at: Vector3, detail: number?)
	b:blob(v3(r, r, r) * 2, detail or 2, cf(at))
end
-- buttoned cloth: a sheet in the XY plane that faces -z
local function buttoned(b: Mesh.Builder, w: number, h: number, at: CFrame, deep: number)
	local sx, sy = 1.15, 0.95
	b:sheet(w, h, math.round(w * 5), math.round(h * 5), function(x: number, y: number): (number, Color3?)
		local best = math.huge
		local row = math.round(y / sy)
		for r = row - 1, row + 1 do
			local off = (r % 2) * 0.5
			local col = math.round(x / sx - off)
			local dx, dy = x - (col + off) * sx, y - r * sy
			best = math.min(best, dx * dx + dy * dy)
		end
		-- creases run along the diamonds
		local a, c = x / sx + y / (2 * sy), x / sx - y / (2 * sy)
		local fa, fc = math.abs(a - math.round(a)), math.abs(c - math.round(c))
		local rim = math.min(1, (w / 2 - math.abs(x)) * 2.4) * math.min(1, (h / 2 - math.abs(y)) * 2.4)
		local puff = (1 - math.exp(-best / 0.1)) * (0.72 + 0.28 * math.min(1, math.min(fa, fc) * 6))
		return puff * deep * math.max(0, rim), nil
	end, at * ang(pi / 2, 0, 0) * ang(0, pi, 0) * ang(0, 0, 0))
end

local function couch(p: Pen, cloth: string, W: number, seats: number)
	local D = 4.8
	local v, wood, brass = p(cloth), p("dark"), p("brass")
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			wood:lathe(
				{ v2(0.2, 0), v2(0.32, 0.2), v2(0.2, 0.42), v2(0.42, 0.62), v2(0.42, 0.75) },
				14,
				cf(x * (W / 2 - 0.7), 0, z * (D / 2 - 0.7))
			)
		end
	end
	wood:box(v3(W - 0.5, 0.35, D - 0.5), 0.1, cf(0, 0.85, 0))
	v:box(v3(W - 0.6, 0.95, D - 0.7), 0.28, cf(0, 1.45, 0))
	local sw = (W - 2.5) / seats
	for i = 1, seats do
		v:box(v3(sw - 0.06, 0.85, D - 1.7), 0.34, cf((i - 0.5 - seats / 2) * sw, 2.25, -0.35))
	end
	-- back: a thick board, buttons in front, a roll along the top
	v:box(v3(W - 1.2, 3.1, 0.8), 0.3, cf(0, 2.75, D / 2 - 0.75) * ang(rad(-6), 0, 0))
	buttoned(v, W - 2.3, 2.1, cf(0, 3.5, D / 2 - 1.22) * ang(rad(-6), 0, 0), 0.34)
	v:tube(
		Mesh.curve({
			v3(-W / 2 + 0.65, 4.25, D / 2 - 0.6),
			v3(-W / 6, 4.5, D / 2 - 0.55),
			v3(W / 6, 4.5, D / 2 - 0.55),
			v3(W / 2 - 0.65, 4.25, D / 2 - 0.6),
		}, 5),
		0.56,
		16
	)
	for x = -1, 1, 2 do
		local ax = x * (W / 2 - 0.65)
		v:box(v3(0.9, 2.6, D - 1.1), 0.3, cf(ax, 2.2, -0.05))
		v:tube(
			Mesh.curve({ v3(ax, 4.2, D / 2 - 0.7), v3(ax, 3.75, 0.9), v3(ax, 3.6, -0.9), v3(ax, 3.6, -D / 2 + 0.6) }, 5),
			0.62,
			16
		)
		-- rolled front with a rosette
		brass:lathe(
			{ v2(0.0005, 0.14), v2(0.2, 0.12), v2(0.36, 0.04), v2(0.36, 0) },
			18,
			cf(ax, 3.6, -D / 2 + 0.6) * ang(-pi / 2, 0, 0)
		)
		for i = 0, 6 do
			ball(brass, 0.07, v3(ax, 1.3 + i * 0.26, -D / 2 + 0.52), 1)
		end
	end
	for i = 0, math.floor((W - 2) / 0.42) do
		ball(brass, 0.075, v3(-W / 2 + 1 + i * 0.42, 1.35, D / 2 - 0.37), 1)
		ball(brass, 0.075, v3(-W / 2 + 1 + i * 0.42, 3.95, D / 2 - 0.22), 1)
	end
end
draw.sofa = function(p: Pen)
	couch(p, "sofa", 11.5, 3)
end
draw.chair = function(p: Pen)
	couch(p, "chair", 5.6, 1)
end

draw.table = function(p: Pen)
	local w, b = p("wood"), p("brass")
	w:lathe({ v2(2.5, 2.75), v2(2.62, 2.85), v2(2.62, 3), v2(2.5, 3.1), v2(0, 3.1) }, 40)
	w:lathe({ v2(0.7, 0.55), v2(0.45, 0.9), v2(0.3, 1.5), v2(0.52, 2), v2(0.34, 2.4), v2(1, 2.78) }, 20)
	b:lathe({ v2(2.56, 2.88), v2(2.68, 2.9), v2(2.68, 2.97), v2(2.56, 2.99) }, 40)
	for i = 0, 2 do
		local a = i / 3 * 2 * pi + 0.5
		local d = v3(cos(a), 0, sin(a))
		w:tube(
			Mesh.curve(
				{ d * 0.3 + v3(0, 1, 0), d * 0.9 + v3(0, 0.75, 0), d * 1.6 + v3(0, 0.2, 0), d * 1.9 + v3(0, 0.12, 0) },
				5
			),
			0.2,
			10
		)
		ball(b, 0.22, d * 1.95 + v3(0, 0.2, 0))
	end
end
draw.low = function(p: Pen)
	local m, b = p("marble"), p("brass")
	m:box(v3(8, 0.35, 3.8), 0.1, cf(0, 1.85, 0))
	b:box(v3(8.1, 0.16, 3.9), 0.05, cf(0, 1.62, 0))
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			b:tube(
				Mesh.curve({
					v3(x * 3.5, 1.6, z * 1.5),
					v3(x * 3.8, 1, z * 1.7),
					v3(x * 3.3, 0.45, z * 1.4),
					v3(x * 3.6, 0.06, z * 1.6),
				}, 4),
				0.13,
				10
			)
		end
	end
end
draw.lamp = function(p: Pen)
	local b, s = p("brass"), p("shade")
	b:lathe(
		{ v2(0.75, 0), v2(0.75, 0.12), v2(0.3, 0.3), v2(0.16, 0.7), v2(0.34, 1.05), v2(0.12, 1.4), v2(0.1, 2.1) },
		20
	)
	s:lathe({ v2(1.22, 1.75), v2(1.1, 2.1), v2(0.82, 2.65), v2(0.5, 3), v2(0.42, 3.05) }, 24)
	b:lathe({ v2(1.2, 1.7), v2(1.29, 1.72), v2(1.27, 1.82), v2(1.18, 1.82) }, 24)
	b:lathe({ v2(0.44, 3.03), v2(0.46, 3.12), v2(0.08, 3.18), v2(0.14, 3.32), v2(0, 3.42) }, 16)
	for i = 0, 35 do
		local a = i / 36 * 2 * pi
		b:tube({ v3(cos(a) * 1.24, 1.72, sin(a) * 1.24), v3(cos(a) * 1.24, 1.42, sin(a) * 1.24) }, 0.028, 4)
	end
end
draw.wardrobe = function(p: Pen)
	local w, d, b, m = p("wood"), p("dark"), p("brass"), p("silver")
	d:box(v3(8, 0.9, 3.8), 0.12, cf(0, 0.45, 0))
	w:box(v3(7.5, 9.6, 3.4), 0.12, cf(0, 5.6, 0))
	d:box(v3(8.2, 0.5, 3.9), 0.18, cf(0, 10.6, 0))
	d:box(v3(7.8, 0.5, 3.6), 0.12, cf(0, 11, 0))
	-- crown: a low arch with a shell
	for i = -3, 3 do
		local a = i / 3 * 1.15
		b:tube({ v3(0, 11.2, -1.5), v3(sin(a) * 1.7, 11.2 + cos(a) * 1.25, -1.5) }, function(t: number)
			return 0.06 + 0.14 * t
		end, 8)
	end
	for x = -1, 1, 2 do
		d:box(v3(3.45, 8.7, 0.24), 0.08, cf(x * 1.85, 5.6, -1.78))
		m:box(v3(2.3, 5.4, 0.1), 0.04, cf(x * 1.85, 6.6, -1.92))
		w:box(v3(2.5, 1.7, 0.2), 0.08, cf(x * 1.85, 2.5, -1.9))
		for side = -1, 1, 2 do
			b:tube({ v3(x * 1.85 + side * 1.2, 3.85, -1.95), v3(x * 1.85 + side * 1.2, 9.35, -1.95) }, 0.07, 8)
		end
		b:tube({ v3(x * 1.85 - 1.2, 3.85, -1.95), v3(x * 1.85 + 1.2, 3.85, -1.95) }, 0.07, 8)
		b:tube({ v3(x * 1.85 - 1.2, 9.35, -1.95), v3(x * 1.85 + 1.2, 9.35, -1.95) }, 0.07, 8)
		ball(b, 0.17, v3(x * 0.32, 5.4, -2.05))
		w:lathe(
			{ v2(0.3, 0.9), v2(0.36, 1.4), v2(0.24, 1.8), v2(0.24, 9.6), v2(0.36, 9.9), v2(0.3, 10.3) },
			14,
			cf(x * 3.75, 0, -1.7)
		)
	end
end
draw.clock = function(p: Pen)
	local w, d, b, g, k = p("wood"), p("dark"), p("brass"), p("bulb"), p("black")
	d:box(v3(3.4, 1.6, 2.4), 0.12, cf(0, 0.8, 0))
	w:box(v3(2.5, 6.4, 1.8), 0.12, cf(0, 4.7, 0))
	d:box(v3(3.3, 3.2, 2.3), 0.15, cf(0, 9.2, 0))
	d:extrude(
		{ v2(-1.8, 0), v2(1.8, 0), v2(1.5, 0.6), v2(0.6, 1.1), v2(0, 1.7), v2(-0.6, 1.1), v2(-1.5, 0.6) },
		2.3,
		0.1,
		cf(0, 10.75, 0)
	)
	b:lathe({ v2(1.32, 0), v2(1.32, 0.16), v2(1.14, 0.22), v2(1.14, 0) }, 32, cf(0, 9.2, -1.13) * ang(-pi / 2, 0, 0))
	g:lathe({ v2(1.15, 0), v2(1.15, 0.05), v2(0, 0.05) }, 32, cf(0, 9.2, -1.16) * ang(-pi / 2, 0, 0))
	for i = 0, 11 do
		local a = i / 12 * 2 * pi
		k:box(v3(0.09, 0.24, 0.05), 0.01, cf(0, 9.2, -1.24) * ang(0, 0, a) * cf(0, 0.94, 0))
	end
	k:box(v3(0.1, 0.85, 0.05), 0.02, cf(0, 9.2, -1.27) * ang(0, 0, 0.35) * cf(0, 0.38, 0))
	k:box(v3(0.14, 0.6, 0.05), 0.02, cf(0, 9.2, -1.27) * ang(0, 0, -1) * cf(0, 0.26, 0))
	k:box(v3(1.6, 4.6, 0.08), 0.02, cf(0, 4.8, -0.92))
	b:tube({ v3(0, 6.9, -1), v3(0.25, 3.8, -1) }, 0.05, 8)
	b:lathe({ v2(0.46, 0), v2(0.46, 0.08), v2(0, 0.14) }, 20, cf(0.27, 3.6, -0.98) * ang(-pi / 2, 0, 0))
end
draw.trolley = function(p: Pen)
	local b, r, k = p("brass"), p("curtain"), p("black")
	b:box(v3(6.4, 0.3, 3.8), 0.12, cf(0, 0.95, 0))
	r:box(v3(6.1, 0.12, 3.5), 0.05, cf(0, 1.14, 0))
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			k:lathe(
				{ v2(0.36, -0.12), v2(0.42, 0), v2(0.36, 0.12) },
				16,
				cf(x * 2.6, 0.42, z * 1.4) * ang(0, 0, pi / 2)
			)
			b:tube({ v3(x * 2.6, 0.45, z * 1.4), v3(x * 2.6, 0.9, z * 1.4) }, 0.12, 8)
		end
	end
	for x = -1, 1, 2 do
		b:tube(
			Mesh.curve({
				v3(x * 2.95, 1, -1.6),
				v3(x * 2.95, 4, -1.6),
				v3(x * 2.95, 6.6, -1.35),
				v3(x * 1.4, 8.2, -0.5),
				v3(0, 8.7, 0),
			}, 6),
			0.13,
			10
		)
		b:tube(
			Mesh.curve({
				v3(x * 2.95, 1, 1.6),
				v3(x * 2.95, 4, 1.6),
				v3(x * 2.95, 6.6, 1.35),
				v3(x * 1.4, 8.2, 0.5),
				v3(0, 8.7, 0),
			}, 6),
			0.13,
			10
		)
		b:tube({ v3(x * 2.95, 2.6, -1.6), v3(x * 2.95, 2.6, 1.6) }, 0.09, 8)
	end
	b:lathe({ v2(0.2, 8.5), v2(0.42, 8.75), v2(0.2, 9), v2(0.34, 9.2), v2(0, 9.5) }, 16)
end
draw.cases = function(p: Pen)
	local a, c, b = p("case"), p("case2"), p("brass")
	local function case(b1: Mesh.Builder, size: Vector3, at: CFrame)
		b1:box(size, 0.16, at)
		for x = -1, 1, 2 do
			b:box(v3(0.18, size.Y + 0.05, size.Z + 0.05), 0.02, at * cf(x * size.X * 0.3, 0, 0))
		end
		b:tube(
			Mesh.curve({ v3(-0.45, 0, 0), v3(-0.35, 0, -0.22), v3(0.35, 0, -0.22), v3(0.45, 0, 0) }, 4),
			0.06,
			8,
			nil
		)
	end
	case(a, v3(4.4, 1.3, 2.8), cf(-0.4, 0.65, 0))
	case(c, v3(3.6, 1.1, 2.4), cf(0.1, 1.87, 0) * ang(0, 0.12, 0))
	case(a, v3(2.4, 0.9, 1.9), cf(-0.3, 2.9, 0) * ang(0, -0.2, 0))
end
draw.plinth = function(p: Pen)
	local m, b = p("marble"), p("brass")
	m:box(v3(2.6, 0.5, 2.6), 0.1, cf(0, 0.25, 0))
	m:box(v3(1.9, 3, 1.9), 0.1, cf(0, 1.95, 0))
	m:box(v3(2.5, 0.35, 2.5), 0.1, cf(0, 3.6, 0))
	b:box(v3(2.1, 0.16, 2.1), 0.05, cf(0, 0.62, 0))
	b:box(v3(2.1, 0.16, 2.1), 0.05, cf(0, 3.34, 0))
end
draw.vase = function(p: Pen)
	p("china"):lathe({
		v2(0.42, 0),
		v2(0.5, 0.1),
		v2(0.4, 0.22),
		v2(0.86, 0.95),
		v2(0.94, 1.4),
		v2(0.6, 1.95),
		v2(0.34, 2.2),
		v2(0.36, 2.45),
		v2(0.56, 2.62),
		v2(0.46, 2.6),
		v2(0.26, 2.3),
		v2(0, 2.2),
	}, 28)
	p("blue"):lathe({ v2(0.9, 1.02), v2(0.965, 1.2), v2(0.955, 1.42), v2(0.86, 1.62) }, 28)
	p("blue"):lathe({ v2(0.42, 0.3), v2(0.52, 0.42), v2(0.5, 0.44) }, 28)
	p("brass"):lathe({ v2(0.52, 2.58), v2(0.61, 2.6), v2(0.59, 2.7), v2(0.5, 2.68) }, 28)
	p("brass"):lathe({ v2(0.44, 0), v2(0.56, 0.03), v2(0.54, 0.13), v2(0.44, 0.14) }, 28)
end
-- pieces of the vase: one wedge of its wall
draw.shard = function(p: Pen)
	local w = p("china")
	local out, inn: { Vector3 } = {}, {}
	for i = 0, 5 do
		local a = -0.5 + i / 5
		local r = 0.9 + 0.12 * sin(i * 2.1)
		table.insert(out, v3(sin(a) * 0.9, (i % 2) * 0.35 + 0.3, -cos(a) * 0.9 + 0.9) * r)
	end
	for i = 5, 0, -1 do
		local a = -0.5 + i / 5
		table.insert(inn, v3(sin(a) * 0.9, -0.35 - ((i + 1) % 2) * 0.22, -cos(a) * 0.9 + 0.9))
	end
	local ring = {}
	for _, q in out do
		table.insert(ring, q)
	end
	for _, q in inn do
		table.insert(ring, q)
	end
	local back = {}
	for i, q in ring do
		back[i] = q + v3(0, 0, 0.1)
	end
	w:loft({ back, ring })
	p("blue"):box(v3(0.5, 0.16, 0.03), 0.01, cf(0, 0, -0.015))
end
draw.candle = function(p: Pen)
	local s, w, f = p("silver"), p("marble"), p("bulb")
	s:lathe({
		v2(0.62, 0),
		v2(0.62, 0.1),
		v2(0.26, 0.26),
		v2(0.13, 0.5),
		v2(0.24, 0.8),
		v2(0.1, 1.1),
		v2(0.1, 1.7),
		v2(0.22, 1.85),
	}, 20)
	for i = -1, 1 do
		local x = i * 0.85
		if i ~= 0 then
			s:tube(Mesh.curve({ v3(0, 1.4, 0), v3(x * 0.5, 1.2, 0), v3(x, 1.45, 0), v3(x, 1.8, 0) }, 5), 0.07, 8)
		end
		s:lathe({ v2(0.1, 1.78), v2(0.27, 1.9), v2(0.24, 1.98), v2(0.12, 1.96) }, 16, cf(x, 0, 0))
		w:lathe({ v2(0.1, 1.9), v2(0.1, 2.65), v2(0, 2.68) }, 12, cf(x, 0, 0))
		f:blob(v3(0.13, 0.32, 0.13), 2, cf(x, 2.86, 0))
	end
end
draw.box = function(p: Pen)
	local w, b, r, g = p("curtain"), p("brass"), p("red"), p("bulb")
	w:box(v3(2, 0.95, 1.4), 0.1, cf(0, 0.5, 0))
	b:box(v3(2.08, 0.14, 1.48), 0.04, cf(0, 0.1, 0))
	b:box(v3(2.08, 0.14, 1.48), 0.04, cf(0, 0.95, 0))
	w:box(v3(2, 0.5, 1.4), 0.12, cf(0, 1.25, 0.72) * ang(rad(62), 0, 0) * cf(0, 0, -0.3))
	for i = 0, 11 do
		local a = i * 2.4
		ball(
			if i % 3 == 0 then r else b,
			0.17,
			v3(sin(a) * 0.7 * (0.3 + i / 14), 1.05 + (i % 3) * 0.06, cos(a) * 0.42),
			1
		)
	end
	ball(g, 0.09, v3(0.5, 1.3, -0.2), 1)
end
draw.mantel = function(p: Pen)
	local b, g, k, m = p("brass"), p("bulb"), p("black"), p("stone")
	m:box(v3(2.2, 0.4, 1.2), 0.08, cf(0, 0.2, 0))
	b:box(v3(1.6, 1.8, 0.9), 0.2, cf(0, 1.3, 0))
	b:lathe({ v2(0.8, 0), v2(0.7, 0.3), v2(0.4, 0.55), v2(0.1, 0.65), v2(0.14, 0.85), v2(0, 0.95) }, 20, cf(0, 2.15, 0))
	g:lathe({ v2(0.58, 0), v2(0.58, 0.06), v2(0, 0.06) }, 24, cf(0, 1.4, -0.44) * ang(-pi / 2, 0, 0))
	k:box(v3(0.07, 0.42, 0.04), 0.01, cf(0, 1.4, -0.52) * ang(0, 0, 0.4) * cf(0, 0.18, 0))
	k:box(v3(0.09, 0.3, 0.04), 0.01, cf(0, 1.4, -0.52) * ang(0, 0, -1.2) * cf(0, 0.12, 0))
	for x = -1, 1, 2 do
		ball(b, 0.17, v3(x * 0.7, 0.45, -0.4))
	end
end
draw.crown = function(p: Pen)
	local b, r = p("brass"), p("red")
	b:lathe({ v2(0.72, 0), v2(0.8, 0.05), v2(0.8, 0.35), v2(0.72, 0.4), v2(0.68, 0.36), v2(0.68, 0.02) }, 28)
	for i = 0, 7 do
		local a = i / 8 * 2 * pi
		local d = v3(cos(a), 0, sin(a))
		b:tube({ d * 0.74 + v3(0, 0.3, 0), d * 0.86 + v3(0, 1, 0) }, function(t: number)
			return 0.17 - 0.12 * t
		end, 6)
		ball(if i % 2 == 0 then r else b, 0.13, d * 0.88 + v3(0, 1.05, 0), 1)
		ball(r, 0.07, d * 0.8 + v3(0, 0.2, 0), 1)
	end
end
draw.palm = function(p: Pen)
	local b, l, w = p("brass"), p("leaf"), p("dark")
	b:lathe({ v2(1, 0), v2(1.2, 0.2), v2(1.45, 1.6), v2(1.6, 1.9), v2(1.45, 1.95), v2(1.2, 1.7), v2(0, 1.6) }, 24)
	w:tube(Mesh.curve({ v3(0, 1.5, 0), v3(0.2, 3.5, 0.1), v3(-0.1, 5.5, 0) }, 5), function(t: number)
		return 0.34 - 0.12 * t
	end, 10)
	for i = 0, 12 do
		local a = i * 2.399
		local d = v3(cos(a), 0, sin(a))
		local up = 0.6 + (i % 4) * 0.55
		local len = 3 + (i % 3) * 0.6
		local path = Mesh.curve({
			v3(0, 5.3, 0),
			d * len * 0.4 + v3(0, 5.6 + up, 0),
			d * len * 0.8 + v3(0, 5.3 + up, 0),
			d * len + v3(0, 4.2 + up * 0.7, 0),
		}, 5)
		l:tube(path, 0.06, 5)
		for s = 2, #path do
			local at, dir = path[s], (path[s] - path[s - 1]).Unit
			local side = dir:Cross(Vector3.yAxis).Unit
			local reach = 0.95 * sin(s / (#path + 1) * pi) + 0.2
			for k = -1, 1, 2 do
				local tip = at + side * k * reach + dir * 0.5 - v3(0, 0.35, 0)
				local a1, b1, c1 = l:vert(at - dir * 0.16), l:vert(tip), l:vert(at + dir * 0.16)
				l:tri(a1, b1, c1)
				l:tri(a1, c1, b1)
			end
		end
	end
end
draw.chandelier = function(p: Pen)
	local b, g, c = p("brass"), p("bulb"), p("glass")
	b:tube({ v3(0, 0, 0), v3(0, -6, 0) }, 0.1, 8)
	b:lathe({
		v2(0.1, -5.6),
		v2(0.7, -6),
		v2(0.3, -6.6),
		v2(1, -7.2),
		v2(0.5, -8.2),
		v2(0.9, -8.8),
		v2(0.2, -9.6),
		v2(0, -9.9),
	}, 20)
	for tier = 0, 1 do
		local n, R, y = if tier == 0 then 12 else 8, if tier == 0 then 5.2 else 3, if tier == 0 then -8 else -6.3
		for i = 0, n - 1 do
			local a = i / n * 2 * pi + tier * 0.4
			local d = v3(cos(a), 0, sin(a))
			b:tube(
				Mesh.curve({
					v3(0, y - 0.4, 0) + d * 0.5,
					d * R * 0.45 + v3(0, y - 1.3, 0),
					d * R * 0.9 + v3(0, y - 0.9, 0),
					d * R + v3(0, y, 0),
				}, 5),
				0.1,
				7
			)
			b:lathe({ v2(0.1, 0), v2(0.4, 0.15), v2(0.36, 0.24), v2(0.1, 0.2) }, 12, cf(d * R + v3(0, y, 0)))
			g:blob(v3(0.42, 0.95, 0.42), 2, cf(d * R + v3(0, y + 0.72, 0)))
			for k = 1, 3 do
				c:blob(v3(0.26, 0.55, 0.26), 1, cf(d * (R - 0.2) + v3(0, y - 0.35 - k * 0.5, 0)))
			end
			-- strings of glass between the arms
			local a2 = (i + 1) / n * 2 * pi + tier * 0.4
			local d2 = v3(cos(a2), 0, sin(a2))
			for k = 1, 4 do
				local f = k / 5
				local q = d:Lerp(d2, f) * (R - 0.1) + v3(0, y - 0.1 - 0.9 * 4 * f * (1 - f), 0)
				c:blob(v3(0.2, 0.26, 0.2), 1, cf(q))
			end
		end
		b:tube(
			(function()
				local ring = {}
				for i = 0, 40 do
					local a = i / 40 * 2 * pi
					table.insert(ring, v3(cos(a) * R * 0.62, y - 1.1, sin(a) * R * 0.62))
				end
				return ring
			end)(),
			0.12,
			8
		)
	end
end
draw.sconce = function(p: Pen) -- on a wall, faces -z
	local b, s = p("brass"), p("shade")
	b:lathe({ v2(0.5, 0), v2(0.5, 0.1), v2(0.28, 0.22), v2(0, 0.26) }, 20, ang(-pi / 2, 0, 0) * CFrame.identity)
	b:tube(Mesh.curve({ v3(0, 0, -0.1), v3(0, -0.6, -0.6), v3(0, -0.3, -1), v3(0, 0.2, -1) }, 5), 0.09, 8)
	b:lathe({ v2(0.12, 0.1), v2(0.5, 0.3), v2(0.44, 0.42), v2(0.1, 0.36) }, 16, cf(0, 0, -1))
	s:lathe(
		{ v2(0.34, 0.4), v2(0.5, 0.9), v2(0.44, 1.5), v2(0.66, 1.95), v2(0.6, 1.95), v2(0.36, 1.5), v2(0.3, 0.6) },
		18,
		cf(0, 0, -1)
	)
end
draw.console = function(p: Pen) -- a narrow table against a wall
	local w, m, b = p("wood"), p("marble"), p("brass")
	m:box(v3(6, 0.3, 2.2), 0.08, cf(0, 3.05, 0))
	w:box(v3(5.7, 0.7, 2), 0.08, cf(0, 2.55, 0))
	b:box(v3(5.75, 0.1, 2.05), 0.03, cf(0, 2.24, 0))
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			w:lathe(
				{ v2(0.16, 0), v2(0.2, 0.2), v2(0.14, 0.5), v2(0.26, 1.9), v2(0.26, 2.3) },
				12,
				cf(x * 2.55, 0, z * 0.75)
			)
		end
		b:lathe(
			{ v2(0.2, -0.04), v2(0.24, 0), v2(0.1, 0.12), v2(0, 0.14) },
			12,
			cf(x * 1.2, 2.55, -1) * ang(-pi / 2, 0, 0)
		)
	end
end
-- the bell: a hooked pin, a ribbon and a bell as big as a head
draw.pin = function(p: Pen)
	local b, r = p("brass"), p("red")
	b:tube(
		Mesh.curve(
			{ v3(0, -1.6, 0), v3(0, 1.2, 0), v3(0, 2.7, 0), v3(0.45, 3.5, 0), v3(1.15, 3.55, 0), v3(1.45, 3.1, 0) },
			6
		),
		function(t: number)
			return if t < 0.2 then 0.05 + t * 0.5 else 0.15
		end,
		10
	)
	b:lathe({ v2(0.15, 0), v2(0.5, 0.06), v2(0.5, 0.16), v2(0.15, 0.22) }, 18)
	r:lathe({ v2(0.16, 2.3), v2(0.26, 2.36), v2(0.26, 2.56), v2(0.16, 2.62) }, 12)
	for k = -1, 1, 2 do
		r:sheet(0.42, 1.5, 2, 8, function(_: number, z: number): (number, Color3?)
			return sin(z * 3 + k) * 0.16, nil
		end, cf(-0.4 - 0.1 * k, 2.02 + 0.1 * k, k * 0.14) * ang(rad(62 + k * 8), rad(-78), 0), true)
	end
end
draw.bell = function(p: Pen) -- hangs from its top
	local b, k = p("brass"), p("black")
	b:lathe({
		v2(1.18, -1.86),
		v2(1.24, -1.78),
		v2(1.0, -1.45),
		v2(0.8, -0.95),
		v2(0.72, -0.5),
		v2(0.5, -0.2),
		v2(0.16, -0.12),
		v2(0.14, 0.08),
		v2(0, 0.12),
	}, 32)
	b:lathe({ v2(0.98, -1.3), v2(1.02, -1.26), v2(0.96, -1.2), v2(0.9, -1.2) }, 32)
	k:lathe({ v2(0, -1.7), v2(1.12, -1.82), v2(1.18, -1.86) }, 32)
	ball(b, 0.3, v3(0, -1.95, 0))
end

local function hook(b: Mesh.Builder, points: { Vector3 }, r: number)
	b:tube(points, r, 7)
end
-- folding gate, w wide and h high in the XY plane; more folds = more pushed together
function Props.gate(p: Pen, w: number, h: number, folds: number)
	local b = p("brass")
	for i = 0, folds do
		hook(b, { v3(i / folds * w, 0, 0), v3(i / folds * w, h, 0) }, 0.075)
	end
	local rows = 5
	for i = 0, folds - 1 do
		local x0, x1 = i / folds * w, (i + 1) / folds * w
		for r = 0, rows - 1 do
			local y0, y1 = r / rows * h, (r + 1) / rows * h
			hook(b, { v3(x0, y0, 0.06), v3(x1, y1, 0.06) }, 0.045)
			hook(b, { v3(x1, y0, -0.06), v3(x0, y1, -0.06) }, 0.045)
		end
	end
	b:box(v3(w + 0.2, 0.22, 0.3), 0.05, cf(w / 2, h, 0))
	b:box(v3(w + 0.2, 0.16, 0.3), 0.05, cf(w / 2, 0.06, 0))
end

export type Set = typeof(setmetatable({} :: { look: Looks.Look, made: { [string]: Model } }, Props))

function Props.new(look: Looks.Look): Set
	return setmetatable({ look = look, made = {} }, Props)
end

-- Runs a drawing and turns it into a model whose pivot is the drawing's own origin.
function Props.sculpt(self: Set, name: string, fn: (Pen) -> ()): Model
	local pens: { [string]: Mesh.Builder } = {}
	fn(function(kind: string): Mesh.Builder
		local b = pens[kind]
		if not b then
			b = Mesh.new()
			pens[kind] = b
		end
		return b
	end)
	local model = Instance.new("Model")
	model.Name = name
	for kind, b in pens do
		local k = self.look.kinds[kind]
		assert(k, "no such kind: " .. kind)
		local part = b:build({
			name = kind,
			smooth = k.smooth or 38,
			uv = k.uv or 4,
			material = k.material,
			color = k.tint,
			reflectance = k.shine,
			skin = if k.skin then Weave.get(k.skin) else nil,
		})
		if part then
			local skin = part:FindFirstChildOfClass("SurfaceAppearance")
			if skin then
				skin.Color = k.tint
			end
			if k.clear then
				part.Transparency = k.clear
			end
			part.CastShadow = not (k.material == Enum.Material.Neon or k.material == Enum.Material.Glass)
			part.CFrame = cf(part:GetAttribute("Offset") :: Vector3)
			part.Parent = model
		end
	end
	model.WorldPivot = CFrame.identity
	return model
end

function Props.load(self: Set, names: { string })
	local left = 0
	for _, name in names do
		if not self.made[name] then
			left += 1
			task.spawn(function()
				local ok, m = pcall(function()
					return self:sculpt(name, draw[name])
				end)
				if ok then
					self.made[name] = m
				else
					warn("[Props] " .. name .. ": " .. tostring(m))
				end
				left -= 1
			end)
		end
	end
	while left > 0 do
		task.wait()
	end
end

function Props.put(self: Set, name: string, at: CFrame, parent: Instance, scale: number?): Model
	if not self.made[name] then
		self:load({ name })
	end
	local m = self.made[name]:Clone()
	if scale then
		m:ScaleTo(scale)
	end
	m:PivotTo(at)
	m.Parent = parent
	return m
end

return Props
