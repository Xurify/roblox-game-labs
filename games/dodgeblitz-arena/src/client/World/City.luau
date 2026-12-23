--!strict
-- The city round the rooftops: towers with lit windows, a far haze line, an elevated train, a blimp and birds.
local Client = script.Parent.Parent
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Mesh = require(Kit:WaitForChild("Mesh", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any

local City = {}

local rgb = Color3.fromRGB
local V2 = Vector2.new
local V3 = Vector3.new
local PI = math.pi
local STREET = -170
City.street = STREET

local moveParts: { BasePart } = {}
local moveFrames: { CFrame } = {}
local movers: { (number, number) -> () } = {}
local now = 0

local function trackMover(p: BasePart): number
	table.insert(moveParts, p)
	table.insert(moveFrames, p.CFrame)
	return #moveParts
end

type Look = {
	wall: Color3,
	trim: Color3,
	w: number,
	d: number,
	h: number,
	cols: number,
	rows: number,
	top: string,
	lit: number,
	seed: number,
}

-- A tower standing on the street with its foot at the origin; windows are quads a hair off the wall.
local function building(o: Look): MeshPart?
	local b = Mesh.new()
	local w, d, h = o.w, o.d, o.h
	b:box(V3(w, h, d), 0.6, CFrame.new(0, h / 2, 0), o.wall)
	b:box(V3(w + 1.6, 1.6, d + 1.6), 0.4, CFrame.new(0, h, 0), o.trim)
	if o.top == "step" then
		b:box(V3(w * 0.66, h * 0.12, d * 0.66), 0.6, CFrame.new(0, h * 1.06, 0), o.wall)
		b:box(V3(w * 0.7, 1.2, d * 0.7), 0.3, CFrame.new(0, h * 1.12, 0), o.trim)
		b:tube({ V3(0, h * 1.12, 0), V3(0, h * 1.12 + 26, 0) }, function(t: number): number
			return 0.9 - t * 0.7
		end, 6, Theme.coral)
	elseif o.top == "tank" then
		b:lathe(
			{ V2(4.5, 4), V2(4.6, 13), V2(5.2, 13), V2(0, 18) },
			14,
			CFrame.new(w * 0.18, h, d * 0.1),
			rgb(150, 84, 78)
		)
		for _, x in { -3, 3 } do
			b:tube({ V3(w * 0.18 + x, h, d * 0.1), V3(w * 0.18 + x, h + 5, d * 0.1) }, 0.5, 5, Theme.ink)
		end
		b:box(V3(8, 7, 7), 0.4, CFrame.new(-w * 0.22, h + 3, -d * 0.15), o.trim)
	elseif o.top == "crown" then
		b:lathe({ V2(w * 0.44, 0), V2(w * 0.36, 14), V2(w * 0.2, 24), V2(0, 40) }, 8, CFrame.new(0, h, 0), o.trim)
	else
		b:box(V3(w * 0.5, 9, d * 0.4), 0.5, CFrame.new(w * 0.1, h + 4, 0), o.wall)
		b:tube({ V3(-w * 0.3, h, 0), V3(-w * 0.3, h + 16, 0) }, 0.4, 5, Theme.ink)
	end
	-- pilasters
	for i = 0, 3 do
		local x = -w / 2 + w * i / 3
		b:box(V3(1.4, h, d + 1), 0.2, CFrame.new(x, h / 2, 0), o.wall:Lerp(o.trim, 0.35))
	end
	b:shade({ low = 0.5, high = 1.05, tint = rgb(92, 62, 132), grain = 0.03 })
	local rand = Random.new(o.seed)
	for face = 0, 3 do
		local half = if face % 2 == 0 then d / 2 + 0.55 else w / 2 + 0.55
		local wide = if face % 2 == 0 then w else d
		local cf = CFrame.Angles(0, face * PI / 2, 0) * CFrame.new(0, 0, half + 0.1)
		local cw, ch = wide / o.cols, (h - 8) / o.rows
		for r = 0, o.rows - 1 do
			for c = 0, o.cols - 1 do
				local lit = rand:NextNumber() < o.lit
				local col = if lit
					then rgb(255, 206, 128):Lerp(rgb(255, 156, 96), rand:NextNumber())
					else rgb(96, 84, 142):Lerp(rgb(214, 132, 130), rand:NextNumber() * 0.5)
				local x0 = -wide / 2 + c * cw + cw * 0.2
				local x1 = x0 + cw * 0.6
				local y0 = 4 + r * ch + ch * 0.22
				local y1 = y0 + ch * 0.56
				local v0 = b:vert(cf * V3(x0, y0, 0), col)
				local v1 = b:vert(cf * V3(x1, y0, 0), col)
				local v2 = b:vert(cf * V3(x1, y1, 0), col:Lerp(Theme.paper, 0.15))
				local v3 = b:vert(cf * V3(x0, y1, 0), col:Lerp(Theme.paper, 0.15))
				b:quad(v0, v1, v2, v3)
			end
		end
	end
	return b:build({ smooth = 20, name = "Tower" })
end

local function train(): MeshPart?
	local b = Mesh.new()
	b:loft({
		Mesh.ring(CFrame.new(0, 3.2, 17), 5, 4, 12, 4),
		Mesh.ring(CFrame.new(0, 3.6, 16), 7, 6.4, 12, 5),
		Mesh.ring(CFrame.new(0, 3.6, -16), 7, 6.4, 12, 5),
		Mesh.ring(CFrame.new(0, 3.2, -17), 5, 4, 12, 4),
	}, Theme.paper)
	b:box(V3(7.3, 1.1, 32), 0.2, CFrame.new(0, 2, 0), Theme.coral)
	b:box(V3(7.2, 0.5, 32), 0.1, CFrame.new(0, 6, 0), Theme.teal)
	for i = -4, 4 do
		if i % 3 ~= 0 then
			b:box(V3(7.35, 2, 2.6), 0.2, CFrame.new(0, 4.3, i * 3.4), rgb(255, 216, 140))
		else
			b:box(V3(7.35, 3.8, 1.8), 0.2, CFrame.new(0, 3.4, i * 3.4), Theme.inkSoft)
		end
	end
	b:shade({ low = 0.75, tint = Theme.violet })
	return b:build({ smooth = 35 })
end

local function viaduct(): MeshPart?
	local b = Mesh.new()
	b:box(V3(14, 3, 100), 0.4, CFrame.new(0, -1.5, 0), rgb(126, 88, 124))
	b:box(V3(1, 2.4, 100), 0.2, CFrame.new(-6.6, 0.8, 0), rgb(224, 116, 96))
	b:box(V3(1, 2.4, 100), 0.2, CFrame.new(6.6, 0.8, 0), rgb(224, 116, 96))
	for _, z in { -25, 25 } do
		b:box(V3(6, 190, 8), 0.6, CFrame.new(0, -98, z), rgb(116, 80, 120))
		b:box(V3(13, 5, 10), 1.4, CFrame.new(0, -5, z), rgb(140, 96, 128))
	end
	b:shade({ low = 0.6, tint = Theme.violet })
	return b:build({ smooth = 30 })
end

local function blimp(): MeshPart?
	local b = Mesh.new()
	local rings, cols = {}, {}
	for i = 0, 18 do
		local t = i / 18
		local r = 24 * math.sin(PI * math.clamp(t * 0.96 + 0.02, 0, 1)) ^ 0.62
		rings[i + 1] = Mesh.ring(CFrame.new(0, 0, 44 - t * 88), r, r, 24, 2)
		cols[i + 1] = if i % 6 < 3 then Theme.coral else Theme.paper
	end
	b:loft(rings, cols, true, true)
	for i = 0, 3 do
		b:extrude(
			{ V2(0, 0), V2(14, 6), V2(14, 16), V2(4, 12) },
			0.8,
			0.2,
			CFrame.new(0, 0, 40) * CFrame.Angles(0, 0, i * PI / 2) * CFrame.new(0, 4, 0) * CFrame.Angles(0, -PI / 2, 0),
			Theme.teal
		)
	end
	b:box(V3(5, 4.4, 16), 1.4, CFrame.new(0, -13.6, -4), Theme.ink)
	b:box(V3(5.2, 1.4, 13), 0.3, CFrame.new(0, -13, -4), rgb(255, 214, 140))
	b:shade({ low = 0.66, tint = Theme.violet, grain = 0.02 })
	return b:build({ smooth = 60 })
end

local function pigeon(): MeshPart?
	local b = Mesh.new()
	b:blob(V3(0.9, 0.9, 1.7), 1, CFrame.new(0, 0.9, 0), rgb(136, 124, 164))
	b:blob(V3(0.6, 0.6, 0.6), 1, CFrame.new(0, 1.7, -0.7), rgb(92, 132, 140))
	b:box(V3(0.14, 0.14, 0.4), 0.03, CFrame.new(0, 1.65, -1.1), Theme.gold)
	b:box(V3(0.6, 0.14, 0.9), 0.04, CFrame.new(0, 1, 1.1), rgb(98, 88, 130))
	b:box(V3(0.12, 0.6, 0.12), 0.02, CFrame.new(-0.2, 0.3, 0), Theme.coral)
	b:box(V3(0.12, 0.6, 0.12), 0.02, CFrame.new(0.2, 0.3, 0), Theme.coral)
	b:shade()
	return b:build({ smooth = 50 })
end

local function flyer(): MeshPart?
	local b = Mesh.new()
	local ink = rgb(70, 52, 96)
	b:blob(V3(0.6, 0.5, 2.2), 1, nil, ink)
	for s = -1, 1, 2 do
		b:extrude(
			{ V2(0, -0.6), V2(2.6, 0.1), V2(3.6, 0.9), V2(1.4, 0.6), V2(0, 0.7) },
			0.08,
			0.02,
			CFrame.Angles(PI / 2, 0, 0) * CFrame.Angles(0, if s > 0 then 0 else PI, 0),
			ink
		)
	end
	return b:build({ smooth = 20 })
end

function City.build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "City"
	folder.Parent = parent
	local looks: { Look } = {
		{
			wall = rgb(196, 100, 96),
			trim = rgb(255, 214, 170),
			w = 44,
			d = 40,
			h = 170,
			cols = 7,
			rows = 15,
			top = "tank",
			lit = 0.4,
			seed = 1,
		},
		{
			wall = rgb(112, 80, 148),
			trim = rgb(232, 120, 104),
			w = 40,
			d = 40,
			h = 230,
			cols = 6,
			rows = 22,
			top = "step",
			lit = 0.5,
			seed = 2,
		},
		{
			wall = rgb(72, 90, 146),
			trim = rgb(120, 196, 200),
			w = 50,
			d = 34,
			h = 200,
			cols = 8,
			rows = 16,
			top = "flat",
			lit = 0.45,
			seed = 3,
		},
		{
			wall = rgb(220, 142, 104),
			trim = rgb(120, 66, 104),
			w = 36,
			d = 46,
			h = 150,
			cols = 5,
			rows = 13,
			top = "flat",
			lit = 0.35,
			seed = 4,
		},
		{
			wall = rgb(66, 124, 146),
			trim = rgb(255, 196, 120),
			w = 34,
			d = 34,
			h = 270,
			cols = 5,
			rows = 24,
			top = "crown",
			lit = 0.5,
			seed = 5,
		},
		{
			wall = rgb(150, 74, 112),
			trim = rgb(255, 170, 110),
			w = 58,
			d = 44,
			h = 140,
			cols = 9,
			rows = 11,
			top = "tank",
			lit = 0.42,
			seed = 6,
		},
	}
	local jobs: { [string]: () -> MeshPart? } =
		{ train = train, viaduct = viaduct, blimp = blimp, pigeon = pigeon, flyer = flyer }
	for i, l in looks do
		jobs["b" .. i] = function()
			return building(l)
		end
	end
	local m = Mesh.all(jobs)
	local rand = Random.new(21)
	local function put(i: number, x: number, z: number, yaw: number, k: number?)
		local t = m["b" .. i]
		if t then
			local p = Mesh.place(t, CFrame.new(x, STREET, z) * CFrame.Angles(0, yaw, 0), folder, k)
			p.CastShadow = false
			p.CanCollide = false
			p.CanQuery = false
		end
	end
	-- hand-placed frame round the hero view, then rings of filler that thin out with distance
	put(2, 210, -96, 0.1)
	put(5, 236, 118, 0.3)
	put(1, 168, 150, 0)
	put(3, 176, -158, 0.05)
	put(4, 330, 40, 0.2, 1.1)
	put(6, 320, -44, 0, 1.05)
	for ring = 0, 3 do
		local r = 300 + ring * 130
		local n = 15 + ring * 5
		for i = 0, n - 1 do
			local a = (i + (ring % 2) * 0.5) / n * PI * 2 + rand:NextNumber(-0.05, 0.05)
			local x, z = math.cos(a) * r, math.sin(a) * r - 60
			local nearSky = math.abs(x - 600) < 170 and math.abs(z) < 150
			local onTrack = math.abs(x - 268) < 34
			if not nearSky and not onTrack then
				put(
					rand:NextInteger(1, 6),
					x,
					z,
					rand:NextInteger(0, 3) * PI / 2 + rand:NextNumber(-0.06, 0.06),
					rand:NextNumber(0.85, 1.1) + ring * 0.12
				)
			end
		end
	end
	-- the hall the court sits on, and the clubhouse beside it
	put(6, 0, 0, 0, 1)
	-- street level far below
	local ground = Theme.make("Part", {
		Name = "Street",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
		Material = Enum.Material.Asphalt,
		Color = rgb(96, 62, 112),
		Size = V3(2040, 4, 2040),
		Position = V3(200, STREET - 2, -40),
		Parent = folder,
	})
	ground.Name = "Street"
	local track = 268
	if m.viaduct then
		for i = -7, 7 do
			local p = Mesh.place(m.viaduct, CFrame.new(track, 24, i * 100), folder)
			p.CastShadow = false
		end
	end
	if m.train then
		local carIdx: { number } = {}
		for i = 1, 5 do
			local p = Mesh.place(m.train, CFrame.new(track, 24, 900), folder)
			p.CastShadow = false
			carIdx[i] = trackMover(p)
		end
		local off = (m.train:GetAttribute("Offset") :: Vector3?) or Vector3.zero
		local offCf = CFrame.new(off)
		table.insert(movers, function(t: number)
			local z = ((t * 62) % 1900) - 950
			for i, idx in carIdx do
				moveFrames[idx] = CFrame.new(track, 24, z - i * 35.5) * offCf
			end
		end)
	end
	if m.blimp then
		local p = Mesh.place(m.blimp, CFrame.new(420, 170, 150), folder)
		p.CastShadow = false
		local idx = trackMover(p)
		local offCf = CFrame.new((m.blimp:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
		table.insert(movers, function(t: number)
			local a = t * 0.012 - 0.42
			local pos = V3(math.cos(a) * 400, 165 + math.sin(t * 0.3) * 4, math.sin(a) * 400)
			moveFrames[idx] = CFrame.new(pos) * CFrame.Angles(0, -a + PI, math.sin(t * 0.4) * 0.03) * offCf
		end)
	end
	if m.flyer then
		for i = 1, 11 do
			local p = Mesh.place(m.flyer, CFrame.identity, folder, 1.1)
			p.CastShadow = false
			local idx = trackMover(p)
			local rowX, rowZ = (i % 2 * 2 - 1) * (i // 2) * 5, (i // 2) * 5
			table.insert(movers, function(t: number)
				local a = t * 0.09 + 0.6
				local c = V3(60 + math.cos(a) * 150, 66 + math.sin(t * 0.23) * 10, math.sin(a) * 150)
				moveFrames[idx] = CFrame.new(c)
					* CFrame.Angles(0, -a + PI, 0)
					* CFrame.new(rowX, math.sin(t * 5 + i) * 0.5, rowZ)
					* CFrame.Angles(0, 0, math.sin(t * 5 + i) * 0.3)
			end)
		end
	end
	if m.pigeon then
		local spots = {
			V3(63, 25.8, -20),
			V3(63.6, 25.8, -23),
			V3(63.8, 25.8, 11),
			V3(63, 25.8, 31),
			V3(63.4, 25.8, 33.5),
			V3(-66, 5.2, 21),
			V3(-69, 5.2, -18),
		}
		for i, s in spots do
			local p = Mesh.place(m.pigeon, CFrame.new(s), folder, 1.2)
			p.CastShadow = false
			local idx = trackMover(p)
			local offCf = CFrame.new(((m.pigeon:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * 1.2)
			local baseCf = CFrame.new(s)
			table.insert(movers, function(t: number)
				local peck = math.max(0, math.sin(t * 1.3 + i * 2.1)) ^ 6
				local turn = math.floor(t * 0.4 + i * 0.37) * 1.7 + i
				moveFrames[idx] = baseCf
					* CFrame.Angles(0, PI / 2 + math.sin(turn) * 1.1, 0)
					* CFrame.Angles(-peck * 0.7, 0, 0)
					* offCf
			end)
		end
	end
end

function City.step(dt: number)
	now += dt
	for _, f in movers do
		f(now, dt)
	end
	if #moveParts > 0 then
		workspace:BulkMoveTo(moveParts, moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return City
