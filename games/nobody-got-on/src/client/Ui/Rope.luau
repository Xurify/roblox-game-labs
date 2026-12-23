--!strict
--[[ Rope: the red cord of the bus with a brass bell-pull at its end, at the right side of the screen.
  Rope.build(parent, pull)    Rope.show(on)    Rope.pulled()    Rope.lay(low) -> where the pull hangs (phones: near the thumb) ]]
local UserInputService = game:GetService("UserInputService")

local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)

local Rope = {}
local root: Frame
local cord: ImageLabel
local letter: TextLabel
local tag: Frame
local down = Move.spring(-0.35, 11, 0.5) -- 0 = hangs, -1 = pulled up out of sight
local pull = Move.spring(0, 20, 0.3)
local on = false
local awake = false
local long = 118
local t = 0

local function wake()
	if awake then
		return
	end
	awake = true
	Move.run(function(dt)
		t += dt
		local f = Move.fitted
		local d, p = down:step(dt), pull:step(dt)
		local len = long * f * (1 + d) + p * 34 * f
		root.Visible = d > -0.97 or on
		local a = if Move.calm() then 0 else math.sin(t * 1.15) * 1.3 + p * 3
		root.Rotation = a
		cord.Size = UDim2.fromOffset(11 * f, math.max(2, len + 12 * f))
		cord.Position = UDim2.fromScale(0.5, 0.5)
		local thumb = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local big = f * (if thumb then math.max(0.95, 0.68 / f) else 0.72)
		local knob = root:FindFirstChild("Pull") :: Frame
		knob.Position = UDim2.new(0.5, 0, 0.5, len + 50 * big)
		local s = knob:FindFirstChildOfClass("UIScale") :: UIScale
		s.Scale = big
		if not on and Move.rests(down) then
			awake = false
			root.Visible = false
			return false
		end
		return true
	end)
end

function Rope.build(parent: Instance, act: () -> ())
	root = Instance.new("Frame")
	root.Name = "Cord"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Size = UDim2.fromOffset(2, 2)
	root.BackgroundTransparency = 1
	root.Visible = false
	root.ZIndex = 2
	root.Parent = parent
	cord = Goods.image(root, "rope", 0, 0)
	cord.AnchorPoint = Vector2.new(0.5, 0)
	cord.ScaleType = Enum.ScaleType.Tile
	local knob = Instance.new("Frame")
	knob.Name = "Pull"
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Size = UDim2.fromOffset(128, 134)
	knob.BackgroundTransparency = 1
	knob.ZIndex = 2
	knob.Parent = root
	Move.scale(knob, 1)
	Goods.image(knob, "round", 64, 67).ZIndex = 1
	Goods.image(knob, "do_cord", 64, 64, Vector2.new(74, 74)).ZIndex = 2
	tag = Instance.new("Frame")
	tag.Name = "Key"
	tag.AnchorPoint = Vector2.new(0.5, 0.5)
	tag.Position = UDim2.fromOffset(108, 106)
	tag.Size = UDim2.fromOffset(56, 60)
	tag.Rotation = 8
	tag.BackgroundTransparency = 1
	tag.ZIndex = 3
	tag.Parent = knob
	Move.scale(tag, 1.2)
	Goods.image(tag, "key", 28, 30).ZIndex = 1
	letter = Instance.new("TextLabel")
	letter.Name = "Letter"
	letter.BackgroundTransparency = 1
	letter.AnchorPoint = Vector2.new(0.5, 0.5)
	letter.Position = UDim2.fromOffset(28, 33)
	letter.Size = UDim2.fromOffset(40, 30)
	letter.FontFace = Look.CALM
	letter.TextSize = 26
	letter.TextColor3 = Color3.fromHex("43240F")
	letter.Text = "Q"
	letter.ZIndex = 2
	letter.Parent = tag
	local tap = Instance.new("TextButton")
	tap.Name = "Pull"
	tap.AnchorPoint = Vector2.new(0.5, 0.5)
	tap.Position = UDim2.fromScale(0.5, 0.5)
	tap.Size = UDim2.fromOffset(120, 120)
	tap.BackgroundTransparency = 1
	tap.Text = ""
	tap.ZIndex = 5
	tap.Selectable = false
	tap.Parent = knob
	tap.Activated:Connect(function()
		act()
	end)
end

function Rope.show(to: boolean)
	if to == on then
		return
	end
	on = to
	down.to = if to then 0 else -1
	down.speed, down.bounce = if to then 11 else 15, if to then 0.45 else 1
	if to then
		down.x = math.max(down.x, -1)
		local pad = UserInputService.PreferredInput
		tag.Visible = pad ~= Enum.PreferredInput.Touch
		letter.Text = if pad == Enum.PreferredInput.Gamepad then "Y" else "Q"
		Move.sound("ui_rope")
	end
	wake()
end
-- the answer to Q, in the same frame
function Rope.pulled()
	if on then
		pull.x = math.max(pull.x, 0.6)
		pull.v += 9
		wake()
	end
end
-- right: pixels from the right edge, length in units from the upper edge
function Rope.lay(right: number, length: number)
	long = length
	root.Position = UDim2.new(1, -right, 0, -8)
	if on then
		wake()
	end
end

return Rope
