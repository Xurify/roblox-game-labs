--!strict
-- The captain's table: one slab of timber slides up over the sky, with cloth ribbons to turn between
-- the shipyard, the chart, the market, the logbook and the paint locker. A tray along the front holds your goods.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Art = require(script.Parent.Parent.Art)
local Icons = require(script.Parent.Parent.Kit.Icons)
local Input = require(script.Parent.Parent.Input)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Paint = require(script.Parent.Parent.Kit.Paint)
local Screen = require(script.Parent.Parent.Kit.Screen)
local Sfx = require(script.Parent.Parent.Kit.Sfx)
local Flight = require(script.Parent.Flight)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Sounds = require(script.Parent.Parent.Sounds)
local Notes = require(script.Parent.Notes)
local Prompts = require(script.Parent.Prompts)

local C = Color3.fromRGB

export type Page = {
	frame: Frame,
	update: ((state: any) -> ())?,
	market: ((market: any) -> ())?,
	shown: ((on: boolean) -> ())?,
}
type Tab = {
	id: string,
	name: string,
	icon: string,
	make: (Frame) -> Page,
	page: Page?,
	button: ImageButton?,
	key: ImageLabel?,
	dot: ImageLabel?,
}

local Table = {
	W = 1440, -- page width in design units
	H = 640,
}

local tabs: { Tab } = {}
local gui: ScreenGui
local board: Frame -- slides
local desk: Frame -- scaled, centred content
local slab: ImageLabel
local blur: BlurEffect
local current: Tab? = nil
local open = false
local state: any = nil
local market: any = nil
local flagged: { [string]: boolean } = {}
local purse: { [string]: { label: TextLabel, shown: number, box: Frame } } = {}

function Table.add(id: string, name: string, icon: string, make: (Frame) -> Page)
	table.insert(tabs, { id = id, name = name, icon = icon, make = make })
end

local function find(id: string): Tab?
	for _, t in tabs do
		if t.id == id then
			return t
		end
	end
	return nil
end

local function dressTab(t: Tab, on: boolean)
	local b = t.button
	if not b then
		return
	end
	Look.dress(b, if on then "red" else "sail")
	local ink = if on then Art.Cream else Art.Ink
	for _, d in b:GetChildren() do
		if d:IsA("TextLabel") then
			d.TextColor3 = ink
			local lift = if on then 0 else -9
			if d.AnchorPoint.Y == 0 then
				lift -= 25
			end
			d.Position = UDim2.fromOffset(d.Position.X.Offset, b.Size.Y.Offset / 2 + lift)
		end
	end
	Motion.spring(b, { Position = UDim2.fromOffset(b.Position.X.Offset, if on then 36 else 34) }, 5, 0.55)
	b.ZIndex = if on then 4 else 2
end

local function turnTo(t: Tab)
	if current == t then
		return
	end
	local old = current
	current = t
	if old then
		dressTab(old, false)
		local page = old.page
		if page then
			if page.shown then
				page.shown(false)
			end
			page.frame.Visible = false
		end
	end
	dressTab(t, true)
	local page = t.page
	if not page then
		local holder = Look.box(desk, Table.W, Table.H, UDim2.fromOffset(0, 96))
		holder.Name = "Page_" .. t.id
		holder.ZIndex = 3
		page = t.make(holder)
		t.page = page
	end
	if page then
		page.frame.Visible = true
		local holder = page.frame.Parent
		if holder and holder:IsA("GuiObject") then
			holder.Visible = true
		end
		if state and page.update then
			page.update(state)
		end
		if market and page.market then
			page.market(market)
		end
		if page.shown then
			page.shown(true)
		end
		local dir = 1
		if old then
			dir = if (table.find(tabs, t) :: number) > (table.find(tabs, old) :: number) then 1 else -1
		end
		page.frame.Position = UDim2.fromOffset(70 * dir, 96)
		Motion.spring(page.frame, { Position = UDim2.fromOffset(0, 96) }, 4.6, 0.82)
	end
end

local function buildTray()
	local tray = Look.panel(desk, "groove", 1180, 62, UDim2.fromOffset(720, 752), Vector2.new(0.5, 0))
	tray.ZIndex = 2
	local x = 30
	local function pocket(item: string, w: number)
		local box = Look.box(tray, w, 62, UDim2.fromOffset(x, 0))
		box.Name = "Pocket_" .. item
		Goods.icon(box, item, 52, UDim2.fromOffset(0, 5))
		local l = Look.text(box, "0", 27, Art.Cream, true)
		Look.at(l, 60, 0, w - 60, 62)
		purse[item] = { label = l, shown = 0, box = box }
		x += w
		local hint = Goods.name(item, Config.MaterialNames)
		local tip = Look.panel(box, "note", #hint * 10 + 30, 36, UDim2.fromOffset(40, -8), Vector2.new(0.5, 1))
		tip.Visible = false
		tip.ZIndex = 9
		local tl = Look.text(tip, hint, 18, Art.Ink, true)
		tl.Size = UDim2.fromScale(1, 0.95)
		Look.centre(tl)
		box.MouseEnter:Connect(function()
			tip.Visible = true
			Motion.pop(tip, 0.5)
		end)
		box.MouseLeave:Connect(function()
			tip.Visible = false
		end)
	end
	pocket("gleam", 220)
	for _, item in Goods.Order do
		pocket(item, 155)
	end
end

local function buildDesk()
	gui = Screen.layer("CloudwrightTable", 20, true)
	gui.Enabled = false
	board = Instance.new("Frame")
	board.Name = "Board"
	board.BackgroundTransparency = 1
	board.Size = UDim2.fromScale(1, 1)
	board.Active = true
	board.Parent = gui

	-- A soft dusk behind the table so the sky still shows but never competes.
	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.BorderSizePixel = 0
	shade.BackgroundColor3 = C(58, 34, 52)
	shade.BackgroundTransparency = 0.55
	shade.Size = UDim2.fromScale(1, 1.4)
	shade.ZIndex = 0
	shade.Parent = board

	local plate = Paint.plate({
		w = 560,
		h = 300,
		look = "wood",
		shape = "round",
		radius = 10,
		planks = 5,
		color = C(146, 92, 62),
		color2 = C(112, 66, 48),
		edge = C(78, 44, 36),
		border = 5,
		bevel = 0.5,
		grain = 0.55,
		wear = 0.35,
		shadow = 12,
		seed = 61,
	})
	slab = Instance.new("ImageLabel")
	slab.Name = "Slab"
	Paint.apply(slab, plate)
	slab.ZIndex = 1
	slab.Parent = board
	local lip = Look.panel(board, "brass", 100, 10)
	lip.Name = "Lip"
	lip.ZIndex = 1

	desk = Look.box(board, Table.W, 830, UDim2.fromScale(0.5, 1), Vector2.new(0.5, 1))
	desk.Name = "Desk"
	desk.ZIndex = 2
	local scale = Instance.new("UIScale")
	scale.Parent = desk
	Screen.onLayout(function()
		local v = gui.AbsoluteSize
		if v.X < 10 then
			v = Screen.viewport()
		end
		local k = math.min(v.X / (Table.W + 60), v.Y / 846)
		scale.Scale = k
		slab.Position = UDim2.new(0, -30, 1, math.floor(-746 * k))
		slab.Size = UDim2.new(1, 60, 0, math.floor(790 * k))
		lip.Position = UDim2.new(0, -20, 1, math.floor(-744 * k))
		lip.Size = UDim2.new(1, 40, 0, math.max(12, math.floor(24 * k)))
	end)

	-- Ribbons, tucked behind the lip of the table.
	local widths = { 206, 170, 186, 198, 206 }
	local total = 0
	for i = 1, #tabs do
		total += (widths[i] or 190) + 10
	end
	local x = 720 - total / 2
	for i, t in tabs do
		local w = widths[i] or 190
		local plateSail = Look.plate("sail")
		local b = Instance.new("ImageButton")
		b.Name = "Tab_" .. t.id
		b.AutoButtonColor = false
		Paint.apply(b, plateSail)
		b.AnchorPoint = Vector2.new(0.5, 0)
		b.Size = UDim2.fromOffset(w + plateSail.pad * 2, 72 + plateSail.pad * 2)
		b.Position = UDim2.fromOffset(x + w / 2, 34)
		b.ZIndex = 2
		local icon = Icons.make(b, t.icon, 28, Art.Ink)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.fromOffset(plateSail.pad + 18, plateSail.pad + 27)
		local l = Look.title(b, t.name, 27, Art.Ink)
		Look.at(l, plateSail.pad + 56, plateSail.pad + 2, w - 60, 48)
		local dot =
			Look.panel(b, "red", 20, 20, UDim2.new(1, -plateSail.pad - 6, 0, plateSail.pad + 4), Vector2.new(0.5, 0.5))
		dot.Visible = flagged[t.id] == true
		t.dot = dot
		t.button = b
		Motion.button(b, {
			hover = 1.04,
			down = 0.95,
			onHover = function()
				Sfx.play("hover")
			end,
		})
		b.Activated:Connect(function()
			if current ~= t then
				Sfx.play("page")
				turnTo(t)
			end
		end)
		b.Parent = desk
		x += w + 10
	end

	local close = Look.button(desk, {
		name = "CloseTable",
		text = "",
		w = 58,
		h = 58,
		kind = "red",
		icon = "x-small",
		size = 24,
		sound = "back",
		pos = UDim2.fromOffset(1440, 32),
		anchor = Vector2.new(1, 0),
		click = function()
			Table.close()
		end,
	})
	close.face.ZIndex = 5
	buildTray()
end

function Table.isOpen(): boolean
	return open
end

function Table.open(id: string?)
	local t = find(id or "yard") or tabs[1]
	if open then
		if current == t then
			Table.close()
		else
			Sfx.play("page")
			turnTo(t)
		end
		return
	end
	if not gui then
		buildDesk()
	end
	open = true
	Input.blocked = true
	Notes.quiet = true
	Flight.show(false)
	Prompts.show(false)
	Sounds.indoors(true)
	Sfx.play("open")
	Sfx.play("page")
	gui.Enabled = true
	blur.Enabled = true
	Motion.tween(blur, 0.22, { Size = 16 })
	board.Position = UDim2.fromScale(0, 1)
	Motion.spring(board, { Position = UDim2.new() }, 3.6, 0.8)
	turnTo(t)
	if UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1 then
		GuiService:Select(desk)
	end
end

function Table.close()
	if not open then
		return
	end
	open = false
	Input.blocked = false
	Notes.resume()
	Sounds.indoors(false)
	Sfx.play("shut")
	GuiService.SelectedObject = nil
	Motion.tween(blur, 0.18, { Size = 0 })
	Motion.tween(board, 0.18, { Position = UDim2.fromScale(0, 1.05) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.19, function()
		if not open then
			gui.Enabled = false
			blur.Enabled = false
			local t = current
			if t and t.page and t.page.shown then
				t.page.shown(false)
			end
			if t and t.page then
				t.page.frame.Visible = false
			end
			if t then
				dressTab(t, false)
			end
			current = nil
		end
	end)
	Flight.show(true)
	Prompts.show(true)
end

-- Turn one page left or right with the shoulder buttons or Q and E.
function Table.flick(step: number)
	local t = current
	if not open or not t then
		return
	end
	local i = (table.find(tabs, t) :: number) + step
	local to = tabs[(i - 1) % #tabs + 1]
	Sfx.play("page")
	turnTo(to)
end

function Table.flag(id: string, on: boolean)
	flagged[id] = on
	local t = find(id)
	if t and t.dot then
		t.dot.Visible = on
	end
end

function Table.update(s: any)
	state = s
	if not open then
		return
	end
	for item, p in purse do
		local n = tonumber(s.wallet and s.wallet[item]) or 0
		if n ~= p.shown then
			Motion.count(p.label, p.shown, n, 0.5, Art.short)
			if n > p.shown then
				Motion.pop(p.box, 1)
			end
			p.shown = n
		end
	end
	if current and current.page and current.page.update then
		current.page.update(s)
	end
end

function Table.market(m: any)
	market = m
	if open and current and current.page and current.page.market then
		current.page.market(m)
	end
end

-- Lay the table before anyone sits down: the first page is ready when the title lifts.
function Table.warm(id: string)
	local t = find(id)
	if not t or t.page or open then
		return
	end
	if not gui then
		buildDesk()
	end
	local holder = Look.box(desk, Table.W, Table.H, UDim2.fromOffset(0, 96))
	holder.Name = "Page_" .. t.id
	holder.ZIndex = 3
	local page = t.make(holder)
	t.page = page
	holder.Visible = false
	if page then
		if page.shown then
			page.shown(false)
		end
		page.frame.Visible = false
		if state and page.update then
			page.update(state)
		end
	end
end

function Table.start()
	blur = Instance.new("BlurEffect")
	blur.Name = "TableBlur"
	blur.Size = 0
	blur.Enabled = false
	blur.Parent = Lighting
	UserInputService.InputBegan:Connect(function(input, busy)
		if not open or busy then
			return
		end
		if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonL1 then
			Table.flick(-1)
		elseif input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonR1 then
			Table.flick(1)
		end
	end)
end

return Table
