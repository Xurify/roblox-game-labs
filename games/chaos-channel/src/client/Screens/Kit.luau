--!strict
-- Shared pieces for the TV Guide channels.
local Client = script.Parent.Parent
local Cast = require(Client.Cast.Cast)
local Booth = require(Client.Booth)
local Icons = require(Client.Kit.Icons)
local Motion = require(Client.Kit.Motion)
local P = require(Client.Palette)
local Ui = require(Client.Ui)

local Kit = {}
local new, label = Ui.new, Ui.label

export type Context = {
	send: (string, any?) -> (),
	now: () -> number,
	tick: (() -> ()) -> (), -- runs now and four times a second while the screen shows
	go: (string?) -> (),
	redraw: () -> (),
	trade: any,
}
export type Channel = {
	id: string,
	name: string, -- on the preset button
	title: string,
	line: string,
	icon: string,
	color: Color3,
	sign: (p: any, ctx: Context) -> string, -- redraw only when this changes
	draw: (host: Frame, p: any, ctx: Context) -> (),
	news: ((p: any, ctx: Context) -> boolean)?,
}

Kit.Paper = Color3.fromRGB(255, 249, 234)

-- A printed card: the one surface every screen uses.
function Kit.card(parent: Instance, size: UDim2, pos: UDim2?, color: Color3?, class: string?): any
	return new(class or "Frame", parent, {
		Name = "Card",
		Size = size,
		Position = pos or UDim2.new(),
		BackgroundColor3 = color or Kit.Paper,
		BackgroundTransparency = 0,
		Corner = 16,
		Stroke = { P.ChocolateDark, 3 },
	})
end

function Kit.scroll(parent: Instance, size: UDim2, pos: UDim2?, cell: Vector2?, gap: number?): ScrollingFrame
	local s: ScrollingFrame = new("ScrollingFrame", parent, {
		Name = "Scroll",
		Size = size,
		Position = pos or UDim2.new(),
		BackgroundTransparency = 1,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = P.ChocolateDark,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
	})
	new("UIPadding", s, {
		PaddingTop = UDim.new(0, 5),
		PaddingLeft = UDim.new(0, 5),
		PaddingBottom = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 5),
	})
	local g = gap or 12
	if cell then
		new("UIGridLayout", s, {
			CellSize = UDim2.fromOffset(cell.X, cell.Y),
			CellPadding = UDim2.fromOffset(g, g),
			SortOrder = Enum.SortOrder.LayoutOrder,
		})
	else
		new("UIListLayout", s, { Padding = UDim.new(0, g), SortOrder = Enum.SortOrder.LayoutOrder })
	end
	return s
end

-- Rarity ribbon with its name.
function Kit.ribbon(parent: Instance, rarity: string, pos: UDim2, size: UDim2): Frame
	local f: Frame = new(
		"Frame",
		parent,
		{ Name = "Ribbon", Position = pos, Size = size, BackgroundColor3 = Ui.rarity(rarity), Corner = 8, ZIndex = 4 }
	)
	label(
		f,
		string.upper(rarity),
		16,
		if rarity == "Legendary" or rarity == "Common" then P.ChocolateDark else P.Cream,
		{ font = Ui.Strong, z = 5 }
	)
	return f
end

-- Somebody wearing an outfit, on a lit backdrop.
function Kit.wearer(parent: Instance, outfit: string, mutation: string?, o: Booth.Options?): ViewportFrame
	return Booth.show(parent, Cast.look(outfit, mutation, 4), o)
end

-- Spotlit backdrop: a soft cone of rays behind a person.
function Kit.backdrop(parent: Instance, color: Color3, size: UDim2, pos: UDim2?): Frame
	local f: Frame = new("Frame", parent, {
		Name = "Backdrop",
		Size = size,
		Position = pos or UDim2.new(),
		BackgroundColor3 = color,
		Corner = 12,
		ClipsDescendants = true,
	})
	for i = -3, 3 do
		local ray: Frame = new("Frame", f, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.95),
			Size = UDim2.new(0, 18, 2.4, 0),
			Rotation = i * 22,
			BackgroundColor3 = P.Cream,
			BackgroundTransparency = 0.82,
		})
		ray.ZIndex = 1
	end
	return f
end

-- Star badge that marks a mutated costume.
function Kit.mutation(parent: Instance, m: Ui.Mutation, pos: UDim2): Frame
	local t: Frame = new("Frame", parent, {
		Name = "Mutation",
		Position = pos,
		Size = UDim2.fromOffset(38, 38),
		BackgroundColor3 = m.color,
		Corner = 19,
		Stroke = { P.ChocolateDark, 3 },
		ZIndex = 6,
	})
	Icons.make(t, "star", 23, m.ink).Size = UDim2.fromScale(1, 1)
	return t
end

-- Outfit card used by the wardrobe, the cart, the swap desk and the shop.
function Kit.outfit(
	parent: Instance,
	d: {
		outfit: string,
		mutation: string?,
		label: string,
		rarity: string,
		order: number?,
		dim: boolean?,
		picked: boolean?,
		worn: boolean?,
	},
	on: (() -> ())?
): TextButton
	local c: TextButton = Kit.card(parent, UDim2.fromScale(1, 1), nil, if d.dim then P.CreamDark else nil, "TextButton")
	c.LayoutOrder = d.order or 0
	local r = Ui.rarity(d.rarity)
	local mut = Ui.mutation(d.mutation)
	local b = Kit.backdrop(
		c,
		if d.dim then P.dark(P.CreamDark, 0.8) elseif mut then mut.color else P.dark(r, 0.92),
		UDim2.new(1, -12, 1, -48),
		UDim2.fromOffset(6, 6)
	)
	local v = Kit.wearer(b, d.outfit, d.mutation, { dim = d.dim, yaw = 20, zoom = 1.05 })
	v.ZIndex = 2
	label(c, if d.dim then d.rarity else d.label, 16, if d.dim then P.dark(r, 0.62) else P.ChocolateDark, {
		font = Ui.Strong,
		pos = UDim2.new(0, 2, 1, -41),
		size = UDim2.new(1, -4, 0, 38),
		wrap = true,
		line = 0.86,
		z = 3,
	})
	if mut then
		Kit.mutation(c, mut, UDim2.fromOffset(-6, -6))
	end
	if d.picked or d.worn then
		local s = c:FindFirstChildOfClass("UIStroke")
		if s then
			s.Color = if d.picked then P.Mustard else P.Teal
			s.Thickness = 6
		end
		local t: Frame = new("Frame", c, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 6, 0, -6),
			Size = UDim2.fromOffset(34, 34),
			BackgroundColor3 = if d.picked then P.Mustard else P.Teal,
			Corner = 17,
			Stroke = { P.ChocolateDark, 3 },
			ZIndex = 6,
		})
		Icons.make(t, "check-large", 18, if d.picked then P.ChocolateDark else P.Cream).Size = UDim2.fromScale(1, 1)
	end
	if on then
		Motion.button(c, {
			hover = 1.04,
			onHover = function()
				v.Position = UDim2.fromOffset(0, -4)
				task.delay(0.12, function()
					v.Position = UDim2.new()
				end)
			end,
		})
		c.Activated:Connect(function()
			on()
		end)
	end
	return c
end

-- Countdown text that keeps itself current.
function Kit.timer(ctx: Context, l: TextLabel, endsAt: number, prefix: string?, zero: string?)
	ctx.tick(function()
		local left = endsAt - ctx.now()
		l.Text = if left <= 0 and zero then zero else (prefix or "") .. Ui.clock(left)
	end)
end

return Kit
