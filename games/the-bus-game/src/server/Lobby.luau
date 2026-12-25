--!strict
--[[ Lobby: who comes onto this server and where they go: into the trip of this server (Trip), or into the yard of the depot,
where a bus is the group (Sim/Depot). A group that leaves gets a server of its own.
Three kinds of servers:
  open      the published game. The first one who presses Drive has the bus of this server; a stranger who presses Drive gets a
            server of their own; a friend of somebody on board gets on. "With others" leads into the yard
  own       a reserved server: whoever arrives belongs to the group and is in the bus at once
  here      Studio, or a place that is not published: there is no teleport, a group simply starts on this server
Whoever is not on the trip is a guest. A guest has a Run of their own that never leaves the hall: it only shows the title and
keeps coat and settings. ]]
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Shared = ReplicatedStorage.Shared
local BusPlan = require(Shared.BusPlan)
local Depot = require(Shared.Sim.Depot)
local DepotPlan = require(Shared.DepotPlan)
local Profile = require(Shared.Sim.Profile)
local Run = require(Shared.Sim.Run)
local Sample = require(Shared.Sample)
local Tune = require(Shared.Sim.Tune)
local Save = require(script.Parent.Save)
local Trip = require(script.Parent.Trip)
local Yard = require(script.Parent.Yard)

local Lobby = {}

local STUDIO = RunService:IsStudio()
local REAL = game.GameId ~= 0 and not STUDIO
local OWN = REAL and game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
local INVITED = REAL and game.PrivateServerOwnerId ~= 0 -- somebody's private server: everybody there was asked to come

type Guest = {
	player: Player,
	data: Profile.Data,
	saves: boolean,
	kept: boolean, -- written and let go: another server may have it
	run: any,
	yard: boolean, -- stands in the yard, not on the title
	ready: boolean,
	away: boolean, -- on the way to another server
	chair: Seat?,
	satAt: number,
}
local guests: { [number]: Guest } = {}
local coming: { [Player]: boolean } = {} -- their save is still being read
local early: { [Player]: boolean } = {} -- their game was ready before it
local depot: Depot.Depot
local stands: { [number]: Model } = {} -- strangers of the tester panel
local tell: (Player, string, any) -> ()
local refuse = false -- the tester panel: the next way out fails
local dirty = false

-- ---------------------------------------------------------------- who knows whom
local known: { [string]: boolean } = {}
local function key(a: number, b: number): string
	return math.min(a, b) .. ":" .. math.max(a, b)
end
-- Friends of Roblox or the same party. Asked when somebody arrives, because the rules cannot wait for an answer. No answer
-- means no: nobody is let in by mistake
local function ask(player: Player)
	for _, other in Players:GetPlayers() do
		if other ~= player then
			local party = false
			pcall(function()
				party = player.PartyId ~= "" and player.PartyId == other.PartyId
			end)
			local yes = party or INVITED or player.UserId <= 0 or other.UserId <= 0
			if not yes then
				local ok, answer = pcall(function()
					return player:IsFriendsWithAsync(other.UserId)
				end)
				yes = ok and answer == true
			end
			known[key(player.UserId, other.UserId)] = yes
		end
	end
end
local function knows(a: number, b: number): boolean
	return known[key(a, b)] == true
end
local function friendOnBoard(player: Player): boolean
	for _, user in Trip.users() do
		if knows(player.UserId, user) then
			return true
		end
	end
	return false
end

-- ---------------------------------------------------------------- guests
local function flush(g: Guest)
	for _, e in g.run:step(0) do
		if g.ready and (not e[3] or e[3] == g.player.UserId) then
			tell(g.player, e[1], e[2])
		end
	end
end
local function greet(g: Guest)
	local one = g.run:one(g.player.UserId)
	tell(g.player, "me", {
		reached = g.data.reached,
		best = g.data.best,
		trips = g.data.trips,
		animal = one.animal,
		stripe = one.stripe,
		phase = "workshop",
		number = g.run.number,
		guest = true,
	})
end
local function guest(player: Player): Guest?
	local have = guests[player.UserId]
	if have then
		return have
	end
	coming[player] = true
	local data, saves = Save.load(player.UserId)
	coming[player] = nil
	if not player.Parent then
		if saves then
			Save.free(player.UserId)
		end
		return nil
	end
	local run: any = Run.new({
		bus = BusPlan,
		sample = Sample.plan,
		seed = math.random(1, 1e6),
		now = workspace:GetServerTimeNow(),
	})
	run:join(player.UserId, data)
	local g: Guest = {
		player = player,
		data = data,
		saves = saves,
		kept = false,
		run = run,
		yard = false,
		ready = false,
		away = false,
		chair = nil,
		satAt = 0,
	}
	guests[player.UserId] = g
	greet(g)
	if early[player] then
		early[player] = nil
		g.ready = true
		run:hello(player.UserId)
		flush(g)
	end
	return g
end
local function up(g: Guest)
	local chair = g.chair
	g.chair = nil
	if chair then
		local c = g.player.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h and h.SeatPart == chair then
			h.Sit = false
		end
		chair:Destroy()
	end
end
-- the save is written and free for whoever plays with it next: the trip here, or another server
local function keep(g: Guest)
	if g.saves and not g.kept then
		g.kept = true
		Save.store(g.player.UserId, g.data, true)
	end
end
local function drop(g: Guest)
	up(g)
	guests[g.player.UserId] = nil
	depot:leave(g.player.UserId)
	keep(g)
	dirty = true
end
local function intoTrip(player: Player)
	local g = guests[player.UserId]
	local ready = g ~= nil and g.ready
	if g then
		drop(g)
	end
	coming[player] = true
	Trip.join(player)
	coming[player] = nil
	if ready then
		Trip.act(player, "ready")
	end
end

-- ---------------------------------------------------------------- the yard
local function put(player: Player, at: CFrame)
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if c and r and r:IsA("BasePart") then
		r.AssemblyLinearVelocity = Vector3.zero
		c:PivotTo(at * CFrame.new(0, (if h then h.HipHeight + r.Size.Y / 2 else 3) + 0.1, 0))
	end
end
local spot = 0
local function appear(g: Guest)
	spot += 1
	local at = DepotPlan.before(depot:near(g.player.UserId), spot)
	local ok, why = pcall(function()
		g.player:LoadCharacterAsync()
	end)
	if not ok then
		warn("character: " .. tostring(why))
	end
	local c = g.player.Character
	local h = c and c:WaitForChild("Humanoid", 10)
	if guests[g.player.UserId] ~= g or not g.yard then
		return
	end
	if h and h:IsA("Humanoid") then
		h.WalkSpeed = BusPlan.WALK
		h.BreakJointsOnDeath = false
		h.Died:Once(function()
			task.wait(0.5)
			if guests[g.player.UserId] == g and g.yard and g.player.Character == c then
				appear(g)
			end
		end)
	end
	put(g.player, at)
end
local function view(): any
	local people = {}
	for user, g in guests do
		if g.yard then
			local one = g.run:one(user)
			table.insert(people, { user = user, animal = one.animal, stripe = one.stripe })
		end
	end
	for user in stands do
		table.insert(people, { user = user, animal = Profile.ANIMALS[-user % 5 + 1], stripe = -user % 6 + 1 })
	end
	return { buses = depot:view(), people = people }
end
local function everybody(topic: string, data: any)
	for _, g in guests do
		if g.yard and g.ready then
			tell(g.player, topic, data)
		end
	end
end

local function intoYard(player: Player)
	Yard.build(Trip.folder())
	if Trip.has(player) then
		Trip.leave(player)
	end
	local g = guest(player)
	if not g or g.yard then
		return
	end
	g.yard, g.ready = true, true
	depot:join(player.UserId, g.data.reached)
	tell(player, "depot", { on = true })
	dirty = true
	appear(g)
end

-- ---------------------------------------------------------------- away from here
local function failed(users: { number }, bus: number?)
	for _, user in users do
		local g = guests[user]
		if g then
			g.away = false
			if g.kept then
				-- the save was let go for the other server: take it back
				g.kept = false
				task.spawn(function()
					local data, saves = Save.load(user)
					g.saves = saves and data ~= nil
				end)
			end
			tell(g.player, "depot", { refused = true })
		end
	end
	if bus then
		depot:refused(bus)
	end
	dirty = true
end
local trips: { [string]: { users: { number }, bus: number?, tries: number, options: TeleportOptions } } = {}
local function send(list: { Player }, options: TeleportOptions): (boolean, any)
	if refuse then
		refuse = false
		return false, "the tester panel said no"
	end
	return pcall(function()
		return TeleportService:TeleportAsync(game.PlaceId, list, options)
	end)
end
local function away(users: { number }, trip: number, bus: number?)
	local list: { Player } = {}
	for _, user in users do
		local g = guests[user]
		if g then
			g.away = true
			keep(g)
			table.insert(list, g.player)
		end
	end
	if #list == 0 then
		failed(users, bus)
		return
	end
	local options = Instance.new("TeleportOptions")
	local id = HttpService:GenerateGUID(false)
	options.ReservedServerId = id
	options:SetTeleportData({ depot = 1, trip = trip })
	trips[id] = { users = users, bus = bus, tries = 0, options = options }
	task.spawn(function()
		local ok, why = send(list, options)
		if not ok then
			warn("the group could not leave: " .. tostring(why))
			trips[id] = nil
			failed(users, bus)
		end
	end)
end
-- Roblox tells of each player whose teleport did not begin. Some of the reasons pass by themselves
if REAL then
	TeleportService.TeleportInitFailed:Connect(function(player, result, why, _, options)
		local id = if options then options.ReservedServerId else ""
		local t = trips[id]
		local g = guests[player.UserId]
		if not g then
			return
		end
		local again = result == Enum.TeleportResult.Flooded or result == Enum.TeleportResult.Failure
		if t and again and t.tries < Tune.DEPOT.TRIES then
			t.tries += 1
			task.wait(2 * t.tries)
			if player.Parent and send({ player }, t.options) then
				return
			end
		end
		warn("teleport: " .. tostring(result) .. " " .. tostring(why))
		failed({ player.UserId }, if t then t.bus else nil)
	end)
end

local function go(bus: number, users: { number }, trip: number)
	if REAL then
		away(users, trip, bus)
		return
	end
	if refuse then
		refuse = false
		failed(users, bus)
		return
	end
	-- no other server here: the bus of this one begins with the whole group
	local bots = 0
	for _, user in users do
		local g = guests[user]
		if g then
			tell(g.player, "depot", { on = false, go = true })
			intoTrip(g.player)
		elseif stands[user] then
			stands[user]:Destroy()
			stands[user] = nil
			depot:leave(user)
			bots += 1
		end
	end
	for _ = 1, bots do
		Trip.addBot()
	end
	Trip.wish(trip)
	depot:refused(bus)
	dirty = true
end

-- Drive on the title, by somebody who is not on the trip
local function alone(player: Player)
	local g = guests[player.UserId]
	if not g or g.away or coming[player] then
		return
	end
	if g.yard then
		g.yard = false
		up(g)
		depot:leave(player.UserId)
		tell(player, "depot", { on = false, go = true })
		dirty = true
	end
	local way =
		Depot.way({ free = Trip.free() and next(coming) == nil, friend = friendOnBoard(player), room = Trip.room() })
	if not REAL or way ~= "away" then
		intoTrip(player)
	else
		away({ player.UserId }, g.run.number)
	end
end

-- ---------------------------------------------------------------- from outside
local wish: number? = nil
function Lobby.join(player: Player)
	if OWN then
		-- only a number that a stage can begin with counts, and Trip.wish asks whether somebody on board has it open
		local ok, data = pcall(function()
			return player:GetJoinData().TeleportData
		end)
		if ok and type(data) == "table" and type((data :: any).trip) == "number" then
			wish = wish or (data :: any).trip
		end
		Trip.join(player)
		if wish and Trip.wish(wish) then
			wish = nil
		end
		return
	end
	if not REAL then
		ask(player)
		Trip.join(player)
		return
	end
	local free = Trip.free() and next(coming) == nil
	if free then
		coming[player] = true
	end
	ask(player)
	if free or Depot.way({ free = false, friend = friendOnBoard(player), room = Trip.room() }) == "join" then
		Trip.join(player)
		coming[player] = nil
	else
		guest(player)
	end
end
function Lobby.leave(player: Player)
	coming[player], early[player] = nil, nil
	local g = guests[player.UserId]
	if g then
		drop(g)
	end
	if Trip.has(player) then
		Trip.leave(player)
	end
	local id = tostring(player.UserId)
	for pair in known do
		local a, b = string.match(pair, "^(.-):(.+)$")
		if a == id or b == id then
			known[pair] = nil
		end
	end
end

-- a wish of a player. true: it was for here
function Lobby.act(player: Player, topic: any, a: any, b: any): boolean
	if topic == "alone" then
		alone(player)
		return true
	elseif topic == "depot" and a == "enter" then
		if not OWN and not coming[player] then
			intoYard(player)
		end
		return true
	end
	local g = guests[player.UserId]
	if not g then
		if topic == "ready" and coming[player] then
			early[player] = true
		end
		return topic == "depot" -- too late: they are in the trip already
	end
	local user = player.UserId
	if topic == "ready" then
		g.ready = true
		g.run:hello(user)
		flush(g)
	elseif topic == "crew" or topic == "set" or (topic == "begin" and not g.yard) then
		g.run:act(user, topic, a, b)
		flush(g)
		dirty = true
	elseif topic == "depot" and g.yard and not g.away then
		local p = depot.people[user]
		local bus = p and p.bus
		if a == "sit" and bus and type(b) == "number" and (b == 0 or table.find(DepotPlan.SEATS, b)) then
			local at = DepotPlan.seat(bus, b)
			local c = player.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			local h = c and c:FindFirstChildOfClass("Humanoid")
			if r and h and r:IsA("BasePart") and (r.Position - at.Position).Magnitude < 12 and depot:sit(user, b) then
				up(g)
				local seat = Instance.new("Seat")
				seat.Name, seat.Anchored, seat.Transparency = "Chair", true, 1
				seat.CanCollide, seat.CanTouch, seat.CanQuery = false, false, false
				seat.Size = Vector3.new(1.6, 1, 1.6)
				seat.CFrame = at * CFrame.new(0, -0.5, 0)
				seat.Parent = workspace
				g.chair, g.satAt = seat, os.clock()
				seat:Sit(h)
			end
		elseif a == "stand" then
			depot:up(user)
			local chair = g.chair
			if chair then
				local frame = bus and DepotPlan.BUS[bus]
				local at = if frame then frame:PointToObjectSpace(chair.Position) else Vector3.zero
				up(g)
				if frame then
					put(player, frame * CFrame.new(0, 0, at.Z - 1.5))
				end
			end
		elseif a == "shut" then
			depot:shut(user, b == true)
		elseif a == "drive" then
			depot:drive(user, if type(b) == "number" then b else nil)
		end
		dirty = true
	end
	return true
end

local clock = 0
local counted = 0
function Lobby.step(dt: number)
	clock += dt
	if clock < 0.1 then
		return
	end
	clock = 0
	for user, g in guests do
		if not g.yard then
			continue
		end
		local c = g.player.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if not r or not r:IsA("BasePart") then
			continue
		end
		local chair = g.chair
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if chair and h and h.SeatPart ~= chair and os.clock() - g.satAt > 0.7 then
			-- jumped out of the seat
			up(g)
			depot:up(user)
			dirty = true
		end
		if r.Position.Y < -30 then
			put(g.player, DepotPlan.before(depot:near(user), 1))
		end
		local bus = DepotPlan.busAt(r.Position)
		local before = depot.people[user] and depot.people[user].bus
		if bus ~= before then
			local why = depot:stand(user, bus)
			if why and bus then
				tell(g.player, "depot", { no = why })
				put(g.player, DepotPlan.before(bus, 1))
			end
			dirty = true
		end
	end
	for _, e in depot:step(workspace:GetServerTimeNow()) do
		if e[1] == "go" then
			task.spawn(go, e[2], e[3], e[4]) -- it may take a while, and the others go on
		else
			for _, user in depot.buses[e[2]].list do
				local g = guests[user]
				if g then
					g.away = false
					tell(g.player, "depot", { refused = true })
				end
			end
		end
		dirty = true
	end
	-- a group begins to count down, and stops again, without anybody asking for something
	local now = 0
	for _, b in depot.buses do
		now += b.leaves or 0
	end
	if now ~= counted then
		counted, dirty = now, true
	end
	if dirty then
		dirty = false
		everybody("depot", view())
	end
end

-- ---------------------------------------------------------------- the tester panel, only in Studio
local function stranger(bus: number?, seat: number?)
	local user = -200
	while stands[user] do
		user -= 1
	end
	local at = if bus and seat then DepotPlan.seat(bus, seat) else DepotPlan.before(-user % Tune.DEPOT.BUSES + 1, -user)
	local model = Instance.new("Model")
	model.Name = "Stranger" .. -user
	local r = Instance.new("Part")
	r.Name = "HumanoidRootPart"
	r.Size = Vector3.new(2, 2, 1)
	r.Transparency = 1
	r.Anchored, r.CanCollide, r.CanQuery, r.CanTouch = true, false, false, false
	r.CFrame = at * CFrame.new(0, 3, 0)
	r.Parent = model
	model.PrimaryPart = r
	model:SetAttribute("User", user)
	model.Parent = workspace
	stands[user] = model
	depot:join(user, 1)
	if bus and seat then
		depot:stand(user, bus)
		depot:sit(user, seat)
	end
	dirty = true
end
function Lobby.testing(player: Player, what: any, value: any): boolean
	if what ~= "depot" or not STUDIO then
		return false
	end
	if value == "enter" then
		intoYard(player)
	elseif value == "strangers" then
		for _ = 1, 3 do
			stranger()
		end
	elseif value == "full" then
		-- three get in and sit down in the bus I am in, or in the first one
		local p = depot.people[player.UserId]
		local bus = p and p.bus or 1
		for i = 1, Tune.DEPOT.SEATS - 1 - (if p and p.bus then 0 else -1) do
			stranger(bus, DepotPlan.SEATS[i + 1])
		end
	elseif value == "refuse" then
		refuse = true
	elseif value == "clear" then
		for user, m in stands do
			m:Destroy()
			depot:leave(user)
		end
		table.clear(stands)
		dirty = true
	elseif value == "alone" then
		alone(player)
	end
	return true
end

function Lobby.start(one: (Player, string, any) -> ())
	tell = one
	Trip.arrived = OWN
	depot = Depot.new({ tune = Tune.DEPOT, now = workspace:GetServerTimeNow(), knows = knows })
end

return Lobby
