--!strict
--[[ Drawing: what the kids drew for the best worker: somebody of the crew with the stripe of the coat, doing what helped most.
  Drawing.put(parent, animal, stripe, what, line, x, y, z?) -> Frame     300 x 372 units
  Drawing.model(animal, stripe, what, line) -> Model                     1.5 x 1.86 studs, to pin up in the bus ]]
local Color = Color3.fromHex
local Look = require(script.Parent.Look)
local Set = require(script.Parent.Set)
local StockNew = require(script.Parent.StockNew)

local Drawing = {}

function Drawing.put(
	parent: Instance,
	animal: string,
	stripe: number,
	what: string,
	line: string,
	x: number,
	y: number,
	z: number?
): Frame
	local f = Set.frame(parent, "Drawing", 300, 372, x, y, z)
	Set.image(f, "kidpaper", 150, 186, 1)
	Set.image(f, "dr_scene", 146, 156, 2, 0.9)
	Set.image(f, "dr_" .. (if StockNew.animals[animal] then animal else "bear"), 146, 156, 3, 0.9)
	Set.image(f, "dr_stripe", 146, 156, 4, 0.9, Look.STRIPE[stripe])
	if StockNew.props[what] then
		Set.image(f, "dr_p_" .. what, 146, 156, 5, 0.9)
	end
	if line ~= "" then
		local l = Set.text(f, line, 27, Color("C2402E"), 146, 318, 250, 52, { font = Look.HAND, z = 6, line = 0.86 })
		l.Name = "Line"
		l.Rotation = -1.6
	end
	return f
end

function Drawing.model(animal: string, stripe: number, what: string, line: string): Model
	local m = Instance.new("Model")
	m.Name = "Drawing"
	local p = Instance.new("Part")
	p.Name = "Paper"
	p.Size = Vector3.new(1.5, 1.86, 0.02)
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = Vector2.new(300, 372)
	g.LightInfluence = 0.7
	g.MaxDistance = 70
	Drawing.put(g, animal, stripe, what, line, 150, 186)
	g.Parent = p
	p.Parent = m
	m.PrimaryPart = p
	return m
end

return Drawing
