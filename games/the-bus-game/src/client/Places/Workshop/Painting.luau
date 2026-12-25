--!strict
--[[ Painting: a small picture painted on paper, on a wooden board. One for each kind of trip (Ahead, over the counter) and for today's
twists (Board, on the door you drive out of). The pictures are painted from our own models outside Studio (scripts/outside/paintings)
and travel in shared/Pictures as trip_<id>; Ui/Pictures unpacks one when it is asked for.
  Painting.LIST                 every id there is
  Painting.wood(wide) -> MeshPart?     the board, square, looks along +z, its middle is the origin
  Painting.put(part, id, lit?)  the picture onto a board that already hangs ]]
local Craft = require(script.Parent.Parent.Kit.Craft)
local Pictures = require(script.Parent.Parent.Parent.Ui.Pictures)

local Painting = {}
local v3, cf = Vector3.new, CFrame.new
local WOOD, PAPER = Color3.fromRGB(158, 112, 76), Color3.fromRGB(249, 238, 215)

Painting.LIST = {
	-- an ordinary trip, by its ways, and the quiet one
	"wheels",
	"boat",
	"dive",
	"sky",
	"all",
	"quiet",
	-- the big ones
	"storm",
	"wreck",
	"ways",
	"marge",
	"nine",
	"boss",
	-- the twists (Sim/Twists)
	"hedgehogs",
	"cake",
	"dark",
	"asleep",
	"class",
	"bags",
	"fakes",
	"fog",
	"wind",
}
local SHADE = 0.8 -- pure paper white is the brightest thing in the hall
local EDGE = 0.045 -- of its width: so much wood is seen around the paper

function Painting.wood(wide: number): MeshPart?
	return Craft.piece("PaintingWood", "plain", function(b)
		b:box(v3(wide, wide, 0.09 * wide), 0.02 * wide, cf(0, 0, 0), WOOD)
	end, { low = 0.94, high = 1.04, under = 0.08, grain = 0.05 }, true)
end

-- lit: how much the lamps change it. On the door the headlights shine right at it and burnt it white
function Painting.put(part: BasePart, id: string, lit: number?)
	local g = Instance.new("SurfaceGui")
	g.Name = "Painting"
	g.Face = Enum.NormalId.Back
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = Vector2.new(400, 400)
	g.LightInfluence = lit or 0.8
	g.MaxDistance = 140
	local l = Instance.new("ImageLabel")
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.5)
	l.Size = UDim2.fromScale(1 - 2 * EDGE, 1 - 2 * EDGE)
	l.BorderSizePixel = 0
	l.BackgroundColor3 = PAPER:Lerp(Color3.new(), 1 - SHADE)
	l.ImageColor3 = Color3.new(SHADE, SHADE, SHADE)
	l.Parent = g
	Pictures.put(l, "trip_" .. id)
	l.BackgroundTransparency = 0 -- bare paper until the picture is unpacked
	g.Parent = part
end

return Painting
