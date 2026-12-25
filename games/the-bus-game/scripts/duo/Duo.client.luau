--!strict
-- Duo benchmark driver (injected only into a temporary lab copy by scripts/duo.sh).
-- Uses real remotes and server proximity checks. Two players act like a real duo:
-- one drives, one handles cabin/kids/stations, they swap roles across legs,
-- and both work together on stops, troubles, waves, and duo moments.
local TRIP = 1
local PLAYERS = 2
local MODE = "trip" -- "trip" | "join-land" | "join-water"

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Http = game:GetService("HttpService")

local me = Players.LocalPlayer
local P = require(RS:WaitForChild("Shared", 20):WaitForChild("BusPlan", 20) :: any) :: any
local Ride = require(script.Parent:WaitForChild("Ride", 20) :: any) :: any
local Hands = require(script.Parent:WaitForChild("Hands", 20) :: any) :: any
local remotes = RS:WaitForChild("Remotes", 20) :: Folder
local ask = remotes:WaitForChild("Ask", 20) :: RemoteEvent
local tell = remotes:WaitForChild("Tell", 20) :: RemoteEvent

local began = os.clock()
local finished = false
local hunt: number? = nil
local cupsLeft = 8
local lastActionAt = 0
local currentTask = "init"
local duoMarks: { [string]: boolean } = {}
local shotDone: { [string]: boolean } = {}
local RACK = (P.SEATS[1].at.Position + P.SEATS[2].at.Position) / 2 + Vector3.new(1, 4.4, 0)

local function shot(label: string)
	if shotDone[label] then
		return
	end
	shotDone[label] = true
	game:GetService("CaptureService"):CaptureScreenshot(function(id)
		print("LAB_CMD shot s" .. label .. "-" .. me.Name .. " " .. tostring(id))
	end)
end

local function say(...: any)
	print("LAB_MP", me.Name, string.format("%.2f", os.clock() - began), ...)
end

local function markDuo(tag: string)
	if not duoMarks[tag] then
		duoMarks[tag] = true
		print("LAB_DUO_MOMENT " .. Http:JSONEncode({
			user = me.UserId,
			t = workspace:GetServerTimeNow(),
			tag = tag,
		}))
	end
end

local function root(): BasePart?
	local c = me.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function stand(at: Vector3)
	Hands.look = if at.X > 9
		then at + Vector3.new(4, 3, 0)
		elseif at.Z > 17 then Vector3.new(0, 3, -10)
		else Vector3.new(0, 3, 12)
	local r = root()
	if r and not r.Anchored and not Hands.driving then
		local y = if math.abs(at.X) > 9 or math.abs(at.Z) > 24 then P.GROUND else 0
		r.CFrame = CFrame.new(at.X, y + 3, at.Z)
		r.AssemblyLinearVelocity = Vector3.zero
	end
	task.wait(0.28)
end

local function use(at: Vector3, job: string, holdSec: number?)
	currentTask = job
	lastActionAt = workspace:GetServerTimeNow()
	stand(at)
	if holdSec then
		ask:FireServer("hold", job, true)
		local till = os.clock() + holdSec
		while os.clock() < till and not finished do
			lastActionAt = workspace:GetServerTimeNow()
			task.wait(0.15)
		end
		ask:FireServer("hold", job, false)
	else
		ask:FireServer("use", job)
	end
	lastActionAt = workspace:GetServerTimeNow()
	task.wait(0.18)
end

local QUIET = {
	moods = true,
	state = true,
	mug = true,
	work = true,
	courage = true,
	shop = true,
	rack = true,
	crew = true,
}

tell.OnClientEvent:Connect(function(what: string, d: any)
	if what == "ticket" then
		finished = true
		task.delay(1.8, shot, "report")
	elseif what == "phase" then
		if d.phase == "stop" and d.leg == 1 then
			task.delay(1.2, shot, "stop1")
		elseif d.phase == "trouble" then
			task.delay(1.2, shot, "trouble" .. tostring(d.leg or ""))
		elseif d.phase == "road" and d.leg == 2 then
			task.delay(4.0, shot, "road2")
		end
	elseif what == "wave" and d.on then
		task.delay(2.0, shot, "wave")
	elseif what == "mode" and d.pull == "done" and d.to ~= "dry" then
		task.delay(2.0, shot, "boat")
	elseif what == "rope" and d.how == "back" then
		print("LAB_JOIN_BOARD " .. Http:JSONEncode({
			user = d.user,
			by = me.UserId,
			t = workspace:GetServerTimeNow(),
			how = d.how,
			mode = Ride.now().state and Ride.now().state.mode or "unknown",
		}))
		if d.user == me.UserId then
			task.delay(0.8, shot, "joined")
		end
	elseif what == "duo" and type(d) == "table" and d.tag then
		markDuo(tostring(d.tag))
	elseif what == "charge" and type(d) == "table" and type(d.cups) == "number" then
		cupsLeft = d.cups
	end
	if what == "pop" or what == "plop" then
		hunt = d.id
	elseif what == "boxed" then
		hunt = nil
	end
	if not QUIET[what] then
		say(what, Http:JSONEncode(d))
	end
end)

local function rows(t: { string }): string
	table.sort(t)
	return table.concat(t, ",")
end

local function myMember(s: any): any
	if not s.state or not s.state.crew then
		return nil
	end
	for _, m in s.state.crew do
		if m.user == me.UserId then
			return m
		end
	end
	return nil
end

-- Count open jobs visible to the crew right now from replicated state.
local function countOpenJobs(s: any): (number, { string })
	local st = s.state
	local list: { string } = {}
	if not st or s.phase == "workshop" or s.phase == "over" then
		return 0, list
	end
	local function add(name: string)
		table.insert(list, name)
	end
	local leg = s.plan and s.plan.legs and s.plan.legs[st.leg]
	-- 1. Driving job
	if s.phase == "road" or (s.phase == "trouble" and st.work and st.work.done >= 1) then
		add("drive")
	end
	-- 2. Stop cards & sleepers
	if s.phase == "stop" then
		local spotCount = 0
		for _ in s.cards do
			spotCount += 1
		end
		for i = 1, math.min(spotCount, 2) do
			add("card" .. i)
		end
		local anyOff = false
		for id, f in s.figures do
			if f.up and f.want == "asleep" and not f.arms then
				add("sleep" .. id)
			elseif f.up then
				anyOff = true
			end
		end
		if spotCount == 0 and not anyOff then
			add("drive")
		end
	end
	-- 3. Trouble / breakdown / petrol
	if s.phase == "trouble" and st.work and st.work.done < 1 then
		if st.work.id == "petrol" then
			add("nozzle")
			for id, f in s.figures do
				if (f :: any).loo then
					add("loo" .. id)
				end
			end
		else
			add("work1")
			add("work2")
		end
	end
	-- 4. Storm wave kerb catch
	if s.wave and leg and leg.wave then
		local left = false
		for _, k in leg.wave.kids do
			local f = s.figures[k.wait.rider.id]
			if not (f and f.seat) then
				left = true
				break
			end
		end
		if left then
			add("wave_catch")
		end
	end
	-- 5. Kid wishes
	local fought: { [number]: boolean } = {}
	for id, f in s.figures do
		if f.frozen and not f.arms then
			add("frozen" .. id)
		elseif f.seat and f.want and not f.up and f.want ~= "asleep" then
			if f.want == "fight" then
				if not fought[id] then
					fought[id] = true
					for _, r in st.riders do
						if r.rider.id == id and r.with then
							fought[r.with] = true
						end
					end
					add("fight" .. id)
				end
			else
				add("wish_" .. f.want .. "_" .. id)
			end
		end
		if (f :: any).bag then
			add("thief" .. id)
		end
	end
	-- 6. Aliens (exposed, held)
	for id, f in s.figures do
		if f.alien then
			if f.holder then
				add("box" .. id)
			else
				add("chase1")
				add("chase2")
			end
		end
	end
	-- 7. Dangers
	if s.danger and s.danger.step == "here" and not s.danger.kind then
		add("danger_" .. s.danger.id)
	end
	-- 8. Drying rack & blankets (urgent when dry pile is low)
	if st.rack and #st.rack.damp > 0 and st.rack.dry <= 1 then
		add("rack_hang")
	end
	-- 9. Boat lever & leaks
	if s.pull then
		add("lever")
	end
	for _, n in st.leaks or {} do
		add("leak" .. n)
	end
	-- 10. Windows, mess, dark lamps, packing kid, curled friend, steady pour/duo prep
	local winOpen = 0
	for _, w in st.windows do
		if w.open then
			winOpen += 1
		end
	end
	if winOpen > 0 then
		add("window")
	end
	if #st.mess > 0 then
		add("mess")
	end
	local darkLamps = 0
	for _, on in st.lamps do
		if not on then
			darkLamps += 1
		end
	end
	if darkLamps > 0 then
		add("lamp")
	end
	if st.packer then
		add("packer")
	end
	for _, m in st.crew do
		if m.curled then
			add("revive" .. m.user)
		end
	end
	-- Active duo-moment state replicated on state (if present)
	if st.duoJob then
		add("duo_" .. tostring(st.duoJob))
	end
	return #list, list
end

local function syncSample(s: any)
	local st = s.state
	local kids, crew, spots, lamps, things, wins, leaks = {}, {}, {}, {}, {}, {}, {}
	local seenRider: { [number]: boolean } = {}
	for _, r in st.riders do
		local id = r.rider.id
		seenRider[id] = true
		local f = s.figures[id]
		table.insert(
			kids,
			string.format(
				"%d/%s/%s/%s/%s/%s/%s",
				id,
				tostring(r.seat or "-"),
				r.want or "-",
				tostring(r.arms or "-"),
				if r.up then "up" else "-",
				tostring(f and f.holder or "-"),
				if r.frozen then "frz" else "-"
			)
		)
	end
	for id, f in s.figures do
		if f.alien and not seenRider[id] then
			table.insert(kids, string.format("%d/alien/-/-/-/%s/-", id, tostring(f.holder or "-")))
		end
	end
	for _, m in st.crew do
		local item = if m.user == me.UserId then s.item elseif s.crew[m.user] then s.crew[m.user].item else "absent"
		table.insert(crew, string.format("%d/%s/%s", m.user, item or "-", if m.curled then "curl" else "-"))
	end
	for id, spot in s.cards do
		table.insert(spots, id .. "/" .. spot)
	end
	for _, v in st.lamps do
		table.insert(lamps, if v then "1" else "0")
	end
	for n, w in st.windows do
		table.insert(wins, string.format("%d:%d%d", n, if w.open then 1 else 0, if w.curtain then 1 else 0))
	end
	for id, model in s.things do
		table.insert(things, tostring(id) .. (if model.Parent then "" else "/held"))
	end
	for _, n in st.leaks or {} do
		table.insert(leaks, tostring(n))
	end
	table.sort(leaks)
	local mugsStr = string.format("%.1f,%.1f", st.mugs[1] or 0, st.mugs[2] or 0)
	local rackStr = if st.rack
		then string.format("%d/%d/%d", st.rack.dry or 0, #(st.rack.hang or {}), #(st.rack.damp or {}))
		else "-"
	local brokenStr = string.format(
		"%s/%s/%.1f",
		tostring(st.broken or "-"),
		tostring(st.work and st.work.id or "-"),
		if st.work then st.work.done or 0 else 0
	)
	local body = workspace:FindFirstChild("BusBody")
	local door = body and body:FindFirstChild("Door") :: BasePart?
	local driver = body and body:FindFirstChild("Driver")
	local weld = driver and driver:FindFirstChild("SeatWeld") :: Weld?
	local avatar = weld and weld.Part1 and weld.Part1.Parent
	local seated = avatar and Players:GetPlayerFromCharacter(avatar :: Model)
	print("LAB_SYNC " .. Http:JSONEncode({
		user = me.UserId,
		t = workspace:GetServerTimeNow(),
		phase = s.phase,
		leg = st.leg,
		mode = st.mode,
		driver = st.driver or 0,
		seat = if seated then seated.UserId else 0,
		door = st.door,
		doorWant = s.doorWant,
		blocked = if door then door.CanCollide else "absent",
		kids = rows(kids),
		crew = rows(crew),
		cards = rows(spots),
		saved = table.concat(st.cards, ","),
		boxed = st.boxed,
		things = rows(things),
		lamps = table.concat(lamps),
		windows = table.concat(wins, ","),
		mugs = mugsStr,
		broken = brokenStr,
		leaks = table.concat(leaks, ","),
		rack = rackStr,
		lead = st.lead,
		coins = st.coins,
		wave = s.wave,
	}))
end

local function duoSample(s: any)
	local st = s.state
	local now = workspace:GetServerTimeNow()
	local openCount, openNames = countOpenJobs(s)
	local mine = myMember(s)
	local busy = (st.driver == me.UserId and s.phase == "road")
		or (now - lastActionAt < 1.6)
		or (s.item ~= nil)
		or (s.wave and Ride.arms == true)
		or (s.phase == "trouble" and st.work and st.work.done < 1 and currentTask == "work")
	print("LAB_DUO " .. Http:JSONEncode({
		user = me.UserId,
		t = now,
		phase = s.phase,
		leg = st.leg,
		mode = st.mode,
		open = openCount,
		jobs = table.concat(openNames, ","),
		busy = busy,
		task = currentTask,
		courage = if mine then mine.courage else 100,
		curled = if mine then mine.curled else false,
		lead = st.lead,
		driver = st.driver or 0,
		crew = #st.crew,
	}))
end

while not me:GetAttribute("Ready") do
	task.wait(0.2)
end

local steer, slow = 0, false
Hands.steer = function()
	return steer
end
Hands.slow = function()
	return slow
end

task.spawn(function()
	local syncAt = 0
	local duoAt = 0
	while not finished do
		local s = Ride.now()
		local now = os.clock()
		if s.state then
			if now - syncAt >= 0.25 then
				syncAt = now
				syncSample(s)
			end
			if now - duoAt >= 1.0 then
				duoAt = now
				duoSample(s)
			end
		end
		task.wait(0.1)
	end
end)

Ride.play()
Ride.signs:hide("title")
if MODE ~= "trip" and me.UserId == -2 then
	task.delay(1.5, shot, "joined")
end

local joinEv = RS:FindFirstChild("DuoJoin") :: RemoteEvent?
while (not joinEv and #Players:GetPlayers() < PLAYERS) or not Ride.now().state do
	task.wait(0.2)
end

if joinEv and me.UserId == -1 then
	task.spawn(function()
		local target = joinEv:GetAttribute("Target")
		if target == "join-water" then
			while Ride.now().state.mode ~= "boat" do
				task.wait(0.2)
			end
		else
			while Ride.now().phase ~= "road" or Ride.now().dist < 120 do
				task.wait(0.2)
			end
		end
		print("LAB_JOIN_TRIGGER " .. Http:JSONEncode({
			t = workspace:GetServerTimeNow(),
			target = target,
			phase = Ride.now().phase,
			mode = Ride.now().state.mode,
		}))
		joinEv:FireServer()
	end)
end

task.wait(2.5)
if me.UserId == -1 and TRIP > 1 then
	ask:FireServer("test", "trip", TRIP)
	task.wait(2)
end

-- Role swap: Player -1 drives odd legs (and workshop), Player -2 drives even legs!
local function shouldDrive(s: any): boolean
	if PLAYERS == 1 or #s.state.crew <= 1 then
		return true
	end
	local leg = s.state.leg or 0
	if s.phase == "workshop" or leg == 0 then
		return me.UserId == -1
	end
	local targetLeg = if s.phase == "stop" then leg + 1 else leg
	-- Alternate driver every leg so both players drive & care!
	local wantDriver = if targetLeg % 2 == 1 then -1 else -2
	if s.state.driver == me.UserId then
		return true
	end
	if s.state.driver == nil then
		return me.UserId == wantDriver
	end
	return false
end

local function seatPos(f: any): Vector3
	return P.SEATS[f.seat].at.Position * Vector3.new(0.52, 0, 1)
end

local function drive(s: any)
	currentTask = "drive"
	lastActionAt = workspace:GetServerTimeNow()
	if s.state.driver ~= me.UserId then
		if not s.state.driver then
			stand(P.DRIVER.Position + Vector3.new(3, 0, 1))
			Hands.look = Vector3.new(-5, 5, -60)
			ask:FireServer("wheel", true)
			task.wait(0.45)
		end
		return
	end
	-- Sing if courage drops below 70 and haven't sung this leg
	local mine = myMember(s)
	if mine and mine.courage < 70 and s.phase == "road" then
		ask:FireServer("hold", "sing", true)
		task.wait(0.15)
	end
	local l = s.plan.legs[s.state.leg]
	if l and s.phase == "road" then
		local target = 0
		for _, b in l.bumps do
			local ahead = b.at * l.seconds * P.DRIVE - s.dist
			if ahead > -2 and ahead < 75 then
				target = if b.x > 0 then b.x - 0.75 else b.x + 0.75
			end
		end
		if l.wave then
			for _, k in l.wave.kids do
				local ahead = k.at * l.seconds * P.DRIVE - s.dist
				local rider = s.figures[k.wait.rider.id]
				if ahead > -8 and ahead < 130 and not (rider and rider.seat) then
					target = 0.8
					slow = ahead < 45
					if PLAYERS >= 2 then
						markDuo("storm_wave_catch")
					end
					break
				end
			end
		elseif s.state.station and s.state.station.step == "sign" and s.state.fuel < 45 then
			target = 0.9
		elseif s.state.broken and s.state.lead > 25 then
			slow = true
		end
		steer = math.clamp((target - s.x) * 4, -1, 1)
	end
end

local aisle = Vector3.new(0, 0, -10)

local function help(s: any): boolean
	local st = s.state
	local mine = myMember(s)
	if mine and mine.curled then
		if #st.crew == 1 then
			use(P.IN, "up:" .. me.UserId, 4.8)
		end
		return true
	end
	-- 1. Revive curled friend
	for _, m in st.crew do
		if m.curled and m.user ~= me.UserId then
			markDuo("friend_revive")
			use(aisle, "up:" .. m.user, 3.3)
			return true
		end
	end
	-- 2. Pull boat/wheels lever
	if s.pull then
		if PLAYERS >= 2 and st.driver and st.driver ~= me.UserId then
			markDuo("lever_while_driving")
		end
		use(P.LEVER.Position * Vector3.new(0.6, 0, 1), "lever", 1.2)
		return true
	end
	-- 3. Plug boat leaks (if present)
	for _, n in st.leaks or {} do
		local steadyHelper = PLAYERS >= 2 and st.driver and st.driver ~= me.UserId
		if steadyHelper then
			markDuo("boat_leak_cork")
		end
		use(P.LEAKS[n] * Vector3.new(0.55, 0, 1), "leak:" .. n, if steadyHelper then 1.5 else 2.7)
		return true
	end
	-- 4. Carrying alien or kid
	if s.item == "alien" then
		use(P.LOST_BOX.Position - Vector3.new(4, 0, 0), "box")
		return true
	elseif s.item == "kid" then
		for _, f in s.figures do
			if f.arms == me.UserId and (f :: any).iced then
				use(P.IN, "toss")
				return true
			elseif f.arms == me.UserId and f.frozen then
				use(RACK - Vector3.new(0, 3.6, 0), "heat")
				return true
			end
		end
		if s.phase == "stop" then
			use(P.FRONT_DOOR.Position - Vector3.new(3, 0, 0), "give")
		else
			use(aisle, "down")
		end
		return true
	end
	-- 5. Frozen kid
	for id, f in s.figures do
		if f.frozen and not f.arms and f.seat then
			use(seatPos(f), "take:" .. id)
			return true
		end
	end
	-- 6. Storm wave catch (stand at door with arms open)
	if s.wave and not s.item and PLAYERS >= 2 then
		local leg = s.plan.legs[st.leg]
		local left = false
		if leg and leg.wave then
			for _, k in leg.wave.kids do
				local f = s.figures[k.wait.rider.id]
				if not (f and f.seat) then
					left = true
					break
				end
			end
		end
		if left then
			currentTask = "wave_catch"
			lastActionAt = workspace:GetServerTimeNow()
			stand(P.IN)
			Hands.look = P.STEP_OUT.Position + Vector3.new(0, 3, 0)
			return true
		end
	end
	-- 7. Stop cards & sleepers (split spots by user id so both players act in parallel!)
	if s.phase == "stop" then
		local stop = s.plan.legs[st.leg].stop
		for _, w in stop.waiting do
			local spot = s.cards[w.rider.id]
			if spot and (w.card.alive or w.card.line) and stop.kind ~= "rescue" then
				use(
					P.CARD_SPOTS[if stop.kind == "rescue" then 2 else spot] - Vector3.new(3, 0, 0),
					"stop:" .. w.rider.id
				)
				return true
			end
		end
		local spots = {}
		for id, spot in s.cards do
			table.insert(spots, { id = id, spot = spot })
		end
		table.sort(spots, function(a, b)
			return a.spot < b.spot
		end)
		local pick = nil
		if #spots >= 2 and PLAYERS >= 2 then
			for _, entry in spots do
				if entry.spot % 2 == (if me.UserId == -1 then 1 else 0) then
					pick = entry
					break
				end
			end
		end
		pick = pick or spots[1]
		if pick then
			use(P.CARD_SPOTS[if stop.kind == "rescue" then 2 else pick.spot] - Vector3.new(3, 0, 0), "wave:" .. pick.id)
			return true
		end
		for id, f in s.figures do
			local woke = false
			for _, r in s.state.riders do
				woke = woke or (r.rider.id == id and r.woke == true)
			end
			if f.up and (woke or f.want == "asleep") and f.seat and not f.arms then
				if PLAYERS >= 2 then
					markDuo("sleep_carry")
				end
				if woke then
					use(seatPos(f), "take:" .. id)
				else
					use(seatPos(f), "kid:" .. id, 1.3)
				end
				return true
			end
		end
	end
	local r = root()
	if r and (math.abs(r.Position.X) > 8.4 or math.abs(r.Position.Z) > 24) then
		stand(aisle)
	end
	-- 8. Dangers
	if s.danger and s.danger.step == "here" and not s.danger.kind then
		if s.danger.id == "fire" then
			if PLAYERS >= 2 and st.driver and st.driver ~= me.UserId then
				markDuo("fire_while_driving")
			end
			if s.item == "extinguisher" then
				use(P.TEA.Position + Vector3.new(3, 0, -1), "fire", 2.4)
			else
				use(P.THINGS[1] * Vector3.new(0.6, 0, 1), "ext:101")
			end
			return true
		elseif s.danger.id == "tapper" then
			local n = s.danger.n
			if n and not st.windows[n].curtain then
				use(P.WINDOWS[n].at.Position * Vector3.new(0.55, 0, 1), "curtain:" .. n)
				return true
			end
		end
	end
	if s.item == "extinguisher" then
		use(P.THINGS[1] * Vector3.new(0.6, 0, 1), "ext:0")
		return true
	end
	-- 9. Costume thief with stolen item
	for id, f in s.figures do
		if (f :: any).bag then
			local p = f.f.model:GetPivot().Position
			if math.abs(p.X) < 9 then
				use(p * Vector3.new(0.55, 0, 1), "bag:" .. id)
				return true
			end
		end
	end
	-- 10. Alien hunt (duplicate face, extra thing, or exposed)
	if not hunt then
		local seen = {}
		for id, f in s.figures do
			if f.seat and not f.up and f.rider.kid then
				local other = seen[f.rider.kid]
				if other then
					hunt = math.max(id, other)
					break
				end
				seen[f.rider.kid] = id
			end
		end
	end
	if hunt then
		local f = s.figures[hunt]
		if f and f.seat then
			if PLAYERS >= 2 and st.driver and st.driver ~= me.UserId then
				markDuo("mirror_hunt")
			end
			use(seatPos(f), "check:" .. hunt)
			task.wait(1)
			use(seatPos(f), "grab:" .. hunt)
			return true
		elseif f and f.alien and not f.holder then
			use(f.f.model:GetPivot().Position * Vector3.new(0.6, 0, 1), "grab:" .. hunt)
			return true
		end
		for id, model in s.things do
			if (id - 100) // 10 == hunt then
				use(model:GetPivot().Position * Vector3.new(0.6, 0, 1), "grab:t" .. id)
				return true
			end
		end
	end
	for _, thing in st.things do
		if thing.spot > 1 then
			use(P.THINGS[thing.spot] * Vector3.new(0.6, 0, 1), "grab:t" .. thing.id)
			return true
		end
	end
	-- 11. Wet blanket in hands -> hang on rack
	if s.item == "wet" and st.rack then
		use(RACK, "rack")
		return true
	end
	-- 12. Kid wishes
	for id, f in s.figures do
		if f.seat and f.want and not f.up then
			Hands.look = P.SEATS[f.seat].at.Position + Vector3.new(0, 1, 0)
			if f.want == "cold" then
				if s.item == "blanket" then
					use(seatPos(f), "kid:" .. id)
					return true
				elseif not st.rack or st.rack.dry >= 1 then
					use(P.BLANKETS.Position + Vector3.new(3, 0, 0), "blanket")
					return true
				end
			elseif f.want == "thirsty" then
				if s.item == "cocoa" then
					use(seatPos(f), "kid:" .. id)
					return true
				else
					local n = if st.mugs[1] >= st.mugs[2] then 1 else 2
					if st.mugs[n] >= 1 then
						use(P.TEA.Position + Vector3.new(3, 0, -1), "mug:" .. n)
					elseif st.mugs[n] == 0 and cupsLeft >= 1 then
						use(P.TEA.Position + Vector3.new(3, 0, -1), "mug:" .. n)
						task.wait(0.8)
					elseif st.mugs[n] > 0 and st.mugs[n] < 1 then
						currentTask = "cocoa_wait"
						lastActionAt = workspace:GetServerTimeNow()
						task.wait(0.4)
					else
						continue
					end
					return true
				end
			elseif f.want == "hot" then
				local seat = P.SEATS[f.seat]
				local n = seat.row + (if seat.side == "L" then 0 else 5)
				use(P.WINDOWS[n].at.Position * Vector3.new(0.55, 0, 1), "window:" .. n)
				return true
			elseif f.want == "fight" or f.want == "scared" then
				use(seatPos(f), "kid:" .. id, 2.2)
				return true
			end
		end
	end
	-- 13. Damp blanket on seat -> hang on rack; or blankets blocking mirror -> push aside
	if st.rack then
		if #st.rack.damp > 0 and #st.rack.hang < (if st.parts.rack5 then 5 else 3) then
			local seatN = st.rack.damp[1]
			use(P.SEATS[seatN].at.Position * Vector3.new(0.52, 0, 1), "damp:" .. seatN)
			return true
		end
		if #st.rack.hang > 0 and not st.rack.aside and not st.parts.rackup then
			if PLAYERS >= 2 and st.driver and st.driver ~= me.UserId then
				markDuo("rack_mirror_clear")
			end
			use(RACK, "rack")
			return true
		end
	end
	-- 14. Packing kid or complaining private-school kid before stop
	if st.packer then
		use(P.IN, "stay:" .. st.packer, 2.2)
		return true
	end
	if (st.candy or 0) > 0 or s.item == "candy" then
		for _, r in st.riders do
			if r.gripes and #r.gripes > 0 and not r.sweet and r.seat then
				if s.item ~= "candy" then
					use(P.CANDY_JAR.Position + Vector3.new(0, 0, 3.2), "jar")
				else
					use(P.SEATS[r.seat].at.Position * Vector3.new(0.52, 0, 1), "candy:" .. r.rider.id)
				end
				return true
			end
		end
	end
	-- 15. Open windows, mess, dead lamps
	for n, w in st.windows do
		if w.open then
			use(P.WINDOWS[n].at.Position * Vector3.new(0.55, 0, 1), "window:" .. n)
			return true
		end
	end
	if #st.mess > 0 then
		local x = st.mess[1]
		use(Vector3.new(math.clamp(x.at.X, -4, 4), 0, math.clamp(x.at.Z, -19, 19)), "mess:" .. x.id, 2.2)
		return true
	end
	for n, on in st.lamps do
		if not on then
			use(P.LAMPS[n] * Vector3.new(0.6, 0, 1), "lamp:" .. n, 3.1)
			return true
		end
	end
	-- 16. Drink cocoa if courage < 65
	if mine and mine.courage < 65 then
		if s.item == "cocoa" then
			use(aisle, "drink", 2.2)
			return true
		else
			local n = if st.mugs[1] >= st.mugs[2] then 1 else 2
			if st.mugs[n] >= 1 or st.mugs[n] == 0 then
				use(P.TEA.Position + Vector3.new(3, 0, -1), "mug:" .. n)
				return true
			end
		end
	end
	-- 17. Pre-pour cocoa when both empty and kids on board
	if #st.riders > 0 and st.mugs[1] == 0 and st.mugs[2] == 0 and s.phase == "road" then
		use(P.TEA.Position + Vector3.new(3, 0, -1), "mug:1")
		return true
	end
	currentTask = "idle"
	return false
end

local worked: { [string]: boolean } = {}
while not finished do
	task.wait(0.12)
	if finished then
		break
	end
	local s = Ride.now()
	if not s.state then
		continue
	end
	steer, slow = 0, false
	-- Trouble / breakdown / petrol: both players work outside together!
	if s.phase == "trouble" and s.state.work and s.state.work.done < 1 then
		if Hands.driving then
			ask:FireServer("wheel", false)
			task.wait(0.45)
		end
		if s.state.work.id == "petrol" then
			if me.UserId == -1 then
				if s.state.flow and (s.state.fuel or 0) >= 97 then
					use(P.FILLER + Vector3.new(0.6, 0, 0), "nozzle")
				elseif not s.state.flow then
					use(P.PETROL, "nozzle")
				else
					currentTask = "fuel_wait"
					lastActionAt = workspace:GetServerTimeNow()
				end
			else
				if not help(s) then
					for id, f in s.figures do
						if (f :: any).loo then
							use(P.LOO, "knock:" .. id)
							break
						end
					end
				end
			end
		else
			if PLAYERS >= 2 then
				markDuo("trouble_both_" .. s.state.work.id)
			end
			local n = if me.UserId == -1 then 1 else 2
			local handles = P.FIX[s.state.work.id] or P.HANDLES
			stand(handles[n])
			Hands.look = if P.FIX[s.state.work.id] then Vector3.new(6, 0, -7) else P.TROUBLE_AT.Position
			currentTask = "work"
			lastActionAt = workspace:GetServerTimeNow()
			if not worked[s.state.work.id] and s.state.work.done > 0.05 then
				worked[s.state.work.id] = true
				task.delay(0.4, shot, "work-" .. s.state.work.id)
			end
			ask:FireServer("hold", "work:" .. n, true)
			task.wait(0.8)
		end
	elseif s.phase == "stop" then
		-- At stops, both players clear cards & sleepers in parallel, then designated driver immediately takes the wheel
		local hasStopWork = next(s.cards) ~= nil
		if not hasStopWork then
			for _, f in s.figures do
				if f.up and f.want == "asleep" and not f.arms then
					hasStopWork = true
					break
				end
			end
		end
		if hasStopWork then
			if Hands.driving then
				ask:FireServer("wheel", false)
				task.wait(0.4)
			else
				help(s)
			end
		elseif shouldDrive(s) and s.item == nil then
			drive(s)
		elseif not help(s) then
			if shouldDrive(s) then
				drive(s)
			else
				local r = root()
				if r and (math.abs(r.Position.X) > 8.4 or math.abs(r.Position.Z) > 24) then
					stand(aisle)
				end
			end
		end
	elseif PLAYERS == 1 or #s.state.crew <= 1 then
		-- Solo: help when urgent, else drive
		if Hands.driving then
			local urgent = s.pull ~= nil
				or s.item ~= nil
				or (s.danger ~= nil and s.danger.id ~= "hitchhiker" and s.danger.step == "here")
				or (#(s.state.leaks or {}) > 0)
			for _, f in s.figures do
				if (f.want and f.want ~= "asleep" and not f.up) or f.alien or (f :: any).bag or f.frozen then
					urgent = true
					break
				end
			end
			if urgent and not s.wave and s.phase == "road" then
				ask:FireServer("wheel", false)
				task.wait(0.4)
			else
				drive(s)
			end
		else
			if not help(s) then
				drive(s)
			end
		end
	elseif shouldDrive(s) then
		drive(s)
	else
		help(s)
	end
end
say("DONE")
