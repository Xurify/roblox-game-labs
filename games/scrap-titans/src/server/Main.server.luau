--!strict
-- Server entry point: builds the world, wires authoritative combat/builder/progression
-- remotes, runs the simulation heartbeat and handles player lifecycle.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local Bots = require(script.Parent.Bots)
local Builder = require(script.Parent.Builder)
local Climb = require(script.Parent.Climb)
local Club = require(script.Parent.Club)
local Crush = require(script.Parent.Crush)
local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local Events = require(script.Parent.Events)
local FxBus = require(script.Parent.FxBus)
local Matches = require(script.Parent.Matches)
local Hangar = require(script.Parent.Hangar)
local Proving = require(script.Parent.Proving)
local Tallest = require(script.Parent.Tallest)
local Mechs = require(script.Parent.Mechs)
local Net = require(script.Parent.Net)
local Progression = require(script.Parent.Progression)
local Raids = require(script.Parent.Raids)
local Session = require(script.Parent.Session)
local Story = require(script.Parent.Story)
local Tester = require(script.Parent.Tester)
local World = require(script.Parent.World)

-- Build world and seed hub bots, test-range dummies and marketplace catalog.
World.build()
Hangar.init()
Crush.init()
local bootNow = Clock.now()
Progression.initCatalog(bootNow)
Bots.initDummies(bootNow)
Bots.spawnHubBots(4, bootNow)

-- Wire combat rules.
Mechs.canDamage = function(attacker: Mechs.Mech?, victim: Mechs.Mech): boolean
	if attacker == nil then
		return true
	end
	if attacker == victim or attacker.zone ~= victim.zone then
		return false
	end
	if victim.zone == "bay" then
		return false
	end
	if victim.zone == "hub" then
		return (not attacker.isBot) and victim.isDummy
	end
	return attacker.team ~= victim.team
end

Mechs.onHit = function(attacker: Mechs.Mech?, victim: Mechs.Mech, amount: number, _broke: boolean)
	Raids.onHit(attacker, victim, amount)
	Proving.onHit(attacker, victim, amount)
end

Mechs.onShear = Matches.onShear

Mechs.onDeath = function(victim: Mechs.Mech, killer: Mechs.Mech?)
	local now = Clock.now()
	Climb.onDeath(victim, now)
	Matches.onDeath(victim, killer, now)
	Raids.onDeath(victim, now)
end

local function leaveCurrentActivity(player: Player)
	Hangar.leave(player)
	Proving.leave(player)
	Climb.leave(player)
	Matches.leave(player)
	Raids.leave(player)
	Builder.leave(player)
end

-- The yard and everything reached from it. Its first visit hands over a plain machine to start with.
local function toYard(player: Player, st: Session.PState, now: number)
	local prof = Data.get(player)
	if prof and prof.starter == nil then
		Progression.pickStarter(player, "Scrapper", now)
	end
	Session.toHub(st)
end

-- Unreliable drive intent stream (<= 25 Hz per player).
Net.Drive.OnServerEvent:Connect(function(player: Player, moveX: any, moveZ: any, aim: any, fire: any, boost: any)
	local now = Clock.now()
	if not Net.allow(player, "drive", 28, 10, now) then
		return
	end
	local st = Session.get(player)
	if st == nil then
		return
	end
	local m = st.mech
	if m == nil or not m.alive or st.mode == "bay" then
		return
	end
	local mx = if type(moveX) == "number" and moveX == moveX then math.clamp(moveX, -1, 1) else 0
	local mz = if type(moveZ) == "number" and moveZ == moveZ then math.clamp(moveZ, -1, 1) else 0
	local aimVec: Vector3? = nil
	if typeof(aim) == "Vector3" then
		local v = aim :: Vector3
		if v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e5 then
			aimVec = v
		end
	end
	Mechs.setInput(m, mx, mz, aimVec, fire == true, boost == true)
end)

-- Reliable player action intents.
Net.Action.OnServerEvent:Connect(function(player: Player, action: any, payload: any)
	local now = Clock.now()
	if not Net.allow(player, "action", 14, 14, now) then
		return
	end
	if type(action) ~= "string" then
		return
	end
	local st = Session.get(player)
	if st == nil then
		return
	end
	local arg: { [string]: any } = if type(payload) == "table" then payload else {}

	if action == "climb" then
		if st.mode ~= "climb" then
			leaveCurrentActivity(player)
			Climb.start(player)
		end
		return
	elseif action == "keep" then
		if type(arg.i) == "number" then
			if Climb.keep(player, math.floor(arg.i)) then
				leaveCurrentActivity(player)
				Hangar.enter(player)
			end
		end
		return
	elseif action == "bay" then
		if st.mode ~= "bay" then
			leaveCurrentActivity(player)
			Hangar.enter(player)
		end
		return
	elseif action == "test" then
		if st.mode ~= "test" then
			local kit, ride, rungs = nil, nil, nil
			if type(arg.bay) == "number" then
				kit, ride, rungs = Hangar.borrow(player, math.floor(arg.bay))
			end
			leaveCurrentActivity(player)
			Proving.enter(player, kit, ride, rungs)
		end
		return
	elseif action == "fit" then
		if type(arg.i) == "number" then
			Proving.fit(player, math.floor(arg.i))
		end
		return
	elseif action == "walk" then
		Hangar.walk(player)
		return
	elseif action == "wear" then
		if type(arg.i) == "number" then
			Hangar.wear(player, math.floor(arg.i))
		end
		return
	elseif action == "view" then
		-- Whichever view you chose is still there tomorrow. Whoever has found the key needs no hint about it.
		local prof = Data.get(player)
		if prof and type(arg.inside) == "boolean" then
			prof.climb.view, prof.climb.told = if arg.inside then "in" else "out", true
			Data.markDirty(player)
		end
		return
	elseif action == "told" then
		local prof = Data.get(player)
		if prof then
			prof.climb.told = true
			Data.markDirty(player)
		end
		return
	elseif action == "requestSync" then
		Progression.sync(player, now)
		return
	elseif action == "grab" and st.mode == "climb" then
		Climb.bolt(player, now)
		return
	elseif action == "battle" then
		leaveCurrentActivity(player)
		if not Matches.join(player, now) then
			Session.toHub(st)
		end
	elseif action == "rematch" then
		local rival = Story.rival(player)
		leaveCurrentActivity(player)
		if not Matches.join(player, now, rival) then
			Session.toHub(st)
		end
	elseif action == "refit" then
		if st.mode == "results" then
			Story.refit(player, now)
		elseif st.mode == "hub" and Story.refit(player, now) then
			Session.toHub(st)
		end
	elseif action == "raid" then
		leaveCurrentActivity(player)
		if not Raids.join(player, now) then
			Session.toHub(st)
		end
	elseif action == "hub" then
		leaveCurrentActivity(player)
		toYard(player, st, now)
		Progression.sync(player, now)
	elseif action == "garage" then
		leaveCurrentActivity(player)
		Builder.enter(player, now)
		Progression.sync(player, now)
	elseif action == "range" then
		leaveCurrentActivity(player)
		Session.toRange(st)
		Net.notify(player, "info", "Shoot the yellow joints")
	elseif action == "upgradeCpu" then
		if Progression.upgradeCpu(player, now) then
			Builder.refresh(player, now)
		end
	elseif action == "switchSlot" then
		if type(arg.slot) == "number" and Progression.switchSlot(player, arg.slot, now) then
			Builder.refresh(player, now)
		end
	elseif action == "renameSlot" then
		if type(arg.name) == "string" and Progression.renameSlot(player, arg.name, now) then
			Builder.refresh(player, now)
		end
	elseif action == "loadStarter" then
		local id = if type(arg.id) == "string" then arg.id else "Scrapper"
		if Progression.loadStarterIntoActive(player, id, now) then
			Builder.refresh(player, now)
		end
	elseif action == "place" then
		if
			type(arg.x) == "number"
			and type(arg.y) == "number"
			and type(arg.z) == "number"
			and type(arg.id) == "string"
		then
			local mut = if type(arg.mut) == "string" and arg.mut ~= "" then arg.mut else nil
			local paint = if type(arg.paint) == "string" and arg.paint ~= "" then arg.paint else nil
			Builder.place(player, arg.x, arg.y, arg.z, arg.id, mut, paint, arg.mirror == true, now)
		end
	elseif action == "remove" then
		if type(arg.x) == "number" and type(arg.y) == "number" and type(arg.z) == "number" then
			Builder.remove(player, arg.x, arg.y, arg.z, arg.mirror == true, now)
		end
	elseif action == "paint" then
		if
			type(arg.x) == "number"
			and type(arg.y) == "number"
			and type(arg.z) == "number"
			and type(arg.paint) == "string"
		then
			Builder.paint(player, arg.x, arg.y, arg.z, arg.paint, arg.mirror == true, now)
		end
	elseif action == "undo" then
		Builder.undo(player, now)
	elseif action == "startRefine" then
		if type(arg.job) == "string" then
			Progression.startRefine(player, arg.job, now)
		end
	elseif action == "claimRefine" then
		Progression.claimRefine(player, now)
	elseif action == "buyMerchant" then
		if type(arg.offerId) == "string" then
			Progression.buyMerchant(player, arg.offerId, now)
			Builder.refresh(player, now)
		end
	elseif action == "publish" then
		local name = if type(arg.name) == "string" then arg.name else nil
		Progression.publishBlueprint(player, name, now)
	elseif action == "rent" then
		if type(arg.listingId) == "string" then
			Progression.rentListing(player, arg.listingId, now)
		end
	elseif action == "toggleRental" then
		Progression.toggleRental(player, now)
	elseif action == "claimRoyalties" then
		Progression.claimRoyalties(player, now)
	elseif action == "claimWeekly" then
		Progression.claimWeekly(player, now)
	elseif action == "buyShop" then
		if type(arg.itemId) == "string" then
			Progression.buyShop(player, arg.itemId, now)
			Builder.refresh(player, now)
		end
	elseif action == "grab" then
		if st.mech then
			Club.use(st.mech, now)
		end
	end
end)

-- Studio-only Tester Panel remote.
Net.Tester.OnServerEvent:Connect(function(player: Player, cmd: any, arg: any)
	if not RunService:IsStudio() then
		return
	end
	if type(cmd) ~= "string" then
		return
	end
	Tester.handle(player, cmd, arg)
end)

local function onPlayerAdded(player: Player)
	local now = Clock.now()
	Session.create(player)
	Progression.onJoin(player, now)
	-- The title is up. Its button starts the climb, or opens the yard for someone who knows it.
	Progression.sync(player, now)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player: Player)
	local now = Clock.now()
	leaveCurrentActivity(player)
	Data.save(player, now)
	Data.release(player)
	local st = Session.get(player)
	Session.remove(player)
	if st then
		Hangar.forget((st.bay - 1) % #World.Bays + 1)
	end
	Net.forget(player)
	Story.forget(player)
end)

game:BindToClose(function()
	Data.saveAll(Clock.now())
end)

-- Main simulation heartbeat.
local gateCooldown: { [Player]: number } = {}
local nextHubTelemetry = 0
local nextPeriodicSync = 0
local nextAutoSave = 0

local BATTLE_GATE_POS = World.HubCenter + Vector3.new(0, 0, -152)
local RAID_PORTAL_POS = World.HubCenter + Vector3.new(-132, 0, -34)

RunService.Heartbeat:Connect(function()
	local now = Clock.now()
	Mechs.step(now)
	Club.step(now)
	Crush.step(now)
	Bots.step(now)
	Climb.step(now)
	Proving.step(now)
	Tallest.step(now)
	Matches.step(now)
	Raids.step(now)
	Events.step(now, Progression.topListingLine(), #Players:GetPlayers())
	FxBus.flush()

	-- Hub proximity gates + hub/range telemetry at 4 Hz.
	if now >= nextHubTelemetry then
		nextHubTelemetry = now + 0.25
		for _, st in Session.humans() do
			local m = st.mech
			if m and m.alive and (st.mode == "hub" or st.mode == "range") then
				Net.sync(st.player, "telemetry", {
					hp = math.floor(Mechs.health(m) * 100 + 0.5),
					blocks = m.graph.stats.count,
					maxBlocks = m.graph.initialCount,
					weapons = #m.graph.stats.weapons,
					drive = m.graph.stats.driveKind,
					boosts = m.boostCharges,
					overdrive = Mechs.overdriven(m),
				})
				if st.mode == "hub" and now >= (gateCooldown[st.player] or 0) then
					local pos = m.root.Position
					if (Vector3.new(pos.X, 0, pos.Z) - BATTLE_GATE_POS).Magnitude < 28 then
						gateCooldown[st.player] = now + 3
						leaveCurrentActivity(st.player)
						Matches.join(st.player, now)
					elseif (Vector3.new(pos.X, 0, pos.Z) - RAID_PORTAL_POS).Magnitude < 28 then
						gateCooldown[st.player] = now + 3
						leaveCurrentActivity(st.player)
						if not Raids.join(st.player, now) then
							-- Keep them in hub if rank is too low.
							Session.toHub(st)
						end
					end
				end
			end
		end
	end

	-- Periodic profile/world timer refresh (every 8s) and offline royalty trickle.
	if now >= nextPeriodicSync then
		nextPeriodicSync = now + 8
		for _, p in Players:GetPlayers() do
			Progression.accruePlayer(p, now)
		end
		Progression.syncAll(now)
	end

	-- Periodic autosave (every 30s).
	if now >= nextAutoSave then
		nextAutoSave = now + 30
		for _, p in Players:GetPlayers() do
			if Data.dirty[p] then
				Data.dirty[p] = false
				Data.save(p, now)
			end
		end
	end
end)

print(string.format("[%s] server ready %s", Config.Title, Config.Build))
