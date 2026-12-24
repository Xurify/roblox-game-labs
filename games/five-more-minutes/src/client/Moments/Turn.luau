--!strict
--!native
--[[ One layer deeper: the seam under you opens, and the old land rolls away to both sides like a sheet that is turned down.
Under it lies the next one. The old land is a second cloth, sewn after Look/Ground's own; its lining is striped.
  Turn.build()                          (yields)
  Turn.open(origin, at, along, t)       at = your feet, along = where the camera looks, t = seconds of the dream
  Turn.step(t) -> 0..1                  a swell for the camera; 0 when nothing happens ]]
local Look = script.Parent.Parent.Look
local AssetService = game:GetService("AssetService")
local Ground = require(Look.Ground)

local Turn = {}

local N, GAP = 65, 5
local HALF = (N - 1) / 2 * GAP
local EDGE = 170
local LONG = 3.3 -- seconds until the last of it falls over the edge of the bed
local ZIP = 330 -- how fast the seam opens, studs a second
local sin, cos, sqrt, abs, max, min, clamp = math.sin, math.cos, math.sqrt, math.abs, math.max, math.min, math.clamp

local mesh: EditableMesh? = nil
local part: MeshPart? = nil
local verts: { number }, up: { number }, low: { number } = {}, {}, {}
-- where the seam opens, the cloth has to be cut: the faces across it are taken out, and sewn in again before the next time
type Face = { id: number, v: { number }, n: { number }, uv: { number }, col: { number } }
local byCol: { { Face } }, byRow: { { Face } } = {}, {}
local cut: { Face } = {}
local uvs: { [number]: number }, dyes: { [number]: number } = {}, {} -- what a place or a colour of the land is called here
local worn: { number } = {} -- which cloth each cell has here: layer * 10 + size
local looked = 0
local on = false
local began, sx, sz, dx, dz = 0, 0, 0, 0, 1
local turn = 0

local function dress(m: EditableMesh, f: Face)
	m:SetFaceNormals(f.id, f.n)
	m:SetFaceUVs(f.id, f.uv)
	m:SetFaceColors(f.id, f.col)
end

function Turn.build()
	local from, old, theirs = Ground.raw()
	if mesh or not old or not from then
		return
	end
	local ok, em = pcall(function()
		return AssetService:CreateEditableMesh()
	end)
	if not ok or not em then
		warn("[Turn] " .. tostring(em))
		return
	end
	local m: EditableMesh = em
	local index: { [number]: number } = {}
	for i = 1, N * N do
		local x, z = ((i - 1) % N) * GAP - HALF, ((i - 1) // N) * GAP - HALF
		verts[i] = m:AddVertex(Vector3.new(x, 0, z))
		up[i], low[i] = m:AddNormal(Vector3.yAxis), m:AddNormal(-Vector3.yAxis)
		index[theirs[i]] = i
	end
	for _, s in { -1, 1 } do -- keeps the size of the part the same
		local a = m:AddVertex(Vector3.new(s * HALF, s * 60, s * HALF))
		local b = m:AddVertex(Vector3.new(s * HALF, s * 60, s * (HALF - 0.01)))
		local c = m:AddVertex(Vector3.new(s * (HALF - 0.01), s * 60, s * HALF))
		m:AddTriangle(a, b, c)
	end
	local stripes = {
		m:AddColor(Color3.fromRGB(255, 246, 226), 1),
		m:AddColor(Color3.fromRGB(250, 150, 134), 1),
		m:AddColor(Color3.fromRGB(255, 238, 206), 1),
		m:AddColor(Color3.fromRGB(255, 214, 150), 1),
	}
	for n, f in old:GetFaces() do
		local v = old:GetFaceVertices(f)
		local a, b, c = index[v[1]], index[v[2]], index[v[3]]
		if a and b and c then
			local uv, col = {}, {}
			for k, id in old:GetFaceUVs(f) do
				if not uvs[id] then
					uvs[id] = m:AddUV(old:GetUV(id) or Vector2.zero)
				end
				uv[k] = uvs[id]
			end
			for k, id in old:GetFaceColors(f) do
				if not dyes[id] then
					dyes[id] = m:AddColor(old:GetColor(id) or Color3.new(1, 1, 1), 1)
				end
				col[k] = dyes[id]
			end
			local top = m:AddTriangle(verts[a], verts[b], verts[c])
			local under = m:AddTriangle(verts[a], verts[c], verts[b])
			local s = stripes[min((a - 1) % N, (b - 1) % N, (c - 1) % N) % 4 + 1]
			if top and under then
				local x, z = min((a - 1) % N, (b - 1) % N, (c - 1) % N) + 1, (min(a, b, c) - 1) // N + 1
				for _, f2 in
					{
						{
							id = top,
							v = { verts[a], verts[b], verts[c] },
							n = { up[a], up[b], up[c] },
							uv = uv,
							col = col,
						},
						{
							id = under,
							v = { verts[a], verts[c], verts[b] },
							n = { low[a], low[c], low[b] },
							uv = { uv[1], uv[3], uv[2] },
							col = { s, s, s },
						},
					}
				do
					dress(m, f2)
					byCol[x] = byCol[x] or {}
					byRow[z] = byRow[z] or {}
					table.insert(byCol[x], f2)
					table.insert(byRow[z], f2)
				end
			end
		end
		if n % 700 == 0 then
			task.wait()
		end
	end
	local done, p = pcall(function()
		return AssetService:CreateMeshPartAsync(
			Content.fromObject(m),
			{ CollisionFidelity = Enum.CollisionFidelity.Box }
		)
	end)
	if not done or not p then
		warn("[Turn] " .. tostring(p))
		return
	end
	local mp: MeshPart = p
	mp.Name = "OldLand"
	mp.Anchored = true
	mp.CanCollide, mp.CanQuery, mp.CanTouch = false, false, false
	mp.Material = from.Material
	mp.DoubleSided = false
	mesh, part = m, mp
end

local function gone(s: number): number -- how far the cloth has rolled back, s seconds after it opened there
	if s <= 0 then
		return 0
	end
	return 196 * (s / 2.8) ^ 1.6
end

local function row(r: number, t: number, s: number)
	local m = mesh :: EditableMesh
	local z = r * GAP - HALF
	for c = 0, N - 1 do
		local x = c * GAP - HALF
		if x * x + z * z < 175 * 175 then
			local i = r * N + c + 1
			local ax, az = x - sx, z - sz
			local along, across = ax * dx + az * dz, -ax * dz + az * dx
			local side = if across < 0 then -1 else 1
			local u = abs(across)
			local front = gone(s - abs(along) / ZIP)
			if u >= front then
				if (r + turn) % 3 == 0 then
					m:SetPosition(verts[i], Vector3.new(x, Ground.y(x, z, t) + 0.3, z))
					m:SetNormal(up[i], Vector3.yAxis)
				end
			else
				local R = min(1.3 + front * 0.085, 8.5)
				local a = (front - u) / R
				local tight = R * max(0.3, 1 - 0.035 * a)
				local out = front - tight * sin(a)
				-- the roll lies on the new land and falls over its edge
				local fx, fz = sx + dx * along - dz * side * front, sz + dz * along + dx * side * front
				local g = Ground.y(fx, fz, t)
				local over = sqrt(fx * fx + fz * fz)
				if over > EDGE then
					g -= (over - EDGE) * 1.5
				end
				local y = g + R - tight * cos(a)
				m:SetPosition(
					verts[i],
					Vector3.new(sx + dx * along - dz * side * out, y, sz + dz * along + dx * side * out)
				)
				local nx, ny = sin(a), cos(a)
				local n = Vector3.new(-dz * side * nx, ny, dx * side * nx)
				m:SetNormal(up[i], n)
				m:SetNormal(low[i], -n)
			end
		end
	end
end

-- The next layer has other cloth. Between two turns this one is sewn over, a few cells in a frame.
local function wear(most: number)
	local m = mesh
	if not m then
		return
	end
	local cells = Ground.cells
	for _ = 1, math.min(#cells, most) do
		looked = looked % #cells + 1
		local q = cells[looked]
		local is = q.layer * 10 + q.size
		if worn[looked] ~= is then
			worn[looked] = is
			local places, tints = Ground.cut(q.r, q.c, q.layer, q.size)
			for k = 1, 4 do
				local u, c = uvs[q.uv[k]], dyes[q.col[k]]
				if u and c then
					m:SetUV(u, places[k])
					m:SetColor(c, tints[k])
				end
			end
		end
	end
end

function Turn.open(origin: Vector3, at: Vector3, along: Vector3, t: number)
	local p = part
	local from = Ground.raw()
	if not p or not from then
		return
	end
	-- it looks as the land looks now
	for _, c in p:GetChildren() do
		c:Destroy()
	end
	for _, c in from:GetChildren() do
		if c:IsA("SurfaceAppearance") then
			c:Clone().Parent = p
		end
	end
	p.Color = from.Color
	wear(math.huge)
	Ground.covered = true
	began = os.clock()
	sx, sz = at.X - origin.X, at.Z - origin.Z
	local flat = Vector3.new(along.X, 0, along.Z)
	flat = if flat.Magnitude < 0.01 then -Vector3.zAxis else flat.Unit
	-- along a real seam of the quilt: the way you look, squared up; the strip of cells under your feet is cut
	local m = mesh :: EditableMesh
	for _, f in cut do
		local id = m:AddTriangle(f.v[1], f.v[2], f.v[3])
		if id then
			f.id = id
			dress(m, f)
		end
	end
	if abs(flat.X) > abs(flat.Z) then
		dx, dz = (if flat.X < 0 then -1 else 1), 0
		local r = clamp((sz + HALF) // GAP, 0, N - 2)
		sz = (r + 0.5) * GAP - HALF
		cut = byRow[r + 1] or {}
	else
		dx, dz = 0, (if flat.Z < 0 then -1 else 1)
		local c = clamp((sx + HALF) // GAP, 0, N - 2)
		sx = (c + 0.5) * GAP - HALF
		cut = byCol[c + 1] or {}
	end
	for _, f in cut do
		m:RemoveFace(f.id)
	end
	on = true
	for _ = 1, 3 do
		turn += 1
		for r = 0, N - 1 do
			row(r, t, 0)
		end
	end
	p.CFrame = CFrame.new(origin)
	p.Parent = from.Parent
end

function Turn.step(t: number): number
	local p = part
	if not on or not p then
		wear(60)
		return 0
	end
	local s = os.clock() - began
	if s > LONG or not p.Parent then
		on = false
		Ground.covered = false
		p.Parent = nil
		return 0
	end
	turn += 1
	for r = 0, N - 1 do
		row(r, t, s)
	end
	return sin(math.pi * clamp(s / LONG, 0, 1) ^ 0.6) ^ 2
end

return Turn
