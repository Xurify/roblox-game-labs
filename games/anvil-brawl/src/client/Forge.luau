--!strict
-- The Forge: snap-grid weapon editor. The grid is shown sideways (grip on the left,
-- weapon tip to the right) so 5 x 6 cells fit a landscape phone at >= 56 px each.
-- Live budget check uses the same Blueprint.validate the server runs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Net = require(script.Parent.Net)
local UI = require(script.Parent.UI)
ReplicatedStorage:WaitForChild("Shared", 10)
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Blueprint = require(Shared.Sim.Blueprint)

local C = UI.C
local G = Config.Grid

local Forge = {}
Forge.onOpen = function() end :: () -> ()

type Placement = { p: string, x: number, y: number }

local screen: ScreenGui
local panel: Frame
local cells: { [string]: TextButton } = {}
local paletteFrame: ScrollingFrame
local weightFill: Frame
local powerFill: Frame
local weightText: TextLabel
local powerText: TextLabel
local statText: TextLabel
local errText: TextLabel
local guideText: TextLabel
local saveBtn: TextButton
local slotRow: Frame
local nameBox: TextBox

local parts: { Placement } = {}
local selected = "handle"
local slotIx = 1
local isOpen = false
local pulse: Tween? = nil

local function key(x: number, y: number): string
	return x .. "," .. y
end

local function find(x: number, y: number): number?
	for i, pl in parts do
		if pl.x == x and pl.y == y then
			return i
		end
	end
	return nil
end

local function unlockedSet(): { [string]: boolean }
	local set = {}
	local s = Net.state
	if s and s.unlocked then
		for _, id in s.unlocked do
			set[id] = true
		end
	end
	return set
end

local function abbrev(id: string): string
	local short = {
		handle = "HAFT",
		hammer = "HAMR",
		rocket = "RKT",
		blade = "BLDE",
		spring = "SPRG",
		chain = "CHN",
		magnet = "MAG",
		coil = "COIL",
		gyro = "GYRO",
	}
	return short[id] or string.upper(string.sub(id, 1, 4))
end

-- Next step of the Rocket Hammer guide (tutorial step 1), or nil when done.
local function guideStep(): Placement?
	local s = Net.state
	if not (s and s.tutorial == 1) then
		return nil
	end
	for _, want in Config.Presets.rocketHammer.parts do
		local i = find(want.x, want.y)
		if not i or parts[i].p ~= want.p then
			return want
		end
	end
	return nil
end

local refresh: () -> ()

local function setSelected(id: string)
	selected = id
	refresh()
end

local function tapCell(x: number, y: number)
	local i = find(x, y)
	if i then
		if parts[i].p == selected then
			table.remove(parts, i)
		else
			parts[i] = { p = selected, x = x, y = y }
		end
	else
		if #parts >= G.MaxParts then
			return
		end
		table.insert(parts, { p = selected, x = x, y = y })
	end
	local b = cells[key(x, y)]
	local sc = b and b:FindFirstChildOfClass("UIScale")
	if sc then
		sc.Scale = 0.8
		TweenService:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	local step = guideStep()
	if step then
		selected = step.p
	end
	refresh()
end

local function loadSlot(i: number)
	slotIx = i
	parts = {}
	local s = Net.state
	local slot = s and s.slots and s.slots[i]
	if slot then
		for _, pl in slot.parts do
			table.insert(parts, { p = pl.p, x = pl.x, y = pl.y })
		end
		nameBox.Text = slot.name
	else
		nameBox.Text = "New Blueprint"
	end
	local step = guideStep()
	if step then
		selected = step.p
	end
	refresh()
end

local function loadPreset(id: string)
	parts = {}
	for _, pl in Config.Presets[id].parts do
		table.insert(parts, { p = pl.p, x = pl.x, y = pl.y })
	end
	nameBox.Text = Config.Presets[id].name
	refresh()
end

refresh = function()
	if not isOpen then
		return
	end
	local s = Net.state
	local budget = (s and s.budget) or { weight = Config.Budget.BaseWeight, power = Config.Budget.BasePower }
	local unlocked = unlockedSet()
	local bp: Blueprint.Blueprint = { parts = parts }
	local r = Blueprint.validate(bp, budget, Config, unlocked)
	local step = guideStep()

	-- Cells + snap socket glow.
	if pulse then
		pulse:Cancel()
		pulse = nil
	end
	local socketSet: { [string]: boolean } = {}
	for _, sc in Blueprint.sockets(bp, Config) do
		socketSet[key(sc.x, sc.y)] = true
	end
	for y = G.MinY, G.MaxY do
		for x = G.MinX, G.MaxX do
			local cellKey = key(x, y)
			local b = cells[cellKey]
			local i = find(x, y)
			local stroke = b:FindFirstChildOfClass("UIStroke") :: UIStroke
			if i then
				local def = Config.Parts[parts[i].p]
				b.BackgroundColor3 = UI.rgb(def.color)
				b.Text = abbrev(parts[i].p)
				b.BackgroundTransparency = 0
				stroke.Color = if x == 0 and y == 0 then C.gold else C.line
				stroke.Thickness = if x == 0 and y == 0 then 3 else 1
				stroke.Transparency = 0
			elseif socketSet[cellKey] then
				b.BackgroundColor3 = C.panel2
				b.BackgroundTransparency = 0.08
				b.Text = if x == 0 and y == 0 then "GRIP" else "+"
				stroke.Color = if x == 0 and y == 0 then C.gold else C.info
				stroke.Thickness = if x == 0 and y == 0 then 3 else 2
				stroke.Transparency = 0.15
			else
				b.BackgroundColor3 = C.panel
				b.BackgroundTransparency = 0.55
				b.Text = if x == 0 and y == 0 then "GRIP" else ""
				stroke.Color = if x == 0 and y == 0 then C.gold else C.line
				stroke.Thickness = if x == 0 and y == 0 then 3 else 1
				stroke.Transparency = 0.4
			end
			if step and step.x == x and step.y == y then
				stroke.Color = C.gold
				stroke.Thickness = 4
				stroke.Transparency = 0
				pulse = TweenService:Create(
					stroke,
					TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{ Transparency = 0.8 }
				);
				(pulse :: Tween):Play()
			end
		end
	end

	-- Palette.
	UI.clear(paletteFrame)
	for order, id in Config.PartOrder do
		local def = Config.Parts[id]
		local open = unlocked[id] == true
		local label = if open
			then string.format("%s\nW%d  P%d", def.name, def.weight, def.power)
			else string.format(
				"🔒 %s\n%s",
				def.name,
				if def.unlockDay
					then string.format("Lv %d + Day %d", def.unlockLevel, def.unlockDay)
					else "Lv " .. def.unlockLevel
			)
		local b = UI.button(paletteFrame, label, function()
			if open then
				setSelected(id)
			end
		end, if open then UI.rgb(def.color) else C.panel, UDim2.new(1, -8, 0, 58))
		b.LayoutOrder = order
		b.TextSize = 15
		b.TextColor3 = if open then C.text else C.dim
		if id == selected then
			local st = b:FindFirstChildOfClass("UIStroke") :: UIStroke
			st.Color = C.gold
			st.Thickness = 4
			st.Transparency = 0
		end
	end

	-- Budget bars + stats.
	local wr = math.clamp(r.weight / math.max(1, budget.weight), 0, 1.2)
	local pr = math.clamp(r.power / math.max(1, budget.power), 0, 1.2)
	weightFill.Size = UDim2.fromScale(math.min(1, wr), 1)
	powerFill.Size = UDim2.fromScale(math.min(1, pr), 1)
	weightFill.BackgroundColor3 = if r.weight > budget.weight then C.bad else C.accent
	powerFill.BackgroundColor3 = if r.power > budget.power then C.bad else C.info
	weightText.Text = string.format("WEIGHT %d / %d", r.weight, budget.weight)
	powerText.Text = string.format("POWER %d / %d", r.power, budget.power)
	if #parts > 0 then
		local st = Blueprint.stats(bp, Config, nil)
		local extra = {}
		if st.thrust > 0 then
			table.insert(extra, "BOOST")
		end
		if st.whirl then
			table.insert(extra, "WHIRL")
		end
		if st.magnet > 0 then
			table.insert(extra, "MAGNET")
		end
		if st.arcs > 0 then
			table.insert(extra, "ARC x" .. st.arcs)
		end
		statText.Text = string.format(
			"DMG %d · %.2fs · reach %.1f%s",
			math.floor(st.damage),
			st.cooldown,
			st.reach,
			if #extra > 0 then " · " .. table.concat(extra, " ") else ""
		)
	else
		statText.Text = "Empty grid"
	end
	if r.ok then
		errText.Text = "✔ Buildable"
		errText.TextColor3 = C.good
	else
		errText.Text = "✖ " .. tostring(r.errors[1])
		errText.TextColor3 = C.bad
	end
	saveBtn.BackgroundColor3 = if r.ok then C.good else C.panel
	saveBtn.Text = if r.ok then "FORGE IT!" else "FIX FIRST"

	if step then
		guideText.Text = string.format(
			"Tap the glowing cell to place a %s (%d left)",
			Config.Parts[step.p].name,
			(function()
				local n = 0
				for _, want in Config.Presets.rocketHammer.parts do
					local i = find(want.x, want.y)
					if not i or parts[i].p ~= want.p then
						n += 1
					end
				end
				return n
			end)()
		)
		guideText.TextColor3 = C.gold
	elseif s and s.tutorial == 1 and r.ok then
		guideText.Text = "Rocket Hammer ready: tap FORGE IT!"
		guideText.TextColor3 = C.good
	else
		guideText.Text = "Pick a part, tap a cell. Tap again to remove. Grip must be a Haft."
		guideText.TextColor3 = C.dim
	end
	if s and s.tutorial == 1 and r.ok and not step then
		local sc = saveBtn:FindFirstChildOfClass("UIScale")
		if sc then
			sc.Scale = 1.08
			TweenService:Create(sc, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end

	-- Slots.
	UI.clear(slotRow)
	local count = if s then math.min(s.slotCount or 3, #(s.slots or {}) + 1) else 1
	for i = 1, count do
		local has = s and s.slots and s.slots[i]
		local b = UI.button(slotRow, if has then tostring(i) else "+", function()
			loadSlot(i)
		end, if i == slotIx then C.accent else C.panel2, UDim2.fromOffset(56, 56))
		b.LayoutOrder = i
	end
end

local function build()
	screen = UI.screen("Forge", 20)
	screen.Enabled = false
	-- Size from the real GUI area (excludes the top bar inset), not the camera.
	local area = screen.AbsoluteSize
	if area.Y < 100 then
		area = UI.viewport() - Vector2.new(0, 36)
	end
	local w = math.min(area.X - 16, 900)
	local h = math.min(area.Y - 12, 470)
	local cell = math.clamp(math.floor((h - 34) / (G.MaxX - G.MinX + 1)), 52, 64)
	local gridW = (G.MaxY - G.MinY + 1) * cell
	local gridH = (G.MaxX - G.MinX + 1) * cell

	local shade = UI.frame(screen, UDim2.fromScale(1, 1), nil, Color3.new(0, 0, 0))
	shade.BackgroundTransparency = 0.45
	panel = UI.frame(screen, UDim2.fromOffset(w, h), UDim2.fromScale(0.5, 0.5), C.bg)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	UI.corner(panel, 14)
	UI.stroke(panel, C.accent, 3)

	-- Grid (left): columns = y (grip left -> tip right), rows = x.
	local grid = UI.frame(panel, UDim2.fromOffset(gridW, gridH), UDim2.fromOffset(8, 8), C.panel)
	grid.BackgroundTransparency = 0.5
	UI.corner(grid, 8)
	for y = G.MinY, G.MaxY do
		for x = G.MinX, G.MaxX do
			local b = Instance.new("TextButton")
			b.Size = UDim2.fromOffset(cell - 4, cell - 4)
			b.Position = UDim2.fromOffset((y - G.MinY) * cell + 2, (G.MaxX - x) * cell + 2)
			b.AutoButtonColor = true
			b.Font = Enum.Font.GothamBlack
			b.TextSize = 14
			b.TextColor3 = C.text
			b.TextStrokeTransparency = 0.4
			b.BorderSizePixel = 0
			b.Parent = grid
			UI.corner(b, 8)
			UI.stroke(b, C.line, 1)
			Instance.new("UIScale").Parent = b
			b.Activated:Connect(function()
				tapCell(x, y)
			end)
			cells[key(x, y)] = b
		end
	end
	local tipArrow = UI.text(panel, "grip ◀   your weapon   ▶ tip", 14, C.dim)
	tipArrow.Position = UDim2.fromOffset(8, 10 + gridH)
	tipArrow.Size = UDim2.fromOffset(gridW, 18)

	-- Header (right of the grid).
	local rightX = gridW + 20
	local title = UI.text(panel, "THE FORGE", 22, C.accent, true)
	title.Position = UDim2.fromOffset(rightX, 6)
	title.Size = UDim2.new(1, -(rightX + 70), 0, 28)
	title.TextXAlignment = Enum.TextXAlignment.Left
	guideText = UI.text(panel, "", 14, C.dim, true)
	guideText.Position = UDim2.fromOffset(rightX, 34)
	guideText.Size = UDim2.new(1, -(rightX + 70), 0, 36)
	guideText.TextXAlignment = Enum.TextXAlignment.Left
	guideText.TextYAlignment = Enum.TextYAlignment.Top
	local close = UI.button(panel, "✕", function()
		Forge.close()
	end, C.bad, UDim2.fromOffset(56, 56))
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -6, 0, 6)

	-- Palette + info columns (full right width; FORGE IT! sits along the bottom).
	local rightW = w - rightX - 8
	local palW = math.clamp(math.floor(rightW * 0.44), 120, 200)
	local function scroller(x: number, width: UDim): ScrollingFrame
		local sf = Instance.new("ScrollingFrame")
		sf.Position = UDim2.fromOffset(x, 74)
		sf.Size = UDim2.new(width.Scale, width.Offset, 1, -142)
		sf.BackgroundTransparency = 1
		sf.BorderSizePixel = 0
		sf.ScrollBarThickness = 6
		sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
		sf.CanvasSize = UDim2.new()
		sf.Parent = panel
		UI.list(sf, false, 4)
		return sf
	end
	paletteFrame = scroller(rightX, UDim.new(0, palW))
	local info = scroller(rightX + palW + 8, UDim.new(0, math.max(120, rightW - palW - 8)))
	local function bar(color: Color3, order: number): (Frame, TextLabel)
		local t = UI.text(info, "", 14, C.text, true)
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.LayoutOrder = order
		local back = UI.frame(info, UDim2.new(1, -8, 0, 12), nil, C.panel2)
		back.LayoutOrder = order + 1
		UI.corner(back, 6)
		local fill = UI.frame(back, UDim2.fromScale(0, 1), nil, color)
		UI.corner(fill, 6)
		return fill, t
	end
	weightFill, weightText = bar(C.accent, 1)
	powerFill, powerText = bar(C.info, 3)
	errText = UI.text(info, "", 15, C.good, true)
	errText.LayoutOrder = 5
	errText.TextXAlignment = Enum.TextXAlignment.Left
	statText = UI.text(info, "", 14, C.text)
	statText.LayoutOrder = 6
	statText.Size = UDim2.new(1, -8, 0, 36)
	statText.TextXAlignment = Enum.TextXAlignment.Left

	slotRow = UI.frame(info, UDim2.new(1, -8, 0, 0), nil, C.bg)
	slotRow.AutomaticSize = Enum.AutomaticSize.Y
	slotRow.BackgroundTransparency = 1
	slotRow.LayoutOrder = 7
	local slotLayout = UI.list(slotRow, true, 4)
	slotLayout.Wraps = true

	nameBox = Instance.new("TextBox")
	nameBox.Size = UDim2.new(1, -8, 0, 44)
	nameBox.BackgroundColor3 = C.panel
	nameBox.TextColor3 = C.text
	nameBox.Font = Enum.Font.GothamBold
	nameBox.TextSize = 16
	nameBox.ClearTextOnFocus = false
	nameBox.PlaceholderText = "Blueprint name"
	nameBox.LayoutOrder = 8
	nameBox.Parent = info
	UI.corner(nameBox, 8)

	local function wide(text: string, fn: () -> (), order: number)
		local b = UI.button(info, text, fn, C.panel2, UDim2.new(1, -8, 0, 56))
		b.TextSize = 15
		b.LayoutOrder = order
	end
	wide("Preset: Rocket Hammer", function()
		loadPreset("rocketHammer")
	end, 9)
	wide("Preset: Scrap Stick", function()
		loadPreset("starter")
	end, 10)
	wide("Clear grid", function()
		parts = { { p = "handle", x = 0, y = 0 } }
		refresh()
	end, 11)

	-- Save bar (bottom of right side, thumb-sized 56 px tall).
	saveBtn = UI.button(panel, "FORGE IT!", function()
		Net.send("forge", { slot = slotIx, parts = parts, name = nameBox.Text })
	end, C.good)
	saveBtn.AnchorPoint = Vector2.new(0, 1)
	saveBtn.Size = UDim2.fromOffset(rightW, 56)
	saveBtn.Position = UDim2.new(0, rightX, 1, -8)
	saveBtn.TextSize = 18
	saveBtn.Font = Enum.Font.GothamBlack
end

function Forge.isOpen(): boolean
	return isOpen
end

function Forge.open(slot: number?)
	local s = Net.state
	if s and s.arena and s.arena.ctx ~= "hub" then
		return
	end
	Forge.onOpen()
	isOpen = true
	screen.Enabled = true
	loadSlot(slot or (if s then s.equipped or 1 else 1))
end

function Forge.close()
	isOpen = false
	screen.Enabled = false
	if pulse then
		pulse:Cancel()
		pulse = nil
	end
end

function Forge.start()
	build()
	Net.on("state", function()
		if isOpen then
			refresh()
		end
	end)
	Net.on("forged", function(d)
		if d.ok then
			Forge.close()
		elseif isOpen then
			errText.Text = "✖ " .. tostring(d.errors and d.errors[1] or "rejected")
			errText.TextColor3 = C.bad
		end
	end)
	Net.on("open", function(d)
		if d.panel == "forge" then
			Forge.open()
		end
	end)
end

return Forge
