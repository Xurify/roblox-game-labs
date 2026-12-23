--!strict
--!native
--[[ Pools: puddles that really show what stands above them. The floor has holes with soft edges; under the floor hangs the
same place upside down, and a dark film of water lies over it.
  Pools.floor(area, y, list) -> floor, film, damp     three builders. damp is the dark rim round the water
  Pools.under(part, y) -> clone                       the same part upside down under y. For shapes that are the same left and right
  Pools.flip(builder, y) -> builder                   any builder upside down
One puddle: { x, z, long, wide, turn } ]]
local Mesh = require(script.Parent.Kit.Mesh)

local Pools = {}
export type Area = { x0: number, x1: number, z0: number, z1: number }
type Spot = { x: number, z: number, f: number }

local BIG, FINE = 8, 0.5 -- cells without and with water

function Pools.field(list: { { number } }): (number, number) -> number
	local set = {}
	for i, q in list do
		set[i] = { x = q[1], z = q[2], a = q[3] / 2, b = q[4] / 2, c = math.cos(q[5] or 0), s = math.sin(q[5] or 0) }
	end
	return function(x, z)
		local best = -9
		for _, q in set do
			local dx, dz = x - q.x, z - q.z
			if math.abs(dx) < q.a * 2 + 3 and math.abs(dz) < q.a * 2 + 3 then
				local u, v = (dx * q.c + dz * q.s) / q.a, (dz * q.c - dx * q.s) / q.b
				best = math.max(best, 1 - math.sqrt(u * u + v * v))
			end
		end
		if best > -1.5 then
			best += math.noise(x * 0.24, z * 0.24, 3.7) * 0.75 + math.noise(x * 0.7, z * 0.7, 9.1) * 0.16
		end
		return best
	end
end

-- keeps the part of a polygon where (f - level) * side >= 0
local function clip(poly: { Spot }, level: number, side: number): { Spot }
	local out: { Spot } = {}
	for i, p in poly do
		local q = poly[i % #poly + 1]
		local a, b = (p.f - level) * side, (q.f - level) * side
		if a >= 0 then
			table.insert(out, p)
		end
		if (a >= 0) ~= (b >= 0) then
			local t = a / (a - b)
			table.insert(out, { x = p.x + (q.x - p.x) * t, z = p.z + (q.z - p.z) * t, f = level })
		end
	end
	return out
end

local function fan(b: Mesh.Builder, poly: { Spot }, y: number)
	if #poly < 3 then
		return
	end
	local ids = {}
	for i, p in poly do
		ids[i] = b:vert(Vector3.new(p.x, y, p.z))
	end
	for i = 2, #ids - 1 do
		b:tri(ids[1], ids[i], ids[i + 1])
	end
end

function Pools.floor(area: Area, y: number, list: { { number } }): (Mesh.Builder, Mesh.Builder, Mesh.Builder)
	local floor, film, damp = Mesh.new(), Mesh.new(), Mesh.new()
	local f = Pools.field(list)
	local function cell(x0: number, z0: number, x1: number, z1: number): { Spot }
		-- anticlockwise from above
		return {
			{ x = x0, z = z0, f = f(x0, z0) },
			{ x = x0, z = z1, f = f(x0, z1) },
			{ x = x1, z = z1, f = f(x1, z1) },
			{ x = x1, z = z0, f = f(x1, z0) },
		}
	end
	local nx, nz = math.ceil((area.x1 - area.x0) / BIG), math.ceil((area.z1 - area.z0) / BIG)
	local sx, sz = (area.x1 - area.x0) / nx, (area.z1 - area.z0) / nz
	for i = 0, nx - 1 do
		for k = 0, nz - 1 do
			local x0, z0 = area.x0 + i * sx, area.z0 + k * sz
			local wet = false
			for u = 0, 8 do
				for v = 0, 8 do
					wet = wet or f(x0 + sx * u / 8, z0 + sz * v / 8) > -0.4
				end
			end
			if not wet then
				-- a hair too big, so that no light comes through the seams
				local e = 0.02
				fan(floor, cell(x0 - e, z0 - e, x0 + sx + e, z0 + sz + e), y)
				continue
			end
			local mx, mz = math.ceil(sx / FINE), math.ceil(sz / FINE)
			for u = 0, mx - 1 do
				for v = 0, mz - 1 do
					local poly =
						cell(x0 + sx * u / mx, z0 + sz * v / mz, x0 + sx * (u + 1) / mx, z0 + sz * (v + 1) / mz)
					fan(floor, clip(poly, 0, -1), y)
					fan(film, clip(poly, -0.03, 1), y - 0.05)
					fan(damp, clip(clip(poly, 0, -1), -0.3, 1), y + 0.012)
				end
			end
		end
	end
	return floor, film, damp
end

function Pools.under(part: BasePart, y: number): BasePart
	local clone = part:Clone()
	local at = part.CFrame
	local function m(v: Vector3): Vector3
		return Vector3.new(v.X, -v.Y, v.Z)
	end
	clone.CFrame =
		CFrame.fromMatrix(Vector3.new(at.X, 2 * y - at.Y, at.Z), -m(at.RightVector), m(at.UpVector), -m(at.LookVector))
	clone.CastShadow = false
	clone.Name = "Under"
	for _, d in clone:GetDescendants() do
		if d:IsA("Light") or d:IsA("Beam") or d:IsA("ParticleEmitter") then
			d:Destroy()
		end
	end
	return clone
end

function Pools.flip(b: Mesh.Builder, y: number): Mesh.Builder
	local out = Mesh.new()
	for i, p in b.p do
		out:vert(Vector3.new(p.X, 2 * y - p.Y, p.Z), b.c[i])
		if b.u[i] then
			out.u[i] = b.u[i]
		end
	end
	for i = 1, #b.f, 3 do
		out:tri(b.f[i], b.f[i + 2], b.f[i + 1])
	end
	return out
end

-- the water itself
function Pools.wet(part: MeshPart?, clear: number?)
	if part then
		part.Material = Enum.Material.SmoothPlastic
		part.Color = Color3.fromRGB(16, 22, 44)
		part.Transparency = clear or 0.5
		part.Reflectance = 0
		part.CastShadow = false
	end
end

return Pools
