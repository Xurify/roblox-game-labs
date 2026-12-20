--!strict
-- Always-readable match HUD: scores, timer, event pill, Sparks/level/next-unlock bar,
-- kill feed, callouts, announcements, toasts and round results.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Ui)

local Hud = {
	onMenu = nil :: ((string?) -> ())?,
	onTester = nil :: (() -> ())?,
}

local scoreLabel: TextLabel? = nil
local timerLabel: TextLabel? = nil
local metaLine: TextLabel? = nil
local eventPill: TextLabel? = nil
local unlockName: TextLabel? = nil
local unlockFill: Frame? = nil
local sparksLabel: TextLabel? = nil
local levelLabel: TextLabel? = nil
local calloutLabel: TextLabel? = nil
local announceLabel: TextLabel? = nil
local feedLabel: TextLabel? = nil
local toastLabel: TextLabel? = nil
local resultsCard: Frame? = nil
local resultsBody: TextLabel? = nil

local feedLines: { string } = {}
local calloutUntil = 0
local announceUntil = 0
local toastUntil = 0
local resultsUntil = 0

function Hud.init(playerGui: PlayerGui)
	local sg = Ui.screen(playerGui, "HudGui", 15)
	local topInset = math.max(GuiService:GetGuiInset().Y, 58)

	-- Top center match bar (scales cleanly for landscape phones)
	local top = Ui.frame({
		Size = UDim2.new(0.4, 0, 0, 60),
		Position = UDim2.new(0.5, 0, 0, 10),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Ui.Palette.bg,
		BackgroundTransparency = 0.15,
		Parent = sg,
	})
	local topLimit = Instance.new("UISizeConstraint")
	topLimit.MinSize = Vector2.new(180, 60)
	topLimit.MaxSize = Vector2.new(360, 60)
	topLimit.Parent = top
	Ui.corner(top, 14)
	Ui.stroke(top, Ui.Palette.line, 1.5)

	scoreLabel = Ui.label({
		Size = UDim2.new(1, -16, 0, 28),
		Position = UDim2.fromOffset(8, 5),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextScaled = true,
		Font = Enum.Font.GothamBlack,
		TextSize = 20,
		Text = "DODGEBLITZ ARENA",
		Parent = top,
	})
	timerLabel = Ui.label({
		Size = UDim2.new(1, -16, 0, 20),
		Position = UDim2.fromOffset(8, 34),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextScaled = true,
		TextColor3 = Ui.Palette.gold,
		TextSize = 13,
		Text = "Starting warmup...",
		Parent = top,
	})

	eventPill = Ui.label({
		Size = UDim2.fromOffset(320, 24),
		Position = UDim2.new(0.5, 0, 0, 78),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Ui.Palette.purple,
		BackgroundTransparency = 0.25,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 12,
		Text = "",
		Visible = false,
		Parent = sg,
	})
	Ui.corner(eventPill :: TextLabel, 8)

	-- Top left compact progression + next unlock card (H2: always visible, clear of CoreGui topbar & chat hint).
	local prog = Ui.frame({
		Size = UDim2.new(0.24, 0, 0, 78),
		Position = UDim2.fromOffset(10, topInset + 38),
		BackgroundColor3 = Ui.Palette.bg,
		BackgroundTransparency = 0.18,
		Parent = sg,
	})
	local progLimit = Instance.new("UISizeConstraint")
	progLimit.MinSize = Vector2.new(150, 78)
	progLimit.MaxSize = Vector2.new(220, 78)
	progLimit.Parent = prog
	Ui.corner(prog, 12)
	Ui.stroke(prog, Ui.Palette.line, 1)

	sparksLabel = Ui.label({
		Size = UDim2.new(0.58, -8, 0, 22),
		Position = UDim2.fromOffset(10, 6),
		TextColor3 = Ui.Palette.gold,
		TextSize = 14,
		Text = "0 Sparks",
		Parent = prog,
	})
	levelLabel = Ui.label({
		Size = UDim2.new(0.42, -8, 0, 22),
		Position = UDim2.new(0.58, 0, 0, 6),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = Ui.Palette.blue,
		TextSize = 14,
		Text = "Lv 1",
		Parent = prog,
	})
	unlockName = Ui.label({
		Size = UDim2.new(1, -20, 0, 18),
		Position = UDim2.fromOffset(10, 30),
		TextColor3 = Ui.Palette.muted,
		TextSize = 12,
		Text = "Next: Curve Mastery badge",
		Parent = prog,
	})
	local _, fill = Ui.bar(prog, UDim2.new(1, -20, 0, 10), UDim2.fromOffset(10, 52), Ui.Palette.accent)
	unlockFill = fill
	metaLine = Ui.label({
		Size = UDim2.new(1, -20, 0, 14),
		Position = UDim2.fromOffset(10, 63),
		TextColor3 = Ui.Palette.muted,
		TextSize = 10,
		Text = "",
		Parent = prog,
	})

	-- Top right quick buttons (thumb-sized >= 56 px, clear of CoreGui topbar)
	local right = Ui.frame({
		Size = UDim2.fromOffset(180, 62),
		Position = UDim2.new(1, -12, 0, topInset + 6),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		Parent = sg,
	})
	local menuBtn = Ui.button({
		Text = "HUB\nMENU",
		Size = UDim2.fromOffset(82, 56),
		Position = UDim2.fromScale(1, 0),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = Ui.Palette.card,
		TextSize = 13,
		Parent = right,
	})
	Ui.stroke(menuBtn, Ui.Palette.line, 1.5)
	menuBtn.Activated:Connect(function()
		if Hud.onMenu then
			Hud.onMenu(nil)
		end
	end)

	if RunService:IsStudio() then
		local testBtn = Ui.button({
			Text = "TEST\n(F2)",
			Size = UDim2.fromOffset(82, 56),
			Position = UDim2.new(1, -90, 0, 0),
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = Ui.Palette.purple,
			TextSize = 13,
			Parent = right,
		})
		Ui.stroke(testBtn, Color3.new(1, 1, 1), 1)
		testBtn.Activated:Connect(function()
			if Hud.onTester then
				Hud.onTester()
			end
		end)
	end

	-- Kill feed (below right buttons)
	feedLabel = Ui.label({
		Size = UDim2.fromOffset(240, 74),
		Position = UDim2.new(1, -12, 0, topInset + 72),
		AnchorPoint = Vector2.new(1, 0),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextSize = 12,
		TextStrokeTransparency = 0.35,
		Text = "",
		Parent = sg,
	})

	-- Center callout (PERFECT CATCH!, KO!, INCOMING!)
	calloutLabel = Ui.label({
		Size = UDim2.fromOffset(380, 44),
		Position = UDim2.fromScale(0.5, 0.24),
		AnchorPoint = Vector2.new(0.5, 0.5),
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = Enum.Font.GothamBlack,
		TextSize = 28,
		TextStrokeTransparency = 0.2,
		Text = "",
		Visible = false,
		Parent = sg,
	})

	-- Server-wide announcement banner
	announceLabel = Ui.label({
		Size = UDim2.fromOffset(520, 34),
		Position = UDim2.new(0.5, 0, 0, 110),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Ui.Palette.bg,
		BackgroundTransparency = 0.15,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 14,
		Text = "",
		Visible = false,
		Parent = sg,
	})
	Ui.corner(announceLabel :: TextLabel, 10)
	Ui.stroke(announceLabel :: TextLabel, Ui.Palette.gold, 1.5)

	-- Bottom center toast
	toastLabel = Ui.label({
		Size = UDim2.fromOffset(420, 34),
		Position = UDim2.new(0.5, 0, 1, -26),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = Ui.Palette.bg,
		BackgroundTransparency = 0.15,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 14,
		Text = "",
		Visible = false,
		Parent = sg,
	})
	Ui.corner(toastLabel :: TextLabel, 10)

	-- Round results card
	resultsCard = Ui.frame({
		Size = UDim2.fromOffset(340, 210),
		Position = UDim2.fromScale(0.5, 0.45),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Ui.Palette.bg,
		BackgroundTransparency = 0.08,
		Visible = false,
		Parent = sg,
	})
	Ui.corner(resultsCard :: Frame, 16)
	Ui.stroke(resultsCard :: Frame, Ui.Palette.gold, 2)
	resultsBody = Ui.label({
		Size = UDim2.new(1, -28, 1, -28),
		Position = UDim2.fromOffset(14, 14),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextWrapped = true,
		TextSize = 16,
		Text = "",
		Parent = resultsCard,
	})
end

function Hud.onMatch(d: any)
	local sl, tl, ep = scoreLabel, timerLabel, eventPill
	if not sl or not tl or not ep then
		return
	end
	if d.phase == "live" then
		if d.mode == "scramble" then
			local top = 0
			for _, v in (d.scores or {}) do
				if v > top then
					top = v
				end
			end
			sl.Text = `SCRAMBLE · TOP {top}`
		else
			local a = (d.scores and d.scores.A) or 0
			local b = (d.scores and d.scores.B) or 0
			sl.Text = `BLUE {a}  –  {b} RED`
		end
		local tag = if d.roundPhase == "overtime"
			then "OVERTIME "
			elseif d.warmup then "WARMUP "
			elseif d.ranked then "RANKED "
			else ""
		tl.Text = `{tag}{Ui.formatTime(d.timeLeft or 0)} · {d.arena or ""}`
	elseif d.phase == "results" then
		sl.Text = if d.winner == "A"
			then "BLUE TEAM WINS!"
			elseif d.winner == "B" then "RED TEAM WINS!"
			elseif d.winner then "MATCH OVER"
			else "DRAW"
		tl.Text = `Back to hub in {math.ceil(d.timeLeft or 0)}s`
	else
		sl.Text = "HUB PLAZA"
		tl.Text = `Next round in {math.ceil(d.timeLeft or 0)}s · {d.remix or ""}`
	end
	if d.event and d.event ~= "" then
		ep.Text = if d.event == "frenzy" then "BALL FRENZY ACTIVE (x2)" else "MUTATION SURGE ACTIVE"
		ep.BackgroundColor3 = if d.event == "frenzy" then Ui.Palette.accent else Ui.Palette.purple
		ep.Visible = true
	else
		ep.Visible = false
	end
end

function Hud.onMeta(snap: any)
	if sparksLabel then
		sparksLabel.Text = `{snap.sparks or 0} Sparks`
	end
	if levelLabel then
		levelLabel.Text = `Lv {snap.level or 1}`
	end
	if snap.nextUnlock and unlockName and unlockFill then
		local pct = math.floor((snap.nextUnlock.progress or 0) * 100)
		unlockName.Text = `Next: {snap.nextUnlock.name} ({pct}%)`
		unlockFill.Size = UDim2.fromScale(math.clamp(snap.nextUnlock.progress or 0, 0, 1), 1)
	end
	if metaLine then
		local streak = snap.winStreak or 0
		local aura = if snap.aura then ` · {snap.aura}` else ""
		metaLine.Text =
			`Day {(snap.dayIndex or 0) + 1} · {snap.rank and snap.rank.name or "Bronze"} · W{streak}{aura}`
	end
end

function Hud.callout(text: string, color: Color3)
	if calloutLabel then
		calloutLabel.Text = text
		calloutLabel.TextColor3 = color
		calloutLabel.Visible = true
		calloutUntil = os.clock() + 0.9
	end
end

function Hud.announce(d: any)
	if announceLabel then
		announceLabel.Text = tostring(d.text or "")
		announceLabel.TextColor3 = Ui.color(d.color)
		announceLabel.Visible = true
		announceUntil = os.clock() + 4.5
	end
end

function Hud.toast(d: any)
	if toastLabel then
		toastLabel.Text = tostring(d.text or "")
		local tone = d.tone
		toastLabel.TextColor3 = if tone == "good"
			then Ui.Palette.green
			elseif tone == "bad" then Ui.Palette.red
			else Ui.Palette.text
		toastLabel.Visible = true
		toastUntil = os.clock() + 3.2
	end
end

function Hud.kill(d: any)
	table.insert(feedLines, 1, `{d.by or "?"} [{d.kind or "hit"}] {d.victim or "?"}`)
	while #feedLines > 4 do
		table.remove(feedLines)
	end
	if feedLabel then
		feedLabel.Text = table.concat(feedLines, "\n")
	end
end

function Hud.results(d: any)
	if resultsCard and resultsBody then
		local head = if d.won then "VICTORY!" else "ROUND COMPLETE"
		local lines = {
			head,
			`+{d.xp or 0} XP   +{d.sparks or 0} Sparks{d.box or ""}`,
			if d.rpDelta and d.rpDelta ~= 0 then `Ranked: {if d.rpDelta > 0 then "+" else ""}{d.rpDelta} RP` else "",
			table.concat(d.lines or {}, " · "),
			`Win Streak: {d.winStreak or 0}`,
		}
		resultsBody.Text = table.concat(lines, "\n")
		resultsCard.Visible = true
		resultsUntil = os.clock() + 4.8
	end
end

function Hud.step()
	local now = os.clock()
	if calloutLabel and calloutLabel.Visible and now >= calloutUntil then
		calloutLabel.Visible = false
	end
	if announceLabel and announceLabel.Visible and now >= announceUntil then
		announceLabel.Visible = false
	end
	if toastLabel and toastLabel.Visible and now >= toastUntil then
		toastLabel.Visible = false
	end
	if resultsCard and resultsCard.Visible and now >= resultsUntil then
		resultsCard.Visible = false
	end
end

return Hud
