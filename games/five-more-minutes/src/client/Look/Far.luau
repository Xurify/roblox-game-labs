--!strict
--[[ Around the dream stands your own room, forty times as big: you are very small on your own bed. The same lamp (it is the
moon here), the same headboard, pillows, window and clock, in the same places. Between them a sea of sheets.
  Far.prepare()                      makes the shapes, once (yields)
  Far.show(origin, parent)           Far.hide()           Far.seen(on)
  Far.fringe(list)                   its tassels, for Moments/Gather
  Far.step(t, dt, c)                 c = { deep = 0..6, left = seconds, ring = 0..1, at = Vector3 (you), lamp = 0..1 }
]]
local Look = script.Parent
local Ground = require(Look.Ground)
local Make = require(Look.Make)
local Paint = require(Look.Parent.Kit.Paint)
local Room = require(Look.Room)

local Far = {}

local rgb, V, C, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local BIG = 40 -- squares of the blanket on the bed are 1 stud, those of the land 40
local MID = V(0, 2.72, -1) -- the middle of the land, in your bedroom
local function big(x: number, y: number, z: number): Vector3
	return (V(x, y, z) - MID) * BIG
end

local folder = Instance.new("Folder")
folder.Name = "Far"
local origin = Vector3.zero
type Rising = { model: Model, home: CFrame, lift: number }
local rising: { Rising } = {}
local sea: MeshPart? = nil
local lampGlow: ImageLabel? = nil
local lampSkin: any = nil
local clock: { body: Model, hand: Model, home: CFrame }? = nil
local clockGlow: ImageLabel? = nil
local toys: { { model: Model, r: number, a: number, y: number, spin: number } } = {}
local motes: ParticleEmitter? = nil
local moteBox: Part? = nil
local islands: { { part: MeshPart, home: CFrame, seed: number } } = {}

local PERIOD = 200
local function wave(x: number, z: number): number
	local k = 2 * pi / PERIOD
	return 6 * sin(k * (x + z))
		+ 3.5 * sin(k * (2 * x - z) + 1.3)
		+ 2 * sin(k * (x + 3 * z) + 4)
		+ 1.4 * sin(k * (4 * x + z) + 2)
end

local function halo(parent: Instance, studs: number, colour: Color3, image: Content?): ImageLabel
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromScale(studs, studs)
	g.LightInfluence = 0
	g.MaxDistance = math.huge
	g.Brightness = 1
	g.ClipsDescendants = false
	g.Parent = parent
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Size = UDim2.fromScale(1, 1)
	i.ImageColor3 = colour
	if image then
		(i :: any).ImageContent = image
	end
	i.Parent = g
	return i
end

local function anchor(at: CFrame, parent: Instance): Part
	local p = Instance.new("Part")
	p.Size = Vector3.one
	p.Anchored = true
	p.Transparency = 1
	Make.quiet(p)
	p.CastShadow = false
	p.CFrame = at
	p.Parent = parent
	return p
end

-- the hem of the world: tassels that lie out over the sheets
local EDGE, TASSELS = 151, 60
local fringe: { MeshPart } = {}
local beyond: { { part: MeshPart, at: Vector3 } } = {}
local hills: { { part: MeshPart, at: CFrame } } = {}
local turnOf = 0
local ready = false
function Far.prepare()
	if ready then
		return
	end
	ready = true
	Make.shape("sea", "silk", function(b)
		b:sheet(1600, 1600, 48, 48, function(x, z)
			local y = wave(x, z)
			return y, rgb(96, 122, 214):Lerp(rgb(206, 216, 255), math.clamp((y + 9) / 24, 0, 1))
		end)
	end, 180, 50)
	-- the same sheets further out, nearly flat: they meet the canopy, so that there is no gap at the horizon
	Make.shape("seafar", "silk", function(b)
		b:sheet(2000, 2000, 10, 10, function(x, z)
			local y = sin(x * pi / 500) * 3 + cos(z * pi / 400) * 3
			return y, rgb(150, 170, 236):Lerp(rgb(190, 204, 250), (y + 6) / 12)
		end)
	end, 180, 50)
	-- the last of them rise like a blanket over somebody's knees: the engine draws a dark line along the horizon, and this hides it
	Make.shape("seahill", "silk", function(b)
		b:sheet(2000, 1100, 22, 9, function(x, z)
			local k = math.clamp(z / 1100 + 0.5, 0, 1)
			local top = 190 + 46 * cos(x * pi / 1000) + 20 * sin(x * pi / 260)
			return k * k * (3 - 2 * k) * top, rgb(160, 176, 240):Lerp(rgb(188, 190, 248), k)
		end)
	end, 180, 50)
	Make.shape("fringe", "knit", function(b)
		local wool, knot = rgb(255, 232, 190), rgb(240, 150, 110)
		b:tube({ V(-8, 0.4, 0), V(0, 0.6, 0), V(8, 0.4, 0) }, 0.7, 8, knot)
		for i = -2, 2 do
			local x = i * 3.2
			b:tube({ V(x, 0.4, 0), V(x, 0.3, 2), V(x, 0, 3.4) }, 0.42, 7, wool)
			b:blob(V(1.7, 1.5, 1.7), 1, C(x, 0, 3.6), knot)
			for j = -2, 2 do
				b:tube(
					{ V(x + j * 0.2, 0, 4), V(x + j * 0.42, -0.5, 7), V(x + j * 0.66, -1.6, 10.5 + (i * j) % 3 * 0.5) },
					function(t)
						return 0.3 + t * 0.12
					end,
					5,
					wool
				)
			end
		end
	end, 70, 2)
	Make.shape("toystar", "glow", function(b)
		Room.star(1, CFrame.identity, b, rgb(255, 206, 110), 0.42)
	end, 30, 1.2)
	Make.shape("thread", nil, function(b)
		b:tube({ V(0, 0, 0), V(0, 60, 0) }, 0.12, 5, rgb(220, 220, 250))
	end)
	-- soft round light
	local n = 128
	local soft = Paint.image(n, n, function(x, y)
		local d = math.sqrt((x - n / 2) ^ 2 + (y - n / 2) ^ 2) / (n / 2)
		local k = math.clamp(1 - d, 0, 1)
		return 1, 1, 1, k * k * (0.35 + 0.65 * k * k)
	end)
	Far.soft = soft

	local function place(m: Model, home: CFrame, lift: number, shadows: boolean?)
		if not shadows then
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					p.CastShadow = false
				end
			end
		end
		m.Parent = folder
		table.insert(rising, { model = m, home = home, lift = lift })
	end
	local scale = V(BIG, BIG, BIG)

	-- the head of the bed, and pillows like mountains
	local head = Make.figure("Headboard")
	Make.sew(head, "headboard", nil, scale)
	Make.sew(head, "bedstar", nil, scale)
	place(head, CFrame.new(big(0, 0, -3)), 14)
	for i, q in
		{
			{ -0.5, 3.35, -6.9, 1.75, 2.6, 1.3, -1.02, 0.08 },
			{ 1.95, 3.6, -7.2, 1.5, 2.5, 1.25, -1.12, -0.24 },
			{ -2.75, 3.5, -7.2, 1.35, 2.4, 1.2, -1.15, 0.3 },
		}
	do
		local m = Make.figure("Mountain")
		Make.sew(m, if i == 2 then "mountainstripe" else "mountain", nil, V(q[4], q[5], q[6]) * BIG)
		place(m, CFrame.new(big(q[1], q[2] - 0.7, q[3])) * A(q[7], q[8], 0), 0)
	end

	-- the lamp of your room is the moon
	local lamp = Make.figure("Lamp")
	Make.sew(lamp, "lampbase", nil, scale)
	local shade = Make.sew(lamp, "lampshade", nil, scale)
	if shade then
		shade.DoubleSided = true
		lampSkin = shade:FindFirstChildOfClass("SurfaceAppearance")
	end
	Make.sew(lamp, "bedside", C(0, -2.62 * BIG, 0.2 * BIG), scale)
	place(lamp, CFrame.new(big(-5.0, 2.62, -8.6)), 30)
	local glow = anchor(CFrame.identity, folder)
	glow.Name = "LampGlow"
	Make.weld(lamp, glow, C(0, 2.7 * BIG, 0))
	lampGlow = halo(glow, 620, rgb(255, 206, 140), soft)

	-- the clock at your feet: its hand runs back to zero
	local body, hand = Room.alarmClock(BIG)
	for _, m in { body, hand } do
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.CastShadow = false
			end
		end
		m.Parent = folder
	end
	local at = big(-5.4, 4.6, 6.8)
	clock = { body = body, hand = hand, home = CFrame.lookAt(at, V(0, 40, 0)) * A(0, pi, 0) }
	local bells = anchor(CFrame.identity, folder)
	Make.weld(body, bells, C(0, 2.9 * BIG, 0))
	clockGlow = halo(bells, 520, rgb(255, 170, 120), soft)

	-- a mobile hangs over the bed
	for i = 0, 13 do
		local m = Make.figure("Toy")
		local r = 34 + (i * 0.618 % 1) * 104
		local size = 3.6 + (i % 4) * 1.5
		if i % 5 == 3 then
			Make.sew(m, "cloud", nil, V(4.2, 4.2, 4.2))
		else
			Make.sew(m, "toystar", nil, V(size, size, size))
		end
		for k = 0, 2 do
			Make.sew(m, "thread", C(0, k * 60 + (if i % 5 == 3 then 5 else size * 0.9), 0))
		end
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.CastShadow = false
			end
		end
		m.Parent = folder
		table.insert(toys, { model = m, r = r, a = i * 2.4, y = 58 + (i * 0.38 % 1) * 62, spin = i })
	end

	-- pillows adrift on the sea
	for i, q in
		{ { 262, 40, 60 }, { 300, -120, 78 }, { 214, 190, 46 }, { -286, 40, 70 }, { 40, 300, 66 }, { 170, 330, 84 } }
	do
		local p = Make.copy(if i % 2 == 0 then "mountainstripe" else "mountain", CFrame.identity, folder)
		if p then
			p.Size *= V(q[3], q[3] * 0.95, q[3] * 0.86)
			p.CastShadow = false
			table.insert(islands, { part = p, home = CFrame.new(q[1], -30, q[2]) * A(0.12, i * 1.3, 0.1), seed = i })
		end
	end

	sea = Make.copy("sea", CFrame.identity, folder)
	if sea then
		sea.CastShadow = false
	end
	for i = -2, 2 do
		for j = -2, 2 do
			local p = Make.copy("seafar", CFrame.identity, folder)
			if p then
				p.CastShadow = false
				table.insert(beyond, { part = p, at = V(i * 1990, -52, j * 1990) })
			end
		end
	end

	for i = 1, 14 do
		local p = Make.copy("seahill", CFrame.identity, folder)
		if p then
			p.CastShadow = false
			local off = p:GetAttribute("Offset") :: Vector3
			table.insert(hills, { part = p, at = A(0, i / 14 * 2 * pi, 0) * C(0, -58, 3500) * C(off) })
		end
	end

	for i = 1, TASSELS do
		local p = Make.copy("fringe", CFrame.identity, folder)
		if p then
			p.CastShadow = false
			fringe[i] = p
		end
	end

	-- dust in the lamp light
	local box = anchor(CFrame.identity, folder)
	box.Size = V(70, 34, 70)
	moteBox = box
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(rgb(255, 236, 200))
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.32),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Transparency = NumberSequence.new(0.35)
	e.Lifetime = NumberRange.new(4, 7)
	e.Rate = 16
	e.Speed = NumberRange.new(0.3, 1.4)
	e.SpreadAngle = Vector2.new(180, 180)
	e.LightEmission = 1
	e.Parent = box
	motes = e
end
Far.soft = nil :: Content?

local place: Instance? = nil
local seen = true
function Far.show(o: Vector3, parent: Instance)
	origin, place = o, parent
	folder.Parent = if seen then place else nil
end
function Far.hide()
	place = nil
	folder.Parent = nil
end
-- not while you are in your own room
function Far.seen(on: boolean)
	if on ~= seen then
		seen = on
		folder.Parent = if on then place else nil
	end
end

-- from the land towards the lamp; the light of the dream comes from there
function Far.lampWay(): Vector3
	return (big(-5.0, 5.3, -8.6)).Unit
end

-- the tassels hang on the hem of the land: whoever takes the land takes them too
function Far.fringe(list: { any })
	for _, p in fringe do
		table.insert(list, { part = p, cf = p.CFrame, size = p.Size, scale = 1 })
	end
end

local WIND = V(0.8, 0, 0.6) * 5
function Far.step(t: number, _dt: number, c: { deep: number, left: number, ring: number, at: Vector3, lamp: number })
	if not folder.Parent then
		return
	end
	for _, r in rising do
		Make.move(r.model, CFrame.new(origin + V(0, r.lift * c.deep, 0)) * r.home)
	end
	if sea then
		-- the same waves for ever: after one period the cloth is back where it was
		local x, z = (WIND.X * t) % PERIOD, (WIND.Z * t) % PERIOD
		for _, q in beyond do
			q.part.CFrame = CFrame.new(origin + q.at) -- they do not move; from here nobody can tell
		end
		for _, q in hills do
			q.part.CFrame = CFrame.new(origin) * q.at
		end
		sea.CFrame = CFrame.new(origin + V(x, -36 + sin(t * 0.4) * 1.2, z))
	end
	for _ = 1, if Ground.taken then 0 else 8 do
		turnOf = turnOf % TASSELS + 1
		local p = fringe[turnOf]
		if p then
			local a = turnOf / TASSELS * 2 * pi
			local out = V(cos(a), 0, sin(a))
			local x, z = out.X * EDGE, out.Z * EDGE
			local y, y2 = Ground.y(x, z, t), Ground.y(x * 1.05, z * 1.05, t)
			p.CFrame = CFrame.lookAt(origin + V(x, y + 0.6, z), origin + V(x * 0.95, y + 0.6 + (y - y2), z * 0.95))
				* C(p:GetAttribute("Offset") :: Vector3)
		end
	end
	for _, i in islands do
		i.part.CFrame = CFrame.new(origin + V(0, sin(t * 0.5 + i.seed) * 3, 0))
			* i.home
			* A(sin(t * 0.37 + i.seed) * 0.05, 0, cos(t * 0.31 + i.seed) * 0.05)
	end
	for _, m in toys do
		local a = m.a + t * 0.012
		Make.move(
			m.model,
			CFrame.new(origin + V(cos(a) * m.r, m.y + sin(t * 0.5 + m.spin) * 2 + c.deep * 7, sin(a) * m.r))
				* A(0, t * 0.22 + m.spin, sin(t * 0.7 + m.spin) * 0.06)
		)
	end
	local k = clock
	if k then
		local r = c.ring
		local hop = if r > 0 then math.abs(sin(t * 9)) * 9 * r else 0
		local home = CFrame.new(origin + V(0, hop, 0))
			* k.home
			* A(0, 0, sin(t * 41) * 0.05 * r)
			* CFrame.new(sin(t * 57) * 3 * r, 0, 0)
		Make.move(k.body, home)
		Make.move(k.hand, home * A(0, 0, -Room.angle(math.max(c.left, 0))))
		if clockGlow then
			clockGlow.ImageTransparency = 1 - r * (0.5 + 0.3 * sin(t * 18))
		end
	end
	if lampGlow then
		lampGlow.ImageTransparency = 1 - 0.62 * c.lamp
	end
	if lampSkin then
		lampSkin.EmissiveStrength = 0.1 + 0.75 * c.lamp
		lampSkin.EmissiveTint = rgb(255, 188, 112)
	end
	if moteBox and motes then
		moteBox.CFrame = CFrame.new(c.at + V(0, 12, 0))
		motes.Speed = NumberRange.new(0.3 + c.ring * 3, 1.4 + c.ring * 9)
	end
end

return Far
