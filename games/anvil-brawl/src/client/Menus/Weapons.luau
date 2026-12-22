--!strict
-- The rack: every weapon you own on hooks, the picked one on the stand, its metal and its temper.
local Client = script.Parent.Parent
local Kit = Client.Kit
local Motion = require(Kit.Motion)
local Stage = require(Kit.Stage)
local WeaponArt = require(Client.Art.WeaponArt)
local Net = require(Client.Net)
local UI = require(Client.UI)
local Goods = require(script.Parent.Goods)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config) :: any
local P = UI.P
local V2 = Vector2.new

local Page = { id = "bag", name = "Weapons", icon = "sword" }
local pick = 0
local shown = ""

function Page.key(s: any): string
	local t = {
		s.equipped,
		pick,
		s.temperCost,
		s.pity,
		s.catalysts,
		#s.materials,
		tostring(s.scrap >= s.temperCost),
		s.slotCount,
	}
	for _, w in s.slots do
		table.insert(t, w.name .. w.damage .. w.cooldown .. w.material .. w.mutation .. w.skin .. #w.parts)
	end
	for i, v in t do
		t[i] = tostring(v)
	end
	return table.concat(t :: any, "|")
end

local function look(w: any): any
	return { material = w.material, mutation = w.mutation, skin = if w.skin == "none" then nil else w.skin }
end
local WHERE = {
	copper = "From the caravan",
	magmasteel = "Smelt Ember Ore",
	voidglass = "Smelt Void Ore",
	starsilver = "Smelt Star Ore",
}

function Page.build(root: Frame, s: any, ctx: any)
	if pick < 1 or pick > #s.slots then
		pick = s.equipped
	end
	local w = s.slots[pick]
	-- the rack
	local rack = UI.plate(root, "wood", UDim2.fromOffset(372, 540))
	local list = Instance.new("ScrollingFrame")
	list.Name = "Rack"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(12, 14)
	list.Size = UDim2.new(1, -24, 1, -28)
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = P.Brass
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ZIndex = 2
	list.Parent = rack
	UI.pad(list, 9)
	UI.list(list, false, 12)
	for i = 1, math.max(#s.slots, s.slotCount) do
		local e = s.slots[i]
		local on = i == pick
		local card = UI.card(
			list,
			if on then "hot" elseif e then "bar" else "tray",
			UDim2.fromOffset(326, 112),
			function()
				if e then
					pick = i
					ctx.redraw()
				else
					ctx.edit(i)
				end
			end
		)
		card.LayoutOrder = i
		card.Name = "Slot" .. i
		if e then
			local hole = UI.group(card, UDim2.fromOffset(112, 104), UDim2.fromOffset(6, 2))
			hole.ZIndex = 2
			Goods.weapon(hole, e.parts, look(e))
			local ink = if on then Color3.fromRGB(66, 20, 16) else P.Bone
			UI.label(card, e.name, 25, ink, {
				x = "left",
				size = UDim2.fromOffset(200, 32),
				pos = UDim2.fromOffset(122, 22),
				z = 3,
			}).TextTruncate =
				Enum.TextTruncate.AtEnd
			UI.label(
				card,
				if e.equipped then "In your hand" else "Damage " .. math.floor(e.damage),
				21,
				if on then ink else P.BoneDim,
				{
					face = "text",
					x = "left",
					size = UDim2.fromOffset(200, 28),
					pos = UDim2.fromOffset(122, 54),
					z = 3,
				}
			)
		else
			UI.icon(card, "plus-large", 34, P.Teal, UDim2.fromOffset(62, 55)).ZIndex = 3
			UI.label(card, "Empty hook", 25, P.BoneDim, {
				x = "left",
				size = UDim2.fromOffset(200, 32),
				pos = UDim2.fromOffset(112, 22),
				z = 3,
			})
			UI.label(card, "Forge something new", 21, P.BoneDim, {
				face = "text",
				x = "left",
				size = UDim2.fromOffset(200, 28),
				pos = UDim2.fromOffset(112, 54),
				z = 3,
			})
		end
	end

	-- the stand
	local slab = UI.plate(root, "iron", UDim2.fromOffset(944, 540), UDim2.fromOffset(396, 0))
	local rare = WeaponArt.MutationColor[w.mutation]
	local lamp = UI.group(slab, UDim2.fromOffset(560, 560), UDim2.fromOffset(238, 250), V2(0.5, 0.5))
	Goods.glow(lamp, rare or P.Ember, if rare then 0.75 else 0.5)
	local show = UI.group(slab, UDim2.fromOffset(450, 370), UDim2.fromOffset(238, 262), V2(0.5, 0.5))
	show.ZIndex = 2
	Goods.weapon(show, w.parts, look(w), { spin = 26, pitch = 4, roll = -20, zoom = 1.15 })
	UI.label(slab, w.name, 46, P.Bone, {
		size = UDim2.fromOffset(456, 52),
		pos = UDim2.fromOffset(10, 18),
		z = 4,
		outline = 3,
	}).TextScaled =
		false
	if w.mutation ~= "none" then
		UI.label(slab, w.mutationName, 28, rare or P.Molten, {
			size = UDim2.fromOffset(456, 32),
			pos = UDim2.fromOffset(10, 70),
			z = 4,
			outline = 3,
		})
	end
	local carry = UI.hot(slab, if w.equipped then "In your hand" else "Take it", UDim2.fromOffset(216, 76), function()
		Net.send("equip", { slot = pick })
	end, { px = 28, pos = UDim2.fromOffset(20, 444) })
	carry.root.Name = "Take"
	carry.setEnabled(not w.equipped)
	UI.cold(slab, "Rework", UDim2.fromOffset(204, 76), function()
		ctx.edit(pick)
	end, { px = 28, icon = "gear", pos = UDim2.fromOffset(250, 444) }).root.Name =
		"Rework"

	-- numbers
	local right = UI.group(slab, UDim2.fromOffset(440, 540), UDim2.fromOffset(484, 0))
	right.ZIndex = 3
	local stats = {
		{ "Damage", string.format("%.0f", w.damage) },
		{ "Swing", string.format("%.2fs", w.cooldown) },
		{ "Reach", string.format("%.1f", w.reach) },
		{ "Knock", string.format("%.0f", w.knock) },
	}
	for i, e in stats do
		local x = (i - 1) * 110
		UI.label(right, e[1], 21, P.BoneDim, {
			face = "text",
			size = UDim2.fromOffset(110, 26),
			pos = UDim2.fromOffset(x, 22),
		})
		UI.label(right, e[2], 40, P.Bone, { size = UDim2.fromOffset(110, 44), pos = UDim2.fromOffset(x, 46) })
	end
	-- metal
	UI.label(right, "Metal", 26, P.Molten, { x = "left", pos = UDim2.fromOffset(4, 108) })
	local note = UI.label(right, Config.Materials[w.material].name, 23, P.Bone, {
		face = "text",
		x = "right",
		size = UDim2.fromOffset(300, 30),
		pos = UDim2.fromOffset(132, 109),
	})
	for i, id in Config.MaterialOrder do
		local own = table.find(s.materials, id) ~= nil
		local on = w.material == id
		local def = Config.Materials[id]
		local c = UI.card(right, if on then "hot" else "tray", UDim2.fromOffset(80, 84), function()
			if own and not on then
				Net.send("material", { slot = pick, material = id })
			elseif not own then
				note.Text = WHERE[id] or ""
				note.TextColor3 = P.Molten
				Motion.pop(note, 0.1)
			end
		end, { pos = UDim2.fromOffset((i - 1) * 89 + 2, 146) })
		c.Name = "Metal_" .. id
		local g = UI.group(c, UDim2.new(1, -4, 1, -8), UDim2.fromOffset(2, 2))
		g.ZIndex = 2
		Stage.show(g, Goods.ingots(WeaponArt.metal({ material = id } :: any)), {
			yaw = 35,
			pitch = 24,
			zoom = 1.25,
			tint = if own then nil else Color3.fromRGB(86, 74, 96),
		})
		if not own then
			UI.icon(c, "lock-closed", 24, P.Bone, UDim2.new(1, -18, 1, -20)).ZIndex = 3
		end
		c.MouseEnter:Connect(function()
			note.Text = if own then def.name else WHERE[id] or def.name
			note.TextColor3 = if own then P.Bone else P.Molten
		end)
	end
	-- temper
	local bath = UI.plate(right, "tray", UDim2.fromOffset(440, 272), UDim2.fromOffset(0, 250))
	UI.label(
		bath,
		"Temper",
		30,
		P.Molten,
		{ x = "left", size = UDim2.fromOffset(200, 36), pos = UDim2.fromOffset(20, 14) }
	)
	UI.label(bath, "Heat it and hope. The finish it takes is luck.", 21, P.Bone, {
		face = "text",
		x = "left",
		size = UDim2.fromOffset(404, 28),
		pos = UDim2.fromOffset(20, 50),
	})
	local bar = UI.heatBar(bath, UDim2.fromOffset(400, 28), UDim2.fromOffset(20, 88), nil, "heat")
	bar.set(math.clamp(s.pity / s.pityMax, 0, 1), true)
	local left = math.max(1, s.pityMax - s.pity)
	UI.label(
		bath,
		string.format("A rare finish within %d %s", left, if left == 1 then "try" else "tries"),
		21,
		P.BoneDim,
		{
			face = "text",
			x = "left",
			size = UDim2.fromOffset(404, 28),
			pos = UDim2.fromOffset(20, 122),
		}
	)
	local wide = s.catalysts > 0
	local t = UI.hot(bath, UI.fmt(s.temperCost), UDim2.fromOffset(if wide then 196 else 400, 84), function()
		Net.send("temper", { slot = pick })
	end, { px = 34, icon = "flame", pos = UDim2.fromOffset(20, 166) })
	t.root.Name = "Temper"
	t.setText("Temper " .. UI.fmt(s.temperCost))
	t.label.TextSize = if wide then 26 else 34
	t.setEnabled(s.scrap >= s.temperCost)
	if wide then
		UI.cold(bath, "Catalyst x" .. s.catalysts, UDim2.fromOffset(196, 84), function()
			Net.send("temper", { slot = pick, catalyst = true })
		end, { px = 25, pos = UDim2.fromOffset(224, 166) }).root.Name =
			"Catalyst"
	end
	-- a new finish lands with a bang
	local now = w.name .. w.mutation .. w.material .. w.skin .. pick
	if not ctx.fresh and shown ~= "" and shown ~= now then
		Motion.enter(show, 0.72, 4, 0.4)
		UI.sparks(UI.center(show), if w.rare then 60 else 26, if w.rare then 1.8 else 1.1, rare)
	elseif ctx.fresh then
		Motion.enter(show, 0.5, 3.6, 0.55)
	end
	shown = now
end

return Page
