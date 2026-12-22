--!strict
-- The lanterns burning in this server's sky: one marker each, and the skippers who fly past them.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Lantern = require(ReplicatedStorage.Shared.Sim.Lantern)

local Build = require(script.Parent.Build)
local Ships = require(script.Parent.Ships)

export type Light = { userId: number, name: string, lantern: Lantern.Lantern, part: BasePart }

local Lights = {
	-- userId of the owner, the light, the passing skipper and the player at that helm (nil for a rival).
	onFlame = function(_light: Light, _name: string, _by: Player?) end,
}
local lights: { [number]: Light } = {}
local folder = Build.folder(workspace, "Lanterns")
local due = 0

local function show(light: Light, now: number)
	light.part:SetAttribute("Crates", Lantern.crates(Config.Lantern, light.lantern, now))
	light.part:SetAttribute("Flames", #light.lantern.flames)
end

function Lights.out(userId: number)
	local light = lights[userId]
	if light then
		light.part:Destroy()
		lights[userId] = nil
	end
end

function Lights.light(userId: number, name: string, lantern: Lantern.Lantern, sail: number, now: number)
	Lights.out(userId)
	if not lantern.lit then
		return
	end
	-- Absent captains' lanterns keep burning here, up to a limit; the oldest goes out first.
	local count, oldest = 0, nil :: Light?
	for _, light in lights do
		count += 1
		local here = Players:GetPlayerByUserId(light.userId) ~= nil
		if not here and (oldest == nil or light.lantern.at < oldest.lantern.at) then
			oldest = light
		end
	end
	if oldest and count >= Config.Lantern.MostInSky then
		Lights.out(oldest.userId)
	end
	local part = Instance.new("Part")
	part.Name = "Lantern"
	part.Size = Vector3.one * 4
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CFrame = CFrame.new(lantern.x, lantern.y, lantern.z)
	part:SetAttribute("UserId", userId)
	part:SetAttribute("Owner", name)
	part:SetAttribute("Sail", sail)
	local light: Light = { userId = userId, name = name, lantern = lantern, part = part }
	lights[userId] = light
	show(light, now)
	part.Parent = folder
	CollectionService:AddTag(part, "Lantern")
end

function Lights.of(userId: number): Light?
	return lights[userId]
end

-- Somewhere a rival might be drawn to.
function Lights.any(): Lantern.Lantern?
	local list: { Lantern.Lantern } = {}
	for _, light in lights do
		table.insert(list, light.lantern)
	end
	return if #list > 0 then list[math.random(1, #list)] else nil
end

function Lights.step(now: number)
	if os.clock() < due then
		return
	end
	due = os.clock() + 0.5
	for userId, light in lights do
		for _, ship in if now - light.lantern.at > Config.Lantern.Settle then Ships.all() else {} do
			local pilot = ship.ownerPlayer
			if not ship.sinking and (pilot == nil or pilot.UserId ~= userId) then
				local at = Ships.worldPosition(ship)
				if Lantern.near(light.lantern, at.X, at.Y, at.Z, Config.Lantern.Pass) then
					local name = if pilot then pilot.DisplayName else (ship.ownerName:gsub(" %(Rival%)$", ""))
					if Lantern.flame(Config.Lantern, light.lantern, name, pilot ~= nil) then
						Lights.onFlame(light, name, pilot)
					end
				end
			end
		end
		show(light, now)
	end
end

return Lights
