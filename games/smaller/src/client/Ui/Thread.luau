--!strict
-- A thread from one point of the screen to another, hanging through a little. Points in the units of its parent.
local Thread = { scale = 1 } -- a Path2D does not follow the UIScale of its screen, so we do it here
Thread.__index = Thread
export type Thread = typeof(setmetatable({} :: { dark: Path2D, light: Path2D }, Thread))

local function path(parent: Instance, colour: Color3, thick: number, z: number): Path2D
	local p = Instance.new("Path2D")
	p.Color3, p.Thickness, p.ZIndex, p.Visible = colour, thick, z, false
	p.Parent = parent
	return p
end
function Thread.new(parent: Instance, z: number, colour: Color3?): Thread
	return setmetatable({
		dark = path(parent, Color3.fromRGB(58, 32, 24), 5, z),
		light = path(parent, colour or Color3.fromRGB(233, 220, 192), 2.6, z + 1),
	}, Thread)
end
function Thread.lay(self: Thread, a: Vector2, b: Vector2, slack: number, pull: number?)
	local k = Thread.scale
	a, b = a * k, b * k
	local mid = (b - a) * 0.4
	local low = Vector2.new(pull or 0, slack) * k
	for i, p in { self.dark, self.light } do
		local off = if i == 1 then Vector2.new(1.5, 2) else Vector2.zero
		local ta, tb = mid + low, -mid + low
		p.Thickness = math.max(1.2, (if i == 1 then 5.5 else 3) * k)
		p:SetControlPoints({
			Path2DControlPoint.new(
				UDim2.fromOffset(a.X + off.X, a.Y + off.Y),
				UDim2.new(),
				UDim2.fromOffset(ta.X, ta.Y)
			),
			Path2DControlPoint.new(
				UDim2.fromOffset(b.X + off.X, b.Y + off.Y),
				UDim2.fromOffset(tb.X, tb.Y),
				UDim2.new()
			),
		})
		p.Visible = true
	end
end
function Thread.hide(self: Thread)
	self.dark.Visible, self.light.Visible = false, false
end
return Thread
