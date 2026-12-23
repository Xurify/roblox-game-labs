--!strict
--[[ Title: the roll over the windscreen winds until it says the name of the game, and one brass button hangs below.
  Title.show(parent, name, play)     play() when it is pressed: finger, mouse, E, Enter, or A on a gamepad
  Title.hide()                       the button goes, the name stays on the bus
  Title.isOpen()
The camera belongs to whoever shows it. ]]
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")

local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Roll = require(script.Parent.Roll)
local Settings = require(script.Parent.Settings)

local Title = {}
local leave: (() -> ())? = nil

function Title.isOpen(): boolean
	return leave ~= nil
end

function Title.show(parent: Instance, name: string, play: () -> ())
	Title.hide()
	local sign = Roll.sign()
	if sign then
		sign.wind({ "Depot", "Next stop", "Depot", name }, 1.7)
	end
	local root = Instance.new("Frame")
	root.Name = "Title"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(340, 112)
	root.ZIndex = 6
	root.Parent = parent
	local size = Move.scale(root, 1)
	-- it hangs on two chains from below the bus: a plate you press
	local b = Instance.new("TextButton")
	b.Name = "Play"
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromScale(0.5, 0.5)
	b.Size = UDim2.fromScale(1, 1)
	b.BackgroundTransparency = 1
	b.Text = ""
	b.Modal = true
	b.Parent = root
	Settings.plate(b, "Play", 72)
	local input = UserInputService.PreferredInput
	if input ~= Enum.PreferredInput.Touch then
		local tag = Instance.new("Frame")
		tag.Name = "Key"
		tag.AnchorPoint = Vector2.new(0.5, 0.5)
		tag.Position = UDim2.fromOffset(330, 98)
		tag.Size = UDim2.fromOffset(56, 60)
		tag.Rotation = 8
		tag.BackgroundTransparency = 1
		tag.ZIndex = 8
		tag.Parent = b
		Goods.image(tag, "key", 28, 30).ZIndex = 1
		local l = Instance.new("TextLabel")
		l.Name = "Letter"
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromOffset(28, 33)
		l.Size = UDim2.fromOffset(40, 30)
		l.FontFace = Look.CALM
		l.TextSize = 26
		l.TextColor3 = Color3.fromHex("43240F")
		l.Text = if input == Enum.PreferredInput.Gamepad then "A" else "E"
		l.ZIndex = 2
		l.Parent = tag
	end
	local y = Move.spring(1, 11, 0.5)
	y.to = 1
	local came = false
	local gone = false
	Move.run(function(dt)
		if not root.Parent then
			return false
		end
		size.Scale = Move.fit()
		root.Position = UDim2.fromScale(0.5, 0.84 + y:step(dt) * 0.32)
		if gone and y.x > 0.95 then
			root:Destroy()
			return false
		end
		return true
	end)
	task.delay(if sign then 1.25 else 0.1, function()
		if not gone then
			came = true
			y.to = 0
			Move.sound("ui_card")
		end
	end)
	local function go()
		if gone or not came then
			return
		end
		Title.hide()
		play()
	end
	leave = function()
		gone = true
		b.Modal = false
		y.to, y.speed, y.bounce = 1.1, 17, 1
		ContextActionService:UnbindAction("Play")
	end
	Move.button(b, { act = go, hover = 1.05, press = 0.94, sound = "ui_press", lean = 1.2 })
	ContextActionService:BindActionAtPriority("Play", function(_, state)
		if state == Enum.UserInputState.Begin and came then
			go()
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, 3500, Enum.KeyCode.E, Enum.KeyCode.Return, Enum.KeyCode.ButtonA)
end

function Title.hide()
	local l = leave
	leave = nil
	if l then
		l()
	end
end

return Title
