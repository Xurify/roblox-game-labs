--!strict
-- Mobile-first HUD for both Emberwood Lodge and the active Hunt.
-- Every interactive button is at least 56 px for comfortable thumb play.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Sim = Shared:WaitForChild("Sim", 10)
local Config = require(Shared:WaitForChild("Config", 10))
local Catalog = require(Sim:WaitForChild("Catalog", 10))
local WorldClock = require(Sim:WaitForChild("WorldClock", 10))

local Theme = require(script.Parent:WaitForChild("Theme", 10))

local Hud = {}

export type Callbacks = {
	send: (any) -> (),
	onFireDown: () -> (),
	onFireUp: () -> (),
	onJet: () -> (),
	onAbility: (string) -> (),
	onToggleTester: () -> (),
	onCancelAutoDeploy: () -> (),
}

export type Handle = {
	gui: ScreenGui,
	setMode: (mode: string, side: string?, role: string?) -> (),
	updateProfile: (state: any) -> (),
	updateSnapshot: (snap: any, myUserId: number, mySide: string, myRole: string, targetText: string?) -> (),
	showResults: (res: any) -> (),
	showToast: (text: string, color: Color3) -> (),
	showAnnouncement: (text: string, color: Color3) -> (),
	setAutoDeploy: (secondsLeft: number?) -> (),
	setReticle: (screenPos: Vector2?, text: string?, color: Color3?) -> (),
	openDrawer: (name: string?) -> (),
}

local function makeBar(parent: Instance, size: UDim2, pos: UDim2, fillColor: Color3, bgColor: Color3?): (Frame, Frame)
	local bg = Instance.new("Frame")
	bg.Size = size
	bg.Position = pos
	bg.BackgroundColor3 = bgColor or Color3.fromRGB(36, 32, 44)
	bg.BorderSizePixel = 0
	bg.Parent = parent
	Theme.corner(bg, 6)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = fillColor
	fill.BorderSizePixel = 0
	fill.Parent = bg
	Theme.corner(fill, 6)
	return bg, fill
end

function Hud.create(playerGui: PlayerGui, cb: Callbacks): Handle
	local gui = Instance.new("ScreenGui")
	gui.Name = "PrimalHuntHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	-- Top bar (shared)
	local topBar = Instance.new("Frame")
	topBar.Size = UDim2.new(1, -24, 0, 56)
	topBar.Position = UDim2.fromOffset(12, 12)
	topBar.BackgroundTransparency = 1
	topBar.Parent = gui

	local statPill = Instance.new("Frame")
	statPill.Size = UDim2.fromOffset(235, 52)
	statPill.BackgroundColor3 = Theme.Bg
	statPill.BackgroundTransparency = 0.14
	statPill.Parent = topBar
	Theme.corner(statPill, 10)
	Theme.stroke(statPill, Theme.Amber, 1.5, 0.35)

	local rankLbl = Theme.label({
		Text = "Rank 1",
		Size = UDim2.fromOffset(92, 22),
		Pos = UDim2.fromOffset(10, 4),
		Color = Theme.Amber,
		TextSize = 15,
	}, statPill)
	local bonesLbl = Theme.label({
		Text = "0 Bones",
		Size = UDim2.fromOffset(125, 22),
		Pos = UDim2.new(1, -10, 0, 4),
		Anchor = Vector2.new(1, 0),
		AlignX = Enum.TextXAlignment.Right,
		Color = Theme.Gold,
		TextSize = 15,
	}, statPill)
	local _, xpFill = makeBar(statPill, UDim2.new(1, -20, 0, 8), UDim2.fromOffset(10, 30), Theme.Amber)
	local nextLbl = Theme.label({
		Text = "Next: ...",
		Size = UDim2.new(1, -20, 0, 14),
		Pos = UDim2.fromOffset(10, 38),
		Color = Theme.Muted,
		TextSize = 11,
	}, statPill)

	local eventPill = Theme.label({
		Text = "Blood Moon in --:--",
		Size = UDim2.fromOffset(190, 36),
		Pos = UDim2.fromScale(0.5, 0),
		Anchor = Vector2.new(0.5, 0),
		AlignX = Enum.TextXAlignment.Center,
		Bg = Theme.Bg,
		BgTrans = 0.18,
		Color = Theme.Text,
		TextSize = 13,
	}, topBar)
	Theme.corner(eventPill, 10)
	Theme.stroke(eventPill, Theme.Border, 1.2, 0.35)

	local testerBtn = Theme.button({
		Text = "TEST",
		Size = UDim2.fromOffset(68, 56),
		Pos = UDim2.fromScale(1, 0),
		Anchor = Vector2.new(1, 0),
		Bg = Theme.Bg,
		Stroke = Theme.Amber,
		Color = Theme.Amber,
		TextSize = 14,
	}, topBar)
	testerBtn.Visible = RunService:IsStudio()
	testerBtn.Activated:Connect(function()
		cb.onToggleTester()
	end)

	-- Announcement banner
	local announceLbl = Theme.label({
		Text = "",
		Size = UDim2.new(0.7, 0, 0, 42),
		Pos = UDim2.new(0.5, 0, 0, 74),
		Anchor = Vector2.new(0.5, 0),
		AlignX = Enum.TextXAlignment.Center,
		Bg = Theme.Bg,
		BgTrans = 0.12,
		Color = Theme.Gold,
		TextSize = 17,
	}, gui)
	announceLbl.Visible = false
	announceLbl.ZIndex = 30
	Theme.corner(announceLbl, 10)
	local announceStroke = Theme.stroke(announceLbl, Theme.Gold, 2, 0.2)

	-- Toast label
	local toastLbl = Theme.label({
		Text = "",
		Size = UDim2.new(0.6, 0, 0, 34),
		Pos = UDim2.new(0.5, 0, 0, 120),
		Anchor = Vector2.new(0.5, 0),
		AlignX = Enum.TextXAlignment.Center,
		Bg = Theme.Panel,
		BgTrans = 0.14,
		Color = Theme.Text,
		TextSize = 14,
	}, gui)
	toastLbl.Visible = false
	toastLbl.ZIndex = 30
	Theme.corner(toastLbl, 8)

	-- LODGE UI
	local lodgeFrame = Instance.new("Frame")
	lodgeFrame.Size = UDim2.fromScale(1, 1)
	lodgeFrame.BackgroundTransparency = 1
	lodgeFrame.Parent = gui

	local deployBtn = Theme.button({
		Text = "DEPLOY HUNT",
		Size = UDim2.fromOffset(220, 66),
		Pos = UDim2.new(0.5, 0, 1, -88),
		Anchor = Vector2.new(0.5, 1),
		Bg = Theme.Amber,
		Stroke = Theme.Gold,
		StrokeThick = 2.5,
		Color = Color3.fromRGB(24, 16, 10),
		TextSize = 20,
	}, lodgeFrame)
	deployBtn.Activated:Connect(function()
		cb.onCancelAutoDeploy()
		cb.send({ action = "deploy" })
	end)

	local cancelAutoBtn = Theme.button({
		Text = "STAY IN LODGE",
		Size = UDim2.fromOffset(150, 56),
		Pos = UDim2.new(0.5, 196, 1, -93),
		Anchor = Vector2.new(0.5, 1),
		Bg = Theme.Card,
		Stroke = Theme.Muted,
		Color = Theme.Text,
		TextSize = 13,
	}, lodgeFrame)
	cancelAutoBtn.Visible = false
	cancelAutoBtn.Activated:Connect(function()
		cb.onCancelAutoDeploy()
	end)

	-- Practice target fire button (available right in lodge too!)
	local lodgeFireBtn = Theme.button({
		Text = "FIRE",
		Size = UDim2.fromOffset(74, 74),
		Pos = UDim2.new(1, -20, 1, -96),
		Anchor = Vector2.new(1, 1),
		Bg = Theme.Crimson,
		Stroke = Theme.Amber,
		Radius = 37,
		TextSize = 16,
	}, lodgeFrame)
	lodgeFireBtn.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			cb.onFireDown()
		end
	end)
	lodgeFireBtn.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			cb.onFireUp()
		end
	end)

	-- Lodge bottom dock (6 tabs, all >= 56 px tall)
	local dock = Instance.new("Frame")
	dock.Size = UDim2.new(0.92, 0, 0, 60)
	dock.Position = UDim2.new(0.5, 0, 1, -14)
	dock.AnchorPoint = Vector2.new(0.5, 1)
	dock.BackgroundTransparency = 1
	dock.Parent = lodgeFrame

	local drawerPanel = Instance.new("Frame")
	drawerPanel.Size = UDim2.fromScale(0.86, 0.56)
	drawerPanel.Position = UDim2.fromScale(0.5, 0.45)
	drawerPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	drawerPanel.BackgroundColor3 = Theme.Bg
	drawerPanel.BackgroundTransparency = 0.05
	drawerPanel.Visible = false
	drawerPanel.ZIndex = 20
	drawerPanel.Parent = lodgeFrame
	Theme.corner(drawerPanel, 14)
	Theme.stroke(drawerPanel, Theme.Amber, 2, 0.25)

	local drawerTitle = Theme.label({
		Text = "",
		Size = UDim2.new(1, -80, 0, 38),
		Pos = UDim2.fromOffset(16, 8),
		Color = Theme.Amber,
		TextSize = 18,
	}, drawerPanel)
	local drawerClose = Theme.button({
		Text = "X",
		Size = UDim2.fromOffset(56, 46),
		Pos = UDim2.new(1, -10, 0, 6),
		Anchor = Vector2.new(1, 0),
		Bg = Theme.Card,
		Stroke = Theme.Crimson,
		TextSize = 18,
	}, drawerPanel)

	local drawerScroll = Instance.new("ScrollingFrame")
	drawerScroll.Size = UDim2.new(1, -24, 1, -64)
	drawerScroll.Position = UDim2.fromOffset(12, 54)
	drawerScroll.BackgroundTransparency = 1
	drawerScroll.BorderSizePixel = 0
	drawerScroll.ScrollBarThickness = 6
	drawerScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	drawerScroll.CanvasSize = UDim2.fromOffset(0, 0)
	drawerScroll.Parent = drawerPanel

	local drawerLayout = Instance.new("UIListLayout")
	drawerLayout.Padding = UDim.new(0, 8)
	drawerLayout.SortOrder = Enum.SortOrder.LayoutOrder
	drawerLayout.Parent = drawerScroll

	local currentDrawer: string? = nil
	local lastProfile: any = nil

	local function clearDrawer()
		for _, child in drawerScroll:GetChildren() do
			if not child:IsA("UIListLayout") then
				child:Destroy()
			end
		end
	end

	local function addDrawerRow(height: number?): Frame
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, height or 58)
		row.BackgroundColor3 = Theme.Card
		row.BackgroundTransparency = 0.2
		row.Parent = drawerScroll
		Theme.corner(row, 10)
		return row
	end

	local function renderDrawer()
		if currentDrawer == nil or lastProfile == nil then
			drawerPanel.Visible = false
			return
		end
		drawerPanel.Visible = true
		clearDrawer()
		local p = lastProfile
		if currentDrawer == "Gear" then
			drawerTitle.Text = "LOADOUT & ROLE"
			local sideRow = addDrawerRow(62)
			for i, side in { "hunter", "monster" } do
				local active = p.preferredSide == side
				local b = Theme.button({
					Text = if side == "hunter" then "PLAY HUNTER (4v1)" else "PLAY MONSTER (1v4)",
					Size = UDim2.new(0.49, -6, 0, 52),
					Pos = UDim2.new((i - 1) * 0.5, 4, 0.5, 0),
					Anchor = Vector2.new(0, 0.5),
					Bg = if active then Theme.Amber else Theme.Panel,
					Color = if active then Color3.fromRGB(20, 15, 10) else Theme.Text,
					TextSize = 14,
				}, sideRow)
				b.Activated:Connect(function()
					cb.send({ action = "setPref", side = side })
				end)
			end
			local roleRow = addDrawerRow(62)
			for i, role in Config.RoleOrder do
				local active = p.preferredRole == role
				local rc = Theme.toColor3((Config.Roles :: any)[role].Color)
				local b = Theme.button({
					Text = role,
					Size = UDim2.new(0.25, -6, 0, 52),
					Pos = UDim2.new((i - 1) * 0.25, 4, 0.5, 0),
					Anchor = Vector2.new(0, 0.5),
					Bg = if active then rc else Theme.Panel,
					Stroke = rc,
					Color = if active then Color3.fromRGB(16, 14, 18) else Theme.Text,
					TextSize = 14,
				}, roleRow)
				b.Activated:Connect(function()
					cb.send({ action = "setPref", side = "hunter", role = role })
				end)
			end
			local spRow = addDrawerRow(64)
			for i, sp in Config.SpeciesOrder do
				local locked = sp == "Gloomwing" and not p.gloomwingUnlocked
				local active = p.preferredSpecies == sp
				local b = Theme.button({
					Text = if locked then sp .. " (Day 4)" else sp,
					Size = UDim2.new(0.49, -6, 0, 54),
					Pos = UDim2.new((i - 1) * 0.5, 4, 0.5, 0),
					Anchor = Vector2.new(0, 0.5),
					Bg = if active then Theme.Purple else Theme.Panel,
					Color = if locked then Theme.Muted else Theme.Text,
					TextSize = 14,
				}, spRow)
				b.Activated:Connect(function()
					cb.send({ action = "setPref", side = "monster", species = sp })
				end)
			end
			for id in p.owned do
				local item = Catalog.ById[id]
				if item then
					local row = addDrawerRow(58)
					local isEq = p.equipped[item.Kind] == id
					Theme.label({
						Text = item.Display .. " (" .. item.Rarity .. ")",
						Size = UDim2.new(0.66, -12, 1, 0),
						Pos = UDim2.fromOffset(12, 0),
						Color = Theme.toColor3(item.Color),
						TextSize = 14,
					}, row)
					local btn = Theme.button({
						Text = if isEq then "EQUIPPED" else "EQUIP",
						Size = UDim2.new(0.32, -10, 0, 48),
						Pos = UDim2.new(1, -6, 0.5, 0),
						Anchor = Vector2.new(1, 0.5),
						Bg = if isEq then Theme.Green else Theme.Panel,
						Color = if isEq then Color3.fromRGB(16, 20, 16) else Theme.Text,
						TextSize = 13,
					}, row)
					btn.Activated:Connect(function()
						cb.send({ action = "equipItem", itemId = id })
					end)
				end
			end
		elseif currentDrawer == "Shop" then
			drawerTitle.Text = "MERCHANT • ROTATES IN " .. WorldClock.format(p.merchantEndsIn or 0)
			for _, id in p.merchantStock or {} do
				local item = Catalog.ById[id]
				if item then
					local owned = p.owned[id] == true
					local row = addDrawerRow(62)
					Theme.label({
						Text = item.Display .. " • " .. item.Rarity,
						Size = UDim2.new(0.62, -12, 1, 0),
						Pos = UDim2.fromOffset(12, 0),
						Color = Theme.toColor3(item.Color),
						TextSize = 14,
					}, row)
					local btn = Theme.button({
						Text = if owned then "OWNED" else tostring(item.Price) .. " B",
						Size = UDim2.new(0.34, -10, 0, 52),
						Pos = UDim2.new(1, -6, 0.5, 0),
						Anchor = Vector2.new(1, 0.5),
						Bg = if owned then Theme.Panel else Theme.Gold,
						Color = if owned then Theme.Muted else Color3.fromRGB(24, 18, 10),
						TextSize = 14,
					}, row)
					btn.Activated:Connect(function()
						cb.send({ action = "buyItem", itemId = id })
					end)
				end
			end
			for _, pass in Catalog.Passes do
				local owned = p.passes[pass.Id] == true
				local row = addDrawerRow(62)
				Theme.label({
					Text = pass.Display .. " (Stub)",
					Size = UDim2.new(0.62, -12, 1, 0),
					Pos = UDim2.fromOffset(12, 0),
					Color = Theme.Teal,
					TextSize = 13,
				}, row)
				local btn = Theme.button({
					Text = if owned then "ACTIVE" else pass.Robux .. " R$",
					Size = UDim2.new(0.34, -10, 0, 52),
					Pos = UDim2.new(1, -6, 0.5, 0),
					Anchor = Vector2.new(1, 0.5),
					Bg = if owned then Theme.Green else Theme.Teal,
					Color = Color3.fromRGB(16, 18, 22),
					TextSize = 13,
				}, row)
				btn.Activated:Connect(function()
					cb.send({ action = "buyShopStub", itemId = pass.Id })
				end)
			end
		elseif currentDrawer == "Bench" then
			drawerTitle.Text = "WORKSHOP • CURE & INFUSE"
			local freeTrophyUid: string? = nil
			for _, tr in p.trophies or {} do
				if not tr.Mounted then
					freeTrophyUid = tr.Uid
					break
				end
			end
			for i = 1, 3 do
				local b = p.benches[i]
				local unlocked = i <= p.benchCount
				local row = addDrawerRow(68)
				if not unlocked then
					Theme.label({
						Text = "Bench " .. i .. " (Unlocks Rank 3 / Pass)",
						Size = UDim2.new(1, -20, 1, 0),
						Pos = UDim2.fromOffset(12, 0),
						Color = Theme.Muted,
						TextSize = 14,
					}, row)
				elseif b and b.Recipe then
					local left = b.EndsAt - (p.now or 0)
					Theme.label({
						Text = "Bench " .. i .. ": " .. b.Recipe .. (if left <= 0
							then " READY!"
							else " • " .. WorldClock.format(left)),
						Size = UDim2.new(0.62, -12, 1, 0),
						Pos = UDim2.fromOffset(12, 0),
						Color = if left <= 0 then Theme.Green else Theme.Amber,
						TextSize = 14,
					}, row)
					local btn = Theme.button({
						Text = if left <= 0 then "CLAIM" else "CURING",
						Size = UDim2.new(0.34, -10, 0, 56),
						Pos = UDim2.new(1, -6, 0.5, 0),
						Anchor = Vector2.new(1, 0.5),
						Bg = if left <= 0 then Theme.Green else Theme.Panel,
						Color = if left <= 0 then Color3.fromRGB(16, 20, 16) else Theme.Muted,
						TextSize = 14,
					}, row)
					btn.Activated:Connect(function()
						cb.send({ action = "claimBench", bench = i })
					end)
				else
					Theme.label({
						Text = "Bench " .. i .. ": Open",
						Size = UDim2.new(0.36, -12, 1, 0),
						Pos = UDim2.fromOffset(12, 0),
						Color = Theme.Teal,
						TextSize = 14,
					}, row)
					for ri, recipe in Config.Economy.Workshop do
						local btn = Theme.button({
							Text = recipe.Display .. "\n" .. recipe.Cost .. " B",
							Size = UDim2.new(0.3, -8, 0, 56),
							Pos = UDim2.fromScale(0.38 + (ri - 1) * 0.31, 0.5),
							Anchor = Vector2.new(0, 0.5),
							Bg = Theme.Panel,
							Stroke = Theme.Teal,
							TextSize = 12,
						}, row)
						btn.Activated:Connect(function()
							if freeTrophyUid then
								cb.send({ action = "startBench", bench = i, recipe = recipe.Id, uid = freeTrophyUid })
							end
						end)
					end
				end
			end
		elseif currentDrawer == "Wall" then
			drawerTitle.Text = string.format("TROPHIES (%d/%d ON WALL)", #(p.displayed or {}), p.displaySlots or 3)
			if #(p.trophies or {}) == 0 then
				local row = addDrawerRow(56)
				Theme.label({
					Text = "Finish a hunt or grant a trophy in TEST to fill your wall!",
					Size = UDim2.new(1, -20, 1, 0),
					Pos = UDim2.fromOffset(12, 0),
					Color = Theme.Muted,
					TextSize = 14,
				}, row)
			end
			for _, tr in p.trophies or {} do
				local isShown = table.find(p.displayed or {}, tr.Uid) ~= nil
				local row = addDrawerRow(64)
				local label = (if tr.Mutation then tr.Mutation .. " " else "") .. tr.Species .. " " .. tr.Kind
				Theme.label({
					Text = label .. (if tr.Mounted then " (Mounted)" else ""),
					Size = UDim2.new(0.48, -12, 1, 0),
					Pos = UDim2.fromOffset(12, 0),
					Color = if tr.Mutation then Theme.Gold else Theme.Text,
					TextSize = 13,
				}, row)
				local wallBtn = Theme.button({
					Text = if isShown then "REMOVE" else "WALL",
					Size = UDim2.new(0.24, -6, 0, 54),
					Pos = UDim2.new(0.75, -6, 0.5, 0),
					Anchor = Vector2.new(1, 0.5),
					Bg = if isShown then Theme.Amber else Theme.Panel,
					Color = if isShown then Color3.fromRGB(20, 14, 10) else Theme.Text,
					TextSize = 12,
				}, row)
				wallBtn.Activated:Connect(function()
					cb.send({ action = "displayTrophy", uid = tr.Uid })
				end)
				local infBtn = Theme.button({
					Text = "INFUSE\n300 B",
					Size = UDim2.new(0.24, -6, 0, 54),
					Pos = UDim2.new(1, -6, 0.5, 0),
					Anchor = Vector2.new(1, 0.5),
					Bg = Theme.Purple,
					Color = Color3.fromRGB(20, 12, 28),
					TextSize = 11,
				}, row)
				infBtn.Activated:Connect(function()
					cb.send({ action = "infuse", uid = tr.Uid })
				end)
			end
		elseif currentDrawer == "Trade" then
			drawerTitle.Text = "TRADING POST (RANK 4+)"
			local infoRow = addDrawerRow(54)
			Theme.label({
				Text = "Swap any trophy for rotating cosmetics or Glacial Gloomwing Pelt.",
				Size = UDim2.new(1, -20, 1, 0),
				Pos = UDim2.fromOffset(12, 0),
				Color = Theme.Teal,
				TextSize = 13,
			}, infoRow)
			for _, tr in p.trophies or {} do
				local row = addDrawerRow(62)
				Theme.label({
					Text = (if tr.Mutation then tr.Mutation .. " " else "") .. tr.Species .. " " .. tr.Kind,
					Size = UDim2.new(0.62, -12, 1, 0),
					Pos = UDim2.fromOffset(12, 0),
					Color = if tr.Mutation then Theme.Gold else Theme.Text,
					TextSize = 14,
				}, row)
				local btn = Theme.button({
					Text = "SWAP",
					Size = UDim2.new(0.32, -10, 0, 52),
					Pos = UDim2.new(1, -6, 0.5, 0),
					Anchor = Vector2.new(1, 0.5),
					Bg = Theme.Teal,
					Color = Color3.fromRGB(14, 18, 22),
					TextSize = 14,
				}, row)
				btn.Activated:Connect(function()
					cb.send({ action = "lodgeTrade", uid = tr.Uid })
				end)
			end
		elseif currentDrawer == "Week" then
			local w = p.weekly
			drawerTitle.Text = "WEEKLY • FEATURED: " .. (w and w.Featured or "?")
			if w then
				for _, taskInfo in w.Tasks do
					local prog = (
						p.weeklyProgress
						and p.weeklyProgress.Progress
						and p.weeklyProgress.Progress[taskInfo.Id]
					) or 0
					local row = addDrawerRow(56)
					Theme.label({
						Text = taskInfo.Display
							.. "  ("
							.. math.min(prog, taskInfo.Goal)
							.. "/"
							.. taskInfo.Goal
							.. ")",
						Size = UDim2.new(1, -20, 1, 0),
						Pos = UDim2.fromOffset(12, 0),
						Color = if prog >= taskInfo.Goal then Theme.Green else Theme.Text,
						TextSize = 14,
					}, row)
				end
			end
		end
	end

	drawerClose.Activated:Connect(function()
		currentDrawer = nil
		drawerPanel.Visible = false
	end)

	local tabs = {
		{ "Gear", "GEAR" },
		{ "Shop", "SHOP" },
		{ "Bench", "BENCH" },
		{ "Wall", "WALL" },
		{ "Trade", "TRADE" },
		{ "Week", "WEEK" },
	}
	for i, tab in tabs do
		local w = 1 / #tabs
		local b = Theme.button({
			Text = tab[2],
			Size = UDim2.new(w, -6, 1, 0),
			Pos = UDim2.new((i - 1) * w, 3, 0, 0),
			Bg = Theme.Bg,
			Stroke = Theme.Border,
			TextSize = 13,
		}, dock)
		b.Activated:Connect(function()
			cb.onCancelAutoDeploy()
			if currentDrawer == tab[1] then
				currentDrawer = nil
				drawerPanel.Visible = false
			else
				currentDrawer = tab[1]
				renderDrawer()
			end
		end)
	end

	-- MATCH UI
	local matchFrame = Instance.new("Frame")
	matchFrame.Size = UDim2.fromScale(1, 1)
	matchFrame.BackgroundTransparency = 1
	matchFrame.Visible = false
	matchFrame.Parent = gui

	local monsterBarBg = Instance.new("Frame")
	monsterBarBg.Size = UDim2.fromOffset(320, 52)
	monsterBarBg.Position = UDim2.new(0.5, 0, 0, 50)
	monsterBarBg.AnchorPoint = Vector2.new(0.5, 0)
	monsterBarBg.BackgroundColor3 = Theme.Bg
	monsterBarBg.BackgroundTransparency = 0.14
	monsterBarBg.Parent = matchFrame
	Theme.corner(monsterBarBg, 10)
	Theme.stroke(monsterBarBg, Theme.Crimson, 1.5, 0.3)

	local monsterLbl = Theme.label({
		Text = "THORNMAW • S1",
		Size = UDim2.new(1, -16, 0, 20),
		Pos = UDim2.fromOffset(8, 3),
		AlignX = Enum.TextXAlignment.Center,
		Color = Theme.Crimson,
		TextSize = 13,
	}, monsterBarBg)
	local _, monsterArmorFill = makeBar(monsterBarBg, UDim2.new(1, -16, 0, 8), UDim2.fromOffset(8, 25), Theme.Blue)
	local _, monsterHpFill = makeBar(monsterBarBg, UDim2.new(1, -16, 0, 10), UDim2.fromOffset(8, 35), Theme.Crimson)

	local squadStrip = Instance.new("Frame")
	squadStrip.Size = UDim2.fromOffset(136, 180)
	squadStrip.Position = UDim2.new(0, 12, 0.5, -40)
	squadStrip.AnchorPoint = Vector2.new(0, 0.5)
	squadStrip.BackgroundTransparency = 1
	squadStrip.Parent = matchFrame

	local squadLayout = Instance.new("UIListLayout")
	squadLayout.Padding = UDim.new(0, 5)
	squadLayout.Parent = squadStrip

	local beaconLbl = Theme.label({
		Text = "BEACON 100%",
		Size = UDim2.fromOffset(150, 26),
		Pos = UDim2.new(0.5, 0, 0, 106),
		Anchor = Vector2.new(0.5, 0),
		AlignX = Enum.TextXAlignment.Center,
		Bg = Theme.Bg,
		BgTrans = 0.25,
		Color = Theme.Teal,
		TextSize = 12,
	}, matchFrame)
	Theme.corner(beaconLbl, 6)

	local leaveBtn = Theme.button({
		Text = "LODGE",
		Size = UDim2.fromOffset(74, 56),
		Pos = UDim2.new(1, -88, 0, 12),
		Anchor = Vector2.new(1, 0),
		Bg = Theme.Bg,
		Stroke = Theme.Muted,
		TextSize = 12,
	}, matchFrame)
	leaveBtn.Activated:Connect(function()
		cb.send({ action = "leaveMatch" })
	end)

	-- Self status bar (bottom center)
	local selfBar = Instance.new("Frame")
	selfBar.Size = UDim2.fromOffset(220, 44)
	selfBar.Position = UDim2.new(0.5, 0, 1, -18)
	selfBar.AnchorPoint = Vector2.new(0.5, 1)
	selfBar.BackgroundColor3 = Theme.Bg
	selfBar.BackgroundTransparency = 0.14
	selfBar.Parent = matchFrame
	Theme.corner(selfBar, 10)
	local _, selfHpFill = makeBar(selfBar, UDim2.new(1, -16, 0, 14), UDim2.fromOffset(8, 7), Theme.Green)
	local _, selfSubFill = makeBar(selfBar, UDim2.new(1, -16, 0, 9), UDim2.fromOffset(8, 26), Theme.Teal)
	local selfSubLbl = Theme.label({
		Text = "JET 100%",
		Size = UDim2.new(1, -16, 0, 12),
		Pos = UDim2.fromOffset(8, 24),
		AlignX = Enum.TextXAlignment.Center,
		Color = Theme.Text,
		TextSize = 10,
	}, selfBar)

	-- Right thumb action cluster (all >= 60 px!)
	local fireBtn = Theme.button({
		Text = "FIRE",
		Size = UDim2.fromOffset(78, 78),
		Pos = UDim2.new(1, -20, 1, -26),
		Anchor = Vector2.new(1, 1),
		Bg = Theme.Crimson,
		Stroke = Theme.Amber,
		Radius = 39,
		TextSize = 16,
	}, matchFrame)
	fireBtn.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			cb.onFireDown()
		end
	end)
	fireBtn.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			cb.onFireUp()
		end
	end)

	local jetBtn = Theme.button({
		Text = "JET",
		Size = UDim2.fromOffset(64, 64),
		Pos = UDim2.new(1, -110, 1, -22),
		Anchor = Vector2.new(1, 1),
		Bg = Theme.Blue,
		Stroke = Theme.Teal,
		Radius = 32,
		TextSize = 14,
	}, matchFrame)
	jetBtn.Activated:Connect(function()
		cb.onJet()
	end)

	local ab1Name, ab2Name, ab3Name = "Dome", "Orbital", "Stealth"
	local ab1Btn = Theme.button({
		Text = "AB1",
		Size = UDim2.fromOffset(64, 64),
		Pos = UDim2.new(1, -112, 1, -98),
		Anchor = Vector2.new(1, 1),
		Bg = Theme.Amber,
		Stroke = Theme.Gold,
		Radius = 32,
		Color = Color3.fromRGB(20, 14, 10),
		TextSize = 12,
	}, matchFrame)
	ab1Btn.Activated:Connect(function()
		cb.onAbility(ab1Name)
	end)

	local ab2Btn = Theme.button({
		Text = "AB2",
		Size = UDim2.fromOffset(64, 64),
		Pos = UDim2.new(1, -26, 1, -116),
		Anchor = Vector2.new(1, 1),
		Bg = Theme.Purple,
		Stroke = Theme.Text,
		Radius = 32,
		TextSize = 12,
	}, matchFrame)
	ab2Btn.Activated:Connect(function()
		cb.onAbility(ab2Name)
	end)

	local ab3Btn = Theme.button({
		Text = "EVOLVE",
		Size = UDim2.fromOffset(68, 60),
		Pos = UDim2.new(1, -188, 1, -60),
		Anchor = Vector2.new(1, 1),
		Bg = Theme.Gold,
		Stroke = Theme.Amber,
		Radius = 12,
		Color = Color3.fromRGB(20, 14, 10),
		TextSize = 12,
	}, matchFrame)
	ab3Btn.Visible = false
	ab3Btn.Activated:Connect(function()
		cb.onAbility(ab3Name)
	end)

	-- Soft lock-on reticle
	local reticle = Instance.new("Frame")
	reticle.Size = UDim2.fromOffset(44, 44)
	reticle.AnchorPoint = Vector2.new(0.5, 0.5)
	reticle.BackgroundTransparency = 1
	reticle.Visible = false
	reticle.Parent = gui
	Theme.stroke(reticle, Theme.Gold, 2.5, 0.1)
	local reticleLbl = Theme.label({
		Text = "",
		Size = UDim2.fromOffset(140, 18),
		Pos = UDim2.new(0.5, 0, 1, 12),
		Anchor = Vector2.new(0.5, 0),
		AlignX = Enum.TextXAlignment.Center,
		Color = Theme.Gold,
		TextSize = 11,
	}, reticle)

	-- Results overlay
	local resultsFrame = Instance.new("Frame")
	resultsFrame.Size = UDim2.fromOffset(380, 330)
	resultsFrame.Position = UDim2.fromScale(0.5, 0.5)
	resultsFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	resultsFrame.BackgroundColor3 = Theme.Bg
	resultsFrame.BackgroundTransparency = 0.04
	resultsFrame.Visible = false
	resultsFrame.ZIndex = 35
	resultsFrame.Parent = gui
	Theme.corner(resultsFrame, 16)
	Theme.stroke(resultsFrame, Theme.Amber, 2.5, 0.15)

	local resTitle = Theme.label({
		Text = "VICTORY",
		Size = UDim2.new(1, -24, 0, 44),
		Pos = UDim2.fromOffset(12, 14),
		AlignX = Enum.TextXAlignment.Center,
		Color = Theme.Gold,
		TextSize = 28,
	}, resultsFrame)
	local resBody = Theme.label({
		Text = "",
		Size = UDim2.new(1, -32, 0, 165),
		Pos = UDim2.fromOffset(16, 62),
		AlignX = Enum.TextXAlignment.Center,
		Color = Theme.Text,
		TextSize = 15,
	}, resultsFrame)
	local resAgain = Theme.button({
		Text = "PLAY AGAIN",
		Size = UDim2.new(0.46, 0, 0, 60),
		Pos = UDim2.new(0.04, 0, 1, -18),
		Anchor = Vector2.new(0, 1),
		Bg = Theme.Amber,
		Color = Color3.fromRGB(20, 14, 10),
		TextSize = 16,
	}, resultsFrame)
	resAgain.Activated:Connect(function()
		resultsFrame.Visible = false
		cb.send({ action = "deploy" })
	end)
	local resLodge = Theme.button({
		Text = "LODGE",
		Size = UDim2.new(0.44, 0, 0, 60),
		Pos = UDim2.new(0.96, 0, 1, -18),
		Anchor = Vector2.new(1, 1),
		Bg = Theme.Card,
		Stroke = Theme.Border,
		TextSize = 16,
	}, resultsFrame)
	resLodge.Activated:Connect(function()
		resultsFrame.Visible = false
		cb.send({ action = "leaveMatch" })
	end)

	local function setMode(mode: string, side: string?, role: string?)
		local inMatch = mode == "active"
		lodgeFrame.Visible = not inMatch and mode ~= "results"
		matchFrame.Visible = inMatch
		if mode ~= "results" then
			resultsFrame.Visible = false
		end
		if inMatch then
			currentDrawer = nil
			drawerPanel.Visible = false
			if side == "monster" then
				fireBtn.Text = "CLAW"
				jetBtn.Text = "EAT"
				ab1Name, ab1Btn.Text = "Pounce", "POUNCE"
				ab2Name, ab2Btn.Text = "Breath", if role == "Gloomwing" then "SHRIEK" else "BREATH"
				ab3Name, ab3Btn.Text = "Burrow", if role == "Gloomwing" then "VEIL" else "BURROW"
				ab3Btn.Visible = true
			else
				fireBtn.Text = "FIRE"
				jetBtn.Text = "JET"
				ab3Btn.Visible = false
				if role == "Snarer" then
					ab1Name, ab1Btn.Text = "Dome", "DOME"
					ab2Btn.Visible = false
				elseif role == "Mender" then
					ab1Name, ab1Btn.Text = "Heal", "HEAL"
					ab2Btn.Visible = false
				elseif role == "Warden" then
					ab1Name, ab1Btn.Text = "Shield", "SHIELD"
					ab2Name, ab2Btn.Text = "Orbital", "ORBITAL"
					ab2Btn.Visible = true
				else
					ab1Name, ab1Btn.Text = "Guard", "GUARD"
					ab2Btn.Visible = false
				end
			end
		end
	end

	local function updateProfile(state: any)
		lastProfile = state
		rankLbl.Text = if (state.stars or 0) > 0
			then "R" .. state.rank .. " ★" .. state.stars
			else "Rank " .. tostring(state.rank)
		bonesLbl.Text = tostring(state.bones) .. " Bones"
		xpFill.Size = UDim2.fromScale(math.clamp(state.progress or 0, 0, 1), 1)
		nextLbl.Text = "Next: " .. tostring(state.nextLabel)
		if state.events and state.events.BloodMoon then
			eventPill.Text = "BLOOD MOON " .. WorldClock.format(state.events.BloodMoon)
			eventPill.TextColor3 = Theme.Crimson
		elseif state.events and state.events.Stampede then
			eventPill.Text = "STAMPEDE " .. WorldClock.format(state.events.Stampede)
			eventPill.TextColor3 = Theme.Green
		else
			eventPill.Text = tostring(state.nextEvent) .. " in " .. WorldClock.format(state.nextEventIn or 0)
			eventPill.TextColor3 = Theme.Text
		end
		if currentDrawer ~= nil then
			renderDrawer()
		end
	end

	local function updateSnapshot(snap: any, myUserId: number, mySide: string, _myRole: string, _targetText: string?)
		local m = snap.monsters and snap.monsters[1]
		if m then
			local prefix = if m.mutation then m.mutation .. " " else ""
			local extra = if m.evolving
				then " • EVOLVING!"
				elseif m.staggered then " • STAGGERED!"
				elseif m.trapped then " • DOMED!"
				elseif m.stage >= 3 then string.format(" • %d CRYSTALS", m.crystals)
				else ""
			monsterLbl.Text = string.upper(prefix .. m.species) .. " • S" .. m.stage .. extra
			monsterHpFill.Size = UDim2.fromScale(math.clamp(m.hp / math.max(1, m.maxHp), 0, 1), 1)
			monsterArmorFill.Size = UDim2.fromScale(math.clamp(m.armor / math.max(1, m.maxArmor), 0, 1), 1)
			if mySide == "monster" then
				ab3Btn.Text = if m.canEvolve then "EVOLVE!" else if m.species == "Gloomwing" then "VEIL" else "BURROW"
				ab3Btn.BackgroundColor3 = if m.canEvolve then Theme.Gold else Theme.Purple
				selfSubFill.Size = UDim2.fromScale(math.clamp(m.evo / math.max(1, m.evoNeed), 0, 1), 1)
				selfSubLbl.Text = if m.canEvolve then "EVOLVE READY!" else string.format("EVO %d/%d", m.evo, m.evoNeed)
			end
		end

		local bPct = math.floor(math.clamp(snap.beaconHp / math.max(1, snap.beaconMax), 0, 1) * 100)
		beaconLbl.Text = string.format("BEACON %d%%  •  %s", bPct, WorldClock.format(snap.timeCap - snap.now))

		-- Squad strip
		for _, child in squadStrip:GetChildren() do
			if not child:IsA("UIListLayout") then
				child:Destroy()
			end
		end
		for _, h in snap.hunters or {} do
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, 0, 0, 22)
			row.BackgroundColor3 = Theme.Bg
			row.BackgroundTransparency = 0.3
			row.Parent = squadStrip
			Theme.corner(row, 5)
			local ratio = math.clamp(h.hp / math.max(1, h.maxHp), 0, 1)
			local col = if h.state == "downed"
				then Theme.Crimson
				elseif h.state == "out" then Theme.Muted
				else Theme.toColor3((Config.Roles :: any)[h.role].Color)
			makeBar(row, UDim2.new(ratio * 0.94, 0, 0, 5), UDim2.new(0.03, 0, 1, -6), col)
			Theme.label({
				Text = h.role .. (if h.state == "downed" then " !" elseif h.state == "out" then " X" else ""),
				Size = UDim2.new(1, -8, 0, 14),
				Pos = UDim2.fromOffset(4, 1),
				Color = col,
				TextSize = 10,
			}, row)
		end

		local me = snap.members and snap.members[tostring(myUserId)]
		if me then
			if mySide == "hunter" then
				selfSubFill.Size = UDim2.fromScale(math.clamp((me.fuel or 0) / 100, 0, 1), 1)
				selfSubLbl.Text = string.format("JET %d%%", me.fuel or 0)
				for _, h in snap.hunters or {} do
					if h.id == me.actorId then
						selfHpFill.Size = UDim2.fromScale(math.clamp(h.hp / math.max(1, h.maxHp), 0, 1), 1)
					end
				end
			elseif m then
				selfHpFill.Size = UDim2.fromScale(math.clamp(m.hp / math.max(1, m.maxHp), 0, 1), 1)
			end
			local cds = me.cds or {}
			local cd1 = cds[ab1Name] or 0
			ab1Btn.Text = if cd1 > 0 then string.format("%.0fs", cd1) else string.upper(ab1Name)
			if ab2Btn.Visible then
				local cd2 = cds[ab2Name] or 0
				ab2Btn.Text = if cd2 > 0 then string.format("%.0fs", cd2) else string.upper(ab2Name)
			end
		end
	end

	local function showResults(res: any)
		setMode("results")
		resultsFrame.Visible = true
		resTitle.Text = if res.won then "VICTORY!" else "HUNT OVER"
		resTitle.TextColor3 = if res.won then Theme.Gold else Theme.Crimson
		local tr = res.trophy
		local trText = if tr
			then ((if tr.Mutation then tr.Mutation .. " " else "") .. tr.Species .. " " .. tr.Kind)
			else "None"
		local unlockText = if res.unlocks and #res.unlocks > 0 then "\nUnlocked: " .. res.unlocks[1].Label else ""
		resBody.Text = string.format(
			"%s (%s) • %s\n+%d XP   +%d Bones\nTrophy: %s%s\nNext: %s (%d%%)",
			if res.won then "Won" else "Defeated",
			tostring(res.reason),
			WorldClock.format(res.duration or 0),
			res.xp or 0,
			res.bones or 0,
			trText,
			unlockText,
			tostring(res.nextLabel),
			math.floor((res.nextProgress or 0) * 100)
		)
	end

	local announceSeq = 0
	local function showAnnouncement(text: string, color: Color3)
		announceSeq += 1
		local seq = announceSeq
		announceLbl.Text = text
		announceLbl.TextColor3 = color
		announceStroke.Color = color
		announceLbl.Visible = true
		task.delay(3.5, function()
			if announceSeq == seq then
				announceLbl.Visible = false
			end
		end)
	end

	local toastSeq = 0
	local function showToast(text: string, color: Color3)
		toastSeq += 1
		local seq = toastSeq
		toastLbl.Text = text
		toastLbl.TextColor3 = color
		toastLbl.Visible = true
		task.delay(2.8, function()
			if toastSeq == seq then
				toastLbl.Visible = false
			end
		end)
	end

	local function setAutoDeploy(secondsLeft: number?)
		if secondsLeft == nil then
			deployBtn.Text = "DEPLOY HUNT"
			cancelAutoBtn.Visible = false
		else
			deployBtn.Text = string.format("DEPLOYING IN %ds", math.ceil(secondsLeft))
			cancelAutoBtn.Visible = true
		end
	end

	local function setReticle(screenPos: Vector2?, text: string?, color: Color3?)
		if screenPos == nil then
			reticle.Visible = false
			return
		end
		reticle.Visible = true
		reticle.Position = UDim2.fromOffset(screenPos.X, screenPos.Y)
		reticleLbl.Text = text or ""
		reticleLbl.TextColor3 = color or Theme.Gold
	end

	return {
		gui = gui,
		setMode = setMode,
		updateProfile = updateProfile,
		updateSnapshot = updateSnapshot,
		showResults = showResults,
		showToast = showToast,
		showAnnouncement = showAnnouncement,
		setAutoDeploy = setAutoDeploy,
		setReticle = setReticle,
		openDrawer = function(name: string?)
			currentDrawer = name
			renderDrawer()
		end,
	}
end

return Hud
