--!strict
-- A round cloth tag with a number: the seconds until this door opens. It hangs where you stand and wait.
--   local t = Tag.new(parent, size, both)   studs across; both: readable from the front and the back
--   t:show(cframe, seconds or nil)      looks along the frame's front; nil hides it. Call it every frame
local Sewing = require(script.Parent.Parent.Kit.Sewing)

local Tag = {}
Tag.__index = Tag
export type Tag = typeof(setmetatable(
	{} :: { part: Part, labels: { TextLabel }, guis: { SurfaceGui }, number: number },
	Tag
))
local DOTS = 200

function Tag.new(parent: Instance, size: number, both: boolean?): Tag
	local p = Instance.new("Part")
	p.Name = "Tag"
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(size, size, 0.06)
	p.Parent = parent
	local self: Tag = setmetatable({ part = p, labels = {}, guis = {}, number = -1 }, Tag) :: any
	for _, face in if both then { Enum.NormalId.Front, Enum.NormalId.Back } else { Enum.NormalId.Front } do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		g.CanvasSize = Vector2.new(DOTS, DOTS)
		g.LightInfluence = 0.25
		g.Brightness = 1
		g.MaxDistance = 90
		g.Enabled = false
		g.Parent = p
		local rim = Sewing.frame(g, "Rim", UDim2.fromScale(1, 1))
		rim.BackgroundTransparency = 0
		rim.BackgroundColor3 = Sewing.ink
		local cloth =
			Sewing.frame(rim, "Cloth", UDim2.fromScale(0.92, 0.92), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		cloth.BackgroundTransparency = 0
		cloth.BackgroundColor3 = Sewing.cotton
		for _, f in { rim, cloth } do
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.5, 0)
			c.Parent = f
		end
		-- stitches round the edge
		for i = 1, 20 do
			local a = i / 20 * 2 * math.pi
			local s = Sewing.frame(
				cloth,
				"Stitch",
				UDim2.fromOffset(17, 5),
				UDim2.fromScale(0.5 + math.cos(a) * 0.425, 0.5 + math.sin(a) * 0.425),
				Vector2.new(0.5, 0.5)
			)
			s.BackgroundTransparency = 0
			s.BackgroundColor3 = Sewing.ink
			s.Rotation = math.deg(a) + 90
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.5, 0)
			c.Parent = s
		end
		local l = Sewing.text(cloth, "", 92, Sewing.ink)
		Sewing.big(l, 92)
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(0.5, 0.5)
		table.insert(self.labels, l)
		table.insert(self.guis, g)
	end
	return self
end

function Tag.show(self: Tag, at: CFrame, seconds: number?)
	local n = if seconds and seconds > 0 and seconds < 60 then math.ceil(seconds) else 0
	if n ~= self.number then
		self.number = n
		for i, l in self.labels do
			l.Text = tostring(n)
			self.guis[i].Enabled = n > 0
		end
	end
	if n > 0 then
		self.part.CFrame = at
	end
end

return Tag
