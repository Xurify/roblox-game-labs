--!strict
-- 8-player PvE Colossus Raids against a giant block boss that sheds entire limbs
-- when its joints are severed and telegraphs stomp, barrage and sweeping beam attacks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Defs = require(ReplicatedStorage.Shared.Defs)
local Blueprint = require(ReplicatedStorage.Shared.Sim.Blueprint)
local BotBuilds = require(ReplicatedStorage.Shared.Sim.BotBuilds)
local Colossus = require(ReplicatedStorage.Shared.Sim.Colossus)
local Matchmaking = require(ReplicatedStorage.Shared.Sim.Matchmaking)

local Bots = require(script.Parent.Bots)
local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local FxBus = require(script.Parent.FxBus)
local Mechs = require(script.Parent.Mechs)
local Net = require(script.Parent.Net)
local Progression = require(script.Parent.Progression)
local Session = require(script.Parent.Session)
local Story = require(script.Parent.Story)
local World = require(script.Parent.World)

type BotAlly = {
	pilot: string,
	bp: BotBuilds.Blueprint,
	mech: Mechs.Mech?,
	respawnAt: number,
}

type HumanRaider = {
	player: Player,
	damage: number,
	respawnAt: number,
	book: Story.Book,
}

export type Raid = {
	id: number,
	zone: string,
	boss: Mechs.Mech,
	startedAt: number,
	endsAt: number,
	nextAttackAt: number,
	phase: number,
	humans: { [Player]: HumanRaider },
	allies: { BotAlly },
	totalDamage: number,
	nextHud: number,
	finished: boolean,
}

local Raids = {}

local currentRaid: Raid? = nil
local nextRaidId = 1

local rngObj = Random.new()
local function rng(): number
	return rngObj:NextNumber()
end

local function raidSpawnCf(index: number): CFrame
	local angle = ((index - 1) / Config.Raid.Size) * math.pi * 2 + math.pi / 2
	local rad = 118
	local pos = World.RaidCenter + Vector3.new(math.cos(angle) * rad, 0, math.sin(angle) * rad)
	return CFrame.lookAt(pos, World.RaidCenter + Vector3.new(0, 12, 0))
end

local function countHumans(raid: Raid): number
	local n = 0
	for p in raid.humans do
		if p.Parent == Players then
			n += 1
		end
	end
	return n
end

local function spawnAlly(raid: Raid, ally: BotAlly, slotIndex: number, now: number)
	local m = Mechs.spawn({
		blocks = ally.bp.blocks,
		name = ally.bp.name,
		pilot = ally.pilot,
		team = 1,
		zone = raid.zone,
		owner = nil,
		isBot = true,
		cf = raidSpawnCf(slotIndex),
		damageMult = 0.3,
		now = now,
	})
	ally.mech = m
	ally.respawnAt = 0
	if m then
		m.tag = { kind = "raid", raidId = raid.id, ally = ally, slot = slotIndex }
		local diff = Matchmaking.difficulty(3, false, false, true)
		diff.preferRange = 95
		Bots.attach(m, "raid", diff, World.RaidCenter, World.RaidRadius - 14, now)
	end
end

function Raids.join(player: Player, now: number?): boolean
	local t = now or Clock.now()
	local st = Session.get(player)
	local prof = Data.get(player)
	if st == nil or prof == nil then
		return false
	end
	local rank = Progression.rank(prof)
	if rank < Config.Raid.UnlockRank then
		Net.notify(player, "warn", `Colossus Raids unlock at Rank {Config.Raid.UnlockRank} (you are Rank {rank})`)
		return false
	end
	local bp, usedRental = Session.deployBlueprint(st)
	local ctx = Progression.blueprintCtx(prof, t, bp)
	local report = Blueprint.validate(bp, ctx)
	if not usedRental and not report.ok then
		Net.notify(player, "warn", `Fix your mech in BUILD first: {report.reason}`)
		return false
	end

	local raid = currentRaid
	if raid and not raid.finished and countHumans(raid) < Config.Raid.Size then
		if raid.humans[player] then
			return true
		end
		-- Swap out one bot ally to keep squad size at 8.
		local popped = table.remove(raid.allies)
		if popped and popped.mech and popped.mech.alive then
			Mechs.remove(popped.mech)
		end
		raid.humans[player] = { player = player, damage = 0, respawnAt = 0, book = Story.new() }
		st.raidId = raid.id
		st.matchId = nil
		st.mode = "raid"
		local mech = Session.spawnFor(st, raid.zone, 1, raidSpawnCf(countHumans(raid)))
		if mech then
			mech.tag = { kind = "raid", raidId = raid.id }
		end
		Session.sendMode(st, { raid = true })
		Net.notify(player, "big", "Joined the 8-Mech Colossus Raid! Shoot glowing orange joints to shear its limbs!")
		return true
	end

	-- Start a fresh raid.
	local id = nextRaidId
	nextRaidId += 1
	local zone = "raid_" .. tostring(id)
	local bossBlocks = Colossus.blueprint()
	local boss = Mechs.spawn({
		blocks = bossBlocks,
		name = "IRON COLOSSUS",
		pilot = "IRON COLOSSUS",
		team = 2,
		zone = zone,
		owner = nil,
		isBot = true,
		isBoss = true,
		cf = CFrame.new(World.RaidCenter) * CFrame.Angles(0, math.pi, 0), -- the host drops in on the +Z side, so show the face
		now = t,
	})
	if boss == nil then
		Net.notify(player, "warn", "Could not spawn Colossus")
		return false
	end
	boss.tag = { kind = "raid_boss", raidId = id }

	local newRaid: Raid = {
		id = id,
		zone = zone,
		boss = boss,
		startedAt = t,
		endsAt = t + Config.Raid.Seconds,
		nextAttackAt = t + 4,
		phase = 1,
		humans = {},
		allies = {},
		totalDamage = 0,
		nextHud = 0,
		finished = false,
	}
	newRaid.humans[player] = { player = player, damage = 0, respawnAt = 0, book = Story.new() }

	local budget = math.clamp(Progression.cpuCap(prof), 130, 260)
	for i = 2, Config.Raid.Size do
		local ally: BotAlly = {
			pilot = BotBuilds.pilotName(rng),
			bp = BotBuilds.forTier(budget, math.max(4, rank), rng, Defs.cpuOf),
			mech = nil,
			respawnAt = 0,
		}
		table.insert(newRaid.allies, ally)
		spawnAlly(newRaid, ally, i, t)
	end

	currentRaid = newRaid
	st.raidId = id
	st.matchId = nil
	st.mode = "raid"
	local mech = Session.spawnFor(st, zone, 1, raidSpawnCf(1))
	if mech then
		mech.tag = { kind = "raid", raidId = id }
	end
	Session.sendMode(st, { raid = true })
	Net.notify(player, "big", "8-MECH COLOSSUS RAID! Sever the orange joints to tear off its arms & legs!")
	return true
end

function Raids.leave(player: Player)
	local st = Session.get(player)
	if st == nil or st.raidId == nil then
		return
	end
	local raid = currentRaid
	st.raidId = nil
	if raid and raid.humans[player] then
		raid.humans[player] = nil
	end
	if raid and countHumans(raid) == 0 then
		raid.finished = true
		Bots.removeInZone(raid.zone)
		if raid.boss.alive then
			Mechs.remove(raid.boss)
		end
		currentRaid = nil
	end
end

function Raids.onHit(attacker: Mechs.Mech?, victim: Mechs.Mech, amount: number)
	local raid = currentRaid
	if raid == nil or raid.finished or victim ~= raid.boss then
		return
	end
	raid.totalDamage += amount
	if attacker and attacker.owner then
		local h = raid.humans[attacker.owner]
		if h then
			h.damage += amount
		end
	end
end

function Raids.onDeath(victim: Mechs.Mech, now: number)
	local raid = currentRaid
	if raid == nil or raid.finished then
		return
	end
	local tag = victim.tag
	if type(tag) ~= "table" then
		return
	end
	if tag.kind == "raid_boss" and tag.raidId == raid.id then
		-- Boss defeated!
		Raids.finish(raid, true, now)
		return
	end
	if tag.kind == "raid" and tag.raidId == raid.id then
		if victim.owner then
			local h = raid.humans[victim.owner]
			if h then
				h.respawnAt = now + 4
				Story.life(h.book, victim)
				Net.notify(victim.owner, "warn", "Knocked out by Colossus! Redeploying in 4s...")
			end
		elseif tag.ally then
			local ally = tag.ally :: BotAlly
			ally.mech = nil
			ally.respawnAt = now + 5
		end
	end
end

function Raids.finish(raid: Raid, won: boolean, now: number)
	if raid.finished then
		return
	end
	raid.finished = true
	local humansCount = countHumans(raid)
	local coopHumans = math.max(0, humansCount - 1)
	local denom = math.max(1, raid.totalDamage)

	for player, h in raid.humans do
		if player.Parent == Players then
			local st = Session.get(player)
			if st then
				Story.life(h.book, st.mech)
				Session.despawn(st)
				st.raidId = nil
				st.mode = "results"
				local share = math.clamp(h.damage / denom, 0.1, 1)
				local res = Progression.awardRaid(player, won, share, coopHumans, now)
				Session.sendMode(st)
				if res then
					Story.finish(player, h.book, res, st.useRental, 1, now)
					Net.sync(player, "results", res)
				end
			end
		end
	end

	Bots.removeInZone(raid.zone)
	if raid.boss.alive then
		Mechs.remove(raid.boss)
	end
	if currentRaid == raid then
		currentRaid = nil
	end
end

local function countCannons(boss: Mechs.Mech): number
	local n = 0
	for _, node in boss.graph.nodes do
		if node.kind == "cannon" then
			n += 1
		end
	end
	return n
end

local function executeBossAttack(raid: Raid)
	local boss = raid.boss
	local cannons = countCannons(boss)
	local atk = Colossus.nextAttack(raid.phase, cannons, rng)
	local targets: { Mechs.Mech } = {}
	for _, m in Mechs.inZone(raid.zone) do
		if m ~= boss and m.team == 1 then
			table.insert(targets, m)
		end
	end
	if #targets == 0 then
		return
	end

	if atk.kind == "stomp" then
		local center = Vector3.new(boss.root.Position.X, 0.5, boss.root.Position.Z)
		local r = 72
		FxBus.emit({ "telegraph", "ring", center, r, atk.windup })
		task.delay(atk.windup, function()
			if raid.finished or not boss.alive then
				return
			end
			FxBus.emit({ "boom", center, r * 0.8 })
			for _, m in Mechs.inZone(raid.zone) do
				if m ~= boss and m.team == 1 and (m.root.Position - center).Magnitude <= r then
					Mechs.splash(m, m.root.Position, 2, atk.damage, boss)
				end
			end
		end)
	elseif atk.kind == "barrage" then
		local spots: { Vector3 } = {}
		for _ = 1, atk.count do
			local t = targets[math.clamp(math.floor(rng() * #targets) + 1, 1, #targets)]
			local p = t.root.Position + Vector3.new((rng() * 2 - 1) * 18, 0, (rng() * 2 - 1) * 18)
			p = Vector3.new(p.X, 0.5, p.Z)
			table.insert(spots, p)
			FxBus.emit({ "telegraph", "ring", p, atk.radius * 1.4, atk.windup })
		end
		task.delay(atk.windup, function()
			if raid.finished or not boss.alive then
				return
			end
			for _, p in spots do
				FxBus.emit({ "boom", p, atk.radius * 1.3 })
				for _, m in Mechs.inZone(raid.zone) do
					if m ~= boss and m.team == 1 and (m.root.Position - p).Magnitude <= atk.radius * 1.5 then
						Mechs.splash(m, p, 2, atk.damage, boss)
					end
				end
			end
		end)
	else
		-- Sweeping beam toward a target.
		local t = targets[math.clamp(math.floor(rng() * #targets) + 1, 1, #targets)]
		local from = boss.root.Position + Vector3.new(0, 14, 0)
		local to = t.root.Position
		FxBus.emit({ "telegraph", "beam", from, to, atk.windup })
		task.delay(atk.windup, function()
			if raid.finished or not boss.alive then
				return
			end
			FxBus.emit({ "tr", from, to, Color3.fromRGB(255, 60, 40), 2.4 })
			FxBus.emit({ "boom", to, 18 })
			for _, m in Mechs.inZone(raid.zone) do
				if m ~= boss and m.team == 1 and (m.root.Position - to).Magnitude <= 22 then
					Mechs.splash(m, to, 2, atk.damage, boss)
				end
			end
		end)
	end
end

function Raids.step(now: number)
	local raid = currentRaid
	if raid == nil or raid.finished then
		return
	end
	if countHumans(raid) == 0 then
		raid.finished = true
		Bots.removeInZone(raid.zone)
		if raid.boss.alive then
			Mechs.remove(raid.boss)
		end
		currentRaid = nil
		return
	end
	if not raid.boss.alive then
		Raids.finish(raid, true, now)
		return
	end
	if now >= raid.endsAt then
		Raids.finish(raid, false, now)
		return
	end

	-- Phase transition check.
	local boss = raid.boss
	local newPhase = Colossus.phase(boss.graph.stats.count, boss.graph.initialCount, Config.Raid.CoreExposedFraction)
	if newPhase > raid.phase then
		raid.phase = newPhase
		for p in raid.humans do
			if p.Parent == Players then
				Net.notify(p, "big", "COLOSSUS CORE EXPOSED! Phase 2 — Dodge the Sweeping Beam!")
			end
		end
	end

	if now >= raid.nextAttackAt then
		executeBossAttack(raid)
		raid.nextAttackAt = now + Colossus.cadence(boss.graph.stats.count, boss.graph.initialCount)
	end

	-- Respawn knocked-out humans & allies.
	local idx = 1
	for player, h in raid.humans do
		if player.Parent == Players and h.respawnAt > 0 and now >= h.respawnAt then
			h.respawnAt = 0
			local st = Session.get(player)
			if st and st.mode == "raid" and st.raidId == raid.id then
				local mech = Session.spawnFor(st, raid.zone, 1, raidSpawnCf(idx))
				if mech then
					mech.tag = { kind = "raid", raidId = raid.id }
				end
				Session.sendMode(st, { raid = true })
			end
		end
		idx += 1
	end
	for i, ally in raid.allies do
		if ally.respawnAt > 0 and now >= ally.respawnAt then
			spawnAlly(raid, ally, math.min(Config.Raid.Size, i + 1), now)
		end
	end

	-- Sync raid HUD.
	if now >= raid.nextHud then
		raid.nextHud = now + 0.25
		local left = math.max(0, math.ceil(raid.endsAt - now))
		local bossHp = math.floor(Mechs.health(boss) * 100 + 0.5)
		local bossBlocks = boss.graph.stats.count
		local bossMax = boss.graph.initialCount
		local denom = math.max(1, raid.totalDamage)
		for player, h in raid.humans do
			if player.Parent == Players then
				local st = Session.get(player)
				local m = if st then st.mech else nil
				Net.sync(player, "raid", {
					bossHp = bossHp,
					bossBlocks = bossBlocks,
					bossMax = bossMax,
					phase = raid.phase,
					left = left,
					damagePct = math.floor((h.damage / denom) * 100 + 0.5),
					respawn = if h.respawnAt > now then math.ceil(h.respawnAt - now) else 0,
					hp = if m and m.alive then math.floor(Mechs.health(m) * 100 + 0.5) else 0,
					blocks = if m and m.alive then m.graph.stats.count else 0,
					weapons = if m and m.alive then #m.graph.stats.weapons else 0,
					drive = if m and m.alive then m.graph.stats.driveKind else "none",
					boosts = if m and m.alive then m.boostCharges else 0,
				})
			end
		end
	end
end

return Raids
