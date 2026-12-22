--!strict
-- Channel 4: the sewing room. Start a costume, come back when it is done.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Client = script.Parent.Parent
local Icons = require(Client.Kit.Icons)
local Kit = require(script.Parent.Kit)
local P = require(Client.Palette)
local Ui = require(Client.Ui)
local Config = require(ReplicatedStorage.Shared.Config)
local new, label = Ui.new, Ui.label
local off = UDim2.fromOffset

local function done(p: any, ctx: Kit.Context): number
	local n = 0
	for _, j in p.workshop or {} do
		if (j.readyAt or 0) <= ctx.now() then
			n += 1
		end
	end
	return n
end

local Workshop: Kit.Channel = {
	id = "workshop",
	name = "Workshop",
	title = "Workshop",
	line = "The sewing room works while you sleep",
	icon = "hammer-code",
	color = P.Teal,
	news = function(p, ctx)
		return done(p, ctx) > 0
	end,
	sign = function(p, ctx)
		return `{#(p.workshop or {})}{p.workshopSlots}{done(p, ctx)}{p.coins}`
	end,
	draw = function(host, p, ctx)
		local jobs = p.workshop or {}
		local full = #jobs >= (p.workshopSlots or 1)
		for i, id in { "Quick", "Overnight" } do
			local def = (Config.Workshop.Jobs :: any)[id]
			local night = id == "Overnight"
			local c = Kit.card(host, off(388, 232), off((i - 1) * 404, 0), if night then P.ChocolateDark else nil)
			local ink = if night then P.Cream else P.ChocolateDark
			local disc: Frame = new("Frame", c, {
				Position = off(20, 20),
				Size = off(96, 96),
				BackgroundColor3 = if night then P.Mustard else P.Tomato,
				Corner = 48,
				Stroke = { if night then P.Cream else P.ChocolateDark, 4 },
			})
			Icons.make(
				disc,
				if night then "moon-with-stars" else "lightning-bolt",
				52,
				if night then P.ChocolateDark else P.Cream
			).Size =
				UDim2.fromScale(1, 1)
			label(c, def.name, 27, ink, { font = Ui.Strong, pos = off(132, 20), size = off(244, 34), align = "left" })
			label(
				c,
				Ui.clock(def.seconds):gsub(" 0m", ""),
				34,
				if night then P.Mustard else P.TomatoDark,
				{ font = Ui.Wide, pos = off(132, 54), size = off(240, 40), align = "left" }
			)
			label(
				c,
				if night then "Three times the luck" else "Back before your coffee's cold",
				19,
				ink,
				{ font = Ui.Body, pos = off(132, 94), size = off(248, 26), align = "left" }
			)
			local b = Ui.button(c, {
				name = "Start" .. id,
				text = "START",
				coins = def.cost,
				color = if night then P.Tomato else P.Teal,
				size = off(348, 64),
				pos = off(20, 146),
				px = 25,
				on = function()
					ctx.send("workshopStart", { job = id })
				end,
			})
			b.enable(not full and p.coins >= def.cost)
		end
		label(
			host,
			`{#jobs} of {p.workshopSlots} sewing tables busy`,
			22,
			P.Cream,
			{ font = Ui.Strong, pos = off(4, 246), size = off(500, 30), align = "left" }
		)
		for i = 1, 2 do
			local j = jobs[i]
			local locked = i > (p.workshopSlots or 1)
			local c = Kit.card(
				host,
				off(388, 208),
				off((i - 1) * 404, 286),
				if locked then P.TealDark elseif j then nil else P.CreamDark
			)
			if locked then
				Icons.make(c, "lock-closed", 44, P.Cream).Size = UDim2.fromScale(1, 0.72)
				label(
					c,
					"Second table opens at level 7",
					21,
					P.Cream,
					{ font = Ui.Strong, pos = UDim2.fromScale(0, 0.62), size = UDim2.new(1, 0, 0, 30) }
				)
			elseif not j then
				Icons.make(c, "clothes-hanger", 52, P.dark(P.CreamDark, 0.7)).Size = UDim2.fromScale(1, 0.72)
				label(
					c,
					"This table is free",
					22,
					P.Chocolate,
					{ font = Ui.Strong, pos = UDim2.fromScale(0, 0.62), size = UDim2.new(1, 0, 0, 30) }
				)
			else
				local total = (Config.Workshop.Jobs :: any)[j.job].seconds
				label(
					c,
					j.name,
					24,
					P.ChocolateDark,
					{ font = Ui.Strong, pos = off(20, 14), size = off(340, 32), align = "left" }
				)
				local t = label(
					c,
					"",
					42,
					P.TomatoDark,
					{ font = Ui.Wide, pos = off(20, 46), size = off(340, 50), align = "left" }
				)
				local bar = Ui.meter(c, { Position = off(20, 100), Size = off(348, 22) }, P.Teal, P.TealDark)
				local isDone = j.readyAt <= ctx.now()
				ctx.tick(function()
					local left = j.readyAt - ctx.now()
					t.Text = if left <= 0 then "All sewn up!" else Ui.clock(left)
					bar.set(1 - math.clamp(left / total, 0, 1), true)
				end)
				local b = Ui.button(c, {
					name = "Collect" .. i,
					text = if isDone then "UNWRAP IT" else "STILL SEWING",
					icon = if isDone then "gift-box" else "clock",
					color = P.Tomato,
					size = off(348, 58),
					pos = off(20, 134),
					px = 23,
					on = function()
						ctx.send("workshopCollect", {})
					end,
				})
				b.enable(isDone)
			end
		end
	end,
}
return Workshop
