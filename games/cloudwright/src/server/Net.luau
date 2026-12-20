--!strict
-- Remote plumbing with per-player, per-action token buckets. Handlers get
-- already rate-checked intents; each handler still validates its own payload.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local IntentRemote = Remotes:WaitForChild("Intent", 10) :: RemoteEvent
local AnnounceRemote = Remotes:WaitForChild("Announce", 10) :: RemoteEvent
local FxRemote = Remotes:WaitForChild("Fx", 10) :: RemoteEvent

local Net = {}
Net.Remotes = Remotes
Net.Intent = IntentRemote
Net.ShipSnap = Remotes:WaitForChild("ShipSnap", 10) :: RemoteEvent
Net.PassengerPose = Remotes:WaitForChild("PassengerPose", 10) :: UnreliableRemoteEvent
Net.State = Remotes:WaitForChild("State", 10) :: RemoteEvent
Net.Market = Remotes:WaitForChild("Market", 10) :: RemoteEvent
Net.Announce = AnnounceRemote
Net.Fx = FxRemote
Net.Tester = Remotes:WaitForChild("Tester", 10) :: RemoteEvent

type Bucket = { tokens: number, last: number }
type Handler = (Player, any) -> ()

-- { refill per second, burst }
local LIMITS: { [string]: { number } } = {
	helm = { 25, 30 },
	grapple = { 4, 6 },
	fire = { 3, 4 },
	default = { 4, 8 },
}

local buckets: { [Player]: { [string]: Bucket } } = {}
local handlers: { [string]: Handler } = {}

function Net.allow(player: Player, action: string): boolean
	local limit = LIMITS[action] or LIMITS.default
	local per = buckets[player]
	if not per then
		per = {}
		buckets[player] = per
	end
	local now = os.clock()
	local b = per[action]
	if not b then
		b = { tokens = limit[2], last = now }
		per[action] = b
	end
	b.tokens = math.min(limit[2], b.tokens + (now - b.last) * limit[1])
	b.last = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

function Net.on(action: string, fn: Handler)
	handlers[action] = fn
end

function Net.start()
	IntentRemote.OnServerEvent:Connect(function(player: Player, action: any, payload: any)
		if type(action) ~= "string" then
			return
		end
		local fn = handlers[action]
		if not fn or not Net.allow(player, action) then
			return
		end
		local ok, err = pcall(fn, player, payload)
		if not ok then
			warn("[Cloudwright] intent " .. action .. " failed: " .. tostring(err))
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
end

function Net.announce(text: string, color: Color3?, target: Player?)
	local payload = { text = text, color = color or Color3.fromRGB(255, 255, 255) }
	if target then
		AnnounceRemote:FireClient(target, payload)
	else
		AnnounceRemote:FireAllClients(payload)
	end
end

function Net.fx(payload: { [string]: any }, target: Player?)
	if target then
		FxRemote:FireClient(target, payload)
	else
		FxRemote:FireAllClients(payload)
	end
end

return Net
