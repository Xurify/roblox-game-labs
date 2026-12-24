-- Only for scripts/friends.sh: every client plays by itself, so that one PC can test a bus with several people.
-- The first one drives, the others look after the kids and hunt. After 60 s the second one leaves the bus and comes back (saved,
-- loaded, on the rope through the back), after 150 s the driver's connection breaks for good. The trip has to go on both times.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local me = Players.LocalPlayer
while not me:GetAttribute("Ready") do
	task.wait(0.2)
end
local BusPlan = require(RS.Shared.BusPlan) :: any
local Ride = require(script.Parent.Ride) :: any
local Hands = require(script.Parent.Hands) :: any
local ask = RS.Remotes.Ask
local began = os.clock()
local steer = 0
Hands.steer = function()
	return steer
end
local function say(...)
	print("LAB_MP", me.Name, string.format("%.1f", os.clock() - began), ...)
end
local function root(): BasePart?
	local c = me.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function stand(at: Vector3)
	local r = root()
	if r and not r.Anchored then
		r.CFrame = CFrame.new(at.X, (if math.abs(at.X) > 9 or math.abs(at.Z) > 24 then BusPlan.GROUND else 0) + 3, at.Z)
	end
	task.wait(0.35)
end
local QUIET =
	{ moods = true, state = true, mug = true, work = true, courage = true, shop = true, rack = true, cards = true }
RS.Remotes.Tell.OnClientEvent:Connect(function(what, d)
	if not QUIET[what] then
		local s = ""
		if type(d) == "table" then
			for _, k in
				{ "id", "user", "want", "item", "phase", "leg", "how", "by", "why", "lead", "coins", "trip", "n" }
			do
				if d[k] ~= nil and type(d[k]) ~= "table" then
					s ..= k .. "=" .. tostring(d[k]) .. " "
				end
			end
		end
		say(what, s)
	end
end)
local function first(): boolean
	for _, p in Players:GetPlayers() do
		if p.UserId > me.UserId then
			return false -- test players have the numbers -1, -2, -3
		end
	end
	return true
end
task.wait(1)
Ride.play()
local left, bye = false, false
while true do
	task.wait(0.2)
	local s = Ride.now()
	local st = s.state
	local t = os.clock() - began
	steer = 0
	if not st then
		continue
	end
	if t > 60 and me.UserId == -2 and not left then
		left = true
		say("LEAVES the bus and comes back, kids", #st.riders)
		ask:FireServer("test", "late")
		task.wait(8)
		say("BACK, phase", Ride.now().phase, "leg", Ride.now().state.leg)
	elseif t > 150 and me.UserId == -1 and not bye then
		bye = true
		say("CONNECTION BREAKS while driving", tostring(Hands.driving))
		me:Kick("test")
		return
	end
	local boss = first()
	local item = s.item
	if item == "alien" then
		stand(BusPlan.LOST_BOX.Position - Vector3.new(3, 0, 0))
		ask:FireServer("use", "box")
	elseif s.phase == "trouble" and st.work and st.work.done < 1 then
		local n = if boss then 1 else 2
		stand(BusPlan.HANDLES[n])
		ask:FireServer("hold", "work:" .. n, true)
		task.wait(1)
	elseif s.phase == "stop" then
		local done = false
		for _, w in s.plan.legs[st.leg].stop.waiting do
			local spot = s.cards[w.rider.id]
			if spot and w.card.alive and not boss then
				stand(BusPlan.CARD_SPOTS[spot] - Vector3.new(4, 0, 0))
				ask:FireServer("use", "stop:" .. w.rider.id)
				done = true
			end
		end
		if not done and (math.abs(me.Character and root() and (root() :: BasePart).Position.X or 0) > 8.4) then
			stand(Vector3.new(0, 0, -12))
		end
		if boss and not st.driver then
			stand(BusPlan.DRIVER.Position + Vector3.new(3, 0, 1))
			ask:FireServer("wheel", true)
		end
	elseif boss and not st.driver then
		stand(BusPlan.DRIVER.Position + Vector3.new(3, 0, 1))
		ask:FireServer("wheel", true)
		task.wait(0.5)
	elseif not boss then
		local did = false
		for id, f in s.figures do
			if f.alien then
				stand(f.f.model:GetPivot().Position * Vector3.new(0.6, 0, 1))
				ask:FireServer("use", "grab:" .. id)
				did = true
				break
			end
		end
		if not did then
			for id, f in s.figures do
				if f.seat and f.want and not f.up then
					local at = BusPlan.SEATS[f.seat].at.Position * Vector3.new(0.5, 0, 1)
					if f.want == "cold" or f.want == "thirsty" then
						if f.want == "cold" then
							stand(BusPlan.BLANKETS.Position + Vector3.new(3, 0, 0))
							ask:FireServer("use", "blanket")
						else
							stand(BusPlan.TEA.Position + Vector3.new(3, 0, 0))
							ask:FireServer("use", "mug:1")
							task.wait(if st.mugs[1] >= 1 then 0.2 else 3.4)
							ask:FireServer("use", "mug:1")
						end
						task.wait(0.4)
						stand(at)
						ask:FireServer("use", "kid:" .. id)
					else
						stand(at)
						ask:FireServer("hold", "kid:" .. id, true)
						task.wait(2.3)
						ask:FireServer("hold", "kid:" .. id, false)
					end
					break
				end
			end
		end
	end
end
