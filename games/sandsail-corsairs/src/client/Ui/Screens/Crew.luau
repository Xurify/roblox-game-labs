--!strict
-- Crew: four bunks. Bots fill the empty ones, friends take them over.
local Players = game:GetService("Players")
local Client = script.Parent.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Stage = require(Client.Kit.Stage)
local Theme = require(Client.Theme)
local Page = require(script.Parent.Parent.Page)
local Corsairs = require(Client.Look.Corsairs)
local C = Theme.C

local MATES = { "Kesk", "Veyla", "Orrin" }
local GROUND = { C.sky, C.coral, C.saffron, C.leaf }

local Crew: Page.Screen = {
	title = "Crew Hall",
	color = C.dune,
	sig = function(s: any): string
		local t = { tostring(s.crew.humans), tostring(s.crew.bots) }
		for _, p in s.crew.peers do
			table.insert(t, p.name .. p.size)
		end
		return table.concat(t, "|")
	end,
	build = function(body: Frame, state: any, ctx: Page.Ctx)
		local crew = state.crew
		for i = 1, 4 do
			local human = i <= crew.humans
			local bot = not human and i <= crew.humans + crew.bots
			local pic, holder = Page.picture(body, if human or bot then GROUND[i] else C.paper, {
				Position = UDim2.fromOffset((i - 1) * 327, if i % 2 == 0 then 18 else 0),
				Size = UDim2.fromOffset(312, 372),
			})
			if human or bot then
				Theme.tone(pic, C.cream, 0.3, {
					Size = UDim2.fromScale(1, 0.7),
					AnchorPoint = Vector2.new(0, 1),
					Position = UDim2.fromScale(0, 1),
				})
				local model = Corsairs.portrait(if human then "captain" else MATES[(i - 2) % 3 + 1])
				if model then
					local v = Stage.show(pic, model, { yaw = 205 + i * 8, pitch = 4, zoom = 1.7, lift = 0.16 })
					v.Position = UDim2.fromScale(0, 0)
					model:Destroy()
				end
			else
				Theme.icon(pic, "crew", 150, {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.45),
					ImageTransparency = 0.75,
				})
			end
			local name = if i == 1
				then Players.LocalPlayer.DisplayName
				elseif human then "Shipmate"
				elseif bot then MATES[(i - 2) % 3 + 1]
				else "Empty bunk"
			local cap = Page.caption(
				pic,
				name,
				24,
				{ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14) },
				if i == 1 then C.saffron else C.cream
			)
			if cap.Size.X.Offset > 286 then
				cap.Size = UDim2.fromOffset(286, 40)
				Page.fit(cap:FindFirstChildOfClass("TextLabel") :: TextLabel, 262, 24)
			end
			if ctx.fresh then
				Motion.enter(holder, 0.6, 4, 0.55)
			end
		end
		local board = Theme.panel(body, "card2", C.paper, {
			Position = UDim2.fromOffset(0, 412),
			Size = UDim2.fromOffset(1292, 198),
		})
		Page.caption(board, "Captains in port", 26, { Position = UDim2.fromOffset(16, -12) }, C.sky)
		if #crew.peers == 0 then
			Theme.icon(board, "flag", 96, { Position = UDim2.fromOffset(40, 52) })
			Theme.text(board, "You have the port to yourself", 30, C.ink, {
				FontFace = Theme.Display,
				Position = UDim2.fromOffset(160, 50),
				Size = UDim2.fromOffset(900, 40),
			})
			Theme.text(
				board,
				"Sail with friends for a bigger share. Your bots keep their bunks warm until then.",
				22,
				C.plum,
				{
					Position = UDim2.fromOffset(160, 92),
					Size = UDim2.fromOffset(1050, 34),
				}
			)
		end
		for i, p in crew.peers do
			if i > 3 then
				break
			end
			local f = Theme.panel(board, "thin", C.cream, {
				Position = UDim2.fromOffset(24 + (i - 1) * 416, 48),
				Size = UDim2.fromOffset(400, 118),
			})
			Theme.icon(f, "crew", 80, { Position = UDim2.fromOffset(14, 18) })
			local l = Theme.text(f, p.name, 24, C.ink, {
				FontFace = Theme.Display,
				Position = UDim2.fromOffset(102, 18),
				Size = UDim2.fromOffset(150, 34),
			})
			Page.fit(l, 150, 24)
			Theme.text(f, `{p.size} of 4 aboard`, 19, C.plum, {
				Position = UDim2.fromOffset(102, 54),
				Size = UDim2.fromOffset(150, 28),
			})
			Theme.button(f, {
				plate = "card1",
				color = if p.size < 4 then C.leaf else C.mute,
				size = UDim2.fromOffset(120, 70),
				text = if p.size < 4 then "Join" else "Full",
				textSize = 26,
				props = { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 2) },
			}, function()
				ctx.send("joinCrew", p.name)
			end)
		end
		return nil
	end,
}
return Crew
