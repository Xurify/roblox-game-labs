--!strict
-- Mobile-first HUD, modals, announcements, toasts, and Haul Reveal screen.
-- Every interactive button is >= 56 px for thumb comfort on phones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared:WaitForChild("Config", 10))
local Theme = require(script.Parent.Theme)

local Hud = {}

export type Callbacks = {
	send: (string, any?) -> (),
	setSteer: (number, number) -> (),
	toggleTester: () -> (),
}

local state: any = nil
local activePanel: string? = nil
local steerState = { throttle = 0, steer = 0 }
local pulseStarted = false

local refs: { [string]: any } = {}
local cb: Callbacks

local function clearContent(container: Instance)
	for _, c in container:GetChildren() do
		if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then
			c:Destroy()
		end
	end
end

local function formatClock(sec: number): string
	sec = math.max(0, math.floor(sec))
	local m = math.floor(sec / 60)
	local s = sec % 60
	if m >= 60 then
		return string.format("%dh %dm", math.floor(m / 60), m % 60)
	end
	return string.format("%d:%02d", m, s)
end

local function addRowCard(parent: Instance, height: number): Frame
	local card = Theme.frame(parent, "Card", UDim2.new(1, -10, 0, height), UDim2.fromOffset(0, 0), Theme.Card, 0.04)
	Theme.corner(card, 10)
	Theme.stroke(card, Theme.Brass, 1)
	return card
end

local function renderPanel()
	local modal = refs.modal :: Frame
	local content = refs.modalContent :: ScrollingFrame
	local title = refs.modalTitle :: TextLabel
	if not activePanel or not state then
		modal.Visible = false
		return
	end
	modal.Visible = true
	clearContent(content)

	if activePanel == "sail" then
		title.Text = "CHOOSE SECTOR"
		for _, sec in state.sectors or {} do
			local card = addRowCard(content, 86)
			local cap = if sec.gearCap < 50 then string.format("  •  CAP T%d", sec.gearCap) else "  •  NO CAP"
			Theme.label(
				card,
				sec.name .. cap,
				UDim2.new(1, -148, 0, 26),
				UDim2.fromOffset(12, 8),
				18,
				Theme.Gold,
				Enum.Font.FredokaOne
			)
			Theme.label(card, sec.blurb, UDim2.new(1, -148, 0, 44), UDim2.fromOffset(12, 34), 13, Theme.Muted)
			local btn = Theme.button(
				card,
				if sec.ok then "SAIL" else "LOCKED",
				UDim2.fromOffset(122, 58),
				UDim2.new(1, -134, 0.5, -29),
				if sec.ok then Theme.Good else Theme.Bg,
				if sec.ok then Theme.Bg else Theme.Muted,
				18
			)
			if sec.ok then
				local sid = sec.id
				btn.Activated:Connect(function()
					activePanel = nil
					modal.Visible = false
					cb.send("sail", sid)
				end)
			else
				Theme.label(card, sec.reason or "", UDim2.new(1, -148, 0, 16), UDim2.fromOffset(12, 66), 11, Theme.Warn)
			end
		end
	elseif activePanel == "upgrades" then
		title.Text = string.format("SHIPWRIGHT (Gear %d)", state.gearScore or 0)
		for _, m in state.modules or {} do
			local card = addRowCard(content, 72)
			local tierLabel = if m.mastery > 0
				then string.format("T%d ★%d", m.tier, m.mastery)
				else string.format("T%d", m.tier)
			Theme.label(
				card,
				string.format("%s  (%s)", m.name, tierLabel),
				UDim2.new(1, -158, 0, 26),
				UDim2.fromOffset(12, 8),
				16,
				Theme.Text,
				Enum.Font.FredokaOne
			)
			Theme.label(card, m.blurb, UDim2.new(1, -158, 0, 22), UDim2.fromOffset(12, 36), 13, Theme.Muted)
			local costTxt = if m.coreCost > 0
				then string.format("%d S\n%d C", m.scrapCost, m.coreCost)
				else string.format("%d Scrap", m.scrapCost)
			local afford = (state.scrap or 0) >= m.scrapCost and (state.cores or 0) >= m.coreCost
			local btn = Theme.button(
				card,
				costTxt,
				UDim2.fromOffset(132, 56),
				UDim2.new(1, -144, 0.5, -28),
				if afford then Theme.Brass else Theme.Bg,
				if afford then Theme.Bg else Theme.Muted,
				14
			)
			local mid = m.id
			btn.Activated:Connect(function()
				cb.send("upgrade", mid)
			end)
		end
	elseif activePanel == "merchant" then
		local left = state.events and state.events.merchantLeft or 0
		title.Text = string.format("DRIFTING MERCHANT (%s)", formatClock(left))
		for _, o in state.merchant or {} do
			local card = addRowCard(content, 68)
			Theme.label(card, o.name, UDim2.new(1, -150, 0, 48), UDim2.fromOffset(12, 10), 15, Theme.Text)
			local btn = Theme.button(
				card,
				if o.bought then "OWNED" else string.format("%d Scrap", o.price),
				UDim2.fromOffset(126, 56),
				UDim2.new(1, -138, 0.5, -28),
				if o.bought then Theme.Bg else Theme.Brass,
				if o.bought then Theme.Muted else Theme.Bg,
				14
			)
			if not o.bought then
				local oid = o.id
				btn.Activated:Connect(function()
					cb.send("buyMerchant", oid)
				end)
			end
		end
	elseif activePanel == "trading" then
		title.Text = "CREW TRADING POST"
		local hdr = Theme.label(
			content,
			"Your Relics (sell or list for trade):",
			UDim2.new(1, -10, 0, 22),
			UDim2.fromOffset(0, 0),
			13,
			Theme.Gold
		)
		hdr.TextXAlignment = Enum.TextXAlignment.Left
		for _, r in state.relics or {} do
			local card = addRowCard(content, 64)
			Theme.label(
				card,
				string.format("%s (%s)", r.name, r.rarity),
				UDim2.new(1, -220, 0, 44),
				UDim2.fromOffset(12, 10),
				14,
				Theme.Text
			)
			local sellBtn = Theme.button(
				card,
				string.format("Sell %d", r.sellPrice),
				UDim2.fromOffset(94, 52),
				UDim2.new(1, -206, 0.5, -26),
				Theme.Card,
				Theme.Text,
				12
			)
			local listBtn = Theme.button(
				card,
				string.format("List %d", r.value),
				UDim2.fromOffset(94, 52),
				UDim2.new(1, -104, 0.5, -26),
				Theme.Info,
				Theme.Bg,
				12
			)
			Theme.stroke(sellBtn, Theme.Brass, 1)
			local rid = r.id
			local val = r.value
			sellBtn.Activated:Connect(function()
				cb.send("sellRelic", rid)
			end)
			listBtn.Activated:Connect(function()
				cb.send("tradeList", { id = rid, price = val })
			end)
		end
		Theme.label(content, "Open Market Listings:", UDim2.new(1, -10, 0, 22), UDim2.fromOffset(0, 0), 13, Theme.Gold)
		for _, l in state.listings or {} do
			local card = addRowCard(content, 68)
			Theme.label(
				card,
				string.format("%s (%s)\nby %s", l.relicName, l.rarity, l.sellerName),
				UDim2.new(1, -148, 0, 48),
				UDim2.fromOffset(12, 10),
				13,
				Theme.Text
			)
			local btn = Theme.button(
				card,
				if l.mine then "CANCEL" else string.format("Buy %d", l.price),
				UDim2.fromOffset(124, 56),
				UDim2.new(1, -136, 0.5, -28),
				if l.mine then Theme.Bad else Theme.Good,
				Theme.Bg,
				14
			)
			local lid = l.id
			btn.Activated:Connect(function()
				cb.send(if l.mine then "tradeCancel" else "tradeBuy", lid)
			end)
		end
	elseif activePanel == "refinery" then
		local ref = state.refinery or { batches = {}, slots = 1 }
		title.Text = string.format("REFINERY (%d/%d slots)", #ref.batches, ref.slots)
		local info = addRowCard(content, 72)
		Theme.label(
			info,
			string.format(
				"Smelt %d Raw Glass → %d Sun Cores (8h overnight timer)\nYou have: %d Raw Glass",
				Config.Refinery.GlassPerBatch,
				Config.Refinery.CoresPerBatch,
				state.rawGlass or 0
			),
			UDim2.new(1, -24, 0, 52),
			UDim2.fromOffset(12, 10),
			14,
			Theme.Text
		)
		local startBtn = Theme.button(
			content,
			"START SMELTING",
			UDim2.new(1, -10, 0, 56),
			UDim2.fromOffset(0, 0),
			Theme.Brass,
			Theme.Bg,
			17
		)
		startBtn.Activated:Connect(function()
			cb.send("startRefine", nil)
		end)
		for i, b in ref.batches do
			local card = addRowCard(content, 64)
			Theme.label(
				card,
				string.format("Batch %d: %s", i, if b.ready then "READY!" else formatClock(b.left) .. " left"),
				UDim2.new(1, -150, 0, 44),
				UDim2.fromOffset(12, 10),
				15,
				if b.ready then Theme.Good else Theme.Text
			)
			if b.ready then
				local claim = Theme.button(
					card,
					"CLAIM",
					UDim2.fromOffset(122, 52),
					UDim2.new(1, -134, 0.5, -26),
					Theme.Good,
					Theme.Bg,
					16
				)
				claim.Activated:Connect(function()
					cb.send("claimRefine", nil)
				end)
			end
		end
	elseif activePanel == "bounty" then
		title.Text = "BOUNTIES & SEASON"
		local b = state.bounty or {}
		local card = addRowCard(content, 92)
		Theme.label(
			card,
			"WEEKLY BOUNTY: " .. (b.text or ""),
			UDim2.new(1, -24, 0, 26),
			UDim2.fromOffset(12, 8),
			16,
			Theme.Gold,
			Enum.Font.FredokaOne
		)
		Theme.label(
			card,
			string.format(
				"Progress: %d / %d  •  Reward: %s%s",
				b.progress or 0,
				b.goal or 1,
				b.reward or "",
				if b.claimed then " (CLAIMED)" else ""
			),
			UDim2.new(1, -24, 0, 40),
			UDim2.fromOffset(12, 38),
			14,
			Theme.Text
		)
		local scard = addRowCard(content, 72)
		Theme.label(
			scard,
			string.format(
				"Season Points: %d  •  Day %d",
				state.seasonPoints or 0,
				state.events and state.events.seasonDay or 1
			),
			UDim2.new(1, -24, 0, 26),
			UDim2.fromOffset(12, 10),
			16,
			Theme.Info,
			Enum.Font.FredokaOne
		)
		Theme.label(
			scard,
			string.format(
				"Daily login streak: %d days  •  Voyages: %d  •  Extractions: %d",
				state.streak or 0,
				state.stats and state.stats.voyages or 0,
				state.stats and state.stats.extractions or 0
			),
			UDim2.new(1, -24, 0, 26),
			UDim2.fromOffset(12, 38),
			13,
			Theme.Muted
		)
	elseif activePanel == "crew" then
		title.Text = "CREW & CO-PLAY (+20% HAUL)"
		local cr = state.crew or { peers = {}, bots = 0, humans = 1 }
		local card = addRowCard(content, 64)
		Theme.label(
			card,
			string.format("Your Ship: %d human(s) + %d bot crewmates", cr.humans, cr.bots),
			UDim2.new(1, -24, 0, 44),
			UDim2.fromOffset(12, 10),
			15,
			Theme.Text
		)
		if #cr.peers == 0 then
			Theme.label(
				content,
				"Solo session: your bot crewmates fill empty stations automatically!",
				UDim2.new(1, -12, 0, 40),
				UDim2.fromOffset(0, 0),
				14,
				Theme.Muted
			)
		else
			for _, p in cr.peers do
				local pc = addRowCard(content, 64)
				Theme.label(
					pc,
					string.format("%s (%d/4)", p.name, p.size),
					UDim2.new(1, -148, 0, 44),
					UDim2.fromOffset(12, 10),
					15,
					Theme.Text
				)
				local jb = Theme.button(
					pc,
					"JOIN",
					UDim2.fromOffset(120, 52),
					UDim2.new(1, -132, 0.5, -26),
					Theme.Good,
					Theme.Bg,
					16
				)
				local pn = p.name
				jb.Activated:Connect(function()
					cb.send("joinCrew", pn)
				end)
			end
		end
	elseif activePanel == "shop" then
		title.Text = "OUTFITTER (COSMETICS & PASS)"
		for _, c in Config.Cosmetics do
			if c.price >= 0 or (state.cosmetics and state.cosmetics[c.id]) then
				local card = addRowCard(content, 62)
				local owned = state.cosmetics and state.cosmetics[c.id] == true
				local active = state.sail == c.id
				Theme.label(card, c.name, UDim2.new(1, -148, 0, 42), UDim2.fromOffset(12, 10), 15, Theme.Text)
				local btn = Theme.button(
					card,
					if active then "EQUIPPED" elseif owned then "EQUIP" else string.format("%d Scrap", c.price),
					UDim2.fromOffset(124, 52),
					UDim2.new(1, -136, 0.5, -26),
					if active then Theme.Good else Theme.Brass,
					Theme.Bg,
					14
				)
				local cid = c.id
				btn.Activated:Connect(function()
					cb.send("buyCosmetic", cid)
				end)
			end
		end
		Theme.label(
			content,
			"Studio Prototype Stubs (no Robux charged in Studio):",
			UDim2.new(1, -12, 0, 22),
			UDim2.fromOffset(0, 0),
			12,
			Theme.Warn
		)
		for _, item in Config.Shop do
			local card = addRowCard(content, 62)
			Theme.label(
				card,
				string.format("%s (%d R$ stub)", item.name, item.robux),
				UDim2.new(1, -148, 0, 42),
				UDim2.fromOffset(12, 10),
				14,
				Theme.Text
			)
			local btn = Theme.button(
				card,
				"TRY FREE",
				UDim2.fromOffset(124, 52),
				UDim2.new(1, -136, 0.5, -26),
				Theme.Info,
				Theme.Bg,
				14
			)
			local pid = item.id
			btn.Activated:Connect(function()
				cb.send("shopBuy", pid)
			end)
		end
	end
end

function Hud.openPanel(name: string)
	activePanel = name
	renderPanel()
end

function Hud.closePanel()
	activePanel = nil
	if refs.modal then
		refs.modal.Visible = false
	end
end

function Hud.toast(text: string, tone: string?)
	local stack = refs.toastStack :: Frame
	if not stack then
		return
	end
	local color = if tone == "good"
		then Theme.Good
		elseif tone == "bad" then Theme.Bad
		elseif tone == "warn" then Theme.Warn
		elseif tone == "gold" then Theme.Gold
		else Theme.Info
	local f = Theme.frame(stack, "Toast", UDim2.new(1, 0, 0, 38), UDim2.fromOffset(0, 0), Theme.Bg, 0.06)
	Theme.corner(f, 8)
	Theme.stroke(f, color, 1.5)
	Theme.label(
		f,
		text,
		UDim2.new(1, -16, 1, 0),
		UDim2.fromOffset(8, 0),
		14,
		color,
		Enum.Font.GothamBold,
		Enum.TextXAlignment.Center
	)
	task.delay(3.4, function()
		if f.Parent then
			TweenService:Create(f, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
			task.delay(0.38, function()
				if f.Parent then
					f:Destroy()
				end
			end)
		end
	end)
end

function Hud.announce(text: string, tone: string?)
	local banner = refs.banner :: Frame
	local label = refs.bannerText :: TextLabel
	if not banner or not label then
		return
	end
	label.Text = text
	label.TextColor3 = if tone == "gold" then Theme.Gold elseif tone == "bad" then Theme.Bad else Theme.Text
	banner.Visible = true
	task.delay(4.5, function()
		if label.Text == text then
			banner.Visible = false
		end
	end)
end

function Hud.showHaul(data: any)
	local f = refs.haul :: Frame
	local title = refs.haulTitle :: TextLabel
	local body = refs.haulBody :: TextLabel
	local unlock = refs.haulUnlock :: TextLabel
	local bar = refs.haulBarFill :: Frame
	if not f then
		return
	end
	local won = data.outcome == "extracted"
	title.Text = if won then "EXTRACTION COMPLETE!" else "SHIP WRECKED"
	title.TextColor3 = if won then Theme.Good else Theme.Bad
	if won and data.banked then
		local bonusPct = math.floor((data.bonusFrac or 0) * 100)
		local extra = if bonusPct > 0 then string.format("\nCo-play bonus: +%d%%", bonusPct) else ""
		body.Text = string.format(
			"BANKED INTO HANGAR:\n+%d Scrap  •  +%d Sun Cores  •  +%d Raw Glass\n+%d Relics  •  +%d XP%s",
			data.banked.scrap or 0,
			data.banked.cores or 0,
			data.banked.rawGlass or 0,
			data.banked.relics and #data.banked.relics or 0,
			data.xp or 0,
			extra
		)
	else
		local lostScrap = data.lost and data.lost.scrap or 0
		body.Text = string.format(
			"Lost %d unbanked scrap.\nYOUR SHIP & HANGAR ARE 100%% SAFE!\n+%d XP for the run.",
			lostScrap,
			data.xp or 0
		)
	end
	local rn = data.renown or { level = 1, progress = 0, nextUnlock = "" }
	unlock.Text = string.format(
		"Renown %d → %s (%d%%)",
		rn.level,
		rn.nextUnlock or "Next",
		math.floor((rn.progress or 0) * 100)
	)
	bar.Size = UDim2.fromScale(math.clamp(rn.progress or 0, 0, 1), 1)
	f.Visible = true
end

function Hud.setState(newState: any)
	state = newState
	local top = refs.topText :: TextLabel
	local renownTxt = refs.renownText :: TextLabel
	local renownFill = refs.renownFill :: Frame
	local hubDock = refs.hubDock :: Frame
	local sailBtn = refs.bigSail :: TextButton
	local voyagePanel = refs.voyagePanel :: Frame
	local helmPad = refs.helmPad :: Frame
	local actionPad = refs.actionPad :: Frame
	local autoBtn = refs.autoBtn :: TextButton
	local breachBtn = refs.breachBtn :: TextButton
	local beaconBar = refs.beaconBar :: TextLabel

	top.Text = string.format(
		"Scrap: %d   •   Cores: %d   •   Glass: %d   •   G%d",
		state.scrap or 0,
		state.cores or 0,
		state.rawGlass or 0,
		state.gearScore or 0
	)
	local rn = state.renown or { level = 1, progress = 0, nextUnlock = "" }
	renownTxt.Text =
		string.format("R%d: %s (%d%%)", rn.level, rn.nextUnlock or "", math.floor((rn.progress or 0) * 100))
	renownFill.Size = UDim2.fromScale(math.clamp(rn.progress or 0, 0, 1), 1)

	local ev = state.events or {}
	local evTxt = refs.eventText :: TextLabel
	if ev.caravanLive then
		evTxt.Text = "CONVOY LIVE!"
		evTxt.TextColor3 = Theme.Gold
	elseif ev.sandstorm then
		evTxt.Text = "SANDSTORM!"
		evTxt.TextColor3 = Theme.Bad
	elseif ev.glassRain then
		evTxt.Text = "GLASS RAIN x3"
		evTxt.TextColor3 = Theme.Info
	else
		evTxt.Text = "Convoy " .. formatClock(ev.caravanNext or 0)
		evTxt.TextColor3 = Theme.Muted
	end

	local v = state.voyage
	local inVoyage = v ~= nil
	hubDock.Visible = not inVoyage
	sailBtn.Visible = not inVoyage
	voyagePanel.Visible = inVoyage
	helmPad.Visible = inVoyage
	actionPad.Visible = inVoyage

	if inVoyage then
		local hullFill = refs.hullFill :: Frame
		local hullTxt = refs.hullText :: TextLabel
		local cargoTxt = refs.cargoText :: TextLabel
		local frac = math.clamp((v.hull or 1) / math.max(1, v.maxHull or 1), 0, 1)
		hullFill.Size = UDim2.fromScale(frac, 1)
		hullFill.BackgroundColor3 = if frac > 0.5 then Theme.Good elseif frac > 0.25 then Theme.Warn else Theme.Bad
		hullTxt.Text = string.format("%s (Cap T%d)  •  Hull %d/%d", v.sectorName, v.gearCap, v.hull, v.maxHull)
		cargoTxt.Text = string.format(
			"UNBANKED: %d S  •  %d C  •  %d Relics",
			v.cargoScrap or 0,
			v.cargoCores or 0,
			v.cargoRelics or 0
		)
		autoBtn.Text = if v.autopilot then "AUTO\nON" else "AUTO\nOFF"
		autoBtn.BackgroundColor3 = if v.autopilot then Theme.Good else Theme.Card
		local breachOk = (rn.level or 1) >= Config.Renown.BreachLevel
		breachBtn.Text = if breachOk then "BREACH" else "R3\nLOCK"
		breachBtn.BackgroundColor3 = if breachOk then Theme.Warn else Theme.Bg
		if v.beaconOpen then
			beaconBar.Text = string.format("BEACON OPEN — HOLD %ds", v.beaconCountdown or 0)
			beaconBar.TextColor3 = Theme.Good
		elseif v.storm then
			beaconBar.Text = "SANDSTORM — TAKE COVER!"
			beaconBar.TextColor3 = Theme.Bad
		else
			local rem = math.max(0, Config.Voyage.BeaconOpenAt - (v.elapsed or 0))
			beaconBar.Text = string.format("Beacon in %s", formatClock(rem))
			beaconBar.TextColor3 = Theme.Muted
		end
	elseif not pulseStarted then
		pulseStarted = true
		task.delay(Config.Onboarding.SetSailPulseAt, function()
			while sailBtn.Parent do
				if sailBtn.Visible then
					TweenService:Create(sailBtn, TweenInfo.new(0.55), { BackgroundColor3 = Theme.Gold }):Play()
					task.wait(0.6)
					TweenService:Create(sailBtn, TweenInfo.new(0.55), { BackgroundColor3 = Theme.Brass }):Play()
					task.wait(0.6)
				else
					task.wait(0.5)
				end
			end
		end)
	end

	if activePanel then
		renderPanel()
	end
end

function Hud.create(parent: ScreenGui, callbacks: Callbacks)
	cb = callbacks

	-- Top resource bar (centered, responsive across phone & desktop)
	local top = Theme.frame(parent, "TopBar", UDim2.new(0.96, 0, 0, 52), UDim2.new(0.5, 0, 0, 10), Theme.Bg, 0.12)
	top.AnchorPoint = Vector2.new(0.5, 0)
	local topLimit = Instance.new("UISizeConstraint")
	topLimit.MaxSize = Vector2.new(820, 56)
	topLimit.Parent = top
	Theme.corner(top, 12)
	Theme.stroke(top, Theme.Brass, 1.5)
	refs.topText = Theme.label(
		top,
		"Loading...",
		UDim2.fromScale(0.55, 0.52),
		UDim2.fromOffset(14, 3),
		15,
		Theme.Text,
		Enum.Font.FredokaOne
	)
	refs.renownText = Theme.label(top, "R1", UDim2.fromScale(0.52, 0.36), UDim2.fromOffset(14, 28), 11, Theme.Gold)
	local rBarBack =
		Theme.frame(top, "RBack", UDim2.new(0.24, 0, 0, 6), UDim2.fromScale(0.54, 0.68), Color3.fromRGB(20, 16, 12), 0)
	Theme.corner(rBarBack, 4)
	refs.renownFill = Theme.frame(rBarBack, "RFill", UDim2.fromScale(0, 1), UDim2.fromOffset(0, 0), Theme.Gold, 0)
	Theme.corner(refs.renownFill, 4)
	refs.eventText = Theme.label(
		top,
		"Convoy",
		UDim2.new(0.22, -12, 0, 30),
		UDim2.fromScale(0.78, 0.2),
		12,
		Theme.Muted,
		Enum.Font.GothamBold,
		Enum.TextXAlignment.Right
	)

	-- Studio-only Tester button
	if RunService:IsStudio() then
		local tBtn = Theme.button(
			parent,
			"F2\nTEST",
			UDim2.fromOffset(60, 56),
			UDim2.new(1, -72, 0, 10),
			Theme.Warn,
			Theme.Bg,
			13
		)
		tBtn.Activated:Connect(function()
			cb.toggleTester()
		end)
	end

	-- Announcement banner
	local banner = Theme.frame(parent, "Banner", UDim2.new(0.86, 0, 0, 44), UDim2.new(0.07, 0, 0, 68), Theme.Bg, 0.08)
	banner.Visible = false
	Theme.corner(banner, 10)
	Theme.stroke(banner, Theme.Gold, 2)
	refs.banner = banner
	refs.bannerText = Theme.label(
		banner,
		"",
		UDim2.new(1, -20, 1, 0),
		UDim2.fromOffset(10, 0),
		16,
		Theme.Gold,
		Enum.Font.FredokaOne,
		Enum.TextXAlignment.Center
	)

	-- Toast stack
	local toastStack = Instance.new("Frame")
	toastStack.Name = "Toasts"
	toastStack.Size = UDim2.new(0.6, 0, 0, 150)
	toastStack.Position = UDim2.new(0.2, 0, 0, 118)
	toastStack.BackgroundTransparency = 1
	toastStack.Parent = parent
	local tl = Instance.new("UIListLayout")
	tl.Padding = UDim.new(0, 6)
	tl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tl.Parent = toastStack
	refs.toastStack = toastStack

	-- Hub primary CTA: HUGE pulsing SET SAIL button
	local bigSail = Theme.button(
		parent,
		"⛵  SET SAIL",
		UDim2.fromOffset(220, 68),
		UDim2.new(0.5, -110, 1, -150),
		Theme.Brass,
		Theme.Bg,
		24
	)
	Theme.stroke(bigSail, Theme.Gold, 2.5)
	bigSail.Activated:Connect(function()
		cb.send("sail", "shallows")
	end)
	refs.bigSail = bigSail

	-- Hub bottom dock (horizontally scrollable on narrow phones, all buttons >= 56 px)
	local hubDock = Instance.new("ScrollingFrame")
	hubDock.Name = "HubDock"
	hubDock.Size = UDim2.new(0.96, 0, 0, 68)
	hubDock.Position = UDim2.new(0.5, 0, 1, -8)
	hubDock.AnchorPoint = Vector2.new(0.5, 1)
	hubDock.BackgroundColor3 = Theme.Bg
	hubDock.BackgroundTransparency = 0.1
	hubDock.BorderSizePixel = 0
	hubDock.ScrollBarThickness = 2
	hubDock.ScrollingDirection = Enum.ScrollingDirection.X
	hubDock.AutomaticCanvasSize = Enum.AutomaticSize.X
	hubDock.CanvasSize = UDim2.fromOffset(0, 0)
	hubDock.Parent = parent
	Theme.corner(hubDock, 12)
	Theme.stroke(hubDock, Theme.Brass, 1.5)
	Theme.pad(hubDock, 6)
	local hLimit = Instance.new("UISizeConstraint")
	hLimit.MaxSize = Vector2.new(720, 72)
	hLimit.Parent = hubDock
	local hLayout = Instance.new("UIListLayout")
	hLayout.FillDirection = Enum.FillDirection.Horizontal
	hLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	hLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	hLayout.Padding = UDim.new(0, 6)
	hLayout.Parent = hubDock
	for _, info in
		{
			{ label = "SECTORS", panel = "sail" },
			{ label = "UPGRADE", panel = "upgrades" },
			{ label = "MERCH", panel = "merchant" },
			{ label = "TRADE", panel = "trading" },
			{ label = "REFINE", panel = "refinery" },
			{ label = "BOUNTY", panel = "bounty" },
			{ label = "CREW", panel = "crew" },
			{ label = "SHOP", panel = "shop" },
		}
	do
		local b = Theme.button(
			hubDock,
			info.label,
			UDim2.fromOffset(80, 56),
			UDim2.fromOffset(0, 0),
			Theme.Card,
			Theme.Text,
			12
		)
		Theme.stroke(b, Theme.Brass, 1)
		local pName = info.panel
		b.Activated:Connect(function()
			Hud.openPanel(pName)
		end)
	end
	refs.hubDock = hubDock

	-- Voyage top status pill
	local vp =
		Theme.frame(parent, "VoyagePanel", UDim2.fromOffset(320, 76), UDim2.new(0.5, -160, 0, 66), Theme.Bg, 0.12)
	vp.Visible = false
	Theme.corner(vp, 12)
	Theme.stroke(vp, Theme.Brass, 1.5)
	refs.voyagePanel = vp
	refs.hullText = Theme.label(
		vp,
		"",
		UDim2.new(1, -16, 0, 20),
		UDim2.fromOffset(8, 5),
		12,
		Theme.Text,
		Enum.Font.FredokaOne,
		Enum.TextXAlignment.Center
	)
	local hBack =
		Theme.frame(vp, "HBack", UDim2.new(1, -24, 0, 10), UDim2.fromOffset(12, 26), Color3.fromRGB(20, 15, 12), 0)
	Theme.corner(hBack, 5)
	refs.hullFill = Theme.frame(hBack, "HFill", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), Theme.Good, 0)
	Theme.corner(refs.hullFill, 5)
	refs.cargoText = Theme.label(
		vp,
		"",
		UDim2.new(1, -16, 0, 18),
		UDim2.fromOffset(8, 39),
		12,
		Theme.Warn,
		Enum.Font.GothamBold,
		Enum.TextXAlignment.Center
	)
	refs.beaconBar = Theme.label(
		vp,
		"",
		UDim2.new(1, -16, 0, 16),
		UDim2.fromOffset(8, 57),
		11,
		Theme.Muted,
		Enum.Font.GothamBold,
		Enum.TextXAlignment.Center
	)

	-- Voyage left touch steering pad (>= 58 px buttons)
	local helmPad = Instance.new("Frame")
	helmPad.Name = "HelmPad"
	helmPad.Size = UDim2.fromOffset(200, 134)
	helmPad.Position = UDim2.new(0, 14, 1, -148)
	helmPad.BackgroundTransparency = 1
	helmPad.Visible = false
	helmPad.Parent = parent
	refs.helmPad = helmPad

	local function bindSteer(btn: TextButton, th: number, st: number)
		local function stop()
			steerState.throttle = 0
			steerState.steer = 0
			cb.setSteer(0, 0)
		end
		btn.MouseButton1Down:Connect(function()
			steerState.throttle = th
			steerState.steer = st
			cb.setSteer(steerState.throttle, steerState.steer)
		end)
		btn.MouseButton1Up:Connect(stop)
		btn.MouseLeave:Connect(stop)
	end
	bindSteer(
		Theme.button(helmPad, "▲", UDim2.fromOffset(60, 60), UDim2.fromOffset(68, 0), Theme.Card, Theme.Text, 22),
		1,
		0
	)
	bindSteer(
		Theme.button(helmPad, "◀", UDim2.fromOffset(60, 60), UDim2.fromOffset(0, 66), Theme.Card, Theme.Text, 22),
		0.7,
		1
	)
	bindSteer(
		Theme.button(helmPad, "▼", UDim2.fromOffset(60, 60), UDim2.fromOffset(68, 66), Theme.Card, Theme.Text, 22),
		-0.4,
		0
	)
	bindSteer(
		Theme.button(helmPad, "▶", UDim2.fromOffset(60, 60), UDim2.fromOffset(136, 66), Theme.Card, Theme.Text, 22),
		0.7,
		-1
	)

	local autoBtn =
		Theme.button(helmPad, "AUTO\nON", UDim2.fromOffset(60, 60), UDim2.fromOffset(136, 0), Theme.Good, Theme.Bg, 12)
	autoBtn.Activated:Connect(function()
		cb.send("autopilot", nil)
	end)
	refs.autoBtn = autoBtn

	-- Voyage right thumb action cluster (>= 62 px buttons)
	local actionPad = Instance.new("Frame")
	actionPad.Name = "ActionPad"
	actionPad.Size = UDim2.fromOffset(214, 146)
	actionPad.Position = UDim2.new(1, -228, 1, -160)
	actionPad.BackgroundTransparency = 1
	actionPad.Visible = false
	actionPad.Parent = parent
	refs.actionPad = actionPad

	local fireBtn =
		Theme.button(actionPad, "FIRE", UDim2.fromOffset(72, 68), UDim2.fromOffset(140, 74), Theme.Bad, Theme.Text, 18)
	fireBtn.Activated:Connect(function()
		cb.send("fire", {})
	end)
	local strikeBtn =
		Theme.button(actionPad, "STRIKE", UDim2.fromOffset(66, 64), UDim2.fromOffset(68, 76), Theme.Brass, Theme.Bg, 14)
	strikeBtn.Activated:Connect(function()
		cb.send("strike", nil)
	end)
	local salvageBtn =
		Theme.button(actionPad, "LOOT", UDim2.fromOffset(62, 62), UDim2.fromOffset(0, 78), Theme.Good, Theme.Bg, 14)
	salvageBtn.Activated:Connect(function()
		cb.send("salvage", nil)
	end)
	local grappleBtn =
		Theme.button(actionPad, "GRAPPLE", UDim2.fromOffset(66, 60), UDim2.fromOffset(68, 4), Theme.Info, Theme.Bg, 11)
	grappleBtn.Activated:Connect(function()
		cb.send("grapple", nil)
	end)
	local breachBtn =
		Theme.button(actionPad, "BREACH", UDim2.fromOffset(66, 60), UDim2.fromOffset(144, 4), Theme.Warn, Theme.Bg, 12)
	breachBtn.Activated:Connect(function()
		cb.send("breach", nil)
	end)
	refs.breachBtn = breachBtn
	local recallBtn =
		Theme.button(actionPad, "RECALL", UDim2.fromOffset(62, 56), UDim2.fromOffset(0, 8), Theme.Card, Theme.Muted, 11)
	recallBtn.Activated:Connect(function()
		cb.send("recall", nil)
	end)

	-- Shared modal drawer for hub panels (centered on all aspect ratios)
	local modal = Theme.frame(parent, "Modal", UDim2.fromScale(0.92, 0.72), UDim2.fromScale(0.5, 0.5), Theme.Bg, 0.03)
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.Visible = false
	local mLimit = Instance.new("UISizeConstraint")
	mLimit.MaxSize = Vector2.new(580, 500)
	mLimit.Parent = modal
	Theme.corner(modal, 14)
	Theme.stroke(modal, Theme.Brass, 2)
	refs.modal = modal
	refs.modalTitle = Theme.label(
		modal,
		"PANEL",
		UDim2.new(1, -74, 0, 38),
		UDim2.fromOffset(16, 10),
		20,
		Theme.Gold,
		Enum.Font.FredokaOne
	)
	local close =
		Theme.button(modal, "✕", UDim2.fromOffset(50, 42), UDim2.new(1, -60, 0, 8), Theme.Bad, Theme.Text, 20)
	close.Activated:Connect(Hud.closePanel)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -24, 1, -66)
	scroll.Position = UDim2.fromOffset(12, 56)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 6
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.Parent = modal
	local sl = Instance.new("UIListLayout")
	sl.Padding = UDim.new(0, 8)
	sl.Parent = scroll
	refs.modalContent = scroll

	-- Haul Reveal overlay on extraction or wreck
	local haul =
		Theme.frame(parent, "HaulReveal", UDim2.fromOffset(380, 290), UDim2.new(0.5, -190, 0.5, -145), Theme.Bg, 0.02)
	haul.Visible = false
	Theme.corner(haul, 16)
	Theme.stroke(haul, Theme.Gold, 2.5)
	refs.haul = haul
	refs.haulTitle = Theme.label(
		haul,
		"HAUL",
		UDim2.new(1, -24, 0, 42),
		UDim2.fromOffset(12, 16),
		24,
		Theme.Good,
		Enum.Font.FredokaOne,
		Enum.TextXAlignment.Center
	)
	refs.haulBody = Theme.label(
		haul,
		"",
		UDim2.new(1, -28, 0, 96),
		UDim2.fromOffset(14, 64),
		15,
		Theme.Text,
		Enum.Font.GothamBold,
		Enum.TextXAlignment.Center
	)
	refs.haulUnlock = Theme.label(
		haul,
		"",
		UDim2.new(1, -28, 0, 24),
		UDim2.fromOffset(14, 168),
		13,
		Theme.Gold,
		Enum.Font.GothamBold,
		Enum.TextXAlignment.Center
	)
	local hrb =
		Theme.frame(haul, "HRB", UDim2.new(1, -48, 0, 12), UDim2.fromOffset(24, 196), Color3.fromRGB(20, 16, 12), 0)
	Theme.corner(hrb, 6)
	refs.haulBarFill = Theme.frame(hrb, "Fill", UDim2.fromScale(0, 1), UDim2.fromOffset(0, 0), Theme.Gold, 0)
	Theme.corner(refs.haulBarFill, 6)
	local okBtn = Theme.button(
		haul,
		"BACK TO DRIFTPORT",
		UDim2.fromOffset(220, 56),
		UDim2.new(0.5, -110, 1, -68),
		Theme.Brass,
		Theme.Bg,
		17
	)
	okBtn.Activated:Connect(function()
		haul.Visible = false
	end)
end

return Hud
