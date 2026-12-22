--!strict
-- Shared server context: config, Sim modules, remotes, the world clock and small helpers.
-- Systems reach each other through Ctx (filled in by Main) so no module requires a sibling
-- at load time and there are no require cycles.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Sim = Shared.Sim

local Ctx: any = {}

Ctx.Config = require(Shared.Config)
Ctx.Rng = require(Sim.Rng)
Ctx.Economy = require(Sim.Economy)
Ctx.Loot = require(Sim.Loot)
Ctx.Director = require(Sim.Director)
Ctx.Hangar = require(Sim.Hangar)
Ctx.Voyage = require(Sim.Voyage)
Ctx.Campaign = require(Sim.Campaign)
Ctx.Merchant = require(Sim.Merchant)
Ctx.Clock = require(Sim.Clock)
Ctx.Trading = require(Sim.Trading)
Ctx.Season = require(Sim.Season)
Ctx.Wreck = require(Sim.Wreck)
Ctx.RateLimit = require(Sim.RateLimit)
Ctx.ShipMotion = require(Sim.ShipMotion)
Ctx.Gunnery = require(Sim.Gunnery)
Ctx.Pacing = require(Sim.Pacing)

-- deps table in the shape the Sim modules expect
Ctx.deps = {
	Rng = Ctx.Rng,
	Economy = Ctx.Economy,
	Loot = Ctx.Loot,
	Director = Ctx.Director,
	Hangar = Ctx.Hangar,
	Voyage = Ctx.Voyage,
	Campaign = Ctx.Campaign,
	Merchant = Ctx.Merchant,
}

local remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local function remote(name: string): RemoteEvent
	local r = remotes and remotes:FindFirstChild(name)
	if r and r:IsA("RemoteEvent") then
		return r
	end
	local made = Instance.new("RemoteEvent")
	made.Name = name
	made.Parent = remotes
	return made
end
Ctx.Remotes = {
	Intent = remote("Intent"),
	State = remote("State"),
	Fx = remote("Fx"),
	Announce = remote("Announce"),
	Zip = remote("Zip"),
	Tester = remote("Tester"),
}

Ctx.IsStudio = RunService:IsStudio()

-- World clock: real unix time plus the Tester Panel's skip offset.
Ctx.timeOffset = 0
function Ctx.now(): number
	return os.time() + Ctx.timeOffset
end

-- World-event modifiers, set by Events.
Ctx.mutationMul = 1
Ctx.lootMul = 1

local serverRng = Random.new()
function Ctx.seed(): number
	return serverRng:NextInteger(1, 2 ^ 30)
end

function Ctx.color(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

function Ctx.toast(player: Player, text: string, tone: string?)
	Ctx.Remotes.Fx:FireClient(player, "toast", { text = text, tone = tone or "info" })
end

function Ctx.announce(text: string, tone: string?)
	Ctx.Remotes.Announce:FireAllClients({ text = text, tone = tone or "info" })
end

function Ctx.fxAll(kind: string, data: any)
	Ctx.Remotes.Fx:FireAllClients(kind, data)
end

function Ctx.root(player: Player): BasePart?
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp
	end
	return nil
end

function Ctx.humanoid(player: Player): Humanoid?
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		return hum
	end
	return nil
end

function Ctx.players(): { Player }
	return Players:GetPlayers()
end

function Ctx.flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

return Ctx
