--!strict
--[[ Depot: who is in which bus of the yard, when it leaves and who decides. A bus is the group. No Roblox globals: the server
gives it time, says where everybody stands and does what the events tell it.

  local d = Depot.new({ knows = (a, b) -> boolean, tune = Tune.DEPOT, now })
  d:join(user, reached), d:leave(user)     into the yard and out of it
  d:stand(user, bus?) -> why?              where somebody stands now. "full" "shut" "leaving": must not be in there
  d:sit(user, seat) -> boolean             seat 0 is the wheel
  d:up(user)
  d:shut(user, on) -> boolean              for friends only. Whoever got on first
  d:drive(user, trip?) -> boolean          whoever sits at the wheel. trip: what they have chosen
  d:step(now) -> events                    { "go", bus, users, trip }   { "refused", bus }
  d:refused(bus)                           the way out did not work: everybody stays, and they can try again
  d:view() -> { { list, seats, shut, first, trip, reached, leaves?, going } }
  d:near(user) -> bus                      where somebody I know is, otherwise the first one with room
  Depot.way(o) -> "join" | "here" | "away"      Drive on the title, alone ]]
local Stages = require("./Stages")

local Depot = {}
Depot.__index = Depot

export type Bus = {
	list: { number }, -- in the order they got on
	seats: { [number]: number }, -- user -> seat
	shut: boolean,
	leaves: number?, -- everybody sits: it drives off then
	going: number?, -- on its way since then
	still: boolean, -- it was refused: it does not leave by itself again until somebody does something
}
export type Depot = {
	buses: { Bus },
	people: { [number]: { reached: number, bus: number? } },
	knows: (number, number) -> boolean,
	tune: { BUSES: number, SEATS: number, HOLD: number, GO: number },
	now: number,
	out: { { any } }, -- told with the next step
	join: (Depot, number, number) -> (),
	leave: (Depot, number) -> (),
	stand: (Depot, number, number?) -> string?,
	sit: (Depot, number, number) -> boolean,
	up: (Depot, number) -> (),
	shut: (Depot, number, boolean) -> boolean,
	drive: (Depot, number, number?) -> boolean,
	step: (Depot, number) -> { { any } },
	refused: (Depot, number) -> (),
	reached: (Depot, number) -> number,
	view: (Depot) -> { any },
	near: (Depot, number) -> number,
}

local function empty(): Bus
	return { list = {}, seats = {}, shut = false, still = false }
end

function Depot.new(env: any): Depot
	local self: Depot = setmetatable({
		buses = {},
		people = {},
		knows = env.knows,
		tune = env.tune,
		now = env.now or 0,
		out = {},
	}, Depot) :: any
	for i = 1, self.tune.BUSES do
		self.buses[i] = empty()
	end
	return self
end

-- somebody knows at least one of them. Who asks the other way round gets the same answer
local function known(self: Depot, user: number, list: { number }): boolean
	for _, other in list do
		if other ~= user and (self.knows(user, other) or self.knows(other, user)) then
			return true
		end
	end
	return false
end

local function off(self: Depot, user: number)
	local p = self.people[user]
	local b = p and p.bus and self.buses[p.bus]
	if not p or not b then
		return
	end
	table.remove(b.list, table.find(b.list, user) or #b.list + 1)
	b.seats[user] = nil
	b.leaves, b.still = nil, false
	if #b.list == 0 then
		self.buses[p.bus :: number] = empty()
	end
	p.bus = nil
end

function Depot.join(self: Depot, user: number, reached: number)
	if not self.people[user] then
		self.people[user] = { reached = math.max(1, reached), bus = nil }
	end
end
function Depot.leave(self: Depot, user: number)
	off(self, user)
	self.people[user] = nil
end

function Depot.stand(self: Depot, user: number, bus: number?): string?
	local p = self.people[user]
	if not p or p.bus == bus then
		return nil
	end
	local old = p.bus and self.buses[p.bus]
	if old and old.going then
		return nil -- on their way: nothing they do now counts
	end
	off(self, user)
	local b = bus and self.buses[bus]
	if not b then
		return nil
	end
	if b.going then
		return "leaving"
	elseif #b.list >= self.tune.SEATS then
		return "full"
	elseif b.shut and #b.list > 0 and not known(self, user, b.list) then
		return "shut"
	end
	table.insert(b.list, user)
	b.leaves, b.still = nil, false -- somebody has just got on: nobody is driven off while they look for a seat
	p.bus = bus
	return nil
end

local function mine(self: Depot, user: number): Bus?
	local p = self.people[user]
	local b = p and p.bus and self.buses[p.bus]
	return if b and not b.going then b else nil
end

function Depot.sit(self: Depot, user: number, seat: number): boolean
	local b = mine(self, user)
	if not b then
		return false
	end
	for other, s in b.seats do
		if s == seat and other ~= user then
			return false
		end
	end
	b.seats[user], b.still = seat, false
	return true
end
function Depot.up(self: Depot, user: number)
	local b = mine(self, user)
	if b then
		b.seats[user], b.leaves, b.still = nil, nil, false
	end
end
function Depot.shut(self: Depot, user: number, on: boolean): boolean
	local b = mine(self, user)
	if b and b.list[1] == user then
		b.shut = on == true
		return true
	end
	return false
end

-- the furthest stage that somebody in this bus has open
function Depot.reached(self: Depot, bus: number): number
	local most = 1
	for _, user in self.buses[bus].list do
		most = math.max(most, self.people[user].reached)
	end
	return most
end

local function go(self: Depot, bus: number, trip: number?): { any }
	local b = self.buses[bus]
	local reached = Depot.reached(self, bus)
	local furthest = Stages.LIST[Stages.furthest(reached)].trip
	local ok = false
	for i, s in Stages.LIST do
		ok = ok or (s.trip == trip and Stages.isOpen(i, reached))
	end
	b.going, b.leaves = self.now, nil
	return { "go", bus, table.clone(b.list), if ok then trip else furthest }
end
function Depot.drive(self: Depot, user: number, trip: number?): boolean
	local b = mine(self, user)
	if not b or b.seats[user] ~= 0 then
		return false
	end
	table.insert(self.out, go(self, self.people[user].bus :: number, trip))
	return true
end

function Depot.refused(self: Depot, bus: number)
	local b = self.buses[bus]
	b.going, b.leaves, b.still = nil, nil, true
end

function Depot.step(self: Depot, now: number): { { any } }
	self.now = now
	local out = self.out
	self.out = {}
	for i, b in self.buses do
		if b.going then
			if now - b.going > self.tune.GO then
				Depot.refused(self, i)
				table.insert(out, { "refused", i })
			end
			continue
		end
		local sitting = 0
		for _ in b.seats do
			sitting += 1
		end
		-- one alone is not a group yet: who wants to go alone drives
		if #b.list >= 2 and sitting == #b.list and not b.still then
			b.leaves = b.leaves or now + self.tune.HOLD
			if now >= (b.leaves :: number) then
				table.insert(out, go(self, i))
			end
		else
			b.leaves = nil
		end
	end
	return out
end

function Depot.view(self: Depot): { any }
	local out = {}
	for i, b in self.buses do
		local seats = {}
		for user, seat in b.seats do
			table.insert(seats, { user = user, seat = seat })
		end
		out[i] = {
			list = table.clone(b.list),
			seats = seats,
			shut = b.shut,
			first = b.list[1],
			reached = Depot.reached(self, i),
			leaves = b.leaves,
			going = b.going ~= nil,
		}
	end
	return out
end

function Depot.near(self: Depot, user: number): number
	local room: number? = nil
	for i, b in self.buses do
		if not b.going and #b.list < self.tune.SEATS then
			if known(self, user, b.list) then
				return i
			end
			room = room or i
		end
	end
	return room or 1
end

-- Drive on the title. free: nobody plays on this server. friend: somebody on board knows them. room: there is a seat for them.
-- A trip that is under way is never joined by a stranger
function Depot.way(o: { free: boolean, friend: boolean, room: boolean }): "join" | "here" | "away"
	if o.free then
		return "here"
	end
	return if o.friend and o.room then "join" else "away"
end

return Depot
