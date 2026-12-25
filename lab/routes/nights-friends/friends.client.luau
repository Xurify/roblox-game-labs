-- Two real clients in nights NIGHTS: each does half. lab/routes/nights-friends/run.sh puts this into a copy of the place.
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
	if first then wait(function() for _, p in Watch.people or {} do end return #Players:GetPlayers() > 1 end, 5) task.wait(5) end
	say("NIGHT", Watch.plan.night, Watch.state)
	return Watch.world
end
wait(function() return Watch.profile and Watch.state == "title" end, 40)
task.wait(2)
local Tricks = require(RS.Shared.Sim.Tricks)
for _, n in { NIGHTS } do
	local w = together(n)
	local loop, e = w.plan.loop, w.elsewhere
	local x0 = w.plan.start.x
	if not first then task.wait(3) end
	go(x0 + (if first then 2 else -2), 5, 4)
	task.wait(if first then 3 else 0)
	if first then ask:FireServer("test", "loop") end
	wait(function() return e.inside and (loop.kind == "backwards" or e.room.state) end, 15) task.wait(1.4)
	local room = e.room
	local function s() return room.state end
	local both = 0 for _ in e.where do both += 1 end
	say("IN", n, loop.kind, e.inside, "both", both)
	local k = loop.kind
	if k ~= "backwards" and not s() then continue end
	if k == "train" then
		if first then go(s().station.x, s().station.z, 9) else task.wait(5) go(s().pedals[1].x, s().pedals[1].z, 9) go(s().pedals[1].x - 8, s().pedals[1].z, 3) go(s().station.x, s().station.z, 9) end
		say("RIDES", wait(function() return room.put ~= nil end, 22)) wait(function() return room.put == nil end, 8)
	elseif k == "kids" then
		local see = {} for i, kid in room.bits.kids do see[i] = if kid.sheet.Parent then "sheet" else "kid" end say("SEES", table.concat(see, " "), "real", s().kid)
		if first then local a = s().stools[s().kid] go(a.x, loop.z - 6) go(a.x, a.z + 2.6, 4) else go(loop.x + 14, loop.z - 3) end
		say("OPEN", wait(function() return s().open end, 10))
	elseif k == "walls" then
		if first then go(loop.x0 + 26, loop.z0 + 15) go(loop.x0 + 56, loop.z0 + 15) say("BARS", wait(function() return s().open end, 12)) go(loop.x0 + 68, loop.z0 + 15)
		else go(s().plate.x, s().plate.z) task.wait(9) go(loop.x0 + 26, loop.z0 + 15) go(loop.x0 + 56, loop.z0 + 15) say("BARS by a doll", wait(function() return s().open end, 20)) go(loop.x0 + 68, loop.z0 + 15) end
	elseif k == "swap" then
		for i, m in s().order do
			local at, lane = s().marks[m], loop.z0 + 18.5
			if (here() - v3(at.x, here().Y, at.z)).Magnitude > 14 then go(here().X, lane) go(at.x, lane) end
			go(at.x, at.z, 5)
			if s().dances[i] then ask:FireServer("use", "dance") end
			wait(function() return not s() or (s().steps[tostring(me.UserId)] or 0) >= i end, 3)
		end
		say("OPEN", wait(function() return s().open end, 14))
	elseif k == "follow" then
		local on, off = 0, 0
		for _ = 1, 100 do local x, z, _, _, l = Tricks.guide(s(), workspace:GetServerTimeNow()) if z > loop.z0 and l == 0 then if room.bits.lamp.Position.Y > -100 then on += 1 else off += 1 end end task.wait(0.05) end
		say("GUIDE seen", on, "hidden", off)
	elseif k == "dark" then
		task.wait(if first then 0 else 1) go(loop.x - 10, loop.z0 + 8) go(loop.x + 10, loop.z0 + 8) go(loop.x + (if first then 14 else -14), loop.z0 + 22) task.wait(6)
		local n1 = 0 for _, l in room.bits.lamps do if l.Position.Y > -100 then n1 += 1 end end say("LAMPS", n1)
	elseif k == "backwards" then
		workspace.CurrentCamera.CFrame = CFrame.lookAt(workspace.CurrentCamera.CFrame.Position, workspace.CurrentCamera.CFrame.Position + v3(0, -0.2, 5)) task.wait(0.5)
		local t = room.bits.trails[1] say("PRINTS at", t and math.floor(t.Position.X - w.origin.X - loop.x), "mine", math.floor(loop.exits[e.where[me.UserId].right].x - loop.x))
	end
	-- out, one after the other
	if not first then task.wait(2.5) end
	if e.inside and (k == "backwards" or s()) then
		local x = loop.exits[if k == "backwards" then e.where[me.UserId].right else s().right]
		if k ~= "follow" then
			go(x.x, x.z + (if k == "backwards" then 14 else 6), 9)
			local t = os.clock()
			while e.inside and os.clock() - t < 5 do
				local c = workspace.CurrentCamera
				c.CFrame = CFrame.lookAt(c.CFrame.Position, c.CFrame.Position + v3(0, 0, if k == "backwards" then 5 else -5))
				me.Character.Humanoid:MoveTo(w.origin + v3(x.x, 3, x.z - 8)) task.wait(0.05)
			end
		end
	end
	task.wait(0.7)
	say("LEFT", n, not e.inside, Watch.state)
	task.wait(if first then 3 else 1)
end
say("DONE")
