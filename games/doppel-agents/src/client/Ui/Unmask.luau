--!strict
-- The unmasking: the party is over, the lights come up on the people who stood beside you, and the masks lift.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Looks = require(ReplicatedStorage.Shared.Sim.Looks)
local Client = script.Parent.Parent
local Kit = Client.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Stage = require(Kit.Stage)
local Cast = require(Client.Cast)
local P = require(Client.Palette)
local Cut = require(script.Parent.Cut)
local Sounds = require(script.Parent.Sounds)

local Unmask = {}
local CENTER = Enum.TextXAlignment.Center
local FLOOR = Color3.fromRGB(58, 14, 27)
local FAR = Color3.fromRGB(38, 13, 27)
local gui: ScreenGui? = nil
local skip = false

local function arch(x: number, w: number, top: number, base: number): { number }
	return {
		x,
		base,
		x,
		top + w * 0.42,
		x + w * 0.12,
		top + w * 0.17,
		x + w * 0.34,
		top + 3,
		x + w * 0.62,
		top,
		x + w * 0.88,
		top + w * 0.18,
		x + w,
		top + w * 0.44,
		x + w,
		base,
	}
end

-- The ballroom after midnight: far wall, three arches, a chequered floor.
local function room(parent: Instance?): ImageLabel
	local layers: { Cut.Layer } = { { poly = { 0, 0, 800, 0, 800, 450, 0, 450 }, color = FAR } }
	for i = 0, 2 do
		table.insert(
			layers,
			{ poly = arch(118 + i * 204, 156, 62, 356), color = Color3.fromRGB(30, 9, 24), shadow = 5 }
		)
		table.insert(
			layers,
			{ poly = arch(134 + i * 204, 124, 82, 356), color = Color3.fromRGB(66, 20, 48), grain = 1 }
		)
	end
	table.insert(layers, { poly = { 0, 344, 400, 338, 800, 346, 800, 450, 0, 450 }, color = FLOOR, shadow = 4 })
	-- Tiles run to one vanishing point, like everything on a poster.
	for row = 0, 2 do
		local y0, y1 = 348 + row * row * 9 + row * 16, 348 + (row + 1) * (row + 1) * 9 + (row + 1) * 16
		for i = -7, 7 do
			if (i + row) % 2 == 0 then
				local function at(k: number, y: number): number
					return 400 + k * (y - 250) * 0.62
				end
				table.insert(layers, {
					poly = { at(i, y0), y0, at(i + 1, y0), y0, at(i + 1, y1), y1, at(i, y1), y1 },
					color = P.burgundy,
					grain = 1,
				})
			end
		end
	end
	return Cut.picture(parent, "unmaskRoom", 800, 450, layers, 1)
end

local function curtain(parent: Instance?, right: boolean): ImageLabel
	local layers: { Cut.Layer } = {
		{ poly = { 0, 0, 226, 0, 196, 120, 148, 236, 92, 318, 112, 450, 0, 450 }, color = P.wine, shadow = 6 },
		{ poly = { 0, 0, 176, 0, 150, 116, 104, 226, 62, 312, 78, 450, 0, 450 }, color = P.burgundy, shadow = 4 },
		{ poly = { 0, 0, 104, 0, 88, 130, 52, 236, 26, 316, 34, 450, 0, 450 }, color = P.wine, shadow = 4 },
		{ poly = { 0, 300, 116, 304, 112, 328, 0, 330 }, color = P.ochre, shadow = 3 },
	}
	if right then
		for _, layer in layers do
			local poly = layer.poly :: { number }
			for k = 1, #poly, 2 do
				poly[k] = 230 - poly[k]
			end
		end
	end
	return Cut.picture(parent, "unmaskCurtain" .. (if right then "R" else "L"), 230, 450, layers, 1.4)
end

local function beam(parent: Instance?): ImageLabel
	return Cut.picture(parent, "unmaskBeam", 230, 420, {
		{ poly = { 92, 0, 138, 0, 222, 396, 8, 396 }, color = P.ochre, alpha = 0.34, grain = 0.6 },
		{ oval = { 115, 392, 110, 22 }, color = P.ochre, alpha = 0.85 },
	}, 1)
end

local function mask(parent: Instance?): ImageLabel
	local function eye(x: number): { number }
		return { x, 30, x + 16, 20, x + 34, 25, x + 38, 36, x + 20, 43, x + 5, 40 }
	end
	return Cut.picture(parent, "unmaskMask", 150, 74, {
		{
			poly = { 4, 12, 36, 4, 75, 16, 114, 3, 146, 12, 140, 44, 116, 60, 90, 54, 75, 38, 60, 54, 32, 61, 10, 44 },
			color = P.ivory,
			shadow = 5,
			hole = eye(24),
			hole2 = eye(88),
		},
		{ poly = { 75, 16, 82, 28, 75, 40, 68, 28 }, color = P.red },
	}, 2)
end

Unmask.mask = mask

local function plate(parent: Instance?, color: Color3, seed: number): ImageLabel
	return Cut.scrap(parent, { w = 372, h = 112, color = color, seed = seed, jag = 7, cuts = 2, shadow = 6 })
end

function Unmask.warm()
	room(nil):Destroy()
	curtain(nil, false):Destroy()
	curtain(nil, true):Destroy()
	beam(nil):Destroy()
	mask(nil):Destroy()
	for i = 1, 3 do
		plate(nil, P.ivory, 70 + i):Destroy()
	end
	Cut.ready("AGENTMPIVSRLBKOXYWUJDH")
end

function Unmask.open(): boolean
	return gui ~= nil
end

function Unmask.skip()
	skip = true
end

function Unmask.close()
	local g = gui
	gui = nil
	if g then
		g:Destroy()
	end
end

-- list: { look, who, name?, seconds }, the closest rival last. Yields nothing; calls done when the lights go.
function Unmask.play(list: { any }, done: () -> ())
	Unmask.close()
	if #list == 0 then
		done()
		return
	end
	skip = false
	local g = Screen.layer("Unmask", 72, true)
	gui = g
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.BorderSizePixel = 0
	back.BackgroundColor3 = FAR
	back.Size = UDim2.fromScale(1, 1)
	back.Active = true
	back.Parent = g
	local wall = room(back)
	wall.AnchorPoint = Vector2.new(0.5, 0.5)
	wall.Position = UDim2.fromScale(0.5, 0.5)
	wall.ScaleType = Enum.ScaleType.Crop
	wall.Size = UDim2.fromScale(1, 1)

	local art = Cut.box(back, 1600, 900)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	local fit = Instance.new("UIScale")
	fit.Parent = art
	local v = Screen.viewport()
	fit.Scale = math.min(v.X / 1600, v.Y / 900)

	-- Drawn shut, then hauled apart.
	for side = 0, 1 do
		local c = curtain(back, side == 1)
		c.AnchorPoint = Vector2.new(side, 0)
		c.Size = UDim2.new(0, v.Y * 0.511, 1, 0)
		c.ZIndex = 5
		local inward = if side == 0 then 1 else -1
		c.Position = UDim2.new(side, inward * v.X * 0.16, 0, 0)
		Motion.spring(c, { Position = UDim2.new(side, -inward * v.Y * 0.1, 0, 0) }, 1.6, 0.8)
	end

	local title = Cut.words(art, "WHO WAS BESIDE YOU", 92, { P.ivory, P.ivory, P.ivory, P.ochre }, 8, 0.8)
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.fromOffset(800, 34)
	title.ZIndex = 8
	local ts = Motion.scaleOf(title)
	ts.Scale = 0.7
	Motion.spring(ts, { Scale = 1 }, 4, 0.6)
	Sfx.play("paperAway")

	local people: { () -> () } = {}
	local gap = if #list == 3 then 430 else 500
	for i, who in list do
		local x = 800 + (i - (#list + 1) / 2) * gap
		local spot = Cut.box(art, 440, 800, x - 220, 60)
		spot.ZIndex = 3
		local light = beam(spot)
		light.Size = UDim2.fromOffset(440, 770)
		light.ImageTransparency = 1
		local figure = Cut.box(spot, 400, 520, 20, 176)
		figure.ZIndex = 2
		local look = Looks.decode(who.look)
		local view: ViewportFrame? = nil
		if look then
			local model = Cast.portrait(look)
			local vf = Stage.show(figure, model, { yaw = 180 + 9 * (i - 2), pitch = 2, zoom = 1 })
			model:Destroy()
			vf.LightDirection = Vector3.new(0.5, -0.8, 0.9)
			vf.ImageColor3 = Color3.fromRGB(16, 12, 22)
			view = vf
		end
		local cover = mask(figure)
		cover.AnchorPoint = Vector2.new(0.5, 0.5)
		cover.Size = UDim2.fromOffset(112, 55)
		cover.Position = UDim2.fromOffset(200, 74)
		cover.ZIndex = 6
		figure.Position = UDim2.fromOffset(20, 900)
		Motion.spring(figure, { Position = UDim2.fromOffset(20, 176) }, 2.2 - i * 0.15, 0.8)

		table.insert(people, function()
			local rival = who.name ~= nil
			light.ImageTransparency = 0
			Sfx.play("spotlight")
			Motion.pop(light, 0.06)
			if view then
				Motion.tween(view, 0.12, { ImageColor3 = Color3.new(1, 1, 1) })
			end
			local card = plate(spot, if rival then P.ochre else P.ivory, 70 + i)
			card.AnchorPoint = Vector2.new(0.5, 0)
			card.Position = UDim2.fromOffset(220, 684)
			card.Rotation = ({ -2, 1.5, -1.5 })[i]
			card.ZIndex = 7
			Cut.head(card, who.who, 34, P.ink, { x = 10, y = 6, w = 350, h = 46, align = CENTER })
			Cut.typed(
				card,
				string.format("beside you for %s", Cut.clock(who.seconds)),
				25,
				P.ink,
				{ x = 10, y = 56, w = 350, h = 40, align = CENTER }
			)
			local cs = Motion.scaleOf(card)
			cs.Scale = 0
			Motion.spring(cs, { Scale = 1 }, 5, 0.6)
			task.wait(if skip then 0 else 0.62)
			if gui ~= g then
				return
			end
			-- The mask goes up and away.
			Sfx.play("unmask")
			Sounds.reveal(rival, i)
			Motion.tween(cover, 0.42, {
				Position = UDim2.fromOffset(if i % 2 == 0 then 330 else 70, -60),
				Rotation = if i % 2 == 0 then 38 else -38,
				ImageTransparency = 1,
			})
			task.wait(0.16)
			if gui ~= g then
				return
			end
			local tag = Cut.box(spot, 440, 92, 0, 596)
			tag.ZIndex = 9
			if rival then
				local strip =
					Cut.scrap(tag, { w = 330, h = 88, color = P.red, seed = 80 + i, jag = 8, cuts = 1, shadow = 6 })
				strip.Position = UDim2.fromOffset(55, 0)
				local over = Cut.scrap(tag, { w = 96, h = 32, color = P.ink, seed = 86 + i, jag = 4, shadow = 3 })
				over.Position = UDim2.fromOffset(40, -20)
				over.ZIndex = 3
				Cut.head(over, "AGENT", 20, P.ivory, { w = 92, h = 28, align = CENTER })
				local name = Cut.words(strip, who.name, 62, { P.ivory, P.ivory, P.ochre }, 4 + i, 0.8)
				name.AnchorPoint = Vector2.new(0.5, 0)
				name.Position = UDim2.fromOffset(165, 14)
				tag.Rotation = -4
				Cut.slam(tag, 2.4)
				Sfx.play("stamp")
				Motion.shake(0.35)
			else
				local strip =
					Cut.scrap(tag, { w = 250, h = 60, color = P.teal, seed = 80, jag = 6, cuts = 1, shadow = 5 })
				strip.Position = UDim2.fromOffset(95, 22)
				Cut.head(strip, "ONLY A GUEST", 34, P.ivory, { w = 246, h = 54, align = CENTER })
				tag.Rotation = 3
				Cut.slam(tag, 1.6)
				Sfx.play("snap")
			end
			task.wait(if skip then 0 else 0.5)
		end)
	end

	local press = UserInputService.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.E
			or input.KeyCode == Enum.KeyCode.ButtonX
			or input.KeyCode == Enum.KeyCode.ButtonA
		then
			skip = true
		end
	end)
	task.spawn(function()
		local function hold(seconds: number)
			local till = os.clock() + seconds
			while os.clock() < till and gui == g and not skip do
				task.wait()
			end
		end
		task.wait(0.35)
		Sfx.play("slowSnap")
		task.wait(0.55)
		for _, person in people do
			if gui == g then
				person()
			end
		end
		skip = false
		hold(1.1)
		press:Disconnect()
		if gui == g then
			done()
			gui = nil
			task.wait(0.35)
			g:Destroy()
		end
	end)
end

return Unmask
