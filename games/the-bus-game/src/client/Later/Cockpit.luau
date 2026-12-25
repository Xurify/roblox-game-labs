--!strict
--[[ Cockpit: what the last four switches of the panel do (the rules: Shared/Sim/Cockpit). The caps themselves: Bus/Inside/Switches.
  Cockpit.new(o) -> self     o = { kit, bus, signs = () -> signs, state = () -> state }
  self:set(state)            a whole state
  self:panel(p)              the board has changed: headlights, wipers, music
  self:dim(on)  self:screen(k, splash)  self:runner(d)
  self:step(dt)
A dark stretch is fog and dusk together (Road/Look.murk). The dirt lies on the inside of our glass in three layers, thicker at the
rim: in the middle one always sees the road. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Tunes = require(ReplicatedStorage.Shared.Sim.Hum)
local Client = script.Parent.Parent
local Mesh = require(Client.Kit.Mesh)
local Look = require(Client.Road.Look)
local Voices = require(Client.Cosy.Hum)
local Folk = require(Client.Folk)

local Cockpit = {}
Cockpit.__index = Cockpit
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp
local RADIO = v3(-7.2, 4.4, -20.6) -- left of the wheel
local FOOT = { v3(-3.7, 4.35, 0), v3(1.9, 4.35, 0) } -- the two blades, under the glass
local LONG = 4.3
local PARK, SWEEP = 1.36, 2.1 -- radians: how flat they lie, and how far they go
local AHEAD = 0.15 -- seconds a note is handed over early

function Cockpit.new(o: any): any
	return setmetatable({
		o = o,
		k = 0, -- the dirt that is shown
		want = 0,
		dark = 0,
		dimOn = false,
		lamps = 1,
		wipes = false,
		phase = 0,
		tune = nil,
	}, Cockpit)
end

-- a drop that runs down: round below, thin above
local function tear(r: number, long: number): { Vector2 }
	local line = {}
	for i = 0, 14 do
		local a = -pi / 2 - pi * 0.78 + i / 14 * pi * 1.56
		line[i + 1] = v2(cos(a) * r, sin(a) * r)
	end
	table.insert(line, v2(r * 0.16, r * 0.6 + long))
	table.insert(line, v2(-r * 0.16, r * 0.6 + long))
	return line
end
-- drops and splashes that follow the curve of the glass. layer 1 is there first, the last one comes nearest to the middle
local function smear(skin: any, layer: number): MeshPart?
	local b = Mesh.new()
	local rng: any = Random.new(40 + layer)
	for i = 1, 22 + layer * 12 do
		local x: number, y: number = 0, 0
		for _ = 1, 12 do
			x, y = rng:NextNumber(-6.8, 6.8), rng:NextNumber(4.5, 9.2)
			-- in front of the wheel stays the thinnest place
			if ((x + 4.6) / (2.7 - layer * 0.35)) ^ 2 + ((y - 6.3) / (1.25 - layer * 0.15)) ^ 2 > 1 then
				break
			end
		end
		local p: Vector3, out: Vector3 = skin:at(skin:front(x), y)
		local face = CFrame.lookAt(p - out * 0.36, p - out * 2)
		local grey = 0.8 + rng:NextNumber() * 0.12
		local col = Color3.new(grey * 0.9, grey * 0.96, grey)
		local r = rng:NextNumber(0.05, 0.11) * (1 + layer * 0.15)
		if i % 5 == 0 then
			-- a splash: one large drop and what flew off it
			local big = r * 2.6
			b:lathe({ v2(big, 0), v2(big * 0.9, 0.008), v2(0, 0.012) }, 18, face * ang(-pi / 2, 0, 0), col)
			for k = 0, 5 do
				local a = k / 6 * 2 * pi + i
				local far = big * rng:NextNumber(1.3, 1.9)
				local small = big * rng:NextNumber(0.2, 0.36)
				b:lathe(
					{ v2(small, 0), v2(0, 0.01) },
					10,
					face * cf(cos(a) * far, sin(a) * far, 0) * ang(-pi / 2, 0, 0),
					col
				)
			end
		else
			b:extrude(tear(r, if i % 2 == 0 then rng:NextNumber(0.3, 1.1) else r * 0.6), 0.012, 0.004, face, col)
		end
	end
	return b:build({ smooth = 70, name = "Smear" .. layer, material = Enum.Material.SmoothPlastic })
end
local function blade(): MeshPart?
	local b = Mesh.new()
	local ink = Color3.fromRGB(52, 46, 62)
	b:lathe({ v2(0.13, -0.05), v2(0.13, 0.05), v2(0, 0.08) }, 12, cf(0, 0, 0) * ang(-pi / 2, 0, 0), ink)
	b:tube({ v3(0, 0, 0), v3(0, LONG * 0.55, -0.02) }, 0.045, 6, ink)
	b:box(v3(0.09, LONG * 0.78, 0.07), 0.03, cf(0, LONG * 0.6, 0), ink)
	b:shade({ low = 0.9, high = 1.05 })
	return b:build({ smooth = 40, name = "Wiper" })
end
-- carved once, the first time a trip has the switch. Yields
local function build(self: any)
	if self.built then
		return
	end
	self.built = true
	task.spawn(function()
		local shell = self.o.bus.shell
		local skin = shell and shell.outer
		if not skin then
			return
		end
		local layers, blades = {}, {}
		for i = 1, 3 do
			local p = smear(skin, i)
			if p then
				p.Transparency, p.CastShadow = 1, false
				p.CFrame = cf((p:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
				p.Parent = shell.model
				layers[i] = p
			end
		end
		for i, foot in FOOT do
			local p: Vector3, out: Vector3 = skin:at(skin:front(foot.X), foot.Y)
			local part = blade()
			if part then
				part.CastShadow = false
				part.Parent = shell.model
				local up: Vector3 = skin:at(skin:front(foot.X), foot.Y + 3)
				-- it stands on the glass, leaning like it, and looks at whoever drives
				local at = p + out * 0.1
				local rise = (up - p).Unit
				local side = rise:Cross(out).Unit
				blades[i] = {
					part = part,
					at = CFrame.fromMatrix(at, side, rise, side:Cross(rise)),
					off = cf((part:GetAttribute("Offset") :: Vector3?) or Vector3.zero),
				}
			end
		end
		self.layers, self.blades = layers, blades
		Cockpit.turn(self)
	end)
end
function Cockpit.turn(self: any)
	local a = PARK - (1 - cos(self.phase * 2 * pi)) / 2 * SWEEP
	for _, b in self.blades or {} do
		b.part.CFrame = b.at * ang(0, 0, -a) * b.off
	end
end

function Cockpit.panel(self: any, p: any)
	local m = p and p.more
	if not m then
		return
	end
	if m.has.wipers then
		build(self)
	end
	-- before the switch is there the lamps are simply on. Later "off" is only the small light
	self.headWant = if not m.has.head or m.head then 1 else 0.12
	if m.wipers and not self.wipes then
		self.o.kit.sound("wipers", v3(0, 5, -22))
	end
	self.wipes = m.wipers
	if m.radio and not self.tune then
		self.o.kit.sound("radio_crackle", RADIO)
		self.tune = { at = os.clock() + 4.5, n = 1, next = 1 } -- after the weather
	elseif not m.radio then
		self.tune = nil
	end
end
function Cockpit.dim(self: any, on: boolean)
	self.dimOn = on == true
end
function Cockpit.screen(self: any, k: number, splash: boolean?)
	self.want = k
	if splash then
		self.o.kit.sound("water_puddle", v3(0, 0, -23))
		self.k = math.max(self.k, k)
	end
end
-- somebody beside the bus who would like to come along
function Cockpit.runner(self: any, d: any)
	local x = self.run
	if d.step == "runs" then
		if x then
			x.f:destroy()
		end
		local ok, f = pcall(Folk.new, self.o.kit.parent, "alien", d.id or 901)
		if not ok then
			return
		end
		self.run = { f = f, t = 0, long = d.seconds or 7 }
		self.o.kit.sound("knock", v3(9, 3, -10))
	elseif x and d.shut then
		-- it knocks once more, waves and stays behind
		self.o.kit.sound("knock", BusPlan.DOOR.Position)
		x.gone = 0
	elseif x then
		x.f:destroy() -- the rules let it hop in: Ride draws that
		self.run = nil
	end
end

function Cockpit.set(self: any, state: any)
	if self.run then
		self.run.f:destroy()
		self.run = nil
	end
	self.tune = nil
	self.dimOn, self.want = state.dim == true, state.screen or 0
	self.k = self.want
	Cockpit.panel(self, state.panel)
	if state.runner then
		Cockpit.runner(self, { step = "runs", id = 901, seconds = 4 })
	end
end

local function plays(self: any)
	local q = self.tune
	if not q then
		return
	end
	local music = Players.LocalPlayer:GetAttribute("Volume_music")
	local loud = if type(music) == "number" then clamp(music / 0.7, 0, 1) else 1
	local notes, long = Tunes.notes(q.n)
	local t = os.clock() - q.at
	while notes[q.next] and notes[q.next].at - t < AHEAD do
		local note = notes[q.next]
		q.next += 1
		local wait_ = note.at - t
		if wait_ > -0.1 and loud > 0.02 then
			Voices.note("duckling", RADIO, note.half, loud * 0.8, math.max(0, wait_))
			if q.next % 2 == 0 then
				Voices.note("hedgehog", RADIO, note.half, loud * 0.7, math.max(0, wait_))
			end
		end
	end
	if t > long + 0.6 then
		q.at, q.next, q.n = q.at + long + 0.6, 1, q.n % #Tunes.TUNES + 1
	end
end

function Cockpit.step(self: any, dt: number)
	-- headlights and the dark
	local lamps = self.headWant or 1
	if math.abs(self.lamps - lamps) > 0.004 then
		self.lamps += (lamps - self.lamps) * (1 - math.exp(-dt * 12))
		if math.abs(self.lamps - lamps) <= 0.004 then
			self.lamps = lamps
		end
		self.o.bus:setHeadlights(self.lamps)
	end
	local state = self.o.state()
	local lit = self.lamps > 0.5 and not (state and state.broken == "lamps")
	local dark = if self.dimOn then (if lit then 0.42 else 1) else 0
	if self.dark ~= dark then
		self.dark += (dark - self.dark) * (1 - math.exp(-dt * 1.6))
		if math.abs(self.dark - dark) < 0.004 then
			self.dark = dark
		end
		Look.murk(self.dark)
	end
	-- the glass
	if self.k ~= self.want then
		self.k += clamp(self.want - self.k, -dt * 0.9, dt * 0.35)
	end
	if self.k ~= self.drawn and self.layers then
		self.drawn = self.k
		for i, p in self.layers do
			local k = clamp(self.k * 3 - (i - 1) * 0.8, 0, 1)
			p.Transparency = 1 - 0.46 * k
		end
	end
	if self.blades and (self.wipes or self.phase ~= 0) then
		local before = self.phase
		self.phase += dt / 1.15
		if self.phase >= 1 then
			self.phase = if self.wipes then self.phase - 1 else 0
		end
		if self.wipes and before < 0.5 and self.phase >= 0.5 then
			self.o.kit.sound("wipers", v3(0, 5, -22))
		end
		Cockpit.turn(self)
	end
	plays(self)
	local x = self.run
	if x then
		x.t += dt
		-- it comes up from behind along the side of the bus, up to the door, always a step short of it
		local z = if x.gone then x.back + x.gone * x.gone * 14 else 34 - 47 * clamp(x.t / (x.long * 0.7), 0, 1) ^ 0.7
		if x.gone then
			x.gone += dt
		else
			x.back = z
		end
		local bob = math.abs(sin(x.t * 11)) * 0.35
		x.f:place(cf(13.6 + sin(x.t * 1.7) * 0.4, BusPlan.GROUND + bob, z))
		if x.gone and x.gone > 0.2 and not x.waved then
			x.waved = true
			pcall(x.f.wave, x.f)
		end
		x.f:step(dt)
		if x.gone and x.gone > 2.4 then
			x.f:destroy()
			self.run = nil
		end
	end
end

return Cockpit
