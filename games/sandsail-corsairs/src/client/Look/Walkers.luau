--!strict
--!native
-- Walkers: gives every ship model on the server a sculpted, living body on this client.
-- The server only moves an invisible deck. Here the hull leans, sails fill, guns kick and six legs find
-- their own footing on the dunes.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Dunes = require(ReplicatedStorage.Shared.Sim.Dunes)
local Gunnery = require(ReplicatedStorage.Shared.Sim.Gunnery)
local Hulls = require(script.Parent.Hulls)
local Ink = require(script.Parent.Ink)

local Walkers = {}
local V, C, K = Vector3.new, Color3.fromRGB, Ink.C

type Piece = { part: MeshPart, offset: CFrame, at: CFrame }
type Leg = {
	side: number,
	z: number,
	group: number,
	foot: Vector3,
	from: Vector3,
	to: Vector3,
	t: number, -- 1 when planted
	dur: number,
	femur: Piece,
	tibia: Piece,
	gone: boolean,
}
type Gun = { side: number, z: number, piece: Piece, kick: number, vel: number }
type Sail = { piece: Piece, base: Vector3, at: CFrame, k: number, shown: number, phase: number }
export type Rig = {
	kind: string,
	look: string, -- which hull it wears; raiders have three
	spec: Hulls.Spec,
	folder: Folder,
	model: Model?,
	pose: (dt: number) -> CFrame?,
	attrs: { [string]: any },
	missing: { [string]: boolean }, -- templates it was dressed without
	static: { Piece },
	legs: { Leg },
	guns: { Gun },
	sails: { Sail },
	flags: { Piece },
	wheel: Piece?,
	scale: number,
	last: CFrame,
	vel: Vector3,
	turn: number,
	roll: number,
	rollV: number,
	pitch: number,
	pitchV: number,
	phase: number,
	sinkT: number,
	fallSide: number,
	hurt: number,
	kneel: number,
	body: CFrame,
	key: string,
	mine: boolean,
	quiet: boolean,
	sailScale: number,
	list: number, -- how far she leans on the side with fewer legs
	lastHit: Vector3, -- side and length along the hull of the last strike
	legWait: number,
}

local templates: { [string]: MeshPart } = {}
local building: { [string]: boolean } = {}
local rigs: { [any]: Rig } = {}
Walkers.rigs = rigs
Walkers.ready = false
-- hooks for sound and effects
Walkers.onStep = nil :: ((pos: Vector3, rig: Rig) -> ())?
Walkers.hold = 0 -- seconds everything stands still for the heaviest blow
Walkers.onFall = nil :: ((rig: Rig) -> ())?
Walkers.onLeg = nil :: ((rig: Rig, femur: BasePart, tibia: BasePart, out: Vector3) -> ())?

local root = Instance.new("Folder")
root.Name = "Walkers"

local FEMUR = 13
local TIBIA = 25

local function cosmetic(id: string): Color3
	local c: any = nil
	for _, item in Config.Cosmetics :: any do
		if item.id == id then
			c = item.color
		end
	end
	if c then
		return C(c[1] or 255, c[2] or 240, c[3] or 214)
	end
	return K.cream
end

local function cloth(kind: string, sailId: string): Hulls.Cloth
	if kind == "raider" then
		return {
			c1 = C(206, 56, 62),
			c2 = C(74, 42, 72),
			c3 = C(150, 44, 66),
			torn = true,
			emblem = "skull",
			mark = K.bone,
		}
	elseif kind == "escort" then
		return {
			c1 = C(56, 66, 142),
			c2 = C(92, 96, 176),
			c3 = C(255, 199, 114),
			emblem = "sun",
			mark = C(255, 214, 140),
		}
	elseif sailId == "sail_canvas" or sailId == "" then
		return { c1 = K.cream, c2 = K.saffron, c3 = K.indigo, emblem = "sun", mark = K.cream }
	end
	local c = cosmetic(sailId)
	local h, s, v = c:ToHSV()
	local lit = Color3.fromHSV(h, math.min(1, s * 1.05), math.max(0.62, v))
	return {
		c1 = lit,
		c2 = if s < 0.25 then K.indigo else lit:Lerp(K.cream, 0.72),
		c3 = Color3.fromHSV((h + 0.45) % 1, 0.55, 0.75),
		emblem = "sun",
		mark = K.cream,
	}
end

local SAIL_W, SAIL_H = 19, 15

local function sailKey(kind: string, sailId: string): string
	return if kind == "corsair" then "sail_" .. sailId else "sail_" .. kind
end

-- Templates that only appear once somebody needs them.
local function want(name: string, job: () -> MeshPart?)
	if templates[name] or building[name] then
		return
	end
	building[name] = true
	task.spawn(function()
		local ok, part = pcall(job)
		building[name] = nil
		if ok and part then
			templates[name] = part
			for _, rig in rigs do
				if rig.missing[name] then
					rig.key = "" -- redress with the new template
				end
			end
		elseif not ok then
			warn("[Walkers] " .. name .. " failed: " .. tostring(part))
		end
	end)
end

function Walkers.wantSail(sailId: string): MeshPart?
	local key = "sail_" .. sailId
	want(key, Hulls.sail(SAIL_W, SAIL_H, cloth("corsair", sailId), 7))
	return templates[key]
end

-- Jobs that must exist before the title lifts.
function Walkers.jobs(): { [string]: () -> MeshPart? }
	local jobs: { [string]: () -> MeshPart? } = {
		mast = Hulls.mast(25, true, 18, K.wood),
		wheel = Hulls.wheel,
		helm = Hulls.helm,
		lamp = Hulls.lamp(K.teal),
		flag = Hulls.flag(K.coral, K.saffron),
		gun = Hulls.gun(K.iron, K.saffron),
		port = Hulls.port(K.saffron),
		sail_sail_canvas = Hulls.sail(SAIL_W, SAIL_H, cloth("corsair", "sail_canvas"), 7),
	}
	for _, kind in { "corsair", "raider" } do
		local s = Hulls.specs[kind]
		jobs["hull_" .. kind] = Hulls.hull(kind)
		jobs["femur_" .. kind] = Hulls.femur(FEMUR, s.leg1, s.leg2, if kind == "raider" then 1.15 else 1.45)
		jobs["tibia_" .. kind] = Hulls.tibia(TIBIA, s.leg1, s.leg2, if kind == "raider" then 0.95 else 1.2)
	end
	jobs.sail_raider = Hulls.sail(SAIL_W, SAIL_H, cloth("raider", ""), 3)
	jobs.flag_raider = Hulls.flag(C(43, 27, 46), C(206, 56, 62))
	return jobs
end

local function lazyJobs()
	for _, kind in { "escort", "caravan" } do
		local s = Hulls.specs[kind]
		want("hull_" .. kind, Hulls.hull(kind))
		want("femur_" .. kind, Hulls.femur(FEMUR, s.leg1, s.leg2, 1.5))
		want("tibia_" .. kind, Hulls.tibia(TIBIA, s.leg1, s.leg2, 1.3))
	end
	want("hull_raider_broad", Hulls.hull("raider_broad"))
	want("hull_raider_tall", Hulls.hull("raider_tall"))
	want("sail_escort", Hulls.sail(SAIL_W, SAIL_H, cloth("escort", ""), 5))
	want("sail_caravan", Hulls.sail(SAIL_W, SAIL_H, cloth("caravan", "sail_crimson"), 5))
	want("flag_escort", Hulls.flag(K.indigo, K.sun))
	local s = Hulls.specs.corsair
	want("femur_guard", Hulls.femur(FEMUR, s.leg1, s.leg2, 1.5, true))
	want("femur_spike", Hulls.femur(FEMUR, s.leg1, s.leg2, 1.6, true, true))
	for i = 1, 4 do
		want("stack" .. i, Hulls.stack(i))
	end
	want("armor1", Hulls.armor("corsair", 1))
	want("armor2", Hulls.armor("corsair", 2))
	want("lamp_gold", Hulls.lamp(K.saffron))
end

local function clonePiece(rig: Rig, name: string, at: CFrame, scale: number?): Piece?
	local tpl = templates[name]
	if not tpl then
		rig.missing[name] = true
		return nil
	end
	local k = scale or 1
	local part = tpl:Clone()
	if k ~= 1 then
		part.Size = tpl.Size * k
	end
	local off = tpl:GetAttribute("Offset")
	local o = if typeof(off) == "Vector3" then off * k else Vector3.zero
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = true
	part.Parent = rig.folder
	return { part = part, offset = CFrame.new(o), at = at }
end

local function static(rig: Rig, name: string, at: CFrame, scale: number?): Piece?
	local p = clonePiece(rig, name, at, scale)
	if p then
		table.insert(rig.static, p)
	end
	return p
end

local function attr(rig: Rig, name: string, default: any): any
	local v = if rig.model then rig.model:GetAttribute(name) else rig.attrs[name]
	if v == nil then
		return default
	end
	return v
end

local function ground(x: number, z: number): number
	return (Dunes.height(x, z))
end

local function home(rig: Rig, leg: Leg, cf: CFrame): Vector3
	local reach = rig.spec.w / 2 + 10.5 * rig.scale
	local p = cf:PointToWorldSpace(V(leg.side * reach, 0, leg.z * 1.22))
	return V(p.X, ground(p.X, p.Z), p.Z)
end

-- (Re)builds the visible parts from attributes.
local function dress(rig: Rig)
	local kind = rig.kind
	local s = rig.spec
	local corsair = kind == "corsair"
	local sails: number = attr(rig, "Sails", 1)
	local legsTier: number = attr(rig, "Legs", 1)
	local hull: number = attr(rig, "HullTier", 1)
	local hold: number = attr(rig, "Hold", 1)
	local guns: number = attr(rig, "Guns", if kind == "caravan" then 1 else 2)
	local sailId: string = attr(rig, "SailId", "sail_canvas")
	local gilded: boolean = attr(rig, "Gilded", false)
	local key = string.format("%d.%d.%d.%d.%d.%s.%s", sails, legsTier, hull, hold, guns, sailId, tostring(gilded))
	if rig.key == key then
		return
	end
	local hullName = "hull_" .. rig.look
	local late = not templates[hullName]
	if late then
		hullName = "hull_" .. kind
	end
	if not templates[hullName] then
		return
	end
	rig.key = key
	rig.missing = {}
	rig.folder:ClearAllChildren()
	rig.static, rig.guns, rig.sails, rig.flags = {}, {}, {}, {}
	static(rig, hullName, CFrame.identity)
	if late then
		rig.missing["hull_" .. rig.look] = true
	end
	local ink = s.w / 18

	-- masts and sails
	local masts: { { z: number, k: number } } = {}
	if corsair then
		table.insert(masts, { z = -4, k = 1 })
		if sails >= 5 then
			table.insert(masts, { z = 8.5, k = 0.72 })
		end
		if sails >= 10 then
			table.insert(masts, { z = -17, k = 0.68 })
		end
	elseif rig.look == "raider_broad" then
		table.insert(masts, { z = -9, k = 0.62 })
		table.insert(masts, { z = 11.5, k = 0.56 })
		static(rig, "stack3", CFrame.new(0, 0.6, 1) * CFrame.Angles(0, 1.57, 0), 0.8)
	elseif rig.look == "raider_tall" then
		table.insert(masts, { z = -4, k = 1.22 })
		table.insert(masts, { z = -17, k = 0.92 })
		table.insert(masts, { z = 14.5, k = 0.8 })
	elseif kind == "raider" then
		table.insert(masts, { z = -3, k = 0.86 })
	elseif kind == "escort" then
		table.insert(masts, { z = -8, k = 0.92 })
		table.insert(masts, { z = 6, k = 0.8 })
	else
		table.insert(masts, { z = -20, k = 0.8 })
		table.insert(masts, { z = 23, k = 0.7 })
	end
	local cloths = if corsair then sailKey(kind, sailId) else "sail_" .. kind
	if corsair and not templates[cloths] then
		rig.missing[cloths] = true
		Walkers.wantSail(sailId)
		cloths = "sail_sail_canvas"
	end
	for i, m in masts do
		local at = CFrame.new(0, 0.5, m.z)
		static(rig, "mast", at, m.k)
		local hang = CFrame.new(0, 0.5 + 25 * 0.905 * m.k, m.z - 1.4 * m.k)
		local piece = clonePiece(rig, cloths, hang, m.k)
		if piece then
			table.insert(rig.sails, {
				piece = piece,
				base = piece.part.Size,
				at = hang,
				k = m.k,
				shown = -1,
				phase = i * 1.7,
			})
		end
		if i == 1 or corsair then
			local f = if kind == "raider" then "flag_raider" elseif kind == "escort" then "flag_escort" else "flag"
			local fp = clonePiece(rig, f, CFrame.new(0, 0.5 + 25.2 * m.k, m.z), m.k * 0.9)
			if fp then
				table.insert(rig.flags, fp)
			end
		end
	end
	-- helm
	local stern = (if kind == "raider" then Hulls.specs.raider.l else s.l) / 2
	static(rig, "helm", CFrame.new(0, 0.5, stern - 8.6), 0.92)
	rig.wheel = clonePiece(rig, "wheel", CFrame.new(0, 4.1, stern - 7.7), 0.9)
	-- lanterns at the stern and the bow
	local lamp = if gilded then "lamp_gold" else "lamp"
	for _, side in { -1, 1 } do
		static(rig, lamp, CFrame.new(side * (s.w * 0.36), 7.6, s.l / 2 + 1.6), 0.85 * math.max(0.8, ink))
	end
	-- guns
	for i = 1, guns do
		local z = (i - (guns + 1) / 2) * math.min(5.4, s.l * 0.6 / guns) - 2
		for _, side in { -1, 1 } do
			local face = if side == 1 then CFrame.identity else CFrame.Angles(0, math.pi, 0)
			static(rig, "port", CFrame.new(side * (s.w / 2 + 0.62), 2.25, z) * face, 0.9)
			local at = CFrame.new(side * (s.w / 2 - 1.5), 2.25, z) * face
			local piece = clonePiece(rig, "gun", at, 0.95)
			if piece then
				table.insert(rig.guns, { side = side, z = z, piece = piece, kick = 0, vel = 0 })
			end
		end
	end
	if corsair then
		local n = math.clamp(math.ceil(hold / 3), 1, 4)
		static(rig, "stack" .. n, CFrame.new(0, 0.6, 3.4) * CFrame.Angles(0, 0.2, 0), 0.72)
		if hull >= 10 then
			static(rig, "armor2", CFrame.identity)
		elseif hull >= 5 then
			static(rig, "armor1", CFrame.identity)
		end
	end
	-- legs keep their footing across a redress
	local pairs_ = s.legs + (if corsair and legsTier >= 11 then 1 else 0)
	local femurName = if corsair and legsTier >= 11
		then "femur_spike"
		elseif corsair and legsTier >= 6 then "femur_guard"
		else "femur_" .. kind
	if not templates[femurName] then
		rig.missing[femurName] = true
		femurName = "femur_" .. kind
	end
	local old = rig.legs
	rig.legs = {}
	for i = 1, pairs_ do
		for _, side in { -1, 1 } do
			local f = clonePiece(rig, femurName, CFrame.identity, rig.scale)
			local t = clonePiece(rig, "tibia_" .. kind, CFrame.identity, rig.scale)
			if f and t then
				local leg: Leg = {
					side = side,
					z = Hulls.legZ(s, i, pairs_),
					group = (i + (if side == 1 then 1 else 0)) % 2,
					foot = Vector3.zero,
					from = Vector3.zero,
					to = Vector3.zero,
					t = 1,
					dur = 0.3,
					femur = f,
					tibia = t,
					gone = false,
				}
				leg.foot = home(rig, leg, rig.last)
				local prev = old[#rig.legs + 1]
				if prev and #old == pairs_ * 2 then
					leg.foot, leg.from, leg.to, leg.t, leg.dur = prev.foot, prev.from, prev.to, prev.t, prev.dur
					leg.gone = prev.gone
					if leg.gone then
						f.part.Transparency, t.part.Transparency = 1, 1
					end
				end
				table.insert(rig.legs, leg)
			end
		end
	end
end

local function newRig(kind: string, model: Model?, attrs: { [string]: any }, pose: (dt: number) -> CFrame?): Rig
	local folder = Instance.new("Folder")
	folder.Name = kind
	folder.Parent = root
	local worn = if model then model:GetAttribute("Look") else nil
	local look = if typeof(worn) == "string" and Hulls.specs[worn] then worn else kind
	local spec = Hulls.specs[look] or Hulls.specs.corsair
	local rig: Rig = {
		kind = if Hulls.specs[kind] then kind else "corsair",
		look = if Hulls.specs[look] then look else "corsair",
		spec = spec,
		folder = folder,
		model = model,
		pose = pose,
		attrs = attrs,
		missing = {},
		static = {},
		legs = {},
		guns = {},
		sails = {},
		flags = {},
		wheel = nil,
		scale = if kind == "caravan" then 1.15 elseif kind == "raider" then 0.96 else 1,
		last = pose(0) or CFrame.identity,
		vel = Vector3.zero,
		turn = 0,
		roll = 0,
		rollV = 0,
		pitch = 0,
		pitchV = 0,
		phase = math.random(),
		sinkT = -1,
		fallSide = 1,
		hurt = 0,
		kneel = 0,
		body = CFrame.identity,
		key = "",
		mine = false,
		quiet = model == nil,
		sailScale = 0.4,
		list = 0,
		lastHit = Vector3.zero,
		legWait = 0,
	}
	return rig
end

-- A walker that exists only on this client: pose(dt) returns its deck CFrame, or nil to remove it.
function Walkers.ambient(kind: string, attrs: { [string]: any }, pose: (dt: number) -> CFrame?): Rig
	local rig = newRig(kind, nil, attrs, pose)
	rigs[rig] = rig
	return rig
end

local function track(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local deck = model:WaitForChild("Deck", 10) :: BasePart?
	if not deck or not model.Parent then
		return
	end
	local kind = model:GetAttribute("Kind")
	local rig = newRig(if typeof(kind) == "string" then kind else "corsair", model, {}, function()
		return if deck.Parent then deck.CFrame else nil
	end)
	rigs[model] = rig
	model.AttributeChanged:Connect(function(name)
		if name ~= "Hp" and name ~= "Speed" then
			dress(rig)
		end
	end)
end

local function drop(key: any)
	local rig = rigs[key]
	if rig then
		rigs[key] = nil
		rig.folder:Destroy()
	end
end

function Walkers.byId(id: number): Rig?
	for _, rig in rigs do
		if rig.model and rig.model:GetAttribute("ShipId") == id then
			return rig
		end
	end
	return nil
end

-- Where the two bones of a leg go for a foot planted at a point, knee up and out.
local function legFrames(rig: Rig, leg: Leg, body: CFrame, foot: Vector3): (CFrame?, CFrame?)
	local k = rig.scale
	local A, B = FEMUR * k, TIBIA * k
	local hip = body:PointToWorldSpace(V(leg.side * (rig.spec.w / 2 + 0.3), -3.2, leg.z))
	local d = foot - hip
	local dist = d.Magnitude
	if dist < 1 then
		return nil, nil
	end
	local dir = d / dist
	local reach = math.clamp(dist, B - A + 0.6, A + B - 0.2)
	local x = (reach * reach + A * A - B * B) / (2 * reach)
	local h = math.sqrt(math.max(0, A * A - x * x))
	local out = body.RightVector * leg.side
	local pole = Vector3.yAxis + out * 0.35
	pole = (pole - dir * pole:Dot(dir)).Unit
	local knee = hip + dir * x + pole * h
	return CFrame.lookAt(hip, knee, Vector3.yAxis),
		CFrame.lookAt(knee, if dist > A + B then knee + (foot - knee).Unit * B else foot, pole)
end

-- The local player's own walker: at sea the one the server named, ashore the one in the berth.
Walkers.ownId = 0
function Walkers.own(): Rig?
	local rig = Walkers.byId(Walkers.ownId)
	if rig then
		return rig
	end
	for _, r in rigs do
		if r.model and r.kind == "corsair" then
			return r
		end
	end
	return nil
end

-- Your own walker for a portrait: only the parts that stand with the hull. A leg still walking in from the last
-- place would otherwise stretch the picture until the ship is a dot.
function Walkers.picture(): Instance?
	local rig = Walkers.own()
	if not rig then
		return nil
	end
	local out = Instance.new("Model")
	local body = rig.body
	local hull = rig.last.Position
	local bones: { [Instance]: boolean } = {}
	for _, leg in rig.legs do
		bones[leg.femur.part], bones[leg.tibia.part] = true, true
		-- squarely on all its legs, whatever the ground in the berth is doing
		local reach = rig.spec.w / 2 + 9 * rig.scale
		local foot = body:PointToWorldSpace(V(leg.side * reach, -21 * rig.scale, leg.z * 1.22))
		local upper, lower = legFrames(rig, leg, body, foot)
		if upper and lower then
			for piece, cf in { [leg.femur] = upper, [leg.tibia] = lower } do
				local p = piece.part:Clone()
				p.Transparency = 0
				p.CFrame = cf * piece.offset
				p.Parent = out
			end
		end
	end
	for _, p in rig.folder:GetChildren() do
		if p:IsA("BasePart") and not bones[p] and p.Transparency < 1 and (p.Position - hull).Magnitude < 60 then
			p:Clone().Parent = out
		end
	end
	return out
end

-- One gun of a broadside: the barrel jumps back and the hull rolls away from the blast.
function Walkers.fire(rig: Rig, side: number, gun: number)
	local n = 0
	for _, g in rig.guns do
		if g.side == side then
			n += 1
			if n == gun then
				g.vel -= 34
				break
			end
		end
	end
	rig.rollV += side * 0.2
	rig.pitchV -= 0.05
end

function Walkers.hit(rig: Rig, from: Vector3, at: Vector3)
	local rel = rig.last:PointToObjectSpace(from)
	rig.rollV += (if rel.X > 0 then 1 else -1) * 0.32
	rig.hurt = 1
	-- the side that faced the guns, at the point along the hull where the ball landed
	rig.lastHit = V(rel.X, 0, rig.last:PointToObjectSpace(at).Z)
end

local function setLeg(leg: Leg, gone: boolean)
	leg.gone = gone
	leg.femur.part.Transparency = if gone then 1 else 0
	leg.tibia.part.Transparency = if gone then 1 else 0
end

-- A ball takes the leg nearest to where it struck. `any_` lets the last one on a side go too, for a fall.
local function loseLeg(rig: Rig, side: number, any_: boolean): boolean
	local left = { [-1] = 0, [1] = 0 }
	for _, leg in rig.legs do
		if not leg.gone then
			left[leg.side] += 1
		end
	end
	if not any_ and left[side] < 2 then
		side = -side
	end
	if left[side] < (if any_ then 1 else 2) then
		return false
	end
	local best: Leg?, bd = nil, math.huge
	for _, leg in rig.legs do
		local d = math.abs(leg.z - rig.lastHit.Z)
		if leg.side == side and not leg.gone and d < bd then
			best, bd = leg, d
		end
	end
	if not best then
		return false
	end
	local leg = best :: Leg
	if Walkers.onLeg then
		Walkers.onLeg(rig, leg.femur.part, leg.tibia.part, rig.last.RightVector * side)
	end
	setLeg(leg, true)
	rig.rollV -= side * 0.9
	return true
end

-- Legs follow the hull: shot away as it drops, back once it is mended.
local function countLegs(rig: Rig, dt: number)
	local model = rig.model
	local hp = model and model:GetAttribute("Hp")
	if typeof(hp) ~= "number" then
		return
	end
	local gone, lean = 0, 0
	for _, leg in rig.legs do
		if leg.gone then
			gone += 1
			lean -= leg.side
		end
	end
	rig.list = lean * (if rig.mine then 0.035 else 0.085)
	local want_ = Gunnery.legsLost(hp, #rig.legs // 2, Config.Combat.LegSteps)
	if want_ > gone then
		-- let the hit that did it arrive first
		rig.legWait += dt
		if rig.legWait > 0.12 then
			rig.legWait = 0
			loseLeg(rig, if rig.lastHit.X < 0 then -1 else 1, false)
		end
	elseif gone > 0 and Gunnery.legsLost(hp - 0.06, #rig.legs // 2, Config.Combat.LegSteps) < gone then
		for _, leg in rig.legs do
			if leg.gone then
				setLeg(leg, false)
				leg.foot = home(rig, leg, rig.last)
				break
			end
		end
	end
end

-- The rear-up before a broadside, or a joyful launch.
function Walkers.rear(rig: Rig, amount: number)
	rig.pitchV += amount
end

function Walkers.muzzle(rig: Rig, side: number, gun: number): CFrame?
	local n = 0
	for _, g in rig.guns do
		if g.side == side then
			n += 1
			if n == gun then
				return rig.body * CFrame.new(side * (rig.spec.w / 2 + 1.8), 2.25, g.z)
			end
		end
	end
	return nil
end

local parts: { BasePart } = {}
local frames: { CFrame } = {}
local count = 0

local function put(p: Piece, cf: CFrame)
	count += 1
	parts[count] = p.part
	frames[count] = cf * p.offset
end

local function stepLeg(rig: Rig, leg: Leg, cf: CFrame, dt: number, speed: number)
	local sinking = rig.sinkT >= 0
	local rest = home(rig, leg, cf)
	if sinking then
		-- buckle: feet skid outward, the fall side first
		local out = cf.RightVector * leg.side
		local slide = if leg.side == rig.fallSide then 12 else 3
		if rig.sinkT < 1.4 then
			leg.foot += out * slide * dt
			leg.foot = V(leg.foot.X, ground(leg.foot.X, leg.foot.Z) - math.max(0, rig.sinkT - 0.8), leg.foot.Z)
		end
		local d = leg.foot - cf.Position
		local far = V(d.X, 0, d.Z)
		if far.Magnitude > 30 then
			leg.foot -= far.Unit * (far.Magnitude - 30)
		end
		return
	end
	local flat = V(rig.vel.X, 0, rig.vel.Z)
	if leg.t < 1 then
		leg.t = math.min(1, leg.t + dt / leg.dur)
		local ahead = rest + flat * math.min(0.24, 7 / math.max(speed, 1))
		leg.to = V(ahead.X, ground(ahead.X, ahead.Z), ahead.Z)
		local t = leg.t
		local e = t * t * (3 - 2 * t)
		local lift = (4 + math.min(4, speed * 0.1)) * rig.scale
		leg.foot = leg.from:Lerp(leg.to, e) + V(0, math.sin(math.pi * t) * lift, 0)
		if t >= 1 then
			leg.foot = leg.to
			if Walkers.onStep then
				Walkers.onStep(leg.foot, rig)
			end
		end
		return
	end
	local gap = V(leg.foot.X - rest.X, 0, leg.foot.Z - rest.Z).Magnitude
	local busy = false
	for _, o in rig.legs do
		if o.group ~= leg.group and o.t < 0.75 then
			busy = true
			break
		end
	end
	local limit = if speed > 2 then 5.5 else 2.4
	if (gap > limit and not busy) or gap > 13 then
		if gap > 60 then
			leg.foot = rest
			return
		end
		leg.from = leg.foot
		leg.t = 0
		leg.dur = math.clamp(8 / math.max(speed, 14), 0.2, 0.42)
	end
end

local function poseLeg(rig: Rig, leg: Leg, body: CFrame)
	local upper, lower = legFrames(rig, leg, body, leg.foot)
	if upper and lower then
		put(leg.femur, upper)
		put(leg.tibia, lower)
	end
end

local function step(rig: Rig, dt: number, now: number, focus: Vector3): boolean
	local cf = rig.pose(dt)
	if not cf then
		return false
	end
	if rig.key == "" then
		dress(rig)
		if rig.key == "" then
			rig.last = cf
			return true
		end
	end
	local moved = (cf.Position - rig.last.Position) / math.max(dt, 1 / 240)
	if moved.Magnitude > 400 then
		moved = Vector3.zero
		for _, leg in rig.legs do
			leg.t = 1
			leg.foot = home(rig, leg, cf)
		end
	end
	local a = math.min(1, dt * 8)
	rig.vel = rig.vel:Lerp(moved, a)
	local yaw = rig.last.LookVector:Cross(cf.LookVector).Y / math.max(dt, 1 / 240)
	rig.turn += (math.clamp(yaw, -2, 2) - rig.turn) * math.min(1, dt * 5)
	rig.last = cf
	local speed = V(rig.vel.X, 0, rig.vel.Z).Magnitude
	local dist = (cf.Position - focus).Magnitude

	if rig.model and rig.sinkT < 0 and rig.model:GetAttribute("Sinking") then
		rig.sinkT = 0
		rig.fallSide = attr(rig, "FallSide", 1)
		loseLeg(rig, rig.fallSide, true)
		if Walkers.onFall then
			Walkers.onFall(rig)
		end
	elseif rig.sinkT >= 0 then
		rig.sinkT += dt
		if rig.model and not rig.model:GetAttribute("Sinking") then
			rig.sinkT = -1
		end
	end

	-- Skip posing off-sector walkers (>1800 studs away) so moored/ambient port ships do not churn BulkMoveTo during voyages.
	if dist > 1800 and not rig.mine then
		rig.body = cf
		return true
	end

	if rig.sinkT < 0 then
		countLegs(rig, dt)
	end

	-- body springs: lean out of turns, settle after recoil
	local wantRoll = rig.turn * 0.07 * math.min(1, speed / 18) + rig.list
	rig.rollV += ((wantRoll - rig.roll) * 46 - rig.rollV * 5.5) * dt
	rig.roll += rig.rollV * dt
	rig.pitchV += (-rig.pitch * 40 - rig.pitchV * 5) * dt
	rig.pitch += rig.pitchV * dt
	rig.hurt = math.max(0, rig.hurt - dt * 4)
	rig.phase += dt * (0.7 + speed * 0.05)
	local bob = math.sin(rig.phase * math.pi * 2) * (0.1 + math.min(0.32, speed * 0.008))
	-- on its last legs: down at the bow, heaving itself forward
	local lame = rig.model ~= nil and rig.sinkT < 0 and rig.model:GetAttribute("Lame") == true
	rig.kneel += ((if lame then 1 else 0) - rig.kneel) * math.min(1, dt * 2.5)
	bob -= rig.kneel * (3 + math.sin(now * 3.4) * 0.7)
	local body = cf
		* CFrame.new(0, bob, 0)
		* CFrame.Angles(
			rig.pitch + math.sin(rig.phase * math.pi) * 0.006 - rig.kneel * (0.13 + math.sin(now * 3.4 + 1) * 0.03),
			0,
			rig.roll + math.sin(now * 0.9 + rig.phase * 0.2) * 0.008
		)
	rig.body = body

	for _, p in rig.static do
		put(p, body * p.at)
	end
	if rig.wheel then
		put(rig.wheel, body * rig.wheel.at * CFrame.Angles(0, 0, rig.turn * 2.6))
	end
	for _, g in rig.guns do
		g.vel += (-g.kick * 130 - g.vel * 13) * dt
		g.kick = math.clamp(g.kick + g.vel * dt, -2.4, 0.3)
		put(g.piece, body * g.piece.at * CFrame.new(g.kick, 0, 0))
	end
	local want_ = if rig.sinkT >= 0 then 0.15 else 0.42 + math.min(0.75, speed / 34)
	rig.sailScale += (want_ - rig.sailScale) * math.min(1, dt * 1.6)
	for _, s in rig.sails do
		local puff = rig.sailScale * (1 + 0.07 * math.sin(now * 2.3 + s.phase))
		if math.abs(puff - s.shown) > 0.015 and dist < 900 then
			s.shown = puff
			s.piece.part.Size = V(s.base.X, s.base.Y, s.base.Z * puff)
		end
		local o = s.piece.offset.Position
		count += 1
		parts[count] = s.piece.part
		frames[count] = body
			* s.at
			* CFrame.Angles(math.sin(now * 1.6 + s.phase) * 0.02, rig.turn * -0.16, 0)
			* CFrame.new(o.X, o.Y, o.Z * s.shown)
	end
	for i, f in rig.flags do
		put(
			f,
			CFrame.new((body * f.at).Position)
				* CFrame.Angles(0, -0.5 + math.sin(now * 1.9 + i * 2) * 0.24, math.sin(now * 3.1 + i) * 0.1 - 0.04)
		)
	end
	if dist < 1600 then
		for _, leg in rig.legs do
			if not leg.gone then
				stepLeg(rig, leg, cf, dt, speed)
				poseLeg(rig, leg, body)
			end
		end
	end
	return true
end

function Walkers.start(t: { [string]: MeshPart })
	for k, v in t do
		templates[k] = v
	end
	root.Parent = workspace
	Walkers.ready = true
	local ships = workspace:WaitForChild("Ships", 30)
	if ships then
		ships.ChildAdded:Connect(function(m)
			task.spawn(track, m)
		end)
		ships.ChildRemoved:Connect(drop)
		for _, m in ships:GetChildren() do
			task.spawn(track, m)
		end
	end
	RunService.PreRender:Connect(function(dt)
		if Walkers.hold > 0 then
			Walkers.hold -= dt
			return
		end
		dt = math.min(dt, 0.1)
		local now = os.clock()
		local cam = workspace.CurrentCamera
		local focus = if cam then cam.CFrame.Position else Vector3.zero
		count = 0
		local own = if Walkers.ownId ~= 0 then Walkers.byId(Walkers.ownId) else nil
		for key, rig in rigs do
			rig.mine = rig == own
			if not step(rig, dt, now, focus) then
				drop(key)
			end
		end
		if count > 0 then
			for i = #parts, count + 1, -1 do
				parts[i] = nil
				frames[i] = nil
			end
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
	task.delay(1, lazyJobs)
end

return Walkers
