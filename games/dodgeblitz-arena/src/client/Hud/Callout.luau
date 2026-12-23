--!strict
-- One slanted word at a time, slapped on a brush stroke in the lane between the score and the court.
-- The middle of the screen belongs to the game: word and second line together end above 24% of the height.
local Client = script.Parent.Parent :: Instance
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Screen = require(Kit:WaitForChild("Screen", 10) :: ModuleScript) :: any
local Images = require(Client:WaitForChild("Images", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any

local Callout = {
	changed = function(_up: boolean) end, -- the news strip shares this lane and steps aside
}

local WORD, PLATE, WORD_Y = 62, 70, 38 -- letters, brush height and the middle of the word at size 1
local SUB, STRIP = 25, 32

local holder: Frame
local root: Frame
local brush: ImageLabel
local word: TextLabel
local echo: TextLabel -- the offset print behind the word
local sub: TextLabel
local token = 0
local flash: ImageLabel
local vignette: ImageLabel
local backLabel: TextLabel
local strip: ImageLabel
local lines: ImageLabel

function Callout.init(layer: ScreenGui, full: ScreenGui)
	holder = Theme.make("Frame", {
		Name = "Callout",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.108),
		Size = UDim2.fromOffset(1100, 112),
		Parent = layer,
	})
	Screen.autoScale(holder, 0.52)
	root = Theme.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(1, 1),
		Rotation = -2,
		Visible = false,
		Parent = holder,
	})
	brush = Theme.panel(
		root,
		Theme.brush(Color3.new(1, 1, 1), 11),
		UDim2.fromOffset(500, PLATE),
		UDim2.new(0.5, 0, 0, WORD_Y)
	)
	brush.AnchorPoint = Vector2.new(0.5, 0.5)
	echo = Theme.text(root, "big", "", WORD, Theme.ink, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 4, 0, WORD_Y + 3),
		Size = UDim2.new(1, 0, 0, PLATE),
	})
	word = Theme.text(root, "big", "", WORD, Theme.paper, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, WORD_Y - 1),
		Size = UDim2.new(1, 0, 0, PLATE),
	})
	Theme.stroke(word, Theme.ink, 4, true)
	strip = Theme.panel(root, Theme.brush(Theme.ink, 5), UDim2.fromOffset(300, STRIP), UDim2.fromScale(0.52, 0))
	strip.AnchorPoint = Vector2.new(0.5, 0.5)
	sub = Theme.text(root, "marker", "", SUB, Theme.paper, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(700, STRIP),
	})
	vignette = Theme.make("ImageLabel", {
		Name = "Edge",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ImageTransparency = 1,
		ZIndex = 0,
		Parent = full,
	})
	Images.apply(vignette, "vignette")
	lines = vignette:Clone()
	lines.Parent = full
	Images.apply(lines, "speed")
	flash = vignette:Clone()
	flash.Parent = full
	Images.apply(flash, "vignette")
	backLabel = Theme.text(layer, "big", "", 60, Theme.paper, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.72),
		Size = UDim2.fromOffset(600, 80),
		Visible = false,
	})
	Screen.autoScale(backLabel, 0.6)
	Theme.stroke(backLabel, Theme.ink, 5, true)
end

function Callout.say(text: string, color: Color3, subText: string?, size: number?)
	token += 1
	local mine = token
	local k = math.clamp(size or 1, 0.85, 1.12)
	Callout.changed(true)
	root.Visible = true
	word.Text, echo.Text = text, text
	word.TextSize = WORD * k
	echo.TextSize = WORD * k
	local pale = color == Theme.paper
	brush.ImageColor3 = if pale then Theme.ink else color
	sub.Text = subText or ""
	local w = math.clamp(#text * 37 * k + 84, 180, 900)
	brush.Size = UDim2.fromOffset(w * 0.3, PLATE * k)
	Motion.spring(brush, { Size = UDim2.fromOffset(w, PLATE * k) }, 6.5, 0.6)
	local s = Motion.scaleOf(word)
	local s2 = Motion.scaleOf(echo)
	s.Scale, s2.Scale = 1.6, 1.6
	Motion.spring(s, { Scale = 1 }, 6, 0.5)
	Motion.spring(s2, { Scale = 1 }, 4.6, 0.5)
	for _, o in { word, echo, sub } do
		o.TextTransparency = 0
		local st = o:FindFirstChildOfClass("UIStroke")
		if st then
			st.Transparency = 0
		end
	end
	brush.ImageTransparency = 0
	strip.Visible = subText ~= nil
	strip.ImageTransparency = 0
	local y = WORD_Y + (PLATE * k + STRIP) / 2 - 4 -- always clear of the letters above it
	strip.Position = UDim2.new(0.52, 0, 0, y)
	strip.Size = UDim2.fromOffset(60, STRIP)
	Motion.spring(strip, { Size = UDim2.fromOffset(#(subText or "") * 15 + 56, STRIP) }, 5, 0.6)
	sub.Position = UDim2.new(0.62, 0, 0, y)
	Motion.spring(sub, { Position = UDim2.new(0.52, 0, 0, y) }, 4, 0.6)
	task.delay(0.75 + 0.45 * k + (if subText then 0.35 else 0), function()
		if token ~= mine then
			return
		end
		Motion.tween(strip, 0.15, { ImageTransparency = 1 })
		Motion.tween(brush, 0.18, { ImageTransparency = 1, Size = UDim2.fromOffset(w * 1.1, 34) })
		for _, o in { word, echo, sub } do
			Motion.tween(o, 0.15, { TextTransparency = 1 })
			local st = o:FindFirstChildOfClass("UIStroke")
			if st then
				Motion.tween(st, 0.15, { Transparency = 1 })
			end
		end
		task.delay(0.2, function()
			if token == mine then
				root.Visible = false
				Callout.changed(false)
			end
		end)
	end)
end

-- Comic speed lines round the edge of the picture.
function Callout.rays(color: Color3, seconds: number)
	lines.ImageColor3 = color
	lines.ImageTransparency = 0.15
	lines.AnchorPoint = Vector2.new(0.5, 0.5)
	lines.Position = UDim2.fromScale(0.5, 0.5)
	lines.Size = UDim2.fromScale(1.05, 1.05)
	Motion.tween(lines, seconds, { ImageTransparency = 1, Size = UDim2.fromScale(1.5, 1.5) })
end

function Callout.edge(color: Color3, strength: number, seconds: number)
	flash.ImageColor3 = color
	flash.ImageTransparency = 1 - strength
	Motion.tween(flash, seconds, { ImageTransparency = 1 })
end

-- A steady glow round the edges while you hold the one-hit ball.
local heatColored = false
function Callout.heat(on: boolean)
	if not on and vignette.ImageTransparency >= 0.999 then
		return
	end
	if not heatColored then
		heatColored = true
		vignette.ImageColor3 = Theme.gold
	end
	local goal = if on then 0.45 + math.sin(os.clock() * 7) * 0.14 else 1
	local nextAlpha = vignette.ImageTransparency + (goal - vignette.ImageTransparency) * 0.2
	if not on and nextAlpha >= 0.995 then
		nextAlpha = 1
	end
	vignette.ImageTransparency = nextAlpha
end

local koAt: number? = nil
function Callout.ko(on: boolean, seconds: number)
	if not on then
		if koAt ~= nil or backLabel.Visible then
			koAt = nil
			backLabel.Visible = false
		end
		return
	end
	koAt = koAt or os.clock() + seconds
	local left = math.max(1, math.ceil((koAt :: number) - os.clock()))
	local text = "BACK IN " .. left
	if not backLabel.Visible then
		backLabel.Visible = true
	end
	if backLabel.Text ~= text then
		backLabel.Text = text
		Motion.pop(backLabel, 1.6)
	end
end

return Callout
