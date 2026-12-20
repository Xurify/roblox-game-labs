--!strict
-- Always-on HUD: action buttons with cooldowns, scrap/level, next goal, objective
-- waypoint, event banner, toasts, splashes, wave and boss bars, cash-out.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local Net = require(script.Parent.Net)
local UI = require(script.Parent.UI)

local C = UI.C
local lp = Players.LocalPlayer

local Hud = {}
Hud.openPanel = function(_name: string) end :: (string) -> ()

local screen: ScreenGui
local cds: { [string]: { at: number, len: number } } = {
	swing = { at = 0, len = 0.4 },
	boost = { at = 0, len = 3 },
	special = { at = 0, len = 6 },
}
local cdShades: { [string]: Frame } = {}
local boostBtn: TextButton
local swingBtn: TextButton

-- ── actions ───────────────────────────────────────────────────────────────────
function Hud.act(name: string)
	local cd = cds[name]
	if not cd then
		return
	end
	local now = os.clock()
	if now - cd.at < cd.len - 0.05 then
		return
	end
	if name == "boost" then
		local s = Net.state
		local eq = s and s.slots and s.slots[s.equipped]
		if not (eq and (eq.thrust or 0) > 0) then
			Hud.toast("Add a ROCKET part to boost", "info")
			return
		end
	end
	cd.at = now
	Net.send(name)
end

-- ── toasts / splashes ─────────────────────────────────────────────────────────
local toastList: Frame
function Hud.toast(text: string, tone: string?)
	local color = (C :: any)[tone or "info"] or C.info
	local f = UI.frame(toastList, UDim2.new(1, 0, 0, 34), nil, C.bg)
	f.BackgroundTransparency = 0.15
	f.AutomaticSize = Enum.AutomaticSize.Y
	UI.corner(f, 8)
	UI.stroke(f, color, 2)
	local t = UI.text(f, text, 17, C.text)
	t.AutomaticSize = Enum.AutomaticSize.Y
	t.Size = UDim2.new(1, -16, 0, 0)
	t.Position = UDim2.fromOffset(8, 4)
	UI.pad(f, 4)
	task.delay(3.2, function()
		TweenService:Create(f, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(t, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		task.wait(0.32)
		f:Destroy()
	end)
	local n = #toastList:GetChildren()
	if n > 6 then
		for _, c in toastList:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
				break
			end
		end
	end
end

local splash: Frame
local splashTitle: TextLabel
local splashSub: TextLabel
local splashToken = 0
function Hud.splash(title: string, sub: string?, color: Color3)
	splashToken += 1
	local my = splashToken
	splashTitle.Text = title
	splashTitle.TextColor3 = color
	splashSub.Text = sub or ""
	splash.Visible = true
	local scale = splash:FindFirstChildOfClass("UIScale") :: UIScale
	scale.Scale = 0.6
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(2.6, function()
		if splashToken == my then
			splash.Visible = false
		end
	end)
end

local banner: TextLabel
function Hud.announce(text: string, tone: string?)
	local color = (C :: any)[tone or "rare"] or C.rare
	banner.Text = text
	banner.TextColor3 = color
	banner.Visible = true
	banner.TextTransparency = 0
	local my = text
	task.delay(5, function()
		if banner.Text == my then
			banner.Visible = false
		end
	end)
end

-- ── waypoint to the next objective ───────────────────────────────────────────
local beam: Beam
local function stationPart(key: string): BasePart?
	for _, p in CollectionService:GetTagged("AnvilStation") do
		if p:IsA("BasePart") and p:GetAttribute("Station") == key then
			return p
		end
	end
	return nil
end

local function objective(s: any): (string, string?)
	if s.arena and s.arena.ctx ~= "hub" then
		if s.arena.ctx == "pit" then
			return "Survive waves. CASH OUT any time to bank loot.", nil
		elseif s.arena.ctx == "boss" then
			return "Dodge the red circles. Smash the boss!", nil
		elseif s.arena.ctx == "duel" then
			return "Knock out your rival!", nil
		end
		return "", nil
	end
	if s.tutorial == 0 then
		return "Tap SWING near a dummy: smash 3 training dummies", nil
	elseif s.tutorial == 1 then
		return "Go to the ANVIL (or tap FORGE) and build a Rocket Hammer", "forge"
	elseif s.tutorial == 2 then
		return "Step on the orange WAVE PIT pad and clear wave 1", "portal_pit"
	end
	if s.smelt and s.smelt.left <= 0 then
		return "Your smelt is ready at the Smelter", "smelter"
	end
	return "Next: " .. tostring(s.goal), nil
end

-- ── build ─────────────────────────────────────────────────────────────────────
local scrapLabel: TextLabel
local levelLabel: TextLabel
local xpFill: Frame
local goalLabel: TextLabel
local eventLabel: TextLabel
local arenaBtn: TextButton
local waveLabel: TextLabel
local bossFrame: Frame
local bossFill: Frame
local bossName: TextLabel
local bossModel: Instance? = nil
local vignette: Frame
local lastScrap = -1

local function render()
	local s = Net.state
	if not s then
		return
	end
	if lastScrap >= 0 and s.scrap ~= lastScrap then
		local sc = scrapLabel:FindFirstChildOfClass("UIScale")
		if sc then
			sc.Scale = 1.25
			TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end
	lastScrap = s.scrap
	scrapLabel.Text = string.format("⚙ %d", s.scrap)
	levelLabel.Text = string.format("Lv %d  ·  Day %d", s.level, s.day)
	TweenService:Create(xpFill, TweenInfo.new(0.3), { Size = UDim2.fromScale(math.clamp(s.progress, 0, 1), 1) }):Play()
	local text, target = objective(s)
	goalLabel.Text = text
	local part = target and stationPart(target)
	local char = lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if part and root and root:IsA("BasePart") then
		local a0 = root:FindFirstChild("WaypointFrom")
		if not (a0 and a0:IsA("Attachment")) then
			local na0 = Instance.new("Attachment")
			na0.Name = "WaypointFrom"
			na0.Parent = root
			a0 = na0
		end
		local a1 = part:FindFirstChild("WaypointAttachment")
		if not (a1 and a1:IsA("Attachment")) then
			local na1 = Instance.new("Attachment")
			na1.Name = "WaypointAttachment"
			na1.Position = Vector3.new(0, 3, 0)
			na1.Parent = part
			a1 = na1
		end
		beam.Attachment0 = a0 :: Attachment
		beam.Attachment1 = a1 :: Attachment
		beam.Enabled = true
	else
		beam.Enabled = false
	end
	local eq = s.slots and s.slots[s.equipped]
	local canBoost = eq ~= nil and (eq.thrust or 0) > 0
	boostBtn.BackgroundTransparency = if canBoost then 0.1 else 0.6
	boostBtn.Text = if canBoost then "BOOST" else "BOOST\n(rocket)"
	local a = s.arena or {}
	arenaBtn.Visible = a.ctx == "pit" or a.ctx == "boss" or a.ctx == "duel"
	if a.ctx == "pit" then
		arenaBtn.Text = string.format("CASH OUT  ⚙%d", a.unbanked or 0)
		arenaBtn.BackgroundColor3 = C.good
	else
		arenaBtn.Text = "LEAVE"
		arenaBtn.BackgroundColor3 = C.bad
	end
	if a.ctx ~= "pit" then
		waveLabel.Visible = false
	end
end

function Hud.start()
	-- Hide the default PlayerList so top-right HUD buttons are never obscured.
	local function hidePlayerList()
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		end)
	end
	hidePlayerList()
	task.delay(0.5, hidePlayerList)

	screen = UI.screen("Hud", 5)
	local small = UI.small()

	-- Stats (top-left, shifted clear of CoreGui chat hint bar).
	local statsY = if small then 64 else 80
	local stats = UI.frame(screen, UDim2.fromOffset(250, 0), UDim2.fromOffset(10, statsY), C.bg)
	stats.AutomaticSize = Enum.AutomaticSize.Y
	stats.BackgroundTransparency = 0.25
	UI.corner(stats, 12)
	UI.pad(stats, 8)
	UI.list(stats, false, 4)
	scrapLabel = UI.text(stats, "⚙ 0", 24, C.gold, true)
	scrapLabel.TextXAlignment = Enum.TextXAlignment.Left
	Instance.new("UIScale").Parent = scrapLabel
	levelLabel = UI.text(stats, "Lv 1", 16, C.text, true)
	levelLabel.TextXAlignment = Enum.TextXAlignment.Left
	local bar = UI.frame(stats, UDim2.new(1, 0, 0, 10), nil, C.panel2)
	UI.corner(bar, 5)
	xpFill = UI.frame(bar, UDim2.fromScale(0, 1), nil, C.accent)
	UI.corner(xpFill, 5)
	goalLabel = UI.text(stats, "", 15, C.dim)
	goalLabel.TextXAlignment = Enum.TextXAlignment.Left
	goalLabel.AutomaticSize = Enum.AutomaticSize.Y
	goalLabel.Size = UDim2.fromScale(1, 0)

	-- Menu buttons (top-right row).
	local menu = UI.frame(screen, UDim2.fromOffset(0, 64), UDim2.new(1, -10, 0, 8), C.bg)
	menu.AnchorPoint = Vector2.new(1, 0)
	menu.AutomaticSize = Enum.AutomaticSize.X
	menu.BackgroundTransparency = 1
	local ml = UI.list(menu, true, 6)
	ml.HorizontalAlignment = Enum.HorizontalAlignment.Right
	local function menuBtn(label: string, panel: string, color: Color3)
		UI.button(menu, label, function()
			Hud.openPanel(panel)
		end, color, UDim2.fromOffset(if small then 64 else 78, 60))
	end
	menuBtn("FORGE", "forge", C.accent)
	menuBtn("FIGHT", "fight", C.bad)
	menuBtn("BAG", "bag", C.panel2)
	menuBtn("SHOP", "shop", C.panel2)

	-- Event banner + toasts (top-center).
	eventLabel = UI.text(screen, "", 18, C.fever, true)
	eventLabel.AnchorPoint = Vector2.new(0.5, 0)
	eventLabel.Position = UDim2.new(0.5, 0, 0, 8)
	eventLabel.Size = UDim2.fromOffset(if small then 300 else 420, 26)
	eventLabel.TextStrokeTransparency = 0.3
	banner = UI.text(screen, "", if small then 20 else 26, C.rare, true)
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, 40)
	banner.Size = UDim2.new(0.6, 0, 0, 60)
	banner.TextStrokeTransparency = 0.2
	banner.Visible = false
	toastList = UI.frame(screen, UDim2.fromOffset(if small then 300 else 380, 200), UDim2.new(0.5, 0, 0, 100), C.bg)
	toastList.AnchorPoint = Vector2.new(0.5, 0)
	toastList.BackgroundTransparency = 1
	UI.list(toastList, false, 4)

	-- Wave + boss bar.
	waveLabel = UI.text(screen, "", 28, C.text, true)
	waveLabel.AnchorPoint = Vector2.new(0.5, 0)
	waveLabel.Position = UDim2.new(0.5, 0, 0, 70)
	waveLabel.Size = UDim2.fromOffset(300, 34)
	waveLabel.TextStrokeTransparency = 0.2
	waveLabel.Visible = false
	bossFrame = UI.frame(screen, UDim2.fromOffset(if small then 300 else 460, 30), UDim2.new(0.5, 0, 0, 34), C.bg)
	bossFrame.AnchorPoint = Vector2.new(0.5, 0)
	UI.corner(bossFrame, 8)
	UI.stroke(bossFrame, C.bad, 2)
	bossFill = UI.frame(bossFrame, UDim2.fromScale(1, 1), nil, C.bad)
	UI.corner(bossFill, 8)
	bossName = UI.text(bossFrame, "", 16, C.text, true)
	bossName.Size = UDim2.fromScale(1, 1)
	bossName.TextStrokeTransparency = 0.3
	bossFrame.Visible = false

	-- Splash.
	splash = UI.frame(screen, UDim2.new(0.8, 0, 0, 110), UDim2.fromScale(0.5, 0.36), C.bg)
	splash.AnchorPoint = Vector2.new(0.5, 0.5)
	splash.BackgroundTransparency = 1
	Instance.new("UIScale").Parent = splash
	splashTitle = UI.text(splash, "", if small then 34 else 48, C.gold, true)
	splashTitle.Size = UDim2.new(1, 0, 0, 60)
	splashTitle.TextStrokeTransparency = 0
	splashSub = UI.text(splash, "", 20, C.text, true)
	splashSub.Position = UDim2.fromOffset(0, 62)
	splashSub.TextStrokeTransparency = 0.2
	splash.Visible = false

	-- Hurt vignette.
	vignette = UI.frame(screen, UDim2.fromScale(1, 1), nil, Color3.fromRGB(200, 0, 0))
	vignette.BackgroundTransparency = 1
	vignette.ZIndex = 0
	local grad = Instance.new("UIGradient")
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.25, 1),
		NumberSequenceKeypoint.new(0.75, 1),
		NumberSequenceKeypoint.new(1, 0),
	})
	grad.Parent = vignette

	-- Action cluster (bottom-right, clear of the mobile jump button).
	local function actBtn(name: string, text: string, px: number, color: Color3, pos: UDim2): TextButton
		local b = UI.round(screen, text, px, color, function()
			Hud.act(name)
		end)
		b.Position = pos
		local shade = UI.frame(b, UDim2.fromScale(1, 0), nil, Color3.new(0, 0, 0))
		shade.AnchorPoint = Vector2.new(0, 1)
		shade.Position = UDim2.fromScale(0, 1)
		shade.BackgroundTransparency = 0.45
		UI.corner(shade, px)
		cdShades[name] = shade
		return b
	end
	local sw = if small then 96 else 110
	swingBtn = actBtn("swing", "SWING", sw, C.accent, UDim2.new(1, -(sw / 2 + 120), 1, -(sw / 2 + 24)))
	boostBtn = actBtn("boost", "BOOST", 72, C.info, UDim2.new(1, -66, 1, -(sw + 110)))
	actBtn("special", "SLAM", 72, C.rare, UDim2.new(1, -(sw + 190), 1, -60))

	arenaBtn = UI.button(screen, "CASH OUT", function()
		Net.send("leave")
	end, C.good, UDim2.fromOffset(190, 58))
	arenaBtn.AnchorPoint = Vector2.new(1, 0)
	arenaBtn.Position = UDim2.new(1, -10, 0, 76)
	arenaBtn.Visible = false

	-- Waypoint beam.
	beam = Instance.new("Beam")
	beam.Width0 = 0.6
	beam.Width1 = 0.6
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.Color = ColorSequence.new(C.gold)
	beam.Transparency = NumberSequence.new(0.2, 0.7)
	beam.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	beam.TextureSpeed = 2
	beam.TextureLength = 3
	beam.Enabled = false
	beam.Parent = workspace

	-- Cooldown shades + event clock + boss bar tracking.
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for name, cd in cds do
			local shade = cdShades[name]
			local left = math.clamp(1 - (now - cd.at) / cd.len, 0, 1)
			shade.Size = UDim2.fromScale(1, left)
		end
		if bossModel then
			local hum = bossModel:FindFirstChildOfClass("Humanoid")
			if hum and bossModel.Parent and hum.Health > 0 then
				bossFill.Size = UDim2.fromScale(hum.Health / math.max(1, hum.MaxHealth), 1)
				bossName.Text = string.format("%s  %d", bossModel.Name, math.ceil(hum.Health))
			else
				bossModel = nil
				bossFrame.Visible = false
			end
		end
	end)

	-- Server pushes.
	Net.on("state", render)
	Net.on("clock", function(c)
		local s = Net.state
		if c.fever then
			eventLabel.Text = "🔥 FORGE FEVER  " .. UI.fmtTime(c.feverSecs) .. "  2x scrap & rares"
			eventLabel.TextColor3 = C.fever
		elseif c.meteor then
			eventLabel.Text = "☄ METEOR SHOWER  " .. UI.fmtTime(c.meteorSecs) .. "  grab the shards"
			eventLabel.TextColor3 = C.gold
		else
			eventLabel.Text = string.format(
				"Fever in %s%s",
				UI.fmtTime(c.feverSecs),
				if s and s.weekly then "  ·  " .. s.weekly.name else ""
			)
			eventLabel.TextColor3 = C.dim
		end
		if s and s.tutorial == 1 or s and s.tutorial == 2 then
			render()
		end
	end)
	Net.on("swing", function(d)
		if lp.Character and d.m == lp.Character then
			cds.swing.at = os.clock()
			cds.swing.len = d.cd or 0.4
		end
	end)
	Net.on("toast", function(d)
		Hud.toast(d.text, d.tone)
	end)
	Net.on("royalty", function(d)
		Hud.toast("💰 " .. d.text, "gold")
	end)
	Net.on("announce", function(d)
		Hud.announce(d.text, d.tone)
	end)
	Net.on("win", function(d)
		Hud.splash(d.text, d.sub, C.gold)
	end)
	Net.on("lose", function(d)
		Hud.splash(d.text, d.sub, C.bad)
	end)
	Net.on("levelup", function(d)
		Hud.splash("LEVEL " .. tostring(d.level) .. "!", d.text, C.accent)
	end)
	Net.on("tempered", function(d)
		Hud.splash(
			string.upper(d.name) .. "!",
			if d.rare then "RARE MUTATION" else "Mutation rolled",
			if d.rare then C.rare else C.text
		)
	end)
	Net.on("forged", function(d)
		if d.ok then
			Hud.toast("Forged and equipped!", "good")
		end
	end)
	Net.on("wave", function(d)
		waveLabel.Visible = true
		if d.cleared then
			waveLabel.Text = string.format("WAVE %d CLEARED · next in %ds", d.wave, d.next or 4)
			waveLabel.TextColor3 = C.good
		else
			waveLabel.Text = if d.boss
				then string.format("WAVE %d · BOSS!", d.wave)
				else string.format("WAVE %d", d.wave)
			waveLabel.TextColor3 = if d.boss then C.bad else C.text
		end
	end)
	Net.on("arena", function(d)
		if d.id == "hub" then
			waveLabel.Visible = false
			bossFrame.Visible = false
			bossModel = nil
		elseif d.id == "duel" and d.waiting then
			Hud.toast("Finding a rival...", "info")
		end
	end)
	Net.on("duel", function(d)
		Hud.splash("VS " .. tostring(d.opp), "Fight in " .. tostring(d.count), C.bad)
	end)
	Net.on("bossbar", function(d)
		if d.m then
			bossModel = d.m
			bossFrame.Visible = true
		end
	end)
	Net.on("hurt", function()
		vignette.BackgroundTransparency = 0.55
		TweenService:Create(vignette, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	end)
	Net.on("hit", function(d)
		local sc = swingBtn:FindFirstChildOfClass("UIScale")
		if sc then
			sc.Scale = if d.c then 1.2 else 1.1
			TweenService:Create(sc, TweenInfo.new(0.15), { Scale = 1 }):Play()
		end
	end)
	lp.CharacterAdded:Connect(function()
		task.wait(0.5)
		render()
	end)
end

return Hud
