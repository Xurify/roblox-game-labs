--!strict
--[[ The double picture frame. It stands small on the piano, and for the double picture the same frame stands thirteen times
as big round the two sets of the Stage. It is painted without any light of the world on it, so the camera can go into the
small one and come out of the big one, and nobody sees the change: at that moment there is only gold and glass on the
screen. The two skies stand in the glass, so it is never dark. It really is the same frame: a new one would be drawn a
moment too late.

  Frame.new(parent, cf, scale)     cf = middle of the foot line, looks along -z
  f:move(cf, scale)   f:glass(0 = the skies, 1 = clear)   f:words(left, right, number, line)   Frame.Scale
  Frame.wall(parent, cf) -> flicker(t, 0 to 1)     what is round the big one: wallpaper, the edge of the piano, candle light ]]
local Art = require(script.Parent.Parent.Ui.Art)
local Painted = require(script.Parent.Parent.Ui.Painted)
local Ui = require(script.Parent.Parent.Ui)

local Frame = {}
Frame.__index = Frame
local V2 = Vector2.new

local H = Art.Half
Frame.Scale = 1 / 13
Frame.Wide = H.wide * 2
Frame.Tall = H.high - H.low
Frame.Low = H.low
Frame.Names = { "frame", "plate", "label", "wall", "top" }
local PX = 40 -- canvas pixels per stud of the big one

export type Frame = typeof(setmetatable(
	{} :: {
		gold: BasePart,
		panes: { ImageLabel | any },
		labels: { TextLabel },
		number: TextLabel,
		line: TextLabel,
		plate: ImageLabel,
	},
	Frame
))

local function sheet(parent: Instance, size: Vector2, cf: CFrame, px: number, name: string): SurfaceGui
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(size.X, size.Y, 0.02)
	p.CFrame = cf
	p.Parent = parent
	local g = Instance.new("SurfaceGui")
	g.Name = name
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = V2(math.floor(size.X * px), math.floor(size.Y * px))
	g.LightInfluence = 0
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = p
	return g
end

function Frame.new(parent: Instance, cf: CFrame, scale: number): Frame
	local folder = Instance.new("Folder")
	folder.Name = "Frame"
	folder.Parent = parent
	local px = PX / scale
	local g =
		sheet(folder, V2(Frame.Wide, Frame.Tall) * scale, cf * CFrame.new(0, Frame.Tall / 2 * scale, 0), px, "Gold")
	local function at(x: number, y: number): UDim2 -- studs of the big one, x to the right on the screen
		return UDim2.fromOffset((x + H.wide) * PX, (H.high - y) * PX)
	end
	local panes = {}
	for i, side in { -1, 1 } do
		local w, h = (H.x1 - H.x0 + 0.9) * PX, (H.top + 0.9) * PX
		local pane = Ui.make("ImageLabel", {
			Name = "Pane",
			AnchorPoint = V2(0.5, 0.5),
			Position = at(side * (H.x0 + H.x1) / 2, H.top / 2),
			Size = UDim2.fromOffset(w, h),
			BackgroundTransparency = 0,
			BackgroundColor3 = Color3.fromRGB(34, 23, 33),
			ImageColor3 = Color3.fromRGB(222, 206, 206),
			ImageRectOffset = V2(if side < 0 then 62 else 408, 74),
			ImageRectSize = V2(290, 210),
			ZIndex = 1,
		}, g)
		Painted.put(pane, "sky")
		Ui.make("UIGradient", {
			Rotation = 62,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
				ColorSequenceKeypoint.new(0.38, Color3.fromRGB(196, 190, 196)),
				ColorSequenceKeypoint.new(0.42, Color3.fromRGB(255, 250, 244)),
				ColorSequenceKeypoint.new(0.52, Color3.fromRGB(190, 182, 190)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 140, 150)),
			}),
		}, pane)
		panes[i] = pane
		local half = Ui.make("ImageLabel", {
			Name = "Half",
			AnchorPoint = V2(if side < 0 then 1 else 0, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.new(0.5, 1, 1, 0),
			ImageColor3 = Color3.fromRGB(236, 220, 208),
			ZIndex = 2,
		}, g)
		Painted.with("frame", function(c)
			half.ImageContent = c
			if side < 0 then -- the same picture turned round
				local s = Painted.size("frame")
				half.ImageRectOffset = V2(s.X, 0)
				half.ImageRectSize = V2(-s.X, s.Y)
			end
		end)
	end
	local plate = Ui.picture(
		g,
		"plate",
		{ Position = at(0, -2.55), ZIndex = 4, ImageColor3 = Color3.fromRGB(226, 208, 196) },
		0.98
	)
	local function engraved(on: Instance, size: number, place: UDim2, font: Font): TextLabel
		local t = Ui.text(
			on,
			"",
			size,
			{ TextColor3 = Color3.fromRGB(58, 32, 20), FontFace = font, Position = place, ZIndex = 5 }
		)
		local s = t:FindFirstChildOfClass("UIStroke") :: UIStroke
		s.Color, s.Thickness, s.Transparency = Color3.fromRGB(255, 233, 170), 1.2, 0.55
		return t
	end
	local number = engraved(plate, 104, UDim2.new(0.5, 0, 0.5, -20), Ui.Number)
	local line = engraved(plate, 31, UDim2.new(0.5, 0, 0.5, 42), Ui.Small)
	local labels = {}
	for i, side in { -1, 1 } do
		local l = Ui.picture(
			g,
			"label",
			{ Position = at(side * 10.4, -2.95), ZIndex = 4, ImageColor3 = Color3.fromRGB(226, 208, 196) },
			1.18
		)
		labels[i] = engraved(l, 33, UDim2.new(0.5, 0, 0.5, -2), Ui.Small)
	end
	local self = setmetatable({
		gold = g.Parent :: BasePart,
		panes = panes,
		labels = labels,
		number = number,
		line = line,
		plate = plate,
	}, Frame) :: Frame
	-- something behind it that holds the glass
	local back = Instance.new("Part")
	back.Anchored, back.CanCollide, back.CanQuery, back.CanTouch = true, false, false, false
	back.Size = Vector3.new(H.wide * 1.84, H.high - H.low - 5, 1.2) * scale
	back.CFrame = cf * CFrame.new(0, (H.high - H.low - 5) / 2 * scale, 0.75 * scale)
	back.Color = Color3.fromRGB(58, 34, 24)
	back.Material = Enum.Material.Wood
	back.Parent = folder
	return self
end

function Frame.move(self: Frame, cf: CFrame, scale: number)
	self.gold.Size = Vector3.new(Frame.Wide * scale, Frame.Tall * scale, 0.02)
	self.gold.CFrame = cf * CFrame.new(0, Frame.Tall / 2 * scale, 0)
end

function Frame.wall(parent: Instance, cf: CFrame): (number, number) -> ()
	local folder, scale = parent, 1
	local glows: { ImageLabel } = {}
	-- wallpaper behind it in four pieces, and the edge of the piano with its lace below
	local w, h = 96, 50
	local x1, y0, y1 = H.x1 + 0.4, -0.4, H.top + 0.4 -- the frame hides these edges
	for i, r in
		{
			{ -w / 2, y1, w / 2, h / 2 + 8 },
			{ -w / 2, -h / 2, w / 2, y0 },
			{ -w / 2, y0, -x1, y1 },
			{ x1, y0, w / 2, y1 },
		}
	do
		local wide, tall = r[3] - r[1], r[4] - r[2]
		local s = sheet(
			folder,
			V2(wide, tall) * scale,
			cf * CFrame.new(-(r[1] + r[3]) / 2 * scale, ((r[2] + r[4]) / 2 - H.low) * scale, 0.25 * scale),
			20 / scale,
			"Wall" .. i
		)
		-- the picture on it may come a moment later
		local board = s.Parent :: BasePart
		board.Transparency, board.Color, board.Material = 0, Color3.fromRGB(30, 14, 22), Enum.Material.SmoothPlastic
		local paper = Ui.make("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(132, 132),
			BackgroundTransparency = 0,
			BackgroundColor3 = Color3.fromRGB(50, 28, 38),
		}, s)
		Painted.put(paper, "wall")
	end
	local front = sheet(folder, V2(w, 9) * scale, cf * CFrame.new(0, -4.35 * scale, -0.3 * scale), 30 / scale, "Piano")
	for i = 0, 4 do
		local t = Ui.make("ImageLabel", {
			Size = UDim2.new(1 / 5, 1, 1, 0),
			Position = UDim2.fromScale(i / 5, 0),
		}, front)
		Painted.put(t, "top")
	end
	-- two candles outside the picture light the wall and the gold
	local glow = sheet(folder, V2(w, h) * scale, cf * CFrame.new(0, 6 * scale, -0.6 * scale), 12 / scale, "Glow")
	for _, x in { 0.14, 0.86 } do
		local l = Ui.picture(glow, "glow", {
			Position = UDim2.fromScale(x, 0.3),
			Size = UDim2.fromScale(0.62, 1.15),
			ImageColor3 = Color3.fromRGB(255, 170, 84),
			ImageTransparency = 1,
		})
		table.insert(glows, l)
	end
	local dark = Ui.picture(glow, "veil", {
		Size = UDim2.fromScale(0.72, 0.86),
		Position = UDim2.fromScale(0.5, 0.46),
		ImageColor3 = Color3.fromRGB(14, 6, 12),
		ImageTransparency = 1,
	})
	dark.ScaleType = Enum.ScaleType.Stretch
	return function(t: number, there: number)
		dark.ImageTransparency = 1 - 0.75 * there
		for _, g in glows do
			g.ImageTransparency = 1 - there * (0.2 - math.noise(t * 1.6, 3) * 0.09)
		end
	end
end

function Frame.glass(self: Frame, clear: number)
	for _, p in self.panes do
		p.BackgroundTransparency, p.ImageTransparency = clear, clear
	end
end

function Frame.words(self: Frame, left: string, right: string, number: string, line: string)
	self.labels[1].Text, self.labels[2].Text = left, right
	self.number.Text, self.line.Text = number, line
	if line == "" then
		self.number.Position = UDim2.new(0.5, 0, 0.5, -4)
	end
end

return Frame
