--!strict
-- The cast: dresses every rig (guests, rivals, players, decoys) from its Look attribute and animates it.
-- One system for everybody, so a copied disguise moves exactly like the guest it came from.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Looks = require(ReplicatedStorage.Shared.Sim.Looks)
local Rig = require(ReplicatedStorage.Shared.Rig)
local Tailor = require(script.Parent.Tailor)

local Cast = {}
local V3, CF, Ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, clamp = math.sin, math.cos, math.clamp

type Joint = { motor: Motor6D, base: CFrame, now: CFrame }
type Actor = {
	model: Model,
	root: BasePart,
	look: string,
	rare: string,
	gown: boolean,
	role: string,
	seed: number,
	phase: number,
	speed: number,
	facing: number,
	turn: number,
	joints: { [string]: Motor6D },
	parts: { Instance },
	fadeParts: { BasePart },
	pose: string?,
	flipping: boolean,
	ghost: number?,
	place: string?,
	partner: Vector3?,
	think: number,
	flash: SpotLight?,
	step: number,
}
local actors: { [Model]: Actor } = {}
local pendingModels: { [Model]: boolean } = {}
local poiCache: { { pos: Vector3, kind: string } } = {}
local poiReady = false
local watchedFolders = false
Cast.actors = actors
Cast.onFlip = nil :: ((Model, Vector3) -> ())?
Cast.onStep = nil :: ((Model, Vector3, number) -> ())?

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function hash(s: string): number
	local h = 7
	for i = 1, #s do
		h = (h * 31 + string.byte(s, i)) % 1000003
	end
	return h
end

local function strip(actor: Actor)
	for _, p in actor.parts do
		p:Destroy()
	end
	table.clear(actor.parts)
	table.clear(actor.fadeParts)
	actor.flash = nil
	for _, n in { "elbowL", "elbowR", "kneeL", "kneeR", "skirt" } do
		actor.joints[n] = nil :: any
	end
end

local function part(model: Model, name: string): BasePart?
	local p = model:FindFirstChild(name)
	return if p and p:IsA("BasePart") then p else nil
end

-- Which pieces are cut from the costume's own cloth, and how far each takes a mutation's dye.
local CLOTH: { [string]: number } = {
	coat = 0.62,
	upperArm = 0.62,
	foreArm = 0.62,
	bodice = 0.62,
	skirtBell = 0.7,
	skirtColumn = 0.7,
	lapels = 0.9,
	thigh = 0.4,
	shin = 0.4,
}

-- A rare outfit is woven differently: the wearer's cloth takes its colour, wherever they are seen.
local function weave(actor: Actor)
	local dye = Rig.mutationColor(actor.rare)
	if not dye then
		return
	end
	for _, p in actor.parts do
		local depth = CLOTH[p.Name]
		if depth and p:IsA("BasePart") and not (actor.gown and p.Name == "shin") then
			p.Color = p.Color:Lerp(dye, depth)
			if actor.rare == "ghost" then
				p.Transparency = 0.3
			end
		end
	end
end

local function wear(actor: Actor, look: Looks.Look)
	local model = actor.model
	local torso, head = part(model, "Torso"), part(model, "Head")
	local la, ra = part(model, "LeftArm"), part(model, "RightArm")
	local ll, rl = part(model, "LeftLeg"), part(model, "RightLeg")
	if not (torso and head and la and ra and ll and rl) then
		return
	end
	strip(actor)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and not d:GetAttribute("Cast") then
			d.Transparency = 1
			d.CastShadow = false
		end
	end
	local gown = Looks.isGown(look)
	actor.gown = gown
	actor.role = look.role
	local top, bottom = rgb(look.top), rgb(look.bottom)
	local skin, hair, accent = rgb(look.skin), rgb(look.hair), rgb(look.accent)
	local h = hash(Looks.encode(look))

	local function fix(name: string, to: BasePart, color: Color3?, at: CFrame?): MeshPart?
		local p, offset = Tailor.cut(name, color)
		if not p then
			return nil
		end
		p:SetAttribute("Cast", true)
		local c0 = (at or CFrame.identity) * CF(offset)
		p.CFrame = to.CFrame * c0
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = to, p
		w.C0 = c0
		w.Parent = p
		p.Parent = model
		table.insert(actor.parts, p)
		table.insert(actor.fadeParts, p)
		return p
	end
	-- A jointed piece: pivots at `at` on the carrier.
	local function hinge(key: string, name: string, to: BasePart, at: CFrame, color: Color3?): MeshPart?
		local p, offset = Tailor.cut(name, color)
		if not p then
			return nil
		end
		p:SetAttribute("Cast", true)
		p.CFrame = to.CFrame * at * CF(offset)
		local m = Instance.new("Motor6D")
		m.Part0, m.Part1 = to, p
		m.C0 = at
		m.C1 = CF(-offset)
		m.Parent = p
		p.Parent = model
		table.insert(actor.parts, p)
		table.insert(actor.fadeParts, p)
		actor.joints[key] = m
		return p
	end

	fix("head", head, skin)
	local hairMesh = ({
		bun = "hairBun",
		tiara = "hairBun",
		wave = "hairWave",
		feather = "hairBob",
		bob = "hairBob",
		side = "hairSide",
		mask = "hairSide",
	})[look.hat] or "hairSlick"
	fix(hairMesh, head, hair)
	if look.hat == "cap" then
		fix("cap", head, top)
	elseif look.hat == "beret" or look.hat == "fedora" then
		fix(look.hat, head, if look.hat == "fedora" then top:Lerp(Color3.new(0, 0, 0), 0.25) else accent)
	elseif look.hat == "tophat" or look.hat == "tiara" then
		fix(look.hat, head)
	elseif look.hat == "feather" or look.hat == "mask" then
		fix(look.hat, head, if look.hat == "mask" then accent else top:Lerp(Color3.new(1, 1, 1), 0.3))
	end

	local sleeve, glove = top, Color3.fromRGB(248, 242, 230)
	if gown then
		fix("bodice", torso, top)
		fix("shoulders", torso, skin)
		fix("pearls", torso)
		hinge("skirt", if h % 2 == 0 then "skirtBell" else "skirtColumn", torso, CF(0, -0.35, 0), top)
	else
		fix("coat", torso, top)
		fix("shirt", torso)
		if look.role == "staff" then
			fix("vest", torso)
			fix("bowtie", torso, accent)
		elseif look.role == "security" then
			fix("belt", torso)
		else
			fix("lapels", torso, if look.role == "vip" then accent else top:Lerp(Color3.fromRGB(20, 16, 24), 0.55))
			fix("bowtie", torso, accent)
			if look.role == "vip" then
				fix("sash", torso, Color3.fromRGB(176, 40, 52))
			end
		end
	end
	for _, side in { "L", "R" } do
		local arm, leg = if side == "L" then la else ra, if side == "L" then ll else rl
		local shoulder = CF(0, 0.72, 0)
		fix(if gown then "bareArm" else "upperArm", arm, if gown then skin else sleeve, shoulder)
		local fore = hinge(
			"elbow" .. side,
			if gown then "gloveArm" else "foreArm",
			arm,
			shoulder * CF(0, -0.95, 0),
			if gown then glove else sleeve
		)
		if fore then
			-- Hands and props ride the forearm, whose centre is offset from the elbow.
			local _, offset = Tailor.cut(if gown then "gloveArm" else "foreArm")
			local toElbow = CF(-offset)
			fix("hand", fore, glove, toElbow)
			if look.role == "security" and side == "R" then
				local lamp = fix("torch", fore, nil, toElbow)
				if lamp then
					local eye = Instance.new("Attachment")
					eye.CFrame = Ang(-math.pi / 2, 0, 0)
					eye.Parent = lamp
					local light = Instance.new("SpotLight")
					light.Angle = 46
					light.Range = 26
					light.Brightness = 1.6
					light.Color = Color3.fromRGB(255, 238, 190)
					light.Face = Enum.NormalId.Front
					light.Parent = lamp
					actor.flash = light
				end
			elseif look.role == "staff" and side == "L" then
				fix("tray", fore, nil, toElbow * CF(0, -1.2, -0.2) * Ang(-math.pi / 2, 0, 0))
			elseif look.role ~= "security" and side == "R" and h % 3 ~= 0 then
				fix("flute", fore, nil, toElbow)
			end
		end
		if not gown then
			local hip = CF(0, 0.95, 0)
			fix("thigh", leg, bottom, hip)
			hinge("knee" .. side, "shin", leg, hip * CF(0, -1.06, 0), bottom)
		else
			hinge("knee" .. side, "shin", leg, CF(0, 0.95 - 1.06, 0), Color3.fromRGB(240, 220, 190))
		end
	end
end

-- Paper-flip: strips of cut paper snap shut around the wearer, then burst open on the new costume.
local function paperFlip(actor: Actor, before: { Color3 }, after: { Color3 })
	local at = actor.root.CFrame * CF(0, -0.1, 0)
	local folder = workspace:FindFirstChild("Scenery") or workspace
	local n = 14
	local mix = {
		before[1],
		Color3.fromRGB(246, 236, 214),
		Color3.fromRGB(224, 160, 48),
		Color3.fromRGB(124, 31, 46),
		Color3.fromRGB(29, 120, 116),
	}
	for i = 1, n do
		local a = i / n * 2 * math.pi
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = mix[i % #mix + 1]
		p.Reflectance = 0
		local jag = 5.4 + (i % 3) * 0.5
		p.Size = V3(0.7 + (i % 2) * 0.2, 0.2, 0.05)
		local out = Ang(0, a, 0) * CF(0, 0, -1.35)
		p.CFrame = at * CF(0, -2.6, 0) * out
		p.Parent = folder
		TweenService
			:Create(p, TweenInfo.new(0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, i * 0.006), {
				Size = V3(p.Size.X, jag, 0.05),
				CFrame = at * CF(0, 0, 0) * out,
			})
			:Play()
		task.delay(0.19 + i * 0.008, function()
			p.Color = if i % 3 == 0 then after[1] else mix[(i + 1) % #mix + 1]
			local fling = at
				* Ang(0, a + 0.6, 0)
				* CF(0, 0.8 + (i % 4) * 0.8, -3.2 - (i % 3) * 0.8)
				* Ang(1.6 + i, i * 0.7, 2.2)
			TweenService:Create(p, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
				CFrame = fling,
				Size = V3(0.34 + (i % 3) * 0.12, 0.5 + (i % 2) * 0.25, 0.04),
			}):Play()
			task.wait(0.3)
			TweenService:Create(p, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
				CFrame = fling * Ang(1.4, 1, 0.6) + V3(0, -4.6 - (i % 4) * 0.6, 0),
				Transparency = 1,
			}):Play()
		end)
		Debris:AddItem(p, 1.6)
	end
end

local function dress(actor: Actor, code: string, rare: string)
	local look = Looks.decode(code)
	if not look then
		return
	end
	local before = Looks.decode(actor.look)
	actor.look, actor.rare = code, rare
	if not before then
		wear(actor, look)
		weave(actor)
		return
	end
	local model = actor.model
	paperFlip(
		actor,
		{ rgb(before.top), rgb(before.accent), Color3.fromRGB(246, 236, 214) },
		{ rgb(look.top), rgb(look.accent), Color3.fromRGB(246, 236, 214) }
	)
	if Cast.onFlip then
		Cast.onFlip(model, actor.root.Position)
	end
	actor.flipping = true
	task.delay(0.15, function()
		actor.flipping = false
		if actors[model] == actor and actor.look == code and actor.rare == rare then
			wear(actor, look)
			weave(actor)
		end
	end)
end

-- A posed copy of somebody, for pictures in the interface. Never simulated.
function Cast.portrait(look: Looks.Look, rare: string?): Model
	local model = Rig.build("Portrait", nil)
	model:SetAttribute("Look", nil)
	local root = part(model, "HumanoidRootPart") or model:FindFirstChildWhichIsA("BasePart") :: BasePart
	local actor: Actor = {
		model = model,
		root = root :: BasePart,
		look = "",
		rare = "",
		gown = false,
		role = look.role,
		seed = 1,
		phase = 0,
		speed = 0,
		facing = 0,
		turn = 0,
		joints = {},
		parts = {},
		fadeParts = {},
		pose = nil,
		flipping = false,
		place = nil,
		partner = nil,
		think = 0,
		flash = nil,
		step = 0,
	}
	actor.rare = rare or ""
	wear(actor, look)
	weave(actor)
	local pose: { [string]: CFrame } = {
		LeftShoulder = Ang(0.1, 0, -0.2),
		RightShoulder = Ang(0.45, 0, 0.14),
		LeftHip = Ang(0, 0, -0.05),
		RightHip = Ang(0.06, 0, 0.05),
		Neck = Ang(0.03, 0.28, 0),
	}
	-- No physics in a picture frame, so walk the joints by hand.
	local joints = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") or d:IsA("Weld") then
			table.insert(joints, d)
		end
	end
	local placed: { [BasePart]: boolean } = { [root :: BasePart] = true }
	for _ = 1, 8 do
		for _, j in joints do
			local a, b = j.Part0, j.Part1
			if a and b and placed[a] and not placed[b] then
				local bend = pose[j.Name] or CFrame.identity
				if actor.joints.elbowR == j then
					bend = Ang(1.1, 0, 0)
				elseif actor.joints.elbowL == j then
					bend = Ang(0.5, 0, 0)
				end
				b.CFrame = a.CFrame * j.C0 * bend * j.C1:Inverse()
				placed[b] = true
			end
		end
	end
	for _, d in model:GetDescendants() do
		local unseen = d:IsA("BasePart") and d.Transparency >= 1
		if unseen or d:IsA("Light") or d:IsA("Humanoid") or d:IsA("JointInstance") then
			d:Destroy()
		end
	end
	return model
end

local function track(model: Model)
	if actors[model] or not Tailor.ready then
		return
	end
	local code = model:GetAttribute("Look")
	local root, torso = part(model, "HumanoidRootPart"), part(model, "Torso")
	if type(code) ~= "string" or not root or not torso or not part(model, "RightLeg") or not part(model, "Head") then
		return
	end
	local joints: { [string]: Motor6D } = {}
	for key, spec in
		{
			root = { root, "RootJoint" },
			neck = { torso, "Neck" },
			armL = { torso, "LeftShoulder" },
			armR = { torso, "RightShoulder" },
			legL = { torso, "LeftHip" },
			legR = { torso, "RightHip" },
		} :: { [string]: { any } }
	do
		local m = (spec[1] :: Instance):FindFirstChild(spec[2] :: string)
		if not m or not m:IsA("Motor6D") then
			return
		end
		joints[key] = m
	end
	local seed = hash(model.Name) % 997
	local actor: Actor = {
		model = model,
		root = root,
		look = "",
		rare = "",
		gown = false,
		role = "guest",
		seed = seed,
		phase = seed % 7,
		speed = 0,
		facing = 0,
		turn = 0,
		joints = joints,
		parts = {},
		fadeParts = {},
		pose = model:GetAttribute("Pose") :: string?,
		flipping = false,
		place = nil,
		partner = nil,
		think = (seed % 10) / 10,
		flash = nil,
		step = 0,
	}
	actors[model] = actor
	pendingModels[model] = nil
	local function rarity(): string
		local r = model:GetAttribute("Mutation")
		return if type(r) == "string" then r else ""
	end
	dress(actor, code, rarity())
	local function redress()
		local now, rare = model:GetAttribute("Look"), rarity()
		if type(now) == "string" and (now ~= actor.look or rare ~= actor.rare) then
			dress(actor, now, rare)
		end
	end
	-- The server sets the weave first, so one change of clothes is one flip.
	model:GetAttributeChangedSignal("Look"):Connect(redress)
	model:GetAttributeChangedSignal("Mutation"):Connect(function()
		task.defer(redress)
	end)
	model:GetAttributeChangedSignal("Pose"):Connect(function()
		actor.pose = model:GetAttribute("Pose") :: string?
	end)
	-- The server repaints its hidden rig on every look change; keep it hidden.
	model.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			task.defer(function()
				if not d:GetAttribute("Cast") then
					d.Transparency = 1
				end
			end)
		end
	end)
end

local function enqueueModel(inst: Instance)
	if inst:IsA("Model") and not actors[inst] then
		pendingModels[inst] = true
		if Tailor.ready then
			track(inst)
		end
	end
end

local function watchFolder(name: string)
	local function bind(folder: Instance)
		for _, child in folder:GetChildren() do
			enqueueModel(child)
		end
		folder.ChildAdded:Connect(enqueueModel)
		folder.ChildRemoved:Connect(function(child)
			if child:IsA("Model") then
				pendingModels[child] = nil
			end
		end)
	end
	local existing = workspace:FindFirstChild(name)
	if existing then
		bind(existing)
	else
		task.spawn(function()
			local found = workspace:WaitForChild(name, 30)
			if found then
				bind(found)
			end
		end)
	end
end

local function ensureWatchers()
	if watchedFolders then
		return
	end
	watchedFolders = true
	watchFolder("Crowd")
	watchFolder("FX")
	local function bindPlayer(player: Player)
		if player.Character then
			enqueueModel(player.Character)
		end
		player.CharacterAdded:Connect(enqueueModel)
	end
	for _, player in Players:GetPlayers() do
		bindPlayer(player)
	end
	Players.PlayerAdded:Connect(bindPlayer)
end

local function ensurePois()
	if poiReady then
		return
	end
	poiReady = true
	local function rebuild()
		table.clear(poiCache)
		for _, poi in CollectionService:GetTagged("DA_Poi") do
			if poi:IsA("BasePart") then
				table.insert(poiCache, { pos = poi.Position, kind = tostring(poi:GetAttribute("Kind") or "") })
			end
		end
	end
	rebuild()
	CollectionService:GetInstanceAddedSignal("DA_Poi"):Connect(rebuild)
	CollectionService:GetInstanceRemovedSignal("DA_Poi"):Connect(rebuild)
end

-- Where someone is standing decides what they do with their hands.
local function think(actor: Actor)
	actor.think = 1 + (actor.seed % 7) * 0.07
	ensurePois()
	local at = actor.root.Position
	actor.place = nil
	local best = 7
	for _, poi in poiCache do
		local d = poi.pos - at
		if math.abs(d.Y) < 5 and d.Magnitude < best then
			best = d.Magnitude
			actor.place = poi.kind
		end
	end
	actor.partner = nil
	local near = 6.5
	for _, other in actors do
		if other ~= actor and other.speed < 1 then
			local d = other.root.Position - at
			if math.abs(d.Y) < 3 and d.Magnitude < near and d.Magnitude > 0.5 then
				near = d.Magnitude
				actor.partner = other.root.Position
			end
		end
	end
end

local function blend(m: Motor6D?, goal: CFrame, k: number)
	if m then
		m.Transform = m.Transform:Lerp(goal, k)
	end
end

local function animate(actor: Actor, dt: number, now: number)
	local v = actor.root.AssemblyLinearVelocity
	local flat = V3(v.X, 0, v.Z).Magnitude
	actor.speed += (flat - actor.speed) * math.min(1, dt * 9)
	local speed = actor.speed
	local j = actor.joints
	local move = clamp(speed / 7, 0, 1)
	local run = clamp((speed - 13) / 8, 0, 1)
	local before = actor.phase
	actor.phase += dt * (speed * (0.62 - run * 0.14) + 0.01)
	local p = actor.phase
	if move > 0.4 and math.floor(before / math.pi) ~= math.floor(p / math.pi) and Cast.onStep then
		Cast.onStep(actor.model, actor.root.Position, speed)
	end
	local k = 1 - math.exp(-dt * 12)
	local seed = actor.seed
	local t = now + seed
	local breathe = sin(t * 1.7)
	local pose = actor.pose

	if pose == "stun" or pose == "down" then
		-- Folded up asleep against nothing in particular: knees out, chin on chest.
		blend(j.root, CF(0, -2.2, 0.4) * Ang(-0.25, 0, 0.1), k * 0.6)
		blend(j.neck, Ang(0.6 * -1 + breathe * 0.05, 0.2, 0.25), k)
		for _, s in { "L", "R" } do
			local m = if s == "L" then -1 else 1
			blend(j["leg" .. s], Ang(1.75, m * -0.2, m * 0.1), k * 0.6)
			blend(j["knee" .. s], Ang(-0.5, 0, 0), k * 0.6)
			blend(j["arm" .. s], Ang(0.35, 0, m * 0.25), k * 0.6)
			blend(j["elbow" .. s], Ang(0.3, 0, 0), k * 0.6)
		end
		blend(j.skirt, Ang(1.1, 0, 0), k * 0.6)
		return
	end

	if pose == "caught" then
		-- Ringed in the photograph: hands up, knees knocking, looking for a way out.
		blend(j.root, CF(sin(t * 9) * 0.03, -0.12, 0) * Ang(0.1, sin(t * 1.3) * 0.25, 0), k)
		blend(j.neck, Ang(-0.1, sin(t * 3.1) * 0.6, 0), k)
		for _, s in { "L", "R" } do
			local m = if s == "L" then -1 else 1
			blend(j["leg" .. s], Ang(0.22, m * -0.12, m * 0.1), k)
			blend(j["knee" .. s], Ang(-0.4, 0, 0), k)
			blend(j["arm" .. s], Ang(2.5 + sin(t * 8 + m) * 0.08, 0, m * 0.45), k)
			blend(j["elbow" .. s], Ang(0.55, 0, 0), k)
		end
		blend(j.skirt, Ang(0, 0, 0), k)
		return
	end

	-- Walk: contact, down, passing, up. Hips roll and shoulders counter it.
	local swing = sin(p) * (0.5 + run * 0.35) * move
	local stride = if actor.gown then 0.6 else 1
	local bob = (cos(p * 2) * -0.07 - 0.03) * move * (1 + run)
	local roll = sin(p) * 0.035 * move
	local twist = sin(p) * 0.1 * move
	local still = 1 - move

	-- Idle turn toward a partner.
	local turnGoal = 0
	if still > 0.6 and actor.partner then
		local rel = actor.root.CFrame:PointToObjectSpace(actor.partner)
		turnGoal = clamp(math.atan2(-rel.X, -rel.Z), -1.5, 1.5)
	end
	actor.turn += (turnGoal - actor.turn) * math.min(1, dt * 3)
	local shift = sin(t * 0.45) * still -- weight from hip to hip
	local dance = still > 0.6 and actor.place == "dance"
	local sway = if dance then sin(t * 2.6) else 0
	blend(
		j.root,
		CF(shift * 0.07 + sway * 0.18, bob + breathe * 0.012, 0)
			* Ang(-(0.05 + run * 0.16) * move, twist + actor.turn * 0.75 + sway * 0.35, roll + shift * 0.03),
		k
	)

	-- Gesture slots change every few seconds and never sync across the room.
	local slot = math.floor(t / 4.6 + seed * 0.37)
	local act = (slot * 7 + seed) % 5
	local u = (t / 4.6 + seed * 0.37) % 1
	local ease = clamp(math.min(u, 1 - u) * 6, 0, 1)
	ease = ease * ease * (3 - 2 * ease) * still
	local look = V3(sin(t * 0.31) * 0.35, sin(t * 0.23) * 0.06, 0) * still
	local armL = Ang(-swing * 0.85, 0, -0.07 - breathe * 0.01)
	local armR = Ang(swing * 0.85, 0, 0.07 + breathe * 0.01)
	local elbowL = Ang(0.22 + math.max(0, -swing) * 0.5 + run * 1.1, 0, 0)
	local elbowR = Ang(0.22 + math.max(0, swing) * 0.5 + run * 1.1, 0, 0)
	local nod = 0

	if actor.role == "security" then
		-- Torch hand forward, sweeping.
		armR = Ang(0.55 + swing * 0.2, sin(t * 0.8) * 0.3, 0.05)
		elbowR = Ang(0.95, 0, 0)
		armL = armL:Lerp(Ang(-0.35, 0, 0.12), still)
		elbowL = elbowL:Lerp(Ang(0.9, 0, 0), still)
		look = V3(sin(t * 0.8) * 0.45, 0, 0)
	elseif actor.role == "staff" then
		-- Tray level at the shoulder: upper arm 0.5 forward, forearm makes up the right angle.
		armL = Ang(0.5 - swing * 0.08, 0, -0.18)
		elbowL = Ang(math.pi / 2 - 0.5 + swing * 0.08, 0, 0.18)
		armR = armR:Lerp(Ang(-0.3, 0, -0.1), still)
		elbowR = elbowR:Lerp(Ang(1.1, 0, 0), still)
	elseif still > 0.05 then
		if dance then
			armL = armL:Lerp(Ang(1.15, 0.2, -0.5 + sway * 0.1), still)
			elbowL = elbowL:Lerp(Ang(0.6, 0, 0), still)
			armR = armR:Lerp(Ang(1, 0, 0.35), still)
			elbowR = elbowR:Lerp(Ang(1, 0, 0), still)
			nod = sway * 0.08
		elseif actor.place == "art" or actor.place == "statue" or actor.place == "overlook" then
			armL = armL:Lerp(Ang(-0.45, 0, 0.18), ease)
			elbowL = elbowL:Lerp(Ang(0.75, 0, 0.5), ease)
			armR = armR:Lerp(Ang(0.75, -0.2, 0), if act < 3 then ease else 0)
			elbowR = elbowR:Lerp(Ang(2.1, 0, 0), if act < 3 then ease else 0)
			look = V3(sin(t * 0.4) * 0.15, 0.14, 0.12)
		elseif act <= 1 then
			-- A sip.
			local lift = clamp(sin(clamp((u - 0.25) / 0.5, 0, 1) * math.pi) * 1.6, 0, 1)
			armR = armR:Lerp(Ang(0.5 + lift * 0.55, -0.15, 0.1), ease)
			elbowR = elbowR:Lerp(Ang(1.05 + lift * 1.15, 0, 0), ease)
			nod = -lift * 0.16 * ease
		elseif act == 2 or act == 3 then
			-- Talking with a hand.
			local talk = sin(t * 5.1) * 0.22 + sin(t * 3.3) * 0.16
			armL = armL:Lerp(Ang(0.6 + talk * 0.5, 0.2, -0.25), ease)
			elbowL = elbowL:Lerp(Ang(1.25 + talk, 0, 0), ease)
			armR = armR:Lerp(Ang(0.42, 0, 0.12), ease)
			elbowR = elbowR:Lerp(Ang(1.3, 0, 0), ease)
			nod = sin(t * 5.1) * 0.06 * ease
		else
			-- One hand on a hip.
			armL = armL:Lerp(Ang(-0.2, 0, -0.62), ease)
			elbowL = elbowL:Lerp(Ang(0.35, 0, 1.25), ease)
			armR = armR:Lerp(Ang(0.42, 0, 0.12), ease)
			elbowR = elbowR:Lerp(Ang(1.3, 0, 0), ease)
		end
	end
	blend(j.armL, armL, k)
	blend(j.armR, armR, k)
	blend(j.elbowL, elbowL, k)
	blend(j.elbowR, elbowR, k)
	blend(j.neck, Ang(nod + look.Y - bob * 0.3, look.X - twist * 0.8 + actor.turn * 0.25, look.Z - roll), k)

	-- Legs: hip swing with the knee folding on the way through.
	local fold = 0.95 + run * 0.7
	blend(j.legL, Ang(swing * stride, 0, -shift * 0.03 - roll), k)
	blend(j.legR, Ang(-swing * stride, 0, -shift * 0.03 - roll), k)
	blend(j.kneeL, Ang(-math.max(0, cos(p + 0.35)) * fold * move * stride, 0, 0), k)
	blend(j.kneeR, Ang(-math.max(0, -cos(p + 0.35)) * fold * move * stride, 0, 0), k)
	blend(
		j.skirt,
		Ang(
			-0.05 * move + sin(p * 2) * 0.025 * move,
			sway * 0.2,
			sin(p - 0.7) * 0.075 * move + sway * 0.06 + shift * 0.03
		),
		k * 0.7
	)
end

function Cast.step(dt: number)
	ensureWatchers()
	if Tailor.ready and next(pendingModels) ~= nil then
		for model in pendingModels do
			if not model.Parent then
				pendingModels[model] = nil
			else
				track(model)
			end
		end
	end
	if next(actors) == nil then
		return
	end
	local camera = workspace.CurrentCamera
	local eye = camera.CFrame
	local now = os.clock()
	local own = Players.LocalPlayer.Character
	local me = own and own:FindFirstChild("HumanoidRootPart") :: BasePart?
	local sight = if me and camera.CameraType == Enum.CameraType.Custom
		then me.Position - eye.Position
		else V3(0, 0, 0.01)
	local sightLen = sight.Magnitude
	local sightUnit = if sightLen > 1e-4 then sight / sightLen else V3(0, 0, 1)
	for model, actor in actors do
		if not model.Parent or not actor.root.Parent then
			actors[model] = nil
			continue
		end
		local rel = eye:PointToObjectSpace(actor.root.Position)
		-- Skip people behind the lens or far down the building.
		if rel.Z > 14 or rel.Magnitude > 120 then
			continue
		end
		actor.think -= dt
		if actor.think <= 0 then
			think(actor)
		end
		animate(actor, dt, now)
		-- Nobody's head may fill the lens.
		local mine = model == (own :: any)
		local near = (eye.Position - (actor.root.Position + V3(0, 1, 0))).Magnitude
		local ghost = if mine or near > 7 then 0 else math.clamp((7 - near) / 2.6, 0, 1)
		-- Whoever stands between the lens and you steps out of the picture.
		if not mine and me and rel.Z < 0 then
			local to = actor.root.Position - eye.Position
			local along = to:Dot(sightUnit)
			if along < sightLen - 1.2 then
				local off = (to - sightUnit * along).Magnitude
				-- Only a guard stays faintly there: he is the one to know about.
				local most = if actor.role == "security" then 0.72 else 1
				ghost = math.max(ghost, math.clamp((3.4 - off) / 1.1, 0, most))
			end
		end
		-- Here or gone, never half there: a steady half-ghost shows its joints and the player behind it.
		local was = actor.ghost or 0
		local goal = if ghost > (if was > 0.5 then 0.15 else 0.45) then 1 else 0
		if goal == 1 and actor.role == "security" and near > 5 then
			goal = 0.72
		end
		ghost = was + math.clamp(goal - was, -dt * 5, dt * 5)
		if ghost ~= was then
			actor.ghost = ghost
			for _, d in actor.fadeParts do
				d.LocalTransparencyModifier = ghost
			end
		end
	end
end

return Cast
