--!strict
--[[ Everything in the rooms that nobody can use: furniture from House.furniture, and what hangs on walls and ceilings.
Drawn in house studs, one drawing for each room.   Decor.room(id, pens, clip?)   Decor.stairs(id, pens) ]]
local House = require(game:GetService("ReplicatedStorage").Shared.Sim.House)
local Make = require(script.Parent.Make)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Models = require(script.Parent.Models)
local Shape = require(script.Parent.Shape)

local Decor = {}

local V, V2, C, A = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local hex, dim = Make.hex, Models.dim
local plank, turn, ball, pipe = Shape.plank, Shape.turn, Shape.ball, Shape.pipe
local WALNUT, DARK, OAK = hex("7E4828"), hex("4E2C1C"), hex("9A6236")
local BRASS, COPPER, IRON = hex("E0A04A"), hex("CC7440"), hex("3B363D")
local CREAM, RED, TEAL, GREEN, GOLD, PLUM, BLUE, INK =
	hex("F1E2C0"),
	hex("B03A32"),
	hex("2F6E67"),
	hex("4C7A5A"),
	hex("E3AC4E"),
	hex("6E3048"),
	hex("3F6596"),
	hex("2A2028")

type Draw = (Shape.Pens, CFrame, House.Furniture) -> ()

-- draws in a space of its own and copies the result to `at`
local function sub(p: Shape.Pens, at: CFrame, draw: (Shape.Pens) -> ())
	local own = Shape.pens()
	draw(own)
	for kind, b in Shape.drawn(own) do
		p(kind):add(b, at)
	end
end

-- ---------------------------------------------------------------- small things
local function jar(p: Shape.Pens, at: Vector3, r: number, h: number, color: Color3)
	turn(
		p("china"),
		{ 0, 0, r, 0, r * 1.05, h * 0.1, r * 1.05, h * 0.75, r * 0.72, h * 0.92, r * 0.75, h, 0, h },
		14,
		C(at),
		color
	)
	turn(p("cloth"), { r * 0.95, h * 0.88, r * 0.78, h * 1.04, 0, h * 1.07 }, 14, C(at), RED)
end
local function bottle(p: Shape.Pens, at: Vector3, h: number, color: Color3)
	turn(
		p("china"),
		{ 0, 0, h * 0.2, 0, h * 0.21, h * 0.5, h * 0.08, h * 0.68, h * 0.075, h * 0.95, h * 0.1, h, 0, h },
		12,
		C(at),
		color
	)
end
local function pan(p: Shape.Pens, at: Vector3, r: number, turned: number)
	local cf = C(at) * A(0, turned, 0)
	turn(
		p("metal"),
		{ 0, 0, r * 0.9, 0, r, r * 0.16, r * 1.02, r * 0.55, r * 0.95, r * 0.55, r * 0.9, r * 0.18, 0, r * 0.1 },
		22,
		cf * C(0, -r * 1.9, 0) * A(-pi / 2, 0, 0),
		COPPER
	)
	pipe(
		p("metal"),
		{ (cf * C(0, -r, -0.1)).Position, (cf * C(0, -r * 0.4, -0.05)).Position, (cf * C(0, 0, 0)).Position },
		0.07,
		7,
		IRON,
		3
	)
end
local function bookRow(p: Shape.Pens, at: CFrame, w: number, seed: number)
	local rng = Random.new(seed)
	local cols =
		{ hex("8E2F2B"), hex("2F5F7A"), hex("3E6B4A"), hex("C89B4A"), hex("5E2F4A"), hex("A65A2C"), hex("D9C9A0") }
	local x = -w / 2
	while x < w / 2 - 0.3 do
		local wide, h = rng:NextNumber(0.24, 0.5), rng:NextNumber(1.05, 1.6)
		p("velvet"):box(
			V(wide - 0.03, h, 1.05),
			0.06,
			at * C(x + wide / 2, h / 2, 0) * A(0, 0, if rng:NextNumber() < 0.15 then 0.12 else 0),
			cols[rng:NextInteger(1, #cols)]
		)
		x += wide
	end
end
local function pot(p: Shape.Pens, at: CFrame, size: number)
	turn(
		p("china"),
		{ 0, 0, 0.6, 0, 0.72, 0.5, 0.9, 1.1, 0.98, 1.15, 0.96, 1.35, 0.8, 1.3, 0, 1.2 },
		20,
		at * C(0, 0, 0),
		hex("B0603A")
	)
	for i = 0, 10 do -- broad leaves that hang over
		local a = i * 2.4
		local tall = (2.2 + (i % 4) * 0.55) * size
		local out = V(cos(a), 0, sin(a))
		local path = Mesh.curve({
			V(0, 1.2, 0),
			out * 0.35 + V(0, 1.2 + tall * 0.6, 0),
			out * 1.1 * size + V(0, 1.2 + tall, 0),
			out * 1.9 * size + V(0, 1.2 + tall * 0.72, 0),
		}, 5)
		local side = V(-sin(a), 0, cos(a))
		local b = p("fluff")
		local base = #b.p
		for k, q in path do
			local t = (k - 1) / (#path - 1)
			local wide = 0.42 * size * sin(math.min(t * 1.15 + 0.06, 1) * pi) ^ 0.8
			local tone = hex("3F7A4C"):Lerp(hex("8AAE5A"), t * 0.7)
			b:vert(at * (q - side * wide + V(0, 0.06, 0)), tone)
			b:vert(at * (q - V(0, 0.05, 0)), dim(tone, 0.75))
			b:vert(at * (q + side * wide + V(0, 0.06, 0)), tone)
		end
		for k = 0, #path - 2 do
			local o = base + k * 3
			b:quad(o + 1, o + 2, o + 5, o + 4)
			b:quad(o + 2, o + 3, o + 6, o + 5)
		end
	end
end
local function pumpkin(p: Shape.Pens, at: Vector3, r: number, color: Color3)
	p("plain"):blob(V(r * 2, r * 1.5, r * 2), 3, C(at + V(0, r * 0.7, 0)), color, function(d: Vector3): number
		return 1
			- 0.13 * math.abs(cos(math.atan2(d.Z, d.X) * 4)) * (1 - d.Y * d.Y)
			- 0.22 * math.max(0, math.abs(d.Y) - 0.75)
	end)
	pipe(
		p("plain"),
		{ at + V(0, r * 1.3, 0), at + V(r * 0.08, r * 1.6, 0), at + V(r * 0.3, r * 1.75, 0) },
		r * 0.12,
		6,
		GREEN,
		3
	)
end
-- bunting, garlands: small things on a slack string
local function slack(
	from: Vector3,
	to: Vector3,
	sag: number,
	n: number,
	fn: (at: Vector3, i: number) -> ()
): { Vector3 }
	local path = {}
	for i = 0, n do
		local t = i / n
		local q = from:Lerp(to, t) - V(0, sag * 4 * t * (1 - t), 0)
		table.insert(path, q)
		if i > 0 and i < n then
			fn(q, i)
		end
	end
	return path
end
local function star(p: Shape.Pens, at: CFrame, r: number, color: Color3)
	local pts = {}
	for i = 0, 9 do
		local a = i / 10 * 2 * pi + pi / 2
		local q = if i % 2 == 0 then r else r * 0.46
		table.insert(pts, V2(cos(a) * q, sin(a) * q))
	end
	p("china"):extrude(pts, r * 0.3, r * 0.1, at, color)
end

-- ---------------------------------------------------------------- furniture on the floor
local DRAW: { [string]: Draw } = {
	table = function(p, at, f)
		sub(p, at, function(q)
			local w = q("wood")
			for i = -1, 1 do -- three boards worn round
				plank(
					w,
					V(f.w + 0.3 - math.abs(i) * 0.1, 0.32, 1.42),
					0.13,
					C(i * 0.05, f.h - 0.16, i * 1.45),
					dim(OAK, 1.15 + i * 0.05)
				)
			end
			plank(w, V(f.w - 0.9, 0.55, 0.2), 0.08, C(0, f.h - 0.6, -f.d / 2 + 0.45), WALNUT)
			plank(w, V(f.w - 0.9, 0.55, 0.2), 0.08, C(0, f.h - 0.6, f.d / 2 - 0.45), WALNUT)
			for _, x in { -1, 1 } do
				for _, z in { -1, 1 } do
					Models.leg(w, V(x * (f.w / 2 - 0.5), 0, z * (f.d / 2 - 0.5)), f.h - 0.3, WALNUT, 1.7)
				end
			end
			-- a runner of cloth, a board with bread, apples, a jug, plates, crumbs
			local c = q("drape")
			local base = #c.p
			for i = 0, 16 do
				local z = (i / 16 - 0.5) * (f.d + 2.4)
				local over = math.max(0, math.abs(z) - f.d / 2)
				for j = 0, 6 do
					local x = 2.35 + (j / 6 - 0.5) * 1.7
					local tone = if j == 0 or j == 6 then RED else CREAM
					c:vert(
						V(
							x,
							f.h + 0.03 - over * 0.95 + (if over > 0 then 0 else 0),
							math.clamp(z, -f.d / 2 - 0.06, f.d / 2 + 0.06) + (if over > 0 then 0.05 * sin(j * 2) else 0)
						),
						tone
					)
				end
			end
			for i = 0, 15 do
				for j = 0, 5 do
					local o = base + i * 7 + j + 1
					c:quad(o, o + 7, o + 8, o + 1)
				end
			end
			plank(w, V(2.4, 0.16, 1.3), 0.07, C(-2, f.h + 0.08, -0.7) * A(0, 0.25, 0), hex("C08A52"))
			q("plain"):blob(
				V(1.5, 0.85, 0.9),
				3,
				C(-2.1, f.h + 0.5, -0.7) * A(0, 0.4, 0),
				hex("B8702E"),
				function(d: Vector3): number
					return 1 - 0.1 * math.max(0, sin(d.X * 9)) * math.max(d.Y, 0)
				end
			)
			q("plain"):blob(V(0.24, 0.72, 0.8), 2, C(-0.98, f.h + 0.4, -0.45) * A(0, 0.4, -0.5), hex("E8C48A"))
			for i = 0, 6 do
				ball(q("plain"), 0.04, V(-1.2 + sin(i * 9) * 0.6, f.h + 0.04, -1.3 + cos(i * 5) * 0.3), hex("D9A25C"))
			end
			turn(
				q("china"),
				{ 0, 0, 0.5, 0, 0.9, 0.35, 1, 0.42, 0.88, 0.42, 0.5, 0.12, 0, 0.1 },
				24,
				C(2.4, f.h, 0.5),
				BLUE
			)
			for i = 0, 4 do
				ball(
					q("china"),
					0.27,
					V(
						2.4 + cos(i * 1.4) * 0.42 * (if i == 4 then 0 else 1),
						f.h + 0.42 + (if i == 4 then 0.35 else 0),
						0.5 + sin(i * 1.4) * 0.42 * (if i == 4 then 0 else 1)
					),
					if i % 2 == 0 then hex("C2382E") else hex("D9A23A"),
					2
				)
			end
			turn(
				q("china"),
				{ 0, 0, 0.42, 0, 0.55, 0.5, 0.36, 1, 0.34, 1.25, 0.44, 1.4, 0.36, 1.38, 0, 1.1 },
				20,
				C(-3.1, f.h, 1.1),
				CREAM
			)
			turn(q("china"), { 0.545, 0.42, 0.57, 0.5, 0.53, 0.6 }, 20, C(-3.1, f.h, 1.1), BLUE)
			pipe(
				q("china"),
				{ V(-3.5, f.h + 1.15, 1.1), V(-3.95, f.h + 1, 1.1), V(-3.6, f.h + 0.45, 1.1) },
				0.07,
				7,
				CREAM,
				4
			)
			for _, s in { -1, 1 } do
				turn(
					q("china"),
					{ 0, 0, 0.4, 0, 0.62, 0.12, 0.58, 0.14, 0.38, 0.05, 0, 0.05 },
					24,
					C(0.55, f.h, s * 1.35),
					CREAM
				)
				turn(q("china"), { 0.46, 0.085, 0.52, 0.11, 0.5, 0.125 }, 24, C(0.55, f.h, s * 1.35), BLUE)
			end
		end)
	end,
	sofa = function(p, at)
		sub(p, at, function(q)
			local v, w, m = q("velvet"), q("wood"), q("metal")
			local cloth = hex("B97A2C")
			local W, D = 7, 3
			for _, x in { -1, 1 } do
				for _, z in { -1, 1 } do
					turn(
						w,
						{ 0.14, 0, 0.22, 0.16, 0.14, 0.3, 0.28, 0.5, 0.28, 0.6 },
						12,
						C(x * (W / 2 - 0.4), 0, z * (D / 2 - 0.35)),
						DARK
					)
				end
			end
			plank(w, V(W - 0.2, 0.34, D - 0.2), 0.12, C(0, 0.72, 0), WALNUT)
			v:box(V(W - 0.4, 0.7, D - 0.4), 0.24, C(0, 1.15, 0), dim(cloth, 0.85))
			for i = -1, 0 do
				Shape.cushion(v, V((W - 1.4) / 2, 0.75, D - 0.9), C((i + 0.5) * (W - 1.4) / 2, 1.7, -0.25), cloth)
			end
			local back = {}
			for i = 0, 20 do
				local t = i / 20
				table.insert(
					back,
					V2((0.5 - t) * (W - 0.7), 1.4 + sin(t * pi) ^ 0.8 * 0.9 + 0.35 * sin(t * pi * 2) ^ 2)
				)
			end
			table.insert(back, V2(-(W - 0.7) / 2, -1))
			table.insert(back, V2((W - 0.7) / 2, -1))
			v:extrude(back, 0.7, 0.24, C(0, 2.1, D / 2 - 0.42) * A(0.1, 0, 0), dim(cloth, 1.1))
			for i = -3, 3 do -- buttons
				ball(m, 0.07, V(i * 0.8, 3 + (i % 2) * 0.4, D / 2 - 0.86), BRASS)
			end
			for _, s in { -1, 1 } do
				v:box(V(0.7, 1.6, D - 0.4), 0.26, C(s * (W / 2 - 0.4), 1.7, 0), cloth)
				pipe(v, {
					V(s * (W / 2 - 0.4), 3.2, D / 2 - 0.4),
					V(s * (W / 2 - 0.36), 2.7, 0.3),
					V(s * (W / 2 - 0.36), 2.62, -D / 2 + 0.2),
				}, 0.44, 14, dim(cloth, 1.12), 5)
				turn(
					m,
					{ 0.34, -0.1, 0.3, -0.02, 0.12, 0.02, 0, 0.03 },
					16,
					C(s * (W / 2 - 0.36), 2.62, -D / 2 + 0.12) * A(-pi / 2, 0, 0),
					BRASS
				)
			end
			Shape.cushion(v, V(1.5, 1.4, 0.6), C(-2.2, 2.7, 0.35) * A(0.3, 0, 0.3), PLUM)
			Shape.cushion(v, V(1.4, 1.3, 0.6), C(2.2, 2.6, 0.3) * A(0.3, 0, -0.2), TEAL)
			-- knitting left behind
			ball(q("cloth"), 0.42, V(0.5, 2.35, -0.6), RED, 2)
			pipe(
				q("cloth"),
				{ V(0.5, 2.3, -0.9), V(0.7, 1.9, -1.4), V(0.4, 0.9, -1.75), V(0.9, 0.06, -2.1), V(1.8, 0.06, -2) },
				0.04,
				5,
				RED,
				5
			)
			pipe(m, { V(0.1, 2.3, -0.7), V(0.95, 2.75, -0.4) }, 0.035, 5, CREAM)
		end)
	end,
	night = function(p, at, f)
		sub(p, at, function(q)
			local w = q("wood")
			for _, x in { -0.95, 0.95 } do
				for _, z in { -0.85, 0.85 } do
					Models.leg(w, V(x, 0, z), 1.2, WALNUT, 1.2)
				end
			end
			w:box(V(2.4, 1.3, 2.1), 0.14, C(0, 1.75, 0), hex("7A3B2A"))
			plank(w, V(2.7, 0.24, 2.4), 0.1, C(0, f.h - 0.12, 0), OAK)
			plank(w, V(1.8, 0.75, 0.14), 0.07, C(0, 1.8, -1.06), hex("94503A"))
			Models.knob(q("metal"), V(0, 1.8, -1.13), 0.13)
			q("velvet"):box(V(0.95, 0.24, 0.7), 0.05, C(-0.7, f.h + 0.12, 0.4) * A(0, 0.4, 0), BLUE)
			q("metal"):add(
				(function()
					local g = Mesh.new() -- a pair of glasses on the book
					for _, s in { -1, 1 } do
						local ring = {}
						for i = 0, 14 do
							table.insert(
								ring,
								V(s * 0.17 + cos(i / 14 * 2 * pi) * 0.13, 0, sin(i / 14 * 2 * pi) * 0.13)
							)
						end
						g:tube(ring, 0.018, 5, BRASS)
					end
					return g
				end)(),
				C(-0.7, f.h + 0.27, 0.4) * A(0, 0.2, 0)
			)
		end)
	end,
	crate = function(p, at, f)
		sub(p, at, function(q)
			local w = q("wood")
			local wide, deep = f.w, f.d
			if math.abs(sin(f.yaw)) > 0.5 then
				wide, deep = f.d, f.w
			end
			local n = math.floor(f.h / 0.7)
			for _, s in { -1, 1 } do
				for i = 0, n - 1 do
					local y = (i + 0.5) * f.h / n
					plank(
						w,
						V(wide, f.h / n - 0.07, 0.18),
						0.05,
						C(0, y, s * (deep / 2 - 0.1)) * A(0, 0, sin(i * 7 + s) * 0.012),
						dim(OAK, 0.9 + (i % 3) * 0.08)
					)
					plank(
						w,
						V(0.18, f.h / n - 0.07, deep),
						0.05,
						C(s * (wide / 2 - 0.1), y, 0),
						dim(OAK, 0.85 + (i % 2) * 0.1)
					)
				end
				for _, x in { -1, 1 } do
					plank(w, V(0.4, f.h, 0.16), 0.05, C(x * (wide / 2 - 0.24), f.h / 2, s * (deep / 2 + 0.04)), DARK)
				end
			end
			plank(w, V(wide + 0.16, 0.2, deep / 2 - 0.03), 0.06, C(0, f.h - 0.06, -deep / 4), OAK)
			plank(
				w,
				V(wide + 0.16, 0.2, deep / 2 - 0.03),
				0.06,
				C(0, f.h - 0.06, deep / 4) * A(0, 0.01, 0),
				dim(OAK, 1.1)
			)
		end)
	end,
	-- a stone sink with a pump, under the window
	counter = function(p, at, f)
		sub(p, at, function(q)
			local w, s, m = q("wood"), q("plaster"), q("metal")
			local green = hex("3F7568")
			w:box(V(f.w - 0.2, f.h - 0.5, f.d - 0.3), 0.1, C(0, f.h / 2 - 0.1, 0.1), dim(green, 0.8))
			for i = -1, 1 do
				Models.panels(w, 2.4, f.h - 0.9, 0.22, C(i * 2.55, f.h / 2 - 0.05, -f.d / 2 + 0.2), green, { 1 })
				Models.knob(m, V(i * 2.55 + 0.85, f.h / 2 + 0.4, -f.d / 2 + 0.08), 0.12)
			end
			plank(w, V(f.w + 0.3, 0.3, f.d + 0.2), 0.12, C(0, f.h - 0.15, 0), hex("C08A52"))
			s:box(V(2.7, 0.35, 1.6), 0.14, C(-0.2, f.h + 0.1, 0), hex("D8D0C0"))
			s:box(V(2.2, 0.1, 1.15), 0.05, C(-0.2, f.h + 0.26, 0), hex("6E6A64"))
			pipe(
				m,
				{ V(-0.2, f.h, 0.85), V(-0.2, f.h + 1.5, 0.85), V(-0.2, f.h + 1.75, 0.5), V(-0.2, f.h + 1.4, 0.2) },
				0.12,
				9,
				IRON,
				5
			)
			pipe(m, { V(-0.2, f.h + 1.3, 0.85), V(0.5, f.h + 1.6, 0.85), V(0.95, f.h + 1.2, 0.8) }, 0.07, 7, IRON, 4)
			for i = 0, 3 do -- a stack of plates, cups
				turn(
					q("china"),
					{ 0, 0, 0.5, 0, 0.72, 0.1, 0.68, 0.14, 0, 0.08 },
					22,
					C(2.7, f.h + i * 0.1, 0.1) * A(0, i, 0.02 * (i % 2)),
					if i % 2 == 0 then CREAM else BLUE
				)
			end
			bottle(q, V(-3.2, f.h, 0.4), 1.5, hex("3F7A5C"))
			bottle(q, V(-2.75, f.h, 0.55), 1.1, hex("B8702E"))
			q("plain"):blob(V(0.8, 0.8, 0.8), 2, C(-3, f.h + 0.36, -0.5), hex("D8E0C0"), Mesh.rough(0.12, 3, 2)) -- a cabbage
		end)
	end,
	barrel = function(p, at)
		sub(p, at, function(q)
			local w, m = q("wood"), q("metal")
			for i = 0, 13 do
				local a = i / 14 * 2 * pi
				local tone = dim(OAK, 0.85 + (i % 3) * 0.12)
				local out = V(cos(a), 0, sin(a))
				pipe(w, {
					out * 0.82,
					out * 1.02 + V(0, 0.8, 0),
					out * 1.06 + V(0, 1.4, 0),
					out * 1.02 + V(0, 2, 0),
					out * 0.82 + V(0, 2.8, 0),
				}, 0.23, 6, tone, 3)
			end
			for _, y in { 0.35, 0.95, 1.85, 2.45 } do
				local r = 1.02 + 0.24 * sin(y / 2.8 * pi)
				turn(m, { r - 0.03, -0.1, r + 0.05, -0.08, r + 0.05, 0.08, r - 0.03, 0.1 }, 22, C(0, y, 0), IRON)
			end
			for i = 0, 8 do -- full of apples
				ball(
					q("china"),
					0.3,
					V(
						cos(i * 2.4) * 0.55 * (if i > 5 then 0.4 else 1),
						2.7 + (if i > 5 then 0.3 else 0),
						sin(i * 2.4) * 0.55 * (if i > 5 then 0.4 else 1)
					),
					if i % 3 == 0 then hex("D9A23A") else hex("B8332C"),
					2
				)
			end
		end)
	end,
	-- a settle with coats above it
	bench = function(p, at, f)
		sub(p, at, function(q)
			local w = q("wood")
			local L = f.d
			w:box(V(L, 1.4, 1.7), 0.12, C(0, 0.8, 0.1), WALNUT)
			plank(w, V(L + 0.2, 0.24, 1.9), 0.1, C(0, 1.62, 0.05), dim(OAK, 1.05))
			for i = -1, 1 do
				plank(w, V(L / 3 - 0.3, 0.9, 0.14), 0.07, C(i * L / 3, 0.85, -0.78), dim(WALNUT, 1.25))
			end
			for i = -3, 3 do
				turn(w, { 0.07, 1.7, 0.11, 2, 0.06, 2.4, 0.1, 2.9, 0.08, 3.2 }, 8, C(i * 0.68, 0, 0.9), WALNUT)
			end
			plank(w, V(L + 0.1, 0.4, 0.26), 0.12, C(0, 3.3, 0.9), dim(WALNUT, 1.2))
			Shape.cushion(q("velvet"), V(L - 0.4, 0.45, 1.5), C(0, 1.85, 0), hex("9E3A30"))
			-- the board with hooks, coats, a hat, a scarf
			plank(w, V(L + 0.4, 0.6, 0.2), 0.09, C(0, 6.9, 0.95), dim(WALNUT, 1.1))
			local cols = { hex("35674F"), hex("8E5A2C"), hex("5E3048") }
			for i, col in cols do
				local x = (i - 2) * 1.55
				pipe(q("metal"), { V(x, 7, 0.85), V(x, 6.8, 0.5), V(x, 7.05, 0.35) }, 0.06, 7, BRASS, 4)
				if i ~= 3 then
					Shape.curtain(q("drape"), 1.4, 3 + i * 0.3, C(x, 6.85, 0.45), col, 4)
					q("cloth"):blob(V(1.2, 0.7, 0.6), 2, C(x, 6.6, 0.45), col)
				else
					turn(
						q("cloth"),
						{ 1.05, 0, 1.08, 0.08, 0.5, 0.14, 0.48, 0.7, 0.3, 0.85, 0, 0.88 },
						22,
						C(x, 6.45, 0.5) * A(-1.2, 0, 0.1),
						hex("B98A4A")
					)
					turn(q("cloth"), { 0.52, 0.14, 0.52, 0.34 }, 22, C(x, 6.45, 0.5) * A(-1.2, 0, 0.1), RED)
				end
			end
			Shape.curtain(q("drape"), 0.55, 4.2, C(0.75, 6.9, 0.3), RED, 2)
			-- boots under it
			for i = 0, 1 do
				pipe(
					q("velvet"),
					{ V(1.2 + i * 0.5, 0.95, -1), V(1.2 + i * 0.5, 0.3, -1.02), V(1.2 + i * 0.52, 0.2, -1.5) },
					0.2,
					9,
					hex("4A2A1E"),
					4
				)
			end
		end)
	end,
	umbrellas = function(p, at)
		sub(p, at, function(q)
			turn(
				q("metal"),
				{ 0, 0, 0.5, 0, 0.55, 0.1, 0.45, 0.3, 0.5, 1.4, 0.62, 1.7, 0.66, 1.75, 0.58, 1.75, 0.44, 1.4, 0, 0.2 },
				20,
				nil,
				COPPER
			)
			local cols = { RED, TEAL }
			for i, col in cols do
				local lean = A(0.1 * (i - 1.5) * 2, i * 2, 0.14)
				turn(q("cloth"), { 0.02, 0.4, 0.2, 1.5, 0.24, 2.4, 0.06, 2.75 }, 10, lean, col)
				pipe(
					q("wood"),
					{ lean * V(0, 2.6, 0), lean * V(0, 3.3, 0), lean * V(0.12, 3.55, 0), lean * V(0.32, 3.45, 0) },
					0.06,
					7,
					OAK,
					4
				)
			end
		end)
	end,
	armchair = function(p, at)
		sub(p, at, function(q)
			local v, w = q("velvet"), q("wood")
			local cloth = hex("35675F")
			for _, x in { -1.3, 1.3 } do
				for _, z in { -1.3, 1.3 } do
					turn(w, { 0.12, 0, 0.2, 0.18, 0.13, 0.36, 0.24, 0.6, 0.24, 0.7 }, 12, C(x, 0, z), DARK)
				end
			end
			v:box(V(3.2, 0.85, 3.1), 0.28, C(0, 1.1, 0), dim(cloth, 0.85))
			Shape.cushion(v, V(2.3, 0.9, 2.5), C(0, 1.8, -0.25), dim(cloth, 1.1))
			-- a high back with ears
			local back = {}
			for i = 0, 18 do
				local t = i / 18
				table.insert(back, V2((0.5 - t) * 2.9, 2 + sin(t * pi) ^ 0.7 * 0.8))
			end
			table.insert(back, V2(-1.3, -1.2))
			table.insert(back, V2(1.3, -1.2))
			v:extrude(back, 0.7, 0.26, C(0, 2.7, 1.25) * A(0.14, 0, 0), cloth)
			for _, s in { -1, 1 } do
				v:box(V(0.42, 2.2, 1.2), 0.2, C(s * 1.42, 3.9, 0.85) * A(0.14, s * 0.25, 0), cloth)
				v:box(V(0.6, 1.4, 2.6), 0.24, C(s * 1.4, 1.75, 0), cloth)
				pipe(
					v,
					{ V(s * 1.42, 2.9, 1.1), V(s * 1.44, 2.62, 0.2), V(s * 1.42, 2.5, -1.2) },
					0.36,
					12,
					dim(cloth, 1.15),
					5
				)
			end
			for r = 0, 2 do
				for i = -1, 1 do
					ball(q("metal"), 0.06, V(i * 0.75 + (r % 2) * 0.35, 3 + r * 0.6, 0.96 + r * 0.08), BRASS)
				end
			end
			-- crocheted cloth over the back
			Shape.curtain(q("drape"), 1.5, 1.1, C(0, 5.35, 1) * A(0.16, 0, 0), CREAM, 3)
			q("velvet"):box(V(0.9, 0.2, 1.25), 0.05, C(0.2, 2.3, -0.5) * A(0, 0.5, 0.05), hex("8E2F2B"))
		end)
	end,
	plant = function(p, at)
		sub(p, at, function(q)
			pot(q, C(0, 0, 0), 1.25)
		end)
	end,
	gramophone = function(p, at)
		sub(p, at, function(q)
			local w, m = q("wood"), q("metal")
			for _, x in { -0.8, 0.8 } do
				for _, z in { -0.8, 0.8 } do
					Models.leg(w, V(x, 0, z), 2.5, WALNUT, 1.1)
				end
			end
			plank(w, V(2.2, 0.24, 2.2), 0.1, C(0, 2.55, 0), OAK)
			plank(w, V(1.7, 0.7, 1.7), 0.12, C(0, 3, 0), hex("7A3B2A"))
			turn(q("china"), { 0.72, 3.36, 0.74, 3.42, 0, 3.44 }, 26, nil, INK)
			turn(q("china"), { 0.22, 3.43, 0.2, 3.46, 0, 3.47 }, 16, nil, RED)
			pipe(m, { V(0.7, 3.4, 0.6), V(0.72, 4, 0.72), V(0.45, 4.5, 0.6), V(0.1, 4.75, 0.2) }, 0.09, 8, BRASS, 5)
			local rings = {}
			for i = 0, 9 do -- the horn, a flower of brass
				local t = i / 9
				local c = C(0.1, 4.75, 0.2) * A(-0.35 - t * 0.35, 0.3, 0) * C(0, 0.5 * t, -1.9 * t)
				local ring = {}
				for k = 1, 32 do
					local a = -k / 32 * 2 * pi
					local r = (0.1 + 1.15 * t ^ 2.4) * (1 + 0.09 * t * math.abs(cos(a * 4)))
					table.insert(ring, c * V(cos(a) * r, sin(a) * r, 0))
				end
				table.insert(rings, ring)
			end
			local horn = q("metal")
			horn:loft(rings, hex("E8A850"))
			local inner = {}
			for i = #rings, 1, -1 do
				table.insert(inner, rings[i])
			end
			horn:loft(inner, hex("9A4A2C"))
		end)
	end,
	-- this very house, for dolls
	dollhouse = function(p, at)
		sub(p, at, function(q)
			local w = q("wood")
			for _, x in { -2, 2 } do
				for _, z in { -0.8, 0.8 } do
					Models.leg(w, V(x, 0, z), 1.5, CREAM, 1.1)
				end
			end
			plank(w, V(5, 0.26, 2.4), 0.1, C(0, 1.6, 0), CREAM)
			local wall = hex("B4553C")
			plank(w, V(4, 0.12, 1.8), 0.03, C(0, 1.8, 0.1), OAK)
			plank(w, V(4, 0.12, 1.8), 0.03, C(0, 3, 0.1), OAK)
			plank(w, V(4, 0.12, 1.8), 0.03, C(0, 4.2, 0.1), OAK)
			plank(w, V(4.1, 2.5, 0.1), 0.03, C(0, 3, 1), CREAM)
			for _, x in { -2, -0.67, 0.67, 2 } do
				plank(w, V(0.12, 2.4, 1.8), 0.03, C(x, 3, 0.1), wall)
			end
			for i, col in { TEAL, GOLD, RED, BLUE, PLUM, GREEN } do
				local x, y = ((i - 1) % 3 - 1) * 1.33, if i > 3 then 3.6 else 2.4
				q("flat"):box(V(1.2, 1.05, 0.04), 0.01, C(x, y, 0.93), col)
				q("glow"):blob(V(0.08, 0.13, 0.08), 1, C(x + 0.3, y - 0.2, 0.2), hex("FFC27A"))
				q("china"):box(V(0.5, 0.24, 0.4), 0.04, C(x - 0.2, y - 0.42, 0.4), CREAM)
			end
			for _, s in { -1, 1 } do
				plank(q("wood"), V(2.7, 0.16, 2.2), 0.05, C(s * 1.05, 5, 0.05) * A(0, 0, -s * 0.75), PLUM)
			end
			plank(w, V(0.35, 1, 0.35), 0.05, C(1.2, 5.6, 0.3), wall)
		end)
	end,
	crib = function(p, at)
		sub(p, at, function(q)
			local w = q("wood")
			local col = hex("EBD9B4")
			for _, x in { -2.3, 2.3 } do
				for _, z in { -1.3, 1.3 } do
					turn(
						w,
						{ 0.13, 0, 0.18, 0.4, 0.12, 0.7, 0.16, 2.6, 0.12, 3, 0.2, 3.2, 0, 3.4 },
						10,
						C(x, 0, z),
						col
					)
				end
			end
			for _, z in { -1.3, 1.3 } do
				plank(w, V(4.6, 0.2, 0.2), 0.08, C(0, 2.9, z), col)
				plank(w, V(4.6, 0.2, 0.2), 0.08, C(0, 1, z), col)
				for i = -5, 5 do
					pipe(w, { V(i * 0.4, 1, z), V(i * 0.4, 2.9, z) }, 0.06, 6, col)
				end
			end
			for _, x in { -2.3, 2.3 } do
				plank(w, V(0.18, 2, 2.6), 0.07, C(x, 2, 0), hex("5F88B0"))
				star(q, C(x + (if x > 0 then 0.1 else -0.1), 2.1, 0) * A(0, pi / 2, 0), 0.45, GOLD)
			end
			Shape.cushion(q("cloth"), V(4.3, 0.7, 2.4), C(0, 1.4, 0), CREAM)
			Shape.cushion(q("quilt"), V(3, 0.7, 2.5), C(0.5, 1.75, 0), Color3.new(1, 1, 1))
			-- a bear asleep in it
			q("velvet"):blob(V(0.9, 0.8, 0.8), 2, C(-1.5, 2.05, 0), hex("B57A42"))
			for _, s in { -1, 1 } do
				ball(q("velvet"), 0.2, V(-1.6, 2.4, s * 0.32), hex("B57A42"), 1)
			end
		end)
	end,
	desk = function(p, at, f)
		sub(p, at, function(q)
			local w, m = q("wood"), q("metal")
			for _, s in { -1, 1 } do
				w:box(V(1.5, 2.6, 2), 0.1, C(s * 1.85, 1.4, 0), hex("6E3423"))
				for i = 0, 2 do
					plank(w, V(1.25, 0.7, 0.14), 0.06, C(s * 1.85, 0.7 + i * 0.8, -1.02), hex("8E4C30"))
					Models.knob(m, V(s * 1.85, 0.7 + i * 0.8, -1.08), 0.09)
				end
			end
			plank(w, V(f.w + 0.2, 0.28, f.d + 0.1), 0.11, C(0, f.h - 0.14, 0), WALNUT)
			plank(q("velvet"), V(3.2, 0.04, 1.6), 0.01, C(0, f.h + 0.01, -0.1), GREEN)
			-- a globe, ink, a quill, an open book, letters
			ball(q("china"), 0.72, V(-1.95, f.h + 1.25, 0.2), hex("4F8FA0"), 3)
			for i = 0, 6 do
				q("china"):blob(
					V(0.5, 0.6, 0.5),
					1,
					C(-1.95, f.h + 1.25, 0.2) * A(i * 1.3, i * 2.1, 0) * C(0, 0, -0.52),
					hex("C9A25A")
				)
			end
			local ring = {}
			for i = 0, 16 do
				local a = i / 16 * pi - pi / 2
				table.insert(ring, V(-1.95 + cos(a) * 0.86, f.h + 1.25 + sin(a) * 0.86, 0.2))
			end
			q("metal"):tube(ring, 0.05, 7, BRASS)
			turn(m, { 0, 0, 0.45, 0, 0.45, 0.08, 0.1, 0.2, 0.08, 0.42 }, 16, C(-1.95, f.h, 0.2), BRASS)
			for _, s in { -1, 1 } do
				q("china"):box(V(0.95, 0.09, 1.25), 0.03, C(s * 0.48, f.h + 0.08, -0.2) * A(0, 0, s * 0.1), CREAM)
				for i = 0, 5 do
					q("plain"):box(
						V(0.7, 0.01, 0.03),
						0.003,
						C(s * 0.48, f.h + 0.14 + 0.0, -0.65 + i * 0.17) * A(0, 0, s * 0.1),
						INK
					)
				end
			end
			turn(q("china"), { 0, 0, 0.2, 0, 0.22, 0.2, 0.1, 0.3, 0.12, 0.36, 0, 0.34 }, 12, C(1.7, f.h, 0.4), BLUE)
			q("fluff"):blob(V(0.16, 1.5, 0.04), 2, C(1.9, f.h + 0.95, 0.4) * A(0, 0.5, -0.4), CREAM)
			bookRow(q, C(1.9, f.h, 0.72) * A(0, 0, 0), 0.4, 5)
		end)
	end,
	shelf = function(p, at, f)
		sub(p, at, function(q)
			local w = q("wood")
			local L = f.d
			plank(w, V(L, f.h, 0.2), 0.05, C(0, f.h / 2, 0.68), dim(DARK, 0.7))
			for _, s in { -1, 0, 1 } do
				plank(w, V(0.3, f.h, 1.5), 0.08, C(s * (L / 2 - 0.15), f.h / 2, 0), WALNUT)
			end
			for i = 0, 4 do
				local y = 0.25 + i * (f.h - 0.5) / 4
				plank(w, V(L - 0.3, 0.2, 1.4), 0.06, C(0, y, 0), WALNUT)
				if i < 4 then
					bookRow(q, C(-L / 4, y + 0.1, 0.1), L / 2 - 0.5, i * 3 + 1)
					if i ~= 2 then
						bookRow(q, C(L / 4, y + 0.1, 0.1), L / 2 - 0.5, i * 3 + 2)
					else
						jar(q, V(L / 4 - 0.6, y + 0.1, 0), 0.34, 1.1, TEAL)
						q("china"):blob(V(0.8, 0.9, 0.9), 2, C(L / 4 + 0.5, y + 0.6, 0), CREAM) -- a skull of a bird
						q("china"):blob(V(0.24, 0.24, 0.9), 1, C(L / 4 + 0.5, y + 0.5, -0.5), CREAM)
					end
				end
			end
			plank(w, V(L + 0.3, 0.4, 1.8), 0.14, C(0, f.h + 0.1, 0), dim(WALNUT, 1.15))
			-- on top: rolled maps, a stuffed owl
			for i = 0, 3 do
				pipe(q("china"), {
					V(-1.8, f.h + 0.5 + (i % 2) * 0.3, -0.4 + i * 0.22),
					V(0.2, f.h + 0.5 + (i % 2) * 0.3, -0.3 + i * 0.22),
				}, 0.16, 9, dim(CREAM, 0.9 + i * 0.03))
			end
			q("velvet"):blob(V(1, 1.5, 0.9), 2, C(1.6, f.h + 1, 0), hex("8A6240"))
			q("velvet"):blob(V(0.95, 0.85, 0.85), 2, C(1.6, f.h + 1.85, -0.05), hex("A67C50"))
			for _, s in { -1, 1 } do
				turn(
					q("china"),
					{ 0.2, 0, 0.17, 0.03, 0, 0.05 },
					14,
					C(1.6 + s * 0.2, f.h + 1.9, -0.45) * A(-pi / 2, 0, 0),
					GOLD
				)
				ball(q("plain"), 0.08, V(1.6 + s * 0.2, f.h + 1.9, -0.5), INK, 1)
				q("velvet"):blob(
					V(0.2, 0.4, 0.2),
					1,
					C(1.6 + s * 0.32, f.h + 2.25, 0) * A(0, 0, -s * 0.4),
					hex("8A6240")
				)
			end
		end)
	end,
	vanity = function(p, at, f)
		sub(p, at, function(q)
			local w, m = q("wood"), q("metal")
			local col = hex("8FA08C")
			for _, x in { -2.1, 2.1 } do
				for _, z in { -0.8, 0.8 } do
					Models.leg(w, V(x, 0, z), 2, col, 1.2)
				end
			end
			w:box(V(4.8, 0.85, 2), 0.14, C(0, 2.4, 0), col)
			plank(w, V(5.1, 0.2, 2.3), 0.09, C(0, f.h - 0.1, 0), hex("B7A98A"))
			for i = -1, 1 do
				plank(w, V(1.35, 0.6, 0.12), 0.06, C(i * 1.55, 2.4, -1.02), hex("B7A98A"))
				Models.knob(m, V(i * 1.55, 2.4, -1.08), 0.09)
			end
			-- bottles, a brush, a string of beads
			bottle(q, V(-1.8, f.h, 0.2), 0.95, PLUM)
			bottle(q, V(-1.35, f.h, 0.45), 0.7, TEAL)
			bottle(q, V(-1.95, f.h, -0.4), 0.55, GOLD)
			q("wood"):blob(V(0.5, 0.16, 0.8), 2, C(1.6, f.h + 0.1, -0.1) * A(0, 0.6, 0), WALNUT)
			for i = 0, 11 do
				ball(q("china"), 0.07, V(0.5 + cos(i * 0.5) * 0.45, f.h + 0.07, -0.35 + sin(i * 0.5) * 0.3), CREAM)
			end
			-- a low round mirror, tilted
			turn(
				m,
				{ 0.75, 0, 0.9, 0.04, 0.92, 0.12, 0.74, 0.14 },
				28,
				C(0, f.h + 0.95, 0.5) * A(-pi / 2 + 0.25, 0, 0),
				BRASS
			)
			turn(
				q("glass"),
				{ 0.76, 0.06, 0, 0.08 },
				28,
				C(0, f.h + 0.95, 0.5) * A(-pi / 2 + 0.25, 0, 0),
				hex("DCE8EE")
			)
		end)
	end,
	-- the corner of the attic nobody has sorted out
	pile = function(p, at)
		sub(p, at, function(q)
			local w, m = q("wood"), q("metal")
			for i, c in
				{
					{ V(3.6, 1.5, 2.6), C(0, 0.8, 0), hex("7A4630") },
					{ V(2.8, 1.1, 2), C(0.2, 2.15, 0.1) * A(0, 0.2, 0), hex("3E5E6E") },
					{ V(1.9, 0.85, 1.4), C(-0.1, 3.15, 0) * A(0, -0.3, 0), hex("8E3B32") },
				}
			do
				local size, cf, col = c[1] :: Vector3, c[2] :: CFrame, c[3] :: Color3
				q("velvet"):box(size, 0.16, cf, col)
				for _, s in { -1, 1 } do
					m:box(V(0.16, size.Y + 0.05, size.Z + 0.05), 0.02, cf * C(s * size.X * 0.32, 0, 0), BRASS)
				end
				pipe(m, {
					(cf * C(-0.35, 0, -size.Z / 2)).Position,
					(cf * C(-0.25, 0, -size.Z / 2 - 0.2)).Position,
					(cf * C(0.25, 0, -size.Z / 2 - 0.2)).Position,
					(cf * C(0.35, 0, -size.Z / 2)).Position,
				}, 0.06, 7, DARK, 3)
				if i == 3 then
					-- a hat box and a cage on top
					turn(m, { 0.6, 0, 0.62, 0.08, 0.58, 0.1 }, 18, cf * C(0, size.Y / 2, 0), BRASS)
					Shape.around(12, 1, function(o)
						local b = cf * C(0, size.Y / 2, 0)
						pipe(m, {
							b * (o * 0.56),
							b * (o * 0.58 + V(0, 0.9, 0)),
							b * (o * 0.35 + V(0, 1.35, 0)),
							b * V(0, 1.5, 0),
						}, 0.028, 5, BRASS, 4)
					end)
				end
			end
			-- rolled carpets leaning in the corner, skis
			for i = 0, 1 do
				turn(
					q("cloth"),
					{ 0, 0, 0.36, 0, 0.36, 5.5, 0.1, 5.5, 0, 5.4 },
					14,
					C(-1.6, 0, 0.6 + i * 0.75) * A(0.05 - i * 0.1, 0, 0.06),
					if i == 0 then hex("8C2B2E") else hex("2F5F66")
				)
			end
			for i = 0, 1 do
				plank(
					w,
					V(0.34, 7.2, 0.1),
					0.04,
					C(1.7, 3.6, 1.3 + i * 0.4) * A(0.1, 0, 0.03 + i * 0.05),
					hex("C08A52")
				)
			end
		end)
	end,
}

-- ---------------------------------------------------------------- what hangs in the rooms
local HALF = pi / 2
local function onWall(axis: string, side: number, a: number, y: number, room: House.Cell): CFrame
	local p = if axis == "x"
		then V(if side < 0 then room.x0 + 0.24 else room.x1 - 0.24, y, a)
		else V(a, y, if side < 0 then room.z0 + 0.24 else room.z1 - 0.24)
	local look = if axis == "x" then V(-side, 0, 0) else V(0, 0, -side)
	return CFrame.lookAt(p, p + look)
end

local ROOMS: { [string]: (Shape.Pens, House.Cell) -> () } = {
	hall = function(p, k)
		-- a ring of candles nobody has lit for years, with glass drops
		local at = C(43, k.y + 9.1, 11.2)
		local m = p("metal")
		pipe(m, { V(43, k.y + 11.6, 11.2), V(43, k.y + 9.7, 11.2) }, 0.06, 6, IRON)
		turn(m, { 0, -1, 0.14, -0.95, 0.28, -0.6, 0.1, -0.2, 0.3, 0.1, 0.12, 0.5, 0.2, 0.8, 0, 0.9 }, 16, at, BRASS)
		Shape.around(8, 1, function(o, _, i)
			local function q(r: number, y: number): Vector3
				return at * (o * r + V(0, y, 0))
			end
			pipe(m, { q(0.2, -0.1), q(1, -0.75), q(1.9, -0.55), q(2.15, 0) }, 0.065, 7, BRASS, 5)
			turn(m, { 0.08, 0, 0.3, 0.06, 0.28, 0.12, 0, 0.1 }, 12, C(q(2.15, 0)), BRASS)
			turn(p("china"), { 0.1, 0, 0.1, 0.6 + (i % 3) * 0.1, 0, 0.6 + (i % 3) * 0.1 }, 9, C(q(2.15, 0.1)), CREAM)
			for d = 0, 1 do
				turn(
					p("glass"),
					{ 0, 0, 0.09, 0.14, 0.03, 0.34, 0, 0.36 },
					6,
					C(q(1.3 + d * 0.65, -1.15 + d * 0.15)),
					hex("FFE9C8")
				)
			end
		end)
		local loopy = {}
		for i = 0, 24 do
			local a = i / 24 * 2 * pi
			table.insert(loopy, at * V(cos(a) * 1.5, -0.72 + 0.06 * sin(a * 8), sin(a) * 1.5))
		end
		p("metal"):tube(loopy, 0.045, 6, BRASS)
		-- ancestors, plates, a mirror
		Models.portrait(p, onWall("x", -1, 19.4, k.y + 6.6, k) * A(0, 0, 0.03), 2.3, 3, 3)
		Models.portrait(p, onWall("x", 1, 5.6, k.y + 7, k) * A(0, 0, -0.03), 2, 2.6, 5)
		Models.portrait(p, onWall("z", 1, 54.2, k.y + 7.4, k) * A(0, 0, 0.02), 2.1, 2.7, 2)
		-- antlers over the front door
		local head = onWall("z", -1, 43, k.y + 11, k)
		turn(p("wood"), { 0, 0, 0.5, 0, 0.62, 0.14, 0, 0.2 }, 18, head * A(-HALF, 0, 0), WALNUT)
		for _, s in { -1, 1 } do
			local function q(x: number, y: number, z: number): Vector3
				return head * V(s * x, y, -z)
			end
			pipe(
				p("plain"),
				{ q(0.1, 0, 0.2), q(0.7, 0.25, 0.7), q(1.4, 0.15, 0.9), q(1.8, 0.6, 0.8) },
				function(t: number): number
					return 0.13 - 0.08 * t
				end,
				7,
				CREAM,
				5
			)
			pipe(p("plain"), { q(0.75, 0.25, 0.7), q(0.9, 0.7, 0.9) }, 0.06, 6, CREAM)
			pipe(p("plain"), { q(1.25, 0.18, 0.88), q(1.3, 0.62, 1.05) }, 0.05, 6, CREAM)
		end
	end,
	kitchen = function(p, k)
		-- pans on a rack over the table, herbs and onions on the beams
		local m = p("metal")
		local y = k.y + 8.7
		for _, z in { 10, 12 } do
			pipe(m, { V(9.8, y, z), V(16.2, y, z) }, 0.07, 7, IRON)
		end
		for _, x in { 9.8, 16.2 } do
			pipe(m, { V(x, y, 10), V(x, y, 12) }, 0.07, 7, IRON)
			pipe(m, { V(x, y, 11), V(x, k.y + 11.5, 11) }, 0.05, 6, IRON)
		end
		for i, r in { 0.62, 0.46, 0.74, 0.4, 0.55 } do
			pan(
				p,
				V(9.4 + i * 1.18, y, if i % 2 == 0 then 10 else 12),
				r,
				0.3 * sin(i * 3) + (if i % 2 == 0 then 0 else pi)
			)
		end
		for i = 0, 2 do -- herbs, upside down
			local at = V(3 + i * 1.5, k.y + 10.7, 11)
			for q = 0, 9 do
				local a = q * 2.4
				pipe(p("fluff"), {
					at,
					at + V(cos(a) * 0.2, -0.9, sin(a) * 0.2),
					at + V(cos(a) * 0.45, -1.7 - (q % 3) * 0.2, sin(a) * 0.45),
				}, function(t: number): number
					return 0.03 + 0.1 * t
				end, 5, if i == 1 then hex("8A6A9A") else GREEN:Lerp(hex("A8A860"), i * 0.3), 3)
			end
			ball(p("cloth"), 0.14, at - V(0, 0.12, 0), RED)
		end
		for i = 0, 8 do -- a plait of onions
			local at = V(27.4, k.y + 9.2 - i * 0.42, 5.4 + (if i % 2 == 0 then -0.2 else 0.2))
			p("china"):blob(V(0.5, 0.46, 0.5), 2, C(at), if i % 3 == 0 then hex("E8D8B0") else hex("C07A34"))
		end
		pipe(p("cloth"), { V(27.5, k.y + 10, 5.4), V(27.5, k.y + 5.8, 5.4) }, 0.06, 5, hex("C9A86A"))
		-- a shelf with jars on the right
		local shelf = onWall("x", 1, 17.6, 0, k)
		for i = 0, 1 do
			local h = k.y + 6.3 + i * 1.9
			plank(p("wood"), V(6, 0.2, 0.85), 0.07, shelf * C(0, h, -0.2), OAK)
			for _, s in { -1, 1 } do
				pipe(p("metal"), {
					shelf * V(s * 2.4, h - 0.7, 0.1),
					shelf * V(s * 2.4, h - 0.3, -0.25),
					shelf * V(s * 2.4, h - 0.1, -0.5),
				}, 0.05, 6, IRON, 4)
			end
			local cols = { TEAL, CREAM, hex("B8702E"), PLUM, CREAM, GOLD, BLUE }
			for j = 1, 7 do
				jar(
					p,
					shelf * V((j - 4) * 0.78, h + 0.1, -0.2),
					0.26 + 0.05 * ((j * 3) % 3),
					0.7 + 0.18 * ((j * 5 + i) % 3),
					cols[(j + i * 2) % 7 + 1]
				)
			end
		end
		-- pumpkins in the corner, a broom
		pumpkin(p, V(8.6, k.y, 20.6), 0.95, hex("D9752B"))
		pumpkin(p, V(7.1, k.y, 21), 0.62, hex("E2A23E"))
		pipe(p("wood"), { V(27.3, k.y + 0.6, 7.2), V(27.55, k.y + 6, 7) }, 0.09, 7, OAK)
		-- a cuckoo clock over the dresser's neighbour
		local cu = onWall("z", 1, 20.6, k.y + 8.2, k)
		plank(p("wood"), V(1.3, 1.4, 0.7), 0.1, cu, WALNUT)
		for _, s in { -1, 1 } do
			plank(p("wood"), V(1.3, 0.16, 1), 0.05, cu * C(s * 0.42, 0.95, 0) * A(0, 0, -s * 0.7), hex("8E3B32"))
			pipe(p("metal"), { cu * V(s * 0.3, -0.7, -0.1), cu * V(s * 0.3, -2.2 - s * 0.5, -0.1) }, 0.02, 4, BRASS)
			p("wood"):blob(V(0.24, 0.6, 0.24), 1, cu * C(s * 0.3, -2.3 - s * 0.5, -0.1), DARK)
		end
		local face = cu * C(0, -0.08, -0.36)
		turn(p("china"), { 0.42, 0, 0.4, 0.05, 0, 0.07 }, 20, face * A(-HALF, 0, 0), CREAM)
		Shape.ring(p("metal"), 0.42, 0.05, 24, face * A(HALF, 0, 0), BRASS)
		for i = 0, 11 do
			local a = i / 6 * pi
			local long = if i % 3 == 0 then 0.12 else 0.06
			plank(p("wood"), V(0.035, long, 0.03), 0.01, face * A(0, 0, a) * C(0, 0.32, -0.07), INK)
		end
		plank(p("wood"), V(0.045, 0.24, 0.03), 0.01, face * A(0, 0, 1.1) * C(0, 0.1, -0.1), INK)
		plank(p("wood"), V(0.035, 0.34, 0.03), 0.01, face * A(0, 0, -0.55) * C(0, 0.15, -0.12), INK)
		-- the bird looks out of its door under the roof
		plank(p("wood"), V(0.95, 0.6, 0.62), 0.05, cu * C(0, 0.75, 0.02), WALNUT)
		plank(p("wood"), V(0.4, 0.44, 0.06), 0.02, cu * C(0, 0.78, -0.31), INK)
		p("fluff"):blob(V(0.24, 0.26, 0.4), 2, cu * C(0, 0.76, -0.44), hex("C8963C"))
		p("wood"):blob(V(0.08, 0.07, 0.2), 1, cu * C(0, 0.78, -0.68), RED)
		for _, s in { -1, 1 } do
			ball(p("china"), 0.03, cu * V(s * 0.08, 0.83, -0.6), INK)
		end
	end,
	parlour = function(p, k)
		Models.portrait(p, onWall("x", 1, 9, k.y + 8.6, k), 2.6, 3, 4)
		Models.portrait(p, onWall("x", -1, 17.4, k.y + 7, k) * A(0, 0, 0.03), 2.2, 2.9, 1)
		Models.portrait(p, onWall("x", -1, 4.6, k.y + 7.2, k) * A(0, 0, -0.02), 1.9, 2.4, 5)
		-- an oval mirror and plates between hearth and stairs
		local mirror = onWall("z", 1, 77.6, k.y + 7, k)
		local ring = {}
		for i = 0, 28 do
			local a = i / 28 * 2 * pi
			table.insert(ring, mirror * V(cos(a) * 1.05, sin(a) * 1.5, -0.04))
		end
		p("metal"):tube(ring, 0.17, 9, BRASS)
		p("glass"):blob(V(2.1, 3, 0.06), 2, mirror, hex("DCE8EE"))
		for i = -2, 2 do
			p("metal"):blob(
				V(0.18, 0.6, 0.16),
				1,
				mirror * C(0, 1.55, -0.06) * A(0, 0, -i * 0.45) * C(0, 0.3, 0),
				BRASS
			)
		end
		-- a glass lamp shade with a fringe
		local at = C(72, k.y + 9.6, 11)
		pipe(p("metal"), { V(72, k.y + 11.6, 11), V(72, k.y + 9.9, 11) }, 0.05, 6, BRASS)
		turn(p("velvet"), { 1.7, -0.75, 1.72, -0.65, 1.3, 0, 0.6, 0.5, 0.2, 0.62 }, 24, at, hex("A8442F"))
		Shape.around(30, 1.66, function(o)
			pipe(p("cloth"), { at * (o + V(0, -0.72, 0)), at * (o + V(0, -1.15, 0)) }, 0.03, 4, GOLD)
		end)
	end,
	nursery = function(p, k)
		-- stars and a moon on strings from a blue ceiling
		for i = 0, 21 do
			local x, z = 2 + (i * 7.3) % 25, 2 + (i * 4.7) % 18
			local drop = 0.7 + (i * 1.7) % 2
			local at = V(x, k.y + 11.6 - drop, z)
			pipe(p("plain"), { at, V(x, k.y + 11.8, z) }, 0.012, 4, CREAM)
			star(p, C(at) * A(0, i * 1.1, 0), 0.24 + (i % 3) * 0.08, if i % 4 == 0 then hex("F6E6B4") else GOLD)
		end
		local crescent = Mesh.new()
		local pts = {}
		for i = 0, 22 do
			local a = i / 22 * pi * 1.5 - pi * 0.75
			table.insert(pts, V(18 - cos(a) * 1.1, k.y + 9.2 + sin(a) * 1.1, 6.5))
		end
		crescent:tube(pts, function(t: number): number
			return 0.05 + 0.42 * sin(t * pi)
		end, 12, hex("F2CE74"))
		p("china"):add(crescent)
		pipe(p("plain"), { V(18.6, k.y + 10.2, 6.5), V(18.6, k.y + 11.8, 6.5) }, 0.015, 4, CREAM)
		-- bunting along the back
		local cols = { RED, CREAM, GOLD, TEAL }
		local line = slack(V(0.5, k.y + 9.6, 21.5), V(21.5, k.y + 9.8, 21.5), 0.9, 22, function(at, i)
			local b = p("fluff")
			local a, c, d =
				b:vert(at + V(-0.38, 0, 0), cols[i % 4 + 1]),
				b:vert(at + V(0.38, 0, 0), cols[i % 4 + 1]),
				b:vert(at + V(0, -0.95, -0.06), dim(cols[i % 4 + 1], 0.8))
			b:tri(a, c, d)
		end)
		pipe(p("cloth"), line, 0.035, 5, CREAM, 1)
		-- letter blocks, a paper boat, a kite in the corner
		for i, q in { { 17.5, 9, 0 }, { 18.7, 9.4, 0.4 }, { 18, 9.1, 0.2, 1 }, { 10.2, 14, 0.7 }, { 21, 15.6, 0.3 } } do
			local at = C(q[1], k.y + 0.45 + (q[4] or 0) * 0.9, q[2]) * A(0, q[3], 0)
			p("wood"):box(V(0.88, 0.88, 0.88), 0.1, at, cols[i % 4 + 1])
			p("china"):box(V(0.6, 0.6, 0.92), 0.05, at, CREAM)
			p("china"):box(V(0.92, 0.6, 0.6), 0.05, at, CREAM)
		end
		local kite = onWall("x", 1, 17.8, k.y + 8, k) * A(0, 0, 0.35)
		p("fluff"):extrude({ V2(0, 1.7), V2(-1.1, 0.4), V2(0, -1.8), V2(1.1, 0.4) }, 0.06, 0.02, kite, hex("C44536"))
		pipe(p("wood"), { kite * V(0, 1.7, -0.06), kite * V(0, -1.8, -0.06) }, 0.04, 5, OAK)
		pipe(p("wood"), { kite * V(-1.1, 0.4, -0.06), kite * V(1.1, 0.4, -0.06) }, 0.04, 5, OAK)
		pipe(
			p("cloth"),
			{ kite * V(0, -1.8, 0), kite * V(0.5, -2.6, -0.1), kite * V(-0.2, -3.4, -0.1), kite * V(0.4, -4.3, -0.1) },
			0.035,
			5,
			CREAM,
			5
		)
		for i = 0, 2 do
			p("fluff"):blob(
				V(0.7, 0.22, 0.1),
				1,
				kite * C(0.35 - i * 0.2, -2.4 - i * 0.75, -0.1) * A(0, 0, i),
				cols[i + 1]
			)
		end
		star(p, onWall("x", -1, 8, k.y + 8, k), 0.9, GOLD)
		Models.portrait(p, onWall("x", -1, 18.5, k.y + 7, k) * A(0, 0, 0.04), 1.7, 2.1, 2)
	end,
	landing = function(p, k)
		Models.portrait(p, onWall("x", 1, 5, k.y + 7.2, k) * A(0, 0, 0.03), 2.2, 2.8, 5)
		Models.portrait(p, onWall("x", -1, 16.6, k.y + 7, k) * A(0, 0, -0.03), 2.3, 3, 2)
		-- a stag beetle, a moth, a map in frames
		for i = 0, 2 do
			local at = onWall("z", -1, 38 + i * 1.7 + (if i == 2 then 0.4 else 0), k.y + 7.6 - (i % 2) * 0.9, k)
			plank(p("wood"), V(1.3, 1.5, 0.14), 0.05, at, WALNUT)
			plank(p("china"), V(1, 1.2, 0.16), 0.03, at, CREAM)
			for _, s in { -1, 1 } do
				p("plain"):blob(
					V(0.36, 0.5, 0.06),
					1,
					at * C(s * 0.2, 0.05, -0.1) * A(0, 0, -s * 0.6),
					if i == 1 then RED else TEAL
				)
			end
			p("plain"):blob(V(0.1, 0.6, 0.1), 1, at * C(0, 0, -0.12), INK)
		end
		-- piles of books on the floor
		for i = 0, 4 do
			p("velvet"):box(
				V(1.5 - i * 0.08, 0.28, 1.1),
				0.06,
				C(49.8, k.y + 0.15 + i * 0.28, 1.6) * A(0, i * 0.3, 0),
				({ RED, TEAL, GOLD, PLUM, BLUE })[i + 1]
			)
		end
	end,
	bedroom = function(p, k)
		Models.portrait(p, onWall("x", -1, 5, k.y + 7, k) * A(0, 0, -0.03), 2, 2.5, 4)
		Models.portrait(p, onWall("x", -1, 17.5, k.y + 7.2, k) * A(0, 0, 0.03), 2.2, 2.9, 3)
		-- a paper lamp and dried lavender
		local at = V(69, k.y + 9.6, 11)
		pipe(p("metal"), { at + V(0, 0.8, 0), at + V(0, 2.1, 0) }, 0.05, 6, BRASS)
		p("china"):blob(V(2.2, 1.8, 2.2), 3, C(at), hex("F6E2C2"), function(d: Vector3): number
			return 1 - 0.05 * math.abs(sin(d.Y * 14))
		end)
		for i = 0, 2 do
			local q = V(66.4 + i * 1, k.y + 7.9, 21.5)
			for j = 0, 6 do
				pipe(
					p("fluff"),
					{ q, q + V((j - 3) * 0.1, -1.2, -0.1), q + V((j - 3) * 0.18, -2, -0.12) },
					function(t: number): number
						return 0.02 + 0.08 * t
					end,
					5,
					hex("8E78B0"),
					3
				)
			end
			ball(p("cloth"), 0.13, q, CREAM)
		end
		-- slippers
		for i = 0, 1 do
			p("velvet"):blob(V(0.55, 0.42, 1.2), 2, C(75.6 + i * 0.75, k.y + 0.2, 10.8) * A(0, 1.9 - i * 0.3, 0), RED)
			p("velvet"):blob(V(0.4, 0.3, 0.6), 1, C(75.75 + i * 0.75, k.y + 0.34, 10.75) * A(0, 1.9 - i * 0.3, 0), DARK)
		end
	end,
	attic = function(p, k)
		-- washing on a line, a wheel, a rocking boat, cobwebs of thread
		local cloths = { CREAM, hex("C9D6DC"), CREAM, hex("D9A28A") }
		local line = slack(V(k.x0 + 0.4, k.y + 9.4, 16), V(k.x1 - 0.4, k.y + 9.6, 17.5), 0.8, 12, function(at, i)
			if i % 2 == 0 and i < 9 then
				Shape.curtain(p("drape"), 2.1, 2.6 + (i % 4) * 0.35, C(at) * A(0, 0.05, 0), cloths[i // 2], 3)
				for _, s in { -1, 1 } do
					plank(p("wood"), V(0.08, 0.36, 0.1), 0.02, C(at + V(s * 0.8, 0.05, 0)), OAK)
				end
			end
		end)
		pipe(p("cloth"), line, 0.04, 5, hex("C9B48A"), 1)
		local wheel = {}
		local at = onWall("x", 1, 17, k.y + 5.6, k)
		for i = 0, 26 do
			table.insert(wheel, at * V(cos(i / 26 * 2 * pi) * 1.7, sin(i / 26 * 2 * pi) * 1.7, 0))
		end
		p("wood"):tube(wheel, 0.16, 8, OAK)
		Shape.around(8, 1, function(o)
			pipe(p("wood"), { at * V(0, 0, 0), at * V(o.X * 1.65, o.Z * 1.65, 0) }, 0.08, 6, OAK)
		end)
		turn(p("wood"), { 0, -0.2, 0.3, -0.18, 0.3, 0.18, 0, 0.2 }, 12, at * A(HALF, 0, 0), DARK)
		-- slanting rafters: the roof is right above
		for _, s in { -1, 1 } do
			local x = if s < 0 then k.x0 else k.x1
			for i = 0, 4 do
				local z = 1.2 + i * 4.9
				local a, b = V(x + -s * 0.05, k.y + 6.4, z), V(x - s * 4.6, k.y + 12.1, z)
				plank(
					p("wood"),
					V((b - a).Magnitude, 0.6, 0.5),
					0.12,
					CFrame.lookAt((a + b) / 2, b, V(0, 0, 1)) * A(0, HALF, 0),
					dim(DARK, 1.2)
				)
			end
			local b = p("boards")
			local v1, v2 =
				b:vert(V(x, k.y + 6.6, k.z0), hex("8E6442")), b:vert(V(x - s * 4.5, k.y + 12.1, k.z0), hex("5E4030"))
			local v3, v4 =
				b:vert(V(x - s * 4.5, k.y + 12.1, k.z1), hex("5E4030")), b:vert(V(x, k.y + 6.6, k.z1), hex("8E6442"))
			if s < 0 then
				b:quad(v1, v2, v3, v4)
			else
				b:quad(v1, v4, v3, v2)
			end
		end
	end,
}

function Decor.room(id: string, pens: Shape.Pens, clip: { x0: number, x1: number }?)
	local k = House.cells[id]
	for _, f in House.furniture do
		if f.cell == id and (not clip or (f.x > clip.x0 and f.x < clip.x1)) then
			local draw = DRAW[f.model]
			if draw then
				draw(pens, C(f.x, k.y, f.z) * A(0, f.yaw, 0), f)
			end
		end
	end
	if ROOMS[id] then
		local own = if clip then Shape.pens() else pens
		ROOMS[id](own, k)
		if clip then -- only whole pieces that lie inside
			for kind, b in Shape.drawn(own) do
				local target = pens(kind)
				local id2: { number } = {}
				for i, q in b.p do
					id2[i] = target:vert(q, b.c[i])
					target.u[id2[i]] = b.u[i]
				end
				for i = 1, #b.f, 3 do
					local x = (b.p[b.f[i]].X + b.p[b.f[i + 1]].X + b.p[b.f[i + 2]].X) / 3
					if x > clip.x0 and x < clip.x1 then
						target:tri(id2[b.f[i]], id2[b.f[i + 1]], id2[b.f[i + 2]])
					end
				end
			end
		end
	end
	if id ~= "kitchen" and id ~= "attic" then -- a rug with a fringe
		local mid = V((k.x0 + k.x1) / 2, k.y, 12)
		if clip then
			mid = V((clip.x0 + clip.x1) / 2, k.y, 12)
		end
		local b = pens("rug")
		local base = #b.p
		local nx, nz = 18, 12
		for iz = 0, nz do
			for ix = 0, nx do
				local u, v = ix / nx, iz / nz
				local e = math.min(u, 1 - u, v, 1 - v)
				local y = 0.06 + 0.05 * math.max(0, math.noise(u * 4 + mid.X, v * 3)) + (if e == 0 then -0.05 else 0)
				local n = b:vert(mid + V((u - 0.5) * 13, y, (v - 0.5) * 9), Color3.new(1, 1, 1))
				b.u[n] = V2(u, v)
			end
		end
		for iz = 0, nz - 1 do
			for ix = 0, nx - 1 do
				local a = base + iz * (nx + 1) + ix + 1
				b:quad(a, a + nx + 1, a + nx + 2, a + 1)
			end
		end
		for _, s in { -1, 1 } do
			for i = 0, 30 do
				local z = (i / 30 - 0.5) * 8.8
				pipe(
					pens("cloth"),
					{ mid + V(s * 6.45, 0.05, z), mid + V(s * 7, 0.03, z + 0.06 * sin(i * 2)) },
					0.05,
					4,
					CREAM
				)
			end
		end
	end
end

-- the family looks down from the wall while you climb
function Decor.stairs(id: string, pens: Shape.Pens)
	local k = House.cells[id]
	if not k.low then
		return
	end
	local low, high = k.low :: number, k.high :: number
	local from = if id == "mainstairs" then 5 else 3
	for i = 0, from - 1 do
		local t = (i + 0.5) / from
		local x = low + (high - low) * t
		local y = k.y + House.Up * t + 5.6
		local w = 1.7 + (i % 2) * 0.4
		Models.portrait(
			pens,
			CFrame.lookAt(V(x, y, 28.75), V(x, y, 20)) * A(0, 0, 0.04 * sin(i * 5)),
			w,
			w * 1.3,
			i + 1 + (if id == "atticstairs" then 2 else 0)
		)
	end
end

return Decor
