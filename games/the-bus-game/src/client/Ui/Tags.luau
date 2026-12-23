--!strict
--[[ Tags: what the depot sells: the thing in chalk where it will stand, its price on a luggage tag.
  local tag = Tags.new(id, at: Vector3, price, can)
  tag.sold()     torn off, the chalk turns to dust      tag.gone()    away at once ]]
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)

local Tags = {}
export type Tag = { sold: () -> (), gone: () -> (), at: Attachment }

local W, H = 3.1, 4.5 -- studs

function Tags.new(id: string, at: Vector3, price: number, can: boolean): Tag
	local anchor = Instance.new("Attachment")
	anchor.Name = "Sale"
	anchor.WorldPosition = at
	anchor.Parent = workspace.Terrain
	local gui = Instance.new("BillboardGui")
	gui.Name = "Tag"
	gui.Size = UDim2.fromScale(W, H)
	gui.StudsOffset = Vector3.new(0, 0, 1.3) -- towards me, so that it does not stick in the dashboard
	gui.LightInfluence = 0.15
	gui.Brightness = 1.1
	gui.MaxDistance = 46
	gui.ClipsDescendants = false
	gui.Adornee = anchor
	gui.Parent = anchor
	local function part(
		parent: Instance,
		name: string,
		x: number,
		y: number,
		w: number,
		h: number,
		z: number
	): ImageLabel
		local l = Instance.new("ImageLabel")
		l.Name = name
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(x, y)
		l.Size = UDim2.fromScale(w, h)
		l.ZIndex = z
		Goods.show(l, name)
		l.Parent = parent
		return l
	end
	-- two drawings of the same thing in turn: the line is alive
	local a = part(gui, "chalk_" .. id .. "1", 0.5, W / H / 2, 1, W / H, 1)
	local b = part(gui, "chalk_" .. id .. "2", 0.5, W / H / 2, 1, W / H, 1)
	b.Visible = false
	-- the tag turns around the knot of its string
	local swing = Instance.new("Frame")
	swing.Name = "Swing"
	swing.BackgroundTransparency = 1
	swing.AnchorPoint = Vector2.new(0.5, 0.5)
	swing.Position = UDim2.fromScale(0.5, 0.6)
	swing.Size = UDim2.fromScale(0.84, 0.84 * W / H * 2)
	swing.ZIndex = 2
	swing.Parent = gui
	local size = Move.scale(swing, 1)
	-- inside: 2 units wide and high around the middle, the tag hangs below
	local string_ = Instance.new("Frame")
	string_.Name = "String"
	string_.AnchorPoint = Vector2.new(0.5, 0)
	string_.Position = UDim2.fromScale(0.5, 0.5)
	string_.Size = UDim2.fromScale(0.012, 0.13)
	string_.BackgroundColor3 = Color3.fromHex("E8D3A6")
	string_.BorderSizePixel = 0
	string_.Parent = swing
	local card = Instance.new("Frame")
	card.Name = "Card"
	card.BackgroundTransparency = 1
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.735)
	card.Size = UDim2.fromScale(1, 0.27)
	card.ZIndex = 2
	card.Parent = swing
	local paper = part(card, "tag_up", 0.5, 0.5, 1, 1, 1)
	local grey = if can then Color3.new(1, 1, 1) else Color3.fromRGB(150, 142, 150)
	paper.ImageColor3 = grey
	local text = Instance.new("TextLabel")
	text.Name = "Price"
	text.BackgroundTransparency = 1
	text.AnchorPoint = Vector2.new(1, 0.5)
	text.Position = UDim2.fromScale(0.62, 0.6)
	text.Size = UDim2.fromScale(0.5, 0.52)
	text.FontFace = Look.BIG
	text.TextScaled = true
	text.TextXAlignment = Enum.TextXAlignment.Right
	text.TextColor3 = Look.INK
	text.TextTransparency = if can then 0 else 0.25
	text.Text = tostring(price)
	text.ZIndex = 2
	text.Parent = card
	local coin = part(card, "coin", 0.76, 0.58, 0.25, 0.5, 2)
	coin.ImageColor3 = grey

	local t, dead = math.random() * 5, false
	local shown = Move.spring(0, 10, 0.5)
	shown.to = 1
	Move.run(function(dt)
		if dead or not gui.Parent then
			return false
		end
		t += dt
		size.Scale = math.max(0.01, shown:step(dt))
		local calm = Move.calm()
		swing.Rotation = if calm then 2 else math.sin(t * 1.2) * 3.4 + 2
		local first = calm or t % 0.5 < 0.25
		a.Visible, b.Visible = first, not first
		return true
	end)
	local function gone()
		dead = true
		anchor:Destroy()
	end
	return {
		at = anchor,
		gone = gone,
		sold = function()
			dead = true
			Move.sound("ui_sold")
			b.Visible = false
			a.Visible = true
			Move.to(a, 0.4, { Size = UDim2.fromScale(1.25, 1.25 * W / H), ImageTransparency = 1 })
			Move.to(size, 0.12, { Scale = 1.2 })
			local v, y, k = -1.1, 0.6, 0
			Move.run(function(dt)
				k += dt
				if k < 0.1 then
					return true
				end
				v += dt * 7
				y += v * dt
				swing.Position = UDim2.fromScale(0.5 + (k - 0.1) * 0.2, y)
				swing.Rotation += dt * 160
				if k > 0.8 or not gui.Parent then
					gone()
					return false
				end
				return true
			end)
		end,
	}
end

return Tags
