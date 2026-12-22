--!strict
-- Channel 1: the player's own billing, the next unlock and the next show.
local Client = script.Parent.Parent
local Players = game:GetService("Players")
local Cast = require(Client.Cast.Cast)
local Booth = require(Client.Booth)
local Hud = require(Client.Hud)
local Icons = require(Client.Kit.Icons)
local Kit = require(script.Parent.Kit)
local P = require(Client.Palette)
local Ui = require(Client.Ui)
local new, label = Ui.new, Ui.label
local off = UDim2.fromOffset

local function worn(p: any): (string, string?)
	for _, it in p.inventory or {} do
		if it.uid == p.equipped then
			return it.outfit, it.mutation
		end
	end
	return "Contestant", nil
end

local Tonight: Kit.Channel = {
	id = "tonight",
	name = "Tonight",
	title = "Tonight",
	line = "Live from the backlot",
	icon = "computer-monitor",
	color = P.Teal,
	sign = function(p)
		return `{p.level}{p.xp}{p.equipped}{p.freeCrates}{p.encoreCrates}{p.matches}{p.kills}{p.wins}{#(p.emotes or {})}{Players.LocalPlayer:GetAttribute(
			"SitOut"
		)}`
	end,
	draw = function(host, p, ctx)
		local me = Players.LocalPlayer
		-- the star of the show
		local star = Kit.card(host, off(300, 498))
		local stage = Kit.backdrop(star, P.Tomato, UDim2.new(1, -16, 0, 344), off(8, 8))
		new("Frame", stage, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, 34),
			Size = off(236, 74),
			BackgroundColor3 = P.Mustard,
			Corner = 37,
			ZIndex = 1,
		})
		local outfit, mutation = worn(p)
		local look = if me.Character and Cast.lookOf(me.Character)
			then Cast.lookOf(me.Character) :: Cast.Look
			else Cast.look(outfit, mutation, 4)
		Booth.show(stage, look, { dance = 1 + p.level % 4, zoom = 1.06 }).ZIndex = 3
		label(
			star,
			string.upper(me.DisplayName),
			26,
			P.ChocolateDark,
			{ font = Ui.Display, pos = off(12, 362), size = UDim2.new(1, -24, 0, 32) }
		)
		for i, s in
			{
				{ "computer-monitor", "episodes", p.matches },
				{ "party-cracker", "knockouts", p.kills },
				{ "trophy", "wins", p.wins },
			}
		do
			local x = 8 + (i - 1) * 95
			label(
				star,
				Ui.commas(s[3] :: any),
				30,
				P.TomatoDark,
				{ font = Ui.Wide, pos = off(x, 402), size = off(94, 36) }
			)
			label(star, s[2] :: any, 17, P.Chocolate, { font = Ui.Strong, pos = off(x, 438), size = off(94, 22) })
		end
		Ui.stripes(star, Ui.Four, { Position = UDim2.new(0, 3, 1, -23), Size = UDim2.new(1, -6, 0, 12) })

		-- next show
		local w = UDim2.new(1, -318, 0, 176)
		local nextUp = Kit.card(host, w, off(318, 0), P.ChocolateDark)
		local head = label(
			nextUp,
			"NEXT SHOW",
			22,
			P.Mustard,
			{ font = Ui.Display, pos = off(22, 16), size = off(300, 28), align = "left" }
		)
		local time = label(
			nextUp,
			"0:00",
			66,
			P.Cream,
			{ font = Ui.Wide, pos = off(20, 44), size = off(250, 72), align = "left" }
		)
		local where = label(
			nextUp,
			"",
			21,
			P.CreamDark,
			{ font = Ui.Strong, pos = off(22, 124), size = off(330, 28), align = "left" }
		)
		ctx.tick(function()
			local m = Hud.match()
			local live = m.phase == "live"
			head.Text = if live then "ON AIR NOW" else "NEXT SHOW"
			time.Text = Ui.clock(if live then m.matchSeconds or 0 else math.ceil(m.timeLeft or 0))
			where.Text = if live
				then `{m.alive or 0} still standing at {m.arena or "the backlot"}`
				else `At {m.arena or "the backlot"}, ten contestants`
		end)
		local out = me:GetAttribute("SitOut") == true
		Ui.button(nextUp, {
			name = "SitOut",
			text = if out then "PUT ME IN" else "SIT OUT",
			icon = if out then "play-large" else "eye",
			color = if out then P.Tomato else P.Teal,
			size = off(176, 62),
			pos = UDim2.new(1, -194, 1, -80),
			px = 22,
			on = function()
				ctx.send("sitOut", { on = not out })
				task.wait(0.25)
				ctx.redraw()
			end,
		})

		-- next unlock
		local unlock = Kit.card(host, UDim2.new(1, -318, 0, 152), off(318, 190))
		local disc: Frame = new("Frame", unlock, {
			Position = off(18, 24),
			Size = off(100, 100),
			BackgroundColor3 = P.Mustard,
			Corner = 50,
			Stroke = { P.ChocolateDark, 4 },
		})
		label(disc, tostring(p.level), 46, P.ChocolateDark, { font = Ui.Wide })
		label(
			unlock,
			if p.nextUnlockLabel then p.nextUnlockLabel else "Encore crate every level",
			25,
			P.ChocolateDark,
			{ font = Ui.Strong, pos = off(136, 20), size = UDim2.new(1, -150, 0, 32), align = "left" }
		)
		local bar =
			Ui.meter(unlock, { Position = off(138, 60), Size = UDim2.new(1, -160, 0, 28) }, P.Tomato, P.TomatoDark)
		bar.set(p.unlockProgress or 0, true)
		label(
			unlock,
			`Unlocks at level {p.nextUnlockLevel or p.level + 1}`,
			19,
			P.Chocolate,
			{ font = Ui.Strong, pos = off(138, 98), size = UDim2.new(1, -160, 0, 26), align = "left" }
		)

		-- crate waiting, or what to do about it
		local free = (p.freeCrates or 0) + (p.encoreCrates or 0)
		local gift =
			Kit.card(host, UDim2.new(1, -318, 0, 142), off(318, 356), if free > 0 then P.Mustard else Kit.Paper)
		local art: Frame =
			new("Frame", gift, { Position = off(10, 6), Size = off(150, 130), BackgroundTransparency = 1 })
		Hud.prop(art, "Loot", { yaw = 30, pitch = 18, zoom = 1.1 })
		label(
			gift,
			if free > 0
				then (if free == 1 then "A prize trunk is waiting" else `{free} prize trunks are waiting`)
				else "Play an episode to earn coins",
			24,
			P.ChocolateDark,
			{ font = Ui.Strong, pos = off(170, 16), size = UDim2.new(1, -180, 0, 32), align = "left" }
		)
		Ui.button(gift, {
			name = "OpenTrunk",
			text = if free > 0 then "OPEN IT" else "VISIT WARDROBE",
			icon = if free > 0 then "gift-box" else "clothes-hanger",
			color = P.Tomato,
			size = off(if free > 0 then 190 else 256, 58),
			pos = off(170, 62),
			px = 22,
			on = function()
				if free > 0 then
					ctx.send("openCrate", { kind = if (p.freeCrates or 0) > 0 then "Free" else "Encore" })
				else
					ctx.go("wardrobe")
				end
			end,
		})
		local _ = Icons
	end,
}
return Tonight
