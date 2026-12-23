--!strict
-- The fairground stall: six iron tags hang from a beam, each swings open one counter.
-- Every page is drawn on a 1340 x 648 design sheet that scales as one piece to the window.
local Lighting = game:GetService("Lighting")
local Kit = script.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Net = require(script.Parent.Net)
local UI = require(script.Parent.UI)
local Walk = require(script.Parent.Walk)
local Goods = require(script.Goods)
local P = UI.P
local V2 = Vector2.new

local Menus = {}
Menus.onOpen = function() end :: () -> ()
Menus.onClose = function() end :: () -> ()
Menus.onEditSlot = function(_: number) end :: (number) -> ()

local PAGES: { any } = {
	require(script.Arenas),
	require(script.Weapons),
	require(script.Smelter),
	require(script.Caravan),
	require(script.Blueprints),
	require(script.Finishes),
}
local ALIAS: { [string]: string } = {
	weapons = "bag",
	rack = "bag",
	shop = "store",
	skins = "store",
	arenas = "fight",
	blueprints = "board",
}

local layer: ScreenGui
local shade: Frame
local design: Frame
local pageRoot: Frame
local scaler: UIScale
local purse: TextLabel
local blur: BlurEffect
local tabs: { [string]: { root: Frame, swing: Frame, hot: GuiObject, icon: GuiObject, label: TextLabel, dot: Frame } } =
	{}
local openId: string? = nil
local built = false
local signature = ""
local shownScrap = -1
local token = 0
local ensureBuilt: () -> ()

local function page(id: string): any
	for _, p in PAGES do
		if p.id == id then
			return p
		end
	end
	return nil
end

local function draw(fresh: boolean)
	local s = Net.state
	local p = if openId then page(openId) else nil
	if not s or not p then
		return
	end
	signature = p.key(s)
	local old = pageRoot
	pageRoot = UI.group(design, UDim2.fromOffset(1340, 540), UDim2.fromOffset(0, 108))
	pageRoot.Name = "Page_" .. p.id
	pageRoot.ZIndex = 2
	if old then
		-- keep scroll positions across a redraw
		local before = old:FindFirstChildWhichIsA("ScrollingFrame", true)
		local keep = if before and not fresh then before.CanvasPosition else nil
		old:Destroy()
		if keep then
			task.defer(function()
				local now = pageRoot:FindFirstChildWhichIsA("ScrollingFrame", true)
				if now then
					now.CanvasPosition = keep
				end
			end)
		end
	end
	p.build(pageRoot, s, {
		fresh = fresh,
		close = Menus.close,
		redraw = function()
			draw(false)
		end,
		edit = function(i: number)
			Menus.onEditSlot(i)
		end,
	})
end

local function paintTabs(first: boolean)
	local n = 0
	for _, p in PAGES do
		local t = tabs[p.id]
		local on = p.id == openId
		n += 1
		t.hot.Visible = on
		t.label.TextColor3 = if on then Color3.fromRGB(70, 20, 14) else P.Bone
		local ink = if on then Color3.fromRGB(70, 20, 14) else P.Molten
		if t.icon:IsA("ImageLabel") then
			t.icon.ImageColor3 = ink
		elseif t.icon:IsA("TextLabel") then
			t.icon.TextColor3 = ink
		end
		if first then
			t.swing.Rotation = (if n % 2 == 0 then 1 else -1) * (7 + n)
		elseif on then
			t.swing.Rotation = 7
		end
		Motion.spring(t.swing, { Rotation = 0 }, 1.9, 0.22)
	end
end

local function dots()
	local s = Net.state
	if not s then
		return
	end
	local canTemper = s.scrap >= s.temperCost
	local ore = false
	for _, n in s.ores do
		ore = ore or n > 0
	end
	tabs.fight.dot.Visible = s.weekly.chestReady
	tabs.bag.dot.Visible = canTemper
	tabs.smelter.dot.Visible = ore and s.smelt == nil
end

local function money()
	local s = Net.state
	if s and s.scrap ~= shownScrap then
		if shownScrap >= 0 then
			Motion.count(purse, shownScrap, s.scrap, 0.45, UI.fmt)
			Motion.pop(purse, 0.16)
		else
			purse.Text = UI.fmt(s.scrap)
		end
		shownScrap = s.scrap
	end
end

function Menus.isOpen(): boolean
	return openId ~= nil
end

function Menus.open(name: any?)
	local id = if type(name) == "string" then ALIAS[name] or name else "fight"
	if not page(id) then
		id = "fight"
	end
	if not Net.state or openId == id then
		return
	end
	ensureBuilt()
	if not Goods.ready then
		if id == "bag" or id == "smelter" or id == "merchant" then
			Goods.load()
			if not Net.state or openId == id then
				return
			end
		else
			task.spawn(Goods.load)
		end
	end
	local first = openId == nil
	openId = id
	token += 1
	if first then
		layer.Enabled = true
		shownScrap = -1
		Walk.hold("menus", true)
		Menus.onOpen()
		blur.Enabled = true
		blur.Size = 0
		Motion.tween(blur, 0.22, { Size = 20 })
		shade.BackgroundTransparency = 1
		Motion.tween(shade, 0.18, { BackgroundTransparency = 0.38 })
		design.Position = UDim2.new(0.5, 0, 0.5, -46)
		Motion.spring(design, { Position = UDim2.fromScale(0.5, 0.5) }, 3.4, 0.7)
		Sfx.play("open")
	else
		Sfx.play("whoosh")
	end
	money()
	dots()
	draw(true)
	paintTabs(first)
end

function Menus.close()
	if not openId then
		return
	end
	openId = nil
	token += 1
	local mine = token
	Sfx.play("back")
	Walk.hold("menus", false)
	Motion.tween(blur, 0.16, { Size = 0 })
	Motion.tween(shade, 0.16, { BackgroundTransparency = 1 })
	Motion.tween(
		design,
		0.16,
		{ Position = UDim2.new(0.5, 0, 0.5, -900) },
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In
	)
	task.delay(0.18, function()
		if token == mine then
			layer.Enabled = false
			blur.Enabled = false
			UI.clear(pageRoot)
		end
	end)
	Menus.onClose()
end

local function buildTabs()
	-- the beam
	local beam = UI.plate(design, "wood", UDim2.fromOffset(1240, 26), UDim2.fromOffset(100, 0))
	beam.ZIndex = 1
	for i, p in PAGES do
		local x = 104 + (i - 1) * 164
		local hang = UI.group(design, UDim2.fromOffset(158, 90), UDim2.fromOffset(x + 79, 12), V2(0.5, 0))
		hang.ZIndex = 3
		-- swings from the beam, so the pivot sits at the top
		local swing = UI.group(hang, UDim2.fromOffset(158, 180), UDim2.fromOffset(79, 0), V2(0.5, 0.5))
		for _, cx in { 36, 122 } do
			local link = UI.frame(swing, UDim2.fromOffset(5, 26), UDim2.fromOffset(cx, 90), P.Brass)
			UI.corner(link, 2)
			UI.stroke(link, P.IronDeep, 2)
		end
		local b = UI.card(swing, "tag", UDim2.fromOffset(158, 66), function()
			Menus.open(p.id)
		end, { pos = UDim2.fromOffset(79, 145), anchor = V2(0.5, 0.5) })
		b.Name = "Tab_" .. p.id
		b.ZIndex = 2
		local hot = UI.back(b, "hot")
		hot.ZIndex = 2
		local icon = UI.icon(b, p.icon, 26, P.Molten, UDim2.new(0, 24, 0.5, -2))
		icon.ZIndex = 3
		local label = UI.label(b, p.name, 23, P.Bone, {
			size = UDim2.new(1, -40, 1, -4),
			pos = UDim2.fromOffset(38, 0),
			z = 3,
		})
		local dot = UI.frame(b, UDim2.fromOffset(18, 18), UDim2.new(1, -8, 0, 6), P.Molten)
		dot.AnchorPoint = V2(0.5, 0.5)
		dot.ZIndex = 5
		dot.Visible = false
		UI.corner(dot, 9)
		UI.stroke(dot, P.IronDeep, 3)
		tabs[p.id] = { root = hang, swing = swing, hot = hot, icon = icon, label = label, dot = dot }
	end
	local bag = UI.plate(design, "leather", UDim2.fromOffset(160, 64), UDim2.fromOffset(1096, 34))
	bag.ZIndex = 3
	UI.nut(bag, 38, UDim2.new(0, 32, 0.5, -1)).ZIndex = 3
	purse = UI.label(bag, "0", 32, P.Bone, {
		x = "left",
		size = UDim2.new(1, -58, 1, -2),
		pos = UDim2.fromOffset(58, 0),
		z = 3,
	})
	local close = UI.card(design, "coral", UDim2.fromOffset(68, 68), Menus.close, { pos = UDim2.fromOffset(1270, 32) })
	close.Name = "CloseMenu"
	close.ZIndex = 4
	UI.icon(close, "x-small", 44, P.Bone, UDim2.new(0.5, 0, 0.5, -2)).ZIndex = 3
end

ensureBuilt = function()
	if built then
		return
	end
	built = true
	layer = UI.screen("Menus", 40, true)
	layer.Enabled = false
	shade = UI.frame(layer, UDim2.fromScale(1, 1), nil, Color3.fromRGB(20, 9, 18))
	shade.BackgroundTransparency = 1
	shade.Active = true
	blur = Instance.new("BlurEffect")
	blur.Name = "MenuBlur"
	blur.Size = 0
	blur.Enabled = false
	blur.Parent = Lighting
	design = UI.group(layer, UDim2.fromOffset(1340, 648), UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
	design.Name = "Stall"
	scaler = Instance.new("UIScale")
	scaler.Parent = design
	pageRoot = UI.group(design, UDim2.fromOffset(1340, 540), UDim2.fromOffset(0, 108))
	buildTabs()
	Screen.onLayout(function()
		local v = Screen.viewport()
		scaler.Scale = math.min(v.X / 1390, v.Y / 684)
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local id = openId
			local p: any = if id then page(id) else nil
			local tick: any = p and p.tick
			if tick and Net.state then
				(tick :: any)(Net.state)
			end
		end
	end)
end

function Menus.start()
	Net.on("open", function(payload: any)
		local panel = type(payload) == "table" and payload.panel
		if type(panel) == "string" and panel ~= "forge" and panel ~= "chest" then
			Menus.open(panel)
		end
	end)
	Net.on("state", function()
		if not openId then
			return
		end
		money()
		dots()
		local p = page(openId :: string)
		local s = Net.state
		if p and s and p.key(s) ~= signature then
			draw(false)
		end
	end)
end

return Menus
