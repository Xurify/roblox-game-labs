--!strict
-- Runs one evening after the other for everybody in this server, with the rules from Shared/Sim. The client moves its own
-- body and reports it; the server checks that no step was impossible and decides everything else.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared.Config)
local Contract = require(Shared.Contract)
local Profile = require(Shared.Sim.Profile)
local Rng = require(Shared.Sim.Rng)
local Room = require(Shared.Sim.Room)
local Round = require(Shared.Sim.Round)
local Size = require(Shared.Sim.Size)
local Town = require(Shared.Sim.Town)
local Save = require(script.Parent.Save)

local function remote(class: string, name: string): any
	local r = Instance.new(class)
	r.Name = name
	r.Parent = ReplicatedStorage
	return r
end
local Ask: RemoteEvent = remote("RemoteEvent", "Ask")
local Tell: RemoteEvent = remote("RemoteEvent", "Tell")
local Move: UnreliableRemoteEvent = remote("UnreliableRemoteEvent", "Move")
local State: UnreliableRemoteEvent = remote("UnreliableRemoteEvent", "State")

type Seat = {
	player: Player,
	data: Profile.Data,
	worth: { string }, -- what they may keep for next time
	safe: boolean, -- the profile was read, so it may be written
	ready: boolean,
	again: boolean,
	asks: number, -- in this second
	since: number,
	hold: number, -- when the next preparation may be finished
	yaw: number,
	flags: number,
	moved: number, -- os.clock of the last move
	left: number, -- studs they may still go right now, see Round.fair
	told: boolean, -- has seen the result
}
local seats: { [number]: Seat } = {}
local round: Round.Round? = nil
local seed = math.floor(os.clock() * 1000) % 100000 + 1
local waitAgain = 0 -- seconds since the first player pressed Again
local AGAIN = 20 -- so long the others may look at what they brought

local function townOf(s: Seat): Contract.Town
	return {
		things = s.data.things,
		count = Profile.count(s.data),
		bulbs = s.data.bulbs,
		rounds = s.data.rounds,
		kept = s.data.kept,
	}
end

local function hello(s: Seat)
	local r = round
	if not r then
		return
	end
	local people, items, done, kept, bulbs = {}, {}, {}, {}, {}
	for _, id in r.order do
		local p = r.players[id]
		local q = Players:GetPlayerByUserId(id)
		table.insert(people, {
			id = id,
			name = if q then q.DisplayName else "",
			born = p.born,
			late = p.late,
			first = p.first,
			x = p.x,
			z = p.z,
			drunk = p.drunk,
			town = p.town,
			inHand = p.inHand,
		})
	end
	for _, it in r.items do
		table.insert(
			items,
			{ uid = it.uid, what = it.what, state = it.state, x = it.x, y = it.y, z = it.z, size = it.size, by = it.by }
		)
	end
	for k, v in r.done do
		if v and k ~= "flap" then
			table.insert(done, k)
		end
	end
	for k in r.kept do
		table.insert(kept, k)
	end
	for i in r.bulbs do
		table.insert(bulbs, i)
	end
	local h: Contract.Hello = {
		kind = "hello",
		seed = r.seed,
		t = r.t,
		close = r.close,
		players = people,
		items = items,
		tools = r.tools,
		done = done,
		kept = kept,
		gone = r.gone,
		bulbs = bulbs,
		vacStart = r.vacStart,
		town = townOf(s),
	}
	Tell:FireClient(s.player, h)
end

local function start()
	seed += 1
	local ids = {}
	for id, s in seats do
		if s.ready then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	if #ids == 0 then
		round = nil
		return
	end
	local rng = Rng.new(seed)
	local first = seats[ids[1]].data
	local shelf = Town.shelf(first.things, Profile.count(first), function()
		return rng:next()
	end, 4)
	local kept: { string } = {}
	for _, id in ids do
		local k = seats[id].data.kept
		if k and not table.find(kept, k) then
			table.insert(kept, k)
		end
	end
	-- the cat is kind to beginners, as kind as the newest player needs it. In a first evening the wagon is already on
	-- the train, so one switch is a whole way
	local soft = 0
	for _, id in ids do
		soft = math.max(soft, 1 - 0.5 * math.min(2, seats[id].data.rounds))
	end
	if soft == 1 and not table.find(kept, "wagon") then
		table.insert(kept, "wagon")
	end
	-- the way that brought them home last time is closed tonight, or every evening would be the same
	local r = Round.new(seed, shelf, kept, first.tired)
	Round.kind(r, soft)
	round = r
	waitAgain = 0
	local slow = if #ids > 1 then rng:int(1, #ids) else 0
	for i, id in ids do
		Round.join(r, id, if i == slow then Round.Late else 0)
		local s = seats[id]
		s.again, s.told, s.moved, s.left = false, false, 0, math.huge
	end
	for _, id in ids do
		hello(seats[id])
	end
end

local function store(s: Seat)
	if s.safe then
		Save.store(s.player.UserId, s.data)
	end
end

-- what a player sees at the end. The thing goes into the town here, once.
local function finish(r: Round.Round, id: number)
	local s, p = seats[id], r.players[id]
	if not s or not p or s.told then
		return
	end
	s.told = true
	local d = s.data
	local worth = Profile.evening(d, p.got, p.bulbs, p.did, p.via)
	s.worth = worth
	local lost, far = nil, 0
	if not p.got then
		lost, far = Round.missing(r, id)
	end
	local nxt: string? = nil
	local n = Profile.count(d)
	if p.got then
		for _, t in Town.Things do
			if t.from == n and not nxt then
				nxt = t.id -- on the shelf for the first time next evening
			end
		end
	end
	store(s)
	local result: Contract.Result = {
		kind = "result",
		got = p.got,
		count = n,
		bulbs = p.bulbs,
		did = worth,
		kept = d.kept,
		lost = lost,
		far = math.floor(far / 32 * 100 + 0.5),
		next = nxt,
		seconds = math.floor(r.t),
	}
	Tell:FireClient(s.player, result)
	Tell:FireClient(s.player, { kind = "townnow", town = townOf(s) })
end

local function join(player: Player)
	if seats[player.UserId] then
		return
	end
	local data, ok = Save.load(player.UserId)
	if not player.Parent then
		return
	end
	seats[player.UserId] = {
		player = player,
		data = data,
		worth = {},
		safe = ok,
		ready = false,
		again = false,
		asks = 0,
		since = 0,
		hold = 0,
		yaw = 0,
		flags = 0,
		moved = 0,
		left = math.huge,
		told = false,
	}
end
Players.PlayerAdded:Connect(join)
for _, p in Players:GetPlayers() do
	task.spawn(join, p)
end
Players.PlayerRemoving:Connect(function(player)
	local s = seats[player.UserId]
	seats[player.UserId] = nil
	if s then
		store(s)
	end
	if round then
		Round.leave(round, player.UserId)
	end
end)

local VERBS = {
	take = true,
	tool = true,
	prep = true,
	pet = true,
	lift = true,
	set = true,
	put = true,
	drink = true,
}

local function tester(s: Seat, what: any, arg: any)
	if not RunService:IsStudio() then
		return
	end
	local r = round
	local p = r and r.players[s.player.UserId]
	if what == "size" and p and r and type(arg) == "number" then
		-- jump to the second at which you are this small
		local t = 0
		while Size.at(t) > arg + 0.01 and t < 300 do
			t += 0.25
		end
		if not p.first then
			Round.start(r, p)
		end
		p.born, p.late = r.t - t, 0
		Tell:FireClient(s.player, { kind = "born", id = p.id, born = p.born, late = 0 })
	elseif what == "prep" and r and type(arg) == "string" and Room.PrepOf[arg] and not r.done[arg] then
		r.done[arg] = true
		if p then
			table.insert(p.did, arg)
		end
		local tool = Room.PrepOf[arg].tool
		if tool then
			r.tools[tool].used = true
		end
		table.insert(r.out, { kind = "prep", id = s.player.UserId, prep = arg })
	elseif what == "give" and p and r then
		for _, it in r.items do
			if it.state ~= "held" and it.state ~= "town" and not p.hold then
				it.state, it.by, it.size, p.hold = "held", p.id, p.h, it
				table.insert(r.out, { kind = "take", id = p.id, uid = it.uid })
			end
		end
	elseif what == "door" and p and r then
		-- to the little door, or right before it
		p.x, p.y, p.z = 440, 0, 150
		Tell:FireClient(s.player, { kind = "back", x = p.x, y = p.y, z = p.z })
	elseif what == "town" and type(arg) == "number" then
		s.data.things = {}
		for i = 1, arg do
			local id = Town.Things[(i - 1) % #Town.Things + 1].id
			s.data.things[id] = (s.data.things[id] or 0) + 1
		end
		store(s)
		Tell:FireClient(s.player, { kind = "townnow", town = townOf(s) })
	elseif what == "cat" and r then
		r.cat.state, r.cat.left = "wake", 0.1
	elseif what == "late" and r then
		if p and not r.begun then -- nobody has taken anything yet: until then the door does not close
			Round.start(r, p)
			Tell:FireClient(s.player, { kind = "born", id = p.id, born = p.born, late = 0 })
		end
		r.t = math.max(r.t, r.close - 8)
	elseif what == "reset" then
		s.data = Profile.new()
		Save.forget(s.player.UserId)
		Tell:FireClient(s.player, { kind = "townnow", town = townOf(s) })
	elseif what == "rejoin" then
		-- as if you left and came back: written, forgotten, read again
		store(s)
		s.data = Save.load(s.player.UserId)
		Tell:FireClient(s.player, { kind = "townnow", town = townOf(s) })
	elseif what == "new" then
		start()
	end
end

Ask.OnServerEvent:Connect(function(player, what: any, a: any, b: any)
	local s = seats[player.UserId]
	if not s or type(what) ~= "string" then
		return
	end
	local now = os.clock()
	if now - s.since > 1 then
		s.since, s.asks = now, 0
	end
	s.asks += 1
	if s.asks > 15 then
		return
	end
	local id = player.UserId
	if what == "ready" then
		if s.ready then
			return
		end
		s.ready = true
		local r = round
		if r and not r.over then
			Round.late(r, id)
			for _, other in r.order do
				hello(seats[other])
			end
		elseif r and #r.order > 0 then
			-- the others are looking at what they brought: nobody is torn out of that
			s.again = true
			waitAgain = math.max(waitAgain, AGAIN - 8)
		else
			start()
		end
		return
	elseif what == "tester" then
		tester(s, a, b)
		return
	end
	local r = round
	if not r or not r.players[id] then
		return
	end
	if what == "act" and type(a) == "string" and VERBS[a] then
		if b ~= nil and type(b) ~= "number" and type(b) ~= "string" then
			return
		end
		if a == "prep" then
			-- holding the key takes time; nobody finishes two in a moment
			if type(b) ~= "string" or not Room.PrepOf[b] or now < s.hold then
				return
			end
			if Round.act(r, id, a, b) then
				s.hold = now + 0.35
			end
		else
			Round.act(r, id, a, b)
		end
	elseif what == "hop" then
		Round.hop(r, id)
	elseif what == "bump" then
		Round.bump(r, id)
	elseif what == "keep" and s.told and type(a) == "string" then
		if table.find(s.worth, a) then
			s.data.kept = a
			store(s)
		end
	elseif what == "again" and s.told then
		s.again = true
	end
end)

Move.OnServerEvent:Connect(function(player, x: any, y: any, z: any, vx: any, vz: any, yaw: any, flags: any)
	local s, r = seats[player.UserId], round
	local p = r and r.players[player.UserId]
	if not s or not r or not p or p.inHand then
		return
	end
	for _, n in { x, y, z, vx, vz, yaw, flags } :: { any } do
		if type(n) ~= "number" or n ~= n or math.abs(n) > 5000 then
			return
		end
	end
	local now = os.clock()
	local d = math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2)
	local fair, left = Round.fair(p, s.left, d, math.clamp(now - s.moved, 0, 1))
	s.left = left
	if s.moved > 0 and not fair then
		p.bad += 1
		if p.bad < 6 then
			Tell:FireClient(player, { kind = "back", x = p.x, y = p.y, z = p.z })
			s.moved = now
			return
		end
	end
	p.bad = 0
	s.moved, s.yaw, s.flags = now, yaw, flags
	Round.moved(r, player.UserId, x, y, z, vx, vz, flags % 2 == 1)
end)

local states: { [string]: number } = {}
for i, n in Contract.CatStates do
	states[n] = i
end
local acc, send = 0, 0
RunService.Heartbeat:Connect(function(dt)
	local r = round
	if not r then
		return
	end
	acc = math.min(acc + dt, 0.25)
	while acc >= 1 / 30 do
		acc -= 1 / 30
		Round.tick(r, 1 / 30)
	end
	if #r.out > 0 then
		local out = r.out
		r.out = {}
		for _, id in r.order do
			local s = seats[id]
			if s then
				for _, e in out do
					Tell:FireClient(s.player, e)
				end
			end
		end
		for _, e in out do
			if e.kind == "town" then
				finish(r, e.id)
			elseif e.kind == "over" then
				for _, id in table.clone(r.order) do
					finish(r, id)
				end
			end
		end
	end
	send += dt
	if send >= 1 / Contract.Rate then
		send = 0
		local people = {}
		for _, id in r.order do
			local p, s = r.players[id], seats[id]
			if s then
				table.insert(people, { id, p.x, p.y, p.z, s.yaw, p.h, s.flags })
			end
		end
		local c, tr = r.cat, r.train
		local snap: Contract.Snap = {
			seed = r.seed,
			t = r.t,
			cat = { c.x, c.y, c.z, c.yaw, states[c.state], c.notice, c.left, c.ax, c.az },
			target = c.target or 0,
			train = { tr.s, tr.v, tr.wait, tr.goal or -1 },
			people = people,
			flap = r.done.flap == true,
		}
		State:FireAllClients(snap)
	end
	-- the next evening begins when everybody wants it, or 20 seconds after the first one does (8 for somebody new)
	if r.over then
		local want, all = false, true
		for _, s in seats do
			if s.ready then
				want = want or s.again
				all = all and s.again
			end
		end
		if want then
			waitAgain += dt
		end
		if want and (all or waitAgain > AGAIN) or #r.order == 0 then
			start()
		end
	end
end)

game:BindToClose(function()
	for _, s in seats do
		store(s)
	end
	if not RunService:IsStudio() then
		task.wait(2)
	end
end)

print(`[{Config.title}] server ready {Config.build}`)
