-- Two real clients in nights 1 to 3: who lifts the crate, whose prints each of them sees in the hall of doors, and how both
-- get out of the room again. lab/routes/lies-friends/run.sh puts this LocalScript into a copy of the place.
local Players, RS = game:GetService("Players"), game:GetService("ReplicatedStorage")
local me = Players.LocalPlayer
local client = script.Parent:WaitForChild("Client", 20)
local Watch = require(client:WaitForChild("Watch", 20))
local ask = RS:WaitForChild("Remotes", 20):WaitForChild("Ask", 10)
local v3, first = Vector3.new, me.Name:find("1") ~= nil
local function say(...) print("MP", me.Name, string.format("%.1f", os.clock() % 1000), ...) end
local function wait(f, max) local t = os.clock() while not f() and os.clock() - t < max do task.wait(0.05) end return f() end
local seen = 0
local LOUD = { go = 1, lift = 1, loop = 1, caught = 1, saved = 1, choose = 1, night = 1 }
task.spawn(function() while true do while seen < #Watch.beats do seen += 1 local b = Watch.beats[seen] if LOUD[b.what] then local d = b.detail say("BEAT", b.what, type(d) == "table" and `who={d.who} on={d.on} right={d.right} wrong={d.wrong} night={d.night} by={d.by} out={d.out}` or tostring(d)) end end task.wait(0.05) end end)
local function here() return me.Character.HumanoidRootPart.Position - Watch.world.origin end
local function go(x, z, max)
	local t = os.clock()
	while os.clock() - t < (max or 8) and me.Character and me.Character:FindFirstChild("HumanoidRootPart") do
		local d = v3(x, 0, z) - here() * v3(1, 0, 1)
		local hum = me.Character:FindFirstChildOfClass("Humanoid")
		if d.Magnitude < 1 or d.Magnitude > 200 then hum:Move(Vector3.zero) return true end
		workspace.CurrentCamera.CFrame = CFrame.lookAt(workspace.CurrentCamera.CFrame.Position, Watch.world.origin + v3(x, 4, z) + d.Unit * 6)
		hum:MoveTo(me.Character.HumanoidRootPart.Position + d)
		task.wait(0.05)
	end
	return false
end
local function together(n)
	local old = Watch.world
	if first then
		ask:FireServer("test", "nights", n - 1) task.wait(0.4)
		ask:FireServer("test", "night", n)
	else
		if n > 1 then ask:FireServer("title") end
		task.wait(5) ask:FireServer("begin")
	end
	wait(function() return Watch.state == "in" and Watch.world ~= old and Watch.plan.night == n end, 30)
	task.wait(if first then 6 else 1.5)
	say("NIGHT", Watch.plan.night, Watch.state)
	return Watch.world
end
wait(function() return Watch.profile and Watch.state == "title" end, 40)
task.wait(2)
-- night 1: player 2 lifts the crate, player 1 stands before it
local w = together(1)
local b, x0 = Watch.plan.block, Watch.plan.start.x
go(x0 + (if first then 1 else -2), 5)
if first then go(b.x, b.z - 4) wait(function() return Watch.lifted end, 15) task.wait(2.2)
else go(b.little.x, b.little.z - 5.6) task.wait(2) say("target", Watch.target) ask:FireServer("use", "lift") task.wait(2.2) end
say("LIFTED", Watch.lifted, "began", Watch.began ~= nil, "lines", w.lines[me.UserId] ~= nil)
if first then say("THROUGH", go(b.x, b.z + 7, 4)) end
for n = 2, 3 do
	w = together(n)
	local loop, e = w.plan.loop, w.elsewhere
	x0 = w.plan.start.x
	local far = {}
	for _, r in w.plan.route do if (r.x < 0 or r.z > 20) and #far < 2 then table.insert(far, r) end end
	go(x0 + (if first then 1 else -2), 6)
	if n == 3 then for _, r in far do go(r.x, r.z) end end
	if first then ask:FireServer("test", "person") end
	wait(function() return w.carrier ~= nil end, 8)
	if n == 3 then for i = #far, 1, -1 do if not e.inside then go(far[i].x, far[i].z, 5) end end if not e.inside then go(x0, 6, 4) end
	elseif first then go(x0 + 9, 7) wait(function() return w.open end, 14) task.wait(1.6) go(x0 + 1, 3, 3) go(x0 + 0.2, -7, 3)
	else go(x0 + 9, 13, 3) end
	wait(function() return e.inside end, 20)
	task.wait(1.5)
	local both = 0 for _ in e.where do both += 1 end
	local mine = e.where[me.UserId]
	local xs = {} for _, p in e.trails do xs[math.floor((p.Position.X - w.origin.X - loop.x) / 11 + 2.5 + 0.5)] = true end
	local at = {} for i in xs do table.insert(at, i) end
	say("IN THERE", e.inside, "both", both, "my door", mine and mine.right, "prints I see at", table.concat(at, ","), "figures", #e.panes)
	go(loop.exits[3].x + (if first then -2 else 2), loop.exits[3].z + 13) task.wait(if first then 4 else 1)
	mine = e.where[me.UserId]
	if mine then local x = loop.exits[mine.right] go(x.x, x.z + 8) go(x.x, x.z + (if n == 2 then -7 else 0.5), 5) end
	task.wait(1)
	say("OUT OF IT", not e.inside, Watch.state, here())
	if n == 3 then if first then go(x0 + 8, 8) wait(function() return w.open end, 14) task.wait(1.3) go(x0, 3) go(x0, -1.5, 2) end end
	wait(function() return Watch.state == "choose" end, 14)
	say("END OF NIGHT", n, Watch.state)
	task.wait(1)
end
say("DONE")
