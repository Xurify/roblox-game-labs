--!strict
-- The lost people: small, knitted, glad to see you. The one of night 5 is you.
--   Person.load()                              carve (yields)
--   local p = Person.new(parent, at, who)      at: CFrame on the floor, they look towards -z
--       who = { name = "Leah", colour = "#7FD6C2" }  or  { name = "", owner = userId } for the player's own avatar
--     p:sit() / p:stand()                      sitting is how they wait and how they sit at the fire
--     p:step(now, me)                          me = where you are in the world: closer than 26 studs they wave
--     p:place(at) / p:hide(on) / p:destroy()
--   local r = Person.ride(who)                 on your back: arms round your neck, mittens at the bottom of the screen.
--                                              Follows the camera by itself until r:destroy()
--     r:near(studs)                            distance to the closest doll: 14 to 3 studs squeezes and shivers
--     r:reduced(on)                            reduced motion: squeeze only, no shiver
--     r:letGo()                                the arms open and slide off you in a quarter of a second, then it is gone
--   Person.look(name)                          { wool, hair, skin }: the colours, for the face on the tape
local RunService = game:GetService("RunService")
local Mesh = require(script.Parent.Kit.Mesh)
local Wear = require(script.Parent.Wear)
local Behind = require(script.Parent.Behind)

local Person = {}
Person.__index = Person
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, rgb = math.pi, Color3.fromRGB
local WHITE, CUFF, INK = Color3.new(1, 1, 1), rgb(246, 238, 218), rgb(52, 40, 52)

export type Who = { name: string, colour: string?, owner: number? }
export type Look = { wool: Color3, hair: Color3, skin: Color3 }
local LOOKS: { [string]: { hair: Color3, skin: Color3 } } = {
	Leah = { hair = rgb(168, 78, 44), skin = rgb(246, 208, 176) },
	Noah = { hair = rgb(62, 44, 42), skin = rgb(178, 122, 84) },
	Maya = { hair = rgb(44, 42, 60), skin = rgb(240, 196, 160) },
	Liam = { hair = rgb(222, 176, 96), skin = rgb(250, 218, 190) },
}
local ORDER = { "Leah", "Noah", "Maya", "Liam" }
function Person.look(name: string, colour: string?): Look
	local l = LOOKS[name] or LOOKS[ORDER[#name % 4 + 1]]
	local wool = Wear.wool[name] or Wear.wool.Leah
	if colour then
		local ok, c = pcall(Color3.fromHex, colour)
		wool = if ok then c else wool
	end
	return { wool = wool, hair = l.hair, skin = l.skin }
end

local made: { [string]: MeshPart } = {}
-- First person, measured from the camera. The sleeves come up from below and the mittens hold each other.
local function sleeve(side: number): MeshPart?
	local b = Mesh.new()
	b:tube(
		Mesh.curve({
			v3(side * 0.8, -1.12, -0.62),
			v3(side * 0.56, -0.84, -0.84),
			v3(side * 0.36, -0.705, -0.95),
			v3(side * 0.225, -0.655, -0.99),
		}, 6),
		function(t)
			return 0.125 - 0.035 * t
		end,
		14,
		WHITE
	)
	return Wear.knit(b, "Sleeve", 0.24)
end
local function mitten(side: number, trim: boolean): MeshPart?
	local b = Mesh.new()
	local at = CFrame.lookAt(v3(side * 0.225, -0.655, -0.99), v3(side * -0.2, -0.63 - side * 0.02, -1.03 - side * 0.03))
	if trim then
		b:lathe(
			{ v2(0.085, -0.045), v2(0.115, -0.03), v2(0.12, 0.03), v2(0.09, 0.045) },
			16,
			at * ang(-pi / 2, 0, 0),
			WHITE
		)
	else
		b:blob(v3(0.16, 0.165, 0.27), 2, at * cf(0, 0, -0.15), WHITE)
		b:blob(v3(0.075, 0.13, 0.09), 2, at * cf(0, 0.075, -0.13) * ang(-0.8, 0, 0), WHITE)
	end
	return Wear.knit(b, "Mitten", 0.2)
end

function Person.load()
	made = Mesh.all({
		-- a jumper like a bell, with a cream rib at the hem and the neck. Measured from the hip
		body = function()
			local b = Mesh.new()
			b:lathe({ v2(0.6, 0.16), v2(0.62, 0.4), v2(0.55, 0.75), v2(0.42, 1.05), v2(0.3, 1.16) }, 20, nil, WHITE)
			return Wear.knit(b, "Jumper")
		end,
		bodyTrim = function()
			local b = Mesh.new()
			b:lathe({ v2(0.56, 0), v2(0.63, 0.05), v2(0.63, 0.17), v2(0.58, 0.2) }, 20, nil, WHITE)
			b:lathe({ v2(0.3, 1.12), v2(0.36, 1.18), v2(0.34, 1.32), v2(0.22, 1.36) }, 16, nil, WHITE)
			return Wear.knit(b, "Rib", 0.5)
		end,
		-- a round head with sewn-on button eyes. Measured from its middle, 1.3 wide
		head = function()
			local b = Mesh.new()
			b:blob(v3(1.34, 1.22, 1.24), 3, nil, WHITE)
			return Wear.knit(b, "Head", 0.6)
		end,
		face = function()
			local b = Mesh.new()
			local function on(x: number, y: number, out: number): Vector3
				local z = math.sqrt(math.max(0.02, 1 - (x / 0.67) ^ 2 - (y / 0.61) ^ 2)) * 0.62
				return v3(x, y, -z) * out
			end
			for side = -1, 1, 2 do
				local p = on(side * 0.23, 0.0, 1.02)
				b:lathe(
					{ v2(0.0005, 0.05), v2(0.09, 0.05), v2(0.115, 0.03), v2(0.115, 0) },
					14,
					CFrame.lookAt(p, p * 2) * ang(-pi / 2, 0, 0),
					INK
				)
				b:blob(Vector3.one * 0.045, 1, cf(p * 1.1 + v3(0.03, 0.035, 0)), WHITE)
				b:blob(
					v3(0.2, 0.15, 0.05),
					2,
					CFrame.lookAt(on(side * 0.38, -0.17, 0.985), on(side * 0.38, -0.17, 2)),
					rgb(244, 140, 130)
				)
			end
			local smile = {}
			for i = 0, 8 do
				local x = -0.15 + i / 8 * 0.3
				table.insert(smile, on(x, -0.2 - 0.075 * (1 - (x / 0.15) ^ 2), 1.012))
			end
			b:tube(smile, 0.02, 5, rgb(150, 62, 60))
			b:blob(v3(0.12, 0.1, 0.1), 1, cf(on(0, -0.07, 1.02)), rgb(236, 160, 130))
			return b:build({ smooth = 50, material = Enum.Material.SmoothPlastic, name = "Face" })
		end,
		-- yarn hair: a fringe and two bunches
		hair = function()
			local b = Mesh.new()
			for i = -4, 4 do
				local x = i * 0.13
				local z = -math.sqrt(math.max(0, 0.66 ^ 2 - x * x)) * 0.97
				b:tube(
					Mesh.curve({
						v3(x * 0.8, 0.44, z * 0.76),
						v3(x, 0.32, z * 0.97),
						v3(x * 1.05, 0.19 - math.abs(i) * 0.02, z * 1.02),
					}, 3),
					0.075,
					6,
					WHITE
				)
			end
			for side = -1, 1, 2 do
				for k = 0, 3 do
					b:blob(
						Vector3.one * (0.34 - k * 0.03),
						1,
						cf(side * (0.68 + k * 0.05), 0.02 - k * 0.24, 0.02),
						WHITE
					)
				end
			end
			b:blob(v3(1.38, 1.1, 0.9), 2, cf(0, 0.1, 0.26), WHITE)
			return Wear.knit(b, "Hair", 0.7)
		end,
		cap = function()
			local b = Mesh.new()
			Wear.cap(b, false)
			return Wear.knit(b, "Cap")
		end,
		capTrim = function()
			local b = Mesh.new()
			Wear.cap(b, true)
			return Wear.knit(b, "Bobble")
		end,
		-- hangs from the shoulder, mitten at the end
		arm = function()
			local b = Mesh.new()
			b:tube(Mesh.curve({ v3(0, 0.02, 0), v3(0, -0.3, 0), v3(0, -0.66, 0) }, 4), 0.155, 10, WHITE)
			b:blob(v3(0.36, 0.44, 0.26), 2, cf(0, -0.94, 0), WHITE)
			b:blob(v3(0.14, 0.24, 0.14), 1, cf(0, -0.86, -0.18) * ang(0.5, 0, 0), WHITE)
			return Wear.knit(b, "Arm")
		end,
		armTrim = function()
			local b = Mesh.new()
			b:lathe({ v2(0.13, -0.8), v2(0.2, -0.76), v2(0.2, -0.62), v2(0.14, -0.6) }, 12, nil, WHITE)
			return Wear.knit(b, "Cuff", 0.5)
		end,
		-- hangs from the hip, a little boot at the end
		leg = function()
			local b = Mesh.new()
			b:tube({ v3(0, 0.05, 0), v3(0, -0.35, 0), v3(0, -0.72, 0) }, 0.17, 10, rgb(70, 78, 128))
			b:lathe({ v2(0.2, -0.78), v2(0.22, -0.74), v2(0.22, -0.64), v2(0.17, -0.6) }, 12, nil, CUFF)
			b:blob(v3(0.42, 0.36, 0.66), 2, cf(0, -0.84, -0.1), rgb(120, 78, 52))
			return Wear.knit(b, "Leg")
		end,
		rideArmR = function()
			return sleeve(1)
		end,
		rideArmL = function()
			return sleeve(-1)
		end,
		rideHandR = function()
			return mitten(1, false)
		end,
		rideHandL = function()
			return mitten(-1, false)
		end,
		rideCuffR = function()
			return mitten(1, true)
		end,
		rideCuffL = function()
			return mitten(-1, true)
		end,
	})
end

export type Person = typeof(setmetatable(
	{} :: {
		folder: Model,
		at: CFrame,
		sitting: boolean,
		bits: { [string]: BasePart },
		own: Model?,
		wave: number,
		last: number,
		shy: number,
	},
	Person
))

local S = 1.12 -- how much of a person: about 3.6 studs with the hat

local function show(self: Person, bob: number, wave: number, now: number)
	local own = self.own
	local lean = math.sin(now * 1.3) * 0.03
	if own then
		local root = own.PrimaryPart
		if root then
			local hum = own:FindFirstChildOfClass("Humanoid")
			local lift = (if hum then hum.HipHeight else 1.2) + root.Size.Y / 2
			local leg = own:FindFirstChild("LeftUpperLeg")
			local drop = if self.sitting
					and leg
					and leg:IsA("BasePart")
				then lift - leg.Size.Z * 0.9 - root.Size.Y / 2
				else 0
			root.CFrame = self.at * cf(0, lift - drop + bob, 0) * ang(0, 0, lean)
			local fold = if self.sitting then pi / 2 - 0.12 else 0
			Behind.pose(own, {
				LeftHip = ang(fold, 0, -0.12),
				RightHip = ang(fold, 0, 0.12),
				LeftKnee = ang(if self.sitting then -0.35 else 0, 0, 0),
				RightKnee = ang(if self.sitting then -0.35 else 0, 0, 0),
				RightShoulder = ang(0, 0, wave * (2.5 + math.sin(now * 9) * 0.3)),
				LeftShoulder = ang(0.2, 0, -0.1),
				Neck = ang(0, 0, lean * 2),
			})
		end
		return
	end
	local hip = self.at * cf(0, (if self.sitting then 0.22 else 1.0) * S + bob, 0) * ang(0, 0, lean)
	local function put(name: string, c: CFrame)
		local p = self.bits[name]
		if p then
			p.CFrame = c * cf((p:GetAttribute("Offset") :: Vector3) * S)
		end
	end
	put("body", hip)
	put("bodyTrim", hip)
	local head = hip * cf(0, 1.82 * S, 0) * ang(-0.04, 0, wave * 0.12 + lean * 2)
	put("head", head)
	put("face", head)
	put("hair", head)
	local hat = head * cf(0, 0.24 * S, 0.06 * S) * ang(0.14, 0, 0)
	put("cap", hat)
	put("capTrim", hat)
	for _, side in { "L", "R" } do
		local out = if side == "R" then 1 else -1
		local up = if side == "R" then wave * (2.55 + math.sin(now * 9) * 0.32) else 0
		local arm = hip
			* cf(out * 0.4 * S, 0.98 * S, 0)
			* ang(if self.sitting then 0.5 * (1 - up / 2.5) else 0, 0, out * (0.3 + up))
		put("arm" .. side, arm)
		put("trim" .. side, arm)
		put(
			"leg" .. side,
			hip
				* cf(out * 0.24 * S, 0.05 * S, -0.1 * S)
				* ang(if self.sitting then pi / 2 - 0.1 else 0, out * (if self.sitting then -0.22 else 0), 0)
		)
	end
end

function Person.new(parent: Instance, at: CFrame, who: Who): Person
	local model = Instance.new("Model")
	model.Name = "Person"
	local self: Person = setmetatable({
		folder = model,
		at = at,
		sitting = true,
		bits = {},
		own = nil :: Model?,
		wave = 0,
		last = 0,
		shy = math.random() * 6,
	}, Person) :: any
	model.Parent = parent
	if who.owner and who.name == "" then
		task.spawn(function()
			local copy = Behind.copy(who.owner :: number, false)
			if copy and model.Parent then
				copy:ScaleTo(copy:GetScale() * 0.72)
				copy.PrimaryPart = copy:FindFirstChild("HumanoidRootPart") :: BasePart?
				copy.Parent = model
				self.own = copy
				show(self, 0, 0, 0)
			end
		end)
		return self
	end
	local look = Person.look(who.name, who.colour)
	local function add(name: string, from: string, color: Color3)
		local t = made[from]
		if t then
			local p = t:Clone()
			p.Size *= S
			Wear.dye(p, color)
			p.Parent = model
			self.bits[name] = p
		end
	end
	add("body", "body", look.wool)
	add("head", "head", look.skin)
	add("face", "face", WHITE)
	add("hair", "hair", look.hair)
	add("cap", "cap", look.wool)
	add("capTrim", "capTrim", CUFF)
	add("bodyTrim", "bodyTrim", CUFF)
	for _, side in { "L", "R" } do
		add("arm" .. side, "arm", look.wool)
		add("trim" .. side, "armTrim", CUFF)
		add("leg" .. side, "leg", WHITE)
	end
	show(self, 0, 0, 0)
	return self
end

function Person.sit(self: Person)
	self.sitting = true
	show(self, 0, self.wave, self.last)
end
function Person.stand(self: Person)
	self.sitting = false
	show(self, 0, self.wave, self.last)
end
function Person.place(self: Person, at: CFrame)
	self.at = at
	show(self, 0, self.wave, self.last)
end

function Person.step(self: Person, now: number, me: Vector3?)
	local dt = math.clamp(now - self.last, 0, 0.1)
	self.last = now
	local want = 0
	if me then
		local d = (me - self.at.Position) * v3(1, 0, 1)
		if d.Magnitude < 26 then
			want = 1
			if d.Magnitude > 0.6 then
				-- turns to you, unhurried
				local rel = self.at:VectorToObjectSpace(d)
				local turn = math.atan2(-rel.X, -rel.Z)
				self.at *= ang(0, turn * math.min(1, dt * 3), 0)
			end
		end
	end
	self.wave += (want - self.wave) * math.min(1, dt * 6)
	local bob = math.abs(math.sin((now + self.shy) * (2 + 3 * want))) * 0.05 * (0.4 + want)
	show(self, bob, self.wave, now + self.shy)
end

function Person.hide(self: Person, on: boolean)
	for _, d in self.folder:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			d.LocalTransparencyModifier = if on then 1 else 0
			d.CastShadow = not on
		end
	end
end

function Person.destroy(self: Person)
	self.folder:Destroy()
end

-- ---------------------------------------------------------------- on your back
local Ride = {}
Ride.__index = Ride
export type Ride = typeof(setmetatable(
	{} :: {
		folder: Folder,
		bits: { { part: BasePart, side: number } },
		d: number,
		tight: number,
		in_: number,
		calm: boolean,
		id: string,
		glow: Attachment?,
		off: number?, -- when they let go
	},
	Ride
))
local rides = 0
local NEAR = 0.62 -- so close that no wall gets between you and the mittens

function Person.ride(who: Who): Ride
	rides += 1
	local folder = Instance.new("Folder")
	folder.Name = "OnYourBack"
	folder.Parent = workspace
	local self: Ride = setmetatable({
		folder = folder,
		bits = {},
		d = 99,
		tight = 0,
		in_ = 0,
		calm = false,
		id = "Ride" .. rides,
		off = nil :: number?,
	}, Ride) :: any
	local look = Person.look(if who.name == "" then "Liam" else who.name, who.colour)
	local cloth, hand = look.wool, look.wool
	if who.name == "" and who.owner then
		-- yourself: your own sleeves and your own skin
		local p = game:GetService("Players"):GetPlayerByUserId(who.owner)
		local c = p and p.Character
		local b = c and c:FindFirstChildOfClass("BodyColors")
		cloth = if b then b.TorsoColor3 else rgb(70, 90, 150)
		hand = if b then b.RightArmColor3 else look.skin
	end
	for side = -1, 1, 2 do
		for _, name in { "rideArm", "rideHand", "rideCuff" } do
			local t = made[name .. (if side == 1 then "R" else "L")]
			if t then
				local p = t:Clone()
				-- the night is blue: a warmer dye keeps the wool the colour it has under a lamp
				local c = if name == "rideArm" then cloth elseif name == "rideHand" then hand else CUFF
				Wear.dye(p, Color3.new(math.min(1, c.R * 1.12), c.G, c.B * 0.84))
				p.Size *= NEAR
				p.CastShadow = false
				p.Parent = folder
				table.insert(self.bits, { part = p, side = side })
			end
		end
	end
	-- a light of their own, so small that it only reaches the wool: dark rooms do not swallow them
	local own = Instance.new("PointLight")
	own.Range = 1.6
	own.Brightness = 0.55
	own.Color = rgb(255, 236, 208)
	own.Shadows = false
	local spot = Instance.new("Attachment")
	own.Parent = spot
	spot.Parent = workspace.Terrain
	self.glow = spot
	RunService:BindToRenderStep(self.id, Enum.RenderPriority.Camera.Value + 5, function(dt)
		local cam = workspace.CurrentCamera
		local want = math.clamp((14 - self.d) / 11, 0, 1)
		self.tight += (want - self.tight) * math.min(1, dt * 7)
		self.in_ = math.min(1, self.in_ + dt / 0.35)
		local t = os.clock()
		spot.WorldPosition = cam.CFrame * v3(0, -0.28, -0.42)
		local shake = if self.calm then 0 else self.tight * 0.011 * math.sin(t * 2 * pi * 9)
		local rise = -0.5 * (1 - self.in_) ^ 3 + self.tight * 0.035 + math.sin(t * 1.7) * 0.004
		-- narrow screens show less at the sides, the field of view decides how far down the edge is
		local low = math.tan(math.rad(cam.FieldOfView / 2)) / math.tan(math.rad(33))
		local apart, turn = 0, 0
		local off = self.off
		if off then
			-- first the mittens open, then the arms slide down and away
			local k = math.min(1, (t - off) / 0.26)
			apart, turn = 0.5 * k * k, 0.7 * k
			rise -= 0.75 * k * k
			spot.WorldPosition = v3(0, -500, 0)
		end
		for _, b in self.bits do
			local o = b.part:GetAttribute("Offset") :: Vector3
			b.part.CFrame = cam.CFrame
				* cf(
					v3(
						o.X * (1 - self.tight * 0.08) + shake * b.side * 0.3 + apart * b.side,
						o.Y * low + rise + shake,
						o.Z
					) * NEAR
				)
				* ang(0, 0, -turn * b.side)
		end
	end)
	return self
end
function Ride.near(self: Ride, studs: number)
	self.d = studs
end
function Ride.reduced(self: Ride, on: boolean)
	self.calm = on
end
function Ride.letGo(self: Ride)
	if not self.off then
		self.off = os.clock()
		task.delay(0.27, function()
			self:destroy()
		end)
	end
end
function Ride.destroy(self: Ride)
	RunService:UnbindFromRenderStep(self.id)
	if self.glow then
		self.glow:Destroy()
	end
	self.folder:Destroy()
end

return Person
