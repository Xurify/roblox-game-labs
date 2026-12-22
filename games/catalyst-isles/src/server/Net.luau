--!strict
-- Remote access and per-player rate limiting. Remotes are declared in default.project.json;
-- anything missing is created so a hand-edited place still boots.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Net = {}

local folder: Instance
do
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	if existing then
		folder = existing
	else
		local f = Instance.new("Folder")
		f.Name = "Remotes"
		f.Parent = ReplicatedStorage
		folder = f
	end
end

local function remote(name: string): RemoteEvent
	local r = folder:FindFirstChild(name)
	if r and r:IsA("RemoteEvent") then
		return r
	end
	local made = Instance.new("RemoteEvent")
	made.Name = name
	made.Parent = folder
	return made
end

Net.Cast = remote("Cast")
Net.Dash = remote("Dash")
Net.Request = remote("Request")
Net.Tester = remote("Tester")
Net.State = remote("State")
Net.Fx = remote("Fx")
Net.Notify = remote("Notify")
Net.Match = remote("Match")

-- Token bucket per player per key.
local buckets: { [Player]: { [string]: { tokens: number, at: number } } } = {}

function Net.allow(player: Player, key: string, perSecond: number, burst: number): boolean
	local now = os.clock()
	local mine = buckets[player]
	if not mine then
		mine = {}
		buckets[player] = mine
	end
	local b = mine[key]
	if not b then
		b = { tokens = burst, at = now }
		mine[key] = b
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

function Net.fx(payload: { [string]: any })
	Net.Fx:FireAllClients(payload)
end

function Net.fxTo(player: Player, payload: { [string]: any })
	Net.Fx:FireClient(player, payload)
end

-- kind: "toast" | "reward" | "announce" | "warn" | "unlock" | "discover" | "hint" | "match"
-- title turns an "unlock" into a full ceremony; id names the codex tile for "discover".
function Net.notify(player: Player, text: string, kind: string?, color: { number }?, title: string?, id: string?)
	Net.Notify:FireClient(player, { text = text, kind = kind or "toast", color = color, title = title, id = id })
end

-- The goal plate as a coach: flasks to throw in order, and a spot in the world to walk to.
function Net.coach(player: Player, text: string, seconds: number, steps: { string }?, at: Vector3?)
	Net.Notify:FireClient(player, { text = text, kind = "hint", seconds = seconds, steps = steps, at = at })
end

-- News for the whole server; `about` already saw it happen first hand.
function Net.announce(text: string, color: { number }?, about: Player?)
	for _, player in Players:GetPlayers() do
		if player ~= about then
			Net.Notify:FireClient(player, { text = text, kind = "announce", color = color })
		end
	end
end

return Net
