--!strict
--!native
-- The live carpet: field, border and fringe as editable meshes that are bent again every frame.
--   local c = Carpet.new(parent, origin, { width, depth, border, cell, field = skin, edge = skin, fringe = colour })
--   c:shape(function(x, z) return y, dx, dz end)    -- x, z in studs from the middle of the carpet
local AssetService = game:GetService("AssetService")
local Weave = require(script.Parent.Weave)

local Carpet = {}
Carpet.__index = Carpet
Carpet.all = {} :: { any }

export type Shape = (x: number, z: number) -> (number, number, number)
export type Options = {
	width: number,
	depth: number,
	border: number,
	cell: number,
	field: SurfaceAppearance?,
	edge: SurfaceAppearance?,
	halves: { SurfaceAppearance }?, -- two pictures side by side instead of a repeating field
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
	rest: { number }, -- how high it lies with nothing under it
	px: { number },
	py: { number },
	pz: { number },
	done: { number }, -- the frame in which a corner was worked out last
}
export type Rug = typeof(setmetatable(
	{} :: {
		sheets: { Sheet },
		tassels: {
			x: { number },
			z: { number },
			ox: { number },
			oz: { number },
			vid: { number },
			mesh: EditableMesh,
			runs: { [number]: { number } },
		}?,
		patches: { [number]: { Patch } },
		origin: CFrame,
		triangles: number,
		cost: number,
		frame: number,
		parts: { MeshPart },
		meshes: { EditableMesh },
	},
	Carpet
))
local BASE, DEEP = 0.2, 14
local TASSEL = { 0.05, 0.13, 0.06, 0.13, 0.17, 0.12 } -- half widths: cord, knot, neck, strands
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
	local rest = table.create(#xs, BASE)
	for k, x in xs do
		rest[k] = BASE + noise(x * 0.17, zs[k] * 0.17, 3.3) * 0.07
	end
	return {
		mesh = em,
		nx = nx,
		nz = nz,
		x = xs,
		z = zs,
		vid = vid,
		nid = nid,
		flip = flip,
		low = low,
		rest = rest,
		px = table.create(#xs, 0),
		py = table.create(#xs, 0),
		pz = table.create(#xs, 0),
		done = table.create(#xs, 0),
	}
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
	local fields = { field }
	if o.halves then
		table.insert(fields, AssetService:CreateEditableMesh())
		local n = nx // 2
		for h = 0, 1 do
			table.insert(
				sheets,
				sheet(fields[h + 1], n, nz, function(i, j)
					local a, b = i / n, j / nz
					return (a + h - 1) * ix, (b * 2 - 1) * iz, 0.0008 + a * 0.9984, b -- off the rim, or a line shows
				end, 1, false)
			)
		end
	else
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
	end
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
	local t =
		{ x = {}, z = {}, ox = {}, oz = {}, vid = {} :: { number }, mesh = em, runs = {} :: { [number]: { number } } }
	local pitch = 0.44
	local up = em:AddNormal(Vector3.yAxis)
	local cord =
		{ em:AddUV(Vector2.new(0.1, 0.985)), em:AddUV(Vector2.new(0.14, 0.985)), em:AddUV(Vector2.new(0.12, 0.98)) }
	local function tassel(x: number, z: number, ox: number, oz: number)
		table.insert(t.x, x)
		table.insert(t.z, z)
		table.insert(t.ox, ox)
		table.insert(t.oz, oz)
		local ids = {}
		for _ = 1, #TASSEL * 2 do
			local id = em:AddVertex(v3(x, 0.1, z))
			table.insert(ids, id)
			table.insert(t.vid, id)
		end
		for row = 0, #TASSEL - 2 do
			local p, q, r, s = ids[row * 2 + 1], ids[row * 2 + 2], ids[row * 2 + 4], ids[row * 2 + 3]
			for _, f in { { p, q, r }, { p, r, s } } do
				local face = em:AddTriangle(f[1], f[2], f[3])
				em:SetFaceUVs(face, cord)
				em:SetFaceNormals(face, { up, up, up })
			end
			triangles += 2
		end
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
	local parts, meshes = {}, {}
	local skins: { SurfaceAppearance? } = {}
	for i, m in fields do
		table.insert(parts, finish(m, half, "Field", parent, origin))
		table.insert(meshes, m)
		skins[i] = if o.halves then o.halves[i] else o.field
	end
	table.insert(parts, finish(trim, half, "Trim", parent, origin))
	table.insert(meshes, trim)
	skins[#parts] = o.edge
	for i, part in parts do
		local skin = skins[i]
		if skin then
			skin:Clone().Parent = part
		end
		part.DoubleSided = true
	end
	local rug: any = setmetatable({
		sheets = sheets,
		tassels = t,
		origin = origin,
		triangles = triangles,
		cost = 0,
		frame = 0,
		patches = {},
		parts = parts,
		meshes = meshes,
	}, Carpet)
	table.insert(Carpet.all, rug)
	return rug
end

-- Splits the work into patches of about 10 by 10 corners. A patch that lies flat and stays flat costs nothing.
local PATCH = 10
type Patch = {
	i0: number,
	i1: number,
	j0: number,
	j1: number,
	vid: { number },
	nid: { number },
	low: { boolean },
	x: number,
	z: number,
	r: number,
	flat: boolean,
}
local function cut(s: Sheet): { Patch }
	local out = {}
	for cj = 0, s.nz, PATCH do
		for ci = 0, s.nx, PATCH do
			local i1, j1 = math.min(s.nx, ci + PATCH - 1), math.min(s.nz, cj + PATCH - 1)
			local vid, nid, low = {}, {}, {}
			local lo: Vector3, hi: Vector3 = Vector3.one * math.huge, Vector3.one * -math.huge
			for j = cj, j1 do
				for i = ci, i1 do
					local c = j * (s.nx + 1) + i + 1
					table.insert(vid, s.vid[c])
					table.insert(nid, s.nid[c])
					table.insert(low, s.low[c])
					local k = (j + 1) * (s.nx + 3) + i + 2
					local q = v3(s.x[k], 0, s.z[k])
					lo, hi = lo:Min(q) :: Vector3, hi:Max(q) :: Vector3
				end
			end
			local mid = (lo + hi) / 2
			table.insert(out, {
				i0 = ci,
				i1 = i1,
				j0 = cj,
				j1 = j1,
				vid = vid,
				nid = nid,
				low = low,
				x = mid.X,
				z = mid.Z,
				r = (hi - lo).Magnitude / 2,
				flat = false,
			})
		end
	end
	return out
end

Carpet.sent = 0 -- seconds spent handing corners to the engine, for measuring
Carpet.lazy = true -- false: work everything out every frame, to measure what sleeping patches save

-- Neighbouring patches share corners, so every corner is worked out once per frame and kept in the sheet.
local function bend(s: Sheet, p: Patch, fn: Shape, frame: number)
	local px, py, pz, done = s.px, s.py, s.pz, s.done
	local row = s.nx + 3
	for j = p.j0, p.j1 + 2 do
		for k = j * row + p.i0 + 1, j * row + p.i1 + 3 do
			if done[k] ~= frame then
				done[k] = frame
				local x, z = s.x[k], s.z[k]
				local y, dx, dz = fn(x, z)
				px[k], pz[k] = x + dx, z + dz
				py[k] = math.max(0.12, s.rest[k] + y) -- never through the floor
			end
		end
	end
	local pos, nor = table.create(#p.vid, Vector3.zero), table.create(#p.vid, Vector3.yAxis)
	local c = 0
	for j = p.j0 + 1, p.j1 + 1 do
		for k = j * row + p.i0 + 2, j * row + p.i1 + 2 do
			c += 1
			local l, r, u, d = k - 1, k + 1, k - row, k + row
			local ax, ay, az = px[r] - px[l], py[r] - py[l], pz[r] - pz[l]
			local bx, by, bz = px[d] - px[u], py[d] - py[u], pz[d] - pz[u]
			local nx, ny, nz = by * az - bz * ay, bz * ax - bx * az, bx * ay - by * ax
			local m = math.sqrt(nx * nx + ny * ny + nz * nz)
			if m > 1e-9 then
				m = s.flip / m
				nor[c] = v3(nx * m, ny * m, nz * m)
			end
			pos[c] = v3(px[k], if p.low[c] then math.max(0, py[k] - 0.24) else py[k], pz[k])
		end
	end
	local any = s.mesh :: any
	local t0 = os.clock()
	any:BatchSetValues(p.vid, pos)
	any:BatchSetValues(p.nid, nor)
	Carpet.sent += os.clock() - t0
end

-- Bends the carpet. awake(x, z, r) says whether anything can move within r studs of a spot; without it everything is
-- worked out again. Returns the seconds it took.
function Carpet.shape(self: Rug, fn: Shape, awake: ((x: number, z: number, r: number) -> boolean)?): number
	local t0 = os.clock()
	self.frame += 1
	for i, s in self.sheets do
		local list = self.patches[i]
		if not list then
			list = cut(s)
			self.patches[i] = list
		end
		for _, p in list do
			local up = not awake or not Carpet.lazy or awake(p.x, p.z, p.r)
			if up or not p.flat then
				bend(s, p, fn, self.frame)
				p.flat = not up
			end
		end
	end
	local t = self.tassels
	if t then
		local rows = #TASSEL
		for from = 1, #t.x, 24 do
			local to = math.min(#t.x, from + 23)
			local up = not awake or awake((t.x[from] + t.x[to]) / 2, (t.z[from] + t.z[to]) / 2, 8)
			local ids = t.runs[from]
			if up or not ids then
				local pos = table.create((to - from + 1) * rows * 2, Vector3.zero)
				for i = from, to do
					local x, z, ox, oz = t.x[i], t.z[i], t.ox[i], t.oz[i]
					local y0, dx0, dz0 = fn(x, z)
					local y1, dx1, dz1 = fn(x + ox * 1.5, z + oz * 1.5)
					local a = v3(x + dx0, y0 + BASE - 0.04, z + dz0)
					local lean = noise(i * 0.7, 2.2) * 0.35
					local b = v3(x + ox * 1.45 + dx1 - oz * lean, y1 * 0.8 + 0.06, z + oz * 1.45 + dz1 + ox * lean)
					local across = v3(-oz, 0, ox)
					local hang = math.min(0.35, y0 * 0.12)
					local base = (i - from) * rows * 2
					for row, w in TASSEL do
						local f = (row - 1) / (rows - 1)
						local p = a:Lerp(b, f) + v3(0, 0.1 * math.sin(f * 3.1) - hang * f * f, 0)
						pos[base + row * 2 - 1] = p - across * w
						pos[base + row * 2] = p + across * w
					end
				end
				if not ids then
					ids = table.move(t.vid, (from - 1) * rows * 2 + 1, to * rows * 2, 1, {})
				end
				-- a run that has settled keeps its ids only while it is flat
				t.runs[from] = if up then nil else ids;
				(t.mesh :: any):BatchSetValues(ids, pos)
			end
		end
	end
	self.cost = os.clock() - t0
	return self.cost
end

-- Live meshes hold on to 10 MB each until somebody says so. Without this the next scene has no room to be built.
function Carpet.clear()
	for _, rug in Carpet.all do
		Carpet.destroy(rug)
	end
	table.clear(Carpet.all)
end

function Carpet.destroy(self: Rug)
	for i, part in self.parts do
		part:Destroy()
		self.meshes[i]:Destroy()
	end
end

return Carpet
