--!strict
--!native
--[[ Gate: the two roller doors of the depot. On the inside somebody painted the night on them. They roll up on a drum, slat by
slat, and behind the painted night stands the real one. While both are down the landscape outside can change unseen.
  Gate.load()                 carves them once (yields)
  Gate.front(open), Gate.back(open)    true, false. now = true: at once
  Gate.light(k, seconds)      the lamps of the hall: 1 = as they are, 0 = out
  Gate.shut()                 true when both are really down
  Gate.step(depot, dt)        depot = Plain/Depot's table, or nil while there is none ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = script.Parent.Parent.Road.Kit
local Carve = require(Kit.Carve)
local Glide = require(ReplicatedStorage.Shared.Sim.Glide)
local Mesh = require(Kit.Mesh)
local Paint = require(Kit.Paint)

local Gate = {}

local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos = math.pi, math.sin, math.cos
local FLOOR = -1.5
local WIDE, TALL, SLATS = 24.4, 20.4, 20
local SLAT = TALL / SLATS
local FRONT, BACK = -62, 58 -- the gates in the walls of Road/Depot
local HANG = 2.2 -- how far behind the wall the door hangs

type Door = {
	parts: { BasePart },
	goals: { CFrame },
	still: { BasePart }, -- housing and rails
	home: { CFrame },
	spin: number, -- 1 looks to +Z, -1 to -Z
	z: number,
	open: number,
	speed: number,
	run: number, -- the motor: goes evenly from 0 to 1
	to: number,
	shown: number, -- what the parts show
	at: number,
}
local doors: { Door } = {}
local model: Model? = nil

-- ---------------------------------------------------------------- the painted night
local function star(x: number, y: number, r: number, turn: number): number
	local a = (math.atan2(x, -y) + turn) % (2 * pi / 5) - pi / 5
	local d = math.sqrt(x * x + y * y)
	return d * cos(a) * 1.02 + math.abs(d * sin(a)) * 0.72 - r * 0.62
end
local STARS = {
	{ 0.12, 0.2, 0.034, 0.2 },
	{ 0.24, 0.42, 0.02, 0.9 },
	{ 0.31, 0.14, 0.024, 0.5 },
	{ 0.07, 0.52, 0.018, 0.1 },
	{ 0.42, 0.3, 0.014, 0.7 },
	{ 0.72, 0.1, 0.02, 0.3 },
	{ 0.86, 0.24, 0.036, 0.6 },
	{ 0.79, 0.45, 0.018, 1 },
	{ 0.93, 0.5, 0.022, 0 },
	{ 0.56, 0.08, 0.013, 0.4 },
	{ 0.18, 0.62, 0.013, 0.8 },
	{ 0.68, 0.58, 0.013, 0.2 },
}
local function painting(): Content?
	local W, H = 448, 360
	local smooth = Paint.smooth
	return Paint.image(W, H, function(px: number, py: number)
		local x, y = px / W, py / H
		local wx = x * W / H -- in heights, so that round things are round
		local n = Paint.fbm(x * 9, y * 9, 4, 3)
		-- brushed sky
		local r, g, b = 0.07 + y * 0.09, 0.2 + y * 0.17, 0.36 + y * 0.1
		local brush = math.noise(x * 3, y * 34, 2.2) * 0.05 + n * 0.03
		r, g, b = r + brush * 0.6, g + brush, b + brush
		-- the moon sleeps
		local mx, my, mr = wx - 0.64, y - 0.36, 0.215
		local d = math.sqrt(mx * mx + my * my) - mr
		local halo = math.exp(-math.max(d, 0) * 9) * 0.22
		r, g, b = r + halo * 0.9, g + halo * 0.75, b + halo * 0.4
		local bite = math.sqrt((mx + 0.115) ^ 2 + (my + 0.035) ^ 2) - mr * 0.86
		local moon = (1 - smooth(-0.003, 0.003, d)) * smooth(-0.003, 0.003, bite)
		if moon > 0 then
			local shade = 0.93 + n * 0.08 - math.max(0, -my) * 0.1 + math.min(0, d + 0.05) * 0.3
			r, g, b = r + (0.98 * shade - r) * moon, g + (0.86 * shade - g) * moon, b + (0.58 * shade - b) * moon
			-- one closed eye, a cheek, a smile
			local ex, ey = mx - 0.115, my + 0.03
			local eye = math.abs(math.sqrt(ex * ex + (ey + 0.022) ^ 2) - 0.036)
			local lash = if ey > -0.008 then 1 - smooth(0.0045, 0.008, eye) else 0
			local sx, sy = mx - 0.07, my - 0.085
			local mouth = math.abs(math.sqrt(sx * sx + (sy + 0.03) ^ 2) - 0.045)
			lash = math.max(lash, if sy > 0.001 then 1 - smooth(0.004, 0.0075, mouth) else 0)
			local cheek = math.exp(-((mx - 0.148) ^ 2 + (my - 0.045) ^ 2) * 1500) * 0.55
			r, g, b = r + (0.94 - r) * cheek, g + (0.45 - g) * cheek, b + (0.34 - b) * cheek
			r, g, b = r + (0.2 - r) * lash, g + (0.14 - g) * lash, b + (0.24 - b) * lash
		end
		for _, s in STARS do
			local dx, dy = wx - s[1] * W / H, y - s[2]
			if math.abs(dx) < 0.06 and math.abs(dy) < 0.06 then
				local k = 1 - smooth(-0.002, 0.002, star(dx, dy, s[3], s[4]))
				r, g, b = r + (0.98 - r) * k, g + (0.84 - g) * k, b + (0.52 - b) * k
			end
		end
		-- three hills
		for i = 1, 3 do
			local top = 0.7
				+ i * 0.065
				+ sin(x * (5 + i * 2.3) + i * 1.9) * (0.05 - i * 0.008)
				+ sin(x * 13 + i) * 0.008
			local k = smooth(-0.003, 0.003, y - top)
			if k > 0 then
				local t = 1 - i * 0.2 + brush * 1.5 - (y - top) * 0.5
				local hr, hg, hb = 0.12 * t, 0.42 * t, 0.4 * t
				if i == 3 then
					hr, hg, hb = 0.86 * (1 + brush * 2), 0.5 * (1 + brush * 2), 0.17
				end
				local rim = math.exp(-math.max(0, y - top) * 130) * 0.16
				r, g, b = r + (hr + rim - r) * k, g + (hg + rim - g) * k, b + (hb + rim * 0.6 - b) * k
			end
		end
		-- a small bus on the second hill
		local bx, by = wx - 0.27, y - 0.79
		local body = Paint.roundBox(bx, by, 0.062, 0.027, 0.014)
		if body < 0.02 then
			local k = 1 - smooth(-0.0015, 0.0015, body)
			local low = by > 0.004
			local br, bg, bb = 0.96, 0.88, 0.7
			if low then
				br, bg, bb = 0.93, 0.56, 0.16
			end
			local win = (bx + 0.055) % 0.0235
			if by > -0.017 and by < 0 and win > 0.005 and math.abs(bx) < 0.052 then
				br, bg, bb = 1, 0.86, 0.42
			end
			r, g, b = r + (br - r) * k, g + (bg - g) * k, b + (bb - b) * k
			for _, at in { -0.036, 0.036 } do
				local wheel = math.sqrt((bx - at) ^ 2 + (by - 0.028) ^ 2)
				local w = 1 - smooth(0.0105, 0.0125, wheel)
				r, g, b = r + (0.12 - r) * w, g + (0.1 - g) * w, b + (0.18 - b) * w
			end
		end
		-- years of wear: scratches where the slats rub
		local rub = smooth(0.36, 0.6, math.noise(x * 70, y * 9, 7)) * 0.16
		local dirt = 1 - math.max(0, n) * 0.12 - smooth(0.93, 1, y) * 0.12
		r, g, b = (r + (0.5 - r) * rub) * dirt, (g + (0.55 - g) * rub) * dirt, (b + (0.55 - b) * rub) * dirt
		return math.clamp(r, 0, 1), math.clamp(g, 0, 1), math.clamp(b, 0, 1), 1
	end)
end

-- ---------------------------------------------------------------- slats, drum, rails
local function slat(i: number): MeshPart?
	-- slightly bulged, picture on both sides
	local b = Mesh.new()
	local v0, v1 = 1 - (i - 1) / SLATS, 1 - i / SLATS
	local h = SLAT / 2 + 0.03
	local shape = {
		{ -h, 0.02 },
		{ -h * 0.82, 0.13 },
		{ -h * 0.3, 0.2 },
		{ h * 0.3, 0.2 },
		{ h * 0.82, 0.13 },
		{ h, 0.02 },
	}
	for side = -1, 1, 2 do
		local rows = {}
		for k, q in shape do
			local tone = if k == 1 then 0.55 elseif k == 6 then 0.72 elseif k == 5 then 1 else 0.94
			local col = Color3.new(tone, tone, tone)
			local a = b:vert(v3(-WIDE / 2, q[1], q[2] * side), col)
			local z = b:vert(v3(WIDE / 2, q[1], q[2] * side), col)
			local v = v0 + (v1 - v0) * (q[1] + h) / (2 * h)
			b.u[a], b.u[z] = v2(0, v), v2(1, v)
			rows[k] = { a, z }
		end
		for k = 1, #shape - 1 do
			Carve.face(b, rows[k][1], rows[k][2], rows[k + 1][2], rows[k + 1][1], v3(0, 0, side))
		end
	end
	return b:build({ smooth = 60, name = "Slat" .. i, material = Enum.Material.SmoothPlastic })
end

local TEAL, CREAM, WOOD, BRASS = c(38, 112, 118), c(244, 226, 188), c(134, 84, 56), c(226, 170, 78)
local function frame(): { MeshPart }
	local b = Mesh.new()
	for _, x in { -WIDE / 2 - 0.35, WIDE / 2 + 0.35 } do
		b:box(v3(1.2, TALL + 1, 1), 0.18, cf(x, FLOOR + TALL / 2, 0), WOOD)
		b:box(v3(0.5, TALL, 1.2), 0.1, cf(x, FLOOR + TALL / 2, 0), c(70, 62, 84))
		b:box(v3(1.9, 1.4, 1.7), 0.25, cf(x, FLOOR + 0.7, 0), CREAM)
		for k = 0, 3 do
			b:box(v3(0.36, 0.36, 1.2), 0.12, cf(x + 0.32 * math.sign(x), FLOOR + 3 + k * 4.4, 0), BRASS)
		end
	end
	-- the cap over the drum: boards, a round front, a scalloped edge
	local top = FLOOR + TALL + 0.4
	local outline = {}
	for k = 0, 10 do
		local t = -pi / 2 + k / 10 * pi
		outline[k + 1] = v2(1.6 + cos(t) * 2.6, sin(t) * 2.6)
	end
	table.insert(outline, v2(-0.9, 2.6))
	table.insert(outline, v2(-0.9, 1.1))
	table.insert(outline, v2(-0.6, -2.6))
	local pose = cf(0, top, 0) * ang(0, -pi / 2, 0)
	for k, x in { -10.4, -3.5, 3.5, 10.4 } do
		b:extrude(outline, 6.86, 0.12, cf(x, 0, 0) * pose, if k % 2 == 0 then TEAL else c(44, 124, 128))
	end
	for _, x in { -13.9, -6.95, 0, 6.95, 13.9 } do
		b:extrude(outline, 0.34, 0.08, cf(x, top, 0) * ang(0, -pi / 2, 0) * CFrame.new(-0.14, 0, 0), BRASS)
	end
	for k = 0, 19 do
		local x = -WIDE / 2 + (k + 0.5) * WIDE / 20
		b:extrude(
			{ v2(-0.6, 0), v2(-0.52, -0.6), v2(-0.25, -0.95), v2(0.25, -0.95), v2(0.52, -0.6), v2(0.6, 0) },
			0.12,
			0.03,
			cf(x, top - 2.5, 3.4),
			if k % 2 == 0 then CREAM else c(214, 74, 56)
		)
	end
	b:shade({ low = 0.8, high = 1.03, under = 0.3, grain = 0.12 })
	local out = {}
	local p = b:build({ smooth = 40, name = "GateFrame", material = Enum.Material.Wood })
	if p then
		table.insert(out, p)
	end
	return out
end

local function bar(): MeshPart?
	-- the lowest piece is iron, with two handles and a rubber lip
	local b = Mesh.new()
	b:box(v3(WIDE, 0.9, 0.7), 0.16, cf(0, 0, 0), c(214, 74, 56))
	b:box(v3(WIDE, 0.3, 0.5), 0.1, cf(0, -0.5, 0), c(40, 36, 52))
	for _, x in { -7, 7 } do
		for _, s in { -1, 1 } do
			b:tube(
				{ v3(x - 0.9, 0, s * 0.3), v3(x - 0.7, 0, s * 0.8), v3(x + 0.7, 0, s * 0.8), v3(x + 0.9, 0, s * 0.3) },
				0.12,
				6,
				BRASS
			)
		end
	end
	b:shade({ low = 0.8, high = 1.05, grain = 0.1 })
	return b:build({ smooth = 40, name = "GateBar", material = Enum.Material.Metal })
end

-- where slat number i (0 = the lowest edge) is when the door has come up by `up`
local R0 = 0.95
local function place(i: number, up: number): CFrame
	local l = (i + 0.5) * SLAT + up
	if l < TALL then
		return cf(0, FLOOR + l, 0)
	end
	-- around the drum, every turn a little further out
	local over = l - TALL
	local whole = up + TALL -- the outermost layer is the lowest slat
	local turns = (whole - l) / (2 * pi * 1.4)
	local r = R0 + math.min(turns, 2.4) * 0.34 + 0.2
	local a = over / 1.25
	return cf(0, FLOOR + TALL + sin(a) * r, r - cos(a) * r) * ang(a, 0, 0)
end

local loaded = false
function Gate.load()
	if loaded then
		return
	end
	loaded = true
	local m = Instance.new("Model")
	m.Name = "Gates"
	local slats: { [number]: MeshPart } = {}
	local image: Content? = nil
	local fixed: { MeshPart } = {}
	local rail: MeshPart? = nil
	local left = 3
	task.spawn(function()
		image = painting()
		left -= 1
	end)
	task.spawn(function()
		fixed = frame()
		rail = bar()
		left -= 1
	end)
	task.spawn(function()
		local open = SLATS
		for i = 1, SLATS do
			task.spawn(function()
				local p = slat(i)
				if p then
					slats[i] = p
				end
				open -= 1
			end)
		end
		while open > 0 do
			task.wait()
		end
		left -= 1
	end)
	while left > 0 do
		task.wait()
	end
	for k, z in { FRONT, BACK } do
		-- both look into the hall
		local spin = if k == 1 then 1 else -1
		local d: Door = {
			parts = {},
			goals = {},
			still = {},
			home = {},
			spin = spin,
			z = z + spin * HANG,
			open = 0,
			speed = 0,
			run = 0,
			to = 0,
			shown = -1,
			at = 1e9,
		}
		local function add(t: MeshPart?, list: { BasePart }): MeshPart?
			if not t then
				return nil
			end
			local p = t:Clone()
			p.Anchored = true
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
			p.Parent = m
			table.insert(list, p)
			return p
		end
		for i = 1, SLATS do
			local p = add(slats[i], d.parts)
			Carve.dress(p, image)
		end
		add(rail, d.parts)
		for _, f in fixed do
			add(f, d.still)
			table.insert(d.home, CFrame.new(f:GetAttribute("Offset") :: Vector3))
		end
		doors[k] = d
	end
	model = m
end

function Gate.front(open: boolean, now: boolean?)
	local d = doors[1]
	if d then
		d.to = if open then 1 else 0
		if now then
			d.run, d.open, d.speed = d.to, d.to, 0
		end
	end
end
function Gate.back(open: boolean, now: boolean?)
	local d = doors[2]
	if d then
		d.to = if open then 1 else 0
		if now then
			d.run, d.open, d.speed = d.to, d.to, 0
		end
	end
end
function Gate.shut(): boolean
	for _, d in doors do
		if d.open > 0.004 or d.to > 0 then
			return false
		end
	end
	return #doors > 0
end
-- high enough for the roof of the bus
function Gate.clear(): boolean
	local d = doors[1]
	return d == nil or d.open > 0.7
end
function Gate.ready(): boolean
	return model ~= nil
end

-- ---------------------------------------------------------------- the lamps of the hall
local lights: { { light: Light, full: number } } = {}
local bulbs: { { part: BasePart, full: Color3 } } = {}
local lit: { x: number, v: number, to: number, w: number, shown: number } = { x = 1, v = 0, to = 1, w = 5, shown = 1 }
local known: Instance? = nil
function Gate.light(k: number, seconds: number)
	lit.to, lit.w = k, Glide.rate(seconds)
	if seconds <= 0 then
		lit.x, lit.v = k, 0
	end
end
local OUT = c(38, 40, 58)
local function lamps(hall: Model, dt: number)
	if known ~= hall then
		known = hall
		lights, bulbs = {}, {}
		for _, d in hall:GetDescendants() do
			if d:IsA("Light") then
				table.insert(lights, { light = d, full = d.Brightness })
			elseif d:IsA("BasePart") and d.Name == "Bulbs" then
				table.insert(bulbs, { part = d, full = d.Color })
			end
		end
		lit.shown = 1
	end
	local x, v = Glide.settle(lit.x - lit.to, lit.v, lit.w, dt)
	lit.x, lit.v = lit.to + x, v
	local k = math.clamp(lit.x, 0, 1.2)
	if math.abs(k - lit.shown) > 0.002 then
		lit.shown = k
		-- the hall of Road/DepotLife dims its own lamps when it is told so
		local own = hall:GetAttribute("Z") ~= nil
		if own then
			hall:SetAttribute("Lamps", k)
		end
		for _, l in if own then {} else lights do
			l.light.Brightness = l.full * k
			l.light.Enabled = k > 0.01
		end
		for _, b in bulbs do
			b.part.Color = OUT:Lerp(b.full, math.min(k, 1))
		end
	end
end

-- ---------------------------------------------------------------- every frame
function Gate.step(depot: any?, dt: number)
	local m = model
	if not m then
		return
	end
	local hall: Model? = depot and depot.model
	local here = hall ~= nil and hall:IsDescendantOf(workspace)
	if not here then
		if m.Parent then
			m.Parent = nil
		end
		return
	end
	if not m.Parent then
		m.Parent = (hall :: Model).Parent
		for _, d in doors do
			d.at = 1e9
		end
	end
	lamps(hall :: Model, dt)
	if (hall :: Model):GetAttribute("Z") ~= nil and (hall :: Model):GetAttribute("Doors") ~= 1 then
		-- that hall has a plain door of its own in the same gate: it stays up, the painted ones hang in front of it
		(hall :: Model):SetAttribute("Doors", 1)
	end
	if doors[1] and (hall :: Model):GetAttribute("Z") ~= nil then
		-- the signal beside the gate
		local up = doors[1].open > 0.5
		if (hall :: Model):GetAttribute("Go") ~= up then
			(hall :: Model):SetAttribute("Go", up)
		end
	end
	local z: number = depot.z
	local pose: CFrame = depot.pose
	for _, d in doors do
		if d.run ~= d.to then
			-- up in two seconds, down by its own weight a little faster
			d.run += math.clamp(d.to - d.run, -dt / 1.5, dt / 1.9)
		end
		if d.open ~= d.run or d.speed ~= 0 then
			local x, v = Glide.settle(d.open - d.run, d.speed, 9, dt)
			d.open, d.speed = d.run + x, v
			if math.abs(x) < 2e-4 and math.abs(v) < 2e-3 then
				d.open, d.speed = d.run, 0
			end
		end
		if math.abs(d.open - d.shown) > 1e-4 or d.at ~= z then
			d.shown, d.at = d.open, z
			local base = pose * cf(0, 0, d.z) * ang(0, if d.spin > 0 then 0 else pi, 0)
			local up = d.open * (TALL - 0.5)
			for i, p in d.parts do
				local at = if i <= SLATS then place(i - 1, up) else cf(0, FLOOR + 0.45 + up, 0)
				d.goals[i] = base * at * cf(p:GetAttribute("Offset") :: Vector3)
			end
			workspace:BulkMoveTo(d.parts, d.goals, Enum.BulkMoveMode.FireCFrameChanged)
			for i, p in d.still do
				p.CFrame = base * d.home[i]
			end
		end
	end
end

return Gate
