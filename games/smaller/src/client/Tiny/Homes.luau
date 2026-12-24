--!strict
-- The houses of the tiny town, from what falls behind a wall: matchboxes, thimbles, books, cotton reels, tins, a teapot.
-- Every drawing stands on its origin with the door to -z. A person there is 1.7 high.
--   Homes.kinds[i] = { name, draw, wide }     how much room it needs
local Make = require(script.Parent.Parent.Kit.Make)

local Homes = {}
type Pen = Make.Pen
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local rgb, dim = Color3.fromRGB, Make.dim
local pi, sin, cos = math.pi, math.sin, math.cos

local CREAM, INK, OAK, PINE = rgb(246, 232, 202), rgb(48, 38, 46), rgb(134, 84, 50), rgb(222, 178, 118)
local RED, GREEN, BLUE = rgb(190, 58, 48), rgb(66, 122, 92), rgb(52, 98, 140)
local MUSTARD, ROSE, PETROL = rgb(226, 162, 58), rgb(222, 132, 116), rgb(34, 92, 98)
local WARM = rgb(255, 186, 92)
Homes.WARM = WARM

-- a lit window with bars and a sill. at: the middle on the wall, looking outwards (-z)
local function window(p: Pen, w: number, h: number, at: CFrame, frame: Color3?, round: boolean?)
	local f = frame or CREAM
	if round then
		p("glow"):lathe({ v2(0, 0.05), v2(w / 2, 0) }, 14, at * ang(-pi / 2, 0, 0), WARM)
		local ring = {}
		for i = 0, 14 do
			local a = i / 14 * 2 * pi
			ring[i + 1] = at * v3(cos(a) * w / 2, sin(a) * w / 2, -0.08)
		end
		p("wood"):tube(ring, 0.15, 6, f)
		p("wood"):box(v3(0.12, w, 0.14), 0.02, at * cf(0, 0, -0.1), f)
		p("wood"):box(v3(w, 0.12, 0.14), 0.02, at * cf(0, 0, -0.1), f)
		return
	end
	p("glow"):box(v3(w, h, 0.1), 0.02, at, WARM)
	for _, s in { -1, 1 } do
		p("wood"):box(v3(0.2, h + 0.34, 0.26), 0.06, at * cf(s * w / 2, 0, -0.08), f)
		p("wood"):box(v3(w + 0.3, 0.2, 0.26), 0.06, at * cf(0, s * h / 2, -0.08), f)
	end
	p("wood"):box(v3(0.12, h, 0.16), 0.02, at * cf(0, 0, -0.1), f)
	p("wood"):box(v3(w, 0.12, 0.16), 0.02, at * cf(0, h * 0.1, -0.1), f)
	p("wood"):box(v3(w + 0.6, 0.16, 0.5), 0.05, at * cf(0, -h / 2 - 0.14, -0.2), f)
end
Homes.window = window
-- a flower box of moss and pin heads
local function flowers(p: Pen, w: number, at: CFrame, c: Color3)
	p("wood"):box(v3(w, 0.42, 0.5), 0.08, at * cf(0, 0, -0.3), OAK)
	for i = 0, math.floor(w / 0.3) do
		local x = -w / 2 + 0.15 + i * 0.3
		p("leaf"):blob(v3(0.4, 0.4, 0.42), 1, at * cf(x, 0.26, -0.3), dim(GREEN, 0.7 + (i % 3) * 0.16))
		if i % 2 == 0 then
			p("paint"):blob(v3(0.24, 0.24, 0.24), 1, at * cf(x + 0.06, 0.52, -0.38), c)
		end
	end
end
local function door(p: Pen, at: CFrame, c: Color3)
	-- arched, three boards, a pin head for a knob, a button for a step
	local arch = {}
	for i = 0, 8 do
		local a = i / 8 * pi
		table.insert(arch, v2(cos(a) * 0.86, 1.75 + sin(a) * 0.7))
	end
	table.insert(arch, v2(-0.86, 0))
	table.insert(arch, v2(0.86, 0))
	p("wood"):extrude(arch, 0.24, 0.05, at * cf(0, 0.1, 0), c)
	local frame = {}
	for i = 0, 8 do
		local a = i / 8 * pi
		table.insert(frame, at * v3(cos(a) * 0.95, 1.85 + sin(a) * 0.8, -0.1))
	end
	table.insert(frame, 1, at * v3(0.95, 0, -0.1))
	table.insert(frame, at * v3(-0.95, 0, -0.1))
	p("wood"):tube(frame, 0.15, 6, PINE)
	for _, x in { -0.3, 0.3 } do
		p("wood"):box(v3(0.05, 2, 0.05), 0.01, at * cf(x, 1.1, -0.13), dim(c, 0.5))
	end
	p("glow"):blob(v3(0.42, 0.42, 0.1), 1, at * cf(0, 1.85, -0.13), WARM)
	p("brass"):blob(v3(0.2, 0.2, 0.2), 1, at * cf(-0.55, 1.1, -0.2))
	p("paint"):lathe(
		{ v2(1.3, 0), v2(1.3, 0.16), v2(1.1, 0.24), v2(0.9, 0.18), v2(0, 0.18) },
		16,
		at * cf(0, 0, -0.9),
		MUSTARD
	)
	-- a little lamp above it
	p("brass"):tube({
		at * v3(1.3, 2.5, 0),
		at * v3(1.3, 2.7, -0.4),
		at * v3(1.3, 2.4, -0.6),
	}, 0.06, 5)
	p("glow"):blob(v3(0.36, 0.46, 0.36), 1, at * cf(1.3, 2.15, -0.6), WARM)
end
-- a slab of roof made of a folded card, with a thread along the ridge
local function gable(p: Pen, w: number, d: number, rise: number, at: CFrame, c: Color3, over: number?)
	local o = over or 0.7
	local half = d / 2 + o
	local long = math.sqrt(half * half + rise * rise)
	local tilt = math.atan2(rise, half)
	for _, s in { -1, 1 } do
		local at2 = at * cf(0, rise / 2, s * half / 2) * ang(s * tilt, 0, 0)
		p("paper"):box(v3(w + o * 2, 0.34, long), 0.08, at2, c)
		-- ribs, like the inside of a cardboard box
		for i = 0, math.floor((w + o * 2) / 0.8) do
			p("paper"):box(v3(0.26, 0.2, long - 0.1), 0.04, at2 * cf(-w / 2 - o + 0.3 + i * 0.8, 0.2, 0), dim(c, 0.86))
		end
	end
	p("cloth"):tube({
		at * v3(-w / 2 - o - 0.1, rise + 0.2, 0),
		at * v3(w / 2 + o + 0.1, rise + 0.2, 0),
	}, 0.24, 7, CREAM)
end
-- walls under a gable: the triangle at both ends
local function gables(p: Pen, w: number, d: number, rise: number, at: CFrame, c: Color3)
	for _, s in { -1, 1 } do
		p("paper"):extrude(
			{ v2(d / 2, 0), v2(0, rise), v2(-d / 2, 0) },
			0.3,
			0.03,
			at * cf(s * (w / 2 - 0.15), 0, 0) * ang(0, pi / 2, 0),
			c
		)
	end
end
local function chimney(p: Pen, at: CFrame, c: Color3)
	-- a cotton reel, as small as they come
	p("wood"):lathe({ v2(0.6, 0), v2(0.6, 0.24), v2(0.36, 0.34) }, 12, at, PINE)
	p("cloth"):lathe(
		{ v2(0.44, 0.3), v2(0.48, 0.5), v2(0.44, 0.7), v2(0.48, 0.9), v2(0.44, 1.1), v2(0.48, 1.3), v2(0.4, 1.5) },
		12,
		at,
		c
	)
	p("wood"):lathe({ v2(0.36, 1.45), v2(0.6, 1.58), v2(0.6, 1.8), v2(0.3, 1.8), v2(0.3, 1.5) }, 12, at, PINE)
end

-- two matchboxes on top of each other
local function match(wall: Color3, roof: Color3, print1: number, print2: number): (Pen) -> ()
	return function(p: Pen)
		p("paper"):box(v3(9, 4.6, 6), 0.08, cf(0, 2.3, 0), wall)
		for _, s in { -1, 1 } do -- the striking side
			p("paper"):box(v3(0.1, 3.4, 5.2), 0.02, cf(s * 4.5, 2.3, 0), rgb(92, 52, 44))
			-- the drawer looks out a little
			p("paper"):box(v3(0.5, 4, 5.6), 0.05, cf(s * 4.6, 2.35, 0), dim(CREAM, 0.92))
		end
		Make.card(p("print"), print1, 3.6, 3.6, cf(2.5, 2.4, -3.03))
		door(p, cf(-1.2, 0, -3.05), roof)
		window(p, 1.2, 1.5, cf(-3.4, 2.7, -3.02))
		local up = cf(0.4, 4.6, 0.1) * ang(0, 0.09, 0)
		p("paper"):box(v3(7.6, 4, 5.2), 0.08, up * cf(0, 2, 0), dim(wall, 1.12))
		Make.card(p("print"), print2, 3.2, 3.2, up * cf(-1.9, 2, -2.63))
		window(p, 1.5, 1.7, up * cf(1.6, 2.1, -2.62))
		flowers(p, 1.9, up * cf(1.6, 0.95, -2.7), ROSE)
		gables(p, 7.6, 5.2, 2.7, up * cf(0, 4, 0), dim(wall, 1.05))
		gable(p, 7.6, 5.2, 2.8, up * cf(0, 3.95, 0), roof)
		chimney(p, up * cf(2.3, 5.4, 1.1), RED)
		window(p, 1, 1, up * cf(3.8, 5, 0) * ang(0, -pi / 2, 0), nil, true)
	end
end

local function thimble(stuff: string, band: Color3): (Pen) -> ()
	return function(p: Pen)
		local m = p(stuff)
		m:lathe({
			v2(3.9, 0),
			v2(3.95, 0.25),
			v2(3.7, 0.5),
			v2(3.6, 1.6),
			v2(3.72, 1.7),
			v2(3.72, 1.95),
			v2(3.55, 2.05),
			v2(3.3, 5),
			v2(3.05, 7.2),
			v2(2.6, 8.4),
			v2(1.7, 9.2),
			v2(0.0005, 9.5),
		}, 28)
		p("cloth"):lathe({ v2(3.66, 0.62), v2(3.8, 0.8), v2(3.8, 1.3), v2(3.62, 1.5) }, 28, nil, band)
		-- the dimples stand out: that catches the light
		for row = 0, 5 do
			local y = 2.6 + row * 0.95
			local r = 3.52 - row * 0.09 - math.max(0, row - 4) * 0.12
			for i = 0, 21 do
				local a = (i + (row % 2) * 0.5) / 22 * 2 * pi
				local front = math.abs(((a + pi / 2 + pi) % (2 * pi)) - pi)
				if not (front < 0.36 and row < 3) then
					m:blob(v3(0.36, 0.36, 0.2), 0, cf(cos(a) * r, y, sin(a) * r) * ang(0, -a - pi / 2, 0))
				end
			end
		end
		door(p, cf(0, 0, -3.72), RED)
		window(p, 1.6, 1.6, cf(sin(0.8) * 3.36, 4.6, -cos(0.8) * 3.36) * ang(0, -0.8, 0), PINE, true)
		window(p, 1.6, 1.6, cf(-sin(0.8) * 3.36, 5.2, -cos(0.8) * 3.36) * ang(0, 0.8, 0), PINE, true)
		window(p, 1.5, 1.5, cf(0, 6.4, -3.2), PINE, true)
		-- a pin with a red head for a flag pole
		p("silver"):tube({ v3(0, 9.2, 0), v3(0.2, 13, 0) }, 0.09, 6)
		p("ink"):blob(v3(0.9, 0.9, 0.9), 2, cf(0.2, 13.3, 0), RED)
		p("cloth"):sheet(2.4, 1.3, 8, 2, function(x: number): (number, Color3?)
			return sin(x * 3) * 0.16, band
		end, cf(1.4, 12.2, 0) * ang(pi / 2, 0, 0), true)
	end
end

local COVERS = { RED, PETROL, MUSTARD, rgb(112, 66, 92), GREEN, BLUE, rgb(150, 76, 50) }
Homes.COVERS = COVERS
-- a book lying down: its back to -z
local function book(p: Pen, w: number, h: number, d: number, at: CFrame, c: Color3)
	p("paper"):box(v3(w - 0.5, h - 0.5, d - 0.6), 0.05, at * cf(0, h / 2, 0.05), rgb(236, 220, 184))
	for _, y in { 0.16, h - 0.16 } do
		p("cloth"):box(v3(w, 0.32, d), 0.1, at * cf(0, y, 0), c)
	end
	local round = {}
	for i = 0, 6 do
		local a = i / 6 * pi
		table.insert(round, v2(-cos(a) * h / 2, sin(a) * 0.5))
	end
	p("cloth"):extrude(
		round,
		w,
		0.05,
		at * cf(0, h / 2, -d / 2 + 0.05) * ang(0, pi / 2, 0) * ang(0, 0, 0) * ang(0, 0, pi / 2),
		c
	)
	for _, k in { -0.4, -0.3, 0.3, 0.4 } do
		p("brass"):box(v3(0.16, h * 0.96, 0.1), 0.03, at * cf(k * w, h / 2, -d / 2 - 0.42))
	end
end
Homes.book = book
local function books(a: number, roof: Color3, print1: number): (Pen) -> ()
	return function(p: Pen)
		book(p, 9, 1.5, 7, cf(0, 0, 0) * ang(0, 0.03, 0), COVERS[a % 7 + 1])
		book(p, 8.4, 1.3, 6.6, cf(0.2, 1.5, 0) * ang(0, -0.05, 0), COVERS[(a + 2) % 7 + 1])
		book(p, 8.8, 1.6, 6.8, cf(-0.1, 2.8, 0), COVERS[(a + 4) % 7 + 1])
		door(p, cf(-1.8, 0, -4.05), CREAM)
		window(p, 2.2, 1.9, cf(1.9, 2.2, -4.06))
		-- upstairs: walls of card, an open book for a roof
		local up = cf(0, 4.4, 0.2)
		p("paper"):box(v3(7, 2.4, 5), 0.06, up * cf(0, 1.2, 0), dim(CREAM, 0.94))
		window(p, 1.3, 1.5, up * cf(-1.9, 1.25, -2.52), OAK)
		window(p, 1.3, 1.5, up * cf(1.9, 1.25, -2.52), OAK)
		Make.card(p("print"), print1, 1.5, 1.7, up * cf(0, 1.3, -2.53))
		gables(p, 7, 5, 3, up * cf(0, 2.4, 0), dim(CREAM, 0.9))
		for _, s in { -1, 1 } do
			local half, rise = 3.6, 3.3
			local long = math.sqrt(half * half + rise * rise)
			local at = up * cf(0, 2.3 + rise / 2, s * half / 2) * ang(s * math.atan2(rise, half), 0, 0)
			p("cloth"):box(v3(9.4, 0.26, long + 0.3), 0.08, at * cf(0, 0.5, 0), roof)
			p("paper"):box(v3(8.9, 0.6, long), 0.08, at * cf(0, 0.1, 0), rgb(238, 224, 190))
			for i = -3, 3 do
				p("paper"):box(v3(9, 0.03, long - 0.02), 0.01, at * cf(0, i * 0.08 + 0.1, 0.03), rgb(200, 182, 146))
			end
		end
		p("cloth"):tube({ up * v3(-4.8, 6.2, 0), up * v3(4.8, 6.2, 0) }, 0.42, 8, roof)
		chimney(p, up * cf(-2.4, 4.3, 1.4), GREEN)
	end
end

local function reel(p: Pen, r: number, h: number, at: CFrame, c: Color3)
	p("wood"):lathe(
		{ v2(r, 0), v2(r + 0.1, 0.12), v2(r + 0.1, 0.5), v2(r - 0.1, 0.66), v2(r * 0.8, 0.8) },
		24,
		at,
		PINE
	)
	local prof = {}
	local n = math.floor((h - 1.4) / 0.2)
	for i = 0, n do
		local t = i / n
		local belly = r * 0.8 + sin(t * pi) * 0.22
		table.insert(prof, v2(belly + (i % 2) * 0.09, 0.7 + t * (h - 1.4)))
	end
	p("cloth"):lathe(prof, 24, at, c)
	p("wood"):lathe(
		{ v2(r * 0.8, h - 0.8), v2(r - 0.1, h - 0.66), v2(r + 0.1, h - 0.5), v2(r + 0.1, h - 0.12), v2(r, h), v2(0, h) },
		24,
		at,
		PINE
	)
end
Homes.reel = reel
-- the scales of an acorn cup
local function acorn(p: Pen, r: number, h: number, at: CFrame)
	local c = rgb(150, 100, 58)
	p("wood"):lathe({
		v2(r * 0.94, -0.3),
		v2(r, 0),
		v2(r * 0.96, h * 0.3),
		v2(r * 0.76, h * 0.62),
		v2(r * 0.4, h * 0.9),
		v2(0.0005, h),
	}, 24, at, dim(c, 0.7))
	for row = 0, 5 do
		local t = row / 6
		local rr = r * math.sqrt(1 - (t * 0.96) ^ 2) + 0.04
		local n = math.max(6, math.round(rr * 5.4))
		for i = 0, n - 1 do
			local a = (i + (row % 2) * 0.5) / n * 2 * pi
			p("wood"):blob(
				v3(0.95, 0.75, 0.5),
				0,
				at * cf(cos(a) * rr, h * t * 0.94 + 0.1, sin(a) * rr) * ang(0, -a - pi / 2, 0) * ang(-t * 1.2, 0, 0),
				dim(c, 0.85 + ((i * 7 + row * 3) % 5) * 0.07)
			)
		end
	end
	p("wood"):tube({ at * v3(0, h - 0.1, 0), at * v3(0.1, h + 0.7, 0), at * v3(0.5, h + 1.3, 0.1) }, function(t: number)
		return 0.3 - t * 0.1
	end, 7, dim(c, 0.7))
end
Homes.acorn = acorn
local function reels(c: { Color3 }): (Pen) -> ()
	return function(p: Pen)
		local y = 0
		for i, col in c do
			local r = 3.5 - i * 0.22
			local h = 4.6 - i * 0.2
			reel(p, r, h, cf((i % 2 - 0.5) * 0.24, y, 0), col)
			if i > 1 then
				window(p, 1.2, 1.5, cf(0.1, y + h / 2, -r * 0.8 - 0.26))
				window(
					p,
					1,
					1.3,
					cf(sin(1.1) * (r * 0.8 + 0.24), y + h / 2, -cos(1.1) * (r * 0.8 + 0.24)) * ang(0, -1.1, 0)
				)
			end
			y += h
		end
		door(p, cf(0, 0.1, -3), MUSTARD)
		acorn(p, 3.4, 3, cf(0, y + 0.3, 0))
	end
end

local function tin(c: Color3): (Pen) -> ()
	return function(p: Pen)
		p("paint"):lathe({ v2(4.1, 0), v2(4.2, 0.12), v2(4.1, 0.3), v2(4.1, 7.8), v2(4, 7.9) }, 32, nil, c)
		Make.band(p("print"), 13, 4.13, 0.9, 7.2, 4, CFrame.identity)
		p("brass"):lathe({ v2(4.1, 0), v2(4.3, 0.14), v2(4.1, 0.34) }, 32)
		p("brass"):lathe({
			v2(4.1, 7.6),
			v2(4.4, 7.7),
			v2(4.4, 8.5),
			v2(4.2, 8.7),
			v2(3.6, 8.9),
			v2(3.4, 9.3),
			v2(2.4, 9.9),
			v2(0.8, 10.2),
			v2(0.5, 10.4),
			v2(0.9, 10.8),
			v2(0.7, 11.3),
			v2(0.0005, 11.45),
		}, 32)
		door(p, cf(0, 0, -4.2), RED)
		for i, a in { -0.85, 0.85, 1.7 } do
			window(p, 1.7, 1.7, cf(sin(a) * 4.16, 4.6 + (i % 2) * 0.5, -cos(a) * 4.16) * ang(0, -a, 0), MUSTARD, true)
		end
		window(p, 1.5, 1.5, cf(0, 5.4, -4.2), MUSTARD, true)
	end
end

local function teapot(p: Pen)
	local white, blue = rgb(238, 236, 228), rgb(58, 104, 168)
	local c = p("china")
	c:lathe({
		v2(2.6, 0),
		v2(2.8, 0.2),
		v2(2.7, 0.6),
		v2(4, 1.6),
		v2(5, 3.2),
		v2(5.1, 4.8),
		v2(4.5, 6.4),
		v2(3.3, 7.5),
		v2(2.8, 7.8),
		v2(2.9, 8.1),
	}, 32, nil, white)
	c:lathe({
		v2(3.1, 8),
		v2(2.9, 8.4),
		v2(1.9, 9.2),
		v2(0.7, 9.6),
		v2(0.5, 9.9),
		v2(1, 10.5),
		v2(0.6, 11),
		v2(0.0005, 11.1),
	}, 28, nil, white)
	for _, y in { 1.9, 7.2 } do
		local r = if y < 3 then 4.3 else 3.75
		c:lathe({ v2(r - 0.1, y - 0.15), v2(r + 0.06, y), v2(r - 0.1, y + 0.15) }, 32, nil, blue)
	end
	c:blob(v3(1.3, 1.3, 1.3), 2, cf(0, 10.6, 0), blue)
	local spout = Make.Mesh.curve({ v3(4.4, 3, 0), v3(6.4, 3.8, 0), v3(7, 6, 0), v3(8, 7.6, 0) }, 6)
	c:tube(spout, function(t: number)
		return 1.15 - t * 0.55
	end, 12, white)
	c:tube(Make.Mesh.curve({ v3(-4.3, 6.4, 0), v3(-7, 6.6, 0), v3(-7.2, 3.6, 0), v3(-4.6, 2.4, 0) }, 7), 0.42, 9, white)
	-- painted flowers
	for i = 0, 6 do
		local a = i / 7 * 2 * pi + 0.45
		local y, r = 5 + (i % 2) * 0.7, 5.02 - (i % 2) * 0.14
		if math.abs(((a + pi / 2 + pi) % (2 * pi)) - pi) > 0.5 then
			local at = cf(cos(a) * r, y, sin(a) * r) * ang(0, -a - pi / 2, 0)
			for k = 0, 4 do
				local q = k / 5 * 2 * pi
				c:blob(v3(0.62, 0.62, 0.14), 1, at * cf(cos(q) * 0.42, sin(q) * 0.42, 0), blue)
			end
			c:blob(v3(0.42, 0.42, 0.24), 1, at, MUSTARD)
		end
	end
	door(p, cf(0, 0.5, -3.7) * ang(0.0, 0, 0), blue)
	p("wood"):box(v3(2.4, 2.8, 1.4), 0.2, cf(0, 1.6, -2.9), OAK)
	window(p, 1.7, 1.7, cf(0, 5, -5.06), PINE, true)
	window(p, 1.7, 1.7, cf(sin(0.75) * 5.04, 4.4, -cos(0.75) * 5.04) * ang(0, -0.75, 0), PINE, true)
	window(p, 1.7, 1.7, cf(-sin(0.75) * 5.04, 4.4, -cos(0.75) * 5.04) * ang(0, 0.75, 0), PINE, true)
end

-- a cork with half a walnut on top
local function cork(p: Pen)
	local c = rgb(204, 158, 108)
	p("plaster"):lathe({ v2(2.8, 0), v2(2.9, 0.2), v2(2.75, 4.2), v2(2.6, 4.4) }, 20, nil, c)
	for i = 0, 30 do
		local a, y = i * 2.4, 0.6 + (i * 0.618 % 1) * 3.4
		p("plaster"):blob(
			v3(0.5, 0.22, 0.12),
			0,
			cf(cos(a) * 2.84, y, sin(a) * 2.84) * ang(0, -a - pi / 2, 0),
			dim(c, 0.55)
		)
	end
	local rough = Make.Mesh.rough(0.05, 5, 3)
	p("wood"):blob(v3(7.4, 6, 7), 3, cf(0, 4.4, 0), rgb(176, 126, 76), function(d: Vector3): number
		return (if d.Y < 0 then 1 - math.min(1, -d.Y * 3) * 0.7 else 1)
			* rough(d)
			* (1 + 0.03 * math.max(0, 1 - math.abs(d.X) * 9))
	end)
	door(p, cf(0, 0, -2.85), PETROL)
	window(p, 1, 1.2, cf(sin(1) * 2.84, 2.5, -cos(1) * 2.84) * ang(0, -1, 0))
	window(p, 1.4, 1.4, cf(0, 5.4, -3.42), PINE, true)
	chimney(p, cf(1.7, 6.2, 0.6), BLUE)
end

Homes.kinds = {
	{ name = "match1", draw = match(rgb(230, 196, 132), RED, 3, 2), wide = 9.6 },
	{ name = "reels1", draw = reels({ RED, CREAM, PETROL }), wide = 7.4 },
	{ name = "books1", draw = books(1, RED, 9), wide = 9.6 },
	{ name = "tin1", draw = tin(PETROL), wide = 8.8 },
	{ name = "thimble1", draw = thimble("silver", RED), wide = 8 },
	{ name = "teapot", draw = teapot, wide = 12 },
	{ name = "match2", draw = match(rgb(150, 182, 160), MUSTARD, 1, 7), wide = 9.6 },
	{ name = "cork", draw = cork, wide = 7.4 },
	{ name = "reels2", draw = reels({ MUSTARD, ROSE }), wide = 7.4 },
	{ name = "books2", draw = books(4, PETROL, 10), wide = 9.6 },
	{ name = "thimble2", draw = thimble("brass", BLUE), wide = 8 },
	{ name = "match3", draw = match(rgb(214, 128, 110), BLUE, 8, 5), wide = 9.6 },
} :: { { name: string, draw: (Pen) -> (), wide: number } }
local _ = INK

return Homes
