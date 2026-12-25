--!strict
-- Two clients on a shared clock. Only setup, resets and simulated rejoins use Studio test commands.
local Players = game:GetService("Players")
local me = Players.LocalPlayer
local gate = game:GetService("ReplicatedStorage"):WaitForChild("CoopTest", 20) :: RemoteEvent
local first = me.UserId == -1
local other = if first then -2 else -1

return function(P: any, Ride: any, ask: RemoteEvent, stand: (Vector3) -> (), say: any, shot: any)
	local mode = gate:GetAttribute("Mode")
	if mode == "drop-curled" and first then
		assert(Ride.now().phase == "workshop")
		say("ADD", Ride.now().phase)
		gate:FireServer("add")
	end
	gate:FireServer("ready")
	local function waitFor(name: string, condition: (any) -> any)
		local limit = os.clock() + (if name == "start" or name == "road" then 100 else 55) -- a stop where nobody does anything lasts 73 s
		while not condition(Ride.now()) do
			assert(os.clock() < limit, "Timeout waiting for " .. name)
			task.wait(0.1)
		end
		say("CASE", name)
	end
	waitFor("start", function()
		return workspace:GetAttribute("CoopStart")
	end)
	local base = workspace:GetAttribute("CoopStart") :: number
	local function at(n: number)
		local delay = base + n - workspace:GetServerTimeNow()
		if delay > 0 then
			task.wait(delay)
		end
	end
	local function send(topic: string, a: any, b: any?)
		say("ASK", topic, a, b)
		ask:FireServer(topic, a, b)
	end
	local function disconnect()
		local service = game:GetService("StudioTestService")
		if service:CanLeaveTest() then
			service:LeaveTest()
		else
			me:Kick("lab disconnect")
		end
	end
	local function rejoin()
		local phase, old = Ride.now().phase, me.Character
		say("REJOIN", phase, Ride.now().item)
		gate:FireServer("rejoin")
		task.spawn(function()
			waitFor("body " .. phase, function()
				local c = me.Character
				local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
				return c ~= old and r and math.abs(r.Position.X) < 9 and math.abs(r.Position.Z) < 24
			end)
		end)
	end
	local function together(where: Vector3, n: number, what: string)
		stand(where)
		at(n)
		send("use", what)
	end
	local wheel = P.DRIVER.Position + Vector3.new(3, 0, 1)
	-- one press has to be enough: a second one would hide a server that does not answer
	local function drive(name: string)
		stand(wheel)
		send("wheel", true)
		waitFor("wheel " .. name, function(s)
			return s.state.driver == me.UserId
		end)
	end
	local function resume()
		waitFor("friend gone", function(s)
			return #s.state.crew == 1 and Players:GetPlayerByUserId(other) == nil
		end)
		drive("alone driving")
		local from, leg = Ride.now().dist, Ride.now().state.leg
		waitFor("moving", function(s)
			-- every road counts from 0 again
			return s.dist > (if s.state.leg == leg then from else 0) + 10
				and s.phase == "road"
				and s.state.driver == me.UserId
		end)
		shot("alone")
		say("DROP_DONE", mode)
	end
	local box = P.LOST_BOX.Position - Vector3.new(4, 0, 0)
	at(0)
	if mode == "drop-curled" then
		assert(Ride.now().phase == "workshop", "missed workshop")
		shot("joinWorkshop")
	end
	if not first then
		rejoin()
	end
	at(1)
	stand(wheel)
	at(2)
	send("wheel", true)
	at(4.5)
	send("wheel", false)
	at(5.2)
	together(P.THINGS[1] * Vector3.new(0.6, 0, 1), 6, "ext:101")
	at(7)
	if Ride.now().item == "extinguisher" then
		send("use", "foam:" .. other)
		at(7.6)
		send("use", "ext:101")
	end
	at(8)
	local cocoa = P.TEA.Position + Vector3.new(3, 0, -1)
	together(cocoa, 9, "mug:1")
	at(13)
	send("use", "mug:1")
	at(14)
	if Ride.now().item == "cocoa" then
		send("hold", "drink", true)
	end
	at(17)
	send("hold", "drink", false)
	together(box, 19, "put:" .. other)
	at(20)
	shot("box")
	at(23)
	if first then
		drive("to the stop")
	end
	waitFor("stop", function(s)
		return s.phase == "stop" and next(s.cards)
	end)
	if not first then
		rejoin()
	end
	task.wait(1)
	shot("joinStop")
	if not first then
		-- Keep the kids happy enough to help when both coats curl up.
		task.wait(5.5) -- the rope brings us aboard after six seconds
		for n, window in Ride.now().state.windows do
			if window.open then
				stand(P.WINDOWS[n].at.Position * Vector3.new(0.55, 0, 1))
				send("use", "window:" .. n)
			end
		end
	end
	-- nobody gets on by himself: one lets the kids in and sends the fake ones away
	while first and Ride.now().phase == "stop" do
		local now = Ride.now()
		for _, w in now.plan.legs[now.state.leg].stop.waiting do
			local spot = now.cards[w.rider.id]
			if spot then
				stand(P.cardSpot(now.plan.legs[now.state.leg].stop, spot) - Vector3.new(3, 0, 0))
				send("use", (if w.card.alive or w.card.line then "stop:" else "wave:") .. w.rider.id)
				break
			end
		end
		task.wait(0.4)
	end
	waitFor("road", function(s)
		return s.phase == "road" and s.state.leg >= 2
	end)
	base = Ride.now().state.since
	at(1)
	stand(wheel)
	at(2)
	if first then
		send("wheel", true)
	else
		send("test", "scare", 110)
	end
	at(3)
	if first then
		send("wheel", false)
	end
	at(4)
	if first then
		send("hold", "up:-2", true)
	end
	at(8)
	if first then
		send("hold", "up:-2", false)
		stand(P.BLANKETS.Position + Vector3.new(3, 0, 0))
		send("use", "blanket")
		for i, f in Ride.now().figures do
			if f.want == "cold" and f.seat then
				stand(P.SEATS[f.seat].at.Position * Vector3.new(0.52, 0, 1))
				send("use", "kid:" .. i)
				break
			end
		end
		stand(wheel)
	end
	shot("helped")
	at(9)
	if not first then
		send("test", "scare", 110)
	end
	at(10)
	if mode == "drop-curled" then
		if first then
			resume()
		else
			for _, m in Ride.now().state.crew do
				if m.user == me.UserId and m.curled then
					say("DISCONNECT", "curled")
					return disconnect()
				end
			end
			error("not curled before disconnect")
		end
		return
	end
	if not first then
		rejoin()
	end
	at(11)
	if first then
		send("wheel", true)
	end
	at(13)
	if first then
		gate:FireServer("reset")
	end
	at(17)
	shot("reset")
	local character = me.Character
	local h = character and character:FindFirstChildOfClass("Humanoid")
	say("RESET", h and h.Health, h and h.WalkSpeed, h and h.Sit, Ride.now().state.driver)
	assert(
		h and h.Health > 0 and h.WalkSpeed == P.WALK and not h.Sit and not Ride.now().state.driver,
		"stale seat or movement after reset"
	)
	at(18)
	if first then
		send("wheel", false)
	end
	at(19)
	stand(Vector3.new(0, 0, -4))
	at(20)
	-- only a friend gets you up (Tune.KIDS_HELP), so never both at once: that ends the trip after three seconds
	if not first then
		send("test", "scare", 110)
	end
	at(22)
	shot("down")
	at(34)
	for _, m in Ride.now().state.crew do
		if m.user == other and m.curled then
			send("hold", "up:" .. other, true)
			task.wait(3.5)
			send("hold", "up:" .. other, false)
		end
	end
	at(39)
	shot("recovered")
	for _, m in Ride.now().state.crew do
		assert(not m.curled, "a friend did not get up again")
	end
	if first then
		send("test", "sleeper")
	end
	waitFor("sleeper", function(s)
		for _, f in s.figures do
			if f.want == "asleep" and f.seat then
				return true
			end
		end
		return false
	end)
	local id, where
	for i, f in Ride.now().figures do
		if f.want == "asleep" and f.seat and (not id or i < id) then
			id, where = i, P.SEATS[f.seat].at.Position * Vector3.new(0.5, 0, 1)
		end
	end
	if first then
		drive("home")
	else
		stand(where)
	end
	waitFor("home", function(s)
		return s.phase == "stop"
	end)
	if first and mode ~= "drop-sleeper" then
		stand(where)
	end
	base = Ride.now().state.since
	at(0.2)
	if mode ~= "drop-sleeper" or not first then
		send("hold", "kid:" .. tostring(id), true)
		at(1.5)
		send("hold", "kid:" .. tostring(id), false)
		send("use", "take:" .. tostring(id))
	end
	at(2)
	if mode == "drop-sleeper" and not first then
		assert(Ride.now().item == "kid", "no sleeper before disconnect")
		say("DISCONNECT", "sleeper", id)
		return disconnect()
	end
	if Ride.now().item == "kid" then
		rejoin()
	end
	at(3)
	-- a kid whose carrier has left sits on a bench again
	local kid = Ride.now().figures[id]
	if mode == "drop-sleeper" and kid and kid.seat then
		stand(P.SEATS[kid.seat].at.Position * Vector3.new(0.5, 0, 1))
	end
	at(3.5)
	send("use", "take:" .. tostring(id))
	at(5)
	if Ride.now().item == "kid" then
		stand(P.FRONT_DOOR.Position - Vector3.new(3, 0, 0))
		send("use", "give")
		task.wait(0.6)
		stand(wheel)
	end
	at(10)
	assert(table.find(Ride.now().state.home, id), "friend failed to bring sleeper home")
	say("CASE", "sleeper home", id)
	if mode == "drop-sleeper" then
		return resume()
	end
	at(11)
	if first then
		send("test", "trip", 2)
	end
	at(14)
	stand(wheel)
	if first then
		send("wheel", true)
	end
	waitFor("second trip", function(s)
		return s.phase == "road" and s.plan.trip == 2
	end)
	if first then
		send("test", "wave")
	end
	waitFor("wave", function(s)
		return s.wave
	end)
	if not first then
		rejoin()
	end
	task.wait(2)
	shot("joinWave")
	task.wait(6)
	if first then
		say("DISCONNECT", Ride.now().state.driver)
		assert(Ride.now().state.driver == me.UserId, "driver missing before disconnect")
		disconnect()
	else
		waitFor("driver gone", function(s)
			return #s.state.crew == 1 and not s.state.driver
		end)
		stand(wheel)
		send("wheel", true)
		waitFor("handoff", function(s)
			return s.state.driver == me.UserId
		end)
		shot("handoff")
		say("CASES_DONE")
	end
end
