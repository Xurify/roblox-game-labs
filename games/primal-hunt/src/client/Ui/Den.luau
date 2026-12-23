--!strict
-- The one that got away, in the world: a painted hide on poles beside the path, fresh tracks from the porch to
-- the gate, and its empty place on the lodge wall until its head goes up.
local Client = script.Parent.Parent
local BeastMesh = require(Client.Actors.BeastMesh)
local Brush = require(script.Parent.Brush)
local Cast = require(Client.Actors.Cast)
local Effects = require(Client.Fx.Effects)
local Look = require(Client.World.Look)
local Mesh = require(Client.Kit.Mesh)
local Portrait = require(script.Parent.Portrait)
local Results = require(script.Parent.Results)
local Scene = require(Client.World.Scene)
local State = require(Client.State)

local RunService = game:GetService("RunService")

local Den = {}
local V, O, S = Vector2.new, UDim2.fromOffset, UDim2.fromScale
local v3 = Vector3.new
local MID = V(0.5, 0.5)

local root: Folder
local prints: { MeshPart } = {}
local key = ""

local function face(cf: CFrame, size: Vector3, name: string): Frame
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	p.Parent = root
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 70
	gui.LightInfluence = 0.25
	gui.Brightness = 1.25
	gui.MaxDistance = 190
	gui.Parent = p
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = S(1, 1)
	f.Parent = gui
	return f
end

local frameMesh: MeshPart? = nil
local function frame(): MeshPart?
	if frameMesh then
		return frameMesh
	end
	local b = Mesh.new()
	local wood, pale, rope = Color3.fromHex("5B4030"), Color3.fromHex("7A5A42"), Color3.fromHex("C9A878")
	for _, x in { -5.1, 5.1 } do
		b:tube({ v3(x * 1.04, -1.5, 0.35), v3(x, 5, 0.2), v3(x * 0.97, 10.4, 0) }, function(t: number): number
			return 0.42 - t * 0.14
		end, 7, wood)
	end
	for _, y in { 1.7, 9.3 } do
		b:tube({ v3(-6.1, y, 0.25), v3(0, y + 0.12, 0.3), v3(6.1, y - 0.1, 0.25) }, function(): number
			return 0.26
		end, 7, pale)
	end
	for _, x in { -5.05, 5.05 } do
		for _, y in { 1.7, 9.3 } do
			for i = -1, 1 do
				b:tube({
					v3(x - 0.5, y + i * 0.2 - 0.25, 0),
					v3(x, y + i * 0.2, -0.28),
					v3(x + 0.5, y + i * 0.2 + 0.25, 0),
				}, function(): number
					return 0.09
				end, 5, rope)
			end
		end
	end
	for i = -3, 3 do
		for _, y in { 1.7, 9.3 } do
			local inner = if y < 5 then 2.5 else 8.5
			b:tube({ v3(i * 1.4, y, 0.05), v3(i * 1.36, inner, -0.02) }, function(): number
				return 0.06
			end, 4, rope)
		end
	end
	b:shade({ low = 0.75, high = 1.05, under = 0.4 })
	frameMesh = b:build({ material = Enum.Material.SmoothPlastic, name = "Frame", smooth = 50 })
	return frameMesh
end

local function times(n: number): string
	return if n == 1 then "one hunt" elseif n == 2 then "two hunts" elseif n == 3 then "three hunts" else n .. " hunts"
end

-- The hide you pass on your way out: who is still out there, where you hurt it, and the score.
local function wanted(q: any)
	local x, z = -13.5, 31
	local at = CFrame.lookAt(v3(x, Scene.ground(x, z), z), v3(1, Scene.ground(x, z), -4))
	local m = frame()
	if m then
		Mesh.place(m, at, root)
	end
	local f = face(at * CFrame.new(0, 5.5, -0.12), v3(9.6, 6.9, 0.05), "Wanted")
	Brush.art(f, "sheet", {})
	Brush.text(
		f,
		q.Name,
		{ size = S(0.9, 0.24), pos = S(0.5, 0.17), anchor = MID, z = 3 },
		{ size = 100, face = Brush.Heavy, color = Brush.Blood:Lerp(Brush.Ink, 0.2), align = "center" }
	)
	Results.drawing(
		f,
		{ size = O(440, 220), pos = S(0.5, 0.52), anchor = MID, z = 2 },
		{ species = q.Species, mutation = q.Mutation, scars = q.Scars, worst = q.Worst }
	)
	Brush.text(
		f,
		"Beast " .. q.Beast .. ", lodge " .. q.Lodge,
		{ size = S(0.9, 0.16), pos = S(0.5, 0.86), anchor = MID, z = 3 },
		{ size = 58, face = Brush.Strong, color = Brush.Ink, align = "center" }
	)
	local lamp = Instance.new("Part")
	lamp.Anchored, lamp.Transparency, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch = true, 1, false, false, false
	lamp.Size = v3(1, 1, 1)
	lamp.CFrame = at * CFrame.new(0, 7, -5)
	local l = Instance.new("PointLight")
	l.Color = Brush.Amber
	l.Range, l.Brightness, l.Shadows = 15, 1.1, false
	l.Parent = lamp
	lamp.Parent = root
end

local function tracks()
	local t = Effects.paw()
	if not t then
		return
	end
	for i = 0, 17 do
		local z = 22 + i * 5.4
		local function mid(at: number): number
			return math.sin(at * 0.055) * 4.2
		end
		local side = if i % 2 == 0 then -1 else 1
		local x = mid(z) + side * 1.5
		local here = v3(x, Scene.ground(x, z) + 0.12, z)
		local x2, z2 = x + mid(z + 3) - mid(z), z + 3
		local p = Mesh.place(t, CFrame.lookAt(here, v3(x2, Scene.ground(x2, z2) + 0.12, z2)), root, 1.45)
		p.Color = Look.Glow
		p.CastShadow = false
		p.CanCollide, p.CanQuery = false, false
		table.insert(prints, p)
	end
end

local function plaque(slot: number, q: any, open: boolean)
	local z = -51 + slot * 13.6 -- the middle of each bay, clear of the posts
	local at = CFrame.new(-24.55, 8.3, z) * CFrame.Angles(0, -math.pi / 2, 0)
	local f = face(at, v3(6.6, 4.5, 0.05), "Plaque")
	Brush.art(f, "sheet", {})
	Brush.text(
		f,
		q.Name,
		{ size = S(0.94, 0.26), pos = S(0.5, 0.2), anchor = MID, z = 3 },
		{ size = 66, face = Brush.Heavy, color = Brush.Blood:Lerp(Brush.Ink, 0.2), align = "center" }
	)
	Results.drawing(
		f,
		{ size = O(250, 125), pos = S(0.5, 0.53), anchor = MID, z = 2 },
		{ species = q.Species, mutation = q.Mutation, scars = q.Scars, worst = if open then q.Worst else nil }
	)
	Brush.text(
		f,
		if open then "Still out there" else "After " .. times(q.Hunts),
		{ size = S(0.94, 0.18), pos = S(0.5, 0.84), anchor = MID, z = 3 },
		{ size = 38, face = Brush.Strong, color = Brush.Ink, align = "center" }
	)
	local tint = if q.Mutation then Cast.mutationColor(q.Mutation) else nil
	local stage = math.clamp(q.Stage or 1, 1, 3)
	local head = Portrait.trophy(q.Species, stage, tint):Clone()
	if not open and (q.Scars.snout or 0) > 0 then
		local cut = BeastMesh.wound(q.Species, stage, "snout", false)
		local on = head:FindFirstChild("Piece_head")
		if cut and on and on:IsA("BasePart") then
			Mesh.place(cut, on.CFrame, head, on.Size.X / BeastMesh.get(q.Species, stage).head.Size.X)
		end
	end
	local cf, size = head:GetBoundingBox()
	head.WorldPivot = CFrame.new(cf.Position + v3(0, 0, size.Z / 2))
	head:ScaleTo(math.min(6.2 / size.X, 5 / size.Y, 5.6 / size.Z))
	head:PivotTo(CFrame.new(-24.6, 13, z) * CFrame.Angles(0, -math.pi / 2, 0))
	for _, d in head:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = false, false, false, false
			if open then -- only its outline, burnt into the logs
				d.Material = Enum.Material.SmoothPlastic
				d.Color = Color3.new(0, 0, 0)
				d.Transparency = 0.45
				if d.Name == "Piece_headGlow" then
					d.Transparency = 1
				end
			end
		end
	end
	if open then
		local h = Instance.new("Highlight")
		h.FillTransparency = 1
		h.OutlineColor = Brush.Bone
		h.OutlineTransparency = 0.35
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = head
	end
	head.Parent = root
end

local function refresh()
	local p = State.profile
	local q = p and p.quarry
	if not q or not Scene.ready then
		return
	end
	local sum = {}
	for _, list in { q.open, q.closed } do
		for _, r in list do
			table.insert(sum, r.Name .. r.Hunts .. (r.Beast or ""))
		end
	end
	local now = table.concat(sum, "|") .. #q.open
	if now == key then
		return
	end
	key = now
	root:ClearAllChildren()
	table.clear(prints)
	local out = q.open[#q.open]
	local slot = 0
	if out then
		wanted(out)
		tracks()
		plaque(1, out, true)
		slot = 1
	end
	local order = if slot == 1 then { 2, 0 } else { 1, 2, 0 }
	for i, at in order do
		local r = q.closed[#q.closed + 1 - i]
		if r then
			plaque(at, r, false)
		end
	end
end

function Den.start()
	root = Instance.new("Folder")
	root.Name = "PrimalHuntDen"
	root.Parent = workspace
	State.on("profile", function()
		task.defer(refresh)
	end)
	task.spawn(function()
		while not Scene.ready do
			task.wait(0.2)
		end
		refresh()
	end)
	-- The tracks breathe in a wave that runs toward the gate.
	RunService.Heartbeat:Connect(function()
		if State.place ~= "yard" or #prints == 0 then
			return
		end
		local t = os.clock()
		for i, p in prints do
			p.Transparency = 0.42 - 0.38 * math.max(0, math.sin(t * 2.6 - i * 0.55)) ^ 3
		end
	end)
end

return Den
