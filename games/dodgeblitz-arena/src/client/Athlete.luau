--!strict
-- Puppets. The server only moves plain hit-boxes; this draws a jointed athlete over every fighter and
-- acts out what they do. Every pose is a set of targets chased by springs, so moves overlap and settle.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Client = script.Parent
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any
local Art = require(Client:WaitForChild("AthleteArt", 10) :: ModuleScript) :: any
local BallArt = require(Client:WaitForChild("BallArt", 10) :: ModuleScript) :: any

local Athlete = {}
Athlete.speed = 1 -- slow motion factor
Athlete.charge = 0 -- the local player's wind-up, 0..1
Athlete.charging = false
Athlete.aim = nil :: Vector3?

local V3 = Vector3.new
local RIVAL = 1.28
local PIECES = {
	"hips",
	"torso",
	"head",
	"upperL",
	"upperR",
	"foreL",
	"foreR",
	"thighL",
	"thighR",
	"shinL",
	"shinR",
	"shoeL",
	"shoeR",
}
local UPPER, FORE, THIGH, SHIN = 0.92, 1.0, 1.04, 0.98
local ZERO = Vector3.zero

type Spring = { p: Vector3, v: Vector3 }
export type Pose = { [string]: Vector3 }
export type Puppet = {
	id: string,
	model: Model?,
	root: BasePart?,
	hum: Humanoid?,
	filter: { Instance },
	folder: Model,
	parts: { [string]: BasePart },
	offsets: { [string]: Vector3 },
	look: string,
	dressSeq: number,
	drawTeam: string,
	teamColor: Color3?,
	outfit: Color3?,
	isRival: boolean,
	big: number,
	building: boolean,
	head: number,
	skin: Color3,
	hair: Color3,
	number: number,
	springs: { [string]: Spring },
	yaw: number,
	phase: number,
	seed: number,
	action: string,
	actionAt: number,
	actionLen: number,
	lastPos: Vector3,
	speed: Vector3,
	hidden: { BasePart },
	hand: CFrame,
	chest: CFrame,
	tag: BillboardGui?,
	pips: { Frame },
	tagName: TextLabel?,
	crown: any,
	tagEnabled: boolean,
	tagAdornee: Instance?,
	tagCrown: boolean,
	tagNameVis: boolean,
	tagNameText: string,
	tagNameColor: Color3?,
	tagHp: number,
	tagPipVis: boolean,
	tagPipTeam: string,
	shield: BasePart?,
	flame: ParticleEmitter?,
	flameOn: boolean,
	plates: { TextLabel },
	flash: number,
	flashOn: boolean,
	team: string,
	cheerUntil: number,
}

local puppets: { [Instance]: Puppet } = {}
local byId: { [string]: Puppet } = {}
Athlete.byId = byId

Athlete.rival = "" -- the fighter you called out: wears a crown and a gold name
Athlete.solo = nil :: string? -- during a walk-out only this fighter is drawn
local limbo = Instance.new("Folder")

local stage: Folder
local rivals: Model
local friends: Model

local function hash(s: string): number
	local h = 7
	for i = 1, #s do
		h = (h * 31 + string.byte(s, i)) % 100003
	end
	return h
end

-- A bone: -Y runs from a to b, and the front (-Z) leans towards `front`.
local function bone(a: Vector3, b: Vector3, front: Vector3): CFrame
	local d = b - a
	local up = if d.Magnitude < 1e-4 then Vector3.yAxis else -d.Unit
	local right = front:Cross(up)
	if right.Magnitude < 1e-3 then
		right = Vector3.xAxis
	end
	right = right.Unit
	return CFrame.fromMatrix(a, right, up, right:Cross(up))
end

local function joint(a: Vector3, t: Vector3, l1: number, l2: number, pole: Vector3): (Vector3, Vector3)
	local d = t - a
	local len = math.clamp(d.Magnitude, 0.15, l1 + l2 - 0.02)
	local dir = if d.Magnitude < 1e-4 then -Vector3.yAxis else d.Unit
	local x = (l1 * l1 - l2 * l2 + len * len) / (2 * len)
	local h = math.sqrt(math.max(l1 * l1 - x * x, 0))
	local side = pole - dir * pole:Dot(dir)
	side = if side.Magnitude < 1e-3 then Vector3.zAxis else side.Unit
	return a + dir * x + side * h, a + dir * len
end

local function newSprings(): { [string]: Spring }
	local s = {}
	for _, k in { "hip", "body", "chest", "head", "handL", "handR", "footL", "footR" } do
		s[k] = { p = ZERO, v = ZERO }
	end
	s.footL.p, s.footR.p = V3(-0.4, 0, 0), V3(0.4, 0, 0)
	return s
end

local function chase(s: Spring, goal: Vector3, freq: number, damp: number, dt: number)
	local w = freq * math.pi * 2
	local n = math.max(1, math.ceil(dt * w / 0.5))
	local h = dt / n
	for _ = 1, n do
		s.v += ((goal - s.p) * w * w - s.v * 2 * damp * w) * h
		s.p += s.v * h
	end
end

local function ease(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Numbers, name and hearts ---------------------------------------------------------------------------

local function platePart(p: Puppet, back: boolean)
	local part = Theme.make("Part", {
		Size = V3(1.2, 1.1, 0.02),
		Transparency = 1,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Name = if back then "back" else "front",
		Parent = p.folder,
	})
	local gui = Theme.make("SurfaceGui", {
		Face = if back then Enum.NormalId.Back else Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 60,
		LightInfluence = 0.8,
		MaxDistance = 90,
		Parent = part,
	})
	local label = Theme.make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = tostring(p.number),
		FontFace = Theme.big,
		TextScaled = true,
		TextColor3 = Theme.paper,
		Parent = gui,
	})
	p.parts[part.Name] = part
	table.insert(p.plates, label)
end

local function buildTag(p: Puppet)
	local bb = Theme.make("BillboardGui", {
		Name = "Tag",
		Size = UDim2.fromOffset(170, 112),
		StudsOffsetWorldSpace = V3(0, 3.9, 0),
		AlwaysOnTop = false,
		LightInfluence = 0,
		MaxDistance = 130,
		ResetOnSpawn = false,
		Parent = stage,
	})
	local name = Theme.make("TextLabel", {
		Position = UDim2.fromOffset(0, 34),
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		FontFace = Theme.bold,
		TextSize = 17,
		TextColor3 = Theme.paper,
		Text = "",
		Parent = bb,
	})
	Theme.stroke(name, Theme.ink, 2.5, true)
	local crown = Theme.icon(bb, "crown", 30, Theme.gold, Theme.ink)
	crown.AnchorPoint = Vector2.new(0.5, 0)
	crown.Position = UDim2.new(0.5, 0, 0, 2)
	crown.Visible = false
	p.crown = crown
	for i = 1, 3 do
		local pip = Theme.make("Frame", {
			Size = UDim2.fromOffset(22, 9),
			Position = UDim2.new(0.5, (i - 2) * 26, 0, 64),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Theme.paper,
			BorderSizePixel = 0,
			Rotation = -12,
			Parent = bb,
		})
		Theme.stroke(pip, Theme.ink, 2.5, false)
		p.pips[i] = pip
	end
	p.tag, p.tagName = bb, name
end

-- Building -------------------------------------------------------------------------------------------

local function pieceName(slot: string): string
	return (string.gsub(slot, "[LR]$", ""))
end

local function dress(p: Puppet, team: string, outfit: Color3?)
	local look = Art.look(team, p.skin)
	if outfit then
		look.trim = outfit
	end
	p.building = true
	task.spawn(function()
		for _, slot in PIECES do
			local t = Art.piece(pieceName(slot), look, p.head, p.hair)
			if not p.folder.Parent then
				return
			end
			if t then
				local old = p.parts[slot]
				local c = t:Clone()
				if p.big ~= 1 then
					c.Size = t.Size * p.big
				end
				c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch = true, false, false, false
				c.CFrame = if old then old.CFrame else CFrame.new(0, -400, 0)
				c.Name = slot
				c.Parent = p.folder
				p.parts[slot] = c
				p.offsets[slot] = (t:GetAttribute("Offset") :: Vector3) * p.big
				if old then
					old:Destroy()
				end
			end
		end
		p.building = false
		p.dressSeq = (p.dressSeq or 0) + 1
	end)
end

local function newPuppet(id: string, parent: Instance): Puppet
	local h = hash(id)
	local folder = Instance.new("Model")
	folder.Name = id
	folder.Parent = parent
	local p: Puppet = {
		id = id,
		model = nil,
		root = nil,
		hum = nil,
		filter = {},
		folder = folder,
		parts = {},
		offsets = {},
		look = "",
		dressSeq = 0,
		drawTeam = "",
		teamColor = nil,
		outfit = nil,
		isRival = false,
		building = false,
		head = h % Art.headCount + 1,
		skin = Art.skins[math.floor(h / 8) % #Art.skins + 1],
		hair = Art.hair[math.floor(h / 40) % #Art.hair + 1],
		number = h % 89 + 10,
		springs = newSprings(),
		yaw = 0,
		phase = 0,
		seed = (h % 100) / 10,
		action = "",
		actionAt = 0,
		actionLen = 0,
		lastPos = ZERO,
		speed = ZERO,
		hidden = {},
		hand = CFrame.identity,
		chest = CFrame.identity,
		tag = nil,
		pips = {},
		tagName = nil,
		crown = nil,
		tagEnabled = true,
		tagAdornee = nil,
		tagCrown = false,
		tagNameVis = true,
		tagNameText = "",
		tagNameColor = nil,
		tagHp = -1,
		tagPipVis = true,
		tagPipTeam = "",
		shield = nil,
		flame = nil,
		flameOn = false,
		plates = {},
		flash = 0,
		flashOn = false,
		big = 1,
		team = "",
		cheerUntil = 0,
	}
	platePart(p, true)
	platePart(p, false)
	return p
end

-- Poses ----------------------------------------------------------------------------------------------
-- Hands are in chest space measured from the middle of the shoulders; feet are on the floor in body space.

local function setPose(q: Pose, k: { [string]: Vector3 }, w: number)
	for name, v in k do
		q[name] = q[name]:Lerp(v, w)
	end
end

local ACTIONS: { [string]: (q: Pose, t: number, p: Puppet) -> () } = {}

local WINDUP: Pose = {
	hip = V3(0.12, -0.3, 0.25),
	body = V3(0.18, -0.95, 0.08),
	chest = V3(0.12, -0.45, 0.12),
	handR = V3(1.25, 0.85, 1.05),
	handL = V3(-0.7, 0.1, -1.55),
	footL = V3(-0.35, 0, -1.05),
	footR = V3(0.5, 0, 0.8),
	head = V3(0, 1.1, 0),
}
local RELEASE: Pose = {
	hip = V3(0, -0.4, -0.5),
	body = V3(-0.42, 0.75, 0),
	chest = V3(-0.3, 0.45, -0.1),
	handR = V3(0.1, -0.35, -1.75),
	handL = V3(-1.1, -0.7, 0.7),
	footL = V3(-0.3, 0, -1.25),
	footR = V3(0.45, 0.35, 1.1),
	head = V3(0.1, -0.9, 0),
}

function ACTIONS.windup(q)
	setPose(q, WINDUP, 1)
end
function ACTIONS.throw(q, t)
	setPose(q, RELEASE, 1 - ease((t - 0.55) / 0.45))
end
function ACTIONS.fake(q, t)
	setPose(q, if t < 0.45 then WINDUP else RELEASE, if t < 0.45 then 1 else 0.45 * (1 - ease((t - 0.6) / 0.4)))
end
function ACTIONS.catch(q, t)
	local w = 1 - ease((t - 0.7) / 0.3)
	setPose(q, {
		hip = V3(0, -0.5, 0.1),
		body = V3(-0.12, 0, 0),
		handL = V3(-0.5, 0.05, -1.45),
		handR = V3(0.5, 0.05, -1.45),
		footL = V3(-0.8, 0, -0.35),
		footR = V3(0.8, 0, 0.35),
	}, w)
end
function ACTIONS.caught(q, t)
	local w = 1 - ease((t - 0.75) / 0.25)
	setPose(q, {
		hip = V3(0, -0.15 + math.sin(t * 9) * 0.08, 0),
		body = V3(0.28, 0, 0),
		handL = V3(-0.35, 1.35, -0.75),
		handR = V3(0.35, 1.35, -0.75),
		head = V3(0.35, 0, 0),
	}, w)
end
function ACTIONS.parry(q, t)
	local k = if t < 0.3 then 1 else 1 - ease((t - 0.3) / 0.7)
	setPose(q, {
		body = V3(-0.1, 0.9 - t * 1.6, 0),
		handL = V3(-0.9, 0.55, -1.25),
		handR = V3(0.9, 0.55, -1.25),
		hip = V3(0, -0.55, 0),
		footL = V3(-0.95, 0, -0.5),
		footR = V3(0.95, 0, 0.5),
	}, k)
end
function ACTIONS.dash(q, t)
	local w = 1 - ease((t - 0.5) / 0.5)
	setPose(q, {
		hip = V3(0, -0.95, 0),
		body = V3(-0.75, 0, 0),
		handL = V3(-1.2, -0.3, 0.9),
		handR = V3(1.2, -0.3, 0.9),
		footL = V3(-0.35, 0.2, 1.35),
		footR = V3(0.4, 0, -0.9),
		head = V3(0.55, 0, 0),
	}, w)
end
function ACTIONS.hurt(q, t)
	local w = 1 - ease((t - 0.35) / 0.65)
	setPose(q, {
		hip = V3(0, -0.25, 0.35),
		body = V3(0.55, 0.35, 0.18),
		handL = V3(-1.4, 0.5, -0.5),
		handR = V3(1.4, 0.2, -0.4),
		footL = V3(-0.5, 0.35, -0.8),
		head = V3(0.6, 0.2, 0.2),
	}, w)
end
function ACTIONS.cheer(q, t, p)
	local a = t * 14 + p.seed
	local w = 1 - ease((t - 0.85) / 0.15)
	setPose(q, {
		hip = V3(0, math.abs(math.sin(a)) * 0.75 - 0.2, 0),
		body = V3(0.12, math.sin(a) * 0.25, 0),
		handL = V3(-0.75, 1.35 + math.sin(a) * 0.2, -0.3),
		handR = V3(0.75, 1.45 - math.sin(a) * 0.2, -0.3),
		footL = V3(-0.55, math.max(math.abs(math.sin(a)) * 0.75 - 0.1, 0), 0),
		footR = V3(0.55, math.max(math.abs(math.sin(a)) * 0.75 - 0.1, 0), 0),
		head = V3(0.2, 0, 0),
	}, w)
end

local LENGTH: { [string]: number } = {
	windup = 9,
	throw = 0.42,
	fake = 0.45,
	catch = 0.42,
	caught = 0.75,
	parry = 0.55,
	dash = 0.36,
	hurt = 0.5,
	cheer = 1.6,
}

function Athlete.act(id: string, action: string, len: number?)
	local p = byId[id]
	if p then
		p.action = action
		p.actionAt = 0
		p.actionLen = len or LENGTH[action] or 0.4
	end
end

function Athlete.flash(id: string)
	local p = byId[id]
	if p then
		p.flash = 1
	end
end

function Athlete.handOf(id: string): CFrame?
	local p = byId[id]
	return if p then p.hand else nil
end

function Athlete.chestOf(id: string): CFrame?
	local p = byId[id]
	return if p then p.chest else nil
end

-- Works out this frame's targets, runs the springs and places every piece.
local function pose(
	p: Puppet,
	base: CFrame,
	vel: Vector3,
	dt: number,
	clock: number,
	flags: { [string]: any },
	moves: { BasePart },
	cfs: { CFrame }
)
	local sp = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local lv = base:VectorToObjectSpace(vel)
	local dir = if sp > 0.5 then Vector3.new(lv.X, 0, lv.Z).Unit else ZERO
	local run = math.clamp(sp / 16, 0, 1.25)
	p.phase += dt * (if sp > 1 then 5 + sp * 0.62 else 0)
	local a = p.phase
	local breathe = math.sin(clock * 2.4 + p.seed)
	local ready = if flags.match then 1 else 0

	local q: Pose = {
		hip = V3(0, -0.12 - ready * 0.24 + breathe * 0.035, 0),
		body = V3(-0.06 - ready * 0.16, 0, 0),
		chest = V3(0, math.sin(clock * 0.9 + p.seed) * 0.06, 0),
		head = V3(0.04 + ready * 0.14, math.sin(clock * 0.7 + p.seed * 3) * 0.16 * (1 - ready), 0),
		handL = V3(-0.42 - 0.4 * (1 - ready), -1.05 + ready * 0.55 + breathe * 0.04, -0.4 - ready * 0.75),
		handR = V3(0.42 + 0.4 * (1 - ready), -1.05 + ready * 0.5 + breathe * 0.05, -0.4 - ready * 0.7),
		footL = V3(-0.42 - ready * 0.28, 0, -0.1 - ready * 0.32),
		footR = V3(0.42 + ready * 0.28, 0, 0.1 + ready * 0.32),
	}
	if sp > 1 then
		local w = math.min(run * 1.4, 1)
		local stride = 0.5 + run * 0.75
		local function foot(side: number, ph: number): Vector3
			local fwd = math.cos(ph) * stride
			local lift = math.max(math.sin(ph), 0)
			return V3(side * 0.3, lift * (0.35 + run * 0.55), 0) + dir * (fwd - lift * 0.25)
		end
		local lean = dir * run
		setPose(q, {
			hip = V3(0, -0.22 + math.abs(math.cos(a)) * 0.2 * run, 0),
			body = V3(lean.Z * 0.34 - 0.06, math.sin(a) * 0.12, -lean.X * 0.26),
			chest = V3(0, math.cos(a) * 0.3 * math.abs(dir.Z), 0),
			footL = foot(-1, a),
			footR = foot(1, a + math.pi),
			handL = V3(-0.75, -0.55 + 0.2 * math.sin(a), -0.35 + math.cos(a) * 0.75),
			handR = V3(0.75, -0.55 - 0.2 * math.sin(a), -0.35 - math.cos(a) * 0.75),
			head = V3(0.1 - lean.Z * 0.2, 0, 0),
		}, w)
	end
	if flags.holding then
		local bob = math.sin(a * 2) * 0.05 * run
		q.handR = V3(0.92, -0.3 + bob + breathe * 0.03, -0.72)
		if sp < 2 then
			q.handL = V3(-0.15, -0.5 + bob, -1.05)
		end
	end
	if flags.air and not flags.ko then
		setPose(q, {
			footL = V3(-0.4, 0.7, 0.35),
			footR = V3(0.4, 0.4, -0.4),
			handL = V3(-1.25, 0.1, -0.2),
			handR = if flags.holding then q.handR else V3(1.25, 0.1, -0.2),
		}, 0.85)
	end
	local freq, damp = 5, 0.72
	if flags.windup and flags.windup > 0 then
		setPose(q, WINDUP, 0.35 + 0.65 * ease(flags.windup))
		freq = 6
	end
	if p.action ~= "" then
		p.actionAt += dt
		local t = p.actionAt / p.actionLen
		if t >= 1 then
			p.action = ""
		else
			ACTIONS[p.action](q, t, p)
			freq, damp = if p.action == "throw" then 9 else 7, 0.62
		end
	end
	if flags.curled then
		setPose(q, {
			hip = V3(0, -0.9, 0),
			body = V3(-1.2, 0, 0),
			handL = V3(-0.5, -1, -0.5),
			handR = V3(0.5, -1, -0.5),
			footL = V3(-0.3, 0.7, -0.6),
			footR = V3(0.3, 0.7, -0.6),
			head = V3(-0.6, 0, 0),
		}, 1)
	elseif flags.caged then
		setPose(q, { handL = V3(-0.9, 0.9, -1), handR = V3(0.9, 0.9, -1), hip = V3(0, -0.4, 0) }, 1)
	elseif flags.ko then
		local s = clock * 9 + p.seed
		local loose = if flags.air then 1 else 0.12
		setPose(q, {
			hip = ZERO,
			body = V3(0.25 + math.sin(s) * 0.2 * loose, math.sin(s * 0.7) * 0.4 * loose, 0),
			head = V3(0.5 * loose, math.cos(s) * 0.3 * loose, 0.2),
			handL = V3(-1.5, 0.6 + math.sin(s * 1.1) * 0.7 * loose, -0.2 + math.cos(s) * 0.7 * loose),
			handR = V3(1.4, 0.8 + math.cos(s * 1.3) * 0.7 * loose, 0.1 + math.sin(s) * 0.7 * loose),
			footL = V3(-0.75, 0.35 + math.sin(s) * 0.6 * loose, -0.5 * loose),
			footR = V3(0.6, 0.2 + math.cos(s) * 0.6 * loose, 0.6 * loose),
		}, 1)
		freq, damp = 4, 0.5
	end

	local footFreq = if sp > 1 or p.action ~= "" then 14 else 7
	for name, s in p.springs do
		local isFoot = name == "footL" or name == "footR"
		chase(s, q[name], if isFoot then footFreq else freq, if isFoot then 0.9 else damp, dt)
	end
	local S = p.springs
	local hips = base
		* CFrame.new(V3(0, 2.18, 0) + S.hip.p)
		* CFrame.Angles(S.body.p.X * 0.35, S.body.p.Y * 0.45, S.body.p.Z * 0.5)
	local torso = hips
		* CFrame.new(0, 0.12, 0)
		* CFrame.Angles(S.body.p.X * 0.65, S.body.p.Y * 0.55, S.body.p.Z * 0.5)
		* CFrame.Angles(S.chest.p.X, S.chest.p.Y, S.chest.p.Z)
	local neck = torso * CFrame.new(0, 1.92, 0)
	-- the head stays on the game while the body twists under it
	local head = neck
		* CFrame.Angles(0, -(S.body.p.Y + S.chest.p.Y) * 0.75 + S.head.p.Y * 0.25, 0)
		* CFrame.Angles(S.head.p.X - S.body.p.X * 0.7, 0, S.head.p.Z)

	local function put(slot: string, cf: CFrame)
		local part = p.parts[slot]
		if part then
			table.insert(moves, part)
			if p.big ~= 1 then
				local at = base.Position
				cf = cf.Rotation + at + (cf.Position - at) * p.big
			end
			table.insert(cfs, cf * CFrame.new(p.offsets[slot] or ZERO))
		end
	end
	put("hips", hips)
	put("torso", torso)
	put("head", head)
	put("back", torso * CFrame.new(0, 1.0, 0.475) * CFrame.Angles(0.06, 0, 0))
	put("front", torso * CFrame.new(0, 1.0, -0.475) * CFrame.Angles(-0.06, 0, 0))
	for side = -1, 1, 2 do
		local k = if side < 0 then "L" else "R"
		local sh = torso * V3(side * 0.84, 1.48, 0)
		local target = torso * (V3(0, 1.48, 0) + (S["hand" .. k] :: Spring).p)
		local pole = torso:VectorToWorldSpace(V3(side * 0.7, -0.7, 0.55))
		local elbow, wrist = joint(sh, target, UPPER, FORE, pole)
		local front = torso.LookVector
		put("upper" .. k, bone(sh, elbow, front))
		local fore = bone(elbow, wrist, torso:VectorToWorldSpace(V3(-side * 0.5, 0.2, -1)))
		put("fore" .. k, fore)
		if side > 0 then
			p.hand = CFrame.new((fore * CFrame.new(0, -1.05, -1.05)).Position) * torso.Rotation
		end

		local fs = (S["foot" .. k] :: Spring).p
		local hip = hips * V3(side * 0.32, -0.16, 0)
		local pitch = math.clamp(fs.Y * 0.9, 0, 1)
		local ankle = base * V3(fs.X, fs.Y + 0.33, fs.Z)
		local knee, foot = joint(hip, ankle, THIGH, SHIN, base:VectorToWorldSpace(V3(side * 0.25, 0, -1)))
		put("thigh" .. k, bone(hip, knee, base.LookVector))
		put("shin" .. k, bone(knee, foot, base.LookVector))
		put("shoe" .. k, CFrame.new(foot) * base.Rotation * CFrame.Angles(-pitch, -side * 0.16, 0))
	end
	p.chest = torso * CFrame.new(0, 1.2, 0)
	if p.big ~= 1 then
		local at = base.Position
		p.chest = p.chest.Rotation + at + (p.chest.Position - at) * p.big
		p.hand = p.hand.Rotation + at + (p.hand.Position - at) * p.big
	end
end

-- Tracking the server's fighters ---------------------------------------------------------------------

local function hide(p: Puppet, inst: Instance)
	if inst:IsA("BasePart") and inst.Name ~= "CurlShell" then
		inst.LocalTransparencyModifier = 1
		inst.CastShadow = false
		table.insert(p.hidden, inst)
	elseif inst:IsA("Decal") then
		inst.Transparency = 1
	elseif inst:IsA("Humanoid") then
		inst.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		inst.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
end

local function add(inst: Instance)
	if puppets[inst] or not inst:IsA("Model") then
		return
	end
	local id = tostring(inst:GetAttribute("FighterId") or inst.Name)
	local p = newPuppet(id, friends)
	p.model = inst
	p.filter = { inst, stage }
	local seedName = tostring(inst:GetAttribute("DisplayName") or id)
	local h = hash(seedName)
	p.head = h % Art.headCount + 1
	p.skin = Art.skins[math.floor(h / 8) % #Art.skins + 1]
	p.hair = Art.hair[math.floor(h / 40) % #Art.hair + 1]
	p.number = h % 89 + 10
	for _, l in p.plates do
		l.Text = tostring(p.number)
	end
	puppets[inst] = p
	byId[id] = p
	for _, d in inst:GetDescendants() do
		hide(p, d)
	end
	inst.DescendantAdded:Connect(function(d)
		hide(p, d)
	end)
	buildTag(p)
end

local function remove(inst: Instance)
	local p = puppets[inst]
	if p then
		puppets[inst] = nil
		if byId[p.id] == p then
			byId[p.id] = nil
		end
		p.folder:Destroy()
		if p.tag then
			p.tag:Destroy()
		end
		if p.shield then
			p.shield:Destroy()
		end
	end
end

function Athlete.init()
	stage = Instance.new("Folder")
	stage.Name = "Athletes"
	stage.Parent = workspace
	friends = Instance.new("Model")
	friends.Name = "Friends"
	friends.Parent = stage
	rivals = Instance.new("Model")
	rivals.Name = "Rivals"
	rivals.Parent = stage
	Theme.make("Highlight", {
		FillTransparency = 1,
		OutlineColor = Theme.ink,
		OutlineTransparency = 0.25,
		DepthMode = Enum.HighlightDepthMode.Occluded,
		Adornee = rivals,
		Parent = stage,
	})
	BallArt.handOf = Athlete.handOf
	for _, i in CollectionService:GetTagged("Fighter") do
		add(i)
	end
	CollectionService:GetInstanceAddedSignal("Fighter"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Fighter"):Connect(remove)
end

-- A puppet that is not in the match: title screen, locker room, podium. Drive it with Athlete.stand.
function Athlete.statue(id: string, team: string, outfit: Color3?, parent: Instance): Puppet
	local p = newPuppet(id, parent)
	p.team = team
	dress(p, team, outfit)
	return p
end

function Athlete.redress(p: Puppet, team: string, outfit: Color3?)
	dress(p, team, outfit)
end

function Athlete.stand(p: Puppet, base: CFrame, dt: number, clock: number, flags: { [string]: any }?, vel: Vector3?)
	local moves: { BasePart }, cfs: { CFrame } = {}, {}
	pose(p, base, vel or ZERO, dt, clock, flags or {}, moves, cfs)
	workspace:BulkMoveTo(moves, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	if p.parts.head == nil then
		p.hand = base
	end
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true

local caged: { [string]: number } = {}
-- Runs fn while the fighter stands upright at rest, so a portrait never catches a dive or a fall.
function Athlete.still(p: Puppet, fn: () -> ())
	local was, phase, hand, chest = p.springs, p.phase, p.hand, p.chest
	p.springs = newSprings()
	for _ = 1, 45 do
		Athlete.stand(p, CFrame.new(p.lastPos), 1 / 30, 0.6)
	end
	fn()
	p.springs, p.phase, p.hand, p.chest = was, phase, hand, chest
end

function Athlete.cage(id: string, seconds: number)
	caged[id] = os.clock() + seconds
end

local stepMoves: { BasePart } = {}
local stepCfs: { CFrame } = {}
local stepFlags: { [string]: any } = {}
local RIVAL_NAME_COLOR = Color3.fromRGB(170, 255, 248)

function Athlete.step(dt: number, clock: number)
	local me = Players.LocalPlayer.Character
	local myTeam = me and me:GetAttribute("Team")
	if me and me:GetAttribute("InMatch") and myTeam then
		Theme.mine = tostring(myTeam)
	end
	table.clear(stepMoves)
	table.clear(stepCfs)
	local sdt = math.min(dt, 0.05) * Athlete.speed
	local now = workspace:GetServerTimeNow()
	local cam = workspace.CurrentCamera
	local camPos = cam.CFrame.Position
	local solo = Athlete.solo
	for inst, p in puppets do
		local model = inst :: Model
		local root = p.root
		if not root or root.Parent ~= model then
			root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
			p.root = root
		end
		if not root or not model:IsDescendantOf(workspace) then
			if not model.Parent then
				remove(inst)
			end
			continue
		end
		for i = #p.hidden, 1, -1 do
			local h = p.hidden[i]
			if h.Parent then
				if h.LocalTransparencyModifier ~= 1 then
					h.LocalTransparencyModifier = 1
				end
			else
				table.remove(p.hidden, i)
			end
		end
		local inMatch = model:GetAttribute("InMatch") == true
		local teamAttr = model:GetAttribute("Team")
		local team = tostring(teamAttr or "")
		local drawTeam = if inMatch then team else "hub"
		local outfit = model:GetAttribute("Outfit") :: Color3?
		local rival = inMatch and model ~= me and myTeam ~= nil and team ~= myTeam
		local teamColor = Theme.team(drawTeam)
		if
			not p.building
			and (drawTeam ~= p.drawTeam or teamColor ~= p.teamColor or outfit ~= p.outfit or rival ~= p.isRival)
		then
			p.drawTeam = drawTeam
			p.teamColor = teamColor
			p.outfit = outfit
			p.isRival = rival
			p.look = drawTeam
				.. teamColor:ToHex()
				.. (if outfit then outfit:ToHex() else "")
				.. (if rival then "+" else "")
			p.team = drawTeam
			-- rivals are drawn a quarter larger so a throw across the court still has a face to aim at
			p.big = if rival then RIVAL else 1
			dress(p, drawTeam, outfit)
		end
		local hiddenNow = solo ~= nil and p.id ~= solo
		local want: Instance = if hiddenNow then limbo elseif rival then rivals else friends
		if p.folder.Parent ~= want then
			p.folder.Parent = want
		end
		if hiddenNow then
			local tag = p.tag
			if tag and p.tagEnabled then
				p.tagEnabled = false
				tag.Enabled = false
			end
			if p.flame and p.flameOn then
				p.flameOn = false
				p.flame.Enabled = false
			end
			continue
		end

		local ko = model:GetAttribute("KO") == true
		local curled = model:GetAttribute("Curled") == true
		local hum = p.hum
		if not hum or hum.Parent ~= model then
			hum = model:FindFirstChildOfClass("Humanoid")
			p.hum = hum
		end
		local foot = if hum and hum.RigType == Enum.HumanoidRigType.R15 then hum.HipHeight + root.Size.Y / 2 else 3
		local pos = root.Position
		local vel = root.AssemblyLinearVelocity
		p.speed = p.speed:Lerp(vel, math.min(dt * 14, 1))
		local face = root.CFrame.LookVector
		if inMatch and not ko and model ~= me then
			-- play to the other side of the court, so everybody strafes instead of turning their back
			local best = 1e9
			for other, o in puppets do
				if
					o ~= p
					and other:GetAttribute("InMatch")
					and other:GetAttribute("Team") ~= teamAttr
					and not other:GetAttribute("KO")
				then
					local d = o.lastPos - pos
					local mag = d.Magnitude
					if mag < best then
						best, face = mag, d
					end
				end
			end
		end
		if solo == p.id then
			face = camPos - pos
		end
		p.lastPos = pos
		local goal = math.atan2(-face.X, -face.Z)
		local diff = (goal - p.yaw + math.pi) % (2 * math.pi) - math.pi
		p.yaw += diff * math.min(dt * (if model == me then 22 else 9), 1)
		local base: CFrame
		if ko then
			base = root.CFrame * CFrame.new(0, -foot + 0.3, 0)
		else
			base = CFrame.new(pos - Vector3.new(0, foot, 0)) * CFrame.Angles(0, p.yaw, 0)
		end
		local air = false
		if not curled then
			rayParams.FilterDescendantsInstances = p.filter
			air = workspace:Raycast(pos, Vector3.new(0, -foot - 0.9, 0), rayParams) == nil
		end
		local until_ = caged[p.id]
		local holding = (model:GetAttribute("Holding") or "") ~= ""
		stepFlags.match = inMatch
		stepFlags.holding = holding
		stepFlags.air = air
		stepFlags.ko = ko
		stepFlags.curled = curled
		stepFlags.caged = until_ ~= nil and until_ > clock
		stepFlags.windup = if model == me and Athlete.charging then 0.25 + Athlete.charge * 0.75 else nil
		if curled and inMatch then
			base = CFrame.new(pos - Vector3.new(0, 1.9, 0)) * CFrame.Angles(0, p.yaw, 0)
		end
		pose(p, base, if ko then ZERO else p.speed, sdt, clock, stepFlags, stepMoves, stepCfs)

		-- white-hot flash when struck
		if p.flash > 0 or p.flashOn then
			p.flash = math.max(p.flash - dt * 7, 0)
			local on = p.flash > 0.6
			if on ~= p.flashOn then
				p.flashOn = on
				local mat = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
				for _, slot in PIECES do
					local part = p.parts[slot] :: any
					if part and part:IsA("MeshPart") then
						part.Material = mat
					end
				end
			end
		end

		local tag = p.tag
		if tag then
			local d = (camPos - pos).Magnitude
			local wantEnabled = not solo and model ~= me and not ko and not curled and d > 6 and (inMatch or d < 60)
			if wantEnabled ~= p.tagEnabled then
				p.tagEnabled = wantEnabled
				tag.Enabled = wantEnabled
			end
			if wantEnabled then
				if p.tagAdornee ~= root then
					p.tagAdornee = root
					tag.Adornee = root
				end
				if p.tagName then
					local called = rival and p.id == Athlete.rival
					if called ~= p.tagCrown then
						p.tagCrown = called
						p.crown.Visible = called
					end
					local nameVis = called or not rival or not inMatch
					if nameVis ~= p.tagNameVis then
						p.tagNameVis = nameVis
						p.tagName.Visible = nameVis
					end
					if nameVis then
						local disp = tostring(model:GetAttribute("DisplayName") or "")
						if disp ~= p.tagNameText then
							p.tagNameText = disp
							p.tagName.Text = disp
						end
						local col = if called then Theme.gold elseif rival then RIVAL_NAME_COLOR else Theme.paper
						if col ~= p.tagNameColor then
							p.tagNameColor = col
							p.tagName.TextColor3 = col
						end
					end
				end
				local pipVis = inMatch and not rival
				local hp = (model:GetAttribute("Hp") or 0) :: number
				if pipVis ~= p.tagPipVis or (pipVis and (hp ~= p.tagHp or team ~= p.tagPipTeam)) then
					p.tagPipVis = pipVis
					p.tagHp = hp
					p.tagPipTeam = team
					local tc = if pipVis then Theme.team(team) else Theme.inkSoft
					for i, pip in p.pips do
						pip.Visible = pipVis
						if pipVis then
							pip.BackgroundColor3 = if i <= hp then tc else Theme.inkSoft
						end
					end
				end
			end
		end

		local shielded = (model:GetAttribute("ShieldUntil") or 0) :: number > now and inMatch
		if shielded and not p.shield then
			p.shield = Theme.make("Part", {
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 7.4,
				Material = Enum.Material.ForceField,
				Color = Theme.team(team),
				Transparency = 0.35,
				Anchored = true,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				CastShadow = false,
				Parent = stage,
			})
		elseif not shielded and p.shield then
			p.shield:Destroy()
			p.shield = nil
		end
		if p.shield then
			p.shield.CFrame = CFrame.new(pos)
		end

		local hot = model:GetAttribute("Heated") == true and holding
		local hand = p.parts.foreR
		if hot and hand and (not p.flame or p.flame.Parent == nil) then
			p.flame = BallArt.emitter(hand, {
				Texture = "rbxasset://textures/particles/fire_main.dds",
				Rate = 70,
				Lifetime = NumberRange.new(0.25, 0.5),
				Speed = NumberRange.new(2, 5),
				SpreadAngle = Vector2.new(40, 40),
				Size = NumberSequence.new(2.2, 0.2),
				LightEmission = 0.8,
				Color = ColorSequence.new(Color3.fromRGB(255, 220, 110), Color3.fromRGB(255, 70, 50)),
				Transparency = NumberSequence.new(0.3, 1),
				Acceleration = Vector3.new(0, 9, 0),
			})
			p.flameOn = true
		end
		if p.flame and hot ~= p.flameOn then
			p.flameOn = hot
			p.flame.Enabled = hot
		end
	end
	if #stepMoves > 0 then
		workspace:BulkMoveTo(stepMoves, stepCfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local BODY_PIECES = { "hips", "shoe", "torso", "upper", "fore", "thigh", "shin" }

function Athlete.preload()
	local roster: { Puppet } = {}
	for _, p in puppets do
		table.insert(roster, p)
	end
	for _, team in { "A", "B" } do
		local baseLook = Art.look(team, Art.skins[1])
		Art.piece("hips", baseLook)
		Art.piece("shoe", baseLook)
		local seenSkins: { [Color3]: boolean } = {}
		for _, p in roster do
			local outfit = p.model and p.model:GetAttribute("Outfit") :: Color3?
			local look = Art.look(team, p.skin)
			if outfit then
				look.trim = outfit
			end
			if not seenSkins[p.skin] or outfit then
				seenSkins[p.skin] = true
				for _, n in BODY_PIECES do
					Art.piece(n, look)
				end
			end
			Art.piece("head", look, p.head, p.hair)
		end
	end
end

return Athlete
