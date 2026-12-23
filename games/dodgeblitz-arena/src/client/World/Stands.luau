--!strict
-- Bleachers, the low-poly crowd that bounces with the rally, and the string lights over them.
local Client = script.Parent.Parent
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Mesh = require(Kit:WaitForChild("Mesh", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared", 10) :: Folder
local Court = require(Shared:WaitForChild("Court", 10) :: ModuleScript) :: any

local Stands = {}

local rgb = Color3.fromRGB
local V2 = Vector2.new
local V3 = Vector3.new
local PI = math.pi

local ROWS = 5
local RISE = 2.1
local DEPTH = 3.3
local LENGTH = 104

type Fan = { cf: CFrame, phase: number, speed: number, team: number, jump: number, lean: number }
local parts: { BasePart } = {}
local frames: { CFrame } = {}
local fans: { Fan } = {}
local flags: { { part: BasePart, cf: CFrame, phase: number } } = {}
local clock = 0
local nextStep = 0
local wave = -1
local wavePos = 0

Stands.heat = 0 -- 0 calm, 1 roaring
Stands.cheer = { [-1] = 0, [1] = 0 } :: { [number]: number }

local function bleacher(): MeshPart?
	local b = Mesh.new()
	for r = 0, ROWS - 1 do
		local y = 1.2 + r * RISE
		local z = r * DEPTH
		-- seat planks: coral on the home half, teal on the away half, with cream every fourth panel
		for i = 0, 12 do
			local x = -LENGTH / 2 + (i + 0.5) * LENGTH / 13
			local c = if i % 4 == 2 then Theme.paper elseif i < 6 then rgb(232, 88, 76) else rgb(24, 172, 170)
			b:box(V3(LENGTH / 13 - 0.25, 0.4, 1.5), 0.1, CFrame.new(x, y, z), c)
		end
		b:box(V3(LENGTH, 0.3, 1.7), 0.06, CFrame.new(0, y - 1.2, z + 1.4), rgb(96, 80, 120))
		b:box(V3(LENGTH, RISE, 0.2), 0.04, CFrame.new(0, y - 0.2, z + 2.4), rgb(78, 62, 104))
	end
	for i = 0, 13 do
		local x = -LENGTH / 2 + i * LENGTH / 13
		b:tube({ V3(x, 0, -0.6), V3(x, 1 + (ROWS - 1) * RISE, (ROWS - 1) * DEPTH + 2) }, 0.22, 5, Theme.ink)
		b:tube(
			{ V3(x, -0.5, (ROWS - 1) * DEPTH + 2.4), V3(x, ROWS * RISE + 4.6, (ROWS - 1) * DEPTH + 2.4) },
			0.26,
			5,
			Theme.ink
		)
	end
	b:tube({
		V3(-LENGTH / 2, ROWS * RISE + 4.4, ROWS * DEPTH - 0.9),
		V3(LENGTH / 2, ROWS * RISE + 4.4, ROWS * DEPTH - 0.9),
	}, 0.2, 5, Theme.gold)
	b:tube({
		V3(-LENGTH / 2, ROWS * RISE + 2.6, ROWS * DEPTH - 0.9),
		V3(LENGTH / 2, ROWS * RISE + 2.6, ROWS * DEPTH - 0.9),
	}, 0.16, 5, Theme.ink)
	b:shade({ low = 0.72, tint = Theme.violet, grain = 0.03 })
	return b:build({ smooth = 30 })
end

local SKIN = { rgb(255, 214, 178), rgb(226, 166, 120), rgb(166, 108, 78), rgb(112, 72, 60) }
local HAIR = { rgb(52, 34, 48), rgb(128, 66, 44), rgb(240, 188, 92), rgb(38, 32, 62), rgb(214, 84, 110) }

-- One fan, about 4.4 studs tall, facing -Z. pose: 1 fists up, 2 arms out, 3 foam finger, 4 scarf.
local function fan(pose: number, shirt: Color3, trim: Color3, skin: Color3, hair: Color3): MeshPart?
	local b = Mesh.new()
	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(x, y, z)
	end
	b:loft({
		Mesh.ring(at(0, 0.1, 0) * CFrame.Angles(PI / 2, 0, 0), 1.1, 0.8, 8, 3),
		Mesh.ring(at(0, 1.3, 0) * CFrame.Angles(PI / 2, 0, 0), 1.3, 0.9, 8, 3),
		Mesh.ring(at(0, 2.3, 0) * CFrame.Angles(PI / 2, 0, 0), 1.7, 1, 8, 3),
		Mesh.ring(at(0, 2.7, 0) * CFrame.Angles(PI / 2, 0, 0), 0.8, 0.7, 8, 3),
	}, { rgb(62, 58, 104), shirt, shirt, trim })
	b:blob(V3(1.35, 1.4, 1.3), 1, at(0, 3.4, 0), skin)
	b:blob(V3(1.52, 1.1, 1.45), 1, at(0, 3.85, 0.18), hair)
	-- eyes and an open mouth so they read as faces from the court
	b:box(V3(0.18, 0.28, 0.1), 0.02, at(-0.28, 3.42, -0.64), Theme.ink)
	b:box(V3(0.18, 0.28, 0.1), 0.02, at(0.28, 3.42, -0.64), Theme.ink)
	b:box(V3(0.4, 0.26, 0.1), 0.02, at(0, 3.02, -0.6), rgb(176, 48, 62))
	local function arm(pts: { Vector3 })
		b:tube(pts, 0.24, 6, shirt)
		b:blob(V3(0.62, 0.62, 0.62), 1, CFrame.new(pts[#pts]), skin)
	end
	if pose == 1 then
		arm({ V3(-0.8, 2.3, 0), V3(-1.35, 3.1, -0.1), V3(-1.1, 4.4, -0.2) })
		arm({ V3(0.8, 2.3, 0), V3(1.35, 3.1, -0.1), V3(1.1, 4.4, -0.2) })
	elseif pose == 2 then
		arm({ V3(-0.8, 2.3, 0), V3(-1.5, 1.9, -0.4), V3(-0.5, 2.1, -1.1) })
		arm({ V3(0.8, 2.3, 0), V3(1.5, 1.9, -0.4), V3(0.5, 2.2, -1.1) })
	elseif pose == 3 then
		arm({ V3(-0.8, 2.3, 0), V3(-1.4, 1.6, 0), V3(-1.2, 1, -0.4) })
		arm({ V3(0.8, 2.3, 0), V3(1.4, 3.1, -0.1), V3(1.3, 4, -0.2) })
		b:box(V3(1.1, 1.1, 0.5), 0.2, at(1.3, 4.7, -0.2), trim)
		b:box(V3(0.4, 1.2, 0.45), 0.16, at(1.1, 5.7, -0.2), trim)
	else
		arm({ V3(-0.8, 2.3, 0), V3(-1.5, 3, -0.1), V3(-1.6, 4.3, -0.2) })
		arm({ V3(0.8, 2.3, 0), V3(1.5, 3, -0.1), V3(1.6, 4.3, -0.2) })
		b:box(V3(3.4, 0.7, 0.14), 0.05, at(0, 4.7, -0.2), trim)
		b:box(V3(0.6, 0.72, 0.16), 0.04, at(-0.7, 4.7, -0.2), shirt)
		b:box(V3(0.6, 0.72, 0.16), 0.04, at(0.7, 4.7, -0.2), shirt)
	end
	b:shade({ low = 0.72, tint = Theme.violet, grain = 0.02 })
	return b:build({ smooth = 50 })
end

local function garland(a: Vector3, z: Vector3, sag: number, folder: Instance, b: any)
	local pts = {}
	local n = 14
	for i = 0, n do
		local t = i / n
		pts[i + 1] = a:Lerp(z, t) - Vector3.yAxis * sag * 4 * t * (1 - t)
	end
	b:tube(pts, 0.07, 4, Theme.ink)
	for i = 2, n do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Material = Enum.Material.Neon
		p.Color = if i % 3 == 0 then rgb(255, 170, 110) else rgb(255, 218, 150)
		p.Size = Vector3.one * 0.7
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Position = pts[i] - V3(0, 0.45, 0)
		p.Parent = folder
	end
end

function Stands.build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Stands"
	folder.Parent = parent
	local jobs: { [string]: any } = { bleacher = bleacher }
	local palettes = {
		{ Theme.coral, Theme.paper },
		{ rgb(224, 66, 66), Theme.gold },
		{ Theme.teal, Theme.paper },
		{ rgb(16, 156, 164), Theme.gold },
	}
	for p, pal in palettes do
		for pose = 1, 4 do
			jobs[`fan{p}_{pose}`] = function(): MeshPart?
				return fan(
					pose :: number,
					pal[1],
					pal[2],
					SKIN[(p * 3 + pose) % #SKIN + 1],
					HAIR[(p + pose * 2) % #HAIR + 1]
				)
			end
		end
	end
	jobs.lights = function()
		local b = Mesh.new()
		for side = -1, 1, 2 do
			local z = side * (Court.HalfZ + 4)
			for i = -2, 2 do
				b:tube({ V3(i * 28, 0, z), V3(i * 28, 24, z) }, 0.32, 6, Theme.ink)
				b:lathe({ V2(0, 0.7), V2(0.5, 0.3), V2(0.5, -0.3) }, 8, CFrame.new(i * 28, 24, z), Theme.gold)
			end
			for i = -2, 1 do
				garland(V3(i * 28, 23.6, z), V3((i + 1) * 28, 23.6, z), 4.4, folder, b)
			end
		end
		return b:build({ smooth = 50 })
	end
	local m = Mesh.all(jobs :: any)
	if m.lights then
		Mesh.place(m.lights, CFrame.identity, folder)
	end
	local rand = Random.new(7)
	for side = -1, 1, 2 do
		local base = CFrame.new(0, 0, side * (Court.HalfZ + 6.5)) * CFrame.Angles(0, if side > 0 then 0 else PI, 0)
		if m.bleacher then
			Mesh.place(m.bleacher, base, folder)
		end
		for r = 0, ROWS - 1 do
			for i = 0, 28 do
				if rand:NextNumber() < 0.9 then
					local lx = -LENGTH / 2 + 2 + i * 3.58 + rand:NextNumber(-0.5, 0.5)
					local worldX = if side > 0 then lx else -lx
					local team = if worldX + rand:NextNumber(-14, 14) < 0 then -1 else 1
					local pal = (if team < 0 then 0 else 2) + rand:NextInteger(1, 2)
					local t = m[`fan{pal}_{rand:NextInteger(1, 4)}`]
					if t then
						local cf = base
							* CFrame.new(lx, 0.1 + r * RISE + 0.1, r * DEPTH + 1.3)
							* CFrame.Angles(0, rand:NextNumber(-0.25, 0.25) - lx * 0.004, 0)
						local k = rand:NextNumber(0.86, 1.02)
						local p = Mesh.place(t, cf, nil, k)
						p.CastShadow = false
						p.Parent = folder
						local offset = (t:GetAttribute("Offset") :: Vector3) * k
						table.insert(parts, p)
						table.insert(fans, {
							cf = cf * CFrame.new(offset),
							phase = rand:NextNumber(0, 6.28),
							speed = rand:NextNumber(0.85, 1.2),
							team = team,
							jump = rand:NextNumber(0.7, 1.3),
							lean = rand:NextNumber(-0.14, 0.14),
						})
						table.insert(frames, p.CFrame)
					end
				end
			end
		end
	end
	Stands.folder = folder
end

-- A wave that rolls along the seats.
function Stands.startWave()
	wave = 0
end

function Stands.roar(team: number, amount: number)
	if team == 0 then
		Stands.cheer[-1] = math.max(Stands.cheer[-1], amount)
		Stands.cheer[1] = math.max(Stands.cheer[1], amount)
	else
		Stands.cheer[team] = math.max(Stands.cheer[team], amount)
	end
end

function Stands.step(dt: number, speed: number)
	clock += dt * speed
	Stands.cheer[-1] = math.max(0, Stands.cheer[-1] - dt * 0.42)
	Stands.cheer[1] = math.max(0, Stands.cheer[1] - dt * 0.42)
	nextStep -= dt
	if nextStep > 0 or #parts == 0 then
		return
	end
	nextStep = 1 / 32
	if wave >= 0 then
		wave += dt * 2
		wavePos = -70 + wave * 46
		if wavePos > 90 then
			wave = -1
		end
	end
	local t = clock
	for i, f in fans do
		local excite = math.clamp(0.12 + Stands.heat * 0.55 + Stands.cheer[f.team], 0, 1.5)
		local s = math.abs(math.sin(t * (3.1 + excite * 3.4) * f.speed + f.phase))
		local up = s * excite * 1.25 * f.jump
		if wave >= 0 then
			local d = math.abs(f.cf.Position.X - wavePos)
			if d < 12 then
				up += (1 - d / 12) * 1.8
			end
		end
		local roll = math.sin(t * 1.7 * f.speed + f.phase) * (0.05 + 0.07 * excite) + f.lean * excite
		frames[i] = f.cf * CFrame.new(0, up, -excite * 0.15) * CFrame.Angles(0, 0, roll)
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

Stands.flags = flags
return Stands
