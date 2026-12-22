--!strict
-- Sail loft: every sail as a hanging bolt of striped cloth. Looks only, never power.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Client = script.Parent.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Theme = require(Client.Theme)
local Page = require(script.Parent.Parent.Page)
local Config = require(ReplicatedStorage.Shared.Config)
local C = Theme.C

local HOW = { [-1] = "Bounty reward", [-2] = "Voyage Pass", [-3] = "Merchant only" } :: { [number]: string }

local Wardrobe: Page.Screen = {
	title = "Sail Loft",
	color = C.sky,
	sig = function(s: any): string
		local t = { tostring(s.sail), tostring(s.bays), tostring(s.pass) }
		for _, c in Config.Cosmetics :: { any } do
			table.insert(t, tostring(s.cosmetics[c.id] == true) .. tostring(c.price <= s.scrap))
		end
		return table.concat(t, "|")
	end,
	build = function(body: Frame, state: any, ctx: Page.Ctx)
		for i, c in Config.Cosmetics :: { any } do
			local col, row = (i - 1) % 6, (i - 1) // 6
			local owned = c.price == 0 or state.cosmetics[c.id] == true
			local on = state.sail == c.id
			local cloth = Color3.fromRGB(c.color[1], c.color[2], c.color[3])
			local buyable = c.price > 0 and not owned
			local afford = c.price <= state.scrap
			local inside, door = Page.door(body, "Sail_" .. c.id, if on then C.saffron else C.paper, {
				Position = UDim2.fromOffset(col * 217, row * 226),
				Size = UDim2.fromOffset(204, 212),
			}, function()
				if owned or buyable then
					ctx.send("buyCosmetic", c.id)
				end
			end)
			-- a hanging sail: yard, striped cloth, two ropes
			if string.sub(c.id, 1, 4) == "sail" then
				for k = 0, 4 do
					local stripe = Theme.frame(inside, {
						Position = UDim2.fromOffset(32 + k * 26, 24),
						Size = UDim2.fromOffset(26, 92 + 12 * math.sin((k + 0.5) / 5 * math.pi)),
						BackgroundTransparency = if owned or buyable then 0 else 0.45,
						BackgroundColor3 = if k % 2 == 0 then cloth else cloth:Lerp(C.cream, 0.45),
						ZIndex = 2,
					})
					local u = Instance.new("UICorner")
					u.CornerRadius = UDim.new(0, 5)
					u.Parent = stripe
					Theme.stroke(stripe, 2.5)
				end
				Theme.panel(inside, "bar", C.dune, {
					Position = UDim2.fromOffset(18, 14),
					Size = UDim2.fromOffset(158, 18),
					ZIndex = 3,
				})
			else
				Theme.icon(inside, if c.id == "fig_bone" then "skull" else "beacon", 104, {
					Position = UDim2.fromOffset(45, 12),
					ZIndex = 3,
				})
			end
			local name = Theme.text(inside, (string.gsub(c.name, "^Pass: ", "")), 21, C.ink, {
				FontFace = Theme.Display,
				Position = UDim2.fromOffset(6, 134),
				Size = UDim2.new(1, -12, 0, 28),
				TextXAlignment = Enum.TextXAlignment.Center,
				ZIndex = 4,
			})
			Page.fit(name, 180, 21)
			if on then
				Page.stamp(
					inside,
					"Flying",
					C.coral,
					{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 52) },
					not ctx.fresh
				)
			end
			if buyable then
				Theme.icon(inside, "scrap", 30, { Position = UDim2.fromOffset(52, 162), ZIndex = 4 })
				Theme.text(inside, Theme.number(c.price), 24, if afford then C.ink else C.coral, {
					FontFace = Theme.Display,
					Position = UDim2.fromOffset(88, 162),
					Size = UDim2.fromOffset(100, 30),
					ZIndex = 4,
				})
			else
				Theme.text(
					inside,
					if owned then (if on then "On the mast" else "Hoist it") else HOW[c.price] or "Locked",
					19,
					C.plum,
					{
						Position = UDim2.fromOffset(4, 164),
						Size = UDim2.new(1, -8, 0, 26),
						TextXAlignment = Enum.TextXAlignment.Center,
						ZIndex = 4,
					}
				)
			end
			if ctx.fresh then
				Motion.scaleOf(door).Scale = 0.6
				task.delay(i * 0.02, function()
					Motion.spring(Motion.scaleOf(door), { Scale = 1 }, 4.5, 0.6)
				end)
			end
		end
		local shelf = Theme.panel(body, "card2", C.cream, {
			Position = UDim2.fromOffset(0, 464),
			Size = UDim2.fromOffset(1292, 146),
		})
		Page.caption(
			shelf,
			if state.isStudio then "Harbour shop (free in Studio)" else "Harbour shop",
			24,
			{ Position = UDim2.fromOffset(16, -12) },
			C.coral
		)
		for i, item in Config.Shop :: { any } do
			local b = Theme.button(shelf, {
				plate = "thin",
				color = C.paper,
				size = UDim2.fromOffset(302, 88),
				props = { Name = "Shop_" .. item.id, Position = UDim2.fromOffset(20 + (i - 1) * 314, 36) },
			}, function()
				ctx.send("shopBuy", item.id)
			end)
			Theme.icon(
				b,
				({ bay = "hull", cosmetic = "sail", emote = "bell", pass = "scroll" } :: { [string]: string })[item.kind]
					or "star",
				60,
				{ Position = UDim2.fromOffset(12, 14) }
			)
			local l = Theme.text(b, item.name, 21, C.ink, {
				FontFace = Theme.Display,
				Position = UDim2.fromOffset(82, 14),
				Size = UDim2.fromOffset(212, 30),
			})
			Page.fit(l, 208, 21)
			Theme.text(b, `{item.robux} Robux`, 20, C.plum, {
				Position = UDim2.fromOffset(82, 44),
				Size = UDim2.fromOffset(200, 28),
			})
		end
		return nil
	end,
}
return Wardrobe
