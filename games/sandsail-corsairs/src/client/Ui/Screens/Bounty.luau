--!strict
-- Wanted: the week's bounty as a poster, the season as a track, the streak as stamps.
local Client = script.Parent.Parent.Parent
local Theme = require(Client.Theme)
local Page = require(script.Parent.Parent.Page)
local C = Theme.C

local Bounty: Page.Screen = {
	title = "Wanted",
	color = C.saffron,
	sig = function(s: any): string
		return `{s.bounty.progress}/{s.bounty.claimed}/{s.seasonPoints}/{s.streak}/{s.stats.voyages}`
	end,
	build = function(body: Frame, state: any, ctx: Page.Ctx)
		local b = state.bounty
		local poster = Theme.panel(body, "card1", C.sun, {
			Size = UDim2.fromOffset(470, 610),
			Rotation = -1.4,
		})
		Theme.tone(poster, C.dune, 0.3, {
			Size = UDim2.new(1, -22, 0.7, 0),
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 9, 1, -16),
		})
		Theme.text(poster, "WANTED", 78, C.ink, {
			FontFace = Theme.Display,
			Position = UDim2.fromOffset(0, 14),
			Size = UDim2.new(1, -6, 0, 86),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		local face = Page.picture(poster, C.plum, {
			Position = UDim2.fromOffset(92, 108),
			Size = UDim2.fromOffset(280, 236),
		})
		Theme.tone(face, C.coral, 0.1)
		Theme.icon(face, "skull", 180, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		Theme.text(poster, b.text, 32, C.ink, {
			FontFace = Theme.Display,
			Position = UDim2.fromOffset(24, 358),
			Size = UDim2.new(1, -54, 0, 72),
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		Page.gauge(poster, b.progress / math.max(1, b.goal), C.coral, 396, 34, { Position = UDim2.fromOffset(34, 442) })
		Theme.text(poster, `{b.progress} of {b.goal}`, 24, C.ink, {
			FontFace = Theme.Display,
			Position = UDim2.fromOffset(34, 442),
			Size = UDim2.fromOffset(396, 32),
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 6,
		})
		Theme.text(poster, "Reward", 20, C.plum, {
			Position = UDim2.fromOffset(0, 492),
			Size = UDim2.new(1, -6, 0, 26),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		Theme.text(poster, b.reward, 34, C.ink, {
			FontFace = Theme.Display,
			Position = UDim2.fromOffset(0, 518),
			Size = UDim2.new(1, -6, 0, 44),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		if b.claimed then
			Page.stamp(poster, "Paid", C.coral, { Position = UDim2.fromOffset(290, 280) }, ctx.fresh)
		end
		-- season track
		local track = Theme.panel(body, "card2", C.cream, {
			Position = UDim2.fromOffset(504, 0),
			Size = UDim2.fromOffset(788, 196),
		})
		Page.caption(track, "Season standing", 26, { Position = UDim2.fromOffset(16, -12) }, C.sky)
		Theme.text(track, Theme.number(state.seasonPoints or 0), 60, C.ink, {
			FontFace = Theme.Display,
			Position = UDim2.fromOffset(28, 42),
			Size = UDim2.fromOffset(300, 66),
		})
		Theme.text(track, `points on day {state.events.seasonDay or 1} of 28`, 22, C.plum, {
			Position = UDim2.fromOffset(28, 108),
			Size = UDim2.fromOffset(330, 28),
		})
		Page.pips(track, state.events.seasonDay or 1, 28, C.sky, 726, { Position = UDim2.fromOffset(28, 146) })
		-- streak
		local streak = Theme.panel(body, "card1", C.cream, {
			Position = UDim2.fromOffset(504, 212),
			Size = UDim2.fromOffset(788, 190),
		})
		Page.caption(streak, "Days ashore", 26, { Position = UDim2.fromOffset(16, -12) }, C.coral)
		local n = if typeof(state.streak) == "table" then state.streak.count or 1 else (state.streak or 1)
		for i = 1, 7 do
			local on = i <= (n - 1) % 7 + 1 and n > 0
			local d = Theme.panel(streak, "disc", if on then C.saffron else C.paper, {
				Position = UDim2.fromOffset(28 + (i - 1) * 104, 36),
				Size = UDim2.fromOffset(94, 94),
			})
			if on then
				Theme.icon(
					d,
					"star",
					62,
					{ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.47, 0.46) }
				)
			else
				Theme.text(d, tostring(i), 34, C.mute, {
					FontFace = Theme.Display,
					Size = UDim2.fromScale(0.94, 0.94),
					TextXAlignment = Enum.TextXAlignment.Center,
				})
			end
		end
		Theme.text(streak, "Every 7th day ashore pays a Mirage Charm.", 20, C.plum, {
			Position = UDim2.fromOffset(28, 138),
			Size = UDim2.fromOffset(700, 26),
		})
		-- career numbers
		local st = state.stats or {}
		local cells = {
			{ "walker", st.voyages or 0, "voyages" },
			{ "beacon", st.extractions or 0, "safe returns" },
			{ "skull", st.raidersSunk or 0, "walkers felled" },
		}
		for i, c in cells do
			local f = Theme.panel(body, "card2", C.paper, {
				Position = UDim2.fromOffset(504 + (i - 1) * 266, 418),
				Size = UDim2.fromOffset(256, 192),
			})
			Theme.icon(f, c[1] :: string, 76, { Position = UDim2.fromOffset(20, 18) })
			Theme.text(f, Theme.number(c[2] :: number), 54, C.ink, {
				FontFace = Theme.Display,
				Position = UDim2.fromOffset(108, 20),
				Size = UDim2.fromOffset(130, 72),
			})
			Theme.text(f, c[3] :: string, 22, C.plum, {
				Position = UDim2.fromOffset(22, 116),
				Size = UDim2.new(1, -40, 0, 34),
			})
		end
		return nil
	end,
}
return Bounty
