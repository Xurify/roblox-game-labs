--!strict
--[[ The painted sky behind the house when both seasons are there at once: moon and stars over the snow, a low sun over the
leaves. A flat cloth far behind the garden, as behind a doll's house. In a round the sky is the real one.

  local s = Sky.new()   s:show(0 to 1) ]]
local Make = require(script.Parent.Parent.Look.Make)
local Ui = require(script.Parent.Parent.Ui)
local World = require(script.Parent.Parent.Look.World)

local Sky = {}
Sky.__index = Sky
export type Sky = typeof(setmetatable({} :: { part: BasePart, picture: ImageLabel, shown: number }, Sky))

function Sky.new(): Sky
	local part = Make.part(
		workspace,
		Vector3.new(360, 164, 0.1),
		CFrame.new(World.Origin + Vector3.new(43, 60, 68)),
		Color3.new(0, 0, 0),
		Enum.Material.SmoothPlastic
	)
	part.Name = "PaintedSky"
	part.Transparency, part.CastShadow = 1, false
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = Vector2.new(1024, 466)
	g.LightInfluence = 0
	g.Enabled = false
	g.Parent = part
	local picture = Ui.picture(g, "sky", { Size = UDim2.fromScale(1, 1), ImageTransparency = 1 })
	return setmetatable({ part = part, picture = picture, shown = 0 }, Sky) :: Sky
end

function Sky.show(self: Sky, amount: number)
	if amount ~= self.shown then
		self.shown = amount;
		(self.picture.Parent :: SurfaceGui).Enabled = amount > 0.003
		self.picture.ImageTransparency = 1 - amount
	end
end

return Sky
