--!strict
-- Remotes: one Intent (client -> server) and one Push (server -> client) event.
-- Every intent passes a token-bucket rate limit, then a named handler that validates
-- ownership, cooldowns and distance itself.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Net = {}

local remotes = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage
local function remote(name: string): RemoteEvent
	local r = remotes:FindFirstChild(name)
	if r and r:IsA("RemoteEvent") then
		return r
	end
	local e = Instance.new("RemoteEvent")
	e.Name = name
	e.Parent = remotes
	return e
end
local intent = remote("Intent")
local pushEvent = remote("Push")

type Handler = (player: Player, payload: any) -> ()
local handlers: { [string]: Handler } = {}
local buckets: { [Player]: { tokens: number, at: number } } = {}

function Net.on(action: string, fn: Handler)
	handlers[action] = fn
end

local function allow(player: Player): boolean
	local now = os.clock()
	local b = buckets[player]
	if not b then
		b = { tokens = Config.Rates.Burst, at = now }
		buckets[player] = b
	end
	b.tokens = math.min(Config.Rates.Burst, b.tokens + (now - b.at) * Config.Rates.IntentPerSecond)
	b.at = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

function Net.push(player: Player, kind: string, data: any)
	pushEvent:FireClient(player, kind, data)
end

function Net.pushAll(kind: string, data: any)
	pushEvent:FireAllClients(kind, data)
end

function Net.toast(player: Player, text: string, tone: string?)
	pushEvent:FireClient(player, "toast", { text = text, tone = tone or "info" })
end

function Net.announce(text: string, tone: string?)
	pushEvent:FireAllClients("announce", { text = text, tone = tone or "rare" })
end

-- Distance check from a player's character to a world position.
function Net.near(player: Player, pos: Vector3, range: number?): boolean
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return false
	end
	return (root.Position - pos).Magnitude <= (range or Config.StationRange)
end

function Net.start()
	intent.OnServerEvent:Connect(function(player: Player, action: any, payload: any)
		if type(action) ~= "string" or not allow(player) then
			return
		end
		local fn = handlers[action]
		if not fn then
			return
		end
		local ok, err = pcall(fn, player, payload)
		if not ok then
			warn(string.format("[Anvil Brawl] intent %s from %s failed: %s", action, player.Name, tostring(err)))
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		buckets[p] = nil
	end)
end

return Net
