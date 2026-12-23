--!strict
-- The bench. Parts hang on their runner at the left, the instruction page is on the right, tools lie
-- in front, and the machine stands in the middle on the cutting mat.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Art = require(script.Parent.Parent.Art)
local Box = require(script.Parent.Box)
local Config = require(ReplicatedStorage.Shared.Config)
local Defs = require(ReplicatedStorage.Shared.Defs)
local Doll = require(script.Parent.Doll)
local Icons = require(script.Parent.Parent.Kit.Icons)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Screen = require(script.Parent.Parent.Kit.Screen)
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local Garage = {}
local rgb = Color3.fromRGB
local C = Enum.TextXAlignment.Center
local INK = rgb(27, 27, 32)
local JIG = 5

local gui: ScreenGui
local built = false
local send: (string, { [string]: any }?) -> () = function(_: string, _: { [string]: any }?) end
local open = false
local parts: { [string]: any } = {}
local bench: { [string]: any }? = nil
local profile: { [string]: any } = {}
local tool = "place"
local mirror = true
local block = "frame"
local mut: string? = nil
local paint = "stock"
local tab = "parts"
local paletteKey = ""
local tiles: { [string]: { root: TextButton, face: ImageLabel } } = {}
local toolKeys: { [string]: { face: ImageLabel, lip: Frame, icon: TextLabel } } = {}

local HINTS: { [string]: string } = {
	place = "Click the mech to snap a part on",
	remove = "Click a part to snip it off",
	paint = "Click a part to spray it",
}

-- ---------------------------------------------------------------- picking cells
local function cellCf(x: number, y: number, z: number): CFrame?
	local b = bench
	if b == nil then
		return nil
	end
	local pad = if typeof(b.pad) == "CFrame"
		then b.pad :: CFrame
		elseif typeof(b.padPos) == "Vector3" then CFrame.new(b.padPos :: Vector3)
		else nil
	local c = Config.Cell
	return if pad then pad * CFrame.new(x * c, y * c + c / 2 + 0.5 + JIG, z * c) else nil
end

local function preview(): Model?
	local wfx = workspace:FindFirstChild("WorldFx")
	local m = if wfx and bench then wfx:FindFirstChild(tostring(bench.modelName)) else nil
	return if m and m:IsA("Model") then m else nil
end

local function pickCell(px: number, py: number): (number?, number?, number?, BasePart?)
	local cam = workspace.CurrentCamera
	local model = preview()
	if cam == nil or model == nil then
		return nil, nil, nil, nil
	end
	local ray = cam:ViewportPointToRay(px, py)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { model }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 260, rp)
	if hit then
		local p = hit.Instance
		local gx, gy, gz = p:GetAttribute("GridX"), p:GetAttribute("GridY"), p:GetAttribute("GridZ")
		if type(gx) == "number" and type(gy) == "number" and type(gz) == "number" then
			if tool == "place" then
				local pad = cellCf(0, 0, 0)
				local n = if pad then pad:VectorToObjectSpace(hit.Normal) else hit.Normal
				return gx + math.round(n.X), gy + math.round(n.Y), gz + math.round(n.Z), p :: BasePart
			end
			return gx, gy, gz, p :: BasePart
		end
	end
	return nil, nil, nil, nil
end

-- ---------------------------------------------------------------- ghosts
local ghosts: { Part } = {}
local function ghost(i: number): Part
	local g = ghosts[i]
	if g == nil then
		g = Instance.new("Part")
		g.Name = "SnapGhost"
		g.Anchored = true
		g.CanCollide = false
		g.CanQuery = false
		g.CanTouch = false
		g.CastShadow = false
		g.Material = Enum.Material.ForceField
		g.Size = Vector3.one * (Config.Cell + 0.12)
		local box = Instance.new("SelectionBox")
		box.LineThickness = 0.07
		box.Adornee = g
		box.Parent = g
		g.Parent = workspace.CurrentCamera
		ghosts[i] = g
	end
	return g
end
local function hideGhosts()
	for _, g in ghosts do
		g.CFrame = CFrame.new(0, -500, 0)
	end
end
local function putGhost(i: number, x: number, y: number, z: number, color: Color3)
	local cf = cellCf(x, y, z)
	if cf then
		local g = ghost(i)
		g.CFrame = cf
		g.Color = color
		g.Transparency = 0.25 + math.sin(os.clock() * 6) * 0.12
		local b = g:FindFirstChildWhichIsA("SelectionBox")
		if b then
			b.Color3 = color
		end
	end
end

-- ---------------------------------------------------------------- the runner of parts
local function refresh()
	local m = mut
	local chosen = if m then Defs.mutKey(block, m) else block
	for id, t in tiles do
		local on = if tab == "paint" then id == paint else id == chosen
		Box.skin(t.face, if on then "wellon" else "well")
	end
	for id, k in toolKeys do
		local on = if id == "mirror" then mirror else id == tool
		Box.skin(k.face, if on then "b-yellow" else "b-cream")
		Motion.spring(k.face, { Position = UDim2.fromOffset(0, if on then 5 else 0) }, 7, 0.6)
	end
	parts.hint.Text = HINTS[tool] or ""
end

local function setTool(id: string)
	if id == "mirror" then
		mirror = not mirror
	else
		tool = id
		if id == "paint" and tab ~= "paint" then
			tab = "paint"
			paletteKey = ""
		elseif id == "place" and tab == "paint" then
			tab = "parts"
			paletteKey = ""
		end
	end
	Garage.palette()
	refresh()
end

local function tile(
	i: number,
	id: string,
	name: string,
	foot: string,
	locked: string?,
	draw: (Frame) -> (),
	click: () -> ()
)
	local b = Instance.new("TextButton")
	b.Name = "Tile_" .. id
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.Size = UDim2.fromOffset(124, 132)
	b.Position = UDim2.fromOffset(6 + ((i - 1) % 2) * 134, 6 + math.floor((i - 1) / 2) * 142)
	b.Parent = parts.scroll
	local face = Box.panel(b, "well", {})
	local art = Box.frame(b, { pos = UDim2.fromOffset(12, 2), size = UDim2.fromOffset(100, 84), z = 3 })
	draw(art)
	Box.text(b, {
		text = name,
		px = 19,
		x = C,
		fit = true,
		pos = UDim2.fromOffset(6, 82),
		size = UDim2.new(1, -12, 0, 24),
		z = 4,
	})
	Box.text(b, {
		text = foot,
		px = 18,
		x = C,
		color = if locked then Art.Red else rgb(110, 90, 70),
		pos = UDim2.fromOffset(6, 104),
		size = UDim2.new(1, -12, 0, 20),
		z = 4,
	})
	if locked then
		art.Rotation = 0
		local v = art:FindFirstChildWhichIsA("ViewportFrame")
		if v then
			v.ImageColor3 = rgb(40, 40, 56)
			v.ImageTransparency = 0.35
		end
		local l = Icons.make(b, "lock-closed", 30, INK, true)
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromOffset(62, 44)
		l.ZIndex = 5
	end
	Motion.button(b)
	b.MouseEnter:Connect(function()
		Sfx.play("hover")
	end)
	b.Activated:Connect(function()
		if locked then
			Sfx.play("error")
			Motion.impulse(b, "Rotation", 180, 6, 0.3)
			return
		end
		Sfx.play("unsnap")
		click()
		refresh()
	end)
	tiles[id] = { root = b, face = face }
end

function Garage.palette()
	local stock: { [string]: number } = (bench and bench.mutStock) or {}
	local key = tab .. "|" .. tostring(profile.rank) .. "|" .. tostring(profile.labOpen)
	if tab == "rare" then
		for k, n in stock do
			key ..= k .. n
		end
	elseif tab == "paint" then
		for k in profile.paints or {} do
			key ..= tostring(k)
		end
	end
	if key == paletteKey then
		return
	end
	paletteKey = key
	table.clear(tiles)
	Box.clear(parts.scroll)
	local n = 0
	if tab == "parts" then
		for _, id in Config.BuildOrder do
			local d = Config.Blocks[id]
			local u = profile.unlocked and profile.unlocked[id]
			local ok = u == nil or u.ok
			if d and id ~= "cockpit" then
				n += 1
				local why = nil
				if not ok then
					why = "Locked"
					for _, un in Config.Unlocks do
						if table.find(un.blocks or {}, id) then
							why = `Rank {un.rank}`
						end
					end
					if id == "hover" or id == "timer" or id == "sensor" then
						why = "Day 4"
					end
				end
				tile(n, id, d.name, why or `{d.cpu} CPU`, why, function(a: Frame)
					Doll.part(a, id, {})
				end, function()
					block, mut, tool = id, nil, "place"
				end)
			end
		end
	elseif tab == "rare" then
		for k, count in stock do
			local id, m = Defs.splitMutKey(k)
			local d = Config.Blocks[id]
			if d and count > 0 then
				n += 1
				tile(
					n,
					k,
					d.name,
					`{(Config.Mutations[m or ""] or { name = "Rare" }).name} x{count}`,
					nil,
					function(a: Frame)
						Doll.part(a, id, {}, nil, m)
					end,
					function()
						block, mut, tool = id, m, "place"
					end
				)
			end
		end
		if n == 0 then
			Box.text(parts.scroll, {
				text = "No rare parts yet.\n\nEvery fight can drop one: Volcanic, Gilded, Void-Forged...",
				px = 19,
				x = C,
				wrap = true,
				pos = UDim2.fromOffset(16, 60),
				size = UDim2.fromOffset(240, 220),
			})
		end
	else
		for _, p in Config.Paints do
			n += 1
			local has = p.free or (profile.paints and profile.paints[p.id] == true)
			tile(
				n,
				p.id,
				p.label,
				if has then "Spray" elseif table.find(Config.MasteryPaints, p.id) then "Rank reward" else "In the box",
				if has then nil elseif table.find(Config.MasteryPaints, p.id) then "Rank reward" else "In the box",
				function(a: Frame)
					local can = Box.frame(a, {
						pos = UDim2.fromScale(0.5, 0.56),
						size = UDim2.fromOffset(44, 58),
						anchor = Vector2.new(0.5, 0.5),
					}, if p.id == "stock" then rgb(214, 214, 214) else Defs.color(p.color))
					Box.corner(can, 7)
					Box.outline(can, 3.5)
					local cap = Box.frame(a, {
						pos = UDim2.fromScale(0.5, 0.14),
						size = UDim2.fromOffset(24, 13),
						anchor = Vector2.new(0.5, 0.5),
					}, Art.White)
					Box.corner(cap, 4)
					Box.outline(cap, 3)
				end,
				function()
					paint, tool = p.id, "paint"
				end
			)
		end
	end
	parts.scroll.CanvasSize = UDim2.fromOffset(0, 12 + math.ceil(n / 2) * 142)
	for id, t in parts.tabs do
		Box.skin(t.face, if id == tab then "b-yellow" else "b-cream")
	end
end

-- ---------------------------------------------------------------- the instruction page
local function setPips(row: { Frame }, v: number)
	for i, f in row do
		local on = i <= v
		if (f:GetAttribute("On") == true) ~= on then
			f:SetAttribute("On", on)
			f.BackgroundColor3 = if on then Art.Red else rgb(206, 196, 174)
			Motion.pop(f, 0.5)
		end
	end
end

local lastCpu = 0
local build: () -> ()
local function applyBench(b: { [string]: any })
	parts.name.Text = tostring(b.name or "MY MECH")
	local cpu, cap = tonumber(b.cpu) or 0, math.max(1, tonumber(b.cpuCap) or 1)
	if cpu ~= lastCpu then
		Motion.count(parts.cpu, lastCpu, cpu, 0.25)
		Motion.pop(parts.cpu, 0.3)
		lastCpu = cpu
	end
	parts.cap.Text = `/ {cap}`
	parts.bar.set(cpu / cap)
	parts.bar.color(if cpu > cap then Art.Red elseif cpu > cap * 0.9 then Art.Orange else Art.Yellow)
	setPips(parts.speed, math.clamp(math.round((tonumber(b.speed) or 0) / 11), 1, 6))
	setPips(parts.armour, math.clamp(math.round((tonumber(b.mass) or 0) / 14), 1, 6))
	setPips(parts.fire, math.clamp(math.round((tonumber(b.weapons) or 0)), 0, 6))
	setPips(parts.grip, ({ leg = 3, wheel = 4, tread = 6, hover = 2 } :: { [string]: number })[tostring(b.drive)] or 0)
	parts.ok.Visible = b.ok == true
	parts.fix.Visible = b.ok ~= true
	parts.fixText.Text = tostring(b.reason or "")
	parts.go.set(b.ok == true)
	Garage.palette()
	refresh()
end

function Garage.update(b: { [string]: any })
	bench = b
	if built then
		applyBench(b)
	end
end

local function applyProfile(p: { [string]: any })
	local cost = tonumber(p.cpuNextCost)
	if parts.up then
		parts.up.text(if cost then `+CPU  {Box.comma(cost)}` else "CPU MAX")
		parts.up.set(cost ~= nil and (tonumber(p.scrap) or 0) >= cost)
	end
	if open then
		Garage.palette()
		refresh()
	end
end

function Garage.updateProfile(p: { [string]: any })
	profile = p
	if built then
		applyProfile(p)
	end
end

local function ensureBuilt()
	if built then
		return
	end
	built = true
	gui = Screen.layer("Garage", 9)
	gui.Enabled = false
	build()
	if next(profile) ~= nil then
		applyProfile(profile)
	end
	if bench then
		applyBench(bench)
	end
	RunService.RenderStepped:Connect(function()
		if not open then
			return
		end
		local m = UserInputService:GetMouseLocation()
		local x, y, z = pickCell(m.X, m.Y)
		if not (x and y and z) then
			hideGhosts()
			return
		end
		local color = if tool == "place"
			then rgb(110, 240, 140)
			elseif tool == "remove" then rgb(255, 80, 60)
			else rgb(255, 214, 66)
		putGhost(1, x, y, z, color)
		if mirror and x ~= 0 then
			putGhost(2, -x, y, z, color)
		elseif ghosts[2] then
			ghosts[2].CFrame = CFrame.new(0, -500, 0)
		end
	end)
end

function Garage.show(on: boolean)
	if open == on then
		return
	end
	if on then
		ensureBuilt()
	elseif not built then
		return
	end
	open = on
	gui.Enabled = on
	hideGhosts()
	if on then
		tab, tool = "parts", "place"
		Garage.palette()
		refresh()
		for _, e in { { parts.left, -380, 0 }, { parts.right, 420, 0 }, { parts.dock, 0, 240 } } do
			local f = e[1] :: Frame
			f.Position = UDim2.fromOffset(e[2], e[3])
			Motion.spring(f, { Position = UDim2.new() }, 3.6, 0.7)
		end
	end
end

function build()
	-- left: a runner frame with parts hanging in it
	local left =
		Box.cluster(gui, Vector2.new(0, 0.5), UDim2.new(0, 26, 0.5, 30), 312, 680, 0.51, UDim2.new(0, 14, 0.5, 26))
	parts.left = left
	Box.panel(left, "card", { size = UDim2.new(1, 8, 1, 10) })
	parts.tabs = {}
	for i, t in { { "parts", "PARTS" }, { "rare", "RARE" }, { "paint", "PAINT" } } do
		parts.tabs[t[1]] = Box.button(left, {
			text = t[2],
			px = 20,
			color = "cream",
			pos = UDim2.fromOffset(12 + (i - 1) * 97, 12),
			size = UDim2.fromOffset(92, 52),
			z = 3,
			name = "Tab_" .. t[1],
			click = function()
				tab = t[1]
				paletteKey = ""
				if tab == "paint" then
					tool = "paint"
				elseif tool == "paint" then
					tool = "place"
				end
				Garage.palette()
				refresh()
			end,
		})
	end
	local s = Instance.new("ScrollingFrame")
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.Position = UDim2.fromOffset(16, 80)
	s.Size = UDim2.new(1, -26, 1, -96)
	s.ScrollBarThickness = 8
	s.ScrollBarImageColor3 = Art.Red
	s.CanvasSize = UDim2.new()
	s.ZIndex = 3
	s.Parent = left
	parts.scroll = s

	-- right: page of the manual
	local right =
		Box.cluster(gui, Vector2.new(1, 0), UDim2.new(1, -30, 0, 100), 340, 420, 0.52, UDim2.new(1, -22, 0, 46))
	parts.right = right
	Box.panel(right, "card", { size = UDim2.new(1, 8, 1, 10) })
	Box.bands(
		right,
		{ pos = UDim2.fromOffset(12, 12), size = UDim2.new(1, -24, 0, 64), z = 2 },
		100,
		{ { Art.Red, 0.72 }, { Art.White, 0.77 }, { Art.Blue, 1 } }
	)
	local name = Instance.new("TextBox")
	name.Name = "KitName"
	name.BackgroundTransparency = 1
	name.FontFace = Art.Display
	name.TextSize = 32
	name.TextColor3 = Art.White
	name.Text = "MY MECH"
	name.PlaceholderText = "Name it"
	name.ClearTextOnFocus = false
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Position = UDim2.fromOffset(28, 14)
	name.Size = UDim2.new(1, -92, 0, 60)
	name.ZIndex = 4
	name.Parent = right
	local ns = Instance.new("UIStroke")
	ns.Thickness = 4
	ns.Color = INK
	ns.Parent = name
	parts.name = name
	name.FocusLost:Connect(function()
		if bench and name.Text ~= bench.name then
			Sfx.play("stamp")
			send("renameSlot", { name = name.Text })
		end
	end)
	local pen = Icons.make(right, "clipboard-pencil", 26, Art.White, true)
	pen.AnchorPoint = Vector2.new(0.5, 0.5)
	pen.Position = UDim2.new(1, -40, 0, 44)
	pen.ZIndex = 4
	Box.text(right, { text = "CPU", px = 20, pos = UDim2.fromOffset(28, 92), size = UDim2.fromOffset(80, 40), z = 3 })
	parts.cpu = Box.text(right, {
		text = "0",
		px = 46,
		font = Art.Display,
		x = Enum.TextXAlignment.Right,
		pos = UDim2.fromOffset(100, 84),
		size = UDim2.fromOffset(120, 50),
		z = 3,
	})
	parts.cap = Box.text(right, {
		text = "/ 0",
		px = 24,
		color = rgb(110, 90, 70),
		pos = UDim2.fromOffset(228, 94),
		size = UDim2.fromOffset(100, 40),
		z = 3,
	})
	parts.bar =
		Box.bar(right, { pos = UDim2.fromOffset(28, 138), size = UDim2.new(1, -56, 0, 26), z = 3 }, Art.Yellow, 10)
	for i, st in { { "SPEED", "speed" }, { "ARMOUR", "armour" }, { "FIRE", "fire" }, { "GRIP", "grip" } } do
		local y = 178 + (i - 1) * 32
		Box.text(
			right,
			{ text = st[1], px = 18, pos = UDim2.fromOffset(28, y), size = UDim2.fromOffset(110, 28), z = 3 }
		)
		local row: { Frame } = {}
		for p = 1, 6 do
			local f = Box.frame(
				right,
				{ pos = UDim2.fromOffset(142 + (p - 1) * 28, y + 5), size = UDim2.fromOffset(20, 18), z = 3 },
				rgb(206, 196, 174)
			)
			Box.outline(f, 3)
			table.insert(row, f)
		end
		parts[st[2]] = row
	end
	parts.ok = Box.panel(
		right,
		"tag-blue",
		{ pos = UDim2.fromOffset(28, 314), size = UDim2.new(1, -56, 0, 36), z = 3, rot = -1 }
	)
	Box.text(parts.ok, { text = "READY TO WALK", px = 19, font = Art.Display, color = Art.White, x = C, z = 4 })
	parts.fix = Box.panel(
		right,
		"tag-red",
		{ pos = UDim2.fromOffset(20, 306), size = UDim2.new(1, -40, 0, 50), z = 3, rot = -1 }
	)
	parts.fixText = Box.text(parts.fix, {
		text = "",
		px = 18,
		color = Art.White,
		x = C,
		wrap = true,
		fit = true,
		pos = UDim2.fromOffset(18, 2),
		size = UDim2.new(1, -36, 1, -4),
		z = 4,
	})
	parts.up = Box.button(right, {
		text = "+CPU",
		px = 24,
		color = "blue",
		pos = UDim2.fromOffset(28, 358),
		size = UDim2.new(1, -56, 0, 50),
		z = 3,
		name = "UpgradeCpu",
		sound = "stamp",
		click = function()
			send("upgradeCpu")
		end,
	})

	-- front: tools
	local dock =
		Box.cluster(gui, Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -24), 600, 150, 0.6, UDim2.new(0.5, -28, 1, -14))
	parts.dock = dock
	local tag = Box.panel(
		dock,
		"tag",
		{ pos = UDim2.fromScale(0.5, 0), size = UDim2.fromOffset(420, 40), anchor = Vector2.new(0.5, 0) }
	)
	parts.hint = Box.text(tag, { text = "", px = 19, color = Art.White, x = C, z = 3 })
	for i, t in
		{
			{ "place", "cube", "1" },
			{ "remove", "trash-can", "2" },
			{ "paint", "paint-brush", "3" },
			{ "mirror", "mirror-standing", "M" },
			{ "undo", "arrow-rotate-left", "Z" },
		}
	do
		local x = 44 + (i - 1) * 106 + (if i > 3 then 12 else 0)
		local b = Box.button(dock, {
			text = "",
			color = "cream",
			pos = UDim2.fromOffset(x, 52),
			size = UDim2.fromOffset(92, 88),
			z = 2,
			name = "Tool_" .. t[1],
			sound = "tap",
			click = function()
				if t[1] == "undo" then
					send("undo")
				else
					setTool(t[1])
				end
			end,
		})
		local ic = Icons.make(b.face, t[2], 44, INK, true)
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.Position = UDim2.fromScale(0.5, 0.46)
		ic.ZIndex = 4
		Box.key(b.root, t[3], { pos = UDim2.fromOffset(-6, -6), z = 8 }, 28)
		if t[1] ~= "undo" then
			toolKeys[t[1]] = { face = b.face, lip = b.root :: any, icon = ic }
		end
	end

	local act =
		Box.cluster(gui, Vector2.new(1, 1), UDim2.new(1, -30, 1, -26), 340, 196, 0.62, UDim2.new(1, -22, 1, -14))
	parts.go = Box.button(act, {
		text = "BATTLE",
		px = 48,
		color = "red",
		key = "B",
		pos = UDim2.fromScale(0, 1),
		size = UDim2.new(1, 0, 0, 100),
		anchor = Vector2.new(0, 1),
		name = "GarageBattle",
		sound = "stamp",
		click = function()
			send("battle")
		end,
	})
	Box.button(act, {
		text = "TEST",
		px = 26,
		color = "yellow",
		pos = UDim2.fromOffset(0, 8),
		size = UDim2.fromOffset(164, 70),
		name = "Range",
		click = function()
			send("range")
		end,
	})
	Box.button(act, {
		text = "YARD",
		px = 26,
		color = "cream",
		key = "H",
		pos = UDim2.new(1, 0, 0, 8),
		size = UDim2.fromOffset(164, 70),
		anchor = Vector2.new(1, 0),
		name = "GarageYard",
		click = function()
			send("hub")
		end,
	})
end

local function act(px: number, py: number)
	local x, y, z = pickCell(px, py)
	if not (x and y and z) then
		return
	end
	if tool == "place" then
		send("place", {
			x = x,
			y = y,
			z = z,
			id = block,
			mut = mut,
			paint = if paint ~= "stock" then paint else nil,
			mirror = mirror,
		})
		Sfx.play("snap")
	elseif tool == "remove" then
		send("remove", { x = x, y = y, z = z, mirror = mirror })
		Sfx.play("unsnap")
	else
		send("paint", { x = x, y = y, z = z, paint = paint, mirror = mirror })
		Sfx.play("spray")
	end
end

function Garage.init(actionCb: (string, { [string]: any }?) -> ())
	send = actionCb

	local press: Vector2? = nil
	UserInputService.InputBegan:Connect(function(io: InputObject, used: boolean)
		if not open or UserInputService:GetFocusedTextBox() then
			return
		end
		if
			not used
			and (io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch)
		then
			press = Vector2.new(io.Position.X, io.Position.Y)
		elseif io.KeyCode == Enum.KeyCode.One then
			setTool("place")
		elseif io.KeyCode == Enum.KeyCode.Two then
			setTool("remove")
		elseif io.KeyCode == Enum.KeyCode.Three then
			setTool("paint")
		elseif io.KeyCode == Enum.KeyCode.M then
			setTool("mirror")
			Sfx.play("tap")
		elseif io.KeyCode == Enum.KeyCode.Z then
			send("undo")
			Sfx.play("back")
		end
	end)
	UserInputService.InputEnded:Connect(function(io: InputObject)
		local from = press
		if
			from
			and (io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch)
		then
			press = nil
			if open and (Vector2.new(io.Position.X, io.Position.Y) - from).Magnitude <= 14 then
				local m = if io.UserInputType == Enum.UserInputType.MouseButton1
					then UserInputService:GetMouseLocation()
					else Vector2.new(io.Position.X, io.Position.Y) + (game:GetService("GuiService"):GetGuiInset())
				act(m.X, m.Y)
			end
		end
	end)
end

return Garage
