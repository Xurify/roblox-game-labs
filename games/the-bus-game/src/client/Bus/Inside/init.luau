--!strict
--!native
--[[ Inside: everything between the walls of the bus. The shell (walls, windows, door, roof, stairs) is Bus/Shell.

  local inside = Inside.new(parent)       builds it, yields some seconds
  inside:lamp(n, k)       1 to 10; 0 dark, 1 lit. It stutters on its way down and clicks back on
  inside:switch(on)       the light switch: all lamps
  inside:curtain(n, k)    0 aside, 1 drawn
  inside:mug(n, k)        0 no mug under tap n, above 0 one stands there, 1 full
  inside:lever(water, k?, to?)   the lever points at the toy of this water; k = so far it has been pulled towards `to` (Toys)
  inside:cover(on, from?) the cloth over the lever; from = where the one stands who pulls it off
  inside:burn(k)          the cocoa machine burns
  inside:lid(k, n)        Lost and Found: how far open, how many live in it (they look out by themselves)
  inside:benches(open)    seat numbers that can be used (BusPlan.open). The others are folded up
  inside:blankets(n)      how many lie in the pigeonholes behind the driver, 9 at most
  inside:rack(hang, damp, { five, fan, up }, aside)   the drying rack, see Rack
  inside:jugs(n?)         jugs at the pump for the bowls of the fish; nil = no fish today, no pump. Built the first time it is asked for
  inside:part(id, on)     "curtains" "lamps" "cocoa2" "stairs": what was bought
  inside:panel(state)     the control panel, the glow under the rows, the fuse box: state.panel
  inside:press(id)        a cap of the panel goes down (ids of Sim/Dash), inside:locked(on) the lamp of the wheel lock
  inside:silly(what?, seconds?)   the red button: "bounce" the seats hop, "colours" the lamps; nil = over
  inside:tool(name, on)   "broom" "mop" "rag": hangs there or not
  inside:radio(on)        its dial glows
  inside:mess(id, at, what?, seat?)     something lies there (Mess), inside:clean(id) wipes it away
  inside:spots(list)      all of it, a new state
  inside:drive(speed, steer, pull)   every frame: dials, wheel, everything that hangs
  inside:hop(k)           a bump: everything that hangs jumps
  inside:step(dt)
Places: inside.wheel.home (CFrame of the wheel), inside.boxAt, inside.model. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Config = require(ReplicatedStorage.Shared.Config)
local SoftLight = require(ReplicatedStorage.Shared.Sim.SoftLight)
local Surface = require(script.Parent.Parent.Kit.Surface)

local client = script.Parent.Parent
local Carve = require(client.Road.Kit.Carve)
local Art = require(script.Art)
local Benches = require(script.Benches)
local Fittings = require(script.Fittings)
local Wainscot = require(script.Wainscot)
local Galley = require(script.Galley)
local Cab = require(script.Cab)
local Clutter = require(script.Clutter)
local Jar = require(script.Jar)
local Medicine = require(script.Medicine)
local Rack = require(script.Rack)
local Switches = require(script.Switches)
local Mess = require(script.Mess)
local Toys = require(script.Toys)

local Inside = {}
Inside.__index = Inside
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local C = Art.colour

Inside.last = nil :: any -- the newest one, for the mirror
export type Inside = any -- the old Bus/init and the glue read it freely; in here it is `Self`
type Self = typeof(setmetatable(
	{} :: {
		model: Model,
		bench: { Benches.Bench },
		tulips: { Fittings.Lamp },
		edges: { BasePart }, -- the soft light and the reading light that belong to each of them
		drapes: { Fittings.Curtain },
		cloth: (boolean) -> (),
		hangs: { Fittings.Hang },
		machine: Galley.Machine,
		pile: Galley.Rack,
		washing: Rack.Rack,
		spilt: Mess.Mess,
		switches: Switches.Board?,
		usable: { [number]: boolean }, -- benches one can sit on
		fun: { what: string, t: number, left: number }?,
		box: Galley.Box,
		boxAt: CFrame,
		cabin: Cab.Cab,
		kept: Clutter.Out,
		jar: Jar.Jar?,
		basin: Galley.Basin?,
		basinN: number?,
		basinAsked: boolean,
		lights: { PointLight }, -- one for each row
		cab: PointLight, -- the driver's
		wheel: { part: BasePart, home: CFrame }?,
		time: number,
		speed: number,
		steer: number,
		pull: number,
		swing: number,
		swingV: number,
		bob: number,
		bobV: number,
		lit: boolean,
		look: string?, -- the light and the surfaces its lamps are set for
		bright: number,
		snug: number, -- 0 to 1: a happy or a quiet bus, the light is a little warmer (Cosy)
		needle: number,
		-- the old Bus/init reads these; they go away with it
		lamps: { { { glass: BasePart, home: Color3 } } },
		seats: { [string]: MeshPart },
		straps: { { part: BasePart, home: CFrame, phase: number } },
		leverPart: { part: BasePart, home: CFrame }?,
		bell: { part: BasePart, home: CFrame }?,
		needles: { { part: BasePart, home: CFrame } },
		map: BasePart,
		lantern: Model,
		fire: PointLight, -- a blank as well
	},
	Inside
))

local WARM = Color3.fromRGB(255, 236, 208)
local CAB, CAB_OLD = Color3.fromRGB(255, 220, 180), Color3.fromRGB(255, 178, 104)
local HONEY = Color3.fromRGB(255, 222, 180)
local SNUG = Color3.fromRGB(176, 104, 44) -- the same on a glowing surface, which comes out brighter than its colour

function Inside.new(parent: Instance): Self
	local model = Instance.new("Model")
	model.Name = "Inside"
	model.Parent = parent
	Inside.last = nil
	Art.beginBatch()
	local got: { [string]: any } = {}
	local jobs: { () -> () } = {
		function()
			got.bench = Benches.build(model)
		end,
		function()
			got.tulips = Fittings.lamps(model)
		end,
		function()
			Wainscot.build(model)
			got.edges = Wainscot.lights(model)
		end,
		function()
			got.drapes, got.cloth = Fittings.curtains(model)
		end,
		function()
			got.straps = Fittings.straps(model)
		end,
		function()
			Fittings.rails(model)
		end,
		function()
			Fittings.shelves(model)
		end,
		function()
			Fittings.runner(model)
		end,
		function()
			got.machine = Galley.machine(model)
		end,
		function()
			got.pile = Galley.rack(model)
		end,
		function()
			got.washing = Rack.build(model)
		end,
		function()
			got.box = Galley.box(model)
		end,
		function()
			got.cabin = Cab.build(model)
		end,
		function()
			got.switches = Switches.build(model)
		end,
		function()
			got.kept = Clutter.build(model)
		end,
		function()
			if Config.PART_B.ail then
				Medicine.build(model)
			end
		end,
		function()
			if Config.PART_B.calls then
				got.jar = Jar.build(model)
			end
		end,
	}
	local left = #jobs
	for _, job in jobs do
		task.spawn(function()
			local ok, err = pcall(job)
			if not ok then
				warn("[Inside] " .. tostring(err))
			end
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
	Art.flushBatch(model)
	local lights: { PointLight } = {}
	for row, z in BusPlan.ROW_Z do
		local bulb = Carve.part(model, Vector3.one * 0.2, cf(0, 6.8, z), Color3.new(1, 1, 1))
		bulb.Transparency = 1
		bulb.Name = "RowLight"
		local l = Instance.new("PointLight")
		l.Color = WARM
		l.Parent = bulb
		lights[row] = l
	end
	local cab = Carve.part(model, Vector3.one * 0.2, cf(-2.5, 8.6, -18.2), Color3.new(1, 1, 1))
	cab.Transparency = 1
	cab.Name = "CabLight"
	local cabLight = Instance.new("PointLight")
	cabLight.Parent = cab
	local hangs: { Fittings.Hang } = {}
	for _, list in { got.straps or {}, got.cabin.bobs, got.kept.bobs } :: { { any } } do
		for _, h in list do
			table.insert(hangs, h)
		end
	end
	local lamps: { { any } } = { {}, {}, {}, {}, {} }
	for n, l in (got.tulips or {}) :: { Fittings.Lamp } do
		if l.glass then
			table.insert(lamps[(n + 1) // 2], { glass = l.glass, home = C.burn })
		end
	end
	local seats: { [string]: MeshPart } = {}
	for _, b in got.bench :: { Benches.Bench } do
		if b.seat then
			seats[b.row .. b.side] = b.seat :: MeshPart
		end
	end
	local blank = Carve.part(nil, v3(0.1, 0.1, 0.1), cf(0, -50, 0), C.cream)
	blank:SetAttribute("Offset", Vector3.zero)
	local self: Self = setmetatable({
		model = model,
		bench = got.bench,
		tulips = got.tulips,
		edges = got.edges or {},
		drapes = got.drapes,
		cloth = got.cloth,
		hangs = hangs,
		machine = got.machine,
		pile = got.pile,
		washing = got.washing,
		box = got.box,
		boxAt = got.box.at,
		spilt = Mess.new(model),
		switches = got.switches,
		usable = {},
		fun = nil,
		cabin = got.cabin,
		kept = got.kept,
		jar = got.jar,
		basin = nil :: Galley.Basin?,
		basinN = nil :: number?,
		basinAsked = false,
		lights = lights,
		cab = cabLight,
		-- Bus/init turns these three by itself and without their offsets, so it gets blanks: the real ones are in `cabin`
		wheel = if got.cabin.wheel then { part = blank :: BasePart, home = got.cabin.wheel.home } else nil,
		time = 0,
		speed = 0,
		steer = 0,
		pull = 0,
		swing = 0,
		swingV = 0,
		bob = 0,
		bobV = 0,
		lit = true,
		bright = 1,
		snug = 0,
		needle = 0,
		lamps = lamps,
		seats = seats,
		straps = {},
		leverPart = nil,
		bell = nil,
		needles = {},
		map = blank,
		lantern = Instance.new("Model"),
		fire = Instance.new("PointLight"),
	}, Inside)
	self:benches(BusPlan.open({}))
	Benches.step(self.bench, 1, true)
	Fittings.stepCurtains(self.drapes, 1)
	self:step(0)
	Inside.last = self
	return self
end

function Inside.lamp(self: Self, n: number, k: number)
	local l = self.tulips[n]
	if l and l.want ~= k then
		l.stutter = if k < l.want then 0.55 else 0.25
		l.want = k
	end
end
function Inside.switch(self: Self, on: boolean)
	self.lit = on
end
function Inside.curtain(self: Self, n: number, k: number)
	local c = self.drapes[n]
	if c then
		c.want = k
	end
end
function Inside.mug(self: Self, n: number, k: number)
	Galley.setMug(self.machine, n, k)
end
function Inside.cocoaCharge(self: Self, cups: number, most: number)
	Galley.setCharge(self.machine, cups, most)
end
function Inside.lever(self: Self, water: string, k: number?, to: string?)
	if self.cabin.chest then
		Toys.set(self.cabin.chest, water, k, to)
	end
end
function Inside.cover(self: Self, on: boolean, from: Vector3?)
	if self.cabin.chest then
		Toys.cover(self.cabin.chest, on, from)
	end
end
local burning = -1
function Inside.burn(self: Self, k: number)
	if k ~= burning then
		burning = k
		Galley.burn(self.machine, k)
	end
end
function Inside.hungry(self: Self, on: boolean)
	self.box.hungry = on
end
function Inside.gulp(self: Self)
	self.box.gulp = 0
end
function Inside.lid(self: Self, k: number, n: number?)
	self.box.want = k
	self.box.n = n or self.box.n
end
function Inside.candy(self: Self, left: number)
	if self.jar then
		Jar.set(self.jar, left)
	end
end
-- a note on every bench that is folded up
function Inside.tag(self: Self, make: (CFrame) -> Part)
	Benches.tag(self.bench, make)
end
function Inside.benches(self: Self, open: { number })
	local set = {}
	for _, n in open do
		set[(n + 1) // 2] = true
	end
	for _, b in self.bench do
		b.want = if set[b.n] or not b.folding then 1 else 0
	end
	self.usable = set
end
function Inside.blankets(self: Self, n: number)
	Galley.blankets(self.pile, n)
end
function Inside.jugs(self: Self, n: number?)
	self.basinN = n
	if self.basin then
		Galley.jugs(self.basin, self.model, n)
	elseif n and not self.basinAsked then
		self.basinAsked = true
		task.spawn(function()
			local ok, made = pcall(Galley.basin, self.model)
			if not ok then
				warn("[Inside] " .. tostring(made))
				return
			end
			self.basin = made
			Galley.jugs(made, self.model, self.basinN) -- somebody may have taken one meanwhile
		end)
	end
end
function Inside.rack(self: Self, hang: { number }, damp: { number }, level: any?, aside: boolean?)
	Rack.set(self.washing, hang, damp, level or {}, aside)
end
function Inside.mess(self: Self, id: number, at: Vector3, what: string?, seat: number?)
	self.spilt:add(id, at, what, seat)
end
function Inside.spots(self: Self, list: { any }?)
	self.spilt:set(list)
end
function Inside.clean(self: Self, id: number)
	self.spilt:wipe(id, true)
end
function Inside.panel(self: Self, panel: any)
	if self.switches and panel then
		Switches.set(self.switches, panel, self.usable)
	end
end
function Inside.press(self: Self, id: string)
	if self.switches then
		Switches.press(self.switches, id)
	end
end
function Inside.locked(self: Self, on: boolean)
	if self.switches then
		Switches.lock(self.switches, on)
	end
end
local PARTY = { C.coral, C.mustard, Color3.fromRGB(104, 196, 112), Color3.fromRGB(86, 164, 226), C.rose, C.plum }
function Inside.silly(self: Self, what: string?, seconds: number?)
	local was = self.fun
	self.fun = if what then { what = what, t = 0, left = seconds or 3 } else nil
	if was and was.what == "colours" and what ~= "colours" then
		for _, l in self.tulips do
			l.k = math.max(0, l.k - 0.02) -- a small change, and the next step gives the lamp its own colour back
		end
		for _, light in self.lights do
			light.Color = WARM
		end
	elseif was and was.what == "bounce" and what ~= "bounce" then
		Benches.bounce(self.bench, nil)
	end
end
function Inside.part(self: Self, id: string, on: boolean)
	if id == "curtains" then
		self.cloth(on)
	elseif id == "lamps" then
		self.bright = if on then 1.35 else 1
	elseif id == "stairs" then
		for _, p in self.kept.corner do
			(p :: BasePart).Parent = if on then nil else self.model
		end
		-- the stairs go up through the last light on the right
		local last = self.edges[#BusPlan.LAMPS]
		if last then
			last.Parent = if on then nil else self.model
		end
	end
end
function Inside.tool(self: Self, name: string, on: boolean)
	local p = self.kept.tools[name]
	if p then
		p.Transparency = if on then 0 else 1
	end
end
function Inside.radio(self: Self, on: boolean)
	local d, l = self.cabin.dial, self.cabin.radioLight
	if d and l then
		d.Color = if on then Color3.fromRGB(230, 160, 84) else Color3.fromRGB(150, 100, 56)
		l.Brightness = if on then 1.1 else 0.35
	end
end
function Inside.drive(self: Self, speed: number, steer: number, pull: number?)
	self.speed, self.steer, self.pull = speed, steer, pull or 0
end
function Inside.hop(self: Self, k: number)
	self.bobV += 5 * k
	self.swingV += (math.random() - 0.5) * 2 * k
end

-- how bright lamp n is right now, 0 to 1
function Inside.glow(self: Self, n: number): number
	local l = self.tulips[n]
	return if l then l.k else 0
end

function Inside.step(self: Self, dt: number)
	dt = math.min(dt, 0.1)
	self.time += dt
	local t = self.time
	-- lamps
	for n, l in self.tulips do
		local want = if self.lit then l.want else 0
		local k = l.k
		if l.stutter > 0 then
			l.stutter -= dt
			k = if math.noise(t * 17, n * 3.1) > 0.02 then 1 else 0.12
			if l.stutter <= 0 then
				k = want
			end
		else
			k += (want - k) * (1 - math.exp(-dt * 14))
			if math.abs(want - k) < 0.01 then
				k = want
			end
		end
		if k ~= l.k and l.glass then
			local col = C.out:Lerp(C.burn, k)
			l.glass.Color = if self.bright > 1 then col:Lerp(Color3.fromRGB(186, 142, 92), k * 0.7) else col
			Surface.put(l.glass, if k > 0.06 then "glow" else "plain")
		end
		l.k = k
	end
	local soft = Surface.light == "soft"
	local rows = if soft then SoftLight.ROWS.power else 0.54
	local look = Surface.light .. Surface.version
	if look ~= self.look then
		self.look = look
		for row, light in self.lights do
			light.Range = if soft then SoftLight.ROWS.range else 15
			-- two of them reach the whole bus. In D no lamp may make a hard edge or a spot
			light.Shadows = (row == 2 or row == 4) and Surface.version ~= "D"
		end
		self.cab.Color = if soft then CAB else CAB_OLD
		self.cab.Range = if soft then 15 else 13
	end
	for row, light in self.lights do
		local a, b = self:glow(row * 2 - 1), self:glow(row * 2)
		local k = (a + b) / 2
		light.Brightness = rows * k * self.bright * (1 + 0.14 * self.snug)
		light.Color = WARM:Lerp(HONEY, self.snug)
		light.Enabled = k > 0.02
		-- the light leans to the side that still burns
		(light.Parent :: BasePart).Position = v3((b - a) * 3, 6.8, BusPlan.ROW_Z[row])
	end
	self.cab.Brightness = if self.lit then (if soft then 0.42 else 0.5) else 0.12
	local fun = self.fun
	if fun then
		fun.t += dt
		fun.left -= dt
		if fun.what == "colours" then
			-- only lamps that are lit: a dark one stays dark, somebody has to see that
			local beat = math.floor(fun.t * 4)
			for n, l in self.tulips do
				if l.glass and l.k > 0.5 then
					l.glass.Color = PARTY[(beat + n) % #PARTY + 1]
				end
			end
			for row, light in self.lights do
				light.Color = PARTY[(beat + row * 2) % #PARTY + 1]
			end
		elseif fun.what == "bounce" then
			Benches.bounce(self.bench, fun.t)
		end
		if fun.left <= 0 then
			self:silly(nil)
		end
	end
	-- whatever the lamp over it does: stutter, go dark, change its colour. A happy bus makes the lit ones warmer
	for n, e in self.edges do
		local l = self.tulips[n]
		if l and l.glass then
			local col = l.glass.Color:Lerp(SNUG, 0.6 * self.snug * l.k)
			if e.Color ~= col then
				e.Color = col
				Surface.put(e, if l.k > 0.06 then "glow" else "plain")
			end
		end
	end
	if self.switches then
		Switches.step(self.switches, dt, t)
	end
	-- what hangs
	local target = -self.pull * 0.4
	self.swingV += ((target - self.swing) * 30 - self.swingV * 1.3) * dt
	self.swing += self.swingV * dt
	self.bobV += (-self.bob * 90 - self.bobV * 3.4) * dt
	self.bob += self.bobV * dt
	local go = math.clamp(self.speed / 46, 0, 1)
	local rattle = 0.012 + go * 0.045
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	for _, h in self.hangs do
		local w = h.loose
		local side = h.home:VectorToObjectSpace(Vector3.zAxis)
		local turn = CFrame.fromAxisAngle(side, (self.swing + math.sin(t * 2.1 + h.phase) * rattle) * w)
		local nod = CFrame.fromAxisAngle(
			h.home:VectorToObjectSpace(Vector3.xAxis),
			(math.sin(t * 1.7 + h.phase * 2) * rattle + self.bob * 0.4) * w
		)
		table.insert(parts, h.part)
		table.insert(frames, h.home * turn * nod * h.off)
	end
	local c = self.cabin
	local shiver = go * (math.sin(t * 23) * 0.006 + math.sin(t * 31) * 0.004)
	if c.wheel then
		table.insert(parts, c.wheel.part)
		table.insert(frames, c.wheel.home * ang(0, 0, -self.steer * 1.5 + shiver) * c.wheel.off)
	end
	if c.chest then
		Toys.step(c.chest, dt, shiver, parts, frames)
	end
	if c.nib then
		table.insert(parts, c.nib.part)
		table.insert(frames, c.nib.home * ang(if self.lit then 0 else -1, 0, 0) * c.nib.off)
	end
	self.needle += (go - self.needle) * (1 - math.exp(-dt * 4))
	for i, n in c.needles do
		local k = if i == 2 then self.needle elseif i == 1 then 0.72 else 0.35 + self.needle * 0.3
		table.insert(parts, n.part)
		table.insert(frames, n.home * ang(0, 0, 2.0 - k * 4 + shiver * 8) * cf(0, if i == 2 then 0.16 else 0.12, 0))
	end
	-- washing swings to and fro when the bus brakes, and to the sides in a bend
	Rack.step(self.washing, dt, t, self.swing * 0.9, self.steer * go * 0.1 + self.swing * 0.12, self.bob, parts, frames)
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	Benches.step(self.bench, dt)
	Fittings.stepCurtains(self.drapes, dt)
	Galley.stepMachine(self.machine, t)
	Galley.stepBox(self.box, t, dt)
	self.spilt:step(dt)
end

function Inside.destroy(self: Self)
	self.model:Destroy()
end

-- for the bus of the old night game (13 wide). Nobody sees it; it goes away when the new shell is there
function Inside.build(parent: Instance): any
	return Inside.new(parent)
end

return Inside
