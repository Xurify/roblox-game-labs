--!strict
-- Mobile-first HUD: thumb-sized (>= 64px) cast & dash buttons, top resource/island progress,
-- live boss/raid/ranked banner, soft-lock indicator, and toast/announcement feed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(script.Parent.Theme)
local Controls = require(script.Parent.Controls)

local LocalPlayer = Players.LocalPlayer

local HUD = {}
HUD.onOpenTab = function(_tab: string) end
HUD.onToggleTester = function() end
HUD.onLeaveMatch = function() end

type CastSlotBtn = {
	btn: TextButton,
	nameLabel: TextLabel,
	keyLabel: TextLabel,
	mutLabel: TextLabel,
	cdMask: Frame,
	stroke: UIStroke,
}

local rootGui: ScreenGui
local shardsLabel: TextLabel
local unbankedPill: Frame
local unbankedLabel: TextLabel
local islandLabel: TextLabel
local progressFill: Frame
local progressPctLabel: TextLabel
local badgeRow: TextLabel
local goalBanner: TextLabel
local hpFill: Frame
local hpLabel: TextLabel
local auraLabel: TextLabel
local lockLabel: TextLabel

local matchFrame: Frame
local matchTitle: TextLabel
local matchSub: TextLabel
local matchHpBg: Frame
local matchHpFill: Frame
local matchArmorBg: Frame
local matchArmorFill: Frame
local matchLeaveBtn: TextButton

local announceFrame: Frame
local announceText: TextLabel
local toastStack: Frame

local castButtons: { CastSlotBtn } = {}
local dashCdMask: Frame

local latestState: { [string]: any } = {}
local latestMatch: { [string]: any } = { kind = "none" }
local announceSerial = 0

local function makeCastButton(parent: Instance, slot: number, pos: UDim2, keyText: string): CastSlotBtn
	local btn = Instance.new("TextButton")
	btn.Name = `CastSlot{slot}`
	btn.Size = UDim2.fromOffset(72, 72)
	btn.Position = pos
	btn.AnchorPoint = Vector2.new(1, 1)
	btn.BackgroundColor3 = Theme.Card
	btn.Text = ""
	btn.AutoButtonColor = true
	btn.BorderSizePixel = 0
	Theme.corner(btn, 36)
	local stroke = Theme.stroke(btn, Theme.Accent, 2.5)
	btn.Parent = parent

	local nameLabel = Theme.label({
		text = "Fire",
		size = UDim2.new(1, -8, 0, 26),
		pos = UDim2.fromScale(0.5, 0.34),
		anchor = Vector2.new(0.5, 0.5),
		font = Enum.Font.GothamBlack,
		textSize = 15,
		alignX = Enum.TextXAlignment.Center,
		parent = btn,
	})

	local keyLabel = Theme.label({
		text = keyText,
		size = UDim2.new(1, -8, 0, 16),
		pos = UDim2.fromScale(0.5, 0.68),
		anchor = Vector2.new(0.5, 0.5),
		color = Theme.SubText,
		font = Enum.Font.GothamBold,
		textSize = 11,
		alignX = Enum.TextXAlignment.Center,
		parent = btn,
	})

	local mutLabel = Theme.label({
		text = "",
		size = UDim2.new(1, 12, 0, 14),
		pos = UDim2.new(0.5, 0, 0, -14),
		anchor = Vector2.new(0.5, 0),
		color = Theme.Gold,
		font = Enum.Font.GothamBlack,
		textSize = 10,
		alignX = Enum.TextXAlignment.Center,
		parent = btn,
	})

	local cdMask = Instance.new("Frame")
	cdMask.Name = "Cooldown"
	cdMask.Size = UDim2.fromScale(1, 0)
	cdMask.Position = UDim2.fromScale(0, 1)
	cdMask.AnchorPoint = Vector2.new(0, 1)
	cdMask.BackgroundColor3 = Color3.fromRGB(8, 10, 16)
	cdMask.BackgroundTransparency = 0.38
	cdMask.BorderSizePixel = 0
	cdMask.ZIndex = 3
	Theme.corner(cdMask, 36)
	cdMask.Parent = btn

	btn.Activated:Connect(function()
		Controls.castSlot(slot, false)
	end)

	return {
		btn = btn,
		nameLabel = nameLabel,
		keyLabel = keyLabel,
		mutLabel = mutLabel,
		cdMask = cdMask,
		stroke = stroke,
	}
end

function HUD.init(parentGui: ScreenGui)
	rootGui = parentGui

	-- Top-left: Shards, unbanked pill, Island progression bar
	local topLeft = Theme.frame({
		name = "TopLeft",
		size = UDim2.fromOffset(256, 104),
		pos = UDim2.fromOffset(10, 8),
		bg = Theme.Bg,
		alpha = 0.18,
		stroke = Theme.Stroke,
		parent = rootGui,
	})
	Theme.pad(topLeft, 8)

	shardsLabel = Theme.label({
		text = "Shards: 0",
		size = UDim2.new(0.6, 0, 0, 22),
		color = Theme.Gold,
		font = Enum.Font.GothamBlack,
		textSize = 16,
		parent = topLeft,
	})

	unbankedPill = Theme.frame({
		name = "UnbankedPill",
		size = UDim2.new(0.4, 0, 0, 22),
		pos = UDim2.fromScale(1, 0),
		anchor = Vector2.new(1, 0),
		bg = Color3.fromRGB(22, 62, 82),
		alpha = 0.1,
		radius = 6,
		stroke = Theme.Accent,
		parent = topLeft,
	})
	unbankedPill.Visible = false
	unbankedLabel = Theme.label({
		text = "+0 run",
		size = UDim2.fromScale(1, 1),
		color = Theme.Accent,
		font = Enum.Font.GothamBlack,
		textSize = 12,
		alignX = Enum.TextXAlignment.Center,
		parent = unbankedPill,
	})

	islandLabel = Theme.label({
		text = "Isle 1: Ember Atoll",
		size = UDim2.new(0.75, 0, 0, 18),
		pos = UDim2.fromOffset(0, 25),
		color = Theme.Text,
		textSize = 13,
		parent = topLeft,
	})

	progressPctLabel = Theme.label({
		text = "0%",
		size = UDim2.new(0.25, 0, 0, 18),
		pos = UDim2.new(1, 0, 0, 25),
		anchor = Vector2.new(1, 0),
		color = Theme.Green,
		textSize = 13,
		alignX = Enum.TextXAlignment.Right,
		parent = topLeft,
	})

	local progBg = Theme.frame({
		size = UDim2.new(1, 0, 0, 10),
		pos = UDim2.fromOffset(0, 46),
		bg = Theme.Card,
		alpha = 0,
		radius = 5,
		parent = topLeft,
	})
	progressFill = Theme.frame({
		size = UDim2.fromScale(0, 1),
		bg = Theme.Green,
		alpha = 0,
		radius = 5,
		parent = progBg,
	})

	badgeRow = Theme.label({
		text = "Next boss soon",
		size = UDim2.new(1, 0, 0, 26),
		pos = UDim2.fromOffset(0, 60),
		color = Theme.SubText,
		font = Enum.Font.GothamMedium,
		textSize = 11,
		wrap = true,
		parent = topLeft,
	})

	-- Top-right: thumb-sized (>= 56px) menu buttons
	local topRight = Instance.new("Frame")
	topRight.Name = "TopRight"
	topRight.Size = UDim2.fromOffset(310, 60)
	topRight.Position = UDim2.new(1, -10, 0, 8)
	topRight.AnchorPoint = Vector2.new(1, 0)
	topRight.BackgroundTransparency = 1
	topRight.Parent = rootGui

	local trLayout = Instance.new("UIListLayout")
	trLayout.FillDirection = Enum.FillDirection.Horizontal
	trLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	trLayout.Padding = UDim.new(0, 6)
	trLayout.Parent = topRight

	Theme.button({
		name = "GauntletsBtn",
		text = "Gauntlets\n[G]",
		size = UDim2.fromOffset(74, 56),
		bg = Theme.Panel,
		stroke = Theme.Orange,
		textSize = 12,
		parent = topRight,
		onClick = function()
			HUD.onOpenTab("gauntlets")
		end,
	})
	Theme.button({
		name = "ModesBtn",
		text = "Isles &\nPlay [M]",
		size = UDim2.fromOffset(74, 56),
		bg = Theme.Panel,
		stroke = Theme.Green,
		textSize = 12,
		parent = topRight,
		onClick = function()
			HUD.onOpenTab("modes")
		end,
	})
	Theme.button({
		name = "HavenBtn",
		text = "Haven &\nShop [H]",
		size = UDim2.fromOffset(74, 56),
		bg = Theme.Panel,
		stroke = Theme.Gold,
		textSize = 12,
		parent = topRight,
		onClick = function()
			HUD.onOpenTab("haven")
		end,
	})
	if RunService:IsStudio() then
		Theme.button({
			name = "TesterBtn",
			text = "Tester\n[F2]",
			size = UDim2.fromOffset(66, 56),
			bg = Color3.fromRGB(64, 34, 92),
			stroke = Theme.Purple,
			textSize = 12,
			parent = topRight,
			onClick = function()
				HUD.onToggleTester()
			end,
		})
	end

	-- Top-center: Match / Boss / Queue banner
	matchFrame = Theme.frame({
		name = "MatchBanner",
		size = UDim2.fromOffset(330, 84),
		pos = UDim2.new(0.5, 0, 0, 8),
		anchor = Vector2.new(0.5, 0),
		bg = Theme.Bg,
		alpha = 0.14,
		stroke = Theme.Gold,
		parent = rootGui,
	})
	matchFrame.Visible = false
	Theme.pad(matchFrame, 8)

	matchTitle = Theme.label({
		text = "Glacier Warden",
		size = UDim2.new(1, -68, 0, 20),
		color = Theme.Gold,
		font = Enum.Font.GothamBlack,
		textSize = 15,
		parent = matchFrame,
	})
	matchSub = Theme.label({
		text = "Break armor with reactions!",
		size = UDim2.new(1, -68, 0, 16),
		pos = UDim2.fromOffset(0, 21),
		color = Theme.Text,
		textSize = 12,
		parent = matchFrame,
	})
	matchHpBg = Theme.frame({
		size = UDim2.new(1, 0, 0, 11),
		pos = UDim2.fromOffset(0, 41),
		bg = Theme.Card,
		alpha = 0,
		radius = 5,
		parent = matchFrame,
	})
	matchHpFill = Theme.frame({
		size = UDim2.fromScale(1, 1),
		bg = Theme.Red,
		alpha = 0,
		radius = 5,
		parent = matchHpBg,
	})
	matchArmorBg = Theme.frame({
		size = UDim2.new(1, 0, 0, 9),
		pos = UDim2.fromOffset(0, 56),
		bg = Theme.Card,
		alpha = 0,
		radius = 4,
		parent = matchFrame,
	})
	matchArmorFill = Theme.frame({
		size = UDim2.fromScale(1, 1),
		bg = Theme.Accent,
		alpha = 0,
		radius = 4,
		parent = matchArmorBg,
	})
	matchLeaveBtn = Theme.button({
		text = "Leave",
		size = UDim2.fromOffset(62, 34),
		pos = UDim2.fromScale(1, 0),
		anchor = Vector2.new(1, 0),
		bg = Color3.fromRGB(95, 36, 42),
		textSize = 12,
		parent = matchFrame,
		onClick = function()
			HUD.onLeaveMatch()
		end,
	})

	-- Server-wide announcement banner
	announceFrame = Theme.frame({
		name = "AnnounceBanner",
		size = UDim2.fromOffset(440, 42),
		pos = UDim2.new(0.5, 0, 0, 100),
		anchor = Vector2.new(0.5, 0),
		bg = Color3.fromRGB(26, 20, 46),
		alpha = 0.08,
		stroke = Theme.Gold,
		parent = rootGui,
	})
	announceFrame.Visible = false
	announceText = Theme.label({
		text = "",
		size = UDim2.new(1, -16, 1, 0),
		pos = UDim2.fromOffset(8, 0),
		color = Theme.Gold,
		font = Enum.Font.GothamBlack,
		textSize = 14,
		alignX = Enum.TextXAlignment.Center,
		wrap = true,
		parent = announceFrame,
	})

	-- Toast stack (mid-left, non-blocking)
	toastStack = Instance.new("Frame")
	toastStack.Name = "ToastStack"
	toastStack.Size = UDim2.fromOffset(290, 180)
	toastStack.Position = UDim2.fromOffset(10, 120)
	toastStack.BackgroundTransparency = 1
	toastStack.Parent = rootGui
	local toastLayout = Instance.new("UIListLayout")
	toastLayout.Padding = UDim.new(0, 4)
	toastLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	toastLayout.Parent = toastStack

	-- Bottom-center: Player HP, Aura, Soft-lock indicator & Next Goal
	local bottomCenter = Theme.frame({
		name = "BottomCenter",
		size = UDim2.fromOffset(250, 68),
		pos = UDim2.new(0.5, 0, 1, -10),
		anchor = Vector2.new(0.5, 1),
		bg = Theme.Bg,
		alpha = 0.22,
		stroke = Theme.Stroke,
		parent = rootGui,
	})
	Theme.pad(bottomCenter, 6)

	local myHpBg = Theme.frame({
		size = UDim2.new(1, 0, 0, 18),
		bg = Theme.Card,
		alpha = 0,
		radius = 6,
		parent = bottomCenter,
	})
	hpFill = Theme.frame({
		size = UDim2.fromScale(1, 1),
		bg = Theme.Green,
		alpha = 0,
		radius = 6,
		parent = myHpBg,
	})
	hpLabel = Theme.label({
		text = "100 / 100 HP",
		size = UDim2.fromScale(1, 1),
		color = Theme.Text,
		font = Enum.Font.GothamBlack,
		textSize = 12,
		alignX = Enum.TextXAlignment.Center,
		parent = myHpBg,
	})
	hpLabel.ZIndex = 2

	auraLabel = Theme.label({
		text = "Aura: None",
		size = UDim2.new(0.5, 0, 0, 16),
		pos = UDim2.fromOffset(0, 21),
		color = Theme.SubText,
		textSize = 11,
		parent = bottomCenter,
	})
	lockLabel = Theme.label({
		text = "",
		size = UDim2.new(0.5, 0, 0, 16),
		pos = UDim2.new(1, 0, 0, 21),
		anchor = Vector2.new(1, 0),
		color = Theme.Gold,
		textSize = 11,
		alignX = Enum.TextXAlignment.Right,
		parent = bottomCenter,
	})
	goalBanner = Theme.label({
		text = "Cast spells at the duelist ahead!",
		size = UDim2.new(1, 0, 0, 16),
		pos = UDim2.fromOffset(0, 39),
		color = Theme.Accent,
		font = Enum.Font.GothamMedium,
		textSize = 11,
		alignX = Enum.TextXAlignment.Center,
		parent = bottomCenter,
	})

	-- Bottom-right: Thumb arc of combat buttons (72px cast buttons, 60px dash)
	local actionCluster = Instance.new("Frame")
	actionCluster.Name = "ActionCluster"
	actionCluster.Size = UDim2.fromOffset(230, 180)
	actionCluster.Position = UDim2.new(1, -12, 1, -12)
	actionCluster.AnchorPoint = Vector2.new(1, 1)
	actionCluster.BackgroundTransparency = 1
	actionCluster.Parent = rootGui

	castButtons[1] = makeCastButton(actionCluster, 1, UDim2.new(1, -4, 1, -4), "LMB / 1")
	castButtons[2] = makeCastButton(actionCluster, 2, UDim2.new(1, -86, 1, -22), "RMB / 2")
	castButtons[3] = makeCastButton(actionCluster, 3, UDim2.new(1, -14, 1, -88), "R / 3")
	castButtons[3].btn.Visible = false

	local dashBtn = Theme.button({
		name = "DashBtn",
		text = "DASH\nShift",
		size = UDim2.fromOffset(60, 60),
		pos = UDim2.new(1, -166, 1, -4),
		anchor = Vector2.new(1, 1),
		bg = Color3.fromRGB(28, 52, 74),
		stroke = Theme.Accent,
		textSize = 12,
		radius = 30,
		parent = actionCluster,
		onClick = function()
			Controls.dash()
		end,
	})
	local dashCdMaskLocal = Instance.new("Frame")
	dashCdMaskLocal.Size = UDim2.fromScale(1, 0)
	dashCdMaskLocal.Position = UDim2.fromScale(0, 1)
	dashCdMaskLocal.AnchorPoint = Vector2.new(0, 1)
	dashCdMaskLocal.BackgroundColor3 = Color3.fromRGB(8, 10, 16)
	dashCdMaskLocal.BackgroundTransparency = 0.4
	dashCdMaskLocal.BorderSizePixel = 0
	Theme.corner(dashCdMaskLocal, 30)
	dashCdMaskLocal.Parent = dashBtn
	dashCdMask = dashCdMaskLocal

	-- Responsive placement so portrait/landscape phones never overlap HUD zones or touch thumbstick
	local function applyViewport()
		local cam = Workspace.CurrentCamera
		if not cam then
			return
		end
		local w = cam.ViewportSize.X
		if w < 620 then
			topLeft.Size = UDim2.fromOffset(math.min(248, w - 20), 96)
			topRight.Position = UDim2.new(1, -8, 0, 108)
			matchFrame.Size = UDim2.fromOffset(math.min(310, w - 20), 82)
			matchFrame.Position = UDim2.new(0.5, 0, 0, 170)
			announceFrame.Size = UDim2.fromOffset(math.min(340, w - 20), 42)
			announceFrame.Position = UDim2.new(0.5, 0, 0, 256)
			toastStack.Position = UDim2.fromOffset(8, 174)
			bottomCenter.Position = UDim2.new(0.5, 0, 1, -188)
			bottomCenter.AnchorPoint = Vector2.new(0.5, 1)
			bottomCenter.Size = UDim2.fromOffset(math.min(240, w - 24), 68)
		elseif w < 960 then
			topLeft.Size = UDim2.fromOffset(244, 98)
			topRight.Position = UDim2.new(1, -10, 0, 8)
			matchFrame.Size = UDim2.fromOffset(320, 82)
			matchFrame.Position = UDim2.new(0.5, 0, 0, 74)
			announceFrame.Size = UDim2.fromOffset(400, 42)
			announceFrame.Position = UDim2.new(0.5, 0, 0, 162)
			toastStack.Position = UDim2.fromOffset(10, 114)
			bottomCenter.Position = UDim2.new(0.5, 0, 1, -10)
			bottomCenter.AnchorPoint = Vector2.new(0.5, 1)
			bottomCenter.Size = UDim2.fromOffset(240, 68)
		else
			topLeft.Size = UDim2.fromOffset(256, 104)
			topRight.Position = UDim2.new(1, -10, 0, 8)
			matchFrame.Size = UDim2.fromOffset(330, 84)
			matchFrame.Position = UDim2.new(0.5, 0, 0, 8)
			announceFrame.Size = UDim2.fromOffset(440, 42)
			announceFrame.Position = UDim2.new(0.5, 0, 0, 100)
			toastStack.Position = UDim2.fromOffset(10, 120)
			bottomCenter.Position = UDim2.new(0.5, 0, 1, -10)
			bottomCenter.AnchorPoint = Vector2.new(0.5, 1)
			bottomCenter.Size = UDim2.fromOffset(250, 68)
		end
	end
	applyViewport()
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(applyViewport)
	end

	-- Live attribute & cooldown update loop
	RunService.RenderStepped:Connect(function()
		local hp = tonumber(LocalPlayer:GetAttribute("HP")) or 100
		local maxHp = math.max(1, tonumber(LocalPlayer:GetAttribute("MaxHP")) or 100)
		hpFill.Size = UDim2.fromScale(math.clamp(hp / maxHp, 0, 1), 1)
		hpLabel.Text = `{math.ceil(hp)} / {math.ceil(maxHp)} HP`
		hpFill.BackgroundColor3 = if hp / maxHp < 0.3 then Theme.Red else Theme.Green

		local aura = tostring(LocalPlayer:GetAttribute("Aura") or "")
		if aura ~= "" then
			auraLabel.Text = `Aura: {aura}`
			auraLabel.TextColor3 = Theme.elementColor(aura)
		else
			auraLabel.Text = `Mode: {tostring(LocalPlayer:GetAttribute("Mode") or "battle")}`
			auraLabel.TextColor3 = Theme.SubText
		end

		local lockName = Controls.lockedTargetName()
		lockLabel.Text = if lockName then `Lock: {lockName}` else ""

		local unbanked = tonumber(LocalPlayer:GetAttribute("Unbanked")) or 0
		unbankedPill.Visible = unbanked > 0
		if unbanked > 0 then
			unbankedLabel.Text = `+{unbanked} run`
		end

		for i, cb in castButtons do
			if cb.btn.Visible then
				cb.cdMask.Size = UDim2.fromScale(1, Controls.slotCooldownFraction(i))
			end
		end
		dashCdMask.Size = UDim2.fromScale(1, Controls.dashCooldownFraction())
	end)
end

function HUD.setState(state: { [string]: any })
	latestState = state
	shardsLabel.Text = `Shards: {tonumber(state.shards) or 0}`

	local isle = tonumber(state.island) or 1
	local isleName = tostring(state.islandName or "Ember Atoll")
	local nextName = tostring(state.nextIslandName or "")
	local frac = math.clamp(tonumber(state.progress) or 0, 0, 1)
	islandLabel.Text = `Isle {isle}: {isleName}`
	progressFill.Size = UDim2.fromScale(frac, 1)
	progressPctLabel.Text = `{math.floor(frac * 100)}%`

	local notes = {}
	if state.coplay == true then
		table.insert(notes, "Co-Play +20%")
	end
	local weekly = state.weekly
	if type(weekly) == "table" and weekly.element then
		table.insert(notes, `{weekly.element} 1.5x XP`)
	end
	local wnext = state.weatherNext
	if type(state.weatherActive) == "table" then
		table.insert(notes, `BOSS: {state.weatherActive.name}`)
	elseif type(wnext) == "table" and wnext.inSeconds then
		table.insert(notes, `{wnext.name} in {Theme.formatDuration(wnext.inSeconds)}`)
	end
	badgeRow.Text = if #notes > 0 then table.concat(notes, " · ") else `Next: {nextName}`

	if state.nextGoal then
		goalBanner.Text = tostring(state.nextGoal)
	end

	-- Update cast slot visuals
	local list: { string } = if type(state.loadout) == "table" then state.loadout :: any else Config.StarterGauntlets
	Controls.setLoadout(list)
	local gauntlets: { [string]: any } = if type(state.gauntlets) == "table" then state.gauntlets :: any else {}
	local slots = tonumber(state.slots) or 2
	for i = 1, 3 do
		local cb = castButtons[i]
		local el = list[i]
		local show = i <= slots and type(el) == "string"
		cb.btn.Visible = show
		if show and type(el) == "string" then
			local g = Config.Gauntlets[el]
			local col = Theme.elementColor(el)
			cb.nameLabel.Text = if g then g.name else el
			cb.nameLabel.TextColor3 = col
			cb.stroke.Color = col
			cb.btn.BackgroundColor3 = col:Lerp(Theme.Bg, 0.78)
			local gs: { [string]: any }? = gauntlets[el]
			local mut = if type(gs) == "table" and type((gs :: any).mutation) == "string"
				then tostring((gs :: any).mutation)
				else ""
			cb.mutLabel.Text = mut
		end
	end
end

function HUD.setMatch(payload: { [string]: any })
	latestMatch = payload
	local kind = tostring(payload.kind or "none")
	if kind == "none" then
		matchFrame.Visible = false
		return
	end
	matchFrame.Visible = true
	if kind == "queue" then
		matchTitle.Text = `Queue: {tostring(payload.what or "")}`
		matchSub.Text = `Match starting in {math.ceil(tonumber(payload.formingIn) or 0)}s (bots fill empty slots)`
		matchHpBg.Visible = false
		matchArmorBg.Visible = false
		matchLeaveBtn.Visible = true
		matchLeaveBtn.Text = "Cancel"
	elseif kind == "ranked" then
		local score: { number } = if type(payload.score) == "table" then payload.score :: any else { 0, 0 }
		local myTeam = tonumber(payload.myTeam) or 1
		local size = tonumber(payload.size) or 1
		local endsIn = tonumber(payload.endsIn) or 0
		matchTitle.Text = `Ranked {size}v{size} — Team {myTeam}`
		local result = payload.result
		matchSub.Text = if type(result) == "string"
			then `{result} ({score[1]} - {score[2]})`
			else `Score {score[1]} - {score[2]} (First to {payload.toWin or 5}) · {Theme.formatDuration(endsIn)}`
		matchHpBg.Visible = false
		matchArmorBg.Visible = false
		matchLeaveBtn.Visible = true
		matchLeaveBtn.Text = "Leave"
	elseif kind == "raid" or kind == "weather" then
		local name = tostring(payload.name or "Boss")
		local hp = tonumber(payload.hp) or 0
		local maxHp = math.max(1, tonumber(payload.maxHp) or 1)
		local armor = tonumber(payload.armor) or 0
		local maxArmor = math.max(1, tonumber(payload.maxArmor) or 1)
		local exposed = payload.exposed == true
		local aura = tostring(payload.aura or "")
		local endsIn = tonumber(payload.endsIn) or 0

		local tag = if kind == "weather"
			then "WEATHER BOSS"
			elseif payload.trial then "AWAKENING TRIAL"
			else "CO-OP RAID"
		matchTitle.Text = `{tag}: {name}`
		if type(payload.result) == "string" then
			matchSub.Text = payload.result
		elseif exposed then
			matchSub.Text = `ARMOR BROKEN! EXPOSED 1.5x DMG · {Theme.formatDuration(endsIn)}`
			matchSub.TextColor3 = Theme.Gold
		else
			matchSub.Text =
				`Aura: {if aura ~= "" then string.upper(aura) else "None"} · Armor {armor}/{maxArmor} (React!) · {Theme.formatDuration(
					endsIn
				)}`
			matchSub.TextColor3 = Theme.Text
		end
		matchHpBg.Visible = true
		matchArmorBg.Visible = true
		matchHpFill.Size = UDim2.fromScale(math.clamp(hp / maxHp, 0, 1), 1)
		matchArmorFill.Size = UDim2.fromScale(math.clamp(armor / maxArmor, 0, 1), 1)
		matchArmorFill.BackgroundColor3 = if exposed then Theme.Gold else Theme.Accent
		matchLeaveBtn.Visible = kind == "raid"
		matchLeaveBtn.Text = "Leave"
	end
end

function HUD.notify(payload: { [string]: any })
	local text = tostring(payload.text or "")
	if text == "" then
		return
	end
	local kind = tostring(payload.kind or "toast")
	local color = if type(payload.color) == "table" then Theme.rgb(payload.color :: any) else Theme.Text
	if kind == "announce" then
		announceSerial += 1
		local mySerial = announceSerial
		announceFrame.Visible = true
		announceText.Text = text
		announceText.TextColor3 = if type(payload.color) == "table" then color else Theme.Gold
		task.delay(4.5, function()
			if announceSerial == mySerial then
				announceFrame.Visible = false
			end
		end)
		return
	end

	-- Keep at most 4 stacked toasts
	local children: { Frame } = {}
	for _, c in toastStack:GetChildren() do
		if c:IsA("Frame") then
			table.insert(children, c)
		end
	end
	if #children >= 4 then
		children[1]:Destroy()
	end

	local strokeColor = if kind == "warn"
		then Theme.Red
		elseif kind == "unlock" then Theme.Gold
		elseif kind == "reward" or kind == "bank" then Theme.Green
		elseif kind == "tester" then Theme.Purple
		else Theme.Accent

	local card = Theme.frame({
		size = UDim2.new(1, 0, 0, 34),
		bg = Theme.Bg,
		alpha = 0.12,
		radius = 8,
		stroke = strokeColor,
		parent = toastStack,
	})
	Theme.pad(card, 6)
	Theme.label({
		text = text,
		size = UDim2.fromScale(1, 1),
		color = if type(payload.color) == "table" then color else Theme.Text,
		textSize = 12,
		wrap = true,
		parent = card,
	})

	task.delay(3.8, function()
		if card.Parent then
			local tween = TweenService:Create(card, TweenInfo.new(0.25), { BackgroundTransparency = 1 })
			tween:Play()
			task.delay(0.26, function()
				if card.Parent then
					card:Destroy()
				end
			end)
		end
	end)
end

function HUD.getState(): { [string]: any }
	return latestState
end

function HUD.getMatch(): { [string]: any }
	return latestMatch
end

return HUD
