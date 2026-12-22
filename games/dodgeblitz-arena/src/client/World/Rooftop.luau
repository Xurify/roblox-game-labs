--!strict
-- The rooftop court: painted floor, mural wall, scoreboard tower, foam covers, fence, tanks and billboard.
local Client = script.Parent.Parent
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Mesh = require(Kit:WaitForChild("Mesh", 10) :: ModuleScript) :: any
local Paint = require(Kit:WaitForChild("Paint", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any
local Flat = require(script.Parent:WaitForChild("Flat", 10) :: ModuleScript) :: any
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared", 10) :: Folder
local Court = require(Shared:WaitForChild("Court", 10) :: ModuleScript) :: any

local Rooftop = {}

local rgb = Color3.fromRGB
local V2 = Vector2.new
local V3 = Vector3.new
local PI = math.pi

local PLUM = rgb(206, 128, 108)
local DEEP = rgb(70, 152, 158)
local STEEL = rgb(72, 66, 104)

export type Board = {
	word: TextLabel,
	status: TextLabel,
	ball: BasePart?,
}
Rooftop.board = nil :: Board?
Rooftop.speakers = {} :: { MeshPart }

-- Lettering laid on a surface: a thin invisible part with a SurfaceGui.
local function lettering(
	parent: Instance,
	cf: CFrame,
	size: Vector2,
	face: Enum.NormalId,
	text: string,
	color: Color3,
	style: string?,
	influence: number?
): TextLabel
	local p = Instance.new("Part")
	p.Name = "Lettering"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = if face == Enum.NormalId.Top then V3(size.X, 0.05, size.Y) else V3(size.X, size.Y, 0.05)
	p.CFrame = cf
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = influence or 1
	gui.ClipsDescendants = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Theme[style or "big"]
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	gui.Parent = p
	p.Parent = parent
	return label
end
Rooftop.lettering = lettering

local function floor(): MeshPart?
	local b = Mesh.new()
	local f = Flat.new(b, CFrame.new(0, 0.03, 0))
	local X, Z = Court.HalfX, Court.HalfZ
	-- apron: warm roof slabs
	for i = -8, 7 do
		for k = -7, 6 do
			local shade = 0.9 + 0.12 * ((i * 7 + k * 13) % 5) / 5
			local c = rgb(146, 104, 106)
			f:rect(
				i * 10 + 0.12,
				k * 10 + 0.12,
				i * 10 + 9.88,
				k * 10 + 9.88,
				Color3.new(c.R * shade, c.G * shade, c.B * shade)
			)
		end
	end
	f:layer(2)
	f:rect(-X - 1, -Z - 1, 0, Z + 1, PLUM)
	f:rect(0, -Z - 1, X + 1, Z + 1, DEEP)
	f:layer()
	-- sunburst from the centre circle, one tone up on each half
	for side = -1, 1, 2 do
		for i = 0, 8 do
			local a0 = -PI / 2 + (i + 0.15) / 9 * PI
			local a1 = -PI / 2 + (i + 0.62) / 9 * PI
			local pts = { V2(0, 0) }
			for k = 0, 3 do
				local t = a0 + (a1 - a0) * k / 3
				local dx, dz = math.cos(t), math.sin(t)
				local l = math.min((X + 1) / math.max(dx, 1e-3), (Z + 1) / math.max(math.abs(dz), 1e-3))
				table.insert(pts, V2(side * dx * l, dz * l))
			end
			f:poly(pts, if side < 0 then rgb(228, 156, 124) else rgb(98, 180, 178))
		end
	end
	f:layer()
	-- sweeping team bands behind each spawn
	for side = -1, 1, 2 do
		local hot = if side < 0 then rgb(222, 74, 72) else rgb(16, 166, 166)
		local warm = if side < 0 then rgb(232, 146, 52) else rgb(96, 206, 188)
		local cx = side * (X + 1)
		local a0, a1 = if side < 0 then -PI / 2 else PI / 2, if side < 0 then PI / 2 else PI * 1.5
		f:arc(cx, 0, 25, 31, a0, a1, hot, 40)
		f:arc(cx, 0, 32.4, 34, a0, a1, warm, 40)
		f:arc(cx, 0, 0, 12, a0, a1, hot, 24)
		f:arc(cx, 0, 13.2, 14.2, a0, a1, rgb(240, 224, 204), 24)
	end
	f:layer()
	f:halftone(-X, -Z, -X + 26, -Z + 15, 1.9, rgb(222, 74, 72), 1)
	f:halftone(-X, Z - 15, -X + 26, Z, 1.9, rgb(222, 74, 72), 1)
	f:halftone(X - 26, -Z, X, -Z + 15, 1.9, rgb(16, 166, 166), -1)
	f:halftone(X - 26, Z - 15, X, Z, 1.9, rgb(16, 166, 166), -1)
	f:layer()
	-- lines
	local cream = rgb(244, 230, 210)
	for side = -1, 1, 2 do
		f:rect(-X, side * Z - 0.35, X, side * Z + 0.35, cream)
		f:rect(side * X - 0.35, -Z, side * X + 0.35, Z, cream)
		for i = -9, 8 do
			f:rect(side * 20 - 0.25, i * 4.2 + 0.6, side * 20 + 0.25, i * 4.2 + 3.2, cream)
		end
	end
	f:rect(-0.4, -Z, 0.4, Z, cream)
	f:layer()
	-- the ball in the centre circle, split coral and teal by a bolt
	f:disc(0, 0, 17, cream, 56)
	f:layer()
	f:disc(0, 0, 16.2, Theme.ink, 56)
	f:layer()
	f:arc(0, 0, 0, 15, PI / 2, PI * 1.5, rgb(236, 82, 74), 40)
	f:arc(0, 0, 0, 15, -PI / 2, PI / 2, rgb(18, 178, 174), 40)
	f:layer()
	f:arc(-19, 0, 11.4, 12.6, -0.95, 0.95, Theme.ink, 18)
	f:arc(19, 0, 11.4, 12.6, PI - 0.95, PI + 0.95, Theme.ink, 18)
	f:layer()
	local function bolt(grow: number, color: Color3)
		f:poly({ V2(3 + grow, -12.6 - grow), V2(-4.8 - grow, 1.6 + grow), V2(0.6, 1.6 + grow) }, color)
		f:poly({ V2(3 + grow, -12.6 - grow), V2(0.6, 1.6 + grow), V2(1.2, -1.6) }, color)
		f:poly({ V2(-3 - grow, 12.6 + grow), V2(4.8 + grow, -1.6 - grow), V2(-0.6, -1.6 - grow) }, color)
		f:poly({ V2(-3 - grow, 12.6 + grow), V2(-0.6, -1.6 - grow), V2(-1.2, 1.6) }, color)
	end
	bolt(1.1, Theme.ink)
	f:layer()
	bolt(0, rgb(255, 196, 70))
	f:layer()
	for i, p in Court.Pads do
		f:disc(p.X, p.Z, 2.5, Theme.ink, 24)
		f:layer()
		f:disc(p.X, p.Z, 2.1, if i <= 3 then rgb(236, 82, 74) else rgb(18, 178, 174), 24)
		f:layer()
		f:disc(p.X, p.Z, 1.2, cream, 20)
	end
	-- sun-worn tone so the big colours are never flat
	b:paint(function(pos: Vector3, c: Color3): Color3
		local n = math.noise(pos.X * 0.07, pos.Z * 0.07, 3) * 0.16 + math.noise(pos.X * 0.31, pos.Z * 0.31, 8) * 0.08
		local k = 0.95 + n
		return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
	end)
	return b:build({ smooth = 10, material = Enum.Material.Concrete, name = "CourtPaint", uv = 9 })
end

-- A thrower drawn like a stencil: ink outline, flat colour, a lighter stripe.
local function thrower(f: any, ox: number, oz: number, k: number, dir: number, body: Color3, trim: Color3)
	local function p(x: number, up: number): Vector2
		return V2(ox + x * k * dir, oz - up * k)
	end
	local limbs: { { any } } = {
		{ p(0, 9), p(-4.4, 5.2), 3.4 },
		{ p(-4.4, 5.2), p(-10, 1.6), 2.6 },
		{ p(0, 9), p(5.4, 5.6), 3.6 },
		{ p(5.4, 5.6), p(8, 0.8), 2.8 },
		{ p(0, 9), p(2, 15), 5.6 },
		{ p(1.6, 15.4), p(-3.6, 18), 2.6 },
		{ p(-3.6, 18), p(-6.2, 23), 2.3 },
		{ p(2.4, 15.2), p(7.2, 14.6), 2.6 },
		{ p(7.2, 14.6), p(11.4, 17.6), 2.2 },
	}
	for pass = 1, 2 do
		local grow = if pass == 1 then 1.5 else 0
		local c = if pass == 1 then Theme.ink else body
		for _, l in limbs do
			local w = (l[3] + grow) * k
			f:line(l[1], l[2], w, c)
			f:disc(l[1].X, l[1].Y, w / 2, c, 14)
			f:disc(l[2].X, l[2].Y, w / 2, c, 14)
		end
		local h = p(4, 20.6)
		f:disc(h.X, h.Y, (2.7 + grow / 2) * k, c, 20)
		local bp = p(-7.6, 26.2)
		f:disc(bp.X, bp.Y, (3 + grow / 2) * k, if pass == 1 then Theme.ink else trim, 24)
		f:layer()
	end
	f:line(p(1.4, 21.2), p(6.6, 21.2), 1.1 * k, Theme.paper)
	f:line(p(1.6, 21.2), p(-1.6, 19.6), 0.8 * k, Theme.paper)
	f:line(p(-0.6, 12.4), p(3.6, 11.2), 1.2 * k, Theme.paper)
	f:line(p(6.4, 0.9), p(10.6, 0.5), 1.7 * k, Theme.paper)
	f:line(p(-9.2, 1.4), p(-12, 3), 1.7 * k, Theme.paper)
	f:layer()
end

local function mural(): MeshPart?
	local b = Mesh.new()
	-- u to the right (+Z), v up; Flat's z runs down the wall
	local cf = CFrame.fromMatrix(V3(62.4, 0, 0), V3(0, 0, 1), V3(-1, 0, 0), V3(0, -1, 0))
	local f = Flat.new(b, cf)
	local W, H = 42, 24
	f:rect(-W, -H, W, 0, rgb(222, 72, 74))
	f:layer(2)
	f:rays(0, -9, 14, { -W, -H, W, 0 }, rgb(240, 142, 58), 0.2)
	f:layer()
	f:halftone(-W, -H, -W + 22, 0, 1.7, rgb(150, 44, 84), 1)
	f:halftone(W - 22, -H, W, 0, 1.7, rgb(16, 120, 138), -1)
	f:layer()
	f:burst(0, -12, 9, 14.5, 13, Theme.ink, 2)
	f:layer()
	f:burst(0, -12, 8, 13.2, 13, rgb(255, 226, 150), 2)
	f:layer()
	for i = 0, 5 do
		local a = i * 0.28
		f:line(V2(-9 - i * 0.6, -16 + i * 1.6), V2(-25 + a, -17.5 + i * 2), 0.5, Theme.paper, 0.05)
		f:line(V2(9 + i * 0.6, -16 + i * 1.6), V2(25 - a, -17.5 + i * 2), 0.5, Theme.paper, 0.05)
	end
	f:layer()
	thrower(f, -28, -0.6, 0.82, 1, rgb(255, 96, 80), Theme.gold)
	thrower(f, 28, -0.6, 0.82, -1, rgb(24, 196, 190), Theme.gold)
	f:disc(0, -12, 6.4, Theme.ink, 40)
	f:layer()
	f:disc(0, -12, 5.6, rgb(250, 92, 76), 40)
	f:layer()
	f:arc(-6.4, -12, 4.4, 5.3, -0.75, 0.75, Theme.paper, 12)
	f:arc(6.4, -12, 4.4, 5.3, PI - 0.75, PI + 0.75, Theme.paper, 12)
	f:rect(-0.45, -17.6, 0.45, -6.4, Theme.paper)
	f:layer()
	-- painted skirting with hazard slashes
	f:rect(-W, -1.6, W, 0, Theme.ink)
	f:layer()
	for i = 0, 27 do
		local x = -W + i * 3
		f:poly({ V2(x + 0.5, -0.2), V2(x + 1.7, -0.2), V2(x + 2.5, -1.4), V2(x + 1.3, -1.4) }, Theme.gold)
	end
	b:paint(function(pos: Vector3, c: Color3): Color3
		local k = 0.96 + math.noise(pos.Z * 0.12, pos.Y * 0.2, 5) * 0.2
		return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
	end)
	return b:build({ smooth = 10, material = Enum.Material.Concrete, name = "Mural", uv = 8 })
end

local function wallBody(): MeshPart?
	local b = Mesh.new()
	b:box(V3(3, 25, 86), 0.3, CFrame.new(64, 12.2, 0), rgb(128, 78, 92))
	b:box(V3(4.4, 1.2, 87.4), 0.3, CFrame.new(64, 25, 0), Theme.paper)
	for i = -4, 4 do
		b:box(V3(3, 24, 2), 0.25, CFrame.new(66.4, 12, i * 10), rgb(104, 62, 84))
	end
	-- lamp hoods leaning over the wall
	for i = -3, 3 do
		local z = i * 12
		b:tube(Mesh.curve({ V3(64, 25, z), V3(63, 28, z), V3(59.6, 28.4, z) }, 5), 0.22, 7, Theme.ink)
		b:lathe({ V2(0, 0.9), V2(0.5, 0.9), V2(1.5, 0), V2(1.3, -0.1) }, 14, CFrame.new(59.4, 27.4, z), Theme.gold)
	end
	b:shade({ tint = Theme.violet, low = 0.7 })
	return b:build({ smooth = 30, material = Enum.Material.Concrete })
end

-- Lattice legs, a framed slab and a cradle for the ball on top. Origin at the tower's foot.
local function tower(): MeshPart?
	local b = Mesh.new()
	local red = rgb(212, 72, 70)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			b:tube({ V3(sx * 5, -30, sz * 19), V3(sx * 3.4, 38, sz * 15) }, 0.8, 8, red)
		end
	end
	for i = 0, 5 do
		local y0, y1 = -28 + i * 11, -17 + i * 11
		local k0, k1 = 19 - i * 0.7, 19 - (i + 1) * 0.7
		for _, sx in { -1, 1 } do
			b:tube({ V3(sx * 4.4, y0, -k0), V3(sx * 4.2, y1, k1) }, 0.32, 5, rgb(236, 120, 76))
			b:tube({ V3(sx * 4.4, y0, k0), V3(sx * 4.2, y1, -k1) }, 0.32, 5, rgb(236, 120, 76))
			b:tube({ V3(sx * 4.2, y1, -k1), V3(sx * 4.2, y1, k1) }, 0.4, 5, red)
		end
	end
	b:box(V3(6, 31, 66), 1.2, CFrame.new(0, 50, 0), Theme.ink)
	b:box(V3(7, 2.4, 69), 0.5, CFrame.new(0, 66, 0), Theme.gold)
	b:box(V3(7, 1.8, 69), 0.5, CFrame.new(0, 34.4, 0), Theme.gold)
	-- bulbs round the frame
	for i = -16, 16 do
		for _, y in { 66, 34.4 } do
			b:blob(V3(0.9, 0.9, 0.9), 1, CFrame.new(-3.7, y, i * 2), rgb(255, 244, 206))
		end
	end
	b:lathe({ V2(9, 0), V2(9.6, 1), V2(8, 3.4), V2(6.6, 3.6), V2(0, 2.4) }, 28, CFrame.new(0, 67, 0), red)
	-- maintenance gantry
	b:box(V3(5, 0.5, 60), 0.1, CFrame.new(-4.4, 31.5, 0), STEEL)
	for i = -7, 7 do
		b:tube({ V3(-6.6, 31.5, i * 4.2), V3(-6.6, 34, i * 4.2) }, 0.14, 4, STEEL)
	end
	b:tube({ V3(-6.6, 34, -29.6), V3(-6.6, 34, 29.6) }, 0.16, 4, STEEL)
	b:shade({ low = 0.62, tint = Theme.violet, grain = 0.02 })
	return b:build({ smooth = 35 })
end

-- The striped dodgeball, unit radius 1.
function Rooftop.ballMesh(base: Color3, stripe: Color3, seam: Color3, detail: number?): MeshPart?
	local b = Mesh.new()
	b:blob(V3(2, 2, 2), detail or 4, nil, base)
	b:paint(function(p: Vector3): Color3
		local u = p.Unit
		local s = math.abs(u.Y + 0.18 * math.sin(math.atan2(u.Z, u.X) * 2))
		if s < 0.2 then
			return stripe
		elseif s < 0.27 then
			return seam
		end
		return base
	end)
	return b:build({ smooth = 80, name = "Ball" })
end

local function cover(main: Color3, dark: Color3): MeshPart?
	local b = Mesh.new()
	local s = Court.CoverSize
	b:box(V3(s.X, s.Y * 0.56, s.Z), 0.55, CFrame.new(0, s.Y * 0.28, 0), main)
	b:box(V3(s.X * 0.94, s.Y * 0.42, s.Z * 0.94), 0.55, CFrame.new(0, s.Y * 0.77, 0), Theme.paper)
	for _, z in { -2.4, 2.4 } do
		b:box(V3(s.X + 0.16, s.Y * 0.98, 0.7), 0.12, CFrame.new(0, s.Y * 0.5, z), dark)
		b:box(V3(0.3, 0.8, 1.1), 0.1, CFrame.new(-s.X / 2 - 0.1, s.Y * 0.62, z), Theme.gold)
		b:box(V3(0.3, 0.8, 1.1), 0.1, CFrame.new(s.X / 2 + 0.1, s.Y * 0.62, z), Theme.gold)
	end
	b:shade({ low = 0.66, tint = Theme.violet, grain = 0.03 })
	local f = Flat.new(b, CFrame.new(0, s.Y * 0.98 + 0.02, 0))
	for i = -1, 1 do
		f:poly({
			V2(-1.3, i * 1.5 - 0.3),
			V2(0, i * 1.5 + 0.7),
			V2(1.3, i * 1.5 - 0.3),
			V2(1.3, i * 1.5 + 0.2),
			V2(0, i * 1.5 + 1.2),
			V2(-1.3, i * 1.5 + 0.2),
		}, main)
	end
	return b:build({ smooth = 40 })
end

local function fenceFrame(length: number, height: number): MeshPart?
	local b = Mesh.new()
	local n = math.floor(length / 9.6 + 0.5)
	for i = 0, n do
		local x = -length / 2 + length * i / n
		b:tube({ V3(x, 0, 0), V3(x, height, 0) }, 0.24, 7, STEEL)
		b:lathe({ V2(0, 0.5), V2(0.32, 0.2), V2(0.32, -0.2) }, 7, CFrame.new(x, height, 0), Theme.gold)
		b:box(V3(1.1, 0.4, 1.1), 0.1, CFrame.new(x, 0.2, 0), STEEL)
	end
	for _, y in { 0.7, height * 0.5, height - 0.3 } do
		b:tube({ V3(-length / 2, y, 0), V3(length / 2, y, 0) }, 0.15, 6, STEEL)
	end
	return b:build({ smooth = 50, material = Enum.Material.Metal })
end

local linkContent: any = nil
local function linkTexture(): any
	if linkContent == nil then
		linkContent = Paint.image(128, 128, function(x: number, y: number): (number, number, number, number)
			local d1 = math.abs(((x + y) * 2) % 1 - 0.5)
			local d2 = math.abs(((x - y) * 2) % 1 - 0.5)
			local d = math.max(d1, d2)
			local a = math.clamp((d - 0.465) * 36, 0, 1)
			return 0.3, 0.26, 0.42, a
		end) or false
	end
	return linkContent
end

function Rooftop.fence(parent: Instance, frame: MeshPart?, cf: CFrame, length: number, height: number)
	if frame then
		Mesh.place(frame, cf, parent)
	end
	local content = linkTexture()
	if content then
		local p = Instance.new("Part")
		p.Name = "Link"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Transparency = 1
		p.Size = V3(length, height - 1, 0.05)
		p.CFrame = cf * CFrame.new(0, height / 2 + 0.2, 0)
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local t = Instance.new("Texture")
			t.Face = face
			t.StudsPerTileU = 3
			t.StudsPerTileV = 3
			t.Transparency = 0.62
			(t :: any).ColorMapContent = content
			t.Parent = p
		end
		p.Parent = parent
	end
end

-- Timber water tank on legs, foot at the origin.
function Rooftop.tankMesh(): MeshPart?
	local b = Mesh.new()
	for i = 0, 5 do
		local a = i / 6 * PI * 2
		b:tube(
			{ V3(math.cos(a) * 6.4, 0, math.sin(a) * 6.4), V3(math.cos(a) * 5.6, 13, math.sin(a) * 5.6) },
			0.45,
			6,
			STEEL
		)
	end
	for i = 0, 5 do
		local a, c = i / 6 * PI * 2, (i + 1) / 6 * PI * 2
		b:tube(
			{ V3(math.cos(a) * 6.2, 1, math.sin(a) * 6.2), V3(math.cos(c) * 5.7, 12, math.sin(c) * 5.7) },
			0.16,
			4,
			STEEL
		)
	end
	b:lathe({ V2(0, 13), V2(7.6, 13), V2(7.6, 14), V2(7, 14) }, 26, nil, STEEL)
	local n = 26
	local t = Mesh.new()
	t:lathe({ V2(7, 14), V2(7.35, 20), V2(7.1, 27), V2(7.1, 27.1) }, n, nil, rgb(190, 108, 76))
	t:paint(function(p: Vector3, c: Color3): Color3
		local a = math.floor((math.atan2(p.Z, p.X) / (PI * 2) + 0.5) * n + 0.5)
		return c:Lerp(if a % 2 == 0 then rgb(226, 146, 92) else rgb(150, 78, 74), 0.55)
	end)
	b:add(t)
	for _, y in { 15.4, 19.4, 23.4, 26.2 } do
		b:lathe({ V2(7.32, y), V2(7.6, y + 0.2), V2(7.6, y + 0.5), V2(7.32, y + 0.7) }, n, nil, Theme.ink)
	end
	b:lathe({ V2(8.3, 26.6), V2(8.1, 27.4), V2(0.8, 32), V2(0.9, 32.8), V2(0, 33.4) }, n, nil, rgb(92, 70, 128))
	b:tube({ V3(7.8, 0, 0), V3(7.9, 27, 0) }, 0.2, 5, Theme.paper)
	b:shade({ low = 0.62, tint = Theme.violet })
	return b:build({ smooth = 30 })
end

function Rooftop.acMesh(): MeshPart?
	local b = Mesh.new()
	b:box(V3(7, 4.4, 5), 0.35, CFrame.new(0, 2.8, 0), rgb(206, 190, 190))
	b:box(V3(7.6, 0.6, 5.6), 0.15, CFrame.new(0, 0.4, 0), STEEL)
	b:box(V3(7.3, 0.4, 5.3), 0.12, CFrame.new(0, 5, 0), rgb(232, 218, 210))
	for i = 0, 6 do
		b:box(V3(5.6, 0.28, 0.3), 0.06, CFrame.new(0, 1.4 + i * 0.5, 2.55), STEEL)
	end
	b:lathe({ V2(0, 5.3), V2(1.7, 5.3), V2(2, 5.2), V2(2, 5.9), V2(1.7, 5.9), V2(1.7, 5.4) }, 20, nil, STEEL)
	b:tube(Mesh.curve({ V3(3.4, 2, 0), V3(5.4, 2, 0), V3(5.8, 0.6, 1), V3(5.8, 0.3, 4) }, 6), 0.4, 7, rgb(222, 130, 80))
	b:shade({ low = 0.6, tint = Theme.violet })
	return b:build({ smooth = 35 })
end

function Rooftop.speakerMesh(): MeshPart?
	local b = Mesh.new()
	for i = 0, 1 do
		local y = 2.6 + i * 5.2
		b:box(V3(5, 5, 4), 0.35, CFrame.new(0, y, 0), if i == 0 then Theme.ink else rgb(44, 40, 82))
		b:lathe(
			{ V2(2, 0), V2(1.95, 0.25), V2(1.6, 0.1), V2(0.7, -0.6), V2(0.65, -0.3), V2(0, -0.1) },
			22,
			CFrame.new(0, y - 0.3, -2) * CFrame.Angles(-PI / 2, 0, 0),
			{
				Theme.gold,
				Theme.gold,
				rgb(70, 62, 104),
				rgb(40, 36, 70),
				Theme.coral,
				Theme.coral,
			}
		)
		for _, x in { -2, 2 } do
			b:blob(V3(0.5, 0.5, 0.4), 1, CFrame.new(x, y + 2, -2.05), Theme.paper)
		end
	end
	b:shade({ low = 0.75, tint = Theme.violet, grain = 0.02 })
	return b:build({ smooth = 40 })
end

local function billboardFrame(): MeshPart?
	local b = Mesh.new()
	for _, x in { -15, 0, 15 } do
		b:tube({ V3(x, 0, 2), V3(x, 34, 2) }, 0.7, 7, STEEL)
		b:tube({ V3(x, 4, 8), V3(x, 24, 2) }, 0.4, 6, STEEL)
	end
	b:box(V3(46, 22, 1.4), 0.4, CFrame.new(0, 26, 0.4), Theme.ink)
	b:box(V3(47, 1, 3), 0.2, CFrame.new(0, 14.6, -0.8), Theme.gold)
	local f = Flat.new(b, CFrame.fromMatrix(V3(0, 26, -0.34), V3(-1, 0, 0), V3(0, 0, -1), V3(0, -1, 0)))
	f:rect(-22, -10, 22, 10, rgb(18, 160, 160))
	f:layer()
	f:rays(9, 1, 11, { -22, -10, 22, 10 }, rgb(42, 188, 180))
	f:layer()
	f:halftone(-22, -10, -4, 10, 1.6, rgb(10, 112, 128), 1)
	f:layer()
	f:burst(12, 0, 6.6, 10.6, 11, Theme.ink, 5)
	f:layer()
	f:burst(12, 0, 6, 9.6, 11, Theme.gold, 5)
	f:layer()
	f:disc(12, 0, 5.4, Theme.ink, 32)
	f:layer()
	f:disc(12, 0, 4.7, Theme.coral, 32)
	f:layer()
	f:arc(6.6, 0, 3.6, 4.4, -0.75, 0.75, Theme.paper, 10)
	f:arc(17.4, 0, 3.6, 4.4, PI - 0.75, PI + 0.75, Theme.paper, 10)
	-- the back faces the clubhouse, so it gets its own poster
	local g = Flat.new(b, CFrame.fromMatrix(V3(0, 26, 1.14), V3(1, 0, 0), V3(0, 0, 1), V3(0, -1, 0)))
	g:rect(-22, -10, 22, 10, rgb(232, 74, 62))
	g:layer()
	g:rays(-12, 2, 12, { -22, -10, 22, 10 }, rgb(250, 122, 72))
	g:layer()
	g:halftone(4, -10, 22, 10, 1.6, rgb(180, 40, 62), 1)
	g:layer()
	g:burst(-13, 0, 6.2, 9.6, 12, Theme.ink, 9)
	g:layer()
	g:burst(-13, 0, 5.6, 8.8, 12, Theme.paper, 9)
	g:layer()
	g:disc(-13, 0, 4.8, Theme.ink, 32)
	g:layer()
	g:disc(-13, 0, 4.2, Theme.teal, 32)
	for i = -2, 2 do
		b:lathe(
			{ V2(0, 0.8), V2(0.5, 0.8), V2(1.2, 0), V2(1, -0.1) },
			10,
			CFrame.new(i * 9, 14.4, -3.6) * CFrame.Angles(PI, 0, 0),
			Theme.gold
		)
	end
	return b:build({ smooth = 30 })
end

-- The jumbotron: never repeats the score, it shouts whatever just happened.
local function boardFace(parent: Instance, foot: CFrame)
	local p = Theme.make("Part", {
		Name = "BoardFace",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
		Transparency = 1,
		Size = V3(62, 28, 0.1),
		CFrame = foot * CFrame.new(-3.2, 50, 0) * CFrame.Angles(0, PI / 2, 0),
		Parent = parent,
	})
	local gui = Theme.make("SurfaceGui", {
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 16,
		LightInfluence = 0.25,
		Brightness = 1.1,
		Parent = p,
	})
	Theme.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = rgb(24, 28, 60),
		BorderSizePixel = 0,
		ZIndex = 0,
		Parent = gui,
	})
	local title = Theme.make("TextLabel", {
		Size = UDim2.fromScale(0.94, 0.26),
		Position = UDim2.fromScale(0.03, 0.01),
		BackgroundTransparency = 1,
		FontFace = Theme.big,
		TextScaled = true,
		RichText = true,
		Text = '<font color="#FF5A4D">DODGE</font><font color="#12C8C0">BLITZ</font>',
		TextColor3 = Theme.paper,
		Parent = gui,
	})
	Theme.stroke(title, Theme.paper, 4, true)
	local word = Theme.make("TextLabel", {
		Size = UDim2.fromScale(0.92, 0.42),
		Position = UDim2.fromScale(0.5, 0.51),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		FontFace = Theme.big,
		TextScaled = true,
		TextColor3 = Theme.gold,
		Text = "GAME ON!",
		Rotation = -3,
		Parent = gui,
	})
	local status = Theme.make("TextLabel", {
		Size = UDim2.fromScale(0.94, 0.16),
		Position = UDim2.fromScale(0.03, 0.8),
		BackgroundTransparency = 1,
		FontFace = Theme.marker,
		TextScaled = true,
		TextColor3 = Theme.paper,
		Text = "FIRST TO SIX",
		Parent = gui,
	})
	return word, status
end

function Rooftop.build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Rooftop"
	folder.Parent = parent
	local m = Mesh.all({
		floor = floor,
		mural = mural,
		wall = wallBody,
		tower = tower,
		ball = function()
			return Rooftop.ballMesh(Theme.coral, Theme.paper, Theme.ink, 4)
		end,
		coverA = function()
			return cover(rgb(236, 82, 74), rgb(120, 40, 66))
		end,
		coverB = function()
			return cover(rgb(18, 178, 174), rgb(10, 82, 104))
		end,
		fenceSide = function()
			return fenceFrame(Court.HalfX * 2 + 2, 12)
		end,
		fenceEnd = function()
			return fenceFrame(Court.HalfZ * 2 + 2, 16)
		end,
		tank = Rooftop.tankMesh,
		ac = Rooftop.acMesh,
		speaker = Rooftop.speakerMesh,
		billboard = billboardFrame,
	})
	Rooftop.meshes = m
	local id = CFrame.identity
	for _, name in { "floor", "mural", "wall" } do
		if m[name] then
			local p = Mesh.place(m[name], id, folder)
			p.CastShadow = name == "wall"
		end
	end
	-- lamps above the mural wash it with warm light, since the sun sits behind it
	for _, z in { -24, 0, 24 } do
		local lamp = Theme.make("Part", {
			Name = "Wash",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			Transparency = 1,
			Size = V3(1, 1, 1),
			CFrame = CFrame.lookAt(V3(38, 14, z), V3(62, 9, z)),
			Parent = folder,
		})
		Theme.make("SpotLight", {
			Brightness = 2.4,
			Range = 44,
			Angle = 80,
			Color = rgb(255, 224, 184),
			Face = Enum.NormalId.Front,
			Parent = lamp,
		})
	end
	for _, k in Court.Covers do
		local t = if k.x < 0 then m.coverA else m.coverB
		if t then
			Mesh.place(t, CFrame.new(k.x, 0, k.z) * CFrame.Angles(0, math.rad(k.yaw), 0), folder)
		end
	end
	for side = -1, 1, 2 do
		Rooftop.fence(folder, m.fenceSide, CFrame.new(0, 0, side * (Court.HalfZ + 1)), Court.HalfX * 2 + 2, 12)
	end
	Rooftop.fence(
		folder,
		m.fenceEnd,
		CFrame.new(-Court.HalfX - 1, 0, 0) * CFrame.Angles(0, PI / 2, 0),
		Court.HalfZ * 2 + 2,
		16
	)
	local foot = CFrame.new(80, -9, 100) * CFrame.Angles(0, -0.86, 0)
	if m.tower then
		Mesh.place(m.tower, foot, folder)
		local word, status = boardFace(folder, foot)
		local ball: BasePart? = nil
		if m.ball then
			ball = Mesh.place(m.ball, foot * CFrame.new(0, 80, 0), folder, 12)
		end
		Rooftop.board = { word = word, status = status, ball = ball }
	end
	if m.tank then
		Mesh.place(m.tank, CFrame.new(80, 0, -56) * CFrame.Angles(0, 2, 0), folder, 0.95)
		Mesh.place(m.tank, CFrame.new(-82, 0, -58) * CFrame.Angles(0, 1, 0), folder, 1)
	end
	if m.ac then
		for i, s in { { 70, 46, 0 }, { 70, -45, 1 }, { -68, 50, 2 }, { -70, 20, 3 }, { -70, -18, 1 }, { -68, -46, 0 } } do
			Mesh.place(m.ac, CFrame.new(s[1], 0, s[2]) * CFrame.Angles(0, s[3] * PI / 2 + i * 0.05, 0), folder)
		end
	end
	if m.speaker then
		for _, z in { -36, 36 } do
			local p = Mesh.place(
				m.speaker,
				CFrame.new(57.4, 0, z) * CFrame.Angles(0, if z > 0 then PI / 2 + 0.5 else PI / 2 - 0.5, 0),
				folder,
				0.95
			)
			table.insert(Rooftop.speakers, p)
		end
	end
	if m.billboard then
		local cf = CFrame.new(18, 0, -72) * CFrame.Angles(0, PI + 0.12, 0)
		Mesh.place(m.billboard, cf, folder)
		local back = lettering(
			folder,
			cf * CFrame.new(6.5, 28.5, 1.7) * CFrame.Angles(0, PI, 0.05),
			V2(28, 9),
			Enum.NormalId.Front,
			"GAME ON",
			Theme.paper,
			"big",
			0.6
		)
		Theme.stroke(back, Theme.ink, 7, true)
		local sub = lettering(
			folder,
			cf * CFrame.new(6.5, 21, 1.7) * CFrame.Angles(0, PI, 0.05),
			V2(24, 5),
			Enum.NormalId.Front,
			"court is open",
			Theme.gold,
			"marker",
			0.6
		)
		Theme.stroke(sub, Theme.ink, 4, true)
		local t = lettering(
			folder,
			cf * CFrame.new(9.5, 28.5, -0.7),
			V2(23, 9),
			Enum.NormalId.Front,
			"CATCH IT.",
			Theme.paper,
			"big",
			0.6
		)
		Theme.stroke(t, Theme.ink, 7, true)
		local u = lettering(
			folder,
			cf * CFrame.new(9.5, 21.5, -0.7) * CFrame.Angles(0, 0, -0.05),
			V2(24, 5),
			Enum.NormalId.Front,
			"throw it back harder",
			Theme.gold,
			"marker",
			0.6
		)
		Theme.stroke(u, Theme.ink, 5, true)
	end
	-- big words on the floor, read while facing the other team
	local a = lettering(
		folder,
		CFrame.new(-32.5, 0.42, 0) * CFrame.Angles(0, PI, 0),
		V2(10, 36),
		Enum.NormalId.Top,
		"BLITZ",
		rgb(255, 236, 214),
		"big",
		1
	)
	a.TextTransparency = 0.12
	local b = lettering(
		folder,
		CFrame.new(32.5, 0.42, 0),
		V2(10, 36),
		Enum.NormalId.Top,
		"DODGE",
		rgb(214, 250, 240),
		"big",
		1
	)
	b.TextTransparency = 0.12
end

-- The feud, painted across the top of the mural where the whole court can read it.
local paint: { part: Part, row: Frame }? = nil
function Rooftop.feud(fd: any, beaten: { [string]: number }?)
	if not paint then
		local p = Theme.make("Part", {
			Name = "FeudPaint",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Transparency = 1,
			Size = V3(46, 7, 0.05),
			CFrame = CFrame.lookAt(V3(62, 20, 0), V3(0, 20, 0)),
			Parent = workspace,
		})
		local gui = Theme.make("SurfaceGui", {
			Face = Enum.NormalId.Front,
			SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
			PixelsPerStud = 20,
			LightInfluence = 0.55,
			Parent = p,
		})
		local row = Theme.make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Rotation = -1.5,
			Parent = gui,
		})
		paint = { part = p, row = row }
	end
	local row = (paint :: any).row :: Frame
	row:ClearAllChildren()
	local text: string? = nil
	if fd then
		text = `YOU {fd.me}  -  {fd.them} {tostring(fd.name):upper()}`
	else
		local n, last = 0, ""
		for name in beaten or {} do
			n += 1
			last = name:upper()
		end
		if n == 1 then
			text = "SETTLED: " .. last
		elseif n > 1 then
			text = `{n} RIVALS SETTLED`
		end
	end
	if not text then
		return
	end
	local strip = Theme.panel(row, Theme.brush(Theme.ink, 9), UDim2.fromScale(1, 1))
	Theme.make("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.86, 0.72),
		FontFace = Theme.marker,
		TextScaled = true,
		TextColor3 = if fd and fd.me >= fd.them then Theme.gold else Theme.paper,
		Text = text,
		Parent = strip,
	})
end

return Rooftop
