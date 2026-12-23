--!strict
-- Palette, lettering and the small shared pieces of the poster look: slanted plates, brush strokes,
-- key-caps and buttons. Everything on screen and every painted surface in the world draws from here.
local Kit = script.Parent:WaitForChild("Kit", 10) :: Folder
local Icons = require(Kit:WaitForChild("Icons", 10) :: ModuleScript) :: any
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Paint = require(Kit:WaitForChild("Paint", 10) :: ModuleScript) :: any
local Sfx = require(Kit:WaitForChild("Sfx", 10) :: ModuleScript) :: any

local Theme = {}

local rgb = Color3.fromRGB
Theme.coral = rgb(255, 90, 77)
Theme.coralDark = rgb(178, 44, 58)
Theme.teal = rgb(18, 200, 192)
Theme.tealDark = rgb(8, 116, 132)
Theme.paper = rgb(255, 246, 234)
Theme.paperDark = rgb(236, 217, 192)
Theme.ink = rgb(20, 27, 52)
Theme.inkSoft = rgb(66, 66, 104)
Theme.gold = rgb(255, 181, 46)
Theme.violet = rgb(107, 76, 154)
Theme.plum = rgb(112, 52, 92)
Theme.good = rgb(38, 178, 116)

Theme.big = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
Theme.bold = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
Theme.body = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.SemiBold)
Theme.marker = Font.new("rbxasset://fonts/families/PermanentMarker.json")

-- Text sizes on a 1600x900 canvas.
Theme.size = { huge = 92, title = 54, head = 30, body = 20, small = 16 }

-- In Scramble every fighter is their own team (F1, F2 ..., or F_123 for a player who joins late). You keep
-- coral and everybody else wears teal, the same two colours as the score.
Theme.mine = ""
local function sideOf(team: string?): string?
	if team and string.match(team, "^F[%d_]") then
		return if team == Theme.mine then "A" else "B"
	end
	return team
end

function Theme.team(raw: string?): Color3
	local team = sideOf(raw)
	return if team == "B" then Theme.teal elseif team == "A" then Theme.coral else Theme.gold
end

function Theme.teamDark(raw: string?): Color3
	local team = sideOf(raw)
	return if team == "B" then Theme.tealDark elseif team == "A" then Theme.coralDark else rgb(196, 118, 20)
end

function Theme.make(class: string, props: { [string]: any }): any
	local o = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" then
			(o :: any)[k] = v
		end
	end
	if props.Parent then
		o.Parent = props.Parent
	end
	return o
end

-- A text label. style: "big" (slanted display), "bold", "body" or "marker".
function Theme.text(
	parent: Instance,
	style: string,
	text: string,
	size: number,
	color: Color3?,
	props: { [string]: any }?
): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = (Theme :: any)[style]
	label.TextSize = size
	label.TextColor3 = color or Theme.ink
	label.Text = text
	label.Size = UDim2.new(1, 0, 0, math.ceil(size * 1.25))
	if props then
		for k, v in props do
			(label :: any)[k] = v
		end
	end
	label.Parent = parent
	return label
end

function Theme.stroke(target: Instance, color: Color3, thickness: number, text: boolean?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.ApplyStrokeMode = if text then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border
	s.Parent = target
	return s
end

-- Painted plates, cached by Paint itself.
function Theme.slant(color: Color3, edge: Color3?, h: number?): any
	return Paint.plate({
		w = 240,
		h = h or 72,
		look = "plain",
		shape = "slant",
		radius = 6,
		color = color,
		color2 = color:Lerp(Theme.ink, 0.16),
		border = 4,
		edge = edge or Theme.ink,
		gloss = 0.12,
		grain = 0.25,
		bevel = 0.15,
		shadow = 5,
	})
end

function Theme.brush(color: Color3, seed: number?): any
	return Paint.plate({
		w = 260,
		h = 72,
		look = "plain",
		shape = "brush",
		color = color,
		bevel = 0,
		shadow = 0,
		seed = seed or 4,
	})
end

function Theme.poster(color: Color3?, seed: number?): any
	return Paint.plate({
		w = 360,
		h = 260,
		look = "paper",
		shape = "torn",
		color = color or Theme.paper,
		grain = 0.35,
		wear = 0.2,
		rough = 0.5,
		shadow = 10,
		seed = seed or 3,
	})
end

function Theme.card(color: Color3?): any
	return Paint.plate({
		w = 200,
		h = 160,
		look = "paper",
		shape = "round",
		radius = 8,
		color = color or Theme.paper,
		border = 3,
		edge = Theme.ink,
		grain = 0.3,
		wear = 0.1,
		bevel = 0.1,
		shadow = 5,
	})
end

function Theme.panel(parent: Instance, plate: any, size: UDim2, position: UDim2?): ImageLabel
	return Paint.panel(parent, plate, size, position)
end

-- A keyboard cap drawn the way the prompts in the world and on the HUD show controls.
function Theme.keycap(parent: Instance, key: string, size: number?): Frame
	local s = size or 30
	local w = if #key > 2 then math.max(s, #key * s * 0.36 + s * 0.5) else s
	local base = Instance.new("Frame")
	base.Name = "Key"
	base.BackgroundColor3 = Theme.ink
	base.BorderSizePixel = 0
	base.Size = UDim2.fromOffset(w, s + 4)
	Theme.make("UICorner", { CornerRadius = UDim.new(0, 7), Parent = base })
	local top = Instance.new("Frame")
	top.BackgroundColor3 = Theme.paper
	top.BorderSizePixel = 0
	top.Position = UDim2.fromOffset(2, 2)
	top.Size = UDim2.new(1, -4, 1, -8)
	Theme.make("UICorner", { CornerRadius = UDim.new(0, 5), Parent = top })
	top.Parent = base
	if key == "LMB" or key == "RMB" then
		-- a little mouse with the used button filled in
		local mouse = Theme.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(s * 0.46, s * 0.62),
			BackgroundColor3 = Theme.ink,
			Parent = top,
		})
		Theme.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = mouse })
		local pad = Theme.make("Frame", {
			Position = if key == "LMB" then UDim2.fromScale(0.12, 0.1) else UDim2.fromScale(0.54, 0.1),
			Size = UDim2.fromScale(0.34, 0.4),
			BackgroundColor3 = if key == "LMB" then Theme.coral else Theme.teal,
			BorderSizePixel = 0,
			Parent = mouse,
		})
		Theme.make("UICorner", { CornerRadius = UDim.new(0.4, 0), Parent = pad })
		base.Size = UDim2.fromOffset(s, s + 4)
	else
		Theme.text(top, "bold", key, math.floor(s * 0.52), Theme.ink, { Size = UDim2.fromScale(1, 1) })
	end
	base.Parent = parent
	return base
end

export type ButtonOptions = {
	text: string?,
	icon: string?,
	color: Color3?,
	textColor: Color3?,
	size: UDim2?,
	position: UDim2?,
	anchor: Vector2?,
	textSize: number?,
	name: string?,
	plate: any?,
	disabled: boolean?,
}

-- A slanted sticker button: lifts on hover, squashes on press, springs back.
function Theme.button(parent: Instance, o: ButtonOptions, onClick: (() -> ())?): ImageButton
	local color = o.color or Theme.coral
	local btn = Instance.new("ImageButton")
	btn.Name = o.name or o.text or "Button"
	btn.BackgroundTransparency = 1
	btn.AutoButtonColor = false
	btn.Size = o.size or UDim2.fromOffset(200, 60)
	btn.Position = o.position or UDim2.new()
	btn.AnchorPoint = o.anchor or Vector2.zero
	Paint.apply(btn, o.plate or Theme.slant(if o.disabled then rgb(196, 186, 178) else color))
	btn.Parent = parent
	local tc = o.textColor or Theme.paper
	local size = o.textSize or 22
	if o.text then
		local label = Theme.text(btn, "big", o.text, size, tc, {
			Name = "Label",
			Size = UDim2.new(1, if o.icon then -56 else -24, 1, 0),
			Position = UDim2.fromOffset(if o.icon then 46 else 12, 0),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		if tc == Theme.paper and not o.disabled then
			Theme.stroke(label, Theme.ink, 2, true)
		end
	end
	if o.icon then
		local icon = Icons.make(btn, o.icon, size + 6, tc)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = if o.text then UDim2.new(0, 34, 0.5, 0) else UDim2.fromScale(0.5, 0.5)
	end
	Motion.button(btn, {
		onHover = function()
			Sfx.play("uiHover")
		end,
		onDown = function()
			Sfx.play(if o.disabled then "uiNo" else "uiClick")
		end,
	})
	if onClick then
		btn.Activated:Connect(function()
			onClick()
		end)
	end
	return btn
end

function Theme.icon(parent: Instance, name: string, size: number, color: Color3?, outline: Color3?): any
	return Icons.make(parent, name, size, color or Theme.ink, outline)
end

return Theme
