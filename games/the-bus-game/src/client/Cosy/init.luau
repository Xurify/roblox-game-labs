--!strict
--[[ Cosy: what makes one want to stay in the bus. Shows what Sim/Hum, Sim/Lull and Sim/Keepsakes decide; Ride hands it their news.
  local cosy = Cosy.new({ kit, bus, road, playerOf })
  cosy:everything(state)            a whole new state, also for whoever joins late
  cosy:hum(d)  cosy:lull(d)  cosy:pane(d)  cosy:keeps(list)
  cosy:clean()                      the last spot is wiped: the light is a little warmer for a while
  cosy:bye(d, fig)                  this kid is about to leave: whom it waves to, what it gives
  cosy:leaves(d, fig, points, done) -> boolean    walks it to its door with a wave on the way
  cosy.panes                        foggy windows that can be wiped now
  cosy.sketch                       the case with the pencils and everything about it (Sketch)
  cosy:step(dt, figures, state) ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Move = require(script.Parent.Ui.Move)
local Offers = require(script.Parent.Shelf.Offers)
local Night = require(script.Parent.Sounds.Night)
local Hum = require(script.Hum)
local Keeps = require(script.Keeps)
local Sketch = require(script.Sketch)

local Cosy = {}
Cosy.__index = Cosy
export type Cosy = any
local v3, cf = Vector3.new, CFrame.new
local sin, pi = math.sin, math.pi

Cosy.WAVE = 1.3 -- seconds it stands still in front of its door
Cosy.GLAD = 20 -- seconds of warmer light in a bus that has just been cleaned
Cosy.GIVE = 0.9 -- longer with something in its paw

function Cosy.new(o: any): Cosy
	local inside = o.bus and o.bus.inside
	return setmetatable({
		o = o,
		tune = Hum.new(),
		sketch = if o.sketch then Sketch.new(o) else nil,
		things = if inside and inside.model then Keeps.new(inside.model) else nil,
		panes = {} :: { [number]: boolean },
		quiet = false,
		warm = 0,
		glad = 0, -- until then the bus shines, because it is clean
		soft = 0,
		told = -1,
		byes = {} :: { [number]: any },
		gone = 0,
		flying = {} :: { any },
	}, Cosy)
end

-- ---------------------------------------------------------------- the news
function Cosy.keeps(self: Cosy, list: any)
	if self.things then
		self.things:set(list)
	end
end
local function fog(self: Cosy, n: number, k: number)
	local w = BusPlan.WINDOWS[n]
	if w and self.o.bus.fogWindow then
		(self.o.bus :: any):fogWindow(w.row, w.side, k)
	end
end
function Cosy.lull(self: Cosy, d: any)
	for n in self.panes do
		fog(self, n, 0)
	end
	self.panes = {}
	self.quiet = d.step == "on"
	if self.quiet then
		for _, n in d.panes or {} do
			self.panes[n] = true
			fog(self, n, 0.8)
		end
	end
end
function Cosy.pane(self: Cosy, d: any)
	if self.panes[d.n] then
		self.panes[d.n] = nil
		fog(self, d.n, 0)
		local w = BusPlan.WINDOWS[d.n]
		self.o.kit.sound("mess_clean", w.at.Position, 0.6)
	end
end
function Cosy.clean(self: Cosy)
	self.glad = os.clock() + Cosy.GLAD
end
function Cosy.hum(self: Cosy, d: any)
	if d.on then
		self.tune:start(d)
	else
		self.tune:stop()
	end
end
function Cosy.everything(self: Cosy, state: any)
	self.byes = {}
	self:keeps(state.keeps)
	self:lull(if state.lull then { step = "on", panes = state.lull.panes } else { step = "off" })
	self:hum(state.hum or { on = false })
end

-- ---------------------------------------------------------------- the goodbye
local function where(self: Cosy, user: (number | string)?): Vector3
	if type(user) == "string" then
		return BusPlan.FRONT_DOOR.Position + v3(0.4, 3.4, 0) -- the grown-up in the door
	end
	local p = user and self.o.playerOf(user)
	local c = p and p.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else BusPlan.DOOR.Position + v3(0, 3, 0)
end
-- out of its paw into the paws of whoever brought it, and gone: it hangs in the bus on the next trip
local function flies(self: Cosy, f: any, model: Model, user: (number | string)?)
	local from: CFrame = f.J and f.J.card or f:head()
	local copy = model:Clone()
	copy.WorldPivot = from -- its parts were moved one by one: they are there already
	copy.Parent = self.o.kit.parent
	f:card(nil) -- this destroys the model it held
	self.o.kit.sound("kid_give", from.Position)
	table.insert(self.flying, { model = copy, from = from, user = user, t = 0 })
end
function Cosy.bye(self: Cosy, d: any, fig: any)
	self.byes[d.id] = d
	-- a picture goes to whoever opens the door, a gift to the crew
	local own = d.picture
	local gift = d.gift or own and { what = "drawing", look = own.look, art = own.art, home = true }
	if not gift or not fig then
		return
	end
	d.gift = gift
	task.spawn(function()
		local model = Keeps.held(gift.what, d.kid, gift.look, gift.art)
		if not model or fig.f.gone then
			if model then
				model:Destroy()
			end
			return
		end
		d.model = model
		fig.f:card(model)
		if fig.out then
			-- somebody has walked it to its door by the hand: it gives it there
			task.wait(2.2)
			if not fig.f.gone and fig.f.cardModel == model then
				flies(self, fig.f, model, if gift.home then "home" else d.by)
			end
		end
	end)
end
function Cosy.leaves(self: Cosy, d: any, fig: any, points: { Vector3 }, done: () -> ()): boolean
	local b = self.byes[d.id]
	self.byes[d.id] = nil
	if not b then
		return false
	end
	-- brothers and sisters stand beside each other, not in each other
	self.gone = self.gone % 3 + 1
	local last = table.remove(points) :: Vector3
	-- in front of a house there is room, on the dock there is water on both sides
	local wide = if (last - BusPlan.FRONT_DOOR.Position).Magnitude < 0.1 then 2.3 else 0.8
	local at = v3(last.X - 4.4, last.Y, last.Z + (self.gone - 2) * wide)
	table.insert(points, at)
	local f = fig.f
	f:walk(points, function()
		if f.gone then
			return
		end
		f:turn(where(self, b.by))
		if b.gift then
			-- both paws are full: first it gives, then it waves
			f:queue({ kind = "wait", t = Cosy.GIVE })
			f:queue({
				kind = "call",
				call = function()
					if not f.gone and b.model and f.cardModel == b.model then
						flies(self, f, b.model, if b.gift.home then "home" else b.by)
					end
					f:wave(Cosy.WAVE)
				end,
			})
		else
			f:wave(Cosy.WAVE)
		end
		f:queue({ kind = "wait", t = Cosy.WAVE })
		f:walk({ last }, done, BusPlan.KID_RUN)
	end, BusPlan.KID_RUN)
	return true
end

-- ---------------------------------------------------------------- how they sit
-- hums: sways on the beat, ears, tail and feet go along. Beside one of the crew: leans on them
local function sits(f: any, P: any, t: number)
	if f.sketch then
		Sketch.pose(f, P, t)
		return
	end
	local q = f.snug
	if not q or f.s < 0.9 then
		return
	end
	local less = if Move.calm() then 0.35 else 1
	if q.hum > 0.01 then
		local k, a = q.hum * less, q.beat * pi
		P.tilt += sin(a) * 0.075 * k
		P.roll += sin(a) * 0.12 * k
		P.legL += math.max(0, sin(a)) * 0.34 * k
		P.legR += math.max(0, -sin(a)) * 0.34 * k
		P.droop -= (0.12 + 0.14 * sin(a * 2)) * k
		P.earUp = sin(a) * 0.3 * k
		P.flap = math.max(P.flap, 0.1 * k)
		P.pitch += 0.05 * k
		P.joy = P.joy or q.hum > 0.6 and q.beat % 16 > 11
		P.mouth, P.open = if q.beat % 1 < 0.6 then "o" else "smile", 0.22
	end
	if q.lean > 0.01 then
		P.side += q.side * 0.3 * q.lean
		P.tilt -= q.side * 0.24 * q.lean
		P.roll -= q.side * 0.34 * q.lean
		P.browUp = math.max(P.browUp, 0.25 * q.lean)
		P.shut = math.max(P.shut, 0.3 * q.lean * (0.5 + 0.5 * sin(t * 0.7 + f.n)))
	end
end

function Cosy.step(self: Cosy, dt: number, figures: { [number]: any }, state: any)
	self.tune:step(figures)
	if self.sketch then
		local used: { [number]: boolean } = {}
		if state then
			Offers.taken(state, used)
			for _, m in state.crew do
				if m.seat then
					used[m.seat] = true
				end
			end
		end
		self.sketch:step(dt, figures, used)
	end
	local taken: { [number]: boolean } = {}
	for _, m in state.crew or {} do
		if m.seat then
			taken[m.seat] = true
		end
	end
	local hums = false
	for id, fig in figures do
		local f = fig.f
		if f.pose == nil or not fig.seat then
			continue -- a stand-in
		end
		local q = f.snug
		if not q then
			q = { hum = 0, beat = 0, lean = 0, side = 1 }
			f.snug, f.sits = q, sits
		end
		local free = not fig.want and not fig.arms and not fig.up
		local beat = if free then self.tune:beat(id) else nil
		hums = hums or beat ~= nil
		q.beat = beat or q.beat + dt / 0.62
		q.hum += ((if beat then 1 else 0) - q.hum) * math.min(1, dt * 2.5)
		local beside = if fig.seat % 2 == 1 then fig.seat + 1 else fig.seat - 1
		local lean = free and taken[beside] == true
		if lean and BusPlan.SEATS[beside] then
			q.side = if f.root:PointToObjectSpace(BusPlan.SEATS[beside].at.Position).X >= 0 then 1 else -1
		end
		q.lean += ((if lean then 1 else 0) - q.lean) * math.min(1, dt * 1.6)
	end
	self.warm += ((if hums or self.quiet or os.clock() < self.glad then 1 else 0) - self.warm) * (1 - math.exp(
		-dt * 0.8
	))
	self.soft += ((if self.quiet then 1 else 0) - self.soft) * (1 - math.exp(-dt * 0.7))
	local inside = self.o.bus.inside
	if inside then
		inside.snug = if self.warm < 0.005 then 0 else self.warm
	end
	Night.soft = self.soft
	-- the rain is told in steps: every change sets eleven emitters
	local step_ = math.floor(self.soft * 8 + 0.5) / 8
	if step_ ~= self.told then
		self.told = step_
		local weather = self.o.road and self.o.road.weather
		if weather and weather.soften then
			weather:soften(1 - 0.55 * step_)
		end
	end
	for i = #self.flying, 1, -1 do
		local x = self.flying[i]
		x.t += dt / 0.55
		if x.t >= 1 then
			x.model:Destroy()
			table.remove(self.flying, i)
		else
			local k = x.t * x.t * (3 - 2 * x.t)
			local to = where(self, x.user) + v3(0, 0.4, 0)
			local p = (x.from.Position :: Vector3):Lerp(to, k) + v3(0, sin(k * pi) * 1.1, 0)
			x.model:PivotTo(cf(p) * x.from.Rotation)
		end
	end
end

return Cosy
