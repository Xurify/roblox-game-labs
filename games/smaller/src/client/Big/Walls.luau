--!strict
-- Walls with panels and paper, windows on the winter night, curtains, the fireplace, floors and ceilings.
-- A wall runs along x with its room side at z = 0 looking to -z; the middle of its foot is the origin.
local Make = require(script.Parent.Parent.Kit.Make)

local Walls = {}
type Pen = Make.Pen
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local rgb, dim = Color3.fromRGB, Make.dim
local pi, sin, cos = math.pi, math.sin, math.cos
export type Hole = { x: number, w: number, y0: number, y1: number }
export type Style = { paper: string, panel: Color3, rail: Color3, dado: number, high: number }
Walls.living =
	{ paper = "sprigs", panel = rgb(214, 196, 170), rail = rgb(236, 220, 192), dado = 27, high = 84 } :: Style
Walls.hall =
	{ paper = "sprigsCold", panel = rgb(110, 128, 158), rail = rgb(176, 190, 212), dado = 27, high = 84 } :: Style

-- holes in ascending x order, not overlapping
function Walls.wall(len: number, style: Style, holes: { Hole }?): (Pen) -> ()
	return function(p: Pen)
		local H, dado = style.high, style.dado
		local function paper(x0: number, x1: number, y0: number, y1: number)
			if x1 - x0 > 0.05 and y1 - y0 > 0.05 then
				p(style.paper):box(
					v3(x1 - x0, y1 - y0, 1),
					0.02,
					cf((x0 + x1) / 2, (y0 + y1) / 2, 0.5),
					rgb(255, 255, 255)
				)
			end
		end
		local function panels(x0: number, x1: number)
			local w = x1 - x0
			if w < 0.6 then
				return
			end
			local x = (x0 + x1) / 2
			local c = style.panel
			p("paint"):box(v3(w, dado, 0.9), 0.02, cf(x, dado / 2, 0.44), c)
			local n = math.max(1, math.round(w / 17))
			for i = 1, n do
				local px, pw = x0 + (i - 0.5) * w / n, w / n - 3.2
				if pw > 2 then
					p("paint"):box(v3(pw + 0.9, dado - 9.6, 0.5), 0.22, cf(px, dado / 2 + 1.6, -0.02), dim(c, 1.06))
					p("paint"):box(v3(pw - 0.4, dado - 10.9, 0.5), 0.2, cf(px, dado / 2 + 1.6, -0.04), dim(c, 0.86))
					p("paint"):box(v3(pw - 2.6, dado - 13, 0.7), 0.3, cf(px, dado / 2 + 1.6, -0.1), c)
				end
			end
			-- skirting board and rail
			p("paint"):box(v3(w, 4.6, 0.9), 0.1, cf(x, 2.3, -0.3), style.rail)
			p("paint"):box(v3(w, 0.8, 0.7), 0.3, cf(x, 4.7, -0.26), style.rail)
			p("paint"):box(v3(w, 1.2, 1.5), 0.4, cf(x, dado, -0.4), style.rail)
			p("paint"):box(v3(w, 0.7, 0.8), 0.24, cf(x, dado - 1.2, -0.1), style.rail)
		end
		local x = -len / 2
		for _, h in holes or {} do
			local a, b = h.x - h.w / 2, h.x + h.w / 2
			if a > x then
				panels(x, a)
				paper(x, a, dado, H)
			end
			if h.y0 >= dado - 1.5 then
				panels(a, b)
				paper(a, b, dado, h.y0)
			end
			if h.y1 < dado then -- a small hole in the skirting: panel above it
				p("paint"):box(v3(h.w, dado - h.y1, 0.9), 0.02, cf(h.x, (dado + h.y1) / 2, 0.44), style.panel)
				p("paint"):box(v3(h.w, 1.2, 1.5), 0.4, cf(h.x, dado, -0.4), style.rail)
				if h.y1 < 4.6 then
					p("paint"):box(v3(h.w, 4.6 - h.y1, 0.9), 0.05, cf(h.x, (4.6 + h.y1) / 2, -0.3), style.rail)
				end
			end
			paper(a, b, math.max(h.y1, dado), H)
			x = b
		end
		panels(x, len / 2)
		paper(x, len / 2, dado, H)
		-- cornice
		for i, q in { { 1.6, 0.8 }, { 1.4, 1.7 }, { 1.2, 2.7 } } do
			p("paint"):box(v3(len, q[1], q[2]), 0.4, cf(0, H - 4.8 + i * 1.4, -q[2] / 2 + 0.3), style.rail)
		end
		p("paint"):box(v3(len, 0.7, 0.6), 0.24, cf(0, H - 9, -0.1), style.rail)
	end
end

-- a window with eight panes, frost and snow on the bars. Stands on its sill, w wide, h high
function Walls.window(w: number, h: number): (Pen) -> ()
	return function(p: Pen)
		local c = rgb(236, 226, 206)
		p("glow"):box(v3(w, h, 0.2), 0, cf(0, h / 2, 0.9), rgb(26, 34, 62))
		-- hills and a moon outside
		p("glow"):lathe(
			{ v2(0, 0.1), v2(w * 0.09, 0) },
			24,
			cf(w * 0.22, h * 0.74, 0.74) * ang(-pi / 2, 0, 0),
			rgb(150, 164, 206)
		)
		for i = 0, 26 do
			local x, y = (i * 0.618 % 1 - 0.5) * w * 0.94, (0.42 + (i * 0.371 % 1) * 0.54) * h
			p("glow"):box(v3(0.16, 0.16, 0.1), 0, cf(x, y, 0.78), rgb(160, 176, 230))
		end
		for i, q in { { -0.3, 0.5, 0.34, 34 }, { 0.26, 0.56, 0.28, 26 }, { 0, 0.7, 0.18, 44 } } do
			p("glow"):blob(
				v3(w * q[2] * 1.5, h * q[3] * 1.8, 0.06),
				2,
				cf(q[1] * w, 0, 0.72 - i * 0.03),
				rgb(q[4] + 4, q[4] + 16, q[4] + 44)
			)
		end
		for i = -3, 3 do -- firs
			local x = i * w * 0.14 + (i % 2)
			local s = 1 + (i * 7 % 3) * 0.3
			for k = 0, 2 do
				p("glow"):extrude(
					{ v2(1.7 * s, k * 1.7 * s), v2(0, k * 1.7 * s + 3 * s), v2(-1.7 * s, k * 1.7 * s) },
					0.04,
					0.01,
					cf(x, h * 0.15, 0.6),
					rgb(16, 24, 44)
				)
			end
		end
		for _, s in { -1, 1 } do
			p("paint"):box(v3(2.4, h + 2.4, 2.2), 0.3, cf(s * (w / 2 + 0.6), h / 2, -0.2), c)
			p("paint"):box(v3(0.9, h + 1, 1), 0.2, cf(s * (w / 2 + 2), h / 2, -0.5), c)
		end
		p("paint"):box(v3(w + 4.4, 2.4, 2.4), 0.3, cf(0, h + 0.8, -0.3), c)
		p("paint"):box(v3(w + 6, 1.1, 4.4), 0.3, cf(0, -0.5, -1.2), c)
		p("paint"):box(v3(w + 5, 1.6, 1.8), 0.3, cf(0, -1.7, -0.3), c)
		for i = 1, 3 do
			p("paint"):box(v3(if i == 2 then 1.3 else 0.6, h, 0.9), 0.12, cf((i / 4 - 0.5) * w, h / 2, 0.2), c)
		end
		for i = 1, 2 do
			p("paint"):box(v3(w, 0.6, 0.9), 0.12, cf(0, i / 3 * h, 0.2), c)
		end
		-- snow in the corners
		for i = 0, 3 do
			for k = 0, 2 do
				local x = (i / 4 - 0.5) * w + w / 8
				p("china"):blob(
					v3(w / 4.2, 1.6 + (i * 3 + k) % 3 * 0.5, 0.7),
					2,
					cf(x, k / 3 * h + 0.5, 0.5),
					rgb(200, 214, 246)
				)
			end
		end
	end
end
-- one side of a curtain with a tie. h high, its rail end at the origin top; s = -1 left, 1 right
function Walls.curtain(w: number, h: number, s: number, c: Color3): (Pen) -> ()
	return function(p: Pen)
		p("velvet"):sheet(w, h, 44, 22, function(x: number, z: number): (number, Color3?)
			local fold = sin(x * 2.5 + sin(z * 0.12) * 0.6) * 0.7 + sin(x * 5.3 + 1) * 0.2
			return fold, c
		end, cf(0, -h / 2, 0) * ang(-pi / 2, 0, 0), true)
		-- drawn together at the tie
		for i, q in p("velvet").p do
			local t = math.clamp(-q.Y / h, 0, 1)
			local pull = math.exp(-((t - 0.62) / 0.24) ^ 2) * 0.62
			local x = q.X + (s * w / 2 - q.X) * pull
			p("velvet").p[i] = v3(x, q.Y, q.Z * (1 - pull * 0.3) - pull * 1.2)
		end
		local tie = {}
		for i = 0, 10 do
			local a = i / 10 * pi
			table.insert(
				tie,
				v3(s * (w / 2 - 0.2) - s * (1 - cos(a)) * w * 0.24, -h * 0.62 - sin(a) * 0.6, -2.4 - sin(a) * 1.2)
			)
		end
		p("brass"):tube(tie, 0.36, 8, rgb(255, 255, 255))
		p("paint"):tube({ v3(s * w * 0.3, -h * 0.63, -3.4), v3(s * w * 0.3, -h * 0.76, -3.2) }, function(t: number)
			return 0.3 + t * 0.6
		end, 8, rgb(226, 162, 58))
	end
end
function Walls.rod(w: number): (Pen) -> ()
	return function(p: Pen)
		local white = rgb(255, 255, 255)
		p("brass"):tube({ v3(-w / 2, 0, 0), v3(w / 2, 0, 0) }, 0.6, 12, white)
		for _, s in { -1, 1 } do
			p("brass"):blob(v3(2.4, 2.4, 2.4), 2, cf(s * (w / 2 + 0.6), 0, 0), white)
		end
		for i = 0, 17 do
			local x = (i / 17 - 0.5) * (w - 2)
			if math.abs(x) > w * 0.24 then
				p("brass"):lathe(
					{ v2(0.86, -0.2), v2(1, 0), v2(0.86, 0.2) },
					14,
					cf(x, 0, 0) * ang(0, 0, pi / 2),
					white
				)
			end
		end
	end
end

function Walls.floor(kind: string, w: number, d: number): (Pen) -> ()
	return function(p: Pen)
		p(kind):box(v3(w, 4, d), 0.01, cf(0, -2, 0), rgb(255, 255, 255))
	end
end
function Walls.ceiling(w: number, d: number, plaster: Color3, beam: Color3?): (Pen) -> ()
	return function(p: Pen)
		p("wall"):box(v3(w, 3, d), 0.01, cf(0, 1.5, 0), plaster)
		if beam then
			local n = math.round(w / 40)
			for i = 1, n - 1 do
				p("fine"):box(v3(6, 4.4, d), 0.5, cf((i / n - 0.5) * w, -2, 0), beam)
			end
			for _, s in { -1, 1 } do
				p("fine"):box(v3(w, 3.6, 5), 0.5, cf(0, -1.6, s * d * 0.2), beam)
			end
		end
	end
end

-- the fireplace: 56 wide, 40 high, 13 deep. Its foot in the middle of the wall is the origin, the fire looks to +z
function Walls.fireplace(p: Pen)
	local soot, stone = rgb(120, 62, 48), rgb(206, 194, 178)
	local W, H, D = 56, 40, 13
	local ow, oh = 15.5, 21 -- half the opening, its height
	for _, s in { -1, 1 } do
		p("brick"):box(v3(W / 2 - ow, H, D), 0.3, cf(s * (W / 2 + ow) / 2, H / 2, D / 2), rgb(206, 118, 92))
	end
	p("brick"):box(v3(ow * 2, H - oh, D), 0.3, cf(0, (H + oh) / 2, D / 2), rgb(206, 118, 92))
	-- inside
	p("brick#in"):box(v3(ow * 2, oh, 1), 0.02, cf(0, oh / 2, 0.6), soot)
	p("brick#in"):box(v3(ow * 2, 0.8, D), 0.02, cf(0, 0.4, D / 2), soot)
	-- stones around the opening
	for i = 0, 10 do
		local a = i / 10 * pi
		local at = cf(cos(a) * (ow + 1.4), oh - 6 + sin(a) * 7.6, D + 0.2)
		p("stone"):box(v3(4.4, 3.5, 1.6), 0.4, at * ang(0, 0, a), dim(stone, 0.86 + (i * 3 % 4) * 0.06))
	end
	for _, s in { -1, 1 } do
		for i = 0, 3 do
			p("stone"):box(
				v3(3.8 + (i % 2) * 0.8, 3.6, 1.6),
				0.4,
				cf(s * (ow + 1.5), 1.9 + i * 3.7, D + 0.2),
				dim(stone, 0.84 + (i * 3 % 4) * 0.06)
			)
		end
		-- a corner filled so that the opening is an arch
		p("brick"):box(
			v3(3.6, 5, D - 1),
			0.2,
			cf(s * (ow - 1.4), oh - 1.6, D / 2 + 0.4) * ang(0, 0, s * 0.5),
			rgb(206, 118, 92)
		)
	end
	-- mantelpiece
	p("fine"):box(v3(64, 2.6, 17), 0.5, cf(0, H + 1.3, 8.2), rgb(150, 88, 52))
	p("fine"):box(v3(60, 1.6, 15), 0.4, cf(0, H - 0.7, 7.6), rgb(150, 88, 52))
	for _, s in { -1, 0, 1 } do
		p("fine"):box(v3(2.6, 4, 3), 0.6, cf(s * 25, H - 3, D + 1), rgb(150, 88, 52))
	end
	-- the breast above
	p("wall"):box(v3(32, 84 - 42, 10), 0.3, cf(0, 63, 5), rgb(226, 206, 176))
	-- hearth
	for ix = -2, 2 do
		p("stone"):box(
			v3(12.6, 1.2, 7.8),
			0.24,
			cf(ix * 12.8, 0.6, D + 4),
			dim(rgb(126, 122, 134), 0.86 + (ix * 3 % 4) * 0.07)
		)
	end
	-- grate and logs
	for i = -3, 3 do
		p("ink"):tube({ v3(i * 3, 1.2, D - 2), v3(i * 3, 4.6, D - 1.4) }, 0.3, 6, rgb(40, 36, 42))
	end
	p("ink"):tube({ v3(-11, 3.6, D - 1.6), v3(11, 3.6, D - 1.6) }, 0.3, 6, rgb(40, 36, 42))
	for i, q in
		{
			{ -4, 3, 7.4, 0.12, 0.2 },
			{ 4, 3.1, 7.6, -0.16, -0.15 },
			{ 0, 5.6, 7, 0.06, 0.5 },
			{ 1, 3, 9.6, 0.02, 0.04 },
		}
	do
		local at = cf(q[1], q[2], q[3]) * ang(0, q[5], q[4])
		p("wood"):tube({ at * v3(-8, 0, 0), at * v3(0, 0.3, 0), at * v3(8, 0, 0) }, 1.5 - i * 0.12, 10, rgb(74, 46, 38))
		for _, s in { -1, 1 } do
			p("wood"):lathe(
				{ v2(0, 0.1), v2(1.2, 0) },
				10,
				at * cf(s * 8.02, 0, 0) * ang(0, 0, -s * pi / 2),
				rgb(206, 148, 92)
			)
		end
		p("glow"):tube({ at * v3(-5, -1.1, 0.4), at * v3(5, -1.1, 0.4) }, 0.6, 7, rgb(255, 96, 32))
	end
	for i = 0, 26 do
		local a = i * 2.4
		p("glow"):blob(
			v3(1.2, 0.7, 1.1),
			0,
			cf(sin(a) * 10 * (i / 26) ^ 0.5, 1.2, 7 + cos(a) * 3.6),
			if i % 3 == 0 then rgb(255, 150, 50) else rgb(200, 44, 20)
		)
	end
end

-- a knitted stocking on a nail, 9 long, its loop at the origin
function Walls.stocking(c: Color3, top: Color3): (Pen) -> ()
	return function(p: Pen)
		p("bigknit"):tube(
			Make.Mesh.curve({ v3(0, -1.4, 0), v3(0, -5, 0), v3(0, -7.4, 0.3), v3(0, -9, 1.6), v3(0, -9.3, 3.8) }, 5),
			function(t: number)
				return if t > 0.92 then 1 else 1.6 - 0.1 * sin(t * 3)
			end,
			14,
			c
		)
		p("bigknit#top"):lathe(
			{ v2(1.6, -2.6), v2(2.05, -2.5), v2(2.05, -0.4), v2(1.7, -0.3), v2(1.3, -0.5), v2(1.2, -1.4) },
			16,
			nil,
			top
		)
		p("bigknit#top"):blob(v3(2.4, 2.4, 2.6), 2, cf(0, -9.2, 4), top)
		p("paint"):tube({ v3(0, -0.6, 1.6), v3(0, 0.4, 1), v3(0, 0.1, 0.4) }, 0.16, 5, top)
	end
end
-- a garland of fir with bulbs, hung between two points
function Walls.garland(a: Vector3, b: Vector3, sag: number, n: number): (Pen) -> ()
	return function(p: Pen)
		local line = Make.hang(a, b, sag, n)
		for i, q in line do
			local d = (line[math.min(i + 1, #line)] - line[math.max(i - 1, 1)]).Unit
			for k = 0, 6 do
				local t = i * 1.9 + k * 0.9
				local out = (v3(0, sin(t), cos(t)) + d * 0.7).Unit
				p("leaf"):tube({ q, q + out * 1.7 }, function(u: number)
					return 0.24 * (1 - u * 0.8)
				end, 4, dim(rgb(52, 112, 74), 0.7 + (k * i % 5) * 0.12))
			end
			if i % 4 == 2 then
				p("glow"):blob(v3(0.9, 1.3, 0.9), 1, cf(q + v3(0, -0.9, 0.9)), rgb(236, 132, 66))
			elseif i % 4 == 0 then
				p("ink"):blob(v3(1.1, 1.1, 1.1), 1, cf(q + v3(0, -0.6, 1)), rgb(196, 40, 44))
			end
		end
	end
end

-- a picture in a gold frame
function Walls.picture(cell: number, w: number, h: number): (Pen) -> ()
	return function(p: Pen)
		Make.card(p("print"), cell, w, h, cf(0, 0, -0.5))
		for _, s in { -1, 1 } do
			p("brass"):box(v3(1.4, h + 2.6, 1.4), 0.4, cf(s * (w / 2 + 0.6), 0, -0.5), rgb(255, 255, 255))
			p("brass"):box(v3(w + 2.6, 1.4, 1.4), 0.4, cf(0, s * (h / 2 + 0.6), -0.5), rgb(255, 255, 255))
		end
	end
end

return Walls
