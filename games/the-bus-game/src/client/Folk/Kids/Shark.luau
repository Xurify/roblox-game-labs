--!strict
-- Shark: as round and soft as the other fish. One rounded fin stands up through the cap, a small tail wags, the belly is pale.
-- Below: how Nika, Tavi and Bo Keller differ from each other. Whoever copies one of them does the same
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Shape = require(Folk.Shape)
local Fins = require(Folk.Fins)
local Dress = require(Folk.Dress)
local Big = require(Folk.Big)
local Puff = require(Folk.Puff)
local hex, v3, cf, ang = Shape.hex, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, sqrt, clamp = math.sin, math.cos, math.pi, math.sqrt, math.clamp

local bumps: { Shape.Bump } = {}
Shape.pair(bumps, 0.74, -0.42, -0.5, 0.13, 0.13) -- fat cheeks
Shape.pair(bumps, 0.48, 0.05, -0.85, -0.05, 0.06)
table.insert(bumps, Shape.bump(0, -0.2, -0.97, 0.1, 0.1)) -- a broad blunt nose

-- A soft fin along `path`, `wide` where it starts and a third narrower near its end, which is as round as a thumb
local function flipper(b: Mesh.Builder, path: { Vector3 }, wide: number, thick: number, c: Color3, tip: Color3)
	local line = Mesh.curve(path, 7)
	local n = #line
	local rings, tones = {}, {}
	for i = 0, 16 do
		local t = sin(i / 16 * pi / 2) -- closer together at the end, where it bends most
		local at = t * (n - 1)
		local k = math.min(math.floor(at), n - 2)
		local way = (line[k + 2] - line[k + 1]).Unit
		local mid = line[k + 1]:Lerp(line[k + 2], at - k)
		local side = Vector3.xAxis - way * way.X
		side = if side.Magnitude > 0.1 then side.Unit else Vector3.zAxis
		local back = side:Cross(way)
		local round = sqrt(math.max(0.0008, 1 - t ^ 5)) * (0.6 + 0.4 * math.min(1, t / 0.3)) -- slim where it leaves the skin
		local w, h = wide * (1 - 0.42 * t) * round / 2, thick * (1 - 0.1 * t) * round / 2
		local ring = {}
		for j = 0, 17 do
			local a = -j / 18 * 2 * pi
			ring[j + 1] = mid + side * cos(a) * h + back * sin(a) * w
		end
		rings[i + 1] = ring
		tones[i + 1] = c:Lerp(tip, clamp((t - 0.45) * 1.2, 0, 0.6))
	end
	b:loft(rings, tones, true, true)
end

local eyes: Shape.Eyes =
	{ x = 0.35, y = 0.66, z = -0.42, size = v3(0.27, 0.33, 0.18), turn = 0.46, iris = 0.9, tip = 0.05 }

local K = Fins.kid({
	kind = "shark",
	voice = "fox",
	lids = 0.12,
	size = v3(1.24, 1.08, 1.06),
	bumps = bumps,
	eyes = eyes,
	mouth = v3(0, 0.36, -0.58),
	wide = 0.27,
	colours = {
		{
			fur = hex("A79DBE"),
			pale = hex("FBF3EE"),
			inner = hex("F0919A"),
			fin = hex("9D92B6"),
			tip = hex("CFC7DE"),
			deep = hex("74698F"),
			eye = hex("3C3048"),
		},
		{
			fur = hex("7F9DBB"),
			pale = hex("FBF6EA"),
			inner = hex("F2958C"),
			fin = hex("7392B2"),
			tip = hex("B4CADC"),
			deep = hex("4F6C8C"),
			eye = hex("2C3A4E"),
		},
		{
			fur = hex("ABA39C"),
			pale = hex("FFF7EA"),
			inner = hex("F09A88"),
			fin = hex("A0978F"),
			tip = hex("D3CBC2"),
			deep = hex("7A6F68"),
			eye = hex("43352E"),
		},
	},
	paint = function(c: any, d: Vector3, col: Color3): Color3
		-- pale from below, highest under the nose, with a soft edge that never cuts through an eye
		local edge = -0.2 + 0.2 * Shape.near(d, v3(0, -0.2, -1).Unit, 0.12)
		return col:Lerp(c.pale, clamp((edge - d.Y) * 6 + 0.5, 0, 1))
	end,
	head = function(b, c, k, extra, grown)
		-- the fin goes up through the glass and through a gap in the cap, so one sees it from every side. A grown-up has neither bowl nor cap, so there it is short
		if grown then
			flipper(b, { v3(0, 0.8, 0.06), v3(0, 1.2, 0.2), v3(0, 1.5, 0.42) }, 0.72, 0.27, c.fin, c.tip)
		else
			flipper(
				b,
				{ v3(0, 0.9, 0.03), v3(0, 1.42, -0.03), v3(0, 1.9, 0.08), v3(0, 2.3, 0.4) },
				0.96,
				0.34,
				c.fin,
				c.tip
			)
		end
		for s = -1, 1, 2 do -- three soft lines for gills
			for i = 0, 2 do
				local z = k.at.Position.Z - 0.2 + i * 0.1
				local line = {}
				for j = -3, 3 do
					local y = 0.5 + j * 0.034 * (1 - 0.12 * i)
					line[j + 4] = v3(s * (Shape.beside(k, y, z) + 0.002), y, z + 0.014 * j * j / 9)
				end
				b:tube(line, function(t)
					return 0.017 * sqrt(math.max(0.05, 1 - (2 * t - 1) ^ 2))
				end, 6, c.deep:Lerp(c.fur, 0.3))
			end
		end
		if extra == "tooth" or extra == "ribbon" then
			local d = v3(-0.74, 0.62, -0.3).Unit
			local p = k.at.Position + d * k.size / 2 * 1.02
			Dress.bow(b, CFrame.lookAt(p, p + d), if extra == "tooth" then hex("E8674F") else hex("F2B84B"), 1.15)
		elseif extra == "plaster" then
			Dress.plaster(b, Shape.spot(k, 0.03, 0.98, 0.012))
		elseif extra == "round glasses" then
			Dress.glasses(b, Big.small(eyes, 0.86), hex("4A2F2A"))
		end
	end,
	finAt = v3(0.57, 0.47, 0.14),
	fin = function(b, c)
		flipper(b, { v3(-0.1, 0.03, 0), v3(0.08, -0.01, 0.05), v3(0.2, -0.09, 0.1) }, 0.33, 0.2, c.fin, c.tip)
	end,
	tail = function(c)
		local b = Mesh.new()
		b:tube(Mesh.curve({ v3(0, 0.02, -0.08), v3(0, -0.04, 0.2), v3(0, -0.02, 0.44) }, 5), function(t)
			return 0.17 - 0.08 * t
		end, 12, c.fur)
		flipper(b, { v3(0, -0.08, 0.36), v3(0, 0.16, 0.56), v3(0, 0.4, 0.68) }, 0.36, 0.24, c.fin, c.tip)
		flipper(b, { v3(0, 0.04, 0.38), v3(0, -0.14, 0.52), v3(0, -0.28, 0.58) }, 0.32, 0.23, c.fin, c.tip)
		return b
	end,
	extras = { "round glasses", "tooth", "round glasses", "plaster", "ribbon", "plaster" },
	coats = {
		{
			cloth = "stripe",
			base = hex("FFF3D6"),
			second = hex("4E9A90"),
			trim = hex("4E9A90"),
			collar = "none",
			front = "none",
			bag = hex("C2573F"),
			trousers = hex("5A6E92"),
			boot = hex("EFB43C"),
		},
		{
			cloth = "knit",
			base = hex("E2705E"),
			second = hex("FFF0D6"),
			trim = hex("FFF0D6"),
			collar = "none",
			front = "bands",
			bag = hex("4F7F78"),
			trousers = hex("4B5D86"),
			boot = hex("F0B441"),
		},
		{
			cloth = "cord",
			base = hex("5F8A6A"),
			second = hex("FFE9BE"),
			trim = hex("FFF3D6"),
			collar = "none",
			front = "toggles",
			bag = hex("B9743C"),
			trousers = hex("6B5A45"),
			boot = hex("7A4F86"),
		},
		{
			cloth = "knit",
			base = hex("F2C25A"),
			second = hex("FFF6E2"),
			trim = hex("FFF6E2"),
			collar = "none",
			front = "pocket",
			bag = hex("6C8FC4"),
			trousers = hex("5C86B8"),
			boot = hex("D9483A"),
		},
		{
			cloth = "plaid",
			base = hex("7A8FC0"),
			second = hex("FFF0CF"),
			trim = hex("FFF0CF"),
			collar = "none",
			front = "buttons",
			button = hex("7A4632"),
			bag = hex("8A5733"),
			trousers = hex("7A5A6E"),
			boot = hex("4F8C5E"),
		},
		{
			cloth = "cord",
			base = hex("C98AA0"),
			second = hex("FFE3A0"),
			trim = hex("FFF3D6"),
			collar = "none",
			front = "buttons",
			bag = hex("5E7A4E"),
			trousers = hex("7C5B45"),
			boot = hex("3F7FB0"),
		},
	},
	scarves = { hex("D46A80"), hex("FFE3A6"), hex("E58A5A"), hex("5DA79E"), hex("EDB53E"), hex("FFF0D0") },
})
-- the cap sits straight, with the fin where its ball would be
K.rig.cap = cf(0, 0.66, -0.02) * ang(-0.04, 0, 0) * cf(0, 0.83, 0)
K.rig.fin = 0.34
-- the head is lower than that of the other fish: brows on the skin, not beside it
K.rig.brow = Shape.spot(K.SKULL, 0.3, 0.95, 0.015).Position

-- ---------------------------------------------------------------- one wobbly milk tooth, only for look 2
local LIP: { [string]: number } =
	{ smile = -0.038, small = -0.015, sad = 0.03, wavy = 0, laugh = 0.012, shout = 0.055, yawn = 0.095, o = 0.045 }
local TOOTH: { [string]: CFrame } = {}
for name, y in LIP do
	TOOTH[name] = Shape.spot(K.SKULL, 0.045, K.rig.mouth.Y + y - 0.045, 0.012)
end
local jobs = K.jobs
function K.jobs(look: number): { [string]: Shape.Job }
	local list = jobs(look)
	if (look - 1) % K.looks + 1 == 2 and not list.tooth then
		list.tooth = {
			key = "sharktooth",
			make = function()
				local b = Mesh.new()
				b:blob(v3(0.085, 0.1, 0.05), 2, cf(), hex("FFFEF8"))
				return Shape.shine(b, "Tooth", 0)
			end,
		}
	end
	return list
end

-- ---------------------------------------------------------------- who they are, in small movements
local NIKA, TAVI, BO = 2, 3, 4 -- their looks: the number of a kid decides it (Sim/Plan)
local function who(self: any): number
	return (self.look - 1) % K.looks + 1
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
	tooth = true,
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

K.long = { comfort = 6, tooth = 2.6, hide = 4.5, hiccup = 1.6, doze = 6.5 }
-- false: nothing of its own just now, one of the small things everybody does
function K.idle(self: any, r: number): boolean
	if self.costume then
		return false
	end
	local n = who(self)
	local what = if n == NIKA and r < 0.3
		then "tooth"
		elseif n == NIKA and r < 0.5 then "hum"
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

K.bits = {}
-- Nika takes the paw of whoever is scared beside her and hums. It stays scared: to calm it is for the crew
function K.bits.comfort(self: any, P: any, u: number, t: number, before: number, sh: Vector3)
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
function K.bits.tooth(_: any, P: any, u: number, _: number, _: number, sh: Vector3)
	local k = hill(u, 0.2)
	P.gazeCam = true
	P.bow += 0.08 * k
	P.pitch += 0.1 * k
	P.browUp, P.mouth, P.open = 0.7 * k, "laugh", 0.4
	P.R = P.R:Lerp(v3(0.2, sh.Y + 0.4, -0.95), k)
end
-- Tavi swings his bag round to the front and looks over it
function K.bits.hide(self: any, P: any, u: number, t: number, _: number, sh: Vector3)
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
function K.bits.hiccup(self: any, P: any, u: number, _: number, before: number)
	P.browUp, P.mouth = 0.8, "small"
	for _, at in { 0.12, 0.6 } do
		if u > at and u < at + 0.16 then
			P.mouth, P.open = "o", 0.5
		end
		if before < at and u >= at then
			self.rise.v += 2.6
			self.sq.v += 3
			self:say("hiccup", 0.5)
			Puff.bubbles(self:head() * (K.rig.mouth + v3(0, 0.05, -0.1)), 3)
		end
	end
end
-- Bo nods off whenever nobody needs him. No bubble at his nose: that one belongs to kids who have to be carried
function K.bits.doze(self: any, P: any, u: number, t: number)
	local k = hill(u, 0.1)
	local drop = ease((t * 0.32 + self.n * 0.37) % 1 / 0.8)
	P.pitch -= (0.1 + 0.32 * drop) * k
	P.bow -= 0.12 * drop * k
	P.roll += 0.14 * k
	P.shut, P.mouth = math.max(P.shut, k), "small"
	P.droop, P.breath, P.still = 0.6 * k, 2.2, k > 0.5
end

function K.extra(self: any, _: any, dt: number, eye: CFrame)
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
function K.after(self: any)
	local J = self.J
	local at = TOOTH[self.mouth] or TOOTH.smile
	J.tooth = J.head * at * ang(0, 0, 0.16 + (if self.bit == "tooth" then sin(self.t * 16) * 0.3 else 0))
	local k: number = self.tuck or 0
	if k > 0 and K.rig.bag and J.bag then
		J.bag = J.body * ang(0, pi * k, 0) * cf(0, 0.08 * k, 0.08 * k) * K.rig.bag
	end
end
K.toothAt = function(mouth: string): CFrame -- for the pictures outside Studio
	return (TOOTH[mouth] or TOOTH.smile) * ang(0, 0, 0.16)
end

return K
