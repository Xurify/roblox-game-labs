--!strict
-- A wire from your rival, once, when you have been away. It leaves by itself and never covers the button.
local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local P = require(script.Parent.Parent.Palette)
local Cut = require(script.Parent.Cut)

local Telegram = {}

function Telegram.show(note: any, wait: number)
	local gui = Screen.layer("Telegram", 112, true)
	local v = Screen.viewport()
	local art = Cut.box(gui, 1600, 900)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	local fit = Instance.new("UIScale")
	fit.Scale = math.min(v.X / 1600, v.Y / 900)
	fit.Parent = art
	local slip = Cut.scrap(art, { w = 500, h = 158, color = P.manila, seed = 61, jag = 5, cuts = 1, shadow = 7 })
	slip.Name = "Telegram"
	slip.AnchorPoint = Vector2.new(0.5, 0.5)
	slip.Position = UDim2.fromOffset(1900, 206)
	slip.Rotation = 14
	local band = Cut.box(slip, 494, 34, 0, 10)
	band.BackgroundTransparency = 0
	band.BorderSizePixel = 0
	band.BackgroundColor3 = P.ink
	Cut.typed(band, "TELEGRAM", 20, P.manila, { x = 18, w = 300, h = 34 })
	Cut.typed(slip, note.name .. " is on tonight's guest list. STOP", 23, P.ink, { x = 20, y = 52, w = 470, h = 36 })
	Cut.head(
		slip,
		if note.you + note.them > 0
			then string.format("YOU %d   %s %d", note.you, string.upper(note.name), note.them)
			else "NOBODY HAS THE CASE YET",
		38,
		P.burgundy,
		{ x = 20, y = 90, w = 470, h = 52 }
	)
	task.delay(wait, function()
		Sfx.play("telegram")
		Motion.spring(slip, { Position = UDim2.fromOffset(1310, 206), Rotation = 2 }, 2.4, 0.7)
		task.wait(7)
		Sfx.play("paperAway")
		Motion.tween(slip, 0.3, { Position = UDim2.fromOffset(1310, -160), Rotation = -6 })
		task.wait(0.35)
		gui:Destroy()
	end)
end

return Telegram
