--!strict
-- Persistent HUD: top show ticker + coins + Next Unlock bar, combat status & craft strip,
-- audience vote ballot for eliminated players, hub quick-access bar, and episode results card.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Ui)

local Hud = {}

local sendFn: (action: string, payload: any?) -> () = function(_action: string, _payload: any?) end
local openPanelFn: (id: string) -> () = function(_id: string) end
local toggleTesterFn: () -> () = function() end

local root: ScreenGui
local phaseLabel: TextLabel
local infoLabel: TextLabel
local primeBadge: TextLabel
local coinsLabel: TextLabel
local unlockLabel: TextLabel
local unlockFill: Frame
local statsFrame: Frame
local hpFill: Frame
local hpText: TextLabel
local matLabel: TextLabel
local craftFrame: Frame
local craftButtons: { [string]: TextButton } = {}
local voteFrame: Frame
local voteTimer: TextLabel
local voteBtns: { TextButton } = {}
local hubBar: Frame
local resultsFrame: Frame
local resultsTitle: TextLabel
local resultsBody: TextLabel
local resultsMult: TextLabel
local sitOutBtn: TextButton
local testerBtn: TextButton
local sittingOut = false
local lastVoteOptions: { string } = {}
local lastHud: { [string]: any } = {
	hp = 100,
	maxHp = 100,
	wood = 0,
	scrap = 0,
	medkits = 0,
	traps = 0,
	hasBow = false,
	sharpAxe = false,
	kills = 0,
	alive = false,
}
local lastMatch: { [string]: any } = { phase = "intermission" }
local isStudio = false
local inMatch = false
local isDirector = false

local CRAFT_ORDER = {
	{ id = "Bow", label = "BOW\n3W" },
	{ id = "SharpAxe", label = "AXE+\n2W 2S" },
	{ id = "Trap", label = "TRAP\n2S" },
	{ id = "Medkit", label = "MED\n1W 1S" },
}

function Hud.init(send: (action: string, payload: any?) -> (), openPanel: (id: string) -> (), toggleTester: () -> ())
	sendFn = send
	openPanelFn = openPanel
	toggleTesterFn = toggleTester
	root = Ui.gui()

	-- Top bar: centered and cleared below Roblox CoreGui topbar and away from top-left chat hint
	local top = Ui.frame(root, UDim2.new(0.62, 0, 0, 64), UDim2.new(0.5, 0, 0, 62), Ui.Palette.bg, 0.14)
	top.AnchorPoint = Vector2.new(0.5, 0)
	local topLimit = Instance.new("UISizeConstraint")
	topLimit.MinSize = Vector2.new(320, 64)
	topLimit.MaxSize = Vector2.new(680, 64)
	topLimit.Parent = top
	Ui.corner(top, 14)
	Ui.stroke(top, Ui.Palette.border, 1.5, 0.35)

	phaseLabel = Ui.label(
		top,
		"INTERMISSION",
		UDim2.new(0.45, 0, 0, 26),
		UDim2.fromOffset(14, 6),
		18,
		Ui.Palette.gold,
		Enum.Font.FredokaOne
	)
	infoLabel = Ui.label(
		top,
		"Sunset Backlot • Dir: Mx. Volt",
		UDim2.new(0.45, 0, 0, 22),
		UDim2.fromOffset(14, 34),
		13,
		Ui.Palette.muted
	)

	primeBadge = Ui.label(
		top,
		"PRIME 2X",
		UDim2.fromOffset(98, 26),
		UDim2.new(0.5, -49, 0, 8),
		13,
		Ui.Palette.text,
		Enum.Font.GothamBlack,
		Enum.TextXAlignment.Center
	)
	primeBadge.BackgroundTransparency = 0
	primeBadge.BackgroundColor3 = Ui.Palette.pink
	Ui.corner(primeBadge, 999)
	primeBadge.Visible = false

	coinsLabel = Ui.label(
		top,
		"0 Coins",
		UDim2.new(0.32, -14, 0, 22),
		UDim2.new(0.68, 0, 0, 6),
		15,
		Ui.Palette.gold,
		Enum.Font.GothamBlack,
		Enum.TextXAlignment.Right
	)
	unlockLabel = Ui.label(
		top,
		"L1 • Next: Showrunner",
		UDim2.new(0.32, -14, 0, 18),
		UDim2.new(0.68, 0, 0, 28),
		12,
		Ui.Palette.cyan,
		Enum.Font.GothamBold,
		Enum.TextXAlignment.Right
	)
	local _, uFill = Ui.bar(top, UDim2.new(0.28, -14, 0, 8), UDim2.new(0.72, 0, 0, 50), Ui.Palette.cyan)
	unlockFill = uFill

	-- Contestant status + health + resources (bottom-left)
	statsFrame = Ui.frame(root, UDim2.fromOffset(250, 72), UDim2.new(0, 12, 1, -86), Ui.Palette.bg, 0.18)
	Ui.corner(statsFrame, 14)
	Ui.stroke(statsFrame, Ui.Palette.border, 1.5, 0.4)
	statsFrame.Visible = false
	local _, hFill = Ui.bar(statsFrame, UDim2.new(1, -24, 0, 24), UDim2.fromOffset(12, 12), Ui.Palette.mint)
	hpFill = hFill
	hpText = Ui.label(
		statsFrame,
		"100 / 100 HP",
		UDim2.new(1, -24, 0, 24),
		UDim2.fromOffset(12, 12),
		14,
		Color3.fromRGB(16, 12, 24),
		Enum.Font.GothamBlack,
		Enum.TextXAlignment.Center
	)
	matLabel = Ui.label(
		statsFrame,
		"Wood 0  Scrap 0  Med 0  Trap 0",
		UDim2.new(1, -24, 0, 22),
		UDim2.fromOffset(12, 42),
		13,
		Ui.Palette.muted,
		Enum.Font.GothamBold,
		Enum.TextXAlignment.Center
	)

	-- Craft strip (compact row of 56 px touch buttons above status)
	craftFrame = Ui.frame(root, UDim2.fromOffset(276, 62), UDim2.new(0, 12, 1, -156), Ui.Palette.bg, 1)
	Ui.list(craftFrame, Enum.FillDirection.Horizontal, 6)
	craftFrame.Visible = false
	for _, item in CRAFT_ORDER do
		local btn = Ui.button(craftFrame, item.label, UDim2.fromOffset(64, 58), nil, Ui.Palette.card, function()
			sendFn("craft", { id = item.id })
		end, 12)
		Ui.stroke(btn, Ui.Palette.border, 1.2, 0.2)
		craftButtons[item.id] = btn
	end

	-- Hub quick-access bar (bottom center, >= 56 px buttons)
	hubBar = Ui.frame(root, UDim2.fromOffset(516, 66), UDim2.new(0.5, -258, 1, -78), Ui.Palette.bg, 0.16)
	Ui.corner(hubBar, 16)
	Ui.stroke(hubBar, Ui.Palette.border, 1.5, 0.35)
	Ui.pad(hubBar, 5, 6, 5, 6)
	Ui.list(hubBar, Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Center)

	local quick = {
		{ id = "wardrobe", label = "Wardrobe", color = Ui.Palette.pink },
		{ id = "cart", label = "Cart", color = Ui.Palette.gold },
		{ id = "workshop", label = "Workshop", color = Ui.Palette.cyan },
		{ id = "trade", label = "Swap", color = Ui.Palette.mint },
		{ id = "weekly", label = "Weekly", color = Ui.Palette.orange },
		{ id = "shop", label = "Shop", color = Color3.fromRGB(175, 115, 255) },
		{ id = "director", label = "Director", color = Ui.Palette.danger },
	}
	for _, q in quick do
		local b = Ui.button(hubBar, q.label, UDim2.fromOffset(66, 56), nil, q.color, function()
			openPanelFn(q.id)
		end, 11)
		b.TextColor3 = if q.color == Ui.Palette.gold
				or q.color == Ui.Palette.cyan
				or q.color == Ui.Palette.mint
			then Color3.fromRGB(22, 16, 36)
			else Color3.new(1, 1, 1)
	end

	-- Sit-out toggle + Studio Tester button (right edge, cleared below Roblox topbar)
	sitOutBtn = Ui.button(
		root,
		"IN LINEUP",
		UDim2.fromOffset(108, 44),
		UDim2.new(1, -120, 0, 64),
		Ui.Palette.mint,
		function()
			sittingOut = not sittingOut
			sitOutBtn.Text = if sittingOut then "SITTING OUT" else "IN LINEUP"
			sitOutBtn.BackgroundColor3 = if sittingOut then Ui.Palette.card else Ui.Palette.mint
			sitOutBtn.TextColor3 = if sittingOut then Ui.Palette.text else Color3.fromRGB(20, 14, 34)
			sendFn("sitOut", { on = sittingOut })
		end,
		12
	)
	sitOutBtn.TextColor3 = Color3.fromRGB(20, 14, 34)

	testerBtn = Ui.button(
		root,
		"TEST [F2]",
		UDim2.fromOffset(108, 56),
		UDim2.new(1, -120, 0, 116),
		Color3.fromRGB(120, 80, 220),
		function()
			toggleTesterFn()
		end,
		13
	)
	testerBtn.Visible = false

	-- Audience vote bar (shown during live match to eliminated players / Green Room viewers)
	voteFrame = Ui.frame(root, UDim2.fromOffset(420, 110), UDim2.new(0.5, -210, 0, 138), Ui.Palette.bg, 0.1)
	Ui.corner(voteFrame, 16)
	Ui.stroke(voteFrame, Ui.Palette.pink, 2, 0.1)
	voteFrame.Visible = false
	voteTimer = Ui.label(
		voteFrame,
		"AUDIENCE VOTE (12s)",
		UDim2.new(1, -20, 0, 26),
		UDim2.fromOffset(10, 6),
		15,
		Ui.Palette.pink,
		Enum.Font.FredokaOne,
		Enum.TextXAlignment.Center
	)
	local voteRow = Ui.frame(voteFrame, UDim2.new(1, -20, 0, 62), UDim2.fromOffset(10, 38), Ui.Palette.bg, 1)
	Ui.list(voteRow, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center)
	for i = 1, 3 do
		local idx = i
		local btn = Ui.button(voteRow, "...", UDim2.fromOffset(128, 58), nil, Ui.Palette.card, function()
			local opt = lastVoteOptions[idx]
			if opt then
				sendFn("vote", { id = opt })
			end
		end, 13)
		Ui.stroke(btn, Ui.Palette.cyan, 1.5, 0.3)
		table.insert(voteBtns, btn)
	end

	-- Results card
	resultsFrame = Ui.frame(root, UDim2.fromOffset(420, 260), UDim2.new(0.5, -210, 0.5, -130), Ui.Palette.panel, 0.04)
	Ui.corner(resultsFrame, 18)
	Ui.stroke(resultsFrame, Ui.Palette.gold, 2.5, 0.1)
	resultsFrame.Visible = false
	resultsTitle = Ui.label(
		resultsFrame,
		"EPISODE COMPLETE",
		UDim2.new(1, -24, 0, 36),
		UDim2.fromOffset(12, 14),
		24,
		Ui.Palette.gold,
		Enum.Font.FredokaOne,
		Enum.TextXAlignment.Center
	)
	resultsMult = Ui.label(
		resultsFrame,
		"",
		UDim2.new(1, -24, 0, 24),
		UDim2.fromOffset(12, 50),
		14,
		Ui.Palette.pink,
		Enum.Font.GothamBlack,
		Enum.TextXAlignment.Center
	)
	resultsBody = Ui.label(
		resultsFrame,
		"",
		UDim2.new(1, -28, 0, 118),
		UDim2.fromOffset(14, 80),
		15,
		Ui.Palette.text,
		Enum.Font.GothamMedium,
		Enum.TextXAlignment.Center
	)
	Ui.button(resultsFrame, "NICE!", UDim2.fromOffset(140, 56), UDim2.new(0.5, -70, 1, -66), Ui.Palette.mint, function()
		resultsFrame.Visible = false
	end, 16).TextColor3 =
		Color3.fromRGB(20, 14, 34)
end

local function refreshMode()
	local fighting = inMatch and not isDirector and lastMatch.phase == "live" and lastHud.alive == true
	statsFrame.Visible = fighting
	craftFrame.Visible = fighting
	hubBar.Visible = not fighting and not isDirector
	sitOutBtn.Visible = not fighting and not isDirector
	testerBtn.Visible = isStudio

	local ballot = lastMatch.ballot
	local canVote = lastMatch.phase == "live" and ballot ~= nil and not fighting
	voteFrame.Visible = canVote
	if canVote and ballot then
		voteTimer.Text = `AUDIENCE VOTE • {ballot.timeLeft}s`
		lastVoteOptions = ballot.options or {}
		for i, btn in voteBtns do
			local id = lastVoteOptions[i]
			if id then
				local def = (Config.Director.Events :: any)[id]
				local count = (ballot.counts and ballot.counts[id]) or 0
				btn.Text = `{if def then def.name else id}\n({count} votes)`
				btn.Visible = true
			else
				btn.Visible = false
			end
		end
	end
end

function Hud.setRole(matchFlag: boolean, directorFlag: boolean)
	inMatch = matchFlag
	isDirector = directorFlag
	refreshMode()
end

function Hud.updateProfile(p: { [string]: any })
	isStudio = p.studio == true
	coinsLabel.Text = `{p.coins} Coins • {p.tokens} Dir`
	local pct = math.floor((p.unlockProgress or 0) * 100)
	unlockLabel.Text = `L{p.level} ({pct}%) → {p.nextUnlockLabel}`
	unlockFill.Size = UDim2.fromScale(math.clamp(p.unlockProgress or 0, 0, 1), 1)
	refreshMode()
end

function Hud.updateMatch(m: { [string]: any })
	lastMatch = m
	primeBadge.Visible = m.primeTime == true
	if m.phase == "intermission" then
		phaseLabel.Text = `NEXT SHOW • {Ui.formatTime(m.timeLeft)}`
		infoLabel.Text = `Green Room • {m.arena}`
	elseif m.phase == "live" then
		local grav = if m.lowGravity then " • LOW GRAV" else ""
		phaseLabel.Text = `ON AIR • {m.alive} LEFT • {Ui.formatTime(m.matchSeconds)}`
		infoLabel.Text = `{m.arena} • Zone {m.zoneRadius}m • Dir: {m.directorName}{grav}`
	else
		phaseLabel.Text = `WRAP • {m.timeLeft}s`
		infoLabel.Text = "Tallying scores..."
	end
	refreshMode()
end

function Hud.updateCombat(h: { [string]: any })
	lastHud = h
	local frac = math.clamp((h.hp or 0) / math.max(h.maxHp or 100, 1), 0, 1)
	hpFill.Size = UDim2.fromScale(frac, 1)
	hpFill.BackgroundColor3 = if frac > 0.5
		then Ui.Palette.mint
		elseif frac > 0.25 then Ui.Palette.gold
		else Ui.Palette.danger
	local tags = {}
	if h.giant then
		table.insert(tags, "GIANT")
	end
	if h.rooted then
		table.insert(tags, "TRAPPED")
	end
	local suffix = if #tags > 0 then ` [{table.concat(tags, ", ")}]` else ""
	hpText.Text = `{h.hp}/{h.maxHp} HP • {h.kills} KO{suffix}`
	matLabel.Text = `Wood {h.wood}  Scrap {h.scrap}  Med {h.medkits}  Trap {h.traps}`
	for _, item in CRAFT_ORDER do
		local b = craftButtons[item.id]
		local r = (Config.Recipes :: any)[item.id]
		local owned = (item.id == "Bow" and h.hasBow) or (item.id == "SharpAxe" and h.sharpAxe)
		local can = not owned and (h.wood or 0) >= r.wood and (h.scrap or 0) >= r.scrap
		if b then
			b.BackgroundColor3 = if owned
				then Color3.fromRGB(40, 88, 66)
				elseif can then Ui.Palette.pink
				else Ui.Palette.card
			b.Text = if owned then `{item.id}\nOWNED` else item.label
		end
	end
	refreshMode()
end

function Hud.showResults(r: { [string]: any })
	local pay = r.payout or { coins = 0, xp = 0, tokens = 0, mult = 1 }
	if r.role == "director" then
		resultsTitle.Text = `DIRECTED • {r.eventsFired} EVENTS`
	else
		resultsTitle.Text = `FINISHED #{r.placement} • {r.kills} KO`
	end
	local multText = if r.primeTime then `PRIME TIME 2X  •  ` else ""
	resultsMult.Text = `{multText}+{pay.coins} Coins  •  +{pay.xp} XP  •  +{pay.tokens} Dir`
	local lines = {}
	if r.podium then
		for i, entry in r.podium do
			table.insert(lines, `#{i}  {entry.name}  ({entry.kills} KO)`)
		end
	end
	resultsBody.Text = table.concat(lines, "\n")
	resultsFrame.Visible = true
	task.delay(9, function()
		if resultsFrame then
			resultsFrame.Visible = false
		end
	end)
end

return Hud
