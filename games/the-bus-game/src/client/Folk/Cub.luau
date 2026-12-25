--!strict
--!native
--[[ Cub: what cat, mouse, owl, frog and cow share: which jobs make a kid, and which of its pieces its parents wear bigger. What makes
an animal that animal stands in its own file in Kids. ]]
local Arms = require(game:GetService("ReplicatedStorage").Shared.Sim.Arms)
local Mesh = require(script.Parent.Kit.Mesh)
local Shape = require(script.Parent.Shape)
local Dress = require(script.Parent.Dress)
local hex, v3, cf, ang = Shape.hex, Vector3.new, CFrame.new, CFrame.Angles

local Cub = {}

export type Fur = { [string]: any } -- fur, pale, inner, deep (shadows and brows), eye, and what the kind itself needs
type Paint = (c: Fur) -> (d: Vector3, p: Vector3) -> Color3
export type Spec = {
	kind: string,
	key: string, -- begins the names of its meshes; no other figure may use it
	fur: { Fur },
	coats: { Dress.Outfit },
	looks: { { any } }, -- fur, coat, extra: "", "glasses", "bow", "plaster"; true at the end = one of the tall ones
	tall: number?, -- how much taller those are. Only above the belt, so seat, belt, boots and sheet stay as they are
	eyes: Shape.Eyes,
	lash: ((b: Mesh.Builder, e: Shape.Eyes) -> ())?, -- painted above the open eyes, gone while they are closed
	rig: { [string]: any },
	paint: Paint,
	face: (b: Mesh.Builder, c: Fur) -> (), -- nose, whiskers, beak: everything that is sewn onto the head
	pieces: { [string]: (c: Fur, grown: boolean) -> Mesh.Builder }, -- what hangs from the joints of rig.dangle
	mouths: { [string]: () -> BasePart? },
	lid: number?, -- how pale a closed eye is, 0 to 1
	frame: Color3, -- glasses
	bow: { at: Vector2?, on: CFrame?, colour: Color3, size: number? }, -- at: on the skin; on: anywhere
	plaster: Vector2,
	more: ((b: Mesh.Builder, s: Dress.Slices, c: Fur) -> ())?, -- on the coat
	upper: ((b: Mesh.Builder, c: Fur, o: Dress.Outfit) -> ())?, -- another arm than a sleeve with a paw
	fore: ((b: Mesh.Builder, c: Fur, o: Dress.Outfit) -> ())?,
	leg: ((b: Mesh.Builder, c: Fur, o: Dress.Outfit) -> ())?, -- bare feet; without it boots
}

function Cub.new(o: Spec): any
	local rig, eyes = o.rig, o.eyes
	local skull = eyes.skull :: Shape.Skull
	local K: any = {
		kind = o.kind,
		voice = o.kind,
		looks = #o.looks,
		rig = rig,
		FUR = o.fur,
		EYES = eyes,
		SKULL = skull,
		paint = o.paint,
		pieces = o.pieces,
		mouths = o.mouths,
		mouthKey = o.key,
		pale = o.lid or 0.45,
	}
	if o.lash then
		function K.lash(e: Shape.Eyes): BasePart?
			local b = Mesh.new()
			o.lash(b, e)
			for i, p in b.p do
				b.p[i] = p - v3(0, e.y, e.z) -- as the eyes: around the joint between them
			end
			return Shape.shine(b, "Lash", 0)
		end
	end
	rig.eyes = eyes
	local big = rig
	if o.tall then
		local up = v3(0, o.tall, 0)
		big = table.clone(rig)
		big.trunk = {}
		for i, q in rig.trunk do
			local k = math.clamp((q[1] - 0.38) / (rig.trunk[1][1] - 0.38), 0, 1)
			big.trunk[i] = { q[1] + o.tall * k, q[2], q[3], q[4] }
		end
		big.neck, big.shoulder, big.bag = rig.neck + up, rig.shoulder + up * 0.8, rig.bag + up * 0.6
		K.setup = function(self: any)
			if o.looks[(self.look - 1) % #o.looks + 1][4] then
				self.rig, self.trunk = big, Arms.trunk(big.trunk)
			end
		end
	end
	local function row(look: number): { any }
		return o.looks[(look - 1) % #o.looks + 1]
	end
	function K.wears(look: number): any -- Folk/Wears
		local l = row(look)
		return { fur = o.fur[l[1]], coat = o.coats[l[2]], extra = l[3], frame = o.frame, bow = o.bow.colour }
	end
	function K.coat(look: number): Fur
		return o.fur[row(look)[1]]
	end
	function K.head(c: Fur, extra: string, e: Shape.Eyes): Mesh.Builder
		local b = Mesh.new()
		Shape.sculpt(b, skull.size, 4, skull.at, skull.bumps, o.paint(c))
		o.face(b, c)
		Shape.fur(b, c.fur:Lerp(c.inner, 0.35), 0.28)
		if extra == "glasses" then
			Dress.glasses(b, e, o.frame)
		elseif extra == "bow" then
			local on = o.bow.at or Vector2.zero
			local at = o.bow.on or Shape.spot(skull, on.X, on.Y, 0.05)
			Dress.bow(b, at * ang(0, 0, 0.12), o.bow.colour, o.bow.size or 1.05)
		elseif extra == "plaster" then
			Dress.plaster(b, Shape.spot(skull, o.plaster.X, o.plaster.Y, 0.006))
		end
		return b
	end
	function K.jobs(look: number): { [string]: Shape.Job }
		local l = row(look)
		local c: Fur, coat: Dress.Outfit = o.fur[l[1]], o.coats[l[2]]
		local f, k = o.key .. l[1], o.key .. l[1] .. l[2] .. (if l[4] then "tall" else "")
		local jobs: { [string]: Shape.Job } = {}
		local function job(name: string, key: string, make: () -> BasePart?)
			jobs[name] = { key = key .. name, make = make }
		end
		job("head", f .. l[3], function()
			return Shape.felt(K.head(c, l[3], eyes), "Head")
		end)
		for name, make in o.pieces do
			job(name, f, function()
				return Shape.felt(make(c, false), name)
			end)
		end
		job("body", k, function()
			local b = Mesh.new()
			local s = Dress.body(b, (if l[4] then big else rig).trunk, coat)
			b:shade({ low = 0.86, high = 1.05, grain = 0.03, under = 0.22 })
			if o.more then
				local from = #b.p
				o.more(b, s, c)
				Shape.plain(b, from)
			end
			return Shape.wear(b, "Jumper", coat.cloth, 1.1)
		end)
		job("arm", k, function()
			local b = Mesh.new()
			if o.upper then
				o.upper(b, c, coat)
			else
				Shape.upper(b, rig.arm, rig.soft[1], rig.soft[2], coat.base)
			end
			b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.1 })
			return Shape.wear(b, "Arm", coat.cloth, 1.1)
		end)
		job("fore", k, function()
			local b = Mesh.new()
			if o.fore then
				o.fore(b, c, coat)
			else
				Shape.fore(b, rig.foreLong, rig.soft[2], coat.base, coat.trim, c.fur, c.inner)
			end
			b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.1 })
			return Shape.wear(b, "Fore", coat.cloth, 1.1)
		end)
		job("leg", k, function()
			local b = Mesh.new()
			if o.leg then
				o.leg(b, c, coat)
				b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.05 })
				return Shape.felt(b, "Leg")
			end
			local boot = coat.boot or hex("D9483A")
			Shape.boot(
				b,
				rig.leg.long,
				rig.leg.thick or 0.175,
				coat.trousers or c.fur,
				boot,
				boot:Lerp(Shape.BLACK, 0.2)
			)
			b:shade({ low = 0.95, high = 1.03, grain = 0.02, under = 0.05 })
			return Shape.shine(b, "Leg", 0.05)
		end)
		job("eyes", o.key, function()
			return Shape.whites(eyes)
		end)
		if o.lash then
			job("eyes_lash", o.key, function()
				return K.lash(eyes)
			end)
		end
		job("iris", f, function()
			return Shape.iris(eyes, c.eye)
		end)
		local lid: Color3 = c.fur:Lerp(c.pale, K.pale)
		job("lid", f, function()
			return Shape.lid(eyes, lid)
		end)
		job("joy", f, function()
			return Shape.joy(eyes, if c.patch then nil else lid, false, o.paint(c))
		end)
		job("nap", f, function()
			return Shape.joy(eyes, if c.patch then nil else lid, true, o.paint(c))
		end)
		job("brow", f, function()
			return Shape.brow(0.15, 0.029, c.deep)
		end)
		job("bag", o.key .. l[2], function()
			local b = Mesh.new()
			local bag = coat.bag or hex("8A5733")
			Dress.bag(b, bag, bag:Lerp(Shape.WHITE, 0.12))
			local size = rig.bagSize
			if size then
				for i, p in b.p do
					b.p[i] = p * size
				end
			end
			return Shape.wear(b, "Bag", "leather", 1)
		end)
		return jobs
	end
	return K
end

-- a soft mouth line that follows the head: f gives its height from -1 to 1
function Cub.line(on: Shape.On, wide: number, r: number, f: (t: number) -> number): () -> BasePart?
	return function()
		local b = Mesh.new()
		local p = {}
		for i = -10, 10 do
			local t = i / 10
			p[i + 11] = v3(t * wide / 2, f(t), 0)
		end
		b:tube(p, function(t)
			return r * (1 - 0.4 * math.abs(2 * t - 1) ^ 2)
		end, 6, Shape.INK)
		Shape.lip(b, on, f(0))
		Shape.lay(b, on)
		return Shape.shine(b, "Mouth", 0)
	end
end

-- A round soft ear: a thick disc with a rolled edge and a light lining in front. Its foot is at the origin, it leans to side s
function Cub.disc(c: Fur, s: number, wide: number, high: number, lean: number): Mesh.Builder
	local b = Mesh.new()
	local at = ang(0, -s * 0.22, -s * lean) * cf(0, high * 0.42, 0)
	b:blob(v3(wide, high, 0.17), 3, at, c.fur, function(d)
		-- hollow in front, like a spoon
		local mid = math.max(0, 1 - (d.X * d.X + d.Y * d.Y) * 1.5)
		return if d.Z < 0 then 1 - 0.7 * mid else 1
	end)
	b:blob(v3(wide * 0.7, high * 0.7, 0.08), 3, at * cf(0, -high * 0.03, -0.022), c.inner)
	b:shade({ low = 0.97, high = 1.03, grain = 0.02, under = 0.05 })
	return b
end

return Cub
