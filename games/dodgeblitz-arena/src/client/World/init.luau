--!strict
-- Client dressing of the whole world: paints sky and light, builds the sculpted scenery, then hides the
-- plain colliders the server made.
local Lighting = game:GetService("Lighting")

local Client = script.Parent
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Dress = require(Kit:WaitForChild("Dress", 10) :: ModuleScript) :: any
local Sky = require(Kit:WaitForChild("Sky", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any
local Rooftop = require(script:WaitForChild("Rooftop", 10) :: ModuleScript) :: any
local Stands = require(script:WaitForChild("Stands", 10) :: ModuleScript) :: any
local Hub = require(script:WaitForChild("Hub", 10) :: ModuleScript) :: any
local City = require(script:WaitForChild("City", 10) :: ModuleScript) :: any

local World = {}
World.Rooftop = Rooftop
World.Stands = Stands
World.City = City
World.Hub = Hub
World.ready = false
World.speed = 1 -- slows ambient life during slow motion
World.beat = 0 -- 0..1 pump for the speakers

local rgb = Color3.fromRGB
local grade: ColorCorrectionEffect
local bloom: BloomEffect

local function lights()
	Lighting.GeographicLatitude = 70
	Lighting.ClockTime = 9
	Lighting.Brightness = 2.6
	Lighting.Ambient = rgb(104, 80, 128)
	Lighting.OutdoorAmbient = rgb(142, 112, 152)
	Lighting.ColorShift_Top = rgb(255, 226, 190)
	Lighting.ColorShift_Bottom = rgb(120, 80, 160)
	Lighting.EnvironmentDiffuseScale = 0.45
	Lighting.EnvironmentSpecularScale = 0.35
	Lighting.ExposureCompensation = 0
	Lighting.ShadowSoftness = 0.25
	Lighting.GlobalShadows = true
	for _, o in Lighting:GetChildren() do
		if o:IsA("PostEffect") or o:IsA("Atmosphere") then
			o:Destroy()
		end
	end
	Theme.make("Atmosphere", {
		Density = 0.3,
		Offset = 0.1,
		Haze = 1.2,
		Glare = 0.25,
		Color = rgb(255, 206, 170),
		Decay = rgb(136, 104, 160),
		Parent = Lighting,
	})
	bloom = Theme.make("BloomEffect", { Intensity = 0.35, Size = 22, Threshold = 1.7, Parent = Lighting })
	grade = Theme.make(
		"ColorCorrectionEffect",
		{ Saturation = 0.04, Contrast = 0.1, TintColor = rgb(255, 248, 242), Parent = Lighting }
	)
end

function World.paintSky()
	Sky.paint({
		zenith = rgb(48, 92, 170),
		mid = rgb(150, 140, 196),
		horizon = rgb(255, 190, 118),
		ground = rgb(120, 72, 110),
		sun = Lighting:GetSunDirection(),
		sunColor = rgb(255, 226, 160),
		glow = 0.8,
		clouds = 0.55,
		cloudLight = rgb(255, 214, 170),
		cloudDark = rgb(150, 98, 158),
		cloudScale = 1,
		seed = 5,
	})
end

function World.build()
	lights()
	local folder = Instance.new("Folder")
	folder.Name = "Scenery"
	folder.Parent = workspace
	World.folder = folder
	task.spawn(World.paintSky)
	local left = 4
	for _, part in { Rooftop, City, Stands, Hub } do
		task.spawn(function()
			local ok, err = pcall(part.build, folder)
			if not ok then
				warn("[Dodgeblitz Arena] scenery failed: " .. tostring(err))
			end
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
	Dress.on("Blockout", function(inst: Instance)
		for _, d in inst:GetDescendants() do
			if d:IsA("BasePart") then
				Dress.hide(d)
			end
		end
	end)
	World.ready = true
end

function World.setGrade(props: { [string]: any })
	for k, v in props do
		if (grade :: any)[k] ~= v then
			(grade :: any)[k] = v
		end
	end
end

function World.bloom(): BloomEffect
	return bloom
end

local spin = 0
local speakerBases: { [MeshPart]: Vector3 } = {}
local lastPump = -1
function World.step(dt: number)
	local d = dt * World.speed
	local cam = workspace.CurrentCamera
	local camPos = if cam then cam.CFrame.Position else Vector3.zero
	if camPos.Y < -120 then
		return
	end
	City.step(d)
	local onCourt = camPos.Z > -95
	if onCourt then
		Stands.step(d, 1)
		spin += d * 0.5
		local board = Rooftop.board
		if board and board.ball then
			board.ball.CFrame = CFrame.new(96, 80, 0) * CFrame.Angles(0.35, spin, 0.2)
		end
		local pump = 1 + World.beat * 0.05
		if math.abs(pump - lastPump) > 0.001 then
			lastPump = pump
			for _, s in Rooftop.speakers do
				local base = speakerBases[s]
				if not base then
					base = s.Size
					speakerBases[s] = base
				end
				s.Size = base * pump
			end
		end
	else
		Hub.step(d)
	end
end

return World
