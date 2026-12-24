--!strict
--[[ The small drawings (Ui/Picto) for places outside the interface: stops, the simple stand-ins.
  Icons.sticker(parent, name) -> Frame    an enamel sign with the drawing, fills its parent
  Icons.draw(parent, name) -> Frame       only the drawing
  Icons.shape(parent, x, y, w, h, colour, round?, turn?)   a plain round-cornered piece, all numbers as parts of the parent
Names: cold blanket, thirst tea, dark lamp, come, wheel, cord, off, ladder, coin, again, take, push, pull, left, right, turn, look,
throw, open ]]
local Goods = require(script.Parent.Ui.Goods)
local Look = require(script.Parent.Ui.Look)
local Shelf = require(script.Parent.Ui.Shelf)

local Icons = {}
Icons.INK, Icons.CREAM = Look.INK, Look.CREAM

function Icons.shape(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	colour: string,
	round: number?,
	turn: number?
): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = Color3.fromHex(colour)
	f.BorderSizePixel = 0
	f.Rotation = turn or 0
	if round and round > 0 then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(round / 2, 0)
		c.Parent = f
	end
	f.Parent = parent
	return f
end

local ALIAS: { [string]: string } = { cold = "blanket", thirst = "tea", dark = "lamp" }
local function layer(parent: Instance, name: string, x: number, y: number, w: number, h: number, z: number): ImageLabel
	local l = Goods.image(parent, name, 0, 0)
	l.Position = UDim2.fromScale(x, y)
	l.Size = UDim2.fromScale(w, h)
	l.ZIndex = z
	return l
end
local function holder(parent: Instance, name: string, icon: string): Frame
	Shelf.fill()
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromScale(1, 1)
	f:SetAttribute("Icon", icon)
	f.Parent = parent
	return f
end
function Icons.draw(parent: Instance, name: string): Frame
	local f = holder(parent, "Icon", name)
	local l = layer(f, if name == "coin" then "coin" else "do_" .. (ALIAS[name] or name), 0.5, 0.5, 1, 1, 1)
	if name ~= "coin" then
		-- printed on something light
		l.ImageColor3 = Color3.fromHex("443A5C")
	end
	return f
end
function Icons.sticker(parent: Instance, name: string): Frame
	local f = holder(parent, "Sticker", name)
	layer(f, "badge", 0.5, 0.52, 1.22, 1.32, 1)
	layer(f, "do_" .. (ALIAS[name] or name), 0.5, 0.52, 0.72, 0.72, 2)
	return f
end

return Icons
