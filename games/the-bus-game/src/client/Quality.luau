--!strict
--[[ Quality: device-aware detail tiers driven by the player's graphics setting and measured frame time.
  high  full looks (default on capable devices, QualityLevel 7-10, and Automatic until measured slow)
  mid   slightly shorter far draw distance, fewer particles, 2 passing road lights, no shadows on small far props
  low   shorter far draw distance, light particles, 1 unshadowed passing light, no shadows on small props, 256 sky
Never lowers looks for a capable device. ]]
local RunService = game:GetService("RunService")

export type TierName = "high" | "mid" | "low"
export type Settings = {
	name: TierName,
	farScale: number, -- multiplier for road layer ahead/behind distances
	particles: number, -- multiplier for emitter Rate
	passingLights: number, -- how many dynamic street-lamp PointLights hop along (1..3)
	passingShadows: boolean, -- whether the nearest passing street lamp casts shadows
	propShadowBehind: number, -- templates with Behind >= this stop casting shadows
	skySize: number, -- default skybox face resolution
}

local TIERS: { [TierName]: Settings } = {
	high = {
		name = "high",
		farScale = 1.0,
		particles = 1.0,
		passingLights = 3,
		passingShadows = true,
		propShadowBehind = 500,
		skySize = 512,
	},
	mid = {
		name = "mid",
		farScale = 0.78,
		particles = 0.65,
		passingLights = 2,
		passingShadows = false,
		propShadowBehind = 160,
		skySize = 384,
	},
	low = {
		name = "low",
		farScale = 0.58,
		particles = 0.35,
		passingLights = 1,
		passingShadows = false,
		propShadowBehind = 0,
		skySize = 256,
	},
}

local Quality = {}
Quality.TIERS = TIERS
Quality.current = TIERS.high :: Settings

local listeners: { (Settings) -> () } = {}
local baseRates: { [ParticleEmitter]: number } = setmetatable({}, { __mode = "k" }) :: any
local manual = false
local watching = false

local function fromEnum(level: Enum.SavedQualitySetting): (TierName, boolean)
	if level == Enum.SavedQualitySetting.Automatic then
		return "high", false
	end
	local n = level.Value
	-- Enum.SavedQualitySetting.QualityLevel1 has Value 1 ... QualityLevel10 has Value 10
	if n >= 7 then
		return "high", true
	elseif n >= 4 then
		return "mid", true
	end
	return "low", true
end

local function readSaved(): (TierName, boolean)
	local forced = workspace:GetAttribute("ForceQuality")
	if type(forced) == "string" and TIERS[forced :: TierName] then
		return forced :: TierName, true
	end
	local ok, level = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel
	end)
	if ok and typeof(level) == "EnumItem" then
		return fromEnum(level :: Enum.SavedQualitySetting)
	end
	return "high", false
end

local function apply(tier: TierName)
	local nextSettings = TIERS[tier]
	if Quality.current == nextSettings then
		return
	end
	Quality.current = nextSettings
	workspace:SetAttribute("QualityTier", tier)
	for emitter, base in baseRates do
		if emitter.Parent then
			emitter.Rate = base * nextSettings.particles
		end
	end
	for _, fn in listeners do
		task.spawn(fn, nextSettings)
	end
end

function Quality.set(tier: TierName)
	if TIERS[tier] then
		manual = true
		apply(tier)
	end
end

function Quality.onChange(fn: (Settings) -> ())
	table.insert(listeners, fn)
end

-- Tracks a particle emitter so its rate scales smoothly if the tier changes live
function Quality.trackEmitter(emitter: ParticleEmitter, baseRate: number?)
	local rate = baseRate or emitter.Rate
	baseRates[emitter] = rate
	emitter.Rate = rate * Quality.current.particles
end

function Quality.start()
	local tier, isManual = readSaved()
	manual = isManual
	Quality.current = TIERS[tier]
	workspace:SetAttribute("QualityTier", tier)
	pcall(function()
		local settings = UserSettings():GetService("UserGameSettings")
		settings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(function()
			local nextTier, nextManual = readSaved()
			manual = nextManual
			apply(nextTier)
		end)
	end)
	workspace:GetAttributeChangedSignal("ForceQuality"):Connect(function()
		local nextTier, nextManual = readSaved()
		manual = nextManual
		apply(nextTier)
	end)
end

-- When set to Automatic, sample rendered frame times for 3 s after the title clears.
-- Only steps down if sustained median frame time shows the device cannot hold full looks.
function Quality.watch()
	if watching or manual then
		return
	end
	watching = true
	task.spawn(function()
		-- ignore the first 2 s of shader warm-up after title wipe
		task.wait(2.0)
		if manual then
			return
		end
		local samples: { number } = {}
		local conn: RBXScriptConnection? = nil
		local began = os.clock()
		conn = RunService.RenderStepped:Connect(function(dt: number)
			if dt < 0.25 then
				table.insert(samples, dt * 1000)
			end
		end)
		while os.clock() - began < 3.0 and not manual do
			task.wait(0.25)
		end
		if conn then
			conn:Disconnect()
		end
		if manual or #samples < 20 then
			return
		end
		table.sort(samples)
		local medianMs = samples[math.ceil(#samples * 0.5)]
		if medianMs > 45 then
			apply("low")
		elseif medianMs > 25 then
			apply("mid")
		end
	end)
end

return Quality
