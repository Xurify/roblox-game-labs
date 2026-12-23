--!strict
--!native
-- The live carpet: field, border and fringe as editable meshes that are bent again every frame.
--   local c = Carpet.new(parent, origin, { width, depth, border, cell, field = skin, edge = skin, fringe = colour })
--   c:shape(function(x, z, near) return y, dx, dz, near end)    -- x, z in studs from the middle of the carpet
local AssetService = game:GetService("AssetService")
local Weave = require(script.Parent.Weave)

local Carpet = {}
Carpet.__index = Carpet

export type Shape = (x: number, z: number, near: number?) -> (number, number, number, number?)
export type Options = {
	width: number,
	depth: number,
	border: number,
	cell: number,
	field: SurfaceAppearance?,
	edge: SurfaceAppearance?,
	turn: boolean?, -- pattern runs along x instead of z
	fringeEnds: boolean?, -- tassels on the short ends only
}
-- A grid of corners. Row 1, column 1 and the last ones are outside the mesh: they only help the light.
type Sheet = {
	mesh: EditableMesh,
	nx: number,
	nz: number,
	x: { number },
	z: { number },
	vid: { number },
	nid: { number },
	flip: number,
	low: { boolean }, -- the outer lip, always on the floor
}
export type Rug = typeof(setmetatable(
	{} :: {
		sheets: { Sheet },
		tassels: { x: { number }, z: { number }, ox: { number }, oz: { number }, vid: { number }, mesh: EditableMesh }?,
		origin: CFrame,
		triangles: number,
		cost: number,
		parts: { MeshPart },
		meshes: { EditableMesh },
	},
	Carpet
))
local BASE, DEEP = 0.2, 14
local v3, noise = Vector3.new, math.noise

local function finish(em: EditableMesh, half: Vector3, name: string, parent: Instance, origin: CFrame): MeshPart
	-- two specks at the far corners keep the part's box the same however the carpet moves
	for side = -1, 1, 2 do
		local p = half * side
		local a, b, c =
			em:AddVertex(p), em:AddVertex(p - v3(0.01, 0, 0) * side), em:AddVertex(p - v3(0, 0, 0.01) * side)
		em:AddTriangle(a, b, c)
	end
	local part = AssetService:CreateMeshPartAsync(
		Content.fromObject(em),
		{ CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
	)
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CFrame = origin
	part.Parent = parent
	return part
end

-- at(i, j) gives x, z, u, v for i = 0..nx, j = 0..nz and one step beyond
local function sheet(
	em: EditableMesh,
	nx: number,
	nz: number,
	at: (i: number, j: number) -> (number, number, number, number),
	flip: number,
	lip: boolean
): Sheet
	local W = nx + 3
	local xs, zs = table.create(W * (nz + 3), 0), table.create(W * (nz + 3), 0)
	local vid, nid, uid = {}, {}, {}
	local low = {}
	local pts, ups, uvs = {}, {}, {}
	for j = -1, nz + 1 do
		for i = -1, nx + 1 do
			local k = (j + 1) * W + i + 2
			local x, z, u, v = at(i, j)
			xs[k], zs[k] = x, z
			if i >= 0 and j >= 0 and i <= nx and j <= nz then
				table.insert(pts, v3(x, BASE, z))
				table.insert(ups, Vector3.yAxis)
				table.insert(uvs, Vector2.new(u, v))
				table.insert(low, lip and j == 0)
			end
		end
	end
	local any = em :: any
	vid = any:BatchAdd(Enum.MeshAttribute.Vertex, pts)
	nid = any:BatchAdd(Enum.MeshAttribute.Normal, ups)
	uid = any:BatchAdd(Enum.MeshAttribute.UV, uvs)
	local faces, fn, fu = {}, {}, {}
	for j = 0, nz - 1 do
		for i = 0, nx - 1 do
			local a = j * (nx + 1) + i + 1
			local b, c, d = a + 1, a + nx + 2, a + nx + 1
			for _, t in if flip > 0 then { { a, d, c }, { a, c, b } } else { { a, c, d }, { a, b, c } } do
				table.insert(faces, { vid[t[1]], vid[t[2]], vid[t[3]] })
				table.insert(fn, { nid[t[1]], nid[t[2]], nid[t[3]] })
				table.insert(fu, { uid[t[1]], uid[t[2]], uid[t[3]] })
			end
		end
	end
	local fid = any:BatchAdd(Enum.MeshAttribute.Face, faces)
	any:BatchSetFaceAttributes(fid, fn)
	any:BatchSetFaceAttributes(fid, fu)
	return { mesh = em, nx = nx, nz = nz, x = xs, z = zs, vid = vid, nid = nid, flip = flip, low = low }
end

function Carpet.new(parent: Instance, origin: CFrame, o: Options): Rug
	local hx, hz, bw = o.width / 2, o.depth / 2, o.border
	local ix, iz = hx - bw, hz - bw
	local half = v3(hx + 4, DEEP, hz + 4)
	local tu, tv = Weave.tile.u, Weave.tile.v
	local sheets: { Sheet } = {}
	local triangles = 0
	-- two meshes only: each one takes 10 MB of the client's 80 MB for live meshes and images
	local field, trim = AssetService:CreateEditableMesh(), AssetService:CreateEditableMesh()
	local nx, nz = math.round(ix * 2 / o.cell), math.round(iz * 2 / o.cell)
	-- whole tiles, so that the pattern ends cleanly at the border
	local across, along = if o.turn then iz * 2 else ix * 2, if o.turn then ix * 2 else iz * 2
	local ru: number = math.max(1, math.round(across / tu))
	local rv: number = math.max(1, math.round(along / tv))
	table.insert(
		sheets,
		sheet(field, nx, nz, function(i, j)
			local a, b = i / nx, j / nz
			local x, z = (a * 2 - 1) * ix, (b * 2 - 1) * iz
			if o.turn then
				return x, z, b * ru, a * rv
			end
			return x, z, a * ru, b * rv
		end, 1, false)
	)
	triangles += nx * nz * 2
	if bw > 0 then
		local rows = math.max(4, math.round(bw / 0.62))
		for side = 1, 4 do
			local long = side <= 2
			local len = if long then hx else hz
			local n = math.round(len * 2 / 0.66)
			local reps = math.round(len * 2 / bw)
			table.insert(
				sheets,
				sheet(trim, n, rows + 1, function(i, j)
					local v = math.max(j - 1, if j < 0 then -1 else 0) / rows -- row 0 is the lip
					local inset = v * bw
					local a = (i / n * 2 - 1) * (len - inset)
					local out = (if long then hz else hx) - inset + (if j <= 0 then 0.06 else 0)
					local u = i / n * reps
					if side == 1 then
						return a, out, u, v
					elseif side == 2 then
						return -a, -out, u, v
					elseif side == 3 then
						return out, -a, u, v
					end
					return -out, a, u, v
				end, -1, true)
			)
			triangles += n * (rows + 1) * 2
		end
	end
	-- fringe: takes its colour from the pale cord in the border's picture
	local em = trim
	local t = { x = {}, z = {}, ox = {}, oz = {}, vid = {} :: { number }, mesh = em }
	local pitch = 0.62
	local up = em:AddNormal(Vector3.yAxis)
	local cord =
		{ em:AddUV(Vector2.new(0.1, 0.985)), em:AddUV(Vector2.new(0.14, 0.985)), em:AddUV(Vector2.new(0.12, 0.98)) }
	local function tassel(x: number, z: number, ox: number, oz: number)
		table.insert(t.x, x)
		table.insert(t.z, z)
		table.insert(t.ox, ox)
		table.insert(t.oz, oz)
		local ids = {}
		for _ = 1, 8 do
			table.insert(ids, em:AddVertex(v3(x, 0.1, z)))
		end
		for _, id in ids do
			table.insert(t.vid, id)
		end
		for row = 0, 2 do
			local a, b, c, d = ids[row * 2 + 1], ids[row * 2 + 2], ids[row * 2 + 4], ids[row * 2 + 3]
			for _, f in { { a, b, c }, { a, c, d }, { a, c, b }, { a, d, c } } do
				local face = em:AddTriangle(f[1], f[2], f[3])
				em:SetFaceUVs(face, cord)
				em:SetFaceNormals(face, { up, up, up })
			end
		end
		triangles += 12
	end
	local function run(len: number, put: (a: number) -> ())
		local n = math.round(len * 2 / pitch)
		for i = 0, n - 1 do
			put(((i + 0.5) / n * 2 - 1) * len)
		end
	end
	for side = -1, 1, 2 do
		if not (o.fringeEnds and o.turn) then
			run(hx, function(a)
				tassel(a, side * hz, 0, side)
			end)
		end
		if not o.fringeEnds or o.turn then
			run(hz, function(a)
				tassel(side * hx, a, side, 0)
			end)
		end
	end
	local parts = { finish(field, half, "Field", parent, origin), finish(trim, half, "Trim", parent, origin) }
	for i, skin in { o.field or false, o.edge or false } :: { any } do
		if skin then
			skin:Clone().Parent = parts[i]
		end
	end
	return setmetatable({
		sheets = sheets,
		tassels = t,
		origin = origin,
		triangles = triangles,
		cost = 0,
		parts = parts,
		meshes = { field, trim },
	}, Carpet)
end

-- Bends everything. Returns the seconds it took.
function Carpet.shape(self: Rug, fn: Shape): number
	local t0 = os.clock()
	for _, s in self.sheets do
		local W, N = s.nx + 3, #s.x
		local px, py, pz = table.create(N, 0), table.create(N, 0), table.create(N, 0)
		local rowNear: number? = nil
		for j = 0, s.nz + 2 do
			local near = rowNear
			for i = 1, W do
				local k = j * W + i
				local x, z = s.x[k], s.z[k]
				local y, dx, dz, n = fn(x, z, near)
				near = n
				if i == 1 then
					rowNear = n
				end
				px[k], pz[k] = x + dx, z + dz
				py[k] = BASE + y + noise(x * 0.17, z * 0.17, 3.3) * 0.07
			end
		end
		local pos, nor = table.create(#s.vid, Vector3.zero), table.create(#s.vid, Vector3.yAxis)
		local c = 0
		local flip = s.flip
		for j = 1, s.nz + 1 do
			for i = 2, s.nx + 2 do
				c += 1
				local k = j * W + i
				local l, r, u, d = k - 1, k + 1, k - W, k + W
				local ax, ay, az = px[r] - px[l], py[r] - py[l], pz[r] - pz[l]
				local bx, by, bz = px[d] - px[u], py[d] - py[u], pz[d] - pz[u]
				local nx, ny, nz = by * az - bz * ay, bz * ax - bx * az, bx * ay - by * ax
				local m = math.sqrt(nx * nx + ny * ny + nz * nz)
				if m > 1e-9 then
					m = flip / m
					nor[c] = v3(nx * m, ny * m, nz * m)
				end
				if s.low[c] then
					pos[c] = v3(px[k], math.max(0, py[k] - 0.24), pz[k])
				else
					pos[c] = v3(px[k], py[k], pz[k])
				end
			end
		end
		local any = s.mesh :: any
		any:BatchSetValues(s.vid, pos)
		any:BatchSetValues(s.nid, nor)
	end
	local t = self.tassels
	if t then
		local pos = table.create(#t.vid, Vector3.zero)
		local near: number? = nil
		for i = 1, #t.x do
			local x, z, ox, oz = t.x[i], t.z[i], t.ox[i], t.oz[i]
			local y0, dx0, dz0, n = fn(x, z, near)
			near = n
			local y1, dx1, dz1 = fn(x + ox * 1.5, z + oz * 1.5, near)
			local a = v3(x + dx0, y0 + BASE - 0.04, z + dz0)
			local lean = noise(i * 0.7, 2.2) * 0.35
			local b = v3(x + ox * 1.45 + dx1 - oz * lean, y1 * 0.8 + 0.06, z + oz * 1.45 + dz1 + ox * lean)
			local across = v3(-oz, 0, ox)
			local hang = math.min(0.35, y0 * 0.12)
			local base = (i - 1) * 8
			for row, w in { 0.2, 0.12, 0.2, 0.26 } do
				local f = (row - 1) / 3
				local p = a:Lerp(b, f) + v3(0, 0.1 * math.sin(f * 3.1) - hang * f * f, 0)
				pos[base + row * 2 - 1] = p - across * w
				pos[base + row * 2] = p + across * w
			end
		end
		(t.mesh :: any):BatchSetValues(t.vid, pos)
	end
	self.cost = os.clock() - t0
	return self.cost
end

function Carpet.destroy(self: Rug)
	for i, part in self.parts do
		part:Destroy()
		self.meshes[i]:Destroy()
	end
end

return Carpet
