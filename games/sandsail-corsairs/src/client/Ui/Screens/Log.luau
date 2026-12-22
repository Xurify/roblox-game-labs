--!strict
-- The log book: one comic page of unequal panels. Each panel shows its place and what waits there.
local Client = script.Parent.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Stage = require(Client.Kit.Stage)
local Theme = require(Client.Theme)
local Page = require(script.Parent.Parent.Page)
local C = Theme.C

local function ready(state: any): (number, number)
	local up, bake = 0, 0
	for _, m in state.modules do
		if m.scrapCost <= state.scrap and m.coreCost <= state.cores then
			up += 1
		end
	end
	for _, b in state.refinery.batches do
		if b.ready then
			bake += 1
		end
	end
	return up, bake
end

local Log: Page.Screen = {
	title = "Captain's Log",
	color = C.coral,
	sig = function(s: any): string
		local up, bake = ready(s)
		return `{up}/{bake}/{#s.refinery.batches}/{s.bounty.progress}/{#s.relics}/{#s.listings}/{s.sail}/{s.crew.humans + s.crew.bots}/{s.voyage ~= nil}`
	end,
	build = function(body: Frame, state: any, ctx: Page.Ctx)
		local up, bake = ready(state)
		local doors: { GuiObject } = {}
		local function door(name: string, label: string, color: Color3, x: number, y: number, w: number, h: number)
			local inside, b = Page.door(body, name, color, {
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(w, h),
			}, function()
				ctx.open(name)
			end)
			Page.caption(inside, label, 26, { Position = UDim2.fromOffset(12, 12), Rotation = -1.2 })
			table.insert(doors, b)
			return inside
		end
		local function status(inside: Frame, text: string, hot: boolean?): TextLabel
			local w = Theme.width(text, 20) + 36
			local tag = Theme.panel(inside, "box2", if hot then C.coral else C.cream, {
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -10, 1, -10),
				Size = UDim2.fromOffset(w, 40),
				ZIndex = 6,
			})
			local l = Theme.text(tag, text, 20, C.ink, {
				Size = UDim2.fromScale(1, 1),
				TextXAlignment = Enum.TextXAlignment.Center,
				ZIndex = 7,
			})
			return l
		end
		local function art(inside: Frame, subject: Instance?, o: Stage.Options, props: Theme.Props?)
			if subject then
				local v = Stage.show(inside, subject, o)
				v.ZIndex = 3
				for k, val in props or {} do
					(v :: any)[k] = val
				end
			end
		end
		-- the ship, biggest panel on the page
		local ship = door("upgrades", "Shipyard", C.sky, 0, 0, 560, 372)
		Theme.tone(ship, C.cream, 0.35, {
			Size = UDim2.fromScale(1, 0.8),
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
		})
		Theme.frame(ship, {
			Size = UDim2.fromScale(1, 0.16),
			Position = UDim2.fromScale(0, 0.84),
			BackgroundTransparency = 0,
			BackgroundColor3 = C.sun,
		})
		art(ship, ctx.walker(), { yaw = 58, pitch = 7, zoom = 1.42 })
		status(ship, if up > 0 then `{up} upgrades ready` else `Gear {state.gearScore}`, up > 0)
		-- charts
		local map = door("sail", "Sail charts", C.dune, 580, 0, 400, 226)
		Page.landscape(map, "shallows")
		local n = 0
		for _, s in state.sectors do
			n += if s.ok then 1 else 0
		end
		status(map, `{n} of {#state.sectors} open`)
		-- bounty
		local b = state.bounty
		local hunt = door("bounty", "Wanted", C.saffron, 1000, 0, 292, 372)
		Theme.tone(hunt, C.coral, 0.2)
		Theme.icon(hunt, "skull", 170, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			ZIndex = 3,
		})
		Page.gauge(hunt, b.progress / math.max(1, b.goal), C.coral, 240, 22, {
			Position = UDim2.fromOffset(20, 268),
			ZIndex = 4,
		})
		status(hunt, if b.claimed then "Paid out" else `{b.progress} of {b.goal}`, false)
		-- merchant
		local shop = door("merchant", "Drifting Merchant", C.indigo, 580, 246, 400, 196)
		Theme.tone(shop, C.sky, 0.45)
		art(shop, ctx.art("stall_Drifting Merchant"), { yaw = 200, pitch = 12, zoom = 1.5 })
		local timer = status(shop, Theme.clock(state.events.merchantLeft or 0))
		-- refinery
		local fire = door("refinery", "Refinery", C.plum, 0, 392, 272, 220)
		Theme.tone(fire, C.saffron, 0.25)
		art(fire, ctx.art("stall_Refinery"), { yaw = 200, pitch = 10, zoom = 1.35 })
		status(
			fire,
			if bake > 0 then "Cores ready" else (if #state.refinery.batches > 0 then "Baking" else "Kiln empty"),
			bake > 0
		)
		-- trading post
		local trade = door("trading", "Trading Post", C.leaf, 292, 392, 268, 220)
		Theme.tone(trade, C.cream, 0.45)
		art(trade, ctx.art("stall_Trading Post"), { yaw = 200, pitch = 10, zoom = 1.35 })
		status(trade, if #state.relics > 0 then `{#state.relics} to sell` else `{#state.listings} on offer`)
		-- crew
		local crew = door("crew", "Crew", C.dune, 580, 462, 400, 150)
		Theme.tone(crew, C.sun, 0.2)
		for i = 1, 4 do
			local on = i <= state.crew.humans + state.crew.bots
			Theme.icon(crew, "crew", 84, {
				Position = UDim2.fromOffset(112 + (i - 1) * 64, 34),
				ImageTransparency = if on then 0 else 0.7,
				ZIndex = 3,
			})
		end
		status(crew, `{state.crew.humans + state.crew.bots} aboard`)
		-- sails
		local wear = door("shop", "Sail loft", C.cream, 1000, 392, 292, 220)
		Theme.tone(wear, C.dune, 0.2)
		Theme.icon(wear, "sail", 164, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.62, 0.52),
			ZIndex = 3,
			Rotation = 6,
		})
		if ctx.fresh then
			for i, d in doors do
				Motion.scaleOf(d).Scale = 0.6
				task.delay(0.05 + i * 0.03, function()
					Motion.spring(Motion.scaleOf(d), { Scale = 1 }, 4.5, 0.6)
				end)
			end
		end
		return function(s: any)
			timer.Text = Theme.clock(s.events.merchantLeft or 0)
		end
	end,
}
return Log
