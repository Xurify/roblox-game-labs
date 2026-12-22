--!strict
-- Page: the paper parts every chapter of the pop-up book is cut from.
local Client = script.Parent.Parent.Parent
local Icons = require(Client.Kit.Icons)
local Motion = require(Client.Kit.Motion)
local Paint = require(Client.Kit.Paint)
local Sfx = require(Client.Kit.Sfx)
local Felt = require(script.Parent.Parent.Felt)
local Toy = require(script.Parent.Parent.Toy)

local Page = {}
Page.W, Page.H = 468, 476
Page.Soft = Felt.Ink:Lerp(Felt.Paper, 0.12)
-- portraits of the Collector: a warm lamp from over the reader's shoulder
Page.Lamp = Color3.fromRGB(255, 236, 205)
Page.Fill = Color3.fromRGB(214, 196, 236)
Page.Front = Vector3.new(0.55, -0.7, 1)

local V2, off, scl = Vector2.new, UDim2.fromOffset, UDim2.fromScale
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

-- What a chapter gets to work with.
export type Ctx = {
	state: any,
	keep: { [string]: any }, -- choices that survive a refresh
	fresh: boolean, -- true right after a page turn: things pop up
	ask: (action: string, payload: any?) -> (),
	redraw: (side: string?) -> (),
	frame: (fn: (t: number) -> ()) -> (), -- every frame while this page is up
	tick: (fn: () -> ()) -> (), -- now and once a second
	since: () -> number, -- seconds since the state arrived, for countdowns
}
export type Chapter = {
	id: string,
	name: string,
	icon: string,
	color: Color3,
	sig: (state: any) -> any,
	left: (ctx: Ctx, page: Frame) -> (),
	right: (ctx: Ctx, page: Frame) -> (),
}

Page.rarity = {
	Common = Felt.Lavender,
	Rare = Felt.Mint,
	Epic = Felt.Coral,
	Legendary = Felt.Butter,
} :: { [string]: Color3 }

function Page.at(o: any, x: number, y: number, z: number?): any
	o.Position = off(x, y)
	if z then
		o.ZIndex = z
	end
	return o
end

function Page.words(
	parent: Instance,
	text: string,
	size: number,
	x: number,
	y: number,
	w: number,
	h: number,
	o: any?
): TextLabel
	local s: any = o or {}
	-- handwriting is thin: it runs a little larger than the printed letters
	return Felt.text(parent, text, if s.hand then size + 3 else size, s.color or Felt.Ink, {
		font = if s.hand then Felt.Hand else Felt.Display,
		x = if s.center then Enum.TextXAlignment.Center elseif s.right then RIGHT else LEFT,
		y = s.y,
		position = off(x, y),
		size = off(w, h),
		wrap = s.wrap,
		fit = s.fit,
		z = s.z or 4,
		outline = s.outline,
		thick = s.thick,
	})
end

-- Chapter heading: big ink letters over one crayon stroke.
function Page.title(parent: Instance, text: string, note: string?, color: Color3): TextLabel?
	local line: any = Instance.new("ImageLabel")
	line.Name = "Crayon"
	line.Size = off(210, 16)
	line.Position = off(-2, 38)
	line.ZIndex = 2
	line.Parent = parent
	Felt.picture("crayon" .. color:ToHex(), 210, 16, line, function(px, py)
		local mid = 8 + math.sin(px * 0.03) * 2.4 + math.sin(px * 0.11) * 0.6
		local wide = 4.6 * math.min(1, px / 10, (210 - px) / 46)
		local wax = Paint.fbm(px * 0.35, py * 0.9, 9, 2)
		local a = math.clamp(wide - math.abs(py - mid) + wax * 2.4, 0, 1)
		return color.R * 0.94, color.G * 0.94, color.B * 0.94, a * math.clamp(1.15 + wax * 1.4, 0.2, 1)
	end)
	Page.words(parent, text, 36, 0, -4, 300, 42)
	if note then
		return Page.words(parent, note, 23, 200, 2, Page.W - 200, 32, { hand = true, right = true, color = Page.Soft })
	end
	return nil
end

export type Card = {
	button: ImageButton,
	cloth: ImageLabel,
	pick: (on: boolean) -> (),
	dye: (c: Color3) -> (),
}
-- A felt card you can press. The picked one gets a coral running stitch all round.
function Page.card(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	onClick: (() -> ())?
): Card
	local b: any = Instance.new("ImageButton")
	b.Name = "Card"
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.AnchorPoint = V2(0.5, 0.5)
	b.Size = off(w, h)
	b.Position = off(x + w / 2, y + h / 2)
	b.ZIndex = 3
	b.Active = onClick ~= nil
	b.Selectable = onClick ~= nil
	b.Parent = parent
	local style: Felt.Patch = { radius = math.min(18, h * 0.24), shadow = 5 }
	local cloth = Felt.cloth(b, w, h, color, style)
	local ring = Felt.box(b, "Ring", UDim2.new(1, 8, 1, 8), scl(0.5, 0.5), V2(0.5, 0.5))
	ring.Visible = false
	ring.ZIndex = 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, math.min(18, h * 0.24) + 4)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Color = Felt.Berry
	stroke.Thickness = 4
	stroke.Parent = ring
	if onClick then
		Motion.button(b, {
			down = 0.93,
			hover = 1.04,
			onDown = function()
				Sfx.play("press")
			end,
			onHover = function()
				Sfx.play("hover")
			end,
		})
		b.Activated:Connect(onClick)
	end
	return {
		button = b,
		cloth = cloth,
		pick = function(on: boolean)
			ring.Visible = on
			if on then
				local s = Motion.scaleOf(ring)
				s.Scale = 1.12
				Motion.spring(s, { Scale = 1 }, 6, 0.45)
			end
		end,
		dye = function(c: Color3)
			Felt.dye(cloth, w, h, c, style)
		end,
	}
end

-- A living toy, sculpted in the background if needed.
function Page.toy(parent: Instance, kind: string, look: Toy.Look, w: number, x: any, y: any, z: number?): Frame
	local slot = Felt.box(parent, "Toy", off(w, w), UDim2.fromScale(x, y), V2(0.5, 0.5))
	slot.ZIndex = z or 5
	task.spawn(function()
		if slot:IsDescendantOf(game) then
			Toy.show(slot, kind, look)
		end
	end)
	return slot
end

function Page.icon(
	parent: Instance,
	name: string,
	size: number,
	color: Color3,
	x: number,
	y: number,
	z: number?
): TextLabel
	local m = Icons.make(parent, name, size, color)
	m.AnchorPoint = V2(0.5, 0.5)
	m.Position = off(x, y)
	m.ZIndex = z or 6
	return m
end

function Page.bead(
	parent: Instance,
	name: string,
	color: Color3,
	x: number,
	y: number,
	size: number,
	ink: Color3?
): Frame
	local f = Felt.box(parent, "Bead", off(size, size), off(x, y), V2(0.5, 0.5))
	f.ZIndex = 7
	Felt.cloth(f, size, size, color, { radius = size / 2, shadow = 3, stitch = false })
	Page.icon(f, name, size * 0.56, ink or Felt.Cream, size / 2, size / 2 - 0.5, 3)
	return f
end

-- Coin and amount side by side.
function Page.price(parent: Instance, amount: number, x: number, y: number, enough: boolean): Frame
	local f = Felt.box(parent, "Price", off(110, 30), off(x, y))
	f.ZIndex = 6
	Page.at(Felt.coin(f, 28), 0, 0, 2)
	Page.words(f, Felt.commas(amount), 25, 34, 1, 80, 28, { color = if enough then Felt.Ink else Felt.Berry })
	return f
end

-- Stands a picture up like a pop-up page: feet stay on the paper, the rest swings up.
function Page.standUp(slot: Frame, wait: number?)
	local size, spot = slot.Size, slot.Position
	local h = size.Y.Offset
	slot.AnchorPoint = V2(0.5, 1)
	slot.Position = spot + off(0, h / 2)
	slot.Size = UDim2.new(size.X.Scale, size.X.Offset, 0, 2)
	task.delay(wait or 0, function()
		if slot.Parent then
			Motion.spring(slot, { Size = size }, 3.4, 0.5)
		end
	end)
end

function Page.stagger(ctx: Ctx, cards: { GuiObject })
	if not ctx.fresh then
		return
	end
	for i, c in cards do
		local s = Motion.scaleOf(c)
		s.Scale = 0.01
		task.delay(0.03 + i * 0.022, function()
			Motion.spring(s, { Scale = 1 }, 5, 0.6)
		end)
	end
end

function Page.has(list: any, id: string): boolean
	return type(list) == "table" and table.find(list, id) ~= nil
end

return Page
