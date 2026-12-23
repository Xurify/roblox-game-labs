--!strict
-- Float: interface pinned to a point in the world. It is projected onto a screen layer, so it is always crisp,
-- never hidden behind a sail, and can be kept inside the window.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local Theme = require(script.Parent.Parent.Theme)

local Float = {}

export type Anchor = Vector3 | BasePart | Attachment
type Item = { at: Anchor, lift: number, keep: boolean }

local canvas: Frame? = nil
local canvasScale: UIScale? = nil
local items: { [Frame]: Item } = {}

local function spot(at: Anchor): Vector3
	if typeof(at) == "Vector3" then
		return at
	elseif at:IsA("Attachment") then
		return at.WorldPosition
	end
	return (at :: BasePart).Position
end

local function step()
	if next(items) == nil then
		return
	end
	local c = canvas
	local cam = workspace.CurrentCamera
	if not c or not cam then
		return
	end
	if not canvasScale or canvasScale.Parent ~= c then
		canvasScale = c:FindFirstChildWhichIsA("UIScale")
	end
	local s = if canvasScale then canvasScale.Scale else 1
	local view = c.AbsoluteSize
	local origin = c.AbsolutePosition
	local inset = GuiService:GetGuiInset()
	for f, it in items do
		local v = cam:WorldToViewportPoint(spot(it.at) + Vector3.yAxis * it.lift)
		if v.Z <= 0.5 then
			if f.Visible then
				f.Visible = false
			end
			continue
		end
		local x, y = v.X - origin.X, v.Y - origin.Y - inset.Y
		if it.keep then
			local half = f.AbsoluteSize / 2
			x = math.clamp(x, half.X + 12, math.max(view.X - half.X - 12, half.X + 12))
			y = math.clamp(y, half.Y + 110 * s, math.max(view.Y - half.Y - 150 * s, half.Y + 110 * s))
		end
		f.Position = UDim2.fromOffset(x / s, y / s)
		if not f.Visible then
			f.Visible = true
		end
	end
end

-- `lift` is studs above the anchor. `keep` holds it inside the window, clear of the compass and the lower HUD.
function Float.new(at: Anchor, width: number, height: number, lift: number?, keep: boolean?): Frame
	if not canvas then
		canvas = Theme.canvas("Float", 8)
		RunService:BindToRenderStep("Float", Enum.RenderPriority.Last.Value, step)
	end
	local f = Theme.frame(canvas, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(width, height),
		Visible = false,
	})
	items[f] = { at = at, lift = lift or 0, keep = keep == true }
	return f
end

function Float.move(f: Frame, at: Anchor)
	local it = items[f]
	if it then
		it.at = at
	end
end

function Float.drop(f: Frame)
	items[f] = nil
	f:Destroy()
end

return Float
