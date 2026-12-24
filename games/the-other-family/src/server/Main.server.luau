--!strict
-- Server entry point: remotes, who may ask for what, and the clock. The words are in Shared/Contract.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Game = require(script.Parent.Game)

-- No Roblox characters: they would tell every client where everybody is. The client walks by itself, the server checks it.
Players.CharacterAutoLoads = false

local folder = Instance.new("Folder")
folder.Name = "Remotes"
local ask = Instance.new("RemoteEvent")
ask.Name = "Ask"
ask.Parent = folder
local say = Instance.new("RemoteEvent")
say.Name = "Tell"
say.Parent = folder
local pose = Instance.new("UnreliableRemoteEvent")
pose.Name = "Pose"
pose.Parent = folder
local flow = Instance.new("UnreliableRemoteEvent")
flow.Name = "Flow"
flow.Parent = folder
folder.Parent = ReplicatedStorage

Game.init(function(p, topic, data)
	say:FireClient(p, topic, data)
end, function(p, data)
	flow:FireClient(p, data)
end)

local function number(v: any): boolean
	return type(v) == "number" and v == v and math.abs(v) < 1e5
end

local actions: { [string]: (Game.Member, any, any) -> () } = {
	play = function(m)
		Game.play(m)
	end,
	use = function(m, thing)
		if type(thing) == "string" then
			Game.use(m, thing)
		end
	end,
	bump = function(m, door)
		if type(door) == "string" then
			Game.bump(m, door)
		end
	end,
	lantern = function(m, on)
		Game.lantern(m, on == true)
	end,
	test = function(m, what, value)
		if RunService:IsStudio() and type(what) == "string" then
			Game.test(m, what, value)
		end
	end,
}

local function guard(f: () -> ())
	local ok, err = pcall(f)
	if not ok then
		warn("[" .. Config.Title .. "] " .. tostring(err))
	end
end

-- no client needs more than this many words a second
local spent: { [Player]: { n: number, t: number } } = {}
ask.OnServerEvent:Connect(function(player: Player, topic: any, a: any, b: any)
	local m = Game.member(player)
	local act = if type(topic) == "string" then actions[topic] else nil
	if not m or not act then
		return
	end
	local s = spent[player]
	if not s or os.clock() - s.t > 1 then
		s = { n = 0, t = os.clock() }
		spent[player] = s
	end
	s.n += 1
	if s.n > 20 then
		return
	end
	guard(function()
		act(m, a, b)
	end)
end)

pose.OnServerEvent:Connect(function(player: Player, c: any, x: any, z: any, yaw: any, pitch: any)
	local m = Game.member(player)
	if m and number(c) and number(x) and number(z) and number(yaw) and number(pitch) then
		Game.pose(m, c, x, z, yaw, pitch)
	end
end)

Players.PlayerAdded:Connect(Game.join)
Players.PlayerRemoving:Connect(function(player)
	spent[player] = nil
	Game.leave(player)
end)
for _, p in Players:GetPlayers() do
	task.spawn(Game.join, p)
end
game:BindToClose(function()
	for _, p in Players:GetPlayers() do
		Game.leave(p)
	end
	task.wait(1)
end)

RunService.Heartbeat:Connect(function(dt)
	guard(function()
		Game.step(dt)
	end)
end)

print(string.format("[%s] server ready (%s)", Config.Title, Config.Build))
