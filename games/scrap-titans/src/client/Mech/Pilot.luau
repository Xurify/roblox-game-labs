--!strict
-- The person in the machine. Every player's Mecha carries its player's own avatar, sitting at two sticks.
-- An avatar takes about a second to arrive, and test players have none, so a moulded kit figure sits down at
-- once and the real one takes its place when it is here. The parts are anchored and posed by hand: no
-- scripts, no joints, no Humanoid at work, nothing to collide with. `Pilot.source` keeps the whole avatar,
-- legs included, for the day the pilot climbs in and out.
local Players = game:GetService("Players")

local Parts = require(script.Parent.Parts)

type Bone = { part: BasePart, at: Vector3, from: Vector3 } -- the joint seen from the part before it, and from this part
export type Limb = { upper: number, lower: number, hand: number }
export type Body = {
	model: Model,
	real: boolean,
	scale: number,
	fit: number, -- evens out tall and short avatars
	hips: BasePart,
	hipUp: number,
	bones: { [string]: Bone },
	hats: { { part: BasePart, on: BasePart, rel: CFrame } },
	arms: { [string]: Limb },
	legs: { [string]: Limb }, -- empty for somebody in a seat
	all: { BasePart },
	cf: { [BasePart]: CFrame }, -- where everything is this frame
}
export type Seat = {
	userId: number,
	folder: Instance,
	body: Body?,
	scale: number,
	sticks: { MeshPart },
	sheer: number, -- how see-through the pilot is: 0 solid, 1 not there
	lean: Vector3,
	leanVel: Vector3,
	head: Vector2,
	grip: { Vector2 },
	act: string?, -- what the hands are busy with: lever | duck | fist | cheer
	actAt: number,
	lever: MeshPart?, -- hangs from the ceiling; you pull it when a part is bolted on
	lamp: Part?, -- the cabin lights
	lit: boolean,
}
export type Hands = { [string]: Vector3 } -- by side: Left, Right

local Pilot = {}

local TALL = 3.0 -- hips to crown of a seated pilot, in pilot units
local CHAIN = {
	{ "UpperTorso", "LowerTorso", "Waist" },
	{ "Head", "UpperTorso", "Neck" },
	{ "RightUpperArm", "UpperTorso", "RightShoulder" },
	{ "RightLowerArm", "RightUpperArm", "RightElbow" },
	{ "RightHand", "RightLowerArm", "RightWrist" },
	{ "LeftUpperArm", "UpperTorso", "LeftShoulder" },
	{ "LeftLowerArm", "LeftUpperArm", "LeftElbow" },
	{ "LeftHand", "LeftLowerArm", "LeftWrist" },
}
local STRIDE = {
	{ "RightUpperLeg", "LowerTorso", "RightHip" },
	{ "RightLowerLeg", "RightUpperLeg", "RightKnee" },
	{ "RightFoot", "RightLowerLeg", "RightAnkle" },
	{ "LeftUpperLeg", "LowerTorso", "LeftHip" },
	{ "LeftLowerLeg", "LeftUpperLeg", "LeftKnee" },
	{ "LeftFoot", "LeftLowerLeg", "LeftAnkle" },
}
local LEGS = {
	"LeftUpperLeg",
	"LeftLowerLeg",
	"LeftFoot",
	"RightUpperLeg",
	"RightLowerLeg",
	"RightFoot",
	"HumanoidRootPart",
}
local LEGWEAR: { [Enum.AccessoryType]: boolean } = {
	[Enum.AccessoryType.Pants] = true,
	[Enum.AccessoryType.Shorts] = true,
	[Enum.AccessoryType.DressSkirt] = true,
	[Enum.AccessoryType.LeftShoe] = true,
	[Enum.AccessoryType.RightShoe] = true,
}

local source: { [number]: Model } = {}
local asked: { [number]: boolean } = {}

-- ---------------------------------------------------------------- loading
-- Leaves a figure that can only be looked at.
local function calm(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Constraint") or d:IsA("JointInstance") or d:IsA("Animator") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
		end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.RequiresNeck = false
		hum.BreakJointsOnDeath = false
		hum.EvaluateStateMachine = false
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
end

local function fetch(userId: number)
	if asked[userId] or userId <= 0 then
		return
	end
	asked[userId] = true
	task.spawn(function()
		for try = 1, 3 do
			local ok, model = pcall(function(): Model
				local d = Players:GetHumanoidDescriptionFromUserIdAsync(userId)
				-- Everyone the same height, and nothing on the back: that is where the seat is.
				d.HeightScale, d.WidthScale, d.DepthScale, d.HeadScale = 1, 1, 1, 1
				d.BodyTypeScale, d.ProportionScale = 0, 0
				d.BackAccessory, d.WaistAccessory = "", ""
				return Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15)
			end)
			if ok and model then
				calm(model)
				model.Name = "Pilot"
				if asked[userId] then
					source[userId] = model
				else
					model:Destroy() -- left while it was loading
				end
				return
			end
			task.wait(4 * try)
		end
	end)
end

-- The kit figure, with the same part and attachment names as an avatar.
local figure: Model? = nil
local function standIn(): Model?
	if figure then
		return figure
	end
	local model = Instance.new("Model")
	model.Name = "Pilot"
	local function add(name: string, mesh: string): BasePart?
		local t = Parts.get(mesh)
		if t == nil then
			return nil
		end
		local p = t:Clone()
		p.Name = name
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.Parent = model
		return p
	end
	local function pin(name: string, p: BasePart?, pos: Vector3)
		if p then
			local x = Instance.new("Attachment")
			x.Name = name .. "RigAttachment"
			-- The mesh is centred on its own box, not on the point it was drawn around.
			x.Position = pos - ((p:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
			x.Parent = p
		end
	end
	local function joint(name: string, a: BasePart?, from: Vector3, b: BasePart?, to: Vector3)
		pin(name, a, from)
		pin(name, b, to)
	end
	local V = Vector3.new
	local hips, chest, head = add("LowerTorso", "pilothips"), add("UpperTorso", "pilottorso"), add("Head", "pilothead")
	if not (hips and chest and head) then
		return nil
	end
	joint("Waist", hips, V(0, 0.2, 0), chest, V(0, -0.8, 0))
	joint("Neck", chest, V(0, 0.8, 0), head, V(0, -0.6, 0))
	for side, s in { Right = 1, Left = -1 } :: { [string]: number } do
		local upper = add(side .. "UpperArm", "pilotupper")
		local lower = add(side .. "LowerArm", "pilotlower")
		local hand = add(side .. "Hand", "pilothand")
		joint(side .. "Shoulder", chest, V(0.95 * s, 0.56, 0), upper, V(-0.45 * s, 0.4, 0))
		joint(side .. "Elbow", upper, V(0, -0.36, 0), lower, V(0, 0.36, 0))
		joint(side .. "Wrist", lower, V(0, -0.5, 0), hand, V(0, 0.15, 0))
		local thigh = add(side .. "UpperLeg", "pilotupper")
		local shin = add(side .. "LowerLeg", "pilotlower")
		local foot = add(side .. "Foot", "pilothand")
		joint(side .. "Hip", hips, V(0.48 * s, -0.15, 0), thigh, V(0, 0.5, 0))
		joint(side .. "Knee", thigh, V(0, -0.5, 0), shin, V(0, 0.45, 0))
		joint(side .. "Ankle", shin, V(0, -0.5, 0), foot, V(0, 0.18, 0))
	end
	figure = model
	return model
end

function Pilot.start()
	Players.PlayerAdded:Connect(function(p: Player)
		fetch(p.UserId)
	end)
	Players.PlayerRemoving:Connect(function(p: Player)
		local model = source[p.UserId]
		source[p.UserId], asked[p.UserId] = nil, nil
		if model then
			model:Destroy()
		end
	end)
	for _, p in Players:GetPlayers() do
		fetch(p.UserId)
	end
end

function Pilot.source(userId: number): Model?
	return source[userId]
end

-- ---------------------------------------------------------------- a body that can be posed
local function find(part: Instance?, name: string): Attachment?
	local a = if part then part:FindFirstChild(name) else nil
	return if a and a:IsA("Attachment") then a else nil
end

local function assemble(template: Model, real: boolean, whole: boolean?): Body?
	local model = template:Clone()
	local hips = model:FindFirstChild("LowerTorso")
	if not (hips and hips:IsA("BasePart")) then
		return nil
	end
	local bones: { [string]: Bone } = {}
	local chain = table.clone(CHAIN)
	if whole then
		table.move(STRIDE, 1, #STRIDE, #chain + 1, chain)
	end
	for _, c in chain do
		local part = model:FindFirstChild(c[1])
		local a0 = find(model:FindFirstChild(c[2]), c[3] .. "RigAttachment")
		local a1 = find(part, c[3] .. "RigAttachment")
		if not (part and part:IsA("BasePart") and a0 and a1) then
			return nil
		end
		bones[c[1]] = { part = part, at = a0.Position, from = a1.Position }
	end
	for _, name in LEGS do
		local p = model:FindFirstChild(name)
		if p and not (whole and bones[name]) then
			p:Destroy()
		end
	end
	local hats = {}
	for _, acc in model:GetChildren() do
		if acc:IsA("Accessory") then
			local handle = acc:FindFirstChild("Handle")
			local own = if handle then handle:FindFirstChildWhichIsA("Attachment") else nil
			local on: Attachment? = nil
			if own and (whole or not LEGWEAR[acc.AccessoryType]) then
				for _, p in model:GetChildren() do
					on = on or (if p:IsA("BasePart") then find(p, own.Name) else nil)
				end
			end
			if handle and handle:IsA("BasePart") and own and on then
				table.insert(
					hats,
					{ part = handle, on = on.Parent :: BasePart, rel = on.CFrame * own.CFrame:Inverse() }
				)
			else
				acc:Destroy()
			end
		end
	end
	local all: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(all, d)
		end
	end
	local function measure(a: string, b: string, c: string): Limb
		local upper, lower, hand = bones[a], bones[b], bones[c]
		return {
			upper = (upper.from - lower.at).Magnitude,
			lower = (lower.from - hand.at).Magnitude,
			hand = math.abs(hand.from.Y),
		}
	end
	local arms: { [string]: Limb }, legs: { [string]: Limb } = {}, {}
	for _, side in { "Left", "Right" } do
		arms[side] = measure(side .. "UpperArm", side .. "LowerArm", side .. "Hand")
		if whole then
			legs[side] = measure(side .. "UpperLeg", side .. "LowerLeg", side .. "Foot")
		end
	end
	local chest, head = bones.UpperTorso, bones.Head
	local tall = hips.Size.Y / 2 + chest.at.Y - chest.from.Y + head.at.Y - head.from.Y + head.part.Size.Y / 2
	return {
		model = model,
		real = real,
		scale = 1,
		fit = math.clamp(TALL / math.max(1, tall), 0.7, 1.3),
		hips = hips,
		hipUp = hips.Size.Y / 2,
		bones = bones,
		hats = hats,
		arms = arms,
		legs = legs,
		all = all,
		cf = {},
	}
end

function Pilot.body(userId: number): Body?
	local real = source[userId]
	local body = if real then assemble(real, true) else nil
	if body then
		return body
	end
	local plain = standIn()
	return if plain then assemble(plain, false) else nil
end

-- Somebody on two legs, for the moments outside the machine.
function Pilot.person(userId: number, scale: number): Body?
	local real = source[userId]
	local body = if real then assemble(real, true, true) else nil
	if body == nil then
		local plain = standIn()
		body = if plain then assemble(plain, false, true) else nil
	end
	if body then
		local want = scale * body.fit
		body.model:ScaleTo(want)
		body.scale = want
	end
	return body
end

local function resize(body: Body, scale: number)
	local want = scale * body.fit
	if math.abs(want - body.scale) > 0.001 then
		body.model:ScaleTo(want)
		body.scale = want
	end
end

-- ---------------------------------------------------------------- posing
-- A limb from one point to another, hinged around `right`.
local function limb(from: Vector3, to: Vector3, right: Vector3): CFrame
	local up = (from - to).Unit
	local r = right - up * right:Dot(up)
	r = if r.Magnitude > 0.01 then r.Unit else Vector3.xAxis
	return CFrame.fromMatrix(from, r, up, r:Cross(up))
end

-- Hand on a point in the world, elbow down and out.
local KNEE = Vector3.new(0, 0.2, -1)
local function reach(body: Body, side: string, shoulder: Vector3, goal: Vector3, frame: CFrame, leg: boolean?)
	local k, a, b = body.scale, (if leg then body.legs else body.arms)[side], body.bones
	local upper, lower = a.upper * k, (a.lower + a.hand) * k
	local d = goal - shoulder
	local len = math.clamp(d.Magnitude, math.abs(upper - lower) + 0.02, upper + lower - 0.01)
	local dir = if d.Magnitude > 0.01 then d.Unit else frame.LookVector
	local x = (upper * upper - lower * lower + len * len) / (2 * len)
	local h = math.sqrt(math.max(0, upper * upper - x * x))
	local out =
		frame:VectorToWorldSpace(if leg then KNEE else Vector3.new(if side == "Right" then 0.55 else -0.55, -1, 0.25))
	out -= dir * out:Dot(dir)
	local elbow = shoulder + dir * x + (if out.Magnitude > 0.01 then out.Unit else -frame.UpVector) * h
	local wrist = elbow + (shoulder + dir * len - elbow).Unit * a.lower * k
	local name = if leg then "Leg" else "Arm"
	local up, low = b[side .. "Upper" .. name], b[side .. "Lower" .. name]
	local hand = b[side .. (if leg then "Foot" else "Hand")]
	local right = frame.RightVector
	body.cf[up.part] = limb(shoulder, elbow, right) * CFrame.new(-up.from * k)
	local fore = limb(elbow, wrist, right)
	body.cf[low.part] = fore * CFrame.new(-low.from * k)
	body.cf[hand.part] = CFrame.new(wrist)
		* (if leg then frame.Rotation else fore.Rotation)
		* CFrame.new(-hand.from * k)
end

-- `hips` is where the pilot sits, facing its -Z. Fills body.cf.
local function pose(body: Body, hips: CFrame, lean: Vector3, head: Vector2, hands: Hands, feet: Hands?)
	local k, b, cf = body.scale, body.bones, body.cf
	local low = hips * CFrame.new(0, body.hipUp * k, 0) * CFrame.Angles(0.06 + lean.X * 0.3, 0, lean.Z * 0.3)
	cf[body.hips] = low
	local chest = low
		* CFrame.new(b.UpperTorso.at * k)
		* CFrame.Angles(lean.X * 0.7, lean.Y, lean.Z * 0.7)
		* CFrame.new(-b.UpperTorso.from * k)
	cf[b.UpperTorso.part] = chest
	cf[b.Head.part] = chest
		* CFrame.new(b.Head.at * k)
		* CFrame.fromOrientation(head.X - 0.06 - lean.X, head.Y - lean.Y, -lean.Z)
		* CFrame.new(-b.Head.from * k)
	for side, goal in hands do
		reach(body, side, (chest * CFrame.new(b[side .. "UpperArm"].at * k)).Position, goal, chest)
	end
	if feet then
		for side, goal in feet do
			reach(body, side, (low * CFrame.new(b[side .. "UpperLeg"].at * k)).Position, goal, hips, true)
		end
	end
	for _, h in body.hats do
		local on = cf[h.on]
		if on then
			cf[h.part] = on * (CFrame.new(h.rel.Position * k) * h.rel.Rotation)
		end
	end
end

-- Puts a person down: hips, sway, head, and where hands and feet are, all in the world.
function Pilot.place(body: Body, hips: CFrame, lean: Vector3, head: Vector2, hands: Hands, feet: Hands)
	pose(body, hips, lean, head, hands, feet)
	for part, cf in body.cf do
		part.CFrame = cf
	end
end

-- ---------------------------------------------------------------- the seat in a live machine
local STICK = { Vector3.new(-1.05, 0.2, -0.95), Vector3.new(1.05, 0.2, -0.95) }
local GRIP = 0.95 -- from the foot of a stick to the hand

local function ease(t: number): number
	local x = math.clamp(t, 0, 1)
	return x * x * (3 - 2 * x)
end
-- It hangs from the ceiling and comes down towards you.
local function handle(at: CFrame, s: number, pull: number): CFrame
	return at * CFrame.new(1.3 * s, (3.45 - 0.35 * pull) * s, -0.75 * s) * CFrame.Angles(0.7 * pull, 0, 0)
end

function Pilot.seat(userId: number, folder: Instance): Seat
	fetch(userId)
	local sticks: { MeshPart } = {}
	for i = 1, 2 do
		local t = Parts.get("podstick")
		if t then
			local s = t:Clone()
			s.Color = Color3.new(1, 1, 1)
			s.Anchored = true
			s.CanCollide, s.CanQuery, s.CanTouch = false, false, false
			s.Parent = folder
			sticks[i] = s
		end
	end
	-- the lever overhead, and two lights: one behind your shoulders and one in front of your face
	local lever: MeshPart? = nil
	local t = Parts.get("podlever")
	if t then
		local l = t:Clone()
		l.Color = Color3.new(1, 1, 1)
		l.Anchored = true
		l.CanCollide, l.CanQuery, l.CanTouch = false, false, false
		l.Parent = folder
		lever = l
	end
	local lamp = Instance.new("Part")
	lamp.Name = "CabinLamp"
	lamp.Size = Vector3.one * 0.1
	lamp.Transparency = 1
	lamp.Anchored = true
	lamp.CanCollide, lamp.CanQuery, lamp.CanTouch, lamp.CastShadow = false, false, false, false
	for _, name in { "Back", "Front" } do
		local spot = Instance.new("Attachment")
		spot.Name = name
		spot.Parent = lamp
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 214, 150)
		light.Brightness = if name == "Back" then 2.6 else 1.5
		light.Shadows = false
		light.Enabled = false
		light.Parent = spot
	end
	lamp.Parent = folder
	return {
		userId = userId,
		folder = folder,
		body = nil,
		scale = 1,
		sticks = sticks,
		sheer = 0,
		lean = Vector3.zero,
		leanVel = Vector3.zero,
		head = Vector2.zero,
		grip = { Vector2.zero, Vector2.zero },
		act = nil,
		actAt = 0,
		lever = lever,
		lamp = lamp,
		lit = false,
	}
end

-- The cabin lights are for whoever looks in. From the seat they would only bleach the dashboard.
local function shine(seat: Seat)
	if seat.lamp then
		for _, d in seat.lamp:GetDescendants() do
			if d:IsA("PointLight") then
				d.Enabled = seat.lit and seat.sheer < 1
			end
		end
	end
end
function Pilot.light(seat: Seat, on: boolean)
	seat.lit = on
	shine(seat)
end

local function veil(seat: Seat)
	local t = seat.sheer
	shine(seat)
	for _, s in seat.sticks do
		s.LocalTransparencyModifier = t
	end
	if seat.lever then
		seat.lever.LocalTransparencyModifier = t
	end
	if seat.body then
		for _, p in seat.body.all do
			p.LocalTransparencyModifier = t
			for _, d in p:GetChildren() do
				if d:IsA("Decal") then -- a classic face
					d.LocalTransparencyModifier = t
				end
			end
		end
	end
end

function Pilot.fade(seat: Seat, sheer: number)
	if seat.sheer ~= sheer then
		seat.sheer = sheer
		veil(seat)
	end
end

-- What a person does with their hands and body for a moment. A new thing takes over from the last one.
local LASTS: { [string]: number } = { lever = 0.95, duck = 0.6, fist = 1.5, cheer = 1.7 }
function Pilot.act(seat: Seat, what: string)
	local busy = seat.act ~= nil and os.clock() - seat.actAt < LASTS[seat.act :: string]
	if what == "duck" and (busy or os.clock() - seat.actAt < 1.1) then
		return -- a hail of small hits is one flinch, not twenty
	end
	seat.act, seat.actAt = what, os.clock()
end

function Pilot.resize(seat: Seat, scale: number)
	seat.scale = scale
	local lamp, lever = seat.lamp, seat.lever
	if lamp then
		for _, spot in lamp:GetChildren() do
			if spot:IsA("Attachment") then
				spot.Position = (if spot.Name == "Back" then Vector3.new(0, 3.1, 1.1) else Vector3.new(0, 2.9, -1.5))
					* scale
				local light = spot:FindFirstChildOfClass("PointLight")
				if light then
					light.Range = 5.5 * scale
				end
			end
		end
	end
	if lever then
		local t = Parts.get("podlever")
		if t then
			lever.Size = t.Size * scale
		end
	end
	if seat.body then
		resize(seat.body, scale)
	end
	for _, s in seat.sticks do
		local t = Parts.get("podstick")
		if t then
			s.Size = t.Size * scale
		end
	end
end

export type Move = {
	push: Vector3, -- how the machine accelerates, in its own frame; the pilot sways against it
	look: Vector2, -- pitch and yaw of the aim, seen from the chest
	left: Vector2, -- sticks: x to the right, y forward, -1 to 1
	right: Vector2,
	jolt: number,
}

-- One frame of a seated pilot. `at` is the hip point in the world. Adds its parts to the lists for BulkMoveTo.
function Pilot.step(seat: Seat, at: CFrame, m: Move, dt: number, parts: { BasePart }, to: { CFrame })
	local body = seat.body
	if body == nil or (not body.real and source[seat.userId]) then
		if body then
			body.model:Destroy()
		end
		body = Pilot.body(seat.userId)
		seat.body = body
		if body == nil then
			return
		end
		resize(body, seat.scale)
		body.model.Parent = seat.folder
		veil(seat)
	end
	if seat.sheer >= 1 then
		return
	end
	local b = body :: Body
	-- A loose spring in the waist: leaning into turns, thrown back by a dash.
	local goal = Vector3.new(m.push.Z, 0, m.push.X)
	seat.leanVel += ((goal - seat.lean) * 70 - seat.leanVel * 10) * dt
	seat.leanVel += Vector3.new(m.jolt, 0, 0)
	seat.lean += seat.leanVel * dt
	seat.lean = Vector3.new(math.clamp(seat.lean.X, -0.35, 0.35), 0, math.clamp(seat.lean.Z, -0.35, 0.35))
	seat.head = seat.head:Lerp(
		Vector2.new(math.clamp(m.look.X, -0.6, 0.7), math.clamp(m.look.Y, -1.1, 1.1)),
		math.min(1, dt * 14)
	)
	local s = seat.scale
	local grips: { Vector3 } = {}
	for i, want in { m.left, m.right } do
		seat.grip[i] = seat.grip[i]:Lerp(want, math.min(1, dt * 16))
		local tilt = seat.grip[i]
		local stick = at * CFrame.new(STICK[i] * s) * CFrame.Angles(-tilt.Y * 0.32, 0, -tilt.X * 0.32)
		grips[i] = (stick * CFrame.new(0, GRIP * s, 0)).Position
		local mesh = seat.sticks[i]
		if mesh then
			table.insert(parts, mesh)
			table.insert(to, stick * CFrame.new(((mesh:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * s))
		end
	end
	-- Moments: `w` says how far you are into one, 0 is hands on the sticks.
	local lean, head, sink, pull = seat.lean, seat.head, 0, 0
	local act = seat.act
	if act then
		local t = os.clock() - seat.actAt
		local last = LASTS[act]
		if t > last then
			seat.act = nil
		else
			local w = ease(t / 0.16) * ease((last - t) / 0.24)
			if act == "duck" then
				sink = 0.5 * w
				lean += Vector3.new(-0.32 * w, 0, 0)
				head += Vector2.new(-0.4 * w, 0)
			elseif act == "lever" then
				pull = ease((t - 0.22) / 0.16) * ease((last - t) / 0.24)
				local hold = handle(at, s, pull) * CFrame.new(0, -GRIP * s, 0)
				grips[2] = grips[2]:Lerp(hold.Position, w)
				head += Vector2.new(0.25 * w * (1 - pull), -0.45 * w * (1 - pull))
			else
				local pump = math.abs(math.sin(math.max(0, t - 0.12) * 7.5)) * 0.5
				for i = 1, 2 do
					if i == 2 or act == "cheer" then
						local up = Vector3.new(if i == 2 then 1.45 else -1.45, 2.65 + pump, -0.55)
						grips[i] = grips[i]:Lerp((at * CFrame.new(up * s)).Position, w)
					end
				end
				lean += Vector3.new(0.08 * w, 0, 0)
				head += Vector2.new(0.15 * w, 0)
			end
		end
	end
	if seat.lever then
		table.insert(parts, seat.lever)
		table.insert(
			to,
			handle(at, s, pull) * CFrame.new(((seat.lever:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * s)
		)
	end
	if seat.lamp then
		table.insert(parts, seat.lamp)
		table.insert(to, at)
	end
	pose(b, at * CFrame.new(0, -sink * s, 0), lean, head, { Left = grips[1], Right = grips[2] })
	for _, p in b.all do
		local cf = b.cf[p]
		if cf then
			table.insert(parts, p)
			table.insert(to, cf)
		end
	end
end

function Pilot.drop(seat: Seat)
	if seat.body then
		seat.body.model:Destroy()
		seat.body = nil
	end
	for _, s in seat.sticks do
		s:Destroy()
	end
	table.clear(seat.sticks)
	if seat.lever then
		seat.lever:Destroy()
		seat.lever = nil
	end
	if seat.lamp then
		seat.lamp:Destroy()
		seat.lamp = nil
	end
end

-- A still pilot for a picture: sits at `at` with both hands on the sticks.
function Pilot.statue(userId: number, scale: number, at: CFrame, into: Instance)
	local parent = Instance.new("Model")
	parent.Name = "Crew"
	parent.Parent = into
	local body = Pilot.body(userId)
	if body == nil then
		return
	end
	resize(body, scale)
	local grips: { Vector3 } = {}
	for i, foot in STICK do
		local stick = at * CFrame.new(foot * scale)
		grips[i] = (stick * CFrame.new(0, GRIP * scale, 0)).Position
		local t = Parts.get("podstick")
		if t then
			local s = t:Clone()
			s.Size = t.Size * scale
			s.CFrame = stick * CFrame.new(((t:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * scale)
			s.Anchored = true
			s.Parent = parent
		end
	end
	pose(body, at, Vector3.zero, Vector2.new(0.05, 0.15), { Left = grips[1], Right = grips[2] })
	for p, cf in body.cf do
		p.CFrame = cf
	end
	body.model.Parent = parent
end

-- ---------------------------------------------------------------- your own arms, seen from the seat
export type Arms = { body: Body, real: boolean }
function Pilot.arms(userId: number, scale: number, parent: Instance): Arms?
	local body = Pilot.body(userId)
	if body == nil then
		return nil
	end
	for _, h in body.hats do
		h.part:Destroy()
	end
	table.clear(body.hats)
	for _, name in { "Head", "UpperTorso" } do
		body.bones[name].part:Destroy()
	end
	body.hips:Destroy()
	body.all = {}
	for _, d in body.model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CastShadow = false
			table.insert(body.all, d)
		end
	end
	resize(body, scale)
	body.model.Name = "Hands"
	body.model.Parent = parent
	return { body = body, real = body.real }
end

function Pilot.better(arms: Arms, userId: number): boolean
	return not arms.real and source[userId] ~= nil
end

-- Hands on two points; the shoulders sit left and right of `chest`, and lean over to what is out of reach.
function Pilot.poseArms(arms: Arms, chest: CFrame, wide: number, hands: Hands, parts: { BasePart }, to: { CFrame })
	local body = arms.body
	for side, goal in hands do
		local s = if side == "Right" then 1 else -1
		local shoulder = (chest * CFrame.new(wide * s, 0, 0)).Position
		local arm, away = body.arms[side], goal - shoulder
		local short = away.Magnitude - (arm.upper + arm.lower + arm.hand) * body.scale * 0.94
		if short > 0 then
			shoulder += away.Unit * short
		end
		reach(body, side, shoulder, goal, chest)
	end
	for _, p in body.all do
		local cf = body.cf[p]
		if cf then
			table.insert(parts, p)
			table.insert(to, cf)
		end
	end
end

function Pilot.hand(arms: Arms, side: string): (BasePart, CFrame)
	local p = arms.body.bones[side .. "Hand"].part
	return p, arms.body.cf[p] or p.CFrame
end

return Pilot
