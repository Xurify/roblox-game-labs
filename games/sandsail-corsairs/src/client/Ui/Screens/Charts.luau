--!strict
-- Charts: three painted destinations. Pick one and go.
local Client = script.Parent.Parent.Parent
local Theme = require(Client.Theme)
local Page = require(script.Parent.Parent.Page)
local C = Theme.C

local Charts: Page.Screen = {
	title = "Where to?",
	color = C.skyDeep,
	sig = function(s: any): string
		local t = {}
		for _, x in s.sectors do
			table.insert(t, tostring(x.ok) .. tostring(x.reason))
		end
		return table.concat(t, "|") .. tostring(s.voyage ~= nil)
	end,
	build = function(body: Frame, state: any, ctx: Page.Ctx)
		local colors = { shallows = C.saffron, glassreach = C.sky, deep = C.coral } :: { [string]: Color3 }
		for i, s in state.sectors do
			local x = (i - 1) * 434
			local go = function()
				if s.ok then
					ctx.send("sail", s.id)
				end
			end
			local inside = Page.door(body, "Sector_" .. s.id, C.dune, {
				Position = UDim2.fromOffset(x, if i == 2 then 26 else 0),
				Size = UDim2.fromOffset(416, 582),
			}, go)
			Page.landscape(inside, s.id, {
				Size = UDim2.new(1, 0, 0, 372),
				ImageColor3 = if s.ok then C.white else C.mute,
			})
			Page.caption(inside, s.name, 32, { Position = UDim2.fromOffset(14, 14), Rotation = -1.5 })
			local foot = Theme.frame(inside, {
				Position = UDim2.fromOffset(0, 366),
				Size = UDim2.new(1, 0, 1, -366),
				BackgroundTransparency = 0,
				BackgroundColor3 = C.cream,
				ZIndex = 3,
			})
			Theme.frame(foot, {
				Size = UDim2.new(1, 0, 0, 5),
				BackgroundTransparency = 0,
				BackgroundColor3 = C.ink,
				ZIndex = 4,
			})
			Theme.text(foot, s.blurb, 22, C.ink, {
				Position = UDim2.fromOffset(20, 16),
				Size = UDim2.new(1, -40, 0, 84),
				TextWrapped = true,
				TextYAlignment = Enum.TextYAlignment.Top,
				ZIndex = 4,
			})
			if s.ok then
				Theme.button(foot, {
					plate = "card1",
					color = colors[s.id] or C.saffron,
					size = UDim2.new(1, -36, 0, 80),
					text = "Set sail",
					textSize = 36,
					sound = "ui_stamp",
					props = { Name = "Sail_" .. s.id, Position = UDim2.fromOffset(18, 112), ZIndex = 5 },
				}, go)
				if s.gearCap and s.gearCap < 50 then
					Page.stamp(inside, "Rookie waters", C.cream, { Position = UDim2.fromOffset(150, 292) }, ctx.fresh)
				end
			else
				Theme.icon(inside, "lock", 120, {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(203, 200),
					ZIndex = 5,
				})
				local lock = Theme.panel(foot, "box2", C.paper, {
					Position = UDim2.fromOffset(18, 112),
					Size = UDim2.new(1, -36, 0, 74),
					ZIndex = 5,
				})
				Theme.text(lock, tostring(s.reason or "Locked"), 21, C.ink, {
					Size = UDim2.new(1, -28, 1, 0),
					Position = UDim2.fromOffset(14, 0),
					TextXAlignment = Enum.TextXAlignment.Center,
					TextWrapped = true,
					ZIndex = 6,
				})
			end
		end
		return nil
	end,
}
return Charts
