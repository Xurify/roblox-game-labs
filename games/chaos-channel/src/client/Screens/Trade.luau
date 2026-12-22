--!strict
-- Channel 8: the swap desk. Trade with Fennel any time, or with another player when both agree.
local Players = game:GetService("Players")
local Client = script.Parent.Parent
local Icons = require(Client.Kit.Icons)
local Kit = require(script.Parent.Kit)
local P = require(Client.Palette)
local Ui = require(Client.Ui)
local label = Ui.label
local off = UDim2.fromOffset

local picked: { string } = {}

local function others(): { Player }
	local out = {}
	for _, pl in Players:GetPlayers() do
		if pl ~= Players.LocalPlayer then
			table.insert(out, pl)
		end
	end
	return out
end

local function mine(parent: Instance, p: any, ctx: Kit.Context, size: UDim2, pos: UDim2, on: () -> ()): number
	local total = 0
	local rail = Kit.scroll(parent, size, pos, Vector2.new(112, 146), 10)
	for i, it in p.inventory or {} do
		local at = table.find(picked, it.uid)
		if at then
			total += it.value
		end
		Kit.outfit(rail, {
			outfit = it.outfit,
			mutation = it.mutation,
			label = it.label,
			rarity = it.rarity,
			order = i,
			picked = at ~= nil,
			worn = it.uid == p.equipped and at == nil,
		}, function()
			local j = table.find(picked, it.uid)
			if j then
				table.remove(picked, j)
			else
				table.insert(picked, it.uid)
			end
			on()
			ctx.redraw()
		end)
	end
	if #(p.inventory or {}) == 0 then
		label(
			rail,
			"Open a prize trunk first, then come back to swap.",
			20,
			P.ChocolateDark,
			{ font = Ui.Strong, wrap = true }
		)
	end
	return total
end

local Trade: Kit.Channel = {
	id = "trade",
	name = "Swap Desk",
	title = "Swap Desk",
	line = "Pick what you'd give up, then what you want",
	icon = "two-arrows-left-right",
	color = P.TealDark,
	sign = function(p, ctx)
		local t = ctx.trade
		return `{#p.inventory}{p.fennel.epoch}{#picked}{#others()}{t and t.open}{t and t.version}{t and t.myConfirmed}{t and t.theirConfirmed}`
	end,
	draw = function(host, p, ctx)
		-- forget picks that no longer exist
		for i = #picked, 1, -1 do
			local have = false
			for _, it in p.inventory do
				have = have or it.uid == picked[i]
			end
			if not have then
				table.remove(picked, i)
			end
		end
		local t = ctx.trade
		if t and t.open then
			local l = Kit.card(host, off(392, 416), nil, P.CreamDark)
			local r = Kit.card(host, off(392, 416), off(404, 0))
			label(
				l,
				"You give",
				23,
				P.ChocolateDark,
				{ font = Ui.Strong, pos = off(16, 6), size = off(200, 32), align = "left" }
			)
			label(
				r,
				`{t.partner} gives`,
				23,
				P.ChocolateDark,
				{ font = Ui.Strong, pos = off(16, 6), size = off(300, 32), align = "left" }
			)
			mine(l, p, ctx, off(384, 372), off(4, 40), function()
				ctx.send("tradeOffer", { uids = picked })
			end)
			local rail = Kit.scroll(r, off(384, 372), off(4, 40), Vector2.new(112, 146), 10)
			rail.Name = "Theirs"
			for i, it in t.theirs or {} do
				Kit.outfit(
					rail,
					{ outfit = it.outfit, mutation = it.mutation, label = it.label, rarity = it.rarity, order = i }
				)
			end
			if t.theirConfirmed then
				Icons.make(r, "check-large", 30, P.Teal).Position = off(346, 8)
			end
			local ok = Ui.button(host, {
				name = "TradeConfirm",
				text = if t.myConfirmed then "WAITING" else "SHAKE ON IT",
				icon = "check-large",
				color = P.Mustard,
				ink = P.ChocolateDark,
				size = off(392, 66),
				pos = off(0, 430),
				px = 25,
				on = function()
					ctx.send("tradeConfirm", { version = t.version or 0 })
				end,
			})
			ok.enable(not t.myConfirmed)
			Ui.button(host, {
				name = "TradeCancel",
				text = "WALK AWAY",
				icon = "x-small",
				color = P.Tomato,
				size = off(392, 66),
				pos = off(404, 430),
				px = 25,
				on = function()
					ctx.send("tradeCancel", {})
				end,
			})
			return
		end
		local l = Kit.card(host, off(392, 498), nil, P.CreamDark)
		label(
			l,
			"You give",
			23,
			P.ChocolateDark,
			{ font = Ui.Strong, pos = off(16, 6), size = off(200, 32), align = "left" }
		)
		local total = mine(l, p, ctx, off(384, 450), off(4, 42), function() end)
		label(
			l,
			`Worth {total}`,
			23,
			P.TomatoDark,
			{ font = Ui.Strong, pos = off(200, 6), size = off(176, 32), align = "right" }
		)
		label(
			host,
			"Fennel has",
			23,
			P.Cream,
			{ font = Ui.Strong, pos = off(406, -2), size = off(300, 30), align = "left" }
		)
		local people = others()
		for i, s in (p.fennel and p.fennel.stock) or {} do
			if i > 3 then
				break
			end
			local need = math.ceil((s.value or 10) * 0.9)
			local c = Kit.card(host, off(392, 112), off(404, 34 + (i - 1) * 124))
			local b = Kit.backdrop(c, P.dark(Ui.rarity(s.rarity), 0.92), off(92, 96), off(8, 8))
			Kit.wearer(b, s.outfit, s.mutation, { zoom = 1.9 }).ZIndex = 3
			label(
				c,
				s.label,
				22,
				P.ChocolateDark,
				{ font = Ui.Strong, pos = off(112, 10), size = off(270, 28), align = "left" }
			)
			label(
				c,
				`Wants {need}`,
				19,
				if total >= need then P.TealDark else P.TomatoDark,
				{ font = Ui.Strong, pos = off(112, 40), size = off(120, 56), align = "left" }
			)
			local btn = Ui.button(c, {
				name = "Swap" .. i,
				text = if s.bought then "GONE" else "SWAP",
				icon = "two-arrows-left-right",
				color = P.Tomato,
				size = off(140, 54),
				pos = off(238, 46),
				px = 21,
				on = function()
					ctx.send("fennelTrade", { slot = i, uids = picked })
					picked = {}
				end,
			})
			btn.enable(not s.bought and total >= need)
		end
		local pc = Kit.card(host, off(392, 90), off(404, 408), P.ChocolateDark)
		local pl = people[1]
		if pl then
			for i, other in people do
				if i <= 2 then
					Ui.button(pc, {
						name = "Invite" .. i,
						text = "CALL " .. string.upper(other.DisplayName),
						icon = "phone",
						color = P.Teal,
						size = UDim2.new(1 / math.min(#people, 2), -14, 0, 62),
						pos = UDim2.new((i - 1) / math.min(#people, 2), 7, 0, 14),
						px = 19,
						on = function()
							ctx.send("tradeInvite", { userId = other.UserId })
						end,
					})
				end
			end
		else
			Icons.make(pc, "phone", 34, P.Mustard).Position = off(20, 28)
			label(
				pc,
				"Friends in the studio show up here",
				20,
				P.Cream,
				{ font = Ui.Strong, pos = off(70, 0), size = off(310, 90), align = "left", wrap = true }
			)
		end
	end,
}
return Trade
