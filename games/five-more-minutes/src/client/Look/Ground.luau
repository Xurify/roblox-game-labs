--!strict
--!native
--[[ The blankets under your feet. The picture and the feet both ask Sim/Land.height, so they always agree.
  Ground.prepare()                      sews the cloth, once
  Ground.show(land, origin, parent)     sews the cloth of this dream (yields a moment)
  Ground.hide()
  Ground.step(t, eye, dt)               moves the waves; t = seconds since the dream began, eye = where the camera is
  Ground.feet(root, t, sunk)            something solid under this body, `sunk` studs deep in the cloth (only on your own screen)
  Ground.y(x, z, t)                     height, for everything that stands on it
  Ground.tint(colour)                   the dye of the whole quilt (deeper = darker)
  Ground.cut(r, c, layer) -> places, colours     what one cell shows; the cloth of a layer rolls out under its first wave
  Ground.home(k)                        back to the cloth of your blanket, 0..1
One editable mesh of 65 x 65 points. Only a part of its rows is moved each frame, so a pass takes about 1/30 s.
Which square has which colour and stuff in which layer: Cloth.square; keep heights out of here. ]]
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Land = require(ReplicatedStorage.Shared.Sim.Land)
local Cloth = require(script.Parent.Cloth)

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
local floor = Instance.new("Part")
floor.Name = "Feet"
floor.Size = Vector3.new(16, 1, 16)
floor.Anchored = true
floor.Transparency = 1
floor.CanQuery = false
floor.CanTouch = false
floor.CastShadow = false
floor.CustomPhysicalProperties = PhysicalProperties.new(1, 1, 0)

local HEM, DARK = Color3.fromRGB(255, 226, 170), Color3.fromRGB(70, 84, 150)
local STEP = Land.QUILT // GAP -- mesh cells in one square
-- what one cell of the mesh looks like in this layer: four places in the picture, four colours
local function cut(r: number, c: number, layer: number, size: number?): ({ Vector2 }, { Color3 }, number)
	local x, z = (c + 0.5) * GAP - HALF, (r + 0.5) * GAP - HALF
	local tint, stuff, star, seams = Cloth.square(x // Land.QUILT, z // Land.QUILT, layer)
	local qx, qz = ((x % Land.QUILT) // GAP), ((z % Land.QUILT) // GAP)
	local cell = Cloth.cell(stuff, star, qx * 4 // STEP, qz * 4 // STEP, seams, size)
	local a0, b0 = (qx % 2) / 2, (qz % 2) / 2
	local uv, col = {}, {}
	for k = 1, 4 do
		local dx, dz = (k - 1) % 2, (k - 1) // 2
		uv[k] = cell(a0 + dx * 0.5, b0 + dz * 0.5)
		local far = math.sqrt(((c + dx) * GAP - HALF) ^ 2 + ((r + dz) * GAP - HALF) ^ 2)
		local hem = math.clamp((far - 124) / 9, 0, 1)
		local down = math.clamp((far - 148) / 12, 0, 1)
		col[k] = tint:Lerp(HEM, hem):Lerp(DARK, down)
	end
	return uv, col, stuff
end
Ground.cut = cut
type Cell = {
	r: number,
	c: number,
	far: number,
	uv: { number },
	col: { number },
	layer: number,
	size: number,
	stuff: number,
}
local cells: { Cell } = {} -- from the middle outwards
Ground.cells = cells -- Moments/Turn sews the same cloth a second time

local function sew()
	local ok, em = pcall(function()
		return AssetService:CreateEditableMesh()
	end)
	if not ok or not em then
		warn("no cloth: " .. tostring(em))
		return
	end
	local m: EditableMesh = em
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
	for r = 0, N - 2 do
		for c = 0, N - 2 do
			local x, z = (c + 0.5) * GAP - HALF, (r + 0.5) * GAP - HALF
			if x * x + z * z < 168 * 168 then
				local i = r * N + c + 1
				local corners = { i, i + 1, i + N, i + N + 1 }
				local places, dyes, stuff = cut(r, c, 1)
				local uv, col = {}, {}
				for k = 1, 4 do
					uv[k] = m:AddUV(places[k])
					col[k] = m:AddColor(dyes[k], 1)
				end
				table.insert(cells, {
					r = r,
					c = c,
					far = math.sqrt(x * x + z * z),
					uv = uv,
					col = col,
					layer = 1,
					size = 1,
					stuff = stuff,
				})
				for _, t in { { 1, 3, 2 }, { 2, 3, 4 } } do
					local f = m:AddTriangle(verts[corners[t[1]]], verts[corners[t[2]]], verts[corners[t[3]]])
					if f then
						m:SetFaceNormals(f, { normals[corners[t[1]]], normals[corners[t[2]]], normals[corners[t[3]]] })
						m:SetFaceUVs(f, { uv[t[1]], uv[t[2]], uv[t[3]] })
						m:SetFaceColors(f, { col[t[1]], col[t[2]], col[t[3]] })
					end
				end
			end
		end
		if r % 8 == 0 then
			task.wait()
		end
	end
	table.sort(cells, function(a: Cell, b: Cell)
		return a.far < b.far
	end)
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
		Cloth.wear(mp, "quilt")
		Cloth.glows(mp)
		part = mp
	else
		warn("no cloth: " .. tostring(p))
	end
end

function Ground.y(x: number, z: number, t: number): number
	return if land then Land.height(land, x, z, t) else 0
end

function Ground.tint(c: Color3)
	local s = part and part:FindFirstChildOfClass("SurfaceAppearance")
	if s then
		s.Color = c
	end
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

-- new cloth rolls out from the middle, under the big wave of a new layer
local wears, dressed = 1, 0 -- which layer, how many cells have it already
local function dress(layer: number, front: number)
	local m = mesh
	if not m then
		return
	end
	if layer ~= wears then
		wears, dressed = layer, 0
	end
	local most = if front == math.huge then #cells else dressed + 900 -- no more than that in one frame
	while dressed < math.min(#cells, most) and cells[dressed + 1].far < front do
		dressed += 1
		local q = cells[dressed]
		q.layer = layer
		local places, dyes, stuff = cut(q.r, q.c, layer, q.size)
		q.stuff = stuff
		for k = 1, 4 do
			m:SetUV(q.uv[k], places[k])
			m:SetColor(q.col[k], dyes[k])
		end
	end
end
-- what is far away wears the smaller picture; a few hundred cells are looked at in every frame
local seen = 0
local function focus(eye: Vector3)
	local m = mesh
	if not m or #cells == 0 then
		return
	end
	for _ = 1, 320 do
		seen = seen % #cells + 1
		local q = cells[seen]
		-- a whole piece of the quilt at once: the change hides under its seams
		local x, z = (q.c // STEP + 0.5) * STEP * GAP - HALF - eye.X, (q.r // STEP + 0.5) * STEP * GAP - HALF - eye.Z
		local far = math.sqrt(x * x + z * z + eye.Y * eye.Y)
		local size = q.size
		local near = if q.stuff == 1 or q.stuff == 2 or q.stuff == 6 then 60 else 84 -- fine ribs flicker sooner
		if size == 1 and far > near or size == 3 and far < 176 then
			size = 2
		elseif size == 2 then
			size = if far < near - 8 then 1 elseif far > 190 then 3 else 2
		end
		if size ~= q.size then
			q.size = size
			local places = cut(q.r, q.c, q.layer, size)
			for k = 1, 4 do
				m:SetUV(q.uv[k], places[k])
			end
		end
	end
end
Ground.LAYERS = 4 -- so many different cloths; deeper ones only get darker
-- on the way up it turns into the blanket on your bed again; k 0..1
function Ground.home(k: number)
	dress(1, k * 200)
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
	dress(1, math.huge)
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
Ground.covered = false -- the old land still lies on top (Moments/Turn)
function Ground.raw(): (MeshPart?, EditableMesh?, { number }, { number })
	return part, mesh, verts, normals
end

function Ground.step(t: number, dt: number, home: boolean?)
	if not part or not part.Parent or Ground.taken then
		return
	end
	if not home then
		-- under the old land that is just being turned down it can all change at once
		dress(
			math.min(t // 30 + 1, Ground.LAYERS),
			if t < 30 then math.huge elseif Ground.covered then 1e6 else (t % 30 - 0.5) * 46
		)
	end
	focus(workspace.CurrentCamera.CFrame.Position - origin)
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
