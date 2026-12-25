--!strict
-- Only injected into friends.rbxl. Real clients and remotes, scripted movement and actions.
local TRIP = 1
local MISS = false -- true: Player2 stays on the pavement at the first stop and the driver honks
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Http = game:GetService("HttpService")
local me = Players.LocalPlayer
local P = require(RS:WaitForChild("Shared", 20):WaitForChild("BusPlan", 20) :: any) :: any
local Ride = require(script.Parent:WaitForChild("Ride", 20) :: any) :: any
local Hands = require(script.Parent:WaitForChild("Hands", 20) :: any) :: any
local remotes = RS:WaitForChild("Remotes", 20) :: Folder
local ask = remotes:WaitForChild("Ask", 20) :: RemoteEvent
local began = os.clock()
local finished = false
local hunt: number? = nil
local function shot(label: string)
	game:GetService("CaptureService"):CaptureScreenshot(function(id)
		print("LAB_CMD shot s" .. label .. "-" .. me.Name .. " " .. tostring(id))
	end)
end
local function say(...: any)
	print("LAB_MP", me.Name, string.format("%.2f", os.clock() - began), ...)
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
		-- on the floor, not in it: the server takes whoever hangs below it for somebody outside
		local h = (r.Parent :: Instance):FindFirstChildOfClass("Humanoid")
		local legs = if h then h.HipHeight + r.Size.Y / 2 else 3
		r.CFrame = CFrame.new(at.X, y + legs, at.Z)
		r.AssemblyLinearVelocity = Vector3.zero
	end
	task.wait(0.35)
end
local function use(at: Vector3, job: string, time: number?)
	stand(at)
	say("ASK", if time then "hold" else "use", job)
	if time then
		ask:FireServer("hold", job, true)
		task.wait(time)
		ask:FireServer("hold", job, false)
	else
		ask:FireServer("use", job)
	end
	task.wait(0.2)
end
local QUIET =
	{ moods = true, state = true, mug = true, work = true, courage = true, shop = true, rack = true, crew = true }
local tell = remotes:WaitForChild("Tell", 20) :: RemoteEvent
tell.OnClientEvent:Connect(function(what: string, d: any)
	if what == "ticket" then
		finished = true
		task.delay(1.8, shot, "report")
		task.delay(8, shot, "report-full")
	elseif what == "phase" or what == "wave" or what == "lift" or what == "inbox" or what == "curl" then
		task.delay(0.8, shot, what .. (d.phase or "") .. (d.leg or "") .. (d.user or ""))
	end
	if MISS and (what == "horn" or what == "rope") then
		for _, after in { 0.2, 0.7, 1.2, 1.7, 2.2, 2.8, 3.4, 4.2 } do
			task.delay(after, shot, string.format("miss-%s-%.1f", what, after))
		end
	end
	if what == "pop" or what == "plop" then
		hunt = d.id
	end
	if what == "boxed" then
		hunt = nil
	end
	if not QUIET[what] then
		say(what, Http:JSONEncode(d))
	end
end)
local function rows(t: any): string
	table.sort(t)
	return table.concat(t, ",")
end
local function sample(s: any)
	local st = s.state
	local kids, crew, spots, lamps, things = {}, {}, {}, {}, {}
	for id, f in s.figures do
		table.insert(
			kids,
			string.format(
				"%d/%s/%s/%s/%s/%s",
				id,
				if f.alien then "alien" else f.seat or "-",
				f.want or "-",
				f.arms or "-",
				if f.up then "up" else "-",
				f.holder or "-"
			)
		)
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
	for id, model in s.things do
		table.insert(things, tostring(id) .. (if model.Parent then "" else "/held"))
	end
	local body = workspace:FindFirstChild("BusBody")
	local door = body and body:FindFirstChild("Door") :: BasePart?
	local driver = body and body:FindFirstChild("Driver")
	local weld = driver and driver:FindFirstChild("SeatWeld") :: Weld?
	local avatar = weld and weld.Part1 and weld.Part1.Parent
	local seated = avatar and Players:GetPlayerFromCharacter(avatar :: Model)
	local r = root()
	print("LAB_SYNC " .. Http:JSONEncode({
		user = me.UserId,
		t = workspace:GetServerTimeNow(),
		phase = s.phase,
		leg = st.leg,
		driver = st.driver or 0,
		seat = if seated then seated.UserId else 0,
		door = st.door,
		doorWant = s.doorWant,
		mist = (s.veil or 0) > 0.25,
		blocked = if door then door.CanCollide else "absent",
		kids = rows(kids),
		crew = rows(crew),
		cards = rows(spots),
		saved = table.concat(st.cards, ","),
		boxed = st.boxed,
		things = rows(things),
		lamps = table.concat(lamps),
		lead = st.lead,
		coins = st.coins,
		wave = s.wave,
		at = if r then tostring(r.Position) else "-",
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
	while true do
		local s = Ride.now()
		if s.state then
			sample(s)
		end
		task.wait(0.22)
	end
end)
Ride.play()
Ride.signs:hide("title")
task.spawn(function()
	for index = 1, 60 do
		task.wait(10)
		if finished then
			return
		end
		shot(tostring(index))
	end
end)
local arrival = RS:FindFirstChild("LateArrival") :: RemoteEvent?
local cases = script.Parent:FindFirstChild("Cases")
while (not arrival and not cases and #Players:GetPlayers() < 2) or not Ride.now().state do
	task.wait(0.2)
end
if arrival and me.UserId == -1 then
	task.spawn(function()
		local stage = arrival:GetAttribute("Stage")
		while Ride.now().phase ~= (if stage == "late-stop" then "stop" else "road") do
			task.wait(0.2)
		end
		if stage == "late-wave" then
			ask:FireServer("test", "wave")
			while not Ride.now().wave do
				task.wait(0.1)
			end
		end
		say("ADD", Ride.now().phase, Ride.now().wave)
		arrival:FireServer()
	end)
end
if cases then
	(require :: any)(cases)(P, Ride, ask, stand, say, shot)
	return
end
task.wait(3)
if me.UserId == -1 and TRIP > 1 then
	ask:FireServer("test", "trip", TRIP)
	task.wait(2)
end
local function drive(s: any)
	if not s.state.driver then
		stand(P.DRIVER.Position + Vector3.new(3, 0, 1))
		Hands.look = Vector3.new(-5, 5, -60)
		ask:FireServer("wheel", true)
		task.wait(0.6)
		return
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
					break
				end
			end
		elseif s.state.broken and s.state.lead > 25 then
			slow = true
		end
		steer = math.clamp((target - s.x) * 4, -1, 1)
	end
end
local aisle = Vector3.new(0, 0, -12)
local function seat(f: any): Vector3
	return P.SEATS[f.seat].at.Position * Vector3.new(0.52, 0, 1)
end
local function help(s: any)
	local st = s.state
	if s.pull then
		use(P.LEVER.Position * Vector3.new(0.6, 0, 1), "lever", 1.3)
		return
	end
	if s.wave and not s.item then
		stand(P.IN)
		Hands.look = P.STEP_OUT.Position + Vector3.new(0, 3, 0)
		return
	end
	if s.item == "alien" then
		use(P.LOST_BOX.Position - Vector3.new(4, 0, 0), "box")
		return
	elseif s.item == "kid" then
		if s.phase == "stop" then
			use(P.FRONT_DOOR.Position - Vector3.new(3, 0, 0), "give")
		end
		return
	end
	if s.phase == "stop" then
		local stop = s.plan.legs[st.leg].stop
		for _, w in stop.waiting do
			local spot = s.cards[w.rider.id]
			if spot and (w.card.alive or w.card.line) and stop.kind ~= "rescue" then
				use(P.CARD_SPOTS[spot] - Vector3.new(3, 0, 0), "stop:" .. w.rider.id)
				return
			end
		end
		for id, spot in s.cards do
			use(P.CARD_SPOTS[spot] - Vector3.new(3, 0, 0), "wave:" .. id)
			return
		end
		for id, f in s.figures do
			local woke = false
			for _, r in s.state.riders do
				woke = woke or (r.rider.id == id and r.woke == true)
			end
			if f.up and f.seat and not f.arms and (woke or f.want == "asleep") then
				if woke then
					use(seat(f), "take:" .. id)
				else
					use(seat(f), "kid:" .. id, 1.3)
				end
				return
			end
		end
	end
	local r = root()
	if r and (math.abs(r.Position.X) > 8.4 or math.abs(r.Position.Z) > 24) then
		stand(aisle)
	end
	-- A late client may have missed the card check. Look for a duplicate
	-- face on the benches, as the solo driver does.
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
			use(seat(f), "check:" .. hunt)
			task.wait(1)
			use(seat(f), "grab:" .. hunt)
			return
		end
		if f and f.alien then
			use(f.f.model:GetPivot().Position * Vector3.new(0.6, 0, 1), "grab:" .. hunt)
			return
		end
		for id, model in s.things do
			if (id - 100) // 10 == hunt then
				use(model:GetPivot().Position * Vector3.new(0.6, 0, 1), "grab:t" .. id)
				return
			end
		end
	end
	if s.danger and s.danger.step == "here" then
		if s.danger.id == "fire" then
			if s.item == "extinguisher" then
				use(P.TEA.Position + Vector3.new(3, 0, -1), "fire", 3)
			else
				use(P.THINGS[1] * Vector3.new(0.6, 0, 1), "ext:101")
			end
			return
		elseif s.danger.id == "tapper" then
			local n = s.danger.n
			if not st.windows[n].curtain then
				use(P.WINDOWS[n].at.Position * Vector3.new(0.55, 0, 1), "curtain:" .. n)
				return
			end
		end
	end
	if s.item == "extinguisher" then
		use(P.THINGS[1] * Vector3.new(0.6, 0, 1), "ext:0")
		return
	end
	for _, thing in st.things do
		if thing.spot > 1 then
			use(P.THINGS[thing.spot] * Vector3.new(0.6, 0, 1), "grab:t" .. thing.id)
			return
		end
	end
	for id, f in s.figures do
		if f.seat and f.want and not f.up then
			Hands.look = P.SEATS[f.seat].at.Position + Vector3.new(0, 1, 0)
			if f.want == "cold" or f.want == "thirsty" then
				if f.want == "cold" and not s.item then
					use(P.BLANKETS.Position + Vector3.new(3, 0, 0), "blanket")
				elseif f.want == "thirsty" and not s.item then
					use(P.TEA.Position + Vector3.new(3, 0, -1), "mug:1")
				else
					use(seat(f), "kid:" .. id)
				end
			elseif f.want == "fight" or f.want == "scared" then
				use(seat(f), "kid:" .. id, 2.3)
			else
				continue
			end
			return
		end
	end
end
local worked = {}
local stopped: number?, honked = nil, false
while not finished do
	task.wait(0.12)
	if finished then
		break
	end
	local s = Ride.now()
	steer, slow = 0, false
	if MISS and s.phase == "stop" and s.state.leg == 1 then
		-- what happens to a friend who is still outside when the bus leaves, seen by both
		stopped = stopped or os.clock()
		if me.UserId == -1 then
			if os.clock() - (stopped :: number) > 9 and not honked then
				honked = true
				stand(P.DRIVER.Position + Vector3.new(3, 0, 1))
				ask:FireServer("wheel", true)
				task.wait(0.5)
				ask:FireServer("use", "horn")
			end
			continue
		end
		local r = root()
		if r and (r.Position - Vector3.new(22, 1.5, -20)).Magnitude > 4 then
			stand(Vector3.new(22, 0, -20))
		end
		Hands.look = Vector3.new(6, 3, -4)
		continue
	end
	if s.phase == "trouble" and s.state.work and s.state.work.done < 1 then
		if Hands.driving then
			ask:FireServer("wheel", false)
			task.wait(0.6)
		end
		local n = if me.UserId == -1 then 1 else 2
		local handles = P.FIX[s.state.work.id] or P.HANDLES
		stand(handles[n])
		Hands.look = if P.FIX[s.state.work.id] then Vector3.new(6, 0, -7) else P.TROUBLE_AT.Position
		say("OUTSIDE", s.state.work.id, n, s.state.work.done)
		if not worked[s.state.work.id] and s.state.work.done > 0.05 then
			worked[s.state.work.id] = true
			task.delay(0.5, shot, "work-" .. s.state.work.id)
		end
		ask:FireServer("hold", "work:" .. n, true)
		task.wait(0.9)
	elseif me.UserId == -1 then
		drive(s)
	else
		help(s)
	end
end
say("DONE")
