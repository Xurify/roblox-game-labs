--!strict
--[[ Small pictures, cut out of paper: made of a few round shapes, sharp at every size.
  Icons.sticker(parent, name) -> Frame    a round cream sticker with the picture, fills its parent
  Icons.draw(parent, name)                only the picture
Names: cold blanket, thirst tea, dark lamp, come, wheel, cord, off, ladder, coin, again, take, push, pull, turn, look, throw, open ]]
local Icons = {}

local INK, CREAM = "2A2438", "FFF3DC"
Icons.INK, Icons.CREAM = Color3.fromHex(INK), Color3.fromHex(CREAM)

-- x, y = middle, w, h = size, all as parts of the parent; round 0 to 1
local function shape(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	colour: string,
	round: number?,
	turn: number?
): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = Color3.fromHex(colour)
	f.BorderSizePixel = 0
	f.Rotation = turn or 0
	if round and round > 0 then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(round / 2, 0)
		c.Parent = f
	end
	f.Parent = parent
	return f
end
Icons.shape = shape

local function ring(parent: Instance, x: number, y: number, s: number, line: number, colour: string)
	shape(parent, x, y, s, s, colour, 1)
	shape(parent, x, y, s - line * 2, s - line * 2, CREAM, 1)
end

local function arrow(p: Instance, x: number, y: number, size: number, turn: number, colour: string)
	local a = Instance.new("Frame")
	a.AnchorPoint = Vector2.new(0.5, 0.5)
	a.Position = UDim2.fromScale(x, y)
	a.Size = UDim2.fromScale(size, size)
	a.BackgroundTransparency = 1
	a.Rotation = turn
	a.Parent = p
	shape(a, 0.4, 0.5, 0.75, 0.2, colour, 0.8)
	shape(a, 0.74, 0.36, 0.48, 0.2, colour, 0.8, 45)
	shape(a, 0.74, 0.64, 0.48, 0.2, colour, 0.8, -45)
end

local DRAW: { [string]: (Frame) -> () } = {}

function DRAW.blanket(p)
	shape(p, 0.5, 0.54, 0.62, 0.46, INK, 0.35)
	shape(p, 0.5, 0.54, 0.55, 0.39, "D3574A", 0.3)
	shape(p, 0.5, 0.45, 0.55, 0.07, "F2C25B")
	shape(p, 0.5, 0.6, 0.55, 0.07, "F2C25B")
	for i = 0, 4 do
		shape(p, 0.29 + i * 0.105, 0.79, 0.035, 0.1, INK, 1)
	end
end
function DRAW.tea(p)
	shape(p, 0.71, 0.56, 0.24, 0.26, INK, 1)
	shape(p, 0.71, 0.56, 0.12, 0.14, CREAM, 1)
	shape(p, 0.45, 0.58, 0.48, 0.4, INK, 0.5)
	shape(p, 0.45, 0.58, 0.4, 0.32, "5C9C94", 0.45)
	shape(p, 0.45, 0.45, 0.4, 0.1, "A4622B", 0.9)
	shape(p, 0.36, 0.26, 0.05, 0.16, INK, 1, 14)
	shape(p, 0.52, 0.24, 0.05, 0.18, INK, 1, -14)
end
function DRAW.lamp(p)
	shape(p, 0.5, 0.24, 0.26, 0.2, INK, 1)
	shape(p, 0.5, 0.25, 0.15, 0.11, CREAM, 1)
	shape(p, 0.5, 0.55, 0.46, 0.5, INK, 0.5)
	shape(p, 0.5, 0.56, 0.36, 0.38, "FFD15C", 0.5)
	shape(p, 0.5, 0.6, 0.13, 0.22, "F07A35", 1)
	shape(p, 0.5, 0.82, 0.54, 0.08, INK, 0.8)
end
DRAW.cold, DRAW.thirst, DRAW.dark = DRAW.blanket, DRAW.tea, DRAW.lamp
function DRAW.come(p)
	-- the front of the bus
	shape(p, 0.5, 0.5, 0.62, 0.6, INK, 0.4)
	shape(p, 0.5, 0.5, 0.54, 0.52, "4F84B8", 0.35)
	shape(p, 0.5, 0.42, 0.44, 0.22, "FFE2A0", 0.3)
	shape(p, 0.33, 0.66, 0.1, 0.1, "FFF3DC", 1)
	shape(p, 0.67, 0.66, 0.1, 0.1, "FFF3DC", 1)
	shape(p, 0.32, 0.82, 0.13, 0.1, INK, 0.5)
	shape(p, 0.68, 0.82, 0.13, 0.1, INK, 0.5)
end
function DRAW.wheel(p)
	ring(p, 0.5, 0.5, 0.66, 0.1, INK)
	shape(p, 0.5, 0.5, 0.56, 0.09, INK)
	shape(p, 0.5, 0.64, 0.09, 0.3, INK)
	shape(p, 0.5, 0.5, 0.2, 0.2, "D3574A", 1)
end
function DRAW.cord(p)
	shape(p, 0.5, 0.2, 0.07, 0.26, "D3574A", 1)
	shape(p, 0.5, 0.48, 0.44, 0.4, INK, 1)
	shape(p, 0.5, 0.5, 0.34, 0.32, "F2C25B", 1)
	shape(p, 0.5, 0.62, 0.6, 0.12, INK, 0.9)
	shape(p, 0.5, 0.75, 0.15, 0.13, INK, 1)
end
function DRAW.off(p)
	-- the open door, and out
	shape(p, 0.38, 0.5, 0.36, 0.62, INK, 0.2)
	shape(p, 0.38, 0.5, 0.27, 0.53, "D98B3A", 0.15)
	arrow(p, 0.68, 0.5, 0.42, 0, INK)
end
DRAW.open = DRAW.off
function DRAW.ladder(p)
	shape(p, 0.36, 0.5, 0.08, 0.66, INK, 0.8)
	shape(p, 0.64, 0.5, 0.08, 0.66, INK, 0.8)
	for i = 0, 3 do
		shape(p, 0.5, 0.29 + i * 0.14, 0.3, 0.06, INK)
	end
end
function DRAW.coin(p)
	shape(p, 0.5, 0.5, 0.7, 0.7, INK, 1)
	shape(p, 0.5, 0.5, 0.58, 0.58, "F2C25B", 1)
	shape(p, 0.5, 0.5, 0.1, 0.3, "B9812B", 1)
end
function DRAW.take(p)
	-- a mitten
	shape(p, 0.5, 0.5, 0.42, 0.5, INK, 0.9)
	shape(p, 0.3, 0.56, 0.2, 0.32, INK, 1, -35)
	shape(p, 0.5, 0.48, 0.32, 0.4, "D3574A", 0.9)
	shape(p, 0.32, 0.55, 0.1, 0.22, "D3574A", 1, -35)
	shape(p, 0.52, 0.77, 0.42, 0.14, INK, 0.6)
	shape(p, 0.52, 0.77, 0.34, 0.07, "FFFFFF", 0.6)
end
function DRAW.push(p)
	arrow(p, 0.5, 0.5, 0.7, 0, INK)
end
function DRAW.pull(p)
	arrow(p, 0.5, 0.5, 0.7, 180, INK)
end
function DRAW.throw(p)
	arrow(p, 0.56, 0.44, 0.6, -45, INK)
	shape(p, 0.28, 0.72, 0.2, 0.2, "D3574A", 1)
end
function DRAW.turn(p)
	ring(p, 0.5, 0.52, 0.56, 0.1, INK)
	shape(p, 0.72, 0.3, 0.24, 0.24, CREAM)
	arrow(p, 0.62, 0.27, 0.3, 20, INK)
end
DRAW.again = DRAW.turn
function DRAW.look(p)
	shape(p, 0.5, 0.5, 0.72, 0.42, INK, 1)
	shape(p, 0.5, 0.5, 0.6, 0.31, "FFFFFF", 1)
	shape(p, 0.5, 0.5, 0.24, 0.28, "4F84B8", 1)
	shape(p, 0.5, 0.5, 0.11, 0.13, INK, 1)
end

function Icons.draw(parent: Instance, name: string): Frame
	local f = Instance.new("Frame")
	f.Name = "Icon"
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromScale(1, 1)
	f:SetAttribute("Icon", name)
	f.Parent = parent
	local d = DRAW[name] or DRAW.take
	d(f)
	return f
end

function Icons.sticker(parent: Instance, name: string): Frame
	local back = shape(parent, 0.5, 0.5, 0.94, 0.94, INK, 1)
	back.Name = "Sticker"
	back:SetAttribute("Icon", name)
	local paper = shape(back, 0.5, 0.5, 0.88, 0.88, CREAM, 1)
	Icons.draw(paper, name)
	return back
end

return Icons
