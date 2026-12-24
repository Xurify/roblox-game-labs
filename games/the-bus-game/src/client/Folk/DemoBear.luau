--!strict
--[[ DemoBear: only for the pictures of Folk/Demo. A bear in a raincoat, curled up into a ball, and getting up again. The real one
belongs to CREW. ]]
local folder = script.Parent
local Mesh = require(folder.Kit.Mesh)
local Shape = require(folder.Shape)
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, exp, clamp, max = math.sin, math.cos, math.pi, math.abs, math.exp, math.clamp, math.max
local hex = Shape.hex
local YELLOW, DEEP, BROWN, PALE, RED = hex("EFB02C"), hex("B9781C"), hex("8A5F42"), hex("E9CDA4"), hex("C9443A")

local E: Shape.Eyes = { x = 0.5, y = 1.12, z = -0.92, size = v3(0.46, 0.5, 0.28), turn = 0.3, iris = 0.9, tip = 0 }

type Part = { part: BasePart, off: Vector3, size: Vector3 }
local DemoBear = {}

local function piece(b: Mesh.Builder, name: string, parent: Instance, shine: boolean?): Part
	local p = assert(if shine then Shape.shine(b, name, 0.04) else Shape.felt(b, name), "no mesh")
	p.CastShadow = true
	p.Parent = parent
	return { part = p, off = (p:GetAttribute("Offset") :: Vector3?) or Vector3.zero, size = p.Size }
end

function DemoBear.new(parent: Instance, floor: CFrame): any
	-- the ball: hood shut, a small hole with a drawstring, tips of the boots
	local b = Mesh.new()
	Shape.sculpt(b, v3(3.2, 2.9, 3.1), 4, cf(0, 1.42, 0), {
		Shape.bump(0, -1, 0, -0.12, 0.2),
		Shape.bump(0.5, 0.86, 0.05, 0.09, 0.03),
		Shape.bump(-0.5, 0.86, 0.05, 0.09, 0.03),
	}, function(d)
		local around = math.atan2(d.X, -d.Z)
		local seam = abs(((around / pi * 3 + 0.5) % 1) - 0.5) < 0.03
		local to = (d - v3(0, 0.1, -1).Unit).Magnitude
		local folds = 0.5 + 0.5 * cos(math.atan2(d.X, d.Y - 0.1) * 13)
		local c = if seam and to > 0.5 then YELLOW:Lerp(DEEP, 0.7) else YELLOW
		return c:Lerp(DEEP, clamp(0.75 - to, 0, 0.6) * folds)
	end)
	b:blob(v3(0.62, 0.58, 0.3), 3, cf(0, 1.57, -1.47), hex("2A1C22"))
	local ring = {}
	for i = 0, 22 do
		local a = i / 22 * 2 * pi
		ring[i + 1] = v3(cos(a) * 0.33, 1.57 + sin(a) * 0.31, -1.55 + 0.03 * cos(a * 6))
	end
	b:tube(ring, 0.075, 7, DEEP)
	for s = -1, 1, 2 do
		b:tube({ v3(s * 0.05, 1.26, -1.62), v3(s * 0.16, 1.0, -1.68), v3(s * 0.2, 0.8, -1.62) }, 0.03, 5, PALE)
		b:blob(Vector3.one * 0.15, 2, cf(s * 0.2, 0.75, -1.62), RED)
		b:blob(v3(0.13, 0.16, 0.06), 2, cf(s * 0.12, 1.58, -1.64), hex("FFF6E2"))
		b:blob(v3(0.78, 0.5, 0.95), 3, cf(s * 0.62, 0.22, -1.2), RED)
	end
	local ball = piece(b, "Ball", parent)

	-- standing: a coat like a bell, sleeves, boots, five buttons. Two of them glow again
	b = Mesh.new()
	b:lathe({
		Vector2.new(0.55, 3.62),
		Vector2.new(0.98, 3.4),
		Vector2.new(1.2, 2.9),
		Vector2.new(1.32, 2.1),
		Vector2.new(1.5, 1.2),
		Vector2.new(1.62, 0.85),
		Vector2.new(1.2, 0.8),
	}, 30, nil, YELLOW)
	local hem = {}
	for i = 0, 30 do
		local a = i / 30 * 2 * pi
		hem[i + 1] = v3(cos(a) * 1.6, 0.86, sin(a) * 1.6)
	end
	b:tube(hem, 0.08, 6, DEEP)
	b:tube({ v3(0, 3.5, -0.72), v3(0, 2.9, -1.2), v3(0, 2.1, -1.33), v3(0, 0.9, -1.62) }, 0.035, 5, DEEP)
	for s = -1, 1, 2 do
		b:tube(
			Mesh.curve({ v3(s * 0.95, 3.2, 0), v3(s * 1.5, 2.7, -0.1), v3(s * 1.72, 1.95, -0.35) }, 5),
			0.4,
			12,
			YELLOW
		)
		Shape.ring(b, 0, 0.36, 0.36, 0.1, DEEP)
		for i = #b.p - 21 * 7 + 1, #b.p do -- the cuff
			if b.p[i] and b.c[i] == DEEP and abs(b.p[i].Y) < 0.12 then
				b.p[i] += v3(s * 1.72, 1.95, -0.35)
			end
		end
		b:blob(v3(0.66, 0.72, 0.7), 3, cf(s * 1.76, 1.62, -0.42), BROWN)
		b:blob(v3(0.95, 0.62, 1.25), 3, cf(s * 0.62, 0.32, -0.16), RED)
		b:tube({ v3(s * 0.62, 0.4, 0), v3(s * 0.62, 0.95, 0) }, 0.42, 12, RED)
	end
	-- the hood lies on the back now
	b:blob(v3(2.0, 1.2, 1.1), 3, cf(0, 3.4, 0.72) * ang(0.5, 0, 0), YELLOW:Lerp(DEEP, 0.15))
	b:shade({ low = 0.86, high = 1.05, grain = 0.01, under = 0.2 })
	local coat = piece(b, "Coat", parent)
	b = Mesh.new()
	for i = 1, 5 do
		local y = 3.32 - i * 0.42
		local z = -1.02 - 0.42 * clamp((3.3 - y) / 2.2, 0, 1) ^ 0.7 - 0.06
		b:blob(v3(0.3, 0.3, 0.14), 2, cf(0, y, z), if i > 3 then hex("FFE9A6") else hex("6B5A48"))
	end
	local buttons = piece(b, "Buttons", parent, true)

	-- its head, in the same clay as the kids
	b = Mesh.new()
	Shape.sculpt(b, v3(2.35, 1.95, 1.95), 4, cf(0, 1.0, 0), {
		Shape.bump(0, -0.3, -0.95, 0.17, 0.1),
		Shape.bump(0.75, -0.4, -0.5, 0.06, 0.12),
		Shape.bump(-0.75, -0.4, -0.5, 0.06, 0.12),
	}, function(d)
		local m = Shape.near(d, v3(0, -0.34, -0.94).Unit, 0.1) * 1.5
		local c = BROWN:Lerp(PALE, clamp((m - 0.45) * 3, 0, 1))
		for s = -1, 1, 2 do
			c = c:Lerp(hex("D98274"), clamp(Shape.near(d, v3(s * 0.78, -0.3, -0.62).Unit, 0.03), 0, 0.6))
		end
		return c
	end)
	for s = -1, 1, 2 do
		b:blob(v3(0.72, 0.7, 0.34), 3, cf(s * 0.86, 1.86, 0.1) * ang(0, -s * 0.2, -s * 0.3), BROWN)
		b:blob(v3(0.42, 0.4, 0.2), 3, cf(s * 0.86, 1.84, -0.03) * ang(0, -s * 0.2, -s * 0.3), PALE)
	end
	b:blob(v3(0.42, 0.3, 0.24), 3, cf(0, 0.98, -1.13), hex("33222A"))
	b:tube({
		v3(-0.26, 0.62, -1.09),
		v3(-0.12, 0.55, -1.12),
		v3(0, 0.6, -1.13),
		v3(0.12, 0.55, -1.12),
		v3(0.26, 0.62, -1.09),
	}, 0.026, 6, Shape.RIM)
	local head = piece(b, "Bear", parent)
	local whites = assert(Shape.whites(E), "no mesh")
	local iris = assert(Shape.iris(E, hex("6B4326")), "no mesh")
	local lit: { Part } = {}
	for _, p in { whites, iris } do
		p.Parent = parent
		table.insert(lit, { part = p, off = (p:GetAttribute("Offset") :: Vector3?) or Vector3.zero, size = p.Size })
	end

	local self = { up = 0, v = 0, t = 0, free = false, pull = 0, look = 0 }
	local function put(p: Part, at: CFrame, s: Vector3, show: boolean)
		p.part.Transparency = if show then 0 else 1
		p.part.Size = p.size * s
		p.part.CFrame = at * cf(p.off * s)
	end
	-- pull: how hard somebody drags at the hood right now, 0 to 1
	function self.step(_: any, dt: number)
		self.t += dt
		local shiver = if self.free then 0 else sin(self.t * 31) * 0.012
		if self.free then
			-- up it comes, a little too far, and settles
			self.v += ((1 - self.up) * 90 - self.v * 9) * dt
			self.up += self.v * dt
		end
		local k = self.pull
		put(
			ball,
			floor * cf(shiver, 0, -0.32 * k) * ang(-0.14 * k, 0, 0),
			v3(1 - 0.05 * k, 1 + 0.04 * k, 1 + 0.12 * k),
			not self.free
		)
		local high = max(0.4, self.up)
		local wide = 1 + (1 - high) * 0.4
		put(coat, floor, v3(wide, high, wide), self.free)
		put(buttons, floor, v3(wide, high, wide), self.free)
		local nod = -0.3 * clamp(self.up, 0, 1) * (1 - exp(-self.t))
		local at = floor
			* cf(0, 3.3 * high, -0.05)
			* ang(if self.free then nod else 0, self.look, 0.05 * sin(self.t * 2))
		local face = at * cf(0, E.y, E.z)
		put(head, at, Vector3.one, self.free)
		put(lit[1], face, Vector3.one, self.free)
		put(lit[2], face, Vector3.one, self.free)
	end
	self:step(0)
	return self
end

return DemoBear
