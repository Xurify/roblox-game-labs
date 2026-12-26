--!strict
-- Shark: the kindest one in the water. A soft fin on the head, dark above and white below, a wide smile and no teeth.
-- Below: how Nika, Tavi and Bo Kyuti differ from each other. Whoever copies one of them does the same
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Shape = require(Folk.Shape)
local Carve = require(Folk.Carve)
local Fins = require(Folk.Fins)
local Bowl = require(Folk.Bowl)
local Puff = require(Folk.Puff)
local hex, v3, cf, ang = Shape.hex, Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, clamp = math.sin, math.pi, math.clamp

local bumps: { Shape.Bump } = {}
Shape.pair(bumps, 0.74, -0.4, -0.5, 0.12, 0.13) -- full cheeks
Shape.pair(bumps, 0.48, 0.06, -0.85, -0.05, 0.06) -- where the eyes lie
table.insert(bumps, Shape.bump(0, -0.12, -1, 0.17, 0.13)) -- a broad blunt snout

-- a rounded fin that leans back: height, thick, long, how far back
-- round: 0 = slim at its end, 1 = as thick as a thumb there (a grown-up has no cap over it, and nobody should wear a thorn)
local function sail(
	b: Mesh.Builder,
	at: CFrame,
	h: number,
	l: number,
	lean: number,
	c: Color3,
	tip: Color3,
	round: number?
)
	local fat = round or 0
	local rows = {}
	for i = 0, 10 do
		local t = 1 - i / 10
		local s = math.sqrt(math.max(0.004, 1 - t ^ 2.6))
		local thick = 0.05 + 0.13 * (1 - t) * s
		rows[i + 1] = { t * h, thick + fat * (0.2 * s - thick), l * s * (1 - 0.42 * t), lean * t ^ 1.7 }
	end
	table.insert(rows, { -0.08, 0.16, l * 0.96, 0 })
	local from = #b.p
	Carve.skin(b, Carve.slices(rows), 20, c, at)
	for i = from + 1, #b.p do
		local y = at:PointToObjectSpace(b.p[i]).Y / h
		b.c[i] = c:Lerp(tip, math.clamp((y - 0.45) * 1.2, 0, 0.7))
	end
end

local Shark = Fins.kid({
	kind = "shark",
	voice = "fox",
	size = v3(1.26, 1.02, 1.06),
	bumps = bumps,
	eyes = { x = 0.36, y = 0.66, z = -0.42, size = v3(0.27, 0.33, 0.18), turn = 0.46, iris = 0.92, tip = 0.05 },
	mouth = v3(0, 0.36, -0.6),
	wide = 0.34,
	colours = {
		{
			fur = hex("A3A3AE"),
			pale = hex("FFF8F0"),
			inner = hex("F0A092"),
			fin = hex("9595A3"),
			tip = hex("C9C8D0"),
			deep = hex("E6E2E4"),
			eye = hex("4A3A34"),
		},
		{
			fur = hex("A497C6"),
			pale = hex("FFF8F6"),
			inner = hex("F29AA6"),
			fin = hex("9587BB"),
			tip = hex("CDC3E2"),
			deep = hex("E8E0EE"),
			eye = hex("3F3560"),
		},
		{
			fur = hex("7F9DB8"),
			pale = hex("FFFAF2"),
			inner = hex("F29C96"),
			fin = hex("7391AE"),
			tip = hex("A9C3D6"),
			deep = hex("DCE6EC"),
			eye = hex("2F4258"),
		},
	},
	paint = function(c: any, d: Vector3, col: Color3): Color3
		-- white below; the line rises at the cheeks and dips under the nose
		local line = -0.16 + 0.1 * math.abs(d.X) - 0.05 * math.max(0, d.Z)
		return col:Lerp(c.pale, math.clamp((line - d.Y) * 9 + 0.5, 0, 1))
	end,
	head = function(b, c, k, _, grown)
		if grown then
			sail(b, cf(0, 1.04, 0.08) * ang(-0.08, 0, 0), 0.36, 0.66, 0.24, c.fin, c.tip, 1)
		else
			-- small enough to stay inside the glass, below the cap
			sail(b, cf(0, 1.07, 0.1) * ang(-0.08, 0, 0), 0.25, 0.42, 0.13, c.fin, c.tip)
		end
		for s = -1, 1, 2 do
			b:blob(v3(0.035, 0.022, 0.03), 1, Shape.spot(k, s * 0.07, 0.585, 0.004), c.fin:Lerp(Shape.BLACK, 0.35)) -- nostrils
			for i = 0, 2 do -- gills
				local p = {}
				for j = 0, 6 do
					local t = j / 6 * 2 - 1
					local a = 1.24 + i * 0.17 + 0.05 * t * t
					local dir = v3(s * math.sin(a), 0, -math.cos(a))
					local q = k.at.Position + v3(0, 0.0 + t * (0.115 - i * 0.012), 0)
					p[j + 1] = q + dir * v3(k.size.X, 0, k.size.Z) * 0.5 * (1.045 - 0.04 * i)
				end
				b:tube(p, function(t)
					return 0.014 * math.sqrt(math.max(0.05, 1 - (2 * t - 1) ^ 2))
				end, 6, c.fin:Lerp(Shape.BLACK, 0.3))
			end
		end
	end,
	finAt = v3(0.54, 0.48, 0.1),
	fin = function(b, c)
		sail(b, ang(0, 0, -2.0) * ang(0, math.pi / 2, 0) * ang(0, 0.5, 0), 0.24, 0.24, 0.07, c.fin, c.tip)
	end,
	tail = function(c)
		local b = Mesh.new()
		b:tube(
			Mesh.curve({ v3(0, 0, -0.1), v3(0.1, -0.06, 0.2), v3(0.42, 0.02, 0.32), v3(0.72, 0.2, 0.3) }, 6),
			function(t)
				return 0.2 * (1 - 0.55 * t)
			end,
			14,
			c.fur
		)
		local at = cf(0.7, 0.19, 0.3)
		sail(b, at * ang(0, 0, -0.35) * ang(0, math.pi / 2, 0), 0.62, 0.34, 0.16, c.fin, c.tip)
		sail(b, at * ang(0, 0, -2.25) * ang(0, math.pi / 2, 0), 0.4, 0.28, -0.08, c.fin, c.tip)
		return b
	end,
	coats = {
		{
			cloth = "knit",
			base = hex("E3A23F"),
			second = hex("FFF3D6"),
			trim = hex("FFF3D6"),
			collar = "none",
			front = "bands",
			bag = hex("4F8C86"),
			trousers = hex("4B5D86"),
			boot = hex("4F8C86"),
		},
		{
			cloth = "stripe",
			base = hex("FFF6E2"),
			second = hex("E0655F"),
			trim = hex("FFF3D6"),
			collar = "none",
			front = "none",
			bag = hex("D99A3E"),
			trousers = hex("E0655F"),
			boot = hex("EFB43C"),
		},
		{
			cloth = "cord",
			base = hex("6FA58E"),
			second = hex("FFF3D6"),
			trim = hex("FFF3D6"),
			collar = "none",
			front = "toggles",
			bag = hex("8A5733"),
			trousers = hex("5A6E92"),
			boot = hex("D9604B"),
		},
	},
	scarves = { hex("E0655F"), hex("F0B94A"), hex("FFF0CF") },
})

-- the head is lower than that of the other fish: brows on the skin, not in the water beside it
Shark.rig.brow = Shape.spot(Shark.SKULL, 0.31, 0.93, 0.012).Position
-- the mother is as purple as Nika, the father as blue as Tavi
Shark.grown = { 2, 3 }

-- wider than the other smiles; no teeth, the owner decided
local at = Shark.rig.mouth
function Shark.mouths.smile(): BasePart?
	local b = Mesh.new()
	local p = {}
	for i = -8, 8 do
		local t = i / 8
		p[i + 9] = v3(t * 0.2, 0.075 * t * t - 0.01, 0)
	end
	b:tube(p, function(t)
		return 0.02 * (1 - 0.35 * math.abs(2 * t - 1))
	end, 6, Shape.INK)
	Shape.lay(b, { skull = Shark.SKULL, at = at, proud = 0.012 })
	return Shape.shine(b, "Mouth", 0)
end
-- ---------------------------------------------------------------- who they are, in small movements
local NIKA, TAVI, BO = 2, 3, 1 -- their looks: the number of a kid decides it (Sim/Plan)
local function who(self: any): number
	return (self.look - 1) % Shark.looks + 1
end
local function ease(k: number): number
	k = clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function hill(u: number, edge: number): number
	return ease(math.min(u, 1 - u) / edge)
end
-- small things she drops at once when somebody needs her
local SMALL: { [string]: boolean } = {
	hum = true,
	swing = true,
	boots = true,
	scratch = true,
	nose = true,
	yawn = true,
	whisper = true,
	listen = true,
	giggle = true,
}
local function free(self: any): boolean
	return not (
			self.wish
			or (self.bit and not SMALL[self.bit])
			or self.item
			or self.sulking
			or self.todo[1]
			or self.cardModel
		)
		and not (self.holder or self.leader or self.groggy or self.hugging or self.costume)
		and self.waving <= 0
		and (self.ice or 0) == 0
end

Shark.long = { comfort = 6, hide = 4.5, hiccup = 1.6, doze = 6.5, airbowlhelp = Bowl.LONG }
-- false: nothing of its own just now, one of the small things everybody does
function Shark.idle(self: any, r: number): boolean
	if self.costume then
		return false
	end
	local n = who(self)
	local what = if n == NIKA and r < 0.3
		then "hum"
		elseif n == TAVI and r < 0.4 then "hide"
		elseif n == BO and r < 0.4 then "hiccup"
		elseif n == BO and r < 0.8 and self.s > 0.9 then "doze"
		else nil
	if not what then
		return false
	end
	self:start(what)
	if what == "hum" then
		self:say("hum", 0.7)
	end
	return true
end

Shark.bits = { airbowlhelp = Bowl.bits.airbowlhelp }
-- Nika takes the paw of whoever is scared beside her and hums. It stays scared: to calm it is for the crew
function Shark.bits.comfort(self: any, P: any, u: number, t: number, before: number, sh: Vector3)
	local k = hill(u, 0.12)
	P.roll += sin(t * 2.2) * 0.1 * k
	P.mouth, P.open = if (t * 1.05) % 1 < 0.6 then "o" else "smile", 0.25
	P.browUp = 0.4 * k
	if before == 0 or u * 3 // 1 ~= before * 3 // 1 then
		self:say("hum", 0.6)
	end
	local other, side = self:neighbour()
	if other and other.wish == "scared" then
		local paw = v3(side * 1.15, sh.Y - 0.22, -0.42)
		P.side += side * 0.24 * k
		P.tilt -= side * 0.08 * k
		P.gazeYaw, P.gazePitch = -side * 0.95, 0
		if side > 0 then
			P.R = P.R:Lerp(paw, k)
		else
			P.L = P.L:Lerp(paw, k)
		end
		other.held = { side = -side, k = k }
	end
end
-- Tavi swings his bag round to the front and looks over it
function Shark.bits.hide(self: any, P: any, u: number, t: number, _: number, sh: Vector3)
	local k = hill(u, 0.14)
	self.tuck = k
	P.L, P.R = P.L:Lerp(v3(-0.5, sh.Y - 0.12, -0.74), k), P.R:Lerp(v3(0.5, sh.Y - 0.12, -0.74), k)
	P.pitch -= 0.14 * k
	P.down += 0.07 * k
	P.browUp, P.frown, P.mouth = 0.8 * k, -0.4 * k, "small"
	if u > 0.4 and u < 0.8 then
		P.gazeCam = true
	else
		P.gazeYaw, P.gazePitch = 0.7 * (if sin(t * 0.7 + self.n) > 0 then 1 else -1), -0.2
	end
end
function Shark.bits.hiccup(self: any, P: any, u: number, _: number, before: number)
	P.browUp, P.mouth = 0.8, "small"
	for _, when in { 0.12, 0.6 } do
		if u > when and u < when + 0.16 then
			P.mouth, P.open = "o", 0.5
		end
		if before < when and u >= when then
			self.rise.v += 2.6
			self.sq.v += 3
			self:say("hiccup", 0.5)
			Puff.bubbles(self:head() * (Shark.rig.mouth + v3(0, 0.05, -0.1)), 3)
		end
	end
end
-- Bo nods off whenever nobody needs him. No bubble at his nose: that one belongs to kids who have to be carried
function Shark.bits.doze(self: any, P: any, u: number, t: number)
	local k = hill(u, 0.1)
	local drop = ease((t * 0.32 + self.n * 0.37) % 1 / 0.8)
	P.pitch -= (0.1 + 0.32 * drop) * k
	P.bow -= 0.12 * drop * k
	P.roll += 0.14 * k
	P.shut, P.mouth = math.max(P.shut, k), "small"
	P.droop, P.breath, P.still = 0.6 * k, 2.2, k > 0.5
end

function Shark.extra(self: any, _: any, dt: number, eye: CFrame)
	if self.bit ~= "hide" and (self.tuck or 0) > 0 then
		self.tuck = math.max(0, self.tuck - dt * 5)
	end
	if self.t < (self.careAt or 0) then
		return
	end
	self.careAt = self.t + 0.4
	local n = who(self)
	if n ~= NIKA and n ~= TAVI or not free(self) then
		return
	end
	if n == TAVI then
		-- somebody big stands right in front of him
		if (eye.Position - self:head().Position).Magnitude < 4.6 then
			self.careAt = self.t + 16
			self:start("hide")
		end
		return
	end
	local other = self:neighbour()
	if other and other.wish == "scared" then
		self:start("comfort")
		return
	end
	local living: { any } = self.living
	for _, f in living do
		if
			f ~= self
			and self.bit ~= "hum"
			and f.wish == "scared"
			and (f.root.Position - self.root.Position).Magnitude < 9
		then
			self:start("hum")
			self:say("hum", 0.7)
			return
		end
	end
end
function Shark.after(self: any)
	local J = self.J
	local k: number = self.tuck or 0
	if k > 0 and Shark.rig.bag and J.bag then
		J.bag = J.body * ang(0, pi * k, 0) * cf(0, 0.08 * k, 0.08 * k) * Shark.rig.bag
	end
end

return Shark
