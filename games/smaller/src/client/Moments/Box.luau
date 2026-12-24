--!strict
-- The matchbox, made of real cardboard: a sleeve with the painted label, and a tray that slides.
--   Box.new(parent, true)   the title: the tray has no floor and lies on a table with a hole: you look through it
--   Box.new(parent, false)  the end: cotton wool inside, and what you brought
--   b:place(cframe)  the label looks to +z of it     b:open(0..1)     b:fill(model, tall)     b:turn(t)
local Workspace = game:GetService("Workspace")
local Look = require(script.Parent.Parent.Look)
local Paper = require(script.Parent.Parent.Ui.Paper)

local Box = {}
Box.__index = Box
Box.W, Box.H, Box.D = 2.9, 1.856, 0.62
local W, H, D = Box.W, Box.H, Box.D
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local CARD, INSIDE, WOOD = Color3.fromRGB(200, 164, 112), Color3.fromRGB(226, 200, 156), Color3.fromRGB(74, 43, 30)
type Bit = { part: BasePart, at: CFrame, slides: number } -- 1 with the sleeve, 0 stays
export type Box = typeof(setmetatable(
	{} :: {
		model: Model,
		bits: { Bit },
		parts: { BasePart },
		places: { CFrame },
		cframe: CFrame,
		u: number,
		way: number,
		thing: Model?,
		tall: number,
		light: PointLight,
		fall: UIGradient,
		shown: number, -- where the thing lies in the tray, -0.5 to 0.5 of its length
	},
	Box
))

function Box.new(parent: Instance?, window: boolean): Box
	local model = Instance.new("Model")
	model.Name = "Matchbox"
	local bits: { Bit } = {}
	local function add(
		size: Vector3,
		at: CFrame,
		colour: Color3,
		slides: number,
		m: Enum.Material?,
		shape: string?
	): Part
		local p = Look.part(model, shape or "box", size, cf(), colour, m or Enum.Material.Cardboard)
		p.CastShadow = true
		table.insert(bits, { part = p, at = at, slides = slides })
		return p
	end
	local t = 0.035
	-- the sleeve
	local front = add(v3(W, H + t * 2, t), cf(0, 0, D / 2 + t / 2), CARD, 1)
	-- the label shines by itself and is told how bright it is: as a lit surface the match would burn it out
	local face = Instance.new("SurfaceGui")
	face.Name = "Label"
	face.Face = Enum.NormalId.Back
	face.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	face.CanvasSize = Vector2.new(1000, 664)
	face.LightInfluence = 0
	face.Brightness = 1
	face.Parent = front
	local label = Paper.image(face, "label", { Size = UDim2.fromScale(1, 1) })
	local fall = Instance.new("UIGradient") -- the light comes from one side
	fall.Parent = label
	for _, s in { 1, -1 } do
		local side = add(v3(W, t, D + t), cf(0, s * (H / 2 + t / 2), 0), CARD, 1)
		Paper.decal(side, if s > 0 then Enum.NormalId.Top else Enum.NormalId.Bottom, "striker")
	end
	if not window then
		add(v3(W, H + t * 2, t), cf(0, 0, -D / 2 - t / 2), CARD, 1)
	end
	-- the tray
	local w, h, d, k = W - 0.03, H - 0.04, D - 0.05, 0.05
	for _, s in { 1, -1 } do
		add(v3(w, k, d), cf(0, s * (h / 2 - k / 2), 0), INSIDE, 0)
		add(v3(k, h, d), cf(s * (w / 2 - k / 2), 0, 0), INSIDE, 0)
	end
	local lamp = Instance.new("PointLight")
	if window then
		-- the table it lies on, with a hole under the tray
		local z = -D / 2 - 0.06
		local far = 7
		local function slab(x0: number, x1: number, y0: number, y1: number)
			local p = add(v3(x1 - x0, y1 - y0, 0.1), cf((x0 + x1) / 2, (y0 + y1) / 2, z), WOOD, 0, Enum.Material.Wood)
			local dec = Paper.decal(p, Enum.NormalId.Back, "table")
			-- one picture over all four pieces: 6.4 x 4.1 studs, laid out from the middle
			dec.UVScale = Vector2.new((x1 - x0) / 6.4, (y1 - y0) / 4.1)
			dec.UVOffset = Vector2.new(0.31 + x0 / 6.4, 0.42 - y1 / 4.1)
		end
		slab(-far, -w / 2 + k / 2, -far, far)
		slab(w / 2 - k / 2, far, -far, far)
		slab(-w / 2, w / 2, h / 2 - k / 2, far)
		slab(-w / 2, w / 2, -far, -h / 2 + k / 2)
		lamp.Color, lamp.Brightness, lamp.Range = Color3.fromRGB(255, 190, 110), 1.6, 2.4
	else
		local floor = add(v3(w, h, k), cf(0, 0, -d / 2 + k / 2), INSIDE, 0)
		Paper.decal(floor, Enum.NormalId.Back, "cotton")
		lamp.Color, lamp.Brightness, lamp.Range = Color3.fromRGB(255, 220, 170), 0.9, 3.2
	end
	local bulb = add(v3(0.05, 0.05, 0.05), cf(0, 0.2, if window then 0.05 else 0.9), CARD, 0)
	bulb.Transparency = 1
	bulb.CastShadow = false
	lamp.Parent = bulb
	model.Parent = parent
	local parts, places = {}, {}
	for i, b in bits do
		parts[i], places[i] = b.part, cf()
	end
	return setmetatable({
		model = model,
		bits = bits,
		parts = parts,
		places = places,
		cframe = cf(),
		u = 0,
		way = -1,
		thing = nil,
		tall = 1,
		light = lamp,
		fall = fall,
		shown = 0,
	}, Box)
end

function Box.fill(self: Box, thing: Model?, tall: number)
	local old = self.thing
	if old then
		old:Destroy()
	end
	self.thing = thing
	if thing then
		-- as large as the tray allows
		local _, size = thing:GetBoundingBox()
		local s = math.min(H * 0.7 / size.Y, W * 0.46 / math.max(size.X, size.Z)) * thing:GetScale()
		thing:ScaleTo(s)
		thing.Parent = self.model
		self.tall = tall * s
	end
end
-- u = how far the sleeve is off, along x
function Box.place(self: Box, at: CFrame, u: number, turn: number?)
	self.cframe, self.u = at, u
	local off = cf(self.way * W * 0.965 * u, 0, 0)
	for i, b in self.bits do
		self.places[i] = if b.slides == 1 then at * off * b.at else at * b.at
	end
	Workspace:BulkMoveTo(self.parts, self.places, Enum.BulkMoveMode.FireCFrameChanged)
	local thing = self.thing
	if thing then
		-- closed it is out of sight behind the box, then it comes up out of the cotton
		local v = math.clamp((u - 0.12) / 0.5, 0, 1)
		v = v * v * (3 - 2 * v)
		thing:PivotTo(at * cf(self.shown * W, -self.tall / 2, -1.3 + 1.42 * v) * ang(0.12, math.pi + (turn or 0), 0))
	end
end
-- how the label is lit: the colour at the bright end and at the dark end, and from where (0 = from the left, 90 = from above)
function Box.lit(self: Box, near: Color3, far: Color3, from: number)
	self.fall.Color = ColorSequence.new(near, far)
	self.fall.Rotation = from
end
function Box.sleeve(self: Box): CFrame
	return self.cframe * cf(self.way * W * 0.965 * self.u, 0, D / 2)
end
return Box
