-- Two real clients with the real screens in one house. Not a route but a LocalScript: lab/routes/friends/run.sh puts it into a
-- copy of the place and starts lab/mp.py. Player 1 fetches the person, player 2 joins late, stands in the way of a doll, comes
-- back and is inside when player 1 gets out. Both say "One more", go in and get the next one out (tester). The second time
-- player 2 says nothing: after 10 s that is a stop. Then both go on to the next night.
local Players, RS, RunService = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("RunService")
local me = Players.LocalPlayer
local Shared = RS:WaitForChild("Shared", 20)
local Bots = require(Shared.Sim.Bots)
local client = script.Parent:WaitForChild("Client", 20)
local Watch = require(client:WaitForChild("Watch", 20))
local ask = RS:WaitForChild("Remotes", 20):WaitForChild("Ask", 10)
local Choice = require(client:WaitForChild("Choice", 20))
local function say(...) print("MP", me.Name, string.format("%.1f", os.clock() % 1000), ...) end
local seen = 0
task.spawn(function()
	while true do
		while seen < #Watch.beats do
			seen += 1
			local b = Watch.beats[seen]
			local s = ""
			if type(b.detail) == "table" then
				for _, k in { "night", "how", "who", "k", "by", "pay", "buttons", "gift", "out", "have", "lose", "lost", "more", "trip", "most", "same", "till", "shift", "top", "mark" } do if b.detail[k] ~= nil then s ..= " " .. k .. "=" .. tostring(b.detail[k]) end end
			else s = tostring(b.detail) end
			say("BEAT", b.what, s)
		end
		task.wait(0.05)
	end
end)
local function until_(f, max) local t = os.clock() while not f() and os.clock() - t < max do task.wait() end return f() end
local s = -8
local function walk(goal, off, max)
	local plan, t = Watch.plan, os.clock()
	local lane = Bots.lane(plan)
	while os.clock() - t < (max or 60) and Watch.state == "in" and Watch.plan == plan do
		local w = Watch.world
		local dir = if s < goal then 1 else -1
		if math.abs(s - goal) < 0.6 then break end
		local c = me.Character
		local r, hum = c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
		if not r or not hum then break end
		if dir == -1 and s < 10 and not w.open then hum:Move(Vector3.zero) task.wait() continue end
		local i = math.clamp(math.floor(s * 2) + 1, 1, lane.n)
		local o = math.clamp(off, -lane.left[i], lane.right[i])
		local x, z = lane.x[i] + lane.nx[i] * o, lane.z[i] + lane.nz[i] * o
		if s < 0 then x, z = plan.start.x, s end
		local to = (w.origin + Vector3.new(x, 0, z) - r.Position) * Vector3.new(1, 0, 1)
		if to.Magnitude < 2.5 then s += dir * 0.5 end
		hum:Move(if to.Magnitude > 0.2 then to.Unit else Vector3.zero, false)
		RunService.Heartbeat:Wait()
	end
	local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum:Move(Vector3.zero, false) end
end
local function dolls()
	local n, w = {}, Watch.world
	if w then for id, l in w.lines do local c = 0 for _, d in l.dolls do if d.here then c += 1 end end table.insert(n, tostring(id) .. ":" .. c) end end
	return table.concat(n, " ")
end
until_(function() return Watch.profile and Watch.state == "title" end, 40)
task.wait(3)
if me.Name:find("1") then
	ask:FireServer("begin", 1)
	until_(function() return Watch.state == "in" end, 30)
	task.wait(1)
	walk(Bots.lane(Watch.plan).length - 1, 0)
	say("carrying", Watch.world and Watch.world.carrying, "dolls", dolls())
	task.wait(1)
	walk(-5, -3, 90)
	say("end of the walk", Watch.state, "dolls", dolls())
else
	task.wait(7)
	ask:FireServer("begin")
	until_(function() return Watch.state == "in" end, 30)
	say("joined night", Watch.plan and Watch.plan.night)
	task.wait(1)
	walk(40, 0)
	say("waiting in the way, dolls", dolls(), "near", Watch.world and Watch.world.near)
	until_(function() return Watch.state == "caught" end, 30)
	say("caught?", Watch.state)
	until_(function() return Watch.state == "in" end, 30)
	s = -8
	say("back", Watch.state)
	walk(6, 3)
	say("inside again, dolls", dolls())
end
-- what stands on the screen: the patches, one head per player, and who has a gold ring because they said yes
local function screen(when)
	local root = me.PlayerGui:FindFirstChild("Choice") and me.PlayerGui.Choice:FindFirstChild("Root")
	if not root then say("SCREEN", when, "nothing") return end
	local heads, yes = 0, 0
	local row = root:FindFirstChild("Friends")
	for _, h in if row then row:GetChildren() else {} do heads += 1 if h:FindFirstChild("Yes") then yes += 1 end end
	local more, stop = root:FindFirstChild("OneMore", true), root:FindFirstChild("Stop", true)
	local clock = more and more:FindFirstChild("Timer")
	local scale = stop and stop:FindFirstChildOfClass("UIScale")
	say("SCREEN", when, "more", more ~= nil, "stop", stop ~= nil and (not scale or scale.Scale > 0.5), "heads", heads, "yes", yes, "clock", clock and string.format("%.2f", clock.Size.X.Scale))
end
until_(function() return Watch.state == "choose" end, 90)
until_(function() return Watch.beats[#Watch.beats].what == "choose" or Watch.beats[#Watch.beats].what == "vote" end, 5)
say("choose?", Watch.state)
task.wait(1)
screen("asked")
-- the same thing E does. Player 1 at once, player 2 a little later
if not me.Name:find("1") then task.wait(2) end
Choice.key("more")
task.wait(0.4)
screen("I said more")
until_(function() return Watch.state == "in" end, 12)
s = -8
say("trip", Watch.trip and Watch.trip.trip, Watch.trip and Watch.trip.person.name, Watch.state)
walk(8, if me.Name:find("1") then 2 else -2)
local r = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
say("inside for the second time", Watch.state, "z", r and math.floor(r.Position.Z - Watch.world.origin.Z), "dolls", dolls())
if me.Name:find("1") then
	task.wait(1)
	ask:FireServer("test", "win")
end
until_(function() return Watch.state == "choose" end, 20)
task.wait(2)
until_(function() return Choice.isOpen() end, 5)
if me.Name:find("1") then Choice.key("more") end
task.wait(2)
screen("player 2 says nothing")
until_(function() return Watch.state == "out" end, 20)
say("out?", Watch.state)
task.wait(8)
if me.Name:find("1") then ask:FireServer("next") end
until_(function() return Watch.plan and Watch.plan.night == 2 and Watch.state == "in" end, 20)
say("night", Watch.plan and Watch.plan.night, Watch.state)
