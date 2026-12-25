--!strict
--[[ StageLife: what moves in the open picture of the stage screen, made of plain frames: smoke, light on water, bubbles, a cloud.
Slow, and nothing blinks: everything comes and goes over seconds.
  local life = StageLife.new(stage, parent)      life.step(dt, w, h, shown)      life.remove() ]]
local StageLife = {}
export type Life = { step: (number, number, number, number) -> (), remove: () -> () }

local hex = Color3.fromHex
type Bit = { f: GuiObject, age: number, long: number, x: number, y: number, size: number, seed: number }

local function round(parent: Instance, colour: Color3): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = colour
	f.BackgroundTransparency = 1
	Instance.new("UICorner", f).CornerRadius = UDim.new(0.5, 0)
	f.ZIndex = 2
	f.Parent = parent
	return f
end
-- up, stays, down: 0 to 1 and back
local function swell(t: number): number
	return math.sin(math.clamp(t, 0, 1) * math.pi)
end

-- of each stage: which kind, how many, and where in the picture (x0, y0, x1, y1 as shares of it)
local KINDS: { { { any } } } = {
	{ { "smoke", 5, 0.378, 0.05 }, { "smoke", 4, 0.512, 0.052 } },
	{ { "glint", 16, 0.42, 0.64, 0.98, 0.94 }, { "glint", 5, 0.05, 0.8, 0.4, 0.95 } },
	{ { "bubble", 9, 0.5, 0.5, 0.62, 0.78 }, { "bubble", 6, 0.86, 0.55, 0.97, 0.9 } },
	{ { "cloud", 1, 0.5, 0.86 } },
	{ { "bubble", 8, 0.3, 0.68, 0.42, 0.86 }, { "glint", 8, 0.03, 0.605, 0.6, 0.66 } },
}

function StageLife.new(stage: number, parent: Frame): Life
	local rng = Random.new(stage * 31)
	local bits: { { kind: string, area: { any }, b: Bit } } = {}
	local clouds: { { f: CanvasGroup, x: number, y: number } } = {}
	local made: { Instance } = {}
	local function again(b: Bit, area: { any })
		b.age = 0
		b.x = rng:NextNumber(area[3], area[5] or area[3])
		b.y = rng:NextNumber(area[4], area[6] or area[4])
		b.size, b.seed = rng:NextNumber(0.6, 1.3), rng:NextNumber(0, 6)
	end
	for _, area in KINDS[stage] or {} do
		local kind = area[1]
		if kind == "cloud" then
			local g = Instance.new("CanvasGroup")
			g.AnchorPoint = Vector2.new(0.5, 0.5)
			g.BackgroundTransparency = 1
			g.GroupTransparency = 1
			g.ZIndex = 2
			for _, q in
				{
					{ 0.5, 0.66, 0.92, 0.42 },
					{ 0.32, 0.5, 0.3, 0.56 },
					{ 0.56, 0.4, 0.34, 0.7 },
					{ 0.75, 0.56, 0.26, 0.46 },
				}
			do
				local f = round(g, hex("F8D3B4"))
				f.Position, f.Size = UDim2.fromScale(q[1], q[2]), UDim2.fromScale(q[3], q[4])
				f.BackgroundTransparency = 0
			end
			g.Parent = parent
			table.insert(made, g)
			table.insert(clouds, { f = g, x = area[3], y = area[4] })
		else
			for i = 1, area[2] do
				local f = round(
					parent,
					if kind == "smoke" then hex("F7DCCB") elseif kind == "glint" then hex("FFEBCB") else hex("DFFFF7")
				)
				if kind == "bubble" then
					local rim = Instance.new("UIStroke")
					rim.Color, rim.Thickness, rim.Transparency = hex("EFFFFA"), 1.5, 1
					rim.Parent = f
					local spot = round(f, hex("FFFFFF"))
					spot.Name = "Spot"
					spot.Position, spot.Size = UDim2.fromScale(0.32, 0.3), UDim2.fromScale(0.24, 0.24)
				end
				local b: Bit = {
					f = f,
					age = 0,
					long = if kind == "smoke" then 7 elseif kind == "glint" then 6 else 9,
					x = 0,
					y = 0,
					size = 1,
					seed = 0,
				}
				again(b, area)
				b.age = b.long * (i - 1) / area[2] -- already on their way when the picture opens
				table.insert(made, f)
				table.insert(bits, { kind = kind, area = area, b = b })
			end
		end
	end
	local clock = 0
	return {
		step = function(dt, w, h, shown)
			clock += dt
			local u = h / 900
			for _, x in bits do
				local b = x.b
				b.age += dt
				if b.age > b.long then
					again(b, x.area)
				end
				local t = b.age / b.long
				if x.kind == "smoke" then
					local r = (13 + t * 34) * b.size * u
					b.f.Position = UDim2.new(b.x, (t * 34 + math.sin(b.seed + t * 3) * 6) * u, b.y, -t * 74 * u)
					b.f.Size = UDim2.fromOffset(r, r)
					b.f.BackgroundTransparency = 1 - 0.34 * swell(t ^ 0.6) * shown
				elseif x.kind == "glint" then
					-- the further down, the nearer: longer strokes
					local near = 0.5 + (b.y - x.area[4]) / math.max(0.05, x.area[6] - x.area[4])
					local long = (34 + 60 * near) * b.size * (0.7 + 0.3 * swell(t)) * u
					b.f.Position = UDim2.new(b.x, math.sin(clock * 0.4 + b.seed) * 9 * u, b.y, 0)
					b.f.Size = UDim2.fromOffset(long, math.max(1.5, 2.6 * near * u))
					b.f.BackgroundTransparency = 1 - 0.42 * swell(t) * shown
				else
					local r = 15 * b.size * (0.8 + t * 0.4) * u
					b.f.Position = UDim2.new(b.x, math.sin(clock * 1.1 + b.seed) * 7 * u, b.y - t * 0.3, 0)
					b.f.Size = UDim2.fromOffset(r, r)
					local k = swell(t) ^ 0.5 * shown
					b.f.BackgroundTransparency = 1 - 0.22 * k
					local rim = b.f:FindFirstChildOfClass("UIStroke")
					local spot = b.f:FindFirstChild("Spot")
					if rim then
						rim.Transparency = 1 - 0.6 * k
					end
					if spot then
						(spot :: Frame).BackgroundTransparency = 1 - 0.8 * k
					end
				end
			end
			for _, c in clouds do
				c.f.Size = UDim2.fromOffset(430 * u, 150 * u)
				c.f.Position = UDim2.new(c.x, math.sin(clock * 0.07) * w * 0.22, c.y, math.sin(clock * 0.19) * 5 * u)
				c.f.GroupTransparency = 1 - 0.5 * shown
			end
		end,
		remove = function()
			for _, o in made do
				o:Destroy()
			end
		end,
	}
end

return StageLife
