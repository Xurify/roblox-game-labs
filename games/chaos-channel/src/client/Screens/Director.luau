--!strict
-- Channel 5: book the director's chair, pick two tricks and the stage lights.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Client = script.Parent.Parent
local Icons = require(Client.Kit.Icons)
local Kit = require(script.Parent.Kit)
local Motion = require(Client.Kit.Motion)
local P = require(Client.Palette)
local Ui = require(Client.Ui)
local Config = require(ReplicatedStorage.Shared.Config)
local new, label = Ui.new, Ui.label
local off = UDim2.fromOffset

local Director: Kit.Channel = {
	id = "director",
	name = "Director",
	title = "Director",
	line = "Run the next episode from above",
	icon = "megaphone",
	color = P.ChocolateDark,
	sign = function(p)
		local s = `{p.tokens}{p.directorQueue}{p.equippedTheme}{#p.themes}{p.accountDay}`
		for _, k in p.perks do
			s ..= tostring(k.unlocked) .. tostring(k.equipped)
		end
		return s
	end,
	draw = function(host, p, ctx)
		local book = Kit.card(host, UDim2.new(1, 0, 0, 158), nil, P.Tomato)
		local disc: Frame = new("Frame", book, {
			Position = off(22, 24),
			Size = off(110, 110),
			BackgroundColor3 = P.Cream,
			Corner = 55,
			Stroke = { P.ChocolateDark, 4 },
		})
		Icons.make(disc, "megaphone", 64, P.TomatoDark).Size = UDim2.fromScale(1, 1)
		label(
			book,
			"You drop the disasters",
			32,
			P.Cream,
			{ font = Ui.Display, pos = off(152, 26), size = off(400, 40), align = "left" }
		)
		label(
			book,
			"Meteors, giants, sudden death. Nine contestants, one of you.",
			20,
			P.Cream,
			{ font = Ui.Strong, pos = off(152, 68), size = off(370, 56), align = "left", valign = "top", wrap = true }
		)
		local queued = p.directorQueue ~= nil
		local cost = Config.Director.TokenCost
		local b = Ui.button(book, {
			name = "TakeChair",
			text = if queued then `LEAVE LINE  {p.directorQueue}` else `TAKE THE CHAIR  {cost}`,
			icon = "frame-video-camera",
			color = P.Mustard,
			ink = P.ChocolateDark,
			size = off(254, 72),
			pos = UDim2.new(1, -272, 0, 44),
			px = 21,
			on = function()
				ctx.send("directorQueue", { leave = queued })
			end,
		})
		b.enable(queued or p.tokens >= cost)

		label(
			host,
			"Tricks up your sleeve",
			22,
			P.Cream,
			{ font = Ui.Strong, pos = off(4, 168), size = off(400, 30), align = "left" }
		)
		for i, k in p.perks or {} do
			local c: TextButton = Kit.card(
				host,
				off(256, 170),
				off((i - 1) * 268, 204),
				if not k.unlocked then P.Chocolate elseif k.equipped then P.Mustard else nil,
				"TextButton"
			)
			c.Name = "Perk" .. k.id
			local ink = if k.unlocked then P.ChocolateDark else P.CreamDark
			label(c, k.name, 23, ink, { font = Ui.Strong, pos = off(16, 12), size = off(180, 30), align = "left" })
			Icons.make(
				c,
				if not k.unlocked then "lock-closed" elseif k.equipped then "check-large" else "plus-large",
				24,
				ink
			).Position =
				off(214, 14)
			label(
				c,
				k.desc,
				18,
				ink,
				{ pos = off(16, 46), size = off(226, 82), align = "left", valign = "top", wrap = true }
			)
			label(
				c,
				if not k.unlocked
					then `Opens on day {k.unlockDay}`
					elseif k.equipped then "In your sleeve"
					else "Press to pack it",
				18,
				ink,
				{ font = Ui.Strong, pos = off(16, 134), size = off(226, 26), align = "left" }
			)
			Motion.button(c, { hover = 1.03 })
			c.Activated:Connect(function()
				if k.unlocked then
					ctx.send("perk", { id = k.id })
				else
					Motion.impulse(c, "Rotation", 40, 8, 0.3)
				end
			end)
		end

		label(
			host,
			"Stage lights",
			22,
			P.Cream,
			{ font = Ui.Strong, pos = off(4, 382), size = off(400, 30), align = "left" }
		)
		local own: { [string]: boolean } = {}
		for _, id in p.themes or {} do
			own[id] = true
		end
		for i, id in { "Default", "SunsetGala", "NeonNoir", "ToxicTelethon", "Spotlight" } do
			local def = (Config.Themes :: any)[id]
			local col = Color3.new(def.color[1], def.color[2], def.color[3])
			local on = p.equippedTheme == id
			local c: TextButton = new("TextButton", host, {
				Name = "Theme" .. id,
				Position = off((i - 1) * 160, 416),
				Size = off(152, 82),
				BackgroundTransparency = 0,
				BackgroundColor3 = if own[id] then col else P.Chocolate,
				Corner = 14,
				Stroke = { if on then P.Cream else P.Ink, if on then 5 else 3 },
			})
			Ui.wash(c, 1, 0.75)
			label(
				c,
				def.name,
				18,
				if own[id] then P.ChocolateDark else P.CreamDark,
				{ font = Ui.Strong, pos = off(8, 40), size = off(136, 40), wrap = true, line = 0.86 }
			)
			Icons.make(
				c,
				if on then "check-large" elseif own[id] then "sun" else "lock-closed",
				26,
				if own[id] then P.ChocolateDark else P.CreamDark
			).Size =
				UDim2.new(1, 0, 0, 46)
			Motion.button(c, { hover = 1.04 })
			c.Activated:Connect(function()
				if own[id] then
					ctx.send("theme", { id = id })
				else
					Motion.impulse(c, "Rotation", 40, 8, 0.3)
				end
			end)
		end
	end,
}
return Director
