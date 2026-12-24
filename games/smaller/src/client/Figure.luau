--!strict
-- A small person in a knitted jumper with a cap and a long scarf, at any size. You, your friends, and the townspeople
-- (looks 5 and up), who wear acorn cups, bottle tops, thimbles and buttons on their heads.
--   Figure.load()                         build the pieces once (yields)
--   local f = Figure.new(parent, 1)       which clothes
--   f:pose(feet: CFrame, h, dt, s)        s = { speed = body heights a second, air, climb, hold, tool, wave }
--   f:clear(0..1)   f:destroy()
local Look = require(script.Parent.Look)
local Make = require(script.Parent.Kit.Make)

local Figure = {}
Figure.__index = Figure
type Pen = Make.Pen
local rgb, v2, v3, cf, ang = Color3.fromRGB, Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local dim = Make.dim

export type State = {
	speed: number,
	air: boolean?,
	climb: boolean?,
	hold: boolean?,
	tool: boolean?,
	wave: boolean?,
}
type Wear = { jumper: Color3, trousers: Color3, hair: Color3, skin: Color3, scarf: Color3, cap: Color3, hat: string }
local LIGHT, TAN, BROWN = rgb(250, 208, 176), rgb(226, 170, 128), rgb(150, 98, 68)
local WEAR: { Wear } = {
	{
		jumper = rgb(206, 48, 44),
		trousers = rgb(56, 74, 116),
		hair = rgb(112, 62, 36),
		skin = LIGHT,
		scarf = rgb(248, 196, 84),
		cap = rgb(62, 118, 172),
		hat = "cap",
	},
	{
		jumper = rgb(48, 142, 132),
		trousers = rgb(112, 72, 90),
		hair = rgb(222, 164, 82),
		skin = TAN,
		scarf = rgb(236, 108, 88),
		cap = rgb(226, 120, 88),
		hat = "cap",
	},
	{
		jumper = rgb(232, 160, 50),
		trousers = rgb(60, 92, 84),
		hair = rgb(44, 34, 36),
		skin = BROWN,
		scarf = rgb(98, 164, 220),
		cap = rgb(52, 112, 96),
		hat = "cap",
	},
	{
		jumper = rgb(124, 92, 178),
		trousers = rgb(78, 74, 96),
		hair = rgb(176, 82, 44),
		skin = LIGHT,
		scarf = rgb(186, 220, 120),
		cap = rgb(222, 82, 98),
		hat = "cap",
	},
	{
		jumper = rgb(92, 128, 84),
		trousers = rgb(104, 72, 56),
		hair = rgb(214, 210, 204),
		skin = LIGHT,
		scarf = rgb(200, 62, 52),
		cap = rgb(150, 100, 58),
		hat = "acorn",
	},
	{
		jumper = rgb(222, 128, 112),
		trousers = rgb(70, 78, 112),
		hair = rgb(92, 50, 34),
		skin = TAN,
		scarf = rgb(246, 230, 200),
		cap = rgb(200, 206, 214),
		hat = "thimble",
	},
	{
		jumper = rgb(60, 104, 150),
		trousers = rgb(126, 88, 60),
		hair = rgb(40, 32, 36),
		skin = BROWN,
		scarf = rgb(240, 180, 74),
		cap = rgb(190, 52, 46),
		hat = "bottle",
	},
	{
		jumper = rgb(238, 210, 150),
		trousers = rgb(96, 60, 74),
		hair = rgb(196, 106, 52),
		skin = LIGHT,
		scarf = rgb(56, 116, 122),
		cap = rgb(60, 120, 100),
		hat = "button",
	},
}

-- every piece is drawn for a body 10 high; the origin is where the piece turns
local W = rgb(255, 255, 255)
local draw: { [string]: (Pen) -> () } = {
	head = function(p: Pen): ()
		p("paint#skin"):blob(v3(3.3, 3.1, 3), 3, cf(0, 1.3, 0), W)
		p("paint#skin"):blob(v3(0.5, 0.42, 0.44), 1, cf(0, 1.12, -1.5), rgb(255, 224, 216))
		for _, s in { -1, 1 } do
			p("ink"):blob(v3(0.4, 0.54, 0.2), 2, cf(s * 0.62, 1.44, -1.36) * ang(0, -s * 0.36, 0), rgb(34, 26, 34))
			p("glow"):blob(v3(0.12, 0.12, 0.06), 0, cf(s * 0.62 - 0.08, 1.58, -1.47), rgb(235, 235, 235))
			p("paint#skin"):blob(
				v3(0.7, 0.44, 0.12),
				1,
				cf(s * 0.98, 0.98, -1.18) * ang(0, -s * 0.66, 0),
				rgb(255, 176, 166)
			)
			p("paint#skin"):blob(v3(0.36, 0.66, 0.6), 1, cf(s * 1.62, 1.2, 0.1), W)
		end
		p("ink"):tube(
			Make.Mesh.curve({ v3(-0.34, 0.74, -1.36), v3(0, 0.62, -1.44), v3(0.34, 0.74, -1.36) }, 3),
			0.05,
			5,
			rgb(120, 50, 50)
		)
		-- hair: locks that stick out under the hat
		local function lock(a: Vector3, b: Vector3, r: number)
			p("fur#hair"):tube(
				Make.Mesh.curve({ a, a:Lerp(b, 0.5) + (a:Lerp(b, 0.5) - v3(0, 1.2, 0)).Unit * 0.22, b }, 4),
				function(t: number)
					return r * (1 - t * 0.75)
				end,
				6,
				dim(W, 0.8 + (r * 10 % 1) * 0.2)
			)
		end
		p("fur#hair"):blob(v3(3.5, 2.7, 3.3), 2, cf(0, 1.8, 0.24), W, function(d: Vector3): number
			return if d.Z < -0.35 and d.Y < 0.35 then 0.72 else 1
		end)
		for i = 0, 12 do
			local a = -0.5 + i / 12 * (pi + 1)
			local x, z = cos(a) * 1.66, sin(a) * 1.55 + 0.1
			lock(v3(x, 1.7, z), v3(x * 1.14, 0.42 + (i % 3) * 0.24, z * 1.16), 0.42 + (i % 2) * 0.08)
		end
		for i = -2, 2 do
			lock(v3(i * 0.5, 2.6, -1.1), v3(i * 0.62 + 0.2, 1.96 - (i % 2) * 0.12, -1.56), 0.36)
		end
	end,
	acorn = function(p: Pen): ()
		p("wood#cap"):blob(v3(3.9, 2.4, 3.8), 2, cf(0, 2.6, 0.1), W, function(d: Vector3): number
			return if d.Y < -0.1 then 0.9 else 1
		end)
		for row = 0, 3 do
			local r, y = 1.98 * math.sqrt(1 - (row / 4.2) ^ 2), 2.5 + row * 0.32
			for i = 0, 11 - row * 2 do
				local a = (i + row % 2 * 0.5) / (12 - row * 2) * 2 * pi
				p("wood#cap"):blob(
					v3(0.95, 0.6, 0.4),
					0,
					cf(cos(a) * r, y, sin(a) * r + 0.1) * ang(0, -a - pi / 2, 0) * ang(-row * 0.34, 0, 0),
					dim(W, 0.86 + (i % 3) * 0.12)
				)
			end
		end
		p("wood#cap"):tube({ v3(0, 3.6, 0.1), v3(0.1, 4.3, 0.1), v3(0.5, 4.7, 0.1) }, 0.2, 6, dim(W, 0.6))
	end,
	thimble = function(p: Pen): ()
		p("silver"):lathe(
			{ v2(1.95, 2), v2(2.05, 2.1), v2(2, 2.36), v2(1.8, 2.44), v2(1.6, 4.1), v2(1.2, 4.6), v2(0.0005, 4.75) },
			22,
			cf(0, 0, 0.1),
			W
		)
		for row = 0, 2 do
			for i = 0, 11 do
				local a = (i + row % 2 * 0.5) / 12 * 2 * pi
				local r = 1.74 - row * 0.07
				p("silver"):blob(
					v3(0.24, 0.24, 0.14),
					0,
					cf(cos(a) * r, 2.9 + row * 0.44, sin(a) * r + 0.1) * ang(0, -a - pi / 2, 0),
					W
				)
			end
		end
	end,
	bottle = function(p: Pen): ()
		local ring = {}
		for i = 0, 41 do
			local a = i / 42 * 2 * pi
			table.insert(
				ring,
				v2(cos(a) * (if i % 2 == 0 then 2.1 else 1.86), sin(a) * (if i % 2 == 0 then 2.1 else 1.86))
			)
		end
		p("ink#cap"):extrude(ring, 0.8, 0.2, cf(0, 2.75, 0.1) * ang(pi / 2, 0, 0) * ang(0.1, 0, 0), W)
		p("ink#cap"):blob(v3(3.5, 0.8, 3.5), 2, cf(0, 3.06, 0.1), W)
		p("paint"):blob(v3(1.6, 0.3, 1.6), 1, cf(0, 3.42, 0.1), rgb(246, 232, 200))
	end,
	button = function(p: Pen): ()
		p("paint#cap"):lathe(
			{ v2(2.3, 2.2), v2(2.36, 2.4), v2(2.2, 2.64), v2(1.8, 2.66), v2(1.6, 2.5), v2(0, 2.5) },
			24,
			cf(0, 0, 0.1),
			W
		)
		p("cloth#cap"):lathe({ v2(1.2, 2.5), v2(1.3, 3.4), v2(0.9, 3.9), v2(0, 4) }, 16, cf(0, 0, 0.1), dim(W, 0.8))
		p("cloth#cap"):lathe({ v2(1.26, 2.6), v2(1.36, 2.7), v2(1.36, 3), v2(1.28, 3.1) }, 16, cf(0, 0, 0.1), W)
	end,
	cap = function(p: Pen): ()
		p("knit#cap"):lathe(
			{ v2(1.86, 1.9), v2(2, 2.05), v2(2, 2.6), v2(1.86, 2.72) },
			22,
			cf(0, 0, 0.14) * ang(0.12, 0, 0),
			W
		)
		p("knit#cap"):blob(v3(3.66, 3, 3.6), 3, cf(0, 2.6, 0.16) * ang(0.12, 0, 0), W, function(d: Vector3): number
			return if d.Y < 0 then 0.9 else 1 + d.Y * 0.06
		end)
		p("fur#scarf"):blob(v3(1.3, 1.3, 1.3), 2, cf(0, 4.3, 0.42), W, Make.Mesh.rough(0.12, 5, 3))
	end,
	body = function(p: Pen): ()
		p("knit#jumper"):lathe({
			v2(1.1, -2),
			v2(1.5, -1.95),
			v2(1.56, -1.6),
			v2(1.46, -1.5),
			v2(1.6, -0.6),
			v2(1.46, 0.6),
			v2(1.18, 1.4),
			v2(0.8, 1.86),
			v2(0, 1.9),
		}, 22, cf(0, 0, 0), W)
		-- a pattern across the chest: little diamonds
		for i = 0, 10 do
			local a = i / 11 * 2 * pi + 0.1
			p("cloth"):blob(
				v3(0.5, 0.64, 0.14),
				0,
				cf(cos(a) * 1.44, 0.62, sin(a) * 1.44) * ang(0, -a - pi / 2, 0) * ang(-0.16, 0, 0),
				rgb(250, 236, 208)
			)
		end
		p("linen#trousers"):blob(v3(2.8, 1.5, 2.5), 2, cf(0, -1.9, 0), W)
	end,
	bag = function(p: Pen): () -- a satchel on the back: you see yourself from behind
		p("paint"):box(v3(1.9, 1.7, 0.7), 0.22, cf(0, -0.1, 1.62), rgb(150, 92, 54))
		p("paint"):box(v3(2, 0.95, 0.8), 0.2, cf(0, 0.36, 1.66), rgb(170, 106, 62))
		p("brass"):box(v3(0.36, 0.44, 0.12), 0.05, cf(0, -0.14, 2.06), W)
		for _, s in { -1, 1 } do
			p("paint"):tube(
				Make.Mesh.curve({
					v3(s * 0.8, 0.8, 1.5),
					v3(s * 0.96, 1.72, 0.3),
					v3(s * 1, 0.8, -1.36),
					v3(s * 1.2, -0.7, -0.9),
					v3(s * 0.96, -0.8, 1.3),
				}, 5),
				0.14,
				6,
				rgb(126, 74, 44)
			)
		end
		p("cloth#scarf"):tube({ v3(-1.1, 0.96, 1.7), v3(1.1, 0.96, 1.7) }, 0.36, 9, W)
	end,
	scarf = function(p: Pen): ()
		p("knit#scarf"):tube(
			Make.Mesh.curve({
				v3(-1, 0.06, 0.4),
				v3(-0.9, -0.04, -0.8),
				v3(0.2, -0.12, -1.16),
				v3(1.06, 0, -0.5),
				v3(0.8, 0.12, 0.8),
				v3(-0.4, 0.14, 1.06),
				v3(-1.04, 0.08, 0.3),
			}, 5),
			0.42,
			9,
			W
		)
	end,
	tail1 = function(p: Pen): ()
		p("knit#scarf"):box(v3(0.84, 1.5, 0.3), 0.12, cf(0, -0.7, 0), W)
	end,
	tail2 = function(p: Pen): ()
		p("knit#scarf"):box(v3(0.88, 1.3, 0.28), 0.12, cf(0, -0.6, 0), W)
		for i = -2, 2 do
			p("cloth#scarf"):tube({ v3(i * 0.18, -1.2, 0), v3(i * 0.2, -1.66, 0) }, 0.07, 4, W)
		end
	end,
	arm = function(p: Pen): ()
		p("knit#jumper"):tube({ v3(0, 0.1, 0), v3(0, -0.8, 0), v3(0, -1.5, 0) }, function(t: number)
			return 0.56 - t * 0.1
		end, 10, W)
		p("knit#jumper"):blob(v3(1.14, 1.1, 1.14), 2, cf(0, 0, 0), W)
	end,
	hand = function(p: Pen): ()
		p("knit#jumper"):tube({ v3(0, 0.1, 0), v3(0, -0.72, -0.1), v3(0, -1.1, -0.16) }, function(t: number)
			return 0.48 - t * 0.02
		end, 10, W)
		p("knit#jumper"):lathe(
			{ v2(0.44, 0), v2(0.56, 0.06), v2(0.56, 0.32), v2(0.44, 0.4) },
			12,
			cf(0, -1.36, -0.18),
			W
		)
		p("paint#skin"):blob(v3(0.86, 0.94, 0.8), 2, cf(0, -1.66, -0.22), W)
		p("paint#skin"):blob(v3(0.34, 0.5, 0.34), 1, cf(0, -1.56, -0.62) * ang(0.6, 0, 0), W)
	end,
	leg = function(p: Pen): ()
		p("linen#trousers"):tube({ v3(0, 0.1, 0), v3(0, -0.9, 0), v3(0, -1.46, 0) }, function(t: number)
			return 0.68 - t * 0.12
		end, 10, W)
	end,
	foot = function(p: Pen): ()
		p("linen#trousers"):tube({ v3(0, 0.12, 0), v3(0, -0.7, 0) }, 0.56, 10, W)
		p("linen#trousers"):lathe(
			{ v2(0.5, 0), v2(0.66, 0.05), v2(0.66, 0.34), v2(0.5, 0.4) },
			12,
			cf(0, -0.96, 0),
			dim(W, 1.25)
		)
		-- boots
		local boot = rgb(122, 68, 40)
		p("ink"):tube({ v3(0, -0.8, 0.02), v3(0, -1.3, 0) }, 0.54, 10, boot)
		p("ink"):blob(v3(1.16, 1, 1.8), 2, cf(0, -1.4, -0.3), boot, function(d: Vector3): number
			return if d.Y < -0.5 then 0.84 else 1
		end)
		p("paint"):box(v3(1.14, 0.22, 1.8), 0.1, cf(0, -1.74, -0.3), rgb(240, 214, 170))
		p("cloth"):lathe(
			{ v2(0.5, 0), v2(0.68, 0.06), v2(0.68, 0.22), v2(0.5, 0.28) },
			12,
			cf(0, -0.96, 0),
			rgb(246, 230, 200)
		)
	end,
}
-- piece, what it is, which side
local PIECES: { { any } } = {
	{ "head", "head", 0 },
	{ "hat", "hat", 0 },
	{ "body", "body", 0 },
	{ "bag", "bag", 0 },
	{ "scarf", "scarf", 0 },
	{ "tail1", "tail1", 0 },
	{ "tail2", "tail2", 0 },
	{ "armL", "arm", -1 },
	{ "armR", "arm", 1 },
	{ "handL", "hand", -1 },
	{ "handR", "hand", 1 },
	{ "legL", "leg", -1 },
	{ "legR", "leg", 1 },
	{ "footL", "foot", -1 },
	{ "footR", "foot", 1 },
}

type Bit = { part: BasePart, size: Vector3, off: Vector3, bone: string }
export type Figure = typeof(setmetatable(
	{} :: {
		model: Model,
		bits: { Bit },
		parts: { BasePart },
		frames: { CFrame },
		size: number,
		phase: number,
		go: number,
		air: number,
		hold: number,
		tool: number,
		climb: number,
		clearNow: number,
		swing: number, -- of the scarf
		swingV: number,
		drop: number,
		lastY: number,
		turn: number, -- how fast you turn, for the scarf and the lean
		lastYaw: number,
		blink: number,
		seed: number,
		glim: PointLight?, -- behind the shoulders, so that you see yourself in every dark corner
	},
	Figure
))

local function template(piece: string): Model
	return Make.get("figure_" .. piece, draw[piece])
end
function Figure.load()
	local jobs = {}
	for piece in draw do
		table.insert(jobs, function()
			template(piece)
		end)
	end
	Make.all(jobs)
end

function Figure.new(parent: Instance, look: number): Figure
	local model = Look.model(parent, "Figure")
	local n = if look <= 4 then look else (look - 5) % 4 + 5
	local wear = WEAR[n] :: any
	local bits: { Bit }, parts: { BasePart }, frames: { CFrame } = {}, {}, {}
	for _, piece in PIECES do
		if piece[2] ~= "bag" or n <= 4 then
			for _, src in template(if piece[2] == "hat" then wear.hat else piece[2]):GetChildren() do
				local q = src:Clone() :: BasePart
				-- the name says which colour of the clothes it takes: knit#jumper
				local role = string.match(src.Name, "#(%a+)")
				if role then
					local skin = q:FindFirstChildOfClass("SurfaceAppearance")
					if skin then
						skin.Color = wear[role]
					else
						q.Color = wear[role]
					end
				end
				q.Parent = model
				table.insert(parts, q)
				table.insert(frames, CFrame.identity)
				table.insert(bits, {
					part = q,
					size = q.Size / 10,
					off = (src:GetAttribute("Offset") :: Vector3) / 10,
					bone = piece[1],
				})
			end
		end
	end
	local glim: PointLight? = nil
	if n <= 4 then
		for _, b in bits do
			if b.bone == "body" and not glim then
				local at = Instance.new("Attachment")
				at.Parent = b.part
				local l = Instance.new("PointLight")
				l.Color, l.Brightness, l.Shadows = rgb(255, 218, 178), 0.55, false
				l.Parent = at
				glim = l
			end
		end
	end
	return setmetatable({
		model = model,
		glim = glim,
		bits = bits,
		parts = parts,
		frames = frames,
		size = 0,
		phase = look * 1.3,
		go = 0,
		air = 0,
		hold = 0,
		tool = 0,
		climb = 0,
		clearNow = 0,
		swing = 0,
		swingV = 0,
		drop = 0,
		lastY = 0,
		turn = 0,
		lastYaw = 0,
		blink = 0,
		seed = look,
	}, Figure)
end

local function near(a: number, b: number, k: number): number
	return a + (b - a) * k
end

local HIP, CHEST, NECK, SHOULDER = 0.345, 0.53, 0.7, 0.665
function Figure.pose(self: Figure, feet: CFrame, h: number, dt: number, s: State)
	if math.abs(h / math.max(self.size, 0.001) - 1) > 0.004 then
		self.size = h
		for _, b in self.bits do
			b.part.Size = b.size * h
		end
		if self.glim then
			self.glim.Range = h * 1.8 + 2
			(self.glim.Parent :: Attachment).Position = v3(0.2, 0.4, 0.95) * h
		end
	end
	local k = 1 - math.exp(-14 * dt)
	local speed = s.speed
	self.go = near(self.go, math.min(1, speed / 1.4), k)
	self.air = near(self.air, if s.air then 1 else 0, k)
	self.hold = near(self.hold, if s.hold then 1 else 0, k)
	self.tool = near(self.tool, if s.tool then 1 else 0, k)
	self.climb = near(self.climb, if s.climb then 1 else 0, k)
	self.phase += dt * math.clamp(speed, 0, 7) * 3.1 + (if s.climb then dt * 9 else 0)
	local now = os.clock() + self.seed * 1.7
	local go, air, hold, up = self.go, self.air, self.hold, self.climb
	local run = math.clamp((speed - 2) / 3, 0, 1) -- walking or running
	local w = go * (1 - air)
	local swing = sin(self.phase) * w
	local lift = math.abs(cos(self.phase))
	local bob = (lift * (0.02 + 0.026 * run)) * w
	local yaw = math.atan2(-feet.LookVector.X, -feet.LookVector.Z)
	local dyaw = ((yaw - self.lastYaw + pi) % (2 * pi) - pi) / math.max(dt, 1e-3)
	self.lastYaw = yaw
	self.turn = near(self.turn, math.clamp(dyaw * 0.05, -0.3, 0.3), 1 - math.exp(-8 * dt))
	-- the body leans into the run and the turn; with something heavy in the hands it leans back
	local lean = (-0.1 - 0.12 * run) * go * (1 - up) + 0.13 * hold * (1 - up) + 0.1 * air
	local breath = sin(now * 1.9) * 0.006
	local sway = sin(self.phase) * 0.05 * w
	local squash = bob
	local root = cf(0, squash, 0)
	local hips = root * cf(0, HIP, 0) * ang(0, swing * 0.16, sway * 0.6)
	local chest = hips
		* ang(lean, -swing * 0.3 * (1 - hold), -sway + self.turn * go * 0.6)
		* cf(0, CHEST - HIP + breath * 0.5, 0)
	local neck = chest * cf(0, NECK - CHEST, 0)
	-- the head stays level, looks around when you stand still
	local idle = (1 - go) * (1 - up)
	local nod = -lean * 0.8 + 0.18 * hold * go + sin(self.phase * 2) * 0.03 * w + 0.35 * up
	local look = sin(now * 0.43) * sin(now * 0.31 + 1) * 0.6 * idle
	local head = neck * ang(nod + math.max(0, sin(now * 0.21)) * 0.16 * idle, look + self.turn * 0.8, sway * 0.5)
	-- legs
	local legL, legR = swing * (0.62 + 0.34 * run) + air * 0.6, -swing * (0.62 + 0.34 * run) - air * 0.3
	local bendL = math.max(0, -cos(self.phase)) * w * (0.7 + 0.7 * run) + air * 0.9 + up * 0.5
	local bendR = math.max(0, cos(self.phase)) * w * (0.7 + 0.7 * run) + air * 0.5 + up * 0.5
	legL = near(legL, 0.7 + sin(self.phase) * 0.4, up)
	legR = near(legR, 0.7 - sin(self.phase) * 0.4, up)
	-- arms: swing, reach up, carry
	local aL: number, aR: number = -swing * 0.8 + air * 1.5, swing * 0.8 + air * 1.5
	local oL: number, oR: number = 0.16 + air * 0.7 + 0.03 * sin(now * 1.9), 0.16 + air * 0.7 + 0.03 * sin(now * 1.9)
	local eL: number, eR: number = 0.25 + 0.75 * run * go, 0.25 + 0.75 * run * go
	local strain = sin(self.phase * 2) * 0.05 * go
	aL, oL, eL = near(aL, 0.72 + strain, hold), near(oL, 0.02, hold), near(eL, 0.86, hold)
	local both = hold * (1 - self.tool)
	aR, oR, eR = near(aR, 0.72 - strain, both), near(oR, 0.02, both), near(eR, 0.86, both)
	aR, oR, eR = near(aR, 0.5, self.tool), near(oR, 0.24, self.tool), near(eR, 1.1, self.tool)
	aL, aR = near(aL, 2.6 + sin(self.phase) * 0.5, up), near(aR, 2.6 - sin(self.phase) * 0.5, up)
	eL, eR = near(eL, 0.3, up), near(eR, 0.3, up)
	if s.wave then
		aR, oR, eR = 2.5, 0.5, 0.5 + sin(now * 10) * 0.45
	end
	local function arm(side: number, a: number, o: number, e: number): (CFrame, CFrame)
		local sh = chest * cf(side * 0.135, SHOULDER - CHEST, 0) * ang(0, 0, side * o) * ang(a, 0, 0)
		return sh, sh * cf(0, -0.145, 0) * ang(e, 0, 0)
	end
	local function leg(side: number, a: number, e: number): (CFrame, CFrame)
		local hip = hips * cf(side * 0.07, 0, 0) * ang(a, 0, 0)
		return hip, hip * cf(0, -0.145, 0) * ang(-e, 0, 0)
	end
	-- the ends of the scarf are a pendulum: wind, speed and falling lift them
	local vy = (feet.Y - self.lastY) / math.max(dt, 1e-3) / h
	self.lastY = feet.Y
	local want = 0.12 + math.min(1.25, speed * 0.24) + math.clamp(-vy * 0.35, -0.3, 1.4) + sin(now * 9) * 0.1 * go
	self.swingV += ((want - self.swing) * 70 - self.swingV * 9) * math.min(dt, 0.04)
	self.swing = math.clamp(self.swing + self.swingV * math.min(dt, 0.04), -0.2, 2.3)
	local t1 = neck * cf(-0.05, 0, 0.1) * ang(-self.swing * 0.8, self.turn * 2, 0.08 + sin(now * 5) * 0.06 * go)
	local t2 = t1
		* cf(0, -0.135, 0)
		* ang(-self.swing * 0.45 + sin(now * 8 + 1) * 0.16 * go, 0, sin(now * 6) * 0.1 * go)
	local bones: { [string]: CFrame } =
		{ head = head, hat = head, body = chest, bag = chest, scarf = neck, tail1 = t1, tail2 = t2 }
	bones.armL, bones.handL = arm(-1, aL :: number, oL :: number, eL :: number)
	bones.armR, bones.handR = arm(1, aR :: number, oR :: number, eR :: number)
	bones.legL, bones.footL = leg(-1, legL, bendL)
	bones.legR, bones.footR = leg(1, legR, bendR)
	for i, b in self.bits do
		local c = bones[b.bone] * cf(b.off)
		self.frames[i] = feet * cf(c.Position * h) * c.Rotation
	end
	workspace:BulkMoveTo(self.parts, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- where the thing in the hands stands
-- u = 1: on the back, because both hands climb
function Figure.hands(feet: CFrame, h: number, u: number?): CFrame
	local k = u or 0
	return feet * cf(0, h * (0.42 - 0.04 * k), h * (-0.34 + 0.62 * k))
end
function Figure.tool(feet: CFrame, h: number): CFrame
	return feet * cf(h * 0.24, h * 0.5, -h * 0.2) * ang(0.9, 0, 0)
end

function Figure.clear(self: Figure, x: number)
	if math.abs(x - self.clearNow) > 0.02 or (x == 0 and self.clearNow ~= 0) then
		self.clearNow = x
		for _, p in self.parts do
			p.LocalTransparencyModifier = x
		end
	end
end
function Figure.destroy(self: Figure)
	self.model:Destroy()
end

return Figure
