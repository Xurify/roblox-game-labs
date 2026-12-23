--!strict
-- The photograph: a viewfinder closes in, the room freezes into a black-and-white print with a white
-- border, and whoever moved is ringed in grease pencil.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local P = require(script.Parent.Parent.Palette)
local Cut = require(script.Parent.Cut)
local Config = require(ReplicatedStorage.Shared.Config)

local WHITE = Color3.new(1, 1, 1)
local CENTER = Enum.TextXAlignment.Center

local Photograph = {}

function Photograph.create(onHud: (shown: boolean) -> ()): any
	local gui = Screen.layer("Photograph", 34, true)
	local wash = Instance.new("ColorCorrectionEffect")
	wash.Name = "Photograph"
	wash.Enabled = false
	wash.Parent = Lighting

	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.fromRGB(255, 250, 238)
	flash.BorderSizePixel = 0
	flash.BackgroundTransparency = 1
	flash.ZIndex = 20
	flash.Parent = gui

	-- Four paper corners of a viewfinder.
	local finder = Instance.new("Frame")
	finder.AnchorPoint = Vector2.new(0.5, 0.5)
	finder.Position = UDim2.fromScale(0.5, 0.5)
	finder.BackgroundTransparency = 1
	finder.Visible = false
	finder.Parent = gui
	for i = 0, 3 do
		local c = Cut.picture(finder, "finder", 120, 120, {
			{ poly = { 4, 4, 112, 6, 110, 24, 25, 23, 24, 110, 6, 113 }, color = P.ivory, shadow = 4 },
		}, 1.4)
		c.AnchorPoint = Vector2.new(0.5, 0.5)
		c.Rotation = i * 90
		c.Position = UDim2.fromScale(if i == 1 or i == 2 then 1 else 0, if i >= 2 then 1 else 0)
	end

	-- The white border of the print, wide at the foot like a real one, with the caption typed on it.
	local border: { { frame: ImageLabel, home: UDim2, away: UDim2 } } = {}
	local function side(key: string, size: UDim2, home: UDim2, away: UDim2, seed: number)
		local wide = size.X.Scale > size.Y.Scale
		local w, h = if wide then 800 else 80, if wide then 120 else 600
		local i = Cut.picture(gui, key, w, h, {
			{ poly = Cut.outline(4, 4, w - 8, h - 8, seed, 3, 2), color = P.ivory, shadow = 5 },
		}, 1)
		i.Size = size
		i.Position = away
		i.ZIndex = 4
		i.Visible = false
		table.insert(border, { frame = i, home = home, away = away })
	end
	side("printL", UDim2.fromScale(0.05, 1.1), UDim2.fromScale(-0.012, -0.05), UDim2.fromScale(-0.08, -0.05), 3)
	side("printR", UDim2.fromScale(0.05, 1.1), UDim2.fromScale(0.962, -0.05), UDim2.fromScale(1.03, -0.05), 4)
	side("printT", UDim2.fromScale(1.04, 0.09), UDim2.fromScale(-0.02, -0.025), UDim2.fromScale(-0.02, -0.12), 5)
	side("printB", UDim2.fromScale(1.04, 0.2), UDim2.fromScale(-0.02, 0.83), UDim2.fromScale(-0.02, 1.03), 6)
	local caption = Cut.box(gui, 760, 90)
	caption.AnchorPoint = Vector2.new(0.5, 0.5)
	caption.Position = UDim2.fromScale(0.5, 0.915)
	caption.ZIndex = 6
	caption.Visible = false
	Screen.autoScale(caption, 0.62)
	local big = Cut.head(caption, "", 48, P.ink, { w = 760, h = 54, align = CENTER })
	local small = Cut.typed(caption, "", 22, P.burgundy, { y = 54, w = 760, h = 30, align = CENTER })
	big.ZIndex, small.ZIndex = 6, 6

	local turn = 0
	local rings: { [Model]: BillboardGui } = {}
	local self = {}

	local function frame(on: boolean, time: number)
		for _, b in border do
			b.frame.Visible = true
			Motion.tween(b.frame, time, { Position = if on then b.home else b.away })
		end
		if not on then
			caption.Visible = false
		end
	end

	-- The warning: three clicks while the viewfinder closes in on you.
	function self.pose(seconds: number)
		turn += 1
		local mine = turn
		finder.Visible = true
		finder.Size = UDim2.fromScale(1.25, 1.25)
		Motion.tween(finder, seconds, { Size = UDim2.fromScale(0.62, 0.66) }, Enum.EasingStyle.Linear)
		for i = 0, 2 do
			task.delay(i * seconds / 3, function()
				if turn == mine then
					Sfx.play("wind")
					Motion.impulse(Motion.scaleOf(finder), "Scale", -1.2, 5, 0.5)
				end
			end)
		end
		-- The heist can end before the shutter does.
		task.delay(seconds + 2, function()
			if turn == mine then
				self.close()
			end
		end)
	end

	function self.open(seconds: number)
		turn += 1
		local mine = turn
		finder.Visible = false
		onHud(false)
		wash.Enabled = true
		wash.Saturation, wash.Contrast, wash.Brightness = 0, 0, 0
		wash.TintColor = WHITE
		Motion.tween(wash, 0.18, { Saturation = -1, Contrast = 0.32, TintColor = Color3.fromRGB(255, 246, 228) })
		frame(true, 0.22)
		big.Text = "HOLD STILL"
		small.Text = "Whoever moves is not a guest"
		caption.Visible = true
		Cut.slam(caption, 1.25)
		Sfx.play("wind")
		-- Never leave a player in a picture if the flash gets lost on the way.
		task.delay(seconds + 3, function()
			if turn == mine then
				self.close()
			end
		end)
	end

	function self.close()
		if not finder.Visible and not wash.Enabled then
			return
		end
		turn += 1
		finder.Visible = false
		frame(false, 0.3)
		Motion.tween(wash, 0.35, { Saturation = 0, Contrast = 0, Brightness = 0, TintColor = WHITE })
		local mine = turn
		onHud(true)
		task.delay(0.4, function()
			if turn == mine then
				wash.Enabled = false
				for _, b in border do
					b.frame.Visible = false
				end
			end
		end)
	end

	function self.flash(result: string, rivals: number)
		turn += 1
		local mine = turn
		Sfx.play("shutter")
		flash.BackgroundTransparency = 0
		Motion.tween(flash, 0.55, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
		if not wash.Enabled then
			return
		end
		big.Text = if result == "moved" then "YOU MOVED" elseif result == "still" then "PERFECT" else "SMILE"
		big.TextColor3 = if result == "moved" then P.red else P.ink
		local tail = if result == "still" then "  +" .. Config.Photo.Cred .. " cred" else ""
		small.Text = if rivals > 0
			then "Somebody here is not a guest." .. tail
			elseif result == "moved" then "Everybody saw it"
			else "Not one good photograph of you." .. tail
		-- The pencil rings land a moment after the flash: say only what the print really shows.
		if rivals > 0 then
			task.delay(0.12, function()
				local cam = workspace.CurrentCamera
				local seen = 0
				for model in rings do
					if cam and model ~= Players.LocalPlayer.Character then
						local _, on = cam:WorldToViewportPoint(model:GetPivot().Position)
						if on then
							seen += 1
						end
					end
				end
				small.Text = (
					if seen > 1
						then seen .. " of them are not guests. Take a mask!"
						elseif seen == 1 then "One of them is not a guest. Take the mask!"
						else "A rival moved behind your back!"
				) .. tail
			end)
		end
		Cut.slam(caption, 1.3)
		task.delay(if rivals > 0 then 1.35 else 1.2, function()
			big.TextColor3 = P.ink
			if turn == mine then
				self.close()
			end
		end)
	end

	-- Grease pencil round whoever came out blurred.
	function self.ring(model: Model, seconds: number)
		local root = model:FindFirstChild("HumanoidRootPart")
		if not (root and root:IsA("BasePart")) then
			return
		end
		local me = model == Players.LocalPlayer.Character
		local b = Instance.new("BillboardGui")
		b.Name = "Moved"
		b.Size = UDim2.fromScale(7.4, 9.4)
		b.StudsOffsetWorldSpace = Vector3.new(0, 0.7, 0)
		b.AlwaysOnTop = true
		b.LightInfluence = 0
		b.ResetOnSpawn = false
		b.MaxDistance = 130
		b.Adornee = root
		local pencil = Cut.picture(b, "pencil", 222, 282, {
			{ oval = { 111, 118, 84, 104 }, color = P.ochre, ring = 9, rough = 0.25, shadow = 3 },
			{ oval = { 115, 114, 89, 107 }, color = P.ochre, ring = 4, rough = 0.5 },
		}, 1.4)
		pencil.Size = UDim2.fromScale(1, 1)
		local tag = Cut.picture(b, "pencilTag", 222, 60, {
			{ poly = { 5, 9, 216, 4, 212, 50, 9, 54 }, color = P.ochre, shadow = 4 },
		}, 1.4)
		tag.Size = UDim2.fromScale(1, 0.2)
		tag.AnchorPoint = Vector2.new(0.5, 0)
		tag.Position = UDim2.fromScale(0.5, 0.78)
		-- Across the hall the ring gets small, but the words must still be readable.
		local least = Instance.new("UISizeConstraint")
		least.MinSize = Vector2.new(128, 30)
		least.Parent = tag
		b.ClipsDescendants = false
		tag.Rotation = -4
		local word = Cut.head(tag, if me then "YOU MOVED" else "NOT A GUEST", 34, P.ink, { align = CENTER })
		word.Size = UDim2.fromScale(0.9, 0.74)
		word.Position = UDim2.fromScale(0.05, 0.12)
		word.TextScaled = true
		b.Parent = gui
		if rings[model] then
			rings[model]:Destroy()
		end
		rings[model] = b
		local s = Motion.scaleOf(pencil)
		s.Scale = 2.2
		pencil.Rotation = 24
		Motion.spring(s, { Scale = 1 }, 5, 0.6)
		Motion.spring(pencil, { Rotation = -5 }, 4, 0.6)
		task.delay(seconds, function()
			if rings[model] ~= b then
				return
			end
			rings[model] = nil
			Motion.tween(s, 0.25, { Scale = 0.05 })
			Motion.tween(tag, 0.2, { ImageTransparency = 1 })
			word.TextTransparency = 1
			task.wait(0.26)
			b:Destroy()
		end)
	end

	function self.unring(model: Model)
		local b = rings[model]
		if b then
			rings[model] = nil
			b:Destroy()
		end
	end

	return self
end

return Photograph
