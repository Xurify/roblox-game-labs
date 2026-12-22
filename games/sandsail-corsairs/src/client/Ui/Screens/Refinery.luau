--!strict
-- Refinery: raw glass goes in the kiln, cores come out eight hours later, asleep or awake.
local Client = script.Parent.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Stage = require(Client.Kit.Stage)
local Theme = require(Client.Theme)
local Page = require(script.Parent.Parent.Page)
local C = Theme.C
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Refinery: Page.Screen = {
	title = "Refinery",
	color = C.plum,
	sig = function(s: any): string
		local t = { tostring(s.refinery.slots), tostring((s.rawGlass or 0) >= Config.Refinery.GlassPerBatch) }
		for _, b in s.refinery.batches do
			table.insert(t, tostring(b.ready))
		end
		return table.concat(t, "|")
	end,
	build = function(body: Frame, state: any, ctx: Page.Ctx)
		local R = Config.Refinery
		local pic = Page.picture(body, C.plum, { Size = UDim2.fromOffset(500, 606) })
		Theme.tone(pic, C.saffron, 0.1)
		local art = ctx.art("stall_Refinery")
		if art then
			Stage.show(pic, art, { yaw = 205, pitch = 9, zoom = 1.3 }).Position = UDim2.fromOffset(0, -30)
		end
		-- the recipe, drawn instead of explained
		local recipe = Theme.panel(pic, "card1", C.cream, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -18),
			Size = UDim2.fromOffset(440, 104),
			ZIndex = 5,
		})
		Theme.icon(recipe, "glass", 66, { Position = UDim2.fromOffset(18, 14), ZIndex = 6 })
		Theme.text(recipe, `x{R.GlassPerBatch}`, 32, C.ink, {
			FontFace = Theme.Display,
			Position = UDim2.fromOffset(88, 0),
			Size = UDim2.new(0, 60, 1, -6),
			ZIndex = 6,
		})
		Theme.icon(recipe, "flame", 60, { Position = UDim2.fromOffset(180, 16), ZIndex = 6 })
		Theme.text(recipe, "8h", 24, C.ink, {
			FontFace = Theme.Display,
			Position = UDim2.fromOffset(240, 0),
			Size = UDim2.new(0, 40, 1, -6),
			ZIndex = 6,
		})
		Theme.icon(recipe, "core", 66, { Position = UDim2.fromOffset(300, 14), ZIndex = 6 })
		Theme.text(recipe, `x{R.CoresPerBatch}`, 32, C.ink, {
			FontFace = Theme.Display,
			Position = UDim2.fromOffset(370, 0),
			Size = UDim2.new(0, 60, 1, -6),
			ZIndex = 6,
		})
		local ticks: { (any) -> () } = {}
		local slots = state.refinery.slots
		local any = false
		for i = 1, math.max(3, slots) do
			local b = state.refinery.batches[i]
			local open = i <= slots
			local card = Theme.panel(body, if i % 2 == 0 then "card1" else "card2", if open then C.cream else C.paper, {
				Position = UDim2.fromOffset(530, (i - 1) * 158),
				Size = UDim2.fromOffset(762, 146),
			})
			local disc = Theme.panel(card, "disc", if b then C.coral elseif open then C.paper else C.mute, {
				Position = UDim2.fromOffset(16, 14),
				Size = UDim2.fromOffset(110, 110),
			})
			Theme.icon(
				disc,
				if not open then "lock" elseif b and b.ready then "core" elseif b then "flame" else "glass",
				74,
				{
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.47, 0.47),
					ImageTransparency = if open and not b then 0.6 else 0,
				}
			)
			local title = Theme.text(card, "", 30, C.ink, {
				FontFace = Theme.Display,
				Position = UDim2.fromOffset(146, 22),
				Size = UDim2.fromOffset(560, 40),
			})
			if b then
				any = any or b.ready
				title.Text = if b.ready then "Cores ready" else ""
				local g = Page.gauge(card, 1 - b.left / R.BatchSeconds, if b.ready then C.leaf else C.coral, 580, 28, {
					Position = UDim2.fromOffset(146, 76),
				})
				if not b.ready then
					title.Text = "Ready in " .. Theme.clock(b.left)
					table.insert(ticks, function(s: any)
						local now = s.refinery.batches[i]
						if now then
							title.Text = "Ready in " .. Theme.clock(now.left)
							local fill = g:FindFirstChild("Fill") :: Frame
							fill.Size = UDim2.fromScale(math.clamp(1 - now.left / R.BatchSeconds, 0.01, 1), 1)
						end
					end)
				end
			elseif open then
				title.Text = "Empty kiln"
				Theme.text(card, "Glass bakes while you are away.", 21, C.plum, {
					Position = UDim2.fromOffset(146, 66),
					Size = UDim2.fromOffset(560, 30),
				})
			else
				title.Text = "Bricked up"
				Theme.text(card, "Renown opens more kilns.", 21, C.plum, {
					Position = UDim2.fromOffset(146, 66),
					Size = UDim2.fromOffset(560, 30),
				})
			end
			if ctx.fresh then
				Motion.enter(card, 0.7, 4, 0.6)
			end
		end
		local can = (state.rawGlass or 0) >= R.GlassPerBatch and #state.refinery.batches < slots
		Theme.button(body, {
			plate = "card1",
			color = if can then C.saffron else C.mute,
			size = UDim2.fromOffset(370, 96),
			text = "Load the kiln",
			textSize = 32,
			icon = "glass",
			sound = if can then "ui_stamp" else "ui_no",
			props = { Name = "Load", Position = UDim2.fromOffset(530, 500) },
		}, function()
			ctx.send("startRefine")
		end)
		Theme.button(body, {
			plate = "card2",
			color = if any then C.leaf else C.mute,
			size = UDim2.fromOffset(370, 96),
			text = "Collect cores",
			textSize = 32,
			icon = "core",
			sound = if any then "ui_coin" else "ui_no",
			props = { Name = "Collect", Position = UDim2.fromOffset(922, 500) },
		}, function()
			ctx.send("claimRefine")
		end)
		return function(s: any)
			for _, f in ticks do
				f(s)
			end
		end
	end,
}
return Refinery
