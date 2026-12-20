--!strict
-- Remote lookup plus per-player token-bucket rate limits for client intents.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

local folder = ReplicatedStorage:FindFirstChild("Remotes")
if folder == nil then
	local f = Instance.new("Folder")
	f.Name = "Remotes"
	f.Parent = ReplicatedStorage
	folder = f
end
local remotes = folder :: Instance

local function reliable(name: string): RemoteEvent
	local r = remotes:FindFirstChild(name)
	if r and r:IsA("RemoteEvent") then
		return r
	end
	local e = Instance.new("RemoteEvent")
	e.Name = name
	e.Parent = remotes
	return e
end

local function unreliable(name: string): UnreliableRemoteEvent
	local r = remotes:FindFirstChild(name)
	if r and r:IsA("UnreliableRemoteEvent") then
		return r
	end
	local e = Instance.new("UnreliableRemoteEvent")
	e.Name = name
	e.Parent = remotes
	return e
end

Net.Drive = unreliable("Drive")
Net.Action = reliable("Action")
Net.Tester = reliable("Tester")
Net.Sync = reliable("Sync")
Net.Fx = reliable("Fx")
Net.Notice = reliable("Notice")

type Bucket = { tokens: number, at: number }
local buckets: { [Player]: { [string]: Bucket } } = {}

-- Allows `perSecond` messages on a channel with a burst of `burst`.
function Net.allow(player: Player, channel: string, perSecond: number, burst: number, now: number): boolean
	local mine = buckets[player]
	if mine == nil then
		mine = {}
		buckets[player] = mine
	end
	local b = mine[channel]
	if b == nil then
		b = { tokens = burst, at = now }
		mine[channel] = b
	end
	b.tokens = math.min(burst, b.tokens + (now - b.at) * perSecond)
	b.at = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

function Net.forget(player: Player)
	buckets[player] = nil
end

-- kind: "info" | "good" | "warn" | "rare" | "big"
function Net.notify(player: Player, kind: string, text: string)
	Net.Notice:FireClient(player, kind, text)
end

function Net.broadcast(kind: string, text: string)
	Net.Notice:FireAllClients(kind, text)
end

function Net.sync(player: Player, topic: string, data: any)
	Net.Sync:FireClient(player, topic, data)
end

return Net
