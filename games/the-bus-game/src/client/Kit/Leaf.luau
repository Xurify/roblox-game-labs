--!strict
--[[ Leaf: the soft tones of everything that has leaves: light on top, its own colour in the middle, a cooler one below. Without
them a crown is one flat ball, and single leaves in other colours look like crumbs on it. Below it is even a little
brighter, as if the sunny grass shone up into it: whoever stands on the road looks at a crown from below, and there the engine
gives it no sun at all.
  Leaf.tone(col, k)               k: -1 under the crown, 0 its middle, 1 its top
  Leaf.paint(b, from, at, high)   paints what was added to a builder after corner `from`. high = half its height ]]
local Leaf = {}

local SUN, SHADE = Color3.fromRGB(255, 232, 150), Color3.fromRGB(104, 122, 112)

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function times(col: Color3, k: number): Color3
	return Color3.new(math.min(col.R * k, 1), math.min(col.G * k, 1), math.min(col.B * k, 1))
end

function Leaf.tone(col: Color3, k: number): Color3
	local down, up = smooth(0.1, -0.7, k), smooth(0.15, 0.8, k)
	return times(col, 1 + 0.12 * down + 0.06 * up):Lerp(SHADE, 0.2 * down):Lerp(SUN, 0.16 * up)
end

function Leaf.paint(b: any, from: number, at: Vector3, high: number)
	for i = from, #b.p do
		b.c[i] = Leaf.tone(b.c[i], (b.p[i].Y - at.Y) / high)
	end
end

return Leaf
