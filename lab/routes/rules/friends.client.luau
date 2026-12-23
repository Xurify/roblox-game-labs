-- Two real clients in one house (lab/mp.py). Not a route: a LocalScript for the place built from lab/out/rules/mp/mp.project.json.
local Players, RS, RunService = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("RunService")
local me = Players.LocalPlayer
local Shared = RS:WaitForChild("Shared", 20)
local Bots = require(Shared.Sim.Bots)
local remotes = RS:WaitForChild("Remotes", 20)
local ask, tell = remotes:WaitForChild("Ask", 10), remotes:WaitForChild("Tell", 10)
local S = { s = -8, picks = {} }
local function now() return workspace:GetServerTimeNow() end
local function say(...) print("MP", me.Name, string.format("%.1f", os.clock() % 1000), ...) end
tell.OnClientEvent:Connect(function(topic, d)
	if topic ~= "line" and topic ~= "buttons" and not (topic == "pick" and d.what == "button") then
		local s = ""
		if type(d) == "table" then for _, k in { "who", "owner", "k", "by", "what", "how", "most", "x", "z" } do if d[k] ~= nil then s ..= " " .. k .. "=" .. tostring(d[k]) end end end
		if topic == "players" then for _, p in d do s ..= " " .. p.name .. (if p.playing then "*" else "") end end
		say(topic, s)
	end
	if topic == "hello" then S.hello = d
	elseif topic == "night" then
		S.plan, S.origin = d.plan, d.origin
		for _, r in d.plan.rooms do
			local p = Instance.new("Part")
			p.Anchored, p.Size, p.Position = true, Vector3.new(r.w * 10, 1, r.d * 10), d.origin + Vector3.new((r.x + r.w / 2) * 10, -0.5, (r.z + r.d / 2) * 10)
			p.Parent = workspace
		end
		local p = Instance.new("Part")
		p.Anchored, p.Size, p.Position = true, Vector3.new(60, 1, 40), d.origin + Vector3.new(d.plan.start.x, -0.5, -20)
		p.Parent = workspace
		S.lane = Bots.lane(d.plan)
		ask:FireServer("built")
	elseif topic == "caught" then if d.who == me.UserId then S.down = true end
	elseif topic == "porch" then if d.who == me.UserId then S.down, S.s = false, -8 end
	elseif topic == "again" then S.down, S.s = false, -8
	elseif topic == "pick" and d.what == "person" then S.person = d.by
	elseif topic == "drop" then S.person = nil
	elseif topic == "out" then S.out = d say("OUT buttons", d.buttons, "lines", #d.routes, "gift", d.gift) end
end)
local function walk(goal, off, max)
	local lane, t = S.lane, os.clock()
	while os.clock() - t < (max or 40) and not S.down and not S.out do
		local dir = if S.s < goal then 1 else -1
		if math.abs(S.s - goal) < 0.6 then break end
		local c = me.Character
		local r, hum = c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
		if not r or not hum then break end
		local i = math.clamp(math.floor(S.s * 2) + 1, 1, lane.n)
		local x, z = lane.x[i] + lane.nx[i] * off, lane.z[i] + lane.nz[i] * off
		if S.s < 0 then x, z = S.plan.start.x + off, S.s end
		local to = (S.origin + Vector3.new(x, 0, z) - r.Position) * Vector3.new(1, 0, 1)
		if to.Magnitude < 2.5 then S.s += dir * 0.5 end
		hum:Move(if to.Magnitude > 0.2 then to.Unit else Vector3.zero, false)
		RunService.Heartbeat:Wait()
	end
	local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum:Move(Vector3.zero, false) end
end
local function wait_(f, max) local t = os.clock() while not f() and os.clock() - t < max do task.wait() end end
wait_(function() return S.hello end, 20)
local first = me.Name:find("1") ~= nil
if first then
	ask:FireServer("begin", 1)
	wait_(function() return S.lane end, 10) task.wait(1)
	walk(S.lane.length, 1.5)
	say("I have", tostring(S.person == me.UserId), "at", now())
	walk(150, 1.5)
	ask:FireServer("test", "caught")
	local t = now()
	wait_(function() return S.down end, 3) wait_(function() return not S.down end, 20)
	say("in again after", now() - t)
	task.wait(0.3)
	walk(12, 1)
	wait_(function() return S.out end, 25)
else
	task.wait(4) -- comes in late
	ask:FireServer("begin")
	wait_(function() return S.lane end, 10) task.wait(0.5)
	walk(140, -1.5) walk(152, -1.5)
	wait_(function() return S.person == me.UserId end, 10)
	say("I took over", tostring(S.person == me.UserId), "friend walks through me", #Players:GetPlayers())
	walk(10, -2.5)
	task.wait(0.2) walk(-3, 0, 20)
	for _ = 1, 20 do if S.out then break end S.s = 4 walk(-3, 0, 1) end
end
say("end", "where", me.Character and me.Character.PrimaryPart and (me.Character.PrimaryPart.Position - S.origin) // 1)
