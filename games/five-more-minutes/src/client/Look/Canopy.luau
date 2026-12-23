--!strict
--!native
--[[ The sky of the dream is the cloth over your own bed: dark blue, hanging down in long soft folds all round, stars sewn on
with thick thread. Painted once into the six pictures of a Sky, so it costs nothing while you play.
  Canopy.paint(way) -> Sky?       way = where the lamp stands; the folds are lit from there (yields, works in thin slices) ]]
local AssetService = game:GetService("AssetService")
local Lighting = game:GetService("Lighting")

local Canopy = {}
Canopy.slice = 0.02 -- seconds of painting in one frame

local V = Vector3.new
local pi, sin, cos, sqrt, abs, max, min, floor, clamp, noise =
	math.pi, math.sin, math.cos, math.sqrt, math.abs, math.max, math.min, math.floor, math.clamp, math.noise

type Face = { name: string, right: Vector3, up: Vector3, out: Vector3, n: number }
local SIDE, TOP = 1024, 512
local FACES: { Face } = {
	{ name = "SkyboxFrontContent", right = V(1, 0, 0), up = V(0, 1, 0), out = V(0, 0, -1), n = SIDE },
	{ name = "SkyboxBackContent", right = V(-1, 0, 0), up = V(0, 1, 0), out = V(0, 0, 1), n = SIDE },
	{ name = "SkyboxLeftContent", right = V(0, 0, 1), up = V(0, 1, 0), out = V(1, 0, 0), n = SIDE },
	{ name = "SkyboxRightContent", right = V(0, 0, -1), up = V(0, 1, 0), out = V(-1, 0, 0), n = SIDE },
	{ name = "SkyboxUpContent", right = V(0, 0, -1), up = V(1, 0, 0), out = V(0, 1, 0), n = TOP },
	{ name = "SkyboxDownContent", right = V(0, 0, -1), up = V(-1, 0, 0), out = V(0, -1, 0), n = 16 },
}

local function edge(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

type Star = { at: Vector3, r: number, turn: number, kind: number }
local GOLDEN = pi * (3 - sqrt(5))
local function stars(): { Star }
	local out: { Star } = {}
	local function far(d: Vector3, room: number): boolean
		for _, s in out do
			if s.at:Dot(d) > cos((room + s.r) * 1.6) then
				return false
			end
		end
		return true
	end
	local function strew(
		count: number,
		low: number,
		high: number,
		small: number,
		big: number,
		kind: number,
		salt: number
	)
		for i = 1, count do
			local y = low + (high - low) * ((i * 0.618034 + salt) % 1) ^ 1.5
			local a = i * GOLDEN * 1.37 + salt * 9 + sin(i * 7.7 + salt) * 0.4
			local h = sqrt(1 - y * y)
			local d = V(cos(a) * h, y, sin(a) * h)
			local r = math.rad(small + (big - small) * ((i * 0.7548 + salt) % 1) ^ 2)
			if far(d, r) then
				table.insert(out, { at = d, r = r, turn = (i * 1.7 + salt) % 6.28, kind = kind })
			end
		end
	end
	strew(44, 0.09, 0.7, 0.95, 1.8, 1, 0.31) -- big ones, five points, sewn on
	strew(90, 0.07, 0.95, 0.42, 0.7, 2, 0.57) -- eight stitches crossed
	strew(330, 0.05, 1, 0.12, 0.24, 3, 0.13) -- one knot of thread
	return out
end

local function dashes(list: { Star }): { { Vector3 } }
	-- some of the big ones are joined with a loose running stitch
	local out = {}
	local used: { [number]: number } = {}
	for i, s in list do
		if s.kind == 1 then
			local best, near = 0, math.rad(27)
			for j, o in list do
				if j ~= i and o.kind <= 2 and (used[j] or 0) < 2 and (o.kind == 1 or o.r > math.rad(0.55)) then
					local w = math.acos(clamp(s.at:Dot(o.at), -1, 1))
					if w < near and w > math.rad(6) and not (used[i] == j) then
						best, near = j, w
					end
				end
			end
			if best > 0 and (used[i] or 0) < 2 then
				used[best] = (used[best] or 0) + 1
				used[i] = (used[i] or 0) + 1
				table.insert(out, { s.at, list[best].at })
			end
		end
	end
	return out
end

type Dye = { zenith: Color3, mid: Color3, low: Color3, under: Color3, glow: Color3, thread: Color3, warmth: number }
local rgb = Color3.fromRGB
local BLUE: Dye = {
	zenith = rgb(16, 18, 66),
	mid = rgb(34, 38, 120),
	low = rgb(92, 80, 172),
	under = rgb(84, 74, 164),
	glow = rgb(255, 176, 120),
	thread = rgb(255, 230, 178),
	warmth = 0.8,
}

local clock = 0
local function rest()
	if os.clock() - clock > Canopy.slice then
		task.wait()
		clock = os.clock()
	end
end

local function cloth(f: Face, dye: Dye, way: Vector3): buffer
	local n = f.n
	local buf = buffer.create(n * n * 4)
	local zen, mid, low, und, glow = dye.zenith, dye.mid, dye.low, dye.under, dye.glow
	local lampA = math.atan2(way.Z, way.X)
	for py = 0, n - 1 do
		rest()
		local v = 1 - (py + 0.5) / n * 2
		for px = 0, n - 1 do
			local u = (px + 0.5) / n * 2 - 1
			local dx = f.out.X + f.right.X * u + f.up.X * v
			local dy = f.out.Y + f.right.Y * u + f.up.Y * v
			local dz = f.out.Z + f.right.Z * u + f.up.Z * v
			local len = 1 / sqrt(dx * dx + dy * dy + dz * dz)
			dx, dy, dz = dx * len, dy * len, dz * len
			local i = (py * n + px) * 4
			local r, g, b
			if dy < -0.5 then
				r, g, b = 0.56, 0.6, 0.86 -- the sheets go on for ever
			else
				local t1, t2 = edge(-0.02, 0.36, dy), edge(0.3, 0.95, dy)
				r = low.R + (mid.R - low.R) * t1
				g = low.G + (mid.G - low.G) * t1
				b = low.B + (mid.B - low.B) * t1
				r, g, b = r + (zen.R - r) * t2, g + (zen.G - g) * t2, b + (zen.B - b) * t2
				local t0 = 1 - edge(-0.5, -0.06, dy) -- the cloth goes on behind the sheets, there is no line
				-- long folds, gathered in the middle over your head
				local h = max(sqrt(dx * dx + dz * dz), 0.001)
				local a = math.atan2(dz, dx)
				local hx, hz = dx / h, dz / h
				local sway = noise(hx * 1.7, dy * 1.3, hz * 1.7) * 2.6
				local p = a * 21 + sway
				local q = a * 47 - sway * 1.8 + noise(hx * 3, 4, hz * 3) * 3
				local loose = 1 - edge(0.35, 0.95, dy) * 0.55
				-- height of the cloth and which way it leans
				local z = sin(p + 0.7 * sin(p)) * 0.62 + sin(q) * 0.26 * loose
				local lean = cos(p + 0.7 * sin(p)) * (1 + 0.7 * cos(p)) * 0.55 + cos(q) * 0.42 * loose
				local toLamp = sin(lampA - a)
				local facing = 0.5 + 0.5 * cos(lampA - a)
				local lit = 0.82 + 0.2 * z + lean * toLamp * 0.17 - lean * (1 - abs(toLamp)) * 0.08
				local k = clamp(lit, 0.5, 1.3)
				local grain = noise(hx * 90, dy * 11, hz * 90) * 0.045
				k += grain
				r, g, b = r * k, g * k, b * k
				-- the lamp shines on it from one side
				local sd = dx * way.X + dy * way.Y + dz * way.Z
				local s = if sd > 0 then (sd ^ 5 * 0.36 + sd ^ 26 * 0.7) * dye.warmth else 0
				s += facing ^ 3 * (1 - edge(0, 0.3, dy)) * 0.2 * dye.warmth
				s *= clamp(0.66 + 0.5 * z, 0.2, 1.3)
				r, g, b = r + glow.R * s, g + glow.G * s, b + glow.B * s
				r, g, b = r + (und.R - r) * t0, g + (und.G - g) * t0, b + (und.B - b) * t0
				local t9 = 1 - edge(-0.5, -0.2, dy)
				r, g, b = r + (0.56 - r) * t9, g + (0.6 - g) * t9, b + (0.86 - b) * t9
				-- gathered into a ring, and a warm light behind it: the way you came
				if dy > 0.93 then
					local c = edge(0.982, 0.997, dy)
					local pleat = 0.6 + 0.4 * sin(a * 42)
					local ring = edge(0.93, 0.975, dy) * (1 - edge(0.982, 0.986, dy))
					r = r * (1 - ring * 0.5 * pleat) + c * 1.0
					g = g * (1 - ring * 0.5 * pleat) + c * 0.74
					b = b * (1 - ring * 0.4 * pleat) + c * 0.42
				end
			end
			local j = ((px * 7 + py * 13) % 5 - 2) * 0.0018
			buffer.writeu8(buf, i, clamp((r + j) * 255, 0, 255))
			buffer.writeu8(buf, i + 1, clamp((g + j) * 255, 0, 255))
			buffer.writeu8(buf, i + 2, clamp((b + j) * 255, 0, 255))
			buffer.writeu8(buf, i + 3, 255)
		end
	end
	return buf
end

-- lays something small on the cloth: fn(x, y) -> shade, cover, in radians from its middle
local function lay(
	f: Face,
	buf: buffer,
	at: Vector3,
	room: number,
	turn: number,
	c: Color3,
	fn: (number, number) -> (number, number)
)
	local n = f.n
	local z = at:Dot(f.out)
	if z < 0.35 then
		return
	end
	local cu, cv = at:Dot(f.right) / z, at:Dot(f.up) / z
	local reach = room * 1.5 / (z * z)
	if abs(cu) > 1 + reach or abs(cv) > 1 + reach then
		return
	end
	rest()
	local x0, x1 = floor((cu - reach + 1) / 2 * n), floor((cu + reach + 1) / 2 * n)
	local y0, y1 = floor((1 - cv - reach) / 2 * n), floor((1 - cv + reach) / 2 * n)
	-- a flat piece of cloth that touches the sky there, its up towards the gathering
	local side = (if abs(at.Y) > 0.99 then V(1, 0, 0) else V(0, 1, 0)):Cross(at).Unit
	local up = at:Cross(side)
	local ct, st = cos(turn), sin(turn)
	for py = max(y0, 0), min(y1, n - 1) do
		local v = 1 - (py + 0.5) / n * 2
		for px = max(x0, 0), min(x1, n - 1) do
			local u = (px + 0.5) / n * 2 - 1
			local d = (f.out + f.right * u + f.up * v).Unit
			local x, y = d:Dot(side), d:Dot(up)
			local shade, cover = fn(x * ct + y * st, y * ct - x * st)
			if cover > 0.004 then
				local i = (py * n + px) * 4
				cover = min(cover, 1)
				buffer.writeu8(buf, i, clamp(buffer.readu8(buf, i) * (1 - cover) + c.R * 255 * shade * cover, 0, 255))
				buffer.writeu8(
					buf,
					i + 1,
					clamp(buffer.readu8(buf, i + 1) * (1 - cover) + c.G * 255 * shade * cover, 0, 255)
				)
				buffer.writeu8(
					buf,
					i + 2,
					clamp(buffer.readu8(buf, i + 2) * (1 - cover) + c.B * 255 * shade * cover, 0, 255)
				)
			end
		end
	end
end

local function sewStar(f: Face, buf: buffer, s: Star, dye: Dye)
	local R = s.r
	local px = 2 / f.n -- one pixel in radians, about
	lay(f, buf, s.at, R * 3.2, s.turn, dye.glow:Lerp(dye.thread, 0.5), function(x, y)
		local d = sqrt(x * x + y * y) / (R * 3.2)
		return 1, (1 - min(d, 1)) ^ 2.6 * (if s.kind == 1 then 0.32 else 0.24)
	end)
	if s.kind == 1 then
		lay(f, buf, s.at, R * 1.25, s.turn, dye.thread, function(x, y)
			local r = sqrt(x * x + y * y) / R
			local w = (math.atan2(y, x) % (2 * pi / 5))
			local half = abs(w - pi / 5)
			-- five round points
			local tip = 0.5 / (0.5 * cos(pi / 5 - half) + 0.5 * sin(pi / 5 - half) * 1.55)
			tip = 0.36 + (tip - 0.44) * 1.05
			local inside = 1 - edge(tip - px / R * 0.7, tip + px / R * 0.7, r)
			local shadow = (1 - edge(tip, tip + 0.28, r)) * 0.5
			-- satin stitch: the two halves of a point take the light differently
			local lit = if w < pi / 5 then 1.02 else 0.76
			lit *= 0.93 + 0.07 * sin(r * 24)
			if inside > 0.01 then
				return lit * inside, max(inside, shadow)
			end
			return 0.12, shadow
		end)
	elseif s.kind == 2 then
		lay(f, buf, s.at, R * 1.1, s.turn, dye.thread, function(x, y)
			local best = 0
			local ax, ay = abs(x) / R, abs(y) / R
			local bx, by = abs(x + y) * 0.7071 / R, abs(x - y) * 0.7071 / R
			local thick = px / R * 0.55 + 0.05
			for _, q in { { ax, ay, 1 }, { ay, ax, 1 }, { bx, by, 0.72 }, { by, bx, 0.72 } } do
				if q[1] < q[3] then
					best =
						max(best, 1 - edge(thick * (1.1 - q[1] / q[3] * 0.7), thick * (1.7 - q[1] / q[3] * 0.7), q[2]))
				end
			end
			return 1, best
		end)
	else
		lay(f, buf, s.at, R * 1.6, 0, dye.thread, function(x, y)
			local r = sqrt(x * x + y * y)
			return 1, 1 - edge(R * 0.5, R * 0.5 + px * 1.2, r)
		end)
	end
end

-- a loose running stitch from one star to the next
local function join(f: Face, buf: buffer, lines: { { Vector3 } }, dye: Dye)
	for _, l in lines do
		local w = math.acos(clamp(l[1]:Dot(l[2]), -1, 1))
		local step = math.rad(1.15)
		local count = floor(w / step)
		local along = (l[2] - l[1]).Unit
		for k = 3, count - 3 do
			local at = l[1]:Lerp(l[2], k / count).Unit
			local side = (if abs(at.Y) > 0.99 then V(1, 0, 0) else V(0, 1, 0)):Cross(at).Unit
			local turn = math.atan2(along:Dot(at:Cross(side)), along:Dot(side))
			lay(f, buf, at, step * 0.5, turn, dye.thread, function(x, y)
				return 0.86, (1 - edge(step * 0.26, step * 0.32, abs(x))) * (1 - edge(0.0009, 0.0021, abs(y))) * 0.62
			end)
		end
	end
end

local hung: Sky? = nil
function Canopy.paint(way: Vector3): Sky?
	clock = os.clock()
	local dye = BLUE
	local list = stars()
	local lines = dashes(list)
	local sky = Instance.new("Sky")
	sky.Name = "Canopy"
	sky.CelestialBodiesShown = false
	sky.StarCount = 0
	for _, f in FACES do
		local buf = cloth(f, dye, way)
		if f.n > 100 then
			join(f, buf, lines, dye)
			for _, s in list do
				sewStar(f, buf, s, dye)
			end
		end
		local ok, err = pcall(function()
			local img = AssetService:CreateEditableImage({ Size = Vector2.new(f.n, f.n) })
			img:WritePixelsBuffer(Vector2.zero, Vector2.new(f.n, f.n), buf)
			local _, baked = (AssetService :: any):CreateDataModelContentAsync(Content.fromObject(img))
			assert(typeof(baked) == "Content", "no baked image");
			(sky :: any)[f.name] = baked
			img:Destroy()
		end)
		if not ok then
			warn("[Look] sky: " .. tostring(err))
			sky:Destroy()
			return nil
		end
		task.wait()
	end
	for _, old in Lighting:GetChildren() do
		if old:IsA("Sky") then
			old:Destroy()
		end
	end
	sky.Parent = Lighting
	hung = sky
	return hung
end

return Canopy
