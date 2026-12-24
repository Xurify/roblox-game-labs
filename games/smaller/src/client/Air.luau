--!strict
-- Light and air: what the place you are in looks like, and what makes you feel your size without a word.
-- The smaller you are, the nearer the blue distance comes, the larger and slower the dust, the softer what is far.
--   local a = Air.new(parent)   a.step(focus, h)      Air.sight = 1 .. 3 moves the haze further away (for wide pictures)
local Lighting = game:GetService("Lighting")
local Size = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared", 10).Sim.Size)
local Look = require(script.Parent.Look)

local Air = {}
Air.sight = 1
Air.from = nil :: Vector3? -- lab only: look from here, at this size
Air.test = nil :: number?
local rgb = Color3.fromRGB

type Mood = {
	ambient: Color3,
	small: Color3, -- ambient when you are small
	fog: Color3,
	near: number, -- where the haze starts and ends when you are small
	far: number,
	light: number, -- exposure
	bright: number,
	contrast: number,
	full: number, -- saturation
	tint: Color3,
	dust: Color3,
}
local MOODS: { [string]: Mood } = {
	living = {
		ambient = rgb(74, 66, 92),
		small = rgb(70, 72, 112),
		fog = rgb(64, 70, 122),
		near = 14,
		far = 250,
		light = 0.1,
		bright = 0.01,
		contrast = 0.1,
		full = 0.08,
		tint = rgb(255, 248, 240),
		dust = rgb(255, 216, 160),
	},
	hall = {
		ambient = rgb(56, 66, 108),
		small = rgb(56, 70, 122),
		fog = rgb(66, 88, 150),
		near = 16,
		far = 260,
		light = 0.1,
		bright = 0.01,
		contrast = 0.1,
		full = 0.04,
		tint = rgb(244, 248, 255),
		dust = rgb(190, 210, 255),
	},
	town = {
		ambient = rgb(78, 62, 104),
		small = rgb(78, 62, 104),
		fog = rgb(52, 48, 104),
		near = 34,
		far = 210,
		light = 0.12,
		bright = 0.01,
		contrast = 0.12,
		full = 0.1,
		tint = rgb(255, 248, 242),
		dust = rgb(255, 214, 150),
	},
}

function Air.new(parent: Instance)
	for _, d in Lighting:GetChildren() do
		if d:IsA("PostEffect") or d:IsA("Atmosphere") then
			d:Destroy()
		end
	end
	Lighting.Brightness = 0
	Lighting.ClockTime = 0
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0.15, 0.6
	local box = Look.part(parent, "box", Vector3.new(60, 40, 60), CFrame.new(), Color3.new(), nil, 1)
	local e = Instance.new("ParticleEmitter")
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Rate = 26
	e.Lifetime = NumberRange.new(5, 8)
	e.Speed = NumberRange.new(0.6, 1.6)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, -0.3, 0)
	e.LightEmission, e.LightInfluence = 0.7, 0
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.5),
		NumberSequenceKeypoint.new(0.7, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Size = NumberSequence.new(0.2, 0.2)
	e.Parent = box

	local colour = Instance.new("ColorCorrectionEffect")
	colour.Name = "WorldColour"
	colour.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "WorldBloom"
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.5, 26, 1.35
	bloom.Parent = Lighting
	local lens = Instance.new("DepthOfFieldEffect")
	lens.Name = "WorldLens"
	lens.Parent = Lighting

	local now: Mood? = nil
	local wasDown, wasSight = -1, 0
	local last = os.clock()
	return {
		step = function(focus: Vector3, h: number)
			focus, h = Air.from or focus, Air.test or h
			local down = Size.down(h)
			local dt = math.min(0.1, os.clock() - last)
			last = os.clock()
			local want = MOODS[if focus.X > 459 then "town" elseif focus.X > 244 then "hall" else "living"]
			local m = now
			local still = m ~= nil
			if not m then
				m = table.clone(want)
			else
				local k = 1 - math.exp(-2.2 * dt)
				for key, w in want :: any do
					local v = (m :: any)[key]
					if typeof(w) == "number" then
						if math.abs(w - v) > 1e-3 * math.max(1, math.abs(w)) then
							(m :: any)[key] = v + (w - v) * k
							still = false
						end
					elseif math.abs(w.R - v.R) + math.abs(w.G - v.G) + math.abs(w.B - v.B) > 0.004 then
						(m :: any)[key] = v:Lerp(w, k)
						still = false
					end
				end
			end
			now = m
			local a = m :: Mood
			box.CFrame = CFrame.new(focus + Vector3.new(0, 8, 0))
			-- what is far goes soft, and right in front of the lens too
			local dist = (workspace.CurrentCamera.CFrame.Position - focus).Magnitude
			if math.abs(lens.FocusDistance - dist) > dist * 0.04 then
				lens.FocusDistance = dist
				lens.InFocusRadius = dist * 0.8 + 6
			end
			if still and math.abs(down - wasDown) < 0.004 and wasSight == Air.sight then
				return
			end
			wasDown, wasSight = down, Air.sight
			box.Size = Vector3.new(1, 0.6, 1) * (90 - 50 * down)
			e.TimeScale = 1 - 0.72 * down
			e.Rate = 22 + 26 * down
			e.Color = ColorSequence.new(a.dust)
			Lighting.Ambient = a.ambient:Lerp(a.small, down)
			Lighting.OutdoorAmbient = Lighting.Ambient
			Lighting.FogColor = a.fog
			Lighting.FogStart = (260 + (a.near - 260) * down) * Air.sight
			Lighting.FogEnd = (900 + (a.far - 900) * down ^ 0.6) * Air.sight
			Lighting.ExposureCompensation = a.light
			colour.Brightness, colour.Contrast, colour.Saturation, colour.TintColor =
				a.bright, a.contrast, a.full, a.tint
			lens.FarIntensity = 0.06 + 0.2 * down
			lens.NearIntensity = 0.1 + 0.25 * down
		end,
	}
end

return Air
