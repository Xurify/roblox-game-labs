--!strict
--!native
--[[ Pools: puddles that really show what stands above them. The floor has holes with soft edges; under the floor hangs the
same place upside down, and a dark film of water lies over it.
  Pools.floor(area, y, list) -> floor, film, damp     three builders. damp is the dark rim round the water
  Pools.under(part, y) -> clone                       the same part upside down under y. For shapes that are the same left and right
  Pools.flip(builder, y) -> builder                   any builder upside down
One puddle: { x, z, long, wide, turn } ]]
local Mesh = require(script.Parent.Kit.Mesh)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Pools = {}
-- big: size of the dry pieces. paint: a colour for each corner
export type Area = {
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	big: number?,
	paint: ((x: number, z: number) -> Color3)?,
}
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
			best += math.noise(x * 0.19, z * 0.19, 3.7) * 0.8 + math.noise(x * 0.45, z * 0.45, 9.1) * 0.1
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

local function fan(b: Mesh.Builder, poly: { Spot }, y: number, paint: ((number, number) -> Color3)?)
	if #poly < 3 then
		return
	end
	local ids = {}
	for i, p in poly do
		ids[i] = b:vert(Vector3.new(p.x, y, p.z), if paint then paint(p.x, p.z) else nil)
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
	local size = area.big or BIG
	local paint = area.paint
	local nx, nz = math.ceil((area.x1 - area.x0) / size), math.ceil((area.z1 - area.z0) / size)
	local sx, sz = (area.x1 - area.x0) / nx, (area.z1 - area.z0) / nz
	-- big pieces where it is dry, small ones along the edge of the water
	local function piece(x0: number, z0: number, x1: number, z1: number)
		local e = 0.015 -- a hair too big, so that no light comes through the seams
		if x1 - x0 > FINE * 1.01 or z1 - z0 > FINE * 1.01 then
			local low: number, high: number = 9, -9
			for u = 0, 6 do
				for v = 0, 6 do
					local k = f(x0 + (x1 - x0) * u / 6, z0 + (z1 - z0) * v / 6)
					low = if k < low then k else low
					high = if k > high then k else high
				end
			end
			if high < -0.45 then
				fan(floor, cell(x0 - e, z0 - e, x1 + e, z1 + e), y, paint)
			elseif low > 0.15 then
				fan(film, cell(x0, z0, x1, z1), y - 0.05)
			else
				local mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
				piece(x0, z0, mx, mz)
				piece(mx, z0, x1, mz)
				piece(x0, mz, mx, z1)
				piece(mx, mz, x1, z1)
			end
			return
		end
		local poly = cell(x0, z0, x1, z1)
		fan(floor, clip(poly, 0, -1), y, paint)
		fan(film, clip(poly, -0.03, 1), y - 0.05)
		fan(damp, clip(clip(poly, 0, -1), -0.3, 1), y + 0.012)
	end
	for i = 0, nx - 1 do
		for k = 0, nz - 1 do
			local x0, z0 = area.x0 + i * sx, area.z0 + k * sz
			piece(x0, z0, x0 + sx, z0 + sz)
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

-- the parts of our own bus that a puddle can show, upside down under y
function Pools.bus(y: number): Model
	local out = Instance.new("Model")
	out.Name = "BusUnder"
	local shell = workspace:FindFirstChild("Shell", true)
	if shell then
		for _, p in shell:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 0.5 and p.Size.Magnitude > 1.6 then
				Pools.under(p, y).Parent = out
			end
		end
	end
	return out
end

-- the water itself
function Pools.wet(part: MeshPart?, clear: number?)
	if part then
		Surface.put(part, "plain")
		part.Color = Color3.fromRGB(16, 22, 44)
		part.Transparency = clear or 0.5
		part.Reflectance = 0
		part.CastShadow = false
	end
end

return Pools
