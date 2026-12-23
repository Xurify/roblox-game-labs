--!strict
-- The locker room under the roof: a real little set with its own lamps, parked far below the city. The menu
-- camera stands in it, so every page has your athlete, lit like a poster shoot, beside the paper.
local RunService = game:GetService("RunService")
local Client = script.Parent.Parent
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Mesh = require(Kit:WaitForChild("Mesh", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any
local Athlete = require(Client:WaitForChild("Athlete", 10) :: ModuleScript) :: any
local BallArt = require(Client:WaitForChild("BallArt", 10) :: ModuleScript) :: any
local Cam = require(Client:WaitForChild("Cam", 10) :: ModuleScript) :: any
local Images = require(Client:WaitForChild("Images", 10) :: ModuleScript) :: any
local Flat = require(script.Parent:WaitForChild("Flat", 10) :: ModuleScript) :: any

local rgb = Color3.fromRGB
local V2, V3 = Vector2.new, Vector3.new
local PI = math.pi

local ORIGIN = CFrame.new(0, -260, 0)
local STAND = V3(-4.7, 0.5, 0)
local WALL = -5.2

local Locker = {
	model = nil :: Folder?,
	me = "",
	outfit = nil :: Color3?,
	skin = nil :: Color3?,
	trail = nil :: Color3?,
}

local actor: any
local ball: any
local ballKey = ""
local streak: Trail?
local flag: SurfaceGui?
local dressed: Color3? = nil
local dressedOnce = false
local spinAt = -10
local link: RBXScriptConnection?
local clock = 0

local function lockers(): MeshPart?
	local b = Mesh.new()
	local doors = { Theme.coral, rgb(52, 54, 104), Theme.teal, rgb(74, 58, 122), Theme.gold, rgb(52, 54, 104) }
	b:box(V3(46, 0.7, 2.6), 0.08, CFrame.new(0, 0.35, WALL + 0.9), rgb(40, 36, 74))
	for i = 0, 11 do
		local x = -19.5 + i * 3.4
		local c = doors[i % #doors + 1]
		b:box(V3(3.36, 9.4, 1.9), 0.1, CFrame.new(x, 5.4, WALL + 0.7), rgb(38, 34, 70))
		b:box(V3(2.96, 8.9, 0.2), 0.08, CFrame.new(x, 5.4, WALL + 1.72), c)
		b:box(V3(2.3, 5, 0.1), 0.05, CFrame.new(x, 4.4, WALL + 1.82), c:Lerp(Theme.ink, 0.14))
		for v = 0, 4 do
			b:box(V3(1.7, 0.13, 0.12), 0.04, CFrame.new(x, 7.7 + v * 0.34, WALL + 1.84), Theme.ink)
		end
		b:box(V3(0.18, 0.9, 0.28), 0.05, CFrame.new(x + 1.12, 5.2, WALL + 1.95), Theme.paperDark)
	end
	-- a shelf of balls and bags along the top
	for i = 0, 8 do
		local x = -18 + i * 4.3
		if i % 3 == 1 then
			b:tube({ V3(x - 1.2, 10.75, WALL + 0.8), V3(x + 1.2, 10.75, WALL + 0.8) }, 0.62, 12, Theme.tealDark)
			b:box(V3(0.24, 1.36, 1.36), 0.1, CFrame.new(x - 0.5, 10.75, WALL + 0.8), Theme.paper)
			b:box(V3(0.24, 1.36, 1.36), 0.1, CFrame.new(x + 0.5, 10.75, WALL + 0.8), Theme.paper)
		else
			b:blob(
				V3(1.3, 1.3, 1.3),
				2,
				CFrame.new(x, 10.75, WALL + 0.8),
				if i % 2 == 0 then Theme.gold else Theme.coral
			)
		end
	end
	b:shade({ low = 0.6, tint = Theme.violet, grain = 0.02 })
	return b:build({ smooth = 24, name = "Lockers" })
end

local function floor(): MeshPart?
	local b = Mesh.new()
	local f = Flat.new(b)
	for i = -13, 13 do
		for j = -4, 8 do
			local dark = (i + j) % 2 == 0
			local c = if dark then rgb(58, 46, 96) else rgb(92, 70, 128)
			f:rect(i * 2 - 1, j * 2 - 1, i * 2 + 0.96, j * 2 + 0.96, c)
		end
	end
	f:layer(2)
	f:line(V2(-26, 3.4), V2(26, 3.4), 0.5, Theme.coral)
	f:line(V2(-26, 4.2), V2(26, 4.2), 0.5, Theme.teal)
	return b:build({ name = "Floor" })
end

local function stand(): MeshPart?
	local b = Mesh.new()
	b:lathe(
		{ V2(0, 0), V2(3.1, 0), V2(3.2, 0.12), V2(3.2, 0.32), V2(3, 0.46), V2(2.7, 0.5), V2(0, 0.5) },
		48,
		nil,
		{ Theme.ink, Theme.ink, Theme.ink, Theme.gold, Theme.gold, Theme.ink, Theme.ink }
	)
	local f = Flat.new(b, CFrame.new(0, 0.52, 0))
	f:disc(0, 0, 2.6, Theme.coral, 40)
	f:layer()
	f:burst(0, 0, 1.5, 2.45, 14, Theme.gold, 3)
	return b:build({ smooth = 30, name = "Podium" })
end

local function bench(): MeshPart?
	local b = Mesh.new()
	for i = 0, 2 do
		b:box(V3(9, 0.2, 0.55), 0.06, CFrame.new(0, 1.55, -0.62 + i * 0.62), rgb(206, 138, 88))
	end
	for _, x in { -3.6, 3.6 } do
		b:box(V3(0.3, 1.45, 1.6), 0.06, CFrame.new(x, 0.75, 0), Theme.ink)
	end
	b:tube({ V3(-2.4, 2.3, 0), V3(0.6, 2.3, 0) }, 0.68, 14, Theme.coral)
	b:box(V3(0.26, 1.46, 1.46), 0.1, CFrame.new(-1.6, 2.3, 0), Theme.paper)
	b:box(V3(0.26, 1.46, 1.46), 0.1, CFrame.new(-0.2, 2.3, 0), Theme.paper)
	b:shade({ low = 0.7, tint = Theme.violet, grain = 0.02 })
	return b:build({ smooth = 30, name = "Bench" })
end

local function put(folder: Instance, t: MeshPart?, cf: CFrame)
	if t then
		local p = Mesh.place(t, ORIGIN * cf, folder)
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
	end
end

local function slab(folder: Instance, size: Vector3, cf: CFrame, color: Color3): Part
	return Theme.make("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Size = size,
		CFrame = ORIGIN * cf,
		Color = color,
		Material = Enum.Material.SmoothPlastic,
		Parent = folder,
	})
end

local function lamp(
	folder: Instance,
	at: Vector3,
	look: Vector3,
	color: Color3,
	power: number,
	angle: number,
	shadow: boolean
)
	local p = slab(folder, V3(0.2, 0.2, 0.2), CFrame.lookAt(at, look), color)
	p.Transparency = 1
	Theme.make("SpotLight", {
		Face = Enum.NormalId.Front,
		Color = color,
		Brightness = power,
		Range = 34,
		Angle = angle,
		Shadows = shadow,
		Parent = p,
	})
end

function Locker.build(me: string)
	if Locker.model then
		return
	end
	Locker.me = me
	local folder = Instance.new("Folder")
	folder.Name = "LockerRoom"
	Locker.model = folder
	put(folder, lockers(), CFrame.identity)
	put(folder, floor(), CFrame.identity)
	put(folder, stand(), CFrame.new(STAND.X, 0, STAND.Z))
	put(folder, bench(), CFrame.new(5.4, 0, -0.6) * CFrame.Angles(0, 0.14, 0))
	-- the shell keeps the sun out
	slab(folder, V3(60, 1, 44), CFrame.new(0, -0.6, 6), rgb(40, 34, 74))
	slab(folder, V3(60, 1, 44), CFrame.new(0, 24, 6), rgb(30, 26, 60))
	slab(folder, V3(60, 26, 1), CFrame.new(0, 12, WALL - 0.4), rgb(92, 48, 104))
	slab(folder, V3(60, 26, 1), CFrame.new(0, 12, 27), rgb(30, 26, 60))
	slab(folder, V3(1, 26, 44), CFrame.new(-27, 12, 6), rgb(64, 38, 92))
	slab(folder, V3(1, 26, 44), CFrame.new(27, 12, 6), rgb(64, 38, 92))
	lamp(folder, V3(-2.2, 12.5, 11), STAND + V3(0, 2.4, 0), rgb(255, 232, 200), 4.2, 46, true)
	lamp(folder, V3(-13, 6, 4.5), STAND + V3(0, 3, 0), Theme.coral, 3.2, 60, false)
	lamp(folder, V3(2.5, 7, -2), STAND + V3(0, 3.4, 0), Theme.teal, 5, 60, false)
	lamp(folder, V3(3, 15, 12), V3(3, 4, WALL), rgb(255, 170, 200), 2.4, 90, false)

	-- your colours, printed on a sheet and taped to the locker door beside you
	local tilt = CFrame.new(-2.62, 5.15, WALL + 2.14) * CFrame.Angles(0, 0, 0.035)
	slab(folder, V3(2.62, 3.62, 0.04), tilt, Theme.paper)
	for _, c in { V3(-1.2, 1.72, 0.06), V3(1.2, 1.72, 0.06), V3(-1.2, -1.72, 0.06), V3(1.2, -1.72, 0.06) } do
		slab(folder, V3(0.72, 0.26, 0.03), tilt * CFrame.new(c) * CFrame.Angles(0, 0, c.X * c.Y * 0.38), Theme.gold)
	end
	local cloth = slab(folder, V3(2.3, 3.2, 0.03), tilt * CFrame.new(0, 0, 0.03), Theme.coral)
	flag = Theme.make("SurfaceGui", {
		Face = Enum.NormalId.Back,
		CanvasSize = Vector2.new(368, 512),
		LightInfluence = 0.75,
		Parent = cloth,
	})
	actor = Athlete.statue(me, "A", nil, folder)
	folder.Parent = workspace
end

-- Paints the hanging banner with whatever `draw` puts on it.
function Locker.banner(draw: (SurfaceGui) -> ())
	local f = flag
	if f then
		f:ClearAllChildren()
		draw(f)
	end
end

function Locker.spin()
	spinAt = clock
end

local function dressBall()
	local key = if Locker.skin then Locker.skin:ToHex() .. (if BallArt.skin(Locker.skin) then "" else "?") else ""
	if ball and key == ballKey then
		return
	end
	ballKey = key
	if ball then
		ball.part:Destroy()
	end
	ball = BallArt.make("standard", nil, 1.9, Locker.model, Locker.skin)
	local a = Theme.make("Attachment", { Position = V3(0, 0.8, 0), Parent = ball.part })
	local z = Theme.make("Attachment", { Position = V3(0, -0.8, 0), Parent = ball.part })
	streak = Theme.make("Trail", {
		Attachment0 = a,
		Attachment1 = z,
		Lifetime = 0.55,
		LightEmission = 0.5,
		LightInfluence = 0,
		FaceCamera = true,
		WidthScale = NumberSequence.new(1, 0),
		Transparency = NumberSequence.new(0.1, 1),
		Enabled = false,
		Parent = ball.part,
	})
end

local function step(dt: number)
	clock += dt
	if Cam.owner ~= "menu" then
		return
	end
	if not dressedOnce or dressed ~= Locker.outfit then
		dressedOnce = true
		dressed = Locker.outfit
		Athlete.redress(actor, "A", dressed)
	end
	dressBall()
	-- one full turn when something new goes on
	local t = math.clamp((clock - spinAt) / 0.7, 0, 1)
	local turn = (1 - (1 - t) ^ 3) * 2 * PI
	local base = ORIGIN * CFrame.new(STAND + V3(0, 0.02, 0)) * CFrame.Angles(0, PI - 0.42 + turn, 0)
	base += V3(0, math.sin(t * PI) * 0.7, 0)
	local tint = Locker.trail
	Athlete.stand(actor, base, dt, clock, { holding = tint == nil })
	local s = streak
	if s then
		s.Enabled = tint ~= nil
		if tint then
			s.Color = ColorSequence.new(tint)
		end
	end
	if tint then
		local a = clock * 3.6
		ball.part.CFrame = ORIGIN
			* CFrame.new(STAND + V3(math.cos(a) * 3, 3.6 + math.sin(a * 0.5) * 1.1, math.sin(a) * 2.6))
			* CFrame.Angles(a, a, 0)
	else
		ball.part.CFrame = actor.hand
	end
	local cam = workspace.CurrentCamera
	local size = cam.ViewportSize
	-- narrow screens push the athlete further left so the paper never covers the face
	local aspect = size.X / math.max(size.Y, 1)
	-- a phone's page takes most of the width, so the athlete stands in the strip left of it
	local aside = if size.Y < 520 then 2.7 else 0
	cam.FieldOfView = 42
	cam.CFrame = ORIGIN
		* CFrame.lookAt(
			V3(0.3 + math.sin(clock * 0.3) * 0.12, 4.1, 12.6),
			V3(0.3 + aside + (1.94 - aspect) * -1.2, 3.75, 0)
		)
end

function Locker.show(on: boolean)
	if on then
		if Locker.model and Locker.model.Parent ~= workspace then
			Locker.model.Parent = workspace
		end
		if not link then
			link = RunService.RenderStepped:Connect(step)
		end
	else
		if link then
			link:Disconnect()
			link = nil
		end
		if Locker.model and Locker.model.Parent ~= nil then
			Locker.model.Parent = nil
		end
	end
end

-- Halftone and rays for UI that sits on this set.
function Locker.sprite(
	parent: Instance,
	name: string,
	color: Color3,
	size: UDim2,
	position: UDim2,
	alpha: number
): ImageLabel
	local i = Theme.make("ImageLabel", {
		BackgroundTransparency = 1,
		Size = size,
		Position = position,
		ImageColor3 = color,
		ImageTransparency = alpha,
		Parent = parent,
	})
	Images.apply(i, name)
	return i
end

return Locker
