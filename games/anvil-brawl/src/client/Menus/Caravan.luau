--!strict
-- The caravan: a striped awning, three things on the shelf, new stock every two hours.
local Client = script.Parent.Parent
local Kit = Client.Kit
local Motion = require(Kit.Motion)
local Stage = require(Kit.Stage)
local WeaponArt = require(Client.Art.WeaponArt)
local Net = require(Client.Net)
local UI = require(Client.UI)
local Goods = require(script.Parent.Goods)
local P = UI.P
local V2 = Vector2.new

local Page = { id = "merchant", name = "Caravan", icon = "shopping-cart" }
local WHAT = {
	material = "A metal for every weapon",
	ore = "Melt it down at the smelter",
	catalyst = "Doubles your rare chance once",
	skin = "A finish. Looks only",
}
local clock: { label: TextLabel, until_: number }? = nil

function Page.key(s: any): string
	local t: { string } = {}
	for _, it in s.merchant.stock do
		table.insert(t, it.id .. tostring(it.owned) .. tostring(s.scrap >= it.price))
	end
	return table.concat(t, "|")
end

function Page.tick(_: any)
	local c = clock
	if c and c.label.Parent then
		c.label.Text = "New stock in " .. UI.fmtTime(math.max(0, c.until_ - os.clock()))
	end
end

local function show(parent: Instance, it: any, s: any)
	if it.kind == "material" then
		Stage.show(
			parent,
			Goods.ingots(WeaponArt.metal({ material = it.id } :: any)),
			{ yaw = 32, pitch = 20, zoom = 1.5, spin = 16 }
		)
	elseif it.kind == "ore" then
		Stage.show(parent, Goods.ore(Goods.OreColor[it.id] or P.Ember), { yaw = 20, pitch = 14, zoom = 1.6, spin = 16 })
	elseif it.kind == "catalyst" then
		Stage.show(parent, Goods.catalyst(), { yaw = 10, pitch = 8, roll = 10, zoom = 1.3 })
	else
		local w = s.slots[s.equipped] or s.slots[1]
		local skin = if it.id == "skin_gilded" then "gilded" else "emberglow"
		local parts = Goods.model(w.parts, s.board)
		Goods.weapon(parent, parts, { material = w.material, mutation = "none", skin = skin }, { spin = 20 })
	end
end

function Page.build(root: Frame, s: any, ctx: any)
	local stall = UI.plate(root, "wood", UDim2.fromOffset(1340, 478), UDim2.fromOffset(0, 62))
	stall.ZIndex = 1
	local cloth = UI.group(root, UDim2.fromOffset(1388, 128), UDim2.fromOffset(670, -14), V2(0.5, 0))
	cloth.ZIndex = 6
	Goods.awning(cloth)
	local sign = UI.plate(root, "tag", UDim2.fromOffset(420, 58), UDim2.fromOffset(670, 82), V2(0.5, 0))
	sign.ZIndex = 7
	local label = UI.label(sign, "", 28, P.Molten, { size = UDim2.new(1, 0, 1, -2), z = 3 })
	clock = { label = label, until_ = os.clock() + s.merchant.secs }
	Page.tick(s)
	local items = {}
	for i, it in s.merchant.stock do
		local c =
			UI.plate(root, "iron", UDim2.fromOffset(404, 366), UDim2.fromOffset(670 + (i - 2) * 428, 340), V2(0.5, 0.5))
		c.ZIndex = 3
		table.insert(items, c)
		local glow = UI.group(c, UDim2.fromOffset(330, 330), UDim2.fromOffset(202, 134), V2(0.5, 0.5))
		Goods.glow(glow, Goods.OreColor[it.id] or P.Ember, if it.owned then 0.2 else 0.55)
		local art = UI.group(c, UDim2.fromOffset(260, 186), UDim2.fromOffset(202, 118), V2(0.5, 0.5))
		art.ZIndex = 2
		show(art, it, s)
		UI.label(
			c,
			it.name,
			32,
			P.Bone,
			{ size = UDim2.new(1, 0, 0, 38), pos = UDim2.fromOffset(0, 206), z = 3, outline = 3 }
		)
		UI.label(c, WHAT[it.kind] or "", 22, P.BoneDim, {
			face = "text",
			size = UDim2.new(1, -20, 0, 28),
			pos = UDim2.fromOffset(10, 242),
			z = 3,
		})
		if it.owned then
			local t = UI.plate(c, "teal", UDim2.fromOffset(300, 66), UDim2.new(0.5, 0, 1, -16), V2(0.5, 1))
			t.ZIndex = 3
			UI.icon(t, "check-large", 26, P.Bone, UDim2.fromOffset(100, 32)).ZIndex = 3
			UI.label(t, "Yours", 28, P.Bone, { size = UDim2.new(1, 24, 1, -2), z = 3 })
		else
			local ok = s.scrap >= it.price
			local b = UI.hot(c, UI.fmt(it.price), UDim2.fromOffset(300, 74), function()
				Net.send("buy", { id = it.id })
				UI.sparks(UI.center(art), 18, 1)
			end, { px = 36, pos = UDim2.new(0.5, 0, 1, -12), anchor = V2(0.5, 1) })
			b.root.Name = "Buy" .. i
			UI.nut(b.root, 38, UDim2.new(0, 48, 0.5, -2)).ZIndex = 5
			b.setEnabled(ok)
			if not ok then
				b.setText(UI.fmt(it.price - s.scrap) .. " short")
				b.label.TextSize = 28
			end
		end
	end
	if ctx.fresh then
		cloth.Position = UDim2.fromOffset(670, -90)
		Motion.spring(cloth, { Position = UDim2.fromOffset(670, -14) }, 3, 0.45)
		Motion.stagger(items, 0.07, function(c: Frame)
			Motion.enter(c, 0.8, 3.6, 0.55)
		end)
	end
end

return Page
