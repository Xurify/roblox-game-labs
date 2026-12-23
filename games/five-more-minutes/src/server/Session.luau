--!strict
-- One bedroom and its dream: up to four people, one clock. Moves everybody through home, fall, dream, wake, home.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Place = require(Shared.Place)
local Bots = require(Shared.Sim.Bots)
local Dream = require(Shared.Sim.Dream)
local Land = require(Shared.Sim.Land)
local Profile = require(Shared.Sim.Profile)
local Rng = require(Shared.Sim.Rng)
local Things = require(Shared.Sim.Things)
local Save = require(script.Parent.Save)

local deps = { Config = Config, Things = Things, Land = Land, Rng = Rng, Dream = Dream }

local Session = {}
Session.__index = Session

export type Phase = "home" | "fall" | "dream" | "wake"
export type Member = {
	player: Player,
	id: number,
	slot: number,
	data: Profile.Data,
	canSave: boolean,
	phase: Phase,
	till: number,
	ready: boolean,
	x: number,
	z: number,
	budget: number, -- studs this person may still move before we stop believing it
	seat: number, -- counts up; an old promise to move the body is dropped
	empty: boolean, -- the last night ended with empty hands
}
type Fields = {
	origin: Vector3,
	tell: (Player, string, any) -> (),
	members: { Member },
	alarm: number,
	deadline: number?, -- everybody falls asleep then
	dream: Dream.Dream?,
	began: number,
	owed: number,
	sent: number,
}
export type Session = typeof(setmetatable({} :: Fields, Session))

local STEP = 1 / 20
local MODES = { drift = 0, come = 1, tuck = 2 }
local count = 0 -- so that two dreams in one second are not the same

local function now(): number
	return workspace:GetServerTimeNow()
end

function Session.new(group: number, tell: (Player, string, any) -> ()): Session
	return setmetatable(
		{
			origin = Place.origin(group),
			tell = tell,
			members = {} :: { Member },
			alarm = Config.AlarmMin,
			deadline = nil,
			dream = nil,
			began = 0,
			owed = 0,
			sent = 0,
		} :: Fields,
		Session
	)
end

function Session.all(self: Session, topic: string, data: any)
	for _, m in self.members do
		self.tell(m.player, topic, data)
	end
end

function Session.member(self: Session, player: Player): Member?
	for _, m in self.members do
		if m.player == player then
			return m
		end
	end
	return nil
end

function Session.people(self: Session)
	local list = {}
	for _, m in self.members do
		table.insert(list, {
			id = m.id,
			name = m.player.DisplayName,
			slot = m.slot,
			phase = m.phase,
			ready = m.ready,
			nights = m.data.nights,
			things = m.data.things,
			guest = m.data.guest,
		})
	end
	self:all("people", { alarm = self.alarm, till = self.deadline, list = list })
end

-- ---------------------------------------------------------------- bodies
local function rootOf(m: Member): BasePart?
	local c = m.player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- The client draws the way itself, so the body follows a moment later and nobody sees it jump.
function Session.put(self: Session, m: Member, cf: CFrame, later: number, loose: boolean?)
	m.seat += 1
	local seat = m.seat
	local root = rootOf(m)
	if root then
		root.Anchored = true
	end
	local function go()
		local r = rootOf(m)
		if m.seat == seat and r then
			r.CFrame = cf + self.origin
			r.AssemblyLinearVelocity = Vector3.zero
			if loose then
				r.Anchored = false
				pcall(function()
					r:SetNetworkOwner(m.player)
				end)
			end
		end
	end
	if later > 0 then
		task.delay(later, go)
	else
		go()
	end
end

function Session.ground(self: Session, x: number, z: number): number
	local d = self.dream
	return if d then Land.height(d.land, x, z, math.max(0, now() - self.began)) else 0
end

-- ---------------------------------------------------------------- people
local function bySlot(a: Member, b: Member): boolean
	return a.slot < b.slot
end

function Session.join(self: Session, player: Player, data: Profile.Data, canSave: boolean)
	local slot = 1
	for _, m in self.members do
		if m.slot == slot then
			slot += 1
		end
	end
	local m: Member = {
		player = player,
		id = player.UserId,
		slot = math.min(slot, Config.Players),
		data = data,
		canSave = canSave,
		phase = "home",
		till = 0,
		ready = false,
		x = 0,
		z = 0,
		budget = 0,
		seat = 0,
		empty = false,
	}
	if #self.members == 0 then
		self.alarm = data.set
	end
	table.insert(self.members, m)
	table.sort(self.members, bySlot)
	player.CharacterAdded:Connect(function(c)
		local r = c:WaitForChild("HumanoidRootPart", 10)
		local h = c:FindFirstChildOfClass("Humanoid")
		if h then
			h.Died:Once(function()
				task.wait(0.5)
				if self:member(player) == m then
					player:LoadCharacterAsync()
				end
			end)
		end
		if r and self:member(player) == m then
			if m.phase == "dream" then
				self:put(m, CFrame.new(m.x, self:ground(m.x, m.z) + 3, m.z), 0, true)
			else
				self:put(m, Place.seat(m.slot), 0)
			end
		end
	end)
	self.tell(player, "hello", {
		origin = self.origin,
		slot = m.slot,
		profile = data,
		alarm = self.alarm,
		tester = RunService:IsStudio(),
	})
	local d = self.dream
	if d then
		self.tell(player, "dream", { seed = d.land.seed, began = self.began, alarm = d.alarm, guests = d.guests })
		self:layer(player)
	end
	self:people()
	player:LoadCharacterAsync()
end

function Session.leave(self: Session, player: Player)
	for i, m in self.members do
		if m.player == player then
			table.remove(self.members, i)
			local d = self.dream
			if d then
				d:remove(m.id)
			end
			if m.canSave then
				Save.store(m.id, m.data)
			end
			break
		end
	end
	self:people()
end

function Session.phase(self: Session, m: Member, phase: Phase, length: number, more: any?)
	m.phase = phase
	m.ready = false
	m.till = now() + length
	for _, o in self.members do
		local data: any = { id = m.id, phase = phase, from = now(), till = m.till }
		if o == m and more then
			for k, v in more do
				data[k] = v
			end
		end
		self.tell(o.player, "phase", data)
	end
end

-- ---------------------------------------------------------------- the evening
function Session.turn(self: Session, _m: Member, seconds: any)
	local s = Config.alarm(seconds)
	if s and not self.dream and s ~= self.alarm then
		self.alarm = s
		self:people()
	end
end

function Session.sleep(self: Session, m: Member)
	if m.phase ~= "home" then
		return
	end
	if self.dream then
		self:down(m, Config.FallAgain) -- the others dream already
		self:people()
		return
	end
	m.ready = not m.ready
	local ready = 0
	for _, o in self.members do
		ready += if o.ready then 1 else 0
	end
	self.deadline = if ready > 0 then (self.deadline or now() + Config.Wait) else nil
	if ready >= #self.members then
		self:begin()
	else
		self:people()
	end
end

-- Any key on the way: the rest of it goes by in a second. Down only alone; with friends everybody lands together.
function Session.hurry(self: Session, m: Member)
	local till = now() + Config.Skip
	if m.till <= till + 0.2 or not (m.phase == "wake" or m.phase == "fall" and #self.members == 1) then
		return
	end
	m.till = till
	if m.phase == "fall" and self.dream then
		self.began = till
		self:all("dream", { seed = self.dream.land.seed, began = till, alarm = self.alarm, guests = self.dream.guests })
	end
	self:all("skip", { id = m.id, till = till })
end

function Session.begin(self: Session)
	self.deadline = nil
	local guests, first, empty = 0, true, true
	for _, m in self.members do
		guests += if m.data.guest then 1 else 0
		first = first and m.data.nights == 0
		empty = empty and m.empty
	end
	count += 1
	local seed = (os.time() * 7 + count * 7919) % 1000003
	local d = Dream.new(deps, { seed = seed, alarm = self.alarm, guests = guests, first = first })
	self.dream = d
	local length = if first then Config.FallFirst elseif empty then Config.FallAgain else Config.Fall
	self.began = now() + length
	self.owed = 0
	self:all("dream", { seed = seed, began = self.began, alarm = self.alarm, guests = guests })
	d.log = {}
	self:layer()
	for _, m in self.members do
		if m.phase == "home" then
			self:down(m, length, first)
		end
	end
	self:people()
end

function Session.down(self: Session, m: Member, length: number, first: boolean?)
	local bed = Place.Beds[m.slot]
	m.x, m.z = bed.X, bed.Z
	self:phase(m, "fall", length, { first = first })
	self:put(m, Place.lying(m.slot, 0), 0.4)
end

function Session.up(self: Session, m: Member, kind: string?, guest: boolean, left: number?)
	m.empty = kind == nil
	local d = self.dream
	local r = Profile.wake(m.data, if d then d.alarm else self.alarm, kind, guest, Things.LIGHT, left)
	if m.canSave then
		Save.store(m.id, m.data)
	end
	self:phase(m, "wake", if kind then Config.Wake else Config.WakeEmpty, { result = r, profile = m.data })
	self:put(m, Place.seat(m.slot), 0.4)
end

-- ---------------------------------------------------------------- the dream
local function wire(t: Dream.Lying)
	return { iid = t.iid, id = t.id, x = t.x, z = t.z, by = t.by, tucker = t.tucker, till = t.till }
end

function Session.layer(self: Session, only: Player?)
	local d = self.dream
	if not d then
		return
	end
	local things: { any }, folds: { any } = {}, {}
	for _, t in d.things do
		table.insert(things, wire(t))
	end
	for i, f in d.folds do
		folds[i] = { x = f.x, z = f.z, yaw = f.yaw, flat = f.left <= 0 }
	end
	local data = { layer = d.layer, things = things, folds = folds }
	if only then
		self.tell(only, "layer", data)
	else
		self:all("layer", data)
	end
end

function Session.use(self: Session, m: Member, want: any)
	local d = self.dream
	if d and m.phase == "dream" then
		-- no slack for putting down: with it, a thing just out of reach would be taken instead
		d:use(m.id, if want == "put" then 0 else Config.ReachSlack, if type(want) == "string" then want else nil)
		self:hear(d)
	end
end

function Session.hear(self: Session, d: Dream.Dream)
	local log = d.log
	d.log = {}
	self:report(d, log)
end

function Session.report(self: Session, d: Dream.Dream, log: { Dream.Event })
	for _, e in log do
		if e.what == "layer" then
			self:layer()
		elseif e.what == "thing" or e.what == "early" then
			self:all(e.what, wire(e.thing))
		elseif e.what == "caught" then
			local length = if #d:free() == 0 then Config.TuckTime else Config.Rescue
			self:all("caught", { id = e.id, tucker = e.tucker, till = now() + length })
		elseif e.what == "out" then
			for _, m in self.members do
				if m.id == e.id then
					self:up(m, nil, false, e.left)
				end
			end
			self:people()
		elseif e.what ~= "over" then
			self:all(e.what, e)
		end
	end
end

function Session.over(self: Session, d: Dream.Dream)
	local results = d:results()
	for _, m in self.members do
		if m.phase == "dream" then
			local r = results[m.id]
			self:up(m, r and r.kind, r ~= nil and r.guest, nil)
		elseif m.phase == "fall" then -- the alarm rang on the way down
			self:up(m, nil, false, 0)
		end
	end
	self.dream = nil
	self:people()
end

function Session.step(self: Session, dt: number)
	local t = now()
	if self.deadline and t >= self.deadline then
		self:begin()
	end
	local d = self.dream
	for _, m in self.members do
		if m.phase == "fall" and t >= m.till and d then
			m.budget = 12
			self:phase(m, "dream", 0)
			self:put(m, Place.landed(m.slot, self:ground(m.x, m.z)), 0, true)
			d:add(m.id, m.x, m.z)
			self:people()
		elseif m.phase == "wake" and t >= m.till then
			self:phase(m, "home", 0)
			self:people()
		end
	end
	if not d or t < self.began then
		return
	end
	d.coming = 0
	for _, m in self.members do
		d.coming += if m.phase == "fall" then 1 else 0
	end
	self.owed = math.min(self.owed + dt, 0.5)
	for _ = 1, math.floor(self.owed / STEP) do
		self.owed -= STEP
		for _, m in self.members do
			if m.phase == "dream" and d.people[m.id] then
				self:watch(m, d)
			end
		end
		self:report(d, d:step(STEP))
		if d.over then
			self:over(d)
			return
		end
	end
	if t - self.sent > 0.095 then
		self.sent = t
		local flat = table.create(#d.tuckers * 5 + 1, 0)
		flat[1] = t
		for i, k in d.tuckers do
			local o = (i - 1) * 5
			flat[o + 2], flat[o + 3], flat[o + 4] = k.x, k.z, k.yaw
			flat[o + 5] = if d.t < k.rest then 3 else MODES[k.mode]
			flat[o + 6] = k.who or 0
		end
		self:all("tuckers", flat)
	end
end

-- Takes over where the client says the body is, if a body can be there.
function Session.watch(self: Session, m: Member, d: Dream.Dream)
	local root = rootOf(m)
	local p = d.people[m.id]
	if not root or root.Anchored or p.caught then
		d:move(m.id, m.x, m.z, false, STEP)
		return
	end
	local at = root.Position - self.origin
	m.budget = math.min(m.budget + d:fastest(p) * 1.3 * STEP, 14)
	local go = math.sqrt((at.X - m.x) ^ 2 + (at.Z - m.z) ^ 2)
	if go > m.budget or go ~= go then
		self.tell(m.player, "back", { x = m.x, z = m.z })
		d:move(m.id, m.x, m.z, false, STEP)
		return
	end
	m.budget -= go
	m.x, m.z = at.X, at.Z
	local up = at.Y - self:ground(at.X, at.Z)
	d:move(m.id, m.x, m.z, up > 5.2, STEP)
end

-- ---------------------------------------------------------------- Studio only
function Session.skip(self: Session, d: Dream.Dream, to: number)
	local by = to - d.t
	if by > 0 then
		d.t += by
		self.began -= by
		self:all("dream", { seed = d.land.seed, began = self.began, alarm = d.alarm, guests = d.guests })
		for _, p in d.people do
			p.safe = math.max(p.safe, d.t + 2)
			if p.caught then
				p.caught.at += by
			end
		end
	end
end

function Session.test(self: Session, m: Member, what: any, value: any)
	local d = self.dream
	local p = d and d.people[m.id]
	if what == "layer" and d then
		self:skip(d, math.min(d.layer * Config.Layer - 0.3, d.alarm - 0.3))
	elseif what == "ring" and d then
		self:skip(d, d.alarm - Config.Ring - 0.5)
	elseif what == "hold" and d and p and Things.by[value] then
		d:lay(value, p.x, p.z)
		d:use(m.id)
		self:hear(d)
	elseif what == "caught" and d and p then
		p.safe, p.hidden = 0, nil
		d.tuckers[1].x, d.tuckers[1].z, d.tuckers[1].rest = p.x + 3, p.z, 0
	elseif what == "come" and d and p then -- one of them, 40 studs away, has heard you
		local k = d.tuckers[1]
		k.x, k.z, k.gx, k.gz, k.mode, k.rest = p.x + 28, p.z - 28, p.x, p.z, "come", 0
	elseif what == "fold" and d and p and d.folds[1] then -- under the first fold
		local f = d.folds[1]
		m.x, m.z = f.x, f.z
		d:move(m.id, f.x, f.z, false, STEP)
		self:put(m, CFrame.new(f.x, self:ground(f.x, f.z) + 3.2, f.z), 0, true)
	elseif what == "odds" then
		for _, alarm in { 30, 90, 180 } do
			local home = 0
			for seed = 1, 60 do
				home += if Bots.play(deps, { seed = seed, alarm = alarm, kind = "careful" }).home then 1 else 0
			end
			print(string.format("careful, %s: %d of 60 come home", Config.clock(alarm), home))
		end
	else
		if what == "guest" then
			m.data.guest = value == true
		elseif what == "give" and Things.by[value] then
			m.data.things[value] = (m.data.things[value] or 0) + 1
		elseif what == "all" then
			for _, t in Things.list do
				m.data.things[t.id] = m.data.things[t.id] or 1
			end
		elseif what == "best" then
			m.data.best = Config.alarm(value) or 0
		elseif what == "rejoin" then
			Save.store(m.id, m.data)
			m.data = Save.load(m.id)
		elseif what == "forget" then
			Save.forget(m.id)
			m.data = Profile.new()
			self.alarm = m.data.set
		else
			return
		end
		self.tell(m.player, "profile", m.data)
		self:people()
	end
end

return Session
