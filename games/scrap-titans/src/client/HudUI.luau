--!strict
-- Core HUD: top progression bar, 1-tap starter picker, hub action dock, match/raid/range
-- combat telemetry, results screen, modals (Market, Merchant, Refinery/Weekly, Shop, Welcome)
-- and server-wide notification toasts. Mobile-first with >= 56px primary buttons.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local BotBuilds = require(ReplicatedStorage.Shared.Sim.BotBuilds)
local Calendar = require(ReplicatedStorage.Shared.Sim.Calendar)
local UiKit = require(script.Parent.UiKit)

local HudUI = {}

local sendAction: ((string, { [string]: any }?) -> ())? = nil
local toggleTester: (() -> ())? = nil

local mode = "pick"
local profile: { [string]: any }? = nil
local openModal: string? = nil

-- Top bar elements.
local topBar: Frame? = nil
local rankLabel: TextLabel? = nil
local goalLabel: TextLabel? = nil
local goalFill: Frame? = nil
local currencyLabel: TextLabel? = nil
local eventPill: TextLabel? = nil

-- Mode overlays.
local pickOverlay: Frame? = nil
local hubDock: Frame? = nil
local raidHubBtn: TextButton? = nil
local cpuHubBtn: TextButton? = nil
local rentalChip: TextButton? = nil

local combatTop: Frame? = nil
local combatTitle: TextLabel? = nil
local combatSub: TextLabel? = nil
local combatBarBg: Frame? = nil
local combatBarFill: Frame? = nil
local exitCombatBtn: TextButton? = nil
local respawnBanner: TextLabel? = nil

local telemetryBar: Frame? = nil
local telemetryText: TextLabel? = nil
local telemetryHpFill: Frame? = nil

local resultsOverlay: Frame? = nil
local resultsBody: Frame? = nil

local modalBackdrop: Frame? = nil
local modalTitle: TextLabel? = nil
local modalScroll: ScrollingFrame? = nil

local welcomeOverlay: Frame? = nil
local welcomeText: TextLabel? = nil

local toastStack: Frame? = nil

local function fire(action: string, payload: { [string]: any }?)
	if sendAction then
		sendAction(action, payload)
	end
end

local function clearChildren(parent: Instance)
	for _, ch in parent:GetChildren() do
		if ch:IsA("GuiObject") then
			ch:Destroy()
		end
	end
end

function HudUI.pushToast(kind: string, text: string)
	local stack = toastStack
	if stack == nil then
		return
	end
	local color = UiKit.Colors.Panel
	local stroke = UiKit.Colors.Border
	local textCol = UiKit.Colors.Text
	if kind == "good" then
		stroke = UiKit.Colors.Green
		textCol = UiKit.Colors.Green
	elseif kind == "warn" then
		stroke = UiKit.Colors.Red
		textCol = UiKit.Colors.Red
	elseif kind == "rare" then
		color = Color3.fromRGB(48, 24, 68)
		stroke = UiKit.Colors.Gold
		textCol = UiKit.Colors.Gold
	elseif kind == "big" then
		color = Color3.fromRGB(48, 34, 16)
		stroke = UiKit.Colors.Amber
		textCol = UiKit.Colors.Amber
	end
	local toast = UiKit.frame({
		size = UDim2.new(1, 0, 0, 40),
		color = color,
		alpha = 0.06,
		radius = 10,
		stroke = stroke,
		parent = stack,
	})
	UiKit.label({
		text = text,
		size = UDim2.new(1, -16, 1, 0),
		pos = UDim2.fromOffset(8, 0),
		color = textCol,
		textSize = 14,
		wrap = true,
		parent = toast,
	})
	-- Keep stack bounded.
	local toasts: { Frame } = {}
	for _, ch in stack:GetChildren() do
		if ch:IsA("Frame") then
			table.insert(toasts, ch)
		end
	end
	if #toasts > 4 then
		toasts[1]:Destroy()
	end
	task.delay(if kind == "rare" or kind == "big" then 6 else 4, function()
		if toast.Parent then
			toast:Destroy()
		end
	end)
end

local function rebuildModal()
	local scroll = modalScroll
	local title = modalTitle
	if scroll == nil or title == nil then
		return
	end
	clearChildren(scroll)
	local p = profile
	if p == nil or openModal == nil then
		return
	end

	if openModal == "market" then
		title.Text = "COMMUNITY BLUEPRINT MARKETPLACE"
		-- My published listing card.
		local listing = p.listing
		local myCard = UiKit.frame({
			size = UDim2.new(1, -8, 0, 96),
			color = UiKit.Colors.Card,
			stroke = UiKit.Colors.Amber,
			parent = scroll,
		})
		myCard.LayoutOrder = 1
		if type(listing) == "table" then
			local l = listing :: { [string]: any }
			UiKit.label({
				text = `YOUR PUBLISHED MECH: {l.name}  •  Rentals: {l.rentals}  •  Pending: {l.pending} Coins`,
				size = UDim2.new(1, -16, 0, 28),
				pos = UDim2.fromOffset(10, 8),
				alignX = Enum.TextXAlignment.Left,
				color = UiKit.Colors.Gold,
				textSize = 15,
				parent = myCard,
			})
			UiKit.button({
				text = `CLAIM {l.pending} COINS`,
				size = UDim2.fromOffset(168, 44),
				pos = UDim2.fromOffset(10, 44),
				color = UiKit.Colors.Green,
				textColor = UiKit.Colors.DarkText,
				textSize = 14,
				parent = myCard,
				onClick = function()
					fire("claimRoyalties", nil)
				end,
			})
			UiKit.button({
				text = "UPDATE LISTING",
				size = UDim2.fromOffset(150, 44),
				pos = UDim2.fromOffset(188, 44),
				color = UiKit.Colors.Amber,
				textColor = UiKit.Colors.DarkText,
				textSize = 14,
				parent = myCard,
				onClick = function()
					fire("publish", {})
				end,
			})
		else
			local rank = if type(p.rank) == "number" then p.rank :: number else 1
			local canPub = rank >= Config.Market.PublishRank
			UiKit.label({
				text = if canPub
					then "Publish your active mech to earn Coin royalties whenever players or bots rent it!"
					else `Reach Rank {Config.Market.PublishRank} to publish your own blueprints (currently Rank {rank}).`,
				size = UDim2.new(1, -200, 0, 56),
				pos = UDim2.fromOffset(12, 18),
				alignX = Enum.TextXAlignment.Left,
				wrap = true,
				color = UiKit.Colors.Text,
				textSize = 14,
				parent = myCard,
			})
			UiKit.button({
				text = "PUBLISH MECH",
				size = UDim2.fromOffset(170, 56),
				pos = UDim2.new(1, -182, 0, 20),
				color = if canPub then UiKit.Colors.Amber else UiKit.Colors.Panel,
				textColor = if canPub then UiKit.Colors.DarkText else UiKit.Colors.Muted,
				textSize = 14,
				parent = myCard,
				onClick = function()
					fire("publish", {})
				end,
			})
		end

		-- Active rental card if any.
		if type(p.rental) == "table" then
			local r = p.rental :: { [string]: any }
			local rc = UiKit.frame({
				size = UDim2.new(1, -8, 0, 62),
				color = Color3.fromRGB(28, 46, 58),
				stroke = UiKit.Colors.Cyan,
				parent = scroll,
			})
			rc.LayoutOrder = 2
			UiKit.label({
				text = `RENTED: {r.name} ({r.left} matches left) — {if p.useRental then "EQUIPPED" else "IN BAY"}`,
				size = UDim2.new(1, -170, 1, 0),
				pos = UDim2.fromOffset(12, 0),
				alignX = Enum.TextXAlignment.Left,
				color = UiKit.Colors.Cyan,
				textSize = 14,
				parent = rc,
			})
			UiKit.button({
				text = if p.useRental then "USE MY MECH" else "EQUIP RENTAL",
				size = UDim2.fromOffset(148, 44),
				pos = UDim2.new(1, -158, 0, 9),
				color = UiKit.Colors.Cyan,
				textColor = UiKit.Colors.DarkText,
				textSize = 13,
				parent = rc,
				onClick = function()
					fire("toggleRental", nil)
				end,
			})
		end

		-- Community catalog rows.
		if type(p.market) == "table" then
			for idx, item in p.market :: { { [string]: any } } do
				local row = UiKit.frame({
					size = UDim2.new(1, -8, 0, 66),
					color = UiKit.Colors.Card,
					stroke = UiKit.Colors.Border,
					parent = scroll,
				})
				row.LayoutOrder = 10 + idx
				UiKit.label({
					text = `{item.name}  by {item.author}`,
					size = UDim2.new(1, -180, 0, 28),
					pos = UDim2.fromOffset(12, 8),
					alignX = Enum.TextXAlignment.Left,
					color = UiKit.Colors.Text,
					textSize = 15,
					parent = row,
				})
				UiKit.label({
					text = `CPU {item.cpu}  •  Rating {item.score}%  •  {item.rentals} rentals`,
					size = UDim2.new(1, -180, 0, 22),
					pos = UDim2.fromOffset(12, 36),
					alignX = Enum.TextXAlignment.Left,
					color = UiKit.Colors.Muted,
					textSize = 13,
					parent = row,
				})
				UiKit.button({
					text = `RENT ({Config.Market.RentCost}c)`,
					size = UDim2.fromOffset(148, 48),
					pos = UDim2.new(1, -158, 0, 9),
					color = UiKit.Colors.Amber,
					textColor = UiKit.Colors.DarkText,
					textSize = 14,
					parent = row,
					onClick = function()
						fire("rent", { listingId = item.id })
					end,
				})
			end
		end
	elseif openModal == "merchant" then
		local merch = p.merchant :: { [string]: any }?
		local left = if merch and type(merch.left) == "number" then merch.left :: number else 0
		title.Text = `DRIFTING MERCHANT  •  Rotates in {Calendar.fmt(left)}`
		local bought = if type(p.bought) == "table" then p.bought :: { [string]: boolean } else {}
		if merch and type(merch.offers) == "table" then
			for i, o in merch.offers :: { { [string]: any } } do
				local isBought = bought[o.id] == true
				local row = UiKit.frame({
					size = UDim2.new(1, -8, 0, 72),
					color = UiKit.Colors.Card,
					stroke = if o.kind == "mutation" then UiKit.Colors.Gold else UiKit.Colors.Border,
					parent = scroll,
				})
				row.LayoutOrder = i
				UiKit.label({
					text = string.upper(tostring(o.label)),
					size = UDim2.new(1, -170, 0, 30),
					pos = UDim2.fromOffset(14, 10),
					alignX = Enum.TextXAlignment.Left,
					color = if o.kind == "mutation" then UiKit.Colors.Gold else UiKit.Colors.Text,
					textSize = 16,
					parent = row,
				})
				UiKit.label({
					text = if o.kind == "mutation"
						then "Rare mutated block — equip in Garage > MUTATED tab"
						elseif o.kind == "paint" then "Cosmetic mech paint"
						else "Instant Scrap shipment",
					size = UDim2.new(1, -170, 0, 22),
					pos = UDim2.fromOffset(14, 40),
					alignX = Enum.TextXAlignment.Left,
					color = UiKit.Colors.Muted,
					textSize = 13,
					parent = row,
				})
				UiKit.button({
					text = if isBought then "SOLD" else `{o.price} Coins`,
					size = UDim2.fromOffset(138, 50),
					pos = UDim2.new(1, -150, 0, 11),
					color = if isBought then UiKit.Colors.Panel else UiKit.Colors.Purple,
					textColor = if isBought then UiKit.Colors.Muted else UiKit.Colors.Text,
					textSize = 15,
					parent = row,
					onClick = function()
						if not isBought then
							fire("buyMerchant", { offerId = o.id })
						end
					end,
				})
			end
		end
	elseif openModal == "refinery" then
		title.Text = "REFINERY, DAY-4 LAB & WEEKLY SURGE"
		-- Refinery section.
		local rStatus = tostring(p.refineStatus or "idle")
		local rLeft = if type(p.refineLeft) == "number" then p.refineLeft :: number else 0
		if rStatus == "running" or rStatus == "done" then
			local card = UiKit.frame({
				size = UDim2.new(1, -8, 0, 82),
				color = UiKit.Colors.Card,
				stroke = if rStatus == "done" then UiKit.Colors.Green else UiKit.Colors.Amber,
				parent = scroll,
			})
			card.LayoutOrder = 1
			UiKit.label({
				text = if rStatus == "done"
					then "REFINERY BATCH READY TO CLAIM!"
					else `REFINERY RUNNING — Ready in {Calendar.fmt(rLeft)}`,
				size = UDim2.new(1, -180, 1, 0),
				pos = UDim2.fromOffset(14, 0),
				alignX = Enum.TextXAlignment.Left,
				color = if rStatus == "done" then UiKit.Colors.Green else UiKit.Colors.Amber,
				textSize = 16,
				parent = card,
			})
			if rStatus == "done" then
				UiKit.button({
					text = "CLAIM BATCH",
					size = UDim2.fromOffset(156, 54),
					pos = UDim2.new(1, -168, 0, 14),
					color = UiKit.Colors.Green,
					textColor = UiKit.Colors.DarkText,
					textSize = 15,
					parent = card,
					onClick = function()
						fire("claimRefine", nil)
					end,
				})
			end
		else
			for i, job in Config.Refinery.Jobs do
				local row = UiKit.frame({
					size = UDim2.new(1, -8, 0, 68),
					color = UiKit.Colors.Card,
					stroke = if job.mutationRoll then UiKit.Colors.Gold else UiKit.Colors.Border,
					parent = scroll,
				})
				row.LayoutOrder = i
				UiKit.label({
					text = `{job.label}  ({Calendar.fmt(job.seconds)})`,
					size = UDim2.new(1, -170, 0, 28),
					pos = UDim2.fromOffset(14, 8),
					alignX = Enum.TextXAlignment.Left,
					color = UiKit.Colors.Text,
					textSize = 15,
					parent = row,
				})
				UiKit.label({
					text = `+{job.scrap} Scrap` .. (if job.mutationRoll then " + GUARANTEED MUTATION ROLL!" else ""),
					size = UDim2.new(1, -170, 0, 22),
					pos = UDim2.fromOffset(14, 36),
					alignX = Enum.TextXAlignment.Left,
					color = if job.mutationRoll then UiKit.Colors.Gold else UiKit.Colors.Muted,
					textSize = 13,
					parent = row,
				})
				UiKit.button({
					text = "START",
					size = UDim2.fromOffset(132, 48),
					pos = UDim2.new(1, -144, 0, 10),
					color = UiKit.Colors.Amber,
					textColor = UiKit.Colors.DarkText,
					textSize = 15,
					parent = row,
					onClick = function()
						fire("startRefine", { job = job.id })
					end,
				})
			end
		end

		-- Day 4 Logic & Drivetrain Lab card.
		local labCard = UiKit.frame({
			size = UDim2.new(1, -8, 0, 74),
			color = Color3.fromRGB(24, 38, 52),
			stroke = if p.labOpen then UiKit.Colors.Cyan else UiKit.Colors.Border,
			parent = scroll,
		})
		labCard.LayoutOrder = 10
		UiKit.label({
			text = `DAY-4 LOGIC & DRIVETRAIN LAB  —  Day {p.day}  ({if p.labOpen
				then "UNLOCKED!"
				else tostring(p.labReason)})`,
			size = UDim2.new(1, -24, 0, 28),
			pos = UDim2.fromOffset(12, 8),
			alignX = Enum.TextXAlignment.Left,
			color = if p.labOpen then UiKit.Colors.Cyan else UiKit.Colors.Muted,
			textSize = 15,
			parent = labCard,
		})
		UiKit.label({
			text = "Unlocks Hover Pads, Walker Struts, Pulse Clock (fire overdrive) & Proximity Eye (auto-fire).",
			size = UDim2.new(1, -24, 0, 28),
			pos = UDim2.fromOffset(12, 38),
			alignX = Enum.TextXAlignment.Left,
			color = UiKit.Colors.Text,
			textSize = 13,
			wrap = true,
			parent = labCard,
		})

		-- Weekly Surge Challenge card.
		local world = p.world :: { [string]: any }?
		local wk = p.weekly :: { [string]: any }?
		local wWins = if wk and type(wk.wins) == "number" then wk.wins :: number else 0
		local wGoal = if type(p.weeklyGoal) == "number" then p.weeklyGoal :: number else 15
		local wClaimed = wk ~= nil and wk.claimed == true
		local wCard = UiKit.frame({
			size = UDim2.new(1, -8, 0, 82),
			color = UiKit.Colors.Card,
			stroke = UiKit.Colors.Purple,
			parent = scroll,
		})
		wCard.LayoutOrder = 11
		UiKit.label({
			text = if world then tostring(world.weeklyTitle) else "Weekly Surge",
			size = UDim2.new(1, -180, 0, 28),
			pos = UDim2.fromOffset(12, 10),
			alignX = Enum.TextXAlignment.Left,
			color = UiKit.Colors.Purple,
			textSize = 15,
			parent = wCard,
		})
		UiKit.label({
			text = `Weekly Wins: {wWins} / {wGoal}  •  Reward: {p.weeklyReward} Coins + Featured Mutation`,
			size = UDim2.new(1, -180, 0, 28),
			pos = UDim2.fromOffset(12, 42),
			alignX = Enum.TextXAlignment.Left,
			color = UiKit.Colors.Text,
			textSize = 13,
			parent = wCard,
		})
		local ready = (not wClaimed) and wWins >= wGoal
		UiKit.button({
			text = if wClaimed then "CLAIMED" elseif ready then "CLAIM" else `{wWins}/{wGoal}`,
			size = UDim2.fromOffset(140, 52),
			pos = UDim2.new(1, -152, 0, 15),
			color = if ready then UiKit.Colors.Green else UiKit.Colors.Panel,
			textColor = if ready then UiKit.Colors.DarkText else UiKit.Colors.Muted,
			textSize = 15,
			parent = wCard,
			onClick = function()
				if ready then
					fire("claimWeekly", nil)
				end
			end,
		})
	elseif openModal == "shop" then
		title.Text = "COSMETIC & CONVENIENCE SHOP (STUDIO STUBS — NEVER PAY-TO-WIN)"
		local owned = if type(p.owned) == "table" then p.owned :: { [string]: boolean } else {}
		for i, item in Config.Shop do
			local isOwned = item.kind ~= "slot" and owned[item.id] == true
			local row = UiKit.frame({
				size = UDim2.new(1, -8, 0, 68),
				color = UiKit.Colors.Card,
				stroke = UiKit.Colors.Border,
				parent = scroll,
			})
			row.LayoutOrder = i
			UiKit.label({
				text = item.label,
				size = UDim2.new(1, -170, 0, 28),
				pos = UDim2.fromOffset(14, 10),
				alignX = Enum.TextXAlignment.Left,
				color = UiKit.Colors.Text,
				textSize = 15,
				parent = row,
			})
			UiKit.label({
				text = "Cosmetic / convenience only — zero combat power sold.",
				size = UDim2.new(1, -170, 0, 20),
				pos = UDim2.fromOffset(14, 38),
				alignX = Enum.TextXAlignment.Left,
				color = UiKit.Colors.Muted,
				textSize = 12,
				parent = row,
			})
			UiKit.button({
				text = if isOwned then "OWNED" else item.price,
				size = UDim2.fromOffset(136, 48),
				pos = UDim2.new(1, -148, 0, 10),
				color = if isOwned then UiKit.Colors.Panel else UiKit.Colors.Amber,
				textColor = if isOwned then UiKit.Colors.Muted else UiKit.Colors.DarkText,
				textSize = 15,
				parent = row,
				onClick = function()
					if not isOwned then
						fire("buyShop", { itemId = item.id })
					end
				end,
			})
		end
	end
end

local function setModal(name: string?)
	openModal = name
	if modalBackdrop then
		modalBackdrop.Visible = name ~= nil
	end
	if name then
		rebuildModal()
	end
end

local function refreshProfileUI()
	local p = profile
	if p == nil then
		return
	end
	if rankLabel then
		rankLabel.Text = `RANK {p.rank}  •  TIER {p.activeTier} ({p.activeCpu}/{p.cpuCap} CPU)`
	end
	if type(p.goal) == "table" then
		local g = p.goal :: { [string]: any }
		local pct = math.clamp(if type(g.progress) == "number" then g.progress :: number else 0, 0, 1)
		if goalLabel then
			goalLabel.Text = `Next: {g.label} ({math.floor(pct * 100)}%)`
		end
		if goalFill then
			goalFill.Size = UDim2.fromScale(pct, 1)
		end
	end
	if currencyLabel then
		currencyLabel.Text = `SCRAP {p.scrap}   |   COINS {p.coins}`
	end
	if eventPill and type(p.world) == "table" then
		local w = p.world :: { [string]: any }
		if w.storm then
			eventPill.Text = `SCRAPSTORM 2x ({Calendar.fmt(w.stormLeft)})`
			eventPill.TextColor3 = UiKit.Colors.Gold
		elseif w.rampage then
			eventPill.Text = `RAMPAGE 1.5x ({Calendar.fmt(w.rampageLeft)})`
			eventPill.TextColor3 = UiKit.Colors.Red
		else
			eventPill.Text = `Storm in {Calendar.fmt(w.stormLeft)}`
			eventPill.TextColor3 = UiKit.Colors.Muted
		end
	end
	if raidHubBtn then
		local rank = if type(p.rank) == "number" then p.rank :: number else 1
		if rank >= Config.Raid.UnlockRank then
			raidHubBtn.Text = "COLOSSUS\nRAID"
			raidHubBtn.BackgroundColor3 = UiKit.Colors.Red
			raidHubBtn.TextColor3 = UiKit.Colors.Text
		else
			raidHubBtn.Text = `RAID\n(Rank {Config.Raid.UnlockRank})`
			raidHubBtn.BackgroundColor3 = UiKit.Colors.Panel
			raidHubBtn.TextColor3 = UiKit.Colors.Muted
		end
	end
	if cpuHubBtn then
		if type(p.cpuNextCost) == "number" then
			cpuHubBtn.Text = `+CPU\n({p.cpuNextCost}s)`
		else
			cpuHubBtn.Text = "CPU\nMAX"
		end
	end
	if rentalChip then
		if type(p.rental) == "table" then
			local r = p.rental :: { [string]: any }
			rentalChip.Visible = true
			rentalChip.Text = if p.useRental
				then `RENTAL ON: {r.name} ({r.left})`
				else `RENTAL OFF: {r.name} ({r.left})`
			rentalChip.BackgroundColor3 = if p.useRental then UiKit.Colors.Cyan else UiKit.Colors.Card
			rentalChip.TextColor3 = if p.useRental then UiKit.Colors.DarkText else UiKit.Colors.Text
		else
			rentalChip.Visible = false
		end
	end
	if openModal then
		rebuildModal()
	end
end

function HudUI.updateProfile(data: { [string]: any })
	profile = data
	refreshProfileUI()
end

function HudUI.setMode(newMode: string)
	mode = newMode
	if newMode ~= "hub" and newMode ~= "garage" then
		setModal(nil)
	end
	if pickOverlay then
		pickOverlay.Visible = newMode == "pick"
	end
	if topBar then
		topBar.Visible = newMode ~= "pick"
	end
	if hubDock then
		hubDock.Visible = newMode == "hub"
	end
	if combatTop then
		combatTop.Visible = newMode == "match" or newMode == "raid" or newMode == "range"
	end
	if telemetryBar then
		telemetryBar.Visible = newMode == "hub" or newMode == "match" or newMode == "raid" or newMode == "range"
	end
	if resultsOverlay then
		resultsOverlay.Visible = newMode == "results"
	end
	if respawnBanner then
		respawnBanner.Visible = false
	end
	if newMode == "range" then
		if combatTitle then
			combatTitle.Text = "TEST RANGE — Shoot the YELLOW JOINT on a dummy to shear its arm!"
		end
		if combatSub then
			combatSub.Text = "Test your speed, weapons and sub-assembly shear live"
		end
		if combatBarBg then
			combatBarBg.Visible = false
		end
		if exitCombatBtn then
			exitCombatBtn.Text = "GARAGE"
		end
	elseif exitCombatBtn then
		exitCombatBtn.Text = "HUB"
	end
end

local function updateTelemetry(data: { [string]: any })
	local hp = if type(data.hp) == "number" then data.hp :: number else 100
	local blocks = if type(data.blocks) == "number" then data.blocks :: number else 0
	local weapons = if type(data.weapons) == "number" then data.weapons :: number else 0
	local drive = tostring(data.drive or "wheel")
	local boosts = if type(data.boosts) == "number" then data.boosts :: number else 0
	local od = data.overdrive == true
	if telemetryHpFill then
		telemetryHpFill.Size = UDim2.fromScale(math.clamp(hp / 100, 0, 1), 1)
		telemetryHpFill.BackgroundColor3 = if hp > 50
			then UiKit.Colors.Green
			elseif hp > 25 then UiKit.Colors.Amber
			else UiKit.Colors.Red
	end
	if telemetryText then
		local driveStr = if drive == "none" then "CRIPPLED!" else string.upper(drive)
		local odStr = if od then "  |  OVERDRIVE!" else ""
		telemetryText.Text =
			`HP {hp}%  •  Blocks {blocks}  •  Weapons {weapons}  •  Drive {driveStr}  •  Boost {boosts}{odStr}`
	end
end

function HudUI.updateTelemetry(data: { [string]: any })
	updateTelemetry(data)
end

function HudUI.updateMatch(data: { [string]: any })
	if combatBarBg then
		combatBarBg.Visible = false
	end
	if combatTitle then
		combatTitle.Text = `BLUE {data.blue}  —  {data.red} RED   (First to {data.target})`
	end
	if combatSub then
		local left = if type(data.left) == "number" then data.left :: number else 0
		combatSub.Text = `Time {Calendar.fmt(left)}  •  Tier {data.tier}  •  Your Kills: {data.kills}`
	end
	if respawnBanner then
		local r = if type(data.respawn) == "number" then data.respawn :: number else 0
		respawnBanner.Visible = r > 0
		respawnBanner.Text = `MECH DESTROYED — REDEPLOYING IN {r}s`
	end
	updateTelemetry(data)
end

function HudUI.updateRaid(data: { [string]: any })
	if combatBarBg then
		combatBarBg.Visible = true
	end
	local hp = if type(data.bossHp) == "number" then data.bossHp :: number else 100
	if combatBarFill then
		combatBarFill.Size = UDim2.fromScale(math.clamp(hp / 100, 0, 1), 1)
	end
	if combatTitle then
		combatTitle.Text = `IRON COLOSSUS  (Phase {data.phase})  —  {data.bossBlocks}/{data.bossMax} Blocks`
	end
	if combatSub then
		local left = if type(data.left) == "number" then data.left :: number else 0
		combatSub.Text =
			`Time {Calendar.fmt(left)}  •  Your Damage Share: {data.damagePct}%  •  Shoot Orange Joints!`
	end
	if respawnBanner then
		local r = if type(data.respawn) == "number" then data.respawn :: number else 0
		respawnBanner.Visible = r > 0
		respawnBanner.Text = `KNOCKED OUT — REDEPLOYING IN {r}s`
	end
	updateTelemetry(data)
end

function HudUI.showResults(data: { [string]: any })
	local body = resultsBody
	if body == nil then
		return
	end
	clearChildren(body)
	local won = data.won == true
	local isRaid = data.kind == "raid"
	local heading = if isRaid
		then (if won then "COLOSSUS DEFEATED!" else "RAID TIMED OUT")
		else (if won then "VICTORY!" else "DEFEAT")
	UiKit.label({
		text = heading,
		size = UDim2.new(1, 0, 0, 44),
		color = if won then UiKit.Colors.Gold else UiKit.Colors.Red,
		textSize = 32,
		font = Enum.Font.GothamBlack,
		parent = body,
	}).LayoutOrder =
		1

	local sub = if isRaid
		then `Your Damage Share: {data.damagePct}%`
		else `Score {data.scoreBlue} - {data.scoreRed}  •  Kills: {data.kills}  •  Tier {data.tier}`
	UiKit.label({
		text = sub,
		size = UDim2.new(1, 0, 0, 26),
		color = UiKit.Colors.Muted,
		textSize = 15,
		parent = body,
	}).LayoutOrder =
		2

	local bonuses: { string } = {}
	if data.firstWin then
		table.insert(bonuses, "2x FIRST WIN")
	end
	if data.storm then
		table.insert(bonuses, "2x SCRAPSTORM")
	end
	if data.rampage then
		table.insert(bonuses, "1.5x RAMPAGE")
	end
	if type(data.coopBonus) == "number" and data.coopBonus > 0 then
		table.insert(bonuses, `+{data.coopBonus} CO-OP BONUS`)
	end
	local rewardText = `+{data.scrap} Scrap   •   +{data.xp} XP   •   +{data.coins} Coins`
	if #bonuses > 0 then
		rewardText ..= "\n" .. table.concat(bonuses, "  •  ")
	end
	UiKit.label({
		text = rewardText,
		size = UDim2.new(1, 0, 0, 48),
		color = UiKit.Colors.Green,
		textSize = 18,
		wrap = true,
		parent = body,
	}).LayoutOrder =
		3

	-- Salvage drop card.
	if type(data.drop) == "table" then
		local d = data.drop :: { [string]: any }
		local isMut = d.kind == "mutation"
		local dCard = UiKit.frame({
			size = UDim2.new(1, 0, 0, 56),
			color = if isMut then Color3.fromRGB(54, 28, 72) else UiKit.Colors.Card,
			stroke = if isMut then UiKit.Colors.Gold else UiKit.Colors.Border,
			parent = body,
		})
		dCard.LayoutOrder = 4
		UiKit.label({
			text = if isMut
				then `RARE SALVAGE DROP: {string.upper(tostring(d.mut))} {string.upper(tostring(d.block))}!`
				else `Salvage Crate: +{d.scrap} Bonus Scrap`,
			size = UDim2.new(1, -16, 1, 0),
			pos = UDim2.fromOffset(8, 0),
			color = if isMut then UiKit.Colors.Gold else UiKit.Colors.Text,
			textSize = 16,
			parent = dCard,
		})
	end

	-- Next unlock progress bar.
	if type(data.goal) == "table" then
		local g = data.goal :: { [string]: any }
		local pct = math.clamp(if type(g.progress) == "number" then g.progress :: number else 0, 0, 1)
		local gBox = UiKit.frame({
			size = UDim2.new(1, 0, 0, 54),
			color = UiKit.Colors.Card,
			stroke = UiKit.Colors.Cyan,
			parent = body,
		})
		gBox.LayoutOrder = 5
		UiKit.label({
			text = `NEXT UNLOCK: {g.label}  ({math.floor(pct * 100)}%)`,
			size = UDim2.new(1, -16, 0, 24),
			pos = UDim2.fromOffset(8, 6),
			color = UiKit.Colors.Cyan,
			textSize = 14,
			parent = gBox,
		})
		local barBg = UiKit.frame({
			size = UDim2.new(1, -20, 0, 12),
			pos = UDim2.fromOffset(10, 34),
			color = UiKit.Colors.Bg,
			radius = 6,
			parent = gBox,
		})
		UiKit.frame({
			size = UDim2.fromScale(pct, 1),
			color = UiKit.Colors.Cyan,
			alpha = 0,
			radius = 6,
			parent = barBg,
		})
	end

	-- Action buttons (>= 56px tall).
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 62)
	row.BackgroundTransparency = 1
	row.LayoutOrder = 6
	row.Parent = body
	local rl = Instance.new("UIListLayout")
	rl.FillDirection = Enum.FillDirection.Horizontal
	rl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rl.Padding = UDim.new(0, 10)
	rl.Parent = row

	UiKit.button({
		text = if isRaid then "RAID AGAIN" else "PLAY AGAIN",
		size = UDim2.fromOffset(156, 58),
		color = UiKit.Colors.Green,
		textColor = UiKit.Colors.DarkText,
		textSize = 16,
		parent = row,
		onClick = function()
			fire(if isRaid then "raid" else "battle", nil)
		end,
	})
	UiKit.button({
		text = "GARAGE",
		size = UDim2.fromOffset(132, 58),
		color = UiKit.Colors.Amber,
		textColor = UiKit.Colors.DarkText,
		textSize = 16,
		parent = row,
		onClick = function()
			fire("garage", nil)
		end,
	})
	UiKit.button({
		text = "HUB",
		size = UDim2.fromOffset(104, 58),
		color = UiKit.Colors.Card,
		textSize = 16,
		parent = row,
		onClick = function()
			fire("hub", nil)
		end,
	})
end

function HudUI.showWelcome(data: { [string]: any })
	local wo = welcomeOverlay
	local wt = welcomeText
	if wo == nil or wt == nil then
		return
	end
	local lines = { `Welcome back! You were away for {Calendar.fmt(data.away or 0)}.` }
	if type(data.rentals) == "number" and data.rentals > 0 then
		table.insert(
			lines,
			`• {data.rentals} players rented your '{data.listingName or "Mech"}' overnight (+{data.royaltyCoins} Royalty Coins)!`
		)
	end
	if data.refineReady then
		table.insert(lines, "• Your Refinery batch finished and is ready to claim!")
	end
	wt.Text = table.concat(lines, "\n\n")
	wo.Visible = true
end

function HudUI.init(gui: ScreenGui, actionCb: (string, { [string]: any }?) -> (), testerCb: (() -> ())?)
	sendAction = actionCb
	toggleTester = testerCb

	-- 1. Top compact bar (responsive for phone Device Emulator & desktop).
	local top = UiKit.frame({
		name = "TopBar",
		size = UDim2.new(1, -16, 0, 56),
		pos = UDim2.fromOffset(8, 6),
		color = UiKit.Colors.Bg,
		alpha = 0.1,
		stroke = UiKit.Colors.Border,
		parent = gui,
	})
	top.Visible = false
	top.ZIndex = 10
	topBar = top

	rankLabel = UiKit.label({
		text = "RANK 1 • TIER 1",
		size = UDim2.fromOffset(172, 20),
		pos = UDim2.fromOffset(8, 4),
		alignX = Enum.TextXAlignment.Left,
		color = UiKit.Colors.Amber,
		textSize = 12,
		parent = top,
	})
	local gBarBg = UiKit.frame({
		size = UDim2.fromOffset(162, 7),
		pos = UDim2.fromOffset(8, 43),
		color = UiKit.Colors.Card,
		radius = 4,
		parent = top,
	})
	goalFill = UiKit.frame({
		size = UDim2.fromScale(0, 1),
		color = UiKit.Colors.Cyan,
		alpha = 0,
		radius = 4,
		parent = gBarBg,
	})
	goalLabel = UiKit.label({
		text = "Next: Rivet Plate (0%)",
		size = UDim2.fromOffset(172, 16),
		pos = UDim2.fromOffset(8, 25),
		alignX = Enum.TextXAlignment.Left,
		color = UiKit.Colors.Cyan,
		textSize = 10,
		parent = top,
	})

	currencyLabel = UiKit.label({
		text = "SCRAP 0 | COINS 60",
		size = UDim2.fromOffset(156, 22),
		pos = UDim2.fromOffset(184, 6),
		alignX = Enum.TextXAlignment.Left,
		color = UiKit.Colors.Text,
		textSize = 12,
		parent = top,
	})
	eventPill = UiKit.label({
		text = "Storm in 10m",
		size = UDim2.fromOffset(156, 18),
		pos = UDim2.fromOffset(184, 30),
		alignX = Enum.TextXAlignment.Left,
		color = UiKit.Colors.Muted,
		textSize = 11,
		parent = top,
	})

	-- Horizontally scrollable nav strip so all buttons stay reachable on small phones.
	local nav = Instance.new("ScrollingFrame")
	nav.Size = UDim2.new(1, -348, 1, -8)
	nav.Position = UDim2.fromOffset(344, 4)
	nav.BackgroundTransparency = 1
	nav.BorderSizePixel = 0
	nav.CanvasSize = UDim2.new(0, 0, 0, 0)
	nav.AutomaticCanvasSize = Enum.AutomaticSize.X
	nav.ScrollingDirection = Enum.ScrollingDirection.X
	nav.ScrollBarThickness = 2
	nav.Parent = top
	local navLayout = Instance.new("UIListLayout")
	navLayout.FillDirection = Enum.FillDirection.Horizontal
	navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	navLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	navLayout.Padding = UDim.new(0, 5)
	navLayout.Parent = nav

	local function navBtn(label: string, color: Color3, cb: () -> ())
		UiKit.button({
			text = label,
			size = UDim2.fromOffset(68, 44),
			color = color,
			textColor = if color == UiKit.Colors.Amber then UiKit.Colors.DarkText else UiKit.Colors.Text,
			textSize = 11,
			radius = 8,
			parent = nav,
			onClick = cb,
		})
	end
	navBtn("HUB", UiKit.Colors.Card, function()
		setModal(nil)
		fire("hub", nil)
	end)
	navBtn("GARAGE", UiKit.Colors.Amber, function()
		setModal(nil)
		fire("garage", nil)
	end)
	navBtn("MARKET", UiKit.Colors.Card, function()
		setModal(if openModal == "market" then nil else "market")
	end)
	navBtn("DEALER", UiKit.Colors.Card, function()
		setModal(if openModal == "merchant" then nil else "merchant")
	end)
	navBtn("REFINE", UiKit.Colors.Card, function()
		setModal(if openModal == "refinery" then nil else "refinery")
	end)
	navBtn("SHOP", UiKit.Colors.Card, function()
		setModal(if openModal == "shop" then nil else "shop")
	end)
	if RunService:IsStudio() then
		navBtn("F2 TEST", UiKit.Colors.Purple, function()
			if toggleTester then
				toggleTester()
			end
		end)
	end

	-- 2. Starter Picker Overlay (H1: 1-tap straight into battle!).
	local pick = UiKit.frame({
		name = "StarterPicker",
		size = UDim2.fromScale(1, 1),
		color = UiKit.Colors.Bg,
		alpha = 0.25,
		radius = 0,
		parent = gui,
	})
	pick.ZIndex = 20
	pickOverlay = pick

	local pickBox = UiKit.frame({
		size = UDim2.new(0.92, 0, 0, 340),
		pos = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		color = UiKit.Colors.Panel,
		alpha = 0.04,
		stroke = UiKit.Colors.Amber,
		parent = pick,
	})
	local pickMax = Instance.new("UISizeConstraint")
	pickMax.MaxSize = Vector2.new(760, 360)
	pickMax.Parent = pickBox

	UiKit.label({
		text = "SCRAP TITANS",
		size = UDim2.new(1, 0, 0, 44),
		pos = UDim2.fromOffset(0, 14),
		color = UiKit.Colors.Amber,
		font = Enum.Font.GothamBlack,
		textSize = 34,
		parent = pickBox,
	})
	UiKit.label({
		text = "TAP A STARTER MECH — DEPLOY STRAIGHT INTO 4v4 BATTLE",
		size = UDim2.new(1, -24, 0, 26),
		pos = UDim2.fromOffset(12, 58),
		color = UiKit.Colors.Cyan,
		textSize = 15,
		parent = pickBox,
	})

	local cardRow = Instance.new("Frame")
	cardRow.Size = UDim2.new(1, -28, 0, 210)
	cardRow.Position = UDim2.fromOffset(14, 102)
	cardRow.BackgroundTransparency = 1
	cardRow.Parent = pickBox
	local cl = Instance.new("UIListLayout")
	cl.FillDirection = Enum.FillDirection.Horizontal
	cl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	cl.Padding = UDim.new(0, 12)
	cl.Parent = cardRow

	local starterColors = { UiKit.Colors.Amber, UiKit.Colors.Cyan, UiKit.Colors.Green }
	for i, s in BotBuilds.Starters do
		local col = starterColors[i] or UiKit.Colors.Amber
		local card = UiKit.button({
			name = "Starter_" .. s.id,
			text = "",
			size = UDim2.fromScale(0.31, 1),
			color = UiKit.Colors.Card,
			stroke = col,
			parent = cardRow,
			onClick = function()
				fire("pickStarter", { id = s.id })
			end,
		})
		UiKit.label({
			text = string.upper(s.id),
			size = UDim2.new(1, -12, 0, 34),
			pos = UDim2.fromOffset(6, 18),
			color = col,
			font = Enum.Font.GothamBlack,
			textSize = 22,
			parent = card,
		})
		UiKit.label({
			text = s.blurb,
			size = UDim2.new(1, -16, 0, 64),
			pos = UDim2.fromOffset(8, 58),
			color = UiKit.Colors.Text,
			textSize = 15,
			wrap = true,
			parent = card,
		})
		UiKit.label({
			text = `CPU {s.budget} • TAP TO FIGHT`,
			size = UDim2.new(1, -16, 0, 36),
			pos = UDim2.new(0, 8, 1, -46),
			color = UiKit.Colors.Gold,
			textSize = 14,
			parent = card,
		})
	end

	-- 3. Hub Quick-Play Dock (top-center below TopBar so it never collides with mobile thumbstick/fire!).
	local dock = UiKit.frame({
		name = "HubDock",
		size = UDim2.new(0.95, 0, 0, 72),
		pos = UDim2.new(0.5, 0, 0, 68),
		anchor = Vector2.new(0.5, 0),
		color = UiKit.Colors.Bg,
		alpha = 0.14,
		stroke = UiKit.Colors.Border,
		parent = gui,
	})
	local dockMax = Instance.new("UISizeConstraint")
	dockMax.MaxSize = Vector2.new(560, 72)
	dockMax.Parent = dock
	dock.Visible = false
	dock.ZIndex = 9
	hubDock = dock
	local dl = Instance.new("UIListLayout")
	dl.FillDirection = Enum.FillDirection.Horizontal
	dl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	dl.VerticalAlignment = Enum.VerticalAlignment.Center
	dl.Padding = UDim.new(0, 6)
	dl.Parent = dock

	UiKit.button({
		text = "BATTLE\n4v4",
		size = UDim2.new(0.21, 0, 0, 58),
		color = UiKit.Colors.Green,
		textColor = UiKit.Colors.DarkText,
		textSize = 15,
		parent = dock,
		onClick = function()
			fire("battle", nil)
		end,
	})
	raidHubBtn = UiKit.button({
		text = "RAID\n(Rank 4)",
		size = UDim2.new(0.19, 0, 0, 58),
		color = UiKit.Colors.Panel,
		textColor = UiKit.Colors.Muted,
		textSize = 13,
		parent = dock,
		onClick = function()
			fire("raid", nil)
		end,
	})
	UiKit.button({
		text = "GARAGE\nBUILD",
		size = UDim2.new(0.19, 0, 0, 58),
		color = UiKit.Colors.Amber,
		textColor = UiKit.Colors.DarkText,
		textSize = 14,
		parent = dock,
		onClick = function()
			fire("garage", nil)
		end,
	})
	UiKit.button({
		text = "TEST\nRANGE",
		size = UDim2.new(0.18, 0, 0, 58),
		color = UiKit.Colors.Cyan,
		textColor = UiKit.Colors.DarkText,
		textSize = 13,
		parent = dock,
		onClick = function()
			fire("range", nil)
		end,
	})
	cpuHubBtn = UiKit.button({
		text = "+CPU\n(220s)",
		size = UDim2.new(0.18, 0, 0, 58),
		color = UiKit.Colors.Purple,
		textSize = 13,
		parent = dock,
		onClick = function()
			fire("upgradeCpu", nil)
		end,
	})

	rentalChip = UiKit.button({
		name = "RentalChip",
		text = "RENTAL",
		size = UDim2.fromOffset(230, 32),
		pos = UDim2.new(0.5, 0, 0, 144),
		anchor = Vector2.new(0.5, 0),
		color = UiKit.Colors.Cyan,
		textColor = UiKit.Colors.DarkText,
		textSize = 12,
		parent = gui,
		onClick = function()
			fire("toggleRental", nil)
		end,
	})
	if rentalChip then
		rentalChip.Visible = false
		rentalChip.ZIndex = 9
	end

	-- 4. Combat top scoreboard / boss bar.
	local cTop = UiKit.frame({
		name = "CombatTop",
		size = UDim2.new(0.92, 0, 0, 68),
		pos = UDim2.new(0.5, 0, 0, 68),
		anchor = Vector2.new(0.5, 0),
		color = UiKit.Colors.Bg,
		alpha = 0.16,
		stroke = UiKit.Colors.Border,
		parent = gui,
	})
	local cTopMax = Instance.new("UISizeConstraint")
	cTopMax.MaxSize = Vector2.new(520, 68)
	cTopMax.Parent = cTop
	cTop.Visible = false
	cTop.ZIndex = 9
	combatTop = cTop

	combatTitle = UiKit.label({
		text = "BLUE 0 — 0 RED",
		size = UDim2.new(1, -100, 0, 26),
		pos = UDim2.fromOffset(10, 6),
		color = UiKit.Colors.Amber,
		textSize = 16,
		parent = cTop,
	})
	combatSub = UiKit.label({
		text = "Time 02:30",
		size = UDim2.new(1, -100, 0, 20),
		pos = UDim2.fromOffset(10, 32),
		color = UiKit.Colors.Muted,
		textSize = 13,
		parent = cTop,
	})
	combatBarBg = UiKit.frame({
		size = UDim2.new(1, -110, 0, 8),
		pos = UDim2.fromOffset(10, 54),
		color = UiKit.Colors.Card,
		radius = 4,
		parent = cTop,
	})
	if combatBarBg then
		combatBarBg.Visible = false
		combatBarFill = UiKit.frame({
			size = UDim2.fromScale(1, 1),
			color = UiKit.Colors.Red,
			alpha = 0,
			radius = 4,
			parent = combatBarBg,
		})
	end
	exitCombatBtn = UiKit.button({
		text = "HUB",
		size = UDim2.fromOffset(80, 48),
		pos = UDim2.new(1, -88, 0, 10),
		color = UiKit.Colors.Card,
		textSize = 14,
		parent = cTop,
		onClick = function()
			if mode == "range" then
				fire("garage", nil)
			else
				fire("hub", nil)
			end
		end,
	})

	respawnBanner = UiKit.label({
		text = "REDEPLOYING...",
		size = UDim2.fromOffset(420, 46),
		pos = UDim2.fromScale(0.5, 0.32),
		anchor = Vector2.new(0.5, 0.5),
		color = UiKit.Colors.Red,
		font = Enum.Font.GothamBlack,
		textSize = 24,
		parent = gui,
	})
	if respawnBanner then
		respawnBanner.Visible = false
		respawnBanner.ZIndex = 12
	end

	-- 5. Bottom-center mech telemetry strip (stays clear of mobile thumb controls).
	local tBar = UiKit.frame({
		name = "Telemetry",
		size = UDim2.new(0.46, 0, 0, 44),
		pos = UDim2.new(0.5, 0, 1, -50),
		anchor = Vector2.new(0.5, 0),
		color = UiKit.Colors.Bg,
		alpha = 0.16,
		stroke = UiKit.Colors.Border,
		parent = gui,
	})
	local tBarMax = Instance.new("UISizeConstraint")
	tBarMax.MinSize = Vector2.new(260, 44)
	tBarMax.MaxSize = Vector2.new(470, 44)
	tBarMax.Parent = tBar
	tBar.Visible = false
	tBar.ZIndex = 8
	telemetryBar = tBar

	local hpBg = UiKit.frame({
		size = UDim2.new(1, -20, 0, 8),
		pos = UDim2.fromOffset(10, 8),
		color = UiKit.Colors.Card,
		radius = 4,
		parent = tBar,
	})
	telemetryHpFill = UiKit.frame({
		size = UDim2.fromScale(1, 1),
		color = UiKit.Colors.Green,
		alpha = 0,
		radius = 4,
		parent = hpBg,
	})
	telemetryText = UiKit.label({
		text = "HP 100% • Blocks 30 • Weapons 4 • Drive WHEEL",
		size = UDim2.new(1, -16, 0, 22),
		pos = UDim2.fromOffset(8, 18),
		color = UiKit.Colors.Text,
		textSize = 13,
		parent = tBar,
	})

	-- 6. Results overlay.
	local res = UiKit.frame({
		name = "ResultsOverlay",
		size = UDim2.fromScale(1, 1),
		color = UiKit.Colors.Bg,
		alpha = 0.35,
		radius = 0,
		parent = gui,
	})
	res.Visible = false
	res.ZIndex = 18
	resultsOverlay = res

	local resBox = UiKit.frame({
		size = UDim2.new(0.9, 0, 0, 390),
		pos = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		color = UiKit.Colors.Panel,
		alpha = 0.04,
		stroke = UiKit.Colors.Amber,
		parent = res,
	})
	local rMax = Instance.new("UISizeConstraint")
	rMax.MaxSize = Vector2.new(540, 420)
	rMax.Parent = resBox
	UiKit.pad(resBox, 16, 18)
	local rList = Instance.new("UIListLayout")
	rList.Padding = UDim.new(0, 10)
	rList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rList.Parent = resBox
	resultsBody = resBox

	-- 7. Shared modal container (Market / Merchant / Refinery / Shop).
	local mb = UiKit.frame({
		name = "ModalBackdrop",
		size = UDim2.fromScale(1, 1),
		color = Color3.new(0, 0, 0),
		alpha = 0.45,
		radius = 0,
		parent = gui,
	})
	mb.Visible = false
	mb.ZIndex = 16
	modalBackdrop = mb

	local mBox = UiKit.frame({
		size = UDim2.fromScale(0.92, 0.74),
		pos = UDim2.fromScale(0.5, 0.52),
		anchor = Vector2.new(0.5, 0.5),
		color = UiKit.Colors.Panel,
		alpha = 0.04,
		stroke = UiKit.Colors.Amber,
		parent = mb,
	})
	local mMax = Instance.new("UISizeConstraint")
	mMax.MaxSize = Vector2.new(700, 520)
	mMax.Parent = mBox

	modalTitle = UiKit.label({
		text = "MODAL",
		size = UDim2.new(1, -90, 0, 44),
		pos = UDim2.fromOffset(14, 6),
		alignX = Enum.TextXAlignment.Left,
		color = UiKit.Colors.Amber,
		textSize = 17,
		parent = mBox,
	})
	UiKit.button({
		text = "CLOSE",
		size = UDim2.fromOffset(76, 40),
		pos = UDim2.new(1, -86, 0, 8),
		color = UiKit.Colors.Red,
		textSize = 13,
		parent = mBox,
		onClick = function()
			setModal(nil)
		end,
	})

	local mScroll = Instance.new("ScrollingFrame")
	mScroll.Size = UDim2.new(1, -24, 1, -64)
	mScroll.Position = UDim2.fromOffset(12, 54)
	mScroll.BackgroundTransparency = 1
	mScroll.BorderSizePixel = 0
	mScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	mScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	mScroll.ScrollBarThickness = 6
	mScroll.Parent = mBox
	local msList = Instance.new("UIListLayout")
	msList.Padding = UDim.new(0, 8)
	msList.Parent = mScroll
	modalScroll = mScroll

	-- 8. Welcome-back overlay.
	local wo = UiKit.frame({
		name = "WelcomeBack",
		size = UDim2.fromScale(1, 1),
		color = Color3.new(0, 0, 0),
		alpha = 0.5,
		radius = 0,
		parent = gui,
	})
	wo.Visible = false
	wo.ZIndex = 22
	welcomeOverlay = wo

	local wBox = UiKit.frame({
		size = UDim2.fromOffset(480, 260),
		pos = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		color = UiKit.Colors.Panel,
		stroke = UiKit.Colors.Gold,
		parent = wo,
	})
	UiKit.label({
		text = "WELCOME BACK, PILOT!",
		size = UDim2.new(1, -24, 0, 38),
		pos = UDim2.fromOffset(12, 12),
		color = UiKit.Colors.Gold,
		font = Enum.Font.GothamBlack,
		textSize = 22,
		parent = wBox,
	})
	welcomeText = UiKit.label({
		text = "",
		size = UDim2.new(1, -28, 0, 120),
		pos = UDim2.fromOffset(14, 56),
		color = UiKit.Colors.Text,
		textSize = 15,
		wrap = true,
		parent = wBox,
	})
	UiKit.button({
		text = "LET'S ROLL!",
		size = UDim2.fromOffset(180, 56),
		pos = UDim2.new(0.5, 0, 1, -68),
		anchor = Vector2.new(0.5, 0),
		color = UiKit.Colors.Green,
		textColor = UiKit.Colors.DarkText,
		textSize = 16,
		parent = wBox,
		onClick = function()
			wo.Visible = false
		end,
	})

	-- 9. Toast notification stack.
	local ts = Instance.new("Frame")
	ts.Name = "Toasts"
	ts.Size = UDim2.fromOffset(520, 180)
	ts.Position = UDim2.new(0.5, 0, 0, 144)
	ts.AnchorPoint = Vector2.new(0.5, 0)
	ts.BackgroundTransparency = 1
	ts.ZIndex = 25
	ts.Parent = gui
	local tLayout = Instance.new("UIListLayout")
	tLayout.Padding = UDim.new(0, 6)
	tLayout.Parent = ts
	toastStack = ts
end

return HudUI
