--!strict
--[[ The painted sky behind the house when both seasons are there at once: moon and stars over the snow, a low sun over the
leaves. In one season alone it is that season's sky. A flat cloth far behind the garden, as behind a doll's house. While you
are in your room it is put away and the sky is the real one.

  local s = Sky.new()   s:show(0 to 1 of both, season)   s:up(0 to 1) ]]
local Make = require(script.Parent.Parent.Look.Make)
local Ui = require(script.Parent.Parent.Ui)
local World = require(script.Parent.Parent.Look.World)

local Sky = {}
Sky.__index = Sky
export type Sky = typeof(setmetatable(
	{} :: {
		gui: SurfaceGui,
		one: { ImageLabel },
		both: ImageLabel,
		mix: number,
		season: number,
		there: number,
		last: string,
	},
	Sky
))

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
	local function cloth(name: string, z: number): ImageLabel
		return Ui.picture(g, name, { Size = UDim2.fromScale(1, 1), ImageTransparency = 1, ZIndex = z })
	end
	return setmetatable({
		gui = g,
		one = { cloth("sky1", 1), cloth("sky2", 1) },
		both = cloth("sky", 2),
		mix = 0,
		season = 1,
		there = 0,
		last = "",
	}, Sky) :: Sky
end

local function put(self: Sky)
	local key = string.format("%.3f %d %.3f", self.mix, self.season, self.there)
	if key == self.last then
		return
	end
	self.last = key
	self.gui.Enabled = self.there > 0.003
	self.both.ImageTransparency = 1 - self.mix * self.there
	for i, s in self.one do
		s.ImageTransparency = 1 - (if i == self.season and self.mix < 1 then self.there else 0)
	end
end

function Sky.show(self: Sky, both: number, season: number)
	self.mix, self.season = both, season
	put(self)
end
function Sky.up(self: Sky, there: number)
	self.there = there
	put(self)
end

return Sky
