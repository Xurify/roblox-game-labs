--!strict
--!native
--[[ Paws: first-person sleeves, animal paws, held items, and physical hand actions.
Built around a spring-damped contact rig:
  - At rest both forearms come up out of the lower corners, the backs of the paws to the eye, breathing and swinging with footsteps.
  - At the wheel each paw holds one place on the rim and goes along with it; where an arm cannot go any further it lets go,
    swings over and takes hold again, one paw at a time.
  - Held items carry real weight, walk inertia, look lag, and a landing kick; paws lock to exact local grip sockets so
    fingers never poke through objects and cuffs never separate from wrists.
  - Every action (reach, grab, carry, pour, spray, wipe, pull blind, help friend up) has a visible start, held state,
    and release with follow-through.

  Paws.kit                  set by Ride
  Paws.item(item?)          what you carry
  Paws.charge(k)            0..1 physical charge on the held extinguisher
  Paws.spray(on)            active fire extinguisher spray (start -> held recoil -> release)
  Paws.work(job?)           continuous held job ("mess", "fire", "up", "drink", "work", "lamp", "lever", "kid", "sing")
  Paws.workAt(at?)          world position of the current held job
  Paws.action(kind, at?, dir?)   timed 3-phase action ("reach", "grab", "pour", "blind_shut", "blind_open", "give", "up")
  Paws.reach(at, long?)     shorthand reach
  Paws.wheel(steer, slow)   driving
  Paws.arms(on)             open arms in the doorway
  Paws.courage(k, top)      five glowing buttons on the left sleeve + hood edges
  Paws.curl(on)             curled into the hood ball
  Paws.sticky(seconds)      both paws up after grabbing a real kid. Clean ones: slime is for fakes
  Paws.point()              quick point gesture
  Paws.horn()               the right paw on the red button of the wheel
  Paws.nozzleCFrame()       world CFrame of the held extinguisher nozzle tip (for foam stream)
  Paws.step(camera, dt)     called once per frame ]]
local client = script.Parent.Parent
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Art = require(client.Bus.Inside.Art)
local Paint = require(client.Road.Kit.Paint)
local Goods = require(client.Folk.Goods)
local Town = require(game:GetService("ReplicatedStorage").Shared.Town)
local Animals = require(script.Parent.Animals)
local Badge = require(script.Parent.Badge)
local Coat = require(script.Parent.Coat)
local Figure = require(script.Parent.Figure)
local Surface = require(script.Parent.Parent.Kit.Surface)

local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos, abs, exp = math.pi, math.sin, math.cos, math.abs, math.exp
local clamp = math.clamp

local SIZE = 0.3 -- sleeve/paw scale in camera space before NEAR (stays slim and below mid-screen)
local NEAR = 0.6 -- drawn smaller and nearer to prevent clipping into bus walls and benches
local WHEEL = 0.66 -- scale when hands sit on the real steering wheel
local FORE = Figure.FORE
local RIM = 1.3 -- as Bus/Inside/Cab makes the wheel
local SEWN = 0.415 -- so far from the middle of the arm lies the badge: over the edge of the cuff
local LONG = 3.4 -- my own forearms go on until they are out of the picture: no elbow, no end of a sleeve
-- the wheel, for each paw in radians from the top to its own side
local TURN = 1.5 -- as Bus/Inside turns it
local GRIP_HOME, GRIP_LOW = 0.95, 1.42
local GRIP_MIN, GRIP_MAX = 0.12, 1.6 -- further than this no arm goes along: it lets go and takes hold again
local REGRIP = 0.3

-- How empty paws are held while nothing is going on. x, y: where the wrist is, 1 is the edge of the picture; far: studs from
-- the eye; finger, thumb, elbow: for the right paw, the left one is its mirror image
type Stance = {
	x: number,
	y: number,
	far: number,
	finger: Vector3,
	thumb: Vector3,
	elbow: Vector3,
	swing: number, -- how much they go along with the steps
	hide: number?, -- so far below while standing still
}
local STANCES: { [string]: Stance } = {
	now = {
		x = 0.6,
		y = -0.83,
		far = 1.14,
		finger = v3(-0.2, 0.5, -0.9),
		thumb = v3(-0.94, 0.12, 0.3),
		elbow = v3(0.26, -0.52, 0.34),
		swing = 1,
	},
	low = {
		x = 0.66,
		y = -1.02,
		far = 1.14,
		finger = v3(-0.12, 0.3, -1),
		thumb = v3(-0.94, 0.2, 0.2),
		elbow = v3(0.2, -0.5, 0.5),
		swing = 1,
	},
	ready = {
		x = 0.42,
		y = -0.84,
		far = 1.2,
		finger = v3(-0.25, 0.25, -1),
		thumb = v3(-0.35, 0.93, 0),
		elbow = v3(0.34, -0.5, 0.5),
		swing = 0.8,
	},
	together = {
		x = 0.12,
		y = -0.92,
		far = 1.1,
		finger = v3(-0.8, 0.3, -0.5),
		thumb = v3(-0.1, 0.95, 0.2),
		elbow = v3(0.6, -0.45, 0.3),
		swing = 0.4,
	},
	sides = {
		x = 0.76,
		y = -1.0,
		far = 1.1,
		finger = v3(-0.08, -0.05, -1),
		thumb = v3(-0.97, 0.15, 0),
		elbow = v3(0.12, -0.34, 0.6),
		swing = 1.8,
	},
	walk = {
		x = 0.62,
		y = -0.95,
		far = 1.14,
		finger = v3(-0.14, 0.3, -1),
		thumb = v3(-0.8, 0.55, 0.1),
		elbow = v3(0.24, -0.5, 0.5),
		swing = 2,
		hide = 0.6,
	},
}

local Paws: any = { kit = nil, item_ = nil, stance = "now" }

type Bit = { part: BasePart, off: Vector3, base: Vector3 }
type Arm = {
	s: number,
	upper: Bit,
	fore: Bit,
	cuff: Bit,
	paw: Bit,
	shut: Bit,
	badge: Bit?, -- the newest one is on the left (Badge)
	closed: number,
	at: Vector3, -- wrist in camera space
	vel: Vector3,
	from: Vector3, -- elbow in camera space
	rot: CFrame, -- paw orientation in camera space
	size: number,
	grip: number, -- where on the rim it holds, turning with the wheel
	hop: { t: number, from: number, to: number }?, -- on the way to another place on the rim
}

type HoldSpec = {
	x: number,
	y: number,
	z: number,
	k: number, -- unscaled Goods model -> camera space scale
	turn: CFrame,
	two: boolean,
	weight: number, -- 1 = light (mug), 2.2 = heavy (extinguisher/parcel)
	rightGrip: Vector3, -- unscaled model-local grip point for right paw
	rightFinger: Vector3, -- model-local finger direction (-Y of paw)
	rightThumb: Vector3, -- model-local thumb direction (-Z of paw)
	leftGrip: Vector3?,
	leftFinger: Vector3?,
	leftThumb: Vector3?,
}

-- Every grip point is in UNSCALED Goods model coordinates (multiplied by `k` at runtime).
local HOLD: { [string]: HoldSpec } = {
	cocoa = {
		x = 0.38,
		y = -0.58,
		z = -1.16,
		k = 0.82,
		turn = ang(0.1, 0.3, 0.04),
		two = false,
		weight = 1.0,
		rightGrip = v3(0.28, 0.17, 0.01),
		rightFinger = v3(-0.42, -0.14, -0.9),
		rightThumb = v3(-0.26, 0.94, -0.22),
	},
	water = {
		x = 0.4,
		y = -0.78,
		z = -1.18,
		k = 0.8,
		turn = ang(0.1, 0.32, 0.04),
		two = false,
		weight = 1.4,
		rightGrip = v3(0.4, 0.36, 0.01), -- the handle
		rightFinger = v3(-0.42, -0.14, -0.9),
		rightThumb = v3(-0.26, 0.94, -0.22),
	},
	candy = {
		x = 0.35,
		y = -0.62,
		z = -1.12,
		k = 0.68,
		turn = ang(0.14, 0.34, 0.06),
		two = false,
		weight = 0.65,
		rightGrip = v3(0.16, 0.14, 0.02),
		rightFinger = v3(-0.42, -0.14, -0.9),
		rightThumb = v3(-0.26, 0.94, -0.22),
	},
	medicine = {
		x = 0.35,
		y = -0.62,
		z = -1.12,
		k = 0.68,
		turn = ang(0.14, 0.34, 0.06),
		two = false,
		weight = 0.65,
		rightGrip = v3(0.17, 0.2, 0.02),
		rightFinger = v3(-0.42, -0.14, -0.9),
		rightThumb = v3(-0.26, 0.94, -0.22),
	},
	bread = {
		x = 0.42,
		y = -0.6,
		z = -1.16,
		k = 0.38,
		turn = ang(0.18, 0.42, 0),
		two = false,
		weight = 0.9,
		rightGrip = v3(0.28, 0.22, 0.06),
		rightFinger = v3(-0.34, -0.12, -0.93),
		rightThumb = v3(-0.24, 0.95, -0.2),
	},
	blanket = {
		x = 0.0,
		y = -0.7,
		z = -1.26,
		k = 0.62,
		turn = ang(0.24, 0.04, 0),
		two = true,
		weight = 1.4,
		rightGrip = v3(0.61, 0.21, 0.04),
		rightFinger = v3(-0.26, -0.08, -0.96),
		rightThumb = v3(-0.34, 0.92, -0.16),
		leftGrip = v3(-0.61, 0.21, 0.04),
		leftFinger = v3(0.26, -0.08, -0.96),
		leftThumb = v3(0.34, 0.92, -0.16),
	},
	wet = {
		x = 0.0,
		y = -0.6,
		z = -1.26,
		k = 0.44,
		turn = ang(0.2, 0.0, 0),
		two = true,
		weight = 1.8,
		rightGrip = v3(0.8, -0.08, 0.06),
		rightFinger = v3(-0.24, -0.1, -0.96),
		rightThumb = v3(-0.3, 0.94, -0.16),
		leftGrip = v3(-0.8, -0.08, 0.06),
		leftFinger = v3(0.24, -0.1, -0.96),
		leftThumb = v3(0.3, 0.94, -0.16),
	},
	extinguisher = {
		x = 0.36,
		y = -1.16,
		z = -1.32,
		k = 0.45,
		turn = ang(0.08, 0.22, 0.04),
		two = false,
		weight = 2.1,
		-- Hold handle cleanly from behind/below so right arm stays in the lower-right half of the screen
		rightGrip = v3(0.06, 1.48, 0.24),
		rightFinger = v3(-0.34, 0.26, -0.9),
		rightThumb = v3(-0.38, 0.9, 0.22),
		-- Left paw socket wraps snugly around the black hose neck just behind the nozzle horn
		leftGrip = v3(-0.41, 0.68, -0.32),
		leftFinger = v3(0.52, -0.18, -0.84),
		leftThumb = v3(0.38, 0.9, -0.22),
	},
	mop = {
		x = 0.42,
		y = -1.16,
		z = -1.34,
		k = 0.36,
		turn = ang(0.46, 0.16, 0.14),
		two = false,
		weight = 1.35,
		rightGrip = v3(0.04, 2.95, 0.02),
		rightFinger = v3(-0.48, -0.2, -0.85),
		rightThumb = v3(-0.35, 0.92, -0.18),
		leftGrip = v3(-0.04, 2.05, 0.02),
		leftFinger = v3(0.48, -0.2, -0.85),
		leftThumb = v3(0.35, 0.92, -0.18),
	},
	part = {
		x = 0.0,
		y = -0.78,
		z = -1.32,
		k = 0.44,
		turn = ang(0.16, 0.1, 0),
		two = true,
		weight = 2.2,
		rightGrip = v3(0.86, 0.56, 0.06),
		rightFinger = v3(-0.2, -0.08, -0.97),
		rightThumb = v3(0, 1, 0),
		leftGrip = v3(-0.86, 0.56, 0.06),
		leftFinger = v3(0.2, -0.08, -0.97),
		leftThumb = v3(0, 1, 0),
	},
	plank = {
		x = 0.06,
		y = -0.68,
		z = -1.3,
		k = 0.28,
		turn = ang(0.1, 1.15, 0),
		two = true,
		weight = 1.9,
		rightGrip = v3(0.55, 0.12, 0.32),
		rightFinger = v3(-0.2, -0.05, -0.98),
		rightThumb = v3(0, 1, 0),
		leftGrip = v3(-0.55, 0.12, -0.32),
		leftFinger = v3(0.2, -0.05, -0.98),
		leftThumb = v3(0, 1, 0),
	},
	can = {
		x = 0.42,
		y = -0.84,
		z = -1.24,
		k = 0.42,
		turn = ang(0.08, 0.28, 0),
		two = false,
		weight = 1.7,
		rightGrip = v3(0.08, 0.85, 0.08),
		rightFinger = v3(-0.2, -0.08, -0.97),
		rightThumb = v3(0, 1, 0),
	},
}
-- open, so that one sees the twelve pencils; the lid with the pad stands towards the road
HOLD.case = {
	x = 0.0,
	y = -0.72,
	z = -1.34,
	k = 0.56,
	turn = ang(0.42, pi, 0),
	two = true,
	weight = 1.3,
	rightGrip = v3(-0.63, 0.08, 0.05),
	rightFinger = v3(0.26, -0.08, 0.96),
	rightThumb = v3(0.34, 0.92, 0.16),
	leftGrip = v3(0.63, 0.08, 0.05),
	leftFinger = v3(-0.26, -0.08, 0.96),
	leftThumb = v3(-0.34, 0.92, 0.16),
}
HOLD.pencil = {
	x = 0.34,
	y = -0.5,
	z = -1.12,
	k = 0.62,
	turn = ang(0.1, 0.3, 0.1),
	two = false,
	weight = 0.6,
	rightGrip = v3(0.05, 0.3, 0.16),
	rightFinger = v3(-0.42, -0.14, -0.9),
	rightThumb = v3(-0.26, 0.94, -0.22),
}
HOLD.picture = {
	x = 0.0,
	y = -0.5,
	z = -1.3,
	k = 0.72,
	turn = ang(-0.5, pi, 0),
	two = true,
	weight = 0.6,
	rightGrip = v3(-0.42, -0.2, 0.02),
	rightFinger = v3(0.26, 0.2, 0.94),
	rightThumb = v3(0.3, 0.92, -0.2),
	leftGrip = v3(0.42, -0.2, 0.02),
	leftFinger = v3(-0.26, 0.2, 0.94),
	leftThumb = v3(-0.3, 0.92, -0.2),
}
HOLD.broom = HOLD.mop
HOLD.kidmug = {
	x = 0.38,
	y = -0.6,
	z = -1.16,
	k = 0.66,
	turn = ang(0.1, 0.3, 0.04),
	two = false,
	weight = 0.8,
	rightGrip = v3(0.31, 0.26, 0.01),
	rightFinger = v3(-0.42, -0.14, -0.9),
	rightThumb = v3(-0.26, 0.94, -0.22),
}
HOLD.lunchbox = {
	x = 0,
	y = -0.66,
	z = -1.28,
	k = 0.55,
	turn = ang(0.18, 0, 0),
	two = true,
	weight = 1.2,
	rightGrip = v3(0.56, 0.3, 0.04),
	rightFinger = v3(-0.26, -0.08, -0.96),
	rightThumb = v3(-0.34, 0.92, -0.16),
	leftGrip = v3(-0.56, 0.3, 0.04),
	leftFinger = v3(0.26, -0.08, -0.96),
	leftThumb = v3(0.34, 0.92, -0.16),
}
HOLD.cork = HOLD.bread
HOLD.rag = table.clone(HOLD.bread)
HOLD.nozzle = HOLD.can
Paws.HOLD = HOLD -- for a look at it without Studio (scripts/outside/drawing)
for home in Town.HOMES do
	HOLD["bag_" .. home] = {
		x = 0.0,
		y = -0.49,
		z = -1.3,
		k = 0.55,
		turn = ang(0.1, 0, 0),
		two = true,
		weight = 1.4,
		rightGrip = v3(0.46, 0.3, 0.04),
		rightFinger = v3(-0.26, -0.08, -0.96),
		rightThumb = v3(-0.34, 0.92, -0.16),
		leftGrip = v3(-0.46, 0.3, 0.04),
		leftFinger = v3(0.26, -0.08, -0.96),
		leftThumb = v3(0.34, 0.92, -0.16),
	}
end

-- the kids' own things: like a school bag, low enough that the shelf and the kid stay in sight. x, y: where a paw holds it
for what, o in
	{
		kite = { k = 0.24, x = 0.5, y = 0.9, low = -0.75 },
		ring = { k = 0.24, x = 0.98, y = 0.9, low = -0.75 },
		pack = { k = 0.23, x = 0.8, y = 0.7, low = -0.75 },
		teddy = { k = 0.36, x = 0.36, y = 0.42, low = -0.62 },
		satchel = { k = 0.55, x = 0.46, y = 0.3, low = -0.49 },
	} :: { [string]: { k: number, x: number, y: number, low: number } }
do
	for home in Town.HOMES do
		local spec = table.clone(HOLD["bag_" .. home])
		spec.k = o.k
		spec.y = o.low
		spec.weight = if what == "pack" then 2 else 1.4
		spec.rightGrip, spec.leftGrip = v3(o.x, o.y, 0.04), v3(-o.x, o.y, 0.04)
		HOLD[what .. "_" .. home] = spec
	end
end

type TimedAction = {
	kind: string, -- "reach" | "grab" | "pour" | "blind_shut" | "blind_open" | "give" | "up"
	at: Vector3?,
	dir: number, -- +1 or -1 sweep direction
	t: number,
	startDur: number,
	holdDur: number,
	releaseDur: number,
	two: boolean,
}

local arms: { Arm }? = nil
local model: Model? = nil
local worn: string? = nil
local making = false
local me = {
	k = 100,
	top = 100,
	shown = 100,
	round = false,
	drive = 0,
	steer = 0,
	open = false,
	outside = 0,
	turn = 0,
	calm = 0,
	honk = 0,
}
local item: string? = nil
local how: HoldSpec? = nil
local held: Model? = nil
local smallPaw: Model? = nil
local smallPawKind: string? = nil
local smallPawColor: Color3? = nil
local leftPaw: Model? = nil -- the second kid, or one that walks on my left
local rightFree = false -- ... and then nothing is in the right one
local rag: Model? = nil
local ragLoading = false
local wish = 0
local job: string? = nil
local spraying = false
local extCharge = 1.0
local extSputter = 0
local seen = 0
local sorry = 0
local flinch = 0
local pointing = 0
local workAt: Vector3? = nil
local activeAction: TimedAction? = nil
local time, walkT, walk = 0, 0, 0
local lastAt: Vector3? = nil
local lastLook: CFrame? = nil
local lagX, lagY = 0, 0

-- Smooth item physics: weight, landing kick, follow-through
local itemOff = Vector3.zero
local itemVel = Vector3.zero
local sprayBlend = 0
local wipeBlend = 0
local helpBlend = 0
local drinkBlend = 0
local workBlend = 0
local lastNozzleCF: CFrame? = nil

-- ---------------------------------------------------------------- building the sleeves and paws
local function bit(template: MeshPart?, parent: Instance, k: number, color: Color3?): Bit
	local part: BasePart = if template then template:Clone() else Instance.new("Part")
	if not template then
		part.Transparency = 1
	elseif color then
		part.Color = color
	end
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.CFrame = cf(0, -400, 0)
	part.Parent = parent
	return { part = part, off = ((part:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * k, base = part.Size * k }
end

local function mine(): (string, number, number)
	local kit = Paws.kit
	local state = kit and kit.state()
	if state then
		for _, m in state.crew do
			if m.user == kit.me.UserId then
				return m.animal, m.stripe, m.badge or 0
			end
		end
	end
	return "bear", 1, 0
end
Paws.mine = mine

local function dress()
	local animal, stripe, badge = mine()
	local key = animal .. stripe .. "/" .. badge
	if key == worn or making or not Paws.kit then
		return
	end
	making = true
	task.spawn(function()
		local ok, err = pcall(function()
			local name = if Animals.SPEC[animal] then animal else "bear"
			local set, coat = Animals.get(name), Coat.get()
			local m = Instance.new("Model")
			m.Name = "MyPaws"
			local band = Art.STRIPES[stripe] or Art.STRIPES[1]
			local list: { Arm } = {}
			for i, s in { -1, 1 } do
				list[i] = {
					s = s,
					upper = bit(coat.upper, m, Figure.THICK),
					fore = bit(coat.fore, m, Figure.THICK),
					cuff = bit(coat.cuff, m, Figure.THICK, band),
					paw = bit(if s > 0 then set.right else set.left, m, Animals.SPEC[name].paw),
					shut = bit(if s > 0 then set.rightShut else set.leftShut, m, Animals.SPEC[name].paw),
					closed = 0,
					at = v3(s * 0.6, -1.1, -1.0),
					vel = Vector3.zero,
					from = v3(s * 0.9, -1.5, -0.5),
					rot = CFrame.identity,
					size = SIZE,
					grip = s * GRIP_HOME,
					hop = nil,
				}
			end
			for _, slot in Badge.slots(badge) do
				local template = if slot.arm == "fore" then Badge.get(slot.n) else nil
				if template then
					list[if slot.side < 0 then 1 else 2].badge = bit(template, m, 1)
				end
			end
			m.Parent = Paws.kit.parent
			if model then
				model:Destroy()
			end
			model, arms = m, list
		end)
		if not ok then
			warn("[Crew] paws: " .. tostring(err))
		end
		worn, making = key, false
	end)
end

-- Builds a cute small animal/fake paw held in your right paw when leading a kid or fake by the hand
local KIND_PAW: { [string]: Color3 } = {
	hare = Color3.fromRGB(234, 218, 198),
	fox = Color3.fromRGB(246, 244, 240),
	hedgehog = Color3.fromRGB(168, 128, 96),
	duckling = Color3.fromRGB(244, 210, 96),
	cat = Color3.fromRGB(233, 183, 119),
	mouse = Color3.fromRGB(189, 180, 182),
	owl = Color3.fromRGB(154, 144, 174),
	cow = Color3.fromRGB(185, 121, 79),
	frog = Color3.fromRGB(147, 191, 110),
	goldfish = Color3.fromRGB(242, 145, 74),
	pufferfish = Color3.fromRGB(235, 198, 108),
	seahorse = Color3.fromRGB(183, 155, 220),
	shark = Color3.fromRGB(164, 151, 198),
	alien = Color3.fromRGB(142, 224, 126),
}
local function buildSmallPaw(parent: Instance, color: Color3, isFake: boolean, left: boolean?): Model
	local s = if left then -1 else 1
	local m = Instance.new("Model")
	m.Name = "HeldSmallPaw"
	local cuffCol = if isFake then Color3.fromRGB(94, 186, 102) else Color3.fromRGB(204, 118, 92)
	local padCol = color:Lerp(Color3.fromRGB(255, 224, 224), if isFake then 0.08 else 0.28)
	local function addPart(name: string, shape: Enum.PartType, size: Vector3, col: Color3, offset: CFrame): Part
		local p = Instance.new("Part")
		p.Name, p.Shape, p.Size, p.Color = name, shape, size, col
		Surface.put(p, "plain")
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.CFrame = offset
		p.Parent = m
		return p
	end
	-- Compact NEAR-scaled small paw tucked gently inside your right paw, with little arm going down-right
	local palm = addPart("Palm", Enum.PartType.Ball, v3(0.11, 0.09, 0.12), color, CFrame.identity)
	m.PrimaryPart = palm
	for i = -1, 1 do
		addPart("Toe" .. i, Enum.PartType.Ball, v3(0.044, 0.042, 0.048), padCol, cf(-0.045 * s, 0.015, i * 0.032))
	end
	-- Little furry wrist & colored cuff angling down-right toward the small kid walking beside your right hip
	addPart(
		"Wrist",
		Enum.PartType.Cylinder,
		v3(0.18, 0.072, 0.072),
		color,
		cf(0.09 * s, -0.075, 0.02) * ang(0, -0.2 * s, -0.78 * s)
	)
	addPart(
		"Sleeve",
		Enum.PartType.Cylinder,
		v3(0.22, 0.098, 0.098),
		cuffCol,
		cf(0.2 * s, -0.17, 0.045) * ang(0, -0.2 * s, -0.78 * s)
	)
	m.Parent = parent
	return m
end
local function dropLeft()
	if leftPaw then
		leftPaw:Destroy()
		leftPaw = nil
	end
	rightFree = false
end
-- whose paw is in my right one, and whose in my left one, each with its own fur
function Paws.handSides(right: string?, left: string?, rightFur: Color3?, leftFur: Color3?)
	dropLeft()
	Paws.handHold(right, rightFur)
	rightFree = right == nil and left ~= nil
	if left and Paws.kit then
		leftPaw = buildSmallPaw(Paws.kit.parent, leftFur or KIND_PAW[left] or KIND_PAW.hare, false, true)
	end
end
function Paws.handHold(kind: string?, color: Color3?)
	smallPawKind = kind
	smallPawColor = color
	if smallPaw then
		smallPaw:Destroy()
		smallPaw = nil
	end
	if kind and Paws.kit then
		local isFake = kind == "alien"
		local col = color or KIND_PAW[kind] or KIND_PAW.hare
		smallPaw = buildSmallPaw(Paws.kit.parent, col, isFake)
	end
end

-- Ensure the bus wiping cloth exists for bare-handed puddle wiping
local function ensureRag()
	if rag or ragLoading or not Paws.kit then
		return
	end
	ragLoading = true
	task.spawn(function()
		local ok, m = pcall(Goods.thing, "rag")
		if ok and m and Paws.kit then
			pcall(m.ScaleTo, m, 0.78 * NEAR)
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
				end
			end
			m:PivotTo(cf(0, -400, 0))
			m.Parent = Paws.kit.parent
			rag = m
		end
		ragLoading = false
	end)
end

-- ---------------------------------------------------------------- the hood, seen from inside
local gui: ScreenGui? = nil
local hood: ImageLabel? = nil
local open = 3.2
local openV = 0
local function hoodPicture(): Content?
	return Art.once("hood", function()
		local w, h = 384, 216
		return Paint.image(w, h, function(px: number, py: number)
			local x, y = (px - w / 2) / (w / 2), (py - h / 2) / (h / 2)
			local a = math.atan2(y, x)
			local wave = sin(a * 14 + sin(a * 3) * 1.4)
			local r = ((abs(x) / 0.44) ^ 2.3 + (abs(y) / 0.56) ^ 2.3) ^ (1 / 2.3)
			local d = r - 1 - wave * 0.022
			if d < 0 then
				return 0.1, 0.05, 0.04, 0.5 * Paint.smooth(-0.24, 0, d) ^ 2
			end
			local rim = Paint.smooth(0.2, 0.17, d)
			local round = math.sqrt(math.max(0, 1 - ((d - 0.09) / 0.1) ^ 2))
			local fold = 0.5 + 0.5 * wave
			local deep = clamp(1 - (d - 0.18) * 0.62, 0.2, 1)
			local lining = (0.5 + 0.5 * fold) * deep
			local cr, cg, cb = 0.82 * lining, 0.47 * lining, 0.15 * lining
			local lit = 0.52 + 0.5 * round * (0.8 - y * 0.25)
			cr, cg, cb = cr + (0.99 * lit - cr) * rim, cg + (0.76 * lit - cg) * rim, cb + (0.2 * lit - cb) * rim
			local cord = Paint.smooth(0.04, 0.014, abs(d - 0.215)) * (0.76 + 0.24 * sin(a * 48))
			cr, cg, cb = cr + (0.96 - cr) * cord, cg + (0.88 - cg) * cord, cb + (0.72 - cb) * cord
			local seam = Paint.smooth(0.022, 0.006, abs(d - 0.06)) * Paint.smooth(-0.3, 0.1, sin(a * 40))
			cr, cg, cb = cr + (1 - cr) * seam * 0.6, cg + (0.94 - cg) * seam * 0.6, cb + (0.78 - cb) * seam * 0.6
			return cr, cg, cb, 0.5 + 0.5 * Paint.smooth(0, 0.035, d)
		end)
	end)
end

local function makeHood()
	local g = Instance.new("ScreenGui")
	g.Name, g.IgnoreGuiInset, g.ResetOnSpawn, g.DisplayOrder, g.Enabled = "Hood", true, false, 1, false
	g.ScreenInsets = Enum.ScreenInsets.None
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(3, 3)
	label.Parent = g
	gui, hood = g, label
	local home = Paws.kit.me:FindFirstChildOfClass("PlayerGui")
	g.Parent = home
	task.spawn(function()
		(label :: any).ImageContent = hoodPicture()
	end)
end

-- ---------------------------------------------------------------- public API called by Ride & Crew
function Paws.action(kind: string, at: Vector3?, dir: number?)
	local startDur, holdDur, releaseDur, two = 0.17, 0.14, 0.32, false
	if kind == "grab" then
		startDur, holdDur, releaseDur = 0.14, 0.18, 0.34
	elseif kind == "pour" then
		startDur, holdDur, releaseDur = 0.2, 0.36, 0.34
	elseif kind == "blind_shut" or kind == "blind_open" then
		startDur, holdDur, releaseDur = 0.18, 0.36, 0.34
	elseif kind == "give" then
		startDur, holdDur, releaseDur = 0.17, 0.2, 0.36
		two = item == "blanket" or item == "wet" or item == "kid" or item == "part"
	elseif kind == "up" then
		-- onto a shelf or down from it: both paws over the head
		startDur, holdDur, releaseDur, two = 0.2, 0.3, 0.34, true
	elseif kind == "reach" then
		startDur, holdDur, releaseDur = 0.17, 0.16, 0.32
	end
	activeAction = {
		kind = kind,
		at = at,
		dir = dir or (if kind == "blind_shut" then -1 else 1),
		t = 0,
		startDur = startDur,
		holdDur = holdDur,
		releaseDur = releaseDur,
		two = two,
	}
end

function Paws.item(new: string?)
	local previous = item
	item = new
	wish += 1
	local mineNow = wish
	if held then
		held:Destroy()
		held = nil
	end
	if new ~= "extinguisher" then
		spraying = false
		lastNozzleCF = nil
	end
	if new ~= "kid" then
		dropLeft()
	end
	if new ~= "kid" and new ~= "alien" and smallPaw then
		smallPaw:Destroy()
		smallPaw = nil
		smallPawKind = nil
	elseif (new == "kid" or new == "alien") and not smallPaw and Paws.kit then
		local kind = if new == "alien" then "alien" else (smallPawKind or "hare")
		local col = if new == "alien" then KIND_PAW.alien else (smallPawColor or KIND_PAW[kind] or KIND_PAW.hare)
		smallPaw = buildSmallPaw(Paws.kit.parent, col, new == "alien")
	end
	how = if new then HOLD[new] or HOLD[string.match(new, "^%l+") or ""] else nil

	if new and not previous then
		-- Weighty landing kick when an item lands in the paw!
		local w = if how then how.weight else 1.2
		itemOff = v3(0.06, -0.22 * math.sqrt(w), -0.18)
		itemVel = v3(-0.3, -1.9 * math.sqrt(w), 1.4)
		if arms then
			for _, a in arms do
				if a.s > 0 or (how and how.two) or new == "alien" or new == "kid" then
					a.vel += v3(0, -1.6 * math.sqrt(w), 0.9)
				end
			end
		end
	elseif previous and not new then
		-- Crisp release follow-through when letting go of an item
		if not activeAction then
			Paws.action("give", nil, 1)
		end
		if arms then
			for _, a in arms do
				a.vel += v3(a.s * 0.4, 0.8, -0.6)
			end
		end
	end

	if not new or not how or not Paws.kit then
		return
	end
	task.spawn(function()
		local make: any = Paws.item_
		local m: Model? = if make then (make :: any)(Paws.kit, new) else nil
		if not m then
			return
		end
		if wish ~= mineNow then
			m:Destroy()
			return
		end
		pcall(m.ScaleTo, m, (how :: HoldSpec).k * NEAR)
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
			end
		end
		if new == "extinguisher" then
			Goods.setCharge(m, extCharge)
		end
		m.Parent = Paws.kit.parent
		held = m
	end)
end

function Paws.charge(k: number)
	extCharge = clamp(k, 0, 1)
	if held and item == "extinguisher" then
		Goods.setCharge(held, extCharge)
	end
end

function Paws.spray(on: boolean)
	if on and extCharge <= 0.03 then
		spraying = false
		extSputter = 0.25
		return
	end
	if on and not spraying then
		-- Small recoil impulse on spray start
		itemVel += v3(0, 0.65, 1.35)
	elseif not on and spraying then
		-- Follow-through settle on spray release
		itemVel += v3(0, -0.85, -0.55)
	end
	spraying = on
end

function Paws.nozzleCFrame(): CFrame?
	return lastNozzleCF
end

function Paws.work(a: any, b: any?)
	local new = if a == Paws then b else a
	local nextJob = if type(new) == "string" then new else nil
	if nextJob ~= job then
		-- Release kick when stopping a held job
		if job and not nextJob and arms then
			local prevKind = string.match(job, "^%a+")
			if prevKind == "up" then
				for _, arm in arms do
					arm.vel += v3(arm.s * 2.2, 1.4, 1.8)
				end
			elseif prevKind == "mess" then
				for _, arm in arms do
					arm.vel += v3(0, 1.6, 0.5)
				end
			end
		end
		job = nextJob
		if job and string.match(job, "^%a+") == "mess" and (not item or item == "rag") then
			ensureRag()
		end
		-- Who lays planks over the mud carries a plank in both paws
		local state = Paws.kit and Paws.kit.state()
		local planks = job == "work" and state ~= nil and state.work ~= nil and state.work.id == "mud"
		if planks and not item then
			Paws.item("plank")
		elseif not planks and item == "plank" then
			Paws.item(nil)
		end
	end
end

function Paws.wheel(steer: number, _: boolean?)
	me.steer = steer
end
-- 0 to 1: the picture is somewhere outside. They sink out of it, with what they hold
function Paws.outside(k: number)
	me.outside = k
end
function Paws.arms(on: boolean)
	me.open = on
end
function Paws.courage(k: number, top: number)
	if k <= me.k - 12 then
		flinch = 1
	end
	if math.abs(k - me.k) >= 4 then
		seen = 2.6
	end
	me.k, me.top = k, top
end
function Paws.curl(on: boolean)
	me.round = on
	openV = if on then -14 else 12
end
function Paws.sticky(a: any, b: any?)
	sorry = tonumber(if a == Paws then b else a) or 0
end
function Paws.reach(at: Vector3, _: number?)
	Paws.action("reach", at, 1)
end
function Paws.workAt(at: Vector3?)
	workAt = at
end
function Paws.horn()
	me.honk = 0.42
end
function Paws.point()
	pointing = 0.85
end

-- ---------------------------------------------------------------- helper math
local parts: { BasePart }, frames: { CFrame } = {}, {}
local function place(b: Bit, at: CFrame, k: number, stretch: number?)
	local size = b.base * k
	if stretch then
		size *= v3(1, stretch, 1)
	end
	if (b.part.Size - size).Magnitude > 0.0015 then
		b.part.Size = size
	end
	table.insert(parts, b.part)
	table.insert(frames, at * cf(b.off * k * v3(1, stretch or 1, 1)))
end

-- Builds exact paw orientation in camera space so fingers point along `fingerDir` (-Y) and thumb along `thumbDir` (-Z).
local function pawMatrix(fingerDir: Vector3, thumbDir: Vector3): CFrame
	local yAxis = -fingerDir.Unit
	local zRaw = -(thumbDir - yAxis * thumbDir:Dot(yAxis))
	local zAxis = if zRaw.Magnitude > 1e-4 then zRaw.Unit else Vector3.zAxis
	local xAxis = yAxis:Cross(zAxis).Unit
	zAxis = xAxis:Cross(yAxis).Unit
	return CFrame.fromMatrix(Vector3.zero, xAxis, yAxis, zAxis)
end

-- Computes exact wrist position in camera space so the paw's grip cavity sits directly on `gripPos`.
local function wristForGrip(gripPos: Vector3, rot: CFrame, s: number, pawScale: number): Vector3
	local localHold = v3(s * Animals.HOLD.X, Animals.HOLD.Y, Animals.HOLD.Z) * pawScale
	return gripPos - rot:VectorToWorldSpace(localHold)
end

local function smoothstep(t: number): number
	local c = clamp(t, 0, 1)
	return c * c * (3 - 2 * c)
end

local function stepHood(dt: number)
	if not Paws.kit then
		return
	end
	if not gui then
		makeHood()
	end
	local fear = clamp((40 - me.k) / 40, 0, 1)
	local to = if me.round then 1.06 elseif me.k < 40 then 2.62 - 0.46 * fear else 3.3
	openV += ((to - open) * (if me.round then 210 else 60) - openV * (if me.round then 17 else 11)) * dt
	open = clamp(open + openV * dt, 0.7, 3.6)
	local g, label = gui, hood
	if g and label then
		g.Enabled = open < 2.9
		local breath = if me.round or me.k < 40 then sin(time * 2.4) * 0.012 else 0
		local shake = if me.round or me.k < 40 then sin(time * 43) * 0.0016 * (0.4 + fear) else 0
		label.Size = UDim2.fromScale(open * (1 + breath), open * (1 - breath))
		label.Position = UDim2.fromScale(0.5 + shake, 0.5 + sin(time * 1.2) * 0.006)
	end
end

-- ---------------------------------------------------------------- per-frame solver
function Paws.step(camera: Camera, dt: number)
	if dt <= 0 then
		return
	end
	dt = math.min(dt, 0.05)
	time += dt
	stepHood(dt)
	dress()
	local both, m = arms, model

	local cam = camera.CFrame
	local tall = math.tan(math.rad(camera.FieldOfView) / 2)
	local view = camera.ViewportSize
	-- Keep paws framed cleanly on narrow/wide phone viewports (844x390) as well as 1600x900 desktop
	local wide = tall * math.min(view.X / math.max(view.Y, 1), 1.92)

	-- Footstep & camera-turn inertia
	local at = cam.Position
	local moved = if lastAt then ((at - lastAt) * v3(1, 0, 1)).Magnitude else 0
	lastAt = at
	if moved < 3 then
		walkT += moved / 3.6 * pi
	end
	walk += (clamp(moved / math.max(dt, 1e-3) / 13, 0, 1) - walk) * (1 - exp(-dt * 9))
	if lastLook then
		local rx, ry = lastLook:ToObjectSpace(cam):ToOrientation()
		lagX = clamp(lagX + ry * 0.45, -0.18, 0.18)
		lagY = clamp(lagY + rx * 0.42, -0.15, 0.15)
	end
	lastLook = cam
	lagX *= exp(-dt * 10)
	lagY *= exp(-dt * 10)

	flinch = math.max(0, flinch - dt * 1.6)
	pointing = math.max(0, pointing - dt)
	seen = math.max(0, seen - dt)
	sorry = math.max(0, sorry - dt)
	extSputter = math.max(0, extSputter - dt)

	-- Advance timed 3-phase action
	local act = activeAction
	if act then
		act.t += dt
		local total = act.startDur + act.holdDur + act.releaseDur
		if act.t >= total then
			activeAction = nil
			act = nil
		end
	end

	local kit = Paws.kit
	local state = kit and kit.state()
	local driving = state ~= nil and state.driver == kit.me.UserId and not me.round
	local wheel = kit and kit.bus and kit.bus.inside and kit.bus.inside.wheel
	local seat = BusPlan.DRIVER.Position
	local sits = v3(cam.X - seat.X, 0, cam.Z - seat.Z).Magnitude < 1.9
	me.drive += ((if driving and wheel and sits then 1 else 0) - me.drive) * (1 - exp(-dt * (if sits then 8 else 30)))

	local shake = if me.k < 40 then 0.01 * (1 - me.k / 60) else 0
	local g = NEAR + (1 - NEAR) * me.drive
	local function world(atCF: CFrame): CFrame
		return cam * (atCF.Rotation + atCF.Position * g + v3(0, -6 * me.outside, 0))
	end
	local function spot(x: number, y: number, far: number): Vector3
		return v3(x * wide * far, y * tall * far, -far)
	end

	local kind = if job then string.match(job, "^%a+") else nil
	local isSpraying = item == "extinguisher" and (spraying or kind == "fire") and extCharge > 0.02
	local isWiping = kind == "mess"
	local isHelping = kind == "up"
	local isDrinking = kind == "drink" and item == "cocoa"
	local isWorking = kind ~= nil and not isWiping and not isHelping and not isDrinking and kind ~= "fire"

	-- Smooth start/release envelopes for continuous held actions
	sprayBlend += ((if isSpraying then 1 else 0) - sprayBlend) * (1 - exp(-dt * (if isSpraying then 14 else 9)))
	wipeBlend += ((if isWiping then 1 else 0) - wipeBlend) * (1 - exp(-dt * (if isWiping then 13 else 9)))
	helpBlend += ((if isHelping then 1 else 0) - helpBlend) * (1 - exp(-dt * (if isHelping then 12 else 9)))
	drinkBlend += ((if isDrinking then 1 else 0) - drinkBlend) * (1 - exp(-dt * 9))
	workBlend += ((if isWorking then 1 else 0) - workBlend) * (1 - exp(-dt * 11))

	-- Spring-damped item impulse (landing kick, weight, recoil)
	-- the cloth: at work it is the one of the bare paws, flat under them
	local wipesCloth = item == "rag" and wipeBlend > 0.12
	local h = if held and not wipesCloth then how else nil
	local weight = if h then h.weight else 1.2
	local itemStiff = 190 / math.sqrt(weight)
	local itemDamp = 2 * math.sqrt(itemStiff) * 0.78
	for _ = 1, 2 do
		local sub = dt / 2
		itemVel += (-itemOff * itemStiff - itemVel * itemDamp) * sub
		itemOff += itemVel * sub
	end

	-- Compute held item CFrame in camera space FIRST so gripping paws lock to exact sockets
	local thingCF: CFrame? = nil
	if h then
		local bx, by, bz = h.x, h.y, -h.z
		local extraTurn = CFrame.identity
		if item == "extinguisher" then
			-- Keep the entire extinguisher and both arms cleanly in the lower half of the screen while spraying
			bx = bx + (0.2 - bx) * sprayBlend
			by = by + (-1.04 - by) * sprayBlend
			bz = bz + (1.32 - bz) * sprayBlend
			local recoilZ = sprayBlend * (0.06 + sin(time * 38) * 0.012)
			local rattleX = sprayBlend * sin(time * 43) * 0.008 + (if extSputter > 0 then sin(time * 55) * 0.025 else 0)
			local rattleY = sprayBlend * cos(time * 35) * 0.007
			bx += rattleX
			by += rattleY
			bz -= recoilZ
			extraTurn = ang(sprayBlend * 0.1, -sprayBlend * 0.16, -sprayBlend * 0.02)
		elseif item == "cocoa" and drinkBlend > 0.01 then
			bx = bx + (0.04 - bx) * drinkBlend
			by = by + (-0.36 - by) * drinkBlend
			bz = bz + (1.06 - bz) * drinkBlend
			local sip = 0.5 + 0.5 * sin(time * 3.2)
			extraTurn = ang(-drinkBlend * (0.32 + 0.18 * sip), drinkBlend * 0.22, drinkBlend * 0.08)
		elseif (item == "mop" or item == "broom") and wipeBlend > 0.01 then
			local sweep = sin(time * 7.2)
			local arc = cos(time * 7.2)
			bx = bx + (sweep * 0.24 - bx) * wipeBlend
			by = by + (-0.5 + abs(arc) * 0.04 - by) * wipeBlend
			bz = bz + (1.56 - arc * 0.08 - bz) * wipeBlend
			extraTurn = ang(wipeBlend * 0.44, -wipeBlend * 0.14, wipeBlend * (sweep * 0.22 - 0.14))
		elseif item == "plank" then
			local push = 0.5 + 0.5 * sin(time * 5.2)
			by += 0.06 - push * 0.12
			extraTurn = ang(-0.12 * push, 0, 0)
		end

		local bobX = sin(walkT) * 0.024 * walk - lagX * 0.42 * math.sqrt(weight)
		local bobY = -abs(cos(walkT)) * 0.03 * walk + lagY * 0.42 * math.sqrt(weight) + sin(time * 1.6) * 0.008
		local basePos = spot(bx, by, bz) + v3(bobX, bobY, 0) + itemOff
		local swayRot = ang(lagY * 0.45 + itemOff.Y * 0.5, lagX * 0.55 - itemOff.X * 0.4, sin(walkT) * 0.035 * walk)
		thingCF = cf(basePos) * swayRot * h.turn * extraTurn
	end

	-- Bare-handed wiping rag CFrame (shown only when wiping a puddle without a mop, never during help-up)
	if isHelping then
		wipeBlend = 0
	end
	local ragCF: CFrame? = nil
	if not h and not isHelping and wipeBlend > 0.12 then
		ensureRag()
		local sweep = sin(time * 7.8)
		local depth = cos(time * 7.8)
		local rx = -0.02 + sweep * 0.2
		local ry = -0.22 + (1 - wipeBlend) * -0.48 + abs(depth) * 0.025
		local rz = 1.56 - depth * 0.07
		ragCF = cf(spot(rx, ry, rz)) * ang(0.62, sweep * 0.22, -sweep * 0.08)
	end

	-- Position held item & rag even while paws are still baking on frame 1
	if thingCF and held then
		held:PivotTo(world(thingCF))
		if item == "extinguisher" then
			Goods.setCharge(held, extCharge)
			local tip = held:FindFirstChild("NozzleTip") :: BasePart?
			if tip then
				lastNozzleCF = tip.CFrame
			end
		end
	else
		lastNozzleCF = nil
		if held and wipesCloth then
			held:PivotTo(cf(0, -400, 0))
		end
	end

	if rag then
		if ragCF then
			rag:PivotTo(world(ragCF))
		else
			rag:PivotTo(cf(0, -400, 0))
		end
	end

	if not both or not m then
		return
	end

	table.clear(parts)
	table.clear(frames)

	local animalName = mine()
	local pawScaleSpec = (Animals.SPEC[animalName] or Animals.SPEC.bear).paw

	-- the wheel as it stands in the picture, not the key that is pressed
	local before = me.turn
	me.turn = (kit and kit.bus and tonumber(kit.bus.steer) or me.steer) * TURN
	local spin = abs(me.turn - before) / math.max(dt, 1e-3)
	me.calm = if spin < 0.25 and abs(me.turn) < 0.16 then me.calm + dt else 0
	me.honk = math.max(0, me.honk - dt)
	local reachK = 0
	if act then
		local done = act.t - act.startDur - act.holdDur
		reachK = if act.t < act.startDur
			then smoothstep(act.t / act.startDur)
			else 1 - smoothstep(done / math.max(act.releaseDur, 1e-3))
	end
	for i, a in both do
		local s = a.s
		if me.drive < 0.1 then
			a.grip, a.hop = s * GRIP_HOME - me.turn, nil
		elseif a.hop then
			a.hop.t += dt / REGRIP
			if a.hop.t >= 1 then
				a.grip, a.hop = a.hop.to - me.turn, nil
			end
		else
			local out = s * (a.grip + me.turn)
			local other = both[3 - i].hop
			local wish_: number? = nil
			if out > GRIP_MAX and (not other or out > GRIP_MAX + 0.4) then
				wish_ = 0.5
			elseif out < GRIP_MIN and (not other or out < GRIP_MIN - 0.4) then
				wish_ = 1.5
			elseif me.calm > 0.45 and not other then
				-- straight on again: back to ten to two, and on a long straight the right one rests lower down
				local rest = if s > 0 and me.calm > 7 then GRIP_LOW else GRIP_HOME
				if abs(out - rest) > 0.16 then
					wish_ = rest
				end
			end
			if wish_ then
				a.hop = { t = 0, from = a.grip + me.turn, to = s * wish_ }
			end
		end
	end

	for _, a in both do
		local s = a.s
		-- 1. At rest: out of the lower corners, relaxed, the back of the paw to the eye
		local phase = if s < 0 then 0.6 else 0
		local breath = sin(time * 1.55 + phase)
		local stride = sin(walkT + (if s > 0 then 0 else pi)) * walk
		local st = STANCES[Paws.stance] or STANCES.now
		-- hidden while standing still: comes up with the first steps
		local down = (st.hide or 0) * (1 - walk)
		local restPos = spot(
			s * (st.x + stride * 0.015),
			st.y - down + breath * 0.012 + stride * 0.05 * st.swing - abs(cos(walkT)) * 0.03 * walk,
			st.far + stride * 0.1 * st.swing
		)
		-- now and then the toes move a little, each paw for itself
		local idle = sin(time * 0.43 + phase * 5) * sin(time * 1.9 + phase * 3) * 0.05
		local restFinger = (v3(s * st.finger.X, st.finger.Y, st.finger.Z) + v3(
			-s * idle,
			breath * 0.02 + stride * 0.12,
			0
		)).Unit
		local restThumb = (v3(s * st.thumb.X, st.thumb.Y, st.thumb.Z) + v3(0, 0, idle)).Unit
		local restRot = pawMatrix(restFinger, restThumb)
		local restElbow = restPos + v3(s * st.elbow.X, st.elbow.Y, st.elbow.Z)

		local targetWrist = restPos
		local targetElbow = restElbow
		local targetRot = restRot
		local wantsShut = false
		local lockedToItem = false
		local armSize = SIZE
		local stiff = 210

		-- 2. CARRYING AN ITEM (exact contact socket lock!)
		if thingCF and h then
			local useRight = s > 0
			local useLeft = s < 0
				and (
					h.two
					or (item == "extinguisher" and sprayBlend > 0.25)
					or ((item == "mop" or item == "broom") and wipeBlend > 0.25)
				)
			if useRight then
				local gripPos = thingCF * (h.rightGrip * h.k)
				local fingerDir = thingCF:VectorToWorldSpace(h.rightFinger)
				local thumbDir = thingCF:VectorToWorldSpace(h.rightThumb)
				targetRot = pawMatrix(fingerDir, thumbDir)
				targetWrist = wristForGrip(gripPos, targetRot, s, SIZE * pawScaleSpec)
				targetElbow = targetWrist + v3(s * 0.42, -0.62, 0.36)
				wantsShut = true
				lockedToItem = true
			elseif useLeft and h.leftGrip and h.leftFinger and h.leftThumb then
				local gripPos = thingCF * (h.leftGrip * h.k)
				local fingerDir = thingCF:VectorToWorldSpace(h.leftFinger)
				local thumbDir = thingCF:VectorToWorldSpace(h.leftThumb)
				local blend = if h.two
					then 1
					elseif item == "extinguisher" then smoothstep((sprayBlend - 0.15) / 0.7)
					else smoothstep((wipeBlend - 0.15) / 0.7)
				local leftRot = pawMatrix(fingerDir, thumbDir)
				local leftWrist = wristForGrip(gripPos, leftRot, s, SIZE * pawScaleSpec)
				targetRot = restRot:Lerp(leftRot, blend)
				targetWrist = restPos:Lerp(leftWrist, blend)
				targetElbow = targetWrist + v3(s * 0.42, -0.62, 0.36)
				wantsShut = blend > 0.45
				lockedToItem = blend > 0.92
			end
		elseif item == "alien" or item == "kid" then
			-- Holding hands: a small paw calmly below the middle of the screen, on the side where the kid walks
			if s > 0 and not rightFree or s < 0 and leftPaw then
				local isFake = item == "alien"
				local tugX = if isFake then sin(time * 10.5) * 0.04 else sin(walkT) * 0.018 * walk
				local tugY = if isFake then cos(time * 9) * 0.022 else -abs(cos(walkT)) * 0.018 * walk
				local tugZ = if isFake then sin(time * 8.2) * 0.035 else sin(walkT) * 0.025 * walk
				targetWrist = spot(0.26 * s + tugX, -0.68 + tugY, 1.18 - tugZ * s)
				targetRot = pawMatrix(v3(-0.24 * s, -0.22, -0.94), v3(-0.78 * s, 0.56, -0.22))
				targetElbow = targetWrist + v3(0.42 * s, -0.5, 0.44)
				wantsShut = true
				stiff = 320
			end
		end

		-- 3. BARE-HANDED PUDDLE WIPE (right paw on right edge of large striped cloth right on the puddle, short arm from bottom-right)
		if ragCF and wipeBlend > 0.02 then
			if s > 0 then
				local gripPos = ragCF * v3(0.1, 0.05, 0.06)
				local sweep = sin(time * 7.8)
				local wRot = pawMatrix(v3(-0.72 + sweep * 0.12, 0.12, -0.68), v3(-0.7, 0.12, 0.7))
				local wWrist = wristForGrip(gripPos, wRot, s, SIZE * pawScaleSpec)
				targetWrist = targetWrist:Lerp(wWrist, wipeBlend)
				targetRot = targetRot:Lerp(wRot, wipeBlend)
				targetElbow = targetWrist + v3(0.56, -0.66, 0.22)
				wantsShut = false
				lockedToItem = wipeBlend > 0.7
				stiff = 380
			else
				local bracePos = spot(-0.58, -0.9 + sin(time * 7.8) * 0.02, 1.18)
				targetWrist = targetWrist:Lerp(bracePos, wipeBlend)
				targetElbow = targetWrist + v3(-0.42, -0.58, 0.36)
			end
		end

		-- 4. HELP A FRIEND UP (two paws cleanly spaced apart, gripping hood/shoulders and heaving upward!)
		if helpBlend > 0.02 and not thingCF then
			local heave = 0.5 - 0.5 * cos(time * 4.6) -- rhythmic pull-and-ease cycle
			local spreadX = 0.24 + heave * 0.16 -- ALWAYS separated -> NEVER overlap!
			local pullY = -0.52 + heave * 0.18
			local pullZ = 1.34 - heave * 0.18
			local tensionShake = sin(time * 36 + s) * 0.008 * heave
			local hPos = spot(s * spreadX + tensionShake, pullY, pullZ)
			local hRot = pawMatrix(v3(-s * 0.42, -0.22 + heave * 0.18, -0.88), v3(-s * 0.55, 0.8, -0.22))
			targetWrist = targetWrist:Lerp(hPos, helpBlend)
			targetRot = targetRot:Lerp(hRot, helpBlend)
			targetElbow = targetWrist + v3(s * 0.4, -0.44, 0.5)
			wantsShut = helpBlend > 0.25
			stiff = 340
		end

		-- 5. OPEN ARMS IN DOORWAY (catching kids in storm)
		if me.open and not thingCF and helpBlend < 0.1 then
			targetWrist = spot(s * 0.54, -0.34 + sin(time * 4.2 + s) * 0.025, 1.2)
			targetRot = pawMatrix(v3(-s * 0.24, 0.12, -0.96), v3(0, 1, 0))
			targetElbow = targetWrist + v3(s * 0.36, -0.44, 0.44)
			wantsShut = false
		end

		-- 6. SORRY (both paws up and still: that was a real kid)
		if sorry > 0 and not thingCF then
			targetWrist = spot(s * 0.42, -0.4 + sin(time * 2.2) * 0.008, 1.18)
			targetRot = pawMatrix(v3(-s * 0.22, 0.24, -0.94), v3(-s * 0.4, 0.9, 0))
			targetElbow = targetWrist + v3(s * 0.34, -0.44, 0.46)
			wantsShut = false
		end

		-- 7. POINT GESTURE
		if pointing > 0 and s > 0 and not thingCF then
			local k = smoothstep(math.min(pointing / 0.18, 1)) * smoothstep(math.min((0.85 - pointing) / 0.12, 1))
			local pPos = spot(0.24, -0.34, 1.38)
			local pRot = pawMatrix(v3(-0.18, 0.08, -0.98), v3(0, 1, 0))
			targetWrist = targetWrist:Lerp(pPos, k)
			targetRot = targetRot:Lerp(pRot, k)
			targetElbow = targetWrist + v3(0.32, -0.4, 0.52)
		end

		-- 8. OTHER HELD WORK (saw/trouble, relight lamp, lever, comfort kid, sing)
		if workBlend > 0.02 and kind and not thingCF then
			if kind == "sing" then
				local sway = sin(time * 3.0 + s * 0.9)
				local sPos = spot(s * 0.48, -0.44 + sway * 0.09, 1.18)
				targetWrist = targetWrist:Lerp(sPos, workBlend)
				targetRot = targetRot:Lerp(pawMatrix(v3(-s * 0.2, 0.25, -0.94), v3(0, 1, 0)), workBlend)
				targetElbow = targetWrist + v3(s * 0.34, -0.44, 0.46)
			elseif
				kind == "lamp"
				or kind == "lever"
				or kind == "burner"
				or kind == "sew"
				or kind == "sack"
				or kind == "strap"
			then
				if s > 0 then
					local targetWork = workAt
					local biasX = if targetWork
						then clamp(cam:PointToObjectSpace(targetWork).X * 0.08, -0.14, 0.14)
						else 0
					local lPos = spot(0.24 + biasX, -0.18 + sin(time * 9) * 0.03, 1.24)
					targetWrist = targetWrist:Lerp(lPos, workBlend)
					targetRot = targetRot:Lerp(pawMatrix(v3(-0.22, 0.28, -0.93), v3(-0.2, 0.96, 0.1)), workBlend)
					targetElbow = targetWrist + v3(0.32, -0.46, 0.48)
					wantsShut = workBlend > 0.3
				end
			elseif kind == "kid" or kind == "stay" then
				-- Gentle warm pat with right paw, left paw low and steady
				if s > 0 then
					local pat = abs(sin(time * 4.5))
					local kPos = spot(0.24, -0.46 + pat * 0.09, 1.26)
					targetWrist = targetWrist:Lerp(kPos, workBlend)
					targetRot = targetRot:Lerp(pawMatrix(v3(-0.2, -0.32, -0.92), v3(-0.8, 0.55, 0)), workBlend)
					targetElbow = targetWrist + v3(0.34, -0.4, 0.5)
				end
			else
				-- Two-handed work (saw/bolt/jack): push-pull rhythm, cleanly separated!
				local stroke = sin(time * 5.6)
				local wPos = spot(s * 0.3, -0.48 - stroke * 0.05, 1.24 - stroke * 0.14)
				targetWrist = targetWrist:Lerp(wPos, workBlend)
				targetRot = targetRot:Lerp(pawMatrix(v3(-s * 0.32, -0.12, -0.94), v3(0, 1, 0)), workBlend)
				targetElbow = targetWrist + v3(s * 0.36, -0.42, 0.5)
				wantsShut = workBlend > 0.3
			end
		end

		-- 9. TIMED 3-PHASE ACTIONS (reach, grab, pour, pull blind, give/release)
		if act and me.drive < 0.1 and not lockedToItem and (s > 0 or act.two) then
			local tNow = act.t
			local startK = smoothstep(tNow / act.startDur)
			local holdEnd = act.startDur + act.holdDur
			local holdK = clamp((tNow - act.startDur) / math.max(act.holdDur, 1e-3), 0, 1)
			local relK = clamp((tNow - holdEnd) / math.max(act.releaseDur, 1e-3), 0, 1)
			local env = if tNow < act.startDur then startK elseif tNow < holdEnd then 1 else 1 - smoothstep(relK)
			local inHold = tNow >= act.startDur and tNow < holdEnd

			if act.kind == "pour" then
				-- Reach to brass cocoa tap (below mid-screen) -> grip handle -> crisp downward lever pull -> release!
				local pullDown = smoothstep(holdK * 1.4)
				local ax = 0.12 - pullDown * 0.02
				local ay = -0.12 - pullDown * 0.24
				local az = 1.38 - sin(pullDown * pi) * 0.05
				local aPos = spot(ax, ay, az)
				local aRot = pawMatrix(v3(-0.24, -0.06 - pullDown * 0.34, -0.92), v3(-0.78, 0.58, -0.22))
				targetWrist = targetWrist:Lerp(aPos, env)
				targetRot = targetRot:Lerp(aRot, env)
				targetElbow = targetWrist + v3(0.46, -0.64, 0.34)
				wantsShut = inHold or (tNow >= act.startDur * 0.7 and relK < 0.25)
				stiff = 380
			elseif act.kind == "blind_shut" or act.kind == "blind_open" then
				-- Reach to curtain edge (below mid-screen) -> pinch fold -> smooth horizontal draw -> release!
				local sweep = smoothstep(holdK)
				local startX = if act.kind == "blind_shut" then 0.46 else -0.02
				local endX = if act.kind == "blind_shut" then -0.02 else 0.48
				local ax = startX + (endX - startX) * sweep
				local ay = -0.18 - sin(sweep * pi) * 0.05
				local az = 1.28
				local aPos = spot(ax, ay, az)
				local aRot = pawMatrix(v3(-0.26 + (endX - startX) * 0.18, -0.04, -0.94), v3(-0.72, 0.65, -0.22))
				targetWrist = targetWrist:Lerp(aPos, env)
				targetRot = targetRot:Lerp(aRot, env)
				targetElbow = targetWrist + v3(0.48, -0.66, 0.34)
				wantsShut = inHold or (tNow >= act.startDur * 0.75 and relK < 0.2)
				stiff = 360
			elseif act.kind == "grab" then
				-- Snappy forward lunge with open paw -> clench & crisp pull-back -> release settle!
				local clench = smoothstep(holdK * 1.8)
				local lungeZ = 1.38 - clench * 0.22
				local ax = s * (0.28 + clench * 0.08)
				local ay = -0.36 - clench * 0.14
				local aPos = spot(ax, ay, lungeZ)
				local aRot = pawMatrix(v3(-s * 0.3, -0.14 - clench * 0.12, -0.94), v3(-s * 0.68, 0.7, -0.2))
				targetWrist = targetWrist:Lerp(aPos, env)
				targetRot = targetRot:Lerp(aRot, env)
				targetElbow = targetWrist + v3(s * 0.34, -0.44, 0.48)
				wantsShut = tNow >= act.startDur * 0.85 and relK < 0.45
				stiff = 460
			elseif act.kind == "up" then
				local aPos = spot(s * 0.24, 0.06 + holdK * 0.04, 1.36)
				local aRot = pawMatrix(v3(-s * 0.14, 0.5, -0.85), v3(-s * 0.72, 0.6, 0.3))
				targetWrist = targetWrist:Lerp(aPos, env)
				targetRot = targetRot:Lerp(aRot, env)
				targetElbow = targetWrist + v3(s * 0.24, -0.6, 0.4)
				wantsShut = false
				stiff = 420
			elseif act.kind == "give" then
				-- Gentle forward offer & open-paw release
				local aPos = spot(s * 0.32, -0.44, 1.32)
				local aRot = pawMatrix(v3(-s * 0.22, -0.16, -0.96), v3(-s * 0.78, 0.58, -0.2))
				targetWrist = targetWrist:Lerp(aPos, env)
				targetRot = targetRot:Lerp(aRot, env)
				targetElbow = targetWrist + v3(s * 0.34, -0.44, 0.46)
				wantsShut = false
				stiff = 300
			else
				-- Reach: aim softly toward world target without blocking center or poking camera
				local goal = spot(0.24, -0.34, 1.34)
				if act.at then
					local localP = cam:PointToObjectSpace(act.at)
					local nx = clamp(localP.X / math.max(-localP.Z, 1.2), -0.45, 0.55)
					local ny = clamp(localP.Y / math.max(-localP.Z, 1.2), -0.55, 0.05)
					goal = spot(nx * 0.75 + 0.18, ny * 0.7 - 0.24, 1.32)
				end
				local aRot = pawMatrix(v3(-0.24, -0.14, -0.95), v3(-0.74, 0.64, -0.2))
				targetWrist = targetWrist:Lerp(goal, env)
				targetRot = targetRot:Lerp(aRot, env)
				targetElbow = targetWrist + v3(0.36, -0.44, 0.48)
				wantsShut = inHold
				stiff = 380
			end
		end

		-- Subtle universal camera-turn lag & fear shake (never breaks item socket lock)
		if not lockedToItem then
			targetWrist += v3(-lagX * 0.5 + sin(time * 47) * shake, lagY * 0.45, flinch * 0.1)
			targetElbow += v3(-lagX * 0.3, lagY * 0.3, 0)
		end

		-- Curled into yellow hood ball: tuck paws away
		if me.round then
			targetWrist = spot(s * 0.32, -1.7, 1.1)
			targetElbow = targetWrist + v3(s * 0.3, -0.4, 0.3)
			lockedToItem = false
		end

		-- 10. At the wheel
		if me.drive > 0.02 and wheel then
			local home: CFrame = wheel.home
			local dk = me.drive
			local size = (WHEEL / g) * pawScaleSpec
			local around, lift = a.grip + me.turn, 0
			local hop = a.hop
			if hop then
				around = hop.from + (hop.to - hop.from) * smoothstep(hop.t)
				lift = sin(clamp(hop.t, 0, 1) * pi)
			end
			local rim = home * ang(0, 0, -around) * cf(0, RIM + lift * 0.16, lift * 0.34)
			local gripAt = rim.Position
			local elbow = home.Position + v3(s * 1.75, -2.15, 2.5) + (gripAt - home.Position) * 0.22
			-- the toes go over the rim and away from me, the thumb lies along it: I see the back of the paw
			local finger = ((gripAt - elbow).Unit * 0.25 - rim.ZVector * 0.6 + rim.YVector * 0.4).Unit
			local thumbTo = rim.XVector * -s
			local shutNow = lift < 0.3
			if s > 0 and me.honk > 0 then
				-- flat on the red button and back
				local k = smoothstep(math.min((0.42 - me.honk) / 0.1, me.honk / 0.16))
				gripAt = gripAt:Lerp((home * cf(0.16, -0.06, 0.34 - k * 0.1)).Position, k)
				finger = finger:Lerp((home.YVector * 0.75 - home.XVector * 0.5 - home.ZVector * 0.35).Unit, k).Unit
				thumbTo = thumbTo:Lerp(-home.XVector, k)
				shutNow = shutNow and k < 0.3
			elseif s > 0 and act and act.at and reachK > 0.01 then
				-- something within reach of the seat
				local from = home.Position + v3(1.15, -0.9, 3.3)
				local way = act.at - from
				local to = from + way.Unit * math.min(way.Magnitude, 4.6)
				gripAt = gripAt:Lerp(to, reachK)
				finger = finger:Lerp(way.Unit, reachK).Unit
				thumbTo = thumbTo:Lerp(v3(-0.8, 0.5, 0), reachK)
				shutNow = if reachK > 0.3 then act.t > act.startDur else shutNow
			end
			local gripCam = cam:PointToObjectSpace(gripAt)
			local elCam = cam:PointToObjectSpace(elbow)
			local away = 1 - clamp((cam.LookVector:Dot((home.Position - cam.Position).Unit) - 0.3) / 0.3, 0, 1)
			gripCam = gripCam / g + v3(0, -2.5, 0) * away
			elCam = elCam / g + v3(0, -2.5, 0) * away
			gripCam = v3(gripCam.X, gripCam.Y, math.min(gripCam.Z, -0.8))
			local wheelRot = pawMatrix(cam:VectorToObjectSpace(finger), cam:VectorToObjectSpace(thumbTo))
			local wheelWrist = wristForGrip(gripCam, wheelRot, s, size)
			if dk > 0.5 then
				wantsShut = shutNow
			end
			targetWrist = targetWrist:Lerp(wheelWrist, dk)
			targetElbow = targetElbow:Lerp(elCam, dk)
			targetRot = targetRot:Lerp(wheelRot, dk)
			armSize = (SIZE * g + (WHEEL - SIZE * g) * dk) / g
			stiff = if dk > 0.9 then 850 else 320
			lockedToItem = dk > 0.95
		end

		-- Integrate arm spring (or lock tightly to item grip socket to prevent any drift/clipping)
		if lockedToItem then
			a.at = a.at:Lerp(targetWrist, 1 - exp(-dt * 42))
			a.vel = Vector3.zero
			a.rot = a.rot:Lerp(targetRot, 1 - exp(-dt * 36))
		else
			local damp = 2 * math.sqrt(stiff) * 0.84
			local steps = math.max(1, math.ceil(dt / 0.012))
			local sub = dt / steps
			for _ = 1, steps do
				a.vel += ((targetWrist - a.at) * stiff - a.vel * damp) * sub
				a.at += a.vel * sub
			end
			if (a.at - targetWrist).Magnitude > 3 then
				a.at, a.vel = targetWrist, Vector3.zero
			end
			a.rot = a.rot:Lerp(targetRot, 1 - exp(-dt * 18))
		end
		a.from = a.from:Lerp(targetElbow, 1 - exp(-dt * 18))
		a.size += (armSize - a.size) * (1 - exp(-dt * 14))

		local wPos, small = a.at, a.size
		local k = small * g
		-- the sleeve always comes from below, bent a little at the wrist
		local pawBack = a.rot.YVector
		local gap = a.from - wPos
		local elbowDir = (gap.Unit * 0.86 + pawBack * 0.14).Unit
		if elbowDir.Y > -0.18 then
			elbowDir = v3(elbowDir.X, -0.18, elbowDir.Z).Unit
		end
		local one = FORE * small
		local long = one * LONG
		long += (math.max(gap.Magnitude, one) - long) * me.drive
		local elbowPos = wPos + elbowDir * long
		local sleeveBack = v3(s * 0.35, -0.78, -0.45)
		-- the sleeve is stretched, its cuff is not; both end at the paw
		place(a.fore, world(Figure.aim(elbowPos, wPos, sleeveBack)), k, (long / small - 0.06) / 0.74)
		place(a.cuff, world(Figure.aim(wPos + elbowDir * one, wPos, sleeveBack)), k)
		place(a.upper, cam * cf(0, -60, 0), k)
		if a.badge then
			-- where the eyes see it: up, towards the camera, and so near the paw that it is in the picture with the arms down
			local low = Figure.aim(wPos + elbowDir * one, wPos, sleeveBack)
			place(a.badge, world(Badge.on(low, v3(0, 0.8, 0.6), -0.4 * small, SEWN * small)), k * 0.84)
		end

		-- Place paw directly at the cuff mouth with its exact orientation
		a.closed += ((if wantsShut then 1 else 0) - a.closed) * (1 - exp(-dt * 26))
		local pawCF = world(cf(wPos) * a.rot)
		local isShut = a.closed > 0.5
		place(if isShut then a.shut else a.paw, pawCF, k)
		place(if isShut then a.paw else a.shut, cam * cf(0, -60, 0), k)
		local sp = if s > 0 then smallPaw else leftPaw
		if sp then
			if (item == "kid" or item == "alien") and not me.round and me.drive < 0.2 then
				local isFake = item == "alien"
				local wiggle = if isFake then sin(time * 11) * 0.14 else sin(walkT) * 0.05 * walk
				local gripCam = wPos + a.rot:VectorToWorldSpace(v3(0.02 * s, -0.34, -0.02)) * small
				local graspCF = world(cf(gripCam) * ang(0.12, 0.2 * s + wiggle, -0.08 * s + wiggle * 0.5))
				sp:PivotTo(graspCF)
			else
				sp:PivotTo(cf(0, -400, 0))
			end
		end

		if s < 0 then
			me.shown += (me.k - me.shown) * (1 - exp(-dt * 5))
		end
	end

	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return Paws
