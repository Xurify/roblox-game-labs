--!strict
-- The garage is a hobby bench seen from the model's height: cutting mat, sprue frames, paint pots,
-- a desk lamp and the kit's own box lid. One set exists and moves to whichever pad you were given.
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Shapes = require(script.Parent.Shapes)
local Art = require(script.Parent.Parent.Art)

local Bench = {}
type B = Mesh.Builder

local at, rot, V = CFrame.new, CFrame.Angles, Vector3.new
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local V2 = Vector2.new
local INK = rgb(34, 34, 44)
local STEEL = rgb(150, 156, 172)

local function mat(): B
	local b = Mesh.new()
	b:box(V(112, 1, 88), 0.4, at(0, -0.44, 0), rgb(24, 92, 104))
	local line, bold = rgb(70, 150, 152), rgb(214, 226, 206)
	for i = -10, 10 do
		local w = if i % 5 == 0 then 0.34 else 0.14
		local c = if i % 5 == 0 then bold else line
		Shapes.slab(b, V(w, 0.04, 80), at(i * 5, 0.08, 0), c)
	end
	for i = -8, 8 do
		local w = if i % 4 == 0 then 0.34 else 0.14
		local c = if i % 4 == 0 then bold else line
		Shapes.slab(b, V(100, 0.04, w), at(0, 0.09, i * 5), c)
	end
	-- ruler ticks along the front and back edges
	for i = 0, 100 do
		local long = if i % 10 == 0 then 2.4 elseif i % 5 == 0 then 1.7 else 1
		for s = -1, 1, 2 do
			Shapes.slab(b, V(0.14, 0.04, long), at(-50 + i, 0.08, s * (42.6 - long / 2)), bold)
		end
	end
	return b
end

local function planks(): B
	local b = Mesh.new()
	local tones = { rgb(150, 88, 58), rgb(134, 76, 52), rgb(164, 98, 62), rgb(142, 82, 60) }
	for i = -9, 9 do
		local len = 420 - math.abs(i) * 9
		b:box(V(23.4, 3, len), 0.5, at(i * 24, -2.5, 0), tones[(i * 7) % 4 + 1])
		-- grain
		for k = -2, 2 do
			Shapes.slab(
				b,
				V(0.5, 0.05, len * (0.3 + ((i * 13 + k * 7) % 5) * 0.1)),
				at(i * 24 + k * 4.2, -0.97, ((i * 31 + k * 17) % 60) - 30),
				tones[(i * 7 + 1) % 4 + 1]:Lerp(Color3.new(0.2, 0.08, 0.08), 0.35)
			)
		end
	end
	return b
end

-- An upright runner frame with parts still on it. The body is white so each copy takes a plastic colour.
local function sprue(seed: number): B
	local b = Mesh.new()
	local W, H, r = 46, 34, 0.9
	local white = Color3.new(1, 1, 1)
	local function rod(a: Vector3, c: Vector3)
		b:tube({ a, c }, r, 8, white)
	end
	rod(V(-W / 2, 1, 0), V(-W / 2, H, 0))
	rod(V(W / 2, 1, 0), V(W / 2, H, 0))
	rod(V(-W / 2, 1, 0), V(W / 2, 1, 0))
	rod(V(-W / 2, H, 0), V(W / 2, H, 0))
	rod(V(-W / 2, H * 0.52, 0), V(W / 2, H * 0.52, 0))
	rod(V(-W * 0.14, 1, 0), V(-W * 0.14, H, 0))
	local rng = Random.new(seed)
	local shade = Color3.new(0.9, 0.9, 0.9)
	for row = 0, 1 do
		for col = 0, 3 do
			local x = -W / 2 + 6 + col * 11.4
			local y = H * (if row == 0 then 0.27 else 0.76)
			local kind = rng:NextInteger(1, 5)
			local cf = at(x, y, 0)
			if kind == 1 then
				b:box(V(7, 9, 3.4), 0.8, cf, shade)
				Shapes.slab(b, V(4, 1, 3.8), cf * at(0, 2, 0), white)
				Shapes.slab(b, V(4, 1, 3.8), cf * at(0, -0.4, 0), white)
			elseif kind == 2 then
				b:tube({ cf * V(0, -5, 0), cf * V(0, 5, 0) }, 1.5, 10, shade)
				b:tube({ cf * V(0, 1.4, 0), cf * V(0, 3.4, 0) }, 2.3, 10, white)
			elseif kind == 3 then
				b:add(Shapes.gear(10), cf * CFrame.new(), nil)
			elseif kind == 4 then
				b:box(V(5, 5, 4), 1, cf * at(0, 2.6, 0), shade)
				b:box(V(3.6, 6, 3), 0.7, cf * at(0, -3, 0), white)
			else
				b:box(V(8, 5, 3), 1.2, cf * rot(0, 0, 0.5), shade)
				b:box(V(3, 3, 4), 0.6, cf, white)
			end
			-- the little gates you snip
			for s = -1, 1, 2 do
				b:tube({
					cf * V(0, s * 4, 0),
					V(x, if s > 0 then (if row == 0 then H * 0.52 else H) else (if row == 0 then 1 else H * 0.52), 0),
				}, 0.4, 6, white)
			end
		end
	end
	return b
end

local function pot(): B
	local b = Mesh.new()
	b:lathe(
		{ V2(0, 0), V2(6, 0), V2(6.6, 0.8), V2(6.6, 8.4), V2(5.6, 9.6), V2(5.6, 10.4), V2(0, 10.4) },
		20,
		nil,
		rgb(226, 226, 236)
	)
	b:lathe({ V2(6.75, 1.8), V2(6.8, 1.8), V2(6.8, 7.4), V2(6.7, 7.4) }, 20, nil, rgb(244, 236, 216))
	return b
end
local function lid(): B
	local b = Mesh.new()
	local white = Color3.new(1, 1, 1)
	b:lathe({ V2(0, 0), V2(6.3, 0), V2(6.3, 3.2), V2(5.6, 4), V2(0, 4) }, 20, nil, white)
	for i = 0, 19 do
		Shapes.slab(b, V(0.7, 2.6, 0.5), rot(0, i * math.pi / 10, 0) * at(0, 1.7, 6.4), Color3.new(0.82, 0.82, 0.82))
	end
	return b
end

local function brush(): B
	local b = Mesh.new()
	b:lathe({ V2(0, 0), V2(0.5, 0.4), V2(1.2, 10), V2(1.5, 24), V2(1, 30) }, 10, nil, Art.Red)
	b:lathe({ V2(1, 30), V2(1.4, 31), V2(1.4, 36), V2(1.2, 36.4) }, 10, nil, STEEL)
	b:lathe({ V2(1.2, 36.4), V2(1.9, 39), V2(1.2, 42.6), V2(0.1, 45) }, 10, nil, Art.Yellow)
	return b
end

local function lamp(): B
	local b = Mesh.new()
	local red = rgb(222, 62, 48)
	b:lathe({ V2(0, 0), V2(12, 0), V2(12, 2), V2(9, 3.6), V2(2, 4.4), V2(0, 4.4) }, 24, nil, red)
	b:tube({ V(0, 4, 0), V(-10, 36, 0) }, 0.9, 10, STEEL)
	b:tube({ V(1.8, 4, 0), V(-8.2, 36, 0) }, 0.4, 8, INK)
	b:tube({ V(-10, 36, 0), V(18, 62, 0) }, 0.9, 10, STEEL)
	b:tube({ V(-9, 34, 0), V(18, 59.6, 0) }, 0.4, 8, INK)
	b:tube({ V(-10, 36, -2.2), V(-10, 36, 2.2) }, 2.4, 12, red)
	b:tube({ V(18, 62, -2), V(18, 62, 2) }, 2, 12, red)
	local head = CFrame.lookAlong(V(18, 61, 0), V(0.72, -0.7, 0)) * rot(-math.pi / 2, 0, 0)
	b:lathe({ V2(0, -3), V2(3, -2.6), V2(4, 3), V2(11, 12), V2(11.4, 13), V2(10.4, 12.6), V2(0.4, 6) }, 24, head, red)
	return b
end
local LAMP_HEAD = V(18, 61, 0) + V(0.72, -0.7, 0).Unit * 9

local function nippers(): B
	local b = Mesh.new()
	for s = -1, 1, 2 do
		b:tube(
			Mesh.curve({ V(s * 1.4, 1.6, 0), V(s * 6, 1.6, 9), V(s * 6.4, 1.6, 20), V(s * 4.4, 1.6, 32) }, 6),
			1.5,
			10,
			Art.Blue
		)
		b:box(V(2.6, 2, 10), 0.5, at(s * 1.2, 1.6, -5) * rot(0, s * 0.12, 0), STEEL)
	end
	b:tube({ V(0, 0.2, 0), V(0, 3.2, 0) }, 2.6, 14, rgb(96, 100, 116))
	return b
end

local function boxLid(): B
	local b = Mesh.new()
	b:box(V(84, 52, 10), 0.5, nil, rgb(232, 222, 200))
	b:box(V(82, 50, 0.6), 0.1, at(0, 0, 5), INK)
	return b
end

local set: Model? = nil
local home = at(130, 2, 2400)

local function bake(b: B): MeshPart?
	b:shade({ low = 0.75, high = 1.05, grain = 0.03 })
	return b:build({ smooth = 30 })
end

local function assemble(root: Instance)
	local T = Mesh.all({
		mat = function()
			return bake(mat())
		end,
		planks = function()
			return bake(planks())
		end,
		sprue1 = function()
			return bake(sprue(3))
		end,
		sprue2 = function()
			return bake(sprue(11))
		end,
		pot = function()
			return bake(pot())
		end,
		lid = function()
			return bake(lid())
		end,
		brush = function()
			return bake(brush())
		end,
		lamp = function()
			return bake(lamp())
		end,
		nippers = function()
			return bake(nippers())
		end,
		box = function()
			return bake(boxLid())
		end,
	})
	local m = Instance.new("Model")
	m.Name = "Bench"
	local base = Instance.new("Part")
	base.Size = Vector3.one
	base.Transparency = 1
	base.Anchored = true
	base.CanCollide, base.CanQuery, base.CanTouch = false, false, false
	base.Parent = m
	m.PrimaryPart = base
	local function put(name: string, cf: CFrame, k: number?, tint: Color3?): MeshPart?
		local t = T[name]
		if not t then
			return nil
		end
		local p = Mesh.place(t, cf, m, k)
		if tint then
			p.Color = tint
		end
		return p
	end
	put("mat", at(0, 0, 0))
	put("planks", at(0, 0, 0))
	-- The camera starts behind +Z looking to -Z, so the set piece stands there.
	local hero = put("box", at(-34, 25, -96) * rot(-0.1, 0.3, 0))
	put("sprue1", at(36, 0, -74) * rot(-0.12, -0.35, 0), 1.25, Art.Yellow)
	put("sprue2", at(78, 0, -40) * rot(-0.1, -1, 0), 1.2, Art.Red)
	put("sprue2", at(-92, 0, -20) * rot(-0.1, 1.2, 0), 1.2, Art.Blue)
	put("sprue1", at(-60, 0, 84) * rot(-0.12, math.pi - 0.5, 0), 1.25, rgb(238, 230, 214))
	put("sprue2", at(40, 0, 96) * rot(-0.12, math.pi + 0.3, 0), 1.3, Art.Yellow)
	for i, p in
		{
			{ 62, -22, 1, Art.Red },
			{ 74, -8, 1.1, Art.Blue },
			{ 64, 6, 0.9, Art.Yellow },
			{ -66, -52, 1.2, rgb(66, 190, 170) },
			{ -80, -46, 1, Art.Red },
			{ -74, 34, 1.1, Art.Yellow },
			{ 70, 62, 1.2, Art.Blue },
		} :: { { any } }
	do
		local cf = at(p[1], -0.9, p[2]) * rot(0, i, 0)
		put("pot", cf, p[3])
		put("lid", cf * at(0, 10.2 * p[3], 0), p[3], p[4])
	end
	put("brush", at(-52, 1, -44) * rot(0, 0.5, 0) * rot(0, 0, -1.48), 1)
	put("nippers", at(66, -0.9, 30) * rot(0, 0.7, 0), 1)
	put("lamp", at(-62, -0.9, -14) * rot(0, -0.15, 0), 1)
	local glow = Instance.new("Part")
	glow.Name = "LampGlow"
	glow.Shape = Enum.PartType.Ball
	glow.Size = V(6, 6, 6)
	glow.Material = Enum.Material.Neon
	glow.Color = rgb(255, 232, 186)
	glow.Anchored = true
	glow.CanCollide, glow.CanQuery, glow.CanTouch, glow.CastShadow = false, false, false, false
	glow.CFrame = CFrame.lookAt((at(-62, -0.9, -14) * rot(0, -0.15, 0)) * LAMP_HEAD, V(0, 6, 0))
	glow.Parent = m
	local s = Instance.new("SpotLight")
	s.Angle = 74
	s.Range = 60
	s.Brightness = 5
	s.Color = rgb(255, 226, 178)
	s.Shadows = false
	s.Parent = glow
	if hero then
		Bench.poster(hero)
	end
	m.Parent = root
	m:PivotTo(home)
	set = m
end

-- The lid art: the same diagonal bands and lettering as the cards in the interface.
function Bench.poster(p: MeshPart)
	local face = Instance.new("Part")
	face.Name = "LidArt"
	face.Size = V(80, 48, 0.2)
	face.Anchored = true
	face.CanCollide, face.CanQuery, face.CanTouch = false, false, false
	face.CastShadow = false
	face.CFrame = p.CFrame * at(0, 0, 5.6)
	face.Color = Art.Blue
	face.Parent = p.Parent
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 12
	g.LightInfluence = 0.75
	g.Parent = face
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BorderSizePixel = 0
	bg.BackgroundColor3 = Color3.new(1, 1, 1)
	bg.Parent = g
	local grad = Instance.new("UIGradient")
	local function key(t: number, c: Color3): ColorSequenceKeypoint
		return ColorSequenceKeypoint.new(t, c)
	end
	grad.Color = ColorSequence.new({
		key(0, rgb(150, 28, 26)),
		key(0.24, rgb(150, 28, 26)),
		key(0.245, Art.Red),
		key(0.55, Art.Red),
		key(0.555, Art.Yellow),
		key(0.6, Art.Yellow),
		key(0.605, Art.White),
		key(0.63, Art.White),
		key(0.635, Art.Blue),
		key(1, Art.Blue),
	})
	grad.Rotation = 118
	grad.Parent = bg
	for i, word in { "SCRAP", "TITANS" } do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Text = word
		t.FontFace = Art.DisplayItalic
		t.TextScaled = true
		t.TextColor3 = if i == 1 then Art.Yellow else Art.White
		t.Size = UDim2.new(0.86, 0, 0, 170)
		t.Position = UDim2.new(0.07, 0, 0, 40 + (i - 1) * 165)
		t.Rotation = -4
		t.Parent = bg
		local st = Instance.new("UIStroke")
		st.Thickness = 16
		st.Color = INK
		st.LineJoinMode = Enum.LineJoinMode.Round
		st.Parent = t
	end
end

local benchRoot: Instance? = nil
local building = false

function Bench.moveTo(pos: Vector3)
	home = at(pos)
	if set then
		set:PivotTo(home)
	elseif benchRoot and not building then
		building = true
		task.spawn(assemble, benchRoot)
	end
end

function Bench.start(root: Instance)
	benchRoot = root
end

return Bench
