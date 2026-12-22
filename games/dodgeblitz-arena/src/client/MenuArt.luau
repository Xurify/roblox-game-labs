--!strict
-- The pictures on the menu cards: every item is drawn from the same pieces the match uses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: Folder
local Config = require(Shared:WaitForChild("Config", 10) :: ModuleScript) :: any
local Client = script.Parent
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Mesh = require(Kit:WaitForChild("Mesh", 10) :: ModuleScript) :: any
local Stage = require(Kit:WaitForChild("Stage", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any
local Flat = require((Client:WaitForChild("World", 10) :: Instance):WaitForChild("Flat", 10) :: ModuleScript) :: any
local Images = require(Client:WaitForChild("Images", 10) :: ModuleScript) :: any
local BallArt = require(Client:WaitForChild("BallArt", 10) :: ModuleScript) :: any
local Athlete = require(Client:WaitForChild("Athlete", 10) :: ModuleScript) :: any

local rgb = Color3.fromRGB
local V2, V3 = Vector2.new, Vector3.new

local MenuArt = {}

function MenuArt.rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

function MenuArt.find(id: string?): any
	for _, it in Config.Catalog do
		if it.id == id then
			return it
		end
	end
	return nil
end

function MenuArt.mutation(id: string?): any
	for _, m in Config.Mutations do
		if m.id == id then
			return m
		end
	end
	return nil
end

function MenuArt.sprite(
	parent: Instance,
	name: string,
	color: Color3,
	size: UDim2,
	pos: UDim2,
	alpha: number?
): ImageLabel
	local i = Theme.make("ImageLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = V2(0.5, 0.5),
		Size = size,
		Position = pos,
		ImageColor3 = color,
		ImageTransparency = alpha or 0,
		Parent = parent,
	})
	Images.apply(i, name)
	if name == "dots" then
		-- halftone fades out on two sides, so its square edge never shows
		Theme.make("UIGradient", {
			Rotation = 35,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.3, 1),
				NumberSequenceKeypoint.new(0.85, 0),
				NumberSequenceKeypoint.new(1, 0),
			}),
			Parent = i,
		})
	end
	return i
end

-- A big sharp starburst with an ink edge. Drawn as a mesh, so it stays crisp at any size.
function MenuArt.burst(parent: Instance, color: Color3, size: UDim2): ViewportFrame
	local b = Mesh.new()
	local f = Flat.new(b)
	f:burst(0, 0, 6.4, 10.4, 17, Theme.ink, 3)
	f:layer()
	f:burst(0, 0, 6, 9.7, 17, color, 3)
	f:layer()
	f:burst(0, 0, 3.4, 6, 13, color:Lerp(Theme.paper, 0.35), 5)
	local view = Stage.show(parent, b:build({ color = Color3.new(1, 1, 1) }), {
		pitch = 89.9,
		yaw = 0,
		zoom = 1.35,
		light = Color3.new(0, 0, 0),
		ambient = Color3.new(1, 1, 1),
	})
	view.AnchorPoint = V2(0.5, 0.5)
	view.Position = UDim2.fromScale(0.5, 0.5)
	view.Size = size
	return view
end

local function stops(list: { { any } }): ColorSequence
	-- hard-edged colour bands: { {until, color}, ... }
	local keys = {}
	local at = 0
	for i, s in list do
		table.insert(keys, ColorSequenceKeypoint.new(at, s[2]))
		local stop = s[1]
		table.insert(keys, ColorSequenceKeypoint.new(if i == #list then 1 else stop - 0.002, s[2]))
		at = stop
	end
	return ColorSequence.new(keys)
end

-- A crew flag: rail, cloth in two colours, fringe. Patterns match the ones flown on court.
function MenuArt.crest(
	parent: Instance,
	pattern: string,
	c1: Color3,
	c2: Color3,
	size: UDim2,
	pos: UDim2,
	letters: string?
): Frame
	local f = Theme.make("Frame", {
		Name = "Crest",
		AnchorPoint = V2(0.5, 0.5),
		Size = size,
		Position = pos,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = parent,
	})
	Theme.make("UICorner", { CornerRadius = UDim.new(0, 5), Parent = f })
	Theme.stroke(f, Theme.ink, 3)
	local g = Theme.make("UIGradient", { Parent = f })
	g.Color = ColorSequence.new(c1)
	if pattern == "stripes" then
		local bands = {}
		for i = 1, 6 do
			table.insert(bands, { i / 6, if i % 2 == 1 then c1 else c2 })
		end
		g.Color = stops(bands)
		g.Rotation = 45
	elseif pattern == "split" then
		g.Color = stops({ { 0.5, c1 }, { 1, c2 } })
		g.Rotation = 18
	elseif pattern == "chevron" then
		for side = 0, 1 do
			local half = Theme.make("Frame", {
				Size = UDim2.new(0.5, 1, 1, 0),
				Position = UDim2.fromScale(side * 0.5, 0),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				Parent = f,
			})
			Theme.make("UIGradient", {
				Color = stops({ { 0.34, c1 }, { 0.6, c2 }, { 0.72, c1 }, { 0.84, c2 }, { 1, c1 } }),
				Rotation = if side == 0 then 62 else 118,
				Parent = half,
			})
		end
	elseif pattern == "star" then
		MenuArt.sprite(f, "star", c2, UDim2.fromScale(0.86, 0.86), UDim2.fromScale(0.5, 0.5))
		Theme.make("UIAspectRatioConstraint", { Parent = f:FindFirstChildOfClass("ImageLabel") })
	end
	if letters and letters ~= "" then
		local t = Theme.text(f, "big", letters, 40, Theme.paper, {
			Size = UDim2.fromScale(0.86, 0.4),
			AnchorPoint = V2(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.52),
			TextScaled = true,
			ZIndex = 4,
		})
		Theme.stroke(t, Theme.ink, 4, true)
	end
	-- soft fold so the cloth is not flat
	local fold = Theme.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.ink,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = f,
	})
	Theme.make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.82),
			NumberSequenceKeypoint.new(0.22, 1),
			NumberSequenceKeypoint.new(0.5, 0.86),
			NumberSequenceKeypoint.new(0.74, 1),
			NumberSequenceKeypoint.new(1, 0.74),
		}),
		Rotation = 8,
		Parent = fold,
	})
	return f
end

-- pattern/colours for a shop banner
function MenuArt.bannerOf(it: any): (string, Color3, Color3)
	local c1 = MenuArt.rgb(it.color)
	local c2 = if it.color2 then MenuArt.rgb(it.color2) else Theme.gold
	return it.pattern or (if it.id == "banner_star" then "star" else "stripes"), c1, c2
end

local shelf: Folder? = nil
local function backstage(): Folder
	local s = shelf
	if not s then
		s = Instance.new("Folder");
		(s :: Folder).Name = "Backstage"
		(s :: Folder).Parent = workspace
		shelf = s
	end
	return s :: Folder
end

local model: any
local fitting = false
local function athlete(color: Color3?, dressed: boolean?): Folder
	local stage = backstage()
	if not model then
		local f = Instance.new("Folder")
		f.Name = "Dummy"
		f.Parent = stage
		model = { folder = f, puppet = Athlete.statue(Athlete.dummy or "card", "A", color, f) }
	end
	if not dressed then
		Athlete.redress(model.puppet, "A", color)
	end
	Athlete.stand(model.puppet, CFrame.new(0, -420, 0), 1 / 60, 0.6, {})
	return model.folder
end

local crates: { [string]: MeshPart } = {}
local BOX = {
	common = { rgb(206, 138, 88), Theme.teal },
	rare = { Theme.violet, Theme.gold },
	epic = { Theme.coral, Theme.gold },
}

function MenuArt.crate(tier: string): MeshPart?
	if crates[tier] then
		return crates[tier]
	end
	local c: { any } = BOX[tier] or BOX.common
	local b = Mesh.new()
	b:box(V3(4, 2.4, 3), 0.22, CFrame.new(0, 1.2, 0), c[1])
	b:box(V3(4.24, 1, 3.24), 0.3, CFrame.new(0, 2.85, 0), c[1]:Lerp(Color3.new(1, 1, 1), 0.16))
	for _, x in { -1.35, 1.35 } do
		b:box(V3(0.5, 2.5, 3.16), 0.08, CFrame.new(x, 1.2, 0), c[2])
		b:box(V3(0.56, 1.12, 3.4), 0.1, CFrame.new(x, 2.86, 0), c[2])
	end
	b:box(V3(4.2, 0.24, 3.2), 0.08, CFrame.new(0, 2.32, 0), Theme.ink)
	b:box(V3(1.2, 1.2, 0.3), 0.14, CFrame.new(0, 2.2, 1.62), Theme.paper)
	b:box(V3(0.3, 0.52, 0.12), 0.04, CFrame.new(0, 2.14, 1.82), Theme.ink)
	b:shade({ low = 0.72, tint = Theme.violet, grain = 0.015 })
	local t = b:build({ smooth = 26, name = "Crate" })
	if t then
		crates[tier] = t
	end
	return t
end

-- halftone sunburst behind the art, in the item's own colour
local function backdrop(parent: Instance, color: Color3)
	local h, s, v = color:ToHSV()
	local base = Color3.fromHSV(h, math.clamp(s * 0.62, 0, 0.62), math.clamp(v, 0.72, 1))
	local f = Theme.make("Frame", {
		Name = "Backdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = base,
		BorderSizePixel = 0,
		Parent = parent,
	})
	Theme.make("UICorner", { CornerRadius = UDim.new(0, 5), Parent = f })
	Theme.make("UIGradient", {
		Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(196, 178, 206)),
		Rotation = 68,
		Parent = f,
	})
	MenuArt.sprite(f, "dots", Theme.paper, UDim2.fromScale(0.9, 1.1), UDim2.fromScale(0.72, 0.62), 0.55)
end

function MenuArt.ball(
	parent: Instance,
	kind: string,
	mutation: string?,
	spin: number?,
	zoom: number?,
	skin: Color3?
): ViewportFrame
	local ball = BallArt.make(kind, mutation, 2, backstage(), skin)
	local view = Stage.show(parent, ball.part, { yaw = 28, pitch = 14, spin = spin, zoom = zoom or 1.25 })
	ball.part:Destroy()
	return view
end

local PERK = {
	none = { "circle-slash", Theme.inkSoft },
	sprinter = { "lightning-bolt", Theme.gold },
	anchor = { "hand-grip", Theme.teal },
	slinger = { "hand-throw-arrow-up", Theme.coral },
	phantom = { "eye-slash", Theme.violet },
}

-- Fills `parent` with the picture for a catalogue item or a perk.
function MenuArt.item(parent: Instance, it: any, spin: number?)
	local color = if it.color then MenuArt.rgb(it.color) else Theme.teal
	if it.kind == "skin" then
		local pale = select(2, color:ToHSV()) < 0.2
		backdrop(parent, if pale then Theme.coral else color:Lerp(Theme.violet, 0.45))
		-- a colour nobody has worn yet needs a moment to be sewn
		task.spawn(function()
			for _ = 1, 60 do
				if BallArt.skin(color) then
					break
				end
				task.wait(0.05)
			end
			if parent.Parent then
				MenuArt.ball(parent, "standard", nil, spin or 40, 1.3, color)
			end
		end)
	elseif it.kind == "outfit" then
		backdrop(parent, color:Lerp(Theme.paper, 0.3))
		-- one dummy tries on every kit, so the cards take turns
		task.spawn(function()
			local from = os.clock()
			while fitting and os.clock() - from < 8 do
				task.wait(0.03)
			end
			fitting = true
			athlete(color)
			while model.puppet.building and os.clock() - from < 10 do
				task.wait(0.03)
			end
			local dummy = athlete(nil, true)
			if parent.Parent then
				local view = Stage.show(parent, dummy, { yaw = 205, pitch = 6, zoom = 1.75 })
				-- waist-up portrait
				local cam = view.CurrentCamera
				if cam then
					cam.CFrame = cam.CFrame + V3(0, 1.1, 0)
				end
			end
			fitting = false
		end)
	elseif it.kind == "banner" then
		backdrop(parent, Theme.violet)
		local p, c1, c2 = MenuArt.bannerOf(it)
		local c = MenuArt.crest(parent, p, c1, c2, UDim2.fromScale(0.42, 0.8), UDim2.fromScale(0.5, 0.52))
		c.Rotation = -4
	elseif it.kind == "trail" then
		local c2 = if it.color2 then MenuArt.rgb(it.color2) else color:Lerp(Theme.violet, 0.5)
		backdrop(parent, rgb(74, 60, 124))
		for i, w in { 0.26, 0.14, 0.09 } do
			local bar = Theme.make("Frame", {
				AnchorPoint = V2(1, 0.5),
				Position = UDim2.fromScale(0.7, ({ 0.5, 0.29, 0.73 })[i]),
				Size = UDim2.fromScale(({ 0.68, 0.5, 0.42 })[i], w),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				Rotation = -8,
				Parent = parent,
			})
			Theme.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = bar })
			Theme.make("UIGradient", {
				Color = ColorSequence.new(c2, color),
				Transparency = NumberSequence.new(1, 0),
				Parent = bar,
			})
		end
		local holder = Theme.make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = V2(0.5, 0.5),
			Position = UDim2.fromScale(0.7, 0.46),
			Size = UDim2.fromScale(0.62, 0.8),
			Parent = parent,
		})
		MenuArt.ball(holder, "standard", nil, 60, 1.3)
	else
		local p: { any } = PERK[it.id] or PERK.none
		backdrop(parent, p[2])
		local disc = MenuArt.sprite(parent, "star", p[2], UDim2.fromOffset(112, 112), UDim2.fromScale(0.5, 0.5))
		disc.Rotation = 8
		local icon = Theme.icon(parent, p[1], 54, Theme.paper, Theme.ink)
		icon.AnchorPoint = V2(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
	end
end

return MenuArt
