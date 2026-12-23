--!strict
--[[ Roll: the destination roll: black cloth with cream letters, it winds.
  local roll = Roll.new(parent, wide, tall)    a Frame that fills its parent; wide x tall in units of the letters
  roll.wind(words, seconds?)                   runs through the list and stops at the last one
  Roll.sign(bus: Model?) -> roll?              on the real sign over the windscreen ]]
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)

local Roll = {}
export type Roll = { frame: Frame, wind: (words: { string }, seconds: number?) -> (), stop: () -> () }

function Roll.new(parent: Instance, wide: number, tall: number): Roll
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
			l.Size = UDim2.new(1, -math.floor(wide * 0.05), 0.92, 0)
			l.Position = UDim2.new(0, math.floor(wide * 0.025), i - 1 + 0.05, 0)
			l.FontFace = Look.BIG
			l.TextColor3 = Color3.fromHex("FFE9B8")
			l.TextSize = math.min(100, tall * 0.86)
			l.TextScaled = true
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

local made: { [Instance]: Roll } = {}
function Roll.sign(bus: Instance?): Roll?
	local world = bus or workspace:FindFirstChild("World")
	local face = world and world:FindFirstChild("Sign", true)
	if not face or not face:IsA("BasePart") then
		return nil
	end
	if made[face] then
		return made[face]
	end
	-- the painted moon was only there as long as the bus had no name
	local moon = face.Parent and face.Parent:FindFirstChild("Moon")
	if moon and moon:IsA("BasePart") then
		moon.Transparency = 1
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Roll"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(900, math.floor(900 * face.Size.Y / face.Size.X))
	gui.LightInfluence = 0
	gui.Brightness = 1.5
	gui.MaxDistance = 260
	gui.Parent = face
	local roll = Roll.new(gui, 900, gui.CanvasSize.Y)
	made[face] = roll
	return roll
end

return Roll
