--!strict
-- Server entry point: remotes, groups of up to four, and the clock that moves them. The words are in Shared/Contract.
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Group = require(script.Parent.Group)
local Save = require(script.Parent.Save)

Players.CharacterAutoLoads = false

-- friends walk through each other
PhysicsService:RegisterCollisionGroup("People")
PhysicsService:CollisionGroupSetCollidable("People", "People", false)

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

local groups: { Group.Group } = {}
local mine: { [Player]: Group.Group } = {}

local function tell(p: Player, topic: string, data: any)
	say:FireClient(p, topic, data)
end

local function ghost(c: Model)
	for _, d in c:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = "People"
		end
	end
	c.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			d.CollisionGroup = "People"
		end
	end)
end

local function join(player: Player)
	player.CharacterAdded:Connect(ghost)
	local data, ok = Save.load(player.UserId)
	if not player:IsDescendantOf(Players) or mine[player] then
		return
	end
	local g: Group.Group? = nil
	for _, o in groups do
		if #o.members < Group.size then
			g = o
			break
		end
	end
	if not g then
		g = Group.new(#groups + 1, tell)
		table.insert(groups, g :: Group.Group)
	end
	local group = g :: Group.Group
	mine[player] = group
	group:join(player, data, ok)
end

local function leave(player: Player)
	local g = mine[player]
	if g then
		mine[player] = nil
		g:leave(player)
	end
end

local function number(v: any): boolean
	return type(v) == "number" and v == v
end

local actions: { [string]: (Group.Group, Group.Member, any, any) -> () } = {
	begin = function(g, m, night)
		g:begin(m, night)
	end,
	built = function(g, m)
		g:built(m)
	end,
	use = function(g, m, what)
		if type(what) == "string" then
			g:use(m, what)
		end
	end,
	touch = function(g, m, owner, k)
		if number(owner) and number(k) then
			g:touch(m, owner, k)
		end
	end,
	again = function(g, m)
		g:again(m)
	end,
	next = function(g, m)
		g:next(m)
	end,
	title = function(g, m)
		g:title(m)
	end,
	restart = function(g, m)
		g:restart(m)
	end,
	settings = function(g, m, settings)
		g:settings(m, settings)
	end,
	pause = function(g, m, on)
		g:pause(m, on == true)
	end,
	paint = function(g, m, name)
		g:paint(m, name)
	end,
	test = function(g, m, what, value)
		if RunService:IsStudio() then
			g:test(m, what, value)
		end
	end,
}

-- No client needs more than this many words a second.
local spent: { [Player]: { n: number, t: number } } = {}
ask.OnServerEvent:Connect(function(player: Player, topic: any, a: any, b: any)
	local g = mine[player]
	local m = g and g:member(player)
	local act = if type(topic) == "string" then actions[topic] else nil
	if not g or not m or not act then
		return
	end
	local s = spent[player]
	if not s or os.clock() - s.t > 1 then
		s = { n = 0, t = os.clock() }
		spent[player] = s
	end
	s.n += 1
	if s.n > 30 then
		return
	end
	local ok, err = pcall(act, g, m, a, b)
	if not ok then
		warn("[" .. Config.Title .. "] " .. tostring(err))
	end
end)

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player)
	spent[player] = nil
	leave(player)
end)
for _, p in Players:GetPlayers() do
	task.spawn(join, p)
end
game:BindToClose(function()
	for p in mine do
		leave(p)
	end
	task.wait(1)
end)

RunService.Heartbeat:Connect(function(dt)
	for _, g in groups do
		g:step(dt)
	end
end)

print(string.format("[%s] server ready (%s)", Config.Title, Config.Build))
