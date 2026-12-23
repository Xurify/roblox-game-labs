--!strict
-- Critters: every prop in the house. Still ones are just objects. Anything an actor is hiding in comes
-- alive: it hops, squashes, grows eyes and little boots, and freezes with a clink when somebody looks.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = script.Parent.Parent.Kit
local Dress = require(Kit.Dress)
local Mesh = require(Kit.Mesh)
local Alive = require(script.Parent.Alive)
local ClearView = require(script.Parent.ClearView)
local Furniture = require(script.Parent.Furniture)
local Hall = require(script.Parent.Hall)
local Lamps = require(script.Parent.Lamps)
local Props = require(script.Parent.Props)
local Skins = require(script.Parent.Skins)

local Critters = {}

local RGB = Color3.fromRGB
local V3 = Vector3.new
local CF, ANG = CFrame.new, CFrame.Angles
local FACE = Enum.Material.SmoothPlastic

local folder = Instance.new("Folder")
folder.Name = "Critters"
folder.Parent = workspace
Critters.folder = folder

export type Critter = {
	id: string,
	kind: string,
	model: Model,
	body: MeshPart,
	bodyOffset: Vector3,
	bodyFull: Vector3,
	eyes: { MeshPart },
	eyeHidden: { boolean },
	lids: { MeshPart },
	feet: { MeshPart },
	footFull: { Vector3 },
	footOffset: { Vector3 },
	footHidden: { boolean },
	card: Instance?,
	face: Props.Face,
	scale: number,
	at: CFrame,
	speed: number,
	phase: number,
	squash: number,
	squashV: number,
	still: number,
	open: number,
	awake: number,
	look: number,
	blink: number,
	fear: number,
	mine: boolean,
}
Critters.all = {} :: { [Model]: Critter }
Critters.still = {} :: { [Model]: MeshPart }
-- set by the game client
Critters.onStep = nil :: ((c: Critter) -> ())?
Critters.onStill = nil :: ((c: Critter) -> ())?

local parts: { [string]: MeshPart } = {}
function Critters.part(name: string): MeshPart?
	return parts[string.lower(name)]
end

local function sculpt()
	local b = Mesh.new()
	b:blob(V3(1, 1.16, 0.62), 3, nil, RGB(255, 252, 244))
	b:blob(V3(0.56, 0.68, 0.3), 2, CF(0, -0.02, -0.22), RGB(52, 34, 66))
	b:blob(V3(0.2, 0.22, 0.12), 1, CF(0.12, 0.17, -0.36), RGB(255, 255, 255))
	b:blob(V3(0.1, 0.1, 0.1), 1, CF(-0.1, -0.15, -0.36), RGB(230, 220, 255))
	local eye = b:build({ smooth = 70, material = FACE, name = "Eye" })
	b = Mesh.new()
	b:blob(V3(1, 0.62, 1.5), 3, CF(0, 0.3, -0.2), RGB(240, 116, 100))
	b:blob(V3(0.8, 0.8, 0.8), 2, CF(0, 0.6, 0.25), RGB(240, 116, 100))
	b:lathe(
		{ Vector2.new(0.34, 0.8), Vector2.new(0.44, 0.9), Vector2.new(0.42, 1.1), Vector2.new(0.3, 1.14) },
		12,
		CF(0, 0, 0.25),
		RGB(255, 240, 216)
	)
	b:blob(V3(0.98, 0.2, 1.5), 2, CF(0, 0.08, -0.2), RGB(92, 62, 130))
	local foot = b:build({ smooth = 70, material = FACE, name = "Foot" })
	-- what flies out when a toy pops: buttons, cotton tufts and stars
	b = Mesh.new()
	Furniture.sewingButton(b, CF(0, 0, 0), 0.5, RGB(255, 150, 126))
	local button = b:build({ smooth = 60, material = FACE, name = "Button" })
	b = Mesh.new()
	b:blob(V3(0.9, 0.72, 0.84), 2, nil, RGB(255, 246, 232), Mesh.rough(0.3, 2.4, 3))
	local tuft = b:build({ smooth = 80, material = FACE, name = "Tuft" })
	b = Mesh.new()
	b:extrude(Props.star(5, 0.56, 0.26), 0.24, 0.07, nil, RGB(255, 214, 118))
	local star = b:build({ smooth = 40, material = FACE, name = "Star" })
	local made: { [string]: any } = { eye = eye, foot = foot, button = button, tuft = tuft, star = star }
	for name, p in made do
		if p then
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			p.CastShadow = false
			p:SetAttribute("Full", p.Size)
			parts[name] = p
		end
	end
end

local TINT: { [string]: { Color3 } } = {
	Frosted = { RGB(176, 220, 255), RGB(220, 245, 255) },
	Volcanic = { RGB(255, 120, 80), RGB(255, 150, 60) },
	Glitched = { RGB(190, 120, 255), RGB(90, 255, 220) },
	VoidForged = { RGB(110, 70, 170), RGB(170, 90, 255) },
	Golden = { RGB(255, 206, 90), RGB(255, 230, 140) },
}

local function finishLook(body: MeshPart, model: Model, keep: Dress.Keep)
	local function apply()
		local mutation = model:GetAttribute("Mutation")
		local look = if type(mutation) == "string" then TINT[mutation] else nil
		if look then
			body.Color = look[1]
			body.Reflectance = if mutation == "Golden" then 0.22 elseif mutation == "Frosted" then 0.12 else 0
			if not body:FindFirstChild("RareGlow") then
				local h = Instance.new("Highlight")
				h.Name = "RareGlow"
				h.FillColor = look[2]
				h.FillTransparency = 0.72
				h.OutlineTransparency = 1
				h.DepthMode = Enum.HighlightDepthMode.Occluded
				h.Parent = body
			end
		end
	end
	apply()
	keep(model:GetAttributeChangedSignal("Mutation"):Connect(apply))
end

local function hideModel(model: Model, keep: Dress.Keep)
	local function one(d: Instance)
		if not d:IsA("BasePart") then
			if d:IsA("Decal") then
				d.Transparency = 1
			end
			return
		end
		d.Transparency = 1
		d.CastShadow = false
		keep(d:GetPropertyChangedSignal("Transparency"):Connect(function()
			if d.Transparency < 1 then
				d.Transparency = 1
			end
		end))
	end
	for _, d in model:GetDescendants() do
		one(d)
	end
	keep(model.DescendantAdded:Connect(one))
end

local rounds: Instance? = nil
local actors: Instance? = nil
local myCard: Instance? = nil
local wallCache: { Instance } = {}
local wallDirty = true
local function actorAttr(id: string, name: string): any
	local f = actors and (actors :: Instance):FindFirstChild(id)
	return f and f:GetAttribute(name)
end
local function myRole(): any
	local me = Players.LocalPlayer
	if not (me and actors) then
		return nil
	end
	if not (myCard and myCard.Parent == actors) then
		myCard = (actors :: Instance):FindFirstChild("P" .. me.UserId)
	end
	return myCard and myCard:GetAttribute("Role")
end

-- Where every Collector stands and which way they look. Filled by the Collector module each frame.
Critters.hunters = {} :: { [string]: CFrame }

-- What your own eyes do while he sniffs at you; nil the rest of the time.
Critters.drama = nil :: { open: number, size: number, shake: number }?

-- 0 = nobody looks, 1 = a Collector has this spot in view.
function Critters.danger(p: Vector3, reach: number): number
	local worst = 0
	for _, cf in Critters.hunters do
		local d = p - cf.Position
		local dist = d.Magnitude
		if dist < reach then
			local dot = if dist > 0.1 then d.Unit:Dot(cf.LookVector) else 1
			local near = 1 - dist / reach
			worst = math.max(worst, if dot > 0.45 then near else near * 0.35)
		end
	end
	return worst
end

local function watched(p: Vector3): boolean
	for _, cf in Critters.hunters do
		local d = p - cf.Position
		if d.Magnitude < 34 and d.Unit:Dot(cf.LookVector) > 0.5 then
			return true
		end
	end
	return false
end

local function animate(c: Critter, t: number, dt: number)
	local model = c.model
	if not model.Parent then
		return
	end
	local goal = model:GetPivot()
	local camera = workspace.CurrentCamera
	if not c.mine and camera and (goal.Position - camera.CFrame.Position).Magnitude > 110 then
		if (goal.Position - c.at.Position).Magnitude > 0.05 then
			c.at = goal
			c.body.CFrame = goal * CF(c.bodyOffset)
		end
		return
	end
	local before = c.at.Position
	if (goal.Position - before).Magnitude > 14 then
		c.at = goal
		before = goal.Position
	else
		c.at = c.at:Lerp(goal, if c.mine then 1 - math.exp(-dt * 40) else 1 - math.exp(-dt * 14))
	end
	local moved = c.at.Position - before
	local speed = math.sqrt(moved.X * moved.X + moved.Z * moved.Z) / math.max(dt, 1 / 240)
	c.speed += (speed - c.speed) * math.min(1, dt * 12)
	local air = moved.Y / math.max(dt, 1 / 240)
	local running = c.speed > 2.2
	local h = c.face.h * c.scale
	local hop, roll, pitch = 0, 0, 0
	if running then
		if c.still > 0.25 then
			c.squashV -= 5
		end
		c.still = 0
		local was = math.floor(c.phase / math.pi)
		c.phase += dt * (7.5 + c.speed * 0.32)
		local s = math.sin(c.phase)
		hop = math.abs(s) * math.clamp(h * 0.24, 0.6, 1.3) * math.min(1, c.speed / 8)
		roll = math.sin(c.phase) * 0.12
		pitch = -0.1 * math.min(1, c.speed / 14)
		if math.floor(c.phase / math.pi) ~= was then
			c.squashV -= 3.4
			if Critters.onStep then
				Critters.onStep(c)
			end
		end
	else
		if c.still == 0 then
			c.phase = 0
			c.squashV -= 6
			if Critters.onStill then
				Critters.onStill(c)
			end
		end
		c.still += dt
	end
	-- a stiff little spring for squash and stretch
	c.squashV += (-c.squash * 340 - c.squashV * 17) * dt
	c.squash = math.clamp(c.squash + c.squashV * dt, -0.32, 0.3)
	local sy = 1 + c.squash + math.clamp(air * 0.006, -0.12, 0.16)
	local sx = 1 / math.sqrt(sy)

	local seen = watched(c.at.Position)
	if not (c.card and c.card.Parent == actors) then
		c.card = actors and (actors :: Instance):FindFirstChild(c.id)
	end
	local locked = c.card ~= nil and c.card:GetAttribute("Locked") == true
	local iHunt = myRole() == "hunter"
	local awake = 1
	if seen or (locked and not c.mine) then
		awake = 0
	elseif iHunt and camera then
		-- a Collector only ever catches the tail end of it
		local d = c.at.Position - camera.CFrame.Position
		if d.Magnitude < 70 and d.Unit:Dot(camera.CFrame.LookVector) > 0.72 then
			awake = 0
		end
	end
	local drama = if c.mine then Critters.drama else nil
	if drama then
		awake = 1
	end
	c.awake += (awake - c.awake) * math.min(1, dt * (if awake == 0 then 22 else 7))
	c.fear += (math.min(1, Critters.danger(c.at.Position, 30) * 1.6) - c.fear) * math.min(1, dt * 6)
	c.blink -= dt
	if c.blink < -0.13 then
		c.blink = 1.4 + math.random() * 3.2
	end
	local open = if c.blink < 0 then 0.08 else 1 + c.fear * 0.28
	if drama then
		c.open += (drama.open - c.open) * math.min(1, dt * 20)
		open = c.open
	else
		c.open = open
	end

	local lift = if drama then 0 else c.awake * 0.55 * c.scale * (if c.face.feet > 0 then 1 else 0)
	local shiver = if drama
		then math.sin(t * 70) * drama.shake
		elseif c.fear > 0.55 and c.awake > 0.5 then math.sin(t * 60) * 0.03 * c.fear
		else 0
	local at = c.at * CF(shiver, hop + lift, 0) * ANG(pitch, 0, roll)
	local body = c.body
	local base = c.bodyOffset
	local size = c.bodyFull
	body.Size = V3(size.X * sx, size.Y * sy, size.Z * sx)
	body.CFrame = at * CF(base.X * sx, base.Y * sy, base.Z * sx)

	-- eyes: forward while running; your own prop peeks back at you when it rests
	local wish = 0
	if c.mine and camera and c.still > 0.35 then
		local d = c.at:VectorToObjectSpace(camera.CFrame.Position - c.at.Position)
		wish = math.atan2(-d.X, -d.Z)
	end
	local diff = (wish - c.look + math.pi) % (math.pi * 2) - math.pi
	c.look += diff * math.min(1, dt * 9)
	local f = c.face
	local size0 = f.size * 1.5 * c.scale * c.awake * (if drama then drama.size else 1)
	local hideEyes = size0 < 0.06
	local turn = if not hideEyes then at * CF(0, f.y * c.scale * sy, 0) * ANG(0, c.look, 0) else CFrame.identity
	local eyeZ = ((f.z + (if f.z < 0 then -0.07 else 0.07)) * c.scale) * -sx * (if f.z < 0 then -1 else 1)
	local eyeSize = if not hideEyes then V3(size0, math.max(0.05, size0 * 1.16 * open), size0 * 0.72) else Vector3.zero
	for i, eye in c.eyes do
		if hideEyes then
			if not c.eyeHidden[i] then
				c.eyeHidden[i] = true
				eye.Transparency = 1
			end
			continue
		end
		if c.eyeHidden[i] then
			c.eyeHidden[i] = false
			eye.Transparency = 0
		end
		local s = if i == 1 then -1 else 1
		eye.Size = eyeSize
		eye.CFrame = turn * CF(s * f.gap * c.scale * 0.68, 0, eyeZ)
	end
	local hideFeet = c.awake < 0.06 or f.feet <= 0 or drama ~= nil
	for i, foot in c.feet do
		if hideFeet then
			if not c.footHidden[i] then
				c.footHidden[i] = true
				foot.Transparency = 1
			end
			continue
		end
		if c.footHidden[i] then
			c.footHidden[i] = false
			foot.Transparency = 0
		end
		local s = if i == 1 then -1 else 1
		local k = 0.95 * c.scale * c.awake
		foot.Size = c.footFull[i] * k
		local step = if running then math.sin(c.phase + (if i == 1 then 0 else math.pi)) else 0
		local offset = c.footOffset[i] * k
		foot.CFrame = c.at
			* CF(s * f.feet * c.scale, math.max(0, step) * 0.7 * c.scale + hop * 0.5, -step * 0.7 * c.scale)
			* CF(offset)
	end
end

function Critters.start()
	rounds = ReplicatedStorage:WaitForChild("RoundInfo", 10)
	actors = ReplicatedStorage:WaitForChild("ActorInfo", 10)
	CollectionService:GetInstanceAddedSignal("PP_Wall"):Connect(function()
		wallDirty = true
	end)
	CollectionService:GetInstanceRemovedSignal("PP_Wall"):Connect(function()
		wallDirty = true
	end)
	sculpt()
	-- the toys in the hall come first: they are in the title picture
	local first: { [string]: boolean } = {}
	for _, inst in CollectionService:GetTagged("PP_Prop") do
		local kind = tostring(inst:GetAttribute("Kind"))
		if inst:IsA("Model") and not first[kind] and Hall.contains(inst:GetPivot().Position) then
			first[kind] = true
			Props.get(kind)
		end
	end
	Critters.hall = true
	Dress.on("PP_Prop", function(inst, keep)
		local model = inst :: Model
		local kind = tostring(model:GetAttribute("Kind"))
		local template = Props.get(kind)
		if not template or not model.Parent then
			return
		end
		local id = model:GetAttribute("ActorId")
		local waited = 0
		while type(id) ~= "string" and model.Name == "Disguise" and waited < 1 do
			waited += task.wait()
			id = model:GetAttribute("ActorId")
		end
		hideModel(model, keep)
		local scale = model:GetScale()
		if type(id) ~= "string" then
			local body = Mesh.place(template, model:GetPivot(), folder, scale)
			keep(body)
			keep(Lamps.shadowPart(body, body.Position))
			keep(ClearView.add(body))
			finishLook(body, model, keep)
			Critters.still[model] = body
			keep(function()
				Critters.still[model] = nil
			end)
			local main = model.PrimaryPart
			if main then
				keep(main:GetPropertyChangedSignal("CFrame"):Connect(function()
					body.CFrame = model:GetPivot() * CF((template:GetAttribute("Offset") :: Vector3) * scale)
				end))
			end
			return
		end
		local body = Mesh.place(template, model:GetPivot(), folder, scale)
		body:SetAttribute("Full", template.Size)
		keep(body)
		local owner = Players.LocalPlayer
		if not owner or id ~= "P" .. owner.UserId then
			keep(ClearView.add(body))
		end
		local function wear()
			-- a skin is only ever for friends: whoever holds the lantern sees a plain toy
			local me = Players.LocalPlayer
			local hunting = me and actorAttr("P" .. me.UserId, "Role") == "hunter"
			if model:GetAttribute("Mutation") == nil then
				Skins.wear(body, if hunting then "Classic" else actorAttr(id :: string, "Skin"))
			end
		end
		wear()
		local card = actors and (actors :: Instance):FindFirstChild(id)
		if card then
			keep(card:GetAttributeChangedSignal("Skin"):Connect(wear))
		end
		finishLook(body, model, keep)
		local eyes, feet = {}, {}
		local footFull, footOffset = {}, {}
		local eyeHidden, footHidden = {}, {}
		for _ = 1, 2 do
			local e, f = Critters.part("eye"), Critters.part("foot")
			if e and f then
				local e1, f1 = e:Clone(), f:Clone()
				f1:SetAttribute("Full", f.Size)
				e1.Parent, f1.Parent = folder, folder
				table.insert(eyes, keep(e1))
				table.insert(feet, keep(f1))
				table.insert(footFull, f.Size)
				table.insert(footOffset, (f:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
				table.insert(eyeHidden, false)
				table.insert(footHidden, false)
			end
		end
		local me = Players.LocalPlayer
		local c: Critter = {
			id = id :: string,
			kind = kind,
			model = model,
			body = body,
			bodyOffset = ((body:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * scale,
			bodyFull = template.Size * scale,
			eyes = eyes,
			eyeHidden = eyeHidden,
			lids = {},
			feet = feet,
			footFull = footFull,
			footOffset = footOffset,
			footHidden = footHidden,
			card = card,
			face = Props.face(kind),
			scale = scale,
			at = model:GetPivot(),
			speed = 0,
			phase = 0,
			squash = -0.32,
			squashV = 9,
			still = 0,
			open = 1,
			awake = 0,
			look = 0,
			blink = 1,
			fear = 0,
			mine = me ~= nil and id == "P" .. me.UserId,
		}
		Critters.all[model] = c
		keep(function()
			Critters.all[model] = nil
		end)
		keep(Alive.add(Vector3.zero, 1e9, function(t, dt)
			animate(c, t, dt)
		end))
	end)
end

-- A quick squash for any prop, still or alive.
function Critters.bump(model: Model, power: number)
	local c = Critters.all[model]
	if c then
		c.squashV -= power
	end
end

-- Does a toy in the same room stand behind this box, seen from `eye`? Alive or not: the answer gives nobody away.
local walls = RaycastParams.new()
walls.FilterType = Enum.RaycastFilterType.Include
function Critters.behind(eye: Vector3, box: CFrame, half: Vector3, reach: number): boolean
	local function there(body: BasePart): boolean
		local at = body.Position
		local far = (at - eye).Magnitude
		return far < reach
			and far > (box.Position - eye).Magnitude
			and ClearView.crosses(box, half, 0, eye, at)
			and workspace:Raycast(eye, at - eye, walls) == nil
	end
	if wallDirty then
		wallCache = CollectionService:GetTagged("PP_Wall")
		wallDirty = false
	end
	walls.FilterDescendantsInstances = wallCache
	for _, body in Critters.still do
		if there(body) then
			return true
		end
	end
	for _, c in Critters.all do
		if there(c.body) then
			return true
		end
	end
	return false
end

function Critters.mine(): Critter?
	for _, c in Critters.all do
		if c.mine then
			return c
		end
	end
	return nil
end

Critters.roundInfo = function(): Instance?
	return rounds
end

return Critters
