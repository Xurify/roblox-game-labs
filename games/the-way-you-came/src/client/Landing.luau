--!strict
-- The staircase between two floors. A table, a lamp, the dollhouse, and steps that always go up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared.Config)
local Build = require(script.Parent.House.Build)
local Make = require(script.Parent.House.Make)
local Moods = require(script.Parent.House.Moods)
local Patterns = require(script.Parent.House.Patterns)
local Furniture = require(script.Parent.House.Furniture)
local Dollhouse = require(script.Parent.Dollhouse)

local Landing = {}
Landing.__index = Landing

local part = Make.part
local v3, cf = Vector3.new, CFrame.new
local Mat = Enum.Material
local W, D, TOP = 30, 40, 26
local RISE = Config.Rise
local TALL = RISE + 10

export type Landing = typeof(setmetatable(
	{} :: {
		folder: Folder,
		origin: Vector3,
		mood: Moods.Mood,
		entry: { x: number, z: number, nx: number, nz: number }?,
		doll: Dollhouse.Dollhouse?,
		table: CFrame,
	},
	Landing
))

-- entry: the doorway you came through, measured from the staircase's own corner. nil when you woke up here.
function Landing.new(origin: Vector3, moodName: string, entry: any, paperName: string, parent: Instance): Landing
	local m = Moods[moodName] or Moods.moss
	local into = Instance.new("Folder")
	into.Name = "Landing"
	local o = cf(origin)
	local paper = Patterns.paper(paperName)
	local b: any = { mood = m }
	for _, s in Build.sides({ x = 0, z = 0, w = 3, d = 4 }) do
		local gaps: { any } = {}
		local taken: { number } = {}
		if entry then
			local p = s.cf:PointToObjectSpace(v3(entry.x, 0, entry.z))
			if math.abs(p.Z) < 0.1 and math.abs(p.X) <= s.len / 2 then
				table.insert(gaps, { x = p.X, half = 2.2, low = 0, high = 9.3, what = "door" })
				table.insert(taken, p.X)
			end
		end
		if s.face == 2 then
			local p = s.cf:PointToObjectSpace(v3(TOP, 0, D))
			table.insert(gaps, { x = p.X, half = 2.2, low = RISE, high = RISE + 7.7, what = "none" })
		else
			-- one tall window in every wall that has room for it
			local p = s.cf:PointToObjectSpace(v3(if s.face == 0 then 15 else 0, 0, 15))
			local x = if s.face == 0 then 0 else p.X
			local ok = true
			for _, t in taken do
				if math.abs(t - x) < 6.5 then
					ok = false
				end
			end
			if ok then
				table.insert(gaps, { x = x, half = 3, low = 6.5, high = 18, what = "window" })
			end
		end
		Build.wall(b, into, o * s.cf, s.len, gaps, paper, 0, TALL)
	end
	-- frame of the upper door
	for s = -1, 1, 2 do
		part(into, v3(0.62, 8, 0.4), o * cf(TOP + s * 2.46, RISE + 4, D - 0.62), m.trim, Mat.Wood)
	end
	part(into, v3(6, 0.7, 0.5), o * cf(TOP, RISE + 8, D - 0.66), m.trim, Mat.Wood)
	local floor = part(into, v3(W, 1, D), o * cf(W / 2, -0.5, D / 2), m.floor, Mat.Wood, true)
	Make.texture(floor, Enum.NormalId.Top, Patterns.boards(), 7, m.floor)
	part(into, v3(W, 1, D), o * cf(W / 2, TALL + 0.5, D / 2), m.ceiling, Mat.SmoothPlastic, true)
	-- steps, west to east along the north wall
	local X0, RUN, ZA, ZB = 5, 16, 31, 39.5
	local n = RISE
	local each = RUN / n
	local mid, wide = (ZA + ZB) / 2, ZB - ZA
	for i = 1, n do
		local x = X0 + (i - 0.5) * each
		part(
			into,
			v3(each, i - 0.1, wide),
			o * cf(x, (i - 0.1) / 2, mid),
			if i % 2 == 0 then m.dark else m.dark:Lerp(m.trim, 0.06),
			Mat.Wood
		)
		part(
			into,
			v3(each + 0.22, 0.16, wide + 0.2),
			o * cf(x - 0.08, i - 0.05, mid),
			m.trim:Lerp(m.floor, 0.45),
			Mat.Wood
		)
		part(into, v3(each + 0.04, 0.08, 4.6), o * cf(x, i + 0.04, mid), m.rugA, Mat.Fabric)
		part(
			into,
			v3(0.08, 1, 4.6),
			o * cf(x - each / 2 - 0.05, i - 0.5, mid),
			m.rugA:Lerp(Color3.new(0, 0, 0), 0.2),
			Mat.Fabric
		)
		local bar = part(
			into,
			v3(3, 0.26, 0.26),
			o * cf(x, i + 1.5, ZA + 0.2) * CFrame.Angles(0, 0, math.pi / 2),
			m.trim,
			Mat.Wood
		)
		bar.Shape = Enum.PartType.Cylinder
	end
	local wedge = Instance.new("WedgePart")
	wedge.Anchored = true
	wedge.Transparency = 1
	wedge.Size = v3(wide, RISE, RUN)
	wedge.CFrame = o * CFrame.lookAt(v3(X0 + RUN / 2, RISE / 2, mid), v3(X0 - 10, RISE / 2, mid))
	wedge.Parent = into
	part(
		into,
		v3(W - 0.5 - X0 - RUN, 1, wide),
		o * cf((W - 0.5 + X0 + RUN) / 2, RISE - 0.5, mid),
		m.floor,
		Mat.Wood,
		true
	)
	part(
		into,
		v3(W - 0.5 - X0 - RUN, RISE - 1, 0.4),
		o * cf((W - 0.5 + X0 + RUN) / 2, (RISE - 1) / 2, ZA + 0.2),
		m.dark,
		Mat.Wood,
		true
	)
	part(into, v3(RUN, 0.1, 0.1), o * cf(0, -40, 0), m.dark)
	local slope = math.atan2(RISE, RUN)
	local long = math.sqrt(RISE * RISE + RUN * RUN)
	part(
		into,
		v3(long, 0.34, 0.5),
		o * cf(X0 + RUN / 2, RISE / 2 + 3.4, ZA + 0.2) * CFrame.Angles(0, 0, slope),
		m.floor,
		Mat.Wood
	)
	local guard = part(
		into,
		v3(long - 2, 5, 0.3),
		o * cf(X0 + RUN / 2 + 1, RISE / 2 + 3, ZA + 0.2) * CFrame.Angles(0, 0, slope),
		m.dark,
		nil,
		true
	)
	guard.Transparency = 1
	guard.CanQuery = false
	local px = X0 + RUN
	part(into, v3(W - 0.5 - px, 0.34, 0.5), o * cf((W - 0.5 + px) / 2, RISE + 3.2, ZA + 0.2), m.floor, Mat.Wood)
	local rail = part(into, v3(W - 0.5 - px, 4, 0.3), o * cf((W - 0.5 + px) / 2, RISE + 2, ZA + 0.2), m.dark, nil, true)
	rail.Transparency = 1
	rail.CanQuery = false
	for i = 0, 6 do
		local bar = part(
			into,
			v3(3.1, 0.26, 0.26),
			o * cf(px + 0.6 + i * 1.25, RISE + 1.55, ZA + 0.2) * CFrame.Angles(0, 0, math.pi / 2),
			m.trim,
			Mat.Wood
		)
		bar.Shape = Enum.PartType.Cylinder
	end
	for _, p in { v3(X0 - 0.4, 0, ZA + 0.2), v3(px + 0.1, RISE, ZA + 0.2) } do
		part(into, v3(0.8, 4.4, 0.8), o * cf(p + v3(0, 2.2, 0)), m.floor, Mat.Wood)
		part(into, Vector3.one * 1.1, o * cf(p + v3(0, 4.8, 0)), m.floor, Mat.Wood).Shape = Enum.PartType.Ball
	end
	-- table and lamp
	local tableAt = o * cf(15, 3.1, 15)
	Furniture.stand(m, o * cf(15, 0, 15), into)
	part(into, v3(0.08, TALL - 14, 0.08), o * cf(15, (TALL + 14) / 2, 14.4), Color3.fromRGB(40, 34, 30), Mat.Metal)
	local shade = part(into, v3(3.2, 1.2, 3.2), o * cf(15, 13.6, 14.4), m.shade, Mat.Neon)
	shade.CastShadow = false
	Furniture.hanging(shade, m)
	local bulb = part(into, v3(0.2, 0.2, 0.2), o * cf(15, 12.8, 14.4), m.shade)
	bulb.Transparency = 1
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Bottom
	spot.Angle = 96
	spot.Range = 26
	spot.Brightness = 3
	spot.Color = m.light
	spot.Shadows = true
	spot.Parent = bulb
	local glow = Instance.new("PointLight")
	glow.Range = 24
	glow.Brightness = 0.55
	glow.Color = m.light
	glow.Parent = bulb
	local up = part(into, v3(0.2, 0.2, 0.2), o * cf(TOP - 1, RISE + 8.8, D - 4), m.shade)
	up.Transparency = 1
	local upl = Instance.new("PointLight")
	upl.Range = 18
	upl.Brightness = 0.8
	upl.Color = m.light
	upl.Parent = up
	into.Parent = parent
	return setmetatable(
		{ folder = into, origin = origin, mood = m, entry = entry, doll = nil :: any, table = tableAt },
		Landing
	) :: any
end

function Landing.model(self: Landing, house: any)
	if not self.doll then
		self.doll = Dollhouse.new(house, self.table, 10.4, self.folder)
	end
end

-- Closes the way back for good: the old floor behind this door is about to disappear.
function Landing.seal(self: Landing)
	local e = self.entry
	if not e then
		return
	end
	local at = cf(self.origin + v3(e.x, 0, e.z)) * CFrame.lookAt(Vector3.zero, v3(-e.nx, 0, -e.nz)).Rotation
	Build.leaf({ mood = self.mood } :: any, self.folder, at, "stairs")
	local back = part(
		self.folder,
		v3(4.6, 9.6, 0.2),
		at * cf(0, 4.7, -0.45),
		Color3.fromRGB(12, 12, 20),
		Mat.SmoothPlastic,
		true
	)
	back.CastShadow = true
	local pane = part(self.folder, v3(4.1, 1.35, 0.1), at * cf(0, 8.55, 0), Color3.fromRGB(40, 52, 82), Mat.Neon)
	pane.CastShadow = false
	part(self.folder, v3(4.4, 0.3, 0.7), at * cf(0, 7.75, 0), self.mood.trim, Mat.Wood)
end

function Landing.top(self: Landing): Vector3
	return self.origin + v3(TOP, RISE, D)
end

function Landing.destroy(self: Landing)
	self.folder:Destroy()
end

return Landing
