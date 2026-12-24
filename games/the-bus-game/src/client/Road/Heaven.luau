--!strict
--!native
--[[ Heaven: a painted sky for each landscape, and the moon. The engine draws every sky almost black at night, so the clock
stands at morning and the engine's sun plays the moon. Painting is cut into small slices, so it never holds up a frame. ]]
local AssetService = game:GetService("AssetService")
local Lighting = game:GetService("Lighting")
local Paint = require(script.Parent.Kit.Paint)
local Quality = require(script.Parent.Parent.Quality)

local Heaven = {}

export type Look = {
	zenith: Color3,
	mid: Color3,
	horizon: Color3,
	ground: Color3,
	stars: number, -- how many
	starColor: Color3?,
	milky: number?, -- 0..1 strength of the band of stars
	milkyColor: Color3?,
	clouds: number?, -- 0..1
	cloudLight: Color3?,
	cloudDark: Color3?,
	glowAt: Vector3?, -- where the horizon is lighter
	glow: Color3?,
	mirror: boolean?, -- the lower half shows the upper half: still water
	paper: boolean?, -- grain and big cut-out stars
	seed: number,
}

Heaven.budget = 0.003 -- seconds of painting per frame; the title screen may raise it
local clock = 0
local function rest()
	if os.clock() - clock > Heaven.budget then
		task.wait()
		clock = os.clock()
	end
end

local FACES: { { any } } = {
	{ "SkyboxFrontContent", Vector3.new(1, 0, 0), Vector3.yAxis, Vector3.new(0, 0, -1) },
	{ "SkyboxBackContent", Vector3.new(-1, 0, 0), Vector3.yAxis, Vector3.new(0, 0, 1) },
	{ "SkyboxLeftContent", Vector3.new(0, 0, 1), Vector3.yAxis, Vector3.new(1, 0, 0) },
	{ "SkyboxRightContent", Vector3.new(0, 0, -1), Vector3.yAxis, Vector3.new(-1, 0, 0) },
	{ "SkyboxUpContent", Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), Vector3.yAxis },
	{ "SkyboxDownContent", Vector3.new(0, 0, -1), Vector3.new(-1, 0, 0), Vector3.new(0, -1, 0) },
}

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

type Star = { d: Vector3, size: number, light: number, color: Color3 }

local function scatter(look: Look): { Star }
	local rng = Random.new(look.seed)
	local out: { Star } = {}
	local base = look.starColor or Color3.fromRGB(224, 234, 255)
	for _ = 1, look.stars do
		local a: number = rng:NextNumber(0, math.pi * 2)
		local y: number = rng:NextNumber(0.03, 1)
		if look.milky and rng:NextNumber() < 0.45 then
			-- gather around the band
			local t = rng:NextNumber(0, math.pi * 2)
			local across = (rng:NextNumber() + rng:NextNumber() + rng:NextNumber() - 1.5) * 0.36
			local p = (Vector3.new(math.cos(t), 0, math.sin(t)) + Vector3.new(0, across, 0)).Unit
			p = CFrame.Angles(0, 0.7, 0) * CFrame.Angles(0, 0, 1.05) * p
			if p.Y < 0 then
				p = -p
			end
			y = math.max(p.Y, 0.03)
			a = math.atan2(p.Z, p.X)
		end
		local flat = math.sqrt(1 - y * y)
		local bright = rng:NextNumber() ^ 3.4
		local warm = rng:NextNumber()
		table.insert(out, {
			d = Vector3.new(math.cos(a) * flat, y, math.sin(a) * flat),
			size = (if look.paper then 1.6 else 0.62) + bright * (if look.paper then 3.4 else 1.5),
			light = (0.28 + bright * 0.9) * smooth(0.02, 0.22, y),
			color = if warm > 0.82
				then Color3.fromRGB(255, 214, 170)
				elseif warm < 0.2 then Color3.fromRGB(168, 196, 255)
				else base,
		})
	end
	return out
end

local function face(look: Look, f: { any }, n: number, stars: { Star }): buffer
	local buf = buffer.create(n * n * 4)
	local right, up, fwd = f[2] :: Vector3, f[3] :: Vector3, f[4] :: Vector3
	local zen, mid, hor, gnd = look.zenith, look.mid, look.horizon, look.ground
	local noise = math.noise
	local cover = look.clouds or 0
	local cl, cd = look.cloudLight or Color3.new(1, 1, 1), look.cloudDark or hor
	local milky, mc = look.milky or 0, look.milkyColor or Color3.fromRGB(150, 170, 255)
	local axis = CFrame.Angles(0, 0.7, 0) * CFrame.Angles(0, 0, 1.05) * Vector3.yAxis
	local ga, gc = (look.glowAt or Vector3.new(0, 0, -1)).Unit, look.glow
	local seed = look.seed
	for py = 0, n - 1 do
		local v = 1 - (py + 0.5) / n * 2
		for px = 0, n - 1 do
			local u = (px + 0.5) / n * 2 - 1
			local dx = fwd.X + right.X * u + up.X * v
			local dy = fwd.Y + right.Y * u + up.Y * v
			local dz = fwd.Z + right.Z * u + up.Z * v
			local len = math.sqrt(dx * dx + dy * dy + dz * dz)
			dx, dy, dz = dx / len, dy / len, dz / len
			local dim = 1
			local r, g, b
			if dy < 0 and look.mirror then
				dy = -dy
				dim = 0.86
			end
			if dy >= 0 then
				local t1, t2 = smooth(0, 0.34, dy), smooth(0.24, 0.95, dy)
				r = hor.R + (mid.R - hor.R) * t1
				g = hor.G + (mid.G - hor.G) * t1
				b = hor.B + (mid.B - hor.B) * t1
				r, g, b = r + (zen.R - r) * t2, g + (zen.G - g) * t2, b + (zen.B - b) * t2
				if gc then
					local near = math.max(0, dx * ga.X + dz * ga.Z)
					local s = near ^ 5 * (1 - smooth(0, 0.42, dy)) * 0.75
					r, g, b = r + (gc.R - r) * s, g + (gc.G - g) * s, b + (gc.B - b) * s
				end
				if milky > 0 then
					local off = dx * axis.X + dy * axis.Y + dz * axis.Z
					local band = math.exp(-off * off * 34)
					if band > 0.02 then
						local c1 = noise(dx * 3.1 + seed, dy * 3.1, dz * 3.1)
							+ noise(dx * 7.7, dy * 7.7 + seed, dz * 7.7) * 0.5
						local gap = smooth(0.12, 0.02, math.abs(off + c1 * 0.05)) * 0.45
						local s = band * math.clamp(0.55 + c1 * 0.8 - gap, 0, 1.2) * milky * smooth(0, 0.3, dy) * 0.42
						r, g, b = r + mc.R * s, g + mc.G * s, b + mc.B * s
					end
				end
				if cover > 0 then
					local k = 1.5 / (dy + 0.2)
					local x, z = dx * k + seed, dz * k
					local d1 = noise(x, z, seed)
						+ noise(x * 2.1, z * 2.1, seed + 3) * 0.5
						+ noise(x * 4.3, z * 4.3, seed + 5) * 0.25
						+ noise(x * 8.9, z * 8.9, seed + 8) * 0.12
					local edge = 0.75 - cover * 1.05
					local a = smooth(edge, edge + 0.5, d1) * smooth(0, 0.1, dy)
					if a > 0 then
						local lit = math.clamp(0.5 + (noise(x + 0.3, z + 0.2, seed) - d1) * -0.7, 0, 1)
						a *= 0.9
						r += (cd.R + (cl.R - cd.R) * lit - r) * a
						g += (cd.G + (cl.G - cd.G) * lit - g) * a
						b += (cd.B + (cl.B - cd.B) * lit - b) * a
					end
				end
				if look.paper then
					local grain = noise(dx * 60, dy * 60, dz * 60) * 0.045 + noise(dx * 9 + 3, dy * 26, dz * 9) * 0.05
					r, g, b = r * (1 + grain), g * (1 + grain), b * (1 + grain)
				end
			else
				local t = smooth(0, 0.22, -dy)
				r, g, b = hor.R + (gnd.R - hor.R) * t, hor.G + (gnd.G - hor.G) * t, hor.B + (gnd.B - hor.B) * t
			end
			local j = ((px * 7 + py * 13) % 5 - 2) * 0.0016
			local i = (py * n + px) * 4
			buffer.writeu8(buf, i, math.clamp((r * dim + j) * 255, 0, 255))
			buffer.writeu8(buf, i + 1, math.clamp((g * dim + j) * 255, 0, 255))
			buffer.writeu8(buf, i + 2, math.clamp((b * dim + j) * 255, 0, 255))
			buffer.writeu8(buf, i + 3, 255)
		end
		rest()
	end
	-- the stars go on top, each as a small soft dot (or a cut-out star)
	for index, s in stars do
		for half = 1, if look.mirror then 2 else 1 do
			local d = if half == 1 then s.d else Vector3.new(s.d.X, -s.d.Y, s.d.Z)
			local w = d:Dot(fwd)
			if w > 0.35 then
				local x, y = (d:Dot(right) / w + 1) / 2 * n, (1 - d:Dot(up) / w) / 2 * n
				local size = s.size * (n / 512)
				-- in the water they are drawn out a little
				local long = if half == 2 then 1.7 else 1
				local reach = math.ceil(size * 1.8 * long)
				local light = s.light * (if half == 2 then 0.62 else 1)
				for oy = -reach, reach do
					for ox = -reach, reach do
						local ix, iy = math.floor(x) + ox, math.floor(y) + oy
						if ix >= 0 and iy >= 0 and ix < n and iy < n then
							local ex, ey = ix + 0.5 - x, (iy + 0.5 - y) / long
							local e = math.sqrt(ex * ex + ey * ey)
							local a
							if look.paper then
								local t = math.atan2(ey, ex) + index
								local k = math.abs((t / (math.pi * 2) * 5) % 1 - 0.5) * 2
								a = math.clamp((size * (0.42 + 0.58 * k ^ 1.3) - e) * 1.2 + 0.5, 0, 1)
									* math.min(1, light * 1.4)
							else
								a = math.exp(-(e * e) / (size * size * 0.42)) * light
							end
							if a > 0.01 then
								local i = (iy * n + ix) * 4
								for q, col in { s.color.R, s.color.G, s.color.B } do
									local old = buffer.readu8(buf, i + q - 1)
									local new = if look.paper then old + (col * 255 - old) * a else old + col * 255 * a
									buffer.writeu8(buf, i + q - 1, math.min(255, new))
								end
							end
						end
					end
				end
			end
		end
		if index % 40 == 0 then
			rest()
		end
	end
	return buf
end

-- Paints a sky and returns it. It is not hung up yet: set its Parent to Lighting.
function Heaven.paint(look: Look, size: number?): Sky
	local n = size or Quality.current.skySize
	local sky = Instance.new("Sky")
	sky.Name = "Heaven"
	sky.CelestialBodiesShown = false
	sky.StarCount = 0
	local stars = scatter(look)
	clock = os.clock()
	for _, f in FACES do
		local ok, err = pcall(function()
			local buf = face(look, f, n, stars)
			local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
			img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), buf)
			local _, baked = (AssetService :: any):CreateDataModelContentAsync(Content.fromObject(img))
			assert(typeof(baked) == "Content", "no baked image");
			(sky :: any)[f[1]] = baked
			img:Destroy()
		end)
		if not ok then
			warn("[Road] sky: " .. tostring(err))
		end
	end
	return sky
end

function Heaven.hang(sky: Sky)
	for _, old in Lighting:GetChildren() do
		if old:IsA("Sky") and old ~= sky then
			old.Parent = nil
		end
	end
	sky.Parent = Lighting
end

-- ---------------------------------------------------------------- the moon
local moons: { [string]: Content } = {}
local function picture(style: string): Content?
	if moons[style] then
		return moons[style]
	end
	local n = 384
	local fbm = Paint.fbm
	local image = Paint.image(n, n, function(px: number, py: number)
		local x, y = px / n * 2 - 1, py / n * 2 - 1
		local wet = style == "water"
		local d = math.sqrt(x * x + y * y)
		local size = 0.46
		if wet then
			-- a broken moon: strips that slide sideways, more at the bottom
			x += (math.noise(py * 0.11, 3.7, 1) + math.noise(py * 0.31, 1.2, 5) * 0.6) * 0.05 * (1.2 + y)
			d = math.sqrt(x * x + y * y)
		end
		local halo = math.max(0, 1 - d) ^ 3.2 * 0.34
		local disc = 1 - smooth(size - 0.008, size + 0.008, d)
		local sea = smooth(0.05, 0.5, fbm(x * 3.1 + 4, y * 3.1, 5, 4))
		local ring = 0
		for _, c in
			{
				{ -0.18, 0.16, 0.07 },
				{ 0.12, -0.2, 0.09 },
				{ 0.2, 0.17, 0.05 },
				{ -0.06, -0.05, 0.045 },
				{ -0.24, -0.14, 0.05 },
			}
		do
			local e = math.sqrt((x - c[1]) ^ 2 + (y - c[2]) ^ 2) / c[3]
			ring += math.exp(-((e - 1) * 5) ^ 2) * 0.09 - (if e < 1 then 0.08 else 0)
		end
		local edge = math.sqrt(math.max(0, 1 - (d / size) ^ 2))
		local k = (0.94 - sea * 0.2 + ring) * (0.74 + 0.26 * edge)
		local r, g, b = 1 * k, 0.965 * k, 0.86 * k
		local hr, hg, hb = 0.62, 0.74, 1
		local a = math.max(disc, halo)
		if wet then
			local stripe = smooth(
				-0.35,
				0.2,
				math.sin(py * 0.62 + math.noise(px * 0.02, py * 0.05, 1) * 4) + 0.75 - (y + 0.5) * 0.9
			)
			a = disc * stripe * 0.8 + halo * 0.8
		end
		return hr + (r - hr) * disc, hg + (g - hg) * disc, hb + (b - hb) * disc, a
	end)
	if image then
		moons[style] = image
	end
	return image
end

-- A moon that stands in the world far away: `size` studs wide with its halo.
function Heaven.moon(parent: Instance, size: number, water: boolean?): (Part, ImageLabel)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.one
	p.Name = if water then "MoonInWater" else "Moon"
	p.Parent = parent
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(size, size)
	gui.LightInfluence = 0
	gui.Brightness = if water then 1 else 1.5
	gui.MaxDistance = math.huge
	gui.ResetOnSpawn = false
	gui.Adornee = p
	gui.Parent = p
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.Parent = gui
	task.spawn(function()
		local content = picture(if water then "water" else "sky")
		if content then
			(image :: any).ImageContent = content
		end
	end)
	return p, image
end

return Heaven
