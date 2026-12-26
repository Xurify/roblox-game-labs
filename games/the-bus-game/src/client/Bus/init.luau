--!strict
--[[ Bus: the old bus that everybody lives in. It stands still at the origin (see BusPlan); the world moves (see Road).
Client only, it decides nothing.

  local bus = Bus.new(parent)       builds it. Yields 2 to 4 seconds, so do it behind the title
  bus:step(dt)                      once per frame, after the camera moved
  bus:setLamp(row, k)               both lamps of a row, 0 dark to 1 lit
  bus:setDoor(open)                 true, false or 0 to 1
  bus:setSteer(x)                   -1 left to 1 right: the steering wheel
  bus:setSpeed(v)                   studs per second: wheels, dials, a little rattling
  bus:lean(x)                       sideways pull -1 to 1 (Road.pull): straps and bell swing
  bus:ringCord()                    everything that hangs jumps
  bus:fogWindow(row, side, k)       breath on the glass beside a seat, 0 to 1. It grows over 2 seconds. side "L" or "R"
  bus:setMirror(models)             everybody who is in the bus: passengers, players, the wrong one
  bus:mirrorSeen(camera)            true while that camera can see the mirror
  bus:setMap(open, now)             line map: how many of the 20 places are lit, and where you are
  bus:setLantern(here)              the hand lamp hangs on its hook or not
  bus:setHeadlights(k)              0 to 1
  bus:setSky(color)                 what the mirror shows behind the windows
  bus:setPaint(color)               the lower half of the outside: a name of Paints.coats, a Color3 or "D9A441"; nil = sun
  bus:setPart(name, on)             shows or hides "curtains", "plant", "luggage" (roof), for things that are earned
  bus:window(n, k)                  window 1 to 10 of BusPlan: 0 shut, 1 swung open. It swings by itself
  bus:lamp(n, k)                    lamp 1 to 10, the same as inside:lamp. Its window glows with it
  bus:hatch(k)                      the round door at the back, 0 shut, 1 open
  bus:hatchTurn(k)                  somebody turns its wheel, 0 to 1
  bus:part(id, k)                   something from the shop: 0 not there, 0 to 1 while it is bolted on, 1 tight.
                                    Outside: spare horns lamps winch cocoa2 door. Everything else goes on to inside:part
  bus:mode(water, k)                k = how far the change to "dry" "boat" "roofs" "dive" is. Gives back how many floats
                                    swelled in this moment. bus.afloat is 0 on wheels, 1 on floats
  bus:best(trip)                    the small painted numbers under the windows (Best)
  bus:blimp(on)                     a trip that flies: the balloon lies rolled up on the back of the roof
  bus:fly(room, high)               in the mode "air": how much room the balloon has, and studs above the street (its wheels fold)
  bus:aloft(state, sacks, what?, n?)  its fire, a hole, the sand (Sim/Blimp), and what has just been done
  bus:blink(k?)                     it winks (1 = both eyes, "L" or "R" one)
  bus:destroy()
Places: bus.hang[1..20] = CFrames where regulars hang something (it hangs down from there; bus.hangers has them as
Attachments), bus.eye = the driver's eyes, bus.roof[1..4] = cushions on the roof, bus.seats["3L"], bus.model. ]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("BusPlan", 10) :: any) :: any

local Road = script.Parent.Road
local Carve = require(Road.Kit.Carve)
local Best = require(script.Best)
local Blimp = require(script.Blimp)
local Shell = require(script.Shell)
local Inside = require(script.Inside)
local Mirror = require(script.Mirror)
local Paints = require(script.Paints)
local Floats = require(script.Floats)
local Parts = require(script.Parts)
local Sub = require(script.Sub)

local Bus = {}
Bus.__index = Bus
Bus.PLAN = 2 -- drawn for BusPlan.PLAN 2: 18 wide

local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local ROWS: { number } = BusPlan.ROW_Z

export type Bus = typeof(setmetatable(
	{} :: {
		model: Model,
		shell: Shell.Shell,
		inside: Inside.Inside,
		mirror: Mirror.Mirror,
		seats: { [string]: MeshPart },
		hang: { CFrame },
		hangers: { Attachment },
		eye: CFrame,
		roof: { CFrame },
		door: number,
		doorWant: number,
		steer: number,
		steerWant: number,
		speed: number,
		roll: number, -- how far the wheels have turned
		pull: number,
		time: number,
		heads: { any },
		head: number,
		floats: Floats.Floats,
		parts: { [string]: Parts.Part },
		pendingParts: { [string]: number },
		afloat: number, -- 0 on wheels, 1 on floats
		pops: number, -- how many beads have swelled so far: Water listens to it
		folded: number, -- the wheels
		sub: any, -- what makes a submarine of it, on a trip that dives
		subbing: boolean,
		keel: boolean, -- came from under water: the wheels are folded although the floats are empty
		wet: number, -- 1 = the lake is above the roof
		balloon: Blimp.Blimp?,
		flies: boolean,
		swims: boolean, -- this trip needs the floats
		fire: { any }, -- what the rules said last: Sim/Blimp, and the sacks
		air: number, -- 0 to 1: how far the lever has filled the balloon
		room: number,
		high: number,
		within: boolean, -- the camera is in the bus
		wide: number, -- the wide door
		bolts: { [string]: number }, -- what is being bolted on right now: 0 to 1, then 1 to 2 while it settles
		sparks: ParticleEmitter,
		sigh: { ParticleEmitter },
		doorSpeed: number,
		hatchNow: number,
		hatchWant: number,
		hatchTurned: number,
		hatchTurns: number,
		lids: { number }, -- now, one for each eye. 0 open, 1 shut
		lidsWant: { number },
		blinkAt: number,
		doorLight: SpotLight,
		coat: Color3,
		painting: boolean,
		sides: { SurfaceLight },
		sideWant: { number },
		glow: { number }, -- ten: how bright each window looks from outside
	},
	Bus
))

local function move(part: BasePart, at: CFrame)
	part.CFrame = at * cf(part:GetAttribute("Offset") :: Vector3)
end

local function lidLook(self: any, i: number)
	local lid = self.shell.lids[i]
	if lid then
		move(lid.part, lid.home * ang(0.78 - 1.5 * self.lids[i], 0, 0))
	end
end

type Head = { spot: SpotLight, beams: { Beam }, power: number, halo: BillboardGui, shine: ImageLabel }
local function headlights(model: Model, eyes: { CFrame }): { Head }
	local out = {}
	local glow = Paints.beam()
	for _, eye in eyes do
		local flat = v3(eye.LookVector.X * 0.16, -0.05, -1)
		local at = CFrame.lookAt((eye * cf(0, 0, -0.4)).Position, (eye * cf(0, 0, -0.4)).Position + flat)
		local p = Carve.part(model, Vector3.one * 0.2, at, Color3.new(1, 1, 1))
		p.Transparency = 1
		p.Name = "Headlight"
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Front
		spot.Angle = 62
		spot.Range = 60
		spot.Brightness = 3.2
		spot.Color = Color3.fromRGB(255, 222, 166)
		spot.Parent = p
		local near, far = Instance.new("Attachment"), Instance.new("Attachment")
		near.Parent = p
		far.Position = v3(0, -1.9, -50) -- they end before the signs at a fork
		far.Parent = p
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = near, far
		beam.FaceCamera = true
		beam.Width0, beam.Width1 = 1.5, 19
		beam.Segments = 12
		beam.LightEmission = 0.8
		beam.LightInfluence = 0
		beam.Color = ColorSequence.new(Color3.fromRGB(255, 220, 160))
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(0.3, 0.62),
			NumberSequenceKeypoint.new(1, 1),
		})
		if glow then
			(beam :: any).TextureContent = glow
			beam.TextureMode = Enum.TextureMode.Stretch
			beam.TextureLength = 1
			beam.TextureSpeed = 0
		end
		beam.Parent = p
		-- the glow round the lamp, seen from the front
		local halo = Instance.new("BillboardGui")
		halo.Name = "Halo"
		halo.LightInfluence = 0
		halo.Size = UDim2.fromScale(4, 4)
		halo.MaxDistance = 400
		halo.Parent = p
		local shine = Instance.new("ImageLabel")
		shine.BackgroundTransparency = 1
		shine.Size = UDim2.fromScale(1, 1)
		shine.ImageColor3 = Color3.fromRGB(255, 214, 140)
		shine.Parent = halo
		local round = Paints.glow()
		if round then
			(shine :: any).ImageContent = round
		end
		table.insert(out, { spot = spot, beams = { beam }, power = 3.2, halo = halo, shine = shine })
	end
	return out
end

local function puff(model: Model, at: CFrame, name: string): ParticleEmitter
	local p = Carve.part(model, Vector3.one * 0.6, at, Color3.new(1, 1, 1))
	p.Transparency = 1
	p.CastShadow = false
	p.Name = name
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(246, 242, 236))
	e.LightInfluence = 0.8
	e.Rotation = NumberRange.new(0, 360)
	e.Rate = 0
	e.Parent = p
	return e
end

function Bus.new(parent: Instance): Bus
	local model = Instance.new("Model")
	model.Name = "Bus"
	model.Parent = parent
	local shell: Shell.Shell = nil :: any
	local inside: Inside.Inside = nil :: any
	local left = 2
	task.spawn(function()
		shell = Shell.build(model)
		left -= 1
	end)
	task.spawn(function()
		inside = Inside.new(model)
		left -= 1
	end)
	while left > 0 do
		task.wait()
	end
	local mirror = Mirror.new(model, inside)

	local doorLight = Instance.new("SpotLight")
	do
		local p = Carve.part(
			model,
			Vector3.one * 0.2,
			CFrame.lookAt(v3(6.4, 9.4, -16), v3(13.5, -1.5, -16)),
			Color3.new(1, 1, 1)
		)
		p.Transparency = 1
		p.Name = "DoorLight"
		doorLight.Angle, doorLight.Range, doorLight.Brightness = 80, 26, 0
		doorLight.Color = Color3.fromRGB(255, 196, 120)
		doorLight.Parent = p
	end
	-- brass dust when something is bolted on, and the sigh of the door
	local sparks = puff(model, CFrame.identity, "Sparks")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 214, 130))
	sparks.LightEmission, sparks.LightInfluence = 0.8, 0
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
	sparks.Speed = NumberRange.new(6, 14)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Acceleration = v3(0, -22, 0)
	sparks.Lifetime = NumberRange.new(0.5, 0.9)
	local sigh = {}
	for i, z in { -18.4, -13.6 } do
		local e = puff(model, cf(9.4, -0.6, z) * ang(0, 0, -0.9), "Sigh" .. i)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 2.6) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
		e.Speed = NumberRange.new(5, 9)
		e.Drag = 3
		e.SpreadAngle = Vector2.new(16, 16)
		e.Lifetime = NumberRange.new(0.5, 0.9)
		sigh[i] = e
	end
	-- warm light falls out of the windows onto the road
	local sides: { SurfaceLight } = {}
	for _, x in { -1, 1 } do
		local p = Carve.part(model, v3(0.1, 4, 30), cf(9.35 * x, 7, 4) * ang(0, 0, -0.5 * x), Color3.new(1, 1, 1))
		p.Transparency = 1
		p.CastShadow = false
		p.Name = "WindowLight"
		local l = Instance.new("SurfaceLight")
		l.Face = if x > 0 then Enum.NormalId.Right else Enum.NormalId.Left
		l.Angle, l.Range, l.Brightness = 110, 18, 0.9
		l.Color = Color3.fromRGB(255, 186, 104)
		l.Parent = p
		table.insert(sides, l)
	end

	-- twenty hooks: along both aisle rails, over the front window, at the back
	local hang: { CFrame } = {}
	for i = 1, 5 do
		for _, x in { -3.35, 3.35 } do
			table.insert(hang, cf(x, 9.95, ROWS[i] + 1.1))
		end
	end
	for i = 1, 4 do
		table.insert(hang, cf(if i % 2 == 0 then -0.9 else 0.9, 10.5, ROWS[i] + 2.4))
	end
	for _, p in
		{
			v3(-5.4, 8.4, 20.2),
			v3(5.4, 8.4, 20.2),
			v3(-2.3, 8.9, 23.2),
			v3(2.3, 8.9, 23.2),
			v3(4.6, 9.4, -20.8),
			v3(3.2, 9.9, -14.5),
		}
	do
		table.insert(hang, cf(p))
	end
	local hooks = Carve.part(model, Vector3.one * 0.2, CFrame.identity, Color3.new(1, 1, 1))
	hooks.Transparency = 1
	hooks.Name = "Hooks"
	local hangers = {}
	for i, at in hang do
		local a = Instance.new("Attachment")
		a.Name = "Hook" .. i
		a.CFrame = at
		a.Parent = hooks
		hangers[i] = a
	end
	local y = BusPlan.ROOF_Y + 0.65
	local self: Bus = setmetatable({
		model = model,
		shell = shell,
		inside = inside,
		mirror = mirror,
		seats = inside.seats,
		hang = hang,
		hangers = hangers,
		eye = BusPlan.DRIVER * cf(0, 3, 0),
		roof = {
			cf(-2, y, 3.5),
			cf(1.9, y, 4.4),
			cf(-1.7, y, 8),
			cf(2, y, 8.6),
		},
		door = 0,
		doorWant = 0,
		steer = 0,
		steerWant = 0,
		speed = 0,
		roll = 0,
		pull = 0,
		time = 0,
		heads = headlights(model, shell.eyes),
		head = 1,
		floats = nil :: any,
		balloon = nil :: Blimp.Blimp?,
		flies = false,
		swims = false,
		fire = {},
		air = 0,
		room = 1,
		high = 0,
		parts = {} :: any,
		pendingParts = {} :: { [string]: number },
		afloat = 0,
		pops = 0,
		within = false,
		folded = 0,
		keel = false,
		sub = nil :: any,
		subbing = false,
		wet = 0, -- how far it is under water (Water)
		wide = 0,
		bolts = {},
		sparks = sparks,
		sigh = sigh,
		doorSpeed = 0,
		hatchNow = 0,
		hatchWant = 0,
		hatchTurned = 0,
		hatchTurns = 0,
		lids = { 0, 0 },
		lidsWant = { 0, 0 },
		blinkAt = 5,
		doorLight = doorLight,
		coat = Paints.coats.sun,
		painting = false,
		sides = sides,
		sideWant = { 0, 0 },
		glow = table.create(10, 1),
	}, Bus)
	for i = 1, 2 do
		lidLook(self, i)
	end
	-- every lamp with shadows draws each thing near it once more per side; nobody sees the shadow of a strap
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and math.max(p.Size.X, p.Size.Y, p.Size.Z) < 1.5 then
			p.CastShadow = false
		end
	end
	self:setMap(1, 1)
	return self
end

-- Floats (boat mode) and shop upgrade Parts (all hidden on trip 1) build after the title is up
function Bus.stream(self: Bus)
	local shell = self.shell
	if not self.floats then
		task.spawn(function()
			local built = Floats.build(shell.outer, shell.model)
			self.floats = built
			if self.afloat > 0 then
				built:set(self.afloat, self.time)
			end
		end)
	end
	if next(self.parts) == nil then
		task.spawn(function()
			local built = Parts.build(shell)
			self.parts = built
			local pending = self.pendingParts
			if pending then
				for id, k in pending do
					if built[id] then
						built[id]:set(k)
					end
				end
				table.clear(pending)
			end
		end)
	end
	local washing: any = self.inside and (self.inside :: any).washing
	if washing and washing.stream then
		(washing.stream :: () -> ())()
	end
end

function Bus.setLamp(self: Bus, row: number, k: number)
	self:lamp(row * 2 - 1, k)
	self:lamp(row * 2, k)
end
function Bus.setDoor(self: Bus, open: boolean | number)
	self.doorWant = if typeof(open) == "number" then math.clamp(open, 0, 1) elseif open then 1 else 0
end
function Bus.setSteer(self: Bus, x: number)
	self.steerWant = math.clamp(x, -1, 1)
end
function Bus.setSpeed(self: Bus, v: number)
	self.speed = v
end
function Bus.lean(self: Bus, x: number)
	self.pull = math.clamp(x, -1.5, 1.5)
end
function Bus.ringCord(self: Bus)
	(self.inside :: any):hop(0.4)
end
function Bus.fogWindow(self: Bus, row: number, side: string, k: number)
	local pane = self.shell.panes[row .. side]
	if pane then
		pane.want = math.clamp(k, 0, 1)
	end
end
function Bus.setMirror(self: Bus, models: { Model })
	self.mirror:show(models)
end
function Bus.mirrorSeen(self: Bus, camera: Camera): boolean
	return self.mirror:seen(camera)
end
function Bus.setSky(self: Bus, color: Color3)
	self.mirror.night.ImageColor3 = color:Lerp(Color3.new(1, 1, 1), 0.6)
end
function Bus.setHeadlights(self: Bus, k: number)
	self.head = k
	for _, h in self.heads do
		h.spot.Brightness = h.power * k
		h.spot.Enabled = k > 0.01
		for _, b in h.beams do
			b.Enabled = k > 0.01
			b.LocalTransparencyModifier = if self.within then 1 else 1 - k
		end
	end
	for _, l in self.shell.lenses do
		l.Color = Color3.fromRGB(70, 72, 92):Lerp(Color3.fromRGB(202, 176, 132), k)
	end
end
-- the bus itself is broken (tyre, boil, lamps, door): how that looks from outside, until somebody has repaired it
function Bus.broken(self: Bus, id: string, on: boolean)
	(require :: any)(script.Parent.Trouble.Hurt).set(self, id, on)
end
function Bus.setLantern(self: Bus, here: boolean)
	self.inside.lantern.Parent = if here then self.inside.model else nil
end
function Bus.setMap(self: Bus, open: number, now: number)
	task.spawn(function()
		local image = Paints.map(open, now)
		local sheet = self.inside.map
		if not image or not sheet.Parent then
			return
		end
		local old = sheet:FindFirstChildOfClass("Decal")
		Carve.decal(sheet, Enum.NormalId.Front, image)
		if old then
			old:Destroy()
		end
	end)
end

function Bus.setPaint(self: Bus, color: (Color3 | string)?)
	local c: Color3 = Paints.coats.sun
	if typeof(color) == "string" then
		c = Paints.coats[color] or (if #color == 6 then Color3.fromHex(color) else c)
	elseif color then
		c = color :: Color3
	end
	if c == self.coat then
		return
	end
	self.coat = c
	-- half a second in the background; who paints twice meanwhile sees the last colour
	task.spawn(function()
		while self.painting do
			task.wait()
		end
		if self.coat == c then
			self.painting = true
			Shell.paint(self.shell, c)
			self.painting = false
		end
	end)
end
-- the small painted numbers: one for every ten trips of the furthest one on board
function Bus.best(self: Bus, trip: number)
	task.spawn(function()
		local ok, why = pcall(Best.paint, self.shell.outer, self.shell.model, trip)
		if not ok then
			warn("[Bus] best: " .. tostring(why))
		end
	end)
end
local PARTS = { curtains = "Curtains", plant = "Plant", luggage = "Luggage" }
function Bus.setPart(self: Bus, name: string, on: boolean)
	local real = PARTS[name]
	local found = if real then self.model:FindFirstChild(real, true) else nil
	if found and found:IsA("MeshPart") then
		found.Transparency = if on then 0 else 1
		found.CastShadow = on
		self.mirror:part(real, on)
	end
end

function Bus.window(self: Bus, n: number, k: number)
	local w = BusPlan.WINDOWS[n]
	local pane = w and self.shell.panes[w.row .. w.side]
	if pane then
		pane.openWant = math.clamp(k, 0, 1)
	end
	if self.sub then
		self.sub:seal(n, k < 0.5)
	end
end
local function shine(self: Bus)
	local left, right = 0, 0
	for n, k in self.glow do
		local side = if n % 2 == 1 then "L" else "R"
		local pane = self.shell.panes[(n + 1) // 2 .. side]
		if pane and pane.warm then
			pane.warm.ImageTransparency = 1 - 0.55 * k
		end
		if side == "L" then
			left += k / 5
		else
			right += k / 5
		end
	end
	self.sideWant = { left, right }
end
function Bus.lamp(self: Bus, n: number, k: number)
	(self.inside :: any):lamp(n, k)
end
function Bus.hatch(self: Bus, k: number)
	self.hatchWant = math.clamp(k, 0, 1)
end
function Bus.hatchTurn(self: Bus, k: number)
	self.hatchTurns = math.clamp(k, 0, 1)
end
function Bus.blink(self: Bus, which: string?)
	if which ~= "R" then
		self.lidsWant[1] = 1
	end
	if which ~= "L" then
		self.lidsWant[2] = 1
	end
end
local function doorLook(self: Bus)
	local a = self.door * 1.48
	local k = 1 + self.wide * (BusPlan.DOOR_WIDE / BusPlan.DOOR_WIDTH - 1)
	local first, second = self.shell.leaves[1], self.shell.leaves[2]
	if first and second then
		local mid = BusPlan.DOOR.Position.Z
		local function hinge(home: CFrame): CFrame
			local p = home.Position
			return cf(p.X, p.Y, mid + (p.Z - mid) * k)
		end
		local one = hinge(first.home) * ang(0, a, 0)
		local wide = (second.home.Position.Z - first.home.Position.Z) * k
		local two = one * cf(0, 0, wide) * ang(0, -a * 1.93, 0)
		for i, leaf in { first.part, second.part } do
			local at = if i == 1 then one else two
			local size = leaf:GetAttribute("Whole") :: Vector3?
			if not size then
				size = leaf.Size
				leaf:SetAttribute("Whole", leaf.Size)
			end
			leaf.Size = (size :: Vector3) * v3(1, 1, k)
			leaf.CFrame = at * cf((leaf:GetAttribute("Offset") :: Vector3) * v3(1, 1, k))
			local pane = leaf:FindFirstChild("Pane")
			if pane and pane:IsA("BasePart") then
				pane.Size = v3(0.05, 4.7, wide - 0.5)
				pane.CFrame = at * cf(0, 6.2, wide / 2)
			end
		end
	end
	for _, jamb in self.shell.jambs do
		jamb.Transparency = if self.wide >= 1 then 1 else 0
		local home = jamb:GetAttribute("Home") :: CFrame?
		if not home then
			home = jamb.CFrame
			jamb:SetAttribute("Home", jamb.CFrame)
		end
		-- the old panels are pulled out while the wide door goes in
		jamb.CFrame = (home :: CFrame) + v3(self.wide * 1.6, 0, 0)
	end
end
function Bus.part(self: Bus, id: string, k: number)
	local part = self.parts[id]
	if part then
		if k >= 1 and part.k < 1 and self.time > 12 then
			-- somebody has just bolted it on: that is worth looking at
			if not self.bolts[id] then
				self.bolts[id] = math.max(part.k, 0.02)
			end
		elseif part.k ~= k and not self.bolts[id] then
			part:set(k)
		end
	elseif id == "door" then
		self.wide = math.clamp(k, 0, 1)
		doorLook(self)
	else
		local pending = (self :: any).pendingParts :: { [string]: number }?
		if pending then
			pending[id] = k
		end
		local inside = self.inside :: any
		if inside.part then
			(inside.part :: any)(inside, id, k)
		elseif id == "curtains" then
			self:setPart(id, k >= 1)
		end
	end
	if id == "lamps" and k >= 1 then
		for _, h in self.heads do
			h.power = 4.6
		end
		self:setHeadlights(self.head)
	end
end
-- the wheels fold under the bus like the legs of a bird
local function wheelsLook(self: Bus)
	for _, w in self.shell.wheels do
		local p = w.home.Position
		local out = if p.X > 0 then 1 else -1
		local at = w.home
		local f = self.folded
		if f > 0 then
			local hinge = cf(7.5 * out, -0.15, p.Z)
			at = hinge * ang(0, 0, -out * f * math.pi / 2) * hinge:Inverse() * w.home
		end
		-- each wheel finds its own stones
		local hop = if f < 0.02
			then math.noise(self.roll * 0.7, p.Z, out * 3) * 0.3 * math.clamp(self.speed / 46, 0, 1)
			else 0
		local foot, size = w.foot, w.size
		if foot and size then
			-- coming down, the tyre gets short and fat
			local press = math.clamp(0.4 - hop * 4, 0, 1)
			foot.Size = size * v3(0.86 + press * 0.3, 0.6 + press * 0.6, 0.9 + press * 0.2)
			foot.Transparency = if f < 0.02 then 0 else 1
		end
		w.part.CFrame = cf(0, hop, 0) * at * ang(-self.roll * out, 0, 0) * cf(w.part:GetAttribute("Offset") :: Vector3)
	end
end
-- Only a trip that dives needs what makes a submarine of it. Yields
function Bus.submarine(self: Bus)
	if not self.sub and not self.subbing then
		self.subbing = true
		local sub = Sub.build(self.shell.outer, self.shell.model)
		for name, pane in self.shell.panes do
			for n, w in BusPlan.WINDOWS do
				if w.row .. w.side == name then
					sub:seal(n, pane.openWant == 0)
				end
			end
		end
		self.sub = sub
	end
end
-- the dive is near: the seals swell, window by window
function Bus.arm(self: Bus, on: boolean)
	if self.sub then
		self.sub:arm(on)
	end
end
-- built the first time a trip needs them
function Bus.blimp(self: Bus, on: boolean)
	self.flies = on
	if self.balloon then
		self.balloon:show(on)
	elseif on then
		task.spawn(function()
			local built = Blimp.build(self.shell.outer, self.model)
			if self.balloon then
				built.folder:Destroy()
			else
				self.balloon = built
				built:show(self.flies)
				built:know(self.fire[1] or nil, self.fire[2] or nil)
			end
		end)
	end
end
-- Is everything there that this trip hangs, floats or dives with? Until then the gate stays down (Main: "town"). On a slow
-- computer the bus once flew without a balloon
function Bus.whole(self: Bus): boolean
	return not (self.flies and not self.balloon or self.swims and not self.floats or self.subbing and not self.sub)
end
function Bus.fly(self: Bus, room: number, high: number)
	self.room, self.high = room, high
end
function Bus.aloft(self: Bus, state: any?, sacks: number?, what: string?, n: number?)
	self.fire = { state or false, sacks or false }
	local balloon = self.balloon
	if balloon then
		balloon:know(state, sacks)
		balloon:event(what, n)
	end
end
local function flyStep(self: Bus, dt: number)
	local balloon = self.balloon
	if not balloon or not self.flies then
		return
	end
	balloon:set(self.air, self.room)
	balloon:step(dt, self.time, self.steer, self.speed)
	-- a bird pulls up its legs as soon as it is off the ground
	local fold = math.clamp((self.high - 1) / 6, 0, 1) * self.air
	if self.afloat == 0 and fold ~= self.folded then
		self.folded = fold
		wheelsLook(self)
	end
end
function Bus.mode(self: Bus, water: string, k: number): number
	self.air = if water == "air" then math.max(self.air, k) else math.min(self.air, 1 - k)
	if water == "air" and self.afloat == 0 then
		return 0
	end
	local boat = water == "boat" or water == "roofs"
	local sub = self.sub
	if sub then
		sub:set(if water == "dive" then math.max(sub.k, k) else math.min(sub.k, 1 - k))
		if k >= 1 and water ~= "dive" then
			sub:arm(false)
		end
	end
	local float = if boat then math.max(self.afloat, k) else math.min(self.afloat, 1 - k)
	local soft = function(x: number): number
		x = math.clamp(x, 0, 1)
		return x * x * (3 - 2 * x)
	end
	local fold = soft((float - 0.02) / 0.42)
	-- under water the wheels stay folded, although the floats are empty; they only come out for a road
	if water == "dive" then
		fold = math.max(self.folded, soft(k / 0.42))
		self.keel = self.keel or fold >= 1
	elseif self.keel then
		if boat then
			fold = 1
			self.keel = float < 0.44
		else
			fold = 1 - soft((k - 0.45) / 0.45)
			self.keel = k < 1
		end
	end
	if float ~= self.afloat or fold ~= self.folded then
		self.afloat = float
		self.folded = fold
		wheelsLook(self)
		if self.floats then
			local pops = self.floats:set(float, self.time)
			self.pops += pops
			return pops
		end
		return 0
	end
	return 0
end

function Bus.step(self: Bus, dt: number)
	dt = math.min(dt, 0.1)
	self.time += dt
	local t = self.time
	-- in the evening sun our lamps are only a promise: at full power they burned white fur and pavement out
	local night = 1 - 0.8 * math.clamp((Lighting.Brightness - 0.7) / 1.7, 0, 1)
	self.doorLight.Brightness = self.door * 1.1 * night
	for i, l in self.sides do
		l.Brightness = 0.9 * self.sideWant[i] * night
	end
	flyStep(self, dt)
	-- everything between the walls moves by itself; the windows show how bright it is in there
	local inside = self.inside :: any
	inside:drive(self.speed, self.steer, self.pull)
	inside:step(dt)
	local changed = false
	for n = 1, 10 do
		local k = inside:glow(n)
		if math.abs(k - self.glow[n]) > 0.02 or (k ~= self.glow[n] and (k == 0 or k == 1)) then
			self.glow[n] = k
			changed = true
			if n % 2 == 0 then
				self.mirror:lamp(n // 2, (k + self.glow[n - 1]) / 2)
			end
		end
	end
	if changed then
		shine(self)
	end
	-- the door folds: the first leaf swings out of the way, the second lies against it. It sighs, and it is not quite tight
	if self.door ~= self.doorWant or self.doorSpeed ~= 0 then
		if self.door == 0 and self.doorSpeed == 0 then
			for _, e in self.sigh do
				e:Emit(9)
			end
		end
		local gap = self.doorWant - self.door
		self.doorSpeed += (gap * 60 - self.doorSpeed * 10.5) * dt
		self.door += self.doorSpeed * dt
		if self.door < 0 then -- it falls shut
			self.door, self.doorSpeed = 0, if math.abs(self.doorSpeed) > 0.6 then -self.doorSpeed * 0.25 else 0
		end
		if math.abs(self.doorWant - self.door) < 0.004 and math.abs(self.doorSpeed) < 0.04 then
			self.door, self.doorSpeed = self.doorWant, 0
		end
		doorLook(self)
	end
	for id, k in self.bolts do
		local part = self.parts[id]
		local now = k + dt * (if k < 1 then 0.9 else 3.4)
		if k < 1 and now >= 1 then
			for _, p in part.pieces do
				(self.sparks.Parent :: BasePart).CFrame = p.part.CFrame
				self.sparks:Emit(22)
			end
			inside:hop(0.7)
		end
		part:set(math.min(now, 1), if now > 1 then math.max(0, 2 - now) else 0)
		self.bolts[id] = if now < 2 then now else nil
	end
	local wheel = self.shell.hatchWheel
	if self.hatchNow ~= self.hatchWant or self.hatchTurned ~= self.hatchTurns then
		local left = self.hatchTurns - self.hatchTurned
		self.hatchTurned = if math.abs(left) < 0.004
			then self.hatchTurns
			else self.hatchTurned + left * (1 - math.exp(-dt * 9))
		local gap = self.hatchWant - self.hatchNow
		self.hatchNow = if math.abs(gap) < 0.004 then self.hatchWant else self.hatchNow + gap * (1 - math.exp(-dt * 7))
		local h = self.shell.hatch
		if h then
			local swing = h.home * ang(0, self.hatchNow * 1.9, 0)
			move(h.part, swing)
			if wheel then
				move(wheel.part, swing * wheel.home * ang(0, 0, self.hatchTurned * 4.7))
			end
			local pane = h.part:FindFirstChild("Pane")
			if pane and pane:IsA("BasePart") then
				pane.CFrame = swing * cf(-2, 0, 0) * ang(0, math.pi / 2, 0)
			end
		end
	end
	-- it blinks now and then, like everybody
	if t > self.blinkAt then
		self.blinkAt = t + 4 + (math.noise(t, 3.3) + 0.5) * 7
		self:blink()
	end
	for i, now in self.lids do
		local want = self.lidsWant[i]
		if now ~= want then
			self.lids[i] = now + math.clamp(want - now, -dt * 6, dt * 11)
			if self.lids[i] >= 1 then
				self.lidsWant[i] = 0
			end
			lidLook(self, i)
		end
	end
	self.steer += (self.steerWant - self.steer) * (1 - math.exp(-dt * 9))
	-- The light in the air is for whoever stands outside. Seen along it, from the driver's seat, it shows its edges
	local seen = (workspace.CurrentCamera :: Camera).CFrame.Position
	local within = math.abs(seen.X) < 9 and math.abs(seen.Z) < 24.4 and seen.Y > -1 and seen.Y < 13
	if within ~= self.within then
		self.within = within
		for _, h in self.heads do
			for _, b in h.beams do
				b.LocalTransparencyModifier = if within then 1 else 1 - self.head
			end
		end
	end
	if self.sub then
		self.sub:step(dt, self.speed, self.steer, self.wet)
	end
	-- wheels
	if math.abs(self.speed) > 0.05 and self.folded < 1 then
		self.roll = (self.roll + self.speed * dt / Shell.WHEEL) % (math.pi * 2)
		wheelsLook(self)
	end
	if self.afloat > 0 and self.floats then
		self.floats:set(self.afloat, t)
	end
	for _, pane in self.shell.panes do
		if pane.now ~= pane.want then
			pane.now += math.clamp(pane.want - pane.now, -dt, dt / 2)
			for _, gui in pane.fog do
				gui.Enabled = pane.now > 0.01
				local image = gui:FindFirstChildOfClass("ImageLabel")
				if image then
					image.ImageTransparency = 1 - pane.now
				end
			end
		end
	end
	-- windows: they fall shut with a bang, and an open one never hangs still
	for name, pane in self.shell.panes do
		if pane.open ~= pane.openWant or pane.open > 0 then
			local gap = pane.openWant - pane.open
			pane.open = if math.abs(gap) < 0.003 then pane.openWant else pane.open + gap * (1 - math.exp(-dt * 9))
			local wind = math.noise(t * 2.3, string.byte(name) * 1.7, 2) * 0.12 * (0.3 + math.min(self.speed / 46, 1))
			local swing = pane.home * ang(0, 0, pane.open * (0.66 + wind))
			if pane.sash then
				move(pane.sash, swing)
			end
			pane.part.CFrame = swing * cf(0, -(Shell.HEAD - Shell.SILL - 0.3) / 2, 0)
		end
	end
	local camera = workspace.CurrentCamera
	if camera then
		self.mirror:step(dt, camera)
		-- whoever looks into the lamps sees two bright eyes, not the long bands of light from the wrong side
		local eye = camera.CFrame.Position
		for _, h in self.heads do
			local at = (h.spot.Parent :: BasePart).CFrame
			local to = at:PointToObjectSpace(eye)
			local into = if to.Z < 0 then math.clamp((-to.Unit.Z - 0.5) / 0.3, 0, 1) else 0
			for _, b in h.beams do
				b.LocalTransparencyModifier = 1 - self.head * (1 - into)
			end
			h.halo.Size = UDim2.fromScale(4 + into * 4, 4 + into * 4)
			h.shine.ImageTransparency = 1 - self.head * (0.14 + into * 0.22)
		end
	end
end

function Bus.destroy(self: Bus)
	self.mirror.gui:Destroy()
	self.model:Destroy()
end

return Bus
