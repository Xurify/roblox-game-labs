--!strict
--!native
-- Shell: the body of the bus. Painted outside, wooden inside, windows, door, wheels, lamps, and the roof with its
-- luggage rack. Everything is modelled around the origin of BusPlan (floor y = 0, front = -Z).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("BusPlan", 10) :: any) :: any

local Road = script.Parent.Parent.Road
local Mesh = require(Road.Kit.Mesh)
local Carve = require(Road.Kit.Carve)
local Front = require(script.Parent.Front)
local Skin = require(script.Parent.Skin)
local Paints = require(script.Parent.Paints)

local Shell = {}

local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local pi, cos, sin = math.pi, math.cos, math.sin
local C = Paints.colour
local WHITE = Color3.new(1, 1, 1)
local Mat = Enum.Material

Shell.SILL, Shell.HEAD = 3.4, 7.5 -- lower and upper edge of the side windows
local SILL, HEAD = Shell.SILL, Shell.HEAD
local ROWS: { number } = BusPlan.ROW_Z
local HALF = 2.65 -- half a window along the bus

export type Pane = { part: BasePart, fog: { SurfaceGui }, now: number, want: number }
export type Shell = {
	model: Model,
	outer: Skin.Skin,
	inner: Skin.Skin,
	panes: { [string]: Pane }, -- "1L" to "5R", "driver"
	leaves: { { part: BasePart, home: CFrame } }, -- the door: two leaves
	wheels: { { part: BasePart, home: CFrame } },
	lenses: { BasePart },
	tail: { BasePart },
	room: MeshPart?, -- the inside of the walls, for the mirror
}

local function grey(k: number): Color3
	return Color3.new(k, k, k)
end

function Shell.holes(s: Skin.Skin): { [string]: Skin.Hole }
	local out: { [string]: Skin.Hole } = {}
	for row, z in ROWS do
		out[row .. "R"] = { a0 = s:R(z + HALF), a1 = s:R(z - HALF), y0 = SILL, y1 = HEAD, r = 1.05 }
		out[row .. "L"] = { a0 = s:L(z - HALF), a1 = s:L(z + HALF), y0 = SILL, y1 = HEAD, r = 1.05 }
	end
	out.driver = { a0 = s:L(-19.5), a1 = s:L(-15.1), y0 = SILL, y1 = HEAD, r = 1.05 }
	local half = BusPlan.DOOR_WIDTH / 2 + 0.05
	local z = BusPlan.DOOR.Position.Z
	out.door = { a0 = s:R(z + half), a1 = s:R(z - half), y0 = 0, y1 = HEAD, r = 0.9 }
	local p = s.parts
	out.front = { a0 = p[1] + p[2] * 0.2, a1 = p[1] + p[2] + p[3] + p[4] * 0.8, y0 = 3, y1 = HEAD, r = 1.2 }
	out.back = { a0 = s:back(-4.1), a1 = s:back(4.1), y0 = 4.2, y1 = HEAD, r = 1.2 }
	return out
end

local LEVELS = { -0.9, -0.55, -0.2, 0, 0.6, 1.5, 3, 3.4, 4.2, 5.8, 7.5, 7.9 }
local ROOF = { 0.1, 0.22, 0.36, 0.5, 0.64, 0.78, 0.9, 1 }
local function levels(from: number, skip: number?): { number }
	local out = {}
	for _, l in LEVELS do
		if l >= from then
			table.insert(out, l)
		end
	end
	for i, l in ROOF do
		if not skip or i % skip == 0 then
			table.insert(out, Skin.WALL + l)
		end
	end
	return out
end

local function list(holes: { [string]: Skin.Hole }): { Skin.Hole }
	local out = {}
	for _, h in holes do
		table.insert(out, h)
	end
	return out
end

-- How far around from the middle of the back, the same for both halves.
local function halfway(s: Skin.Skin, a: number): number
	local from, to = s:back(0), s:front(0)
	if a >= from then
		return a - from
	elseif a <= to then
		return a + s.total - from
	end
	return from - a
end

local function outside(s: Skin.Skin, holes: { [string]: Skin.Hole }, model: Model)
	local b = Mesh.new()
	local function paint(a: number, v: number): Vector2
		return v2(halfway(s, a) / Paints.OUT_W, 1 - s:up(v) / Paints.OUT_H)
	end
	s:sheet(b, levels(-0.9), list(holes), function(_, v, p)
		local k = 0.96 + math.noise(p.X * 0.3, p.Y * 0.4, p.Z * 0.3) * 0.12
		if v < 0.6 then
			k *= 0.72 + 0.28 * math.clamp((v + 0.9) / 1.5, 0, 1)
		end
		return grey(math.clamp(k, 0, 1))
	end, paint)
	for name, h in holes do
		if name ~= "door" then
			s:corners(b, h, grey(0.97), false, paint)
		end
	end
	local body = Carve.set(b, nil, CFrame.identity, { smooth = 60, name = "Body", material = Mat.SmoothPlastic })
	if body then
		Carve.dress(body, Paints.outside())
		body.Reflectance = 0.02
		body.Parent = model
	end

	-- frames, corners, the belt, the gutter
	local t = Mesh.new()
	for name, h in holes do
		if name == "door" then
			s:corners(t, h, C.teal)
		end
		Carve.sweep(t, s:edge(h), Carve.bar(-0.2, 0.13, -0.4, 0.12, 0.05), C.wood, true)
		if name ~= "door" and name ~= "front" and name ~= "back" then
			-- a little sill and an eyebrow over every window
			for _, e in { { h.y0 - 0.22, 0.16, C.honey }, { h.y1 + 0.24, 0.1, C.mustard } } :: { { any } } do
				local path = {}
				for i = 0, 8 do
					local p, n = s:at(h.a0 - 0.1 + (h.a1 - h.a0 + 0.2) * i / 8, e[1])
					path[i + 1] = { p = p, u = Vector3.yAxis, v = n }
				end
				Carve.sweep(t, path, Carve.bar(-0.07, 0.07, -0.05, e[2], 0.03), e[3])
			end
		end
	end
	local function belt(v: number, u0: number, u1: number, thick: number, color: Color3, skip: boolean)
		local path = {}
		local n = 120
		local door = holes.door
		local from = if skip then door.a1 + 0.2 else 0
		local len = if skip then s.total - (door.a1 - door.a0) - 0.4 else s.total
		for i = 0, if skip then n else n - 1 do
			local p, nn = s:at(from + len * i / n, v)
			path[i + 1] = { p = p, u = Vector3.yAxis, v = nn }
		end
		Carve.sweep(t, path, Carve.bar(u0, u1, -0.08, thick, 0.04), color, not skip)
	end
	belt(2.93, -0.1, 0.1, 0.12, C.brass, true)
	belt(7.98, -0.13, 0.13, 0.24, C.teal, false)
	belt(-0.75, -0.2, 0.2, 0.2, C.dark, false)
	t:shade({ low = 0.8, high = 1.02, under = 0.4, grain = 0.05 })
	Carve.set(t, model, CFrame.identity, { smooth = 40, name = "Trim" })
end

local function inside(s: Skin.Skin, holes: { [string]: Skin.Hole }, model: Model): MeshPart?
	-- walls and ceiling apart: the mirror looks down on a copy of the walls. Both get the same holes, so that their edges
	-- meet point by point and no light shows between them
	local room: MeshPart? = nil
	local all = levels(0)
	local wall = table.find(all, 7.9) or #all
	local function paint(a: number, v: number): Vector2
		return v2(halfway(s, a) / Paints.IN_W, 1 - s:up(v) / Paints.IN_H)
	end
	for i, name in { "Room", "Ceiling" } do
		local b = Mesh.new()
		local some = if i == 1 then table.move(all, 1, wall, 1, {}) else table.move(all, wall, #all, 1, {})
		s:sheet(b, some, list(holes), function(_, v, p)
			-- soft corners: darker at the floor and where the wall meets the ceiling
			local k = 1
			if v < 1.2 then
				k = 0.62 + 0.38 * v / 1.2
			elseif v > 7 and v < 8.2 then
				k = 0.86
			end
			if math.abs(p.Z) > 22 then
				k *= 0.9
			end
			return grey(k)
		end, paint, true)
		if i == 1 then
			-- the round corners of the windows, with the same paint as the wall
			for _, h in holes do
				s:corners(b, h, grey(1), true, paint)
			end
		end
		local part = Carve.set(b, nil, CFrame.identity, { smooth = 60, name = name })
		if part then
			Carve.dress(part, Paints.inside())
			part.Parent = model
			if i == 1 then
				room = part
			end
		end
	end

	local t = Mesh.new()
	for name, h in holes do
		local wide = if name == "front" then 0.2 else 0.17
		Carve.sweep(t, s:edge(h), Carve.bar(-wide - 0.06, 0.14, -0.16, 0.24, 0.05), C.wood, true)
		-- the old sliding pane: a brass bar across the upper third
		if name ~= "door" and name ~= "front" and name ~= "back" then
			local p0, p1 = s:at(h.a0, 6.35), s:at(h.a1, 6.35)
			local out = v3(if p0.X > 0 then 0.2 else -0.2, 0, 0)
			t:tube({ p0 + out, p1 + out }, 0.055, 6, C.brass)
			local mid = (p0 + p1) / 2 + out * 0.3
			t:box(v3(0.12, 0.34, 0.5), 0.05, cf(mid - v3(0, 0.1, 0)), C.brass)
		elseif name == "front" then
			local path = {}
			for i = 0, 6 do
				local p, n = s:at(s:front(0), h.y0 + (h.y1 - h.y0) * i / 6)
				path[i + 1] = { p = p + n * 0.1, u = v3(1, 0, 0), v = n }
			end
			Carve.sweep(t, path, Carve.bar(-0.1, 0.1, -0.12, 0.1, 0.04), C.wood)
		end
	end
	-- ribs from sill to sill over the ceiling, one between every two windows
	local ribs = { ROWS[1] - 3.25 }
	for _, z in ROWS do
		table.insert(ribs, z + 3.25)
	end
	for _, z in ribs do
		local path = {}
		local vs = { 0, 1.5, 3, 4.5, 6, 7.5, 7.9, 8.0, 8.12, 8.26, 8.42, 8.58, 8.74, 8.88 }
		for _, v in vs do
			local p, n = s:at(s:R(z), v)
			table.insert(path, { p = v3(p.X, p.Y, z), u = v3(0, 0, 1), v = v3(n.X, n.Y, 0).Unit })
		end
		for i = #vs, 1, -1 do
			local p, n = s:at(s:L(z), vs[i])
			table.insert(path, { p = v3(p.X, p.Y, z), u = v3(0, 0, 1), v = v3(n.X, n.Y, 0).Unit })
		end
		Carve.sweep(t, path, Carve.bar(-0.24, 0.24, -0.2, 0.05, 0.07), C.wood)
	end
	-- a rail along the wall under the windows, with brass buttons
	for _, side in { "R", "L" } do
		local zs = if side == "R" then { -13.3, 21 } else { -14.9, 21 }
		local path = {}
		for i = 0, 12 do
			local z = zs[1] + (zs[2] - zs[1]) * i / 12
			local p, n = s:at(if side == "R" then s:R(z) else s:L(z), 2.95)
			path[i + 1] = { p = p, u = Vector3.yAxis, v = n }
		end
		Carve.sweep(t, path, Carve.bar(-0.14, 0.14, -0.12, 0.05, 0.05), C.honey)
	end
	t:shade({ low = 0.72, high = 1.04, under = 0.25, grain = 0.12 })
	Carve.set(t, model, CFrame.identity, { smooth = 40, name = "Wood", material = Mat.Wood })
	return room
end

local function glass(s: Skin.Skin, holes: { [string]: Skin.Hole }, model: Model): { [string]: Pane }
	local panes: { [string]: Pane } = {}
	local tint = Color3.fromRGB(190, 214, 255)
	for name, h in holes do
		if name == "door" then
			continue
		elseif name == "front" or name == "back" then
			local b = Mesh.new()
			local n = if name == "front" then 24 else 8
			local rows: { { number } } = {}
			for i = 0, n do
				local a = h.a0 + (h.a1 - h.a0) * i / n
				rows[i + 1] = {}
				for j = 0, 4 do
					local p, out = s:at(a, h.y0 + (h.y1 - h.y0) * j / 4)
					rows[i + 1][j + 1] = b:vert(p - out * 0.2, WHITE)
				end
			end
			for i = 1, n do
				for j = 1, 4 do
					local _, out = s:at(h.a0 + (h.a1 - h.a0) * (i - 0.5) / n, h.y0 + 1)
					Carve.face(b, rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1], out)
				end
			end
			local pane = Carve.set(b, model, CFrame.identity, { smooth = 80, name = "Glass" })
			if pane then
				pane.Transparency = 0.94
				pane.Color = tint
				pane.CastShadow = false
				(pane :: any).DoubleSided = true
			end
		else
			local a, c = s:at(h.a0, h.y0), s:at(h.a1, h.y1)
			local x = if a.X > 0 then 6.74 else -6.74
			local mid = (a + c) / 2
			local p = Carve.part(model, v3(0.05, h.y1 - h.y0, math.abs(a.Z - c.Z)), cf(x, mid.Y, mid.Z), tint)
			p.Name = "Glass"
			p.Transparency = 0.94
			p.CastShadow = false
			panes[name] = { part = p, fog = {}, now = 0, want = 0 }
			for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
				-- a picture that needs no light: breath on a dark window must still be seen, it is a sign
				local gui = Instance.new("SurfaceGui")
				gui.Name = "Breath"
				gui.Face = face
				gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				gui.PixelsPerStud = 40
				gui.LightInfluence = 0.25
				gui.Enabled = false
				gui.MaxDistance = 90
				local image = Instance.new("ImageLabel")
				image.Size = UDim2.fromScale(1, 1)
				image.BackgroundTransparency = 1
				image.ImageColor3 = Color3.fromRGB(196, 206, 226)
				image.ImageTransparency = 1
				(image :: any).ImageContent = Paints.fog()
				image.Parent = gui
				gui.Parent = p
				table.insert(panes[name].fog, gui)
			end
		end
	end
	return panes
end

-- Two narrow leaves that fold together towards the front of the doorway.
local function door(model: Model): { { part: BasePart, home: CFrame } }
	local leaves: { { part: BasePart, home: CFrame } } = {}
	local z = BusPlan.DOOR.Position.Z
	local wide = BusPlan.DOOR_WIDTH / 2 - 0.06
	for i = 1, 2 do
		-- modelled with the hinge at the origin and the leaf running along +Z
		local b = Mesh.new()
		local mid = wide / 2
		local function bar(size: Vector3, y: number, at: number, color: Color3)
			b:box(size, 0.05, cf(0, y, at), color)
		end
		bar(v3(0.22, 7.3, 0.3), 3.72, 0.17, C.teal)
		bar(v3(0.22, 7.3, 0.3), 3.72, wide - 0.17, C.teal)
		bar(v3(0.2, 0.36, wide), 7.2, mid, C.teal)
		bar(v3(0.2, 0.3, wide), 3.1, mid, C.teal)
		bar(v3(0.2, 0.4, wide), 0.26, mid, C.teal)
		bar(v3(0.12, 2.7, wide - 0.3), 1.65, mid, C.mustard)
		bar(v3(0.18, 0.12, wide - 0.5), 1.2, mid, C.cream)
		-- the grab bar
		b:tube({
			v3(-0.1, 2.5, wide - 0.42),
			v3(-0.32, 2.7, wide - 0.42),
			v3(-0.32, 4.6, wide - 0.42),
			v3(-0.1, 4.8, wide - 0.42),
		}, 0.07, 8, C.brass)
		b:shade({ low = 0.8, high = 1.04, under = 0.2, grain = 0.08 })
		local part = b:build({ smooth = 35, name = "Leaf" })
		if part then
			local home = cf(6.72, 0, z - BusPlan.DOOR_WIDTH / 2 + 0.03 + (i - 1) * (wide + 0.03))
			part.CFrame = home * cf(part:GetAttribute("Offset") :: Vector3)
			local pane =
				Carve.part(part, v3(0.05, 3.8, wide - 0.5), home * cf(0, 5.1, mid), Color3.fromRGB(190, 214, 255))
			pane.Transparency = 0.92
			pane.CastShadow = false
			pane.Name = "Pane"
			part.Parent = model
			leaves[i] = { part = part, home = home }
		end
	end
	return leaves
end

local function wheels(model: Model): { { part: BasePart, home: CFrame } }
	local b = Mesh.new()
	local lie = ang(0, 0, -pi / 2)
	b:lathe({
		v2(0.7, -0.42),
		v2(1.35, -0.46),
		v2(1.66, -0.3),
		v2(1.7, 0),
		v2(1.66, 0.3),
		v2(1.35, 0.46),
		v2(1.05, 0.4),
		v2(1, 0.2),
	}, 22, lie, Color3.fromRGB(46, 42, 50))
	b:lathe(
		{ v2(1.02, 0.2), v2(0.95, 0.34), v2(0.6, 0.26), v2(0.5, 0.42), v2(0.3, 0.52), v2(0, 0.56) },
		18,
		lie,
		C.cream
	)
	for i = 1, 6 do
		local t = i / 6 * 2 * pi
		b:lathe({ v2(0.12, 0.2), v2(0.12, 0.4), v2(0, 0.44) }, 8, lie * cf(cos(t) * 0.72, 0, sin(t) * 0.72), C.brass)
	end
	b:shade({ low = 0.85, high = 1, under = 0.1, grain = 0.12 })
	local template = b:build({ smooth = 45, name = "Wheel" })
	local out: { { part: BasePart, home: CFrame } } = {}
	if not template then
		return out
	end
	local fender = Mesh.new()
	for _, z in { -10.6, 13.6 } do
		for _, x in { -1, 1 } do
			local home = cf(7.32 * x, 0.2, z) * ang(0, if x < 0 then pi else 0, 0)
			table.insert(out, { part = Mesh.place(template, home, model) :: BasePart, home = home })
			local path = {}
			for i = 0, 16 do
				local t = pi * (-0.06 + 1.12 * i / 16)
				local d = v3(0, sin(t), cos(t))
				path[i + 1] = { p = v3(6.8 * x, 0.1, z) + d * 2.05, u = d, v = v3(x, 0, 0) }
			end
			Carve.sweep(
				fender,
				path,
				{ v2(-0.05, 0), v2(-0.05, 0.98), v2(0.06, 1.12), v2(0.22, 1.06), v2(0.36, 0.7), v2(0.46, 0) },
				C.teal
			)
		end
	end
	fender:shade({ low = 0.7, high = 1.1, under = 0.4, grain = 0.06 })
	Carve.set(fender, model, CFrame.identity, { smooth = 50, name = "Fenders" })
	return out
end

-- Face, bumpers, lamps, the sign, the step, and what lies on the roof.
local function dressing(model: Model): ({ BasePart }, { BasePart })
	local b = Mesh.new()
	local lenses: { BasePart }, tail: { BasePart } = {}, {}
	local nose = -24.55
	-- eyes: two big round lamps in brass, and small ones under them
	for _, x in { -1, 1 } do
		local at = cf(3.7 * x, 1.75, nose + 0.32) * ang(-pi / 2, 0, 0) * ang(0, 0, 0.12 * x)
		b:lathe({ v2(1.02, -0.5), v2(1.12, 0.1), v2(1.16, 0.34), v2(1.02, 0.46), v2(0.86, 0.36) }, 24, at, C.brass)
		local lens = Mesh.new()
		lens:lathe({ v2(0.9, 0), v2(0.72, 0.2), v2(0.4, 0.32), v2(0, 0.36) }, 20, nil, WHITE)
		local part = Carve.set(lens, model, at * cf(0, 0.3, 0), { smooth = 60, name = "Lens", material = Mat.Neon })
		if part then
			part.Color = Color3.fromRGB(196, 168, 126)
			part.CastShadow = false
			table.insert(lenses, part)
		end
		-- eyelids, a little sleepy
		b:lathe(
			{ v2(1.2, 0.2), v2(1.22, 0.5), v2(1.02, 0.72), v2(0.98, 0.5) },
			24,
			at * cf(0, 0, 0) * ang(-0.32, 0, 0) * cf(0, 0, -0.12),
			C.mustard
		)
	end
	-- a grille that smiles
	for i = 0, 4 do
		local y = 1.9 - i * 0.36
		local half = 1.75 - i * 0.2
		local pts = {}
		for j = 0, 8 do
			local x = (j / 8 * 2 - 1) * half
			pts[j + 1] = v3(x, y + (x / half) ^ 2 * 0.34, nose - 0.02 - 0.05 * cos(x / half))
		end
		b:tube(pts, 0.1, 6, C.brass)
	end
	-- bumpers
	for _, end_ in { -1, 1 } do
		local pts = {}
		for i = 0, 10 do
			local t = i / 10 * 2 - 1
			pts[i + 1] = v3(t * 6.5, -0.35, end_ * (25.15 - math.abs(t) ^ 4 * 2.6))
		end
		b:tube(pts, function(t)
			return 0.3 - math.abs(t - 0.5) * 0.12
		end, 10, C.cream)
	end
	-- the sign over the windscreen: a box with a painted moon, lit from inside
	local sign = cf(0, 8.95, -23.85) * ang(-0.16, 0, 0)
	b:box(v3(5.2, 1.4, 0.7), 0.3, sign, C.teal)
	-- step
	b:box(v3(1.5, 0.22, 5), 0.08, cf(7.7, -0.78, BusPlan.DOOR.Position.Z), C.honey)
	b:box(v3(0.2, 0.9, 4.6), 0.05, cf(6.98, -0.4, BusPlan.DOOR.Position.Z), C.dark)
	-- a side mirror on an arm, left
	b:tube(Mesh.curve({ v3(-6.8, 5.8, -20.2), v3(-7.8, 6.3, -20.9), v3(-8.1, 5.9, -21) }, 4), 0.07, 6, C.brass)
	b:box(v3(0.9, 1.4, 0.24), 0.12, cf(-8.1, 5.1, -21), C.brass)
	-- ladder up the back, spare wheel under it
	for _, x in { 1.9, 3.5 } do
		b:tube(
			Mesh.curve({ v3(x, 0.6, 24.75), v3(x, 7.6, 24.95), v3(x, 10.2, 24.4), v3(x, 11.6, 21.8) }, 5),
			0.09,
			8,
			C.brass
		)
	end
	for i = 0, 8 do
		b:tube({ v3(1.9, 1 + i * 0.95, 24.78 + i * 0.01), v3(3.5, 1 + i * 0.95, 24.78 + i * 0.01) }, 0.07, 6, C.brass)
	end
	b:lathe(
		{ v2(0.8, -0.35), v2(1.4, -0.3), v2(1.55, 0), v2(1.4, 0.32), v2(0.9, 0.36), v2(0.8, 0.2), v2(0, 0.28) },
		20,
		cf(-2.4, 2, 24.7) * ang(pi / 2, 0, 0),
		Color3.fromRGB(58, 52, 60)
	)
	b:shade({ low = 0.82, high = 1.06, under = 0.35, grain = 0.06 })
	Carve.set(b, model, CFrame.identity, { smooth = 45, name = "Dressing", reflectance = 0.03 })

	local face = Carve.part(model, v3(4.5, 0.95, 0.1), sign * cf(0, 0, -0.34), Color3.fromRGB(150, 120, 86), Mat.Neon)
	face.Name = "Sign"
	face.CastShadow = false
	local moon = Mesh.new()
	local outline = {}
	for i = 0, 10 do
		local t = -pi * 0.72 + i / 10 * pi * 1.44
		table.insert(outline, v2(-cos(t) * 0.36, sin(t) * 0.36))
	end
	for i = 9, 1, -1 do
		local t = -pi * 0.72 + i / 10 * pi * 1.44
		table.insert(outline, v2(-cos(t) * 0.27 + 0.16, sin(t) * 0.3))
	end
	local front = sign * cf(0, 0, -0.42)
	for i = 1, 10 do
		-- the crescent as strips, it is not star-convex
		local j, l = 22 - i, 21 - i
		local p = { outline[i], outline[i + 1], outline[math.min(l, 20)], outline[math.min(j, 20)] }
		local ids = {}
		for k, q in p do
			ids[k] = moon:vert(front:PointToWorldSpace(v3(q.X, q.Y, 0)), C.navy)
		end
		Carve.face(moon, ids[1], ids[2], ids[3], ids[4], -Vector3.zAxis)
	end
	for _, p in { v2(-1.4, 0.05), v2(1.3, -0.08), v2(1.85, 0.18), v2(-1.95, -0.12) } do
		local star = {}
		for i = 0, 9 do
			local t = i / 10 * 2 * pi + pi / 2
			local r = if i % 2 == 0 then 0.2 else 0.085
			star[i + 1] = v2(cos(t) * r, sin(t) * r)
		end
		moon:extrude(star, 0.04, 0.01, front * cf(p.X, p.Y, 0), C.navy)
	end
	Carve.set(moon, model, CFrame.identity, { smooth = 0, name = "Moon" })

	-- red lamps at the back, small amber ones along the front of the roof
	for _, x in { -1, 1 } do
		local at = cf(5.1 * x, 1.4, 24.42) * ang(0, 0.42 * x, 0)
		local p = Carve.part(model, v3(0.75, 0.75, 0.3), at, Color3.fromRGB(150, 62, 56), Mat.Neon)
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * 0.8
		p.Name = "Tail"
		p.CastShadow = false
		table.insert(tail, p)
	end
	for i = -1, 1 do
		-- on top of the sign: further back they would show inside, over the mirror
		local p = Carve.part(model, Vector3.one * 0.36, cf(i * 1.6, 9.74, -24.05), C.burn, Mat.Neon)
		p.Shape = Enum.PartType.Ball
		p.Name = "Marker"
		p.CastShadow = false
	end
	return lenses, tail
end

local function roof(model: Model)
	local b = Mesh.new()
	local y = BusPlan.ROOF_Y
	-- slats and a low brass fence
	for i = 0, 10 do
		local x = -4 + i * 0.8
		if math.abs(x) < 1.7 then
			b:box(v3(0.56, 0.16, 29.6), 0.05, cf(x, y - 0.02, 2.4), C.honey)
			b:box(v3(0.56, 0.16, 1), 0.05, cf(x, y - 0.02, 23), C.honey)
		else
			b:box(v3(0.56, 0.16, 35), 0.05, cf(x, y - 0.02 - (math.abs(x) - 1.7) * 0.03, 6), C.honey)
		end
	end
	for _, x in { -4.6, 4.6 } do
		for _, h in { 0.55, 1.15 } do
			b:tube(
				Mesh.curve({
					v3(x * 0.72, y + h, -12.4),
					v3(x, y + h, -10.4),
					v3(x, y + h, 6),
					v3(x, y + h, 23.2),
					v3(x * 0.8, y + h, 24),
				}, 4),
				0.075,
				6,
				C.brass
			)
		end
		for i = 0, 9 do
			b:tube({ v3(x, y - 0.5, -10.2 + i * 3.7), v3(x, y + 1.2, -10.2 + i * 3.7) }, 0.075, 6, C.brass)
		end
	end
	for _, h in { 0.55, 1.15 } do
		b:tube({ v3(-3.3, y + h, -12.4), v3(3.3, y + h, -12.4) }, 0.075, 6, C.brass)
	end
	b:shade({ low = 0.8, high = 1.05, under = 0.3, grain = 0.1 })
	Carve.set(b, model, CFrame.identity, { smooth = 40, name = "Rack", material = Mat.Wood })

	local bags = Mesh.new()
	-- luggage, tied down
	local function case(size: Vector3, at: CFrame, color: Color3, strap: Color3)
		bags:box(size, 0.14, at, color)
		for _, k in { -0.28, 0.28 } do
			bags:box(v3(size.X * 0.09, size.Y + 0.06, size.Z + 0.06), 0.05, at * cf(size.X * k, 0, 0), strap)
		end
		bags:tube(
			Mesh.curve({
				(at * cf(-0.35, size.Y / 2, 0)).Position,
				(at * cf(0, size.Y / 2 + 0.3, 0)).Position,
				(at * cf(0.35, size.Y / 2, 0)).Position,
			}, 4),
			0.06,
			6,
			C.dark
		)
	end
	case(v3(3.4, 1, 2.1), cf(-2.5, y + 0.58, -9.6) * ang(0, 0.1, 0), C.coral, C.dark)
	case(v3(2.6, 0.9, 1.7), cf(-2.4, y + 1.5, -9.4) * ang(0, -0.2, 0), C.seat, C.honey)
	case(v3(2.8, 1.2, 2), cf(1.6, y + 0.68, -10) * ang(0, -0.12, 0), C.mustard, C.dark)
	case(v3(1.7, 0.8, 1.3), cf(1.3, y + 1.66, -9.9) * ang(0, 0.35, 0), C.navy, C.brass)
	-- a rolled carpet and an old bird cage without a bird
	bags:lathe(
		{ v2(0.55, -2), v2(0.6, -1.9), v2(0.6, 1.9), v2(0.55, 2) },
		14,
		cf(-3.7, y + 0.66, -4.6) * ang(pi / 2, 0, 0),
		C.coral
	)
	for i = 0, 7 do
		local t = i / 8 * 2 * pi
		local d = v3(cos(t), 0, sin(t))
		local at = v3(3.4, y + 0.1, -6.9)
		bags:tube(
			Mesh.curve(
				{ at + d * 0.7, at + d * 0.7 + v3(0, 1.2, 0), at + d * 0.4 + v3(0, 1.75, 0), at + v3(0, 1.95, 0) },
				3
			),
			0.035,
			5,
			C.brass
		)
	end
	bags:lathe({ v2(0.8, 0), v2(0.8, 0.16), v2(0, 0.17) }, 16, cf(3.4, y + 0.06, -6.9), C.brass)
	bags:shade({ low = 0.8, high = 1.05, under = 0.3, grain = 0.12 })
	Carve.dress(Carve.set(bags, model, CFrame.identity, { smooth = 40, name = "Luggage", uv = 1.6 }), Paints.weave())

	-- cushions to sit on
	local soft = Mesh.new()
	for i, at in
		{
			cf(-2, y + 0.32, 1.5) * ang(0, 0.2, 0),
			cf(1.9, y + 0.32, 2.4) * ang(0, -0.3, 0),
			cf(-1.7, y + 0.32, 9) * ang(0, -0.15, 0),
			cf(2, y + 0.32, 9.8) * ang(0, 0.25, 0),
		}
	do
		local color = ({ C.coral, C.seat, C.mustard, C.navy })[i]
		Carve.cushion(soft, v3(2.3, 0.7, 2.3), at, color, 3.2)
		soft:lathe({ v2(0.16, 0.3), v2(0.12, 0.39), v2(0, 0.4) }, 8, at, C.cream)
	end
	soft:shade({ low = 0.75, high = 1.08, under = 0.3, grain = 0.12 })
	Carve.dress(Carve.set(soft, model, CFrame.identity, { smooth = 70, name = "Cushions", uv = 2.2 }), Paints.weave())

	-- the hatch: light comes up from the bus, the lid leans back
	local lid = Mesh.new()
	Carve.sweep(lid, {
		{ p = v3(-1.7, y + 0.1, 18.7), u = v3(-0.7, 0, -0.7), v = Vector3.yAxis },
		{ p = v3(1.7, y + 0.1, 18.7), u = v3(0.7, 0, -0.7), v = Vector3.yAxis },
		{ p = v3(1.7, y + 0.1, 22.3), u = v3(0.7, 0, 0.7), v = Vector3.yAxis },
		{ p = v3(-1.7, y + 0.1, 22.3), u = v3(-0.7, 0, 0.7), v = Vector3.yAxis },
	}, Carve.bar(0, 0.3, -0.3, 0.2, 0.06), C.wood, true)
	lid:box(v3(3.7, 0.2, 3.7), 0.08, cf(0, y + 1.7, 23.4) * ang(-1.25, 0, 0), C.honey)
	lid:shade({ low = 0.8, high = 1.05 })
	Carve.set(lid, model, CFrame.identity, { smooth = 35, name = "Hatch", material = Mat.Wood })
	local light = Carve.part(model, v3(3.4, 0.05, 3.6), cf(0, y + 0.02, 20.5), C.burn, Mat.Neon)
	light.Name = "HatchLight"
	light.CastShadow = false
	light.Transparency = 0.25
	-- the chimney of the tea stove
	local pipe = Mesh.new()
	pipe:tube(
		Mesh.curve({ v3(-4.3, y - 0.8, 22), v3(-4.3, y + 1.5, 22), v3(-4.1, y + 2.5, 22), v3(-4.1, y + 3.3, 22) }, 4),
		0.28,
		10,
		C.iron
	)
	pipe:lathe({ v2(0.62, 3.2), v2(0.5, 3.6), v2(0, 4) }, 12, cf(-4.1, y + 0.15, 22), C.brass)
	pipe:shade({ low = 0.8, high = 1.2 })
	Carve.set(pipe, model, CFrame.identity, { smooth = 50, name = "Chimney" })
end

local function solids(model: Model)
	local f = Instance.new("Folder")
	f.Name = "Solids"
	f.Parent = model
	local zd, half = BusPlan.DOOR.Position.Z, BusPlan.DOOR_WIDTH / 2
	local top = BusPlan.ROOF_Y
	Carve.solid(f, v3(14, 1, 48.6), cf(0, -0.5, 0))
	Carve.solid(f, v3(1, 11, 49), cf(-7, 5.5, 0))
	Carve.solid(f, v3(1, 11, zd - half + 24.5), cf(7, 5.5, (-24.5 + zd - half) / 2))
	Carve.solid(f, v3(1, 11, 24.5 - zd - half), cf(7, 5.5, (24.5 + zd + half) / 2))
	Carve.solid(f, v3(1, 3.4, half * 2), cf(7, 9.3, zd))
	Carve.solid(f, v3(14, 11, 1), cf(0, 5.5, -24.4))
	Carve.solid(f, v3(14, 11, 1), cf(0, 5.5, 24.4))
	-- the roof, with a gap for the hatch
	Carve.solid(f, v3(9.4, 0.6, 41.2), cf(0, top - 0.3, -2.1))
	Carve.solid(f, v3(3.2, 0.6, 5), cf(-3.1, top - 0.3, 21))
	Carve.solid(f, v3(3.2, 0.6, 5), cf(3.1, top - 0.3, 21))
	Carve.solid(f, v3(9.4, 0.6, 1.2), cf(0, top - 0.3, 24))
	for _, x in { -4.8, 4.8 } do
		Carve.solid(f, v3(0.3, 2.4, 37), cf(x, top + 1.2, 6))
	end
	Carve.solid(f, v3(9.4, 2.4, 0.3), cf(0, top + 1.2, -12.5))
	Carve.solid(f, v3(9.4, 2.4, 0.3), cf(0, top + 1.2, 24.4))
	-- the step
	Carve.solid(f, v3(1.6, 0.3, 5), cf(7.7, -0.8, zd))
	local truss = Instance.new("TrussPart")
	truss.Anchored = true
	truss.Size = v3(2, 12, 2)
	truss.CFrame = cf(0, 6, 23.2)
	truss.Transparency = 1
	truss.CastShadow = false
	truss.Name = "Climb"
	truss.Parent = f
end

function Shell.build(parent: Instance): Shell
	local model = Instance.new("Model")
	model.Name = "Shell"
	model.Parent = parent
	local outer, inner = Skin.new(0, BusPlan.ROOF_Y - 0.1), Skin.new(0.42, BusPlan.HEIGHT - 0.15)
	local out: Shell = {
		model = model,
		outer = outer,
		inner = inner,
		panes = {},
		leaves = {},
		wheels = {},
		lenses = {},
		tail = {},
		room = nil,
	}
	local jobs: { () -> () } = {
		function()
			outside(outer, Shell.holes(outer), model)
		end,
		function()
			out.room = inside(inner, Shell.holes(inner), model)
		end,
		function()
			out.panes = glass(outer, Shell.holes(outer), model)
		end,
		function()
			Front.build(inner, model)
		end,
		function()
			out.leaves = door(model)
		end,
		function()
			out.wheels = wheels(model)
		end,
		function()
			out.lenses, out.tail = dressing(model)
		end,
		function()
			roof(model)
		end,
		function()
			solids(model)
		end,
		function()
			for i, s in { inner, outer } do
				local b = Mesh.new()
				local mid = b:vert(v3(0, if i == 1 then 0 else -0.85, 0), WHITE)
				b.u[mid] = v2(0.5, 0.5)
				local ring = {}
				for k = 1, 72 do
					local p = s:at(s.total * k / 72, if i == 1 then 0 else -0.85)
					ring[k] = b:vert(p, WHITE)
					b.u[ring[k]] = v2(p.X / 13 + 0.5, p.Z / 48 + 0.5)
				end
				for k = 1, 72 do
					Carve.tri(b, mid, ring[k], ring[k % 72 + 1], if i == 1 then Vector3.yAxis else -Vector3.yAxis)
				end
				local part = Carve.set(b, model, CFrame.identity, { name = if i == 1 then "Floor" else "Under" })
				if i == 1 then
					Carve.dress(part, Paints.floor())
				elseif part then
					part.Color = C.iron
				end
			end
		end,
	}
	local left = #jobs
	for _, job in jobs do
		task.spawn(function()
			local ok, err = pcall(job)
			if not ok then
				warn("[Bus] " .. tostring(err))
			end
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
	return out
end

return Shell
