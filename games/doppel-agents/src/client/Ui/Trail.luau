--!strict
-- When the job is on another floor, a dance-step chart runs over the carpet and up or down the stairs.
-- The prints are pinned to the route, so they stay put while you walk past them.
local P = require(script.Parent.Parent.Palette)
local Cut = require(script.Parent.Cut)

local Trail = {}
local COUNT = 14
local STEP = 3.6

function Trail.create(gui: Instance): (path: { { number } }?, me: Vector3?, dt: number) -> ()
	local folder = Instance.new("Folder")
	folder.Name = "Trail"
	folder.Parent = workspace
	type Print = { pad: Part, face: SurfaceGui, sole: ImageLabel, at: number }
	local prints: { Print } = {}
	for i = 1, COUNT do
		local pad = Instance.new("Part")
		pad.Name = "Print"
		pad.Anchored = true
		pad.CanCollide, pad.CanQuery, pad.CanTouch, pad.CastShadow = false, false, false, false
		pad.Transparency = 1
		pad.Size = Vector3.new(1.5, 0.05, 3)
		pad.Parent = folder
		local face = Instance.new("SurfaceGui")
		face.Name = "Print" .. i
		face.Face = Enum.NormalId.Top
		face.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		face.CanvasSize = Vector2.new(80, 160)
		face.LightInfluence = 0
		face.Adornee = pad
		face.ResetOnSpawn = false
		face.Enabled = false
		face.Parent = gui.Parent
		local left = i % 2 == 0
		local function shape(grow: number): { number }
			local pts = {
				{ 40, 4 },
				{ 60, 14 },
				{ 68, 44 },
				{ 60, 78 },
				{ 52, 96 },
				{ 26, 96 },
				{ 18, 74 },
				{ 14, 40 },
				{ 24, 12 },
			}
			local out = {}
			for _, p in pts do
				local x = 40 + (p[1] - 40) * grow
				table.insert(out, if left then 80 - x else x)
				table.insert(out, 50 + (p[2] - 50) * grow)
			end
			return out
		end
		local function heel(g: number): { number }
			return {
				40 - 17 * g,
				126 - 18 * g,
				40 + 17 * g,
				126 - 18 * g,
				40 + 15 * g,
				128 + 22 * g,
				40 - 15 * g,
				128 + 22 * g,
			}
		end
		local sole = Cut.picture(face, if left then "printLeft" else "printRight", 80, 160, {
			{ poly = shape(1), color = P.ivory, shadow = 3 },
			{ poly = heel(1), color = P.ivory, shadow = 3 },
			{ poly = shape(0.76), color = P.teal },
			{ poly = heel(0.66), color = P.teal },
		}, 1.2)
		table.insert(prints, { pad = pad, face = face, sole = sole, at = -1 })
	end

	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.RespectCanCollide = true

	local points: { Vector3 } = {}
	local lengths: { number } = {} -- distance left to the goal from each point
	local held, key = 0, ""

	local function set(path: { { number } })
		local k = ""
		for _, p in path do
			k ..= math.floor(p[1]) .. "," .. math.floor(p[3]) .. ";"
		end
		if k == key then
			return
		end
		key = k
		points, lengths = {}, {}
		for _, p in path do
			table.insert(points, Vector3.new(p[1], p[2], p[3]))
		end
		local left = 0
		lengths[#points] = 0
		for i = #points - 1, 1, -1 do
			left += (points[i + 1] - points[i]).Magnitude
			lengths[i] = left
		end
		for _, p in prints do
			p.at = -1
		end
	end

	-- The point `left` studs before the goal, and the way the route runs there.
	local function sample(left: number): (Vector3, Vector3)
		for i = 1, #points - 1 do
			if left <= lengths[i] and left >= lengths[i + 1] then
				local way = points[i + 1] - points[i]
				local len = math.max(way.Magnitude, 0.01)
				return points[i] + way * ((lengths[i] - left) / len), way.Unit
			end
		end
		return points[#points], Vector3.zAxis
	end

	local clock = 0
	local shown = false
	local lastLit = -1
	local cachedCrowd: Instance? = nil
	local people: { Instance } = { folder }
	return function(path: { { number } }?, me: Vector3?, dt: number)
		clock += dt
		if path and #path > 1 then
			set(path)
			held = 1.5
		else
			held -= dt -- half way up the stairs no room claims you
		end
		if held <= 0 or not me or #points < 2 then
			if shown then
				shown = false
				lastLit = -1
				for _, p in prints do
					p.face.Enabled = false
					p.at = -1
				end
				key = ""
			end
			return
		end
		shown = true
		-- Where on the route am I?
		local feet = me - Vector3.new(0, 3, 0)
		local best, bestLeft = math.huge, 0
		for i = 1, #points - 1 do
			local way = points[i + 1] - points[i]
			local t = math.clamp((feet - points[i]):Dot(way) / math.max(way:Dot(way), 0.01), 0, 1)
			local gap = (points[i] + way * t - feet).Magnitude
			if gap < best - 0.5 then
				best = gap
				bestLeft = lengths[i] - way.Magnitude * t
			end
		end
		local first = math.floor((bestLeft - 2) / STEP)
		local lit = math.floor(clock * 9) % (COUNT + 5)
		local litChanged = lit ~= lastLit
		lastLit = lit
		if not (cachedCrowd and cachedCrowd.Parent) then
			cachedCrowd = workspace:FindFirstChild("Crowd")
			table.clear(people)
			table.insert(people, folder)
			if cachedCrowd then
				table.insert(people, cachedCrowd)
			end
			ray.FilterDescendantsInstances = people
		end
		for n = 0, COUNT - 1 do
			local number = first - n
			local p = prints[number % COUNT + 1]
			if number < 1 then
				if p.face.Enabled then
					p.face.Enabled = false
				end
				p.at = -1
				continue
			end
			local moved = p.at ~= number
			if moved then
				p.at = number
				local at, way = sample(number * STEP)
				local flat = Vector3.new(way.X, 0, way.Z)
				flat = if flat.Magnitude > 0.05 then flat.Unit else Vector3.zAxis
				local right = flat:Cross(Vector3.yAxis)
				local spot = at + right * (if number % 2 == 0 then -0.85 else 0.85)
				local hit = workspace:Raycast(spot + Vector3.new(0, 4, 0), Vector3.new(0, -9, 0), ray)
				local steep = math.abs(way.Y) > 0.1
				local good = hit ~= nil
					and hit.Normal.Y > 0.5
					and math.abs(hit.Position.Y - at.Y) < (if steep then 4 else 1.2)
				p.face.Enabled = good
				if good and hit then
					local up = hit.Normal
					local z = -(flat - up * flat:Dot(up)).Unit
					p.pad.CFrame = CFrame.fromMatrix(hit.Position + up * 0.06, up:Cross(z), up, z)
				end
			end
			if litChanged or moved then
				local ahead = lit - n
				p.sole.ImageTransparency = if ahead == 0 then 0 elseif ahead == 1 then 0.12 else 0.32
				p.sole.Size = if ahead == 0 then UDim2.fromScale(1, 1) else UDim2.fromScale(0.86, 0.86)
				p.sole.Position = if ahead == 0 then UDim2.fromScale(0, 0) else UDim2.fromScale(0.07, 0.07)
			end
		end
	end
end

return Trail
