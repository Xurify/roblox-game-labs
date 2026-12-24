--!strict
--!native
--[[ The alarm: the whole land is pulled through your hands, like a cloth through a ring, with everything that stands on it.
  Gather.begin(origin, t, ring, away)    takes the land away from Look/Ground; t = seconds of the dream (for the hills);
                                      away = figures that go along with it
  Gather.step(k, ring, time)          k 0..1 how much has gone through; ring = where your hands are
  Gather.done()                       gives the land back, flat and whole (nobody sees it by then)
Things in `Gather.folder()` go along; whatever is kept (what you hold) must be moved out of it before. ]]
local Look = script.Parent.Parent.Look
local Far = require(Look.Far)
local Ground = require(Look.Ground)

local Gather = {}

local N, GAP = 65, 5
local HALF = (N - 1) / 2 * GAP
local EDGE = 175
local sin, cos, exp, sqrt, max, min, clamp, atan2, noise =
	math.sin, math.cos, math.exp, math.sqrt, math.max, math.min, math.clamp, math.atan2, math.noise
local function smooth(k: number): number
	k = clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

type Loose = { part: BasePart?, model: Model?, cf: CFrame, size: Vector3, scale: number }
Gather.on = false
local base = Vector3.zero
local first = Vector3.zero -- where the ring began
local far = 1 -- length of cloth from the ring to the furthest edge
local flat: { number } = table.create(N * N, 0) -- heights before anything was pulled
local px: { number }, py: { number }, pz: { number } =
	table.create(N * N, 0), table.create(N * N, 0), table.create(N * N, 0)
local loose: { Loose } = {}

function Gather.folder(): Instance?
	return workspace:FindFirstChild("Dream")
end

local function take(o: Instance)
	for _, c in o:GetChildren() do
		if c:IsA("Model") then
			table.insert(loose, { model = c, cf = c:GetPivot(), size = Vector3.one, scale = c:GetScale() })
		elseif c:IsA("BasePart") then
			if c.Transparency < 1 and c.Name ~= "Blankets" then
				table.insert(loose, { part = c, cf = c.CFrame, size = c.Size, scale = 1 })
			end
			local other = c:FindFirstChild("Far") -- a fold wears another cloth from other away
			if other and other:IsA("BasePart") and other.Transparency < 1 then
				table.insert(loose, { part = other, cf = other.CFrame, size = other.Size, scale = 1 })
			end
		elseif c:IsA("Folder") then
			take(c)
		end
	end
end

function Gather.begin(origin: Vector3, t: number, ring: Vector3, away: { Model })
	if Gather.on then
		return
	end
	Gather.on = true
	Ground.taken = true
	base, first = origin, ring
	far = sqrt((ring.X - origin.X) ^ 2 + (ring.Z - origin.Z) ^ 2) + EDGE
	for r = 0, N - 1 do
		for c = 0, N - 1 do
			local x, z = c * GAP - HALF, r * GAP - HALF
			if x * x + z * z < EDGE * EDGE then
				flat[r * N + c + 1] = Ground.y(x, z, t)
			end
		end
	end
	loose = {}
	local f = Gather.folder()
	if f then
		take(f)
	end
	Far.fringe(loose) -- and the tassels round its hem
	for _, m in away do
		table.insert(loose, { model = m, cf = m:GetPivot(), size = Vector3.one, scale = m:GetScale() })
	end
end

-- where a spot of the cloth is now: `s` studs of cloth from the ring, seen from it in direction a, once at height y
local function pulled(s: number, a: number, y: number, long: number, high: number, k: number): (number, number)
	local d = s - long
	if d <= 0 then -- has gone through: a small knot under the ring
		return 0.5 + 0.35 * sin(a * 5 + s), high - 0.4 + 0.5 * cos(s * 2.1 + a * 3)
	end
	-- the nearer to the ring, the steeper it hangs, in deep pleats
	local steep = 7 + 13 * k
	local lift = exp(-d / steep)
	local pleat = min(1, long / 26) * min(d * 0.12, 3.4) * (1 - 0.35 * lift)
	local wave = sin(a * 9 + noise(a * 1.3, s * 0.02) * 4) + 0.5 * sin(a * 17 + s * 0.05)
	local rest = y * (1 - 0.45 * k) + 0.05 * k * d * sin(s * 0.11 + a * 2)
	return max(d - 5 * lift * min(1, d / 5), 0.5) + wave * 0.35 * pleat * lift,
		rest + (high - rest) * lift + wave * pleat * (1 - lift)
end

function Gather.step(k: number, ring: Vector3, _time: number)
	local part, mesh, verts, normals = Ground.raw()
	if not Gather.on or not part or not mesh then
		return
	end
	local long = k * (far + 12)
	-- the last of the cloth hangs from your hands and goes up with you
	local lift = (ring - first) * smooth((k - 0.3) / 0.45)
	part.CFrame = CFrame.new(base + lift)
	local at = ring - base - lift
	local rx, ry, rz = at.X, at.Y, at.Z
	for r = 0, N - 1 do
		local z = r * GAP - HALF
		for c = 0, N - 1 do
			local x = c * GAP - HALF
			if x * x + z * z < EDGE * EDGE then
				local i = r * N + c + 1
				local dx, dz = x - rx, z - rz
				local s = sqrt(dx * dx + dz * dz)
				local a = atan2(dz, dx)
				local out, y = pulled(s, a, flat[i], long, ry, k)
				local nx, ny, nz = rx + cos(a) * out, y, rz + sin(a) * out
				if long < 3 then -- it starts softly
					local w = smooth(long / 3)
					nx, ny, nz = x + (nx - x) * w, flat[i] + (ny - flat[i]) * w, z + (nz - z) * w
				end
				px[i], py[i], pz[i] = nx, ny, nz
				mesh:SetPosition(verts[i], Vector3.new(nx, ny, nz))
			end
		end
	end
	for r = 1, N - 2 do
		local z = r * GAP - HALF
		for c = 1, N - 2 do
			local x = c * GAP - HALF
			if x * x + z * z < 168 * 168 then
				local i = r * N + c + 1
				local ax, ay, az = px[i + 1] - px[i - 1], py[i + 1] - py[i - 1], pz[i + 1] - pz[i - 1]
				local bx, by, bz = px[i + N] - px[i - N], py[i + N] - py[i - N], pz[i + N] - pz[i - N]
				local nx, ny, nz = by * az - bz * ay, bz * ax - bx * az, bx * ay - by * ax
				local n = sqrt(nx * nx + ny * ny + nz * nz)
				if n > 1e-4 then
					mesh:SetNormal(normals[i], Vector3.new(nx / n, ny / n, nz / n))
				end
			end
		end
	end
	for _, l in loose do
		local p = l.cf.Position - base
		local dx, dz = p.X - rx, p.Z - rz
		local s, a = sqrt(dx * dx + dz * dz), atan2(dz, dx)
		local ground = Ground.y(p.X, p.Z, 0)
		local out, y = pulled(s, a, ground, long, ry, k)
		local size = clamp((s - long) / 26, 0, 1)
		size = if long < 1 then 1 else min(1, size + 0.02)
		local new = CFrame.new(
			base + lift + Vector3.new(rx + cos(a) * out, y + (p.Y - ground) * size, rz + sin(a) * out)
		) * l.cf.Rotation
		if l.model then
			if size <= 0.03 then
				l.model.Parent = nil
			else
				l.model:ScaleTo(l.scale * size)
				l.model:PivotTo(new)
			end
		elseif l.part then
			l.part.CFrame = new
			l.part.Size = l.size * size
		end
	end
end

function Gather.done()
	if not Gather.on then
		return
	end
	Gather.on = false
	Ground.taken = false
	local part, mesh, verts, normals = Ground.raw()
	if part and mesh then
		part.CFrame = CFrame.new(base)
		for r = 0, N - 1 do
			for c = 0, N - 1 do
				local i = r * N + c + 1
				mesh:SetPosition(verts[i], Vector3.new(c * GAP - HALF, flat[i], r * GAP - HALF))
				mesh:SetNormal(normals[i], Vector3.yAxis)
			end
		end
	end
	local f = Gather.folder()
	for _, l in loose do
		if l.model then
			if l.model.Parent then
				l.model:ScaleTo(l.scale)
			elseif f and f.Parent and l.model.PrimaryPart then
				l.model:ScaleTo(l.scale)
				l.model.Parent = f
			end
		elseif l.part then
			l.part.Size = l.size
		end
	end
	loose = {}
end

return Gather
