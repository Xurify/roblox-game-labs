--!strict
-- Puts silver shoals in the path of captains under way and rules on every fish that leaps aboard.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local ShipMotion = require(ReplicatedStorage.Shared.Sim.ShipMotion)
local Shoal = require(ReplicatedStorage.Shared.Sim.Shoal)

local Net = require(script.Parent.Net)
local Ships = require(script.Parent.Ships)
local World = require(script.Parent.World)

local R = Config.Shoal
local V = Vector3.new

local Shoals = {
	wants = function(_player: Player): boolean
		return true
	end,
	onCaught = function(_player: Player, _ship: Ships.Ship, _landed: number, _whole: boolean) end,
}

type Live = { sim: Shoal.State, part: Part, ship: Ships.Ship?, ends: number }
local live: { Live } = {}
local due: { [Player]: number } = {}
local clock = 0
local rng = Random.new()

local folder = Instance.new("Folder")
folder.Name = "Shoals"
folder.Parent = Workspace

local function rider(ship: Ships.Ship): Shoal.Rider
	local pose = Ships.poseCFrame(ship)
	local look = V(pose.LookVector.X, 0, pose.LookVector.Z).Unit
	return {
		x = pose.X,
		z = pose.Z,
		dirX = look.X,
		dirZ = look.Z,
		skim = ShipMotion.skim(pose.Y, Config.Ship.MinAltitude),
		pace = ship.state.speed / math.max(1, ship.stats.maxSpeed),
	}
end

local function clear(at: Vector3): boolean
	for _, dock in World.getDocks() do
		local d = dock.position - at
		if V(d.X, 0, d.Z).Magnitude < 190 then
			return false
		end
	end
	return true
end

function Shoals.spawn(ship: Ships.Ship): boolean
	local pose = Ships.poseCFrame(ship)
	local look = V(pose.LookVector.X, 0, pose.LookVector.Z).Unit
	local side = look:Cross(Vector3.yAxis)
	for _ = 1, 5 do
		local at = pose.Position
			+ look * rng:NextNumber(R.Ahead[1], R.Ahead[2])
			+ side * rng:NextNumber(-R.Side, R.Side)
		if clear(at) then
			local part = Instance.new("Part")
			part.Name = "Shoal"
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Transparency = 1
			part.Size = V(1, 1, 1)
			part.CFrame = CFrame.lookAlong(V(at.X, Config.Ship.MinAltitude, at.Z), look)
			part:SetAttribute("Left", R.Fish)
			part.Parent = folder
			table.insert(live, { sim = Shoal.new(R, at.X, at.Z), part = part, ship = nil, ends = clock + R.Lasts })
			return true
		end
	end
	return false
end

local function finish(s: Live)
	local ship = s.ship
	if ship and ship.ownerPlayer and s.sim.landed > 0 then
		due[ship.ownerPlayer] = rng:NextNumber(R.Every[1], R.Every[2])
		Shoals.onCaught(ship.ownerPlayer, ship, s.sim.landed, s.sim.left <= 0)
	end
	s.part:Destroy()
end

function Shoals.step(dt: number)
	clock += dt
	for _, ship in Ships.all() do
		local player = ship.ownerPlayer
		if ship.isBot or ship.sinking or not player or not Shoals.wants(player) then
			continue
		end
		-- Only time under way counts: a ship tied up at the pier calls nothing.
		if ship.state.speed > ship.stats.maxSpeed * 0.4 then
			local left = (due[player] or R.First) - dt
			if left <= 0 then
				left = if Shoals.spawn(ship) then R.Lasts else 4
			end
			due[player] = left
		end
	end
	for i = #live, 1, -1 do
		local s = live[i]
		local ship = s.ship
		if not ship then
			for _, other in Ships.all() do
				if not other.isBot and not other.sinking then
					local r = rider(other)
					if Shoal.holds(R, r) and Shoal.reaches(R, s.sim, r) then
						ship = other
						s.ship = other
						s.part:SetAttribute("Ship", other.id)
						break
					end
				end
			end
		end
		local aboard = ship and not ship.sinking and Ships.getById(ship.id) == ship
		local leapt = Shoal.step(R, s.sim, if ship and aboard then rider(ship) else nil, dt)
		if leapt and ship then
			s.part:SetAttribute("Left", s.sim.left)
			Net.fx({ kind = "fin", shipId = ship.id, n = s.sim.landed, of = R.Fish, shoal = s.part.Name })
		end
		if s.sim.over or (not ship and clock > s.ends) then
			table.remove(live, i)
			finish(s)
		end
	end
end

function Shoals.forget(player: Player)
	due[player] = nil
end

return Shoals
