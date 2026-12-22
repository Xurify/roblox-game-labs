--!strict
-- Icons: 859 real vector icons from the font that ships with every Roblox client. No asset IDs.
-- The icon name is the text: Icons.make(parent, "trophy", 28, color). Names: _Roblox/_kit/ICONS.txt
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local Icons = {}
local PATH = "rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json"
Icons.Filled = Font.new(PATH, Enum.FontWeight.Bold)
Icons.Outline = Font.new(PATH, Enum.FontWeight.Regular)

-- If the font ever fails to load the name would show as a word, so fall back to a plain symbol.
local FALLBACK: { [string]: string } = {
	["x"] = "X",
	["check-large"] = "✓",
	["star"] = "★",
	["heart"] = "♥",
	["gear"] = "⚙",
	["plus-large"] = "+",
}
local works: boolean? = nil
local waiting: { () -> () } = {}

task.spawn(function()
	local ok, bounds = pcall(function()
		local p = Instance.new("GetTextBoundsParams")
		p.Text = "trophy"
		p.Font = Icons.Filled
		p.Size = 40
		p.Width = 1000
		return TextService:GetTextBoundsAsync(p)
	end)
	-- One glyph is about 40 wide; the word "trophy" is over 100.
	works = not ok or bounds.X < 70
	for _, fn in waiting do
		fn()
	end
	table.clear(waiting)
end)

local function apply(l: TextLabel | TextButton, name: string)
	if works == false then
		l.FontFace = Font.fromEnum(Enum.Font.GothamBold)
		l.Text = FALLBACK[name] or "•"
	else
		l.Text = name
	end
end

local known: { [string]: boolean }? = nil
local function check(name: string)
	if not RunService:IsStudio() then
		return
	end
	local set = known
	if not set then
		local fresh: { [string]: boolean } = {}
		for _, n in require(script.Parent.IconNames) :: { string } do
			fresh[n] = true
		end
		known, set = fresh, fresh
	end
	if set and not set[name] then
		warn("Icons: no icon called '" .. name .. "' (see _kit/ICONS.txt)")
	end
end

function Icons.set(l: TextLabel | TextButton, name: string, outline: boolean?)
	check(name)
	l.FontFace = if outline then Icons.Outline else Icons.Filled
	apply(l, name)
	if works == nil then
		table.insert(waiting, function()
			apply(l, name)
		end)
	end
end

function Icons.make(parent: Instance?, name: string, size: number, color: Color3, outline: boolean?): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = "Icon"
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromOffset(size, size)
	l.TextSize = size
	l.TextColor3 = color
	l.TextXAlignment = Enum.TextXAlignment.Center
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.ClipsDescendants = false
	Icons.set(l, name, outline)
	l.Parent = parent
	return l
end

return Icons
