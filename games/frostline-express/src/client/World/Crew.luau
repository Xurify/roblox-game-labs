--!strict
-- Crew: draws every passenger. The server only moves invisible bodies; the figure, clothes, tools and
-- every motion live here, driven by velocity and the Work and Status attributes.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Kit = script.Parent.Parent.Kit
local Dress = require(Kit.Dress)
local P = require(script.Parent.Parent.Art.Palette)
local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)

local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local rad = math.rad
local ROOM, CLEAR = 4.2, 2.6 -- studs kept around you, and beside the line from your camera to you
local LENS = 7.5 -- anyone this near your camera, and nearer it than you are, fades out of the way

export type Look = {
	name: string,
	coat: number,
	role: string,
	trim: Color3?,
	lantern: Color3?,
	tool: string?, -- overrides the trade's tool; "" for empty hands
}
export type Figure = { parts: { [string]: BasePart }, off: { [string]: CFrame }, model: Model, coinHidden: boolean? }
type Body = {
	model: Model,
	root: BasePart?,
	hum: Humanoid?,
	fig: Figure,
	key: string,
	phase: number,
	pace: number,
	last: Vector3,
	yaw: number,
	work: number,
	down: number,
	seed: number,
	light: PointLight?,
	lightBright: number,
	breath: ParticleEmitter?,
	step: number,
	hurt: number,
	tell: string?,
	show: number,
	watched: number,
	sightAt: number,
	inSight: boolean,
	aside: Vector3, -- how far this body is drawn from where it stands, to make way for you
	fade: number,
	faded: number, -- the step of it the parts were last given
	hidden: boolean,
	offscreenAt: number,
}

local Crew = {
	bodies = {} :: { [Model]: Body },
	onStep = nil :: ((at: Vector3, mine: boolean) -> ())?,
	onSwing = nil :: ((kind: string, at: Vector3) -> ())?,
}
local T: { [string]: MeshPart } = {}

local SKIN = {
	Color3.fromRGB(250, 208, 176),
	Color3.fromRGB(232, 178, 140),
	Color3.fromRGB(190, 132, 96),
	Color3.fromRGB(142, 92, 66),
	Color3.fromRGB(255, 220, 196),
}
local HAIR = {
	Color3.fromRGB(58, 36, 30),
	Color3.fromRGB(120, 66, 36),
	Color3.fromRGB(206, 160, 86),
	Color3.fromRGB(150, 150, 164),
	Color3.fromRGB(34, 30, 40),
	Color3.fromRGB(170, 74, 40),
}
local STYLE = { "hairShort", "hairBun", "hairMoustache", "hairBeard" }
local TOOL = {
	Engineer = "toolSpanner",
	Cook = "toolLadle",
	Doctor = "toolBag",
	Conductor = "toolLantern",
	Hunter = "toolLantern",
}

local function hash(s: string): number
	local h = 7
	for i = 1, #s do
		h = (h * 31 + string.byte(s, i)) % 100003
	end
	return h
end

function Crew.coatColor(coat: number): Color3
	local c = Config.CoatRGB[coat] or { 0.5, 0.5, 0.5 }
	return Color3.new(c[1], c[2], c[3])
end

-- Builds a standing figure with its feet at `at`.
function Crew.figure(look: Look, parent: Instance?): Figure?
	if not T.crewCoat then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Figure"
	local fig: Figure = { parts = {}, off = {}, model = model }
	local h = hash(look.name)
	local coat = Crew.coatColor(look.coat)
	-- the regulars look the same on every train; one-night passengers are dealt a face from their name
	local regular = Config.CastById[look.name]
	local skin = SKIN[if regular then regular.skin else h % #SKIN + 1]
	local hair = HAIR[if regular then regular.hair else math.floor(h / 7) % #HAIR + 1]
	local style = if regular then regular.style else STYLE[math.floor(h / 3) % #STYLE + 1]
	local function add(key: string, name: string, color: Color3?)
		local t = T[name]
		if not t then
			return
		end
		local p = t:Clone()
		p.CastShadow = false
		if color then
			p.Color = color
		end
		p.Parent = model
		fig.parts[key] = p
		fig.off[key] = CF((t:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
	end
	add("coat", "crewCoat", coat)
	add("trim", "crewTrim")
	add("head", "crewHead", skin)
	add("glint", "crewGlint")
	add("hair", style, hair)
	if regular and regular.glasses then
		add("glasses", "crewGlasses")
	end
	if regular and regular.tell == "coin" then
		add("coin", "crewCoin")
	end
	add("hat", "hat" .. (if T["hat" .. look.role] then look.role else "Conductor"))
	add("armL", "crewArm", coat)
	add("armR", "crewArm", coat)
	add("legL", "crewLeg")
	add("legR", "crewLeg")
	add("scarf", "crewScarf", look.trim or Color3.fromRGB(176, 158, 130))
	local tool = look.tool or TOOL[look.role] or "toolLantern"
	if tool ~= "" then
		add("tool", tool, if tool == "toolLantern" then nil else nil)
		if tool == "toolLantern" then
			add("glass", "toolGlass", look.lantern or P.Amber)
			local g = fig.parts.glass
			if g then
				g.Material = Enum.Material.Neon
			end
		end
	end
	if fig.parts.coat then
		(fig.parts.coat :: BasePart).CastShadow = true
	end
	Crew.pose(fig, CF(), 0, 0, 0, nil, 0, 0)
	model.Parent = parent
	return fig
end

local parts: { BasePart } = {}
local cfs: { CFrame } = {}
local direct = true
local function put(fig: Figure, key: string, cf: CFrame)
	local p = fig.parts[key]
	if p then
		if direct then
			p.CFrame = cf * fig.off[key]
		else
			table.insert(parts, p)
			table.insert(cfs, cf * fig.off[key])
		end
	end
end

-- Pose at the feet. pace 0-1 walk amount, phase in radians, work 0-1 blends into `kind`, down 0-1 collapses.
function Crew.pose(
	fig: Figure,
	feet: CFrame,
	t: number,
	phase: number,
	pace: number,
	kind: string?,
	work: number,
	down: number,
	tell: string?,
	show: number?
)
	local swing = math.sin(phase)
	local bob = math.abs(math.cos(phase)) * 0.13 * pace
	local breathe = math.sin(t * 1.7) * 0.025 * (1 - pace)
	local lean = -0.1 * pace
	local twist = swing * 0.1 * pace
	local armR = CFrame.identity
	local armL = CFrame.identity
	local headTurn = math.sin(t * 0.43) * 0.42 * (1 - pace) * (1 - work)
	local headNod = math.sin(t * 0.9) * 0.05
	local rA, lA = rad(6) - swing * 0.75 * pace, rad(6) + swing * 0.75 * pace
	local rOut, lOut = 0.14, 0.14
	local crouch = 0
	local toolPitch = 0
	if kind and work > 0 then
		local w = t * 5.2
		local a, b, l, tw, c = 0, 0, 0, 0, 0
		if kind == "Shovel" or kind == "GatherCoal" then
			-- dig low, heave high, hold: a sharp swing with a rest
			local u = (t * 0.95) % 1
			local s = if u < 0.35 then u / 0.35 elseif u < 0.55 then 1 - (u - 0.35) / 0.2 * 2 else -1 + (u - 0.55) / 0.45
			a, b, l, tw = 0.9 - s * 0.7, 1.2 - s * 0.6, -0.3 - s * 0.3, -s * 0.5
			c = 0.16 + s * 0.12
		elseif kind == "Cook" or kind == "Poison" then
			a, b, l, tw = 1.25 + math.sin(w) * 0.12, 0.5, -0.1, math.cos(w) * 0.1
			rOut += math.cos(w) * 0.22 * work
		elseif kind == "Repair" or kind == "FixBrakes" or kind == "ThrowSwitch" or kind == "Stoke" then
			a, b, l, tw =
				1.6 + math.sin(w * 1.2) * 0.4, 1.3 + math.sin(w * 1.2 + 0.7) * 0.25, -0.14, math.sin(w * 1.2) * 0.12
		elseif kind == "Patrol" then
			a, b, l, tw = 1.75, 0.2, 0, 0
			headTurn = math.sin(t * 1.3) * 0.7 * work
		else -- rummaging and foraging: knees bent, both hands busy
			a, b, l, tw, c = 1.0 + math.sin(w) * 0.35, 1.0 - math.sin(w) * 0.35, -0.5, 0, 0.42
		end
		rA += (a - rA) * work
		lA += (b - lA) * work
		lean += l * work
		twist += tw * work
		crouch = c * work
		toolPitch = 0.35 * work
	end
	-- habits: a regular gives one away with the whole upper body, so it reads across a carriage
	local slide = 0 -- glasses pushed about on the nose
	local toss = -1
	local tap = 0
	local k = show or 0
	if tell and k > 0.01 then
		local w = t * 5
		local a, b, aOut, bOut, turn, nod, l = rA, lA, rOut, lOut, headTurn, headNod, lean
		if tell == "glasses" then
			a, aOut, nod = 2.36 + math.sin(w * 1.6) * 0.1, -0.62 + math.sin(w * 1.6) * 0.1, -0.26
			turn, slide = 0, math.sin(w * 1.6) * 0.05
		elseif tell == "watch" then
			b, bOut, nod, turn = 1.35, -0.62, -0.5, 0.18
			a, aOut = 1.15 + math.max(0, math.sin(w)) * 0.12, -0.5
		elseif tell == "shoulder" then
			turn = math.clamp(math.sin(t * 1.9) * 3, -1, 1) * 1.35
			twist += turn * 0.32 * k
		elseif tell == "hands" then
			a, b = 1.25 + math.sin(w * 1.7) * 0.2, 1.25 - math.sin(w * 1.7) * 0.2
			aOut, bOut, l = -0.55, -0.55, -0.12
		elseif tell == "hair" then
			a, aOut, nod = 2.75 + math.sin(w) * 0.12, -0.2 + math.sin(w) * 0.12, 0.12
			b, bOut, turn = 2.7, -0.16, 0.25
		elseif tell == "foot" then
			tap = math.max(0, math.sin(w * 2.2)) * 0.55
			b, bOut, a, aOut, nod = 0.5, 0.7, 0.4, 0.75, -0.15
		elseif tell == "coin" then
			local u = (t * 0.9) % 1
			toss = u
			a, aOut, nod = 1.35 + (if u < 0.12 then u * 3 else 0), 0.05, math.sin(u * math.pi) * 0.4 - 0.15
			turn = -0.15
		elseif tell == "beard" then
			a, aOut, nod = 2.12 + math.sin(w * 1.9) * 0.09, -0.5, 0.14
			turn = 0.2
		elseif tell == "sleeve" then
			b, bOut = 1.0, -0.2
			a, aOut = 1.05, -0.75 + math.max(0, math.sin(w * 1.2)) * 0.35
			nod = -0.3
		elseif tell == "hum" then
			nod, turn = math.sin(w * 0.8) * 0.22 + 0.1, math.sin(w * 0.4) * 0.5
			l = math.sin(w * 0.4) * 0.05
			twist += math.sin(w * 0.4) * 0.25 * k
		elseif tell == "count" then
			a, aOut, nod = 1.5 + math.max(0, math.sin(w * 1.3)) * 0.3, -0.25, -0.2 + math.sin(w * 1.3) * 0.08
			b, bOut = 1.3, -0.3
		elseif tell == "knuckles" then
			local snap = math.max(0, math.sin(w * 0.9)) ^ 6
			a, b, aOut, bOut = 1.55 + snap * 0.25, 1.55 + snap * 0.25, -0.6 + snap * 0.12, -0.6 + snap * 0.12
			nod = -0.2 - snap * 0.12
		end
		rA, lA = rA + (a - rA) * k, lA + (b - lA) * k
		rOut, lOut = rOut + (aOut - rOut) * k, lOut + (bOut - lOut) * k
		headTurn, headNod, lean = headTurn + (turn - headTurn) * k, headNod + (nod - headNod) * k, lean + (l - lean) * k
	end
	local root = feet * CF(0, bob - crouch, 0)
	if down > 0 then
		root = feet * CF(0, 0.55 * down, 0) * ANG(rad(-84) * down, 0, 0) * CF(0, -0.8 * down, 0)
		rA, lA = rA + 0.5 * down, lA + 0.3 * down
		rOut, lOut = rOut + 0.5 * down, lOut + 0.7 * down
	end
	local hip = root * CF(0, 1.56, 0)
	local legA = swing * 0.62 * pace
	local bend = crouch * 1.1
	put(fig, "legL", hip * CF(-0.36, 0, 0) * ANG(legA + bend, 0, 0.03))
	put(fig, "legR", hip * CF(0.36, 0, 0) * ANG(-legA + bend + tap * k, 0, -0.03))
	local body = hip * ANG(lean, twist, swing * 0.035 * pace)
	put(fig, "coat", body)
	put(fig, "trim", body)
	local neck = body * CF(0, 1.72 + breathe, 0)
	put(fig, "scarf", neck * CF(0, 0.02, 0) * ANG(0.05 * math.sin(t * 2.3) * (0.4 + pace), 0, 0))
	local head = neck * ANG(-lean * 0.7 + headNod, headTurn - twist * 0.6, 0) * CF(0, 0.74, 0)
	put(fig, "head", head)
	put(fig, "glint", head)
	put(fig, "hair", head)
	put(fig, "glasses", head * CF(0, slide * k, 0))
	put(fig, "hat", head)
	armR = body * CF(0.9, 1.34 + breathe, 0) * ANG(rA, 0, rOut)
	armL = body * CF(-0.9, 1.34 + breathe, 0) * ANG(lA, 0, -lOut)
	put(fig, "armR", armR)
	put(fig, "armL", armL)
	local grip = armR * CF(0.02, -1.42, -0.12)
	if fig.parts.coin then
		if toss >= 0 and k > 0.3 then
			local up = grip.Position + V(0, math.sin(math.max(0, toss) * math.pi) * 1.9, 0)
			fig.coinHidden = false
			put(fig, "coin", CF(up) * ANG(toss * 30, 0, 0))
		elseif not fig.coinHidden then
			fig.coinHidden = true
			put(fig, "coin", CF(0, -300, 0))
		end
	end
	local hang = grip * ANG(-rA * (1 - toolPitch) - lean, 0, -rOut)
	put(fig, "tool", if toolPitch > 0 then grip * ANG(rad(70) * work, 0, 0) else hang)
	put(fig, "glass", if toolPitch > 0 then grip * ANG(rad(70) * work, 0, 0) else hang)
end

function Crew.setTemplates(t: { [string]: MeshPart })
	T = t
end

local folder = Instance.new("Folder")
folder.Name = "FrostlineCrew"

local function lookOf(model: Model): Look
	local trim, lantern = model:GetAttribute("Trim"), model:GetAttribute("Lantern")
	return {
		name = tostring(model:GetAttribute("CrewName") or model.Name),
		coat = (model:GetAttribute("Coat") :: number?) or 1,
		role = tostring(model:GetAttribute("Role") or "Conductor"),
		trim = if typeof(trim) == "Color3" then trim else nil,
		lantern = if typeof(lantern) == "Color3" then lantern else nil,
	}
end
local function keyOf(l: Look): string
	return table.concat({ l.name, l.coat, l.role, tostring(l.trim), tostring(l.lantern) }, "|")
end

local function drop(body: Body)
	body.fig.model:Destroy()
end

local function dressUp(model: Model): Body?
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	local look = lookOf(model)
	local fig = Crew.figure(look, folder)
	if not fig then
		return nil
	end
	local body: Body = {
		model = model,
		root = root,
		hum = model:FindFirstChildOfClass("Humanoid"),
		fig = fig,
		key = keyOf(look),
		phase = 0,
		pace = 0,
		last = root.Position,
		yaw = 0,
		work = 0,
		down = 0,
		seed = hash(look.name) % 97,
		lightBright = -1,
		step = 0,
		hurt = 0,
		show = 0,
		watched = 0,
		sightAt = 0,
		inSight = false,
		aside = V(0, 0, 0),
		fade = 0,
		faded = 0,
		hidden = false,
		offscreenAt = 0,
	}
	local glass = fig.parts.glass
	if glass then
		local l = Instance.new("PointLight")
		l.Color = look.lantern or Color3.fromRGB(255, 200, 140)
		l.Range = 17
		l.Brightness = 0.55
		l.Parent = glass
		body.light = l
	end
	local head = fig.parts.head
	if head then
		local at = Instance.new("Attachment")
		at.Position = V(0, -0.2, -0.8)
		at.Parent = head
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Rate = 0
		e.Lifetime = NumberRange.new(0.9, 1.3)
		e.Speed = NumberRange.new(1.2, 1.8)
		e.EmissionDirection = Enum.NormalId.Front
		e.SpreadAngle = Vector2.new(8, 8)
		e.Size = NumberSequence.new(0.15, 0.7)
		e.Transparency = NumberSequence.new(0.72, 1)
		e.Color = ColorSequence.new(Color3.fromRGB(226, 238, 255))
		e.LightInfluence = 0.6
		e.Parent = at
		body.breath = e
	end
	return body
end

function Crew.start()
	folder.Parent = Workspace
	Dress.on("Crew", function(inst: Instance, keep)
		local model = inst :: Model
		local function hide(d: Instance)
			if d:IsA("BasePart") or d:IsA("Decal") then
				Dress.hide(d :: any)
			end
		end
		for _, d in model:GetDescendants() do
			hide(d)
		end
		keep(model.DescendantAdded:Connect(hide))
		local body = dressUp(model)
		if body then
			Crew.bodies[model] = body
		end
		keep(function()
			local b = Crew.bodies[model]
			if b then
				drop(b)
				Crew.bodies[model] = nil
			end
		end)
	end)
end

Crew.onHabit = nil :: ((any) -> ())? -- a habit has been in plain view long enough to notice

-- Can the player see this person, near and unobstructed?
local sight = RaycastParams.new()
sight.RespectCanCollide = true
sight.FilterType = Enum.RaycastFilterType.Exclude
local sightFilter: { Instance } = {}
local function inView(root: BasePart, eye: Vector3, me: Model?, mine: BasePart?): boolean
	local cam = Workspace.CurrentCamera
	if not cam or not me or not mine or (mine.Position - root.Position).Magnitude > Config.CaseFile.TellRange then
		return false
	end
	local head = root.Position + V(0, 1.4, 0)
	local at, on = cam:WorldToViewportPoint(head)
	if not on or at.X < 0 or at.Y < 0 or at.X > cam.ViewportSize.X or at.Y > cam.ViewportSize.Y then
		return false
	end
	sightFilter[1] = me
	sightFilter[2] = root.Parent :: Instance
	sightFilter[3] = folder
	sight.FilterDescendantsInstances = sightFilter
	return Workspace:Raycast(eye, head - eye, sight) == nil
end

-- The local player's shovel swing is triggered by their own prompt, so allow an override.
Crew.myWork = nil :: string?

Crew.dark = 0 -- how far the carriage lamps are out: lanterns come up as they go down
Crew.clearFrom = math.huge -- figures past this x stay out of a close-up

local clock = 0
local rebuildAt = 0
function Crew.step(dt: number)
	clock += dt
	direct = false
	table.clear(parts)
	table.clear(cfs)
	local me = Players.LocalPlayer.Character
	local cam = Workspace.CurrentCamera
	local eye = if cam then cam.CFrame.Position else V(0, 900, 0)
	local vp = if cam then cam.ViewportSize else Vector2.zero
	local meRoot = me and me:FindFirstChild("HumanoidRootPart") :: BasePart?
	-- a scene has its own camera and its own staging
	local mePos = if meRoot and cam and cam.CameraType ~= Enum.CameraType.Scriptable then meRoot.Position else nil
	if clock > rebuildAt then
		rebuildAt = clock + 0.5
		for _, inst in CollectionService:GetTagged("Crew") do
			local model = inst :: Model
			local old = Crew.bodies[model]
			if not old or old.key ~= keyOf(lookOf(model)) then
				direct = true
				local fresh = dressUp(model)
				direct = false
				if fresh then
					if old then
						fresh.phase, fresh.last, fresh.yaw = old.phase, old.last, old.yaw
						drop(old)
					end
					Crew.bodies[model] = fresh
				end
			end
		end
	end
	for model, b in Crew.bodies do
		local root = b.root
		if not root or root.Parent ~= model then
			root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
			b.root = root
			b.hum = model:FindFirstChildOfClass("Humanoid")
		end
		if root then
			local pos = root.Position
			local delta = (pos - b.last) * V(1, 0, 1)
			b.last = pos
			local v = if dt > 0 then delta.Magnitude / dt else 0
			if v > 60 then
				v = 0
			end
			b.pace += (math.clamp(v / 12, 0, 1) - b.pace) * math.min(1, dt * 12)
			b.phase += math.min(v, 22) * dt * 0.62
			local _, yaw = root.CFrame:ToOrientation()
			b.yaw += ((yaw - b.yaw + math.pi) % (2 * math.pi) - math.pi) * math.min(1, dt * 14)
			local mine = model == me
			local kind = model:GetAttribute("Work") :: string?
			if mine and Crew.myWork then
				kind = Crew.myWork
			end
			b.work += ((if kind and b.pace < 0.35 then 1 else 0) - b.work) * math.min(1, dt * 9)
			local status = model:GetAttribute("Status")
			local down = status == "Down" or status == "KO"
			b.down += ((if down then 1 else 0) - b.down) * math.min(1, dt * 7)
			local half = 3
			local hum = b.hum
			if mine and hum then
				half = hum.HipHeight + root.Size.Y / 2
			end
			local feet = CF(pos - V(0, half, 0)) * ANG(0, b.yaw, 0)
			-- people make way: nobody is drawn standing in you, or between you and your view
			local want = V(0, 0, 0)
			if not mine and mePos and b.down < 0.1 then
				local off = (pos - mePos) * V(1, 0, 1)
				if off.Magnitude < ROOM and off.Magnitude > 0.01 then
					want = off.Unit * (ROOM - off.Magnitude)
				end
				local back = (eye - mePos) * V(1, 0, 1)
				local len = back.Magnitude
				if len > 1 and len < 30 then
					local u = back.Unit
					local along = (off + want):Dot(u)
					local aside = off + want - u * along
					if along > 0.5 and along < len + 1.5 and aside.Magnitude < CLEAR then
						local dir = if aside.Magnitude > 0.05 then aside.Unit else V(-u.Z, 0, u.X)
						want += dir * (CLEAR - aside.Magnitude)
					end
				end
				if math.abs(pos.Z) < Layout.HalfWidth then
					local lane = Layout.HalfWidth - 1.6
					local z = pos.Z + want.Z
					want = V(
						want.X,
						0,
						if math.abs(z) > lane then math.sign(z) * math.max(lane, math.abs(pos.Z)) - pos.Z else want.Z
					)
				end
			end
			b.aside = b.aside:Lerp(want, math.min(1, dt * 6))
			feet += b.aside
			local near = if mine then 2.2 else 4.2
			local gap = (eye - pos - b.aside - V(0, 1.6, 0)).Magnitude
			local shouldHide = pos.X > Crew.clearFrom or gap < near
			local fogged = not mine and mePos ~= nil and gap < LENS and gap < (eye - mePos).Magnitude - 2
			b.fade += math.clamp((if fogged then 1 else 0) - b.fade, -dt * 5, dt * 5)
			local faded = math.round(b.fade * 5) / 5
			if faded ~= b.faded then
				b.faded = faded
				for _, p in b.fig.parts do
					p.LocalTransparencyModifier = faded
				end
			end
			if b.light then
				local bright = (if mine then 0.28 else 0.12) + (if mine then 0.24 else 0.26) * Crew.dark
				if math.abs(bright - b.lightBright) > 0.002 then
					b.lightBright = bright
					b.light.Brightness = bright
				end
			end
			local tell = model:GetAttribute("Tell") :: string?
			b.show += ((if tell then 1 else 0) - b.show) * math.min(1, dt * 8)
			if tell then
				b.tell = tell
				if b.watched >= 0 and not mine and b.fade < 0.5 then
					if clock >= b.sightAt then
						b.sightAt = clock + 0.1
						b.inSight = inView(root, eye, me, meRoot)
					end
					if b.inSight then
						b.watched += dt
						if b.watched > 0.6 then
							b.watched = -1
							if Crew.onHabit then
								Crew.onHabit(model:GetAttribute("CrewId"))
							end
						end
					end
				end
			else
				b.watched = 0
				b.inSight = false
			end
			local shouldPose = true
			if shouldHide then
				if b.hidden then
					shouldPose = false
				else
					b.hidden = true
					feet += V(0, -300, 0)
				end
			elseif b.faded >= 1 then
				b.hidden = false
				shouldPose = false
			else
				b.hidden = false
				if not mine and cam and gap > 25 then
					local screen, on = cam:WorldToViewportPoint(pos + V(0, 2.5, 0))
					local visible = on
						and screen.X > -140
						and screen.X < vp.X + 140
						and screen.Y > -140
						and screen.Y < vp.Y + 140
					if not visible then
						if clock < b.offscreenAt then
							shouldPose = false
						else
							b.offscreenAt = clock + 0.16
						end
					end
				end
			end
			if shouldPose then
				Crew.pose(b.fig, feet, clock + b.seed, b.phase, b.pace, kind or "x", b.work, b.down, b.tell, b.show)
			end
			local n = math.floor(b.phase / math.pi + 0.5)
			if n ~= b.step then
				b.step = n
				if b.pace > 0.3 and Crew.onStep then
					Crew.onStep(pos, mine)
				end
			end
			if b.breath and not shouldHide and (clock + b.seed) % 3.4 < dt then
				b.breath:Emit(3)
			end
		end
	end
	direct = true
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Crew
