--!strict
-- Server entry point: remotes, bedrooms of up to four, and the clock that moves them. The words are in Shared/Contract.
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Save = require(script.Parent.Save)
local Session = require(script.Parent.Session)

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
folder.Parent = ReplicatedStorage

local groups: { Session.Session } = {}
local mine: { [Player]: Session.Session } = {}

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
	local g: Session.Session? = nil
	for _, o in groups do
		if #o.members < Config.Players then
			g = o
			break
		end
	end
	if not g then
		g = Session.new(#groups + 1, tell)
		table.insert(groups, g :: Session.Session)
	end
	local group = g :: Session.Session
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

local actions: { [string]: (Session.Session, Session.Member, any, any) -> () } = {
	turn = function(g, m, seconds)
		g:turn(m, seconds)
	end,
	sleep = function(g, m)
		g:sleep(m)
	end,
	skip = function(g, m)
		g:hurry(m)
	end,
	use = function(g, m, want)
		g:use(m, want)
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
