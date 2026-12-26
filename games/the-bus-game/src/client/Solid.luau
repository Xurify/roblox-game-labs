--!strict
--[[ Solid: what you bump into outside the bus. Everything drawn on a player's computer passes through people; this puts plain
invisible boxes where the drawn things stand, on the computer of the player who walks there, and only while the bus stands.
The boxes come from the carved shapes themselves (Shared/Sim/Walls), so a wall is where you see a wall.
  Solid.start(kit)                          once; from then on it looks after itself
  Solid.area("home" | "hall" | "station")   a floor of squares for one kind of place, and Solid.free(g, frame) its free ways
  Solid.add(model, frame, boxes, o)         boxes of a model that is rolled in: { x0, z0, x1, z1, y0?, y1? } on its frame. They
                                            are there while the model stands at its place
  Solid.mark(part, builder)                 a thing of the road: its boxes travel with the template as an attribute
  Solid.bounds() -> Rect?                   how far one can walk now (x, z), or nil while the bus drives
Round everything stands an edge nobody can see, a step behind the hedge or wall that you do see. Who gets out all the same is
set back beside the bus. ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Walls = require(ReplicatedStorage.Shared.Sim.Walls)
local Surface = require(script.Parent.Kit.Surface)

local Solid = {}
local v3, cf = Vector3.new, CFrame.new
local GROUND, HIGH = BusPlan.GROUND, 14
Solid.KNEE, Solid.HEAD = 1.15, 5.2 -- studs over the floor; what is lower is stepped over, what is higher hangs over you

type Box = { number }
type Entry = {
	model: Instance,
	at: () -> CFrame?,
	frame: CFrame,
	boxes: { Box },
	folder: Folder?,
	was: Vector3?,
}
local entries: { Entry } = {}
local root: Folder? = nil
local edge: { Part } = {}
local passing: Folder? = nil -- things of the road beside the standing bus
local kit: any = nil
local now: Rect? = nil

local function box(parent: Instance, at: CFrame, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = "Wall"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, true, false, false, false
	p.Transparency = 1
	p.Size, p.CFrame = size, at
	p.CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0) -- you slide along it, you never stick
	p.Parent = parent
	return p
end
local function fill(parent: Instance, frame: CFrame, boxes: { Box })
	for _, b in boxes do
		local y0, y1 = b[5] or -2, b[6] or HIGH
		box(
			parent,
			frame * cf((b[1] + b[3]) / 2, (y0 + y1) / 2, (b[2] + b[4]) / 2),
			v3(b[3] - b[1], y1 - y0, b[4] - b[2])
		)
	end
end

-- ---------------------------------------------------------------- the ways that are always free (in the world, bus at 0,0,0)
local function flat(p: Vector3): Vector3
	return v3(p.X, 0, p.Z)
end
Solid.BUS_WAYS = {} :: { { Vector3 } }
Solid.WAYS = {} :: { { Vector3 } }
do
	local out = flat(BusPlan.STEP_OUT.Position)
	local bus = Solid.BUS_WAYS
	table.insert(bus, { v3(9, 0, -16), out })
	table.insert(bus, { out, v3(13.4, 0, -30), v3(5, 0, -29), v3(-6, 0, -29) }) -- round the nose
	table.insert(bus, { v3(13.4, 0, -30), v3(9, 0, -37), v3(-6, 0, -37) })
	table.insert(bus, { out, v3(12.6, 0, -8), v3(12.6, 0, 24) }) -- along the right side
	local ways = Solid.WAYS
	for _, w in bus do
		table.insert(ways, w)
	end
	table.insert(ways, { out, flat(BusPlan.FRONT_DOOR.Position) - v3(1.2, 0, 0) })
	for _, list in { BusPlan.CARD_SPOTS, BusPlan.CREW_OUT, { BusPlan.LINE_FROM } } do
		for _, p in list do
			table.insert(ways, { out, flat(p) })
		end
	end
end
Solid.STATION = {
	{ v3(12.6, 0, 7.25), flat(BusPlan.PETROL) - v3(2.6, 0, 0) },
	{ flat(BusPlan.STEP_OUT.Position), v3(17, 0, -5), flat(BusPlan.LOO) },
}

-- frame: where the floor of the squares lies in the world
function Solid.free(g: Walls.Walls, frame: CFrame, more: { { Vector3 } }?, busOnly: boolean?)
	for _, list in { if busOnly then Solid.BUS_WAYS else Solid.WAYS, more or {} } do
		for _, way in list do
			for i = 1, #way - 1 do
				local a, b = frame:PointToObjectSpace(way[i]), frame:PointToObjectSpace(way[i + 1])
				g:way(a.X, a.Z, b.X, b.Z, 1.75)
			end
		end
	end
end

-- ---------------------------------------------------------------- places
function Solid.add(model: Instance, frame: CFrame, boxes: { Box }, at: (() -> CFrame?)?)
	table.insert(entries, {
		model = model,
		frame = frame,
		boxes = boxes,
		at = at or function(): CFrame?
			return if model:IsA("Model") then model:GetPivot() else CFrame.identity
		end,
	})
end

-- ---------------------------------------------------------------- things of the road
function Solid.mark(part: BasePart, b: { p: { Vector3 }, f: { number } }, knee: number?)
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, p in b.p do
		lo, hi = lo:Min(p), hi:Max(p)
	end
	local g =
		Walls.new({ math.max(lo.X, -30), math.max(lo.Z, -30), math.min(hi.X, 30) + 0.5, math.min(hi.Z, 30) + 0.5 })
	g:mark(b.p, b.f, knee or 1.7, 5.4)
	local list = {}
	for _, r in g:boxes() do
		for _, n in r do
			table.insert(list, string.format("%.1f", n))
		end
	end
	if #list > 0 then
		part:SetAttribute("Solid", table.concat(list, " "))
	end
end

local read: { [string]: { Box } } = {}
local function boxesOf(text: string): { Box }
	local list = read[text]
	if not list then
		local new: { Box } = {}
		local n: { number } = {}
		for word in string.gmatch(text, "%S+") do
			table.insert(n, tonumber(word) or 0)
			if #n == 4 then
				table.insert(new, n)
				n = {}
			end
		end
		list = new
		read[text] = new
	end
	return list :: { Box }
end
-- the lane and the steps of the bus stay free whatever the road says
local function inTheWay(p: Vector3): boolean
	return p.X > -12 and p.X < 15 and p.Z > -60 and p.Z < 40
end
local function collect(road: any)
	local folder = Instance.new("Folder")
	folder.Name = "Passing"
	local scene = road.scene
	for _, item in if scene then scene.items else {} do
		local text = item.template:GetAttribute("Solid")
		local part: BasePart = item.part
		if type(text) == "string" and part.Position.Magnitude < 130 then
			local k = part.Size / item.template.Size
			local at = part.CFrame * cf(-(item.template:GetAttribute("Offset") :: Vector3) * k)
			local scaled = {}
			for _, r in boxesOf(text) do
				local mid = at * v3((r[1] + r[3]) / 2 * k.X, 0, (r[2] + r[4]) / 2 * k.Z)
				if not inTheWay(mid) and math.abs(mid.X) < 60 and math.abs(mid.Z) < 90 then
					table.insert(scaled, { r[1] * k.X, r[2] * k.Z, r[3] * k.X, r[4] * k.Z, 0, HIGH })
				end
			end
			fill(folder, at, scaled)
		end
	end
	return folder
end

-- ---------------------------------------------------------------- the edge
Solid.EDGE = {
	workshop = Rect.new(-33, -54, 41, 43),
	home = Rect.new(-16.2, -58, 29.2, 28),
	dock = Rect.new(-16.2, -58, 59, 28), -- out on the boards to the very end
	lantern = Rect.new(-16.2, -58, 29.2, 28),
	school = Rect.new(-16.2, -58, 57.5, 28), -- up the path and the steps to the open door
	shelter = Rect.new(-16.2, -48, 38, 28), -- never less than 26 to the back: the bus itself ends at 24
	rescue = Rect.new(-16.2, -58, 30, 28),
	petrol = Rect.new(-16.2, -44, 40, 38),
	wreck = Rect.new(-16.2, -58, 25.6, 28),
	road = Rect.new(-16.2, -60, 24, 42),
} :: { [string]: Rect }

local function wanted(): Rect?
	local state = kit and kit.state()
	if not state then
		return nil
	end
	local phase = state.phase
	if phase == "workshop" then
		return Solid.EDGE.workshop
	elseif phase == "stop" then
		local plan = kit.plan()
		local leg = plan and plan.legs[state.leg]
		if leg and leg.stop.home == "fam_16" and leg.stop.level ~= "dive" then
			return Solid.EDGE.dock
		end
		return Solid.EDGE[if leg then leg.stop.kind else "road"] or Solid.EDGE.road
	elseif phase == "trouble" then
		return if state.work and state.work.id == "petrol" then Solid.EDGE.petrol else Solid.EDGE.road
	end
	return nil
end
function Solid.bounds(): Rect?
	return now
end
-- what you see of it on the road: a row of striped cones with a lamp on top. They grow out of the stones when the bus stands
local cones: Folder? = nil
local grown = 0
local CONE: { { any } } = {
	{ v3(1.7, 0.22, 1.7), 0.11, Color3.fromRGB(70, 54, 60) },
	{ v3(1.15, 0.6, 1.15), 0.5, Color3.fromRGB(222, 92, 58) },
	{ v3(0.92, 0.5, 0.92), 1.05, Color3.fromRGB(250, 236, 210) },
	{ v3(0.7, 0.55, 0.7), 1.55, Color3.fromRGB(222, 92, 58) },
	{ v3(0.62, 0.62, 0.62), 2.1, Color3.fromRGB(150, 111, 72) },
}
local function putCones(r: Rect?)
	if cones then
		cones:Destroy()
		cones = nil
	end
	if not r then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "Cones"
	for _, z in { r.Min.Y - 0.6, r.Max.Y + 0.6 } do
		for i = 0, 6 do
			local x = -12.6 + i * 4.6
			-- the road is higher in the middle, the pavement as high as the middle
			local y = GROUND - (if math.abs(x) < 13 then 0.3 * (math.abs(x) / 13) ^ 1.4 else 0)
			for n, c in CONE do
				local p = Instance.new("Part")
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, n == 2
				p.Shape = if n == 1
					then Enum.PartType.Block
					elseif n == 5 then Enum.PartType.Ball
					else Enum.PartType.Cylinder
				Surface.put(p, if n == 5 then "glow" else "plain")
				p.Color = c[3]
				p.Size = if n == 1 or n == 5 then c[1] else v3(c[1].Y, c[1].X, c[1].Z)
				p.CFrame = cf(x, y + c[2], z)
					* (if n == 1 or n == 5 then CFrame.Angles(0, i * 0.7, 0) else CFrame.Angles(0, 0, math.pi / 2))
				p:SetAttribute("Up", c[2])
				p:SetAttribute("Floor", y)
				p.Parent = f
			end
		end
	end
	cones, grown = f, 0
	f.Parent = root
end
local function grow(dt: number)
	local f = cones
	if not f or grown >= 1 then
		return
	end
	grown = math.min(1, grown + dt * 2.5)
	local down = (1 - grown) ^ 2 * 2.6
	for _, p in f:GetChildren() do
		if p:IsA("BasePart") then
			local at = p.Position
			local y = (p:GetAttribute("Floor") :: number) + (p:GetAttribute("Up") :: number) - down
			p.CFrame = cf(at.X, y, at.Z) * p.CFrame.Rotation
		end
	end
end
local function fence(r: Rect?)
	now = r
	putCones(if r == Solid.EDGE.workshop then nil else r)
	for i, p in edge do
		if not r then
			p.Parent = nil
			continue
		end
		local along = i <= 2
		local side = if i % 2 == 1 then -1 else 1
		local mid = v3((r.Min.X + r.Max.X) / 2, GROUND + 30, (r.Min.Y + r.Max.Y) / 2)
		p.Size = if along then v3(4, 60, r.Height + 8) else v3(r.Width + 8, 60, 4)
		p.Position = mid + (if along then v3(side * (r.Width / 2 + 2), 0, 0) else v3(0, 0, side * (r.Height / 2 + 2)))
		p.Parent = root
	end
end

-- ---------------------------------------------------------------- a few times a second
local out = 0
local function look(dt: number)
	for i = #entries, 1, -1 do
		local e = entries[i]
		if not e.model.Parent then
			if e.folder then
				e.folder.Parent = nil
			end
			-- a place that is gone never comes back; the hall does
			if not e.model:GetAttribute("Keep") then
				if e.folder then
					e.folder:Destroy()
				end
				table.remove(entries, i)
			end
			e.was = nil
			continue
		end
		local at = e.at()
		local p = if at then at.Position else v3(0, -999, 0)
		local still = p.Magnitude < 1.2 and (e.was == nil or (p - e.was).Magnitude < 0.05)
		e.was = p
		if still and not e.folder then
			local f = Instance.new("Folder")
			f.Name = e.model.Name
			fill(f, e.frame, e.boxes)
			e.folder = f
		end
		if e.folder then
			local parent = if still then root else nil
			if e.folder.Parent ~= parent then
				e.folder.Parent = parent
			end
		end
	end
	local want = wanted()
	if want ~= now then
		fence(want)
	end
	local road = kit and kit.road
	local stands = want ~= nil and road ~= nil and road.scene ~= nil and math.abs(road.speed or 0) < 0.2
	local folder: Folder? = passing
	if stands and not folder then
		local new = collect(road)
		new.Parent = root
		passing = new
	elseif folder and not stands then
		folder:Destroy()
		passing = nil
	end
	if Players.LocalPlayer:GetAttribute("Yard") then
		return -- far away from the bus, and that is right
	end
	-- nobody is lost: a step behind the edge and you are back beside the bus
	local c = Players.LocalPlayer.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if want and r and r:IsA("BasePart") then
		local x, z = r.Position.X, r.Position.Z
		local far = x < want.Min.X - 1 or x > want.Max.X + 1 or z < want.Min.Y - 1 or z > want.Max.Y + 1
		out = if far or r.Position.Y < GROUND - 6 then out + dt else 0
		if out > 0.4 and c then
			out = 0
			local to = v3(
				math.clamp(x, want.Min.X + 3, want.Max.X - 3),
				GROUND + 3.2,
				math.clamp(z, want.Min.Y + 3, want.Max.Y - 3)
			)
			if math.abs(to.X) < 13 and math.abs(to.Z) < 27 then
				to = BusPlan.STEP_OUT.Position + v3(0, 3.2, 0)
			end
			r.AssemblyLinearVelocity = Vector3.zero;
			(c :: Model):PivotTo(cf(to) * r.CFrame.Rotation)
		end
	else
		out = 0
	end
end

function Solid.start(k: any)
	kit = k
	if root then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "Solid"
	f.Parent = workspace
	root = f
	for i = 1, 4 do
		edge[i] = box(f, CFrame.identity, Vector3.one)
		edge[i].Name = "Edge"
		edge[i].Parent = nil
	end
	local clock = 0
	RunService.Heartbeat:Connect(function(dt)
		grow(dt)
		clock += dt
		if clock > 0.1 then
			local step = clock
			clock = 0
			look(step)
		end
	end)
end

return Solid
