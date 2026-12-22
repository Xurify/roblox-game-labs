--!strict
-- Channel 6: the ratings board. Weekly goals and the finale costume.
local Client = script.Parent.Parent
local Icons = require(Client.Kit.Icons)
local Kit = require(script.Parent.Kit)
local P = require(Client.Palette)
local Ui = require(Client.Ui)
local new, label = Ui.new, Ui.label
local off = UDim2.fromOffset

local TEXT = {
	Kills = { "Bonk 25 contestants", "party-cracker" },
	Chests = { "Open 80 prize trunks", "gift-box" },
	Director = { "Direct 3 episodes", "megaphone" },
	TopThree = { "Reach the podium 8 times", "trophy" },
} :: { [string]: { string } }

local Weekly: Kit.Channel = {
	id = "weekly",
	name = "Ratings",
	title = "Ratings week",
	line = "Four goals, one finale costume",
	icon = "chart-three-vertical-bars",
	color = P.Mustard,
	news = function(p)
		local all = true
		for _, c in p.weekly.challenges do
			if c.progress >= c.goal and not c.claimed then
				return true
			end
			all = all and c.claimed == true
		end
		return all and not p.weekly.bonusClaimed
	end,
	sign = function(p)
		local s = `{p.weekly.week}{p.weekly.bonusClaimed}`
		for _, c in p.weekly.challenges do
			s ..= `{c.progress}{c.claimed}`
		end
		return s
	end,
	draw = function(host, p, ctx)
		local w = p.weekly
		local claimed = 0
		for i, c in w.challenges or {} do
			local t = TEXT[c.id] or { c.label, "star" }
			local done = c.progress >= c.goal
			if c.claimed then
				claimed += 1
			end
			local card = Kit.card(host, off(500, 114), off(0, (i - 1) * 128))
			local disc: Frame = new("Frame", card, {
				Position = off(14, 17),
				Size = off(80, 80),
				BackgroundColor3 = if c.claimed then P.Teal else P.Tomato,
				Corner = 40,
				Stroke = { P.ChocolateDark, 3 },
			})
			Icons.make(disc, if c.claimed then "check-large" else t[2], 42, P.Cream).Size = UDim2.fromScale(1, 1)
			label(
				card,
				t[1],
				23,
				P.ChocolateDark,
				{ font = Ui.Strong, pos = off(108, 14), size = off(384, 32), align = "left" }
			)
			if done and not c.claimed then
				Ui.button(card, {
					name = "Claim" .. c.id,
					text = "COLLECT",
					icon = "circle-dollar-sign",
					color = P.Tomato,
					size = off(210, 54),
					pos = off(108, 50),
					px = 21,
					sound = "press",
					on = function()
						ctx.send("weeklyClaim", { id = c.id })
					end,
				})
			else
				local bar = Ui.meter(card, { Position = off(108, 60), Size = off(270, 26) }, P.Teal, P.TealDark)
				bar.set(c.progress / c.goal, true)
				label(
					card,
					`{math.min(c.progress, c.goal)}/{c.goal}`,
					23,
					P.ChocolateDark,
					{ font = Ui.Wide, pos = off(386, 56), size = off(104, 34), align = "right" }
				)
			end
		end
		local fin = Kit.card(host, off(280, 498), off(516, 0), P.ChocolateDark)
		label(
			fin,
			"FINALE PRIZE",
			27,
			P.Mustard,
			{ font = Ui.Display, pos = off(0, 14), size = UDim2.new(1, 0, 0, 34) }
		)
		local b = Kit.backdrop(fin, P.Tomato, off(240, 246), off(20, 54))
		Kit.wearer(b, "Magician", w.featured, { dance = 2, zoom = 1.08, dim = claimed < 4 }).ZIndex = 3
		local mut = if w.featured == "VoidForged" then "Void-Forged" else w.featured
		label(
			fin,
			`A {mut} costume`,
			23,
			P.Cream,
			{ font = Ui.Strong, pos = off(8, 306), size = UDim2.new(1, -16, 0, 30) }
		)
		for i = 1, 4 do
			local on = i <= claimed
			local star: Frame = new("Frame", fin, {
				Position = off(48 + (i - 1) * 48, 342),
				Size = off(40, 40),
				BackgroundColor3 = if on then P.Mustard else P.Chocolate,
				Corner = 20,
			})
			Icons.make(star, "star", 24, if on then P.ChocolateDark else P.CreamDark).Size = UDim2.fromScale(1, 1)
		end
		local btn = Ui.button(fin, {
			name = "Finale",
			text = if w.bonusClaimed then "COLLECTED" else "COLLECT",
			icon = "gift-box",
			color = P.Tomato,
			size = off(240, 60),
			pos = off(20, 394),
			px = 22,
			on = function()
				ctx.send("weeklyClaim", { id = "Bonus" })
			end,
		})
		btn.enable(claimed >= 4 and not w.bonusClaimed)
		local t =
			label(fin, "", 19, P.CreamDark, { font = Ui.Strong, pos = off(0, 462), size = UDim2.new(1, 0, 0, 28) })
		Kit.timer(ctx, t, w.endsAt or 0, "New goals in ")
	end,
}
return Weekly
