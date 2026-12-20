--!strict
-- Remote plumbing. Clients only send intents; every handler re-validates on the server.
-- Each action belongs to a rate bucket (Config.Net.Buckets) checked before the handler runs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage.Shared.Config)
local RateLimit = require(ReplicatedStorage.Shared.Sim.RateLimit)

local remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local Intent = remotes:WaitForChild("Intent", 10) :: RemoteEvent
local Sync = remotes:WaitForChild("Sync", 10) :: RemoteEvent

type Handler = (player: Player, payload: { [string]: any }) -> ()

local Net = {}

local handlers: { [string]: { bucket: string, fn: Handler } } = {}
local buckets: { [Player]: { [string]: RateLimit.Bucket } } = {}
local rejected: { [Player]: number } = {}

function Net.on(action: string, bucket: string, fn: Handler)
	handlers[action] = { bucket = bucket, fn = fn }
end

function Net.send(player: Player, kind: string, data: any)
	Sync:FireClient(player, kind, data)
end

function Net.broadcast(kind: string, data: any)
	Sync:FireAllClients(kind, data)
end

local function bucketFor(player: Player, name: string): RateLimit.Bucket
	local map = buckets[player]
	if not map then
		map = {}
		buckets[player] = map
	end
	local b = map[name]
	if not b then
		local cfg = (Config.Net.Buckets :: any)[name] or Config.Net.Buckets.Meta
		b = RateLimit.new(cfg.capacity, cfg.refill, os.clock())
		map[name] = b
	end
	return b
end

Intent.OnServerEvent:Connect(function(player: Player, action: unknown, payload: unknown)
	if type(action) ~= "string" or #action > 32 then
		return
	end
	local h = handlers[action]
	if not h then
		return
	end
	if payload ~= nil and type(payload) ~= "table" then
		return
	end
	if not RateLimit.take(bucketFor(player, h.bucket), os.clock()) then
		rejected[player] = (rejected[player] or 0) + 1
		return
	end
	local ok, err = pcall(h.fn, player, (payload or {}) :: any)
	if not ok then
		warn(`[Chaos Channel] intent {action} from {player.Name} failed: {err}`)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	buckets[player] = nil
	rejected[player] = nil
end)

-- Validation helpers shared by handlers
function Net.str(v: any, maxLen: number?): string?
	if type(v) == "string" and #v <= (maxLen or 40) then
		return v
	end
	return nil
end

function Net.int(v: any, lo: number, hi: number): number?
	if type(v) == "number" and v == v and v % 1 == 0 and v >= lo and v <= hi then
		return v
	end
	return nil
end

function Net.unit(v: any): Vector3?
	if typeof(v) == "Vector3" and v.Magnitude > 0.5 and v.Magnitude < 1.5 then
		return v.Unit
	end
	return nil
end

return Net
