--!strict
-- Server entry point: remotes, one group per player, and the clock that moves them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Profile = require(Shared.Sim.Profile)
local Group = require(script.Parent.Group)
local Save = require(script.Parent.Save)

Players.CharacterAutoLoads = false

local folder = Instance.new("Folder")
folder.Name = "Remotes"
local ask = Instance.new("RemoteEvent") -- client: what I would like to do
ask.Name = "Ask"
ask.Parent = folder
local say = Instance.new("RemoteEvent") -- server: what happened
say.Name = "Tell"
say.Parent = folder
local look = Instance.new("UnreliableRemoteEvent") -- client: how far up or down I look
look.Name = "Look"
look.Parent = folder
folder.Parent = ReplicatedStorage

local groups: { [Player]: Group.Group } = {}
local taken: { [number]: boolean } = {}

local function tell(p: Player, topic: string, data: any)
	say:FireClient(p, topic, data)
end

local function hello(m: Group.Member)
	local p = m.profile
	tell(m.player, "hello", {
		climbed = p.climbed,
		caught = p.caught,
		closest = p.closest,
		finds = p.finds,
		captions = p.captions,
		strength = p.strength,
		tester = RunService:IsStudio(),
	})
end

local function join(player: Player)
	if groups[player] then
		return
	end
	local slot = 1
	while taken[slot] do
		slot += 1
	end
	taken[slot] = true
	local g = Group.new(slot, tell)
	groups[player] = g
	local data, ok = Save.load(player.UserId)
	if not player:IsDescendantOf(Players) then
		groups[player] = nil
		taken[slot] = nil
		return
	end
	local m = g:join(player, data, ok)
	hello(m)
end

local function leave(player: Player)
	local g = groups[player]
	if g then
		groups[player] = nil
		g:leave(player)
		taken[g.slot] = nil
	end
end

local tester: { [string]: (Group.Group, Group.Member, any) -> () } = {
	floor = function(g, _, n)
		if type(n) == "number" and n == n then
			g:begin(math.clamp(math.floor(n), 1, 500))
		end
	end,
	key = function(g)
		if g.state == "floor" and not g.hasKey then
			g.hasKey = true
			g:all("key", {})
		end
	end,
	caught = function(g, m)
		if g.state == "floor" and m.trace then
			Group.over(g, m, true)
		end
	end,
	finish = function(g, m)
		if g.state == "floor" then
			local h = g.house
			local at = g.origin + Vector3.new(h.stair.x + 15, 0, h.stair.z + 6)
			g.hasKey = true
			for _, d in h.doors do
				if d.lock == "stairs" then
					g.open[d.id] = true
				end
			end
			Group.stand(m, at, math.pi, false)
			Group.over(g, m, false)
		end
	end,
	windows = function(g, m, n)
		if type(n) == "number" and n == n then
			m.profile.climbed = math.clamp(math.floor(n), 0, 500)
			hello(m)
			g:title()
		end
	end,
	forget = function(g, m)
		m.profile = Profile.new()
		Save.forget(m.player.UserId)
		hello(m)
		g:title()
	end,
	rejoin = function(g, m)
		-- what a visit tomorrow would find: written, thrown away, read again
		Save.store(m.player.UserId, m.profile)
		m.profile = Save.load(m.player.UserId)
		hello(m)
		g:title()
	end,
}

local busy: { [Player]: boolean } = {}
ask.OnServerEvent:Connect(function(player: Player, topic: any, a: any, b: any)
	local g = groups[player]
	local m = g and g:member(player)
	if not g or not m or type(topic) ~= "string" then
		return
	end
	if topic == "use" then
		if type(a) == "string" and type(b) == "number" and b == b then
			g:use(m, a, math.floor(b))
		end
		return
	end
	if busy[player] then
		return
	end
	busy[player] = true
	local ok, err = pcall(function()
		if topic == "begin" and g.state == "title" then
			g:begin()
		elseif topic == "built" then
			if g.state == "floor" then
				g:built()
			elseif g.state == "landing" then
				g:land()
			end
		elseif topic == "title" and g.state ~= "title" then
			g:title()
		elseif topic == "settings" and type(a) == "table" then
			m.profile.captions = a.captions ~= false
			if type(a.strength) == "number" and a.strength == a.strength then
				m.profile.strength = math.clamp(math.floor(a.strength), 1, 3)
			end
		elseif topic == "test" and RunService:IsStudio() and tester[a] then
			tester[a](g, m, b)
		end
	end)
	busy[player] = nil
	if not ok then
		warn("[" .. Config.Title .. "] " .. tostring(err))
	end
end)

look.OnServerEvent:Connect(function(player: Player, pitch: any)
	local g = groups[player]
	local m = g and g:member(player)
	if m and type(pitch) == "number" and pitch == pitch then
		m.pitch = math.clamp(pitch, -1.5, 1.5)
	end
end)

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(leave)
for _, p in Players:GetPlayers() do
	task.spawn(join, p)
end
game:BindToClose(function()
	for p in groups do
		leave(p)
	end
	task.wait(1)
end)

local beat = 0
RunService.Heartbeat:Connect(function(dt)
	beat += dt
	local tick = beat >= 0.25
	if tick then
		beat = 0
	end
	for _, g in groups do
		task.spawn(g.step, g, tick)
	end
end)

print(string.format("[%s] server ready (%s)", Config.Title, Config.Build))
