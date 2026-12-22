--!strict
-- The walk-out: your rival steps on court under a spotlight and the fight poster slams in underneath.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Client = script.Parent :: Instance
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Screen = require(Kit:WaitForChild("Screen", 10) :: ModuleScript) :: any
local Stage = require(Kit:WaitForChild("Stage", 10) :: ModuleScript) :: any
local Athlete = require(Client:WaitForChild("Athlete", 10) :: ModuleScript) :: any
local BallArt = require(Client:WaitForChild("BallArt", 10) :: ModuleScript) :: any
local Cam = require(Client:WaitForChild("Cam", 10) :: ModuleScript) :: any
local Images = require(Client:WaitForChild("Images", 10) :: ModuleScript) :: any
local Sound = require(Client:WaitForChild("Sound", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any

local Versus = { open = false, rival = "" }

local V3 = Vector3.new
local token = 0
local link: RBXScriptConnection? = nil
local props: { Instance } = {}

-- A waist-up picture of somebody on the roof, facing out of the poster.
function Versus.portrait(parent: Instance, id: string?, yaw: number?, tint: Color3?): ViewportFrame?
	local p = id and Athlete.byId[id]
	if not p or not p.parts.head then
		return nil
	end
	local view: any = nil
	Athlete.still(p, function()
		view = Stage.show(parent, p.folder, {
			yaw = 180 + (yaw or 0),
			pitch = 3,
			zoom = 1.9,
			ambient = Color3.fromRGB(150, 150, 170),
			tint = tint,
		})
	end)
	local cam = view.CurrentCamera
	if cam then
		cam.CFrame += V3(0, 1.0 * (p.big or 1), 0)
	end
	return view
end

-- Three boxes per side, one filled for each round won.
function Versus.pips(parent: Instance, n: number, color: Color3): Frame
	local row = Theme.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(132, 30), Parent = parent })
	for i = 1, 3 do
		local on = i <= n
		local box = Theme.make("Frame", {
			BackgroundColor3 = if on then color else Theme.paperDark,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(i * 42 - 22, 15),
			Size = UDim2.fromOffset(34, 22),
			Rotation = -10,
			Parent = row,
		})
		Theme.make("UICorner", { CornerRadius = UDim.new(0, 4), Parent = box })
		Theme.stroke(box, Theme.ink, 3, false)
	end
	return row
end

local function clear()
	if link then
		link:Disconnect()
		link = nil
	end
	for _, o in props do
		o:Destroy()
	end
	Athlete.solo = nil
	for _, p in Athlete.byId do
		if p.shield then
			p.shield.LocalTransparencyModifier = 0
		end
	end
	table.clear(props)
	BallArt.hide(false)
end

function Versus.close()
	token += 1
	clear()
	if Versus.open then
		Versus.open = false
		if Cam.owner == "menu" then
			Cam.owner = "play"
		end
	end
end

local function spotlight(id: string, seconds: number)
	local foot = Theme.make("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = V3(1, 1, 1),
		Parent = workspace,
	})
	local top = Theme.make("Attachment", { Position = V3(0, 34, 0), Parent = foot })
	local low = Theme.make("Attachment", { Position = V3(0, -3, 0), Parent = foot })
	-- five thin cones inside each other, so the light has no edge against the wall
	for i = 1, 5 do
		Theme.make("Beam", {
			Attachment0 = top,
			Attachment1 = low,
			Width0 = 0.6 + i * 0.5,
			Width1 = 3 + i * 2,
			FaceCamera = true,
			LightEmission = 0.7,
			LightInfluence = 0,
			Color = ColorSequence.new(Color3.fromRGB(255, 240, 205)),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.9),
				NumberSequenceKeypoint.new(0.6, 0.955),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Parent = foot,
		})
	end
	local lamp = Theme.make("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = V3(1, 1, 1),
		Parent = workspace,
	})
	Theme.make("SpotLight", {
		Face = Enum.NormalId.Bottom,
		Angle = 44,
		Range = 44,
		Brightness = 2.2,
		Color = Color3.fromRGB(255, 236, 200),
		Shadows = true,
		Parent = lamp,
	})
	-- a soft light from the camera side, so a cap never hides the face
	local fill = Theme.make("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = V3(1, 1, 1),
		Parent = workspace,
	})
	Theme.make("PointLight", {
		Range = 15,
		Brightness = 0.55,
		Color = Color3.fromRGB(255, 226, 196),
		Parent = fill,
	})
	table.insert(props, fill)
	local dim = Theme.make("ColorCorrectionEffect", { Name = "WalkOut", Parent = Lighting })
	Motion.tween(dim, 0.3, { Brightness = -0.1, Contrast = 0.12, Saturation = -0.12 })
	table.insert(props, foot)
	table.insert(props, lamp)
	table.insert(props, dim)
	BallArt.hide(true)
	-- everybody but the rival waits out of sight during a walk-out
	Athlete.solo = id
	local began = os.clock()
	Motion.setFov(38, 0)
	local look: Vector3? = nil
	link = RunService.RenderStepped:Connect(function()
		local p = Athlete.byId[id]
		local torso = p and p.parts.torso
		if not torso or Cam.owner ~= "menu" then
			return
		end
		for _, q in Athlete.byId do
			if q.shield then
				q.shield.LocalTransparencyModifier = 1
			end
		end
		local at = torso.Position
		foot.CFrame = CFrame.new(at)
		lamp.CFrame = CFrame.new(at + V3(0, 26, 0))
		local t = os.clock() - began
		if not look then
			look = V3(if at.X > 0 then -1 else 1, 0, 0)
		end
		local ahead = look :: Vector3
		local side = ahead:Cross(V3(0, 1, 0))
		fill.CFrame = CFrame.new(at + ahead * 6.5 + side * 2.5 + V3(0, 2, 0))
		local far = 17 - math.min(t, seconds) * 0.8
		local eye = at + ahead * far + side * 3.6 + V3(0, -1.2, 0)
		-- the athlete stands high in the frame, clear of the poster band
		workspace.CurrentCamera.CFrame = CFrame.lookAt(eye, at + V3(0, -0.9, 0))
	end)
end

function Versus.show(d: any)
	Versus.close()
	token += 1
	local mine = token
	Versus.open = true
	Versus.rival = tostring(d.id or "")
	Athlete.rival = Versus.rival
	local seconds = tonumber(d.seconds) or 2.6
	Cam.owner = "menu"
	spotlight(Versus.rival, seconds)
	Sound.play("stab")
	task.delay(0.3, Sound.play, "ooh", { vol = 1 })
	Sound.faceOff(seconds + 7)
	local myId = "p" .. Players.LocalPlayer.UserId
	local char = Players.LocalPlayer.Character
	local mineIsB = char ~= nil and char:GetAttribute("Team") == "B"

	local layer = Screen.layer("Versus", 32)
	table.insert(props, layer)
	local band = Theme.make("Frame", {
		Name = "Band",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -34),
		Size = UDim2.fromOffset(1400, 290),
		Parent = layer,
	})
	Screen.autoScale(band, 0.62)
	local sides = {
		{
			name = "YOU",
			id = myId,
			n = tonumber(d.me) or 0,
			color = if mineIsB then Theme.teal else Theme.coral,
			x = 0.255,
			from = -900,
		},
		{
			name = tostring(d.name or "RIVAL"):upper(),
			id = Versus.rival,
			n = tonumber(d.them) or 0,
			color = if mineIsB then Theme.coral else Theme.teal,
			x = 0.745,
			from = 900,
		},
	}
	task.delay(0.42, function()
		if token ~= mine then
			return
		end
		Sound.play("whiff", { pitch = 0.8 })
		for i, s in sides do
			local left = i == 1
			local plate = Theme.panel(
				band,
				Theme.poster(s.color, 10 + i),
				UDim2.fromOffset(740, 220),
				UDim2.new(s.x, s.from, 0.62, 0)
			)
			plate.AnchorPoint = Vector2.new(0.5, 0.5)
			plate.Rotation = if left then -2.5 else -1.5
			local dots = Theme.make("ImageLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.fromScale(0.05, 0.08),
				Size = UDim2.fromScale(0.9, 0.84),
				ImageColor3 = Theme.ink,
				ImageTransparency = 0.86,
				Parent = plate,
			})
			Images.apply(dots, "dots")
			local face = Versus.portrait(plate, s.id, if left then 24 else -24)
			if face then
				face.AnchorPoint = Vector2.new(0.5, 1)
				face.Position = UDim2.new(if left then 0.2 else 0.8, 0, 1, -14)
				face.Size = UDim2.fromOffset(290, 290)
			end
			local size = math.clamp(math.floor(400 / math.max(#s.name, 1)), 34, 80)
			local align = if left then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
			local label = Theme.text(plate, "big", s.name, size, Theme.paper, {
				AnchorPoint = Vector2.new(if left then 1 else 0, 0.5),
				Position = UDim2.new(if left then 1 else 0, if left then -172 else 172, 0.36, 0),
				Size = UDim2.fromOffset(340, 100),
				TextXAlignment = align,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			Theme.stroke(label, Theme.ink, 5, true)
			local pips = Versus.pips(plate, s.n, Theme.gold)
			pips.AnchorPoint = Vector2.new(if left then 1 else 0, 0.5)
			pips.Position = UDim2.new(if left then 1 else 0, if left then -174 else 168, 0.72, 0)
			Motion.scaleOf(pips).Scale = 1.15
			Motion.spring(plate, { Position = UDim2.fromScale(s.x, 0.62) }, 4.4, 0.6)
		end
		task.delay(0.24, function()
			if token ~= mine then
				return
			end
			local star = Theme.make("ImageLabel", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.52),
				Size = UDim2.fromOffset(210, 210),
				ImageColor3 = Theme.gold,
				ZIndex = 5,
				Parent = band,
			})
			Images.apply(star, "star")
			local vs = Theme.text(
				star,
				"big",
				"VS",
				76,
				Theme.paper,
				{ Size = UDim2.fromScale(1, 0.98), ZIndex = 6, Rotation = -8 }
			)
			Theme.stroke(vs, Theme.ink, 5, true)
			Motion.enter(star, 2.6, 5, 0.42)
			Motion.shake(0.4)
			Sound.play("stamp", { pitch = 0.8 })
			local say = "FIRST TO THREE SETTLES IT"
			if sides[1].n == 2 and sides[2].n == 2 then
				say = "NEXT ONE SETTLES IT"
			elseif sides[1].n == 2 then
				say = "WIN THIS AND IT IS SETTLED"
			end
			local tall, style, size, per = 52, "marker", 30, 19
			if d.mode == "scramble" then
				-- a different game this time: say the rule where nobody can miss it
				say = `EVERYONE FOR THEMSELVES. FIRST TO {d.target or 18}`
				tall, style, size, per = 78, "big", 40, 29
			end
			local strip = Theme.panel(
				band,
				Theme.brush(Theme.ink, 5),
				UDim2.fromOffset(80, tall),
				UDim2.new(0.5, 0, 1.01, (52 - tall) // 2)
			)
			strip.AnchorPoint = Vector2.new(0.5, 0.5)
			strip.ZIndex = 8
			Motion.spring(strip, { Size = UDim2.fromOffset(#say * per + 60, tall) }, 5, 0.6)
			Theme.text(strip, style, say, size, Theme.gold, { Size = UDim2.fromScale(1, 1), ZIndex = 9 })
		end)
	end)
	task.delay(seconds - 0.2, function()
		if token == mine then
			Motion.tween(band, 0.18, { Position = UDim2.new(0.5, 0, 1, 460) })
		end
	end)
	task.delay(seconds, function()
		if token == mine then
			Versus.close()
		end
	end)
end

return Versus
