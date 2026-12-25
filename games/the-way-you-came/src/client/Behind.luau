--!strict
-- The dolls: wooden copies of a player that walk exactly what that player walked, k x 15 s later.
--   Behind.line(owner, parent, origin): Line   one line of dolls. origin = the house's corner in the world
--     line:dress(paint, gifts)        "china", { "scarf", ... }: now and for every doll that still comes
--     line:go(began)                  the owner crossed the doorstep at this server time. Clears the old walk
--     line:round(plan, holes)         the house and the holes in its floor, the list itself: the dolls walk round them. Call it
--                                     again when a hole is new
--     line:feed(list)                 { { t, x, z, yaw } }: t = seconds since `began`, or server time; both work
--     line:step(now, dt, me)          me = your place in the house, or nil. Call once per frame
--     line.dolls[k]                   { k, here, inside, pos, yaw, speed, walker }; here = it has a place in the world,
--                                     inside = it crossed the doorstep: only now it counts and can catch
--     line:leave(k) / line:burst(k)   gone quietly / falls apart
--                                     burst(k, hold, back): stands frozen for `hold` seconds first; back = thrown back
--     line:lever(k) / line:snap(k)    reaches for the lever / its head turns to you and its eyes are open for 0.3 s
--     line:stare(k)                   it stands in front of you with open eyes
--     line:clear() / line:destroy()
--     line.onStep(k, pos)  line.onEnter(k)      a foot came down, a doll crossed the doorstep (set them yourself)
--     line.count = 8                  how many bodies are kept ready
--   Behind.copy(owner, wooden): Model?   a copy of a player to pose with. Yields. nil if there is no avatar at all
--   Behind.pose(model, joints)           joints: { LeftHip = CFrame, ... } relative to standing straight
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared.Config)
local Hole = require(Shared.Sim.Hole)
local Dance = require(script.Parent.Dance)
local Doll = require(script.Parent.Doll)
local Wear = require(script.Parent.Wear)

local Behind = {}
Behind.__index = Behind
Behind.Gap = 15
local LOOK = 20 -- studs: from here on two dolls that will pass each other at a hole look at each other
Behind.Early = 1.2 -- a doll stands on the porch this long before its step, so it is there when the door opens

type Row = { number }

export type Behind = typeof(setmetatable(
	{} :: {
		owner: number,
		model: Model?,
		root: BasePart?,
		lift: number,
		joints: { [string]: { motor: Motor6D, rest: CFrame } },
		at: number,
		here: boolean,
		pos: Vector3, -- on the floor, in the house
		yaw: number,
		speed: number,
		stride: number,
		phase: number,
		reach: number,
		snap: number,
		awake: boolean,
		spin: number,
		edge: number, -- 0 to 1: how near it is to a hole in the floor
		look: Vector3?, -- the other doll that comes past the same hole
		neck: number,
		nod: number,
		delay: number,
		dances: { number },
		list: { Row },
		origin: Vector3,
	},
	Behind
))

-- Fresh joints from the rig's own attachments: avatars come with different kinds, and an animated one keeps its pose.
local R15 = {
	{ "Root", "HumanoidRootPart", "LowerTorso" },
	{ "Waist", "LowerTorso", "UpperTorso" },
	{ "Neck", "UpperTorso", "Head" },
	{ "LeftShoulder", "UpperTorso", "LeftUpperArm" },
	{ "LeftElbow", "LeftUpperArm", "LeftLowerArm" },
	{ "LeftWrist", "LeftLowerArm", "LeftHand" },
	{ "RightShoulder", "UpperTorso", "RightUpperArm" },
	{ "RightElbow", "RightUpperArm", "RightLowerArm" },
	{ "RightWrist", "RightLowerArm", "RightHand" },
	{ "LeftHip", "LowerTorso", "LeftUpperLeg" },
	{ "LeftKnee", "LeftUpperLeg", "LeftLowerLeg" },
	{ "LeftAnkle", "LeftLowerLeg", "LeftFoot" },
	{ "RightHip", "LowerTorso", "RightUpperLeg" },
	{ "RightKnee", "RightUpperLeg", "RightLowerLeg" },
	{ "RightAnkle", "RightLowerLeg", "RightFoot" },
}
local function rejoint(model: Model)
	for _, d in model:GetDescendants() do
		if
			d:IsA("AnimationConstraint")
			or d:IsA("BallSocketConstraint")
			or d:IsA("NoCollisionConstraint")
			or d:IsA("Motor6D")
		then
			d:Destroy()
		end
	end
	for _, j in R15 do
		local p0, p1 = model:FindFirstChild(j[2]) :: BasePart?, model:FindFirstChild(j[3]) :: BasePart?
		local a0 = p0 and p0:FindFirstChild(j[1] .. "RigAttachment") :: Attachment?
		local a1 = p1 and p1:FindFirstChild(j[1] .. "RigAttachment") :: Attachment?
		if p0 and p1 and a0 and a1 then
			local m = Instance.new("Motor6D")
			m.Name = j[1]
			m.C0, m.C1 = a0.CFrame, a1.CFrame
			m.Part0, m.Part1 = p0, p1
			m.Parent = p1
		end
	end
end

-- A copy of a player: wooden for a line, with the real face for portraits and for the one you save on night 5.
function Behind.copy(owner: number, wooden: boolean): Model?
	local player = Players:GetPlayerByUserId(owner)
	local model: Model? = nil
	-- somebody who has just arrived gets three seconds to appear
	local t0 = os.clock()
	while player and player.Parent and os.clock() - t0 < 3 do
		local c = player.Character
		if c and c:FindFirstChildOfClass("Humanoid") and player:HasAppearanceLoaded() then
			break
		end
		task.wait(0.1)
	end
	local c = player and player.Character
	local human = c and c:FindFirstChildOfClass("Humanoid")
	if c and human and human.RigType == Enum.HumanoidRigType.R15 and c:FindFirstChild("UpperTorso") then
		local was = c.Archivable
		c.Archivable = true
		local ok, m = pcall(function()
			return c:Clone()
		end)
		c.Archivable = was
		model = if ok then m else nil
	end
	if not model then
		-- a doll needs elbows and knees: anybody without them gets a jointed copy in the same clothes
		local tries: { () -> HumanoidDescription? } = {
			function()
				return if human then human:FindFirstChildOfClass("HumanoidDescription") else nil
			end,
			function()
				return if owner > 0 then Players:GetHumanoidDescriptionFromUserIdAsync(owner) else nil
			end,
			function()
				-- nobody we know: a plain figure in blue
				local d = Instance.new("HumanoidDescription")
				local skin = Color3.fromRGB(226, 178, 140)
				d.HeadColor, d.LeftArmColor, d.RightArmColor = skin, skin, skin
				d.TorsoColor = Color3.fromRGB(58, 104, 176)
				d.LeftLegColor, d.RightLegColor = Color3.fromRGB(44, 58, 104), Color3.fromRGB(44, 58, 104)
				return d
			end,
		}
		for _, try in tries do
			local ok, m = pcall(function()
				local d = try()
				return if d then Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15) else nil
			end)
			if ok and m then
				model = m
				break
			end
		end
	end
	if not model then
		return nil
	end
	for _, d in model:GetDescendants() do
		if
			d:IsA("LuaSourceContainer")
			or d:IsA("Sound")
			or d:IsA("Animator")
			or d:IsA("ForceField")
			or d:IsA("Tool")
			or d:IsA("BillboardGui")
			or d.Name == "Gift"
		then
			d:Destroy()
		elseif d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Fire") or d:IsA("Sparkles") or d:IsA("Smoke") then
			d.Enabled = false
		elseif d:IsA("BasePart") then
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Massless = true
			d.Anchored = false
			d.LocalTransparencyModifier = 0
		end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.EvaluateStateMachine = false
		hum.RequiresNeck = false
		hum.AutomaticScalingEnabled = false
	end
	rejoint(model)
	if wooden then
		Doll.dress(model)
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.Anchored = true
		root.Transparency = 1
	end
	return model
end

function Behind.pose(model: Model, joints: { [string]: CFrame })
	for name, r in joints do
		local j = model:FindFirstChild(name, true)
		if j and j:IsA("Motor6D") then
			local rest = j:GetAttribute("Rest") :: CFrame?
			if not rest then
				rest = j.C0
				j:SetAttribute("Rest", rest)
			end
			j.C0 = (rest :: CFrame) * r
		end
	end
end

local function put(self: Behind, model: Model, parent: Instance)
	model.Name = "Doll"
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = model:FindFirstChildOfClass("Humanoid")
	if root and hum then
		self.root = root
		self.lift = hum.HipHeight + root.Size.Y / 2
		for _, j in model:GetDescendants() do
			if j:IsA("Motor6D") then
				self.joints[j.Name] = { motor = j, rest = j.C0 }
				j.Transform = CFrame.identity
			end
		end
		self.model = model
		root.CFrame = CFrame.new(self.origin - Vector3.new(0, 200, 0))
		model.Parent = parent
	end
end

-- One doll on its own. late: seconds behind the walk it is fed.
function Behind.new(owner: number, origin: Vector3, parent: Instance, late: number?, body: Model?): Behind
	local self: Behind = setmetatable({
		owner = owner,
		model = nil :: Model?,
		root = nil :: BasePart?,
		lift = 3,
		joints = {},
		list = {},
		at = 1,
		here = false,
		pos = Vector3.zero,
		yaw = 0,
		speed = 0,
		stride = 0,
		phase = 0,
		reach = 0,
		snap = 0,
		awake = false,
		spin = math.random() * 6,
		edge = 0,
		look = nil :: Vector3?,
		neck = 0,
		nod = 0,
		delay = late or Config.Delay,
		dances = {} :: { number },
		origin = origin,
	}, Behind) :: any
	local model = body or Behind.copy(owner, true)
	if model then
		put(self, model, parent)
	end
	return self
end

local function pose(self: Behind, name: string, r: CFrame)
	local j = self.joints[name]
	if j then
		j.motor.C0 = j.rest * r
	end
end

-- Moves it to where its owner was `delay` seconds ago. Returns true on the frame its foot comes down.
-- me: where you are in the house; only its head may care.
function Behind.step(self: Behind, now: number, dt: number, me: Vector3?): boolean
	local t = now - self.delay
	local list = self.list
	local n = #list
	if n == 0 or t < list[1][1] then
		self.here = false
		return false
	end
	while self.at < n and list[self.at + 1][1] <= t do
		self.at += 1
	end
	-- rows of 4 are { t, x, z, yaw }, the older ones of 6 are { t, x, y, z, yaw, pitch }
	local a, b = list[self.at], list[math.min(self.at + 1, n)]
	local iz, iyaw = if #a > 4 then 4 else 3, if #a > 4 then 5 else 4
	local k = if b[1] > a[1] then math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1) else 0
	if math.abs(b[2] - a[2]) + math.abs(b[iz] - a[iz]) > 40 and b[1] - a[1] < 1 then
		k = 0 -- you stood somewhere else a moment later, and so does it (nights 2 and 3)
	end
	local x, z = a[2] + (b[2] - a[2]) * k, a[iz] + (b[iz] - a[iz]) * k
	local turn = (b[iyaw] - a[iyaw] + math.pi) % (math.pi * 2) - math.pi
	local before = self.pos
	local first = not self.here
	self.here = true
	self.pos = Vector3.new(x, 0, z)
	self.yaw = a[iyaw] + turn * k
	local moved = if first then 0 else (self.pos - before).Magnitude
	if moved > 30 then
		moved = 0
	end
	-- how fast you were going then, over a third of a second
	local p, q = list[math.max(1, self.at - 3)], list[math.min(n, self.at + 3)]
	local over = q[1] - p[1]
	self.speed = if over > 0.05 then math.sqrt((q[2] - p[2]) ^ 2 + (q[iz] - p[iz]) ^ 2) / over else 0
	if self.speed > 40 then
		self.speed = 0
	end
	self.stride += moved
	local foot = false
	-- the same stride as yours, so that the steps you hear are the steps you made
	if self.stride > 3.4 then
		self.stride -= 3.4
		foot = true
	end
	self.phase += moved / 3.4 * math.pi
	self.reach = math.max(0, self.reach - dt * 1.5)
	self.snap = math.max(0, self.snap - dt)
	self.spin += dt
	local model, root = self.model, self.root
	if root and model then
		-- a doll walks from the hip: straight legs, hardly any arms, and a small tilt from side to side
		local go = math.clamp(self.speed / 7, 0, 1)
		local s = math.sin(self.phase)
		-- which way it moves, seen from its own body: beside a hole it goes sideways, with its back to the wall
		local vx, vz = q[2] - p[2], q[iz] - p[iz]
		local v = math.sqrt(vx * vx + vz * vz)
		local side = if v > 0.05
			then math.abs(math.cos(self.yaw) * vx - math.sin(self.yaw) * vz) / v * self.edge
			else self.edge
		root.CFrame = CFrame.new(
			self.origin + self.pos + Vector3.new(0, self.lift + math.abs(math.cos(self.phase)) * 0.09 * go, 0)
		) * CFrame.Angles(0, self.yaw, 0) * CFrame.Angles(0.07 * side, 0, s * 0.04 * go)
		local swing = 0.56 * go * (1 - side)
		local apart = (0.5 + 0.5 * s) * 0.42 * go * side
		pose(self, "LeftHip", CFrame.Angles(s * swing, 0, -apart))
		pose(self, "RightHip", CFrame.Angles(-s * swing, 0, apart))
		pose(self, "LeftKnee", CFrame.Angles(-math.max(0, -s) * 0.26 * go, 0, 0))
		pose(self, "RightKnee", CFrame.Angles(-math.max(0, s) * 0.26 * go, 0, 0))
		local up = math.sin(math.min(1, self.reach) * math.pi)
		local wide = 1.05 * side
		pose(self, "LeftShoulder", CFrame.Angles(-s * 0.16 * go * (1 - side) - 0.12 * side, 0, -0.05 - wide))
		pose(self, "RightShoulder", CFrame.Angles(s * 0.16 * go * (1 - side) - 0.12 * side + up * 1.7, 0, 0.05 + wide))
		pose(self, "RightElbow", CFrame.Angles(up * 0.35, 0, 0))
		pose(self, "LeftElbow", CFrame.Angles(0.12, 0, 0))
		-- the head sits a little further round than it should, until you brush past: then it looks at you
		-- Two dolls that pass each other at a hole do not take their faces off each other, also when they are past. One
		-- that is alone there looks down into it
		local to, down = 0, 0.55 * self.edge
		local other = self.look
		if other then
			local o = CFrame.Angles(0, self.yaw, 0):VectorToObjectSpace(other - self.pos)
			to, down = math.atan2(-o.X, -o.Z), 0
			if math.abs(to) > 2.5 and self.neck * to < 0 then
				to = -to -- behind it: never the long way round
			end
			to = math.clamp(to, -2.7, 2.7)
		end
		self.neck += math.clamp(to - self.neck, -7 * dt, 7 * dt)
		self.nod += math.clamp(down - self.nod, -3 * dt, 3 * dt)
		local much = math.min(1, math.abs(self.neck) + self.nod)
		local head = CFrame.Angles(0, self.neck, 0) * CFrame.Angles(-0.06 - self.nod, 0, 0.1 + 0.1 * much)
		if self.snap > 0 and me then
			local rel = CFrame.Angles(0, self.yaw, 0):VectorToObjectSpace(me - self.pos)
			local want = math.atan2(-rel.X, -rel.Z)
			head = CFrame.Angles(0, math.clamp(want, -2.3, 2.3) * math.min(1, self.snap / 0.06), 0)
		end
		local move = Dance.at(self.dances, t)
		if move > 0 then
			root.CFrame *= Dance.body(t, move)
			for name, r in Dance.limbs(t, move) do
				pose(self, name, r)
			end
		end
		pose(self, "Neck", head)
		if self.awake ~= (self.snap > 0) then
			self.awake = self.snap > 0
			Doll.eyes(model, self.awake)
		end
		Doll.turn(model, self.spin)
	end
	return foot
end

function Behind.destroy(self: Behind)
	if self.model then
		self.model:Destroy()
	end
end

-- ---------------------------------------------------------------- a whole line
local Line = {}
Line.__index = Line
export type One = {
	k: number,
	here: boolean,
	inside: boolean,
	pos: Vector3,
	yaw: number,
	speed: number,
	walker: Behind,
	gone: boolean,
	dancing: boolean?,
}
export type Line = typeof(setmetatable(
	{} :: {
		owner: number,
		parent: Instance,
		origin: Vector3,
		began: number?,
		walk: { Row }, -- what the owner walked
		path: { Row }, -- the same round the holes, shared by all dolls of the line
		bent: number,
		plan: any,
		holes: { Hole.Hole },
		dolls: { [number]: One },
		spare: { Model },
		mould: Model?,
		busy: boolean,
		count: number,
		gifts: { string },
		coat: string,
		gone: { [number]: boolean },
		dances: { number }, -- when the owner danced, since began
		onStep: (number, Vector3) -> (),
		onEnter: (number) -> (),
	},
	Line
))

function Behind.line(owner: number, parent: Instance, origin: Vector3): Line
	local self: Line = setmetatable({
		owner = owner,
		parent = parent,
		origin = origin,
		began = nil :: number?,
		walk = {},
		path = {},
		bent = 0,
		plan = nil,
		holes = {},
		dolls = {},
		spare = {},
		mould = nil :: Model?,
		busy = false,
		count = 8,
		gifts = {},
		coat = "pine",
		gone = {},
		dances = {},
		onStep = function() end,
		onEnter = function() end,
	}, Line) :: any
	return self
end

-- One body is dressed, the others are copies of it. Bodies are made one per frame while nobody looks.
local function stock(self: Line)
	if self.busy then
		return
	end
	self.busy = true
	task.spawn(function()
		local mould = self.mould
		if not mould then
			mould = Behind.copy(self.owner, true)
			if mould then
				Wear.put(mould, self.gifts, false)
				Doll.paint(mould, self.coat)
				self.mould = mould
			end
		end
		local tries = 0
		while mould and #self.spare + 1 <= self.count and tries < 12 and self.busy do
			local alive = 0
			for _, d in self.dolls do
				if d.walker.model then
					alive += 1
				end
			end
			if #self.spare + alive >= self.count then
				break
			end
			tries += 1
			table.insert(self.spare, mould:Clone())
			task.wait()
		end
		self.busy = false
	end)
end

function Line.dress(self: Line, coat: string, gifts: { string })
	self.coat, self.gifts = coat, gifts
	local function each(m: Model?)
		if m then
			Wear.put(m, gifts, false)
			Doll.paint(m, coat)
		end
	end
	each(self.mould)
	for _, m in self.spare do
		each(m)
	end
	for _, d in self.dolls do
		each(d.walker.model)
	end
	stock(self)
end

function Line.go(self: Line, began: number)
	self:clear()
	self.began = began
	stock(self)
end

function Line.feed(self: Line, list: { Row })
	local began = self.began or 0
	for _, r in list do
		-- server times are huge, seconds since the doorstep are not
		local t = if r[1] > 1e6 then r[1] - began else r[1]
		local last = self.walk[#self.walk]
		if not last or t > last[1] then
			table.insert(self.walk, { t, r[2], r[3], r[4] or 0 })
		end
	end
	if #self.walk - self.bent > Hole.Late + Hole.Every or #self.path < 2 then
		self.bent = Hole.bend(self.plan, self.holes, self.walk, self.path, self.bent)
	end
end

function Line.round(self: Line, plan: any, holes: { Hole.Hole })
	self.plan, self.holes = plan, holes
	self.bent = Hole.bend(plan, holes, self.walk, self.path, 0)
end

function Line.step(self: Line, now: number, dt: number, me: Vector3?)
	local began = self.began
	if not began then
		return
	end
	local t = now - began
	local newest = math.floor((t + Behind.Early) / Behind.Gap)
	for k = math.max(1, newest - 40), newest do
		if not self.dolls[k] and not self.gone[k] and #self.path > 1 then
			local body = table.remove(self.spare)
			if not body and self.mould then
				body = (self.mould :: Model):Clone()
			end
			local w = Behind.new(self.owner, self.origin, self.parent, Behind.Gap * k, body or Instance.new("Model"))
			w.list = self.path
			w.dances = self.dances
			self.dolls[k] = {
				k = k,
				here = false,
				inside = false,
				pos = Vector3.zero,
				yaw = 0,
				speed = 0,
				walker = w,
				gone = false,
			}
			stock(self)
		end
	end
	local near: { One } = {}
	for k, d in self.dolls do
		local w = d.walker
		if not w.root and self.mould and #self.spare > 0 then
			-- the avatar came late: give it its body now
			local body = table.remove(self.spare)
			if body then
				put(w, body, self.parent)
			end
		end
		if w:step(t, dt, me) then
			self.onStep(k, w.pos)
		end
		d.here, d.pos, d.yaw, d.speed = w.here, w.pos, w.yaw, w.speed
		if not d.inside and t >= Behind.Gap * k then
			d.inside = true
			self.onEnter(k)
		end
		if d.here then
			table.insert(near, d)
		end
	end
	if #self.holes > 0 then
		for _, d in near do
			local w = d.walker
			local x, z = d.pos.X, d.pos.Z
			local h = Hole.at(self.holes, x, z, 8)
			w.edge = if h then math.clamp((8 - math.sqrt((h.x - x) ^ 2 + (h.z - z) ^ 2)) / 3, 0, 1) else 0
			w.look = nil
			local far = LOOK
			for _, o in near do
				local dist = (o.pos - d.pos).Magnitude
				if o ~= d and dist < far and Hole.at(self.holes, (x + o.pos.X) / 2, (z + o.pos.Z) / 2, 8) then
					far, w.look = dist, o.pos
				end
			end
		end
	end
	-- the four nearest carry a light
	if me then
		local at: Vector3 = me
		table.sort(near, function(a: One, b: One)
			return (a.pos - at).Magnitude < (b.pos - at).Magnitude
		end)
	end
	for i, d in near do
		local chest = d.walker.model and d.walker.model:FindFirstChild("UpperTorso")
		local glow = chest and chest:FindFirstChild("Glow")
		if glow and glow:IsA("PointLight") and glow.Enabled ~= (i <= 4) then
			glow.Enabled = i <= 4
		end
	end
end

function Line.leave(self: Line, k: number)
	self.gone[k] = true
	local d = self.dolls[k]
	if d then
		d.gone, d.here, d.inside = true, false, false
		self.dolls[k] = nil
		local m = d.walker.model
		if m and d.walker.root then
			-- its body waits for the next one
			d.walker.root.CFrame = CFrame.new(self.origin - Vector3.new(0, 200, 0))
			for _, j in d.walker.joints do
				j.motor.C0 = j.rest
			end
			Doll.eyes(m, false)
			m.Parent = nil
			table.insert(self.spare, m)
		end
	end
end

function Line.burst(self: Line, k: number, hold: number?, back: boolean?)
	self.gone[k] = true
	local d = self.dolls[k]
	if not d then
		return
	end
	self.dolls[k] = nil
	d.gone, d.here, d.inside = true, false, false
	local w = d.walker
	local model = w.model
	local function go()
		if model and model.Parent then
			local ahead = CFrame.Angles(0, w.yaw, 0).LookVector * math.max(w.speed, 5)
			Doll.burst(model, self.parent, ahead * (if back then -0.5 else 0.8), self.origin.Y + 0.1, hold ~= nil)
		end
		w:destroy()
		stock(self)
	end
	if hold and model then
		Doll.glow(model, 1) -- one red frame, then the wood flies
		task.delay(hold, go)
	else
		go()
	end
end

function Line.lever(self: Line, k: number)
	local d = self.dolls[k]
	if d then
		d.walker.reach = 1
	end
end

function Line.snap(self: Line, k: number)
	local d = self.dolls[k]
	if d then
		d.walker.snap = 0.3
	end
end

function Line.stare(self: Line, k: number)
	local d = self.dolls[k]
	local w = d and d.walker
	if w and w.model then
		w.awake = true
		Doll.eyes(w.model, true)
		pose(w, "Neck", CFrame.Angles(-0.04, 0, 0.14))
	end
end

function Line.clear(self: Line)
	for k in self.dolls do
		self:leave(k)
	end
	table.clear(self.dolls)
	table.clear(self.gone)
	table.clear(self.walk)
	table.clear(self.dances)
	table.clear(self.path)
	self.bent = 0
	self.began = nil
end

function Line.destroy(self: Line)
	self.busy = false
	for _, d in self.dolls do
		d.walker:destroy()
	end
	for _, m in self.spare do
		m:Destroy()
	end
	if self.mould then
		self.mould:Destroy()
	end
	table.clear(self.dolls)
	table.clear(self.spare)
	self.began = nil
end

return Behind
