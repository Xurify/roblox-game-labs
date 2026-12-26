--!strict
--[[ Set: small helpers every piece is put together with.
  Set.frame(parent, name, w, h, x, y)      an empty frame, its middle at x, y (units)
  Set.text(parent, text, size, colour, x, y, w, h, o?)   o = { font, left, right, wrap, z, scaled }
  Set.fit(w, h, least?) -> number          units to pixels for a piece of this size: never larger than the screen, on a small
                                           screen larger than Move.fit so that it can be read
  Set.place(by) -> Vector3?                where a figure, a model, a CFrame or a Vector3 is: its foot
  Set.top(by) -> number                    how high its head is above that foot
  Set.fade(piece, k) -> boolean            comes and goes where it stands; Set.slip(k, margin) = the pixels it moves
  Set.hang(name, size, o?) -> gui, anchor  a BillboardGui that belongs to no part. Move anchor.WorldPosition
  Set.kid(parent, kid or kind, x, y, size, o?) -> Frame   portrait with the cap of its home
  Set.number(parent, home, x, y, w, h, z?, number?) -> Frame    the number of a home on its colour ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Town = require(ReplicatedStorage.Shared.Town)
local Faces = require(script.Parent.Faces)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)

local Set = {}

function Set.frame(parent: Instance?, name: string, w: number, h: number, x: number, y: number, z: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromOffset(w, h)
	f.Position = UDim2.fromOffset(x, y)
	f.ZIndex = z or 1
	f.Parent = parent
	return f
end
function Set.image(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	z: number?,
	k: number?,
	colour: Color3?
): ImageLabel
	local s = Goods.size[name] or Vector2.new(64, 64)
	local l = Goods.image(parent, name, x, y, s * (k or 1))
	l.ZIndex = z or 1
	if colour then
		l.ImageColor3 = colour
	end
	return l
end
-- a picture whose middle is stretched. edge = units at the rim that keep their shape
function Set.nine(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	edge: number,
	z: number?
): ImageLabel
	local l = Goods.image(parent, name, x, y, Vector2.new(w, h))
	l.ZIndex = z or 1
	l.ScaleType = Enum.ScaleType.Slice
	local s = Goods.size[name]
	local k = Set.dense[name] or 1.6
	l.SliceCenter = Rect.new(edge * k, edge * k, (s.X - edge) * k, (s.Y - edge) * k)
	l.SliceScale = 1 / k
	return l
end
-- pixels for each unit of the pictures that are stretched (see StockMore)
Set.dense = { bubble = 1.6, oilcloth = 1.2, word = 1.6 } :: { [string]: number }

export type TextStyle = {
	font: Font?,
	left: boolean?,
	right: boolean?,
	top: boolean?,
	wrap: boolean?,
	z: number?,
	scaled: boolean?, -- made smaller until it fits. Longer words of another language never run out of their paper
	line: number?,
}
function Set.text(
	parent: Instance,
	text: string,
	size: number,
	colour: Color3,
	x: number,
	y: number,
	w: number,
	h: number,
	o: TextStyle?
): TextLabel
	local s = (o or {}) :: TextStyle
	local l = Instance.new("TextLabel")
	l.Name = "Text"
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromOffset(x, y)
	l.Size = UDim2.fromOffset(w, h)
	l.FontFace = s.font or Look.BIG
	l.TextSize = size
	l.TextColor3 = colour
	l.TextWrapped = s.wrap == true or s.scaled ~= false
	l.LineHeight = s.line or 1
	l.TextXAlignment = if s.left
		then Enum.TextXAlignment.Left
		elseif s.right then Enum.TextXAlignment.Right
		else Enum.TextXAlignment.Center
	l.TextYAlignment = if s.top then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center
	l.ZIndex = s.z or 3
	if s.scaled ~= false then
		l.TextScaled = true
		local most = Instance.new("UITextSizeConstraint")
		most.MaxTextSize = size
		most.MinTextSize = 8
		most.Parent = l
	end
	l.Text = text
	l.Parent = parent
	return l
end

-- How the small help comes and goes: it fades where it belongs and moves by a few pixels, never across the edge of the
-- screen, where half a word would stand for a moment. k: 0 = gone, 1 = there. Returns whether it is to be seen
local fades: { [Instance]: { k: number, own: { [Instance]: number } } } = {}
local function thin(own: { [Instance]: number }, o: any, name: string, k: number)
	if own[o] == nil then
		own[o] = o[name]
	end
	o[name] = 1 - (1 - own[o]) * k
end
function Set.fade(o: GuiObject, amount: number): boolean
	local k = math.clamp(amount, 0, 1)
	k = if k < 0.02 then 0 elseif k > 0.98 then 1 else k
	o.Visible = k > 0
	local fade = fades[o]
	if not fade then
		fade = { k = -1, own = {} }
		fades[o] = fade
		o.Destroying:Once(function()
			fades[o] = nil
		end)
	end
	if fade.k == k then
		return k > 0
	end
	fade.k = k
	for _, d in o:GetDescendants() do
		if d:IsA("TextLabel") then
			thin(fade.own, d, "TextTransparency", k)
		elseif d:IsA("ImageLabel") then
			thin(fade.own, d, "ImageTransparency", k)
		elseif d:IsA("Frame") then
			thin(fade.own, d, "BackgroundTransparency", k)
		elseif d:IsA("UIStroke") then
			thin(fade.own, d, "Transparency", k)
		end
	end
	if k == 1 then
		table.clear(fade.own) -- everything is as it was: nothing to remember
	end
	return k > 0
end
-- how far it still has to go, in pixels. margin: the room between it and the edge
function Set.slip(amount: number, margin: number): number
	return if Move.calm() then 0 else (1 - math.clamp(amount, 0, 1)) * margin * 0.7
end

function Set.view(): Vector2
	local cam = workspace.CurrentCamera
	return if cam then cam.ViewportSize else Vector2.new(1600, 900)
end
function Set.small(): boolean
	local v = Set.view()
	return math.min(v.X, v.Y) < 560
end
function Set.fit(w: number, h: number, least: number?): number
	local v = Set.view()
	return math.min(math.max(Move.fit(), least or 0.66), v.X * 0.96 / w, v.Y * 0.96 / h)
end

function Set.place(by: any): Vector3?
	local what = typeof(by)
	if what == "Vector3" then
		return by
	elseif what == "CFrame" then
		return (by :: CFrame).Position
	elseif what == "Instance" then
		return if (by :: Instance):IsA("PVInstance") then (by :: PVInstance):GetPivot().Position else nil
	elseif what == "table" then
		if typeof(by.cf) == "CFrame" then
			return by.cf.Position
		elseif typeof(by.model) == "Instance" then
			return by.model:GetPivot().Position
		end
	end
	return nil
end
function Set.top(by: any): number
	local m: any = if type(by) == "table" then (by :: any).model else by
	local at = Set.place(by)
	if at and typeof(m) == "Instance" and (m :: Instance):IsA("Model") then
		local box, size = (m :: Model):GetBoundingBox()
		-- wings and feelers do not count
		return math.clamp(box.Position.Y + size.Y / 2 - at.Y, 1.5, 7)
	end
	return 0
end

type Hang = { top: boolean?, far: number?, light: number? }
function Set.hang(name: string, size: UDim2, o: Hang?): (BillboardGui, Attachment)
	local p = (o or {}) :: Hang
	local anchor = Instance.new("Attachment")
	anchor.Name = name
	anchor.Parent = workspace.Terrain
	local g = Instance.new("BillboardGui")
	g.Name = name
	g.Size = size
	g.LightInfluence = p.light or 0
	g.MaxDistance = p.far or 120
	g.AlwaysOnTop = p.top == true
	g.ClipsDescendants = false
	g.ResetOnSpawn = false
	g.Adornee = anchor
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 20)
	return g, anchor
end

-- colour of a home, as in Town
function Set.colour(home: string?): Color3
	return Color3.fromHex(Town.sign(home).colour)
end
-- the sign of a home: its number on a field in its colour, with a light rim. number: another one than the one of this home
function Set.number(
	parent: Instance,
	home: string?,
	x: number,
	y: number,
	w: number,
	h: number,
	z: number?,
	number: number?
): Frame
	local sign = Town.sign(home)
	local f = Set.frame(parent, "Number", w, h, x, y, z)
	local function field(inset: number, colour: string, layer: number)
		local p = Set.frame(f, "Field", w - inset * 2, h - inset * 2, w / 2, h / 2, layer)
		p.BackgroundTransparency, p.BackgroundColor3 = 0, Color3.fromHex(colour)
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0, math.max(2, h * 0.24 - inset))
		round.Parent = p
	end
	local rim = math.max(2, h * 0.055)
	field(0, "3A2230", 1)
	field(rim * 0.6, "FFF3DA", 2)
	field(rim * 1.9, sign.colour, 3)
	local text = if number then tostring(number) else sign.text
	Set.text(f, text, h * 0.86, Color3.fromHex(sign.ink), w / 2, h / 2, w - rim * 4, h * 0.94, { z = 4 })
	return f
end

-- today: what it is on this trip, a twist can change that
export type Kid = { odd: boolean?, bare: boolean?, home: string?, z: number?, today: boolean? }
function Set.kid(parent: Instance, who: string, x: number, y: number, size: number, o: Kid?): Frame
	local p = (o or {}) :: Kid
	local kid = Town.KIDS[who]
	local kind = if kid then (if p.today then Town.kind(who) :: string else kid.kind) else who
	if not Faces.draw[kind] then
		kind = "hare" -- rounds 2 and 3 bring their own faces
	end
	local f = Set.frame(parent, "Kid", 120, 120, x, y, p.z)
	Move.scale(f, size / 120)
	local own = Faces.name(who, kind)
	local face = if p.odd then "odd_" .. kind elseif Goods.size["face_" .. own] then "face_" .. own else "face_" .. kind
	Set.image(f, face, 60, 60, 1)
	local at = Faces.CAP[kind]
	if at and not p.bare then
		local cap = Set.frame(f, "Cap", 60, 40, at[1], at[2] - 4, 2)
		cap.Rotation = at[3]
		if at[4] then
			Move.scale(cap, at[4])
		end
		Set.image(cap, "cap", 30, 20, 1, 1, Set.colour(p.home or Town.homeOf(who)))
		Set.image(cap, "capband", 30, 20, 2, 1, Color3.fromHex("FFF3DA"))
	end
	return f
end

-- The sheet on a clipboard. Plain paper first: in the first minute the painted sheet is not there yet, and ink on bare wood
-- cannot be read
function Set.sheet(b: Frame)
	local plain = Set.frame(b, "Paper", 520, 596, 312, 378, 2)
	plain.BackgroundTransparency, plain.BackgroundColor3 = 0, Color3.fromHex("F8ECD0")
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 6)
	round.Parent = plain
	Goods.hurry("repsheet")
	Set.image(b, "repsheet", 316, 382, 2)
end

return Set
