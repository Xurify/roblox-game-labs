--!strict
--!native
--[[ Shell: the body of the bus. Painted outside, boards inside, ten windows that open, the folding door, the round hatch at
the back, the face, wheels, roof. Modelled around the origin of BusPlan (floor y = 0, front = -Z). What stands between the
walls belongs to Inside; the border is x = -8.6 and 8.6, y 0 and 12.4.
What can move is given back with its hinge; Bus/init moves it. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("BusPlan", 10) :: any) :: any

local Road = script.Parent.Parent.Road
local Mesh = require(Road.Kit.Mesh)
local Batch = require(script.Parent.Parent.Kit.Batch)
local Carve = require(Road.Kit.Carve)
local Front = require(script.Parent.Front)
local Skin = require(script.Parent.Skin)
local Paints = require(script.Parent.Paints)

local Shell = {}

local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local pi, cos, sin = math.pi, math.cos, math.sin
local C = Paints.colour
local SASH = Color3.fromRGB(40, 104, 78) -- the green of the seats
local WHITE = Color3.new(1, 1, 1)
local TINT = Color3.fromRGB(196, 218, 250)
local Mat = Enum.Material

Shell.SILL, Shell.HEAD = 4.4, 9 -- lower and upper edge of the side windows
local SILL, HEAD = Shell.SILL, Shell.HEAD
local ROWS: { number } = BusPlan.ROW_Z
local HALF = BusPlan.WINDOW_SIZE.X / 2
local DOOR_Z: number = BusPlan.DOOR.Position.Z
local WIDE: number, NARROW: number = BusPlan.DOOR_WIDE, BusPlan.DOOR_WIDTH
local DOOR_HIGH = 9
local AFT = ROWS[1] - 3.25 -- the post behind the driver: from here on it is the room of the passengers
Shell.AXLES = { -9.2, 14.2 } -- z of the wheels
Shell.WHEEL = 2.25 -- radius; the wheels stand on the ground at -1.5

-- foot: where the tyre is pressed flat on the stones. It does not turn with the wheel
export type Moving = { part: BasePart, home: CFrame, foot: BasePart?, size: Vector3? }
export type Pane = {
	part: BasePart, -- the glass
	sash: BasePart?,
	home: CFrame, -- the hinge: +X looks out, the glass hangs down from it
	fog: { SurfaceGui },
	warm: ImageLabel?,
	now: number,
	want: number,
	open: number,
	openWant: number,
}
export type Shell = {
	model: Model,
	outer: Skin.Skin,
	inner: Skin.Skin,
	panes: { [string]: Pane }, -- "1L" to "5R"
	leaves: { Moving }, -- the door: two leaves
	jambs: { BasePart }, -- beside the narrow door. The wide one needs their place
	wheels: { Moving },
	lids: { Moving }, -- eyelids over the head lamps
	lenses: { BasePart },
	eyes: { CFrame }, -- the head lamps, they look along -Z
	tail: { BasePart },
	hatch: Moving?,
	hatchWheel: Moving?, -- on the inside: home is seen from the hinge of the hatch
	room: MeshPart?, -- the inside of the walls, for the mirror
}

local function grey(k: number): Color3
	return Color3.new(k, k, k)
end
-- A picture hides the colour of a part, but not the colours of its corners: so the paint goes into the corners
local function tint(b: Mesh.Builder, color: Color3)
	for i, c in b.c do
		b.c[i] = Color3.new(c.R * color.R, c.G * color.G, c.B * color.B)
	end
end
local function at(b: Mesh.Builder, frame: CFrame, x: number, y: number, z: number, color: Color3): number
	return b:vert(frame:PointToWorldSpace(v3(x, y, z)), color)
end

function Shell.holes(s: Skin.Skin): { [string]: Skin.Hole }
	local out: { [string]: Skin.Hole } = {}
	for row, z in ROWS do
		out[row .. "R"] = { a0 = s:R(z + HALF), a1 = s:R(z - HALF), y0 = SILL, y1 = HEAD, r = 1.15 }
		out[row .. "L"] = { a0 = s:L(z - HALF), a1 = s:L(z + HALF), y0 = SILL, y1 = HEAD, r = 1.15 }
	end
	-- a small round one beside the driver; the log book hangs behind it
	out.driver = { a0 = s:L(-19.4), a1 = s:L(-16.4), y0 = 4.9, y1 = HEAD, r = 1.45 }
	out.door = { a0 = s:R(DOOR_Z + WIDE / 2), a1 = s:R(DOOR_Z - WIDE / 2), y0 = 0, y1 = DOOR_HIGH, r = 1.3 }
	local p = s.parts
	out.front = { a0 = p[1] + p[2] * 0.3, a1 = p[1] + p[2] + p[3] + p[4] * 0.7, y0 = 4.1, y1 = 9.35, r = 1.7 }
	out.back = { a0 = s:back(-3.7), a1 = s:back(3.7), y0 = 6.2, y1 = 9, r = 1.35 }
	out.hatch = { a0 = s:back(-2), a1 = s:back(2), y0 = 0.05, y1 = 5.05, r = 1.96 }
	return out
end

local shellBatch: Batch.Collector? = nil
-- what lies flat on a wall of the bus: its shadow falls into the shadow of the wall itself, so nobody can see it
local FLAT: { [string]: boolean } = { Paintwork = true, Patches = true, Moon = true, Rims = true }
local function unshadowed(part: MeshPart?)
	if part then
		part.CastShadow = false
	end
end
local function addShell(b: Mesh.Builder, model: Model, o: Mesh.BuildOptions)
	if shellBatch then
		Batch.add(shellBatch, if FLAT[o.name or ""] then "ShellFlat" else "ShellStatic", b, o)
	else
		Carve.set(b, model, CFrame.identity, o)
	end
end

local function list(holes: { [string]: Skin.Hole }): { Skin.Hole }
	local out = {}
	for _, h in holes do
		table.insert(out, h)
	end
	return out
end

-- ---------------------------------------------------------------- outside
local LOWER = { -0.9, -0.6, -0.3, 0, 0.05, 0.5, 1, 1.6, 2.2, 2.8, 3.4, 4 }
local UPPER = { 4, 4.1, 4.4, 4.9, 5.05, 5.6, 6.2, 7, 8, 9, 9.35, 9.7 }
local ROOF = { 0, 0.06, 0.14, 0.24, 0.35, 0.47, 0.6, 0.74, 0.87, 1 }

local function outsideUv(s: Skin.Skin): (number, number) -> Vector2
	return function(a: number, v: number): Vector2
		return v2(a / 8, -s:up(v) / 8)
	end
end
-- One of the two halves of the wall. `Body` can be painted again: Shell.paint
local function sheet(s: Skin.Skin, name: string, color: Color3): MeshPart?
	local holes = Shell.holes(s)
	local lower = name == "Body"
	local uv = outsideUv(s)
	local b = Mesh.new()
	s:sheet(
		b,
		if lower then LOWER else UPPER,
		list(holes),
		function(_, v, p)
			local k = if lower
				then 0.72 + 0.28 * math.clamp((v + 0.9) / 2.4, 0, 1)
				else 1 - 0.12 * math.clamp((v - 8.6) / 1.1, 0, 1)
			return grey(math.clamp(k + math.noise(p.X * 0.3, p.Y * 0.4, p.Z * 0.3) * 0.07, 0, 1))
		end,
		uv,
		false,
		2.4,
		function(a: number, v: number): number
			if lower then
				return -0.9 + (v + 0.9) * (s:belt(a) + 0.9) / (Skin.BELT + 0.9)
			end
			-- the light part comes down in a V on the nose
			return if v <= 4 then s:belt(a) else v
		end
	)
	for _, h in holes do
		s:corners(b, h, grey(0.97), false, uv, if lower then nil else 4, if lower then 4 else nil)
	end
	tint(b, color)
	local part = Carve.set(b, nil, CFrame.identity, { smooth = 70, name = name })
	if part then
		Carve.dress(part, Paints.brush())
	end
	return part
end
function Shell.paint(shell: Shell, color: Color3)
	local old = shell.model:FindFirstChild("Body")
	local new = sheet(shell.outer, "Body", color)
	if new then
		new.Parent = shell.model
		if old then
			old:Destroy()
		end
	end
end

local function outside(s: Skin.Skin, model: Model)
	local left = 2
	for name, color in { Body = Paints.coats.sun, Upper = C.cream } :: { [string]: Color3 } do
		task.spawn(function()
			local part = sheet(s, name, color)
			if part then
				part.Parent = model
			end
			left -= 1
		end)
	end
	local uv = outsideUv(s)
	-- the roof is a part of its own: one day a second floor stands there
	local top = Mesh.new()
	local levels = {}
	for i, r in ROOF do
		levels[i] = Skin.WALL + r
	end
	s:sheet(top, levels, {}, function(_, _, p)
		return grey(0.93 + math.noise(p.X * 0.25, 1, p.Z * 0.25) * 0.08)
	end, uv, false, 2.4)
	-- sheets of tin, one over the other
	for i = 0, 6 do
		local z = -14.5 + i * 5
		local path = {}
		for k = -10, 10 do
			local x = k / 10 * 8.86
			path[k + 11] = { p = v3(x, s:roof(x) - 0.02, z), u = v3(0, 0, 1), v = v3(x * 0.05, 1, 0).Unit }
		end
		Carve.sweep(top, path, Carve.bar(-0.16, 0.16, -0.05, 0.1, 0.04), grey(0.99))
	end
	tint(top, Color3.fromRGB(255, 240, 206))
	local roof = Carve.set(top, nil, CFrame.identity, { smooth = 60, name = "Roof" })
	if roof then
		Carve.dress(roof, Paints.brush())
		roof.Parent = model
	end
	while left > 0 do
		task.wait()
	end
end

-- Paint, patches and what years do: flat shapes on the skin, sharp from every distance
local function paintwork(s: Skin.Skin, holes: { [string]: Skin.Hole }, model: Model)
	local b = Mesh.new()
	local rng = Random.new(8)
	local door = holes.door
	local hatch = holes.hatch
	-- the scalloped hem
	local n = math.floor(s.total / 2.9 + 0.5)
	local cell = s.total / n
	local function wave(a: number): number
		local v = 0.42 + math.abs(sin(a / cell * pi)) * 0.62
		-- it makes room for the round hatch
		local off = math.abs(a - (hatch.a0 + hatch.a1) / 2)
		return if off < 1.96 then math.min(v, 1.7 - math.sqrt(1.96 ^ 2 - off * off)) else v
	end
	local hem = { { 0, door.a0 - 0.1 }, { door.a1 + 0.1, s.total } }
	for _, r in hem do
		s:band(b, r[1], r[2], function()
			return -0.86
		end, wave, 0.03, C.teal, 0.2, 4)
		s:band(b, r[1], r[2], function(a)
			return wave(a) - 0.02
		end, function(a)
			return wave(a) + 0.13
		end, 0.045, C.cream, 0.2)
	end
	local function free(a: number, v: number, wide: number): boolean
		for _, h in holes do
			if a > h.a0 - wide and a < h.a1 + wide and v > h.y0 - wide and v < h.y1 + wide then
				return false
			end
		end
		-- not beside the eyes
		if math.abs(math.abs(a - s:front(0)) - 6.5) < 3.4 and v > 0.2 then
			return false
		end
		for _, z in Shell.AXLES do
			for _, m in { s:R(z), s:L(z) } do
				if math.abs(a - m) < 2.9 + wide then
					return false
				end
			end
		end
		return true
	end
	local function star(a: number, v: number, size: number, turn: number, color: Color3)
		local o = {}
		for i = 0, 9 do
			local t = i / 10 * 2 * pi + turn
			local r = if i % 2 == 0 then size else size * 0.46
			o[i + 1] = v2(a + sin(t) * r, v + cos(t) * r)
		end
		s:shape(b, o, 0.04, color)
	end
	for i = 1, n do
		local a = (i - 0.5) * cell
		if free(a, 1.7, 0.3) and math.abs(a - s:front(0)) > 9.5 then
			star(a, 1.62, 0.25, i * 1.3, C.cream)
		end
	end
	-- a thin line under the belt
	for _, r in { { 0, door.a0 - 0.2 }, { door.a1 + 0.2, s.total } } do
		if r[1] == 0 then
			s:band(b, r[1], r[2], function(a)
				return s:belt(a) - 0.52
			end, function(a)
				return s:belt(a) - 0.4
			end, 0.03, C.cream, 0.5)
		else
			-- round the front and along the left, but not over the hatch
			s:band(b, r[1], hatch.a0 - 0.3, function(a)
				return s:belt(a) - 0.52
			end, function(a)
				return s:belt(a) - 0.4
			end, 0.03, C.cream, 0.4)
			s:band(b, hatch.a1 + 0.3, r[2], function()
				return 3.48
			end, function()
				return 3.6
			end, 0.03, C.cream, 0.5)
		end
	end
	-- chips: rust with a light edge, most of them low down
	for _ = 1, 74 do
		local a = rng:NextNumber(0, s.total)
		local v = -0.4 + rng:NextNumber() ^ 2 * 3.9
		local size = rng:NextNumber(0.05, 0.17)
		if free(a, v, 0.3) and v < s:belt(a) - 0.2 then
			for k, color in { Color3.fromRGB(255, 226, 150), Color3.fromRGB(142, 74, 44) } do
				local o = {}
				local seed = a
				for i = 0, 7 do
					local t = i / 8 * 2 * pi
					local r = size * (0.75 + math.noise(seed + i * 1.7, v, 3) * 0.9) * (if k == 1 then 1.35 else 1)
					o[i + 1] = v2(a + cos(t) * r * 1.5, v + sin(t) * r)
				end
				s:shape(b, o, 0.035 + k * 0.008, color)
			end
		end
	end
	-- somebody drew on it with chalk: a sun, a bus, a flower. Lines one brush wide
	local chalk = Color3.fromRGB(255, 250, 232)
	local function line(points: { Vector2 })
		for i = 1, #points - 1 do
			local p, q = points[i], points[i + 1]
			local d = (q - p).Unit * 0.04
			local side = v2(-d.Y, d.X)
			s:shape(b, { p - d + side, q + d + side, q + d - side, p - d - side }, 0.05, chalk)
		end
	end
	local function round(a: number, v: number, r: number)
		local o = {}
		for i = 0, 12 do
			o[i + 1] = v2(a + cos(i / 12 * 2 * pi) * r, v + sin(i / 12 * 2 * pi) * r)
		end
		line(o)
	end
	for _, a in { s:R(3.2), s:L(2.2) } do
		round(a + 1.9, 2.8, 0.26)
		for i = 0, 7 do
			local t = i / 8 * 2 * pi
			line({ v2(a + 1.9 + cos(t) * 0.36, 2.8 + sin(t) * 0.36), v2(a + 1.9 + cos(t) * 0.54, 2.8 + sin(t) * 0.54) })
		end
		line({
			v2(a - 1, 2.05),
			v2(a - 1.05, 2.9),
			v2(a - 0.8, 3.02),
			v2(a + 0.7, 3),
			v2(a + 0.95, 2.6),
			v2(a + 0.95, 2.06),
			v2(a - 1, 2.05),
		})
		for k = 0, 2 do
			local x = a - 0.75 + k * 0.52
			line({ v2(x, 2.55), v2(x, 2.85), v2(x + 0.34, 2.85), v2(x + 0.34, 2.55), v2(x, 2.55) })
		end
		round(a - 0.5, 1.97, 0.17)
		round(a + 0.5, 1.97, 0.17)
		line({ v2(a - 2, 1.95), v2(a - 2.05, 2.5) })
		for i = 0, 4 do
			local t = i / 5 * 2 * pi
			round(a - 2.06 + cos(t) * 0.17, 2.72 + sin(t) * 0.17, 0.1)
		end
	end
	addShell(b, model, { smooth = 60, name = "Paintwork" })

	-- things that were put over a hole: tin with screws, and a plaster over a dent
	local t = Mesh.new()
	local function plate(a: number, v: number, w: number, h: number, turn: number, color: Color3)
		local p, out = s:at(a, v)
		local frame = CFrame.lookAt(p + out * 0.02, p + out) * ang(0, 0, turn)
		t:box(v3(w, h, 0.12), 0.05, frame, color)
		for _, x in { -1, 1 } do
			for _, y in { -1, 1 } do
				t:lathe(
					{ v2(0.075, 0), v2(0.06, 0.05), v2(0, 0.06) },
					8,
					frame * cf(x * (w / 2 - 0.16), y * (h / 2 - 0.16), -0.06) * ang(-pi / 2, 0, 0),
					C.brass
				)
			end
		end
	end
	plate(s:R(18.2), 2.3, 2, 1.3, 0.06, Color3.fromRGB(232, 150, 60))
	plate(s:L(-13.6), 2.5, 1.7, 1.2, -0.05, Color3.fromRGB(240, 206, 96))
	plate(s:back(5.6), 3, 1.2, 1.2, 0.04, Color3.fromRGB(224, 142, 54))
	plate(s:L(18.6), 6.6, 1.5, 2, 0.03, Color3.fromRGB(226, 200, 150))
	-- the plaster
	for _, turn in { 0.62, -0.72 } do
		local p, out = s:at(s:L(19), 2.5)
		local frame = CFrame.lookAt(p + out * (if turn > 0 then 0.03 else 0.07), p + out) * ang(0, 0, turn)
		Carve.cushion(t, v3(2.1, 0.62, 0.12), frame, Color3.fromRGB(238, 178, 138), 8)
		t:box(v3(0.7, 0.5, 0.05), 0.02, frame * cf(0, 0, -0.07), Color3.fromRGB(252, 222, 190))
		for _, x in { -0.75, -0.6, 0.6, 0.75 } do
			for _, y in { -0.14, 0.14 } do
				t:box(v3(0.06, 0.06, 0.03), 0.01, frame * cf(x, y, -0.07), Color3.fromRGB(190, 126, 96))
			end
		end
	end
	-- the petrol cap (BusPlan.FILLER): a brass ring, a coral cap with a grip, and a chain so that nobody loses it again
	do
		local p, out = s:at(s:R(BusPlan.FILLER.Z), BusPlan.FILLER.Y)
		local frame = CFrame.lookAt(p, p + v3(out.X, 0, out.Z)) * ang(-pi / 2, 0, 0)
		t:lathe({ v2(0.82, -0.2), v2(0.86, 0.06), v2(0.72, 0.14), v2(0.6, 0.06) }, 24, frame, C.brass)
		t:lathe({ v2(0.6, 0), v2(0.62, 0.2), v2(0.5, 0.3), v2(0, 0.32) }, 24, frame, C.coral)
		t:box(v3(0.86, 0.2, 0.2), 0.07, frame * cf(0, 0.4, 0) * ang(0, 0.5, 0), C.brass)
		local links = {}
		for i = 0, 10 do
			local k = i / 10
			links[i + 1] = frame * v3(0.4 + k * 0.9, 0.36 - k * 0.24, sin(k * pi) * 0.42 - k * 0.5)
		end
		t:tube(links, 0.045, 5, C.brass)
		t:lathe({ v2(0.13, -0.05), v2(0.13, 0.08), v2(0, 0.11) }, 10, CFrame.new(links[11]) * frame.Rotation, C.brass)
	end
	-- brass rivets along the belt, a hand apart, as on a trunk
	do
		local a = 0.6
		while a < s.total - 0.4 do
			local p, out = s:at(a, s:belt(a) - 0.2)
			local z = p.Z
			if not (p.X > 0 and math.abs(z - DOOR_Z) < 3.5) and not (z > 20 and math.abs(p.X) < 7.2) then
				t:lathe(
					{ v2(0.1, 0), v2(0.085, 0.055), v2(0, 0.075) },
					7,
					CFrame.lookAt(p, p + out) * ang(-pi / 2, 0, 0) * cf(0, 0.02, 0),
					C.brass
				)
			end
			a += 1.15
		end
	end
	-- pieces of raincoat, sewn over a scratch: whoever stands at the door has them in front of the nose
	for _, q in
		{
			{ s:R(-20.9), 2.35, 1.5, 1.25, 0.1, Color3.fromRGB(64, 142, 128) },
			{ s:R(13.4), 2.3, 1.7, 1.2, -0.08, Color3.fromRGB(206, 92, 74) },
			{ s:L(-8.2), 2.2, 1.5, 1.3, 0.12, Color3.fromRGB(80, 128, 164) },
		} :: { { any } }
	do
		local p, out = s:at(q[1], q[2])
		local frame = CFrame.lookAt(p + out * 0.03, p + out) * ang(0, 0, q[5])
		local w, h = q[3] / 2, q[4] / 2
		Carve.cushion(t, v3(q[3], q[4], 0.12), frame, q[6], 9)
		for _, e in { { -1, -1, 1, -1 }, { 1, -1, 1, 1 }, { 1, 1, -1, 1 }, { -1, 1, -1, -1 } } do
			local k = 0.93
			Carve.stitches(
				t,
				frame * v3(e[1] * w * k, e[2] * h * k, -0.02),
				frame * v3(e[3] * w * k, e[4] * h * k, -0.02),
				frame.LookVector,
				C.cream,
				0.075,
				0.3
			)
		end
	end
	addShell(t, model, { smooth = 40, name = "Patches" })
end

local function trim(s: Skin.Skin, holes: { [string]: Skin.Hole }, model: Model)
	local t = Mesh.new()
	for name, h in holes do
		if name == "hatch" then
			Carve.sweep(t, s:edge(h, 8), Carve.bar(-0.42, 0.06, -0.7, 0.2, 0.07), C.brass, true)
			for i = 0, 9 do
				local q = i / 10 * 2 * pi
				local p, out = s:at((h.a0 + h.a1) / 2 + cos(q) * 2.2, (h.y0 + h.y1) / 2 + sin(q) * 2.68)
				t:lathe(
					{ v2(0.13, 0), v2(0.1, 0.1), v2(0, 0.12) },
					8,
					CFrame.lookAt(p + out * 0.18, p + out) * ang(-pi / 2, 0, 0),
					C.honey
				)
			end
			continue
		end
		local color = if name == "door" then C.teal else C.wood
		Carve.sweep(t, s:edge(h), Carve.bar(-0.24, 0.12, -0.78, 0.15, 0.05), color, true)
		if name ~= "door" and name ~= "front" then
			-- a sill and an eyebrow over every window
			for _, e in { { h.y0 - 0.3, 0.26, C.honey, 0.1 }, { h.y1 + 0.32, 0.3, C.teal, 0.09 } } :: { { any } } do
				local path = {}
				local n = 10
				for i = 0, n do
					local k = i / n
					local bow = if e[4] == 0.09 then (1 - (k * 2 - 1) ^ 2) * 0.16 else 0
					local p, out = s:at(h.a0 - 0.2 + (h.a1 - h.a0 + 0.4) * k, e[1] + bow)
					path[i + 1] = { p = p, u = Vector3.yAxis, v = out }
				end
				Carve.sweep(t, path, Carve.bar(-e[4], e[4], -0.1, e[2], 0.04), e[3])
			end
		end
	end
	-- one mesh cannot hold both: the engine stops at 20,000 triangles
	t:shade({ low = 0.84, high = 1.04, under = 0.35, grain = 0.05 })
	unshadowed(Carve.set(t, model, CFrame.identity, { smooth = 40, name = "Trim", reflectance = 0.03 }))
	t = Mesh.new()
	-- lines round the whole bus. from, to: how far around
	local function belt(from: number, to: number, v: (number) -> number, u: number, thick: number, color: Color3)
		local path = {}
		local n = math.ceil((to - from) / 0.7)
		for i = 0, n do
			local a = from + (to - from) * i / n
			local p, out = s:at(a, v(a))
			path[i + 1] = { p = p, u = Vector3.yAxis, v = out }
		end
		Carve.sweep(t, path, Carve.bar(-u, u, -0.1, thick, 0.05), color)
	end
	local door = holes.door
	local function along(a: number): number
		return s:belt(a)
	end
	local hatch = holes.hatch
	belt(0, door.a0 - 0.12, along, 0.13, 0.17, C.brass)
	belt(door.a1 + 0.12, hatch.a0 - 0.25, along, 0.13, 0.17, C.brass)
	belt(hatch.a1 + 0.25, s.total, along, 0.13, 0.17, C.brass)
	belt(0, s.total, function()
		return Skin.WALL + 0.02
	end, 0.17, 0.34, C.teal)
	belt(0, s.total, function()
		return -0.8
	end, 0.24, 0.24, C.dark)
	t:shade({ low = 0.9, high = 1.04, under = 0.35, grain = 0.05 })
	unshadowed(Carve.set(t, model, CFrame.identity, { smooth = 40, name = "Belts", reflectance = 0.03 }))
end

-- ---------------------------------------------------------------- inside of the walls
local function inside(s: Skin.Skin, holes: { [string]: Skin.Hole }, model: Model): MeshPart?
	-- three sheets that meet point by point: boards up to the belt, painted wall, ceiling. Wall and ceiling are smooth cream
	-- paint: stretched boards up there looked like stains (docs/look.md, "Mock-up and game")
	local all = list(holes)
	local boards = Paints.boards()
	local room: MeshPart? = nil
	local WOOD, RAIL = Color3.fromRGB(112, 60, 40), Color3.fromRGB(150, 90, 54)
	local LOW = { 0, 0.05, 0.5, 1.2, 2.2, 3.2, 4 }
	local HIGH = { 4, 4.1, 4.4, 4.9, 5.05, 5.6, 6.2, 7, 8, 9, 9.35, 9.7 }
	local TOP = {}
	for i, r in ROOF do
		TOP[i] = Skin.WALL + r
	end
	local jobs = {
		{ "Room", LOW, Color3.fromRGB(186, 112, 66), boards, 1 },
		{ "Wall", HIGH, Color3.fromRGB(216, 202, 170), false, 2 },
		{ "Ceiling", TOP, Color3.fromRGB(214, 199, 164), false, 3 },
	} :: { { any } }
	for _, j in jobs do
		local b = Mesh.new()
		local function uv(a: number, v: number): Vector2
			if j[5] == 1 then
				return v2(a / 6, -v / 6)
			elseif j[5] == 2 then
				return v2(a / 8, -v / 8)
			end
			return v2(s:up(v) / 6, a / 6)
		end
		s:sheet(b, j[2], all, function(_, v, p)
			-- soft corners: darker at the floor and where the wall meets the ceiling
			local k = 1
			if v < 1.4 then
				k = 0.6 + 0.4 * v / 1.4
			elseif v > 9 and v < 10 and p.Z < AFT then
				k = 0.86 -- behind the driver a soft light lies in this corner (Inside/Wainscot)
			end
			if j[5] == 1 and p.Z > AFT + 1.2 then
				return Color3.new(k * 0.6, k * 0.58, k * 0.62) -- dark wood, as the panels in front of it
			end
			return grey(if math.abs(p.Z) > 22.5 then k * 0.9 else k)
		end, uv, true, 2.4)
		for _, h in holes do
			if j[5] < 3 then
				s:corners(b, h, grey(0.95), true, uv, if j[5] == 1 then nil else 4, if j[5] == 1 then 4 else nil)
			end
		end
		if j[5] == 3 then
			-- the two halves of the roof end a hair before the middle: a strip above that slit, else one sees the sky as a black crack
			local front, back = s:at(s:front(0), Skin.WALL + 1), s:at(s:back(0), Skin.WALL + 1)
			b:box(v3(0.3, 0.01, back.Z - front.Z), 0, cf(0, front.Y + 0.02, (front.Z + back.Z) / 2), grey(1))
		end
		tint(b, j[3])
		local part = Carve.set(b, nil, CFrame.identity, { smooth = 60, name = j[1] })
		if part then
			if j[4] then
				Carve.dress(part, j[4])
			end
			part.Parent = model
			if j[5] == 1 then
				room = part
			end
		end
	end

	local t = Mesh.new()
	for name, h in holes do
		if name == "hatch" then
			Carve.sweep(t, s:edge(h, 8), Carve.bar(-0.36, 0.1, -0.24, 0.3, 0.06), C.brass, true)
		else
			Carve.sweep(t, s:edge(h), Carve.bar(-0.3, 0.14, -0.2, 0.34, 0.06), WOOD, true)
		end
		if name == "front" then
			local path = {}
			for i = 0, 6 do
				local p, out = s:at(s:front(0), h.y0 + (h.y1 - h.y0) * i / 6)
				path[i + 1] = { p = p + out * 0.14, u = v3(1, 0, 0), v = out }
			end
			Carve.sweep(t, path, Carve.bar(-0.1, 0.1, -0.14, 0.14, 0.04), WOOD)
		end
	end
	-- ribs from the floor over the ceiling and down again, one between every two windows
	local ribs = { ROWS[1] - 3.25 }
	for _, z in ROWS do
		table.insert(ribs, z + 3.25)
	end
	local arch, RIB = Mesh.new(), Color3.fromRGB(236, 206, 154)
	local vs = { 0, 1.5, 3, 4, 5.5, 7, 8.5, 9.7 }
	for i = 2, #ROOF do
		table.insert(vs, Skin.WALL + ROOF[i])
	end
	-- wood up to the shelves, over the ceiling the same rib in its paint: dark hoops made it a dining car
	for _, z in ribs do
		local path = {}
		for _, v in vs do
			local p, out = s:at(s:R(z), v)
			table.insert(path, { p = v3(p.X, p.Y, z), u = v3(0, 0, 1), v = v3(out.X, out.Y, 0).Unit })
		end
		for i = #vs - 1, 1, -1 do
			local p, out = s:at(s:L(z), vs[i])
			table.insert(path, { p = v3(p.X, p.Y, z), u = v3(0, 0, 1), v = v3(out.X, out.Y, 0).Unit })
		end
		local up = 8 -- the first eight points of a side are wall
		Carve.sweep(t, table.move(path, 1, up, 1, {}) :: any, Carve.bar(-0.27, 0.27, -0.24, 0.05, 0.08), WOOD)
		Carve.sweep(
			t,
			table.move(path, #path - up + 1, #path, 1, {}) :: any,
			Carve.bar(-0.27, 0.27, -0.24, 0.05, 0.08),
			WOOD
		)
		Carve.sweep(
			arch,
			table.move(path, up, #path - up + 1, 1, {}) :: any,
			Carve.bar(-0.2, 0.2, -0.14, 0.05, 0.06),
			RIB
		)
	end
	Carve.set(arch, model, CFrame.identity, { smooth = 50, name = "Arches" })
	-- a rail along the wall under the windows, and a skirting board
	for _, r in { { 3.98, 0.17, RAIL }, { 0.18, 0.18, WOOD } } :: { { any } } do
		for _, side in { "R", "L" } do
			local zs = if side == "R" then { -12.4, 20 } else { -19, 20 }
			local path = {}
			for i = 0, 6 do
				local z = zs[1] + (zs[2] - zs[1]) * i / 6
				local p, out = s:at(if side == "R" then s:R(z) else s:L(z), r[1])
				path[i + 1] = { p = p, u = Vector3.yAxis, v = out }
			end
			Carve.sweep(t, path, Carve.bar(-r[2], r[2], -0.14, 0.05, 0.05), r[3])
		end
	end
	t:shade({ low = 0.72, high = 1.04, under = 0.25, grain = 0.1 })
	Carve.set(t, model, CFrame.identity, { smooth = 40, name = "Wood" })
	return room
end

-- ---------------------------------------------------------------- glass and sashes
local function glass(s: Skin.Skin, holes: { [string]: Skin.Hole }, model: Model): { [string]: Pane }
	local panes: { [string]: Pane } = {}
	-- the sash hangs from the origin, its outside looks along +X
	local high, wide = HEAD - SILL - 0.3, HALF * 2 - 0.3
	local b = Mesh.new()
	local path = {}
	local outline = Carve.rounded(-wide / 2, wide / 2, -high, 0, 1, 5)
	for i, q in outline do
		local before, after = outline[(i - 2) % #outline + 1], outline[i % #outline + 1]
		local d = (after - before).Unit
		path[i] = { p = v3(0, q.Y, q.X), u = v3(0, d.X, -d.Y), v = v3(1, 0, 0) }
	end
	Carve.sweep(b, path, Carve.bar(-0.04, 0.3, -0.13, 0.13, 0.05), SASH, true)
	b:box(v3(0.14, 0.13, wide - 0.3), 0.03, cf(0, -1.3, 0), SASH)
	-- the catch, in reach of a paw
	b:box(v3(0.14, 0.5, 0.26), 0.05, cf(-0.16, -high + 0.24, 0), C.brass)
	b:tube({ v3(-0.24, -high + 0.3, 0), v3(-0.42, -high + 0.34, 0), v3(-0.42, -high + 0.66, 0) }, 0.07, 7, C.brass)
	b:shade({ low = 0.9, high = 1.06, under = 0.2, grain = 0.06 })
	local sash = b:build({ smooth = 40, name = "Sash" })
	local fog, glow = Paints.fog(), Paints.window()
	for row, z in ROWS do
		for _, side in { "L", "R" } do
			local home = cf(if side == "L" then -8.86 else 8.86, HEAD - 0.15, z)
				* ang(0, if side == "L" then pi else 0, 0)
			local p = Carve.part(model, v3(0.05, high - 0.2, wide - 0.2), home * cf(0, -high / 2, 0), TINT, "sweet")
			p.Name = "Glass"
			p.Transparency = 0.93
			p.CastShadow = false
			local pane: Pane = {
				part = p,
				sash = if sash then Mesh.place(sash, home, model) else nil,
				home = home,
				fog = {},
				warm = nil,
				now = 0,
				want = 0,
				open = 0,
				openWant = 0,
			}
			for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
				-- a picture that needs no light: breath on a dark window must still be seen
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
				(image :: any).ImageContent = fog
				image.Parent = gui
				gui.Parent = p
				table.insert(pane.fog, gui)
			end
			-- from outside the lit bus glows in its windows. Nobody sees this side from inside
			local gui = Instance.new("SurfaceGui")
			gui.Name = "Warm"
			gui.Face = Enum.NormalId.Right
			gui.CanvasSize = Vector2.new(100, 96)
			gui.LightInfluence = 0
			gui.Brightness = 1.3
			gui.MaxDistance = 400
			local image = Instance.new("ImageLabel")
			image.Size = UDim2.fromScale(1, 1)
			image.BackgroundTransparency = 1
			image.ImageColor3 = Color3.fromRGB(255, 190, 96)
			image.ImageTransparency = 0.5
			(image :: any).ImageContent = glow
			image.Parent = gui
			gui.Parent = p
			pane.warm = image
			panes[row .. side] = pane
		end
	end
	-- the curved ones: windscreen, back, the round one beside the driver
	for _, name in { "front", "back", "driver" } do
		local h = holes[name]
		local m = Mesh.new()
		local n = if name == "front" then 24 else 6
		local rows: { { number } } = {}
		for i = 0, n do
			rows[i + 1] = {}
			for j = 0, 4 do
				local p, out = s:at(h.a0 + (h.a1 - h.a0) * i / n, h.y0 + (h.y1 - h.y0) * j / 4)
				rows[i + 1][j + 1] = m:vert(p - out * 0.3, WHITE)
			end
		end
		for i = 1, n do
			for j = 1, 4 do
				local _, out = s:at(h.a0 + (h.a1 - h.a0) * (i - 0.5) / n, h.y0 + 1)
				Carve.face(m, rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1], out)
			end
		end
		local pane = Carve.set(m, model, CFrame.identity, { smooth = 80, name = "Glass", of = "sweet" })
		if pane then
			pane.Transparency = 0.94
			pane.Color = TINT
			pane.CastShadow = false
			(pane :: any).DoubleSided = true
		end
	end
	return panes
end

-- ---------------------------------------------------------------- the ways in
-- Two leaves that fold together towards the front of the doorway, and a panel on each side until the wide door is there.
local function door(model: Model): ({ Moving }, { BasePart })
	local leaves: { Moving }, jambs: { BasePart } = {}, {}
	local wide = NARROW / 2 - 0.05
	local high = DOOR_HIGH - 0.3
	-- hinge at the origin, the leaf runs along +Z, its outside looks along +X
	local b = Mesh.new()
	local mid = wide / 2
	for _, z in { 0.19, wide - 0.19 } do
		b:box(v3(0.3, high, 0.34), 0.07, cf(0, high / 2 + 0.05, z), C.teal)
	end
	for _, y in { 0.3, 3.7, high - 0.18 } do
		b:box(v3(0.28, 0.46, wide), 0.07, cf(0, y, mid), C.teal)
	end
	b:box(v3(0.14, 3, wide - 0.4), 0.04, cf(0, 2, mid), WHITE)
	b:box(v3(0.2, 2.3, wide - 1), 0.05, cf(0, 2, mid), Color3.fromRGB(252, 206, 92))
	-- a kick plate, and a bar to hold on to
	b:box(v3(0.34, 0.5, wide - 0.5), 0.05, cf(0, 0.62, mid), C.brass)
	for _, x in { -1, 1 } do
		b:tube({
			v3(0.12 * x, 3.9, wide - 0.5),
			v3(0.36 * x, 4.1, wide - 0.5),
			v3(0.36 * x, 5.9, wide - 0.5),
			v3(0.12 * x, 6.1, wide - 0.5),
		}, 0.08, 8, C.brass)
	end
	b:shade({ low = 0.86, high = 1.05, under = 0.2, grain = 0.06 })
	local template = b:build({ smooth = 35, name = "Leaf" })
	if template then
		for i = 1, 2 do
			local home = cf(8.98, 0, DOOR_Z - NARROW / 2 + 0.03 + (i - 1) * (wide + 0.03))
			local part = Mesh.place(template, home, model)
			local pane = Carve.part(part, v3(0.05, 4.7, wide - 0.5), home * cf(0, 6.2, mid), TINT, "sweet")
			pane.Transparency = 0.92
			pane.CastShadow = false
			pane.Name = "Pane"
			leaves[i] = { part = part, home = home }
		end
	end
	local j = Mesh.new()
	local slim = (WIDE - NARROW) / 2
	j:box(v3(0.44, DOOR_HIGH - 0.4, slim), 0.08, cf(0, DOOR_HIGH / 2 - 0.15, 0), C.teal)
	j:box(v3(0.56, 7, slim - 0.46), 0.06, cf(0, 4.2, 0), Color3.fromRGB(252, 206, 92))
	for y = 1.4, 8, 2.2 do
		j:lathe({ v2(0.12, 0), v2(0.1, 0.08), v2(0, 0.1) }, 8, cf(0.3, y, 0) * ang(0, 0, -pi / 2), C.brass)
	end
	j:shade({ low = 0.86, high = 1.05, under = 0.2, grain = 0.06 })
	local panel = j:build({ smooth = 35, name = "Jamb" })
	if panel then
		for _, side in { -1, 1 } do
			table.insert(jambs, Mesh.place(panel, cf(8.8, 0, DOOR_Z + side * (WIDE - slim) / 2), model))
		end
	end
	return leaves, jambs
end

-- The round hatch: hinge at the origin, it covers -X, its outside looks along +Z.
local function hatch(model: Model): (Moving?, Moving?)
	local b = Mesh.new()
	local mid = v3(-2, 0, 0)
	local function ring(rx: number, ry: number, z: number, color: Color3): { number }
		local out = {}
		for i = 1, 28 do
			local t = i / 28 * 2 * pi
			-- round above and below, straight between: as the hole in the wall
			local up = if ry > rx then math.sign(math.round(sin(t) * 100)) * (ry - rx) else 0
			out[i] = b:vert(mid + v3(cos(t) * rx, sin(t) * rx + up, z), color)
		end
		return out
	end
	local yellow = Color3.fromRGB(252, 190, 60)
	for _, face in { 1, -1 } do
		local rings = {
			ring(0.92, 0.92, 0.34 * face, yellow),
			ring(1.5, 1.8, 0.28 * face, yellow),
			ring(1.5, 1.8, 0.28 * face, C.teal),
			ring(1.86, 2.36, 0.16 * face, C.teal),
			ring(1.88, 2.4, 0, C.teal),
		}
		for r = 1, #rings - 1 do
			if r ~= 2 then
				for i = 1, 28 do
					local k = i % 28 + 1
					local out = if r == 4 then b.p[rings[r][i]] - mid else v3(0, 0, face)
					Carve.face(b, rings[r][i], rings[r][k], rings[r + 1][k], rings[r + 1][i], out)
				end
			end
		end
	end
	-- the porthole and the wheel that locks it
	local look = cf(mid) * ang(pi / 2, 0, 0)
	b:lathe(
		{ v2(0.8, -0.42), v2(1.06, -0.42), v2(1.12, -0.3), v2(1.12, 0.3), v2(1.06, 0.42), v2(0.8, 0.42), v2(0.76, 0) },
		26,
		look,
		C.brass
	)
	for i = 0, 7 do
		local t = i / 8 * 2 * pi
		b:lathe({ v2(0.09, 0.4), v2(0.07, 0.5), v2(0, 0.52) }, 7, look * cf(cos(t) * 0.94, 0, sin(t) * 0.94), C.honey)
	end
	local inner = Mesh.new()
	for _, z in { 0.55, -0.55 } do
		local hub = mid + v3(0, -1.62, z)
		local w, o = b, Vector3.zero
		if z < 0 then
			w, o = inner, hub -- the one somebody turns
		end
		local pts = {}
		for i = 0, 14 do
			local t = i / 14 * 2 * pi
			pts[i + 1] = hub - o + v3(cos(t) * 0.42, sin(t) * 0.42, 0)
		end
		w:tube(pts, 0.07, 7, C.coral)
		for i = 0, 1 do
			local t = i * pi / 2 + 0.4
			w:tube({ hub - o - v3(cos(t), sin(t), 0) * 0.42, hub - o + v3(cos(t), sin(t), 0) * 0.42 }, 0.05, 6, C.coral)
		end
		b:tube({ mid + v3(0, -1.62, 0), hub }, 0.09, 7, C.brass)
	end
	for _, y in { -1, 1 } do
		b:box(v3(0.9, 0.3, 0.12), 0.05, cf(-0.25, y, 0.24), C.brass)
		b:lathe({ v2(0.14, -0.3), v2(0.14, 0.3) }, 10, cf(0.1, y, 0.24), C.brass)
	end
	b:shade({ low = 0.86, high = 1.05, under = 0.2, grain = 0.05 })
	local home = cf(2, 2.55, 24.23)
	local part = Carve.set(b, model, home, { smooth = 40, name = "BackLock" })
	if not part then
		return nil, nil
	end
	local turns = cf(mid + v3(0, -1.62, -0.55))
	local wheel = Carve.set(inner, model, home * turns, { smooth = 60, name = "LockWheel" })
	if wheel then
		wheel.CastShadow = false
	end
	local pane = Carve.part(part, v3(0.06, 1.6, 1.6), home * cf(mid) * ang(0, pi / 2, 0), TINT, "sweet")
	pane.Shape = Enum.PartType.Cylinder
	pane.Transparency = 0.9
	pane.CastShadow = false
	pane.Name = "Pane"
	return { part = part, home = home }, if wheel then { part = wheel, home = turns } else nil
end

-- ---------------------------------------------------------------- wheels
local function wheels(model: Model): { Moving }
	local R = Shell.WHEEL
	local out: { Moving } = {}
	local lie = ang(0, 0, -pi / 2)
	local templates: { MeshPart? } = {}
	for k, hub in { C.cream, C.coral } do
		local b = Mesh.new()
		local rubber = Color3.fromRGB(58, 52, 62)
		b:lathe({
			v2(1.1, -0.72),
			v2(R * 0.8, -0.82),
			v2(R * 0.95, -0.66),
			v2(R, -0.34),
			v2(R, 0.34),
			v2(R * 0.95, 0.66),
			v2(R * 0.8, 0.82),
			v2(1.42, 0.78),
			v2(1.36, 0.6),
		}, 30, lie, rubber)
		-- a white wall, and blocks round the tread
		b:lathe({ v2(1.42, 0.785), v2(1.72, 0.825), v2(1.74, 0.81) }, 30, lie, Color3.fromRGB(236, 222, 196))
		for i = 1, 20 do
			local t = i / 20 * 2 * pi
			b:box(
				v3(0.5, 0.12, 0.34),
				0.03,
				lie * ang(0, t, 0) * cf(R, 0.33, 0) * ang(0, 0, pi / 2) * cf(0, 0, 0),
				rubber
			)
			b:box(v3(0.5, 0.12, 0.34), 0.03, lie * ang(0, t + 0.157, 0) * cf(R, -0.33, 0) * ang(0, 0, pi / 2), rubber)
		end
		b:lathe({
			v2(1.38, 0.6),
			v2(1.3, 0.8),
			v2(1.05, 0.72),
			v2(0.86, 0.96),
			v2(0.5, 1.14),
			v2(0, 1.2),
		}, 26, lie, hub)
		local star = {}
		for i = 0, 9 do
			local t = i / 10 * 2 * pi
			local r = if i % 2 == 0 then 0.44 else 0.2
			star[i + 1] = v2(sin(t) * r, cos(t) * r)
		end
		b:extrude(star, 0.1, 0.03, cf(1.2, 0, 0) * ang(0, -pi / 2, 0), if k == 1 then C.coral else C.cream)
		for i = 1, 8 do
			local t = i / 8 * 2 * pi
			b:lathe(
				{ v2(0.11, 0.7), v2(0.11, 0.86), v2(0, 0.9) },
				7,
				lie * cf(cos(t) * 1.08, 0, sin(t) * 1.08),
				C.brass
			)
		end
		b:shade({ low = 0.9, high = 1, under = 0.08, grain = 0.08 })
		templates[k] = b:build({ smooth = 45, name = "Wheel" })
	end
	local press = Mesh.new()
	press:blob(v3(2.02, 0.74, 2.7), 2, CFrame.identity, Color3.fromRGB(58, 52, 62))
	press:shade({ low = 0.8, high = 1, under = 0.1, grain = 0.05 })
	local foot = press:build({ smooth = 60, name = "Foot" })
	local fender = Mesh.new()
	for i, z in Shell.AXLES do
		for _, x in { -1, 1 } do
			local home = cf(9.62 * x, R - 1.5, z) * ang(0, if x < 0 then pi else 0, 0)
			-- one hub cap was lost and came from another bus
			local template = templates[if i == 2 and x == 1 then 2 else 1]
			if template then
				local flat = if foot then Mesh.place(foot, cf(9.62 * x, -1.3, z), model) else nil
				table.insert(out, {
					part = Mesh.place(template, home, model),
					home = home,
					foot = flat,
					size = if flat then flat.Size else nil,
				})
			end
			local path = {}
			for k = 0, 22 do
				local t = pi * (-0.09 + 1.18 * k / 22)
				local d = v3(0, sin(t), cos(t))
				path[k + 1] = { p = v3(8.8 * x, R - 1.5, z) + d * (R + 0.42), u = d, v = v3(x, 0, 0) }
			end
			Carve.sweep(fender, path, {
				v2(-0.07, 0),
				v2(-0.07, 1.86),
				v2(0.02, 2.02),
				v2(0.16, 2.04),
				v2(0.34, 1.8),
				v2(0.5, 1.3),
				v2(0.6, 0.6),
				v2(0.66, 0),
			}, C.teal)
			local bead = {}
			for k = 0, 22 do
				local t = pi * (-0.09 + 1.18 * k / 22)
				bead[k + 1] = v3(10.8 * x, R - 1.5, z) + v3(0, sin(t), cos(t)) * (R + 0.47)
			end
			fender:tube(bead, 0.1, 6, C.brass)
		end
	end
	fender:shade({ low = 0.72, high = 1.12, under = 0.4, grain = 0.05 })
	addShell(fender, model, { smooth = 55, name = "Fenders", reflectance = 0.04 })
	-- what carries it: a frame, axles, a box of tools. You see it when the wheels fold
	local under = Mesh.new()
	for _, x in { -4, 4 } do
		under:box(v3(0.7, 0.5, 42), 0.1, cf(x, -1.1, 0), C.iron)
	end
	for _, z in Shell.AXLES do
		under:tube({ v3(-8.6, 0.3, z), v3(-7, -1.05, z), v3(7, -1.05, z), v3(8.6, 0.3, z) }, 0.2, 8, C.iron)
		under:blob(v3(1.6, 1, 1.4), 1, cf(0, -1.1, z), C.iron)
	end
	under:shade({ low = 0.8, high = 1.2 })
	addShell(under, model, { smooth = 45, name = "Frame" })
	return out
end

-- ---------------------------------------------------------------- the face, bumpers, lamps, ladder
local function facing(s: Skin.Skin, a: number, v: number): CFrame
	local p, out = s:at(a, v)
	return CFrame.lookAt(p, p + v3(out.X, 0, out.Z))
end

-- A pane of pressed glass that is lit from behind: bright in the middle, honey at the rim, with ribs like an old headlamp.
-- r: its radius, deep: how far it bulges. Its light looks along +Y
function Shell.lens(r: number, deep: number, hot: Color3, rim: Color3): Mesh.Builder
	local b = Mesh.new()
	local sides, rings = 48, { 0, 0.22, 0.45, 0.66, 0.82, 0.93, 1 }
	local ids: { { number } } = {}
	for k, q in rings do
		ids[k] = {}
		for i = 0, sides - 1 do
			local a = i / sides * 2 * pi
			local rib = if i % 4 < 2 then 1 else 1 - 0.26 * math.clamp((q - 0.2) / 0.5, 0, 1)
			local col = hot:Lerp(rim, q ^ 2.2)
			ids[k][i] = b:vert(
				v3(cos(a) * r * q, deep * (1 - q * q) + (if i % 4 < 2 then 0.03 * r * q else 0), sin(a) * r * q),
				Color3.new(col.R * rib, col.G * rib, col.B * rib)
			)
		end
	end
	for k = 1, #rings - 1 do
		for i = 0, sides - 1 do
			local j = (i + 1) % sides
			Carve.face(b, ids[k][i], ids[k][j], ids[k + 1][j], ids[k + 1][i], Vector3.yAxis)
		end
	end
	return b
end

local function face(s: Skin.Skin, model: Model): ({ BasePart }, { CFrame }, { Moving })
	local b = Mesh.new()
	local lenses: { BasePart }, eyes: { CFrame }, lids: { Moving } = {}, {}, {}
	-- two big round lamps, a little apart like the eyes of a child
	local lid = Mesh.new()
	local R = 1.62
	for _, edge in { R, R + 0.12 } do
		local grid = {}
		for i = 0, 12 do
			grid[i + 1] = {}
			local u = pi * (0.02 + 0.96 * i / 12)
			for k = 0, 8 do
				local w = -0.1 + 1.9 * k / 8
				grid[i + 1][k + 1] = at(
					lid,
					CFrame.identity,
					cos(u) * edge,
					sin(u) * sin(w) * edge,
					-sin(u) * cos(w) * edge * 0.62,
					C.mustard
				)
			end
		end
		for i = 1, 12 do
			for k = 1, 8 do
				local p = lid.p[grid[i][k]] + lid.p[grid[i + 1][k + 1]]
				Carve.face(
					lid,
					grid[i][k],
					grid[i + 1][k],
					grid[i + 1][k + 1],
					grid[i][k + 1],
					if edge > R then p else -p
				)
			end
		end
	end
	-- lashes: three short strokes on the edge
	for i = -1, 1 do
		local u = pi / 2 + i * 0.5
		local p = v3(cos(u) * 1.74, sin(u) * sin(-0.1) * 1.74, -sin(u) * cos(-0.1) * 1.74 * 0.62)
		lid:tube({ p, p + v3(cos(u) * 0.2, 0.1, -0.34) }, 0.055, 5, C.dark)
	end
	lid:shade({ low = 0.92, high = 1.06, under = 0.1, grain = 0.04 })
	local cap = lid:build({ smooth = 60, name = "Lid" })
	for _, x in { -1, 1 } do
		local eye = facing(s, s:front(0) - 5.2 * x, 2.1) * cf(0, 0, 0.42)
		local turn = eye * ang(-pi / 2, 0, 0)
		b:lathe({
			v2(1.5, -0.9),
			v2(1.62, -0.1),
			v2(1.7, 0.2),
			v2(1.62, 0.42),
			v2(1.44, 0.46),
			v2(1.32, 0.3),
			v2(1.26, 0.12),
		}, 30, turn, C.brass)
		local lens = Shell.lens(1.36, 0.5, WHITE, Color3.fromRGB(196, 118, 44))
		local part = Carve.set(lens, model, turn * cf(0, 0.2, 0), { smooth = 60, name = "Lens", material = Mat.Neon })
		if part then
			part.Color = Color3.fromRGB(196, 170, 128)
			part.CastShadow = false
			table.insert(lenses, part)
		end
		table.insert(eyes, eye)
		if cap then
			table.insert(lids, { part = Mesh.place(cap, eye * cf(0, 0, -0.1), model), home = eye * cf(0, 0, -0.1) })
		end
		-- cheeks: the round indicators
		local cheek = facing(s, s:front(0) - 7.9 * x, 1.7) * ang(-pi / 2, 0, 0)
		b:lathe({ v2(0.62, -0.3), v2(0.66, 0.12), v2(0.54, 0.2) }, 18, cheek, C.brass)
		b:lathe({ v2(0.54, 0.14), v2(0.4, 0.3), v2(0, 0.38) }, 18, cheek, C.coral)
	end
	-- the badge on its nose: brass, with a round cream button
	local badge = facing(s, s:front(0), 2.95) * ang(-pi / 2, 0, 0)
	b:lathe({ v2(0.95, -0.3), v2(1, 0.08), v2(0.9, 0.2), v2(0.78, 0.12), v2(0, 0.14) }, 28, badge, C.brass)
	b:lathe({ v2(0.78, 0.13), v2(0, 0.17) }, 28, badge, C.teal)
	b:lathe({ v2(0.42, 0.12), v2(0.36, 0.24), v2(0, 0.3) }, 20, badge, C.cream)
	-- it smiles: slats that are bent up at their ends
	for i = 0, 2 do
		local half = 2.75 - i * 0.55
		local pts = {}
		for k = 0, 14 do
			local t = k / 14 * 2 - 1
			local p, out = s:at(s:front(t * half), 0.72 - i * 0.42 + t * t * 0.62)
			pts[k + 1] = p + out * 0.08
		end
		b:tube(pts, function(t)
			return 0.17 - math.abs(t - 0.5) ^ 2 * 0.34
		end, 8, C.brass)
	end
	-- bumpers: thick and round, like a scarf
	for _, end_ in { "front", "back" } do
		local from, to
		if end_ == "front" then
			from, to = s:front(0) - 9.6, s:front(0) + 9.6
		else
			from, to = s:back(-7.6), s:back(7.6)
		end
		local pts = {}
		for i = 0, 28 do
			local p, out = s:at(from + (to - from) * i / 28, -0.42)
			pts[i + 1] = p + v3(out.X, 0, out.Z).Unit * 0.42 - v3(0, 0.12, 0)
		end
		b:tube(pts, function(t)
			return 0.44 * (1 - math.abs(t * 2 - 1) ^ 8 * 0.6)
		end, 12, C.cream)
		for _, k in { 0.3, 0.7 } do
			local p, out = s:at(from + (to - from) * k, -0.42)
			b:lathe(
				{ v2(0.2, 0.2), v2(0.34, 0.5), v2(0.34, 0.8), v2(0.2, 0.96), v2(0, 1) },
				12,
				CFrame.lookAt(p, p + v3(out.X, 0, out.Z)) * cf(0, -0.1, 0) * ang(-pi / 2, 0, 0),
				C.brass
			)
		end
	end
	-- mirrors on arms, left and right: from the front they are its ears
	for _, x in { -1, 1 } do
		local p = v3(8.6 * x, 7.6, -20.6)
		b:tube(Mesh.curve({ p, p + v3(1.5 * x, 0.9, -0.8), p + v3(2 * x, 0.2, -1.2) }, 5), 0.1, 7, C.brass)
		local look = CFrame.lookAt(p + v3(2 * x, -0.75, -1.2), p + v3(1.2 * x, -0.75, -8)) * ang(-pi / 2, 0, 0)
		b:lathe({ v2(0.5, -0.3), v2(0.9, -0.16), v2(0.96, 0.08), v2(0.76, 0.3), v2(0, 0.42) }, 20, look, C.teal)
		b:lathe({ v2(0.86, -0.17), v2(0, -0.171) }, 20, look, Color3.fromRGB(196, 222, 236))
	end
	-- the step under the door
	b:box(v3(1.9, 0.26, 5.4), 0.1, cf(9.9, -0.8, DOOR_Z), C.honey)
	for i = -1, 1 do
		b:box(v3(1.92, 0.06, 0.12), 0.02, cf(9.9, -0.65, DOOR_Z + i * 1.7), C.brass)
	end
	b:box(v3(0.4, 0.8, 5), 0.06, cf(8.95, -0.36, DOOR_Z), C.dark)
	-- two brass arms carry it
	for _, z in { -2.3, 2.3 } do
		b:tube(
			Mesh.curve({
				v3(9, 0.05, DOOR_Z + z),
				v3(9.7, -0.02, DOOR_Z + z),
				v3(10.62, -0.35, DOOR_Z + z),
				v3(10.7, -0.78, DOOR_Z + z),
			}, 4),
			0.085,
			7,
			C.brass
		)
	end
	-- ladder up the back, left of the hatch
	local rail: { { Vector3 } } = {}
	for i, x in { -5.6, -4.1 } do
		local pts = {}
		for k = 0, 9 do
			local p, out = s:at(s:back(x), 0.6 + k)
			pts[k + 1] = p + v3(0, 0, 0.42)
			if k == 0 or k == 9 then
				b:tube({ p, p + out * 0.4 }, 0.09, 6, C.brass)
			end
		end
		-- and over the edge onto the roof
		for _, v in { 0.1, 0.24, 0.4, 0.55 } do
			local p, out = s:at(s:back(x), Skin.WALL + v)
			table.insert(pts, v3(x, p.Y, p.Z) + v3(0, out.Y, out.Z).Unit * 0.42)
		end
		table.insert(pts, pts[#pts] - v3(0, 0.5, 0.2))
		b:tube(pts, 0.1, 7, C.brass)
		rail[i] = pts
	end
	for k = 1, 10 do
		b:tube({ rail[1][k], rail[2][k] }, 0.08, 6, C.brass)
	end
	-- the hook for a spare wheel, right of the hatch
	b:lathe(
		{ v2(0.5, -0.4), v2(0.5, 0.2), v2(0.3, 0.5), v2(0, 0.56) },
		12,
		cf(4.5, 2.3, 24.85) * ang(pi / 2, 0, 0),
		C.iron
	)
	-- exhaust
	b:tube(Mesh.curve({ v3(6.6, -1, 21), v3(6.9, -0.95, 24), v3(7.1, -0.6, 25) }, 4), 0.24, 9, C.iron)
	-- the box over the windscreen: Ui/Roll hangs the big sign on it
	local sign = cf(0, 11.25, -23.75) * ang(-0.16, 0, 0)
	b:box(v3(6.4, 1.7, 0.9), 0.36, sign, C.teal)
	b:shade({ low = 0.86, high = 1.05, under = 0.3, grain = 0.05 })
	addShell(b, model, { smooth = 45, name = "Dressing", reflectance = 0.05 })

	local plate = Carve.part(model, v3(5.6, 1.15, 0.1), sign * cf(0, 0, -0.44), Color3.fromRGB(150, 120, 86), Mat.Neon)
	plate.Name = "Sign"
	plate.CastShadow = false
	local moon = Mesh.new()
	local front = sign * cf(0, 0, -0.52)
	local function dot(x: number, y: number, rx: number, ry: number)
		local o = {}
		for i = 0, 11 do
			local t = i / 12 * 2 * pi
			o[i + 1] = v2(cos(t) * rx, sin(t) * ry)
		end
		moon:extrude(o, 0.04, 0.01, front * cf(x, y, 0), C.navy)
	end
	-- a full moon, a star on each side
	dot(0, 0, 0.3, 0.3)
	for _, p in { v2(-1.7, 0.05), v2(1.7, -0.05) } do
		local star = {}
		for i = 0, 9 do
			local t = i / 10 * 2 * pi
			local r = if i % 2 == 0 then 0.3 else 0.13
			star[i + 1] = v2(sin(t) * r, cos(t) * r)
		end
		moon:extrude(star, 0.04, 0.01, front * cf(p.X, p.Y, 0), C.navy)
	end
	addShell(moon, model, { smooth = 0, name = "Moon" })
	return lenses, eyes, lids
end

local function lamps(s: Skin.Skin, model: Model): { BasePart }
	local tail = {}
	local rims = Mesh.new()
	local function ball(name: string, p: Vector3, size: number, color: Color3): BasePart
		local part = Carve.part(model, Vector3.one * size, cf(p), color, Mat.Neon)
		part.Shape = Enum.PartType.Ball
		part.Name = name
		part.CastShadow = false
		return part
	end
	for _, x in { -1, 1 } do
		for i, v in { 1.5, 2.9 } do
			local p, out = s:at(s:back(7.3 * x), v)
			local size = if i == 1 then 0.62 else 0.44
			rims:lathe(
				{ v2(size, -0.3), v2(size + 0.1, 0.1), v2(size, 0.2) },
				18,
				CFrame.lookAt(p, p + v3(out.X, 0, out.Z)) * ang(-pi / 2, 0, 0),
				C.brass
			)
			local turn = CFrame.lookAt(p, p + v3(out.X, 0, out.Z)) * ang(-pi / 2, 0, 0)
			local pane = Shell.lens(size, 0.24, WHITE, Color3.fromRGB(if i == 1 then 120 else 190, 70, 40))
			local light =
				Carve.set(pane, model, turn * cf(0, 0.12, 0), { smooth = 60, name = "Tail", material = Mat.Neon })
			if light then
				light.Color = if i == 1 then Color3.fromRGB(150, 46, 38) else Color3.fromRGB(150, 116, 66)
				light.CastShadow = false
				table.insert(tail, light)
			end
		end
	end
	-- five small ones along the forehead
	for i = -2, 2 do
		if i ~= 0 then
			local p, out = s:at(s:front(i * 2.6 + math.sign(i) * 1.5), Skin.WALL + 0.1)
			ball("Marker", p + out * 0.12, 0.42, C.burn)
		end
	end
	addShell(rims, model, { smooth = 40, name = "Rims", reflectance = 0.05 })
	return tail
end

local function roof(s: Skin.Skin, model: Model)
	local b = Mesh.new()
	-- a rack on six feet, honey slats, a brass fence with round corners
	local x0, z0, z1 = 5.2, -15, 9.5
	local y = s:roof(x0) + 0.75
	for i = 0, 7 do
		local x = -4.6 + i * 9.2 / 7
		b:box(v3(0.72, 0.16, z1 - z0 - 0.4), 0.05, cf(x, y + math.max(0, s:roof(x) + 0.12 - y), (z0 + z1) / 2), C.honey)
	end
	for _, h in { 0.05, 0.95 } do
		local pts = {}
		local o = Carve.rounded(-x0, x0, z0, z1, 1.6, 5)
		for i, q in o do
			pts[i] = v3(q.X, y + h, q.Y)
		end
		table.insert(pts, pts[1])
		b:tube(pts, 0.1, 7, C.brass)
	end
	for i = 0, 6 do
		local z = z0 + 1.7 + i * (z1 - z0 - 3.4) / 6
		for _, x in { -x0, x0 } do
			b:tube({ v3(x, y + 0.95, z), v3(x, y - 0.1, z), v3(x * 1.02, s:roof(x * 1.02) - 0.1, z) }, 0.09, 6, C.brass)
		end
	end
	-- the chimney of the cocoa machine, with a hat
	local x, z = BusPlan.TEA.X, BusPlan.TEA.Z
	local base = s:roof(x) - 0.6
	b:tube(
		Mesh.curve(
			{ v3(x + 0.4, base, z), v3(x + 0.4, base + 1.6, z), v3(x + 0.1, base + 2.3, z), v3(x + 0.2, base + 3.4, z) },
			4
		),
		0.32,
		10,
		C.iron
	)
	b:lathe({ v2(0.5, 0.2), v2(0.5, 0.5), v2(0.36, 0.56) }, 14, cf(x + 0.4, base + 0.45, z), C.brass)
	b:lathe({ v2(0.75, 0), v2(0.7, 0.12), v2(0, 0.62) }, 14, cf(x + 0.2, base + 3.75, z), C.coral)
	b:shade({ low = 0.84, high = 1.05, under = 0.3, grain = 0.08 })
	addShell(b, model, { smooth = 45, name = "Rack" })

	-- what children leave on a bus. In pieces, so that each can be tied down a little crooked
	local bags = Mesh.new()
	local deck = s:roof(0) + 0.2
	local function case(size: Vector3, where: CFrame, color: Color3, strap: Color3)
		bags:box(size, 0.18, where, color)
		for _, k in { -0.28, 0.28 } do
			bags:box(v3(size.X * 0.09, size.Y + 0.08, size.Z + 0.08), 0.05, where * cf(size.X * k, 0, 0), strap)
		end
		bags:tube(
			Mesh.curve({
				(where * cf(-0.4, size.Y / 2, 0)).Position,
				(where * cf(0, size.Y / 2 + 0.34, 0)).Position,
				(where * cf(0.4, size.Y / 2, 0)).Position,
			}, 4),
			0.07,
			6,
			C.dark
		)
	end
	case(v3(4.4, 1.6, 2.7), cf(-2.2, deck + 0.8, -11.4) * ang(0, 0.12, 0), C.coral, C.dark)
	case(v3(3.2, 1.2, 2.1), cf(-2.3, deck + 2.2, -11.2) * ang(0, -0.24, 0), C.seat, C.honey)
	case(v3(2.2, 0.9, 1.5), cf(-1.9, deck + 3.25, -11.3) * ang(0.02, 0.3, 0.04), C.mustard, C.dark)
	case(v3(3, 1.7, 2.4), cf(2.5, deck + 0.85, -11) * ang(0, -0.14, 0), C.navy, C.brass)
	case(v3(3.4, 1.3, 2.2), cf(1.6, deck + 0.65, -1.2) * ang(0, 1.4, 0), C.mustard, C.wood)
	-- a tent, rolled up
	local roll = cf(-2.9, deck + 0.75, -5) * ang(pi / 2, 0, 0.05)
	bags:lathe(
		{ v2(0.1, -2.7), v2(0.66, -2.72), v2(0.75, -2.6), v2(0.75, 2.6), v2(0.66, 2.72), v2(0.1, 2.7) },
		18,
		roll,
		Color3.fromRGB(92, 158, 90)
	)
	for _, k in { -1.6, 1.6 } do
		bags:lathe({ v2(0.79, k - 0.14), v2(0.82, k), v2(0.79, k + 0.14) }, 18, roll, C.dark)
	end
	-- the globe from the class room, on its foot
	local globe = cf(2.6, deck + 1.5, -6.6)
	bags:blob(Vector3.one * 2, 3, globe, C.teal)
	local first = #bags.p
	for i, p in bags.p do
		if i > first - 700 and (p - globe.Position).Magnitude < 1.05 then
			local d = p - globe.Position
			if math.noise(d.X * 1.3 + 3, d.Y * 1.3, d.Z * 1.3) > 0.06 then
				bags.c[i] = Color3.fromRGB(232, 190, 96)
			end
		end
	end
	local bow = {}
	for i = 0, 10 do
		local t = -0.4 + i / 10 * pi
		bow[i + 1] = globe.Position + v3(cos(t) * 1.16, sin(t) * 1.16, 0)
	end
	bags:tube(bow, 0.08, 6, C.brass)
	bags:lathe({ v2(0.8, 0), v2(0.7, 0.18), v2(0.16, 0.26), v2(0.12, 0.6) }, 14, globe * cf(0, -1.5, 0), C.brass)
	-- a ball, and a sledge for a winter that has not come yet
	bags:blob(Vector3.one * 1.3, 2, cf(-0.3, deck + 0.68, -7.4), C.coral)
	for _, k in { -0.7, 0.7 } do
		bags:tube(
			Mesh.curve({
				v3(-2.4 + k, deck + 0.2, 3.6),
				v3(-2.4 + k, deck + 0.2, -0.2),
				v3(-2.4 + k, deck + 0.75, -0.9),
				v3(-2.4 + k, deck + 1.1, -0.4),
			}, 4),
			0.09,
			6,
			C.coral
		)
	end
	for i = 0, 4 do
		bags:box(v3(1.9, 0.12, 0.5), 0.04, cf(-2.4, deck + 0.62, 0.3 + i * 0.75), C.honey)
	end
	bags:shade({ low = 0.8, high = 1.06, under = 0.3, grain = 0.08 })
	Carve.dress(Carve.set(bags, model, CFrame.identity, { smooth = 42, name = "Luggage", uv = 1.6 }), Paints.weave())
end

local function floors(s: Skin.Skin, inner: Skin.Skin, model: Model)
	for i, skin in { inner, s } do
		local b = Mesh.new()
		local v = if i == 1 then 0 else -0.85
		local mid = b:vert(v3(0, v, 0), WHITE)
		local ring = {}
		for k = 1, 72 do
			local p = skin:at(skin.total * k / 72, v)
			ring[k] = b:vert(p, grey(if i == 1 then 0.72 else 1))
			b.u[ring[k]] = v2(p.X / 6, p.Z / 6)
		end
		b.u[mid] = v2(0, 0)
		if i == 1 then
			-- darker along the walls only: a second ring one stud further in
			local near = {}
			for k = 1, 72 do
				local p = b.p[ring[k]]
				local q = v3(p.X * 0.84, 0, p.Z * 0.95)
				near[k] = b:vert(q, WHITE)
				b.u[near[k]] = v2(q.X / 6, q.Z / 6)
			end
			for k = 1, 72 do
				local n = k % 72 + 1
				Carve.tri(b, mid, near[k], near[n], Vector3.yAxis)
				Carve.face(b, near[k], near[n], ring[n], ring[k], Vector3.yAxis)
			end
			tint(b, Color3.fromRGB(150, 92, 60))
			local part = Carve.set(b, model, CFrame.identity, { name = "Floor" })
			if part then
				part.CastShadow = false
			end
			Carve.dress(part, Paints.boards())
		else
			for k = 1, 72 do
				Carve.tri(b, mid, ring[k], ring[k % 72 + 1], -Vector3.yAxis)
			end
			local part = Carve.set(b, model, CFrame.identity, { name = "Under" })
			if part then
				part.Color = C.iron
				part.CastShadow = false
			end
		end
	end
end

function Shell.build(parent: Instance): Shell
	local model = Instance.new("Model")
	model.Name = "Shell"
	model.Parent = parent
	local outer = Skin.new(0, BusPlan.ROOF_Y - 0.1, 0.5, 1.7)
	local inner = Skin.new(9 - BusPlan.INNER_X, BusPlan.HEIGHT - 0.6)
	local out: Shell = {
		model = model,
		outer = outer,
		inner = inner,
		panes = {},
		leaves = {},
		jambs = {},
		wheels = {},
		lids = {},
		lenses = {},
		eyes = {},
		tail = {},
		hatch = nil,
		hatchWheel = nil,
		room = nil,
	}
	local outs, ins = Shell.holes(outer), Shell.holes(inner)
	shellBatch = Batch.new()
	local jobs: { () -> () } = {
		function()
			outside(outer, model)
		end,
		function()
			trim(outer, outs, model)
		end,
		function()
			paintwork(outer, outs, model)
		end,
		function()
			out.room = inside(inner, ins, model)
		end,
		function()
			out.panes = glass(outer, outs, model)
		end,
		function()
			Front.build(inner, model)
		end,
		function()
			out.leaves, out.jambs = door(model)
		end,
		function()
			out.hatch, out.hatchWheel = hatch(model)
		end,
		function()
			out.wheels = wheels(model)
		end,
		function()
			out.lenses, out.eyes, out.lids = face(outer, model)
		end,
		function()
			out.tail = lamps(outer, model)
			roof(outer, model)
		end,
		function()
			floors(outer, inner, model)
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
	local batch = shellBatch
	shellBatch = nil
	if batch then
		for _, part in Batch.flush(batch, model) do
			if string.find(part.Name, "^ShellFlat") then
				unshadowed(part)
			end
		end
	end
	return out
end

return Shell
