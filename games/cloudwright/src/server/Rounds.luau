--!strict
-- One voyage per captain, from casting off to the bell (or the clouds): what was flown, what was flown past,
-- and the page that asks for the next one. The rules live in Sim/Voyage and Sim/Lantern.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Lantern = require(ReplicatedStorage.Shared.Sim.Lantern)
local Progression = require(ReplicatedStorage.Shared.Sim.Progression)
local Voyage = require(ReplicatedStorage.Shared.Sim.Voyage)

local Ships = require(script.Parent.Ships)
local World = require(script.Parent.World)

export type Lost = { n: number, x: number, y: number, z: number }

local Rounds = {}
local voyages: { [number]: Voyage.Voyage } = {}
local board: { [string]: number } = {} -- richest haul each skipper has really rung in on this server
local due = 0

function Rounds.start(ship: Ships.Ship)
	local at = Ships.worldPosition(ship)
	voyages[ship.ownerUserId] = Voyage.new(at.X, at.Z)
	ship.hurtBy = nil
end

function Rounds.stop(userId: number)
	voyages[userId] = nil
end

function Rounds.took(userId: number, site: string)
	local v = voyages[userId]
	if v then
		Voyage.took(v, site)
	end
end

function Rounds.rang(name: string, gleam: number)
	board[name] = math.max(board[name] or 0, gleam)
end

local function full(site: World.SiteRecord, now: number): World.Strongbox?
	local box = World.strongbox(site.id)
	return if box and now >= box.readyAt then box else nil
end

function Rounds.step(now: number)
	if os.clock() < due then
		return
	end
	due = os.clock() + 0.5
	for _, ship in Ships.all() do
		local v = if ship.ownerPlayer then voyages[ship.ownerUserId] else nil
		if v and not ship.sinking then
			local at = Ships.worldPosition(ship)
			Voyage.step(v, at.X, at.Z)
			for _, site in World.getSites() do
				local box = full(site, now)
				if box then
					local p = box.position
					Voyage.sight(
						v,
						Config.Voyage.Sight,
						site.id,
						"gilded",
						{ p.X, p.Y, p.Z },
						{ at.X, at.Y, at.Z },
						ship.state.yaw
					)
				end
			end
		end
	end
end

-- The nearest full strongbox this ship may sail to.
local function nearestBox(ship: Ships.Ship, now: number): { d: number, x: number, y: number, z: number }?
	local at = Ships.worldPosition(ship)
	local found = nil
	for _, site in World.getSites() do
		local box = if site.zone == "calm" or ship.loadout.Hull >= 2 then full(site, now) else nil
		if box and site.zone ~= "abyss" then
			local d = (box.position - at).Magnitude
			if found == nil or d < found.d then
				found = { d = d, x = box.position.X, y = box.position.Y, z = box.position.Z }
			end
		end
	end
	return found
end

-- Closes a voyage and writes its page. `sunkBy` is set when the clouds took the ship.
function Rounds.page(
	player: Player,
	profile: Progression.Profile,
	ship: Ships.Ship,
	gleam: number,
	crates: number,
	now: number,
	sunkBy: string?,
	lost: Lost?
): { [string]: any }
	local v = voyages[player.UserId] or Voyage.new(0, 0)
	local at = Ships.worldPosition(ship)
	if #v.route < 4 or not sunkBy then
		table.insert(v.route, at.X)
		table.insert(v.route, at.Z)
	end
	local missed = Voyage.missed(v, function(s)
		local box = World.strongbox(s.id)
		return box ~= nil and now >= box.readyAt
	end)
	local first = profile.best == 0
	local before, isBest = profile.best, false
	if not sunkBy then
		profile.best, isBest = Voyage.best(profile.best, gleam)
		Rounds.rang(player.DisplayName, gleam)
	end
	local l: Lantern.Lantern = profile.lantern
	local waiting = Lantern.crates(Config.Lantern, l, now)
	l.toldCrates, l.toldFlames = math.max(l.toldCrates, waiting), #l.flames
	return {
		route = v.route,
		missed = missed,
		crates = crates,
		gleam = gleam,
		first = first,
		best = before,
		isBest = isBest,
		above = Voyage.above(board, player.DisplayName, gleam),
		sunkBy = sunkBy,
		lost = lost,
		next = Voyage.next({
			lost = if lost and lost.n > 0 then lost else nil,
			lantern = if l.lit then { crates = waiting, x = l.x, y = l.y, z = l.z } else nil,
			missed = missed,
			box = nearestBox(ship, now),
			carrying = not l.lit,
		}),
	}
end

return Rounds
