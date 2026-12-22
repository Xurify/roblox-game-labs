--!strict
-- ClearView: whatever stands between the lens and the player's own toy, or leans into the lens, thins out.
local ClearView = {}

local things: { [BasePart]: boolean } = {}
local level: { [BasePart]: number } = {}
local want: { [BasePart]: boolean } = {}
local clock = 0

function ClearView.add(part: BasePart): () -> ()
	things[part] = true
	return function()
		things[part] = nil
		level[part] = nil
		want[part] = nil
	end
end

local function gap(p: BasePart, at: Vector3): number
	local l, h = p.CFrame:PointToObjectSpace(at), p.Size / 2
	local x = math.max(math.abs(l.X) - h.X, 0)
	local y = math.max(math.abs(l.Y) - h.Y, 0)
	local z = math.max(math.abs(l.Z) - h.Z, 0)
	return math.sqrt(x * x + y * y + z * z)
end

local function blocks(p: BasePart, eye: Vector3, toy: Vector3): boolean
	if gap(p, eye) < 2.6 then
		return true
	end
	for i = 1, 6 do
		-- stop short of the toy, so its neighbours on the floor stay solid
		if gap(p, eye:Lerp(toy, i / 6 * 0.72)) < 0.5 then
			return true
		end
	end
	return false
end

-- toy = nil gives everything back.
function ClearView.step(eye: Vector3, toy: Vector3?, dt: number)
	clock -= dt
	if toy == nil then
		table.clear(want)
	elseif clock <= 0 then
		clock = 0.1
		table.clear(want)
		local reach = (toy - eye).Magnitude + 14
		for p in things do
			if (p.Position - eye).Magnitude < reach and blocks(p, eye, toy) then
				want[p] = true
				level[p] = level[p] or 0
			end
		end
	end
	for p, k in level do
		local goal = if want[p] then 0.86 else 0
		local now = k + (goal - k) * math.min(1, dt * 9)
		if goal == 0 and now < 0.02 then
			level[p] = nil
			p.LocalTransparencyModifier = 0
		else
			level[p] = now
			p.LocalTransparencyModifier = now
		end
	end
end

return ClearView
