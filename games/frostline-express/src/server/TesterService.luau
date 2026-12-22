--!strict
-- TesterService: Studio-only remote commands for verifying every retention hook in minutes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local _shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local Config = require(ReplicatedStorage.Shared.Config)
local Match = require(ReplicatedStorage.Shared.Sim.Match)
local Meta = require(ReplicatedStorage.Shared.Sim.Meta)

local Profiles = require(script.Parent.Profiles)
local MetaService = require(script.Parent.MetaService)
local MatchService = require(script.Parent.MatchService)

local Tester = Remotes:WaitForChild("Tester", 10) :: RemoteEvent

local TesterService = {}

local function handle(player: Player, cmd: any, arg: any)
	if not RunService:IsStudio() or type(cmd) ~= "string" then
		return
	end
	local profile = Profiles.get(player)
	if not profile then
		return
	end

	if cmd == "SkipTime" and type(arg) == "number" then
		local seconds = math.clamp(arg, 0, 30 * 86400)
		Profiles.offset += seconds
		MetaService.notify(player, "Toast", `[Tester] Clock +{(seconds / 3600)}h`)
		MetaService.syncAll()
	elseif cmd == "GrantEmbers" and type(arg) == "number" then
		profile.embers += math.clamp(math.floor(arg), 0, 100000)
		MetaService.notify(player, "Toast", `[Tester] +{arg} Embers`)
	elseif cmd == "GrantItem" then
		local id = if type(arg) == "string" then arg else Config.Catalog[MetaService.rng.int(1, #Config.Catalog)].id
		local mut = Meta.rollMutation(Config, profile, MetaService.rng, MetaService.aurora())
		local item = Meta.grantItem(profile, id, mut)
		MetaService.announceItem(player, item, "the Tester Panel")
	elseif cmd == "GrantMutated" then
		local id = Config.Catalog[MetaService.rng.int(1, #Config.Catalog)].id
		local item = Meta.grantItem(profile, id, "Void-Forged")
		MetaService.announceItem(player, item, "the Tester Panel")
	elseif cmd == "ToggleAurora" then
		MetaService.forceAurora = not MetaService.forceAurora
		local on = MetaService.aurora()
		MetaService.announce(if on then "AURORA NIGHT! (Tester)" else "Aurora Night ended. (Tester)")
	elseif cmd == "StartJunction" then
		MatchService.routeOverride = "Junction"
		MatchService.startVoyage("Junction")
		MetaService.notify(player, "Toast", "[Tester] Started Junction Route.")
	elseif cmd == "TriggerBlizzard" then
		local state = MatchService.state
		if state then
			state.blizzard = not state.blizzard
			MetaService.announce(if state.blizzard then "BLIZZARD! (Tester)" else "Blizzard cleared. (Tester)")
		end
	elseif cmd == "Sabotage" and type(arg) == "string" then
		local state = MatchService.state
		if state then
			for _, member in state.members do
				if member.traitor then
					local savedReady = member.sabotageReadyAt
					local savedLock = state.sabotageLockUntil
					member.sabotageReadyAt = 0
					state.sabotageLockUntil = 0
					local ok, msg = Match.sabotage(state, member.id, arg, MatchService.rng)
					if not ok then
						member.sabotageReadyAt = savedReady
						state.sabotageLockUntil = savedLock
					end
					MetaService.notify(player, "Toast", `[Tester] Sabotage {arg}: {msg}`)
					break
				end
			end
		end
	elseif cmd == "SkipPhase" and type(arg) == "string" then
		MatchService.skipToPhase(arg)
	elseif cmd == "CaseFile" then
		MatchService.rideToEnd(player)
	elseif cmd == "TimeAway" then
		MatchService.comeBack(player)
	elseif cmd == "SpawnBot" then
		MatchService.spawnExtraBot()
	elseif cmd == "RemoveBot" then
		MatchService.removeExtraBot()
	elseif cmd == "ForceTraitor" then
		profile.forceTraitor = not profile.forceTraitor
		MetaService.notify(
			player,
			"Toast",
			`[Tester] Force traitor next voyage: {if profile.forceTraitor then "ON" else "OFF"}`
		)
	elseif cmd == "JumpStage" and type(arg) == "string" then
		if arg == "Rookie" then
			Profiles.reset(player)
			MetaService.notify(player, "Toast", "[Tester] Reset to Rookie (Rank 1, 0 voyages).")
		elseif arg == "Day4" then
			profile.firstPlay = Profiles.now() - 4 * 86400
			profile.voyages = math.max(profile.voyages, Config.Meta.JunctionVoyages)
			Meta.addXp(Config, profile, 1200)
			MetaService.notify(player, "Toast", "[Tester] Jumped to Day 4 (Junction Route unlocked).")
		elseif arg == "MaxRank" then
			Meta.addXp(Config, profile, 60000)
			profile.embers += 5000
			MetaService.notify(player, "Toast", "[Tester] Jumped to high rank + 5,000 Embers.")
		end
	elseif cmd == "SimRejoin" then
		Profiles.save(player)
		Profiles.forget(player)
		Profiles.load(player)
		MetaService.notify(player, "Toast", "[Tester] Saved, cleared memory, and reloaded profile.")
	elseif cmd == "ResetProfile" then
		Profiles.reset(player)
		Profiles.save(player)
		MetaService.notify(player, "Toast", "[Tester] Profile wiped to fresh save.")
	end
	MetaService.sync(player)
	MatchService.broadcastSnapshot()
end

function TesterService.init()
	if not RunService:IsStudio() then
		return
	end
	Tester.OnServerEvent:Connect(handle)
end

return TesterService
