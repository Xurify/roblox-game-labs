--!strict
--[[ Up to four people, one house. Runs the rules (Sim/Run) with real characters and real time, and tells the clients.
The front door of every house stands at `home`, so the porch never moves from night to night.

Group.new(slot, tell) -> Group            home = ((slot - 1) * 8000, 0, 0)
g:join(player, profile, canSave) -> Member     on the porch, title open
g:leave(player)
g:begin(member, night)     Play. Joins the running night if there is one
g:built(member)            the client's floor stands: let go
g:use / touch / again / choose / next / title / restart / pause / settings / paint (member, ...)
g:test(member, what, value)     Studio only
g:step(dt)                 every heartbeat
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Contract = require(Shared.Contract)
local Night = require(Shared.Sim.Night)
local Lies = require(Shared.Sim.Lies)
local Tricks = require(Shared.Sim.Tricks)
local Run = require(Shared.Sim.Run)
local Check = require(Shared.Sim.Check)
local Profile = require(Shared.Sim.Profile)
local Save = require(script.Parent.Save)

local Group = {}
Group.__index = Group
Group.size = 4

export type Member = {
	player: Player,
	id: number,
	profile: Profile.Data,
	canSave: boolean,
	playing: boolean, -- in the night, not on the title
	built: boolean, -- their client has a floor to stand on
	spot: Check.Spot,
	refused: number,
	revived: number, -- when a dead body on the porch was last replaced
	was: number, -- the most people they ever got out, before this night
	gift: string?, -- new tonight
	quick: boolean, -- tonight's first person was their fastest
	paint: string?,
	loop: { right: number, wrong: number, home: { x: number, z: number, yaw: number } }?, -- in the room of nights 2 and 3
	freed: number, -- the trip on which they found the way out of it
}

export type Group = typeof(setmetatable(
	{} :: {
		slot: number,
		home: Vector3,
		origin: Vector3,
		members: { Member },
		run: Run.Run?,
		trick: Tricks.State?, -- nights 4 and later: how the far room stands
		told: number,
		plan: Contract.Night?,
		plans: { [number]: Contract.Night }, -- made ahead
		making: { [number]: boolean },
		busy: boolean,
		sent: number,
		tell: (Player, string, any) -> (),
	},
	Group
))

local now = function(): number
	return workspace:GetServerTimeNow()
end

function Group.new(slot: number, tell: (Player, string, any) -> ()): Group
	return setmetatable({
		slot = slot,
		home = Vector3.new((slot - 1) * 8000, 0, 0),
		origin = Vector3.zero,
		members = {},
		run = nil :: Run.Run?,
		plan = nil :: Contract.Night?,
		plans = {},
		making = {},
		busy = false,
		sent = 0,
		told = 0,
		trick = nil :: any,
		tell = tell,
	}, Group) :: any
end

function Group.member(self: Group, player: Player): Member?
	for _, m in self.members do
		if m.player == player then
			return m
		end
	end
	return nil
end

local function byId(self: Group, id: number): Member?
	for _, m in self.members do
		if m.id == id then
			return m
		end
	end
	return nil
end

local function root(p: Player): BasePart?
	local c = p.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- To everybody in the night.
local function all(self: Group, topic: string, data: any)
	for _, m in self.members do
		if m.playing then
			self.tell(m.player, topic, data)
		end
	end
end

-- What others have to know to draw your dolls.
local function people(self: Group): { any }
	local list = {}
	for _, m in self.members do
		table.insert(list, {
			id = m.id,
			name = m.player.DisplayName,
			gifts = m.profile.gifts,
			paint = m.profile.paint,
			playing = m.playing,
		})
	end
	return list
end

local function tellPeople(self: Group)
	local list = people(self)
	for _, m in self.members do
		self.tell(m.player, "players", list)
	end
end

local flush: (Group) -> ()
local function store(m: Member)
	if m.canSave then
		Save.store(m.id, m.profile)
	end
end

function Group.hello(self: Group, m: Member)
	self.tell(m.player, "hello", {
		profile = m.profile,
		players = people(self),
		home = self.home,
		night = if self.run and self.plan then self.plan.night else nil, -- friends are inside: Play joins them
		tester = game:GetService("RunService"):IsStudio(),
	})
end

local function pace(m: Member, carrying: boolean)
	local c = m.player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = if carrying then Config.Carry else Config.Walk
	end
end

-- Puts a character somewhere. hold: it stays put until the client has built the ground under it.
local function stand(m: Member, at: Vector3, yaw: number, hold: boolean)
	local player = m.player
	local old = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not old or old.Health <= 0 or not root(player) then
		player:LoadCharacterAsync()
	end
	local c = player.Character
	local r = c and c:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local hum = c and c:WaitForChild("Humanoid", 10) :: Humanoid?
	if not c or not r or not hum then
		return
	end
	hum.WalkSpeed = Config.Walk
	hum.UseJumpPower = true
	hum.JumpPower = 0
	hum.JumpHeight = 0
	hum.BreakJointsOnDeath = false
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	r.Anchored = true
	r.AssemblyLinearVelocity = Vector3.zero
	r.AssemblyAngularVelocity = Vector3.zero
	local lift = if hum.RigType == Enum.HumanoidRigType.R6 then 3 else hum.HipHeight + r.Size.Y / 2
	c:PivotTo(CFrame.new(at + Vector3.new(0, lift + 0.1, 0)) * CFrame.Angles(0, yaw, 0))
	if not hold then
		r.Anchored = false
		pcall(function()
			r:SetNetworkOwner(player)
		end)
	end
end

local function letGo(m: Member)
	local r = root(m.player)
	if r and r.Anchored then
		m.spot.t = now()
		r.Anchored = false
		pcall(function()
			r:SetNetworkOwner(m.player)
		end)
	end
end

-- In front of the open door, looking in. Friends stand side by side. hold: until the choice is made.
local function toPorch(self: Group, m: Member, hold: boolean?)
	local index = table.find(self.members, m) or 1
	local side = if index == 1 then 0 else (index // 2) * 2.6 * (if index % 2 == 0 then 1 else -1)
	local x = if self.plan then self.plan.start.x else 0
	m.spot = { x = x + side, z = -8, t = now(), room = 0 }
	m.refused = 0
	m.loop = nil
	m.freed = 0
	local someone = false
	for _, o in self.members do
		someone = someone or o.loop ~= nil
	end
	if not someone then
		self.trick = nil -- the next one who goes in finds it as new
	end
	stand(m, self.home + Vector3.new(side, 0, -8), math.pi, hold == true or not m.built)
	local run = self.run
	if hold and m.built and run and (run.state == "enter" or run.state == "run") then
		letGo(m) -- a new body took a while, and meanwhile the choice was made
	end
end

function Group.join(self: Group, player: Player, profile: Profile.Data, canSave: boolean): Member
	local m: Member = {
		player = player,
		id = player.UserId,
		profile = profile,
		canSave = canSave,
		playing = false,
		built = false,
		spot = { x = 0, z = -8, t = 0, room = 0 },
		refused = 0,
		revived = -99,
		was = profile.top,
		gift = nil,
		quick = false,
		paint = nil,
		loop = nil,
		freed = 0,
	}
	table.insert(self.members, m)
	toPorch(self, m)
	self:hello(m)
	tellPeople(self)
	return m
end

-- Gone in the middle of a night, or it starts over. From the porch it is a "Stop", from inside the buttons are lost.
local function unfinished(m: Member, run: Run.Run?): boolean
	if run and m.playing and run.state ~= "out" and #run.saved > 0 then
		local kept = if run.state == "choose" or run.state == "enter" then run.hold else 0
		Profile.done(m.profile, { out = #run.saved, buttons = kept } :: any, m.was)
		return true
	end
	return false
end

-- Nights 2 and 3: one more room, and only one way out of it. The clock runs, and the jump is part of the walk, so the dolls
-- make it too.
local function move(self: Group, m: Member, run: Run.Run, x: number, z: number, yaw: number, room: number)
	local t = now()
	m.spot = { x = x, z = z, t = t, room = room }
	m.refused = 0
	local carrying = run.person.by == m.id
	stand(m, self.origin + Vector3.new(x, 0, z), yaw, false)
	pace(m, carrying)
	Run.step(run, m.id, x, z, yaw, t + 0.001)
	Run.spare(run, m.id, t)
end
local function chance(): number
	return math.random()
end
local function tellTrick(self: Group, run: Run.Run)
	local s = self.trick
	if s then
		self.told = s.version
		all(self, "trick", { state = s, who = { name = run.who.name, colour = run.who.colour } })
	end
end
local function stray(
	self: Group,
	m: Member,
	run: Run.Run,
	loop: Contract.Loop,
	home: { x: number, z: number, yaw: number },
	tried: number?,
	walked: { x: number, z: number, yaw: number }? -- through a passage: they stand there already
)
	local t = now()
	local was = m.loop
	-- not where a doll stands, or will in the next moments
	local at, best = loop.x, -1
	for _, side in { 0, -14, 14, -7, 7 } do
		local near: number = 14
		for _, o in self.members do
			if o ~= m and o.loop then
				near = math.min(near, math.sqrt((o.spot.x - loop.x - side) ^ 2 + (o.spot.z - loop.z) ^ 2))
			end
		end
		for _, l in run.lines do
			for k in l.dolls do
				for ahead = 0, 3, 0.75 do
					local rel = t + ahead - l.began - k * Config.Delay
					if #l.path > 0 and rel > 0 then
						local x, z = Run.at(l.path, rel, 1)
						near = math.min(near, math.sqrt((x - loop.x - side) ^ 2 + (z - loop.z) ^ 2))
					end
				end
			end
		end
		if near > best then
			at, best = loop.x + side, near
		end
	end
	if walked then
		at = walked.x
	end
	if loop.kind ~= "doors" and loop.kind ~= "mirrors" and loop.kind ~= "backwards" then
		local s = self.trick
		if not s or s.kind ~= loop.kind then
			s = Tricks.new(loop, run.trip, chance, t)
			self.trick = s
		elseif tried then
			Tricks.wrong(s, loop, chance, t)
		end
		tellTrick(self, run)
	end
	local all_ = self.trick and Tricks.right(self.trick)
	local right = all_ or Lies.shuffle(#loop.exits, tried, math.random()) -- never the one they have just tried
	local wrong = if was then was.wrong + 1 else 0
	m.loop = { right = right, wrong = wrong, home = home }
	all(self, "loop", {
		who = m.id,
		on = true,
		x = at,
		z = if walked then walked.z else loop.z,
		yaw = 0,
		walk = walked ~= nil,
		right = right,
		old = if run.trip > 1 then Lies.shuffle(#loop.exits, right, math.random()) else nil,
		wrong = wrong,
	})
	if walked then
		m.spot = { x = at, z = walked.z, t = t, room = loop.room }
		m.refused = 0
		Run.step(run, m.id, at, walked.z, walked.yaw, t + 0.001)
		Run.spare(run, m.id, t)
	else
		move(self, m, run, at, loop.z, 0, loop.room)
	end
end
local function found(
	self: Group,
	m: Member,
	run: Run.Run,
	loop: Contract.Loop,
	house: Contract.Night,
	walked: { x: number, z: number, yaw: number }?
)
	local home = (m.loop :: any).home
	m.loop = nil
	m.freed = run.trip
	if loop.kind == "doors" and run.person.by == m.id then
		all(self, "loop", { who = m.id, on = false, x = house.start.x, z = -2, yaw = 0 })
		Run.step(run, m.id, house.start.x, -0.6, 0, now() + 0.001)
		return
	end
	if walked then
		all(self, "loop", { who = m.id, on = false, walk = true, x = walked.x, z = walked.z, yaw = walked.yaw })
		m.spot = { x = walked.x, z = walked.z, t = now(), room = 1 }
		m.refused = 0
		Run.step(run, m.id, walked.x, walked.z, walked.yaw, now() + 0.001)
		Run.spare(run, m.id, now())
		return
	end
	all(self, "loop", { who = m.id, on = false, x = home.x, z = home.z, yaw = home.yaw })
	move(self, m, run, home.x, home.z, home.yaw, 1)
end
-- Has this step led somewhere it should not?
local function lies(
	self: Group,
	m: Member,
	run: Run.Run,
	house: Contract.Night,
	room: number,
	x: number,
	z: number,
	walked: { x: number, z: number, yaw: number }?,
	home: boolean? -- the passage they are in is the one in the house
): boolean
	local loop = house.loop
	if not loop or run.state ~= "run" then
		return false
	end
	if m.loop then
		local exit = Lies.at(loop, x, z)
		-- a friend may have changed the way out for everybody
		local right = self.trick and Tricks.right(self.trick) or m.loop.right
		if walked then
			for i, e in loop.exits do
				if math.abs(m.spot.x - e.x) < 3 and m.spot.z < e.z + 2 then
					exit = i
				end
			end
			local trick = self.trick
			if not exit or trick and not Tricks.open(trick) then
				return false
			end
			if home then
				if exit == right then
					found(self, m, run, loop, house, walked)
				end
				return exit == right
			end
			if exit ~= right then
				stray(self, m, run, loop, m.loop.home, exit, walked)
				return true
			end
			return false
		elseif
			exit
			and exit == right
			and (loop.kind == "doors" or loop.kind == "mirrors" or z < loop.exits[exit].z - 6)
		then
			found(self, m, run, loop, house)
			return true
		elseif exit and exit ~= right and loop.kind ~= "mirrors" and z < loop.exits[exit].z - 6 then
			stray(self, m, run, loop, m.loop.home, exit)
			return true
		end
		return false
	end
	if run.person.by ~= m.id or m.freed == run.trip then
		return false
	end
	-- it takes everybody who is in the house: one alone would never need the other
	local function together(home_: { x: number, z: number, yaw: number })
		stray(self, m, run, loop, home_, nil, walked)
		for _, o in self.members do
			local p = Run.player(run, o.id)
			if o ~= m and o.playing and o.built and not o.loop and p and p.where == "in" then
				stray(self, o, run, loop, home_)
			end
		end
	end
	local into = Lies.into(loop.from, m.spot.x, m.spot.z)
	if walked and not into then
		return false
	end
	if loop.kind == "doors" and (walked or room == 0 and z < -6) then
		together({ x = house.start.x, z = 5, yaw = math.pi })
		return true
	elseif loop.kind ~= "doors" and (walked or room == 1 and (not into or into > 6)) then
		-- through the glass you come out where you wanted to go: just inside the entrance hall
		local best: Contract.Door?, near = nil, math.huge
		for _, id in house.rooms[1].doors do
			local d = house.doors[id]
			local far = math.abs(d.x - m.spot.x) + math.abs(d.z - m.spot.z)
			if far < near then
				best, near = d, far
			end
		end
		local d = best :: Contract.Door
		local k = if d.a == 1 then -1 else 1
		together({
			x = d.x + d.nx * 3 * k,
			z = d.z + d.nz * 3 * k,
			yaw = math.atan2(-d.nx * k, -d.nz * k),
		})
		return true
	end
	return false
end

local function out(self: Group, m: Member)
	local run = self.run
	unfinished(m, run)
	m.playing = false
	m.built = false
	if run then
		Run.quit(run, m.id, now())
		if #run.players == 0 then
			self.run = nil
		end
	end
end

function Group.leave(self: Group, player: Player)
	local m = self:member(player)
	if m then
		out(self, m)
		store(m)
		table.remove(self.members, table.find(self.members, m) or 1)
		tellPeople(self)
	end
end

-- The house of a night. The five nights are there at once, later ones are searched for with pauses in between.
local function plan(self: Group, n: number): Contract.Night
	while self.making[n] do
		task.wait()
	end
	local have = self.plans[n]
	if not have then
		self.making[n] = true
		local ok, made = pcall(function()
			return (Night.make(n, nil, function()
				task.wait()
			end))
		end)
		if not ok then
			warn(`[{Config.Title}] night {n}: {made}`)
			made = Night.make(n, n * 31 + 7, function()
				task.wait()
			end)
		end
		have = Lies.arrange(made :: any) :: any
		self.plans = { [n] = have :: any }
		self.making[n] = nil
	end
	return have :: any
end

local function enter(self: Group, m: Member, how: string)
	local run = self.run :: Run.Run
	local house = self.plan :: Contract.Night
	m.playing = true
	m.built = false
	m.was = m.profile.top
	m.gift, m.quick = nil, false
	Run.join(run, m.id, now())
	toPorch(self, m)
	self.tell(m.player, "night", {
		plan = house,
		origin = self.origin,
		how = how,
		most = Run.most(run),
		players = people(self),
		block = run.block,
	})
	if how == "join" then
		Run.catchUp(run, m.id)
		if self.trick then
			tellTrick(self, run)
		end
		for _, o in self.members do
			local l = o.loop
			if l and o ~= m then
				self.tell(m.player, "loop", {
					who = o.id,
					on = true,
					x = o.spot.x,
					z = o.spot.z,
					yaw = 0,
					right = l.right,
					wrong = l.wrong,
				})
			end
		end
	end
end

local function start(self: Group, who: { Member }, n: number)
	if self.busy then
		return
	end
	self.busy = true
	local ok, err = pcall(function()
		local house = plan(self, n)
		self.plan = house
		self.origin = self.home - Vector3.new(house.start.x, 0, 0)
		self.run = Run.new(house)
		for _, m in who do
			if m.player.Parent then
				enter(self, m, "start")
			end
		end
		tellPeople(self)
	end)
	self.busy = false
	if not ok then
		error(err)
	end
end

function Group.begin(self: Group, m: Member, night: any)
	if m.playing or self.busy then
		return
	end
	local run = self.run
	if run and run.state == "out" then
		-- friends look at their result: on to the next night together
		local who: { Member } = { m }
		for _, o in self.members do
			if o.playing then
				table.insert(who, o)
			end
		end
		start(self, who, (self.plan :: Contract.Night).night + 1)
		return
	elseif run then
		enter(self, m, "join")
		tellPeople(self)
		return
	end
	local n = if type(night) == "number" and night == night then math.floor(night) else m.profile.nights + 1
	start(self, { m }, math.clamp(n, 1, m.profile.nights + 1))
end

function Group.built(self: Group, m: Member)
	if not m.playing then
		return
	end
	m.built = true
	if not self.run or self.run.state ~= "choose" then
		letGo(m)
	end
end

function Group.title(self: Group, m: Member)
	if m.playing then
		out(self, m)
		store(m)
		toPorch(self, m)
		self:hello(m)
		tellPeople(self)
	end
end

function Group.next(self: Group, m: Member)
	local run = self.run
	if run and run.state == "out" and m.playing then
		local who: { Member } = {}
		for _, o in self.members do
			if o.playing then
				table.insert(who, o)
			end
		end
		start(self, who, (self.plan :: Contract.Night).night + 1)
	end
end

function Group.restart(self: Group, m: Member)
	local run = self.run
	if not run or not m.playing or self.busy then
		return
	end
	if run.state == "out" then
		-- the same night again, for everybody in it
		local n = (self.plan :: Contract.Night).night
		local who: { Member } = {}
		for _, o in self.members do
			if o.playing then
				table.insert(who, o)
			end
		end
		start(self, who, n)
	elseif #run.players == 1 then
		if unfinished(m, run) then
			store(m)
			self:hello(m) -- the jar may be fuller
		end
		Run.pause(run, false, now())
		run.catches = 0
		Run.again(run, now())
	end
end

function Group.pause(self: Group, m: Member, on: boolean)
	local run = self.run
	-- while somebody chooses the clock stands anyway. On the porch before the next trip, too: there you must not slide over
	-- the doorstep behind the sheet, because that starts the clock
	if run and m.playing and (run.state == "run" or run.state == "enter") then
		Run.pause(run, on, now())
		local r = root(m.player)
		local p = Run.player(run, m.id)
		if r and m.built and p and p.where ~= "down" then
			r.Anchored = if run.state == "enter" then on and #run.players == 1 else run.pausedAt ~= nil
			if not r.Anchored then
				pcall(function()
					r:SetNetworkOwner(m.player)
				end)
			end
		end
	end
end

function Group.use(self: Group, m: Member, what: string)
	if self.run and m.playing then
		Run.use(self.run, m.id, what, now())
	end
end

function Group.touch(self: Group, m: Member, owner: number, k: number)
	if self.run and m.playing then
		Run.touch(self.run, m.id, owner, k, now())
	end
end

function Group.again(self: Group, m: Member)
	if self.run and m.playing then
		Run.skip(self.run, m.id, now())
	end
end

function Group.choose(self: Group, m: Member, what: any)
	if self.run and m.playing and (what == "more" or what == "stop") then
		Run.choose(self.run, m.id, what == "more", now())
	end
end

function Group.settings(_self: Group, m: Member, settings: any)
	Profile.set(m.profile, settings)
end

function Group.paint(self: Group, m: Member, name: any)
	if Profile.setPaint(m.profile, name) then
		tellPeople(self)
	end
end

-- Somebody is out: safe for good, in everybody's own profile, whatever happens next.
local function saved(self: Group, data: any)
	for _, m in self.members do
		if m.playing then
			local gift, quick = Profile.win(m.profile, data)
			m.gift = m.gift or gift
			m.quick = m.quick or quick
			store(m)
			local mine = table.clone(data)
			mine.gift = gift
			mine.profile = m.profile
			self.tell(m.player, "saved", mine)
			pace(m, false)
		end
	end
	tellPeople(self)
	if data.out == 1 then
		task.spawn(function()
			plan(self, data.night + 1)
		end)
	end
end

-- The night is over: buttons into the jar, everybody's own result.
local function ended(self: Group, result: Contract.Result)
	for _, m in self.members do
		if m.playing then
			local mine: any = table.clone(result)
			mine.paint = Profile.done(m.profile, mine, m.was)
			mine.best = m.quick
			mine.gift = m.gift
			mine.jar = m.profile.jar
			mine.profile = m.profile
			store(m)
			self.tell(m.player, "out", mine)
			pace(m, false)
			if result.how == "caught" then
				task.spawn(toPorch, self, m, true)
			end
		end
	end
	tellPeople(self)
end

-- What the rules say happened: characters follow, clients hear about it.
function flush(self: Group)
	local run = self.run
	if not run then
		return
	end
	for _, e in Run.take(run) do
		local data: any = e.data
		if e.topic == "again" then
			for _, m in self.members do
				if m.playing then
					m.was = m.profile.top
					m.gift, m.quick = nil, false
					task.spawn(toPorch, self, m, false)
				end
			end
		elseif e.topic == "wait" then
			for _, m in self.members do
				if m.playing then
					task.spawn(toPorch, self, m, true)
					pace(m, false)
				end
			end
		elseif e.topic == "trip" and not e.to then
			for _, m in self.members do
				if m.playing and m.built then
					letGo(m)
				end
			end
		elseif e.topic == "pause" and not data.on then
			-- a friend came while somebody had stopped the night: it goes on for both
			for _, m in self.members do
				local p = Run.player(run, m.id)
				if m.playing and m.built and p and p.where ~= "down" then
					letGo(m)
				end
			end
		elseif e.topic == "porch" then
			local m = byId(self, data.who)
			if m then
				task.spawn(toPorch, self, m, false)
			end
		elseif e.topic == "caught" then
			local m = byId(self, data.who)
			if m then
				m.profile.caught += 1
				pace(m, false)
				-- where it happened, until it goes on
				local r = root(m.player)
				if r then
					r.Anchored = true
				end
			end
		elseif e.topic == "pick" and data.what == "person" then
			local m = byId(self, data.by)
			if m then
				pace(m, true)
			end
		end
		if e.topic == "out" then
			ended(self, e.data)
		elseif e.topic == "saved" then
			saved(self, e.data)
		elseif e.to then
			local m = byId(self, e.to)
			if m then
				self.tell(m.player, e.topic, e.data)
			end
		else
			all(self, e.topic, e.data)
		end
	end
end

local function follow(self: Group, run: Run.Run, house: Contract.Night, m: Member, t: number)
	local r = root(m.player)
	if not m.built then
		return
	end
	local hum = m.player.Character and m.player.Character:FindFirstChildOfClass("Humanoid")
	if not r or not hum or hum.Health <= 0 then
		-- somebody reset their character: counts as caught, and brings a new body
		local p = Run.player(run, m.id)
		if p and p.where == "in" then
			Run.caught(run, m.id, m.id, 0, p.x, p.z, t)
		elseif p and p.where == "porch" and t - m.revived > 5 then
			m.revived = t
			task.spawn(toPorch, self, m, run.state == "choose")
		end
		return
	end
	if r.Position.Y < self.origin.Y - 9 then
		-- nobody falls for ever: back to the last good spot
		local s = m.spot
		print(`[{Config.Title}] caught a fall at {r.Position // 1}`)
		stand(m, self.origin + Vector3.new(s.x, 0, if s.room == 0 then -8 else math.max(s.z, 2)), math.pi, false)
		return
	end
	if r.Anchored or (run.pausedAt and run.state ~= "enter") then
		m.spot.t = t
		return
	end
	if t - m.spot.t < 1 / Config.SampleRate - 0.004 then
		return
	end
	local p = r.Position - self.origin
	local spot = m.spot
	local _, yaw = r.CFrame:ToOrientation()
	local loop = house.loop
	if loop and spot.room ~= 0 and math.abs(p.X - spot.x) + math.abs(p.Z - spot.z) > 4 or loop and spot.z < 0 then
		-- through a passage: their own client has carried them over, so that nobody sees it
		local l = loop :: Contract.Loop
		local home = m.loop ~= nil and l.kind ~= "doors" and l.kind ~= "mirrors" and Lies.into(l.from, p.X, p.Z) ~= nil
		if home or Lies.into(l.entry, p.X, p.Z) then
			if lies(self, m, run, house, 0, p.X, p.Z, { x = p.X, z = p.Z, yaw = yaw }, home) then
				return
			end
		end
	end
	local room = Check.step(house, spot, p.X, p.Z, t, Config.Walk, function(d)
		return Run.passes(run, d, t)
	end, Run.door(run, t) or (spot.room == 1 and spot.z < 2.2) or (spot.room == 0 and spot.z > -1.6))
	if not room then
		m.refused += 1
		if m.refused > 12 then
			-- half a second of steps that cannot be real: back to the last one that was
			m.refused = 0
			spot.t = t
			r.CFrame = CFrame.new(self.origin + Vector3.new(spot.x, p.Y, spot.z)) * r.CFrame.Rotation
		end
		return
	end
	m.refused = 0
	m.spot = { x = p.X, z = p.Z, t = t, room = room }
	if lies(self, m, run, house, room, p.X, p.Z) then
		return
	end
	-- leaning over the step while the door is shut is not going out
	local z = if room == 0 then math.min(p.Z, -0.01) else math.max(p.Z, 0.01)
	if loop and loop.kind == "doors" and run.state == "run" and run.person.by == m.id and m.freed ~= run.trip then
		z = math.max(z, 0.01) -- in the passage behind the front door: that is not the garden
	end
	Run.step(run, m.id, p.X, z, yaw, t)
end

local function trick(self: Group, run: Run.Run, loop: Contract.Loop, t: number)
	local s = self.trick
	if not s or run.pausedAt or run.state ~= "run" then
		return
	end
	local bodies, dolls = {}, {}
	for _, m in self.members do
		local p = Run.player(run, m.id)
		if m.loop and p then
			table.insert(bodies, { id = m.id, x = m.spot.x, z = m.spot.z, dancing = t - p.danced < Config.Dance })
		end
	end
	if #bodies == 0 then
		self.trick = nil
		return
	end
	for _, l in run.lines do
		for _, d in l.dolls do
			if d.state == "in" then
				table.insert(dolls, { x = d.x, z = d.z })
			end
		end
	end
	for _, e in Tricks.step(s, loop, t, bodies, dolls) do
		local m = if e.id then byId(self, e.id) else nil
		if e.what == "back" and m and m.loop then
			stray(self, m, run, loop, m.loop.home)
		else
			all(self, "trick", { sound = e.what, who = e.id })
		end
	end
	if s.version ~= self.told then
		tellTrick(self, run)
	end
end

function Group.step(self: Group, _dt: number)
	local run, house = self.run, self.plan
	if not run or not house or self.busy then
		return
	end
	local t = now()
	if run.state == "run" or run.state == "enter" then
		for _, m in self.members do
			if m.playing then
				follow(self, run, house, m, t)
			end
		end
	end
	Run.tick(run, t)
	if house.loop then
		trick(self, run, house.loop, t)
	end
	flush(self)
	if t - self.sent > 0.15 then
		self.sent = t
		for _, l in Run.fresh(run) do
			all(self, "line", l)
		end
	end
end

local tests: { [string]: (Group, Member, any) -> () } = {
	night = function(self, m, n)
		if type(n) == "number" and n == n then
			out(self, m)
			self.run = nil
			start(self, { m }, math.clamp(math.floor(n), 1, 500))
		end
	end,
	person = function(self, m)
		if self.run then
			Run.give(self.run, m.id, "person", now())
		end
	end,
	treasure = function(self, m)
		if self.run then
			Run.give(self.run, m.id, "treasure", now())
		end
	end,
	trap = function(self, m)
		if self.run then
			Run.give(self.run, m.id, "trap", now())
		end
	end,
	gate = function(self, m)
		if self.run then
			Run.give(self.run, m.id, "gate", now())
		end
	end,
	caught = function(self, m)
		local run = self.run
		local p = run and Run.player(run, m.id)
		if run and p and p.where == "in" then
			Run.caught(run, m.id, m.id, 1, p.x, p.z + 2, now())
		end
	end,
	doll = function(self)
		if self.run then
			Run.nextDoll(self.run, now())
		end
	end,
	win = function(self, m)
		if self.run then
			Run.win(self.run, m.id, now())
		end
	end,
	trip = function(self, m, n)
		if self.run and type(n) == "number" and n == n then
			Run.trip(self.run, m.id, math.clamp(math.floor(n), 2, 9), now())
		end
	end,
	crash = function(self, m)
		if self.run then
			Run.crashSoon(self.run, m.id, now())
		end
	end,
	loop = function(self, m)
		-- on the way home with the person, one step before the lie
		local run, house = self.run, self.plan
		local p = run and Run.player(run, m.id)
		local loop = house and house.loop
		if run and house and loop and p and p.where == "in" and not m.loop then
			Run.give(run, m.id, "person", now())
			if run.person.by then
				stray(self, m, run, loop, { x = house.start.x, z = 6, yaw = math.pi })
				for _, o in self.members do
					local q = Run.player(run, o.id)
					if o ~= m and o.playing and not o.loop and q and q.where == "in" then
						stray(self, o, run, loop, { x = house.start.x, z = 6, yaw = math.pi })
					end
				end
			end
		end
	end,
	jar = function(self, m, n)
		Profile.pour(m.profile, if type(n) == "number" and n == n then n else 60)
		self:hello(m)
		tellPeople(self)
	end,
	gifts = function(self, m)
		m.profile.gifts = table.clone(Profile.gifts)
		self:hello(m)
		tellPeople(self)
	end,
	nights = function(self, m, n)
		-- as if nights 1 to n were won
		if type(n) == "number" and n == n then
			m.profile.nights = math.clamp(math.floor(n), 0, 500)
			for i = 1, m.profile.nights do
				m.profile.stars[i] = m.profile.stars[i] or 1
				m.profile.best[i] = m.profile.best[i] or 0
			end
			self:hello(m)
		end
	end,
	forget = function(self, m)
		m.profile = Profile.new()
		Save.forget(m.id)
		self:title(m)
		self:hello(m)
		tellPeople(self)
	end,
	rejoin = function(self, m)
		-- what a visit tomorrow would find: written, thrown away, read again
		Save.store(m.id, m.profile)
		m.profile = Save.load(m.id)
		self:title(m)
		self:hello(m)
		tellPeople(self)
	end,
}

function Group.test(self: Group, m: Member, what: any, value: any)
	local f = if type(what) == "string" then tests[what] else nil
	if f then
		f(self, m, value)
	end
end

return Group
