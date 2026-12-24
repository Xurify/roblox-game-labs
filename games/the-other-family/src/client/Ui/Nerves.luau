--!strict
--[[ Three candles in the corner are your nerves; a strong fright blows one out. Outside they are lit again one by one, and
when the last one burns you go back in. ]]
local RunService = game:GetService("RunService")
local Sound = require(script.Parent.Parent.Sound)
local Spring = require(script.Parent.Spring)
local Ui = require(script.Parent)

local Nerves = {}
local V2 = Vector2.new

type Candle = { flame: ImageLabel, glow: ImageLabel, on: boolean, size: Spring.Spring, seed: number }

function Nerves.new(gui: ScreenGui)
	local root = Ui.make("Frame", {
		Name = "Nerves",
		Size = UDim2.fromOffset(270, 190),
		AnchorPoint = V2(0, 1),
		Position = UDim2.new(0, 26, 1, -10),
	}, gui)
	local holder = Ui.make("Frame", { Name = "Holder", Size = UDim2.fromScale(1, 1) }, root)
	local list: { Candle } = {}
	for i = 1, 3 do
		local x, k = 50 + (i - 1) * 80, ({ 0.96, 0.82, 0.9 })[i]
		local base = UDim2.new(0, x, 1, -56 * k)
		local glow = Ui.picture(holder, "glow", {
			Position = base + UDim2.fromOffset(0, -58 * k),
			Size = UDim2.fromOffset(150, 150),
			ImageColor3 = Color3.fromRGB(255, 176, 84),
			ZIndex = 1,
		})
		Ui.picture(holder, "candle", { Position = base, ZIndex = 2 }, k)
		local flame = Ui.picture(holder, "flame", {
			AnchorPoint = V2(0.5, 0.84),
			Position = base + UDim2.fromOffset(0, -29 * k),
			ZIndex = 3,
		}, 0.78)
		list[i] = {
			flame = flame,
			glow = glow,
			on = true,
			seed = i * 13.7,
			size = Spring.new(1, function() end),
		}
	end
	local shown = Spring.new(0, function(v)
		holder.Position = UDim2.fromOffset(0, (1 - v) * 230)
		holder.Visible = v > 0.005
	end)
	local duck = 0
	RunService.PreRender:Connect(function(dt)
		if not holder.Visible or not gui.Enabled then
			return
		end
		duck = math.max(0, duck - dt * 1.8)
		local t = os.clock()
		for _, c in list do
			local v = math.max(0, c.size.v)
			local gust = duck * duck
			local wave = math.noise(t * 2.6, c.seed) * 0.16 + math.noise(t * 9, c.seed) * 0.06 * (1 + gust * 6)
			local tall = v * (1 + wave) * (1 - gust * 0.62)
			c.flame.Size = UDim2.fromOffset(50 * v * (1 - wave * 0.5 + gust * 0.3), 75 * tall)
			c.flame.Rotation = math.noise(t * 1.7, c.seed + 5) * 9 + gust * 34
			c.flame.ImageTransparency = if v < 0.03 then 1 else 0
			c.glow.ImageTransparency = 1 - math.clamp(v, 0, 1.4) * (0.3 + wave * 0.2) * (1 - gust * 0.7)
		end
	end)
	local function smoke(c: Candle)
		local s = Ui.picture(holder, "smoke", {
			AnchorPoint = V2(0.5, 1),
			Position = c.flame.Position,
			Size = UDim2.fromOffset(44, 40),
			ImageTransparency = 0.1,
			ZIndex = 4,
		})
		Ui.tween(s, 1.8, { Size = UDim2.fromOffset(96, 170) }, Enum.EasingStyle.Quad)
		Ui.tween(s, 1.8, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(1.9, function()
			s:Destroy()
		end)
	end
	local self = { root = root }
	function self.set(n: number, quiet: boolean?)
		for i, c in list do
			local on = i <= n
			if on ~= c.on then
				c.on = on
				if on then
					c.size:to(1, 0.3, 0.3)
					if not quiet then
						Sound.play("light", 0.5)
					end
				else
					c.size:to(0, 0.12)
					smoke(c)
				end
			end
		end
	end
	function self.duck()
		duck = 1
	end
	function self.show(on: boolean)
		if on then
			shown:to(1, 0.32, 0.08)
		else
			shown:to(0, 0.17)
		end
	end
	return self
end

return Nerves
