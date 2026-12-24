--!strict
--[[ Cap: the one way this game shows a key: a flat cream square with the letter in it, straight, never hanging from anything.
Only where nobody could guess the key. A button that is clicked gets none (the owner's playtest: the old brass tag was hated).
  Cap.new(parent, letter, x, y, size?) -> frame, label     x, y = its middle ]]
local Look = require(script.Parent.Look)

local Cap = {}
function Cap.new(parent: Instance, letter: string, x: number, y: number, size: number?): (Frame, TextLabel)
	local s = size or 40
	local f = Instance.new("Frame")
	f.Name = "Key"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(s, s)
	f.BackgroundColor3 = Color3.fromHex("F5E9D0")
	f.BorderSizePixel = 0
	f.ZIndex = 5
	f.Parent = parent
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, s // 4)
	local l = Instance.new("TextLabel")
	l.Name = "Letter"
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.FontFace = Look.BIG
	l.TextSize = math.floor(s * 0.66)
	l.TextColor3 = Color3.fromHex("3A2119")
	l.Text = letter
	l.ZIndex = 6
	l.Parent = f
	return f, l
end
return Cap
