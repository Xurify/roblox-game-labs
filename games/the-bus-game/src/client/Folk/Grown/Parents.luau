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
local Moth = require(Folk.Kids.Moth) :: any
local hex, cf = Shape.hex, CFrame.new
local K = Big.K

local function homeColour(o: any): (Color3, string)
	local h = o and o.home and Town.HOMES[o.home]
	return if h then hex(h.colour) else hex("D9604B"), if h then o.home else ""
end

-- two soft brushes under the nose
local function moustache(b: Mesh.Builder, skull: Shape.Skull, y: number, c: Color3, k: number)
	for s = -1, 1, 2 do
		-- one brush on each side, fat in the middle, with a point that turns up
		local way = {}
		for i = 0, 9 do
			local t = i / 9
			local x, high = (0.015 + 0.4 * t) * k, y + (0.02 - 0.075 * math.sin(t * 2.7) + 0.13 * t ^ 3.5) * k
			way[i + 1] = Shape.spot(skull, s * x, high, 0.012).Position
		end
		b:tube(way, function(t)
			return k * (0.012 + 0.068 * math.sin(math.pi * (0.2 + 0.8 * t)) ^ 0.8)
		end, 9, c)
	end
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
	moth = {
		cloth = "knit",
		base = hex("C9788A"),
		second = hex("FFF0CF"),
		trim = hex("8C6A4F"),
		collar = "scarf",
		front = "none",
		trousers = hex("7A5A6E"),
		boot = hex("6B4350"),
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
	moth = {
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
}
local APRON = { hare = hex("FFF3D9"), hedgehog = hex("F4E2B8"), duckling = hex("FFF6E6"), moth = hex("F6E6C8") }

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
							if dad then
								moustache(b, Hare.SKULL, 0.405, c.pale, 0.85)
							end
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
							if dad then
								moustache(b, Hedgehog.SKULL, 0.375, c.quill, 0.8)
							end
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
	-- the wings hang from the shoulders like a long cape
	local e = Big.eyes(Moth.EYES, K, 0.84)
	local WING = 1.95
	local hang = bigger(Moth.rig.dangle, { "earL", "earR" })
	for name, s in pairs({ wingL = -1, wingR = 1 } :: { [string]: number }) do
		hang[name] = { parent = "body", at = cf(s * 0.12, 1.66, 0.5), stiff = 34, damp = 6, wing = true, side = s }
	end
	table.insert(list, {
		kind = "moth",
		parent = true,
		voice = "moth",
		looks = 2,
		rig = rig(Moth, e, { dangle = hang }),
		jobs = function(n: number, o: any)
			local dad = n == 2
			local c = Moth.FUR[n]
			local key = "bigmoth" .. n
			local function feather(s: number): Shape.Job
				return {
					key = key .. "feather" .. s,
					make = function()
						return Shape.felt(Big.scale(Moth.feather(c, s), K), "Feather")
					end,
				}
			end
			local function wing(s: number): Shape.Job
				return {
					key = key .. "wing" .. s,
					make = function()
						return Moth.wing(c, s, WING, "Wing")
					end,
				}
			end
			return Big.join(
				clothes("moth", dad, o, c.fur, c.inner),
				Big.face(e, key, c.eye, c.fur:Lerp(c.dark, 0.25), c.dark, if dad then 0.08 else nil, Moth.paint(c)),
				{
					head = {
						key = key .. "head",
						make = function()
							return head(Moth.head(c, if dad then "glasses" else "bow", Big.small(Moth.EYES, 0.84)))
						end,
					},
					earL = feather(-1),
					earR = feather(1),
					wingL = wing(-1),
					wingR = wing(1),
				}
			)
		end,
		mouths = mouths(Moth),
		mouthKey = "bigmoth",
	})
end

return list
