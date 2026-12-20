--!strict
-- Remotes and per-player rate limits. Clients only send intents; every handler validates.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

local folder = ReplicatedStorage:FindFirstChild("Remotes")
if not folder then
	local f = Instance.new("Folder")
	f.Name = "Remotes"
	f.Parent = ReplicatedStorage
	folder = f
end

local function remote(name: string): RemoteEvent
	local r = (folder :: Instance):FindFirstChild(name)
	if r and r:IsA("RemoteEvent") then
		return r
	end
	local made = Instance.new("RemoteEvent")
	made.Name = name
	made.Parent = folder
	return made
end

Net.Action = remote("Action")
Net.Fx = remote("Fx")
Net.Hud = remote("Hud")
Net.Meta = remote("Meta")
Net.Tester = remote("Tester")

-- Token buckets: `rate` tokens per second, up to `burst`.
local buckets: { [Player]: { [string]: { tokens: number, at: number } } } = {}

function Net.allow(player: Player, key: string, rate: number, burst: number): boolean
	local mine = buckets[player]
	if not mine then
		mine = {}
		buckets[player] = mine
	end
	local now = os.clock()
	local b = mine[key]
	if not b then
		b = { tokens = burst, at = now }
		mine[key] = b
	end
	b.tokens = math.min(burst, b.tokens + (now - b.at) * rate)
	b.at = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

Players.PlayerRemoving:Connect(function(p)
	buckets[p] = nil
end)

-- Round-trip time in seconds, clamped so a spoofed ping cannot widen the catch window much.
function Net.rtt(player: Player?): number
	if not player then
		return 0
	end
	local ok, ping = pcall(function()
		return player:GetNetworkPing()
	end)
	if not ok or type(ping) ~= "number" then
		return 0.1
	end
	return math.clamp(ping, 0, 0.4)
end

function Net.fxAll(kind: string, data: any)
	Net.Fx:FireAllClients(kind, data)
end

function Net.fx(player: Player, kind: string, data: any)
	Net.Fx:FireClient(player, kind, data)
end

function Net.hudAll(kind: string, data: any)
	Net.Hud:FireAllClients(kind, data)
end

function Net.hud(player: Player, kind: string, data: any)
	Net.Hud:FireClient(player, kind, data)
end

function Net.meta(player: Player, kind: string, data: any)
	Net.Meta:FireClient(player, kind, data)
end

function Net.toast(player: Player, text: string, tone: string?)
	Net.Hud:FireClient(player, "toast", { text = text, tone = tone or "info" })
end

function Net.announce(text: string, color: { number }?)
	Net.Hud:FireAllClients("announce", { text = text, color = color })
end

return Net
