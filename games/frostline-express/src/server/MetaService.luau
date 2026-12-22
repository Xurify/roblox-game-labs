--!strict
-- MetaService: everything between voyages. Ranks and unlocks, Embers, the overnight Coat Loom,
-- the 2-hour merchant, mutations (announced server-wide), trading + Swap Post, weekly bulletin,
-- season pass and Studio-stubbed purchases. All validation happens here, on the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local _shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local Config = require(ReplicatedStorage.Shared.Config)
local Meta = require(ReplicatedStorage.Shared.Sim.Meta)
local CaseFile = require(ReplicatedStorage.Shared.Sim.CaseFile)
local RngMod = require(ReplicatedStorage.Shared.Sim.Rng)

local Profiles = require(script.Parent.Profiles)
local Rigs = require(script.Parent.Rigs)

type Profile = Meta.Profile

local MetaService = {}
MetaService.rng = RngMod.new(math.floor(os.clock() * 1000) % 2147483647)
MetaService.forceAurora = false
-- the conductor's greeting for someone who has been away: one line, numbered so a client shows it once
MetaService.greetings = {} :: { [number]: { n: number, line: string } }
MetaService.onCosmetics = nil :: ((player: Player) -> ())?

local Notice = Remotes:WaitForChild("Notice", 10) :: RemoteEvent
local ProfileSync = Remotes:WaitForChild("ProfileSync", 10) :: RemoteEvent
local MetaAction = Remotes:WaitForChild("MetaAction", 10) :: RemoteEvent

-- ---------------------------------------------------------------- messaging

function MetaService.notify(player: Player, kind: string, text: string, data: any?)
	Notice:FireClient(player, kind, text, data)
end

function MetaService.announce(text: string, data: any?)
	Notice:FireAllClients("Announce", text, data)
end

function MetaService.aurora(): boolean
	return MetaService.forceAurora or Meta.isAurora(Config, Profiles.now())
end

local function itemView(p: Profile, it: Meta.Item): any
	local def = Meta.itemDef(Config, it.id)
	local equipped = false
	if def then
		equipped = p.equipped[def.slot] == it.uid
	end
	return {
		uid = it.uid,
		id = it.id,
		name = if def then def.name else it.id,
		slot = if def then def.slot else "?",
		rarity = if def then def.rarity else "Common",
		rgb = if def then def.rgb else { 1, 1, 1 },
		mut = it.mut,
		equipped = equipped,
	}
end

function MetaService.view(player: Player): any?
	local p = Profiles.get(player)
	if not p then
		return nil
	end
	local now = Profiles.now()
	local frac, nextU = Meta.unlockProgress(Config, p.xp)
	local items = {}
	for _, it in p.items do
		table.insert(items, itemView(p, it))
	end
	local stock = {}
	for _, id in Meta.merchantStock(Config, now) do
		local d = Meta.itemDef(Config, id)
		if d then
			table.insert(stock, {
				id = id,
				name = d.name,
				price = d.price,
				rarity = d.rarity,
				slot = d.slot,
				rgb = d.rgb,
				owned = Meta.owns(p, id),
			})
		end
	end
	local wk = Meta.weekly(Config, now)
	local weekProgress = if p.week == Meta.weekIndex(now) then (p.weekStats[wk.stat] or 0) else 0
	local wkItem = Meta.itemDef(Config, wk.item)
	local tier = Meta.passTier(Config, p)
	local period = Config.Meta.MerchantPeriod
	local roles = Meta.rolesUnlocked(Config, p.rank)
	local roleList = {}
	for _, r in Config.RoleList do
		table.insert(
			roleList,
			{ id = r, unlocked = roles[r] == true, blurb = Config.Roles[r].blurb, rank = Config.Roles[r].unlockRank }
		)
	end
	local notebook = {}
	for _, c in Config.Cast do
		local page = p.notebook[c.id]
		if page and (page.trains > 0 or page.tells > 0) then
			local known = CaseFile.known(Config, page)
			notebook[c.id] = {
				trains = page.trains,
				guilty = page.guilty,
				tells = page.tells,
				habit = if known then c.habit else nil,
			}
		end
	end
	return {
		notebook = notebook,
		nose = p.nose,
		greeting = MetaService.greetings[player.UserId],
		rank = p.rank,
		xp = p.xp,
		progress = frac,
		nextUnlock = { rank = nextU.rank, text = nextU.text },
		embers = p.embers,
		voyages = p.voyages,
		wins = p.wins,
		items = items,
		slots = p.slots,
		loomIn = if p.loomReadyAt then math.max(0, p.loomReadyAt - now) else nil,
		loomCost = Config.Meta.LoomCost,
		reforgeCost = Config.Meta.ReforgeCost,
		swapFee = Config.Meta.SwapPostFee,
		merchant = stock,
		merchantIn = period - (now % period),
		weekly = {
			text = wk.text,
			goal = wk.goal,
			progress = math.min(weekProgress, wk.goal),
			claimed = p.week == Meta.weekIndex(now) and p.weekClaimed,
			reward = `{Config.Meta.WeeklyReward} embers and the {if wkItem then wkItem.name else wk.item}`,
			endsIn = 604800 - ((now + 3 * 86400) % 604800),
			week = Meta.weekIndex(now),
		},
		pass = {
			tier = tier,
			tiers = Config.Meta.PassTiers,
			into = (p.passXp % Config.Meta.PassTierXp) / Config.Meta.PassTierXp,
			premium = p.premium,
		},
		nextGoal = Meta.nextGoal(Config, p, now),
		aurora = MetaService.aurora(),
		auroraIn = Meta.secondsToAurora(Config, now),
		day = Meta.accountDay(p, now),
		junction = Meta.junctionUnlocked(Config, p, now),
		junctionNeeds = `Junction Route, day {Config.Meta.JunctionDay} and {Config.Meta.JunctionVoyages} voyages`,
		firstShovel = p.firstShovel,
		rookie = Meta.isRookie(Config, p),
		roles = roleList,
		products = Config.Products,
		studio = RunService:IsStudio(),
		forceTraitor = p.forceTraitor == true,
		clockOffset = Profiles.offset,
		storeOk = Profiles.storeOk,
	}
end

function MetaService.sync(player: Player)
	local v = MetaService.view(player)
	if v then
		ProfileSync:FireClient(player, v)
	end
end

function MetaService.syncAll()
	for _, pl in Players:GetPlayers() do
		MetaService.sync(pl)
	end
end

local function announceItem(player: Player, it: Meta.Item?, source: string)
	if not it then
		return
	end
	local def = Meta.itemDef(Config, it.id)
	local name = if def then def.name else it.id
	if it.mut then
		MetaService.announce(
			`{player.DisplayName} pulled a {string.upper(it.mut)} {name} from {source}!`,
			{ mut = it.mut, user = player.UserId }
		)
	else
		MetaService.notify(player, "Item", `New cosmetic: {name}`, { id = it.id })
	end
end
MetaService.announceItem = announceItem

-- ---------------------------------------------------------------- rewards

function MetaService.grantXp(player: Player, xp: number, reason: string?)
	local p = Profiles.get(player)
	if not p or xp <= 0 then
		return
	end
	local before = p.rank
	local unlocks, tiers = Meta.addXp(Config, p, xp)
	if reason then
		MetaService.notify(player, "Xp", `+{xp} XP {reason}`, { xp = xp })
	end
	if p.rank > before then
		MetaService.notify(player, "RankUp", `Rank {p.rank}!`, { rank = p.rank })
	end
	for _, u in unlocks do
		MetaService.notify(player, "Unlock", `{u.text} unlocked`, { rank = u.rank, kind = u.kind, id = u.id })
		if u.kind == "Role" then
			MetaService.announce(
				`{player.DisplayName} reached rank {u.rank} and can now sign on as {(string.gsub(u.text, " role$", ""))}.`
			)
		end
	end
	if tiers > 0 then
		MetaService.notify(player, "Pass", `Season pass tier {Meta.passTier(Config, p)}`)
	end
	MetaService.sync(player)
end

function MetaService.firstShovel(player: Player)
	local p = Profiles.get(player)
	if not p or p.firstShovel then
		return
	end
	p.firstShovel = true
	p.embers += Config.Meta.FirstShovelBonus
	MetaService.notify(
		player,
		"Reward",
		`First Shovel! +{Config.Meta.FirstShovelBonus} Embers`,
		{ embers = Config.Meta.FirstShovelBonus, big = true }
	)
	MetaService.sync(player)
end

function MetaService.weekly(player: Player, stat: string, n: number)
	local p = Profiles.get(player)
	if not p or n <= 0 then
		return
	end
	if Meta.addWeekly(Config, p, Profiles.now(), stat, n) then
		MetaService.notify(player, "Reward", "Weekly bulletin complete! Reward claimed.", { big = true })
		MetaService.announce(`{player.DisplayName} completed this week's bulletin.`)
	end
end

-- End-of-voyage settlement. Returns a summary for the results screen.
function MetaService.settle(player: Player, perf: Meta.Perf, humans: number, aurora: boolean): any
	local p = Profiles.get(player)
	if not p then
		return nil
	end
	local r = Meta.voyageReward(Config, perf, humans)
	p.embers += r.embers
	p.voyages += 1
	if perf.won then
		p.wins += 1
	end
	p.stats.jobs = (p.stats.jobs or 0) + perf.jobs
	p.stats.clues = (p.stats.clues or 0) + perf.clues
	local now = Profiles.now()
	local drop = Meta.voyageDrop(Config, p, MetaService.rng, aurora)
	MetaService.grantXp(player, r.xp, nil)
	MetaService.weekly(player, "jobs", perf.jobs)
	MetaService.weekly(player, "clues", perf.clues)
	MetaService.weekly(player, "votes", perf.correctVotes)
	if perf.won then
		MetaService.weekly(player, "wins", 1)
	end
	announceItem(player, drop, "the voyage spoils")
	local frac, nextU = Meta.unlockProgress(Config, p.xp)
	MetaService.sync(player)
	local dropDef = if drop then Meta.itemDef(Config, drop.id) else nil
	return {
		xp = r.xp,
		embers = r.embers,
		bond = r.bond,
		drop = if drop then { name = if dropDef then dropDef.name else drop.id, mut = drop.mut } else nil,
		rank = p.rank,
		progress = frac,
		nextUnlock = `Rank {nextU.rank}: {nextU.text}`,
		nextGoal = Meta.nextGoal(Config, p, now),
	}
end

-- ---------------------------------------------------------------- trading

type Offer = { id: number, from: number, to: number, give: number, want: number, t: number }
local offers: { [number]: Offer } = {}
local nextOffer = 1
-- a stand-in trader so solo testers can complete the full trade flow
local botTrader: Profile = Meta.newProfile(0)
MetaService.botTraderId = -1

function MetaService.botOffer(player: Player)
	local p = Profiles.get(player)
	if not p then
		return
	end
	local def = Config.Catalog[MetaService.rng.int(1, #Config.Catalog)]
	local theirs = Meta.grantItem(botTrader, def.id, if MetaService.rng.chance(0.3) then "Frostbitten" else nil)
	local mine = p.items[MetaService.rng.int(1, math.max(1, #p.items))]
	if not mine then
		MetaService.notify(player, "Toast", "You need a cosmetic to trade. Grant one first.")
		return
	end
	local o: Offer = {
		id = nextOffer,
		from = MetaService.botTraderId,
		to = player.UserId,
		give = theirs.uid,
		want = mine.uid,
		t = os.clock(),
	}
	nextOffer += 1
	offers[o.id] = o
	local mdef = Meta.itemDef(Config, mine.id)
	MetaService.notify(
		player,
		"TradeOffer",
		`Quartermaster Ilse offers {def.name}{if theirs.mut then " (" .. theirs.mut .. ")" else ""} for your {if mdef
			then mdef.name
			else mine.id}.`,
		{ offer = o.id }
	)
end

local function profileFor(userId: number): Profile?
	if userId == MetaService.botTraderId then
		return botTrader
	end
	local pl = Players:GetPlayerByUserId(userId)
	return if pl then Profiles.get(pl) else nil
end

local function offerTrade(player: Player, targetUserId: any, giveUid: any, wantUid: any)
	local target = if type(targetUserId) == "number" then Players:GetPlayerByUserId(targetUserId) else nil
	if not target or target == player or type(giveUid) ~= "number" or type(wantUid) ~= "number" then
		MetaService.notify(player, "Toast", "That trade isn't valid.")
		return
	end
	local a, b = Profiles.get(player), Profiles.get(target)
	if not a or not b then
		return
	end
	local ok, msg = Meta.validateTrade(a, giveUid, b, wantUid)
	if not ok then
		MetaService.notify(player, "Toast", msg)
		return
	end
	local o: Offer =
		{ id = nextOffer, from = player.UserId, to = target.UserId, give = giveUid, want = wantUid, t = os.clock() }
	nextOffer += 1
	offers[o.id] = o
	local gi = Meta.findItem(a, giveUid)
	local wi = Meta.findItem(b, wantUid)
	local gd = gi and Meta.itemDef(Config, gi.id)
	local wd = wi and Meta.itemDef(Config, wi.id)
	MetaService.notify(player, "Toast", `Offer sent to {target.DisplayName}.`)
	MetaService.notify(
		target,
		"TradeOffer",
		`{player.DisplayName} offers {if gd then gd.name else "?"} for your {if wd then wd.name else "?"}.`,
		{ offer = o.id }
	)
end

local function acceptTrade(player: Player, offerId: any, accept: any)
	local o = if type(offerId) == "number" then offers[offerId] else nil
	if not o or o.to ~= player.UserId then
		MetaService.notify(player, "Toast", "That offer expired.")
		return
	end
	offers[o.id] = nil
	if accept ~= true then
		MetaService.notify(player, "Toast", "Offer declined.")
		return
	end
	if os.clock() - o.t > 120 then
		MetaService.notify(player, "Toast", "That offer expired.")
		return
	end
	local from = profileFor(o.from)
	local to = Profiles.get(player)
	if not from or not to then
		return
	end
	local ok, msg = Meta.applyTrade(from, o.give, to, o.want)
	MetaService.notify(player, "Toast", msg)
	local fromPlayer = Players:GetPlayerByUserId(o.from)
	if fromPlayer then
		MetaService.notify(fromPlayer, "Toast", msg)
		MetaService.sync(fromPlayer)
	end
	if ok then
		MetaService.announce(`{player.DisplayName} closed a trade at the Swap Post.`)
	end
	MetaService.sync(player)
end

-- ---------------------------------------------------------------- purchases (stubbed)

local function purchase(player: Player, productId: any)
	local p = Profiles.get(player)
	if not p or type(productId) ~= "string" then
		return
	end
	local prod = nil
	for _, pr in Config.Products do
		if pr.id == productId then
			prod = pr
		end
	end
	if not prod then
		return
	end
	if not RunService:IsStudio() then
		MetaService.notify(player, "Toast", "The shop opens at launch.")
		return
	end
	-- Studio stub: grant immediately, never anything that changes voyage power
	if prod.kind == "Pass" then
		p.premium = true
		Meta.claimPass(Config, p)
	elseif prod.kind == "Item" and (prod :: any).item then
		announceItem(player, Meta.grantItem(p, (prod :: any).item, nil), "the shop")
	elseif prod.kind == "Rush" then
		if p.loomReadyAt then
			p.loomReadyAt = Profiles.now()
		end
	elseif prod.kind == "Slots" then
		p.slots += 20
	end
	MetaService.notify(player, "Toast", `[Studio stub] Purchased {prod.name}.`)
	MetaService.sync(player)
end

-- ---------------------------------------------------------------- actions

local lastAction: { [Player]: number } = {}

local function handle(player: Player, kind: any, a: any, b: any, c: any)
	if type(kind) ~= "string" then
		return
	end
	local t = os.clock()
	if t - (lastAction[player] or 0) < 0.25 then
		return
	end
	lastAction[player] = t
	local p = Profiles.get(player)
	if not p then
		return
	end
	local now = Profiles.now()
	local aurora = MetaService.aurora()
	if kind == "Sync" then
		MetaService.sync(player)
		return
	elseif kind == "Equip" and type(a) == "number" then
		local ok, msg = Meta.equip(Config, p, a)
		MetaService.notify(player, "Toast", msg)
		if ok then
			local cb = MetaService.onCosmetics
			if cb then
				cb(player)
			end
		end
	elseif kind == "Buy" and type(a) == "string" then
		local it, msg = Meta.buy(Config, p, a, now)
		MetaService.notify(player, "Toast", msg)
		if it then
			MetaService.notify(player, "Reward", msg, { embers = 0 })
		end
	elseif kind == "StartLoom" then
		local _, msg = Meta.startLoom(Config, p, now)
		MetaService.notify(player, "Toast", msg)
	elseif kind == "CollectLoom" then
		local it, msg = Meta.collectLoom(Config, p, now, MetaService.rng, aurora)
		MetaService.notify(player, "Toast", msg)
		announceItem(player, it, "the Coat Loom")
	elseif kind == "Reforge" and type(a) == "number" then
		local it, msg = Meta.reforge(Config, p, a, MetaService.rng, aurora)
		MetaService.notify(player, "Toast", msg)
		if it and it.mut then
			announceItem(player, it, "the reforge")
		end
	elseif kind == "SwapPost" and type(a) == "number" then
		local it, msg = Meta.swapPost(Config, p, a, MetaService.rng)
		MetaService.notify(player, "Toast", msg)
		if it then
			announceItem(player, it, "the Swap Post")
		end
	elseif kind == "Offer" then
		offerTrade(player, a, b, c)
	elseif kind == "Answer" then
		acceptTrade(player, a, b)
	elseif kind == "BotOffer" then
		MetaService.botOffer(player)
	elseif kind == "Purchase" then
		purchase(player, a)
	end
	MetaService.sync(player)
end

function MetaService.init()
	MetaAction.OnServerEvent:Connect(handle)
	Players.PlayerRemoving:Connect(function(pl)
		lastAction[pl] = nil
		for id, o in offers do
			if o.from == pl.UserId or o.to == pl.UserId then
				offers[id] = nil
			end
		end
	end)
	-- aurora + merchant clock: push a sync whenever the hour flips into or out of Aurora Night
	task.spawn(function()
		local wasAurora = MetaService.aurora()
		local block = Meta.merchantBlock(Config, Profiles.now())
		while true do
			task.wait(2)
			local a = MetaService.aurora()
			local b = Meta.merchantBlock(Config, Profiles.now())
			if a ~= wasAurora then
				wasAurora = a
				MetaService.announce(
					if a
						then "AURORA NIGHT! The sky burns green: clues glow brighter and mutations are 3x likelier."
						else "The aurora fades."
				)
				MetaService.syncAll()
			end
			if b ~= block then
				block = b
				MetaService.announce("A new wandering merchant has arrived at the depot.")
				MetaService.syncAll()
			end
		end
	end)
end

-- Cabin cosmetics: owners' ornaments sit on the Bunk Car shelf.
function MetaService.equippedDefs(player: Player): (any, any, any)
	local p = Profiles.get(player)
	if not p then
		return nil, nil, nil
	end
	local out = {}
	for _, slot in { "Trim", "Lantern", "Cabin" } do
		local uid = p.equipped[slot]
		local it = if uid then Meta.findItem(p, uid) else nil
		if it then
			out[slot] = { def = Meta.itemDef(Config, it.id), mut = it.mut, id = it.id }
		end
	end
	return out.Trim, out.Lantern, out.Cabin
end

function MetaService.dress(player: Player)
	local char = player.Character
	if not char then
		return
	end
	local trim, lantern = MetaService.equippedDefs(player)
	Rigs.applyCosmetics(char, trim, lantern)
end

return MetaService
