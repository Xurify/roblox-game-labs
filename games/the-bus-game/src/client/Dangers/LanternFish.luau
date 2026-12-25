--!strict
--!native
--[[ The Lantern Fish: larger than the bus, and it likes light. The water turns black, a small pale lamp comes swimming, and
behind the lamp there is somebody. Every light off, until it has passed.
  right: it looks in at the windows, sees nothing to eat, yawns, and swims on.
  wrong: it presses its nose against the glass, one lamp goes out with a gulp, and it leaves with a hiccup of bubbles. ]]
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Fx = require(script.Parent.Parent.Trouble.Fx)
local Look = require(script.Parent.Parent.Road.Look)
local Paint = require(script.Parent.Parent.Road.Kit.Paint)
local Pictures = require(script.Parent.Parent.Water.Pictures)

local It = {}
It.__index = It
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local sin, cos, clamp, pi = math.sin, math.cos, math.clamp, math.pi
local BACK, SIDE, BELLY = c(70, 80, 138), c(116, 124, 182), c(242, 224, 206)
local FIN, TIP, ROSE = c(140, 122, 180), c(228, 196, 208), c(232, 146, 148)
local INK, WARM, LIGHT = c(38, 28, 34), c(255, 164, 92), c(255, 214, 184)
-- half its width, half its height, nose to middle, middle to the end of the tail
local W, H, FRONT, REAR = 13.5, 12, 21, 30
local JOINT = 12 -- here the tail begins to swing
local made: { [string]: MeshPart }? = nil
local soft: Content? = nil

local function smooth(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- ---------------------------------------------------------------- the shape: a full round head, a waist, a slim tail
local function thick(z: number): number
	if z < 0 then
		return math.max(0, 1 - (-z / FRONT) ^ 2.5) ^ (1 / 2.5)
	end
	local k = z / REAR
	return math.sqrt(math.max(0, 1 - k * k)) * (1 - 0.64 * smooth(k / 0.85))
end
local function point(a: number, z: number, k: number): Vector3
	local y = sin(a) * H * (if sin(a) < 0 then 1.05 else 1)
	return v3(cos(a) * W * k, y * k + 2 * smooth(z / REAR), z)
end
-- where the face is, seen from the front, and which way it looks there
local function face(x: number, y: number): (Vector3, Vector3)
	local function at(px: number, py: number): Vector3
		local r = math.sqrt((px / W) ^ 2 + (py / (if py < 0 then H * 1.05 else H)) ^ 2)
		return v3(px, py, -FRONT * math.max(0, 1 - r ^ 2.5) ^ (1 / 2.5))
	end
	local p = at(x, y)
	return p, (at(x, y + 0.1) - p):Cross(at(x + 0.1, y) - p).Unit
end
local function skin(b: any, zs: { number }, ks: { number })
	local n = 56
	local rows: { { number } } = {}
	for i, z in zs do
		local row = {}
		for j = 0, n do
			local a = j / n * 2 * pi - pi / 2
			row[j + 1] = b:vert(point(a, z, ks[i]), Color3.new(1, 1, 1))
			b.u[row[j + 1]] = Vector2.new(0.004 + j / n * 0.992, 0.004 + (z + FRONT) / (FRONT + REAR) * 0.992)
		end
		rows[i] = row
	end
	for i = 1, #rows - 1 do
		for j = 1, n do
			b:quad(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j])
		end
	end
end
-- the skin is painted like the rest of the book: soft borders, brush strokes, pale spots on its back, warm cheeks
local function paint(): Content?
	local rng = Random.new(11)
	local spots = {}
	for i = 1, 34 do
		local z = rng:NextNumber(-13, 22)
		local a = pi / 2 + rng:NextNumber(-1.05, 1.05)
		spots[i] = { at = point(a, z, thick(z)), r = rng:NextNumber(0.5, 1.5) * (1 - z / 60) }
	end
	local n = 512
	return Paint.image(n, n, function(px: number, py: number)
		local z = py / n * (FRONT + REAR) - FRONT
		local p = point(px / n * 2 * pi - pi / 2, z, thick(z))
		local wash = Paint.fbm(p.X * 0.16 + p.Z * 0.1, p.Y * 0.16 + 3, 5, 3)
		local brush = Paint.fbm(p.Z * 0.25, (p.Y + p.X) * 1.3, 9, 2)
		local col = SIDE:Lerp(BACK, smooth((p.Y - 1 + wash * 5) / 10))
		if p.Y > 1 then
			for _, spot in spots do
				local d = (p - spot.at).Magnitude / spot.r
				if d < 1.25 then
					col = col:Lerp(TIP, 0.34 * (1 - smooth((d - 0.7) / 0.55)))
				end
			end
		end
		col = col:Lerp(BELLY, 1 - smooth((p.Y + 2.6 + wash * 3 - smooth(z / REAR) * 1.4) / 2.6))
		if z < 0 then
			for side = -1, 1, 2 do
				local cheek = Vector2.new((p.X - side * 8.7) / 2.6, (p.Y + 3.4) / 1.9).Magnitude
				col = col:Lerp(ROSE, 0.85 * (1 - smooth(cheek - 0.25)))
				local brow = Vector2.new((p.X - side * 5.8) / 1.7, (p.Y - 7.4 + math.abs(p.X) * 0.12) / 0.8).Magnitude
				col = col:Lerp(TIP, 0.55 * (1 - smooth((brow - 0.6) / 0.6)))
			end
		end
		local k = 1 + brush * 0.09 + wash * 0.05
		return col.R * k, col.G * k, col.B * k, 1
	end)
end
-- a fin: ribs that spread from one point, the skin a little hollow between them, a scalloped edge. Lies in XY
local function fan(b: any, at: CFrame, from: number, to: number, ribs: number, long: (number) -> number, fat: number)
	local across, along = ribs * 6, 9
	local function side(s: number): { { number } }
		local rows = {}
		for i = 0, along do
			local row = {}
			for j = 0, across do
				local t, r = j / across, i / along
				local rib = math.abs(cos(t * ribs * pi)) -- 1 on a rib
				local a = from + (to - from) * t
				local l = long(t) * r * (1 - 0.1 * (1 - rib ^ 0.6) * r ^ 4)
				local edge = if j == 0 or j == across or i == along then 0 else 1
				local h = edge * fat * (1 - r * 0.75) * (0.55 + 0.45 * rib)
				local col = SIDE:Lerp(FIN, smooth(r * 2.2)):Lerp(TIP, smooth((r - 0.55) / 0.45) * 0.85)
				local bend = sin(r * 2.4) * 0.35 * fat
				row[j + 1] = b:vert(
					at:PointToWorldSpace(v3(cos(a) * l, sin(a) * l, s * h + bend)),
					col:Lerp(BACK, (1 - rib) * 0.2 * (1 - r))
				)
			end
			rows[i + 1] = row
		end
		return rows
	end
	local up, down = side(1), side(-1)
	for i = 1, along do
		for j = 1, across do
			b:quad(up[i][j], up[i + 1][j], up[i + 1][j + 1], up[i][j + 1])
			b:quad(down[i][j], down[i][j + 1], down[i + 1][j + 1], down[i + 1][j])
		end
	end
end
local EYE = 3.2
local function eyeAt(side: number): CFrame
	local p, n = face(side * 6.3, 1.6)
	local dir = (n + v3(0, 0, -1.7)).Unit
	-- a little turned, so that the lids hang down at the outside: that looks kind, the other way round looks cross
	return CFrame.lookAt(p, p + dir) * cf(0, 0, 1.5) * ang(0, 0, side * -0.3)
end
local MOUTH = v3(0, -4.6, 0)
-- the lamp hangs on a stalk that grows out of its forehead
local ROOT, HANG = v3(0, 10.4, -8), v3(0, 7.2, -30)
local LAMP = 1.25

-- looks along -Z. A round, sleepy face; no teeth
local function carve(): { [string]: MeshPart }
	if made then
		return made
	end
	local list: { [string]: MeshPart } = {}
	local function keep(name: string, b: any, o: any?)
		local q = o or { smooth = 80 }
		q.name = name
		local p = b:build(q)
		if p then
			list[name] = p
		end
	end
	local picture = paint()
	soft = soft or Pictures.soft()
	-- darker underneath. Measured from the middle of the fish, so that both pieces have the same shade where they meet
	local function light(p: Vector3): Color3
		local k = 0.82 + 0.22 * smooth((p.Y + H) / (2 * H))
		return Color3.new(math.min(1, k), math.min(1, k), math.min(1, k))
	end
	do
		local b = Mesh.new()
		local zs: { number }, ks: { number } = {}, {}
		for i = 0, 40 do
			local z = if i <= 30 then -FRONT * cos(i / 30 * pi / 2) else (i - 30) / 10 * (JOINT + 1)
			zs[i + 1], ks[i + 1] = z, thick(z) * (1 - 0.05 * smooth((z - JOINT + 2.5) / 3.5))
		end
		-- turned in at the back, so that no edge shows when the tail swings
		local last = thick(JOINT + 1) * 0.95
		for i, k in { 0.97, 0.8, 0.4 } do
			table.insert(zs, JOINT + 1 + ({ 0.3, 0.1, -1 })[i])
			table.insert(ks, last * k)
		end
		skin(b, zs, ks)
		b:paint(light)
		keep("Body", b, { smooth = 180 })
	end
	do
		local b = Mesh.new()
		local zs: { number }, ks: { number } = {}, {}
		-- it starts just under the skin of the body and has the same slope there, so that no ring shows
		for i, k in { 0, 0.5, 0.85 } do
			table.insert(zs, JOINT - 4.6 + i * 0.3)
			table.insert(ks, thick(JOINT - 3.5) * k * 0.95)
		end
		for i = 0, 26 do
			local z = JOINT - 3.5 + i / 26 * (REAR - JOINT + 3.5)
			table.insert(zs, z)
			table.insert(ks, thick(z) * (0.95 + 0.05 * smooth((z - JOINT + 3.5) / 3.5)))
		end
		skin(b, zs, ks)
		b:paint(light)
		keep("Rear", b, { smooth = 180 })
	end
	for _, name in { "Body", "Rear" } do
		if list[name] and picture then
			(list[name] :: any).TextureContent = picture
		end
	end
	-- upright fins lie in YZ: x of the fan goes back, y goes up
	local upright = ang(0, -pi / 2, 0)
	do
		local b = Mesh.new()
		fan(b, cf(0, 1.8, 21) * upright, -1.12, 1.12, 8, function(t: number): number
			return 17 * (0.68 + 0.32 * math.abs(t * 2 - 1) ^ 1.4)
		end, 0.75)
		keep("Tail", b)
	end
	do
		local b = Mesh.new()
		fan(b, cf(0, 6, 0) * upright, 0.35, 1.75, 6, function(t: number): number
			return 10.5 + 3 * sin(t * pi * 0.85)
		end, 1.1)
		for side = -1, 1, 2 do
			local at = cf(side * 4.5, -9.4, -1) * ang(0, 0, side * 0.5) * upright
			fan(b, at, -1.25, -0.25, 4, function(t: number): number
				return 6.5 + sin(t * pi) * 0.8
			end, 0.6)
		end
		keep("Fins", b)
	end
	for side = -1, 1, 2 do
		local b = Mesh.new()
		-- lies flat: x of the fan goes out, y goes back
		local from, to = -0.15, 1.25
		if side < 0 then
			from, to = pi - to, pi - from
		end
		fan(b, ang(pi / 2, 0, 0), from, to, 6, function(t: number): number
			return 11.5 + sin((if side < 0 then 1 - t else t) * pi * 0.8) * 2
		end, 0.8)
		keep("Fin" .. side, b)
	end
	local eye = Mesh.new()
	eye:blob(Vector3.one * EYE * 2, 3, nil, INK)
	keep("Eye", eye, { smooth = 180, reflectance = 0.05 })
	local shine = Mesh.new()
	for _, q in { { -0.32, 0.06, 1.55 }, { 0.34, -0.42, 0.75 } } do
		shine:blob(v3(q[3], q[3], 0.34), 2, ang(q[2], -q[1], 0) * cf(0, 0, -EYE), c(255, 250, 240))
	end
	keep("Shine", shine, { smooth = 180, material = Enum.Material.Neon })
	-- the upper half of a ball a little larger than the eye. It turns over the eye, its edge is the line of the lashes
	local lid = Mesh.new()
	lid:blob(Vector3.one * (EYE + 0.24) * 2, 3, nil, SIDE)
	for i, p in lid.p do
		if p.Y < 0 then
			lid.p[i] = v3(p.X, 0, p.Z)
		end
	end
	local rim: { Vector3 } = {}
	for i = 0, 18 do
		local a = i / 18 * pi
		rim[i + 1] = v3(cos(a), 0, -sin(a)) * (EYE + 0.22)
	end
	lid:tube(rim, 0.2, 8, INK)
	keep("Lid", lid)
	local smile = Mesh.new()
	local line = {}
	for i = 0, 20 do
		local x = (i / 20 - 0.5) * 8.6
		line[i + 1] = face(x, MOUTH.Y - 0.6 + 1.8 * (x / 4.3) ^ 2)
	end
	smile:tube(line, function(t: number): number
		return 0.2 + 0.16 * sin(t * pi)
	end, 8, INK)
	for _, i in { 1, 21 } do
		smile:blob(Vector3.one * 0.62, 1, cf(line[i]), INK)
	end
	keep("Smile", smile)
	-- open: for the yawn and the gulp
	local mouth = Mesh.new()
	mouth:blob(v3(7, 6.4, 2.2), 3, nil, c(94, 48, 66))
	mouth:blob(v3(4.2, 2.4, 1.5), 2, cf(0, -1.15, -0.5), ROSE)
	keep("Mouth", mouth, { smooth = 180 })
	-- small lights along its side, one after the other smaller
	local dots = Mesh.new()
	for side = -1, 1, 2 do
		for i = 0, 5 do
			local z = -6 + i * 3.1
			local a = 0.12 + sin(i * 0.9) * 0.06
			local p = point(if side > 0 then a else pi - a, z, thick(z))
			dots:blob(v3(0.4, 1, 1) * (1.15 - i * 0.12), 1, cf(p), WARM:Lerp(TIP, 0.35))
		end
	end
	keep("Dots", dots, { smooth = 180, material = Enum.Material.Neon })
	local stalk = Mesh.new()
	local path = Mesh.curve(
		{ ROOT - v3(0, 1.5, -0.6), v3(0, 16.5, -11.5), v3(0, 18.4, -21), v3(0, 14.5, -28), HANG + v3(0, 2.6, 0) },
		7
	)
	stalk:tube(path, function(t: number): number
		return 1.15 * (1 - t) ^ 1.6 + 0.34
	end, 12, SIDE)
	stalk:paint(function(p: Vector3): Color3
		return BACK:Lerp(FIN, smooth((-p.Z - 9) / 14))
	end)
	-- a little hood of five leaves over the lamp
	for i = 0, 4 do
		stalk:blob(
			v3(1.7, 0.4, 2.7),
			2,
			cf(HANG + v3(0, 1.75, 0)) * ang(0, i / 5 * 2 * pi, 0) * ang(-0.75, 0, 0) * cf(0, 0, -1.05),
			FIN
		)
	end
	stalk:blob(Vector3.one * 1.1, 2, cf(HANG + v3(0, 2.1, 0)), FIN)
	keep("Stalk", stalk)
	made = list
	return list
end
function It.load()
	carve()
end

function It.new(kit: any, _: any, box: Instance): any
	local self: any = setmetatable({}, It)
	self.kit, self.box = kit, box
	self.t, self.mode, self.ink, self.shut = 0, "near", 0, 0.45
	self.at, self.yaw = v3(-46, 24, -250), 0
	self.parts = {}
	return self
end
function It.sign(self: any)
	self.kit.sound("danger_lantern", v3(-20, 6, -60))
	task.spawn(function()
		local list = carve()
		if self.gone then
			return
		end
		local function add(key: string, from: string, at: CFrame, color: Color3?)
			local t = list[from]
			if t then
				local p = t:Clone()
				p.CastShadow = false
				p.Color = color or p.Color
				p.Parent = self.box
				self.parts[key] = { part = p, at = at, offset = cf(t:GetAttribute("Offset") :: Vector3), size = p.Size }
			end
		end
		for _, name in { "Body", "Rear", "Tail", "Fins", "Dots", "Smile", "Stalk" } do
			add(name, name, CFrame.identity)
		end
		local p, n = face(MOUTH.X, MOUTH.Y)
		add("Mouth", "Mouth", CFrame.lookAt(p, p + n))
		for side = -1, 1, 2 do
			local eye = eyeAt(side)
			add("Eye" .. side, "Eye", eye)
			add("Shine" .. side, "Shine", eye)
			add("Lid" .. side, "Lid", eye)
			add("Fin" .. side, "Fin" .. side, cf(side * 10.4, -4.6, -3))
		end
		local lure = Instance.new("Part")
		lure.Name = "Lure"
		lure.Shape = Enum.PartType.Ball
		lure.Material = Enum.Material.Neon
		lure.Color = c(255, 150, 78)
		lure.Size = Vector3.one * 3.2
		lure.Anchored, lure.CanCollide, lure.CanQuery, lure.CanTouch, lure.CastShadow = true, false, false, false, false
		lure.Parent = self.box
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = LIGHT, 34, LAMP
		l.Parent = lure
		-- its own lamp shines in its face: that is what you see from the bus
		local glow = Instance.new("Part")
		glow.Name = "Glow"
		glow.Size, glow.Transparency = Vector3.one, 1
		glow.Anchored, glow.CanCollide, glow.CanQuery, glow.CanTouch, glow.CastShadow = true, false, false, false, false
		glow.Parent = self.box
		local g = Instance.new("PointLight")
		g.Color, g.Range, g.Brightness = LIGHT, 38, 1.15
		g.Parent = glow
		self.glow = glow
		local gui = Instance.new("BillboardGui")
		gui.Size, gui.LightInfluence, gui.Brightness = UDim2.fromScale(13, 13), 0, 1
		gui.MaxDistance = 600
		local halo = Instance.new("ImageLabel")
		halo.BackgroundTransparency, halo.Size = 1, UDim2.fromScale(1, 1)
		halo.ImageColor3, halo.ImageTransparency = WARM, 0.45
		if soft then
			(halo :: any).ImageContent = soft
		end
		halo.Parent = gui
		gui.Parent = lure
		self.lure, self.light = lure, l
	end)
end
function It.here(self: any)
	self.mode, self.t = "here", 0
	self.kit.sound("danger_lantern_near", v3(-14, 6, -10))
end
function It.right(self: any)
	self.mode, self.t = "right", 0
	self.kit.sound("danger_lantern_by", v3(-14, 6, 0))
end
function It.wrong(self: any)
	self.mode, self.t = "wrong", 0
	self.kit.sound("danger_lantern_gulp", v3(-9, 6, -4))
end
function It.step(self: any, dt: number): boolean
	self.t += dt
	local t, now = self.t, os.clock()
	local mode = self.mode
	-- where it wants to be, how black the water is, how far its eyes are shut
	local to, dark, shut, turn = v3(-46, 20, -190), 0.8, 0.45, 0.12
	if mode == "here" then
		-- it stops beside the bus and looks in at the windows, its lamp almost at the glass
		to, dark, shut = v3(-46, 6.5 + sin(now * 0.7), -5 + sin(now * 0.4) * 9), 1, 0.25
		turn = -1.4
	elseif mode == "right" then
		-- nothing here. It yawns and goes
		to = if t < 1.6 then v3(-46, 7, -4) else v3(-52, 26, 150)
		dark, shut = 1 - smooth((t - 2) / 3), if t < 2.4 then 0.45 + 0.55 * smooth(t / 0.9) else 0.5
		turn = if t < 1.6 then -1.4 else -2.9
	elseif mode == "wrong" then
		to = if t < 1.5 then v3(-37, 7, -4) else v3(-60, 28, 150)
		dark, shut = 1 - smooth((t - 2) / 3), if t < 1.2 then 0 else 0.9
		turn = if t < 1.5 then -1.5 else -2.9
	end
	local quick = if mode == "near" then 0.42 elseif mode == "here" then 0.85 elseif t < 1.6 then 1.6 else 0.55
	self.at = self.at:Lerp(to, 1 - math.exp(-dt * quick))
	self.yaw += (turn - self.yaw) * (1 - math.exp(-dt * 1.3))
	self.ink += (dark - self.ink) * (1 - math.exp(-dt * 1.1))
	self.shut += (shut - self.shut) * (1 - math.exp(-dt * 5))
	Look.under(Look.wet, self.ink)
	local wag = sin(now * 1.5)
	-- it swims along our left side with its face to the front, a little turned to the windows
	local base = cf(self.at) * ang(sin(now * 0.6) * 0.04, self.yaw, wag * 0.02)
	-- a yawn before it leaves, a round mouth when it has swallowed the lamp
	local open = 0
	if mode == "right" then
		open = smooth(t / 0.7) * (1 - smooth((t - 1.7) / 0.8))
	elseif mode == "wrong" then
		open = 0.42 * smooth(t / 0.4) * (1 - smooth((t - 1.4) / 0.5))
	end
	-- the tail swings, and its fin follows a little later
	local swing = cf(0, 0, JOINT) * ang(0, wag * 0.17, 0) * cf(0, 0, -JOINT)
	local after = swing * cf(0, 1.8, 21) * ang(0, sin(now * 1.5 - 0.8) * 0.34, 0) * cf(0, -1.8, -21)
	local nod = cf(ROOT) * ang(sin(now * 1.1) * 0.05, sin(now * 0.8) * 0.09, 0) * cf(-ROOT)
	for key, p in self.parts do
		local at = p.at
		if key == "Rear" then
			at = swing
		elseif key == "Tail" then
			at = after
		elseif key == "Stalk" then
			at = nod
		elseif key == "Fin1" or key == "Fin-1" then
			at *= ang(0, 0, (if key == "Fin1" then 1 else -1) * (sin(now * 1.5 + 1) * 0.22 - 0.42))
		elseif string.sub(key, 1, 3) == "Lid" then
			at *= ang(math.max(-0.85, 1.14 - 2.4 * self.shut), 0, 0)
		elseif key == "Mouth" then
			p.part.Size = p.size * math.max(0.02, open)
			p.part.Transparency = if open > 0.03 then 0 else 1
			p.part.CFrame = base * at
			continue
		elseif key == "Smile" then
			p.part.Transparency = if open > 0.12 then 1 else 0
		end
		p.part.CFrame = base * at * p.offset
	end
	if self.lure then
		self.lure.CFrame = base * nod * cf(HANG)
		self.light.Brightness = LAMP + sin(now * 2.3) * 0.15
		self.glow.CFrame = base * cf(0, 5, -36)
	end
	return (mode == "right" or mode == "wrong") and t > 7
end
function It.destroy(self: any)
	self.gone = true
	-- whatever happens, the water does not stay black
	local from = self.ink
	self.ink = 0
	Fx.run(function(dt)
		from = math.max(0, from - dt * 0.8)
		Look.under(Look.wet, from)
		return from <= 0
	end)
end

return It
