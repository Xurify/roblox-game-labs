--!strict
-- The end of a climb, won or lost: your finished monster on the box, one number, and one choice.
-- KEEP ONE PART: that click puts it on your shelf and starts the next climb with it on.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Art = require(script.Parent.Parent.Art)
local Box = require(script.Parent.Box)
local Defs = require(ReplicatedStorage.Shared.Defs)
local Doll = require(script.Parent.Doll)
local Graft = require(ReplicatedStorage.Shared.Sim.Graft)
local Icons = require(script.Parent.Parent.Kit.Icons)
local Look = require(script.Parent.Parent.Mech.Look)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Rules = require(ReplicatedStorage.Shared.Sim.Climb)
local Screen = require(script.Parent.Parent.Kit.Screen)
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local ClimbEnd = {}
local rgb = Color3.fromRGB
local C = Enum.TextXAlignment.Center

local gui: ScreenGui? = nil
local links: { RBXScriptConnection } = {}

local function drawable(blocks: { any }): { any }
	local out = {}
	for _, b in blocks do
		if not (b.joint and b.alone) then
			table.insert(out, {
				x = b.x,
				y = b.y,
				z = b.z,
				id = b.id,
				paint = b.paint,
				big = b.big,
				seat = Vector3.new(Graft.at(b)),
			})
		end
	end
	return out
end

function ClimbEnd.hide()
	for _, c in links do
		c:Disconnect()
	end
	table.clear(links)
	if gui then
		gui:Destroy()
		gui = nil
	end
end

function ClimbEnd.show(p: { [string]: any }, send: (string, { [string]: any }?) -> ())
	ClimbEnd.hide()
	local g = Screen.layer("ClimbEnd", 30, true)
	gui = g
	local dim = Box.frame(g, {}, Art.Black)
	dim.BackgroundTransparency = 0.45
	local page = Box.sheet(g)
	local scheme = Look.scheme("Climber", "own")

	-- the box: you, as tall as you got
	local box =
		Box.panel(page, "blueprint", { pos = UDim2.fromOffset(20, 30), size = UDim2.fromOffset(640, 770), rot = -1 })
	Box.texture(Box.frame(box, {}), "grid", 20)
	-- You are in the picture too, as large as you are next to a machine of that height.
	local crewed = Look.crew(Look.scheme("Climber", "own"), Rules.cell(tonumber(p.height) or Rules.Start) / 2)
	Doll.portrait(box, drawable(p.blocks or {}), crewed, {
		pilot = Players.LocalPlayer.UserId,
		size = UDim2.fromScale(1.02, 0.86),
		pos = UDim2.fromScale(-0.01, 0.0),
		yaw = 186,
		pitch = 9,
		zoom = 1.04,
		reveal = 1.7,
		turn = 18, -- never far from the front, where your face is
		z = 3,
	})
	local height = tonumber(p.height) or 0
	local tall = Box.title(box, {
		text = "",
		px = 118,
		color = Art.Yellow,
		x = C,
		anchor = Vector2.new(0.5, 1),
		pos = UDim2.new(0.5, 0, 1, -44),
		size = UDim2.fromOffset(560, 140),
		z = 5,
		name = "Height",
	})
	local function metres(n: number): string
		return string.format("%.1f m", n)
	end
	Motion.count(tall, 0, height, 1.5, metres)
	Box.title(box, {
		text = if p.newBest then "NEW BEST" else `BEST {metres(tonumber(p.best) or height)}`,
		px = 38,
		color = if p.newBest then Art.Cyan else Art.White,
		x = C,
		anchor = Vector2.new(0.5, 1),
		pos = UDim2.new(0.5, 0, 1, 6),
		size = UDim2.fromOffset(420, 52),
		z = 6,
		name = "Best",
	})

	-- what happened, in one line
	Box.title(page, {
		text = if p.won then "THE YARD IS YOURS" else `{tostring(p.foe or "HE")} IS STILL STANDING`,
		px = 54,
		color = if p.won then Art.Yellow else Art.White,
		pos = UDim2.fromOffset(706, 48),
		size = UDim2.fromOffset(750, 72),
		fit = true,
		z = 3,
		name = "Verdict",
	})
	local cards = (p.cards or {}) :: { any }
	Box.title(page, {
		text = if #cards > 0 then "KEEP ONE PART" else "TRY AGAIN",
		px = 74,
		color = Art.Yellow,
		pos = UDim2.fromOffset(706, 156),
		size = UDim2.fromOffset(750, 96),
		z = 3,
		name = "Ask",
	})
	Box.text(page, {
		text = "You start the next climb wearing it.",
		px = 28,
		color = Art.White,
		stroke = 2,
		pos = UDim2.fromOffset(712, 258),
		size = UDim2.fromOffset(740, 40),
		z = 3,
	})

	local gone = false
	local function pick(i: number)
		if gone or (i > #cards and #cards > 0) then
			return
		end
		gone = true
		Sfx.play("snap")
		send("keep", { i = i })
	end
	local w, gap = 240, 15
	for i, c in cards do
		local part = Graft.read(c.part)
		if part then
			local b = Box.button(page, {
				text = "",
				color = "cream",
				pos = UDim2.fromOffset(706 + (i - 1) * (w + gap), 330),
				size = UDim2.fromOffset(w, 360),
				name = "Keep" .. i,
				click = function()
					pick(i)
				end,
			})
			local paint = Defs.paint(part.paint)
			local tint = if paint then Defs.color(paint.color) else Art.Yellow
			local band = Box.frame(
				b.face,
				{ pos = UDim2.fromOffset(12, 12), size = UDim2.new(1, -24, 0, 214), z = 3 },
				tint:Lerp(rgb(28, 28, 36), 0.72)
			)
			Box.outline(band, 3)
			local list = Graft.part("armR", part)
			table.remove(list, 1)
			Doll.portrait(band, drawable(list), scheme, { yaw = 128, pitch = 10, zoom = 1.3, z = 4, pose = 0 })
			Box.text(b.face, {
				text = tostring(c.loot),
				px = 30,
				font = Art.Display,
				x = C,
				fit = true,
				pos = UDim2.fromOffset(12, 234),
				size = UDim2.new(1, -24, 0, 38),
				z = 4,
			})
			Box.text(b.face, {
				text = `+{metres(part.size)}`,
				px = 42,
				font = Art.Display,
				x = C,
				pos = UDim2.fromOffset(12, 270),
				size = UDim2.new(1, -24, 0, 48),
				z = 4,
			})
			if UserInputService.KeyboardEnabled then
				Box.key(
					b.face,
					tostring(i),
					{ pos = UDim2.new(1, -46, 0, 20), size = UDim2.fromOffset(32, 32), z = 6 },
					20
				)
			end
			Motion.enter(b.root, 0.5, 4, 0.6)
			if i == 1 and UserInputService.GamepadEnabled then
				GuiService.SelectedObject = b.root
			end
		end
	end
	if #cards == 0 then
		Box.button(page, {
			text = "CLIMB AGAIN",
			px = 48,
			color = "yellow",
			pos = UDim2.fromOffset(706, 330),
			size = UDim2.fromOffset(500, 120),
			name = "Keep1",
			click = function()
				pick(1)
			end,
		})
	end
	-- the way back to the yard
	local home = Box.button(page, {
		text = "",
		color = "cream",
		pos = UDim2.fromOffset(706, 716),
		size = UDim2.fromOffset(84, 78),
		name = "Home",
		click = function()
			if not gone then
				gone = true
				send("hub")
			end
		end,
	})
	local icon = Icons.make(home.face, "house", 40, Art.Black)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.48)
	icon.ZIndex = 5
	Sfx.play(if p.won or p.newBest then "win" else "lose")

	local KEYS = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3 }
	table.insert(
		links,
		UserInputService.InputBegan:Connect(function(io: InputObject)
			local i = KEYS[io.KeyCode]
			if i then
				pick(i)
			end
		end)
	)
end

return ClimbEnd
