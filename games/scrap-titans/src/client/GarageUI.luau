--!strict
-- Phone-first & PC block-grid mech builder UI with 3D ghost preview, mirror mode,
-- mutated block inventory tab, paint tool, slot switcher and 1-tap Test Range launch.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Defs = require(ReplicatedStorage.Shared.Defs)
local UiKit = require(script.Parent.UiKit)

local GarageUI = {}

local sendAction: ((string, { [string]: any }?) -> ())? = nil
local root: Frame? = nil
local active = false

local tool = "place" -- "place" | "remove" | "paint"
local selectedBlock = "frame"
local selectedMut: string? = nil
local selectedPaint = "rust"
local mirrorMode = true
local paletteTab = "blocks" -- "blocks" | "mutated" | "paints"

local builderState: { [string]: any }? = nil
local profileState: { [string]: any }? = nil

-- Top stats references.
local cpuLabel: TextLabel? = nil
local statsLabel: TextLabel? = nil
local validBadge: TextLabel? = nil
local mirrorBtn: TextButton? = nil
local toolBtns: { [string]: TextButton } = {}
local paletteScroll: ScrollingFrame? = nil
local slotRow: Frame? = nil

-- 3D hover ghost parts (primary + mirror twin).
local ghostA: Part? = nil
local ghostB: Part? = nil

local function cellToWorld(padPos: Vector3, x: number, y: number, z: number): Vector3
	local c = Config.Cell
	return padPos + Vector3.new(x * c, y * c + c / 2 + 0.5, z * c)
end

local function ensureGhosts()
	if ghostA == nil or ghostA.Parent == nil then
		local p = Instance.new("Part")
		p.Name = "BuildGhostA"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.Material = Enum.Material.Neon
		p.Transparency = 0.55
		p.Size = Vector3.new(Config.Cell * 0.96, Config.Cell * 0.96, Config.Cell * 0.96)
		p.Parent = workspace
		ghostA = p
	end
	if ghostB == nil or ghostB.Parent == nil then
		local p = Instance.new("Part")
		p.Name = "BuildGhostB"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.Material = Enum.Material.Neon
		p.Transparency = 0.65
		p.Size = Vector3.new(Config.Cell * 0.96, Config.Cell * 0.96, Config.Cell * 0.96)
		p.Parent = workspace
		ghostB = p
	end
end

local function hideGhosts()
	if ghostA then
		ghostA.Transparency = 1
	end
	if ghostB then
		ghostB.Transparency = 1
	end
end

local function findPreviewModel(): Model?
	local bs = builderState
	if bs == nil or type(bs.modelName) ~= "string" then
		return nil
	end
	local wfx = workspace:FindFirstChild("WorldFx")
	if wfx == nil then
		return nil
	end
	local m = wfx:FindFirstChild(bs.modelName)
	if m and m:IsA("Model") then
		return m
	end
	return nil
end

-- Raycasts from a screen point into the preview model to find target grid cell.
local function pickCell(screenX: number, screenY: number): (number?, number?, number?)
	local cam = workspace.CurrentCamera
	local model = findPreviewModel()
	local bs = builderState
	if cam == nil or model == nil or bs == nil or typeof(bs.padPos) ~= "Vector3" then
		return nil, nil, nil
	end
	local padPos = bs.padPos :: Vector3
	local ray = cam:ViewportPointToRay(screenX, screenY)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { model }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 240, rp)
	if hit == nil or hit.Instance == nil then
		return nil, nil, nil
	end
	local inst = hit.Instance
	if inst.Name == "BuildFloor" then
		if tool ~= "place" then
			return nil, nil, nil
		end
		local rel = hit.Position - padPos
		local gx = math.floor(rel.X / Config.Cell + 0.5)
		local gz = math.floor(rel.Z / Config.Cell + 0.5)
		return gx, 0, gz
	end
	local gx = inst:GetAttribute("GridX")
	local gy = inst:GetAttribute("GridY")
	local gz = inst:GetAttribute("GridZ")
	if type(gx) ~= "number" or type(gy) ~= "number" or type(gz) ~= "number" then
		return nil, nil, nil
	end
	if tool == "place" then
		local n = hit.Normal
		return gx + math.floor(n.X + 0.5), gy + math.floor(n.Y + 0.5), gz + math.floor(n.Z + 0.5)
	end
	return gx, gy, gz
end

local function refreshToolStyles()
	for name, btn in toolBtns do
		local isSel = name == tool
		btn.BackgroundColor3 = if isSel then UiKit.Colors.Amber else UiKit.Colors.Card
		btn.TextColor3 = if isSel then UiKit.Colors.DarkText else UiKit.Colors.Text
	end
	if mirrorBtn then
		mirrorBtn.Text = if mirrorMode then "MIRROR: ON" else "MIRROR: OFF"
		mirrorBtn.BackgroundColor3 = if mirrorMode then UiKit.Colors.Cyan else UiKit.Colors.Card
		mirrorBtn.TextColor3 = if mirrorMode then UiKit.Colors.DarkText else UiKit.Colors.Text
	end
end

local function rebuildPalette()
	local scroll = paletteScroll
	if scroll == nil then
		return
	end
	for _, ch in scroll:GetChildren() do
		if ch:IsA("GuiObject") then
			ch:Destroy()
		end
	end
	local prof = profileState
	local bs = builderState

	if paletteTab == "paints" then
		local owned = if prof and type(prof.paints) == "table" then prof.paints :: { [string]: boolean } else {}
		for i, p in Config.Paints do
			local has = owned[p.id] == true or p.free
			local isSel = selectedPaint == p.id
			local card = UiKit.button({
				name = "Paint_" .. p.id,
				text = "",
				size = UDim2.fromOffset(92, 68),
				color = if isSel then UiKit.Colors.Amber else UiKit.Colors.Card,
				stroke = if isSel then UiKit.Colors.Text else UiKit.Colors.Border,
				parent = scroll,
				onClick = function()
					if not has then
						return
					end
					selectedPaint = p.id
					tool = "paint"
					refreshToolStyles()
					rebuildPalette()
				end,
			})
			card.LayoutOrder = i
			local swatchCol = if p.id == "stock" then Color3.fromRGB(130, 134, 142) else Defs.color(p.color)
			UiKit.frame({
				size = UDim2.fromOffset(76, 22),
				pos = UDim2.fromOffset(8, 8),
				color = swatchCol,
				alpha = 0,
				radius = 6,
				parent = card,
			})
			UiKit.label({
				text = if has then p.label else "LOCKED",
				size = UDim2.new(1, -8, 0, 26),
				pos = UDim2.fromOffset(4, 36),
				color = if isSel then UiKit.Colors.DarkText elseif has then UiKit.Colors.Text else UiKit.Colors.Muted,
				textSize = 12,
				wrap = true,
				parent = card,
			})
		end
		return
	end

	if paletteTab == "mutated" then
		local stock = if bs and type(bs.mutStock) == "table" then bs.mutStock :: { [string]: number } else {}
		local count = 0
		for key, qty in stock do
			if qty > 0 then
				count += 1
				local id, mut = Defs.splitMutKey(key)
				local bDef = Defs.get(id)
				local mDef = Config.Mutations[mut]
				local isSel = selectedBlock == id and selectedMut == mut
				local card = UiKit.button({
					name = "Mut_" .. key,
					text = "",
					size = UDim2.fromOffset(128, 68),
					color = if isSel then UiKit.Colors.Gold else UiKit.Colors.Card,
					stroke = if mDef then Defs.color(mDef.color) else UiKit.Colors.Purple,
					parent = scroll,
					onClick = function()
						selectedBlock = id
						selectedMut = mut
						tool = "place"
						refreshToolStyles()
						rebuildPalette()
					end,
				})
				card.LayoutOrder = count
				UiKit.label({
					text = (if mDef then mDef.name else mut) .. " x" .. tostring(qty),
					size = UDim2.new(1, -8, 0, 22),
					pos = UDim2.fromOffset(4, 6),
					color = if isSel then UiKit.Colors.DarkText else UiKit.Colors.Gold,
					textSize = 12,
					parent = card,
				})
				UiKit.label({
					text = if bDef then bDef.name else id,
					size = UDim2.new(1, -8, 0, 32),
					pos = UDim2.fromOffset(4, 28),
					color = if isSel then UiKit.Colors.DarkText else UiKit.Colors.Text,
					textSize = 12,
					wrap = true,
					parent = card,
				})
			end
		end
		if count == 0 then
			UiKit.label({
				text = "No unplaced mutated blocks yet. Win battles, raids, or use Merchant / Tester Panel!",
				size = UDim2.fromOffset(420, 60),
				color = UiKit.Colors.Muted,
				textSize = 14,
				wrap = true,
				parent = scroll,
			})
		end
		return
	end

	-- Standard blocks tab.
	local unlockedMap = if prof and type(prof.unlocked) == "table"
		then prof.unlocked :: { [string]: { ok: boolean, reason: string } }
		else {}
	for i, id in Config.BuildOrder do
		local def = Defs.get(id)
		if def then
			local u = unlockedMap[id]
			local isUnlocked = if u then u.ok else (def.rank <= 1 and def.gate == nil)
			local isSel = selectedBlock == id and selectedMut == nil
			local card = UiKit.button({
				name = "Blk_" .. id,
				text = "",
				size = UDim2.fromOffset(102, 68),
				color = if isSel then UiKit.Colors.Amber elseif isUnlocked then UiKit.Colors.Card else UiKit.Colors.Bg,
				stroke = if isSel then UiKit.Colors.Text else UiKit.Colors.Border,
				parent = scroll,
				onClick = function()
					if not isUnlocked then
						return
					end
					selectedBlock = id
					selectedMut = nil
					tool = "place"
					refreshToolStyles()
					rebuildPalette()
				end,
			})
			card.LayoutOrder = i
			UiKit.frame({
				size = UDim2.fromOffset(18, 18),
				pos = UDim2.fromOffset(8, 8),
				color = Defs.color(def.color),
				alpha = if isUnlocked then 0 else 0.55,
				radius = 4,
				parent = card,
			})
			UiKit.label({
				text = tostring(def.cpu) .. " CPU",
				size = UDim2.new(1, -34, 0, 18),
				pos = UDim2.fromOffset(30, 8),
				alignX = Enum.TextXAlignment.Right,
				color = if isSel then UiKit.Colors.DarkText else UiKit.Colors.Cyan,
				textSize = 11,
				parent = card,
			})
			UiKit.label({
				text = if isUnlocked then def.name else (if u then u.reason else "Locked"),
				size = UDim2.new(1, -8, 0, 34),
				pos = UDim2.fromOffset(4, 30),
				color = if isSel
					then UiKit.Colors.DarkText
					elseif isUnlocked then UiKit.Colors.Text
					else UiKit.Colors.Muted,
				textSize = 11,
				wrap = true,
				parent = card,
			})
		end
	end
end

local function rebuildSlotRow()
	local row = slotRow
	if row == nil then
		return
	end
	for _, ch in row:GetChildren() do
		if ch:IsA("GuiObject") then
			ch:Destroy()
		end
	end
	local prof = profileState
	if prof == nil or type(prof.slots) ~= "table" then
		return
	end
	local activeSlot = if type(prof.active) == "number" then prof.active else 1
	for _, s in prof.slots :: { { index: number, name: string, cpu: number } } do
		local isSel = s.index == activeSlot
		local btn = UiKit.button({
			text = `#{s.index} {s.name}`,
			size = UDim2.fromOffset(104, 36),
			color = if isSel then UiKit.Colors.Cyan else UiKit.Colors.Card,
			textColor = if isSel then UiKit.Colors.DarkText else UiKit.Colors.Text,
			textSize = 12,
			radius = 8,
			parent = row,
			onClick = function()
				if sendAction then
					sendAction("switchSlot", { slot = s.index })
				end
			end,
		})
		btn.LayoutOrder = s.index
	end
end

local function refreshStats()
	local bs = builderState
	if bs == nil then
		return
	end
	if cpuLabel then
		cpuLabel.Text = `{bs.name}  |  CPU {bs.cpu} / {bs.cpuCap}`
	end
	if statsLabel then
		statsLabel.Text =
			`Blocks {bs.blocks}  •  Mass {bs.mass}  •  Speed {bs.speed}  •  Weapons {bs.weapons}  •  Drive {bs.drive}  •  Sym {bs.symmetry}%`
	end
	if validBadge then
		if bs.ok then
			validBadge.Text = "MECH READY"
			validBadge.TextColor3 = UiKit.Colors.Green
		else
			validBadge.Text = "FIX: " .. tostring(bs.reason)
			validBadge.TextColor3 = UiKit.Colors.Red
		end
	end
	rebuildPalette()
	rebuildSlotRow()
end

function GarageUI.updateBuilder(data: { [string]: any })
	builderState = data
	refreshStats()
end

function GarageUI.updateProfile(data: { [string]: any })
	profileState = data
	if active then
		refreshStats()
	end
end

function GarageUI.setVisible(vis: boolean)
	active = vis
	if root then
		root.Visible = vis
	end
	if not vis then
		hideGhosts()
	else
		refreshToolStyles()
		refreshStats()
	end
end

function GarageUI.init(gui: ScreenGui, actionCb: (string, { [string]: any }?) -> ())
	sendAction = actionCb
	local r = Instance.new("Frame")
	r.Name = "GarageUI"
	r.Size = UDim2.fromScale(1, 1)
	r.BackgroundTransparency = 1
	r.Visible = false
	r.ZIndex = 6
	r.Parent = gui
	root = r

	-- Top telemetry bar (below main HUD bar, mobile-safe).
	local top = UiKit.frame({
		name = "GarageTop",
		size = UDim2.new(1, -16, 0, 58),
		pos = UDim2.fromOffset(8, 66),
		color = UiKit.Colors.Bg,
		alpha = 0.14,
		stroke = UiKit.Colors.Border,
		parent = r,
	})
	cpuLabel = UiKit.label({
		text = "Mech | CPU 0 / 90",
		size = UDim2.new(0.42, 0, 0, 24),
		pos = UDim2.fromOffset(10, 4),
		alignX = Enum.TextXAlignment.Left,
		color = UiKit.Colors.Amber,
		textSize = 15,
		parent = top,
	})
	statsLabel = UiKit.label({
		text = "Blocks 0 • Speed 0 • Weapons 0",
		size = UDim2.new(0.56, 0, 0, 20),
		pos = UDim2.fromOffset(10, 32),
		alignX = Enum.TextXAlignment.Left,
		color = UiKit.Colors.Muted,
		textSize = 11,
		parent = top,
	})
	validBadge = UiKit.label({
		text = "MECH READY",
		size = UDim2.fromOffset(146, 22),
		pos = UDim2.new(1, -384, 0, 5),
		color = UiKit.Colors.Green,
		textSize = 13,
		parent = top,
	})

	UiKit.button({
		text = "+CPU",
		size = UDim2.fromOffset(68, 46),
		pos = UDim2.new(1, -230, 0, 6),
		color = UiKit.Colors.Purple,
		textSize = 13,
		parent = top,
		onClick = function()
			if sendAction then
				sendAction("upgradeCpu", nil)
			end
		end,
	})
	UiKit.button({
		text = "TEST",
		size = UDim2.fromOffset(72, 46),
		pos = UDim2.new(1, -156, 0, 6),
		color = UiKit.Colors.Cyan,
		textColor = UiKit.Colors.DarkText,
		textSize = 13,
		parent = top,
		onClick = function()
			if sendAction then
				sendAction("range", nil)
			end
		end,
	})
	UiKit.button({
		text = "BATTLE",
		size = UDim2.fromOffset(74, 46),
		pos = UDim2.new(1, -78, 0, 6),
		color = UiKit.Colors.Green,
		textColor = UiKit.Colors.DarkText,
		textSize = 14,
		parent = top,
		onClick = function()
			if sendAction then
				sendAction("battle", nil)
			end
		end,
	})

	-- Horizontal thumb-sized tool strip above the bottom palette tray (fits phone heights cleanly).
	local tools = UiKit.frame({
		name = "ToolDock",
		size = UDim2.new(1, -16, 0, 64),
		pos = UDim2.new(0, 8, 1, -194),
		color = UiKit.Colors.Bg,
		alpha = 0.16,
		stroke = UiKit.Colors.Border,
		parent = r,
	})
	local tScroll = Instance.new("ScrollingFrame")
	tScroll.Size = UDim2.new(1, -8, 1, -4)
	tScroll.Position = UDim2.fromOffset(4, 2)
	tScroll.BackgroundTransparency = 1
	tScroll.BorderSizePixel = 0
	tScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	tScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	tScroll.ScrollingDirection = Enum.ScrollingDirection.X
	tScroll.ScrollBarThickness = 2
	tScroll.Parent = tools
	local tList = Instance.new("UIListLayout")
	tList.FillDirection = Enum.FillDirection.Horizontal
	tList.VerticalAlignment = Enum.VerticalAlignment.Center
	tList.Padding = UDim.new(0, 6)
	tList.Parent = tScroll

	for _, entry in
		{ { id = "place", label = "PLACE" }, { id = "remove", label = "REMOVE" }, { id = "paint", label = "PAINT" } }
	do
		local btn = UiKit.button({
			text = entry.label,
			size = UDim2.fromOffset(82, 56),
			textSize = 13,
			parent = tScroll,
			onClick = function()
				tool = entry.id
				if entry.id == "paint" then
					paletteTab = "paints"
				elseif paletteTab == "paints" then
					paletteTab = "blocks"
				end
				refreshToolStyles()
				rebuildPalette()
			end,
		})
		toolBtns[entry.id] = btn
	end
	mirrorBtn = UiKit.button({
		text = "MIRROR: ON",
		size = UDim2.fromOffset(104, 56),
		textSize = 12,
		parent = tScroll,
		onClick = function()
			mirrorMode = not mirrorMode
			refreshToolStyles()
		end,
	})
	UiKit.button({
		text = "UNDO",
		size = UDim2.fromOffset(70, 56),
		color = UiKit.Colors.Card,
		textSize = 13,
		parent = tScroll,
		onClick = function()
			if sendAction then
				sendAction("undo", nil)
			end
		end,
	})
	for _, preset in { "Scrapper", "Longshot", "Bruiser" } do
		UiKit.button({
			text = preset,
			size = UDim2.fromOffset(82, 56),
			textSize = 12,
			parent = tScroll,
			onClick = function()
				if sendAction then
					sendAction("loadStarter", { id = preset })
				end
			end,
		})
	end
	UiKit.button({
		text = "PUBLISH",
		size = UDim2.fromOffset(82, 56),
		color = UiKit.Colors.Amber,
		textColor = UiKit.Colors.DarkText,
		textSize = 12,
		parent = tScroll,
		onClick = function()
			if sendAction then
				sendAction("publish", {})
			end
		end,
	})

	-- Bottom block palette tray.
	local tray = UiKit.frame({
		name = "PaletteTray",
		size = UDim2.new(1, -16, 0, 122),
		pos = UDim2.new(0, 8, 1, -126),
		color = UiKit.Colors.Bg,
		alpha = 0.12,
		stroke = UiKit.Colors.Border,
		parent = r,
	})

	-- Tabs + blueprint slots bar inside tray top.
	local tabBar = Instance.new("Frame")
	tabBar.Size = UDim2.new(1, -16, 0, 38)
	tabBar.Position = UDim2.fromOffset(8, 6)
	tabBar.BackgroundTransparency = 1
	tabBar.Parent = tray
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 6)
	tabLayout.Parent = tabBar

	for _, tb in
		{
			{ id = "blocks", label = "BLOCKS" },
			{ id = "mutated", label = "MUTATED" },
			{ id = "paints", label = "PAINTS" },
		}
	do
		UiKit.button({
			text = tb.label,
			size = UDim2.fromOffset(96, 36),
			color = UiKit.Colors.Card,
			textSize = 13,
			radius = 8,
			parent = tabBar,
			onClick = function()
				paletteTab = tb.id
				if tb.id == "paints" then
					tool = "paint"
				elseif tool == "paint" then
					tool = "place"
				end
				refreshToolStyles()
				rebuildPalette()
			end,
		})
	end

	local slots = Instance.new("Frame")
	slots.Name = "Slots"
	slots.Size = UDim2.new(1, -320, 0, 36)
	slots.BackgroundTransparency = 1
	slots.Parent = tabBar
	local sLayout = Instance.new("UIListLayout")
	sLayout.FillDirection = Enum.FillDirection.Horizontal
	sLayout.Padding = UDim.new(0, 6)
	sLayout.Parent = slots
	slotRow = slots

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Scroll"
	scroll.Size = UDim2.new(1, -16, 0, 74)
	scroll.Position = UDim2.fromOffset(8, 48)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	scroll.ScrollingDirection = Enum.ScrollingDirection.X
	scroll.ScrollBarThickness = 6
	scroll.Parent = tray
	local pLayout = Instance.new("UIListLayout")
	pLayout.FillDirection = Enum.FillDirection.Horizontal
	pLayout.Padding = UDim.new(0, 6)
	pLayout.Parent = scroll
	paletteScroll = scroll

	-- Tap / click in 3D viewport to place/remove/paint (ignores drags so orbit works cleanly on touch!).
	local pressPos: Vector2? = nil
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if not active or gameProcessed then
			return
		end
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			pressPos = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject, gameProcessed: boolean)
		local p0 = pressPos
		if not active or gameProcessed or p0 == nil then
			return
		end
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			pressPos = nil
			local p1 = Vector2.new(input.Position.X, input.Position.Y)
			if (p1 - p0).Magnitude > 14 then
				return
			end
			local gx, gy, gz = pickCell(p1.X, p1.Y)
			if gx and gy and gz and sendAction then
				if tool == "place" then
					sendAction("place", {
						x = gx,
						y = gy,
						z = gz,
						id = selectedBlock,
						mut = selectedMut,
						paint = if selectedPaint ~= "stock" then selectedPaint else nil,
						mirror = mirrorMode,
					})
				elseif tool == "remove" then
					sendAction("remove", { x = gx, y = gy, z = gz, mirror = mirrorMode })
				elseif tool == "paint" then
					sendAction("paint", { x = gx, y = gy, z = gz, paint = selectedPaint, mirror = mirrorMode })
				end
			end
		end
	end)

	-- Live 3D hover ghost on desktop.
	RunService.RenderStepped:Connect(function()
		if not active or UserInputService.TouchEnabled then
			hideGhosts()
			return
		end
		local bs = builderState
		if bs == nil or typeof(bs.padPos) ~= "Vector3" then
			hideGhosts()
			return
		end
		local mpos = UserInputService:GetMouseLocation()
		local gx, gy, gz = pickCell(mpos.X, mpos.Y)
		if gx == nil or gy == nil or gz == nil then
			hideGhosts()
			return
		end
		ensureGhosts()
		local padPos = bs.padPos :: Vector3
		local col = if tool == "remove"
			then UiKit.Colors.Red
			elseif tool == "paint" then UiKit.Colors.Purple
			else UiKit.Colors.Green
		if ghostA then
			ghostA.Color = col
			ghostA.Transparency = 0.55
			ghostA.CFrame = CFrame.new(cellToWorld(padPos, gx, gy, gz))
		end
		if ghostB then
			if mirrorMode and gx ~= 0 then
				ghostB.Color = UiKit.Colors.Cyan
				ghostB.Transparency = 0.65
				ghostB.CFrame = CFrame.new(cellToWorld(padPos, -gx, gy, gz))
			else
				ghostB.Transparency = 1
			end
		end
	end)

	refreshToolStyles()
end

return GarageUI
