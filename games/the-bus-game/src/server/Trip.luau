--!strict
--[[ Trip: the one bus of this server and everybody in it. Plays Sim/Run with real players: tells it where everybody stands, and
does with the characters what it says (sit, fly in on the rope). Saving is in Save, what is told in docs/contract.md. ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BusPlan = require(Shared.BusPlan)
local Config = require(Shared.Config)
local Crews = require(Shared.Sim.Crews)
local Hand = require(Shared.Sim.Hand)
local Profile = require(Shared.Sim.Profile)
local Run = require(Shared.Sim.Run)
local Sample = require(Shared.Sample)
local Tune = require(Shared.Sim.Tune)
local Body = require(script.Parent.Body)
local Count = require(script.Parent.Count)
local Save = require(script.Parent.Save)

local Trip = {}
Trip.arrived = false -- a server of its own: everybody here comes from the yard and wants to drive

type Member = {
	player: Player,
	data: Profile.Data,
	saves: boolean, -- false: the save could not be read yet, so it is not written over
	ready: boolean,
	shown: boolean, -- has a character
	town: boolean?, -- its computer has built what lies outside on this trip
	dirty: boolean,
}

local STEP = 0.05
local run: any
local body: Body.Body
local members: { Member } = {}
local byUser: { [number]: Member } = {}
local pending: { [Player]: { any } } = {}
local bots: { [number]: { model: Model, bot: any } } = {}
local tellOne: (Player, string, any) -> ()
local driveTo: ({ Player }, any) -> ()
local riding: { Player } = {} -- everybody who is on this trip: only they hear where the bus is
local last = 0
local wait_ = 0
local mute = 0 -- a test in Studio: until then nobody hears where the bus is

-- ---------------------------------------------------------------- people
local function root(p: Player): BasePart?
	local c = p.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function legs(p: Player): number
	local r = root(p)
	local c = p.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	return if r and h then h.HipHeight + r.Size.Y / 2 else 3
end
local function put(p: Player, at: CFrame)
	local c, r = p.Character, root(p)
	if c and r then
		local h = c:FindFirstChildOfClass("Humanoid")
		if h then
			h.Sit = false
		end
		-- still tied to the seat it would take the seat along, and the next driver sits in the aisle
		local tie = body.seat:FindFirstChild("SeatWeld")
		if tie and tie:IsA("Weld") and tie.Part1 == r then
			tie:Destroy()
		end
		r.AssemblyLinearVelocity = Vector3.zero
		c:PivotTo(at * CFrame.new(0, legs(p) + 0.1, 0))
	end
end
local spawnAt = 0
local function pace(user: number, speed: number, jumps: boolean)
	local m = byUser[user]
	local c = m and m.player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if h then
		h.WalkSpeed = speed
		h.JumpHeight = if jumps then 3 else 0
	end
end

-- walks again as fast as it should
local function back(user: number)
	local m = run.trip.members[user]
	if m then
		local spat = m.spitTill ~= nil and run.trip.t < m.spitTill
		pace(
			user,
			if m.curled
				then Tune.ROLL
				elseif m.item == "kid" then run.trip:pace(m)
				elseif spat then Tune.SPIT_WALK
				else BusPlan.WALK,
			not m.curled and m.item ~= "kid"
		)
	end
end
-- in the workshop everybody begins beside the open bus door, looking straight at the wall of parts for sale and Lou's counter
local KERB = {
	Vector3.new(16, -1.5, -4.5),
	Vector3.new(17.5, -1.5, -7.5),
	Vector3.new(15.5, -1.5, -1.5),
	Vector3.new(18.5, -1.5, -4.0),
}
local function begins(): CFrame?
	if run.trip.phase ~= "workshop" then
		return nil
	end
	spawnAt = spawnAt % 4 + 1
	local at = KERB[spawnAt]
	return CFrame.lookAt(at, Vector3.new(37, at.Y, -24))
end
-- a place in the aisle, looking forward
local function aisle(): CFrame
	spawnAt = spawnAt % 4 + 1
	return CFrame.new(if spawnAt % 2 == 0 then 2 else -1, 0, -9 + spawnAt * 2.6)
end

local function character(m: Member, at: CFrame)
	if m.shown then
		put(m.player, at)
		return
	end
	m.shown = true
	task.spawn(function()
		local ok, why = pcall(function()
			m.player:LoadCharacterAsync()
		end)
		if not ok then
			warn("character: " .. tostring(why))
			m.shown = false
			return
		end
		local c = m.player.Character
		local h = c and c:WaitForChild("Humanoid", 10)
		if byUser[m.player.UserId] ~= m or m.player.Character ~= c then
			return
		end
		if h and h:IsA("Humanoid") then
			back(m.player.UserId)
			h.BreakJointsOnDeath = false
			h.Died:Once(function()
				-- nobody is ever out of the game
				if byUser[m.player.UserId] ~= m or m.player.Character ~= c then
					return
				end
				run.trip:reset(m.player.UserId)
				m.shown = false
				task.wait(0.5)
				if byUser[m.player.UserId] == m then
					character(m, begins() or aisle())
				end
			end)
		end
		put(m.player, at)
	end)
end
-- Among friends the break at Lou's has no end. Everybody has to be connected to the others by friendships; whom we cannot ask
-- about counts as a friend, so nobody is hurried because a service is down
local friends: { [string]: boolean } = {}
local asked = 0
local function strangers()
	asked += 1
	local mine = asked
	task.spawn(function()
		local list = table.clone(members)
		for i, a in list do
			for k = i + 1, #list do
				local b = list[k]
				local key = a.player.UserId .. ":" .. b.player.UserId
				if friends[key] == nil then
					local ok, yes = pcall(function()
						return a.player.UserId <= 0
							or b.player.UserId <= 0
							or a.player:IsFriendsWithAsync(b.player.UserId)
					end)
					friends[key] = not ok or yes
				end
			end
		end
		if mine ~= asked then
			return -- somebody came or went meanwhile
		end
		local reach = { [1] = true }
		for _ = 1, #list do
			for i, a in list do
				for k, b in list do
					local x, y = math.min(i, k), math.max(i, k)
					if reach[i] and x ~= y and friends[list[x].player.UserId .. ":" .. list[y].player.UserId] then
						reach[k] = b ~= nil
					end
				end
				reach[i] = reach[i] and a ~= nil
			end
		end
		local n = 0
		for _, ok in reach do
			n += if ok then 1 else 0
		end
		run:strangers(n < #list)
	end)
end

local function keep(m: Member, leaves: boolean?)
	if m.saves then
		Save.store(m.player.UserId, m.data, leaves)
	elseif leaves then
		Save.owe(m.player.UserId, m.data)
	end
	m.dirty = false
end
-- The save could not be read. They play all the same, and it is asked for until it comes
local function chase(m: Member)
	local id = m.player.UserId
	Save.again(id, function(): boolean
		return byUser[id] == m and not m.saves
	end, function(saved: any)
		run:found(id, saved)
		m.saves = true
		keep(m)
	end)
end

local function wheel(user: number?)
	local seat = body.seat
	seat.CFrame = BusPlan.DRIVER * CFrame.new(0, -0.5, 0)
	local old = seat.Occupant
	if old then
		local p = Players:GetPlayerFromCharacter(old.Parent :: Model)
		if not p or p.UserId ~= user then
			old.Sit = false
			if p then
				-- beside the wheel, looking along the bus
				task.delay(0.1, function()
					if run.trip.driver ~= p.UserId then
						put(p, CFrame.new(-0.4, 0, -16) * CFrame.Angles(0, -math.pi / 2, 0))
					end
				end)
			end
		end
	end
	local m = user and byUser[user]
	local c = m and m.player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if h then
		seat:Sit(h)
	end
end

-- a place on a bench for one of the crew
local chairs: { [number]: Seat } = {}
local satAt: { [number]: number } = {}
local function sit(user: number, n: number?)
	local old = chairs[user]
	chairs[user] = nil
	local m = byUser[user]
	if old then
		local c = m and m.player.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h and h.SeatPart == old then
			h.Sit = false
		end
		old:Destroy()
		if m and not n and run.trip.driver ~= user then
			-- between the rows, looking at the aisle. Not when something else has moved them meanwhile
			local at = old.CFrame
			local r = root(m.player)
			if r and (r.Position - at.Position).Magnitude < 5 then
				local to = Vector3.new(at.X, 0, at.Z + BusPlan.WAY_IN)
				put(m.player, CFrame.lookAt(to, Vector3.new(0, 0, to.Z)))
			end
		end
	end
	local c = m and m.player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if n and h then
		local seat = Instance.new("Seat")
		seat.Name, seat.Anchored, seat.Transparency = "Chair", true, 1
		seat.CanCollide, seat.CanTouch, seat.CanQuery = false, false, false
		seat.Size = Vector3.new(1.6, 1, 1.6)
		seat.CFrame = BusPlan.SEATS[n].at * CFrame.new(0, -0.5, 0)
		seat.Parent = body.folder
		chairs[user], satAt[user] = seat, os.clock()
		seat:Sit(h)
	end
end

-- ---------------------------------------------------------------- what the rules say
local function hear(topic: string, data: any)
	if topic == "phase" or topic == "part" then
		body.folded(run.trip.parts.seats ~= true)
	end
	if topic == "door" then
		body.door.CanCollide = not data.open
		if not data.open then
			-- whoever stands in the doorway counts as inside, but the door would push them out onto the road
			for _, m in members do
				local r = root(m.player)
				local at = r and r.Position
				if at and at.X > 6.6 and at.X < 12 and math.abs(at.Z - BusPlan.DOOR.Position.Z) < 4 then
					put(m.player, CFrame.new(BusPlan.IN - Vector3.new(1, 0, 0)) * CFrame.Angles(0, math.pi / 2, 0))
				end
			end
		end
	elseif topic == "wheel" then
		wheel(data.user)
	elseif topic == "sit" then
		sit(data.user, data.seat)
	elseif topic == "curl" then
		-- a ball rolls slowly and does not jump
		pace(data.user, if data.on then Tune.ROLL else BusPlan.WALK, not data.on)
	elseif topic == "carry" then
		-- with a kid by the paw everybody walks as slowly as it does
		local m = run.trip.members[data.user]
		if m and not m.curled then
			pace(data.user, if data.item == "kid" then run.trip:pace(m) else BusPlan.WALK, data.item ~= "kid")
		end
	elseif topic == "paw" or topic == "lift" then
		-- a friend took the other paw, or let go of it: that changes how fast both walk
		for user, m in run.trip.members do
			if m.item == "kid" then
				back(user)
			end
		end
	elseif topic == "sat" then
		for _, user in data.users do
			pace(user, 0, false)
			task.delay(data.seconds, back, user)
		end
	elseif topic == "refuse" and data.fake and data.by then
		local m = run.trip.members[data.by]
		if m and not m.curled then
			pace(data.by, Tune.SPIT_WALK, true)
			task.delay(data.seconds or Tune.SPIT, back, data.by)
		end
	elseif topic == "inbox" then
		local m = byUser[data.user]
		if m then
			pace(data.user, 0, false)
			put(m.player, BusPlan.LOST_BOX * CFrame.new(0, 0.2, 0))
		end
	elseif topic == "outbox" then
		local m = byUser[data.user]
		if m then
			local at = BusPlan.LOST_BOX.Position
			put(m.player, CFrame.new(at.X - 4.4, 0, at.Z - 1) * CFrame.Angles(0, math.pi / 2, 0))
			back(data.user)
		end
	elseif topic == "rope" then
		local m = byUser[data.user]
		if m then
			if data.how == "back" then
				character(m, CFrame.new(0, 0, BusPlan.BACK_LOCK.Position.Z - 3))
			else
				put(m.player, CFrame.new(BusPlan.IN - Vector3.new(2, 0, 0)) * CFrame.Angles(0, math.pi / 2, 0))
			end
		end
		local b = bots[data.user]
		if b then
			b.bot.at = if data.how == "back" then BusPlan.BACK_LOCK.Position - Vector3.new(0, 0, 3) else BusPlan.IN
			b.bot.path = {}
		end
	end
end
local function flush(events: { any })
	for _, e in events do
		local topic, data, to = e[1], e[2], e[3]
		hear(topic, data)
		for _, b in bots do
			if not to or to == b.bot.user then
				b.bot:hear(topic, data)
			end
		end
		for _, m in members do
			if not to or to == m.player.UserId then
				if m.saves then
					Count.hear(m.player, m.data.trips, topic, data)
				end
				if m.ready then
					tellOne(m.player, topic, data)
				end
			end
		end
	end
end

local function where()
	for _, m in members do
		local r = root(m.player)
		if r then
			local feet = r.Position - Vector3.new(0, legs(m.player), 0)
			if chairs[m.player.UserId] or run.trip.driver == m.player.UserId then
				feet = Vector3.new(feet.X, math.max(feet.Y, 0), feet.Z) -- sitting, a tall body has its feet under the floor
			end
			run:place(m.player.UserId, feet)
			-- Jumping out of the physical seat must also release the server's wheel.
			if run.trip.driver == m.player.UserId and run.now - run.trip.driverAt > 0.5 then
				local h = r.Parent and r.Parent:FindFirstChildOfClass("Humanoid")
				if not h or h.SeatPart ~= body.seat then
					run.trip:wheel(nil)
				end
			end
			-- the same for a bench: who jumps up stands inside the cushion, and would be pushed out of it anywhere
			local chair = chairs[m.player.UserId]
			if chair and os.clock() - satAt[m.player.UserId] > 0.7 then
				local h = r.Parent and r.Parent:FindFirstChildOfClass("Humanoid")
				if not h or h.SeatPart ~= chair then
					run:act(m.player.UserId, "use", "stand")
				end
			end
			if r.Position.Y < -40 then
				put(m.player, begins() or aisle())
			end
		end
	end
end

function Trip.step()
	local now = workspace:GetServerTimeNow()
	local dt = math.min(now - last, 1)
	if dt < STEP then
		return
	end
	last = now
	where()
	for user, b in bots do
		b.bot:step(dt)
		run:place(user, b.bot.at)
		local at: Vector3 = b.bot.at
		local face = b.bot.face
		b.model:PivotTo(CFrame.lookAt(at + Vector3.new(0, 3, 0), at + Vector3.new(0, 3, 0) + face))
	end
	-- the solid door follows the rules at all times. A new trip begins with an open one and says nothing about it: whoever had shut
	-- the door before stood behind a wall nobody could see
	local solid = run.trip.door ~= true
	if body.door.CanCollide ~= solid then
		body.door.CanCollide = solid
	end
	local unbuilt = false
	for _, m in members do
		unbuilt = unbuilt or m.ready and not m.town
	end
	run.trip.unbuilt = unbuilt
	-- after a stall in small steps, so that nothing jumps over a rule
	while dt > 1e-4 do
		local d = math.min(dt, 0.1)
		dt -= d
		flush(run:step(d))
	end
	-- the clock of the rules is the one everybody has
	run.now, run.trip.t = now, now
	wait_ += 1
	if wait_ % 2 == 0 and now > mute then
		driveTo(riding, run.trip:drive())
	end
end

-- ---------------------------------------------------------------- bots of the tester panel
local function addBot()
	if #run.list >= Config.MAX_PLAYERS then
		return
	end
	local user = -100
	while bots[user] do
		user -= 1
	end
	local model = Instance.new("Model")
	model.Name = "Bot" .. -user
	local r = Instance.new("Part")
	r.Name = "HumanoidRootPart"
	r.Size = Vector3.new(2, 2, 1)
	r.Transparency = 1
	r.Anchored, r.CanCollide, r.CanQuery, r.CanTouch = true, false, false, false
	r.Parent = model
	model.PrimaryPart = r
	model:SetAttribute("User", user)
	model.Parent = workspace
	bots[user] = { model = model, bot = Crews.bot(run, user, "careful", -user * 7) }
	run:join(user, Profile.new(), { bot = true })
end
Trip.addBot = addBot
local function dropBot()
	for user, b in bots do
		run:leave(user)
		b.model:Destroy()
		bots[user] = nil
		return
	end
end

-- ---------------------------------------------------------------- from outside
function Trip.join(player: Player)
	local data, saves = Save.load(player.UserId)
	if not player.Parent then
		if saves then
			Save.free(player.UserId)
		end
		return
	end
	-- a real friend is worth more than a bot
	if #run.list >= Config.MAX_PLAYERS then
		dropBot()
	end
	local m: Member = { player = player, data = data, saves = saves, ready = false, shown = false, dirty = false }
	table.insert(members, m)
	table.insert(riding, player)
	byUser[player.UserId] = m
	run:join(player.UserId, data)
	if saves then
		Count.joined(player, data.trips)
	else
		chase(m)
	end
	strangers()
	local me = run.trip.members[player.UserId]
	if me and not me.late then
		character(m, begins() or aisle())
	end
	-- for the title, which does not wait until the bus is built
	if byUser[player.UserId] == m then
		Trip.greet(player)
	end
	-- A slow profile read may have yielded past this client's one ready message.
	local hello = pending[player]
	if hello then
		pending[player] = nil
		Trip.act(player, "ready", hello[1], hello[2])
	end
end
-- for the yard (server/Lobby)
function Trip.free(): boolean
	return #members == 0
end
function Trip.room(): boolean
	return #members < Config.MAX_PLAYERS
end
function Trip.users(): { number }
	local out = {}
	for _, m in members do
		table.insert(out, m.player.UserId)
	end
	return out
end
function Trip.has(player: Player): boolean
	return byUser[player.UserId] ~= nil
end
function Trip.folder(): Folder
	return body.folder
end
-- a group comes with the stage it has chosen. Asked again for everybody who arrives: the one who has it open may be the last
function Trip.wish(trip: number): boolean
	local reached = 1
	for _, o in run.list do
		reached = math.max(reached, o.data.reached)
	end
	if run.trip.phase ~= "workshop" or run.trip.ropeAt or trip > reached or trip % 5 ~= 1 then
		return false
	end
	if run.stage ~= trip or run.number ~= trip then
		run:begin(trip)
	end
	return true
end
function Trip.greet(player: Player)
	local m, one = byUser[player.UserId], run:one(player.UserId)
	if m and one then
		local reached, best = 1, 0
		for _, o in run.list do
			reached, best = math.max(reached, o.data.reached), math.max(best, o.data.best)
		end
		tellOne(player, "me", {
			reached = reached,
			best = best,
			trips = m.data.trips,
			animal = one.animal,
			stripe = one.stripe,
			phase = run.trip.phase,
			number = run.number,
			arrived = Trip.arrived,
		})
	end
end
function Trip.leave(player: Player)
	pending[player] = nil
	local m = byUser[player.UserId]
	if not m then
		return
	end
	byUser[player.UserId] = nil
	table.remove(members, table.find(members, m) or 0)
	table.remove(riding, table.find(riding, player) or 0)
	run:leave(player.UserId)
	keep(m, true)
	Count.left(player)
	strangers()
end

function Trip.act(player: Player, topic: any, a: any, b: any)
	local m = byUser[player.UserId]
	if not m and topic == "ready" and player.Parent then
		pending[player] = { a, b }
	end
	if not m or type(topic) ~= "string" then
		return
	end
	if topic == "ready" then
		m.ready = true
		if type(a) == "string" then
			run:act(player.UserId, "crew", a, b)
		end
		run:hello(player.UserId)
		if Save.fails(player.UserId) then
			tellOne(player, "save", { ok = false })
		end
		return
	end
	if topic == "town" then
		m.town = a ~= false
		return
	end
	if topic == "point" and typeof(a) ~= "Vector3" then
		return
	end
	if not m.shown and (topic == "wheel" or topic == "hold" or topic == "use") then
		return
	end
	run:act(player.UserId, topic, a, b)
end
function Trip.feel(player: Player, steer: any, slow: any, arms: any)
	run:feel(player.UserId, steer, slow, arms)
end

-- ---------------------------------------------------------------- the tester panel, only in Studio
-- which trip shows each of them best
local MEET: { [any]: number } =
	{ substitute = 7, otherbus = 9, falsestation = 10, eye = 14, light = 14, boots = 7, lanternfish = 14 }
function Trip.testing(player: Player, what: any, value: any)
	local m = byUser[player.UserId]
	if not m or type(what) ~= "string" then
		return
	end
	local function again()
		run:prepare()
		for _, o in run.list do
			run:hello(o.user)
		end
	end
	if what == "trip" and type(value) == "number" then
		if m.data.trips == 0 then
			m.data.trips = 1
		end
		run:begin((value - 1) // 5 * 5 + 1)
		run.number = value
		again()
	elseif what == "meet" and MEET[value] then
		m.data.trips = math.max(1, m.data.trips)
		run:begin((MEET[value] - 1) // 5 * 5 + 1)
		run.number, run.meet = MEET[value], value
		again()
	elseif what == "hand" and Hand.find(value) then
		-- to the trip before which it is handed over, as if only this one were still missing
		local g = Hand.find(value) :: Hand.Gift
		m.data.trips = math.max(1, m.data.trips)
		Hand.all(g.trip, m.data.given, m.data.best)
		if string.sub(g.id, 1, 6) == "badge_" then
			m.data.best = math.max(m.data.best, g.trip - 1)
			Hand.all(g.trip, m.data.given, m.data.best)
		end
		m.data.given[g.id] = nil
		run:begin((g.trip - 1) // 5 * 5 + 1)
		run.number = g.trip
		again()
	elseif what == "badges" then
		local on = Hand.badges(m.data.given) < #Hand.BADGES
		for _, g in Hand.BADGES do
			m.data.given[g.id] = if on then true else nil
		end
		run.trip:crew()
	elseif what == "best" and type(value) == "number" then
		m.data.best = value
		again()
	elseif what == "kyutis" then
		-- a deep trip that stops at their door, with Nika and Lana on it
		m.data.trips = math.max(1, m.data.trips)
		run:begin(11)
		run.number = 14
		for _ = 1, 120 do
			run.seed += 977
			run:prepare()
			local door, lana = false, false
			for _, l in run.trip.plan.legs do
				door = door or l.stop.home == "fam_16"
				for _, w in l.stop.waiting do
					lana = lana or w.rider.kid == "kid_56" -- never without Nika (Sim/Plan)
				end
			end
			if door and lana then
				break
			end
		end
		for _, o in run.list do
			run:hello(o.user)
		end
	elseif what == "farm" then
		-- a trip that stops at the Buckleys' door, with both sisters on it
		m.data.trips = math.max(1, m.data.trips)
		run:begin(1)
		run.number = 4
		for _ = 1, 200 do
			run.seed += 977
			run:prepare()
			local door, sisters = false, 0
			for _, l in run.trip.plan.legs do
				door = door or l.stop.home == "fam_17"
				for _, w in l.stop.waiting do
					sisters += if w.rider.kid == "kid_57" or w.rider.kid == "kid_59" then 1 else 0
				end
			end
			if door and sisters >= 2 then
				break
			end
		end
		for _, o in run.list do
			run:hello(o.user)
		end
	elseif what == "twist" and type(value) == "string" then
		-- this twist on the trip that comes next, or none; "seed" = what the seed says again
		m.data.trips = math.max(1, m.data.trips)
		run.twist = if value == "seed" then nil else value
		local n = math.max(2, run.number)
		run:begin((n - 1) // 5 * 5 + 1)
		run.number = n
		again()
	elseif what == "first" then
		-- as if it were the first time
		m.data.trips = 0
		run:begin(1)
	elseif what == "coins" and type(value) == "number" then
		m.data.coins = math.max(0, m.data.coins + value)
		run:hello(player.UserId)
	elseif what == "bot" then
		addBot()
	elseif what == "nobot" then
		dropBot()
	elseif what == "late" then
		-- leaves the bus and comes back: save, load, the rope at the back
		keep(m, true)
		run:leave(player.UserId)
		local data, saves = Save.load(player.UserId)
		m.data, m.saves = data, saves
		run:join(player.UserId, data)
		run:hello(player.UserId)
		back(player.UserId)
		if not saves then
			chase(m)
		end
	elseif what == "unread" then
		-- as if the store had not answered when they joined
		m.data, m.saves = Profile.new(), false
		run:leave(player.UserId)
		run:join(player.UserId, m.data)
		run:hello(player.UserId)
		chase(m)
	elseif what == "silence" and type(value) == "number" then
		mute = workspace:GetServerTimeNow() + value
	elseif what == "store" then
		Save.test(value ~= "off")
		m.dirty = true
	elseif what == "forget" then
		Save.forget(player.UserId)
		m.data = Profile.new()
		for _, o in run.list do
			if o.user == player.UserId then
				o.data = m.data
			end
		end
		run:begin(1)
	elseif what == "keeps" and type(value) == "string" then
		run:testKeeps(player.UserId, value)
	elseif what == "told" then
		-- every story is at its end: what stays can be seen, and Marge has other things to say
		for _, o in run.list do
			o.data.stories = table.clone(Profile.STORIES)
			o.data.trainee, o.data.fakes, o.data.choice = "driver", "back", "back"
			run.changed(o.user, o.data)
		end
		again()
	elseif what == "untell" then
		for _, o in run.list do
			o.data.stories, o.data.trainee, o.data.fakes = {}, nil, nil
			o.data.lean, o.data.choice = 0, nil
			run.changed(o.user, o.data)
		end
		again()
	elseif what == "step" and type(value) == "string" then
		-- "nika 4 -3": the step, what she leans to, and what was decided before
		local q = string.split(value, " ")
		m.data.trips = math.max(1, m.data.trips)
		run:show(q[1], tonumber(q[2]) or 1, tonumber(q[3]), q[4])
		for _, o in run.list do
			run:hello(o.user)
		end
	elseif what == "story" or what == "fakes" then
		m.data.trips = math.max(1, m.data.trips)
		if what == "fakes" and run.trip.plan.trip ~= 20 then
			run:begin(16)
			run.number = 20
			again()
		end
		-- the visits are told: next is the decision with the boss
		local met = value == "trainee"
			and (run.trip.stories.trainee or 0) >= Profile.STORIES.trainee
			and not run.trip.trainee
		run.trip:test(if met then "boss" else what, value)
	elseif what == "end" then
		run.trip:finish(if value == "courage" then "courage" else "storm")
	elseif what == "scare" and type(value) == "number" then
		run.trip:test("courage", { player.UserId, value })
	elseif what == "prank" then
		-- to me, so that I can see it alone
		run.trip:test(value, player.UserId)
	elseif what == "friend" and type(value) == "number" then
		-- the first bot gets a fright
		for user in bots do
			run.trip:test("courage", { user, value })
			break
		end
	else
		run.trip:test(what, value)
		local planned = what == "clock"
			or what == "trouble"
			or what == "wave"
			or what == "steal"
			or what == "nika"
			or what == "sisters"
		if planned or what == "ail" or what == "clash" then
			-- the plan itself has changed: everybody builds what they see again
			for _, o in run.list do
				run:hello(o.user)
			end
		end
	end
end

function Trip.start(one: (Player, string, any) -> (), drive: ({ Player }, any) -> ())
	tellOne, driveTo = one, drive
	Save.told = function(id: number, ok: boolean)
		local m = byUser[id]
		if m and m.ready then
			tellOne(m.player, "save", { ok = ok })
		end
	end
	body = Body.new()
	last = workspace:GetServerTimeNow()
	run = Run.new({ bus = BusPlan, sample = Sample.plan, seed = math.random(1, 1e6), now = last })
	run.changed = function(user: number)
		local m = byUser[user]
		if m then
			m.dirty = true
		end
	end
	body.door.CanCollide = false
	task.spawn(function()
		while true do
			task.wait(10)
			for _, m in members do
				if m.dirty then
					keep(m)
				end
			end
		end
	end)
end

return Trip
