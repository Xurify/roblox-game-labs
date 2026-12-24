--!strict
--[[ The one house of this server: who sits where, starting a round, the clock, the end. Up to four real players, always split
over both families (a friend is your opponent), bots fill the rest. Every message goes through Sim/Post, which decides who may
know what. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Bots = require(Shared.Sim.Bots)
local House = require(Shared.Sim.House)
local Post = require(Shared.Sim.Post)
local Profile = require(Shared.Sim.Profile)
local Round = require(Shared.Sim.Round)
local Save = require(script.Parent.Save)

local Game = {}

export type Member = {
	player: Player,
	data: Profile.Data,
	saves: boolean,
	id: number?, -- person in the round
	ready: boolean, -- pressed Play or Again
	posed: number,
	budget: number, -- studs it may still move
}
export type Tell = (Player, string, any) -> ()

local STEP = 1 / 20
local members: { Member } = {}
local round: Round.Round? = nil
local seats: { Post.Seat } = {}
local owed, flowed = 0, 0
local waitTill: number? = nil -- the end was shown; the next round starts when everybody pressed Again, or then
local lastFamily: { [Player]: number } = {}
local seed = math.floor(os.clock() * 1000) % 100000
local testSeconds: number? = nil

local wire: { tell: Tell?, flow: ((Player, any) -> ())? } = {}
function Game.init(t: Tell, f: (Player, any) -> ())
	wire.tell, wire.flow = t, f
end
local function tell(p: Player, topic: string, data: any)
	local f = wire.tell
	if f then
		f(p, topic, data)
	end
end
local function flow(p: Player, data: any)
	local f = wire.flow
	if f then
		f(p, data)
	end
end

function Game.member(player: Player): Member?
	for _, m in members do
		if m.player == player then
			return m
		end
	end
	return nil
end

local function who(seat: Post.Seat): Member?
	for _, m in members do
		if m.id == seat.id then
			return m
		end
	end
	return nil
end

local function send(seat: Post.Seat, topic: string, data: any)
	local m = who(seat)
	if m then
		tell(m.player, topic, data)
	end
end

local function welcome(m: Member, r: Round.Round)
	local data = Post.start(r, m.id :: number)
	data.ends = workspace:GetServerTimeNow() + data.left
	data.best = m.data.best
	data.rounds = m.data.rounds
	data.level = m.data.level
	local extras = {}
	for _, id in { "music", "jack" } do
		if r.things[id] then
			table.insert(extras, id)
		end
	end
	data.extras = extras
	tell(m.player, "round", data)
end

local function seatOf(r: Round.Round, m: Member, id: number)
	local p = r.people[id]
	m.id = id
	m.posed = os.clock()
	m.budget = 6
	p.bot = false
	p.name = m.player.DisplayName
	p.mind = nil
	lastFamily[m.player] = p.family
	table.insert(seats, { id = id, family = p.family })
end

local function begin()
	local list: { Member } = {}
	for _, m in members do
		m.id = nil
		if m.ready then
			table.insert(list, m)
		end
	end
	if #list == 0 then
		return
	end
	waitTill = nil
	seed += 1
	-- the first one changes sides every round, friends are dealt out one by one
	local first = list[1]
	local f = Profile.family(first.data)
	if lastFamily[first.player] then
		f = 3 - lastFamily[first.player]
	end
	local extras: { [string]: boolean } = {}
	local level = 1
	for _, m in list do
		for _, id in Profile.extras(m.data.rounds) do
			extras[id] = true
		end
		level = math.max(level, m.data.level)
	end
	local people: { Round.Seat } = {}
	local place: { [number]: Member } = {}
	for side = 1, 2 do
		for i = 1, Config.Family do
			table.insert(people, {
				name = Bots.Names[side][i],
				family = side,
				bot = true,
				-- your own relatives are decent, the others are as good as the level on the screen
				skill = if #list > 1 then 0.6 elseif side == f then 0.5 else Profile.skill(level),
			})
		end
	end
	for i, m in list do
		local side = if i % 2 == 1 then f else 3 - f
		local at = (side - 1) * Config.Family + math.ceil(i / 2)
		people[at].bot = false
		people[at].name = m.player.DisplayName
		place[at] = m
	end
	local names: { string } = {}
	for id in extras do
		table.insert(names, id)
	end
	local r = Round.new({
		seed = seed * 7919,
		people = people,
		think = Bots.think,
		extras = names,
		seconds = testSeconds,
		record = true,
	})
	round = r
	seats = {}
	for at, m in place do
		seatOf(r, m, at)
	end
	for _, m in list do
		m.ready = false
		welcome(m, r)
	end
end

local function finish(r: Round.Round)
	local friends = false
	for _, seat in seats do
		friends = friends or seat.family ~= seats[1].family
	end
	for _, seat in seats do
		local m = who(seat)
		if m then
			local p = r.people[seat.id]
			local after = Profile.finish(m.data, r.winner == p.family, p.best, friends or r.winner == 0)
			if m.saves then
				Save.store(m.player.UserId, m.data)
			end
			local data = Post.over(r, seat.id)
			data.you = seat.id
			data.best = p.best
			data.after = after
			data.profile = m.data
			data.next = 3 - p.family
			tell(m.player, "over", data)
		end
		if m then
			m.id = nil
		end
	end
	seats = {}
	round = nil
	waitTill = nil
end

function Game.join(player: Player)
	local data, ok = Save.load(player.UserId)
	if not player:IsDescendantOf(game) or Game.member(player) then
		return
	end
	table.insert(members, { player = player, data = data, saves = ok, id = nil, ready = false, posed = 0, budget = 0 })
	tell(player, "hello", { profile = data, tester = game:GetService("RunService"):IsStudio() })
end

function Game.leave(player: Player)
	local m = Game.member(player)
	if not m then
		return
	end
	table.remove(members, table.find(members, m))
	lastFamily[player] = nil
	local r = round
	if r and m.id then
		local p = r.people[m.id]
		if p.carry then
			p.used = -9
			Round.use(r, p.id, p.carry) -- lets go of it
		end
		p.bot = true
		p.mind = nil
		p.name = Bots.Names[p.family][(m.id - 1) % Config.Family + 1]
		for i, s in seats do
			if s.id == m.id then
				table.remove(seats, i)
				break
			end
		end
	end
	if m.saves then
		Save.store(player.UserId, m.data)
	end
	if #seats == 0 then
		round = nil -- nobody watches
	end
end

function Game.play(m: Member)
	if m.id then
		return
	end
	m.ready = true
	local r = round
	if r and not r.over then
		-- into the running round, on the side with fewer real players
		local count = { 0, 0 }
		for _, s in seats do
			count[s.family] += 1
		end
		local side = if count[1] <= count[2] then 1 else 2
		for _, p in r.people do
			if p.family == side and p.bot and not p.out then
				m.ready = false
				seatOf(r, m, p.id)
				welcome(m, r)
				return
			end
		end
		return
	end
	for _, o in members do
		if not o.ready then
			waitTill = waitTill or os.clock() + 6
			tell(m.player, "wait", {})
			return
		end
	end
	begin()
end

function Game.pose(m: Member, ci: number, x: number, z: number, yaw: number, pitch: number)
	local r = round
	if not r or not m.id then
		return
	end
	local p = r.people[m.id]
	local c = House.list[ci]
	if not c or p.out or p.cell == "porch" then
		return
	end
	local t = os.clock()
	local dt = math.clamp(t - m.posed, 0.001, 1.5)
	m.posed = t
	-- up to a second and a half of walking may arrive at once: with less, one hiccup of the server threw everybody back
	m.budget = math.min(m.budget + Config.Walk * 1.3 * dt, Config.Walk * 1.6)
	local d = math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2)
	local fine = d <= m.budget and House.inside(c.id, x, z, 0.8)
	if fine and c.id ~= p.cell then
		fine = false
		for _, w in House.cells[p.cell].ways do
			if w.to == c.id and w.walk and not (w.door and r.shut(w.door)) then
				fine = true
			end
		end
	end
	if not fine then
		tell(m.player, "place", { cell = p.cell, x = p.x, z = p.z, yaw = p.yaw, out = false, seconds = 0 })
		return
	end
	m.budget -= d
	Round.pose(r, m.id, c.id, x, z, yaw % (2 * math.pi), math.clamp(pitch, -1.5, 1.5), dt)
end

function Game.use(m: Member, thing: string)
	local r = round
	if r and m.id then
		Round.use(r, m.id, thing)
	end
end

function Game.bump(m: Member, door: string)
	local r = round
	local s, p = r and r.things[door], r and m.id and r.people[m.id]
	if r and m.id and s and p and (s.x - p.x) ^ 2 + (s.z - p.z) ^ 2 < 50 then
		Round.bump(r, m.id, door)
	end
end

function Game.lantern(m: Member, on: boolean)
	local r = round
	if r and m.id then
		Round.lantern(r, m.id, on)
	end
end

function Game.step(dt: number)
	if waitTill and not round and os.clock() > (waitTill :: number) then
		begin()
	end
	local r = round
	if not r then
		return
	end
	owed = math.min(owed + dt, 0.4)
	while owed >= STEP and not r.over do
		owed -= STEP
		Round.step(r, STEP)
	end
	Post.events(r, Round.drain(r), seats, send)
	flowed += dt
	if flowed > 1 / 14 and not r.over then
		flowed = 0
		for _, seat in seats do
			local m = who(seat)
			if m then
				flow(m.player, Post.flow(r, seat))
			end
		end
	end
	if r.over then
		finish(r)
	end
end

-- ------------------------------------------------------------------------------------------------ tester panel, Studio only
function Game.test(m: Member, what: string, value: any)
	local r = round
	local me = r and m.id and r.people[m.id]
	if what == "rounds" and type(value) == "number" then
		m.data.rounds = value
		tell(m.player, "hello", { profile = m.data, tester = true })
	elseif what == "forget" then
		Save.forget(m.player.UserId)
		m.data = Profile.new()
		tell(m.player, "hello", { profile = m.data, tester = true })
	elseif what == "rejoin" then
		-- save, forget what is in memory, load again
		Save.store(m.player.UserId, m.data)
		m.data = Profile.read((Save.load(m.player.UserId)))
		tell(m.player, "hello", { profile = m.data, tester = true })
	elseif what == "level" and type(value) == "number" then
		m.data.level = math.clamp(math.floor(value), 1, Config.Levels)
		tell(m.player, "hello", { profile = m.data, tester = true })
	elseif what == "seconds" and type(value) == "number" then
		testSeconds = value
	elseif r and me then
		if what == "end" then
			r.seconds = r.t + (tonumber(value) or 5)
			tell(m.player, "clock", { ends = workspace:GetServerTimeNow() + r.seconds - r.t })
		elseif what == "scareme" or what == "scarethem" then
			-- a real strong fright through the real rules: somebody stands in front of the best thing nearby
			Round.force(r, me, what == "scareme", tonumber(value))
		elseif what == "guest" then
			-- one of the others comes to where you are
			for _, p in r.people do
				if p.family ~= me.family and p.bot and not p.out then
					local mind: any = p.mind
					if mind then
						mind.mode, mind.at = "roam", 1
						mind.path = House.path(p.cell, p.x, p.z, me.cell, me.x, me.z)
						Round.lantern(r, p.id, true)
						break
					end
				end
			end
		elseif what == "allout" then
			for _, p in r.people do
				if p.family ~= me.family then
					Round.force(r, p, true, 100, true)
				end
			end
		end
	end
end

return Game
