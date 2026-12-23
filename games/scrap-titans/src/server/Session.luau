--!strict
-- Per-player runtime state: which mode they are in and which mech they drive.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Defs = require(ReplicatedStorage.Shared.Defs)
local Blueprint = require(ReplicatedStorage.Shared.Sim.Blueprint)
local BotBuilds = require(ReplicatedStorage.Shared.Sim.BotBuilds)
local Data = require(script.Parent.Data)
local Mechs = require(script.Parent.Mechs)
local Net = require(script.Parent.Net)
local World = require(script.Parent.World)
local Clock = require(script.Parent.Clock)

export type Mode = string -- "title" | "bay" | "test" | "climb" | "climbend" | "hub" | "match" | "raid" | "garage" | "range" | "results"

export type PState = {
	player: Player,
	mode: Mode,
	mech: Mechs.Mech?,
	matchId: number?,
	raidId: number?,
	bay: number,
	useRental: boolean,
	sessionStart: number,
	lastRespawnAt: number,
	seenWelcome: boolean,
}

local Session = {}

Session.states = {} :: { [Player]: PState }

function Session.get(player: Player): PState?
	return Session.states[player]
end

function Session.create(player: Player): PState
	local used: { [number]: boolean } = {}
	for _, s in Session.states do
		used[s.bay] = true
	end
	local bay = 1
	for i = 1, #World.GaragePads do
		if not used[i] then
			bay = i
			break
		end
	end
	local st: PState = {
		player = player,
		mode = "title",
		mech = nil,
		matchId = nil,
		raidId = nil,
		bay = bay,
		useRental = false,
		sessionStart = Clock.now(),
		lastRespawnAt = 0,
		seenWelcome = false,
	}
	Session.states[player] = st
	return st
end

-- The blueprint the player deploys with: a rental when toggled on, else the active slot.
function Session.deployBlueprint(st: PState): (Blueprint.Blueprint, boolean)
	local prof = Data.get(st.player)
	if prof then
		local r = prof.rental
		if st.useRental and r and r.left > 0 then
			return Blueprint.decode(r.name, r.code), true
		end
		local code = prof.blueprints[prof.active]
		if code then
			return Blueprint.decode(prof.names[prof.active] or "Mech", code), false
		end
	end
	return BotBuilds.starter("Scrapper", Defs.cpuOf), false
end

function Session.activeBlueprint(player: Player): Blueprint.Blueprint
	local prof = Data.get(player)
	if prof then
		local code = prof.blueprints[prof.active]
		if code then
			return Blueprint.decode(prof.names[prof.active] or "Mech", code)
		end
	end
	return BotBuilds.starter("Scrapper", Defs.cpuOf)
end

function Session.saveActive(player: Player, bp: Blueprint.Blueprint)
	local prof = Data.get(player)
	if prof then
		prof.blueprints[prof.active] = Blueprint.encode(bp)
		prof.names[prof.active] = bp.name
		Data.markDirty(player)
	end
end

function Session.despawn(st: PState)
	local m = st.mech
	if m then
		st.mech = nil
		if m.alive then
			Mechs.remove(m)
		end
	end
end

-- The middle of the field a point belongs to; clients stage their scenery around it.
local function stageAt(pos: Vector3): Vector3
	local best, bestD = World.HubCenter, (pos - World.HubCenter).Magnitude
	local function try(c: Vector3)
		local d = (pos - c).Magnitude
		if d < bestD then
			best, bestD = c, d
		end
	end
	try(World.RaidCenter)
	for _, a in World.Arenas do
		try(a.center)
	end
	for _, a in World.Climbs do
		try(a.center)
	end
	return best
end

function Session.sendMode(st: PState, extra: { [string]: any }?)
	local m = st.mech
	local payload: { [string]: any } = {
		mode = st.mode,
		mech = if m then m.id else nil,
		bay = st.bay,
		at = if m then stageAt(m.root.Position) else nil,
	}
	if extra then
		for k, v in extra do
			payload[k] = v
		end
	end
	Net.sync(st.player, "mode", payload)
end

function Session.spawnFor(st: PState, zone: string, team: number, cf: CFrame): Mechs.Mech?
	Session.despawn(st)
	local bp = Session.deployBlueprint(st)
	local m = Mechs.spawn({
		blocks = bp.blocks,
		name = bp.name,
		pilot = st.player.DisplayName,
		team = team,
		zone = zone,
		owner = st.player,
		isBot = false,
		cf = cf,
		now = Clock.now(),
	})
	st.mech = m
	st.lastRespawnAt = Clock.now()
	return m
end

function Session.toHub(st: PState)
	st.matchId = nil
	st.raidId = nil
	st.mode = "hub"
	local spawns = World.HubSpawns
	local cf = spawns[((st.bay - 1) % #spawns) + 1]
	Session.spawnFor(st, "hub", 0, cf)
	Session.sendMode(st)
end

function Session.toGarage(st: PState)
	Session.despawn(st)
	st.mode = "garage"
	Session.sendMode(st)
end

function Session.toRange(st: PState)
	st.mode = "range"
	local spot = World.DummySpots[1]
	local cf = CFrame.new(spot.Position + Vector3.new(-70, 0, 0)) * CFrame.Angles(0, -math.pi / 2, 0)
	Session.spawnFor(st, "hub", 0, cf)
	Session.sendMode(st)
end

function Session.remove(player: Player)
	local st = Session.states[player]
	if st then
		Session.despawn(st)
		Session.states[player] = nil
	end
end

function Session.humans(): { PState }
	local out: { PState } = {}
	for p, st in Session.states do
		if p.Parent == Players then
			table.insert(out, st)
		end
	end
	return out
end

function Session.ownerState(m: Mechs.Mech?): PState?
	if m == nil then
		return nil
	end
	local o = m.owner
	if o then
		return Session.states[o]
	end
	return nil
end

local _ = Config
return Session
