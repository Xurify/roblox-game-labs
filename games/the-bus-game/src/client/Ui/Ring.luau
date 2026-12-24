--!strict
--[[ Ring: a ring that runs out, green, then yellow, then red.
  local r = Ring.new(parent, z?)     fills its parent (scale)
  r.set(k)      1 = full, 0 = over        r.frame ]]
local Goods = require(script.Parent.Goods)
local Ring = {}
export type Ring = { frame: Frame, set: (number) -> () }
local FULL, HALF, LAST = Color3.fromHex("7FD08A"), Color3.fromHex("F6BE3A"), Color3.fromHex("EC4A34")

function Ring.new(parent: Instance, z: number?): Ring
	local f = Instance.new("Frame")
	f.Name = "Ring"
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(1, 1)
	f.ZIndex = z or 1
	f.Parent = parent
	local function piece(name: string, order: number): ImageLabel
		local l = Goods.image(f, name, 0, 0)
		l.Position = UDim2.fromScale(0.5, 0.5)
		l.Size = UDim2.fromScale(1, 1)
		l.ZIndex = order
		return l
	end
	piece("ring_back", 1)
	local halves = { piece("ring_right", 2), piece("ring_left", 2) }
	local cuts: { UIGradient } = {}
	for i, l in halves do
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.497, 0),
			NumberSequenceKeypoint.new(0.503, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = l
		cuts[i] = g
	end
	local last = -1
	local r = { frame = f }
	function r.set(k: number)
		k = math.clamp(k, 0, 1)
		if math.abs(k - last) < 0.004 then
			return
		end
		last = k
		-- runs backwards like a clock that is taken away: first the right half from the top, then the left one
		cuts[1].Rotation = 180 + math.clamp((1 - k) * 360, 0, 180)
		cuts[2].Rotation = math.clamp((1 - k) * 360 - 180, 0, 180)
		local c = if k > 0.5
			then HALF:Lerp(FULL, (k - 0.5) * 2)
			else LAST:Lerp(HALF, math.clamp((k - 0.15) * 2.86, 0, 1))
		halves[1].ImageColor3, halves[2].ImageColor3 = c, c
	end
	r.set(1)
	return r
end

return Ring
