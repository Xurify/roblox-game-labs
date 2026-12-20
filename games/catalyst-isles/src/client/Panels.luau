--!strict
-- Modal panels for Gauntlets, Archipelago/Modes, and Haven (Merchant, Forge, Trade, Weekly/Shop).
-- Mobile-first responsive sizing with UISizeConstraint and large touchable buttons.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(script.Parent.Theme)

local LocalPlayer = Players.LocalPlayer

local Panels = {}

local requestRemote: RemoteEvent? = nil
local backdrop: Frame
local bodyScroll: ScrollingFrame
local tabButtons: { [string]: TextButton } = {}
local activeTab = "gauntlets"
local havenSubTab = "merchant"
local currentState: { [string]: any } = {}
local isOpen = false

local function send(kind: string, args: { [string]: any }?)
	if requestRemote then
		requestRemote:FireServer(kind, args or {})
	end
end

local function clearBody()
	for _, child in bodyScroll:GetChildren() do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

local function sectionHeader(text: string, color: Color3?)
	Theme.label({
		text = text,
		size = UDim2.new(1, 0, 0, 24),
		color = color or Theme.Gold,
		font = Enum.Font.GothamBlack,
		textSize = 15,
		parent = bodyScroll,
	})
end

local function makeCard(height: number, strokeColor: Color3?): Frame
	local card = Theme.frame({
		size = UDim2.new(1, 0, 0, height),
		bg = Theme.Card,
		alpha = 0,
		radius = 10,
		stroke = strokeColor or Theme.Stroke,
		parent = bodyScroll,
	})
	Theme.pad(card, 10)
	return card
end

---------------------------------------------------------------------------
-- Tab 1: Gauntlets (Loadout, Unlock, Mastery Attunement, Mutations)
---------------------------------------------------------------------------

local function renderGauntlets()
	local state = currentState
	local gauntlets: { [string]: any } = if type(state.gauntlets) == "table" then state.gauntlets :: any else {}
	local attune: { [string]: any } = if type(state.attune) == "table" then state.attune :: any else {}
	local loadout: { string } = if type(state.loadout) == "table" then state.loadout :: any else Config.StarterGauntlets
	local slots = tonumber(state.slots) or 2
	local island = tonumber(state.island) or 1
	local shards = tonumber(state.shards) or 0
	local pity = tonumber(state.mutationPity) or 0

	sectionHeader(
		`Loadout ({#loadout}/{slots} slots) · Shards: {shards} · Mutation Pity: {pity}/{Config.Mutations.PityRolls}`,
		Theme.Accent
	)

	local summaryCard = makeCard(56, Theme.Accent)
	local names = {}
	for i, el in loadout do
		local g = Config.Gauntlets[el]
		table.insert(names, `Slot {i}: {if g then g.name else el} ({el})`)
	end
	local slotHint = if slots < 3 then " · Slot 3 unlocks via Day 4+ Awakening Trial" else " · Awakened (3 elements!)"
	Theme.label({
		text = table.concat(names, "  |  ") .. slotHint,
		size = UDim2.fromScale(1, 1),
		color = Theme.Text,
		textSize = 13,
		wrap = true,
		parent = summaryCard,
	})

	local function equipInSlot(slotIndex: number, element: string)
		local nextList = table.clone(loadout)
		local existing = table.find(nextList, element)
		if existing and existing ~= slotIndex then
			nextList[existing], nextList[slotIndex] = nextList[slotIndex], element
		else
			nextList[slotIndex] = element
		end
		-- Compact nil holes
		local compact = {}
		for i = 1, slots do
			if nextList[i] then
				table.insert(compact, nextList[i])
			end
		end
		send("loadout", { loadout = compact })
	end

	for _, element in Config.GauntletOrder do
		local def = Config.Gauntlets[element]
		local gs = gauntlets[element] or { owned = false, level = 1, xp = 0, mutation = nil }
		local att = attune[element] or { xpNeed = 240, cost = 120, mult = 1 }
		local col = Theme.elementColor(element)
		local card = makeCard(112, col)

		local title = `{def.name} ({element} · {def.shape})`
		if gs.owned then
			title = `{title}  —  Lv {gs.level} (+{math.floor(((att.mult or 1) - 1) * 100)}% dmg)`
		else
			title = `{title}  —  Locked (Isle {def.island})`
		end
		Theme.label({
			text = title,
			size = UDim2.new(1, 0, 0, 20),
			color = col,
			font = Enum.Font.GothamBlack,
			textSize = 14,
			parent = card,
		})

		local mutText = if type(gs.mutation) == "string" then `  [MUTATION: {gs.mutation}]` else ""
		Theme.label({
			text = `{def.blurb}{mutText}`,
			size = UDim2.new(1, 0, 0, 22),
			pos = UDim2.fromOffset(0, 21),
			color = Theme.SubText,
			font = Enum.Font.GothamMedium,
			textSize = 12,
			wrap = true,
			parent = card,
		})

		local btnRow = Instance.new("Frame")
		btnRow.Size = UDim2.new(1, 0, 0, 44)
		btnRow.Position = UDim2.new(0, 0, 1, -44)
		btnRow.BackgroundTransparency = 1
		btnRow.Parent = card
		local rowLayout = Instance.new("UIListLayout")
		rowLayout.FillDirection = Enum.FillDirection.Horizontal
		rowLayout.Padding = UDim.new(0, 8)
		rowLayout.Parent = btnRow

		if not gs.owned then
			local canBuy = island >= def.island and shards >= def.cost
			Theme.button({
				text = if island < def.island then `Reach Isle {def.island}` else `Unlock ({def.cost} Shards)`,
				size = UDim2.fromOffset(170, 44),
				bg = if canBuy then Theme.Green else Theme.CardAlt,
				color = if canBuy then Theme.Bg else Theme.SubText,
				textSize = 13,
				parent = btnRow,
				onClick = function()
					send("buy", { element = element })
				end,
			})
		else
			for s = 1, slots do
				local equippedHere = loadout[s] == element
				Theme.button({
					text = if equippedHere then `Slot {s} ✓` else `Slot {s}`,
					size = UDim2.fromOffset(82, 44),
					bg = if equippedHere then col else Theme.CardAlt,
					color = if equippedHere then Theme.Bg else Theme.Text,
					textSize = 13,
					parent = btnRow,
					onClick = function()
						equipInSlot(s, element)
					end,
				})
			end
			local xp = tonumber(gs.xp) or 0
			local need = tonumber(att.xpNeed) or 240
			local cost = tonumber(att.cost) or 120
			local ready = xp >= need and shards >= cost
			Theme.button({
				text = if xp < need then `XP {xp}/{need}` else `Attune ({cost} Shards)`,
				size = UDim2.fromOffset(168, 44),
				bg = if ready then Theme.Gold else Theme.CardAlt,
				color = if ready then Theme.Bg else Theme.SubText,
				textSize = 12,
				parent = btnRow,
				onClick = function()
					send("attune", { element = element })
				end,
			})
		end
	end
end

---------------------------------------------------------------------------
-- Tab 2: Archipelago Progression & Game Modes (Battlegrounds, Ranked, Raids, Trial)
---------------------------------------------------------------------------

local function renderModes()
	local state = currentState
	local island = tonumber(state.island) or 1
	local renown = tonumber(state.renown) or 0
	local rating = math.floor(tonumber(state.rating) or 1000)
	local played = tonumber(state.rankedPlayed) or 0
	local wins = tonumber(state.rankedWins) or 0

	sectionHeader("Quick Travel", Theme.Accent)
	local travelCard = makeCard(68, Theme.Accent)
	local travelRow = Instance.new("Frame")
	travelRow.Size = UDim2.fromScale(1, 1)
	travelRow.BackgroundTransparency = 1
	travelRow.Parent = travelCard
	local tl = Instance.new("UIListLayout")
	tl.FillDirection = Enum.FillDirection.Horizontal
	tl.Padding = UDim.new(0, 10)
	tl.Parent = travelRow

	Theme.button({
		text = "Drop into Battlegrounds (FFA)",
		size = UDim2.fromScale(0.48, 1),
		bg = Color3.fromRGB(40, 110, 82),
		textSize = 13,
		parent = travelRow,
		onClick = function()
			send("to_battle")
			Panels.close()
		end,
	})
	Theme.button({
		text = "Visit Haven Hub (Bank Safe)",
		size = UDim2.fromScale(0.48, 1),
		bg = Color3.fromRGB(48, 86, 122),
		textSize = 13,
		parent = travelRow,
		onClick = function()
			send("to_haven")
			Panels.close()
		end,
	})

	sectionHeader("Co-op Elemental Boss Raids (Armor breaks ONLY through reactions)", Theme.Orange)
	for i, boss in Config.Raid.Bosses do
		local unlocked = island >= boss.island
		local card = makeCard(68, Theme.rgb(boss.color))
		Theme.label({
			text = `{boss.name}  (Base Aura: {boss.aura} · Armor: {boss.armor})`,
			size = UDim2.new(1, -150, 0, 22),
			color = Theme.rgb(boss.color),
			font = Enum.Font.GothamBlack,
			textSize = 14,
			parent = card,
		})
		Theme.label({
			text = if unlocked
				then "4-player co-op (bots fill instant). Reward: Shards + Relic chest."
				else `Unlocks at Isle {boss.island}: {Config.Islands[boss.island].name}`,
			size = UDim2.new(1, -150, 0, 22),
			pos = UDim2.fromOffset(0, 24),
			color = Theme.SubText,
			textSize = 12,
			parent = card,
		})
		Theme.button({
			text = if unlocked then "Queue Raid" else `Isle {boss.island}`,
			size = UDim2.fromOffset(136, 46),
			pos = UDim2.fromScale(1, 0.5),
			anchor = Vector2.new(1, 0.5),
			bg = if unlocked then Theme.Orange else Theme.CardAlt,
			color = if unlocked then Theme.Bg else Theme.SubText,
			textSize = 13,
			parent = card,
			onClick = function()
				send("queue_raid", { boss = i })
				Panels.close()
			end,
		})
	end

	local rookieTag = if played < Config.Ranked.RookieMatches
		then `Rookie Bracket ({played}/{Config.Ranked.RookieMatches})`
		else `Rating {rating}`
	sectionHeader(`Ranked Duels — {rookieTag} ({wins}W / {played}P)`, Theme.Purple)
	local rankedCard = makeCard(68, Theme.Purple)
	local rRow = Instance.new("Frame")
	rRow.Size = UDim2.fromScale(1, 1)
	rRow.BackgroundTransparency = 1
	rRow.Parent = rankedCard
	local rl = Instance.new("UIListLayout")
	rl.FillDirection = Enum.FillDirection.Horizontal
	rl.Padding = UDim.new(0, 10)
	rl.Parent = rRow
	for i, size in Config.Ranked.Sizes do
		local need = Config.Ranked.SizeIsland[i]
		local ok = island >= need
		Theme.button({
			text = if ok then `Ranked {size}v{size}` else `{size}v{size} (Isle {need})`,
			size = UDim2.fromScale(0.31, 1),
			bg = if ok then Theme.Purple else Theme.CardAlt,
			color = if ok then Theme.Bg else Theme.SubText,
			textSize = 13,
			parent = rRow,
			onClick = function()
				send("queue_ranked", { size = i })
				Panels.close()
			end,
		})
	end

	-- Awakening Trial (Day 4-6 retention layer)
	sectionHeader("Awakening Trial — 3rd Element Slot (Day 4–6 Layer)", Theme.Gold)
	local awak: { [string]: any } = if type(state.awakening) == "table" then state.awakening :: any else {}
	local awakened = state.awakened == true
	local trialCard = makeCard(76, Theme.Gold)
	Theme.label({
		text = if awakened
			then "AWAKENED! You wield 3 gauntlets at once."
			else `Day {tonumber(state.accountDay) or 1} · {tostring(awak.reason or "Reach Day 4 & Stormspire")}`,
		size = UDim2.new(1, -160, 0, 22),
		color = Theme.Gold,
		font = Enum.Font.GothamBlack,
		textSize = 14,
		parent = trialCard,
	})
	Theme.label({
		text = "Defeat the Catalyst Echo with reaction combos to unlock a 3rd gauntlet slot.",
		size = UDim2.new(1, -160, 0, 30),
		pos = UDim2.fromOffset(0, 24),
		color = Theme.SubText,
		textSize = 12,
		wrap = true,
		parent = trialCard,
	})
	if not awakened then
		local isOpenTrial = awak.open == true
		local paid = awak.paid == true
		Theme.button({
			text = if isOpenTrial
				then (if paid then "Start Trial" else `Trial ({Config.Awakening.TrialShards} Shards)`)
				else "Locked",
			size = UDim2.fromOffset(148, 48),
			pos = UDim2.fromScale(1, 0.5),
			anchor = Vector2.new(1, 0.5),
			bg = if isOpenTrial then Theme.Gold else Theme.CardAlt,
			color = if isOpenTrial then Theme.Bg else Theme.SubText,
			textSize = 13,
			parent = trialCard,
			onClick = function()
				send("trial")
				Panels.close()
			end,
		})
	end

	-- Archipelago progression list
	sectionHeader(`Archipelago Map (Renown: {renown})`, Theme.Green)
	for i, isl in Config.Islands do
		local reached = island >= i
		local card = makeCard(56, if reached then Theme.Green else Theme.Stroke)
		Theme.label({
			text = `{if reached then "✓ " else ""}{i}. {isl.name}  ({isl.renown} Renown)`,
			size = UDim2.new(1, 0, 0, 18),
			color = if reached then Theme.Green else Theme.Text,
			font = Enum.Font.GothamBlack,
			textSize = 13,
			parent = card,
		})
		Theme.label({
			text = isl.perk,
			size = UDim2.new(1, 0, 0, 18),
			pos = UDim2.fromOffset(0, 19),
			color = Theme.SubText,
			textSize = 12,
			parent = card,
		})
	end
end

---------------------------------------------------------------------------
-- Tab 3: Haven & Economy (Merchant, Forge, Relics & Trade, Weekly & Shop)
---------------------------------------------------------------------------

local function renderHaven()
	local state = currentState
	local shards = tonumber(state.shards) or 0
	local serverNow = tonumber(state.serverNow) or 0

	-- Sub-tab selector row
	local subBar = Instance.new("Frame")
	subBar.Size = UDim2.new(1, 0, 0, 44)
	subBar.BackgroundTransparency = 1
	subBar.Parent = bodyScroll
	local sl = Instance.new("UIListLayout")
	sl.FillDirection = Enum.FillDirection.Horizontal
	sl.Padding = UDim.new(0, 6)
	sl.Parent = subBar

	local subDefs = {
		{ id = "merchant", label = "Merchant (2h)" },
		{ id = "forge", label = "Forge (8h)" },
		{ id = "trade", label = "Relics & Trade" },
		{ id = "shop", label = "Weekly & Shop" },
	}
	for _, s in subDefs do
		local active = havenSubTab == s.id
		Theme.button({
			text = s.label,
			size = UDim2.fromScale(0.24, 1),
			bg = if active then Theme.Gold else Theme.CardAlt,
			color = if active then Theme.Bg else Theme.Text,
			textSize = 12,
			parent = subBar,
			onClick = function()
				havenSubTab = s.id
				Panels.refresh()
			end,
		})
	end

	if havenSubTab == "merchant" then
		local m: { [string]: any } = if type(state.merchant) == "table" then state.merchant :: any else {}
		local endsIn = tonumber(m.endsIn) or 0
		sectionHeader(`Rotating Merchant · Restocks in {Theme.formatDuration(endsIn)} · Shards: {shards}`, Theme.Gold)
		local offers: { { [string]: any } } = if type(m.offers) == "table" then m.offers :: any else {}
		for _, o in offers do
			local card = makeCard(62, Theme.Gold)
			Theme.label({
				text = tostring(o.name or o.id),
				size = UDim2.new(1, -140, 0, 22),
				color = Theme.Text,
				font = Enum.Font.GothamBlack,
				textSize = 14,
				parent = card,
			})
			Theme.label({
				text = `Kind: {tostring(o.kind or "")} · {tonumber(o.price) or 0} Shards`,
				size = UDim2.new(1, -140, 0, 18),
				pos = UDim2.fromOffset(0, 22),
				color = Theme.SubText,
				textSize = 12,
				parent = card,
			})
			local bought = o.bought == true
			local canAfford = not bought and shards >= (tonumber(o.price) or 0)
			Theme.button({
				text = if bought then "Bought" else `Buy ({o.price})`,
				size = UDim2.fromOffset(128, 42),
				pos = UDim2.fromScale(1, 0.5),
				anchor = Vector2.new(1, 0.5),
				bg = if bought then Theme.CardAlt elseif canAfford then Theme.Green else Theme.CardAlt,
				color = if canAfford then Theme.Bg else Theme.SubText,
				textSize = 13,
				parent = card,
				onClick = function()
					send("merchant", { id = o.id })
				end,
			})
		end
	elseif havenSubTab == "forge" then
		local forge = if type(state.forge) == "table" then state.forge else {}
		local maxSlots = tonumber(state.forgeSlots) or 1
		sectionHeader(`Relic Forge — 8h Overnight Infusions ({#forge}/{maxSlots} slots)`, Theme.Orange)
		local ctrlCard = makeCard(68, Theme.Orange)
		local row = Instance.new("Frame")
		row.Size = UDim2.fromScale(1, 1)
		row.BackgroundTransparency = 1
		row.Parent = ctrlCard
		local fl = Instance.new("UIListLayout")
		fl.FillDirection = Enum.FillDirection.Horizontal
		fl.Padding = UDim.new(0, 10)
		fl.Parent = row
		Theme.button({
			text = `Start Infusion ({Config.Forge.Cost} Shards)`,
			size = UDim2.fromScale(0.48, 1),
			bg = Theme.Orange,
			color = Theme.Bg,
			textSize = 13,
			parent = row,
			onClick = function()
				send("forge_start")
			end,
		})
		Theme.button({
			text = "Collect Ready Relics",
			size = UDim2.fromScale(0.48, 1),
			bg = Theme.Green,
			color = Theme.Bg,
			textSize = 13,
			parent = row,
			onClick = function()
				send("forge_collect")
			end,
		})

		if #forge == 0 then
			local empty = makeCard(48, Theme.Stroke)
			Theme.label({
				text = "No infusions running. Start one before logging off to claim a relic tomorrow!",
				size = UDim2.fromScale(1, 1),
				color = Theme.SubText,
				textSize = 12,
				wrap = true,
				parent = empty,
			})
		else
			for i, readyAt in forge do
				local rem = (tonumber(readyAt) or 0) - serverNow
				local ready = rem <= 0
				local card = makeCard(52, if ready then Theme.Green else Theme.Stroke)
				Theme.label({
					text = if ready
						then `Slot {i}: READY TO COLLECT!`
						else `Slot {i}: Infusing... {Theme.formatDuration(rem)} left`,
					size = UDim2.fromScale(1, 1),
					color = if ready then Theme.Green else Theme.Text,
					font = Enum.Font.GothamBlack,
					textSize = 14,
					parent = card,
				})
			end
		end
	elseif havenSubTab == "trade" then
		-- Incoming player trade offer
		local incoming = state.trade
		if type(incoming) == "table" then
			sectionHeader(`Incoming Trade from {tostring(incoming.from or "Player")}`, Theme.Gold)
			local tCard = makeCard(78, Theme.Gold)
			Theme.label({
				text = `{incoming.from} offers shards/relics. Accept to swap atomically.`,
				size = UDim2.new(1, -185, 1, 0),
				color = Theme.Text,
				textSize = 12,
				wrap = true,
				parent = tCard,
			})
			Theme.button({
				text = "Accept",
				size = UDim2.fromOffset(84, 46),
				pos = UDim2.new(1, -92, 0.5, 0),
				anchor = Vector2.new(1, 0.5),
				bg = Theme.Green,
				color = Theme.Bg,
				textSize = 13,
				parent = tCard,
				onClick = function()
					send("trade_accept")
				end,
			})
			Theme.button({
				text = "Decline",
				size = UDim2.fromOffset(84, 46),
				pos = UDim2.fromScale(1, 0.5),
				anchor = Vector2.new(1, 0.5),
				bg = Theme.Red,
				textSize = 13,
				parent = tCard,
				onClick = function()
					send("trade_decline")
				end,
			})
		end

		local ownedRelics: { [string]: any } = if type(state.relics) == "table" then state.relics :: any else {}
		local otherPlayer: Player? = nil
		for _, pl in Players:GetPlayers() do
			if pl ~= LocalPlayer then
				otherPlayer = pl
				break
			end
		end

		sectionHeader("Your Relics (Sell or Offer to Another Player)", Theme.Accent)
		local anyOwned = false
		for _, def in Config.Relics do
			local count = tonumber(ownedRelics[def.id]) or 0
			if count > 0 then
				anyOwned = true
				local rCol = Theme.RarityColors[def.rarity] or Theme.Text
				local card = makeCard(62, rCol)
				Theme.label({
					text = `{def.name} x{count}  ({def.rarity} · Value {def.value})`,
					size = UDim2.new(1, -220, 1, 0),
					color = rCol,
					font = Enum.Font.GothamBlack,
					textSize = 13,
					wrap = true,
					parent = card,
				})
				Theme.button({
					text = `Sell (+{math.floor(def.value * 0.6)})`,
					size = UDim2.fromOffset(102, 42),
					pos = UDim2.new(1, if otherPlayer then -110 else 0, 0.5, 0),
					anchor = Vector2.new(1, 0.5),
					bg = Theme.CardAlt,
					textSize = 12,
					parent = card,
					onClick = function()
						send("sell", { id = def.id })
					end,
				})
				if otherPlayer then
					local targetPlayer = otherPlayer
					Theme.button({
						text = `Send {targetPlayer.DisplayName}`,
						size = UDim2.fromOffset(104, 42),
						pos = UDim2.fromScale(1, 0.5),
						anchor = Vector2.new(1, 0.5),
						bg = Theme.Accent,
						color = Theme.Bg,
						textSize = 11,
						parent = card,
						onClick = function()
							send("trade_offer", {
								to = targetPlayer.UserId,
								give = { shards = 0, relics = { [def.id] = 1 } },
								want = { shards = math.floor(def.value * 0.8), relics = {} },
							})
						end,
					})
				end
			end
		end
		if not anyOwned then
			local empty = makeCard(46, Theme.Stroke)
			Theme.label({
				text = "No relics yet. Clear raids, defeat weather bosses, or run the Relic Forge!",
				size = UDim2.fromScale(1, 1),
				color = Theme.SubText,
				textSize = 12,
				wrap = true,
				parent = empty,
			})
		end

		sectionHeader("Bot Relic Exchange (Always Open — Fair Swap for Shards)", Theme.Purple)
		for _, def in Config.Relics do
			local rCol = Theme.RarityColors[def.rarity] or Theme.Text
			local fairCost = math.ceil(def.value * 0.9)
			local card = makeCard(56, rCol)
			Theme.label({
				text = `{def.name} ({def.rarity})`,
				size = UDim2.new(1, -155, 1, 0),
				color = rCol,
				font = Enum.Font.GothamBlack,
				textSize = 13,
				parent = card,
			})
			Theme.button({
				text = `Swap ({fairCost} Shards)`,
				size = UDim2.fromOffset(145, 40),
				pos = UDim2.fromScale(1, 0.5),
				anchor = Vector2.new(1, 0.5),
				bg = if shards >= fairCost then Theme.Purple else Theme.CardAlt,
				color = if shards >= fairCost then Theme.Bg else Theme.SubText,
				textSize = 12,
				parent = card,
				onClick = function()
					send("exchange", {
						give = { shards = fairCost, relics = {} },
						want = def.id,
					})
				end,
			})
		end
	else -- Weekly & Shop
		local weekly: { [string]: any } = if type(state.weekly) == "table" then state.weekly :: any else {}
		sectionHeader(`Weekly Season: {tostring(weekly.season or "Season of Embers")}`, Theme.Green)
		local wCard = makeCard(68, Theme.Green)
		Theme.label({
			text = `Featured Element: {tostring(weekly.element or "Fire")} (1.5x Mastery XP) · Resets in {Theme.formatDuration(
				tonumber(weekly.endsIn) or 0
			)}`,
			size = UDim2.new(1, -160, 1, 0),
			color = Theme.Text,
			textSize = 12,
			wrap = true,
			parent = wCard,
		})
		local claimed = weekly.claimed == true
		Theme.button({
			text = if claimed then "Claimed ✓" else `Claim (+{Config.Weekly.ClaimShards} + Relic)`,
			size = UDim2.fromOffset(150, 46),
			pos = UDim2.fromScale(1, 0.5),
			anchor = Vector2.new(1, 0.5),
			bg = if claimed then Theme.CardAlt else Theme.Green,
			color = if claimed then Theme.SubText else Theme.Bg,
			textSize = 12,
			parent = wCard,
			onClick = function()
				send("weekly_claim")
			end,
		})

		-- Owned Cosmetics Equip
		sectionHeader("Equipped Cosmetics (Skins & Spell Trails)", Theme.Accent)
		local cosCard = makeCard(92, Theme.Accent)
		local skinRow = Instance.new("Frame")
		skinRow.Size = UDim2.new(1, 0, 0, 34)
		skinRow.BackgroundTransparency = 1
		skinRow.Parent = cosCard
		local skL = Instance.new("UIListLayout")
		skL.FillDirection = Enum.FillDirection.Horizontal
		skL.Padding = UDim.new(0, 6)
		skL.Parent = skinRow
		local ownedSkins: { [string]: boolean } = if type(state.skins) == "table"
			then state.skins :: any
			else { Default = true }
		for skinName in ownedSkins do
			local active = state.skin == skinName
			Theme.button({
				text = `Skin: {skinName}`,
				size = UDim2.fromOffset(110, 34),
				bg = if active then Theme.Accent else Theme.CardAlt,
				color = if active then Theme.Bg else Theme.Text,
				textSize = 11,
				parent = skinRow,
				onClick = function()
					send("equip", { slot = "skin", value = skinName })
				end,
			})
		end

		local trailRow = Instance.new("Frame")
		trailRow.Size = UDim2.new(1, 0, 0, 34)
		trailRow.Position = UDim2.fromOffset(0, 40)
		trailRow.BackgroundTransparency = 1
		trailRow.Parent = cosCard
		local trL = Instance.new("UIListLayout")
		trL.FillDirection = Enum.FillDirection.Horizontal
		trL.Padding = UDim.new(0, 6)
		trL.Parent = trailRow
		local ownedTrails: { [string]: boolean } = if type(state.trails) == "table"
			then state.trails :: any
			else { Default = true }
		for trailName in ownedTrails do
			local active = state.trail == trailName
			Theme.button({
				text = `Trail: {trailName}`,
				size = UDim2.fromOffset(110, 34),
				bg = if active then Theme.Gold else Theme.CardAlt,
				color = if active then Theme.Bg else Theme.Text,
				textSize = 11,
				parent = trailRow,
				onClick = function()
					send("equip", { slot = "trail", value = trailName })
				end,
			})
		end

		-- Monetization Stubs (Cosmetics, Convenience, Passes ONLY — never power)
		sectionHeader("Store (Cosmetics & Passes Only — Studio Stub)", Theme.Gold)
		local passes: { [string]: boolean } = if type(state.passes) == "table" then state.passes :: any else {}
		for _, prod in Config.Shop.Products do
			local owned = (prod.kind == "skin" and ownedSkins[prod.value])
				or (prod.kind == "trail" and ownedTrails[prod.value])
				or (prod.kind == "pass" and passes[prod.value])
			local card = makeCard(56, Theme.Gold)
			Theme.label({
				text = `{prod.name}  (R${prod.robux} live)`,
				size = UDim2.new(1, -135, 1, 0),
				color = Theme.Text,
				font = Enum.Font.GothamBold,
				textSize = 13,
				parent = card,
			})
			Theme.button({
				text = if owned then "Owned ✓" else "Unlock (Stub)",
				size = UDim2.fromOffset(125, 40),
				pos = UDim2.fromScale(1, 0.5),
				anchor = Vector2.new(1, 0.5),
				bg = if owned then Theme.CardAlt else Theme.Gold,
				color = if owned then Theme.SubText else Theme.Bg,
				textSize = 12,
				parent = card,
				onClick = function()
					send("shop", { id = prod.id })
				end,
			})
		end
	end
end

function Panels.refresh()
	if not isOpen then
		return
	end
	for id, btn in tabButtons do
		local selected = id == activeTab
		btn.BackgroundColor3 = if selected then Theme.Accent else Theme.CardAlt
		btn.TextColor3 = if selected then Theme.Bg else Theme.Text
	end
	clearBody()
	if activeTab == "gauntlets" then
		renderGauntlets()
	elseif activeTab == "modes" then
		renderModes()
	else
		renderHaven()
	end
end

function Panels.open(tab: string, subTab: string?)
	if isOpen and activeTab == tab and not subTab then
		Panels.close()
		return
	end
	activeTab = tab
	if subTab then
		havenSubTab = subTab
	end
	isOpen = true
	backdrop.Visible = true
	Panels.refresh()
end

function Panels.close()
	isOpen = false
	backdrop.Visible = false
end

function Panels.isOpen(): boolean
	return isOpen
end

function Panels.setState(state: { [string]: any })
	currentState = state
	if isOpen then
		Panels.refresh()
	end
end

function Panels.init(parentGui: ScreenGui, request: RemoteEvent)
	requestRemote = request

	backdrop = Instance.new("Frame")
	backdrop.Name = "ModalBackdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromRGB(6, 8, 14)
	backdrop.BackgroundTransparency = 0.45
	backdrop.Visible = false
	backdrop.ZIndex = 10
	backdrop.Parent = parentGui

	local panel = Theme.frame({
		name = "Drawer",
		size = UDim2.fromScale(0.92, 0.84),
		pos = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		bg = Theme.Panel,
		alpha = 0.04,
		radius = 14,
		stroke = Theme.Accent,
		parent = backdrop,
	})
	panel.ZIndex = 11
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(760, 560)
	limit.MinSize = Vector2.new(320, 300)
	limit.Parent = panel

	-- Header tabs + Close button (>= 56px touch target)
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, -16, 0, 56)
	header.Position = UDim2.fromOffset(8, 8)
	header.BackgroundTransparency = 1
	header.Parent = panel

	local tabs = {
		{ id = "gauntlets", label = "Gauntlets" },
		{ id = "modes", label = "Isles & Play" },
		{ id = "haven", label = "Haven & Shop" },
	}
	for i, t in tabs do
		tabButtons[t.id] = Theme.button({
			text = t.label,
			size = UDim2.new(0.28, -4, 1, 0),
			pos = UDim2.fromScale((i - 1) * 0.28, 0),
			bg = Theme.CardAlt,
			textSize = 14,
			parent = header,
			onClick = function()
				activeTab = t.id
				Panels.refresh()
			end,
		})
	end

	Theme.button({
		text = "Close",
		size = UDim2.fromOffset(74, 56),
		pos = UDim2.fromScale(1, 0),
		anchor = Vector2.new(1, 0),
		bg = Color3.fromRGB(110, 42, 48),
		textSize = 14,
		parent = header,
		onClick = function()
			Panels.close()
		end,
	})

	bodyScroll = Instance.new("ScrollingFrame")
	bodyScroll.Name = "Body"
	bodyScroll.Size = UDim2.new(1, -16, 1, -78)
	bodyScroll.Position = UDim2.fromOffset(8, 70)
	bodyScroll.BackgroundTransparency = 1
	bodyScroll.BorderSizePixel = 0
	bodyScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	bodyScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	bodyScroll.ScrollBarThickness = 6
	bodyScroll.Parent = panel

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.Parent = bodyScroll
	Theme.pad(bodyScroll, 4)
end

return Panels
