--!strict
--!native
--[[ The blankets under your feet. The picture and the feet both ask Sim/Land.height, so they always agree.
  Ground.prepare()                      sews the cloth, once
  Ground.show(land, origin, parent)     sews the cloth of this dream (yields a moment)
  Ground.hide()
  Ground.step(t, eye, dt)               moves the waves; t = seconds since the dream began, eye = where the camera is
  Ground.feet(root, t, sunk)            something solid under this body, `sunk` studs deep in the cloth (only on your own screen)
  Ground.y(x, z, t)                     height, for everything that stands on it
One editable mesh of 65 x 65 points. Only a part of its rows is moved each frame, so a pass takes about 1/30 s.
For another look change `patch` (colour of a square) and the material; keep heights out of here. ]]
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Land = require(ReplicatedStorage.Shared.Sim.Land)

local Ground = {}

local N, GAP = 65, 5
local HALF = (N - 1) / 2 * GAP
local PASS = 30 -- whole passes a second

local land: Land.Land? = nil
local origin = Vector3.zero
local mesh: EditableMesh? = nil
local part: MeshPart? = nil
local verts: { number } = {}
local normals: { number } = {}
local ys: { number } = table.create(N * N, 0)
local colours: { [string]: number } = {}

local floor = Instance.new("Part")
floor.Name = "Feet"
floor.Size = Vector3.new(16, 1, 16)
floor.Anchored = true
floor.Transparency = 1
floor.CanQuery = false
floor.CanTouch = false
floor.CastShadow = false
floor.CustomPhysicalProperties = PhysicalProperties.new(1, 1, 0)

-- colour of one square of the quilt
local PALE = {
	Color3.fromRGB(214, 222, 240),
	Color3.fromRGB(186, 200, 230),
	Color3.fromRGB(232, 228, 232),
	Color3.fromRGB(164, 182, 220),
	Color3.fromRGB(200, 208, 236),
}
local function patch(i: number, j: number): number
	return (i * 3 + j * 5 + (i * j) % 3) % #PALE + 1
end

local function sew()
	local ok, em = pcall(function()
		return AssetService:CreateEditableMesh()
	end)
	if not ok or not em then
		warn("no cloth: " .. tostring(em))
		return
	end
	local m: EditableMesh = em
	for k, c in PALE do
		colours["a" .. k] = m:AddColor(c, 1)
		colours["b" .. k] = m:AddColor(c:Lerp(Color3.fromRGB(70, 82, 130), 0.45), 1)
	end
	for r = 0, N - 1 do
		for c = 0, N - 1 do
			local i = r * N + c + 1
			verts[i] = m:AddVertex(Vector3.new(c * GAP - HALF, 0, r * GAP - HALF))
			normals[i] = m:AddNormal(Vector3.yAxis)
		end
	end
	-- two far corners keep the size of the part the same whatever the waves do
	for _, s in { -1, 1 } do
		local a = m:AddVertex(Vector3.new(s * HALF, s * 60, s * HALF))
		local b = m:AddVertex(Vector3.new(s * HALF, s * 60, s * (HALF - 0.01)))
		local c = m:AddVertex(Vector3.new(s * (HALF - 0.01), s * 60, s * HALF))
		m:AddTriangle(a, b, c)
	end
	local function face(a: number, b: number, c: number, colour: number)
		local f = m:AddTriangle(verts[a], verts[b], verts[c])
		if f then
			m:SetFaceNormals(f, { normals[a], normals[b], normals[c] })
			m:SetFaceColors(f, { colour, colour, colour })
		end
	end
	for r = 0, N - 2 do
		for c = 0, N - 2 do
			local x, z = (c + 0.5) * GAP - HALF, (r + 0.5) * GAP - HALF
			if x * x + z * z < 168 * 168 then
				local i = r * N + c + 1
				local qi, qj = x // Land.QUILT, z // Land.QUILT
				local seam = (x % Land.QUILT) < GAP * 0.6 or (z % Land.QUILT) < GAP * 0.6
				local colour = colours[(if seam then "b" else "a") .. patch(qi, qj)]
				face(i, i + N, i + 1, colour)
				face(i + 1, i + N, i + N + 1, colour)
			end
		end
		if r % 8 == 0 then
			task.wait()
		end
	end
	mesh = m
	local done, p = pcall(function()
		return AssetService:CreateMeshPartAsync(
			Content.fromObject(m),
			{ CollisionFidelity = Enum.CollisionFidelity.Box }
		)
	end)
	if done and p then
		local mp: MeshPart = p
		mp.Name = "Blankets"
		mp.Anchored = true
		mp.CanCollide = false
		mp.CanQuery = false
		mp.CanTouch = false
		mp.Material = Enum.Material.SmoothPlastic
		mp.Color = Color3.new(1, 1, 1)
		mp.DoubleSided = true
		part = mp
	else
		warn("no cloth: " .. tostring(p))
	end
end

function Ground.y(x: number, z: number, t: number): number
	return if land then Land.height(land, x, z, t) else 0
end

local at = 0 -- the next row
local owed = 0
local function row(r: number, t: number)
	local l, m = land, mesh
	if not l or not m then
		return
	end
	local z = r * GAP - HALF
	local base = r * N
	for c = 0, N - 1 do
		local i = base + c + 1
		local x = c * GAP - HALF
		if x * x + z * z < 175 * 175 then
			local y = Land.height(l, x, z, t)
			ys[i] = y
			m:SetPosition(verts[i], Vector3.new(x, y, z))
			local left = if c > 0 then ys[i - 1] else y
			local up = if r > 0 then ys[i - N] else y
			local down = if r < N - 1 then ys[i + N] else y
			local right = if c < N - 1 then ys[i + 1] else y
			m:SetNormal(normals[i], Vector3.new(left - right, GAP * 2, up - down).Unit)
		end
	end
end

local busy = false
function Ground.prepare()
	if mesh or busy then
		return
	end
	busy = true
	sew()
	busy = false
end

function Ground.show(l: Land.Land, o: Vector3, parent: Instance)
	land, origin = l, o
	Ground.prepare()
	for _ = 1, 100 do -- still being sewn
		if not busy then
			break
		end
		task.wait(0.05)
	end
	for _ = 1, 2 do
		for r = 0, N - 1 do
			row(r, 0)
		end
	end
	local p = part
	if p then
		p.CFrame = CFrame.new(o)
		p.Parent = parent
	end
	floor.Parent = parent
end

function Ground.hide()
	if part then
		part.Parent = nil
	end
	floor.Parent = nil
end

-- for Moments/Gather and Moments/Turn: the cloth itself; while `Ground.taken` somebody else moves it
Ground.taken = false
function Ground.raw(): (MeshPart?, EditableMesh?, { number }, { number })
	return part, mesh, verts, normals
end

function Ground.step(t: number, dt: number)
	if not part or not part.Parent or Ground.taken then
		return
	end
	owed = math.min(owed + dt * PASS * N, N)
	for _ = 1, math.floor(owed) do
		owed -= 1
		row(at, t)
		at = (at + 1) % N
	end
end

function Ground.feet(root: BasePart, t: number, sunk: number)
	local l = land
	if l then
		local p = root.Position - origin
		local nx, ny, nz = Land.normal(l, p.X, p.Z, t)
		local up = Vector3.new(nx, ny, nz)
		local spot = origin + Vector3.new(p.X, Land.height(l, p.X, p.Z, t), p.Z)
		local side = up:Cross(Vector3.zAxis).Unit
		floor.CFrame = CFrame.fromMatrix(spot - up * (0.5 + sunk), side, up)
	end
end

return Ground
