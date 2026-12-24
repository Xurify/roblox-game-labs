--!strict
--[[ The title stands on the blanket itself (Moments/Skin.quilt). On the screen there is only one strap. Any key plays.
  Title.show(on)      Title.play() = the press      Title.on.play ]]
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Screen = require(Client.Kit.Screen)
local Sound = require(Client.Sound)
local Letters = require(script.Parent.Letters)
local Sew = require(script.Parent.Sew)

local Title = {}
Title.on = { play = function() end }
local layer = Screen.layer("Title", 4)
local open = false

local strap = Instance.new("ImageButton")
strap.Name = "Play"
strap.AutoButtonColor = false
strap.BackgroundTransparency = 1
strap.AnchorPoint = Vector2.new(0.5, 0.5)
strap.Size = UDim2.fromOffset(300, 104)
strap.Position = UDim2.new(0.5, 0, 1, 90)
strap.Visible = false
strap.Parent = layer
Screen.autoScale(strap, 0.8)
local function image(p: Sew.Piece, x: number, y: number): ImageLabel
	local l = Instance.new("ImageLabel")
	Sew.on(l, p)
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.new(0.5, x, 0.5, y)
	l.Size = UDim2.fromOffset(p.w, p.h)
	l.Parent = strap
	return l
end
image(
	Sew.strap("play", {
		w = 300,
		h = 104,
		cloth = Color3.fromRGB(240, 176, 82),
		thread = Color3.fromRGB(255, 240, 208),
		hole = Vector2.new(-92, 0),
	}),
	0,
	0
)
local knob = image(Sew.button("sleep", 37, Color3.fromRGB(200, 56, 50), Sew.cream), -92, -2)
image(Letters.glyph("Play", 48), 44, 6).ImageColor3 = Color3.fromRGB(62, 50, 104)
Motion.button(strap, { down = 0.96, hover = 1.03 })

local function away()
	Motion.spring(strap, { Position = UDim2.new(0.5, 0, 1, 90) }, 5, 1, function()
		strap.Visible = open
	end)
end
local function play()
	if open then
		open = false
		Motion.scaleOf(knob).Scale = 0.8
		Motion.spring(Motion.scaleOf(knob), { Scale = 1 }, 5, 0.4)
		Sound.play("press")
		task.delay(0.09, away)
		Title.on.play()
	end
end
Title.play = play
strap.Activated:Connect(play)
UserInputService.InputBegan:Connect(function(i, taken)
	local kind = i.UserInputType
	if
		not taken
		and (
			kind == Enum.UserInputType.Keyboard and i.KeyCode ~= Enum.KeyCode.F2
			or kind == Enum.UserInputType.MouseButton1
			or kind == Enum.UserInputType.Touch
			or kind == Enum.UserInputType.Gamepad1
		)
	then
		play()
	end
end)

function Title.show(on: boolean)
	open = on
	if on then
		strap.Visible = true
		Motion.spring(strap, { Position = UDim2.new(0.5, 0, 1, -86) }, 3.2, 0.6)
	elseif strap.Visible then
		away()
	end
end

return Title
