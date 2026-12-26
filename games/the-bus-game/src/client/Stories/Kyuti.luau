--!strict
--[[ Kyuti: what you see of Nika's family, of the aliens and of Greta (docs/kyuti-story.md; the rules: Shared/Sim/Kyuti). A part of
client/Stories, which hands everything on; `self` is its tale. The kids of these steps are passengers, so their figures belong to Ride:
o.rider(kid) finds them, and `takes` borrows one that has just got off.
  Kyuti.new(self)                      Kyuti.sync(self)  everything from the beginning
  Kyuti.begin(self, d, now)            a step begins, or somebody has just joined it
  Kyuti.hear(self, d)                  the other news of it
  Kyuti.ends(self)                     the step is over
  Kyuti.wreck(self, d)                 trip 20: the ship over the road
  Kyuti.takes(self, kid, f, way, done) -> boolean     it stays outside a little; done() lets it go in
  Kyuti.who(self, by) -> figure or place?
  Kyuti.offers(self, add, item)  Kyuti.step(self, dt, speed) ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Rules = require(ReplicatedStorage.Shared.Sim.Stories)
local Names = require(ReplicatedStorage.Shared.Sim.Kyuti)
local Ship = require(script.Parent.Ship)
local Things = require(script.Parent.Things)

local Kyuti = {}
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin = math.pi, math.sin
local SPOTS: { [string]: any } = Rules.spots(BusPlan)
local WHO: { [string]: string } = Names.WHO
local JAR = BusPlan.CANDY_JAR.Position
-- the walkie-talkie on the board under the windscreen, through which somebody calls on trip 20
local CALL = JAR + v3(-1.4, 0, 0.1)
local HOVER = v3(5, 10, -76) -- where the ship waits on trip 20: beside the road, over the spot where they go up (Places/Spots/Wreck)
local PATH = 330 -- studs in front of the bus where something that stands on the road comes into sight

local warned: { [string]: boolean } = {}
local function call(part: any, name: string, ...: any): any
	local f = part and part[name]
	if type(f) ~= "function" then
		return nil
	end
	local ok, back = pcall(f, part, ...)
	if not ok and not warned[name .. tostring(back)] then
		warned[name .. tostring(back)] = true
		warn("[Kyuti] " .. name .. ": " .. tostring(back))
	end
	return if ok then back else nil
end
local function ease(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end

function Kyuti.new(self: any)
	self.ky = {
		things = {} :: { [string]: any },
		taken = {} :: { [string]: any },
		run = 0,
		ship = nil,
		scene = nil,
		hold = nil,
	}
end

-- ---------------------------------------------------------------- things and the ship
local function drop(self: any, name: string)
	local m = self.ky.things[name]
	self.ky.things[name] = nil
	if m and m ~= true then
		m:Destroy()
	end
end
-- puts a thing there as soon as it is carved. at: a place, or a function that knows it every frame
local function show(self: any, name: string, what: string, at: any)
	drop(self, name)
	local ky = self.ky
	local run = ky.run
	ky.things[name] = true
	task.spawn(function()
		local m = Things.get(what)
		if not m then
			ky.things[name] = nil
			return
		elseif ky.run ~= run or ky.things[name] ~= true then
			m:Destroy()
			return
		end
		local to = if type(at) == "function" then (at :: any)() else at
		m:PivotTo(to or cf(0, -200, 0))
		m.Parent = self.kit.parent
		ky.things[name] = m
		ky.at = ky.at or {}
		ky.at[name] = if type(at) == "function" then at else nil
	end)
end
local function shipHere(self: any, at: CFrame, scale: number?): any
	local ky = self.ky
	if ky.ship then
		ky.ship.scale = scale or 1
		return ky.ship
	end
	local run = ky.run
	local ship = Ship.new(self.kit.parent)
	if not ship then
		return nil
	elseif run ~= ky.run or ky.ship then
		ship:destroy()
		return ky.ship
	end
	ship.scale = scale or 1
	ship:place(at)
	ky.ship = ship
	return ship
end
local function shipGone(self: any)
	local ky = self.ky
	if ky.ship then
		ky.ship:destroy()
		ky.ship = nil
	end
end
local function rider(self: any, name: string): any
	return self.o.rider(WHO[name])
end
local function seat(self: any, name: string): number?
	for _, r in if self.state then self.state.riders or {} else {} do
		if r.rider.kid == WHO[name] then
			return r.seat
		end
	end
	return nil
end
-- on the lap of a kid
local function lap(self: any, name: string, off: CFrame?): () -> CFrame?
	return function()
		local n = seat(self, name)
		local s = n and BusPlan.SEATS[n]
		return if s then s.at * (off or cf(0, 0.75, -1.35)) else nil
	end
end

-- how Nika holds it: open paws, held out towards whoever wants her to give it back, or close to her scarf
local function holds(self: any)
	local state = self.state
	local lean: number = math.clamp((state.lean or 0) / 2, -1, 1)
	local n = seat(self, "nika")
	local side = 0
	if n then
		local beside = BusPlan.SEATS[if n % 2 == 1 then n + 1 else n - 1].at.Position
		side = math.sign(BusPlan.SEATS[n].at:PointToObjectSpace(beside).X)
	end
	call(rider(self, "nika"), "walkie", "hands", true, lean, side)
end

-- ---------------------------------------------------------------- the scenes. Each gets the time since it began, dt and the speed
-- begin(self, scene, now), step(self, scene, t, dt, speed), ends(self, scene): all optional
local SCENE: { [string]: any } = {}

SCENE.nika1 = {
	begin = function(self: any)
		holds(self)
		call(rider(self, "nika"), "crackle")
	end,
	ends = function(self: any)
		call(rider(self, "nika"), "walkie", nil)
	end,
}
SCENE.nika2, SCENE.nika3 = SCENE.nika1, SCENE.nika1
-- the fork at Apple Hill: a sign and a lane that goes off to the left
SCENE.nika4 = {
	begin = function(self: any, s: any, now: boolean)
		if s.part == "on" then
			return
		end
		s.way = if now then -110 else -190
		show(self, "sign", "farmsign", function()
			return cf(-16, BusPlan.GROUND, s.way) * ang(0, 0.12, 0)
		end)
		holds(self)
	end,
	step = function(self: any, s: any, t: number, dt: number, speed: number)
		if s.way then
			-- it waits for the answer: far away it comes slower, so that it stands beside the bus when she has said it
			s.way += speed * dt * (if s.way < -70 then 0.82 else 1)
		end
		if s.part == "on" then
			if not s.said and t > 0.3 then
				s.said = true
				call(rider(self, "nika"), "walkie", "hands", true, -0.3)
			end
			if not s.loud and t > 2.2 then
				s.loud = true
				call(rider(self, "elfi"), "huff")
			elseif not s.up and t > 3.9 then
				s.up = true
				call(rider(self, "josie"), "huff")
			elseif not s.stops and t > 6.2 then
				-- she stops in the middle of the word
				s.stops = true
				call(rider(self, "elfi"), "want", "scared")
			end
		end
	end,
	ends = function(self: any)
		call(rider(self, "elfi"), "want", nil)
		call(rider(self, "nika"), "walkie", nil)
	end,
}
-- at the farm: Nika comes out with it, Elfi holds it up, Josie puts an arm round her
SCENE.nika4farm = {
	begin = function(self: any, s: any, now: boolean)
		local elfi, josie = self.ky.taken.elfi, self.ky.taken.josie
		local nika = rider(self, "nika")
		if nika and not now then
			call(nika, "walkie", "carry", true)
			s.nika = nika
			call(
				nika,
				"walk",
				{ v3(0, 0, BusPlan.IN.Z + 2), BusPlan.IN, BusPlan.STEP_OUT.Position + v3(1.5, 0, 1) },
				nil,
				17
			)
		end
		if elfi then
			task.delay(0.8, function()
				call(nika, "walkie", nil)
				call(elfi.f, "walkie", "hands", true, 1)
				call(elfi.f, "proud")
				self.kit.sound("signs_paw", SPOTS.dock)
			end)
		end
		if josie and elfi then
			task.delay(2.6, function()
				call(josie.f, "pat", elfi.f, 3)
			end)
			task.delay(4.6, function()
				-- she says nothing. Her thumb is on the label
				call(elfi.f, "walkie", "hands", true, -1)
			end)
		end
	end,
	ends = function(self: any, s: any)
		local n = seat(self, "nika")
		if s.nika and n then
			local way = BusPlan.way(n)
			call(s.nika, "walk", way, function()
				call(s.nika, "sit", BusPlan.SEATS[n].at)
			end, 17)
		end
	end,
}
-- the storm. It crackles, and somebody hums the school song
SCENE.nika5 = {
	begin = function(self: any, s: any, now: boolean)
		if not now then
			self.kit.sound("thunder_far")
		end
		local nika = rider(self, "nika")
		call(nika, "walkie", "hands", true, 0)
		call(nika, "hums", "cow")
		s.nika = nika
	end,
	step = function(self: any, s: any, t: number)
		local elfi = seat(self, "elfi")
		if not s.up and t > 2.4 and elfi and s.nika then
			-- she walks up the aisle and holds it to Elfi's ear
			s.up = true
			local at = BusPlan.SEATS[elfi].at.Position
			local side = if at.X > 0 then 1.1 else -1.1
			call(s.nika, "walkie", "carry", true)
			call(s.nika, "walk", { v3(side, 0, at.Z + 1), v3(side, 0, at.Z - 0.8) }, function()
				call(rider(self, "elfi"), "walkie", "ear", true)
				call(s.nika, "walkie", nil)
				call(rider(self, "elfi"), "hums", "cow")
			end, 14)
		elseif not s.back and t > 9.4 then
			s.back = true
			SCENE.nika4farm.ends(self, s)
			call(rider(self, "elfi"), "walkie", nil)
		end
	end,
	ends = function(self: any, s: any)
		if s.up and not s.back then
			SCENE.nika4farm.ends(self, s)
		end
		call(rider(self, "elfi"), "walkie", nil)
		call(rider(self, "nika"), "walkie", nil)
	end,
}
-- the same at the farm: both of them stand on the window sill, and one hums
SCENE.nika5back = {
	begin = function(self: any, _: any, now: boolean)
		local place = self.o.here()
		local at: Vector3 = if place and place.sill
			then (place.sill :: any)(place)
			else BusPlan.FRONT_DOOR.Position + v3(0, 3, 8)
		if not now then
			self.kit.sound("thunder_far")
		end
		local folk = self.kit.folk
		folk.humAt(at, "cow")
		local elfi = self.ky.taken.elfi
		if elfi then
			task.delay(1.2, function()
				call(elfi.f, "turn", at)
			end)
			task.delay(3.4, function()
				call(elfi.f, "want", "scared")
			end)
		end
	end,
	ends = function(self: any)
		local elfi = self.ky.taken.elfi
		call(elfi and elfi.f, "want", nil)
	end,
}
SCENE.nika6 = {
	begin = function(self: any)
		call(rider(self, "nika"), "walkie", "carry", true)
	end,
	step = function(self: any, s: any, t: number)
		if not s.paw and t > 7 then
			-- all the answer there is: Josie takes her paw
			s.paw = true
			call(rider(self, "elfi"), "paws", 4)
			call(rider(self, "josie"), "paws", 4)
		end
	end,
	ends = function(self: any)
		call(rider(self, "nika"), "walkie", nil)
	end,
}
SCENE.nika6back = {
	begin = function(self: any)
		call(rider(self, "elfi"), "walkie", "hands", true, 1)
	end,
	step = function(self: any, s: any, t: number)
		if not s.gave and t > 2.2 then
			s.gave = true
			call(rider(self, "elfi"), "walkie", nil)
			call(rider(self, "nika"), "walkie", "hands", true, -0.6)
			call(rider(self, "nika"), "crackle")
			self.kit.sound("signs_paw", JAR)
		elseif not s.paw and t > 6.4 then
			s.paw = true
			call(rider(self, "josie"), "wave", 2)
		end
	end,
	ends = SCENE.nika6.ends,
}

-- ---------------------------------------------------------------- Lana
SCENE.lana1 = {
	begin = function(self: any)
		local lana = self.ky.taken.lana
		call(lana and lana.f, "talk", 2)
	end,
}
-- a dark house at the side of the road
SCENE.lana2 = {
	begin = function(self: any, s: any, now: boolean)
		s.way = if now then -160 else -PATH
		show(self, "house", "darkhouse", function()
			return cf(44, BusPlan.GROUND, s.way) * ang(0, -pi / 2 + 0.5, 0)
		end)
	end,
	step = function(self: any, s: any, t: number, dt: number, speed: number)
		s.way += speed * dt * (if s.way < -110 then 0.9 else 1)
		if not s.looks and t > 1 then
			s.looks = true
			local lana = rider(self, "lana")
			call(lana, "want", "scared")
		end
		if s.way > -40 and not s.past then
			s.past = true
			call(rider(self, "lana"), "want", nil)
		end
	end,
	ends = function(self: any)
		call(rider(self, "lana"), "want", nil)
	end,
}
SCENE.lana3 = {
	begin = function(self: any, _: any, now: boolean)
		show(self, "bowl", "bowl_crack", lap(self, "lana"))
		if not now then
			self.kit.sound("clink", JAR)
			self.kit.sound("signs_tear", JAR)
		end
		call(rider(self, "lana"), "huff")
	end,
}
SCENE.lana4 = {
	begin = function(self: any)
		show(self, "sheet", "family", lap(self, "lana", cf(0, 1.1, -1.7) * ang(-0.5, 0, 0)))
	end,
}
-- she gets off for a moment, with a lamp in her paws
SCENE.lana5 = {
	begin = function(self: any, s: any, now: boolean)
		local lana = rider(self, "lana")
		s.lana = lana
		if not now then
			local to: Vector3 = SPOTS.dark
			call(lana, "walk", {
				v3(0, 0, BusPlan.IN.Z + 2),
				BusPlan.IN,
				BusPlan.STEP_OUT.Position,
				v3(BusPlan.STEP_OUT.Position.X + 4, BusPlan.GROUND, (BusPlan.STEP_OUT.Position.Z + to.Z) / 2),
				to,
			}, function()
				call(lana, "turn", to + v3(6, 0, 0))
			end, 17)
		end
		show(self, "lamp", "doorlamp", function()
			local at = lana and lana.root
			return if typeof(at) == "CFrame" then at * cf(0.7, 1.9, -0.9) else nil
		end)
	end,
	ends = function(self: any, s: any)
		local n = seat(self, "lana")
		if n and s.lana then
			local way = BusPlan.way(n)
			local points = { BusPlan.STEP_OUT.Position }
			for _, p in way do
				table.insert(points, p)
			end
			call(s.lana, "walk", points, function()
				call(s.lana, "sit", BusPlan.SEATS[n].at)
			end, 20)
		end
	end,
}

-- ---------------------------------------------------------------- Greta
SCENE.greta1 = {
	begin = function(self: any)
		show(self, "proof", "proof", function()
			local n = seat(self, "greta")
			local at = n and BusPlan.SEATS[n].at.Position
			-- in the aisle beside her
			return if at then cf(if at.X > 0 then 1.2 else -1.2, 0.02, at.Z - 1.2) else nil
		end)
	end,
}
SCENE.greta2 = {
	begin = function(self: any, s: any)
		s.ship = shipHere(self, cf(-26, 44, -170), 1.4)
	end,
	step = function(self: any, s: any, _: number, dt: number)
		local dark = self.state.lit == false or s.answered
		if s.ship then
			-- it comes nearer as soon as it is dark, and waits
			s.near = (s.near or 0) + ((if dark then 1 else 0) - (s.near or 0)) * (1 - math.exp(-dt * 1.8))
			local k = ease(s.near)
			s.ship:place(cf(v3(-26, 38, -170):Lerp(v3(-6, 6.4, -88), k)) * ang(0, pi, 0))
		end
	end,
	ends = function(self: any)
		shipGone(self)
	end,
}
SCENE.greta3 = {
	begin = function(self: any)
		show(self, "sheet", "ship", lap(self, "greta", cf(0, 1.1, -1.7) * ang(-0.5, 0, 0)))
	end,
}

-- ---------------------------------------------------------------- the sky. Always in front, close, lit and long enough
SCENE.sky1 = {
	begin = function(self: any, s: any, now: boolean)
		s.began = now
		show(self, "moon", "moon", cf(34, 62, -300))
		show(self, "light", "moon", function()
			local t = s.t or 0
			local k = ease(t / 1.6)
			-- comes out behind the cloud, keeps up with the bus, and is gone in the end
			local at = v3(-34, 34 + 10 * k, -215) + v3(sin(t * 0.8) * 5, sin(t * 1.3) * 3, 0)
			if t > 6.6 then
				local fast = (t - 6.6) * 1.9
				at += v3(-120 * fast ^ 3, 90 * fast ^ 2, -160 * fast ^ 2)
			end
			return cf(at)
		end)
	end,
	step = function(self: any, s: any, t: number)
		if t > 6.6 and not s.off then
			s.off = true
			self.kit.sound("wreck_flies")
		end
	end,
}
SCENE.sky2 = {
	begin = function(self: any, s: any)
		s.ship = shipHere(self, cf(-34, 22, -118), 1.35)
		show(self, "bale", "bale", function()
			local t = s.t or 0
			local up = ease((t - 0.8) / 2) * (1 - ease((t - 5.4) / 1.8))
			return cf(-34 + t * 0.5, 3.4 + 9 * up, -118 + t * 3)
				* ang(0, 0.5 + t * 1.5 * math.min(1, up * 3), sin(t * 2) * 0.1 * up)
		end)
	end,
	step = function(_: any, s: any, t: number)
		if s.ship then
			local away = math.max(0, t - 8)
			s.ship:place(
				cf(-34 + t * 0.5 - away * 30, 21.5 + away * away * 40, -118 + t * 3 - away * 60) * ang(0, pi - 0.3, 0)
			)
			s.ship:beam(if t > 0.5 and t < 7.4 then 20 else nil)
		end
	end,
}
-- it stands over the road like a car that waits. The bus passes under it, and it says thank you
SCENE.sky3 = {
	begin = function(self: any, s: any, now: boolean)
		s.way = if now then -140 else -PATH
		s.ship = shipHere(self, cf(-2, 9, s.way), 2.3)
	end,
	step = function(self: any, s: any, _: number, dt: number, speed: number)
		s.way += speed * dt * (if s.way < -230 then 1 elseif s.way < -90 then 0.6 else 1)
		if s.ship then
			-- low enough to be seen through the windscreen; then it lifts itself, so that the bus can pass
			s.ship:place(cf(-2, 9 + 20 * ease((s.way + 130) / 85), s.way) * ang(0, pi, 0))
			if not s.blinks and s.way > -215 then
				s.blinks = true
				s.ship:blink(3)
				self.kit.sound("lamp_on", v3(0, 20, -40))
			end
		end
	end,
}
SCENE.sky4 = {
	begin = function(self: any, s: any)
		s.ship = shipHere(self, cf(-60, 40, -120), 1.25)
	end,
	step = function(self: any, s: any, t: number)
		if not s.ship then
			return
		end
		local k = ease(t / 2.2)
		local away = math.max(0, t - 7.4)
		local at = v3(-60, 40, -120):Lerp(v3(-10, 3.6, -54), k) + v3(-away * 26, away * away * 34, -away * 40)
		-- it looks at the bus
		s.ship:place(CFrame.lookAt(at, v3(BusPlan.DRIVER.Position.X, at.Y, BusPlan.DRIVER.Position.Z)))
		if not s.waves and t > 2.4 then
			s.waves = true
			s.ship:wave(3.8)
			self.kit.sound("lamp_on", at)
		end
	end,
}
-- the school yard, a moment before the line comes: somebody is set down at its end, and its cap is put straight
SCENE.sky5 = {
	begin = function(self: any, s: any, now: boolean)
		local at = BusPlan.LINE_FROM + v3(12, 0, 4)
		s.at = at
		s.ship = shipHere(self, cf(at + v3(0, 24, 0)), 1.1)
		task.spawn(function()
			local ok, f = pcall(self.kit.folk.new, self.kit.parent, "mouse", 66, { home = "lantern" })
			if not ok or not f then
				return
			elseif self.ky.scene ~= s then
				f:destroy()
				return
			end
			s.f = f
			call(f, "place", cf(at + v3(0, if now then 0 else 14, 0)) * ang(0, pi / 2, 0))
		end)
	end,
	step = function(self: any, s: any, t: number, dt: number)
		local down = ease((t - 0.4) / 2.4)
		if s.ship then
			local away = math.max(0, t - 4.2)
			s.ship:place(cf(s.at + v3(0, 22 + away * away * 26, 0)) * ang(0, pi, 0))
			s.ship:beam(if t < 4 then 20 else nil)
		end
		if s.f then
			call(s.f, "place", cf(s.at + v3(0, 14 * (1 - down), 0)) * ang(0, pi / 2 + (1 - down) * 3, 0))
			call(s.f, "step", dt)
			if t > 3.4 and not s.hello then
				s.hello = true
				call(s.f, "nod")
				call(s.f, "wave", 2)
				self.kit.sound("signs_paw", s.at)
			end
		end
	end,
	ends = function(_: any, s: any)
		if s.f then
			s.f:destroy()
			s.f = nil
		end
	end,
}
-- Benno. He is a guest who has ridden along (client/Stories, `guests`), and now he walks to his door
SCENE.benno1 = {
	begin = function(self: any)
		local elfi = self.ky.taken.elfi
		call(elfi and elfi.f, "cheer")
	end,
}

-- ---------------------------------------------------------------- what happened
local DID: { [string]: (any, any) -> () } = {}
function DID.clasp(self: any)
	self.kit.sound("clink", SPOTS.dock)
	call(self.ky.taken.lana and self.ky.taken.lana.f, "proud")
end
function DID.tape(self: any)
	self.kit.sound("signs_tape", JAR)
	show(self, "bowl", "bowl_tape", lap(self, "lana"))
	call(rider(self, "lana"), "cheer")
end
function DID.hang(self: any)
	self.kit.sound("signs_tape", JAR)
	drop(self, "sheet")
	call(rider(self, "lana"), "proud")
end
function DID.lamp(self: any)
	local place = self.o.here()
	drop(self, "lamp")
	call(place, "lightUp")
	self.kit.sound("places_bolt", SPOTS.dark)
	local s = self.ky.scene
	call(s and s.lana, "cheer")
end
function DID.slow(self: any)
	call(rider(self, "lana"), "want", nil)
	call(rider(self, "lana"), "wave", 2)
end
function DID.proof(self: any)
	drop(self, "proof")
	self.kit.sound("signs_paw", JAR)
	call(rider(self, "greta"), "proud")
end
function DID.dark(self: any)
	local s = self.ky.scene
	if s and s.ship then
		s.answered = true
		s.ship:blink(3)
		s.ship:wave(3)
		self.kit.sound("lamp_on", v3(-7, 21, -60))
	end
	call(rider(self, "greta"), "cheer")
end
function DID.drawing(self: any)
	show(self, "sheet", "notebook", lap(self, "greta", cf(0, 1.1, -1.7) * ang(-0.5, 0, 0)))
end

-- When it crackles, the clumsiest one in the box at the back hums along, into his paw. Nobody says who that is. He is already
-- caught, so it gives nobody away
local function hums(self: any)
	local state = self.state
	if (state.boxed or 0) > 0 and (state.stories.benno or 0) == 0 and not state.helper and not state.aboard then
		local folk = self.kit.folk
		local at = BusPlan.LOST_BOX.Position + v3(0, 1.4, 0)
		task.delay(1.4, function()
			self.kit.sound("box_giggle", at, 0.4)
			folk.humAt(at, "cow")
		end)
	end
end

local function key(d: any): string
	return d.id .. d.n .. (if d.part == "farm" then "farm" elseif d.back then "back" else "")
end
function Kyuti.begin(self: any, d: any, now: boolean)
	local ky = self.ky
	Kyuti.ends(self)
	local s: any = { key = key(d), t = 0, part = d.part }
	ky.scene = s
	local scene = SCENE[s.key]
	if scene and scene.begin then
		-- what has to be carved first may wait
		task.spawn(scene.begin, self, s, now)
	end
	if d.id == "nika" and d.n <= 3 or s.key == "nika5" then
		hums(self)
	end
end
function Kyuti.hear(self: any, d: any)
	local ky = self.ky
	if d.step == "lean" then
		holds(self)
		self.kit.sound("signs_paw", JAR, 0.6)
	elseif d.step == "did" then
		if DID[d.how] then
			DID[d.how](self, d)
		end
	elseif d.step == "part" and ky.scene then
		ky.scene.part, ky.scene.t = d.part, 0
	elseif d.step == "tell" and d.to == "marge" then
		local shop = self.o.shop()
		call(shop and shop.marge, if d.cocoa then "nod" else "talk", 2)
		if d.cocoa then
			self.kit.sound("mug_fill", SPOTS.marge)
		end
	end
end
function Kyuti.ends(self: any)
	local ky = self.ky
	local s = ky.scene
	ky.scene = nil
	if not s then
		return
	end
	local scene: any = SCENE[s.key]
	if scene and scene.ends then
		(scene.ends :: any)(self, s)
	end
	for name in table.clone(ky.things) :: { [string]: any } do
		drop(self, name)
	end
	ky.at = {}
	if not ky.lands then
		shipGone(self)
	end
	for name, x in table.clone(ky.taken) :: { [string]: any } do
		ky.taken[name] = nil
		x.done()
	end
end
function Kyuti.sync(self: any)
	local ky = self.ky
	ky.run += 1
	ky.taken = {} -- their figures are gone with everything else
	Kyuti.ends(self)
	ky.lands, ky.hold = nil, nil
	shipGone(self)
	-- the ship is seen only for some seconds: it has to be there by then
	local next_ = self.state.tale
	if next_ and (next_.id == "sky" or next_.id == "greta" and next_.n == 2) or self.state.wreck then
		task.spawn(Ship.load)
	end
	local names = if next_
		then ({
			sky1 = { "moon" },
			sky2 = { "bale" },
			lana2 = { "darkhouse" },
			lana3 = { "bowl_crack", "bowl_tape" },
			lana4 = { "family" },
			lana5 = { "doorlamp" },
			nika4 = { "farmsign" },
			greta1 = { "proof" },
			greta3 = { "ship", "notebook" },
		} :: { [string]: { string } })[next_.id .. next_.n]
		else nil
	task.spawn(function()
		for _, name in names or {} do
			local m = Things.get(name)
			if m then
				m:Destroy()
			end
		end
	end)
end

-- A kid who has just got off stands beside the way for a moment instead of going in
local PLACES: { [string]: { [string]: { any } } } = {
	lana1 = { lana = { SPOTS.dock, 0.5 } },
	nika4 = { elfi = { SPOTS.dock + v3(-2, 0, 0), 0.2 }, josie = { SPOTS.dock + v3(0.4, 0, 2), -0.2 } },
	nika5 = { elfi = { SPOTS.dock, 0 } },
	benno1 = { elfi = { SPOTS.dock, 0 } },
}
function Kyuti.takes(self: any, kid: string, f: any, way: { Vector3 }, done: () -> ()): boolean
	local state = self.state
	local tale = state and (state.tale or state.story)
	local place = self.o.here()
	local list = tale and PLACES[tale.id .. tale.n]
	if not list or (state.stories[tale.id] or 0) >= tale.n or not place or not place.stop then
		return false
	elseif tale.id == "nika" and state.choice ~= "back" then
		return false
	end
	local home = if tale.id == "lana" then Names.LAKE else Names.FARM
	for name, at in list do
		if WHO[name] == kid and place.stop.home == home then
			local points = table.clone(way)
			points[#points] = at[1]
			self.ky.taken[name] = { f = f, done = done, since = self.t }
			call(f, "walk", points, function()
				call(f, "turn", v3(0, at[1].Y, at[1].Z + at[2] * 10))
			end, BusPlan.KID_RUN)
			return true
		end
	end
	return false
end

function Kyuti.wreck(self: any, d: any)
	local ky = self.ky
	if d.step == "choose" then
		-- it comes down over the road, in full view, and waits
		ky.lands = { t = 0 }
		task.spawn(function()
			shipHere(self, cf(-30, 90, -160), 1.5)
		end)
		self.kit.sound("lamp_on", v3(0, 20, -60))
	elseif d.step == "chosen" and ky.lands then
		ky.lands.how = d.how
		if ky.ship then
			ky.ship:wave(6)
			ky.ship:blink(3)
		end
	elseif (d.step == "flies" or d.step == "gone") and ky.lands and not ky.lands.off then
		ky.lands.off = 0
		self.kit.sound("wreck_flies", v3(0, 20, -60))
	end
end

-- ---------------------------------------------------------------- who speaks, and what one can do
function Kyuti.who(self: any, by: string): any
	local taken = self.ky.taken[by]
	if taken then
		return taken.f
	elseif by == "benno" then
		local p = self.people.guest1
		return if p then p.f else SPOTS.door + v3(0, 4, 0)
	elseif WHO[by] then
		return rider(self, by) or BusPlan.FRONT_DOOR.Position + v3(0, 4.4, 0)
	elseif by == "someone" then
		return self.o.someone() or BusPlan.IN + v3(0, 4, 4)
	elseif by == "walkie" then
		return CALL + v3(0, 1, 0)
	elseif by == "june" then
		return SPOTS.june + v3(0, 5, 0)
	elseif by == "marge" then
		local shop = self.o.shop()
		return if self.state.phase == "workshop" and shop and shop.marge then shop.marge else "radio"
	elseif by == "boss" then
		return self.o.visitor("boss") or "radio"
	end
	return nil
end
local ICON: { [string]: string } = {
	clasp = "story_clasp",
	tape = "story_tape",
	hang = "story_hang",
	lamp = "story_lamp",
	proof = "story_proof",
	drawing = "story_drawing",
}
local NEAR: { [string]: string } = { tape = "lana", hang = "lana", proof = "greta", drawing = "greta" }
function Kyuti.offers(self: any, add: (string, any, string, any?) -> (), item: string?)
	local state = self.state
	local ask = state.story and state.story.ask
	if ask == "talk" then
		local n = seat(self, "nika")
		local mine = self.o.seat()
		if not n then
			return
		end
		local beside = if n % 2 == 1 then n + 1 else n - 1
		if mine == beside then
			-- on her two paws: the left one gives, the right one keeps
			local at: CFrame = BusPlan.SEATS[n].at
			for i, how in { "give", "keep" } do
				local x = if i == 1 then -0.55 else 0.55
				add(
					"story:" .. how,
					(at * cf(x, 1.1, -1.5)).Position,
					if how == "give" then "story_back" else "story_keep",
					{ range = 9, near = 0.4 }
				)
			end
		elseif not mine and not item then
			local f = rider(self, "nika")
			add("seat:" .. beside, BusPlan.SEATS[beside].at.Position + v3(0, 0.5, 0), "sit_comfort", {
				range = 9,
				near = 0.16,
				rim = f and f.model,
			})
		end
	elseif ask and ICON[ask] and (not item or ask == "clasp") then
		local n = NEAR[ask] and seat(self, NEAR[ask])
		local f = NEAR[ask] and rider(self, NEAR[ask]) or self.ky.taken.lana and self.ky.taken.lana.f
		local at: Vector3 = if n
			then BusPlan.SEATS[n].at.Position + v3(0, 1.2, 0)
			elseif ask == "clasp" then SPOTS.dock + v3(0, 2.6, 0)
			else SPOTS.dark + v3(0, 3.4, 0)
		add("story:" .. ask, at, ICON[ask], { range = 11, near = 0.16, rim = f and f.model })
	end
	-- somebody who might want to hear what you have all seen
	if state.saw then
		local boss = self.o.visitor("boss")
		if state.phase == "workshop" then
			add("story:tell", SPOTS.marge + v3(3, 8, -4), "story_tell", { range = 17, near = 0.12 })
		elseif boss and boss.root then
			add(
				"story:tell",
				boss.root.Position + v3(0, 4, 0),
				"story_tell",
				{ range = 9, near = 0.12, rim = boss.model }
			)
		elseif state.phase == "trouble" and state.work and state.work.id == "petrol" then
			add("story:tell", SPOTS.june + v3(0, 3.4, 0), "story_tell", { range = 11, near = 0.1 })
		end
	end
end

-- ---------------------------------------------------------------- every frame
function Kyuti.step(self: any, dt: number, speed: number)
	local ky, state = self.ky, self.state
	local s = ky.scene
	if s then
		s.t += dt
		local scene = SCENE[s.key]
		if scene and scene.step then
			local ok, why = pcall(scene.step, self, s, s.t, dt, speed)
			if not ok and not warned[s.key] then
				warned[s.key] = true
				warn("[Kyuti] " .. s.key .. ": " .. tostring(why))
			end
		end
	end
	for name, at in ky.at or {} do
		local m = ky.things[name]
		if m and m ~= true then
			local to = at()
			if to then
				m:PivotTo(to)
			end
		end
	end
	local lands = ky.lands
	if lands then
		lands.t += dt
		if lands.off then
			lands.off += dt
		end
		local k = ease(lands.t / 3)
		local off = lands.off or 0
		local at = v3(-30, 90, -160):Lerp(HOVER, k) + v3(-off * 8, off * off * 5, -off * off * 8)
		if ky.ship then
			ky.ship:place(cf(at) * ang(0, pi, 0))
			ky.ship:beam(if lands.how == Rules.SHIP and off == 0 then 11.5 else nil)
		end
		if off > 7 or state.phase ~= "stop" and state.phase ~= "over" then
			ky.lands = nil
			shipGone(self)
		end
	end
	if ky.ship then
		ky.ship:step(dt)
	end
	-- the morning after trip 20: a round burned ring in the grass. "Kids," says the boss
	if self.o.trip() == Rules.LAST + 1 and state.leg == 1 and state.phase == "road" then
		if not ky.ring then
			ky.ring = { way = -190 }
			show(self, "burned", "burned", function()
				return cf(34, BusPlan.GROUND + 0.1, ky.ring.way)
			end)
		end
		ky.ring.way += speed * dt
	elseif ky.ring then
		ky.ring = nil
		drop(self, "burned")
	end
	-- whoever was borrowed and is not needed after all goes in
	for name, x in table.clone(ky.taken) :: { [string]: any } do
		if not s and self.t - x.since > 7 or state.phase == "road" then
			ky.taken[name] = nil
			x.done()
		end
	end
	-- she has it out already one stop before: so one can see that she would like company
	local tale = state.tale
	local waits = tale ~= nil
		and tale.id == "nika"
		and tale.n <= 3
		and (state.stories.nika or 0) < tale.n
		and state.story == nil
		and tale.leg ~= nil
		and state.leg == tale.leg - 1
	if waits ~= (ky.hold == true) then
		ky.hold = waits
		if waits then
			holds(self)
		elseif not state.story then
			call(rider(self, "nika"), "walkie", nil)
		end
	end
end

return Kyuti
