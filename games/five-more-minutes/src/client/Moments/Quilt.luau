--!strict
--!native
--[[ The blanket on your bed, with the title sewn on it. It is one real cloth: it lies over your legs, and when you fall asleep it
is drawn over the lens; when you wake up it is thrown back.
  Quilt.build(bed)               bed = CFrame on the floor of the room, in the middle of the bed (yields)
  Quilt.set(q, t, legs)          0 = lies on the bed ... 1 = right over the camera (which has crept under it); legs 0 sit, 1 lie
  Quilt.show(on)
Only drawn again when something changed. ]]
local AssetService = game:GetService("AssetService")

local Skin = require(script.Parent.Skin)

local Quilt = {}

local NU, NV = 33, 41
local SIDE = Skin.SIDE
local HALF, FOOT, TOP = 3.3, 5.45, 3.2 -- half the width of the bed, its foot end, height of the cloth on it
local BEGIN = -0.55 -- where the blanket begins, from the middle of the bed towards the feet
local R = 0.42 -- how round it goes over the edge
local mesh: EditableMesh? = nil
Quilt.part = nil :: MeshPart?
local verts: { number }, normals: { number } = {}, {}
local px: { number }, py: { number }, pz: { number } =
	table.create(NU * NV, 0), table.create(NU * NV, 0), table.create(NU * NV, 0)
local sin, cos, clamp, abs, max, sqrt = math.sin, math.cos, math.clamp, math.abs, math.max, math.sqrt

local function smooth(k: number): number
	k = clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

-- along the top, round the edge, down the side: s = how far beyond the edge; returns out, down
local function over(s: number): (number, number)
	if s <= 0 then
		return s, 0
	end
	local a = s / R
	if a < 1.5708 then
		return sin(a) * R, (1 - cos(a)) * R
	end
	local d = s - 1.5708 * R
	return R + d * 0.07, R + d
end

local function rest(u: number, v: number, t: number, legs: number): (number, number, number)
	local x, s = (u - 0.5) * SIDE, v * SIDE
	local z = BEGIN + s
	local sx, dx = over(abs(x) - HALF)
	local sz, dz = over(z - FOOT)
	local side = if x < 0 then -1 else 1
	local X, Z = side * (HALF + sx), FOOT + sz
	if abs(x) < HALF then
		X = x
	end
	if z < FOOT then
		Z = z
	end
	local down = max(dx, dz) + 0.35 * math.min(dx, dz)
	local y = TOP - down
	if down < 0.02 then
		-- puffed patches, your legs under them, a breath
		local pu, pv = u * 8, v * 8
		y += 0.13 * sqrt(abs(sin(pu * math.pi) * sin(pv * math.pi)))
		local body = math.exp(-(x * x) / 1.1) * (1 - smooth((z - 2.4 - legs) / 1.6))
		y += body * (0.34 + 0.62 * legs) * (1 + 0.03 * sin(t * 1.5))
		y += 0.05 * sin(x * 2.1 + z * 1.3) * (1 - body)
	else
		-- folds of the part that hangs
		local k = math.min(1, down * 0.6)
		if dx > dz then
			X += side * (0.12 * sin(z * 2.6 + side) + 0.05 * sin(z * 5.1)) * k
		else
			Z += (0.13 * sin(x * 2.3 + 0.6) + 0.05 * sin(x * 4.7)) * k
		end
	end
	return X, math.max(y, 0.12), Z
end

-- Drawn over the lens: the hem rises, comes towards you, passes over and drops behind you.
local function drawn(u: number, v: number, q: number, t: number): (number, number, number)
	local x = (u - 0.5) * SIDE
	-- a curve from the pillow over the camera to the hem
	local hz = 5.8 + 7.4 * smooth(q * 1.15) -- hem: forward ...
	local hy = 0.6 + 7.6 * sin(math.min(1, q * 1.12) * math.pi * 0.62) - 5.6 * smooth((q - 0.6) / 0.4) -- ... up, and down again
	local bz, by = 2.6 + 2.8 * q, 3.2 + 5.2 * smooth(q * 1.4) - 2.2 * smooth((q - 0.55) / 0.45)
	local a, b = (1 - v) * (1 - v), 2 * v * (1 - v)
	local c = v * v
	local z = a * BEGIN + b * bz + c * hz
	local y = a * TOP + b * by + c * hy
	-- a tent: its sides hang down to the floor, so that it is dark inside
	local wide = 1 + 0.1 * v * q
	local e = abs(u - 0.5) * 2
	y -= (e * e * 1.7 + e ^ 4 * 3.6 * smooth(q * 1.6)) * (0.35 + 0.65 * smooth(v * 1.8))
	local wave = sin(u * 15 + t * 2.4 + v * 3) * 0.16 + sin(u * 7 - t * 1.7 + v * 6) * 0.12
	y += wave * v * (0.4 + q)
	return x * wide, max(y, 0.12), z
end

local seat = CFrame.identity
function Quilt.build(bed: CFrame)
	seat = bed
	if mesh then
		return
	end
	local ok, em = pcall(function()
		return AssetService:CreateEditableMesh()
	end)
	if not ok or not em then
		warn("[Quilt] " .. tostring(em))
		return
	end
	local m: EditableMesh = em
	local uv: { number } = {}
	for j = 0, NV - 1 do
		for i = 0, NU - 1 do
			local n = j * NU + i + 1
			local u, v = i / (NU - 1), j / (NV - 1)
			verts[n] = m:AddVertex(Vector3.new((u - 0.5) * SIDE, 0, v * SIDE))
			normals[n] = m:AddNormal(Vector3.yAxis)
			uv[n] = m:AddUV(Vector2.new(u, v))
		end
	end
	for _, s in { -1, 1 } do -- keeps the size of the part the same
		local a = m:AddVertex(Vector3.new(s * 16, s * 16, s * 16))
		local b = m:AddVertex(Vector3.new(s * 16, s * 16, s * 15.99))
		local c = m:AddVertex(Vector3.new(s * 15.99, s * 16, s * 16))
		m:AddTriangle(a, b, c)
	end
	local function face(a: number, b: number, c: number)
		local f = m:AddTriangle(verts[a], verts[b], verts[c])
		m:SetFaceNormals(f, { normals[a], normals[b], normals[c] })
		m:SetFaceUVs(f, { uv[a], uv[b], uv[c] })
	end
	for j = 0, NV - 2 do
		for i = 0, NU - 2 do
			local n = j * NU + i + 1
			face(n, n + NU, n + 1)
			face(n + 1, n + NU, n + NU + 1)
		end
	end
	local done, p = pcall(function()
		return AssetService:CreateMeshPartAsync(
			Content.fromObject(m),
			{ CollisionFidelity = Enum.CollisionFidelity.Box }
		)
	end)
	if not done or not p then
		warn("[Quilt] " .. tostring(p))
		return
	end
	local part: MeshPart = p
	part.Name = "Quilt"
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.DoubleSided = true
	part.Material = Enum.Material.SmoothPlastic
	local skin = Skin.quilt()
	if skin then
		skin.Parent = part
	end
	mesh = m
	Quilt.part = part
end

local last = ""
function Quilt.set(q: number, t: number, legs: number)
	local m, part = mesh, Quilt.part
	if not m or not part then
		return
	end
	part.CFrame = seat
	local breath = if q <= 0 then math.floor(sin(t * 1.5) * 6 + 0.5) else 0
	local key = string.format("%.4f %.3f %d", q, legs, if q > 0 then math.floor(t * 120) else breath)
	if key == last then
		return
	end
	last = key
	local time = if q > 0 then t else math.asin(clamp(breath / 6, -1, 1)) / 1.5
	for j = 0, NV - 1 do
		local v = j / (NV - 1)
		-- the hem goes first, the rest follows
		local k = smooth(q * 3.2 - (1 - v) * 1.2)
		for i = 0, NU - 1 do
			local n = j * NU + i + 1
			local u = i / (NU - 1)
			local x, y, z = 0, 0, 0
			if k < 1 then
				x, y, z = rest(u, v, time, legs)
			end
			if k > 0 then
				local a, b, c = drawn(u, v, q, t)
				x += (a - x) * k
				y += (b - y) * k
				z += (c - z) * k
			end
			px[n], py[n], pz[n] = x, y, z
			m:SetPosition(verts[n], Vector3.new(x, y, z))
		end
	end
	for j = 0, NV - 1 do
		local up, down = max(j - 1, 0) * NU, math.min(j + 1, NV - 1) * NU
		for i = 0, NU - 1 do
			local n = j * NU + i + 1
			local l, r = j * NU + max(i - 1, 0) + 1, j * NU + math.min(i + 1, NU - 1) + 1
			local a, b = up + i + 1, down + i + 1
			local ax, ay, az = px[r] - px[l], py[r] - py[l], pz[r] - pz[l]
			local bx, by, bz = px[b] - px[a], py[b] - py[a], pz[b] - pz[a]
			local nx, ny, nz = by * az - bz * ay, bz * ax - bx * az, bx * ay - by * ax
			local s = sqrt(nx * nx + ny * ny + nz * nz)
			if s > 1e-6 then
				m:SetNormal(normals[n], Vector3.new(nx / s, ny / s, nz / s))
			end
		end
	end
end

function Quilt.show(parent: Instance?)
	if Quilt.part then
		Quilt.part.Parent = parent
	end
end

return Quilt
