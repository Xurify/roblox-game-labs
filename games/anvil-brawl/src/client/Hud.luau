--!strict
-- The always-on HUD, in five clusters: what to do next (top left), event or wave (top centre),
-- purse and doors (top right), body heat and level (bottom left), the three moves (bottom right).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Kit = script.Parent.Kit
local Motion = require(Kit.Motion)
local Paint = require(Kit.Paint)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Net = require(script.Parent.Net)
local Sound = require(script.Parent.Sound)
local UI = require(script.Parent.UI)

local P, C = UI.P, UI.C
local lp = Players.LocalPlayer
local V2 = Vector2.new

local Hud = {}
Hud.openPanel = function(_name: string) end :: (string) -> ()
Hud.onCharge = function(_on: boolean, _power: number) end :: (boolean, number) -> ()

local layer: ScreenGui
local goalBox: Frame
local clusters: { GuiObject } = {}

---------------------------------------------------------------------------------------------------- moves

type Move = { at: number, len: number, was: boolean, tile: GuiObject?, mask: Frame?, on: boolean }
local moves: { [string]: Move } = {
	swing = { at = 0, len = 0.4, was = true, on = true },
	boost = { at = 0, len = Config.Swing.BoostCooldown, was = true, on = true },
	special = { at = 0, len = 6, was = true, on = true },
}
local chargeAt: number? = nil
Hud.ChargeTime = 0.8

local function equipped(): any
	local s = Net.state
	return s and s.slots and s.slots[s.equipped]
end

local function spend(name: string): boolean
	local m = moves[name]
	local now = os.clock()
	if not m or now - m.at < m.len - 0.05 then
		return false
	end
	m.at = now
	m.was = false
	return true
end

function Hud.charge(): number
	return if chargeAt then math.clamp((os.clock() - chargeAt) / Hud.ChargeTime, 0, 1) else 0
end

-- Hold to heat the rocket, let go to launch.
function Hud.launchDown()
	local m = moves.boost
	if chargeAt then
		return
	end
	local eq = equipped()
	if not (eq and (eq.thrust or 0) > 0) then
		Hud.toast("Bolt a Rocket onto your weapon to launch", "info")
		Sfx.play("error")
		return
	end
	if os.clock() - m.at < m.len - 0.05 then
		return
	end
	chargeAt = os.clock()
	Sound.charge(true, Hud.ChargeTime)
	Hud.onCharge(true, 0)
end

function Hud.launchUp()
	if not chargeAt then
		return
	end
	local power = Hud.charge()
	chargeAt = nil
	Sound.charge(false)
	Hud.onCharge(false, power)
	if spend("boost") then
		Sfx.play("launch", { power = 0.35 + 0.65 * power })
		Net.send("boost", { c = power })
	end
end

Hud.onSwing = function(): boolean
	return false -- the Big Bell takes the swing while you stand on its pad
end

function Hud.act(name: string)
	if name == "swing" and Hud.onSwing() then
		return
	end
	if name == "boost" then
		Hud.launchDown()
		task.delay(0.12, Hud.launchUp)
		return
	end
	if spend(name) then
		Net.send(name)
	end
end

---------------------------------------------------------------------------------------------------- toasts and big moments

local toastList: Frame
local toastOrder = 0
local TONE_ICON: { [string]: string } = {
	good = "check-large",
	bad = "circle-x",
	info = "hammer-code",
	rare = "star",
	fever = "flame",
	gold = "gift-box",
}
local lastToast, lastToastAt = "", 0
function Hud.toast(text: string, tone: string?)
	if not toastList or (text == lastToast and os.clock() - lastToastAt < 2) then
		return
	end
	lastToast, lastToastAt = text, os.clock()
	text = (string.gsub(text, "%[BOT%] ", ""))
	local color = (C :: any)[tone or "info"] or C.info
	toastOrder += 1
	local holder = UI.group(toastList, UDim2.new(1, 0, 0, if #text > 34 then 68 else 50))
	holder.LayoutOrder = toastOrder
	local f = UI.plate(holder, "tag", UDim2.fromScale(1, 1), UDim2.fromScale(1.3, 0))
	UI.icon(f, TONE_ICON[tone or "info"] or "hammer-code", 28, color, UDim2.new(0, 27, 0.5, 0))
	local t = UI.label(f, text, 23, P.Bone, {
		face = "text",
		x = "left",
		size = UDim2.new(1, -60, 1, -6),
		pos = UDim2.fromOffset(48, 2),
		wrap = true,
	})
	t.TextScaled = false
	Motion.spring(f, { Position = UDim2.fromScale(0, 0) }, 3.4, 0.72)
	task.delay(3.4, function()
		Motion.tween(f, 0.16, { Position = UDim2.fromScale(1.3, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.18)
		Motion.tween(holder, 0.12, { Size = UDim2.fromScale(1, 0) })
		task.wait(0.14)
		holder:Destroy()
	end)
	local kids: { Frame } = {}
	for _, c in toastList:GetChildren() do
		if c:IsA("Frame") then
			table.insert(kids, c)
		end
	end
	if #kids > (if layer:GetAttribute("Forge") then 1 else 3) then
		table.sort(kids, function(a: Frame, b: Frame)
			return a.LayoutOrder < b.LayoutOrder
		end)
		kids[1]:Destroy()
	end
end

-- Stamped lettering that slams into the screen. Queue of one: a newer moment replaces the old one.
local splash: Frame? = nil
local splashToken = 0
function Hud.splash(title: string, sub: string?, color: Color3, small: boolean?)
	splashToken += 1
	local my = splashToken
	if splash then
		splash:Destroy()
	end
	local box = UI.group(layer, UDim2.fromOffset(1100, 190), UDim2.fromScale(0.5, 0.29), V2(0.5, 0.5))
	splash = box
	Screen.autoScale(box, 0.55)
	local inner = UI.group(box, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
	local t = UI.label(inner, title, if small then 64 else 92, Color3.new(1, 1, 1), {
		face = "display",
		size = UDim2.new(1, 0, 0, 100),
		outline = if small then 5 else 7,
	})
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, P.White),
		ColorSequenceKeypoint.new(0.45, color:Lerp(Color3.new(1, 1, 1), 0.25)),
		ColorSequenceKeypoint.new(1, color:Lerp(Color3.fromRGB(150, 30, 20), 0.35)),
	})
	g.Parent = t
	local s = Motion.scaleOf(inner)
	s.Scale = 1.9
	t.TextTransparency = 1
	Motion.tween(t, 0.09, { TextTransparency = 0 })
	Motion.tween(s, 0.13, { Scale = 0.95 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Sfx.play("stamp")
	task.delay(0.13, function()
		if splashToken ~= my then
			return
		end
		Motion.spring(s, { Scale = 1 }, 5, 0.4)
		Motion.shake(0.22)
		local at = UI.center(t)
		for i = -3, 3 do
			UI.sparks(at + V2(i * 70, 34), 5, 0.8)
		end
		if sub and sub ~= "" then
			local w = math.clamp(#sub * 11 + 60, 180, 900)
			local tag = UI.plate(inner, "tag", UDim2.fromOffset(w, 44), UDim2.new(0.5, 0, 0, 112), V2(0.5, 0))
			UI.label(tag, sub, 21, P.Bone, { face = "text", size = UDim2.new(1, 0, 1, -2) })
			Motion.enter(tag, 0.4, 4, 0.6)
		end
	end)
	task.delay(if small then 1.5 else 2.3, function()
		if splashToken == my then
			Motion.tween(s, 0.14, { Scale = 0.6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			for _, d in inner:GetDescendants() do
				if d:IsA("TextLabel") then
					Motion.tween(d, 0.12, { TextTransparency = 1 })
				elseif d:IsA("ImageLabel") then
					Motion.tween(d, 0.12, { ImageTransparency = 1 })
				elseif d:IsA("UIStroke") then
					Motion.tween(d, 0.12, { Transparency = 1 })
				end
			end
			task.wait(0.16)
			if splashToken == my then
				box:Destroy()
				splash = nil
			end
		end
	end)
end

-- Server-wide news on an enamel banner that swings down from the top edge.
local banner: Frame? = nil
function Hud.announce(text: string, tone: string?)
	if banner then
		banner:Destroy()
	end
	local w = math.clamp(#text * 10 + 90, 300, 760)
	local f = UI.group(layer, UDim2.fromOffset(w, 50), UDim2.new(0.5, 0, 0, -80), V2(0.5, 0))
	banner = f
	Screen.autoScale(f, 0.7)
	UI.back(f, if tone == "rare" or tone == "fever" then "coral" else "teal")
	UI.icon(f, TONE_ICON[tone or "rare"] or "megaphone-cheer", 26, P.Molten, UDim2.new(0, 32, 0.5, -1))
	UI.label(f, text, 20, P.Bone, {
		face = "text",
		size = UDim2.new(1, -74, 1, -2),
		pos = UDim2.fromOffset(56, 0),
		wrap = true,
	})
	Motion.spring(f, { Position = UDim2.new(0.5, 0, 0, 118) }, 2.6, 0.55)
	f.Rotation = 4
	Motion.spring(f, { Rotation = 0 }, 2, 0.25)
	task.delay(4.5, function()
		if banner == f then
			Motion.tween(
				f,
				0.2,
				{ Position = UDim2.new(0.5, 0, 0, -90) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			task.wait(0.22)
			f:Destroy()
			if banner == f then
				banner = nil
			end
		end
	end)
end

-- A great blow, stamped into a dark plate: the count in hot metal, one bounce, gone.
local blowToken = 0
local blow: Frame? = nil
function Hud.blow(n: number)
	blowToken += 1
	local my = blowToken
	if blow then
		blow:Destroy()
	end
	local box = UI.group(layer, UDim2.fromOffset(470, 132), UDim2.fromScale(0.5, 0.25), V2(0.5, 0.5))
	blow = box
	Screen.autoScale(box, 0.6)
	local slab = UI.plate(box, "iron", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
	slab.Rotation = -2
	UI.label(slab, tostring(n), 104, P.Molten, {
		face = "display",
		stamp = true,
		size = UDim2.fromOffset(130, 118),
		pos = UDim2.fromOffset(34, 2),
		outline = 5,
	})
	UI.label(slab, "in one blow", 46, P.Bone, {
		face = "display",
		stamp = true,
		x = "left",
		size = UDim2.new(1, -176, 1, -8),
		pos = UDim2.fromOffset(166, 2),
	})
	local s = Motion.scaleOf(slab)
	s.Scale = 1.9
	Motion.tween(s, 0.12, { Scale = 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.12, function()
		if blowToken ~= my then
			return
		end
		Sfx.play("stamp")
		Motion.shake(0.3)
		Motion.spring(s, { Scale = 1 }, 4, 0.45)
		for i = -2, 2 do
			UI.sparks(UI.center(slab) + V2(i * 90, 50), 6, 0.9)
		end
	end)
	task.delay(1.7, function()
		if blowToken == my then
			Motion.tween(
				box,
				0.16,
				{ Position = UDim2.fromScale(0.5, -0.2) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			task.wait(0.18)
			if blowToken == my then
				box:Destroy()
				blow = nil
			end
		end
	end)
end

-- The count of the last blow gets the stage first; banners about it wait their turn.
local function afterBlow()
	task.wait(0.35)
	if blow then
		task.wait(1.35)
	end
end

-- The goal chip steps aside while something else is telling you what to do.
function Hud.quiet(on: boolean)
	if goalBox then
		goalBox.Visible = not on
	end
end

---------------------------------------------------------------------------------------------------- objective

local function station(key: string): BasePart?
	for _, p in CollectionService:GetTagged("AnvilStation") do
		if p:IsA("BasePart") and p:GetAttribute("Station") == key then
			return p
		end
	end
	return nil
end

local function objective(s: any): (string, string, string?)
	if s.arena and s.arena.ctx ~= "hub" then
		if s.arena.ctx == "pit" then
			if s.tutorial == 2 then
				return "Hold Launch, aim at the pile, let go", "flame", nil
			end
			local n = s.arena.unbanked or 0
			if n > 0 then
				return UI.fmt(n) .. " scrap at risk", "wallet", nil
			end
			return "Smash them for scrap", "hammer-code", nil
		elseif s.arena.ctx == "boss" then
			return "Leave the pink circle, then hit back", "crown", nil
		elseif s.arena.ctx == "duel" then
			return "Knock out your rival", "sword", nil
		end
	end
	if s.tutorial == 0 then
		return "Smash the three dummies", "hammer-code", "dummy"
	elseif s.tutorial == 1 then
		return "Bolt a rocket onto your hammer", "flame", "forge"
	elseif s.tutorial == 2 then
		return "Jump into the pit", "sword", "portal_pit"
	end
	if s.smelt and s.smelt.left <= 0 then
		return "Your ore has melted. Collect it", "fire", "smelter"
	end
	-- after the lesson: always one concrete next thing, nearest win first
	local best = s.bestWave or 0
	if best > 0 and s.bell and s.bell.swings == 0 then
		return "Swing at the big bell", "hammer-code", "bell"
	end
	if best < 5 then
		return string.format("Survive wave %d in the Pit", if best < 3 then 3 else 5), "sword", "portal_pit"
	end
	for _, b in s.bossTiers or {} do
		if b.open and b.kills == 0 then
			return "Bring down the " .. b.name, "crown", "portal_boss"
		end
	end
	if s.day <= 3 and s.bell and s.bell.best < Config.Bell.Marks[3].h then
		return string.format("Beat %s: %.1f m", s.bell.next.name, s.bell.next.h), "hammer-code", "bell"
	end
	if (s.duelWins or 0) == 0 then
		return "Win your first duel", "sword", "portal_duel"
	end
	if s.day <= 3 and s.bell and s.bell.best < Config.Bell.Top then
		return string.format("Ring the Big Bell: %d m", Config.Bell.Top), "hammer-code", "bell"
	end
	if s.smelt == nil then
		for _, n in s.ores or {} do
			if n > 0 then
				return "Melt your ore before you go", "fire", "smelter"
			end
		end
	end
	return string.format("Beat your best: wave %d", best + 1), "trophy", "portal_pit"
end

---------------------------------------------------------------------------------------------------- build

local scrapLabel: TextLabel
local scrapTag: Frame
local goalTag: Frame
local goalLabel: TextLabel
local goalIcon: Frame
local levelLabel: TextLabel
local health: UI.Bar
local healthLabel: TextLabel
local xpBar: UI.Bar
local xpLabel: TextLabel
local eventTag: Frame
local eventOn = false
local eventLabel: TextLabel
local eventIcon: Frame
local waveTag: Frame
local waveLabel: TextLabel
local waveCap: TextLabel
local cashBtn: UI.Button
local bossBox: Frame
local bossBar: UI.Bar
local bossName: TextLabel
local bossModel: Instance? = nil
local rival: any = nil -- the big foe of an arena, shown once we stand in it
local vignette: ImageLabel
local forgeBtn: UI.Button
local shownScrap = -1
local shownStake = 0
local shownGoal, shownIcon = "", ""
local beam: Beam
local arrow: BillboardGui
local ctx = "hub"

local function setGoal(text: string, icon: string)
	if text == shownGoal and icon == shownIcon then
		return
	end
	shownGoal, shownIcon = text, icon
	goalLabel.Text = text
	UI.clear(goalIcon)
	UI.icon(goalIcon, if icon == "fire" then "flame" else icon, 34, P.EmberDeep)
	local w = math.clamp(
		game:GetService("TextService"):GetTextSize(text, 32, Enum.Font.DenkOne, V2(1000, 40)).X + 108,
		240,
		600
	)
	Motion.spring(goalTag, { Size = UDim2.fromOffset(w, 66) }, 3, 0.7)
	Motion.pop(goalTag, 0.12)
end

local function attach(host: BasePart, name: string, y: number): Attachment
	local a = host:FindFirstChild(name)
	if a and a:IsA("Attachment") then
		return a
	end
	local n = Instance.new("Attachment")
	n.Name = name
	n.Position = Vector3.new(0, y, 0)
	n.Parent = host
	return n
end

local function nearestDummy(root: BasePart): BasePart?
	local best, bd = nil, 200
	for _, m in CollectionService:GetTagged("AnvilFoe") do
		if m:IsA("Model") and m:GetAttribute("Kind") == "dummy" and m.PrimaryPart then
			local h = m:FindFirstChildOfClass("Humanoid")
			local d = ((m.PrimaryPart :: BasePart).Position - root.Position).Magnitude
			if h and h.Health > 0 and d < bd then
				best, bd = m.PrimaryPart, d
			end
		end
	end
	return best
end

local function guide()
	local s = Net.state
	local char = lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not s or not (root and root:IsA("BasePart")) then
		beam.Enabled = false
		arrow.Enabled = false
		return
	end
	local _, _, target = objective(s)
	local part = if target == "dummy" then nearestDummy(root) elseif target then station(target) else nil
	if target == "forge" and layer:GetAttribute("Forge") then
		part = nil
	end
	if part then
		beam.Attachment0 = attach(root, "WaypointFrom", -2.2)
		beam.Attachment1 = attach(part, "WaypointTo", -part.Size.Y / 2 + 0.4)
		beam.Enabled = target ~= "dummy" and (part.Position - root.Position).Magnitude > 9
		arrow.Adornee = part
		arrow.Enabled = true
	else
		beam.Enabled = false
		arrow.Enabled = false
	end
end

local function nextUnlock(s: any): string
	local best, bl = nil, 99
	for _, id in Config.PartOrder do
		if not table.find(s.unlocked or {}, id) then
			local def = Config.Parts[id]
			if def.unlockLevel < bl then
				best, bl = def, def.unlockLevel
			end
		end
	end
	if best then
		if bl > s.level then
			return string.format("%s at level %d", best.name, bl)
		end
		-- nothing to earn by level right now: the next name on the bell tower is always in reach
		if s.day <= 3 and s.bell then
			return string.format("Beat %s: %.1f m", s.bell.next.name, s.bell.next.h)
		end
		return string.format("%s on day %d", best.name, best.unlockDay or 4)
	end
	return string.format("Level %d", s.level + 1)
end

local function render()
	local s = Net.state
	if not s then
		return
	end
	if shownScrap < 0 then
		scrapLabel.Text = UI.fmt(s.scrap)
	elseif s.scrap ~= shownScrap then
		Motion.count(scrapLabel, shownScrap, s.scrap, 0.5, UI.fmt)
		Motion.pop(scrapTag, if s.scrap > shownScrap then 0.16 else 0.06)
	end
	shownScrap = s.scrap
	levelLabel.Text = tostring(s.level)
	xpBar.set(s.progress)
	xpLabel.Text = nextUnlock(s)
	setGoal(objective(s))
	local can = (equipped() and (equipped().thrust or 0) > 0) == true
	local m = moves.boost
	if m.on ~= can then
		m.on = can
	end
	local a = s.arena or {}
	ctx = a.ctx or "hub"
	local inside = ctx ~= "hub"
	cashBtn.root.Visible = inside
	forgeBtn.root.Visible = not inside
	eventTag.Visible = eventOn and not inside
	if ctx == "pit" then
		local n = a.unbanked or 0
		cashBtn.setText(if n > 0 then "Cash out " .. UI.fmt(n) else "Leave pit")
		-- the more there is to lose, the bigger the way out
		local heat = math.clamp(math.log10(1 + n) / 2.4, 0, 1)
		local w, h = if UI.desktop() then 206 else 170, 46
		if n > shownStake then
			Motion.pop(cashBtn.root, 0.1)
		end
		shownStake = n
		Motion.spring(cashBtn.root, { Size = UDim2.fromOffset(w + 84 * heat, h + 26 * heat) }, 3, 0.6)
		cashBtn.label.TextSize = 22 + math.floor(10 * heat)
	else
		cashBtn.setText("Leave")
		cashBtn.root.Size = UDim2.fromOffset(if UI.desktop() then 206 else 170, 46)
		cashBtn.label.TextSize = 22
	end
	if ctx ~= "pit" then
		waveTag.Visible = false
	end
	guide()
end

local function cog(px: number): (number, number) -> (number, number, number, number)
	return function(x: number, y: number)
		local dx, dy = (x - px / 2) / (px / 2), (y - px / 2) / (px / 2)
		local r = math.sqrt(dx * dx + dy * dy)
		local a = math.atan2(dy, dx)
		local tooth = Paint.smooth(-0.25, 0.25, math.cos(a * 10))
		local edge = 0.8 + 0.15 * tooth
		local alpha = math.clamp((edge - r) * px / 3, 0, 1)
		if alpha <= 0 then
			return 0, 0, 0, 0
		end
		local light = 0.86 - 0.34 * dy - 0.16 * dx + 0.06 * Paint.fbm(x / 11, y / 11, 4)
		if r < 0.62 then
			local k = Paint.smooth(0.62, 0.56, r)
			local d = 0.95 + 0.25 * dy
			return 0.14 * d * k + 0.4 * (1 - k), 0.11 * d * k + 0.24 * (1 - k), 0.17 * d * k + 0.12 * (1 - k), alpha
		end
		local rim = Paint.smooth(edge, edge - 0.07, r)
		return 0.87 * light * rim + 0.16 * (1 - rim),
			0.62 * light * rim + 0.08 * (1 - rim),
			0.3 * light * rim + 0.08 * (1 - rim),
			alpha
	end
end

local function moveTile(name: string, icon: string, key: string, title: string, px: number, pos: UDim2)
	local b = Instance.new("ImageButton")
	b.Name = title
	b.BackgroundTransparency = 1
	b.ImageTransparency = 1
	b.AutoButtonColor = false
	b.Size = UDim2.fromOffset(px, px)
	b.AnchorPoint = V2(1, 1)
	b.Position = pos
	UI.back(b, "bar")
	local mask = UI.group(b, UDim2.new(1, 20, 1, 20), UDim2.new(0.5, 0, 1, 10), V2(0.5, 1))
	mask.ClipsDescendants = true
	mask.ZIndex = 2
	local face = UI.group(mask, UDim2.fromOffset(px, px), UDim2.new(0.5, 0, 1, -10), V2(0.5, 1))
	UI.back(face, "hot")
	local top = UI.group(b, UDim2.fromScale(1, 1))
	top.ZIndex = 4
	UI.icon(top, icon, px * 0.5, P.White, UDim2.fromScale(0.5, if UI.desktop() then 0.46 else 0.42))
	if UI.desktop() then
		UI.keycap(top, key, 28, UDim2.new(0.5, 0, 1, 2))
		UI.label(top, title, 17, P.White, {
			face = "display",
			size = UDim2.new(1, 0, 0, 20),
			pos = UDim2.fromOffset(0, -22),
			outline = 3,
		})
	else
		UI.label(
			top,
			title,
			16,
			P.White,
			{ face = "display", size = UDim2.new(1, 0, 0, 20), pos = UDim2.new(0, 0, 1, -25), outline = 2 }
		)
	end
	Motion.button(b)
	b.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
			if name == "boost" then
				Hud.launchDown()
			else
				Hud.act(name)
			end
		end
	end)
	b.InputEnded:Connect(function(io)
		if
			name == "boost"
			and (io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch)
		then
			Hud.launchUp()
		end
	end)
	local m = moves[name]
	m.tile, m.mask = b, mask
	return b
end

function Hud.show(on: boolean)
	for _, c in clusters do
		local home = c:GetAttribute("Home") :: UDim2
		local away = c:GetAttribute("Away") :: UDim2
		if on then
			c.Position = away
			Motion.spring(c, { Position = home }, 2.6, 0.7)
		else
			Motion.tween(c, 0.16, { Position = away }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end
end

local function cluster(c: GuiObject, away: UDim2)
	c:SetAttribute("Home", c.Position)
	c:SetAttribute("Away", c.Position + away)
	c.Position += away
	table.insert(clusters, c)
end

function Hud.start()
	Screen.hideCore()
	Screen.closeChat()
	layer = UI.screen("Hud", 5)

	-- what to do next -------------------------------------------------------------------------
	goalBox = UI.group(layer, UDim2.fromOffset(600, 66), UDim2.fromOffset(18, 72))
	Screen.autoScale(goalBox, 0.72)
	goalTag = UI.plate(goalBox, "bone", UDim2.fromOffset(300, 66))
	goalIcon = UI.group(goalTag, UDim2.fromOffset(62, 64))
	goalLabel = UI.label(goalTag, "", 32, Color3.fromRGB(84, 34, 26), {
		face = "display",
		x = "left",
		size = UDim2.new(1, -66, 1, -2),
		pos = UDim2.fromOffset(62, 0),
	})
	cluster(goalBox, UDim2.fromOffset(-600, 0))

	-- purse and doors -------------------------------------------------------------------------
	local right = UI.group(layer, UDim2.fromOffset(520, 46), UDim2.new(1, -16, 0, 10), V2(1, 0))
	Screen.autoScale(right, 0.86)
	local rl = UI.list(right, true, 12)
	rl.HorizontalAlignment = Enum.HorizontalAlignment.Right
	rl.VerticalAlignment = Enum.VerticalAlignment.Center
	scrapTag = UI.plate(right, "tag", UDim2.fromOffset(136, 46))
	scrapTag.Name = "Purse"
	scrapTag.LayoutOrder = 1
	UI.nut(scrapTag, 34, UDim2.new(0, 26, 0.5, -1))
	scrapLabel = UI.label(scrapTag, "0", 28, P.Molten, {
		x = "right",
		size = UDim2.new(1, -60, 1, -2),
		pos = UDim2.fromOffset(46, 0),
	})
	forgeBtn = UI.hot(right, "Forge", UDim2.fromOffset(if UI.desktop() then 146 else 118, 46), function()
		Hud.openPanel("forge")
	end, { key = "B", px = 24, icon = "hammer-code" })
	forgeBtn.root.LayoutOrder = 2
	cashBtn = UI.hot(right, "Leave", UDim2.fromOffset(if UI.desktop() then 206 else 170, 46), function()
		Net.send("leave")
	end, { key = "C", px = 22 })
	cashBtn.root.LayoutOrder = 2
	cashBtn.root.Visible = false
	local menuBtn = UI.cold(
		right,
		if UI.desktop() then "Menu" else "",
		UDim2.fromOffset(if UI.desktop() then 132 else 60, 46),
		function()
			Hud.openPanel("fight")
		end,
		{ key = "M", px = 22, icon = if UI.desktop() then nil else "backpack" }
	)
	menuBtn.root.LayoutOrder = 3
	cluster(right, UDim2.fromOffset(0, -90))

	-- body heat and level ---------------------------------------------------------------------
	local body = UI.group(layer, UDim2.fromOffset(370, 92), UDim2.new(0, 20, 1, -18), V2(0, 1))
	Screen.autoScale(body, 0.72)
	local medal = Instance.new("ImageLabel")
	medal.BackgroundTransparency = 1
	medal.Size = UDim2.fromOffset(92, 92)
	medal.ZIndex = 3
	medal.Parent = body
	task.spawn(function()
		local content = Paint.image(136, 136, cog(136))
		if content then
			(medal :: any).ImageContent = content
		end
	end)
	levelLabel = UI.label(medal, "1", 38, P.Bone, { size = UDim2.new(1, 0, 1, -4), stamp = true, z = 4 })
	health = UI.heatBar(body, UDim2.fromOffset(276, 34), UDim2.fromOffset(84, 14))
	healthLabel = UI.label(health.root, "100", 24, P.White, {
		x = "left",
		size = UDim2.new(1, -28, 1, -2),
		pos = UDim2.fromOffset(18, 0),
		outline = 2.5,
		z = 5,
	})
	xpBar = UI.heatBar(body, UDim2.fromOffset(246, 15), UDim2.fromOffset(84, 51), nil, "teal")
	xpLabel = UI.label(body, "", 23, P.Bone, {
		face = "text",
		x = "left",
		size = UDim2.fromOffset(290, 28),
		pos = UDim2.fromOffset(94, 67),
		outline = 2,
	})
	cluster(body, UDim2.fromOffset(-460, 0))

	-- moves -----------------------------------------------------------------------------------
	local hands: Frame
	if UI.desktop() then
		hands = UI.group(layer, UDim2.fromOffset(310, 100), UDim2.new(1, -26, 1, -28), V2(1, 1))
		Screen.autoScale(hands)
		moveTile("swing", "hammer-code", "LMB", "Swing", 84, UDim2.new(1, -204, 1, 0)).Parent = hands
		moveTile("boost", "flame", "Shift", "Launch", 84, UDim2.new(1, -102, 1, 0)).Parent = hands
		moveTile("special", "lightning-bolt", "R", "Slam", 84, UDim2.fromScale(1, 1)).Parent = hands
	else
		hands = UI.group(layer, UDim2.fromOffset(330, 230), UDim2.new(1, -14, 1, -12), V2(1, 1))
		Screen.autoScale(hands, 0.92)
		moveTile("swing", "hammer-code", "", "Swing", 100, UDim2.new(1, -112, 1, 0)).Parent = hands
		moveTile("boost", "flame", "", "Launch", 84, UDim2.new(1, -8, 1, -112)).Parent = hands
		moveTile("special", "lightning-bolt", "", "Slam", 76, UDim2.new(1, -226, 1, -6)).Parent = hands
	end
	cluster(hands, UDim2.fromOffset(420, 0))

	-- event or wave ---------------------------------------------------------------------------
	local top = UI.group(layer, UDim2.fromOffset(640, 110), UDim2.fromScale(0.5, 0), V2(0.5, 0))
	Screen.autoScale(top, 0.72)
	eventTag = UI.plate(top, "tag", UDim2.fromOffset(290, 46), UDim2.new(0.5, 0, 0, 12), V2(0.5, 0))
	Screen.onLayout(function() -- a phone has less room between Roblox's buttons and the purse
		eventTag.Position = UDim2.new(0.5, if Screen.compact() then -48 else 0, 0, 12)
	end)
	eventIcon = UI.group(eventTag, UDim2.fromOffset(44, 40))
	eventLabel = UI.label(
		eventTag,
		"",
		22,
		P.Bone,
		{ face = "text", size = UDim2.new(1, -56, 1, -2), pos = UDim2.fromOffset(42, 0) }
	)
	waveTag = UI.group(top, UDim2.fromOffset(150, 98), UDim2.new(0.5, 0, 0, -6), V2(0.5, 0))
	for _, x in { 26, 124 } do -- hanging chains
		for i = 0, 1 do
			local link = UI.frame(waveTag, UDim2.fromOffset(9, 15), UDim2.fromOffset(x, i * 11 - 2), P.IronDark)
			link.AnchorPoint = V2(0.5, 0)
			link.BackgroundTransparency = 1
			UI.corner(link, 5)
			UI.stroke(link, if i == 0 then P.IronPale else P.Iron, 3)
		end
	end
	local plate = UI.plate(waveTag, "iron", UDim2.fromOffset(150, 78), UDim2.fromOffset(0, 18))
	waveCap = UI.label(
		plate,
		"WAVE",
		18,
		P.BoneDim,
		{ face = "display", size = UDim2.new(1, 0, 0, 18), pos = UDim2.fromOffset(0, 8) }
	)
	waveLabel = UI.label(
		plate,
		"1",
		48,
		P.Molten,
		{ size = UDim2.new(1, 0, 0, 48), pos = UDim2.fromOffset(0, 23), stamp = true }
	)
	waveTag.Visible = false
	bossBox = UI.group(top, UDim2.fromOffset(600, 76), UDim2.new(0.5, 0, 0, 10), V2(0.5, 0))
	bossName = UI.label(bossBox, "", 32, P.Bone, { size = UDim2.new(1, 0, 0, 36), outline = 3 })
	bossBar = UI.heatBar(bossBox, UDim2.fromOffset(560, 30), UDim2.new(0.5, 0, 0, 40), V2(0.5, 0), "boss")
	bossBox.Visible = false
	cluster(top, UDim2.fromOffset(0, -170))

	-- toasts ----------------------------------------------------------------------------------
	toastList = UI.group(UI.screen("Toasts", 60), UDim2.fromOffset(380, 320), UDim2.new(1, -18, 0, 150), V2(1, 0))
	Screen.autoScale(toastList, 0.78)
	UI.list(toastList, false, 10)

	-- hurt glow -------------------------------------------------------------------------------
	local bleed = UI.screen("Hurt", 2, true)
	vignette = Instance.new("ImageLabel")
	vignette.BackgroundTransparency = 1
	vignette.Size = UDim2.fromScale(1, 1)
	vignette.ImageColor3 = Color3.fromRGB(255, 70, 30)
	vignette.ImageTransparency = 1
	vignette.Parent = bleed
	task.spawn(function()
		local content = Paint.image(96, 54, function(x, y)
			local dx, dy = (x - 48) / 48, (y - 27) / 27
			local e = math.max(math.abs(dx) ^ 3, math.abs(dy) ^ 3)
			return 1, 1, 1, math.clamp((e - 0.35) * 0.95, 0, 1)
		end)
		if content then
			(vignette :: any).ImageContent = content
		end
	end)

	-- trail of light to the next thing --------------------------------------------------------
	beam = Instance.new("Beam")
	beam.Width0 = 1.6
	beam.Width1 = 2.6
	beam.FaceCamera = false
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Color = ColorSequence.new(P.Ember, P.Molten)
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.25),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	beam.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	beam.TextureMode = Enum.TextureMode.Wrap
	beam.TextureSpeed = 1.6
	beam.TextureLength = 2.4
	beam.Enabled = false
	beam.Parent = workspace
	arrow = Instance.new("BillboardGui")
	arrow.Size = UDim2.fromOffset(56, 56)
	arrow.StudsOffsetWorldSpace = Vector3.new(0, 5.5, 0)
	arrow.AlwaysOnTop = true
	arrow.LightInfluence = 0
	arrow.Enabled = false
	arrow.ResetOnSpawn = false
	arrow.Parent = UI.playerGui()
	local tip = UI.icon(arrow, "chevron-large-down", 46, P.Molten)
	local ts = Instance.new("UIStroke")
	ts.Thickness = 4
	ts.Color = Color3.fromRGB(70, 22, 20)
	ts.Parent = tip

	-- per frame -------------------------------------------------------------------------------
	local guideAt = 0
	local lastHp = -1
	local lastChar: Model? = nil
	local cachedHum: Humanoid? = nil
	local lastBossModel: Instance? = nil
	local bossHum: Humanoid? = nil
	local lastBossHp = -1
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if arrow.Enabled then
			tip.Position = UDim2.new(0.5, 0, 0.5, math.sin(now * 5) * 5)
		end
		for name, m in moves do
			local k = math.clamp((now - m.at) / m.len, 0, 1)
			if name == "boost" and not m.on then
				k = 0
			end
			local done = k >= 1
			if m.mask and (not done or not m.was) then
				m.mask.Size = UDim2.new(1, 20, k, if k > 0 then 20 else 0)
				if done and not m.was and m.tile then
					if name ~= "swing" then
						Motion.pop(m.tile, 0.2)
						UI.sparks(UI.center(m.tile), 8, 0.6)
						Sfx.play("tapUi", { vol = 0.6 })
					end
				end
			end
			m.was = done
		end
		if chargeAt then
			Hud.onCharge(true, Hud.charge())
		end
		local char = lp.Character
		if char ~= lastChar then
			lastChar = char
			cachedHum = if char then char:FindFirstChildOfClass("Humanoid") else nil
		elseif char and not (cachedHum and cachedHum.Parent == char) then
			cachedHum = char:FindFirstChildOfClass("Humanoid")
		end
		local hum = cachedHum
		if hum and hum.Health ~= lastHp then
			lastHp = hum.Health
			local f = hum.Health / math.max(1, hum.MaxHealth)
			health.set(f)
			healthLabel.Text = tostring(math.ceil(hum.Health))
		end
		if rival and ctx == rival.c and rival.m.Parent then
			bossModel = rival.m
			bossName.Text = rival.name or rival.m.Name
			rival = nil
			bossBox.Visible = true
			waveTag.Visible = false
			bossBar.set(1, true)
			lastBossModel = nil
			bossHum = nil
			lastBossHp = -1
			Motion.enter(bossBox, 0.5, 3, 0.55)
		end
		if bossModel then
			if bossModel ~= lastBossModel or not (bossHum and bossHum.Parent == bossModel) then
				lastBossModel = bossModel
				bossHum = (bossModel :: any):FindFirstChildOfClass("Humanoid") :: Humanoid?
				lastBossHp = -1
			end
			local bh = bossHum
			if bh and bossModel.Parent and bh.Health > 0 then
				if bh.Health ~= lastBossHp then
					lastBossHp = bh.Health
					bossBar.set(bh.Health / math.max(1, bh.MaxHealth))
				end
			else
				bossModel = nil
				lastBossModel = nil
				bossHum = nil
				bossBox.Visible = false
				waveTag.Visible = ctx == "pit"
			end
		end
		if now > guideAt then
			guideAt = now + 0.25
			guide()
		end
	end)

	-- pushes ----------------------------------------------------------------------------------
	Net.on("state", render)
	local eventKind = ""
	Net.on("clock", function(c)
		local kind, text
		if c.fever then
			kind, text = "fever", "Forge Fever: double scrap " .. UI.fmtTime(c.feverSecs)
		elseif c.meteor then
			kind, text = "meteor", "Falling ore " .. UI.fmtTime(c.meteorSecs)
		else
			kind, text = "wait", "Forge Fever in " .. UI.fmtTime(c.feverSecs)
		end
		eventLabel.Text = text
		-- a countdown only matters when it is about to run out
		eventOn = kind ~= "wait" or c.feverSecs <= 90
		eventTag.Visible = eventOn and ctx == "hub"
		if kind ~= eventKind then
			eventKind = kind
			UI.clear(eventIcon)
			UI.icon(
				eventIcon,
				if kind == "meteor" then "star" elseif kind == "fever" then "flame" else "clock",
				24,
				if kind == "wait" then P.BoneDim else P.Molten
			)
			local w = if kind == "fever" then 300 else 232
			Motion.spring(eventTag, { Size = UDim2.fromOffset(w, 42) }, 3, 0.7)
			eventLabel.TextColor3 = if kind == "wait" then P.Bone else P.Molten
		end
	end)
	Net.on("swing", function(d)
		if lp.Character and d.m == lp.Character then
			moves.swing.at = os.clock()
			moves.swing.len = d.cd or 0.4
		end
	end)
	Net.on("toast", function(d)
		Hud.toast(d.text, d.tone)
		Sfx.play(if d.tone == "bad" then "error" elseif d.tone == "good" then "reward" else "tapUi")
	end)
	Net.on("royalty", function(d)
		Hud.toast(d.text, "gold")
		Sfx.play("coin")
	end)
	Net.on("announce", function(d)
		Hud.announce(d.text, d.tone)
		Sfx.play("bellows")
	end)
	local wonAt = -10
	Net.on("win", function(d)
		-- the bench has its own fanfare: keep the news for when the player looks up from it
		local t0 = os.clock()
		while layer:GetAttribute("Forge") and os.clock() - t0 < 8 do
			task.wait(0.1)
		end
		wonAt = os.clock()
		afterBlow()
		Hud.splash(d.text, d.sub, P.Molten)
		Sound.fanfare(true)
		UI.fly(layer.AbsoluteSize / 2, scrapTag, 9, function()
			Sfx.play("scrap")
			Motion.pop(scrapTag, 0.08)
		end)
	end)
	Net.on("lose", function(d)
		Hud.splash(d.text, d.sub, Color3.fromRGB(150, 160, 190))
		Sfx.play("snuff")
	end)
	Net.on("levelup", function(d)
		afterBlow()
		Hud.splash("Level " .. tostring(d.level), d.text, P.Ember)
		Sound.fanfare(true)
	end)
	Net.on("wave", function(d)
		if d.cleared then
			task.spawn(function()
				afterBlow()
				if os.clock() - wonAt > 3 then -- a bigger banner already says it
					Hud.splash(
						"Wave " .. tostring(d.wave) .. " cleared",
						if d.best then "Your best yet" else nil,
						C.good,
						true
					)
				end
			end)
			Sound.fanfare(d.best == true)
			waveCap.Text = "NEXT IN"
			waveLabel.TextColor3 = P.BoneDim
			task.spawn(function()
				for i = math.floor(d.next or 4), 1, -1 do
					if waveCap.Text ~= "NEXT IN" then
						return
					end
					waveLabel.Text = tostring(i)
					Motion.pop(waveTag, 0.08)
					Sfx.play("tapUi", { vol = 0.5, step = math.max(0, 4 - i) })
					task.wait(1)
				end
			end)
		else
			waveTag.Visible = true
			waveCap.Text = if d.boss then "Boss wave" else "WAVE"
			waveLabel.Text = tostring(d.wave)
			waveLabel.TextColor3 = if d.boss then Color3.fromRGB(255, 104, 84) else P.Molten
			waveTag.Position = UDim2.new(0.5, 0, 0, -130)
			Motion.spring(waveTag, { Position = UDim2.new(0.5, 0, 0, -6) }, 2.2, 0.42)
			waveTag.Rotation = 7
			Motion.spring(waveTag, { Rotation = 0 }, 1.8, 0.2)
			Sfx.play(if d.boss then "roar" else "horn")
			Sound.music(if d.boss then 2 else 1)
		end
	end)
	Net.on("arena", function(d)
		if d.id == "hub" then
			waveTag.Visible = false
			bossBox.Visible = false
			bossModel = nil
			Sound.music(0)
		elseif d.id == "duel" and d.waiting then
			Hud.toast("Finding a rival", "info")
		end
		if d.id ~= "hub" then
			Sound.music(if d.id == "boss" then 2 else 1)
			Sfx.play("chain")
		end
	end)
	Net.on("duel", function(d)
		for n = d.count, 1, -1 do
			task.delay(d.count - n, function()
				Hud.splash(tostring(n), "You against " .. tostring(d.opp), P.Ember)
				Sfx.play("clangUi", { step = d.count - n })
			end)
		end
		task.delay(d.count, function()
			if ctx == "duel" then
				Hud.splash("Brawl!", nil, P.Teal, true)
				Sfx.play("horn", { pitch = 1.12 })
			end
		end)
	end)
	Net.on("bossbar", function(d)
		if d.m then
			rival = d
		end
	end)
	Net.on("hurt", function()
		vignette.ImageTransparency = 0.25
		Motion.tween(vignette, 0.6, { ImageTransparency = 1 })
		Motion.shake(0.18)
		Sfx.play("ouch")
	end)
	lp.CharacterAdded:Connect(function()
		task.wait(0.5)
		render()
	end)
	UserInputService.WindowFocusReleased:Connect(Hud.launchUp)
end

-- Loot that lands in the purse flies there from the world.
function Hud.collect(world: Vector3, count: number)
	local cam = workspace.CurrentCamera
	if not cam or not scrapTag then
		return
	end
	local at, on = cam:WorldToViewportPoint(world)
	if on then
		UI.fly(V2(at.X, at.Y), scrapTag, count, function()
			Sfx.play("scrap")
			Motion.pop(scrapTag, 0.07)
		end)
	end
end

function Hud.forgeOpen(on: boolean)
	if (layer:GetAttribute("Forge") == true) ~= on then
		layer:SetAttribute("Forge", on)
		Hud.show(not on)
		Screen.blockChat(on)
		toastList.AnchorPoint = if on then V2(0.5, 1) else V2(1, 0)
		toastList.Position = if on then UDim2.new(0.5, 0, 1, -12) else UDim2.new(1, -18, 0, 150)
		toastList.Size = UDim2.fromOffset(if on then 460 else 330, 300)
		local order = toastList:FindFirstChildOfClass("UIListLayout")
		if order then
			order.VerticalAlignment = if on then Enum.VerticalAlignment.Bottom else Enum.VerticalAlignment.Top
		end
	end
end

return Hud
