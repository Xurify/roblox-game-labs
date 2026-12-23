--!strict
-- Builds the plain colliders the match runs on: the clubhouse roof, the rooftop court and the Skyway
-- (moving Prismatic platforms over a void). The client hides these and dresses the same plan in meshes.
local Lighting = game:GetService("Lighting")

local Ctx = require(script.Parent.Ctx)

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared", 10) :: Folder
local Court = require(Shared:WaitForChild("Court", 10) :: ModuleScript) :: any

type ArenaInfo = Ctx.ArenaInfo

local Arena = {}

local HUB_CENTER = Court.HubCenter
Arena.hubCenter = HUB_CENTER
Arena.hubRadius = 38

local root = Ctx.folder("World")

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	if not props.Parent then
		p.Parent = root
	end
	return p
end

local function light(parent: BasePart, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Parent = parent
end

local function pad(pos: Vector3, color: Color3, parent: Instance)
	local p = part({
		Name = "BallPad",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 6, 6),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = parent,
	})
	light(p, color, 10, 1)
end

local function setupLighting()
	-- The client paints its own sky and light per arena; these are plain defaults for the first frame.
	Lighting.Ambient = Color3.fromRGB(96, 84, 120)
	Lighting.OutdoorAmbient = Color3.fromRGB(128, 112, 150)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.5
end

-- The clubhouse roof: where players wait between rounds. Stalls open menus through ProximityPrompts.
-- Everything in a folder tagged "Blockout" is a plain collider that the client hides once its meshes exist.
local function blockout(name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f:AddTag("Blockout")
	f.Parent = root
	return f
end

local function buildHub()
	local hub = blockout("Hub")
	local half = Court.HubHalf
	part({
		Name = "Floor",
		Size = Vector3.new(half.X * 2, 4, half.Z * 2),
		Position = HUB_CENTER + Vector3.new(0, -2, 0),
		Color = Color3.fromRGB(120, 84, 96),
		Material = Enum.Material.Concrete,
		Parent = hub,
	})
	for side = -1, 1, 2 do
		part({
			Name = "Wall",
			Size = Vector3.new(2, 20, half.Z * 2 + 4),
			Position = HUB_CENTER + Vector3.new(side * (half.X + 1), 10, 0),
			Transparency = 1,
			Parent = hub,
		})
		part({
			Name = "Wall",
			Size = Vector3.new(half.X * 2 + 4, 20, 2),
			Position = HUB_CENTER + Vector3.new(0, 10, side * (half.Z + 1)),
			Transparency = 1,
			Parent = hub,
		})
	end
	for _, s in Court.Stalls do
		local base = HUB_CENTER + s.pos
		local look = CFrame.lookAt(base, Vector3.new(HUB_CENTER.X, base.Y, HUB_CENTER.Z))
		local counter = part({
			Name = "Stall_" .. s.id,
			Size = Vector3.new(9, 4, 4),
			CFrame = look * CFrame.new(0, 2, 0),
			Color = s.color,
			Material = Enum.Material.Wood,
			Parent = hub,
		})
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Open"
		prompt.ObjectText = s.label
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 13
		prompt.RequiresLineOfSight = false
		prompt.Style = Enum.ProximityPromptStyle.Custom
		prompt:AddTag("StallPrompt")
		prompt.Parent = counter
		local id = s.id
		prompt.Triggered:Connect(function(player)
			if Ctx.hooks.prompt then
				Ctx.hooks.prompt(player, id)
			end
		end)
	end
end

local arenas: { [string]: ArenaInfo } = {}

-- The rooftop court: floor, an unseen fence and four foam blocks for cover.
local function buildYard(): ArenaInfo
	local f = blockout("Yard")
	local c = Vector3.new(0, 0, 0)
	local hx, hz = Court.HalfX, Court.HalfZ
	for side = -1, 1, 2 do
		part({
			Name = "Floor",
			Size = Vector3.new(hx + 6, 4, hz * 2 + 12),
			Position = c + Vector3.new(side * (hx + 6) / 2, -2, 0),
			Color = if side < 0 then Color3.fromRGB(120, 58, 92) else Color3.fromRGB(24, 92, 112),
			Material = Enum.Material.Concrete,
			Parent = f,
		})
		part({
			Name = "Fence",
			Size = Vector3.new(2, 40, hz * 2 + 4),
			Position = c + Vector3.new(side * (hx + 1), 20, 0),
			Transparency = 1,
			Parent = f,
		})
		part({
			Name = "Fence",
			Size = Vector3.new(hx * 2 + 4, 40, 2),
			Position = c + Vector3.new(0, 20, side * (hz + 1)),
			Transparency = 1,
			Parent = f,
		})
	end
	for _, k in Court.Covers do
		part({
			Name = "Cover",
			Size = Court.CoverSize,
			CFrame = CFrame.new(c + Vector3.new(k.x, Court.CoverSize.Y / 2, k.z))
				* CFrame.Angles(0, math.rad(k.yaw), 0),
			Color = Color3.fromRGB(255, 181, 46),
			Parent = f,
		})
	end
	local pads = {}
	for _, pos in Court.Pads do
		table.insert(pads, c + pos + Vector3.new(0, 2, 0))
	end
	local spawnsF = {}
	for i = 1, 8 do
		local a = (i - 0.5) / 8 * math.pi * 2 -- between the foam blocks, never behind one
		table.insert(spawnsF, c + Vector3.new(math.cos(a) * 42, 3, math.sin(a) * 28))
	end
	return {
		id = "yard",
		name = "Rooftop",
		center = c,
		halfWidth = hx - 3,
		halfDepth = hz - 3,
		floorY = 0,
		killY = -30,
		pads = pads,
		spawnsA = {
			c + Vector3.new(-23, 3, 0),
			c + Vector3.new(-18, 3, -14),
			c + Vector3.new(-18, 3, 14),
			c + Vector3.new(-50, 3, 24),
		},
		spawnsB = {
			c + Vector3.new(17, 3, 0),
			c + Vector3.new(14, 3, -14),
			c + Vector3.new(14, 3, 14),
			c + Vector3.new(50, 3, -24),
		},
		spawnsF = spawnsF,
		gap = 0,
	}
end

-- Skyway: two decks in the sky over a void, bridged by sliding platforms (PrismaticConstraint servos).
local platforms: { { cons: PrismaticConstraint, a: number, b: number, period: number, phase: number } } = {}

local function slider(
	parent: Instance,
	anchorPos: Vector3,
	axis: CFrame,
	size: Vector3,
	color: Color3,
	range: number,
	period: number,
	phase: number
)
	local anchor = part({
		Name = "SliderAnchor",
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(anchorPos) * axis,
		Transparency = 1,
		CanCollide = false,
		Parent = parent,
	})
	local plat = part({
		Name = "MovingPlatform",
		Anchored = false,
		Size = size,
		CFrame = CFrame.new(anchorPos),
		Color = color,
		Material = Enum.Material.Glass,
		Transparency = 0.1,
		Parent = parent,
	})
	part({
		Name = "PlatformGlow",
		Anchored = false,
		Size = Vector3.new(size.X + 0.2, 0.3, size.Z + 0.2),
		CFrame = CFrame.new(anchorPos - Vector3.new(0, size.Y / 2, 0)),
		Color = color,
		Material = Enum.Material.Neon,
		CanCollide = false,
		Massless = true,
		Parent = parent,
	})
	local glow = parent:FindFirstChild("PlatformGlow", false)
	local a0 = Instance.new("Attachment")
	a0.Parent = anchor
	local a1 = Instance.new("Attachment")
	a1.Parent = plat
	a1.WorldCFrame = a0.WorldCFrame
	local cons = Instance.new("PrismaticConstraint")
	cons.Attachment0 = a0
	cons.Attachment1 = a1
	cons.ActuatorType = Enum.ActuatorType.Servo
	cons.ServoMaxForce = 1e8
	cons.Speed = range / (period * 0.4)
	cons.LimitsEnabled = true
	cons.LowerLimit = -range
	cons.UpperLimit = range
	cons.Parent = plat
	if glow and glow:IsA("BasePart") then
		glow.Name = "PlatformGlowWelded"
		local w = Instance.new("WeldConstraint")
		w.Part0 = plat
		w.Part1 = glow
		w.Parent = glow
	end
	local align = Instance.new("AlignOrientation")
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = a1
	align.RigidityEnabled = true
	align.CFrame = CFrame.new()
	align.Parent = plat
	table.insert(platforms, { cons = cons, a = -range, b = range, period = period, phase = phase })
	task.defer(function()
		pcall(function()
			plat:SetNetworkOwner(nil)
		end)
	end)
end

local function buildSkyway(): ArenaInfo
	local f = Instance.new("Folder")
	f.Name = "Skyway"
	f.Parent = root
	local c = Vector3.new(600, 40, 0)
	for side = -1, 1, 2 do
		local deck = part({
			Name = "Deck",
			Size = Vector3.new(60, 4, 110),
			Position = c + Vector3.new(side * 48, -2, 0),
			Color = if side < 0 then Color3.fromRGB(50, 80, 150) else Color3.fromRGB(150, 60, 70),
			Material = Enum.Material.Metal,
			Parent = f,
		})
		light(deck, Color3.fromRGB(200, 200, 255), 30, 0.5)
		part({
			Name = "Edge",
			Size = Vector3.new(0.8, 0.4, 110),
			Position = c + Vector3.new(side * 18.2, 0.2, 0),
			Color = Color3.fromRGB(255, 220, 90),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = f,
		})
		part({
			Name = "Rail",
			Size = Vector3.new(60, 3, 1),
			Position = c + Vector3.new(side * 48, 1.5, 55),
			Color = Color3.fromRGB(140, 120, 255),
			Material = Enum.Material.ForceField,
			Parent = f,
		})
		part({
			Name = "Rail",
			Size = Vector3.new(60, 3, 1),
			Position = c + Vector3.new(side * 48, 1.5, -55),
			Color = Color3.fromRGB(140, 120, 255),
			Material = Enum.Material.ForceField,
			Parent = f,
		})
		part({
			Name = "BackRail",
			Size = Vector3.new(1, 3, 110),
			Position = c + Vector3.new(side * 78, 1.5, 0),
			Color = Color3.fromRGB(140, 120, 255),
			Material = Enum.Material.ForceField,
			Parent = f,
		})
		-- an elevator perch on each deck
		slider(
			f,
			c + Vector3.new(side * 60, 1, 30 * side),
			CFrame.Angles(0, 0, math.rad(90)),
			Vector3.new(8, 1, 8),
			Color3.fromRGB(120, 255, 200),
			6,
			6,
			side
		)
	end
	-- three sliding bridges in the gap, moving along Z
	for i = -1, 1 do
		slider(
			f,
			c + Vector3.new(i * 11, -0.5, 0),
			CFrame.Angles(0, math.rad(90), 0),
			Vector3.new(10, 1, 14),
			Color3.fromRGB(255, 160, 80),
			36,
			7 + i,
			i * 1.7
		)
	end
	local pads = {}
	for _, pos in
		{
			Vector3.new(-26, 0, -30),
			Vector3.new(-26, 0, 30),
			Vector3.new(-40, 0, 0),
			Vector3.new(26, 0, -30),
			Vector3.new(26, 0, 30),
			Vector3.new(40, 0, 0),
		}
	do
		pad(c + pos, Color3.fromRGB(120, 255, 200), f)
		table.insert(pads, c + pos + Vector3.new(0, 2, 0))
	end
	local spawnsF = {}
	for i = 1, 8 do
		local side = if i % 2 == 0 then 1 else -1
		table.insert(spawnsF, c + Vector3.new(side * (35 + (i % 3) * 12), 3, -40 + i * 10))
	end
	return {
		id = "skyway",
		name = "Skyway",
		center = c,
		halfWidth = 76,
		halfDepth = 52,
		floorY = 40,
		killY = 10,
		pads = pads,
		spawnsA = {
			c + Vector3.new(-66, 3, -18),
			c + Vector3.new(-66, 3, 0),
			c + Vector3.new(-66, 3, 18),
			c + Vector3.new(-70, 3, 34),
		},
		spawnsB = {
			c + Vector3.new(66, 3, -18),
			c + Vector3.new(66, 3, 0),
			c + Vector3.new(66, 3, 18),
			c + Vector3.new(70, 3, -34),
		},
		spawnsF = spawnsF,
		gap = 18,
	}
end

function Arena.build()
	setupLighting()
	buildHub()
	arenas.yard = buildYard()
	arenas.skyway = buildSkyway()
end

function Arena.get(id: string): ArenaInfo
	return arenas[id] or arenas.yard
end

-- Drives the sliding platforms back and forth (servo targets on a sine schedule).
function Arena.step(now: number)
	local arena = Ctx.arena
	if not arena or arena.id ~= "skyway" then
		return
	end
	for _, p in platforms do
		local s = math.sin((now / p.period + p.phase) * math.pi * 2)
		local target = if s > 0 then p.b else p.a
		if p.cons.TargetPosition ~= target then
			p.cons.TargetPosition = target
		end
	end
end

function Arena.hubPoint(rand: () -> number): Vector3
	local a = rand() * math.pi * 2
	local r = 8 + rand() * (Arena.hubRadius - 12)
	return HUB_CENTER + Vector3.new(math.cos(a) * r, 3, math.sin(a) * r)
end

-- Players land on the open middle of the plaza with the stalls ahead, never with the camera in a prop.
function Arena.hubSpot(rand: () -> number): (Vector3, Vector3)
	local at = HUB_CENTER + Vector3.new((rand() - 0.5) * 14, 3, 6 + rand() * 6)
	return at, at + Vector3.new(0, 0, -20)
end

-- Where a ball that ends its flight at `pos` comes to rest: inside the arena, never in the void.
function Arena.landing(info: ArenaInfo, pos: Vector3, preferSide: number?): Vector3
	local c = info.center
	local x = math.clamp(pos.X - c.X, -info.halfWidth + 3, info.halfWidth - 3)
	local z = math.clamp(pos.Z - c.Z, -info.halfDepth + 3, info.halfDepth - 3)
	if info.gap > 0 and math.abs(x) < info.gap + 2 then
		local side = if x ~= 0 then math.sign(x) else (preferSide or 1)
		x = side * (info.gap + 4)
	end
	return Vector3.new(c.X + x, info.floorY + 2, c.Z + z)
end

-- Which half a point is on: -1 (team A), 1 (team B).
function Arena.sideOf(info: ArenaInfo, pos: Vector3): number
	return if pos.X < info.center.X then -1 else 1
end

return Arena
