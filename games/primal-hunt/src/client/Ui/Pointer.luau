--!strict
-- A dab of paint that sits on something out in the world, and slides along the screen edge when you look away.
local RunService = game:GetService("RunService")

local Brush = require(script.Parent.Brush)
local Motion = require(script.Parent.Parent.Kit.Motion)

local Pointer = {}

export type Pointer = {
	at: Vector3?,
	near: number, -- hide when closer than this
	words: string,
	root: Frame,
	color: (Color3) -> (),
	pop: () -> (),
}

local list: { any } = {}
local U, V = UDim2.new, Vector2.new

function Pointer.new(canvas: Frame, icon: string, color: Color3, size: number?): Pointer
	local s = size or 58
	local root = Brush.box(canvas, { size = UDim2.fromOffset(s, s), anchor = V(0.5, 0.5), z = 3 }, "Pointer")
	root.Visible = false
	local arrow = Brush.box(root, { anchor = V(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5) }, "Turn")
	local tip = Brush.art(arrow, "arrow", {
		size = UDim2.fromOffset(s * 0.42, s * 0.42),
		pos = U(1, s * 0.16, 0.5, 0),
		anchor = V(0.5, 0.5),
	}, color)
	Brush.art(
		root,
		"daub",
		{ size = UDim2.fromScale(1.16, 1.16), pos = UDim2.fromScale(0.5, 0.54), anchor = V(0.5, 0.5), z = 2 },
		Brush.Soot,
		0.25
	)
	local dab = Brush.art(root, "daub", { z = 3 }, color)
	Brush.art(
		root,
		icon,
		{ size = UDim2.fromScale(0.6, 0.6), pos = UDim2.fromScale(0.5, 0.5), anchor = V(0.5, 0.5), z = 4 },
		Brush.Bone
	)
	local label = Brush.text(
		root,
		"",
		{ size = UDim2.fromOffset(300, 38), pos = U(0.5, 0, 1, 4), anchor = V(0.5, 0), z = 4 },
		{
			size = 31,
			face = Brush.Strong,
			align = "center",
			outline = 2,
		}
	)
	local p: any =
		{ at = nil, near = 0, words = "", root = root, canvas = canvas, arrow = arrow, tip = tip, label = label }
	function p.color(c: Color3)
		dab.ImageColor3 = c
		tip.ImageColor3 = c
	end
	function p.pop()
		Motion.pop(root, 1)
	end
	table.insert(list, p)
	return p
end

local eye = Vector3.zero
function Pointer.from(pos: Vector3)
	eye = pos
end

RunService.RenderStepped:Connect(function()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local k = Brush.scale()
	for _, p in list do
		local at: Vector3? = p.at
		local canvas: Frame = p.canvas
		if at == nil or not canvas.Visible then
			if p.root.Visible then
				p.root.Visible = false
			end
			continue
		end
		local dxFlat, dzFlat = at.X - eye.X, at.Z - eye.Z
		local away = math.sqrt(dxFlat * dxFlat + dzFlat * dzFlat)
		if away < p.near then
			if p.root.Visible then
				p.root.Visible = false
			end
			continue
		end
		local size = canvas.AbsoluteSize
		local w, h = size.X / k, size.Y / k
		local rel = cam.CFrame:PointToObjectSpace(at)
		local seen = cam:WorldToViewportPoint(at)
		local x, y = (seen.X - canvas.AbsolutePosition.X) / k, seen.Y / k
		local inside = rel.Z < 0 and x > 70 and x < w - 70 and y > 90 and y < h - 190
		if not inside then
			local dx, dy = rel.X, -rel.Y
			if rel.Z > 0 then
				dy = math.abs(dy) + 4
			end
			local len = math.max(1e-3, math.sqrt(dx * dx + dy * dy))
			dx, dy = dx / len, dy / len
			local rx, ry = w / 2 - 84, h / 2 - 170
			local t = math.min(rx / math.max(math.abs(dx), 1e-3), ry / math.max(math.abs(dy), 1e-3))
			x, y = w / 2 + dx * t, h / 2 + dy * t - 20
			p.arrow.Rotation = math.deg(math.atan2(dy, dx))
		end
		if math.abs(x - w / 2) < 520 then
			y = math.max(y, 262) -- the beast's hide and the spoken line own the top
		end
		if p.arrow.Visible ~= not inside then
			p.arrow.Visible = not inside
		end
		p.root.Position = UDim2.fromOffset(x, y)
		if not p.root.Visible then
			p.root.Visible = true
		end
		local words = if p.words ~= ""
			then p.words .. "  " .. math.floor(away / 3.2) .. " m"
			else math.floor(away / 3.2) .. " m"
		if p.label.Text ~= words then
			p.label.Text = words
		end
		-- near an edge the words lean back into the picture
		local half = p.label.TextBounds.X / k / 2 + 14
		p.label.Position = U(0.5, math.clamp(x, half, math.max(half, w - half)) - x, 1, 4)
	end
end)

return Pointer
