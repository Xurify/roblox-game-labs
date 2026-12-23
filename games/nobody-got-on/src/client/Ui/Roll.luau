--!strict
--[[ Roll: the destination roll: black cloth with cream letters, it winds.
  local roll = Roll.new(parent, tall, wide?)   a Frame that fills its parent, tall and wide = its pixels
  roll.wind(words, seconds?)                   runs through the list and stops at the last one
  Roll.sign(bus: Model?) -> roll?              the big board over the windscreen, built the first time it is asked for ]]
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)

local Roll = {}
export type Roll = { frame: Frame, wind: (words: { string }, seconds: number?) -> (), stop: () -> () }

function Roll.new(parent: Instance, tall: number, wide: number?): Roll
	local frame = Instance.new("Frame")
	frame.Name = "Roll"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Look.BLACK
	frame.BorderSizePixel = 0
	frame.ClipsDescendants = true
	frame.Parent = parent
	local strip = Instance.new("Frame")
	strip.Name = "Strip"
	strip.BackgroundTransparency = 1
	strip.Size = UDim2.fromScale(1, 1)
	strip.Parent = frame
	local cloth = Instance.new("ImageLabel")
	cloth.Name = "Cloth"
	cloth.Size = UDim2.fromScale(1, 1)
	cloth.ZIndex = 5
	Goods.show(cloth, "blind")
	cloth.Parent = frame
	local turn = 0
	local long_ = wide or 1000
	local function wind(words: { string }, seconds: number?)
		turn += 1
		local mine = turn
		for _, c in strip:GetChildren() do
			c:Destroy()
		end
		for i, w in words do
			local l = Instance.new("TextLabel")
			l.Name = "Name"
			l.BackgroundTransparency = 1
			l.AnchorPoint = Vector2.new(0.5, 0.5)
			l.Position = UDim2.fromScale(0.5, i - 0.49)
			l.Size = UDim2.fromOffset(#w * 60 + 40, 130)
			-- as big as the cloth allows. Letters end at 100, so they are made bigger afterwards
			Move.scale(l, math.min(tall * 0.94 / 100, long_ * 0.88 / (#w * 38)))
			l.TextSize = 100
			l.FontFace = Look.BIG
			l.TextColor3 = Color3.fromHex("FFE7AE")
			-- the lamp behind the cloth shines through the letters
			local glow = Instance.new("UIStroke")
			glow.Color = Color3.fromHex("FF9A3C")
			glow.Thickness = 5
			glow.Transparency = 0.82
			glow.Parent = l
			l.Text = w
			l.Parent = strip
			-- a seam between two names
			local s = Instance.new("Frame")
			s.Name = "Seam"
			s.BorderSizePixel = 0
			s.BackgroundColor3 = Color3.fromHex("4A3F52")
			s.Size = UDim2.new(1, 0, 0, 2)
			s.Position = UDim2.fromScale(0, i)
			s.Parent = strip
		end
		local n = #words - 1
		if n <= 0 then
			strip.Position = UDim2.fromScale(0, 0)
			return
		end
		local long = seconds or n * 0.5
		local t = 0
		local heard = 0
		Move.run(function(dt)
			if turn ~= mine or not frame.Parent then
				return false
			end
			t += dt
			local k = math.min(1, t / long)
			-- starts with a jerk, runs, slows down, goes a little too far and comes back
			local e = if k < 0.86
				then (1 - (1 - k / 0.86) ^ 2.2) * 1.035
				else 1.035 - 0.035 * math.sin((k - 0.86) / 0.14 * math.pi / 2)
			local y = e * n
			strip.Position = UDim2.fromScale(0, -y)
			if math.floor(y) > heard then
				heard = math.floor(y)
				Move.sound("ui_roll", 0.6)
			end
			if k >= 1 then
				strip.Position = UDim2.fromScale(0, -n)
				Move.sound("ui_rolled")
				return false
			end
			return true
		end)
	end
	return {
		frame = frame,
		wind = wind,
		stop = function()
			turn += 1
		end,
	}
end

-- the case of the roll: painted wood with a brass frame and the two knobs that wind it
local TALL, WIDE = 2.5, 10.4
local function bulbs(): { Vector3 }
	local list = {}
	local w, h = WIDE / 2 + 0.49, TALL / 2 + 0.45
	for i = 0, 13 do
		for _, s in { -1, 1 } do
			table.insert(list, Vector3.new((i / 13 * 2 - 1) * w, s * h, -0.52))
		end
	end
	for i = 1, 3 do
		for _, s in { -1, 1 } do
			table.insert(list, Vector3.new(s * w, (i / 4 * 2 - 1) * h, -0.52))
		end
	end
	return list
end
local function case(): MeshPart?
	local b = Mesh.new()
	local v3, v2, cf = Vector3.new, Vector2.new, CFrame.new
	local teal, brass, wood = Color3.fromRGB(28, 110, 116), Color3.fromRGB(222, 168, 78), Color3.fromRGB(122, 68, 40)
	b:box(v3(WIDE + 1.62, TALL + 1.5, 0.95), 0.3, cf(), teal)
	b:box(v3(WIDE + 0.42, TALL + 0.36, 0.2), 0.06, cf(0, 0, -0.44), wood)
	for _, at in bulbs() do
		b:lathe(
			{ v2(0, 0.02), v2(0.15, 0.02), v2(0.19, 0.06), v2(0.15, 0.1), v2(0, 0.1) },
			12,
			cf(at + v3(0, 0, 0.09)) * CFrame.Angles(-math.pi / 2, 0, 0),
			brass
		)
	end
	local w, h = WIDE / 2 + 0.06, TALL / 2 + 0.06
	local round = { v3(-w, -h, -0.55), v3(w, -h, -0.55), v3(w, h, -0.55), v3(-w, h, -0.55) }
	for i = 1, 4 do
		b:tube({ round[i], round[i % 4 + 1] }, 0.075, 8, brass)
		b:blob(v3(0.24, 0.24, 0.24), 2, cf(round[i]), brass)
	end
	for _, s in { -1, 1 } do
		b:lathe(
			{ v2(0, -0.1), v2(0.2, -0.1), v2(0.2, 0.12), v2(0.42, 0.16), v2(0.46, 0.3), v2(0.4, 0.42), v2(0, 0.46) },
			18,
			cf(s * (WIDE / 2 + 0.79), 0, 0) * CFrame.Angles(0, 0, -s * math.pi / 2),
			brass
		)
	end
	b:shade({ low = 0.84, high = 1.08, under = 0.25, grain = 0.04 })
	return b:build({ smooth = 45, name = "Board", material = Enum.Material.SmoothPlastic, reflectance = 0.04 })
end

-- small warm bulbs around it. Every second one is a part of its own, so that they can take turns
local function lamps(odd: boolean): MeshPart?
	local b = Mesh.new()
	for i, at in bulbs() do
		if (i % 4 < 2) == odd then
			b:blob(Vector3.new(0.23, 0.23, 0.27), 3, CFrame.new(at - Vector3.new(0, 0, 0.07)), Color3.new(1, 1, 1))
		end
	end
	return b:build({ smooth = 60, name = "Bulbs", material = Enum.Material.Neon, color = Color3.fromHex("FFF1C9") })
end

Roll.shapes = { case = case, lamps = lamps } -- for the preview without the game

local made: { [Instance]: Roll } = {}
function Roll.sign(bus: Instance?): Roll?
	local world = bus or workspace:FindFirstChild("World")
	local sign = world and world:FindFirstChild("Sign", true)
	if not sign or not sign:IsA("BasePart") then
		return nil
	end
	if made[sign] then
		return made[sign]
	end
	-- the small box of the first bus with its moon stays inside the big one
	local at = sign.CFrame * CFrame.new(0, 1.2, -0.2)
	local moon = sign.Parent and sign.Parent:FindFirstChild("Moon")
	if moon and moon:IsA("BasePart") then
		moon.Transparency = 1
	end
	sign.Transparency = 1
	local face = Instance.new("Part")
	face.Name = "RollFace"
	face.Size = Vector3.new(WIDE, TALL, 0.06)
	face.CFrame = at * CFrame.new(0, 0, -0.56)
	face.Color = Look.BLACK
	face.Anchored, face.CanCollide, face.CanQuery, face.CanTouch, face.CastShadow = true, false, false, false, false
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Roll"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(1040, math.floor(1040 * TALL / WIDE))
	gui.LightInfluence = 0
	gui.Brightness = 1.12
	gui.MaxDistance = 300
	gui.Parent = face
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows = Color3.fromHex("FFC87A"), 11, 1.1, false
	lamp.Parent = face
	face.Parent = sign.Parent
	task.spawn(function()
		local function put(c: MeshPart?)
			if c then
				c.CFrame = at * CFrame.new((c:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
				c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch = true, false, false, false
				c.Parent = sign.Parent
			end
			return c
		end
		put(case())
		local a, b = put(lamps(true)), put(lamps(false))
		if a and b then
			a.CastShadow, b.CastShadow = false, false
			local warm, low = Color3.fromHex("FFF1C9"), Color3.fromHex("D9812A")
			-- they take turns, slowly. Nobody sees it from inside, so it stops there
			while a.Parent do
				local cam = workspace.CurrentCamera
				if cam and at:PointToObjectSpace(cam.CFrame.Position).Z < 0 and not Move.calm() then
					Move.to(a, 0.5, { Color = low }, Enum.EasingStyle.Sine)
					Move.to(b, 0.5, { Color = warm }, Enum.EasingStyle.Sine)
					a, b = b, a
				end
				task.wait(0.95)
			end
		end
	end)
	local roll = Roll.new(gui, gui.CanvasSize.Y, gui.CanvasSize.X)
	made[sign] = roll
	return roll
end

return Roll
