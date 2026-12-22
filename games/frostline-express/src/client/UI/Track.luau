--!strict
-- Track: pins a piece of interface to a place in the world, and keeps it on screen when that place is not.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Track = {}

-- The player's own body on screen: centre and half size, so nothing important lands on top of it or behind it.
local function body(cam: Camera): (Vector2?, Vector2?)
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil, nil
	end
	local p = cam:WorldToViewportPoint(root.Position + Vector3.new(0, 0.6, 0))
	if p.Z < 0.5 then
		return nil, nil
	end
	local perStud = cam.ViewportSize.Y / (2 * p.Z * math.tan(math.rad(cam.FieldOfView) / 2))
	return Vector2.new(p.X, p.Y), Vector2.new(1.7, 3.8) * perStud
end

-- Where to draw something `half` pixels big for the world point `at`. The angle is set when the point is out of view.
function Track.place(at: Vector3, half: Vector2, clearBody: boolean): (Vector2, number?)
	local cam = Workspace.CurrentCamera
	if not cam then
		return Vector2.zero, nil
	end
	local v = cam.ViewportSize
	local p = cam:WorldToViewportPoint(at)
	local spot = Vector2.new(p.X, p.Y)
	local top, bottom = v.Y * 0.235 + half.Y, v.Y * 0.8 - half.Y
	local left, right = v.X * 0.04 + half.X, v.X * 0.96 - half.X
	local angle: number? = nil
	if p.Z <= 0.2 then
		local o = cam.CFrame:PointToObjectSpace(at)
		spot = Vector2.new(if o.X >= 0 then right else left, v.Y * 0.52)
		angle = if o.X >= 0 then 90 else -90
	elseif p.X < 0 or p.X > v.X or p.Y < 0 or p.Y > v.Y then
		local d = spot - v / 2
		angle = math.deg(math.atan2(d.X, -d.Y))
	end
	spot = Vector2.new(math.clamp(spot.X, left, right), math.clamp(spot.Y, top, bottom))
	if clearBody then
		local mid, size = body(cam)
		if mid and size then
			local gap = Vector2.new(size.X + half.X + 10, size.Y + half.Y)
			local d = spot - mid
			if math.abs(d.X) < gap.X and math.abs(d.Y) < gap.Y then
				local side = if d.X >= 0 then 1 else -1
				spot = Vector2.new(math.clamp(mid.X + side * gap.X, left, right), spot.Y)
			end
		end
	end
	return spot, angle
end

return Track
