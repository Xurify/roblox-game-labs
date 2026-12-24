--!strict
--[[ A line drawn round a thing with a wet brush. How far it is drawn says how long it has been quiet; closed = now it
counts. Gold = somebody looks. The thing is out of sight (you turned round): the line goes round the wooden tag instead.

  Brush.draw(model or nil, part 0 to 1, gold, tag rectangle) ]]
local Spring = require(script.Parent.Spring)
local Ui = require(script.Parent)

local Brush = {}
local N = 64
local WIDE = 20
local V2 = Vector2.new

local gui: ScreenGui
local dabs: { ImageLabel } = {}
local shown = -1
local thick = Spring.new(1, function() end)
local tone = Spring.new(0, function() end)
local alpha = Spring.new(0, function() end)

function Brush.start(screen: ScreenGui)
	gui = screen
	local folder = Ui.make("Frame", { Name = "Brush", Size = UDim2.fromScale(1, 1), ZIndex = 0 }, gui)
	for i = 1, N do
		dabs[i] = Ui.picture(folder, "brush", { ScaleType = Enum.ScaleType.Stretch, Visible = false })
	end
end

type Box = { part: BasePart, half: Vector3 }
local known: Model? = nil
local boxes: { Box } = {}
local function measure(model: Model)
	known = model
	table.clear(boxes)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.95 and d.Size.Magnitude > 0.3 then
			table.insert(boxes, { part = d, half = d.Size / 2 })
		end
	end
	table.sort(boxes, function(a: Box, b: Box): boolean
		return a.half.Magnitude > b.half.Magnitude
	end)
	for i = #boxes, 25, -1 do
		boxes[i] = nil
	end
end

local function cross(o: Vector2, a: Vector2, b: Vector2): number
	return (a.X - o.X) * (b.Y - o.Y) - (a.Y - o.Y) * (b.X - o.X)
end
local function hull(list: { Vector2 }): { Vector2 }
	table.sort(list, function(a: Vector2, b: Vector2): boolean
		return if a.X == b.X then a.Y < b.Y else a.X < b.X
	end)
	local out: { Vector2 } = {}
	for pass = 1, 2 do
		local base = #out + 1
		local from, to, by = 1, #list, 1
		if pass == 2 then
			from, to, by = #list, 1, -1
		end
		for i = from, to, by do
			while #out > base and cross(out[#out - 1], out[#out], list[i]) <= 0 do
				out[#out] = nil
			end
			table.insert(out, list[i])
		end
		out[#out] = nil
	end
	return out
end

-- The outline: from the middle of the thing, how far away its last piece is in each direction. Follows the thing much
-- closer than a rubber band and moves smoothly when you walk.
local RAYS = 96
local TURN = 2 * math.pi
local far: { number } = table.create(RAYS, 0)
local soft: { number } = table.create(RAYS, 0)
local SIGNS = { -1, 1 }
local function outline(model: Model): { Vector2 }?
	if known ~= model then
		measure(model)
	end
	local cam = workspace.CurrentCamera
	local shapes: { { Vector2 } } = {}
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	local behind, seen = 0, 0
	for _, b in boxes do
		local cf, h = b.part.CFrame, b.half
		local list: { Vector2 } = {}
		for _, x in SIGNS do
			for _, y in SIGNS do
				for _, z in SIGNS do
					local p = cam:WorldToViewportPoint(cf * Vector3.new(h.X * x, h.Y * y, h.Z * z))
					if p.Z > 0.4 then
						table.insert(list, V2(p.X, p.Y))
						x0 = math.min(x0, p.X)
						y0 = math.min(y0, p.Y)
						x1 = math.max(x1, p.X)
						y1 = math.max(y1, p.Y)
						seen += 1
					else
						behind += 1
					end
				end
			end
		end
		if #list > 3 then
			table.insert(shapes, hull(list))
		end
	end
	if seen < 8 or behind > seen * 0.5 then
		return nil
	end
	local vp = cam.ViewportSize
	local mid = V2((x0 + x1) / 2, (y0 + y1) / 2)
	if mid.X < vp.X * 0.08 or mid.X > vp.X * 0.92 or mid.Y < 0 or mid.Y > vp.Y then
		return nil
	end
	local least = math.min(x1 - x0, y1 - y0) * 0.22
	for i = 1, RAYS do
		far[i] = least
	end
	for _, shape in shapes do
		for i, p in shape do
			local a: Vector2 = p - mid
			local b: Vector2 = shape[i % #shape + 1] - mid
			local w0: number = math.atan2(a.Y, a.X)
			local turn: number = ((math.atan2(b.Y, b.X) :: number) - w0 + math.pi) % TURN - math.pi
			local from: number, to: number = math.min(w0, w0 + turn), math.max(w0, w0 + turn)
			local d = b - a
			for n = math.ceil(from / TURN * RAYS), math.floor(to / TURN * RAYS) do
				local w = n / RAYS * TURN
				local cx, cy = math.cos(w), math.sin(w)
				local under = cx * d.Y - cy * d.X
				if math.abs(under) > 0.001 then
					local r = (a.X * d.Y - a.Y * d.X) / under
					local k = n % RAYS + 1
					if r > far[k] then
						far[k] = r
					end
				end
			end
		end
	end
	-- a hand does not follow every rung: widen a little, then even it out
	for i = 1, RAYS do
		local m = far[i]
		for j = -2, 2 do
			m = math.max(m, far[(i + j - 1) % RAYS + 1] * (1 - 0.015 * math.abs(j)))
		end
		soft[i] = m
	end
	local out: { Vector2 } = {}
	for i = 1, RAYS do
		local sum = 0
		for j = -3, 3 do
			sum += soft[(i + j - 1) % RAYS + 1] * (4 - math.abs(j))
		end
		local w = (i - 1) / RAYS * TURN
		out[i] = mid + V2(math.cos(w), math.sin(w)) * (sum / 16)
	end
	return out
end

local last: { Vector2 } = {}
function Brush.draw(model: Model?, part: number, gold: boolean, tag: { Vector2 }?)
	local fit = Ui.scale(gui)
	local found: { Vector2 }? = nil
	local free = false
	if model then
		local h = outline(model)
		if h then
			found, free = h, true
		else
			found = tag
		end
	end
	alpha:to(if found then 1 else 0, if found then 0.18 else 0.15)
	local points: { Vector2 } = found or last
	if alpha.v < 0.01 or #points < 3 then
		if shown ~= 0 then
			shown = 0
			for _, d in dabs do
				d.Visible = false
			end
		end
		return
	end
	last = points
	tone:to(if gold then 1 else 0, 0.16)
	-- round off the corners twice
	local line: { Vector2 } = points
	for _ = 1, if free then 0 else 3 do
		local next: { Vector2 } = {}
		for i, p in line do
			local q = line[i % #line + 1]
			table.insert(next, p:Lerp(q, 0.22))
			table.insert(next, p:Lerp(q, 0.78))
		end
		line = next
	end
	local mid, around = Vector2.zero, 0
	for i, p in line do
		mid += p / #line
		around += (line[i % #line + 1] - p).Magnitude
	end
	-- start below on the left and go round once
	local start, best = 1, math.huge
	for i, p in line do
		local d = p - mid
		local a = math.abs((math.atan2(d.Y, d.X) - 2.3 + math.pi) % (2 * math.pi) - math.pi)
		if a < best then
			start, best = i, a
		end
	end
	local grow = if free then 12 * fit else 3 * fit
	local boil = math.floor(os.clock() * 5) * 3.1
	local step = around / N
	local at: { Vector2 } = {}
	local i, into = start, 0
	local seg = line[i % #line + 1] - line[i]
	for n = 0, N do
		local want = n * step
		while into + seg.Magnitude < want and i < start + #line * 2 do
			into += seg.Magnitude
			i += 1
			seg = line[i % #line + 1] - line[(i - 1) % #line + 1]
		end
		local p = line[(i - 1) % #line + 1] + seg * math.clamp((want - into) / math.max(seg.Magnitude, 0.01), 0, 1)
		local away = p - mid
		local out = if away.Magnitude > 1 then away.Unit else Vector2.zero
		local hand = math.noise(n * 0.31, 3) * 5 + math.noise(n * 0.4, boil) * 1.6
		-- the end misses the beginning a little, as a hand does
		at[n + 1] = p + out * (grow + (hand + n / N * 6) * fit)
	end
	local count = math.clamp(part, 0, 1) * N
	shown = 1
	local k = thick.v * WIDE * (1 + tone.v * 0.22)
	local color = Ui.Cream:Lerp(Ui.Gold, tone.v)
	for n = 1, N do
		local d = dabs[n]
		local a, b = at[n], at[n + 1]
		local v = b - a
		local on = math.clamp(count - n + 1, 0, 1)
		local whole = on > 0
		local taper = math.min(1, 0.35 + n / 6)
			* (if part >= 1 then math.min(1, 0.4 + (N - n) / 6) else math.min(1, 0.45 + (count - n) / 4))
		d.Visible = true
		d.ImageColor3 = color
		d.ImageTransparency = 1 - alpha.v * (if whole then 1 else 0.16)
		local c = a:Lerp(b, 0.5) / fit
		d.Position = UDim2.fromOffset(c.X, c.Y)
		d.Rotation = math.deg(math.atan2(v.Y, v.X))
		local len = v.Magnitude / fit + 2.5
		d.Size =
			UDim2.fromOffset(len, if whole then math.max(4, k * taper * (1 + 0.75 * math.noise(n * 0.23, 8))) else 4)
		local s = (n * step / fit * 1.3) % 940
		d.ImageRectOffset = V2(s, 0)
		d.ImageRectSize = V2(math.max(8, len * 1.3), 48)
	end
end

-- the round is over and nobody draws any more: the line still has to go
function Brush.hide()
	task.spawn(function()
		repeat
			Brush.draw(nil, 0, false, nil)
			task.wait()
		until shown == 0
	end)
end

function Brush.closed()
	thick:set(1.7)
	thick:to(1, 0.4, 0.1)
end

return Brush
