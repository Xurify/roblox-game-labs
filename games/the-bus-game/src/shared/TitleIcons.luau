--!strict
--[[ TitleIcons: the small drawings on the buttons of the title. Made of plain round pieces, so they are there in the very first
picture (src/first) and nothing has to be painted or loaded. The real title (Ui/Start) uses the same ones.
  TitleIcons.put(button, name, height, back) -> Frame     back: the color of the button, for what is cut out
  TitleIcons.word(width, height, letters) -> size          of the words beside it
  TitleIcons.tall(height) -> height        of the icon on a large button
  TitleIcons.X, TitleIcons.LEFT       where every icon has its middle and where every word begins, so that they stand in line ]]
local TitleIcons = {}
TitleIcons.X, TitleIcons.LEFT = 48, 88

local CREAM = Color3.fromHex("FFF6E2")

-- x, y, w, h on a sheet of 100, how round (0 to 1), how far turned, cut out
type Piece = { any }
local ICONS: { [string]: { Piece } } = {
	drive = {
		{ 50, 50, 98, 98, 1 },
		{ 50, 50, 72, 72, 1, 0, true },
		{ 50, 50, 84, 13, 0 },
		{ 50, 72, 13, 44, 0 },
		{ 50, 50, 32, 32, 1 },
		{ 50, 50, 12, 12, 1, 0, true },
	},
	others = {
		{ 73, 34, 30, 30, 1 },
		{ 74, 76, 46, 42, 0.7 },
		{ 36, 28, 46, 46, 1, 0, true },
		{ 36, 76, 70, 58, 0.7, 0, true },
		{ 36, 28, 36, 36, 1 },
		{ 36, 76, 60, 48, 0.7 },
	},
	coat = {
		{ 21, 47, 21, 62, 0.6, 17 },
		{ 79, 47, 21, 62, 0.6, -17 },
		{ 50, 53, 54, 88, 0.3 },
		{ 50, 12, 24, 24, 0.2, 45, true },
		{ 50, 62, 5, 70, 0, 0, true },
		{ 63, 48, 9, 9, 1, 0, true },
		{ 63, 66, 9, 9, 1, 0, true },
	},
	stages = {
		{ 50, 38, 72, 72, 1 },
		{ 50, 63.5, 36, 36, 0.12, 45 },
		{ 50, 38, 28, 28, 1, 0, true },
	},
	settings = {
		{ 50, 50, 98, 22, 0.35 },
		{ 50, 50, 98, 22, 0.35, 45 },
		{ 50, 50, 98, 22, 0.35, 90 },
		{ 50, 50, 98, 22, 0.35, 135 },
		{ 50, 50, 74, 74, 1 },
		{ 50, 50, 32, 32, 1, 0, true },
	},
}

function TitleIcons.word(width: number, height: number, letters: number): number
	return math.min(height * 0.62, (width - TitleIcons.LEFT - 16) / math.max(1, letters * 0.46))
end

-- how tall the icon is on a large button
function TitleIcons.tall(height: number): number
	return math.min(58, height * 0.58)
end

function TitleIcons.put(parent: Instance, name: string, height: number, back: Color3): Frame
	local f = Instance.new("Frame")
	f.Name = "Icon"
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.new(0, TitleIcons.X, 0.5, 0)
	f.Size = UDim2.fromOffset(height, height)
	f.ZIndex = 5
	for i, p in ICONS[name] or {} do
		local o = Instance.new("Frame")
		o.AnchorPoint = Vector2.new(0.5, 0.5)
		o.Position = UDim2.fromScale(p[1] / 100, p[2] / 100)
		o.Size = UDim2.fromScale(p[3] / 100, p[4] / 100)
		o.Rotation = p[6] or 0
		o.BackgroundColor3 = if p[7] then back else CREAM
		o.BorderSizePixel = 0
		o.ZIndex = i
		if p[5] > 0 then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(p[5] / 2, 0)
			c.Parent = o
		end
		o.Parent = f
	end
	f.Parent = parent
	return f
end

return TitleIcons
