--!strict
--[[ Price: a luggage tag on a string for a part in the workshop.
  local tag = Price.new({ id, price, own, can }, at)     at = the nail it hangs from
  tag:set(item)      own: "On bus". can = false: the number is grey      tag:remove() ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Words = require(ReplicatedStorage.Shared.Words)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Set = require(script.Parent.Set)

local Price = {}
export type Item = { id: string, price: number, own: boolean?, can: boolean? }
export type Tag = { set: (Tag, Item) -> (), remove: (Tag) -> () }

function Price.new(item: Item, at: Vector3 | CFrame): Tag
	local gui, anchor = Set.hang("Price", UDim2.new(2.9, 26, 1.95, 17), { far = 60, light = 0.35 })
	anchor.WorldPosition = if typeof(at) == "CFrame" then at.Position else at :: Vector3
	-- scale: 262 x 176 units, the hole and its string at the upper left
	local all = Instance.new("Frame")
	all.Name = "Tag"
	all.BackgroundTransparency = 1
	all.Size = UDim2.fromScale(1, 1)
	all.Parent = gui
	local function piece(name: string, x: number, y: number, w: number, h: number, z: number): ImageLabel
		local l = Goods.image(all, name, 0, 0)
		l.Position = UDim2.fromScale(x / 262, y / 176)
		l.Size = UDim2.fromScale(w / 262, h / 176)
		l.ZIndex = z
		return l
	end
	local function text(x: number, y: number, w: number, h: number, colour: Color3): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(x / 262, y / 176)
		l.Size = UDim2.fromScale(w / 262, h / 176)
		l.FontFace = Look.BIG
		l.TextScaled = true
		l.TextColor3 = colour
		l.ZIndex = 4
		l.Parent = all
		return l
	end
	local string_ = Instance.new("Frame")
	string_.BorderSizePixel = 0
	string_.BackgroundColor3 = Color3.fromHex("C9382B")
	string_.AnchorPoint = Vector2.new(0.5, 1)
	string_.Position = UDim2.fromScale(32 / 262, 92 / 176)
	string_.Size = UDim2.new(0, 2, 0.5, 0)
	string_.ZIndex = 1
	string_.Parent = all
	piece("pricetag", 131, 96, 262, 156, 2)
	local name = text(152, 62, 160, 36, Look.INK)
	local number = text(170, 110, 116, 56, Look.INK)
	number.TextXAlignment = Enum.TextXAlignment.Left
	local coin = piece("coin", 88, 112, 48, 50, 3)
	local k = Move.spring(0, 6, 0.16)
	k.v = 9
	local tag = {}
	function tag.set(_: any, it: Item)
		name.Text = Words.get("shop_" .. it.id)
		if it.own then
			number.Text = Words.get("shop_owned")
			number.TextColor3 = Color3.fromHex("2F7F6B")
			number.Position = UDim2.fromScale(152 / 262, 110 / 176)
			number.TextXAlignment = Enum.TextXAlignment.Center
			coin.Visible = false
		else
			number.Text = tostring(it.price)
			number.TextColor3 = if it.can == false then Color3.fromHex("9A7C6A") else Look.INK
			coin.ImageTransparency = if it.can == false then 0.45 else 0
		end
		k.v += 14
	end
	tag:set(item)
	Move.run(function(dt)
		if not gui.Parent then
			return false
		end
		all.Rotation = k:step(dt)
			+ (if Move.calm() then 0 else math.sin(os.clock() * 1.1 + anchor.WorldPosition.Z) * 1.2)
		return true
	end)
	function tag.remove(_: any)
		Move.sound("signs_tag", 0.5)
		gui:Destroy()
		anchor:Destroy()
	end
	return tag :: any
end

return Price
