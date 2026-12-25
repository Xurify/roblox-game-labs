--!strict
--!native
-- Parents: the families of the first round. Two for every kind (1 mother, 2 father); the scarf has the colour of their house.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Town = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Town", 10) :: any) :: any
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Shape = require(Folk.Shape)
local Dress = require(Folk.Dress)
local Big = require(Folk.Big)
local Hare = require(Folk.Kids.Hare) :: any
local Hedgehog = require(Folk.Kids.Hedgehog) :: any
local Duckling = require(Folk.Kids.Duckling) :: any
local Fox = require(Folk.Kids.Fox) :: any
local Cat = require(Folk.Kids.Cat) :: any
local Mouse = require(Folk.Kids.Mouse) :: any
local Owl = require(Folk.Kids.Owl) :: any
local Frog = require(Folk.Kids.Frog) :: any
local Cow = require(Folk.Kids.Cow) :: any
local Goldfish = require(Folk.Kids.Goldfish) :: any
local Pufferfish = require(Folk.Kids.Pufferfish) :: any
local Seahorse = require(Folk.Kids.Seahorse) :: any
local Shark = require(Folk.Kids.Shark) :: any
local hex, cf = Shape.hex, CFrame.new
local K = Big.K

local function homeColour(o: any): (Color3, string)
	local h = o and o.home and Town.HOMES[o.home]
	return if h then hex(h.colour) else hex("D9604B"), if h then o.home else ""
end

local MUM: { [string]: Dress.Outfit } = {
	hare = {
		cloth = "plaid",
		base = hex("6FA3B8"),
		second = hex("FFF0CF"),
		trim = hex("D9604B"),
		collar = "scarf",
		front = "none",
		trousers = hex("F2D9B8"),
		boot = hex("B4543A"),
	},
	hedgehog = {
		cloth = "cord",
		base = hex("B8574A"),
		second = hex("FFF0CF"),
		trim = hex("6FA05A"),
		collar = "scarf",
		front = "none",
		trousers = hex("5C4A3C"),
		boot = hex("5A3A2A"),
	},
	duckling = {
		cloth = "stripe",
		base = hex("5E9BB0"),
		second = hex("FFF0CF"),
		trim = hex("F08A3C"),
		collar = "scarf",
		front = "none",
		trousers = hex("F0A03C"),
		boot = hex("F0902F"),
	},
	fox = {
		cloth = "knit",
		base = hex("C9788A"),
		second = hex("FFF0CF"),
		trim = hex("8C6A4F"),
		collar = "scarf",
		front = "none",
		trousers = hex("7A5A6E"),
		boot = hex("6B4350"),
	},
	cat = {
		cloth = "stripe",
		base = hex("7FA3B8"),
		second = hex("FFF0CF"),
		trim = hex("FFF3D6"),
		collar = "scarf",
		front = "none",
		trousers = hex("6B5A7E"),
		boot = hex("7A4A5E"),
	},
	mouse = {
		cloth = "plaid",
		base = hex("C98A6A"),
		second = hex("FFF0CF"),
		trim = hex("FFF3D6"),
		collar = "scarf",
		front = "none",
		trousers = hex("5C4A3C"),
		boot = hex("6B4335"),
	},
	owl = {
		cloth = "knit",
		base = hex("6E8C74"),
		second = hex("FFF0CF"),
		trim = hex("FFF3D6"),
		collar = "scarf",
		front = "none",
		trousers = hex("E0A348"),
		boot = hex("6B4335"),
	},
	frog = {
		cloth = "cord",
		base = hex("C77F92"),
		second = hex("FFF0CF"),
		trim = hex("FFF3D6"),
		collar = "scarf",
		front = "none",
		trousers = hex("5E7A54"),
		boot = hex("4F8C5E"),
	},
	cow = {
		cloth = "plaid",
		base = hex("C9604A"),
		second = hex("FFF0CF"),
		trim = hex("FFF3D6"),
		collar = "scarf",
		front = "none",
		trousers = hex("54657F"),
		boot = hex("6E9C6A"),
	},
	goldfish = {
		cloth = "stripe",
		base = hex("4E9A90"),
		second = hex("FFF3D6"),
		trim = hex("F2B632"),
		collar = "scarf",
		front = "none",
		trousers = hex("3F6E86"),
		boot = hex("B4543A"),
	},
	pufferfish = {
		cloth = "plaid",
		base = hex("E88C7A"),
		second = hex("FFF0CF"),
		trim = hex("4FC0B5"),
		collar = "scarf",
		front = "none",
		trousers = hex("7A5A6E"),
		boot = hex("4F8C5E"),
	},
	seahorse = {
		cloth = "knit",
		base = hex("E3A43E"),
		second = hex("FFF3D6"),
		trim = hex("5470C6"),
		collar = "scarf",
		front = "none",
		trousers = hex("7C5B45"),
		boot = hex("4F8C86"),
	},
	shark = {
		cloth = "knit",
		base = hex("D98672"),
		second = hex("FFF3D6"),
		trim = hex("9C3F63"),
		collar = "scarf",
		front = "none",
		trousers = hex("5A6E92"),
		boot = hex("4F7F78"),
	},
}
local DAD: { [string]: Dress.Outfit } = {
	hare = {
		cloth = "knit",
		base = hex("4F7A5C"),
		second = hex("E9B95A"),
		trim = hex("D9604B"),
		collar = "scarf",
		front = "buttons",
		button = hex("F3D9A2"),
		trousers = hex("4B5D86"),
		boot = hex("7A4A2E"),
	},
	hedgehog = {
		cloth = "plaid",
		base = hex("5B78A0"),
		second = hex("E9B95A"),
		trim = hex("6FA05A"),
		collar = "scarf",
		front = "buttons",
		button = hex("5A3A2A"),
		trousers = hex("6B4A34"),
		boot = hex("4A3A34"),
	},
	duckling = {
		cloth = "cord",
		base = hex("8C6A4F"),
		second = hex("FFF0CF"),
		trim = hex("F08A3C"),
		collar = "scarf",
		front = "toggles",
		trousers = hex("F0A03C"),
		boot = hex("F0902F"),
	},
	fox = {
		cloth = "cord",
		base = hex("56683A"),
		second = hex("E9B95A"),
		trim = hex("8C6A4F"),
		collar = "scarf",
		front = "buttons",
		button = hex("F3D9A2"),
		trousers = hex("6B5A45"),
		boot = hex("4A3A34"),
	},
	cat = {
		cloth = "knit",
		base = hex("7A5A6E"),
		second = hex("E9B95A"),
		trim = hex("FFF3D6"),
		collar = "scarf",
		front = "buttons",
		button = hex("F3D9A2"),
		trousers = hex("4B5D86"),
		boot = hex("4A3A34"),
	},
	mouse = {
		cloth = "cord",
		base = hex("56707E"),
		second = hex("FFF0CF"),
		trim = hex("FFF3D6"),
		collar = "scarf",
		front = "toggles",
		trousers = hex("6B4A34"),
		boot = hex("5A3A2A"),
	},
	owl = {
		cloth = "plaid",
		base = hex("A8653F"),
		second = hex("F6E7C6"),
		trim = hex("FFF3D6"),
		collar = "scarf",
		front = "buttons",
		button = hex("F3D9A2"),
		trousers = hex("E0A348"),
		boot = hex("4A3A34"),
	},
	frog = {
		cloth = "stripe",
		base = hex("4B6A9E"),
		second = hex("F6E7C6"),
		trim = hex("FFF3D6"),
		collar = "scarf",
		front = "buttons",
		button = hex("F3D9A2"),
		trousers = hex("6B5A45"),
		boot = hex("3F5A4A"),
	},
	cow = {
		cloth = "cord",
		base = hex("5E7FA0"),
		second = hex("E9B95A"),
		trim = hex("FFF3D6"),
		collar = "scarf",
		front = "buttons",
		button = hex("F3D9A2"),
		trousers = hex("6B5A45"),
		boot = hex("4A3A34"),
	},
	goldfish = {
		cloth = "knit",
		base = hex("5C86B8"),
		second = hex("FFF6E2"),
		trim = hex("F2B632"),
		collar = "scarf",
		front = "buttons",
		button = hex("F3D9A2"),
		trousers = hex("5A6E92"),
		boot = hex("7A4A2E"),
	},
	pufferfish = {
		cloth = "cord",
		base = hex("8C5A46"),
		second = hex("FFE3A0"),
		trim = hex("4FC0B5"),
		collar = "scarf",
		front = "toggles",
		trousers = hex("4B5D86"),
		boot = hex("4A3A34"),
	},
	seahorse = {
		cloth = "cord",
		base = hex("6C8FC4"),
		second = hex("FFE3A0"),
		trim = hex("5470C6"),
		collar = "scarf",
		front = "buttons",
		button = hex("FFF3D6"),
		trousers = hex("4B5D86"),
		boot = hex("6B4350"),
	},
	shark = {
		cloth = "plaid",
		base = hex("6F9A86"),
		second = hex("FFF0CF"),
		trim = hex("9C3F63"),
		collar = "scarf",
		front = "buttons",
		button = hex("FFF3D6"),
		trousers = hex("6B5A45"),
		boot = hex("7A4A2E"),
	},
}
local APRON = {
	hare = hex("FFF3D9"),
	hedgehog = hex("F4E2B8"),
	duckling = hex("FFF6E6"),
	fox = hex("F6E6C8"),
	cat = hex("FFF3E2"),
	mouse = hex("F4EBDD"),
	owl = hex("FFF3D9"),
	frog = hex("F6F3DC"),
	cow = hex("FFF6E4"),
	goldfish = hex("FFF3D6"),
	pufferfish = hex("F4F8E6"),
	seahorse = hex("FFF0E6"),
	shark = hex("FFF6E0"),
}

-- an adult duck is not yellow: the mother is white, the father has the green head
local DUCKS = {
	{ fur = hex("F4EBD8"), pale = hex("FFF9EC"), inner = hex("F5A98C"), beak = hex("F0912F"), eye = hex("4F6E8E") },
	{ fur = hex("2F7F62"), pale = hex("4FA583"), inner = hex("5FAE86"), beak = hex("EDB83A"), eye = hex("5A3B22") },
}

local function outfit(kind: string, dad: boolean, o: any): (Dress.Outfit, string)
	local base = table.clone((if dad then DAD else MUM)[kind])
	local c, id = homeColour(o)
	base.trim = c
	return base, kind .. (if dad then "dad" else "mum") .. id
end
local function clothes(kind: string, dad: boolean, o: any, fur: Color3, pad: Color3?): { [string]: Shape.Job }
	local fit, key = outfit(kind, dad, o)
	return Big.dressed(
		key,
		fit,
		not dad,
		fur,
		pad,
		if dad
			then nil
			else function(b, s)
				Big.apron(b, s, APRON[kind], fit.trim)
			end
	)
end
local function head(b: Mesh.Builder): BasePart?
	return Shape.felt(Big.scale(b, K), "Head")
end

local function rig(kid: any, e: Shape.Eyes, more: { [string]: any }): any
	local r = kid.rig
	return Big.rig(Big.join({
		trunks = { Big.SKIRT, Big.TALL }, -- the mother, the father
		eyes = e,
		mouth = r.mouth * K,
		mouthTip = r.mouthTip,
		nose = r.nose * K,
		brow = r.brow * K,
		face = 0.8,
	}, more))
end
local function bigger(d: any, names: { string }): any
	local out = {}
	for _, n in names do
		local c = table.clone(d[n])
		c.at = cf(c.at.Position * K) * c.at.Rotation
		out[n] = c
	end
	return out
end
local function mouths(kid: any): any
	local out = {}
	for name, make in kid.mouths do
		out[name] = function()
			local p = make()
			if p then
				p.Size *= K
				p:SetAttribute("Offset", (p:GetAttribute("Offset") or Vector3.zero) * K)
			end
			return p
		end
	end
	return out
end

local list = {}

do
	local e = Big.eyes(Hare.EYES, K, 0.8)
	table.insert(list, {
		kind = "hare",
		parent = true,
		voice = "hare",
		looks = 2,
		rig = rig(Hare, e, { dangle = bigger(Hare.rig.dangle, { "earL", "earR" }) }),
		jobs = function(n: number, o: any)
			local dad = n == 2
			local c = Hare.FUR[n]
			local key = "bighare" .. n
			return Big.join(
				clothes("hare", dad, o, c.fur, c.inner),
				Big.face(
					e,
					key,
					c.eye,
					c.fur:Lerp(c.pale, 0.45),
					c.fur:Lerp(Shape.BLACK, 0.5),
					if dad then 0.08 else nil,
					Hare.paint(c)
				),
				{
					head = {
						key = key .. "head",
						make = function()
							local b = Hare.head(c, if dad then "glasses" else "bow", Big.small(Hare.EYES))
							return head(b)
						end,
					},
					earL = {
						key = key .. "earL",
						make = function()
							return Shape.felt(Big.scale(Hare.ear(c, -1, dad), K), "Ear")
						end,
					},
					earR = {
						key = key .. "earR",
						make = function()
							return Shape.felt(Big.scale(Hare.ear(c, 1, false), K), "Ear")
						end,
					},
				}
			)
		end,
		mouths = mouths(Hare),
		mouthKey = "bighare",
	})
end
do
	local e = Big.eyes(Hedgehog.EYES, K, 0.82)
	table.insert(list, {
		kind = "hedgehog",
		parent = true,
		voice = "hedgehog",
		looks = 2,
		rig = rig(Hedgehog, e, { dangle = bigger(Hedgehog.rig.dangle, { "quills", "earL", "earR" }) }),
		jobs = function(n: number, o: any)
			local dad = n == 2
			local c = Hedgehog.FUR[n]
			local key = "bighedge" .. n
			local kid = Hedgehog.jobs(n)
			return Big.join(
				clothes("hedgehog", dad, o, c.fur, c.inner),
				Big.face(e, key, c.eye, c.fur:Lerp(c.pale, 0.4), c.quill, if dad then 0.09 else nil, Hedgehog.paint(c)),
				{
					head = {
						key = key .. "head",
						make = function()
							local b = Hedgehog.head(c, if dad then "" else "glasses", Big.small(Hedgehog.EYES, 0.82))
							return head(b)
						end,
					},
					quills = {
						key = key .. "quills",
						make = function()
							return Shape.felt(Big.scale(Hedgehog.quills(c), K), "Quills")
						end,
					},
					earL = {
						key = key .. "earL",
						make = function()
							local p = kid.earL.make()
							if p then
								p.Size *= K
							end
							return p
						end,
					},
					earR = {
						key = key .. "earR",
						make = function()
							local p = kid.earR.make()
							if p then
								p.Size *= K
							end
							return p
						end,
					},
				}
			)
		end,
		mouths = mouths(Hedgehog),
		mouthKey = "bighedge",
	})
end
do
	local e = Big.eyes(Duckling.EYES, K, 0.8)
	table.insert(list, {
		kind = "duckling",
		parent = true,
		voice = "duckling",
		looks = 2,
		rig = rig(Duckling, e, {
			gait = "waddle",
			jaw = cf(Duckling.rig.jaw.Position * K),
			wingArm = false,
			dangle = { tail = { parent = "body", at = cf(0, 0.1, 0.86), stiff = 80, damp = 7, wag = 0.3 } },
		}),
		jobs = function(n: number, o: any)
			local dad = n == 2
			local c = DUCKS[n]
			local key = "bigduck" .. n
			local feathers = if dad then hex("CDBFA6") else c.fur
			return Big.join(
				clothes("duckling", dad, o, feathers, nil),
				Big.face(
					e,
					key,
					c.eye,
					c.fur:Lerp(c.pale, 0.35),
					if dad then hex("1D4A3A") else c.beak:Lerp(Shape.BLACK, 0.45),
					nil,
					Duckling.paint(c)
				),
				{
					head = {
						key = key .. "head",
						make = function()
							return head(Duckling.head(c, if dad then "" else "bow", Big.small(Duckling.EYES)))
						end,
					},
					jaw = {
						key = key .. "jaw",
						make = function()
							return Shape.shine(Big.scale(Duckling.jaw(c), K), "Beak", 0.01)
						end,
					},
					tail = {
						key = key .. "tail",
						make = function()
							return Shape.felt(
								Big.scale(
									Duckling.tail({ fur = feathers, pale = if dad then hex("4A3A34") else c.pale }),
									1.5
								),
								"Tail"
							)
						end,
					},
				}
			)
		end,
		mouths = mouths(Duckling),
		mouthKey = "bigduck",
	})
end
do
	local e = Big.eyes(Fox.EYES, K, 0.84)
	local hang = bigger(Fox.rig.dangle, { "earL", "earR", "brush" })
	hang.brush.at = cf(0, 0.1, 0.5)
	table.insert(list, {
		kind = "fox",
		parent = true,
		voice = "fox",
		looks = 2,
		rig = rig(Fox, e, { dangle = hang }),
		jobs = function(n: number, o: any)
			local dad = n == 2
			local c = Fox.FUR[n]
			local key = "bigfox" .. n
			local function ear(s: number): Shape.Job
				return {
					key = key .. "ear" .. s,
					make = function()
						return Shape.felt(Big.scale(Fox.ear(c, s, 0.42), K), "Ear")
					end,
				}
			end
			return Big.join(
				clothes("fox", dad, o, c.fur, c.inner),
				Big.face(e, key, c.eye, c.fur:Lerp(c.dark, 0.25), c.dark, if dad then 0.08 else nil, Fox.paint(c)),
				{
					head = {
						key = key .. "head",
						make = function()
							return head(Fox.head(c, if dad then "glasses" else "bow", Big.small(Fox.EYES, 0.84)))
						end,
					},
					earL = ear(-1),
					earR = ear(1),
					brush = {
						key = key .. "brush",
						make = function()
							return Shape.felt(Big.scale(Fox.brush(c), 1.5), "Brush")
						end,
					},
				}
			)
		end,
		mouths = mouths(Fox),
		mouthKey = "bigfox",
	})
end

-- Cats, mice, owls, frogs and cows (Cub): the head and what hangs from it bigger, the tail where a tall body has it.
-- glasses: who wears them, 1 the mother, 2 the father
for _, q in
	{
		{ kid = Cat, fur = { 3, 1 }, glasses = 0 },
		{ kid = Mouse, fur = { 2, 1 }, glasses = 2 },
		{ kid = Owl, fur = { 4, 3 }, glasses = 1 },
		{ kid = Frog, fur = { 2, 1 }, glasses = 0 },
		{ kid = Cow, fur = { 3, 1 }, glasses = 0 },
	}
do
	local kid = q.kid
	local kind: string = kid.kind
	local e = Big.eyes(kid.EYES, K, 0.84)
	local names = {}
	for name in kid.pieces do
		table.insert(names, name)
	end
	local hang = bigger(kid.rig.dangle, names)
	for _, name in { "brush", "tail" } do
		if hang[name] then
			hang[name].at = cf(0, 0.1, if name == "tail" then 0.95 else 0.6)
		end
	end
	table.insert(list, {
		kind = kind,
		parent = true,
		voice = kid.voice,
		looks = 2,
		rig = rig(kid, e, { dangle = hang }),
		jobs = function(n: number, o: any)
			local dad = n == 2
			local c = kid.FUR[q.fur[n]]
			local key = "big" .. kid.mouthKey .. n
			local extra = if q.glasses == n then "glasses" elseif dad then "" else "bow"
			local jobs = Big.join(
				clothes(kind, dad, o, c.fur, if kind == "owl" then nil else c.inner),
				Big.face(e, key, c.eye, c.fur:Lerp(c.pale, kid.pale), c.deep, if dad then 0.08 else nil, kid.paint(c)),
				{
					head = {
						key = key .. "head",
						make = function()
							return head(kid.head(c, extra, Big.small(kid.EYES, 0.84)))
						end,
					},
				}
			)
			if kid.lash and not dad then
				jobs.eyes_lash = {
					key = key .. "lash",
					make = function()
						return kid.lash(e)
					end,
				}
			end
			for name, make in kid.pieces do
				local more = if name == "brush" or name == "tail" then 1.5 else K
				jobs[name] = {
					key = key .. name,
					make = function()
						return Shape.felt(Big.scale(make(c, true), more), name)
					end,
				}
			end
			return jobs
		end,
		mouths = mouths(kid),
		mouthKey = "big" .. kid.mouthKey,
	})
end

-- The families behind the flooded doors. They stand in the water, so they need no bowl
for _, kid in { Goldfish, Pufferfish, Seahorse, Shark } do
	local kind: string = kid.kind
	local e = Big.eyes(kid.EYES, K, 0.82)
	local hang = bigger(kid.rig.dangle, { "finL", "finR", "tail" })
	hang.tail.at = cf(0, -0.22, 0.84)
	table.insert(list, {
		kind = kind,
		parent = true,
		voice = kid.voice,
		looks = 2,
		rig = rig(kid, e, { dangle = hang }),
		jobs = function(n: number, o: any)
			local dad = n == 2
			local c = kid.FUR[if kid.grown then kid.grown[n] else (n - 1) % #kid.FUR + 1]
			local key = "big" .. kind .. n
			local function fin(s: number): Shape.Job
				return {
					key = key .. "fin" .. s,
					make = function()
						return Shape.felt(Big.scale(kid.fin(c, s), K), "Fin")
					end,
				}
			end
			return Big.join(
				clothes(kind, dad, o, c.fur, c.tip),
				Big.face(
					e,
					key,
					c.eye,
					c.fur:Lerp(c.pale, 0.3),
					if kid.grown then c.fin:Lerp(Shape.BLACK, 0.45) else c.deep,
					if dad then 0.08 else nil,
					kid.paint(c)
				),
				{
					head = {
						key = key .. "head",
						make = function()
							return head(kid.head(c, if dad then "glasses" else "bow", Big.small(kid.EYES, 0.82)))
						end,
					},
					finL = fin(-1),
					finR = fin(1),
					tail = {
						key = key .. "tail",
						make = function()
							return Shape.felt(Big.scale(kid.tail(c), 1.5), "Tail")
						end,
					},
				}
			)
		end,
		mouths = mouths(kid),
		mouthKey = "big" .. kind,
	})
end

return list
