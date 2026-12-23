--!strict
-- The building: walls, windows, ceiling and the lift, drawn with the same pens as the furniture.
local Mesh = require(script.Parent.Kit.Mesh)
local Paint = require(script.Parent.Kit.Paint)
local Make = require(script.Parent.Make)
local Weave = require(script.Parent.Weave)
local Props = require(script.Parent.Props)
local Looks = require(script.Parent.Looks)

local Hall = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
type Pen = Props.Drawing
export type Hole = { x: number, w: number, y0: number, y1: number }

-- A wall along x, seen from -z. holes: sorted from left to right.
function Hall.wall(p: Pen, len: number, H: number, holes: { Hole }, dado: number, posts: { number }?)
	local wall, panel, dark, brass, beam = p("wall"), p("panel"), p("dark"), p("brass"), p("beam")
	local function strip(x0: number, x1: number, low: boolean, y0: number, y1: number)
		local w, x = x1 - x0, (x0 + x1) / 2
		if w <= 0.05 then
			return
		end
		if y1 > y0 then
			wall:box(v3(w, y1 - y0, 1), 0.01, cf(x, (y0 + y1) / 2, 0.5))
		end
		if low then
			panel:box(v3(w, dado, 0.9), 0.02, cf(x, dado / 2, 0.42))
			local n = math.max(1, math.round(w / 4.6))
			for i = 1, n do
				local px = x0 + (i - 0.5) * w / n
				local pw = w / n - 0.95
				if pw > 0.4 then
					dark:box(v3(pw + 0.3, dado - 3, 0.16), 0.06, cf(px, dado / 2 + 0.35, -0.05))
					panel:box(v3(pw, dado - 3.3, 0.24), 0.1, cf(px, dado / 2 + 0.35, -0.1))
					panel:box(v3(pw - 0.7, dado - 4, 0.2), 0.08, cf(px, dado / 2 + 0.35, -0.2))
				end
			end
			dark:box(v3(w, 1.15, 0.5), 0.12, cf(x, 0.575, -0.1))
			dark:box(v3(w, 0.5, 0.6), 0.14, cf(x, dado, -0.12))
			brass:box(v3(w, 0.13, 0.2), 0.04, cf(x, dado + 0.36, -0.12))
			brass:box(v3(w, 0.1, 0.16), 0.03, cf(x, 1.32, -0.12))
		end
	end
	local x = -len / 2
	for _, h in holes do
		strip(x, h.x - h.w / 2, true, dado, H)
		strip(h.x - h.w / 2, h.x + h.w / 2, h.y0 >= dado, h.y0 >= dado and dado or 0, h.y0)
		strip(h.x - h.w / 2, h.x + h.w / 2, false, h.y1, H)
		x = h.x + h.w / 2
	end
	strip(x, len / 2, true, dado, H)
	-- cornice in three steps
	beam:box(v3(len, 0.9, 0.9), 0.15, cf(0, H - 2.4, -0.2))
	beam:box(v3(len, 0.9, 1.7), 0.15, cf(0, H - 1.5, -0.5))
	beam:box(v3(len, 0.9, 2.6), 0.15, cf(0, H - 0.6, -0.9))
	brass:box(v3(len, 0.16, 0.3), 0.05, cf(0, H - 2.95, -0.2))
	brass:box(v3(len, 0.12, 0.3), 0.04, cf(0, H - 1.05, -1.4))
	for _, px in posts or {} do
		dark:box(v3(3, 1.6, 1.4), 0.15, cf(px, 0.8, -0.3))
		beam:box(v3(2.4, H - 5, 1), 0.12, cf(px, (H - 5) / 2 + 1.4, -0.3))
		for k = -1, 1 do
			brass:box(v3(0.16, H - 10, 0.2), 0.06, cf(px + k * 0.62, (H - 10) / 2 + 3, -0.82))
		end
		brass:box(v3(2.7, 0.4, 1.3), 0.1, cf(px, 1.8, -0.3))
		-- capital: a fan
		brass:box(v3(2.8, 0.35, 1.4), 0.1, cf(px, H - 5.6, -0.35))
		for k = -3, 3 do
			local a = k / 3 * 1.2
			brass:tube(
				{ v3(px, H - 5.4, -0.7), v3(px + sin(a) * 1.9, H - 5.4 + cos(a) * 1.9, -0.95) },
				function(t: number)
					return 0.08 + 0.2 * t
				end,
				7
			)
		end
	end
end

-- Window with bars and a stepped head. Fills a hole; origin at the hole's bottom middle, room side -z.
function Hall.window(p: Pen, w: number, h: number)
	local f, brass = p("beam"), p("brass")
	f:box(v3(w + 1.6, 0.6, 1.9), 0.14, cf(0, -0.3, -0.2))
	for x = -1, 1, 2 do
		f:box(v3(0.9, h + 0.6, 1.3), 0.12, cf(x * (w / 2 + 0.2), h / 2, 0.1))
		f:box(v3(1.3, 1.3, 1), 0.08, cf(x * (w / 2 - 0.6), h - 0.6, 0.3))
		f:box(v3(1.2, 0.65, 1), 0.08, cf(x * (w / 2 - 1.7), h - 0.3, 0.3))
	end
	f:box(v3(w + 2, 0.9, 1.6), 0.16, cf(0, h + 0.4, 0))
	brass:box(v3(w + 2.2, 0.18, 1.8), 0.05, cf(0, h + 0.95, 0))
	for i = 1, 3 do
		f:box(v3(0.24, h, 0.3), 0.05, cf((i / 4 - 0.5) * w, h / 2, 0.5))
	end
	for i = 1, 4 do
		f:box(v3(w, 0.24, 0.3), 0.05, cf(0, i / 5 * h, 0.5))
	end
end
function Hall.curtain(p: Pen, w: number, h: number)
	local c, b = p("curtain"), p("brass")
	for x = -1, 1, 2 do
		c:sheet(3.4, h + 2.6, 26, 16, function(a: number, y: number): (number, Color3?)
			local t = y / (h + 2.6) + 0.5 -- 0 at the top
			local fold = sin(a * 6.2 + sin(t * 3) * 0.8) * 0.34 + sin(a * 11 + 1) * 0.1
			return fold + math.max(0, 1 - math.abs(t - 0.62) * 5) * -0.3, nil
		end, cf(x * (w / 2 + 1.1), h / 2 - 0.4, -1.1) * ang(-pi / 2, 0, 0), true)
		b:tube({ v3(x * (w / 2 + 2.8), h * 0.36, -1.7), v3(x * (w / 2 - 0.5), h * 0.36, -1.7) }, 0.1, 6)
	end
	b:tube({ v3(-w / 2 - 3.4, h + 1.2, -1.1), v3(w / 2 + 3.4, h + 1.2, -1.1) }, 0.2, 10)
	for x = -1, 1, 2 do
		b:blob(v3(0.9, 0.9, 0.9), 2, cf(x * (w / 2 + 3.5), h + 1.2, -1.1))
	end
end
function Hall.ceiling(p: Pen, W: number, D: number, H: number)
	local c, b, g = p("ceiling"), p("beam"), p("brass")
	c:box(v3(W, 0.6, D), 0.02, cf(0, H + 0.3, 0))
	local nx, nz = math.round(W / 13), math.round(D / 13)
	for i = 1, nx - 1 do
		b:box(v3(1.4, 1.1, D), 0.16, cf((i / nx - 0.5) * W, H - 0.3, 0))
	end
	for i = 1, nz - 1 do
		b:box(v3(W, 1.1, 1.4), 0.16, cf(0, H - 0.35, (i / nz - 0.5) * D))
	end
	for i = 1, nx - 1 do
		for j = 1, nz - 1 do
			g:lathe(
				{ v2(0, -0.35), v2(0.5, -0.2), v2(0.8, 0.1), v2(0.8, 0.3) },
				16,
				cf((i / nx - 0.5) * W, H - 0.9, (j / nz - 0.5) * D)
			)
		end
	end
end

-- The lift. Origin: middle of the doorway on the floor, room side -z, the car goes back along +z.
Hall.liftWidth, Hall.liftHeight, Hall.liftDepth = 10, 12.5, 9
function Hall.lift(p: Pen, open: number)
	local W, H, D = Hall.liftWidth, Hall.liftHeight, Hall.liftDepth
	local s, b, d = p("stone"), p("brass"), p("dark")
	-- stepped surround
	for i = 0, 2 do
		local o = i * 0.75
		for x = -1, 1, 2 do
			s:box(v3(0.8, H + o, 1.5 - i * 0.35), 0.1, cf(x * (W / 2 + 0.4 + o), (H + o) / 2, -0.3 + i * 0.17))
			b:box(v3(0.12, H + o, 0.12), 0.03, cf(x * (W / 2 + 0.8 + o), (H + o) / 2, -1.02 + i * 0.34))
		end
		s:box(v3(W + 1.6 + o * 2, 0.8, 1.5 - i * 0.35), 0.1, cf(0, H + 0.4 + o, -0.3 + i * 0.17))
		b:box(v3(W + 1.6 + o * 2, 0.12, 0.12), 0.03, cf(0, H + 0.8 + o, -1.02 + i * 0.34))
	end
	-- the fan with the floor dial
	local top = H + 2.4
	local arc = { v2(-5, 0), v2(5, 0) }
	for i = 1, 23 do
		local a = i / 24 * pi
		table.insert(arc, v2(cos(a) * 5, sin(a) * 5))
	end
	s:extrude(arc, 0.9, 0.12, cf(0, top, -0.1))
	p("shade"):extrude(
		(function()
			local o = {}
			for _, q in arc do
				table.insert(o, q * 0.62 + v2(0, 0.12))
			end
			return o
		end)(),
		0.16,
		0.04,
		cf(0, top + 0.1, -0.6)
	)
	for i = 0, 12 do
		local a = i / 12 * pi
		b:tube(
			{ v3(cos(a) * 3.35, top + 0.2 + sin(a) * 3.3, -0.66), v3(cos(a) * 4.8, top + 0.1 + sin(a) * 4.75, -0.6) },
			function(t: number)
				return 0.07 + 0.14 * t
			end,
			6
		)
	end
	local rim = {}
	for i = 0, 30 do
		local a = i / 30 * pi
		table.insert(rim, v3(cos(a) * 3.25, top + 0.15 + sin(a) * 3.25, -0.66))
	end
	b:tube(rim, 0.15, 8)
	d:box(v3(0.26, 2.7, 0.1), 0.04, cf(0, top + 0.25, -0.76) * ang(0, 0, 0.62) * cf(0, 1.25, 0))
	p("red"):blob(v3(0.7, 0.7, 0.4), 2, cf(0, top + 0.35, -0.78))
	-- the car
	local w, f, g = p("wood"), p("marble"), p("bulb")
	f:box(v3(W, 0.5, D + 1), 0.02, cf(0, -0.22, D / 2))
	b:box(v3(W, 0.14, 0.7), 0.04, cf(0, 0.05, 0))
	for x = -1, 1, 2 do
		w:box(v3(0.4, H, D), 0.02, cf(x * (W / 2 + 0.2), H / 2, D / 2 + 0.6))
		for k = 0, 2 do
			d:box(v3(0.2, H - 5.6, 2.3), 0.08, cf(x * (W / 2 - 0.05), H / 2 + 1.6, 1.9 + k * 2.75))
			d:box(v3(0.2, 3, 2.3), 0.08, cf(x * (W / 2 - 0.05), 2, 1.9 + k * 2.75))
		end
		b:tube({ v3(x * (W / 2 - 0.4), 4.1, 1), v3(x * (W / 2 - 0.4), 4.1, D) }, 0.13, 8)
	end
	w:box(v3(W, H, 0.4), 0.02, cf(0, H / 2, D + 0.6))
	p("silver"):box(v3(W - 2.4, 6.6, 0.12), 0.04, cf(0, 8, D + 0.36))
	b:box(v3(W - 2, 0.2, 0.3), 0.05, cf(0, 4.6, D + 0.3))
	b:box(v3(W - 2, 0.2, 0.3), 0.05, cf(0, 11.4, D + 0.3))
	b:tube({ v3(-W / 2 + 0.6, 4.1, D), v3(W / 2 - 0.6, 4.1, D) }, 0.13, 8)
	d:box(v3(W, 0.6, D), 0.05, cf(0, H + 0.3, D / 2 + 0.6))
	g:lathe({ v2(0, -0.5), v2(1.5, -0.4), v2(2.1, 0), v2(2.1, 0.1) }, 32, cf(0, H - 0.1, D / 2 + 0.6))
	b:lathe({ v2(2.05, -0.1), v2(2.3, -0.06), v2(2.3, 0.14), v2(2.05, 0.14) }, 32, cf(0, H - 0.1, D / 2 + 0.6))
	-- folding gate, pushed to one side
	local gate = Mesh.new()
	Props.gate(function(): Mesh.Builder
		return gate
	end, open, H - 0.5, 5)
	b:add(gate, cf(W / 2 - open, 0.1, 0.35))
end

-- Sky and skyline behind the windows. Not lit by the lamps.
local skies: { [string]: Content? } = {}
local function sky(look: Looks.Look): Content?
	if skies[look.name] then
		return skies[look.name]
	end
	local n = 256
	local fbm, smooth = Paint.fbm, Paint.smooth
	local image = Paint.image(n, n, function(px, py)
		local x, y = px / n, py / n
		local cloud = smooth(-0.1, 0.5, fbm(x * 4, y * 9, 3, 4) + 0.12)
		local hill = 0.86 + 0.05 * sin(x * 9 + 1) + 0.03 * sin(x * 23)
		local tree = hill - 0.05 * math.max(0, 1 - math.abs(((x * 17) % 1) - 0.5) * 3) * (0.6 + 0.4 * sin(x * 41))
		if look.day then
			local r, g, b = 1, 0.72 + 0.16 * (1 - y) - 0.1 * y, 0.5 + 0.34 * (1 - y)
			r, g, b = r + cloud * 0.1, g + cloud * 0.14, b + cloud * 0.16
			local d = math.sqrt((x - 0.62) ^ 2 + (y - 0.5) ^ 2)
			local sun = 1 - smooth(0.05, 0.062, d)
			local halo = math.max(0, 1 - d * 2.4) * 0.35
			r, g, b = r + halo + sun, g + halo + sun, b + halo * 0.6 + sun * 0.7
			if y > tree then
				return 0.78, 0.46, 0.44, 1
			end
			return r, g, b, 1
		end
		local k = 0.35 + 0.65 * y
		local r, g, b = 0.05 * k + 0.03, 0.12 * k + 0.05, 0.32 * k + 0.1
		r, g, b = r + cloud * 0.05, g + cloud * 0.08, b + cloud * 0.13
		local d = math.sqrt((x - 0.36) ^ 2 + (y - 0.3) ^ 2)
		local moon = 1 - smooth(0.085, 0.092, d)
		local crater = smooth(0.1, 0.5, fbm(x * 26, y * 26, 8, 2)) * 0.12
		local halo = math.max(0, 1 - d * 3) ^ 2 * 0.4
		r, g, b =
			r + halo * 0.6 + moon * (0.85 - crater),
			g + halo * 0.8 + moon * (0.9 - crater),
			b + halo + moon * (0.8 - crater)
		if Weave.hash(px // 2, py // 2) > 0.9965 and y < 0.7 then
			r, g, b = r + 0.5, g + 0.5, b + 0.5
		end
		if y > tree then
			return 0.02, 0.05, 0.1, 1
		end
		return r, g, b, 1
	end)
	skies[look.name] = image
	return image
end
-- at: middle of the pane, looking into the room along -z
function Hall.outside(parent: Instance, look: Looks.Look, at: CFrame, w: number, h: number)
	local pane = Make.part(parent, v3(w, h, 0.2), at, Color3.new(0, 0, 0), nil, "Sky")
	pane.CastShadow = false
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.Brightness = if look.day then 1.5 else 1.3
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = v2(512, 512)
	local label = Instance.new("ImageLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BorderSizePixel = 0
	label.BackgroundColor3 = if look.day then Color3.fromRGB(255, 200, 150) else Color3.fromRGB(16, 32, 80)
	local image = sky(look)
	if image then
		(label :: any).ImageContent = image
	end
	label.Parent = gui
	gui.Parent = pane
end

-- Soft beam of light from a to b, w wide at the top, w2 at the bottom: four ribbons inside each other.
-- (A painted see-through mesh was tried first; the engine draws those with visible dots.)
function Hall.shaft(parent: Instance, a: Vector3, b: Vector3, w: number, w2: number, color: Color3, power: number)
	local holder = Make.part(parent, Vector3.one * 0.05, cf(a), color, nil, "Shaft")
	holder.Transparency = 1
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a1.Position = b - a
	a0.Parent, a1.Parent = holder, holder
	for i = 1, 5 do
		local k = i / 5
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Width0, beam.Width1 = w * k, w2 * k
		beam.FaceCamera = true
		beam.Color = ColorSequence.new(color)
		beam.LightEmission, beam.LightInfluence = 1, 0
		beam.Segments = 1
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.12, 1 - 0.05 * power),
			NumberSequenceKeypoint.new(0.5, 1 - 0.022 * power),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Parent = holder
	end
end

-- Pictures for the walls, painted once: a whale's back at sea, the hotel at night.
local art: { Content? } = {}
function Hall.picture(parent: Instance, props: Props.Set, at: CFrame, w: number, h: number, which: number)
	if not art[which] then
		local n = 128
		art[which] = Paint.image(n, n, function(px, py)
			local x, y = px / n, py / n
			local grain = Paint.fbm(x * 30, y * 8, 5, 2) * 0.05
			if which == 1 then
				local r, g, b = 0.75 - y * 0.5, 0.62 - y * 0.3, 0.42 + y * 0.05
				local sea = 0.56 + 0.012 * sin(x * 40)
				if y > sea then
					local foam = if (y * 40 + sin(x * 20) * 1.5) % 4 < 0.6 then 0.16 else 0
					r, g, b = 0.05 + foam, 0.2 + foam, 0.26 + foam
				end
				local back = 0.56 - 0.2 * math.max(0, 1 - ((x - 0.5) / 0.32) ^ 2)
				if y > back and y < sea + 0.02 then
					r, g, b = 0.07, 0.08, 0.13
				end
				return r + grain, g + grain, b + grain, 1
			end
			local r, g, b = 0.16, 0.1 + y * 0.1, 0.2 + y * 0.2
			if math.abs(x - 0.5) < 0.3 and y > 0.25 then
				r, g, b = 0.5, 0.08, 0.1
				if (x * 14) % 1 > 0.4 and (y * 11) % 1 > 0.45 then
					r, g, b = 1, 0.75, 0.32
				end
			end
			if y > 0.86 then
				r, g, b = 0.05, 0.05, 0.08
			end
			return r + grain, g + grain, b + grain, 1
		end)
	end
	local frame = props:sculpt("frame", function(p: Pen)
		local b = p("brass")
		for x = -1, 1, 2 do
			b:box(v3(0.6, h + 1.1, 0.45), 0.16, cf(x * (w / 2 + 0.25), 0, 0))
			b:box(v3(w + 1.1, 0.6, 0.45), 0.16, cf(0, x * (h / 2 + 0.25), 0))
			b:blob(v3(0.9, 0.9, 0.5), 2, cf(x * (w / 2 + 0.25), h / 2 + 0.25, -0.1))
			b:blob(v3(0.9, 0.9, 0.5), 2, cf(x * (w / 2 + 0.25), -h / 2 - 0.25, -0.1))
		end
	end)
	frame:PivotTo(at)
	frame.Parent = parent
	local canvas = Make.part(parent, v3(w, h, 0.2), at, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, "Canvas")
	local image = art[which]
	if image then
		local d = Instance.new("Decal")
		d.Face = Enum.NormalId.Front;
		(d :: any).ColorMapContent = image
		d.Parent = canvas
	end
end

return Hall
