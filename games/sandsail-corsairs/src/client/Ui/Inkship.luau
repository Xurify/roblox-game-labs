--!strict
-- Inkship: the walker as a flat inked drawing. The hull is painted once; six jointed legs are plain frames,
-- so it can stride across the cover before a single mesh exists, or lie folded in the sand on a wreck page.
local Client = script.Parent.Parent
local Paint = require(Client.Kit.Paint)
local Theme = require(Client.Theme)

local Inkship = {}
local C = Theme.C

export type Ship = { frame: Frame, step: (t: number, rate: number?) -> (), fold: (side: number) -> () }
type Leg = { thigh: Frame, shin: Frame, foot: Frame, knee: Frame, hip: Vector2, phase: number, near: boolean }

local W, H = 320, 400
local WOOD, WOOD_DARK = Color3.fromRGB(178, 98, 74), Color3.fromRGB(122, 58, 66)

local HULL = { 6, 176, 40, 186, 120, 194, 236, 188, 286, 164, 312, 142, 314, 176, 286, 222, 244, 244, 92, 244, 44, 224 }
local function sail(v: number): (number, number)
	local belly = math.sin(v * math.pi)
	return 82 - 30 * belly - v * 8, 226 - 22 * belly + v * 10
end

local function polygon(p: { number }, x: number, y: number): number
	local d, inside = math.huge, false
	local n = #p / 2
	local jx, jy = p[n * 2 - 1], p[n * 2]
	for i = 1, n do
		local ix, iy = p[i * 2 - 1], p[i * 2]
		local ex, ey = jx - ix, jy - iy
		local wx, wy = x - ix, y - iy
		local t = math.clamp((wx * ex + wy * ey) / (ex * ex + ey * ey), 0, 1)
		local bx, by = wx - ex * t, wy - ey * t
		d = math.min(d, bx * bx + by * by)
		if (iy > y) ~= (jy > y) and x < (jx - ix) * (y - iy) / (jy - iy) + ix then
			inside = not inside
		end
		jx, jy = ix, iy
	end
	d = math.sqrt(d)
	return if inside then -d else d
end

local cached: Content? = nil
local painting = false
local function sprite(): Content?
	while painting do
		task.wait()
	end
	if cached then
		return cached
	end
	painting = true
	cached = Paint.image(W, 260, function(x, y)
		local r, g, b, a = 0, 0, 0, 0
		local function lay(d: number, c: Color3, line: number)
			local out = math.clamp(line - d + 0.5, 0, 1)
			if out <= 0 then
				return
			end
			local fill = math.clamp(0.5 - d, 0, 1)
			local cr = C.ink.R + (c.R - C.ink.R) * fill
			local cg = C.ink.G + (c.G - C.ink.G) * fill
			local cb = C.ink.B + (c.B - C.ink.B) * fill
			r, g, b = r + (cr - r) * out, g + (cg - g) * out, b + (cb - b) * out
			a = math.max(a, out)
		end
		-- flag, mast, sail
		lay(polygon({ 158, 6, 226, 17, 158, 32 }, x, y), C.coral, 4)
		lay(math.max(math.abs(x - 154) - 5, math.abs(y - 100) - 94), WOOD, 4)
		if y > 26 and y < 176 then
			local v = math.clamp((y - 36) / 128, 0, 1)
			local l, q = sail(v)
			local d = math.max(l - x, x - q, 36 - y, y - 164)
			local u = (x - l) / (q - l)
			local c = if math.floor(u * 5) % 2 == 0 then C.cream else C.saffron
			local sx, sy = x - (l + q) / 2, y - 98
			local rad = math.sqrt(sx * sx + sy * sy)
			local ray = 25 + 6 * math.cos(math.atan2(sy, sx) * 10)
			if rad < ray then
				c = C.coral
			elseif rad < ray + 3.4 then
				c = C.ink
			end
			lay(d, c, 5)
		end
		lay(polygon(HULL, x, y), if y > 222 then WOOD_DARK elseif y > 196 and y < 210 then C.saffron else WOOD, 5)
		for i = 0, 2 do
			local dx, dy = x - (112 + i * 52), y - 222
			lay(math.sqrt(dx * dx + dy * dy) - 8, C.ink, 4)
		end
		local lx, ly = x - 304, y - 128
		lay(math.sqrt(lx * lx + ly * ly) - 9, C.sun, 4)
		return r, g, b, a
	end)
	painting = false
	return cached
end

local function bone(parent: Frame, w: number, color: Color3, z: number): Frame
	local f = Theme.frame(parent, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(w, 60),
		BackgroundTransparency = 0,
		BackgroundColor3 = color,
		ZIndex = z,
	})
	local s = Instance.new("UIStroke")
	s.Thickness = 4
	s.Color = C.ink
	s.Parent = f
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, w * 0.4)
	c.Parent = f
	return f
end

local function span(f: Frame, a: Vector2, b: Vector2)
	local d = b - a
	f.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
	f.Size = UDim2.fromOffset(f.Size.X.Offset, d.Magnitude + 8)
	f.Rotation = math.deg(math.atan2(d.Y, d.X)) - 90
end

local THIGH, SHIN = 74, 142
local function pose(l: Leg, foot: Vector2)
	local d = foot - l.hip
	local dist = math.clamp(d.Magnitude, 20, THIGH + SHIN - 2)
	local base = math.atan2(d.Y, d.X)
	local bend = math.acos(math.clamp((THIGH * THIGH + dist * dist - SHIN * SHIN) / (2 * THIGH * dist), -1, 1))
	-- knees ride high and outward, like an insect's
	local out = if l.hip.X < W / 2 then 1 else -1
	local ang = base + bend * out
	local knee = l.hip + Vector2.new(math.cos(ang), math.sin(ang)) * THIGH
	span(l.thigh, l.hip, knee)
	span(l.shin, knee, foot)
	l.knee.Position = UDim2.fromOffset(knee.X, knee.Y)
	l.foot.Position = UDim2.fromOffset(foot.X, foot.Y)
end

function Inkship.new(parent: Instance, scale: number, props: Theme.Props?): Ship
	local frame = Theme.frame(parent, { Name = "Inkship", Size = UDim2.fromOffset(W, H) })
	for k, v in props or {} do
		(frame :: any)[k] = v
	end
	local z = frame.ZIndex
	local k = Instance.new("UIScale")
	k.Scale = scale
	k.Parent = frame
	local body = Theme.frame(frame, { Size = UDim2.fromOffset(W, 260), ZIndex = z + 2 })
	local art = Instance.new("ImageLabel")
	art.BackgroundTransparency = 1
	art.Size = UDim2.fromScale(1, 1)
	art.ZIndex = z + 3
	art.Parent = body
	task.spawn(function()
		local c = sprite()
		if c then
			art.ImageContent = c
		end
	end)
	local legs: { Leg } = {}
	for i = 1, 6 do
		local near = i <= 3
		local n = (i - 1) % 3
		local lz = if near then z + 4 else z
		local shade = if near then 0 else 0.4
		local cloth, wood = C.indigo:Lerp(C.ink, shade), C.dune:Lerp(C.ink, shade)
		local l: Leg = {
			shin = bone(frame, 13, wood, lz),
			thigh = bone(frame, 20, cloth, lz + 1),
			knee = bone(frame, 26, C.saffron:Lerp(C.ink, shade), lz + 1),
			foot = bone(frame, 24, wood, lz),
			hip = Vector2.new(78 + n * 82 + (if near then 0 else 16), 232),
			phase = (n + (if near then 0 else 1)) % 2 * 0.5 + n * 0.04,
			near = near,
		}
		l.knee.Size = UDim2.fromOffset(26, 26)
		l.foot.Size = UDim2.fromOffset(30, 14)
		legs[i] = l
	end
	local function step(t: number, rate: number?)
		local cycle = t * (rate or 0.75)
		body.Position = UDim2.fromOffset(0, 4 * math.sin(cycle * math.pi * 4))
		body.Rotation = 1.4 * math.sin(cycle * math.pi * 2)
		for i, l in legs do
			local u = (cycle + l.phase) % 1
			local spread = (l.hip.X - W / 2) * 0.55
			local x, y
			if u < 0.6 then
				-- on the sand, sliding back under the hull
				x, y = -38 + 76 * (u / 0.6), 0
			else
				local s = (u - 0.6) / 0.4
				x, y = 38 - 76 * s * s * (3 - 2 * s), -40 * math.sin(s * math.pi)
			end
			pose(l, l.hip + Vector2.new(spread + x, 150 + y + (if l.near then 6 else -8)))
			local _ = i
		end
	end
	local function fold(side: number)
		-- hull on its belly, the shot legs trailing flat, the others crooked in the air
		body.Position = UDim2.fromOffset(0, 40)
		body.Rotation = -7 * side
		for i, l in legs do
			local out = if l.hip.X < W / 2 then -1 else 1
			local hip = l.hip + Vector2.new(0, 36)
			l.hip = hip
			if l.near then
				local knee = hip + Vector2.new(out * 44, -52 + i * 8)
				local foot = knee + Vector2.new(out * 64, 96)
				span(l.thigh, hip, knee)
				span(l.shin, knee, foot)
				l.knee.Position = UDim2.fromOffset(knee.X, knee.Y)
				l.foot.Position = UDim2.fromOffset(foot.X, foot.Y)
			else
				local knee = hip + Vector2.new(out * 70, 10)
				local foot = knee + Vector2.new(out * 90, 24 + i * 3)
				span(l.thigh, hip, knee)
				span(l.shin, knee, foot)
				l.knee.Position = UDim2.fromOffset(knee.X, knee.Y)
				l.foot.Position = UDim2.fromOffset(foot.X, foot.Y)
			end
		end
	end
	step(0)
	return { frame = frame, step = step, fold = fold }
end

return Inkship
