--!strict
--!native
-- Paint: painted UI surfaces made in code. Real paper, planks, riveted steel, enamel, leather, stone, glass.
--   local plate = Paint.plate({ w = 360, h = 200, look = "paper", shape = "torn", color = c })
--   local panel = Paint.panel(parent, plate)      -- an ImageLabel, nine-sliced, ready to size and fill
-- Or paint anything per pixel: Paint.image(128, 128, function(x, y) return r, g, b, a end)  (all 0..1)
-- Painting yields (roughly 0.1 s for 360x200). Identical plates are cached. Client only.
local AssetService = game:GetService("AssetService")

local Paint = {}

export type Plate = { content: Content?, w: number, h: number, slice: Rect, pad: number, color: Color3 }
export type Options = {
	w: number, -- pixels; paint at about the size you show it, or nine-slice a smaller one
	h: number,
	look: ("plain" | "paper" | "wood" | "metal" | "enamel" | "leather" | "stone" | "cloth" | "glass")?,
	shape: ("round" | "chamfer" | "notch" | "torn" | "brush" | "slant")?,
	color: Color3, -- main colour
	color2: Color3?, -- bottom colour (default: a darker main colour)
	edge: Color3?, -- border colour
	border: number?, -- border width in pixels (default 0)
	radius: number?, -- corner size; big values on "chamfer" make arrow ends (default 14)
	bevel: number?, -- 0..1 raised edge light (default 0.4). Negative = pressed in
	gloss: number?, -- 0..1 shine across the top half (default 0)
	grain: number?, -- 0..1 strength of the material texture (default 0.5)
	wear: number?, -- 0..1 stains, chips, scratches (default 0.3)
	planks: number?, -- wood: number of boards (default 1)
	rivets: boolean?, -- metal, wood: a rivet in each corner
	stitch: Color3?, -- leather, cloth, paper: dashed stitching just inside the edge
	shadow: number?, -- soft drop shadow in pixels, painted into the image (default 8)
	rough: number?, -- torn, brush: how ragged (default 1)
	seed: number?,
}

local noise, clamp, floor, abs, max, min, sqrt =
	math.noise, math.clamp, math.floor, math.abs, math.max, math.min, math.sqrt

local function smooth(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
Paint.smooth = smooth

-- Layered noise, about -1..1.
function Paint.fbm(x: number, y: number, seed: number, octaves: number?): number
	local sum, amp, f = 0, 0.6, 1
	for _ = 1, octaves or 3 do
		sum += noise(x * f, y * f, seed) * amp
		amp *= 0.5
		f *= 2.1
	end
	return sum
end
local fbm = Paint.fbm

-- Signed distance to a rounded box centred on 0,0 (negative inside).
function Paint.roundBox(x: number, y: number, hw: number, hh: number, r: number): number
	local qx, qy = abs(x) - hw + r, abs(y) - hh + r
	local ox, oy = max(qx, 0), max(qy, 0)
	return sqrt(ox * ox + oy * oy) + min(max(qx, qy), 0) - r
end
local roundBox = Paint.roundBox

type Job = {
	w: number,
	h: number,
	y: number,
	buf: buffer,
	fn: (x: number, y: number) -> (number, number, number, number),
	thread: thread,
	failed: string?,
}
-- One painter works through one queue, so a crowd of pictures can never stall a frame.
-- Pictures asked for while Paint.later is on wait behind everything else.
Paint.budget = 0.03
Paint.later = false
local soon: { Job } = {}
local last: { Job } = {}
local working = false

local function paintRow(job: Job)
	local y, w, buf, fn = job.y, job.w, job.buf, job.fn
	for x = 0, w - 1 do
		local r, g, b, a = fn(x + 0.5, y + 0.5)
		local i = (y * w + x) * 4
		buffer.writeu8(buf, i, clamp(r, 0, 1) * 255)
		buffer.writeu8(buf, i + 1, clamp(g, 0, 1) * 255)
		buffer.writeu8(buf, i + 2, clamp(b, 0, 1) * 255)
		buffer.writeu8(buf, i + 3, clamp(a, 0, 1) * 255)
	end
	job.y += 1
end

local function work()
	local clock = os.clock()
	while true do
		local line = if soon[1] then soon else last
		local job = line[1]
		if not job then
			break
		end
		if job.y >= job.h or job.failed then
			table.remove(line, 1)
			task.spawn(job.thread)
		else
			local ok, err = pcall(paintRow, job)
			if not ok then
				job.failed = tostring(err)
			end
		end
		if os.clock() - clock > Paint.budget then
			task.wait()
			clock = os.clock()
		end
	end
	working = false
end

-- A page that was warming in the background is wanted now: everything waiting moves to the front.
function Paint.hurry()
	Paint.later = false
	for _, job in last do
		table.insert(soon, job)
	end
	table.clear(last)
end

-- Runs fn for each pixel, left to right and top to bottom, and bakes the result to Content.
-- nil if the engine refuses. Yields.
function Paint.image(w: number, h: number, fn: (x: number, y: number) -> (number, number, number, number)): Content?
	local job: Job = { w = w, h = h, y = 0, buf = buffer.create(w * h * 4), fn = fn, thread = coroutine.running() }
	table.insert(if Paint.later then last else soon, job)
	if not working then
		working = true
		task.defer(work)
	end
	coroutine.yield()
	local ok, result = pcall(function(): Content
		assert(not job.failed, job.failed)
		local img = AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), job.buf)
		local status, baked = (AssetService :: any):CreateDataModelContentAsync(Content.fromObject(img))
		img:Destroy()
		assert(typeof(baked) == "Content", "bake failed: " .. tostring(status))
		return baked
	end)
	if ok then
		return result
	end
	warn("[Kit] paint failed: " .. tostring(result))
	return nil
end

local cache: { [string]: Plate } = {}

local function keyOf(o: Options): string
	local parts = {}
	for k, v in o :: any do
		table.insert(parts, k .. "=" .. tostring(v))
	end
	table.sort(parts)
	return table.concat(parts, ";")
end

function Paint.plate(o: Options): Plate
	local key = keyOf(o)
	local hit = cache[key]
	if hit then
		return hit
	end
	local look, shape = o.look or "plain", o.shape or "round"
	local shadow = o.shadow or 8
	local pad = shadow + (if shape == "torn" or shape == "brush" then 6 else 1)
	local w, h = floor(o.w), floor(o.h)
	local hw, hh = w / 2 - pad, h / 2 - pad
	local radius = min(o.radius or 14, hh)
	local border = o.border or 0
	local bevel, gloss, grain, wear = o.bevel or 0.4, o.gloss or 0, o.grain or 0.5, o.wear or 0.3
	local top = o.color
	local bottom = o.color2 or top:Lerp(Color3.new(0, 0, 0), 0.18)
	local edge = o.edge or top:Lerp(Color3.new(0, 0, 0), 0.45)
	local seed = o.seed or 1
	local rough = o.rough or 1
	local planks = o.planks or 1
	local stitch = o.stitch

	local function dist(x: number, y: number): number
		if shape == "chamfer" then
			local box = max(abs(x) - hw, abs(y) - hh)
			return max(box, (abs(x) - hw + abs(y) - hh + radius) * 0.7071)
		elseif shape == "notch" then
			local box = max(abs(x) - hw, abs(y) - hh)
			local cx, cy = abs(x) - hw, abs(y) - hh
			return max(box, radius - sqrt(cx * cx + cy * cy))
		elseif shape == "torn" then
			local n = fbm(x * 0.045, y * 0.045, seed, 4) * 7 * rough + noise(x * 0.35, y * 0.35, seed) * 1.6 * rough
			return roundBox(x, y, hw - 2, hh - 2, 4) + n
		elseif shape == "brush" then
			local ends = fbm(y * 0.16, seed, 2, 4) * 26 * rough
			local long = fbm(x * 0.012, y * 0.02, seed + 4, 3) * 9 * rough
			return max(abs(x) - hw + 14 + ends, abs(y) - hh + 6 + long)
		elseif shape == "slant" then
			return roundBox(x + y * 0.28, y, hw - hh * 0.28, hh, radius)
		end
		return roundBox(x, y, hw, hh, radius)
	end

	local content = Paint.image(w, h, function(px: number, py: number): (number, number, number, number)
		local x, y = px - w / 2, py - h / 2
		local d = dist(x, y)
		if d > 1 then
			-- Soft shadow, dropped a little below the plate.
			if shadow <= 0 then
				return 0, 0, 0, 0
			end
			local sd = max(dist(x, y - shadow * 0.35), 0)
			local s = 1 - sd / (shadow * 0.95)
			return 0, 0, 0, if s > 0 then s * s * 0.42 else 0
		end
		local v = (y + hh) / (hh * 2)
		local col = top:Lerp(bottom, clamp(v, 0, 1))
		local r, g, b = col.R, col.G, col.B
		local alpha = 1
		local k = 1

		if look == "paper" then
			k += fbm(px * 0.35, py * 0.35, seed, 2) * 0.09 * grain + noise(px * 0.9, py * 0.12, seed) * 0.05 * grain
			local stain = smooth(0.12, 0.6, fbm(px * 0.012, py * 0.012, seed + 9, 3))
			k -= stain * 0.22 * wear
			k -= smooth(-16, 0, d) * 0.3 * (0.4 + wear)
		elseif look == "wood" then
			local row = floor(clamp(v, 0, 0.999) * planks)
			local ry = clamp(v, 0, 0.999) * planks - row
			local off = row * 37.7 + seed * 3
			local warp = noise(px * 0.012 + off, py * 0.03, seed) * 5
			local rings = noise(px * 0.006 + off, (py + warp * 3) * 0.17, seed)
			local fine = noise(px * 0.02 + off, py * 0.9, seed + 2)
			k += (rings * 0.34 + fine * 0.16) * grain
			k += noise(row * 3.3 + 0.5, seed, 0.5) * 0.22 * grain
			if planks > 1 then
				local seam = min(ry, 1 - ry) * (hh * 2 / planks)
				k *= 0.45 + 0.55 * smooth(0, 2.4, seam)
				k += (1 - smooth(1.5, 4, ry * (hh * 2 / planks))) * 0.14
			end
			k -= smooth(0.35, 0.7, fbm(px * 0.02, py * 0.05, seed + 5, 3)) * 0.3 * wear
		elseif look == "metal" then
			k += noise(px * 0.012, py * 1.7, seed) * 0.16 * grain + noise(px * 0.05, py * 0.7, seed) * 0.05 * grain
			k += (0.5 - abs(v - 0.32)) * 0.2
			local scratch = noise(px * 0.03 + py * 0.11, py * 0.35 - px * 0.13, seed + 3)
			k += smooth(0.52, 0.62, scratch) * 0.3 * wear
			k -= smooth(0.1, 0.6, fbm(px * 0.02, py * 0.02, seed + 7, 3)) * 0.35 * wear
		elseif look == "enamel" then
			local chip = fbm(px * 0.07, py * 0.07, seed, 3) + smooth(-9, 0, d) * 0.55
			if chip > 1.02 - wear * 0.55 then
				r, g, b = 0.33, 0.2, 0.14
				k = 0.8 + noise(px * 0.4, py * 0.4, seed) * 0.3
			end
			k += 0.05 - v * 0.05
		elseif look == "leather" then
			local cell = abs(noise(px * 0.21, py * 0.21, seed)) + abs(noise(px * 0.43, py * 0.43, seed + 1)) * 0.5
			k += (cell - 0.28) * 0.45 * grain
			k -= smooth(0.2, 0.7, fbm(px * 0.015, py * 0.015, seed + 2, 3)) * 0.25 * wear
		elseif look == "stone" then
			k += fbm(px * 0.05, py * 0.05, seed, 4) * 0.34 * grain + noise(px * 0.6, py * 0.6, seed) * 0.08 * grain
			local crack = abs(fbm(px * 0.018, py * 0.018, seed + 6, 4))
			k -= (1 - smooth(0, 0.022, crack)) * 0.45 * wear
		elseif look == "cloth" then
			k += (math.sin(px * 2.1) * math.sin(py * 2.1)) * 0.07 * grain + noise(px * 0.08, py * 0.5, seed) * 0.08 * grain
			k += fbm(px * 0.012, py * 0.02, seed, 2) * 0.22 * grain
		elseif look == "glass" then
			alpha = 0.62 + v * 0.2
			k += (1 - smooth(0, 0.5, v)) * 0.22
			k += smooth(-3, -0.5, d) * 0.5
		end
		r, g, b = r * k, g * k, b * k

		if stitch then
			local sd = abs(d + border + 7)
			if sd < 1.4 then
				local along = if abs(abs(y) - hh) < abs(abs(x) - hw) then px else py
				if along % 11 < 6.5 then
					local t = 1 - smooth(0.7, 1.4, sd)
					r, g, b = r + (stitch.R - r) * t, g + (stitch.G - g) * t, b + (stitch.B - b) * t
				else
					r, g, b = r * 0.82, g * 0.82, b * 0.82
				end
			end
		end
		if border > 0 then
			local t = smooth(-border - 0.7, -border + 0.7, d)
			local ek = if look == "plain" or look == "glass" then 1 else 0.92 + (k - 1) * 0.6 + 0.08
			r, g, b = r + (edge.R * ek - r) * t, g + (edge.G * ek - g) * t, b + (edge.B * ek - b) * t
		end
		-- Edge light: the slope of the distance field says which way this bit of rim faces.
		local bw = 3.5
		if bevel ~= 0 and d > -bw - border then
			local gx, gy = dist(x + 1, y) - dist(x - 1, y), dist(x, y + 1) - dist(x, y - 1)
			local lit = -(gx * 0.35 + gy * 0.9) * 0.5
			local rim = smooth(-bw, -0.5, d)
			if border > 0 then
				rim = max(rim, (1 - smooth(0, bw, abs(d + border))) * -0.6)
			end
			local add = lit * rim * bevel
			r, g, b = r + add * 0.7, g + add * 0.7, b + add * 0.7
		end
		if gloss > 0 then
			local s = (1 - smooth(0.40, 0.47, v + (x / hw) ^ 2 * 0.05))
				* (0.35 + 0.65 * (1 - v * 2))
				* gloss
				* smooth(1, 5, -d - border)
			r, g, b = r + s * 0.42, g + s * 0.42, b + s * 0.42
		end
		if o.rivets then
			local inset = border + max(9, radius * 0.6)
			local rx, ry = abs(x) - hw + inset, abs(y) - hh + inset
			local rd = sqrt(rx * rx + ry * ry)
			if rd < 6 then
				local sx, sy = rx * math.sign(x), ry * math.sign(y)
				local body = 1 - smooth(3.6, 4.5, rd)
				local shade = 0.62 - (sx * 0.4 + sy * 0.9) * 0.13
				local hole = (1 - smooth(4.2, 6, rd)) * 0.45
				r, g, b = r * (1 - hole), g * (1 - hole), b * (1 - hole)
				local e = edge:Lerp(Color3.new(1, 1, 1), 0.35)
				r, g, b =
					r + (e.R * shade * 1.5 - r) * body,
					g + (e.G * shade * 1.5 - g) * body,
					b + (e.B * shade * 1.5 - b) * body
			end
		end
		local cover = clamp(0.5 - d, 0, 1)
		return r, g, b, cover * alpha
	end)

	local cut = pad + max(radius, border) + (if o.rivets then 10 else 4)
	local sx, sy = min(cut, w / 2 - 1), min(cut, h / 2 - 1)
	local plate: Plate = {
		content = content,
		w = w,
		h = h,
		slice = Rect.new(sx, sy, w - sx, h - sy),
		pad = pad,
		color = o.color,
	}
	cache[key] = plate
	return plate
end

-- Shows a plate on an ImageLabel or ImageButton. The painted shadow sits outside the edge, so the visible
-- plate is `pad` pixels smaller on each side than the instance.
function Paint.apply(image: ImageLabel | ImageButton, plate: Plate, scale: number?)
	local label = image :: any
	label.BorderSizePixel = 0
	if plate.content then
		label.BackgroundTransparency = 1
		label.ImageContent = plate.content
		label.ScaleType = Enum.ScaleType.Slice
		label.SliceCenter = plate.slice
		label.SliceScale = scale or 1
	else
		label.BackgroundColor3 = plate.color
		label.BackgroundTransparency = 0
	end
end

function Paint.panel(parent: Instance, plate: Plate, size: UDim2?, position: UDim2?): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = "Panel"
	label.Size = size or UDim2.fromOffset(plate.w, plate.h)
	label.Position = position or UDim2.new()
	Paint.apply(label, plate)
	label.Parent = parent
	return label
end

return Paint
