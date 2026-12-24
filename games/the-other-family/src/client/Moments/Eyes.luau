--!strict
--[[ What your eyes do: get used to the dark, go wide with fright, see the edges of the picture close in.

  Eyes.dark(on)   Eyes.fright(0 to 1)   Eyes.show(on)   Eyes.duck()  every candle near you bends down for a moment ]]
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Spring = require(script.Parent.Parent.Ui.Spring)
local Ui = require(script.Parent.Parent.Ui)

local Eyes = {}

local fx = Instance.new("ColorCorrectionEffect")
fx.Name = "Eyes"
fx.Parent = Lighting

-- the edges lie in a layer of their own, which also covers the strips beside a phone's camera
local gui = Ui.screen("Veil", 1)
gui.ScreenInsets = Enum.ScreenInsets.None
local edge =
	Ui.picture(gui, "veil", { Size = UDim2.fromScale(1, 1), ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = 1 })
local cold = Ui.picture(
	gui,
	"veil",
	{ Size = UDim2.fromScale(1, 1), ImageColor3 = Color3.fromRGB(64, 104, 190), ImageTransparency = 1 }
)

local fear, shown = 0, 0
local blink = 0
local night = 0
local function put()
	fx.Saturation = -0.62 * night
	fx.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(196, 214, 255), night)
	fx.Contrast = 0.12 * night
	-- for a moment you see nothing, then more and more
	fx.Brightness = -0.2 * blink + 0.03 * night
	fx.Enabled = night > 0.002 or blink > 0.002
	edge.ImageTransparency = 1 - math.clamp((0.34 + 0.5 * fear + 0.35 * blink) * shown, 0, 1)
	cold.ImageTransparency = 1 - 0.6 * night * shown
end
local dark = Spring.new(0, function(v)
	night = math.clamp(v, 0, 1)
	put()
end)
local veil = Spring.new(0, function(v)
	shown = math.clamp(v, 0, 1)
	put()
end)
RunService.PreRender:Connect(function(dt)
	if blink > 0 then
		blink = math.max(0, blink - dt * 1.05)
		put()
	end
end)

function Eyes.dark(on: boolean)
	dark:to(if on then 1 else 0, if on then 1.05 else 0.35)
	blink = if on then 1 else 0
	put()
end
function Eyes.fright(a: number)
	a = math.floor(a * 40) / 40
	if a ~= fear then
		fear = a
		put()
	end
end
function Eyes.show(on: boolean)
	veil:to(if on then 1 else 0, 0.6)
end

type Lamp = { light: PointLight | any, bright: number }
-- lights = the PointLights of the room
function Eyes.duck(lights: { PointLight })
	local list: { Lamp } = {}
	for _, l in lights do
		if not l:GetAttribute("Ducks") then
			l:SetAttribute("Ducks", true)
			table.insert(list, { light = l, bright = l.Brightness })
		end
	end
	task.spawn(function()
		local t = 0
		while t < 0.9 do
			t += RunService.PreRender:Wait()
			local k = 1 - 0.78 * math.exp(-((t - 0.16) / 0.13) ^ 2) - 0.25 * math.exp(-((t - 0.46) / 0.1) ^ 2)
			for _, l in list do
				l.light.Brightness = l.bright * k
			end
		end
		for _, l in list do
			l.light.Brightness = l.bright
			l.light:SetAttribute("Ducks", nil)
		end
	end)
end

return Eyes
