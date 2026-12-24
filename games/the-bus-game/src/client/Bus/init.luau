--!strict
--[[ Bus: the old bus that everybody lives in. It stands still at the origin (see BusPlan); the world moves (see Road).
Client only, it decides nothing.

  local bus = Bus.new(parent)       builds it. Yields 2 to 4 seconds, so do it behind the title
  bus:step(dt)                      once per frame, after the camera moved
  bus:setLamp(row, k)               0 dark, 1 lit; it flickers on its way down. row 1 to 5, 0 = the driver's lamp
  bus:setDoor(open)                 true, false or 0 to 1
  bus:setSteer(x)                   -1 left to 1 right: the steering wheel
  bus:setLever(k)                   0 to 1: the lever beside the driver (the brake)
  bus:setSpeed(v)                   studs per second: wheels, dials, a little rattling
  bus:lean(x)                       sideways pull -1 to 1 (Road.pull): straps, bell and bunting swing
  bus:ringCord()                    the bell swings
  bus:fogWindow(row, side, k)       breath on the glass beside a seat, 0 to 1. It grows over 2 seconds. side "L" or "R"
  bus:setMirror(models)             everybody who is in the bus: passengers, players, the wrong one
  bus:mirrorSeen(camera)            true while that camera can see the mirror
  bus:setMap(open, now)             line map: how many of the 20 places are lit, and where you are
  bus:setLantern(here)              the hand lamp hangs on its hook or not
  bus:setHeadlights(k)              0 to 1
  bus:setSky(color)                 what the mirror shows behind the windows
  bus:setPaint(color)               the lower half of the outside, Color3 or "D9A441"; nil = as it was
  bus:setPart(name, on)             shows or hides "curtains", "bunting", "plant", "luggage" (roof), for things that are earned
  bus:destroy()
Places: bus.hang[1..20] = CFrames where regulars hang something (it hangs down from there; bus.hangers has them as
Attachments), bus.eye = the driver's eyes, bus.roof[1..4] = cushions on the roof, bus.seats["3L"], bus.model. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("BusPlan", 10) :: any) :: any

local Road = script.Parent.Road
local Carve = require(Road.Kit.Carve)
local Shell = require(script.Shell)
local Inside = require(script.Inside)
local Mirror = require(script.Mirror)
local Paints = require(script.Paints)

local Bus = {}
Bus.__index = Bus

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
		lamp: { number }, -- what you see now, index row + 1
		want: { number },
		door: number,
		doorWant: number,
		steer: number,
		steerWant: number,
		lever: number,
		leverWant: number,
		speed: number,
		roll: number, -- how far the wheels have turned
		swing: number,
		swingSpeed: number,
		pull: number,
		bell: number,
		bellSpeed: number,
		time: number,
		heads: { any },
		head: number,
		still: boolean,
	},
	Bus
))

local function move(part: BasePart, at: CFrame)
	part.CFrame = at * cf(part:GetAttribute("Offset") :: Vector3)
end

type Head = { spot: SpotLight, beams: { Beam }, power: number, halo: BillboardGui, shine: ImageLabel }
local function headlights(model: Model): { Head }
	local out = {}
	local glow = Paints.beam()
	for _, x in { -1, 1 } do
		local at = cf(3.75 * x, 1.75, -24.7) * ang(-0.05, -0.05 * x, 0)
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
		inside = Inside.build(model)
		left -= 1
	end)
	while left > 0 do
		task.wait()
	end
	local scenery = {}
	for _, name in { "Room", "Floor" } do
		local p = shell.model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			table.insert(scenery, p)
		end
	end
	local curtains = inside.model:FindFirstChild("Curtains")
	if curtains and curtains:IsA("BasePart") then
		table.insert(scenery, curtains)
	end
	local mirror = Mirror.new(model, inside.seats, scenery)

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
			cf(-2, y, 1.5) * ang(0, 0.2, 0),
			cf(1.9, y, 2.4) * ang(0, -0.3, 0),
			cf(-1.7, y, 9) * ang(0, -0.15, 0),
			cf(2, y, 9.8) * ang(0, 0.25, 0),
		},
		lamp = { 1, 1, 1, 1, 1, 1 },
		want = { 1, 1, 1, 1, 1, 1 },
		door = 0,
		doorWant = 0,
		steer = 0,
		steerWant = 0,
		lever = 0,
		leverWant = 0,
		speed = 0,
		roll = 0,
		swing = 0,
		swingSpeed = 0,
		pull = 0,
		bell = 0,
		bellSpeed = 0,
		time = 0,
		heads = headlights(model),
		head = 1,
		still = false,
	}, Bus)
	-- every lamp with shadows draws each thing near it once more per side; nobody sees the shadow of a strap
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and math.max(p.Size.X, p.Size.Y, p.Size.Z) < 1.5 then
			p.CastShadow = false
		end
	end
	self:setMap(1, 1)
	return self
end

function Bus.setLamp(self: Bus, row: number, k: number)
	self.want[row + 1] = math.clamp(k, 0, 1)
end
function Bus.setDoor(self: Bus, open: boolean | number)
	self.doorWant = if typeof(open) == "number" then math.clamp(open, 0, 1) elseif open then 1 else 0
end
function Bus.setSteer(self: Bus, x: number)
	self.steerWant = math.clamp(x, -1, 1)
end
function Bus.setLever(self: Bus, k: number)
	self.leverWant = math.clamp(k, 0, 1)
end
function Bus.setSpeed(self: Bus, v: number)
	self.speed = v
end
function Bus.lean(self: Bus, x: number)
	self.pull = math.clamp(x, -1.5, 1.5)
end
function Bus.ringCord(self: Bus)
	self.bellSpeed += if self.bell >= 0 then 9 else -9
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
			b.LocalTransparencyModifier = 1 - k
		end
	end
	for _, l in self.shell.lenses do
		l.Color = Color3.fromRGB(70, 72, 92):Lerp(Color3.fromRGB(255, 226, 160), k)
	end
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
	local c: Color3? = if typeof(color) == "string" then Color3.fromHex(color) else color :: Color3?
	task.spawn(function()
		local body = self.shell.model:FindFirstChild("Body")
		if body and body:IsA("MeshPart") then
			Carve.dress(body, Paints.outside(c))
		end
	end)
end
local PARTS = { curtains = "Curtains", bunting = "Bunting", plant = "Plant", luggage = "Luggage" }
function Bus.setPart(self: Bus, name: string, on: boolean)
	local real = PARTS[name]
	local found = if real then self.model:FindFirstChild(real, true) else nil
	if found and found:IsA("MeshPart") then
		found.Transparency = if on then 0 else 1
		found.CastShadow = on
		self.mirror:part(real, on)
	end
end

local COLD = Color3.fromRGB(66, 70, 96)
local function lampLook(self: Bus, i: number, k: number)
	if i == 1 then
		self.inside.cab.Brightness = 0.35 * k
		return
	end
	local row = i - 1
	local light = self.inside.lights[row]
	if light then
		light.Brightness = 0.5 * k
		light.Enabled = k > 0.02
	end
	for _, l in self.inside.lamps[row] or {} do
		l.glass.Color = COLD:Lerp(l.home, k)
		l.glass.Material = if k > 0.05 then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
	self.mirror:lamp(row, k)
end

function Bus.step(self: Bus, dt: number)
	dt = math.min(dt, 0.1)
	self.time += dt
	local t = self.time
	-- lamps: a dying one stutters
	for i, want in self.want do
		local now = self.lamp[i]
		if now ~= want then
			local gap = want - now
			local next = if math.abs(gap) < 0.02 then want else now + math.sign(gap) * math.min(math.abs(gap), dt * 1.4)
			self.lamp[i] = next
			local show = next
			if gap < 0 and next > 0.05 and next ~= want then -- the last word is never a stutter: it would stay like that
				show = next * (if math.noise(t * 17, i * 3.1) > -0.05 then 1 else 0.15)
			end
			lampLook(self, i, show)
		end
	end
	-- the door folds: the first leaf swings out of the way, the second lies against it
	if self.door ~= self.doorWant then
		local gap = self.doorWant - self.door
		self.door = if math.abs(gap) < 0.004 then self.doorWant else self.door + gap * (1 - math.exp(-dt * 6))
		local a = self.door * 1.48
		local first, second = self.shell.leaves[1], self.shell.leaves[2]
		if first and second then
			local one = first.home * ang(0, a, 0)
			local wide = second.home.Position.Z - first.home.Position.Z
			local two = one * cf(0, 0, wide) * ang(0, -a * 1.93, 0)
			move(first.part, one)
			move(second.part, two)
			for i, leaf in { first.part, second.part } do
				local pane = leaf:FindFirstChild("Pane")
				if pane and pane:IsA("BasePart") then
					pane.CFrame = (if i == 1 then one else two) * cf(0, 5.1, wide / 2)
				end
			end
		end
	end
	-- steering wheel, lever, dials
	local steer = self.steer + (self.steerWant - self.steer) * (1 - math.exp(-dt * 9))
	local shiver = if self.speed > 1 then math.sin(t * 23) * 0.006 + math.sin(t * 31) * 0.004 else 0
	self.steer = steer
	if self.inside.wheel then
		move(self.inside.wheel.part, self.inside.wheel.home * ang(0, 0, -steer * 1.9 + shiver * 2))
	end
	if self.lever ~= self.leverWant and self.inside.lever then
		local gap = self.leverWant - self.lever
		self.lever = if math.abs(gap) < 0.005 then self.leverWant else self.lever + gap * (1 - math.exp(-dt * 11))
		move(self.inside.lever.part, self.inside.lever.home * ang(-self.lever * 0.75, 0, 0))
	end
	for i, n in self.inside.needles do
		local k = if i == 1 then math.clamp(self.speed / 70, 0, 1) else 0.62
		n.part.CFrame = n.home * ang(0, 0, 2 - k * 3.4 + shiver * 6) * cf(0, 0.2, 0)
	end
	-- wheels
	if self.speed ~= 0 then
		self.roll = (self.roll + self.speed * dt / 1.7) % (math.pi * 2)
		for _, w in self.shell.wheels do
			local out = if w.home.Position.X > 0 then 1 else -1
			w.part.CFrame = w.home * ang(-self.roll * out, 0, 0) * cf(w.part:GetAttribute("Offset") :: Vector3)
		end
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
	-- everything that hangs
	local target = -self.pull * 0.42
	self.swingSpeed += ((target - self.swing) * 34 - self.swingSpeed * 1.5) * dt
	self.swing += self.swingSpeed * dt
	local busy = self.speed > 1 or math.abs(self.swing) > 0.004 or math.abs(self.swingSpeed) > 0.01
	if busy or not self.still then
		self.still = not busy
		local rattle = math.clamp(self.speed / 60, 0, 1) * 0.05
		for _, s in self.inside.straps do
			local wobble = math.sin(t * 2.1 + s.phase) * rattle
			move(s.part, s.home * ang(math.sin(t * 1.7 + s.phase * 2) * rattle * 0.8, 0, self.swing + wobble))
		end
	end
	if self.inside.bell and (self.bell ~= 0 or self.bellSpeed ~= 0) then
		self.bellSpeed += (-self.bell * 130 - self.bellSpeed * 1.7) * dt
		self.bell += self.bellSpeed * dt
		if math.abs(self.bell) < 0.003 and math.abs(self.bellSpeed) < 0.03 then
			self.bell, self.bellSpeed = 0, 0
		end
		move(self.inside.bell.part, self.inside.bell.home * ang(0, 0, self.bell))
	end
	self.inside.fire.Brightness = 1.3 + math.noise(t * 5, 1) * 0.5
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
			h.halo.Size = UDim2.fromScale(3 + into * 6, 3 + into * 6)
			h.shine.ImageTransparency = 1 - self.head * (0.25 + into * 0.6)
		end
	end
end

function Bus.destroy(self: Bus)
	self.mirror.gui:Destroy()
	self.model:Destroy()
end

return Bus
