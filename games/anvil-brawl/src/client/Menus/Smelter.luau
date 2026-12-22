--!strict
-- The smelter: three crucibles on a hot counter. Load ore, come back for the metal.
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

local Page = { id = "smelter", name = "Smelter", icon = "flame" }
local ORDER = {
	{ ore = "ember", mat = "magmasteel", from = "Beat Colossus or ask the caravan" },
	{ ore = "void", mat = "voidglass", from = "Beat a boss from day 4" },
	{ ore = "star", mat = "starsilver", from = "Beat a boss from day 7" },
}
local FIELD = {
	{ Color3.fromRGB(84, 28, 32), Color3.fromRGB(150, 52, 38), Color3.fromRGB(232, 118, 52) },
	{ Color3.fromRGB(46, 28, 80), Color3.fromRGB(82, 48, 128), Color3.fromRGB(150, 96, 214) },
	{ Color3.fromRGB(40, 58, 84), Color3.fromRGB(74, 104, 132), Color3.fromRGB(196, 214, 214) },
}
local live: { bar: any, label: TextLabel, total: number, until_: number }? = nil

function Page.key(s: any): string
	local t = { if s.smelt then s.smelt.ore else "-", #s.materials }
	for _, e in ORDER do
		table.insert(t, s.ores[e.ore] or 0)
	end
	for i, v in t do
		t[i] = tostring(v)
	end
	return table.concat(t :: any, "|")
end

function Page.tick(s: any)
	local l = live
	if not l or not l.label.Parent or not s.smelt then
		return
	end
	local left = math.max(0, l.until_ - os.clock())
	l.label.Text = if left > 0 then UI.fmtTime(left) .. " left" else "Pouring"
	l.bar.set(1 - left / l.total)
end

function Page.build(root: Frame, s: any, ctx: any)
	live = nil
	local cards = {}
	for i, e in ORDER do
		local def = Config.Ores[e.ore]
		local mat = Config.Materials[e.mat]
		local own = table.find(s.materials, e.mat) ~= nil
		local have = s.ores[e.ore] or 0
		local hot = s.smelt ~= nil and s.smelt.ore == e.ore
		local dim = have == 0 and not own and not hot
		local c =
			UI.plate(root, "iron", UDim2.fromOffset(430, 540), UDim2.fromOffset(215 + (i - 1) * 455, 270), V2(0.5, 0.5))
		table.insert(cards, c)
		-- what comes out
		UI.label(c, mat.name, 42, if dim then P.BoneDim else P.Bone, {
			size = UDim2.new(1, 0, 0, 48),
			pos = UDim2.fromOffset(0, 20),
			outline = 3,
			z = 4,
		})
		UI.label(
			c,
			"from " .. def.name,
			24,
			P.Molten,
			{ size = UDim2.new(1, 0, 0, 28), pos = UDim2.fromOffset(0, 68), z = 4 }
		)
		local field = UI.group(c, UDim2.fromOffset(382, 256), UDim2.fromOffset(215, 226), V2(0.5, 0.5))
		field.ZIndex = 2
		Goods.burst(field, e.ore, FIELD[i][1], FIELD[i][2], FIELD[i][3], 0.52)
		local glow = UI.group(c, UDim2.fromOffset(340, 250), UDim2.fromOffset(215, 226), V2(0.5, 0.5))
		glow.ZIndex = 2
		Goods.glow(glow, Goods.OreColor[e.ore], if hot then 0.95 elseif dim then 0.18 else 0.5)
		local art = UI.group(c, UDim2.fromOffset(300, 250), UDim2.fromOffset(215, 226), V2(0.5, 0.5))
		art.ZIndex = 3
		if own then
			Stage.show(
				art,
				Goods.ingots(WeaponArt.metal({ material = e.mat } :: any)),
				{ yaw = 32, pitch = 20, zoom = 1.3, spin = 18 }
			)
		else
			Stage.show(art, Goods.ore(Goods.OreColor[e.ore]), {
				yaw = 20,
				pitch = 14,
				zoom = 1.35,
				spin = if hot then 40 else 14,
				tint = if dim then Color3.fromRGB(150, 138, 164) else nil,
			})
			if have > 0 then
				local tag = UI.plate(c, "tag", UDim2.fromOffset(84, 48), UDim2.fromOffset(330, 116))
				tag.ZIndex = 5
				UI.label(tag, "x" .. have, 28, P.Bone, { size = UDim2.new(1, 0, 1, -2), z = 3 })
			end
		end
		local foot = UI.group(c, UDim2.new(1, -48, 0, 150), UDim2.new(0, 24, 1, -168))
		foot.ZIndex = 4
		if own then
			UI.icon(foot, "check-large", 36, P.Teal, UDim2.new(0.5, 0, 0, 30))
			UI.label(
				foot,
				"Ready on every weapon",
				26,
				P.Bone,
				{ size = UDim2.new(1, 0, 0, 32), pos = UDim2.fromOffset(0, 58) }
			)
			UI.label(foot, "Pick it at the rack", 22, P.BoneDim, {
				face = "text",
				size = UDim2.new(1, 0, 0, 28),
				pos = UDim2.fromOffset(0, 94),
			})
		elseif hot then
			local label =
				UI.label(foot, "", 36, P.Molten, { size = UDim2.new(1, 0, 0, 44), pos = UDim2.fromOffset(0, 8) })
			local bar = UI.heatBar(foot, UDim2.new(1, 0, 0, 34), UDim2.fromOffset(0, 60), nil, "heat")
			UI.label(foot, "It keeps melting while you are away", 22, P.Bone, {
				face = "text",
				size = UDim2.new(1, 0, 0, 28),
				pos = UDim2.fromOffset(0, 104),
			})
			live = { bar = bar, label = label, total = def.smeltHours * 3600, until_ = os.clock() + s.smelt.left }
		else
			local hours = math.floor(def.smeltHours + 0.5)
			UI.label(
				foot,
				if have > 0 then hours .. " hours in the fire" else e.from,
				24,
				if have > 0 then P.Bone else P.BoneDim,
				{ face = "text", size = UDim2.new(1, 0, 0, 32), pos = UDim2.fromOffset(0, 14) }
			)
			local b = UI.hot(foot, if s.smelt then "Fire is busy" else "Melt it", UDim2.new(1, 0, 0, 84), function()
				Net.send("smelt", { ore = e.ore })
			end, { px = 34, icon = "flame", pos = UDim2.fromOffset(0, 58) })
			b.root.Name = "Melt_" .. e.ore
			b.setEnabled(have > 0 and s.smelt == nil)
			if have == 0 then
				b.setText("No ore yet")
			end
		end
	end
	Page.tick(s)
	if ctx.fresh then
		Motion.stagger(cards, 0.06, function(c: Frame)
			Motion.enter(c, 0.86, 3.6, 0.6)
		end)
	end
end

return Page
