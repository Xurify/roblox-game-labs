--!strict
--!native
-- Sky: paints a skybox in code. Gradient, sun glow, layered clouds, stars, aurora. Client only.
--   Sky.paint({ zenith = c1, horizon = c2, ground = c3, sun = Vector3.new(0.4, 0.2, -1), sunColor = c4, ... })
local AssetService = game:GetService("AssetService")
local Lighting = game:GetService("Lighting")

local Sky = {}

export type Look = {
	zenith: Color3,
	mid: Color3?, -- colour at about 25 degrees up
	horizon: Color3,
	ground: Color3,
	sun: Vector3?, -- direction to the painted glow; match Lighting's sun or moon
	sunColor: Color3?,
	glow: number?, -- 0..1 size and strength of the glow (default 0.5)
	disc: number?, -- 0..1 size of a hard sun or moon disc (default none)
	clouds: number?, -- 0..1 coverage
	cloudLight: Color3?,
	cloudDark: Color3?,
	cloudScale: number?, -- bigger = smaller clouds (default 1.6)
	stars: number?, -- 0..1
	arcs: { Color3 }?, -- poster sun: flat rings of colour around the sun, inside out
	arcWidth: number?, -- radians per ring
	aurora: { Color3 }?, -- two colours
	seed: number?,
	size: number?, -- pixels per face: 256 default, 512 for a slow, crisp sky
}

local FACES = {
	-- Property, right, up, forward (seen from inside the box)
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

local function facePixels(look: Look, face: { any }, n: number): buffer
	local buf = buffer.create(n * n * 4)
	local right, up, fwd = face[2] :: Vector3, face[3] :: Vector3, face[4] :: Vector3
	local zen, hor, gnd = look.zenith, look.horizon, look.ground
	local mid = look.mid or hor:Lerp(zen, 0.45)
	local sun = (look.sun or Vector3.new(0.3, 0.35, -1)).Unit
	local sunC = look.sunColor or Color3.fromRGB(255, 236, 200)
	local glow = look.glow or 0.5
	local disc = look.disc or 0
	local cover = look.clouds or 0
	local cl = look.cloudLight or Color3.new(1, 1, 1)
	local cd = look.cloudDark or hor
	local cs = look.cloudScale or 1.6
	local stars = look.stars or 0
	local seed = look.seed or 7
	local noise = math.noise
	local aur = look.aurora
	local arcs = look.arcs
	local ring = look.arcWidth or 0.1
	for py = 0, n - 1 do
		local v = 1 - (py + 0.5) / n * 2
		for px = 0, n - 1 do
			local u = (px + 0.5) / n * 2 - 1
			local dx = fwd.X + right.X * u + up.X * v
			local dy = fwd.Y + right.Y * u + up.Y * v
			local dz = fwd.Z + right.Z * u + up.Z * v
			local len = math.sqrt(dx * dx + dy * dy + dz * dz)
			dx, dy, dz = dx / len, dy / len, dz / len
			local r, g, b
			if dy >= 0 then
				local t1 = smooth(0, 0.42, dy)
				local t2 = smooth(0.3, 1, dy)
				r = hor.R + (mid.R - hor.R) * t1
				g = hor.G + (mid.G - hor.G) * t1
				b = hor.B + (mid.B - hor.B) * t1
				r, g, b = r + (zen.R - r) * t2, g + (zen.G - g) * t2, b + (zen.B - b) * t2
			else
				local t = smooth(0, 0.25, -dy)
				r, g, b = hor.R + (gnd.R - hor.R) * t, hor.G + (gnd.G - hor.G) * t, hor.B + (gnd.B - hor.B) * t
			end
			if stars > 0 and dy > 0.02 then
				local h = noise(dx * 190 + seed, dy * 190, dz * 190)
				if h > 0.80 - stars * 0.12 then
					local s = (h - (0.80 - stars * 0.12)) * 6 * smooth(0.02, 0.35, dy)
					r, g, b = r + s, g + s, b + s
				end
			end
			if aur and dy > 0.03 then
				local a = math.atan2(dx, dz)
				local band = noise(a * 1.7 + seed, 3.1, 0) * 0.24 + 0.34
				local curtain = noise(a * 26, 0.5, seed) * 0.5 + 0.75
				local d = dy - band
				local s = if d < 0 then smooth(-0.06, 0, d) else 1 - smooth(0, 0.42, d)
				s *= curtain * (noise(a * 2.2, seed, 9) * 0.8 + 0.62)
				if s > 0 then
					local c = aur[1]:Lerp(aur[2] or aur[1], math.clamp(d * 2.6, 0, 1))
					r, g, b = r + c.R * s * 0.75, g + c.G * s * 0.75, b + c.B * s * 0.75
				end
			end
			local sd = dx * sun.X + dy * sun.Y + dz * sun.Z
			if sd > 0 then
				local s = (sd ^ (6 + (1 - glow) * 26)) * glow * 0.75 + (sd ^ 220) * glow * 0.6
				r, g, b = r + sunC.R * s, g + sunC.G * s, b + sunC.B * s
				if disc > 0 then
					local edge = 1 - disc * 0.006
					local k = smooth(edge - 0.0006, edge + 0.0004, sd)
					r, g, b = r + (sunC.R - r) * k, g + (sunC.G - g) * k, b + (sunC.B - b) * k
				end
			end
			if arcs then
				local at = math.acos(math.clamp(sd, -1, 1)) / ring
				if at < #arcs + 0.05 then
					local i = math.clamp(math.floor(at) + 1, 1, #arcs)
					local c = arcs[i]
					-- soften the last hair of each ring so the edge stays clean at any size
					local nextC = arcs[i + 1]
					local e = smooth(0.94, 1, at - (i - 1))
					local r2, g2, b2 = r, g, b
					if nextC then
						r2, g2, b2 = nextC.R, nextC.G, nextC.B
					end
					r, g, b = c.R + (r2 - c.R) * e, c.G + (g2 - c.G) * e, c.B + (b2 - c.B) * e
				end
			end
			if cover > 0 and dy > -0.02 then
				-- Project onto a flat cloud layer so clouds shrink towards the horizon.
				local k = cs / (dy + 0.22)
				local x, z = dx * k + seed, dz * k
				local d1 = noise(x, z, seed)
					+ noise(x * 2.1, z * 2.1, seed + 3) * 0.5
					+ noise(x * 4.3, z * 4.3, seed + 5) * 0.25
					+ noise(x * 8.9, z * 8.9, seed + 8) * 0.12
				local edge = 0.75 - cover * 1.05
				local a = smooth(edge, edge + 0.42, d1) * smooth(-0.02, 0.12, dy)
				if a > 0 then
					-- Light comes from the sun side: compare density a step towards it.
					local d2 = noise(x + sun.X * 0.35, z + sun.Z * 0.35, seed)
						+ noise((x + sun.X * 0.35) * 2.1, (z + sun.Z * 0.35) * 2.1, seed + 3) * 0.5
					local lit = math.clamp(0.62 + (d1 - d2) * 0.9 + math.max(0, sd) ^ 8 * 0.4, 0, 1)
					local cr, cg, cb =
						cd.R + (cl.R - cd.R) * lit, cd.G + (cl.G - cd.G) * lit, cd.B + (cl.B - cd.B) * lit
					a *= 0.94
					r, g, b = r + (cr - r) * a, g + (cg - g) * a, b + (cb - b) * a
				end
			end
			-- Dither by a hair so gradients don't band.
			local j = ((px * 7 + py * 13) % 5 - 2) * 0.0016
			local i = (py * n + px) * 4
			buffer.writeu8(buf, i, math.clamp((r + j) * 255, 0, 255))
			buffer.writeu8(buf, i + 1, math.clamp((g + j) * 255, 0, 255))
			buffer.writeu8(buf, i + 2, math.clamp((b + j) * 255, 0, 255))
			buffer.writeu8(buf, i + 3, 255)
		end
		if py % 48 == 47 then
			task.wait()
		end
	end
	return buf
end

-- Paints and installs the sky. Yields for well under a second. Returns the Sky, or nil if the engine
-- refuses (published games need Image APIs switched on); the place's own Sky and Atmosphere then stay.
function Sky.paint(look: Look): Sky?
	local n = look.size or 256
	local sky = Instance.new("Sky")
	sky.Name = "PaintedSky"
	sky.CelestialBodiesShown = false
	sky.StarCount = 0
	local done, failed = 0, false
	for _, face in FACES do
		task.spawn(function()
			local ok, err = pcall(function()
				local buf = facePixels(look, face, n)
				local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
				img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), buf)
				local _, baked = (AssetService :: any):CreateDataModelContentAsync(Content.fromObject(img))
				assert(typeof(baked) == "Content", "no baked image");
				(sky :: any)[face[1]] = baked
				img:Destroy()
			end)
			if not ok then
				failed = true
				warn("[Kit] sky paint failed: " .. tostring(err))
			end
			done += 1
		end)
	end
	while done < #FACES do
		task.wait()
	end
	if failed then
		sky:Destroy()
		return nil
	end
	for _, old in Lighting:GetChildren() do
		if old:IsA("Sky") then
			old:Destroy()
		end
	end
	sky.Parent = Lighting
	return sky
end

return Sky
