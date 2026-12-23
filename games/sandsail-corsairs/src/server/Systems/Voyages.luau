--!strict
-- Voyages: ship ownership in Driftport, launching into gear-capped sectors, derelicts,
-- salvage crates, dead-stretch flotsam, maiden scout, extraction beacon countdowns,
-- sandstorms, Buried City Vault dungeon, and safe settlement back to the permanent hangar.
local Ctx = require(script.Parent.Ctx)
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Dunes = require(ReplicatedStorage.Shared.Sim.Dunes)
local Build = require(script.Parent.Build)
local Data = require(script.Parent.Data)
local World = require(script.Parent.World)
local Ships = require(script.Parent.Ships)
local Figures = require(script.Parent.Figures)

local Voyages = {}

type Crate = {
	part: Part,
	beam: Part?,
	prompt: ProximityPrompt,
	pos: Vector3,
	source: string, -- "crate" | "flotsam" | "vault"
	taken: boolean,
}

export type Voyage = {
	id: number,
	ship: any,
	sectorId: string,
	plan: any,
	rng: any,
	startedAt: number,
	elapsed: number,
	lastBeat: number,
	autopilot: boolean,
	cargo: any,
	crates: { Crate },
	derelictIdx: number,
	waveIdx: number,
	caravanSpawned: boolean,
	beaconOpen: boolean,
	beaconIdx: number,
	beaconPos: Vector3?,
	beaconModel: Model?,
	beaconRing: Part?,
	beaconCountdown: number,
	surgeSpawned: boolean,
	folder: Folder,
	stormActive: boolean,
	charmBonus: number,
	inVault: { [Player]: boolean },
	start: { x: number, z: number }, -- sector-local
	captain: string, -- whose raiders hunt this voyage
	wreck: any?, -- the record this voyage sails back to
	wreckPos: Vector3?,
	wreckTaken: boolean,
	towerIdx: number,
	offer: { home: number, full: number, ends: number, next: string, nextIn: number }?,
}

local voyageSerial = 0
local active: { [number]: Voyage } = {}
local playerShips: { [Player]: any } = {}
local vaultBuilt = false
local vaultFloor: Part? = nil
local vaultPortalPos: Vector3? = nil
local vaultCrates: { Crate } = {}

function Voyages.markBeat(voyage: Voyage?, kind: string)
	if voyage then
		voyage.lastBeat = voyage.elapsed
		if kind == "reward" then
			voyage.lastBeat = voyage.elapsed
		end
	end
end

-- Compute and apply a player's dressed ship stats (sector gear cap enforced during voyages).
function Voyages.refreshShip(player: Player, sectorId: string?, heal: boolean?)
	local ship = playerShips[player]
	local s = Data.get(player)
	if not ship or not s then
		return
	end
	local cap = 99
	if sectorId then
		local sec = Ctx.Config.Sectors[sectorId]
		if sec then
			cap = sec.gearCap
		end
	end
	local eff = Ctx.Economy.effectiveTiers(Ctx.Config, s.profile.tiers, cap)
	local stats = Ctx.Economy.shipStats(Ctx.Config, eff, s.profile.mastery)
	Ships.setStats(ship, stats, heal)
	local extras = {
		fig_bone = s.profile.cosmetics.fig_bone == true,
		lantern_gilded = s.profile.cosmetics.lantern_gilded == true,
	}
	Ships.dress(ship, eff, s.profile.sail, extras)
	Ships.setName(ship, string.format("%s's Walker", player.DisplayName))
end

-- Spawn the player's permanent ship at a free Driftport dock.
function Voyages.spawnPlayerShip(player: Player): any
	local existing = playerShips[player]
	if existing and existing.model.Parent then
		return existing
	end
	local dock = World.freeDock()
	local cf = if dock
		then dock.cf
		else CFrame.new(World.BERTH_X, World.DECK_TOP - 0.5, 0) * CFrame.Angles(0, math.rad(-90), 0)
	local s = Data.get(player)
	local stats = Ctx.Economy.shipStats(
		Ctx.Config,
		s and s.profile.tiers or Ctx.Economy.defaultTiers(Ctx.Config),
		s and s.profile.mastery or nil
	)
	local ship = Ships.spawn("corsair", string.format("%s's Walker", player.DisplayName), cf, stats, "corsair")
	ship.owner = player
	ship.dock = dock
	ship.crew = { player }
	if dock then
		dock.ship = ship
	end
	if Ctx.Combat then
		Ctx.Combat.bindShip(ship)
	end
	Ships.fillCrew(ship, math.max(0, Ctx.Config.Voyage.CrewSize - 1))
	playerShips[player] = ship
	if s then
		s.aboard = ship
	end
	Voyages.refreshShip(player, nil, true)
	return ship
end

function Voyages.getPlayerShip(player: Player): any?
	return playerShips[player]
end

function Voyages.removePlayerShip(player: Player)
	local s = Data.get(player)
	if s and s.aboard and s.aboard.crew then
		for i = #s.aboard.crew, 1, -1 do
			if s.aboard.crew[i] == player then
				table.remove(s.aboard.crew, i)
			end
		end
	end
	local ship = playerShips[player]
	if not ship then
		return
	end
	if ship.voyage then
		Voyages.cleanupVoyage(ship.voyage)
	end
	if ship.dock then
		ship.dock.ship = nil
	end
	Ships.remove(ship)
	playerShips[player] = nil
end

-- Build the friendly hub NPCs so Driftport feels alive on second zero.
function Voyages.spawnHubFolk()
	local plaza = World.props and World.props:FindFirstChild("Plaza")
	if not plaza or not plaza:IsA("BasePart") then
		return
	end
	local spots = {
		{ name = "Shipwright Hal", pos = Vector3.new(-10, 0, -76) },
		{ name = "Drifting Merchant", pos = Vector3.new(-68, 0, -40) },
		{ name = "Postmaster Vey", pos = Vector3.new(-74, 0, 24) },
		{ name = "Harbor Master", pos = Vector3.new(64, 0, -10) },
		{ name = "Corsair Mara (bot)", pos = Vector3.new(44, 0, 18) },
		{ name = "Corsair Dax (bot)", pos = Vector3.new(98, 0, -28) },
	}
	for _, info in spots do
		local fig = Figures.spawn(plaza, info.pos, "hub", info.name, 100, 0)
		fig.goal = nil
	end
end

-- Build the Buried City Vault dungeon deep beneath Deep Ergs (once).
local function ensureVault()
	if vaultBuilt then
		return
	end
	vaultBuilt = true
	local deep = Ctx.Config.Sectors.deep
	local cx, cz = deep.center.x, deep.center.z
	local y = Ctx.Config.Dungeon.Depth
	local folder = Instance.new("Folder")
	folder.Name = "BuriedCityVault"
	folder.Parent = World.props
	local floor = Build.part({
		Name = "VaultFloor",
		Size = Vector3.new(180, 4, 180),
		CFrame = CFrame.new(cx, y - 2, cz),
		Material = Enum.Material.Basalt,
		Color = Color3.fromRGB(48, 44, 52),
		Parent = folder,
	})
	vaultFloor = floor
	CollectionService:AddTag(floor, "VaultHall")
	-- Glowing ceiling & enclosing walls
	Build.part({
		Name = "VaultCeiling",
		Size = Vector3.new(180, 4, 180),
		CFrame = CFrame.new(cx, y + 48, cz),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(32, 30, 38),
		Parent = folder,
	})
	for _, off in
		{
			{ Vector3.new(0, 24, -90), Vector3.new(180, 50, 4) },
			{ Vector3.new(0, 24, 90), Vector3.new(180, 50, 4) },
			{ Vector3.new(-90, 24, 0), Vector3.new(4, 50, 180) },
			{ Vector3.new(90, 24, 0), Vector3.new(4, 50, 180) },
		}
	do
		Build.part({
			Name = "VaultWall",
			Size = off[2],
			CFrame = CFrame.new(cx + off[1].X, y + off[1].Y, cz + off[1].Z),
			Material = Enum.Material.Sandstone,
			Color = Color3.fromRGB(70, 56, 48),
			Parent = folder,
		})
	end
	-- Neon pillars
	for _, sx in { -45, 45 } do
		for _, sz in { -45, 45 } do
			local pillar = Build.part({
				Name = "Pillar",
				Size = Vector3.new(8, 48, 8),
				CFrame = CFrame.new(cx + sx, y + 24, cz + sz),
				Material = Enum.Material.Sandstone,
				Color = Color3.fromRGB(110, 88, 68),
				Parent = folder,
			})
			Build.light(pillar, Color3.fromRGB(110, 220, 255), 55, 2)
		end
	end
	-- Surface entrance obelisk in Deep Ergs
	vaultPortalPos = Vector3.new(cx + 120, 4, cz + 120)
	local gate = Build.part({
		Name = "VaultEntrance",
		Size = Vector3.new(16, 28, 16),
		CFrame = CFrame.new(vaultPortalPos :: Vector3 + Vector3.new(0, 12, 0)),
		Material = Enum.Material.Basalt,
		Color = Color3.fromRGB(40, 38, 48),
		Parent = folder,
	})
	local core = Build.part({
		Name = "VaultGlow",
		Size = Vector3.new(8, 16, 8),
		CFrame = gate.CFrame * CFrame.new(0, -4, 0),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(110, 230, 255),
		CanCollide = false,
		Parent = folder,
	})
	Build.light(core, Color3.fromRGB(110, 230, 255), 50, 2.5)
	CollectionService:AddTag(gate, "VaultGate")
	local enterPrompt = Build.prompt(gate, "Enter Vault", "Buried City", 0.5, 24)
	enterPrompt.Triggered:Connect(function(player: Player)
		Voyages.enterVault(player)
	end)
	-- Exit portal inside the vault
	local exitPad = Build.part({
		Name = "VaultExit",
		Size = Vector3.new(14, 1, 14),
		CFrame = CFrame.new(cx, y + 0.6, cz + 68),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 210, 90),
		Parent = folder,
	})
	CollectionService:AddTag(exitPad, "VaultExit")
	local exitPrompt = Build.prompt(exitPad, "Return to Ship", "Exit Vault", 0, 22)
	exitPrompt.Triggered:Connect(function(player: Player)
		Voyages.exitVault(player)
	end)
	-- Guardians & vault crates
	Voyages.resetVaultContents()
end

function Voyages.resetVaultContents()
	local floor = vaultFloor
	if not floor then
		return
	end
	for _, fig in Figures.on(floor, "guardian") do
		Figures.remove(fig)
	end
	for _, c in vaultCrates do
		if c.part.Parent then
			c.part:Destroy()
		end
	end
	vaultCrates = {}
	local D = Ctx.Config.Dungeon
	for i = 1, D.Guardians do
		local a = (i / D.Guardians) * math.pi * 2
		local fig = Figures.spawn(
			floor,
			Vector3.new(math.cos(a) * 32, 0, math.sin(a) * 32),
			"guardian",
			"Vault Guardian",
			D.GuardianHp,
			D.GuardianDamage,
			1.25
		)
		fig.owner = nil
	end
	for i = 1, D.VaultCrates do
		local x = ((i - 1) - (D.VaultCrates - 1) / 2) * 18
		local p = Build.part({
			Name = "VaultCrate",
			Size = Vector3.new(5, 4, 5),
			CFrame = floor.CFrame * CFrame.new(x, 4, -20),
			Material = Enum.Material.Neon,
			Color = Color3.fromRGB(255, 200, 90),
			Parent = floor.Parent,
		})
		Build.light(p, Color3.fromRGB(255, 200, 90), 24, 2)
		CollectionService:AddTag(p, "VaultCrate")
		local prompt = Build.prompt(p, "Loot Vault", "Vault Crate", 0.6, 18)
		local crate: Crate =
			{ part = p, beam = nil, prompt = prompt, pos = p.Position, source = "vault", taken = false }
		prompt.Triggered:Connect(function(player: Player)
			Voyages.takeVaultCrate(player, crate)
		end)
		table.insert(vaultCrates, crate)
	end
end

function Voyages.enterVault(player: Player)
	ensureVault()
	local floor = vaultFloor
	local root = Ctx.root(player)
	if not floor or not root or not player.Character then
		return
	end
	Voyages.resetVaultContents()
	player.Character:PivotTo(floor.CFrame * CFrame.new(0, 6, 56))
	root.AssemblyLinearVelocity = Vector3.zero
	local s = Data.get(player)
	if s and s.aboard and s.aboard.voyage then
		s.aboard.voyage.inVault[player] = true
	end
	Ctx.toast(player, "The buried city. Break the guardians, take the gold", "gold")
end

function Voyages.exitVault(player: Player)
	local s = Data.get(player)
	local root = Ctx.root(player)
	if not s or not root or not player.Character then
		return
	end
	local ship = s.aboard
	if ship and ship.voyage then
		ship.voyage.inVault[player] = nil
	end
	if ship and ship.alive then
		player.Character:PivotTo(Ships.deckPoint(ship, 0, ship.length / 2 - 10))
		root.AssemblyLinearVelocity = Vector3.zero
	end
	Ctx.toast(player, "Back on deck", "info")
end

function Voyages.onGuardianKilled(player: Player, _fig: any)
	Data.addXp(player, 18)
	Ctx.toast(player, "Guardian shattered! +18 XP", "good")
end

function Voyages.takeVaultCrate(player: Player, crate: Crate)
	if crate.taken then
		return
	end
	crate.taken = true
	crate.prompt.Enabled = false
	crate.part.Transparency = 0.85
	local s = Data.get(player)
	if not s then
		return
	end
	local rng = Ctx.Rng.new(Ctx.seed())
	local drop = Ctx.Loot.roll(
		Ctx.Config,
		rng,
		"vault",
		"deep",
		1,
		s.profile.pity,
		Ctx.mutationMul * Ctx.Config.Dungeon.MutationMul,
		tostring(player.UserId)
	)
	local ship = s.aboard
	if ship and ship.voyage then
		Ctx.Loot.merge(ship.voyage.cargo, drop)
		Voyages.markBeat(ship.voyage, "reward")
	else
		s.profile.scrap += drop.scrap
		s.profile.cores += drop.cores
		s.profile.rawGlass += drop.rawGlass
		for _, r in drop.relics do
			table.insert(s.profile.relics, r)
		end
	end
	for _, r in drop.relics do
		if r.mutation then
			Ctx.announce(
				string.format("%s pulled a %s %s from the Buried City!", player.DisplayName, r.mutation, r.name),
				"gold"
			)
		end
	end
	Data.addXp(player, drop.xp)
	Ctx.toast(player, string.format("Old gold! +%d scrap, +%d cores", drop.scrap, drop.cores), "gold")
	s.dirty = true
end

-- Drop a sector position onto the dunes (the vault far below keeps its own floor).
local function onSand(at: Vector3): Vector3
	if at.Y < -100 then
		return at
	end
	return Vector3.new(at.X, (Dunes.height(at.X, at.Z)), at.Z)
end

-- Create a glowing salvage crate on the desert floor.
local function spawnCrate(voyage: Voyage, at: Vector3, source: string): Crate
	local isFlotsam = source == "flotsam"
	local worldPos = onSand(at)
	local color = if isFlotsam then Color3.fromRGB(140, 230, 255) else Color3.fromRGB(255, 200, 90)
	local size = if isFlotsam then Vector3.new(4, 3, 4) else Vector3.new(5, 4, 5)
	local part = Build.part({
		Name = if isFlotsam then "Flotsam" else "Crate",
		Size = size,
		CFrame = CFrame.new(worldPos + Vector3.new(0, 2.5, 0)),
		Material = Enum.Material.WoodPlanks,
		Color = if isFlotsam then Color3.fromRGB(100, 180, 210) else Color3.fromRGB(185, 130, 62),
		Parent = voyage.folder,
	})
	-- Bright vertical shimmer pillar so crates read cleanly from the deck on mobile
	local beam = Build.part({
		Name = "Shimmer",
		Size = Vector3.new(0.8, 42, 0.8),
		CFrame = CFrame.new(worldPos + Vector3.new(0, 22, 0)),
		Material = Enum.Material.Neon,
		Color = color,
		Transparency = 0.55,
		CanCollide = false,
		CanQuery = false,
		Parent = voyage.folder,
	})
	CollectionService:AddTag(part, if isFlotsam then "Flotsam" else "Crate")
	CollectionService:AddTag(beam, "Shimmer")
	local prompt = Build.prompt(
		part,
		if isFlotsam then "Haul Flotsam" else "Salvage Crate",
		if isFlotsam then "Flotsam Cache" else "Derelict Crate",
		0,
		55
	)
	local crate: Crate = { part = part, beam = beam, prompt = prompt, pos = worldPos, source = source, taken = false }
	prompt.Triggered:Connect(function(player: Player)
		Voyages.collectCrate(player, voyage, crate)
	end)
	table.insert(voyage.crates, crate)
	return crate
end

function Voyages.collectCrate(player: Player, voyage: Voyage, crate: Crate)
	if crate.taken then
		return
	end
	crate.taken = true
	crate.prompt.Enabled = false
	crate.part:Destroy()
	if crate.beam and crate.beam.Parent then
		crate.beam:Destroy()
	end
	local s = Data.get(player)
	if not s then
		return
	end
	if crate.source == "wreck" and voyage.wreck then
		-- your own cargo back, to the coin: no dice, no second helping
		local rec = voyage.wreck
		voyage.wreckTaken = true
		Ctx.Loot.merge(voyage.cargo, rec.cargo)
		Voyages.markBeat(voyage, "reward")
		for _, p in voyage.ship.crew do
			Ctx.Remotes.Fx:FireClient(p, "reclaim", { value = rec.value, pos = crate.pos })
		end
		s.dirty = true
		return
	end
	local lootMul = voyage.ship.stats.lootMul or 1
	local mutMul = Ctx.mutationMul * voyage.charmBonus
	local drop = Ctx.Loot.roll(
		Ctx.Config,
		voyage.rng,
		crate.source,
		voyage.sectorId,
		lootMul,
		s.profile.pity,
		mutMul,
		tostring(player.UserId)
	)
	Ctx.Loot.merge(voyage.cargo, drop)
	Voyages.markBeat(voyage, "reward")
	s.profile.stats.crates += 1
	local week = Ctx.Clock.state(Ctx.Config, Ctx.now()).week
	local reward = Ctx.Season.progress(Ctx.Config, s.profile, week, "salvage", 1)
	if reward then
		Ctx.announce(string.format("%s finished the weekly bounty!", player.DisplayName), "gold")
	end
	Data.addXp(player, drop.xp)
	local msg = string.format("+%d scrap", drop.scrap)
	if drop.cores > 0 then
		msg ..= string.format(" +%d cores", drop.cores)
	end
	if drop.rawGlass > 0 then
		msg ..= string.format(" +%d glass", drop.rawGlass)
	end
	for _, r in drop.relics do
		msg ..= string.format(" [%s]", (if r.mutation then r.mutation .. " " else "") .. r.name)
		if r.mutation then
			Ctx.announce(string.format("%s found a RARE %s %s!", player.DisplayName, r.mutation, r.name), "gold")
		end
	end
	Ctx.toast(player, msg, "good")
	Ctx.fxAll("boom", { pos = crate.pos + Vector3.new(0, 3, 0), size = 5, color = { 255, 220, 120 } })
	s.dirty = true
end

-- Salvage intent button (works from deck without having to walk to the crate on phone!)
function Voyages.salvageIntent(player: Player)
	local s = Data.get(player)
	if not s or not s.aboard or not s.aboard.voyage then
		return
	end
	local voyage: Voyage = s.aboard.voyage
	local shipPos = voyage.ship.deck.Position
	local best: Crate? = nil
	local bestD = 95
	for _, c in voyage.crates do
		if not c.taken then
			local d = (c.pos - shipPos).Magnitude
			if d < bestD then
				bestD = d
				best = c
			end
		end
	end
	if best then
		Voyages.collectCrate(player, voyage, best)
		return
	end
	-- in a fight the captain has other worries
	for _, other in Ships.all() do
		if other.ai and other.ai.targetShip == voyage.ship and (other.deck.Position - shipPos).Magnitude < 450 then
			return
		end
	end
	Ctx.toast(player, "Nothing in reach. Steer for a yellow kite", "info")
end

-- Spawn derelict hulks and crates from the pure Director plan.
local function buildDerelicts(voyage: Voyage)
	local center = World.sectorCenter(voyage.sectorId)
	for i, d in voyage.plan.derelicts do
		local wp = onSand(center + Vector3.new(d.x, 0, d.z))
		-- Broken hull silhouette
		local hulk = Build.part({
			Name = "Derelict_" .. tostring(i),
			Size = Vector3.new(16, 7, 30),
			CFrame = CFrame.new(wp + Vector3.new(0, 2, 0)) * CFrame.Angles(0.08, i * 1.1, 0.22),
			Material = Enum.Material.WoodPlanks,
			Color = Color3.fromRGB(92, 68, 48),
			Parent = voyage.folder,
		})
		CollectionService:AddTag(hulk, "Derelict")
		for k = 1, d.crates do
			local a = (k / d.crates) * math.pi * 2
			spawnCrate(voyage, wp + Vector3.new(math.cos(a) * 18, 0, math.sin(a) * 18), "crate")
		end
	end
end

-- The wreck of the last voyage, lying where it fell with its cargo still aboard.
local function buildWreck(voyage: Voyage)
	local rec = voyage.wreck
	if not rec then
		return
	end
	local center = World.sectorCenter(voyage.sectorId)
	local crate = spawnCrate(voyage, center + Vector3.new(rec.x, 0, rec.z), "wreck")
	-- come in along a lane that leaves the hull standing clear on the starboard bow, not behind your own sail
	local h = voyage.plan.heading
	local ahead, right = Vector3.new(math.sin(h), 0, math.cos(h)), Vector3.new(-math.cos(h), 0, math.sin(h))
	voyage.wreckPos = crate.pos - ahead * 22 - right * 24
	local hulk = Build.part({
		Name = "OwnWreck",
		Size = Vector3.new(14, 8, 30),
		CFrame = CFrame.new(crate.pos + ahead * 24 + right * 16 + Vector3.new(0, 2, 0)) * CFrame.Angles(0, h + 1.9, 0),
		Material = Enum.Material.WoodPlanks,
		Color = Color3.fromRGB(92, 68, 48),
		Parent = voyage.folder,
	})
	hulk:SetAttribute("Sail", rec.sail)
	hulk:SetAttribute("Side", if rec.side == "left" then -1 else 1)
	hulk:SetAttribute("Value", rec.value)
	hulk:SetAttribute("Owner", if voyage.ship.owner then voyage.ship.owner.UserId else 0)
	CollectionService:AddTag(hulk, "OwnWreck")
	-- the one who sank you is waiting beside it
	if rec.captain and Ctx.Combat then
		local rival = Ctx.Combat.spawnRaider(
			voyage.sectorId,
			crate.pos + ahead * 84 - right * 34,
			voyage.ship,
			false,
			rec.captain
		)
		Ships.setName(rival, rec.captain)
		rival.ai.hold = true
		rival.ai.rival = rec.captain
		voyage.waveIdx = 2 -- the duel stands in for the first scout
	end
end

-- Raiders keep sailing under one captain's name for the whole voyage.
function Voyages.met(voyage: Voyage, name: string)
	for _, p in voyage.ship.crew do
		local s = Data.get(p)
		if s then
			local them, you = Ctx.Wreck.tally(s.profile.loop, name)
			Ctx.Remotes.Fx:FireClient(p, "rival", { name = name, them = them, you = you })
		end
	end
end

local function openTower(voyage: Voyage)
	local cfg = Ctx.Config.Voyage
	local kept = Ctx.Wreck.half(voyage.cargo)
	local home, full = Ctx.Wreck.value(kept), Ctx.Wreck.value(voyage.cargo)
	if home <= 0 then
		return
	end
	local caravan = not voyage.caravanSpawned and voyage.plan.caravanAt
	voyage.offer = {
		home = home,
		full = full,
		ends = voyage.elapsed + cfg.TowerSeconds,
		next = if caravan then "caravan" else "home",
		nextIn = math.max(0, (if caravan then voyage.plan.caravanAt else cfg.BeaconOpenAt) - voyage.elapsed),
	}
	local st = voyage.ship.state
	local fx, fz = math.sin(st.heading), math.cos(st.heading)
	local at = onSand(Vector3.new(st.x + fx * 210 - fz * 46, 0, st.z + fz * 210 + fx * 46))
	local tower = Build.part({
		Name = "SignalTower",
		Size = Vector3.new(8, 60, 8),
		CFrame = CFrame.lookAt(at + Vector3.new(0, 28, 0), Vector3.new(st.x, at.Y + 28, st.z)),
		Material = Enum.Material.WoodPlanks,
		Color = Color3.fromRGB(140, 74, 107),
		Parent = voyage.folder,
	})
	CollectionService:AddTag(tower, "SignalTower")
	Voyages.markBeat(voyage, "offer")
end

function Voyages.pushOn(player: Player)
	local v = Voyages.activeFor(player)
	if v and v.offer and v.ship.owner == player then
		v.offer = nil
	end
end

-- Open the extraction beacon pillar and hold ring.
function Voyages.openBeacon(voyage: Voyage)
	if voyage.beaconOpen then
		return
	end
	voyage.beaconOpen = true
	voyage.beaconCountdown = Ctx.Config.Voyage.CountdownSeconds
	local center = World.sectorCenter(voyage.sectorId)
	local bp = voyage.plan.beacons[voyage.beaconIdx] or voyage.plan.beacons[1]
	local wp = center + Vector3.new(bp.x, Dunes.FLOOR, bp.z)
	voyage.beaconPos = wp
	local model = Instance.new("Model")
	model.Name = "ExtractionBeacon"
	local pillar = Build.part({
		Name = "BeaconPillar",
		Size = Vector3.new(6, 220, 6),
		CFrame = CFrame.new(wp + Vector3.new(0, 110, 0)),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(110, 230, 130),
		Transparency = 0.4,
		CanCollide = false,
		Parent = model,
	})
	-- the tower is drawn on the far rim, right of the way in, so it never hides the ship inside the ring
	local way = (wp - voyage.ship.deck.Position) * Vector3.new(1, 0, 1)
	local ahead = if way.Magnitude > 1 then way.Unit else Vector3.zAxis
	local side = ahead * 0.35 + Vector3.new(-ahead.Z, 0, ahead.X) * 0.94
	pillar:SetAttribute("Side", side * Ctx.Config.Voyage.BeaconHoldRadius)
	CollectionService:AddTag(pillar, "Beacon")
	local ring = Build.part({
		Name = "HoldRing",
		Size = Vector3.new(2, Ctx.Config.Voyage.BeaconHoldRadius * 2, Ctx.Config.Voyage.BeaconHoldRadius * 2),
		Shape = Enum.PartType.Cylinder,
		CFrame = CFrame.new(wp + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(110, 230, 130),
		Transparency = 0.78,
		CanCollide = false,
		Parent = model,
	})
	CollectionService:AddTag(ring, "HoldRing")
	model.Parent = voyage.folder
	voyage.beaconModel = model
	voyage.beaconRing = ring
	for _, p in voyage.ship.crew do
		Ctx.toast(p, "Smoke on the horizon! That is the way home", "good")
	end
	Ctx.announce("Homeward smoke rises over " .. Ctx.Config.Sectors[voyage.sectorId].name, "info")
end

local function fateLine(fate: any): any
	return {
		seconds = fate.seconds,
		cause = fate.cause,
		captain = fate.captain,
		side = if (fate.side or 1) < 0 then "left" else "right",
	}
end

-- Return a player ship & crew to its Driftport dock and settle cargo safely.
function Voyages.finishVoyage(voyage: Voyage, outcome: string)
	if not active[voyage.id] then
		return
	end
	active[voyage.id] = nil
	local ship = voyage.ship
	local humans = 0
	for _, p in ship.crew do
		if p.Parent then
			humans += 1
		end
	end
	humans = math.max(1, humans)
	local center = World.sectorCenter(voyage.sectorId)
	local cause = ship.lastCause or {}
	local fate = {
		sector = voyage.sectorId,
		x = ship.state.x - center.X,
		z = ship.state.z - center.Z,
		from = voyage.start,
		seconds = voyage.elapsed,
		cause = cause.kind or "sand",
		captain = cause.captain,
		side = ship.lastHitSide,
		sail = ship.model:GetAttribute("Sail"),
	}
	for _, p in ship.crew do
		local s = Data.get(p)
		if s then
			local stats, loop = s.profile.stats, s.profile.loop
			local finished, prevBest = stats.voyages, stats.bestHaul
			local cargo, left = voyage.cargo, nil
			if outcome == "turned" then
				cargo, left = Ctx.Wreck.half(voyage.cargo)
			end
			local settlement = Ctx.Hangar.settle(Ctx.Config, s.profile, cargo, outcome, humans, left)
			local truth: string? = nil
			local rec = nil
			if outcome == "wrecked" then
				rec = Ctx.Wreck.record(voyage.cargo, fate)
				truth = Ctx.Wreck.truth(fateLine(fate))
			end
			if outcome == "wrecked" or (voyage.wreck and p == ship.owner) then
				Ctx.Wreck.after(loop, rec)
			end
			local rival = nil
			if rec and rec.captain then
				local them, you = Ctx.Wreck.tally(loop, rec.captain)
				rival = { name = rec.captain, them = them, you = you }
			end
			s.chosenSector = voyage.sectorId
			if outcome == "extracted" then
				local week = Ctx.Clock.state(Ctx.Config, Ctx.now()).week
				Ctx.Season.progress(Ctx.Config, s.profile, week, "extract", 1)
			end
			local info = Ctx.Hangar.levelInfo(Ctx.Config, s.profile.xp)
			Ctx.Remotes.Fx:FireClient(p, "haul", {
				outcome = outcome,
				banked = settlement.banked,
				lost = settlement.lost,
				bonusFrac = settlement.bonusFrac,
				value = settlement.value,
				xp = settlement.xp,
				renown = info,
				truth = truth,
				seconds = math.floor(voyage.elapsed),
				reclaimed = if voyage.wreckTaken and voyage.wreck then voyage.wreck.value else nil,
				lying = rec and rec.value,
				wreckCargo = rec and rec.cargo,
				leftValue = left and Ctx.Wreck.value(left),
				rival = rival,
				result = Ctx.Wreck.result(prevBest, settlement.value, finished),
				next = Ctx.Wreck.next(loop, stats.bestHaul, voyage.sectorId),
			})
			s.dirty = true
			task.spawn(Data.save, p)
		end
	end
	ship.voyage = nil
	ship.moving = false
	ship.input = { throttle = 0, steer = 0 }
	voyage.folder:Destroy()
	-- Clean lingering raiders targeting this ship
	for _, other in Ships.all() do
		if other.ai and other.ai.targetShip == ship then
			Ships.remove(other)
		end
	end
	Ships.restore(ship)
	local dock = ship.dock
	local dockPos = if dock then dock.cf.Position else Vector3.new(World.BERTH_X, World.DECK_TOP - 0.5, 0)
	Ships.teleport(ship, dockPos, math.rad(90), ship.crew)
	-- Home is the harbour, not the shadow under the hull.
	local quay = World.spawn
	for _, p in ship.crew do
		local root = Ctx.root(p)
		if quay and root and p.Character then
			p.Character:PivotTo(quay.CFrame * CFrame.new(0, 3.6, 0))
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end
	if ship.owner then
		Voyages.refreshShip(ship.owner, nil, true)
	end
	for _, p in ship.crew do
		local s = Data.get(p)
		if s then
			s.helm = nil
			s.steer = { throttle = 0, steer = 0, at = 0 }
		end
	end
end

function Voyages.cleanupVoyage(voyage: Voyage)
	active[voyage.id] = nil
	if voyage.folder.Parent then
		voyage.folder:Destroy()
	end
end

function Voyages.onRaiderSunk(voyage: Voyage, raider: any, by: Player?)
	local rivalName = raider.ai and raider.ai.rival
	if rivalName then
		for _, p in voyage.ship.crew do
			local ps = Data.get(p)
			if ps then
				local them, you = Ctx.Wreck.beat(ps.profile.loop, rivalName)
				Ctx.Remotes.Fx:FireClient(p, "rival", { name = rivalName, them = them, you = you, sunk = true })
			end
		end
	end
	local owner = by or voyage.ship.owner
	local s = owner and Data.get(owner)
	if not s then
		return
	end
	local trampled = raider.ai and raider.ai.trampled
	local drop = Ctx.Loot.roll(
		Ctx.Config,
		voyage.rng,
		"raider",
		voyage.sectorId,
		(voyage.ship.stats.lootMul or 1) * (if trampled then Ctx.Config.Combat.Trample.Loot else 1),
		s.profile.pity,
		Ctx.mutationMul * voyage.charmBonus,
		tostring(owner.UserId)
	)
	Ctx.Loot.merge(voyage.cargo, drop)
	Voyages.markBeat(voyage, "reward")
	s.profile.stats.raidersSunk += 1
	local week = Ctx.Clock.state(Ctx.Config, Ctx.now()).week
	Ctx.Season.progress(Ctx.Config, s.profile, week, "sink", 1)
	Data.addXp(owner, drop.xp)
	for _, r in drop.relics do
		if r.mutation then
			Ctx.announce(string.format("%s salvaged a RARE %s %s!", owner.DisplayName, r.mutation, r.name), "gold")
		end
	end
	Ctx.toast(
		owner,
		string.format(
			if trampled then "Walked over! Double plunder: +%d scrap" else "Raider down! +%d scrap",
			drop.scrap
		),
		if trampled then "gold" else "good"
	)
	s.dirty = true
end

function Voyages.onCaravanSunk(voyage: Voyage, _caravan: any, by: Player?)
	local owner = by or voyage.ship.owner
	local s = owner and Data.get(owner)
	if not s then
		return
	end
	local drop = Ctx.Loot.roll(
		Ctx.Config,
		voyage.rng,
		"caravan",
		voyage.sectorId,
		voyage.ship.stats.lootMul or 1,
		s.profile.pity,
		Ctx.mutationMul * voyage.charmBonus,
		tostring(owner.UserId)
	)
	Ctx.Loot.merge(voyage.cargo, drop)
	Voyages.markBeat(voyage, "reward")
	s.profile.stats.caravans += 1
	local week = Ctx.Clock.state(Ctx.Config, Ctx.now()).week
	Ctx.Season.progress(Ctx.Config, s.profile, week, "caravan", 1)
	Data.addXp(owner, drop.xp)
	Ctx.announce(
		string.format(
			"%s plundered a Caravan Convoy! (+%d scrap, +%d cores)",
			owner.DisplayName,
			drop.scrap,
			drop.cores
		),
		"gold"
	)
	s.dirty = true
end

function Voyages.onPlayerShipSunk(ship: any)
	if ship.voyage then
		for _, p in ship.crew do
			Ctx.toast(p, "She is down! The cargo stays with the wreck", "bad")
		end
		task.delay(1.8, function()
			if ship.voyage then
				Voyages.finishVoyage(ship.voyage, "wrecked")
			end
		end)
	end
end

function Voyages.launch(player: Player, sectorId: string, ignoreGate: boolean?): (boolean, string)
	local s = Data.get(player)
	if not s then
		return false, "No session"
	end
	local ship = playerShips[player]
	if not ship then
		ship = Voyages.spawnPlayerShip(player)
	end
	if ship.voyage then
		return false, "Already on a voyage"
	end
	local wreck = s.profile.loop.wreck
	if wreck and sectorId == "wreck" then
		sectorId = wreck.sector
	end
	if not Ctx.Config.Sectors[sectorId] then
		sectorId = "shallows"
	end
	if wreck and wreck.sector ~= sectorId then
		wreck = nil
	end
	if not ignoreGate then
		local access =
			Ctx.Economy.sectorAccess(Ctx.Config, sectorId, s.profile.tiers, Data.level(s), Data.accountDay(s))
		if not access.ok then
			return false, access.reason or "Sector locked"
		end
	end
	s.chosenSector = sectorId
	local charmBonus = 1
	if s.profile.charms and s.profile.charms > 0 then
		s.profile.charms -= 1
		charmBonus = 2
		Ctx.toast(player, "Mirage Charm lit: twice the odds of strange relics", "gold")
	end
	voyageSerial += 1
	local rng = Ctx.Rng.new(Ctx.seed())
	local plan = Ctx.Director.plan(Ctx.Config, sectorId, rng, voyageSerial)
	if wreck then
		-- set out within sight of the smoke, compass on it; the old hulks come nearest first
		plan.start.x, plan.start.z, plan.heading = Ctx.Wreck.start(wreck)
		table.sort(plan.derelicts, function(a: any, b: any): boolean
			return (a.x - wreck.x) ^ 2 + (a.z - wreck.z) ^ 2 < (b.x - wreck.x) ^ 2 + (b.z - wreck.z) ^ 2
		end)
	end
	local folder = Instance.new("Folder")
	folder.Name = string.format("Voyage_%d", voyageSerial)
	folder.Parent = World.props
	local voyage: Voyage = {
		id = voyageSerial,
		ship = ship,
		sectorId = sectorId,
		plan = plan,
		rng = rng,
		startedAt = os.clock(),
		elapsed = 0,
		lastBeat = 0,
		autopilot = true,
		cargo = Ctx.Loot.emptyDrop(),
		crates = {},
		derelictIdx = 1,
		waveIdx = 1,
		caravanSpawned = false,
		beaconOpen = false,
		beaconIdx = 1,
		beaconPos = nil,
		beaconModel = nil,
		beaconRing = nil,
		beaconCountdown = Ctx.Config.Voyage.CountdownSeconds,
		surgeSpawned = false,
		folder = folder,
		stormActive = false,
		charmBonus = charmBonus,
		inVault = {},
		start = { x = plan.start.x, z = plan.start.z },
		captain = if wreck and wreck.captain then wreck.captain else Ctx.Wreck.captain(voyageSerial),
		wreck = wreck,
		wreckPos = nil,
		wreckTaken = false,
		towerIdx = 1,
		offer = nil,
	}
	active[voyage.id] = voyage
	ship.voyage = voyage
	ship.sector = sectorId
	ship.lastCause = nil
	ship.lastHitSide = 0
	Voyages.refreshShip(player, sectorId, true)
	local humans = 0
	for _, p in ship.crew do
		if p.Parent then
			humans += 1
		end
	end
	local botCount = math.max(0, Ctx.Config.Voyage.CrewSize - humans)
	Ships.fillCrew(ship, botCount)
	buildDerelicts(voyage)
	if Ctx.Config.Sectors[sectorId].dungeon then
		ensureVault()
	end
	local center = World.sectorCenter(sectorId)
	local startPos = center + Vector3.new(plan.start.x, World.DECK_TOP - 0.5, plan.start.z)
	-- Teleport ship & crew onto the deck in the sector
	for _, p in ship.crew do
		local char = p.Character
		local root = Ctx.root(p)
		if char and root then
			char:PivotTo(Ships.deckPoint(ship, 0, ship.length / 2 - 10))
		end
	end
	Ships.teleport(ship, startPos, plan.heading, ship.crew)
	ship.moving = true
	s.dirty = true
	local sec = Ctx.Config.Sectors[sectorId]
	buildWreck(voyage)
	Ctx.toast(
		player,
		if wreck
			then string.format("Your wreck lies ahead with %d of cargo", wreck.value)
			else string.format("Bound for %s", sec.name),
		"good"
	)
	return true, "ok"
end

function Voyages.activeFor(player: Player): Voyage?
	local s = Data.get(player)
	return s and s.aboard and s.aboard.voyage or nil
end

function Voyages.activeList(): { [number]: Voyage }
	return active
end

function Voyages.toggleAutopilot(player: Player)
	local v = Voyages.activeFor(player)
	if not v then
		return
	end
	v.autopilot = not v.autopilot
	Ctx.toast(player, if v.autopilot then "The crew has the wheel" else "The wheel is yours, captain", "info")
end

function Voyages.recall(player: Player)
	local v = Voyages.activeFor(player)
	if not v then
		return
	end
	-- Only the captain turns the ship, and only once a signal tower has been raised.
	if v.ship.owner ~= player or (not v.offer and v.towerIdx <= 1) or v.ship.sinking then
		return
	end
	Voyages.finishVoyage(v, "turned")
end

-- Tester: raise the next signal tower at once.
function Voyages.forceTower(player: Player)
	local v = Voyages.activeFor(player)
	if v then
		if Ctx.Wreck.value(v.cargo) <= 0 then
			v.cargo.scrap += 240
		end
		v.towerIdx = math.max(2, v.towerIdx)
		openTower(v)
	end
end

function Voyages.forceBeacon(player: Player)
	local v = Voyages.activeFor(player)
	if v then
		Voyages.openBeacon(v)
	end
end

function Voyages.spawnWaveNow(voyage: Voyage, count: number, scout: boolean?)
	local ship = voyage.ship
	for i = 1, count do
		local a = (i / math.max(1, count)) * math.pi * 2 + math.random() * 0.6
		local offset = Vector3.new(math.cos(a) * 260, 0, math.sin(a) * 260)
		if Ctx.Combat then
			Ctx.Combat.spawnRaider(voyage.sectorId, ship.deck.Position + offset, ship, scout, voyage.captain)
		end
	end
end

function Voyages.tick(dt: number, _clock: number)
	for _, v in active do
		local ship = v.ship
		if not ship.alive or ship.sinking then
			continue
		end
		v.elapsed += dt
		-- Steering: player manual helm overrides autopilot
		local ownerSession = ship.owner and Data.get(ship.owner)
		local manual = ownerSession and (os.clock() - ownerSession.steer.at) < 0.35
		if manual and ownerSession then
			v.autopilot = false
			local wheel = { throttle = ownerSession.steer.throttle, steer = ownerSession.steer.steer }
			ship.input = Ctx.Combat.bearDown(ship, wheel)
		elseif v.autopilot then
			local center = World.sectorCenter(v.sectorId)
			if v.beaconOpen and v.beaconPos then
				ship.input = Ctx.ShipMotion.autopilot(
					ship.state,
					v.beaconPos.X,
					v.beaconPos.Z,
					Ctx.Config.Voyage.BeaconRadius * 0.5,
					Ctx.Config.Voyage.CruiseFrac
				)
			elseif v.wreckPos and not v.wreckTaken then
				ship.input =
					Ctx.ShipMotion.autopilot(ship.state, v.wreckPos.X, v.wreckPos.Z, 12, Ctx.Config.Voyage.CruiseFrac)
			else
				local d = v.plan.derelicts[v.derelictIdx]
				if d then
					local tx, tz = center.X + d.x, center.Z + d.z
					local dist = math.sqrt((tx - ship.state.x) ^ 2 + (tz - ship.state.z) ^ 2)
					ship.input = Ctx.ShipMotion.autopilot(
						ship.state,
						tx,
						tz,
						Ctx.Config.Voyage.HeaveToRadius,
						Ctx.Config.Voyage.CruiseFrac
					)
					-- Advance to next derelict when all nearby crates are gone
					if dist <= Ctx.Config.Voyage.HeaveToRadius + 30 then
						local remaining = false
						for _, c in v.crates do
							if
								not c.taken
								and c.source == "crate"
								and (c.pos - Vector3.new(tx, 0, tz)).Magnitude < 55
							then
								remaining = true
								break
							end
						end
						if not remaining and v.derelictIdx < #v.plan.derelicts then
							v.derelictIdx += 1
						end
					end
				end
			end
		end

		-- Dead-stretch guard: drop flotsam right ahead if quiet too long
		if Ctx.Director.needsFlotsam(Ctx.Config, v.elapsed, v.lastBeat) then
			v.lastBeat = v.elapsed
			local ahead = Vector3.new(
				ship.state.x + math.sin(ship.state.heading) * Ctx.Config.Voyage.FlotsamAhead,
				0,
				ship.state.z + math.cos(ship.state.heading) * Ctx.Config.Voyage.FlotsamAhead
			)
			spawnCrate(v, ahead, "flotsam")
			for _, p in ship.crew do
				Ctx.toast(p, "Flotsam dead ahead!", "info")
			end
		end

		-- Scheduled raider waves (rubber-banded by Director.scaleWave)
		local nextWave = v.plan.waves[v.waveIdx]
		if nextWave and v.elapsed >= nextWave.at then
			v.waveIdx += 1
			local humans = math.max(1, #ship.crew)
			local count = if nextWave.scout
				then 1
				else Ctx.Director.scaleWave(nextWave.count, ship.hull / ship.maxHull, humans, 3)
			Voyages.spawnWaveNow(v, count, nextWave.scout)
			for _, p in ship.crew do
				Ctx.toast(
					p,
					if nextWave.scout then "Raider scout! Bring the guns round!" else "Raiders on the ridge!",
					"warn"
				)
			end
		end

		-- In-voyage mini-caravan
		if not v.caravanSpawned and v.plan.caravanAt and v.elapsed >= v.plan.caravanAt then
			v.caravanSpawned = true
			if Ctx.Combat then
				local pos = ship.deck.Position + Vector3.new(320, 0, 120)
				Ctx.Combat.spawnCaravan(v.sectorId, pos, ship, false)
				for _, p in ship.crew do
					Ctx.toast(p, "Fat caravan on the horizon! Sun cores aboard", "gold")
				end
			end
		end

		-- Signal towers: take half home now, or push on
		local towerAt = Ctx.Config.Voyage.TowerAt[v.towerIdx]
		if v.offer and v.elapsed >= v.offer.ends then
			v.offer = nil
		end
		if towerAt and v.elapsed >= towerAt then
			v.towerIdx += 1
			if not v.beaconOpen then
				openTower(v)
			end
		end

		-- Open extraction beacon on schedule
		if not v.beaconOpen and v.elapsed >= Ctx.Config.Voyage.BeaconOpenAt then
			Voyages.openBeacon(v)
		end

		-- Beacon hold countdown
		if v.beaconOpen and v.beaconPos then
			local d = (Vector3.new(ship.state.x, 0, ship.state.z) - Vector3.new(v.beaconPos.X, 0, v.beaconPos.Z)).Magnitude
			if d <= Ctx.Config.Voyage.BeaconHoldRadius then
				if not v.surgeSpawned then
					v.surgeSpawned = true
					local surge = Ctx.Config.Sectors[v.sectorId].surge or 2
					Voyages.spawnWaveNow(v, surge, false)
					for _, p in ship.crew do
						Ctx.toast(p, "They saw the smoke too! Hold them off!", "bad")
					end
				end
				v.beaconCountdown -= dt
				if v.beaconCountdown <= 0 then
					Voyages.finishVoyage(v, "extracted")
					continue
				end
			end
		end

		-- Sandstorm damage outside the beacon hold ring
		local stormOn = v.elapsed >= Ctx.Config.Voyage.StormAt
			or v.stormActive
			or (Ctx.Events and Ctx.Events.sandstormActive)
		if stormOn then
			local safe = false
			if v.beaconOpen and v.beaconPos then
				local d = (Vector3.new(ship.state.x, 0, ship.state.z) - Vector3.new(v.beaconPos.X, 0, v.beaconPos.Z)).Magnitude
				safe = d <= Ctx.Config.Voyage.BeaconHoldRadius
			end
			if not safe then
				ship.lastCause = { kind = "storm" }
				Ships.damage(ship, ship.maxHull * Ctx.Config.Voyage.StormDamageFrac * dt, nil, v.elapsed)
			end
		end

		-- Hard voyage cap: auto-extract safely if timer runs out
		if v.elapsed >= Ctx.Config.Voyage.HardEndAt then
			Voyages.finishVoyage(v, "extracted")
		end
	end
end

return Voyages
