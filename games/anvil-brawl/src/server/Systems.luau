--!strict
-- Player intents and the meta loop: forge/save/equip, temper rolls, materials and skins,
-- the overnight smelter, rotating merchant, blueprint board with royalties, hourly world
-- events, the weekly chest, purchase stubs and the per-player state snapshot.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Blueprint = require(Shared.Sim.Blueprint)
local Events = require(Shared.Sim.Events)
local Merchant = require(Shared.Sim.Merchant)
local Progression = require(Shared.Sim.Progression)
local Rng = require(Shared.Sim.Rng)
local Rolls = require(Shared.Sim.Rolls)
local Royalty = require(Shared.Sim.Royalty)
local Ctx = require(script.Parent.Ctx)

local Systems = {}

local rng = Random.new()
local forced = { fever = 0, meteor = 0 }
Systems.merchantShift = 0 -- Tester: shift merchant rotation slots

export type Entry = {
	id: string,
	author: number, -- userId, 0 for bots
	authorName: string,
	name: string,
	parts: { any },
	score: number,
	rents: number,
	minLevel: number,
}
local board: { Entry } = {}

function Systems.feverForcedUntil(): number
	return forced.fever
end

function Systems.force(kind: string, seconds: number)
	if kind == "fever" then
		forced.fever = Ctx.Store.now() + seconds
	elseif kind == "meteor" then
		forced.meteor = Ctx.Store.now() + seconds
	end
end

local function now(): number
	return Ctx.Store.now()
end

local function weekNow(): number
	return now() + (Ctx.weekShift or 0) * Config.Events.WeekSeconds
end

local function feverOn(): boolean
	local on = Events.fever(now(), Config, forced.fever)
	return on
end

local function merchantStock(player: Player): ({ any }, number)
	local slot, secs = Events.merchantSlot(now(), Config)
	return Merchant.stock(slot + Systems.merchantShift, Ctx.Store.day(player), Config, Rng.new), secs
end

local function inHub(player: Player): boolean
	return Ctx.Arenas.ctxOf(player) == "hub"
end

local function near(player: Player, pos: Vector3, what: string): boolean
	if Ctx.Net.near(player, pos, Config.StationRange) then
		return true
	end
	Ctx.Net.toast(player, "Walk to the " .. what .. " first", "info")
	return false
end

local function minLevelFor(parts: { any }): number
	local lv = 1
	for _, pl in parts do
		local def = Config.Parts[pl.p]
		if def then
			lv = math.max(lv, def.unlockLevel or 1)
		end
	end
	return lv
end

local function scoreOf(parts: { any }): number
	local st = Blueprint.stats({ parts = parts }, Config)
	return math.floor(st.damage / st.cooldown * 10) / 10
end

-- ── forge ──────────────────────────────────────────────────────────────────────

local function validateFor(player: Player, bp: Blueprint.Blueprint): Blueprint.Result
	local unlocked = Ctx.Store.unlocked(player)
	return Blueprint.validate(bp, Progression.budget(Ctx.Store.level(player), Config), Config, unlocked)
end

local function hasPart(parts: { any }, id: string): boolean
	for _, pl in parts do
		if pl.p == id then
			return true
		end
	end
	return false
end

local function forgeSave(player: Player, payload: any)
	local d = Ctx.Store.get(player)
	if not d or not inHub(player) or type(payload) ~= "table" then
		return
	end
	local bp = Blueprint.fromAny(payload)
	if not bp then
		Ctx.Net.push(player, "forged", { ok = false, errors = { "Bad blueprint" } })
		return
	end
	local r = validateFor(player, bp)
	if not r.ok then
		Ctx.Net.push(player, "forged", { ok = false, errors = r.errors })
		return
	end
	local slot = tonumber(payload.slot) or d.equipped
	slot = math.clamp(math.floor(slot), 1, math.min(d.slotCount, #d.slots + 1))
	local name = if type(payload.name) == "string" then string.sub(payload.name, 1, 24) else "Blueprint"
	name = name:gsub("[^%w%s%-']", "")
	if name == "" then
		name = "Blueprint"
	end
	local old = d.slots[slot]
	d.slots[slot] = {
		parts = Blueprint.copy(bp).parts,
		name = name,
		material = if old then old.material else "iron",
		mutation = if old then old.mutation else "none",
		skin = if old then old.skin else nil,
	}
	d.equipped = slot
	d.codex["forged"] = true
	if d.tutorial == 1 and hasPart(bp.parts, "rocket") then
		d.tutorial = 2
		Ctx.Net.push(
			player,
			"win",
			{ text = "ROCKET HAMMER FORGED!", sub = "Press BOOST to rocket-dash. Now hit FIGHT!" }
		)
	end
	local stats = Ctx.Weapons.equipPlayer(player)
	Ctx.Net.push(player, "forged", { ok = true, slot = slot, stats = stats })
	Ctx.Store.markDirty(player)
end

local function equip(player: Player, payload: any)
	local d = Ctx.Store.get(player)
	local slot = type(payload) == "table" and tonumber(payload.slot)
	if not d or not slot or not d.slots[slot] then
		return
	end
	d.equipped = slot
	Ctx.Weapons.equipPlayer(player)
end

local function temper(player: Player, payload: any)
	local d = Ctx.Store.get(player)
	if not d or not inHub(player) then
		return
	end
	local slotIx = type(payload) == "table" and tonumber(payload.slot) or d.equipped
	local slot = d.slots[slotIx]
	if not slot then
		return
	end
	local useCat = type(payload) == "table" and payload.catalyst == true and d.catalysts > 0
	local cost = Rolls.temperCost(Ctx.Store.level(player), Config)
	if not Ctx.Store.spend(player, cost) then
		Ctx.Net.toast(player, string.format("Tempering costs %d scrap", cost), "bad")
		return
	end
	if useCat then
		d.catalysts -= 1
	end
	local m, pity = Rolls.mutation(rng:NextNumber(), d.pity, Config, feverOn(), useCat)
	d.pity = pity
	slot.mutation = m.id
	d.codex["mut_" .. m.id] = true
	Ctx.Net.push(player, "tempered", { slot = slotIx, id = m.id, name = m.name, rare = m.rare })
	if m.rare then
		Ctx.Net.announce(
			string.format("%s forged a %s %s!", player.DisplayName, string.upper(m.name), slot.name),
			"rare"
		)
	end
	if slotIx == d.equipped then
		Ctx.Weapons.equipPlayer(player)
	end
	Ctx.Store.markDirty(player)
end

local function setMaterial(player: Player, payload: any)
	local d = Ctx.Store.get(player)
	if not d or type(payload) ~= "table" then
		return
	end
	local slot = d.slots[tonumber(payload.slot) or 0]
	local mat = payload.material
	if slot and type(mat) == "string" and d.materials[mat] and Config.Materials[mat] then
		slot.material = mat
		if d.slots[d.equipped] == slot then
			Ctx.Weapons.equipPlayer(player)
		end
		Ctx.Store.markDirty(player)
	end
end

local function setSkin(player: Player, payload: any)
	local d = Ctx.Store.get(player)
	if not d or type(payload) ~= "table" then
		return
	end
	local slot = d.slots[tonumber(payload.slot) or 0]
	local skin = payload.skin
	if not slot then
		return
	end
	if skin == "none" then
		slot.skin = nil
	elseif type(skin) == "string" and d.skins[skin] and Config.Skins[skin] then
		slot.skin = skin
	else
		return
	end
	if d.slots[d.equipped] == slot then
		Ctx.Weapons.equipPlayer(player)
	end
	Ctx.Store.markDirty(player)
end

-- ── smelter (overnight timer) ─────────────────────────────────────────────────

local function smelt(player: Player, payload: any)
	local d = Ctx.Store.get(player)
	local ore = type(payload) == "table" and payload.ore
	if not d or type(ore) ~= "string" or not Config.Ores[ore] then
		return
	end
	if not near(player, Ctx.World.Smelter, "Smelter") then
		return
	end
	if d.smelt then
		Ctx.Net.toast(player, "The smelter is already busy", "info")
		return
	end
	if (d.ores[ore] or 0) < 1 then
		Ctx.Net.toast(player, "You need " .. Config.Ores[ore].name .. " (bosses & meteors drop it)", "bad")
		return
	end
	d.ores[ore] -= 1
	d.smelt = { ore = ore, doneAt = now() + Config.Ores[ore].smeltHours * 3600 }
	Ctx.Net.toast(
		player,
		string.format("Smelting %s: ready in %dh. Come back later!", Config.Ores[ore].name, Config.Ores[ore].smeltHours),
		"good"
	)
	Ctx.Store.markDirty(player)
end

-- ── merchant (rotates every 2 h) ──────────────────────────────────────────────

local function buy(player: Player, payload: any)
	local d = Ctx.Store.get(player)
	local id = type(payload) == "table" and payload.id
	if not d or type(id) ~= "string" then
		return
	end
	if not near(player, Ctx.World.Merchant, "Merchant") then
		return
	end
	local stock = merchantStock(player)
	local item: any
	for _, it in stock do
		if it.id == id then
			item = it
		end
	end
	if not item then
		Ctx.Net.toast(player, "That item rotated out", "info")
		return
	end
	if (item.kind == "material" and d.materials[item.item]) or (item.kind == "skin" and d.skins[item.item]) then
		Ctx.Net.toast(player, "You already own that", "info")
		return
	end
	if not Ctx.Store.spend(player, item.price) then
		Ctx.Net.toast(player, string.format("Need %d scrap", item.price), "bad")
		return
	end
	if item.kind == "material" then
		d.materials[item.item] = true
	elseif item.kind == "ore" then
		d.ores[item.item] = (d.ores[item.item] or 0) + 1
	elseif item.kind == "catalyst" then
		d.catalysts += 1
	elseif item.kind == "skin" then
		d.skins[item.item] = true
	end
	Ctx.Net.toast(player, "Bought " .. item.name, "good")
	Ctx.Store.markDirty(player)
end

-- ── blueprint board + royalties ───────────────────────────────────────────────

local function markAll()
	for _, p in Players:GetPlayers() do
		Ctx.Store.markDirty(p)
	end
end

local function payAuthor(author: Player, renterName: string, entry: Entry)
	local d = Ctx.Store.get(author)
	if not d then
		return
	end
	local today = Progression.accountDay(d.firstJoin, now())
	if d.royaltyDay ~= today then
		d.royaltyDay = today
		d.royaltyPaid = 0
	end
	local amount, paid = Royalty.pay(1, d.royaltyPaid, Config)
	d.royaltyPaid = paid
	if amount > 0 then
		Ctx.Store.addScrap(author, amount)
		Ctx.Net.push(author, "royalty", {
			text = string.format("%s rented your %s  +%d scrap", renterName, entry.name, amount),
		})
	end
	Ctx.Store.markDirty(author)
end

function Systems.publishFor(player: Player, slotIx: number)
	local d = Ctx.Store.get(player)
	local slot = d and d.slots[slotIx]
	if not d or not slot then
		return
	end
	for _, e in board do
		if e.author == player.UserId and e.name == slot.name then
			Ctx.Net.toast(player, "Already on the board", "info")
			return
		end
	end
	if not Ctx.Store.spend(player, Config.Royalty.PublishCost) then
		Ctx.Net.toast(player, string.format("Publishing costs %d scrap", Config.Royalty.PublishCost), "bad")
		return
	end
	local entry: Entry = {
		id = HttpService:GenerateGUID(false),
		author = player.UserId,
		authorName = player.DisplayName,
		name = slot.name,
		parts = Blueprint.copy({ parts = slot.parts }).parts,
		score = scoreOf(slot.parts),
		rents = 0,
		minLevel = minLevelFor(slot.parts),
	}
	table.insert(board, 1, entry)
	while #board > 24 do
		table.remove(board)
	end
	table.insert(d.published, entry.id)
	d.codex["published"] = true
	Ctx.Net.announce(player.DisplayName .. " published " .. slot.name .. " to the Blueprint Board", "info")
	markAll()
end

local function publish(player: Player, payload: any)
	if type(payload) ~= "table" or not near(player, Ctx.World.Board, "Blueprint Board") then
		return
	end
	Systems.publishFor(player, tonumber(payload.slot) or 0)
end

local function rent(player: Player, payload: any)
	local d = Ctx.Store.get(player)
	local id = type(payload) == "table" and payload.id
	if not d or type(id) ~= "string" then
		return
	end
	if not near(player, Ctx.World.Board, "Blueprint Board") then
		return
	end
	local entry
	for _, e in board do
		if e.id == id then
			entry = e
		end
	end
	if not entry or entry.author == player.UserId then
		return
	end
	local r = validateFor(player, { parts = entry.parts })
	if not r.ok then
		Ctx.Net.toast(player, string.format("Needs Lv %d or more budget", entry.minLevel), "bad")
		return
	end
	if not Ctx.Store.spend(player, Config.Royalty.RentCost) then
		Ctx.Net.toast(player, string.format("Renting costs %d scrap", Config.Royalty.RentCost), "bad")
		return
	end
	local slotIx = math.min(#d.slots + 1, d.slotCount)
	if slotIx == #d.slots and #d.slots >= d.slotCount then
		slotIx = d.equipped
	end
	d.slots[slotIx] = {
		parts = Blueprint.copy({ parts = entry.parts }).parts,
		name = entry.name,
		material = "iron",
		mutation = "none",
	}
	d.equipped = slotIx
	entry.rents += 1
	Ctx.Weapons.equipPlayer(player)
	Ctx.Net.toast(player, string.format("Rented %s by %s into slot %d", entry.name, entry.authorName, slotIx), "good")
	local author = Players:GetPlayerByUserId(entry.author)
	if author then
		payAuthor(author, player.DisplayName, entry)
	end
	markAll()
end

-- Bots browse the board too, so publishing pays even on an empty server.
function Systems.botRentTick()
	local mine: { Entry } = {}
	for _, e in board do
		if e.author ~= 0 and Players:GetPlayerByUserId(e.author) then
			table.insert(mine, e)
		end
	end
	local ix = Royalty.botPick(mine, rng:NextNumber())
	if ix then
		local e = mine[ix]
		e.rents += 1
		local author = Players:GetPlayerByUserId(e.author)
		if author then
			local names = Config.Bots.Names
			payAuthor(author, "[BOT] " .. names[rng:NextInteger(1, #names)], e)
		end
		markAll()
	end
end

local function seedBoard()
	local seedRng = Rng.new(4242)
	local names = { "Sky Splitter", "Old Faithful", "Pogo Maul", "Thunder Fork" }
	for i, lv in { 3, 5, 8, 12 } do
		local _, allowed = Progression.unlocked(lv, 7, Config)
		local bp = Blueprint.botBuild(seedRng, Config, Progression.budget(lv, Config), allowed)
		table.insert(board, {
			id = "seed" .. i,
			author = 0,
			authorName = "[BOT] " .. Config.Bots.Names[i],
			name = names[i],
			parts = bp.parts,
			score = scoreOf(bp.parts),
			rents = 10 + i * 7,
			minLevel = minLevelFor(bp.parts),
		})
	end
end

-- ── weekly chest + purchase stubs ─────────────────────────────────────────────

local function claimChest(player: Player)
	local d = Ctx.Store.get(player)
	if not d or not near(player, Ctx.World.Chest, "Weekly Chest") then
		return
	end
	local wk = Events.weekIndex(weekNow(), Config)
	if d.weeklyClaimed == wk then
		Ctx.Net.toast(player, "Weekly chest already claimed. New one every Monday!", "info")
		return
	end
	d.weeklyClaimed = wk
	Ctx.Store.addScrap(player, Config.Events.WeeklyChestScrap)
	d.catalysts += 1
	Ctx.Net.push(player, "win", {
		text = "WEEKLY CHEST!",
		sub = string.format("+%d scrap  +1 Temper Catalyst", Config.Events.WeeklyChestScrap),
	})
	Ctx.Store.markDirty(player)
end

local function storeBuy(player: Player, payload: any)
	local d = Ctx.Store.get(player)
	local what = type(payload) == "table" and payload.product
	if not d or type(what) ~= "string" then
		return
	end
	if not RunService:IsStudio() then
		Ctx.Net.toast(player, "Purchases are disabled in this prototype", "info")
		return
	end
	if what == "slot" then
		if d.slotCount >= Config.Slots.Max then
			Ctx.Net.toast(player, "All blueprint slots unlocked", "info")
			return
		end
		d.slotCount += 1
		Ctx.Net.toast(player, "[Studio stub] +1 Blueprint Slot granted", "good")
	elseif Config.Skins[what] then
		d.skins[what] = true
		Ctx.Net.toast(player, "[Studio stub] " .. Config.Skins[what].name .. " skin granted", "good")
	end
	Ctx.Store.markDirty(player)
end

-- ── meteor shower pickups ─────────────────────────────────────────────────────

local shards: { BasePart } = {}

local function collectShard(player: Player, shard: BasePart)
	local idx = table.find(shards, shard)
	if not idx then
		return
	end
	table.remove(shards, idx)
	shard:Destroy()
	local d = Ctx.Store.get(player)
	if not d then
		return
	end
	Ctx.Store.addScrap(player, 8)
	local msg = "+8 scrap"
	if rng:NextNumber() < 0.3 then
		local ore = if Ctx.Store.day(player) >= 4 and rng:NextNumber() < 0.4 then "void" else "ember"
		d.ores[ore] = (d.ores[ore] or 0) + 1
		msg ..= "  +1 " .. Config.Ores[ore].name
	end
	Ctx.Net.push(player, "loot", { p = shard.Position + Vector3.new(0, 2, 0), text = msg })
	Ctx.Store.markDirty(player)
end

function Systems.magnetLoot(player: Player, radius: number)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end
	for i = #shards, 1, -1 do
		local s = shards[i]
		if (s.Position - root.Position).Magnitude < radius * 1.5 then
			collectShard(player, s)
		end
	end
end

local function dropMeteor()
	local fx = Ctx.World.fx
	local target = Vector3.new(rng:NextNumber(-40, 40), 0, rng:NextNumber(-30, 40))
	local rock = Instance.new("Part")
	rock.Name = "Meteor"
	rock.Shape = Enum.PartType.Ball
	rock.Size = Vector3.new(3, 3, 3)
	rock.Material = Enum.Material.Neon
	rock.Color = Color3.fromRGB(255, 150, 60)
	rock.Anchored = true
	rock.CanCollide = false
	rock.CanQuery = false
	rock.CanTouch = false
	rock.Position = target + Vector3.new(-40, 160, 20)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1.2, 0)
	a0.Parent = rock
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -1.2, 0)
	a1.Parent = rock
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.6
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 220, 120), Color3.fromRGB(255, 60, 20))
	trail.LightEmission = 1
	trail.Parent = rock
	rock.Parent = fx
	Ctx.Net.pushAll("meteor", { from = rock.Position, to = target, t = 1.4 })
	local steps = 14
	task.spawn(function()
		local from = rock.Position
		for i = 1, steps do
			task.wait(0.1)
			rock.Position = from:Lerp(target + Vector3.new(0, 1.5, 0), i / steps)
		end
		rock:Destroy()
		Ctx.Net.pushAll("shock", { p = target, r = 6 })
		local shard = Instance.new("Part")
		shard.Name = "OreShard"
		shard.Size = Vector3.new(1.6, 2.4, 1.6)
		shard.Material = Enum.Material.Neon
		shard.Color = Color3.fromRGB(255, 120, 60)
		shard.Anchored = true
		shard.CanCollide = false
		shard.CFrame = CFrame.new(target + Vector3.new(0, 1.4, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0.4)
		local light = Instance.new("PointLight")
		light.Color = shard.Color
		light.Range = 10
		light.Brightness = 2
		light.Parent = shard
		shard.Parent = fx
		table.insert(shards, shard)
		shard.Touched:Connect(function(hit)
			local m = hit:FindFirstAncestorOfClass("Model")
			local p = m and Players:GetPlayerFromCharacter(m)
			if p then
				collectShard(p, shard)
			end
		end)
		task.delay(40, function()
			local i = table.find(shards, shard)
			if i then
				table.remove(shards, i)
				shard:Destroy()
			end
		end)
	end)
end

-- ── snapshot ──────────────────────────────────────────────────────────────────

local function slotView(d: any, i: number, slot: any): { [string]: any }
	local st = Blueprint.stats({ parts = slot.parts }, Config, Ctx.Weapons.mods(slot.material, slot.mutation))
	local mut = Rolls.byId(slot.mutation, Config)
	return {
		i = i,
		name = slot.name,
		parts = slot.parts,
		material = slot.material,
		mutation = slot.mutation,
		mutationName = mut and mut.name or "Plain",
		rare = mut and mut.rare or false,
		skin = slot.skin or "none",
		equipped = i == d.equipped,
		damage = math.floor(st.damage * 10) / 10,
		cooldown = math.floor(st.cooldown * 100) / 100,
		reach = math.floor(st.reach * 10) / 10,
		tags = st.tags,
		thrust = st.thrust,
		whirl = st.whirl,
		magnet = st.magnet,
		knock = math.floor(st.knock),
	}
end

function Systems.snapshot(player: Player): { [string]: any }?
	local d = Ctx.Store.get(player)
	if not d then
		return nil
	end
	local t = now()
	local info = Progression.info(d.xp, Config)
	local day = Ctx.Store.day(player)
	local _, unlockedList = Ctx.Store.unlocked(player)
	local slots = {}
	for i, s in d.slots do
		table.insert(slots, slotView(d, i, s))
	end
	local stock, mSecs = merchantStock(player)
	local stockView = {}
	for _, it in stock do
		local owned = (it.kind == "material" and d.materials[it.item]) or (it.kind == "skin" and d.skins[it.item])
		table.insert(stockView, { id = it.id, name = it.name, price = it.price, kind = it.kind, owned = owned == true })
	end
	local boardView = {}
	for i, e in board do
		if i > 12 then
			break
		end
		table.insert(boardView, {
			id = e.id,
			name = e.name,
			author = e.authorName,
			mine = e.author == player.UserId,
			score = e.score,
			rents = e.rents,
			minLevel = e.minLevel,
			parts = e.parts,
		})
	end
	local wk = Events.weekIndex(weekNow(), Config)
	local weekly = Events.weekly(weekNow(), Config)
	local mats = {}
	for _, id in Config.MaterialOrder do
		if d.materials[id] then
			table.insert(mats, id)
		end
	end
	local skins = {}
	for id in d.skins do
		table.insert(skins, id)
	end
	local bossTiers = {}
	for i, b in Config.Bosses do
		table.insert(bossTiers, {
			tier = i,
			name = b.name,
			open = Progression.bossOpen(i, info.level, day, Config),
			level = b.level,
			day = b.day,
			kills = d.bossKills[b.id] or 0,
		})
	end
	local budget = Progression.budget(info.level, Config)
	return {
		scrap = d.scrap,
		xp = d.xp,
		level = info.level,
		into = info.into,
		need = info.need,
		progress = info.progress,
		day = day,
		goal = Progression.nextGoal(info.level, day, Config),
		budget = budget,
		unlocked = unlockedList,
		slots = slots,
		slotCount = d.slotCount,
		equipped = d.equipped,
		materials = mats,
		ores = d.ores,
		skins = skins,
		catalysts = d.catalysts,
		pity = d.pity,
		pityMax = Config.Temper.PityRolls,
		temperCost = Rolls.temperCost(info.level, Config),
		smelt = if d.smelt then { ore = d.smelt.ore, left = math.max(0, d.smelt.doneAt - t) } else nil,
		duels = d.duels,
		duelWins = d.duelWins,
		bestWave = d.bestWave,
		bossTiers = bossTiers,
		tutorial = d.tutorial,
		weekly = { name = weekly.name, text = weekly.text, chestReady = d.weeklyClaimed ~= wk },
		merchant = { stock = stockView, secs = mSecs },
		board = boardView,
		royaltyPaid = d.royaltyPaid,
		royaltyCap = Config.Royalty.DailyCap,
		arena = Ctx.Arenas.state(player),
		studio = RunService:IsStudio(),
	}
end

local function clock(): { [string]: any }
	local t = now()
	local fOn, fSecs = Events.fever(t, Config, forced.fever)
	local mOn, mSecs = Events.meteor(t, Config, forced.meteor)
	return { fever = fOn, feverSecs = fSecs, meteor = mOn, meteorSecs = mSecs }
end

-- ── lifecycle ─────────────────────────────────────────────────────────────────

local function onJoin(player: Player)
	Ctx.Store.load(player)
	if player.Character then
		Ctx.Weapons.equipPlayer(player)
	end
	Ctx.Store.markDirty(player)
end

function Systems.start()
	seedBoard()
	local Net = Ctx.Net
	local F = Ctx.Fighters
	local function withFighter(fn: (any) -> ())
		return function(player: Player)
			local f = F.playerFighter(player)
			if f and not f.dead then
				fn(f)
			end
		end
	end
	Net.on("swing", withFighter(F.swing))
	Net.on("boost", withFighter(F.boost))
	Net.on("special", withFighter(F.special))
	Net.on("enter", function(player, payload)
		if type(payload) == "table" and type(payload.mode) == "string" then
			Ctx.Arenas.enter(player, payload.mode, tonumber(payload.tier))
		end
	end)
	Net.on("leave", function(player)
		Ctx.Arenas.leave(player)
	end)
	Net.on("forge", forgeSave)
	Net.on("equip", equip)
	Net.on("temper", temper)
	Net.on("material", setMaterial)
	Net.on("skin", setSkin)
	Net.on("smelt", smelt)
	Net.on("buy", buy)
	Net.on("publish", publish)
	Net.on("rent", rent)
	Net.on("chest", claimChest)
	Net.on("store", storeBuy)
	Net.on("hello", function(player)
		Ctx.Store.markDirty(player)
		Net.push(player, "clock", clock())
	end)

	-- Station prompts open the matching panel (or act directly for the chest).
	local W = Ctx.World
	-- Tag stations so clients can point waypoints at them.
	for key, part in W.Stations do
		part:SetAttribute("Station", key)
		CollectionService:AddTag(part, "AnvilStation")
	end
	local prompts = {
		{ W.Stations.forge, "Forge", "Anvil", Enum.KeyCode.E, "forge" },
		{ W.Stations.smelter, "Smelt", "Smelter", Enum.KeyCode.E, "smelter" },
		{ W.Stations.merchant, "Trade", "Merchant", Enum.KeyCode.E, "merchant" },
		{ W.Stations.board, "Browse", "Blueprint Board", Enum.KeyCode.E, "board" },
		{ W.Stations.chest, "Open", "Weekly Chest", Enum.KeyCode.E, "chest" },
	}
	for _, pr in prompts do
		local part = pr[1]
		if part then
			local pp = W.prompt(part, pr[2], pr[3], pr[4])
			local panel = pr[5]
			pp.Triggered:Connect(function(player)
				if panel == "chest" then
					claimChest(player)
				else
					Net.push(player, "open", { panel = panel })
				end
			end)
		end
	end

	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do
		task.spawn(onJoin, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		Ctx.Store.release(p)
	end)

	-- Snapshot pump (dirty players only) + clock + events + timers.
	task.spawn(function()
		local lastSec = 0
		local lastFever, lastMeteor = false, false
		local nextMeteor = 0
		local nextBotRent = os.clock() + 60
		while true do
			task.wait(0.25)
			for _, p in Ctx.Store.takeDirty() do
				if p.Parent then
					local snap = Systems.snapshot(p)
					if snap then
						Net.push(p, "state", snap)
					end
				end
			end
			local sec = math.floor(os.clock())
			if sec ~= lastSec then
				lastSec = sec
				local c = clock()
				Net.pushAll("clock", c)
				if c.fever and not lastFever then
					Net.announce("FORGE FEVER! 2x scrap and 2x rare temper odds for a while!", "fever")
				end
				if c.meteor and not lastMeteor then
					Net.announce("METEOR SHOWER over the hub! Grab the glowing ore shards!", "meteor")
				end
				lastFever, lastMeteor = c.fever, c.meteor
				if c.meteor and os.clock() >= nextMeteor then
					nextMeteor = os.clock() + 3.5
					dropMeteor()
				end
				if os.clock() >= nextBotRent then
					nextBotRent = os.clock() + Config.Royalty.BotRentEverySeconds
					Systems.botRentTick()
				end
				-- Live smelter completion.
				for p, d in Ctx.Store.all() do
					if d.smelt and now() >= d.smelt.doneAt then
						Ctx.Store.applyOffline(p, d, false)
					end
				end
			end
		end
	end)
end

return Systems
