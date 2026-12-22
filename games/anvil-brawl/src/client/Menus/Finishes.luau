--!strict
-- Finishes and hooks. Looks and room only: nothing here makes a weapon hit harder.
local Client = script.Parent.Parent
local Kit = Client.Kit
local Motion = require(Kit.Motion)
local Stage = require(Kit.Stage)
local Crater = require(Client.Art.Crater)
local Net = require(Client.Net)
local UI = require(Client.UI)
local Goods = require(script.Parent.Goods)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config) :: any
local P = UI.P
local V2 = Vector2.new

local Page = { id = "store", name = "Finishes", icon = "paint-brush" }
local LINE = { gilded = "Hammered gold leaf", emberglow = "Lit from inside", voidshimmer = "Dark glass, violet edge" }

function Page.key(s: any): string
	local w = s.slots[s.equipped] or s.slots[1]
	return table.concat({ tostring(#s.skins), w.skin, w.name, tostring(s.equipped), tostring(s.slotCount) }, "|")
end

function Page.build(root: Frame, s: any, ctx: any)
	local w = s.slots[s.equipped] or s.slots[1]
	local parts = Goods.model(w.parts, s.board)
	local cards = {}
	for i, id in Config.Monetization.Skins do
		local def = Config.Skins[id]
		local own = table.find(s.skins, id) ~= nil
		local on = w.skin == id
		local c = UI.plate(
			root,
			"leather",
			UDim2.fromOffset(318, 540),
			UDim2.fromOffset(159 + (i - 1) * 340, 270),
			V2(0.5, 0.5)
		)
		table.insert(cards, c)
		local glow = UI.group(c, UDim2.fromOffset(330, 380), UDim2.fromOffset(159, 200), V2(0.5, 0.5))
		Goods.glow(glow, UI.rgb(def.color), 0.8)
		local art = UI.group(c, UDim2.fromOffset(290, 330), UDim2.fromOffset(159, 196), V2(0.5, 0.5))
		art.ZIndex = 2
		Goods.weapon(art, parts, { material = w.material, mutation = "none", skin = id }, { roll = -18, spin = 22 })
		UI.label(
			c,
			def.name,
			36,
			P.Bone,
			{ size = UDim2.new(1, 0, 0, 42), pos = UDim2.fromOffset(0, 366), z = 3, outline = 3 }
		)
		UI.label(
			c,
			LINE[id] or "",
			22,
			P.Bone,
			{ face = "text", size = UDim2.new(1, 0, 0, 28), pos = UDim2.fromOffset(0, 406), z = 3 }
		)
		if on then
			UI.cold(c, "Take it off", UDim2.fromOffset(262, 76), function()
				Net.send("skin", { slot = s.equipped, skin = "none" })
			end, { px = 28, pos = UDim2.new(0.5, 0, 1, -18), anchor = V2(0.5, 1) })
		elseif own then
			UI.hot(c, "Wear it", UDim2.fromOffset(262, 76), function()
				Net.send("skin", { slot = s.equipped, skin = id })
			end, { px = 32, pos = UDim2.new(0.5, 0, 1, -18), anchor = V2(0.5, 1) })
		else
			local b = UI.hot(c, tostring(75), UDim2.fromOffset(262, 76), function()
				Net.send("store", { product = id })
			end, { px = 34, icon = "robux", pos = UDim2.new(0.5, 0, 1, -18), anchor = V2(0.5, 1) })
			b.root.Name = "Get_" .. id
		end
	end
	local rack = UI.plate(root, "wood", UDim2.fromOffset(320, 540), UDim2.fromOffset(1180, 270), V2(0.5, 0.5))
	table.insert(cards, rack)
	local crate = Crater.template("chest")
	if crate then
		local art = UI.group(rack, UDim2.fromOffset(280, 260), UDim2.fromOffset(160, 176), V2(0.5, 0.5))
		art.ZIndex = 2
		Stage.show(art, crate, { yaw = 205, pitch = 12, zoom = 1.1 })
	end
	UI.label(
		rack,
		"Another hook",
		36,
		P.Bone,
		{ size = UDim2.new(1, 0, 0, 42), pos = UDim2.fromOffset(0, 366), z = 3, outline = 3 }
	)
	UI.label(rack, string.format("Room for %d of %d weapons", s.slotCount, Config.Slots.Max), 22, P.Bone, {
		face = "text",
		size = UDim2.new(1, 0, 0, 28),
		pos = UDim2.fromOffset(0, 406),
		z = 3,
		outline = 2,
	})
	local more = s.slotCount < Config.Slots.Max
	local b = UI.hot(rack, if more then "75" else "All hung", UDim2.fromOffset(262, 76), function()
		Net.send("store", { product = "slot" })
	end, {
		px = 34,
		icon = if more then "robux" else nil,
		pos = UDim2.new(0.5, 0, 1, -18),
		anchor = V2(0.5, 1),
	})
	b.root.Name = "GetHook"
	b.setEnabled(more)
	if ctx.fresh then
		Motion.stagger(cards, 0.06, function(c: Frame)
			Motion.enter(c, 0.84, 3.6, 0.55)
		end)
	end
end

return Page
