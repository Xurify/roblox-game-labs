--!strict
-- The board: other smiths' drawings, pinned to planks. Rent one to swing it, pin yours to earn.
local Client = script.Parent.Parent
local Kit = Client.Kit
local Motion = require(Kit.Motion)
local Net = require(Client.Net)
local UI = require(Client.UI)
local Goods = require(script.Parent.Goods)
local P = UI.P
local V2 = Vector2.new

local Page = { id = "board", name = "Blueprints", icon = "document" }

function Page.key(s: any): string
	local t = { s.royaltyPaid, s.equipped, s.level, tostring(s.scrap >= 50), tostring(s.scrap >= 10), #s.slots }
	for _, e in s.board do
		table.insert(t, e.id .. e.rents)
	end
	for i, v in t do
		t[i] = tostring(v)
	end
	return table.concat(t :: any, "|")
end

function Page.build(root: Frame, s: any, ctx: any)
	local wall = UI.plate(root, "wood", UDim2.fromOffset(1004, 540))
	local list = Instance.new("ScrollingFrame")
	list.Name = "Board"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(14, 14)
	list.Size = UDim2.new(1, -28, 1, -28)
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = P.Brass
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ZIndex = 2
	list.Parent = wall
	UI.pad(list, 14)
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(300, 316)
	grid.CellPadding = UDim2.fromOffset(14, 18)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list
	local sheets = {}
	for i, e in s.board do
		local cell = UI.group(list, UDim2.fromOffset(300, 316))
		cell.LayoutOrder = i
		local c = UI.plate(cell, "print", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
		c.Rotation = ({ -1.1, 0.7, -0.4, 1.2 })[i % 4 + 1]
		table.insert(sheets, c)
		local pin =
			UI.frame(c, UDim2.fromOffset(18, 18), UDim2.new(0.5, 0, 0, 10), if e.mine then P.Molten else P.Coral)
		pin.AnchorPoint = V2(0.5, 0.5)
		pin.ZIndex = 5
		UI.corner(pin, 9)
		UI.stroke(pin, P.BasaltDark, 2)
		local art = UI.group(c, UDim2.fromOffset(230, 150), UDim2.fromOffset(150, 92), V2(0.5, 0.5))
		art.ZIndex = 2
		local locked = s.level < e.minLevel
		Goods.weapon(art, e.parts, { material = "iron", mutation = "none" }, {
			roll = -62,
			zoom = 1.3,
			ambient = Color3.fromRGB(205, 200, 205),
			tint = if locked then Color3.fromRGB(110, 130, 140) else nil,
		})
		UI.label(c, e.name, 27, P.Bone, { size = UDim2.new(1, -24, 0, 32), pos = UDim2.fromOffset(12, 164), z = 3 }).TextTruncate =
			Enum.TextTruncate.AtEnd
		UI.label(
			c,
			if e.mine
				then "Yours. Rented " .. e.rents .. "x"
				else string.gsub(e.author, "^%[BOT%] ", "") .. ". Rented " .. e.rents .. "x",
			21,
			P.Bone,
			{
				face = "text",
				size = UDim2.new(1, -24, 0, 26),
				pos = UDim2.fromOffset(12, 196),
				z = 3,
			}
		).TextTruncate =
			Enum.TextTruncate.AtEnd
		if e.mine then
			UI.icon(c, "crown", 38, P.Molten, UDim2.new(0.5, 0, 1, -48)).ZIndex = 3
		elseif locked then
			UI.icon(c, "lock-closed", 26, P.Bone, UDim2.new(0.5, -58, 1, -48)).ZIndex = 3
			UI.label(
				c,
				"Level " .. e.minLevel,
				26,
				P.Bone,
				{ size = UDim2.new(1, 24, 0, 40), pos = UDim2.new(0, 0, 1, -68), z = 3 }
			)
		else
			local b = UI.hot(c, "Rent 10", UDim2.fromOffset(220, 68), function()
				Net.send("rent", { id = e.id })
			end, { px = 28, pos = UDim2.new(0.5, 0, 1, -14), anchor = V2(0.5, 1) })
			b.root.Name = "Rent" .. i
			b.setEnabled(s.scrap >= 10)
		end
	end

	-- pin yours
	local w = s.slots[s.equipped] or s.slots[1]
	local side = UI.plate(root, "print", UDim2.fromOffset(312, 540), UDim2.fromOffset(1028, 0))
	UI.label(
		side,
		"Pin yours",
		38,
		P.Bone,
		{ size = UDim2.new(1, 0, 0, 44), pos = UDim2.fromOffset(0, 20), z = 3, outline = 3 }
	)
	local art = UI.group(side, UDim2.fromOffset(260, 210), UDim2.fromOffset(156, 172), V2(0.5, 0.5))
	art.ZIndex = 2
	Goods.weapon(art, w.parts, { material = w.material, mutation = w.mutation }, { spin = 22 })
	UI.label(side, w.name, 26, P.Bone, { size = UDim2.new(1, -20, 0, 32), pos = UDim2.fromOffset(10, 280), z = 3 }).TextTruncate =
		Enum.TextTruncate.AtEnd
	local b = UI.hot(side, "Pin it 50", UDim2.fromOffset(256, 80), function()
		Net.send("publish", { slot = s.equipped })
	end, { px = 32, pos = UDim2.fromOffset(28, 322) })
	b.root.Name = "Pin"
	b.setEnabled(s.scrap >= 50)
	UI.label(side, "Earned from rents today", 21, P.Bone, {
		face = "text",
		size = UDim2.new(1, 0, 0, 26),
		pos = UDim2.fromOffset(0, 420),
		z = 3,
	})
	UI.nut(side, 38, UDim2.fromOffset(84, 474)).ZIndex = 3
	UI.label(side, string.format("%d of %d", s.royaltyPaid, s.royaltyCap), 34, P.Molten, {
		x = "left",
		size = UDim2.fromOffset(200, 44),
		pos = UDim2.fromOffset(112, 451),
		z = 3,
	})
	if ctx.fresh then
		Motion.stagger(sheets, 0.04, function(c: Frame, i: number)
			local home = c.Rotation
			c.Rotation = home + (if i % 2 == 0 then 9 else -9)
			Motion.spring(c, { Rotation = home }, 2.6, 0.35)
			Motion.enter(c, 0.7, 4, 0.6)
		end)
	end
end

return Page
