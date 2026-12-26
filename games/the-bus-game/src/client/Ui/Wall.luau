--!strict
--[[ Wall: what hangs on the wall of the bus: a photograph of everybody who became a regular, and the enamel map with 20 lamps.
Go close and look, and the picture leans towards you.
  Wall.photos(kinds, folk)      folk = the passenger module, it sits for the picture
  Wall.map(open, now)
  Wall.step(dt) ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Shelf = require(script.Parent.Shelf)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Wall = {}
type Card = { part: BasePart, home: CFrame, size: Vector3, k: Move.Spring, out: number, big: number, moved: boolean }
local cards: { Card } = {}
local photos: { [string]: Card } = {}
local world: Instance? = nil

local function place(): Instance
	local w = world or workspace:FindFirstChild("World") or workspace
	world = w
	return w
end
local function card(
	name: string,
	at: CFrame,
	size: Vector3,
	pixels: Vector2,
	out: number,
	big: number
): (Card, SurfaceGui)
	local p: BasePart = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = at
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = pixels
	gui.LightInfluence = 0.75
	gui.Brightness = 1.15
	gui.MaxDistance = 60
	gui.Name = name
	-- the engine draws a stage on a wall only when it hangs under PlayerGui
	gui.ResetOnSpawn = false
	gui.Adornee = p
	gui.Parent = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui", 20)
	p.Destroying:Once(function()
		gui:Destroy()
	end)
	p.Parent = place()
	local c: Card =
		{ part = p, home = at, size = size, k = Move.spring(0, 9, 0.72), out = out, big = big, moved = false }
	table.insert(cards, c)
	return c, gui
end

-- between the windows, on both sides, at eye height: { z, side }
local SPOTS = { { -5.75, 1 }, { 0.75, -1 }, { 7.25, 1 }, { 13.75, -1 }, { 0.75, 1 }, { 7.25, -1 } }
function Wall.photos(kinds: { string }, folk: any?)
	for i, kind in kinds do
		if photos[kind] or not SPOTS[i] then
			continue
		end
		local s = SPOTS[i]
		local tilt = (i * 53 % 11) - 5
		local at = CFrame.new(s[2] * 5.72, 5.9, s[1])
			* CFrame.Angles(0, s[2] * math.pi / 2, 0)
			* CFrame.Angles(0, 0, math.rad(tilt))
		local c, gui = card("Photo_" .. kind, at, Vector3.new(1.32, 1.51, 0.05), Vector2.new(196, 224), 1.3, 1.6)
		photos[kind] = c
		Goods.image(gui, "photo", 98, 112).ZIndex = 1
		local pin = Goods.image(gui, "pin", 100, 20, Vector2.new(34, 38))
		pin.ZIndex = 6
		-- until the picture is developed: the stamp of this one
		local stamp = Goods.image(gui, "home_" .. kind, 98, 94, Vector2.new(96, 96))
		stamp.ImageColor3 = Look.CREAM
		stamp.ZIndex = 2
		if folk then
			task.spawn(function()
				local ok, why = pcall(function()
					local view = Instance.new("ViewportFrame")
					view.Name = "Picture"
					view.AnchorPoint = Vector2.new(0.5, 0.5)
					view.Position = UDim2.fromOffset(98, 94)
					view.Size = UDim2.fromOffset(138, 132)
					view.BackgroundTransparency = 1
					view.Ambient = Color3.fromHex("A99A92")
					view.LightColor = Color3.fromHex("FFF0DC")
					view.LightDirection = Vector3.new(0.5, -0.7, 0.8)
					view.ZIndex = 4
					-- the painted cloth behind it, in the colour of its stamp
					local cloth = Instance.new("Frame")
					cloth.Name = "Cloth"
					cloth.AnchorPoint = view.AnchorPoint
					cloth.Position, cloth.Size = view.Position, view.Size
					cloth.BorderSizePixel = 0
					cloth.ZIndex = 3
					local tone = Look.KIND[kind] or Look.TEAL
					local fade = Instance.new("UIGradient")
					fade.Rotation = 90
					fade.Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, tone:Lerp(Look.CREAM, 0.72)),
						ColorSequenceKeypoint.new(0.62, tone:Lerp(Look.CREAM, 0.42)),
						ColorSequenceKeypoint.new(1, tone:Lerp(Look.INK, 0.2)),
					})
					fade.Parent = cloth
					cloth.BackgroundColor3 = Color3.new(1, 1, 1)
					local stage = Instance.new("WorldModel")
					Surface.bare(stage)
					stage.Parent = view
					local holder = Instance.new("Folder")
					holder.Name = "Sitting"
					holder.Parent = ReplicatedStorage
					local f = folk.new(holder, kind, 7 + i, 1)
					f:sit(CFrame.new(0, 0, 0), true)
					-- it takes a moment until all of it is there
					local since = os.clock()
					while os.clock() - since < 14 and #f.model:GetDescendants() < 8 do
						task.wait(0.2)
					end
					-- it looks at me and waves
					local shot = CFrame.lookAt(Vector3.new(-1.6, 4, -8), Vector3.new(0, 3, 0))
					f:mood(1)
					f:wave(9)
					for n = 1, 30 do
						f.t += 0.05
						f:act(0.05)
						f.asleep, f.calm, f.blink = false, 0, 0
						f:pose(0.05, shot, 5)
						f:apply()
						if n % 5 == 0 then
							task.wait()
						end
					end
					local copy = f.model:Clone()
					f:destroy()
					holder:Destroy()
					for _, d in copy:GetDescendants() do
						if
							d:IsA("Light")
							or d:IsA("ParticleEmitter")
							or d:IsA("Sound")
							or d:IsA("Trail")
							or d:IsA("Beam")
						then
							d:Destroy()
						end
					end
					copy.Parent = stage
					local mid, size = copy:GetBoundingBox()
					local cam = Instance.new("Camera")
					cam.FieldOfView = 26
					local tall = math.min(size.Y, 4.2)
					local top = mid.Position.Y + size.Y / 2
					local look = Vector3.new(mid.Position.X, top - tall * 0.52, mid.Position.Z)
					cam.CFrame = CFrame.lookAt(look + Vector3.new(-1.5, 0.5, -tall * 2.15), look)
					cam.Parent = view
					view.CurrentCamera = cam
					cloth.Parent = gui
					view.Parent = gui
					stamp.Visible = false
				end)
				if not ok then
					warn("[Ui] photo: " .. tostring(why))
				end
			end)
		end
	end
	for kind, c in photos do
		if not table.find(kinds, kind) then
			c.part:Destroy()
			local at = table.find(cards, c)
			if at then
				table.remove(cards, at)
			end
			photos[kind] = nil
		end
	end
end

-- ---------------------------------------------------------------- the map
local lamps: { { lamp: ImageLabel, glow: ImageLabel, place: ImageLabel } } = {}
local here = 0
function Wall.map(open: number, now: number)
	if #lamps == 0 then
		local sheet = place():FindFirstChild("LineMap", true)
		if not sheet or not sheet:IsA("BasePart") then
			return
		end
		local at = sheet.CFrame * CFrame.new(0, 0, -0.06)
		local _, gui = card("Map", at, Vector3.new(2.78, 4.18, 0.05), Vector2.new(280, 420), 1.1, 1.35)
		gui.LightInfluence = 0.6
		Goods.image(gui, "map", 140, 210).ZIndex = 1
		for i, p in Shelf.LINE do
			-- the drawing of a place gets its colours when you can go there
			local drawing = Goods.image(gui, "place_" .. i, p.X, p.Y - 28, Vector2.new(36, 36))
			drawing.ZIndex = 4
			local lamp = Goods.image(gui, "bulb_off", p.X, p.Y)
			lamp.ZIndex = 3
			local glow = Goods.image(gui, "dot", p.X, p.Y, Vector2.new(46, 46))
			glow.ImageColor3 = Color3.fromHex("FFB43C")
			glow.ImageTransparency = 1
			glow.ZIndex = 2
			table.insert(lamps, { lamp = lamp, glow = glow, place = drawing })
		end
	end
	here = now
	for i, l in lamps do
		Goods.show(l.lamp, if i <= open then "bulb_on" else "bulb_off")
		l.glow.ImageTransparency = if i <= open then 0.35 else 1
		l.place.Visible = i <= open
	end
end

local t = 0
function Wall.step(dt: number)
	local cam = workspace.CurrentCamera
	if not cam or #cards == 0 then
		return
	end
	t += dt
	local eye, look = cam.CFrame.Position, cam.CFrame.LookVector
	for _, c in cards do
		local d = c.home.Position - eye
		local far = d.Magnitude
		local close = far < 6.2
			and d.Unit:Dot(look) > (if c.k.to > 0 then 0.88 else 0.94)
			and c.home.LookVector:Dot(d) < 0
		c.k.to = if close then 1 else 0
		if close or c.moved then
			local k = c.k:step(dt)
			local rest = not close and Move.rests(c.k)
			if rest then
				k = 0
			end
			c.moved = not rest
			local out = math.min(c.out, far * 0.3) * k
			local lean = c.home.Position + c.home.LookVector * out
			local face = CFrame.lookAt(lean, eye)
			c.part.CFrame = (c.home + c.home.LookVector * out):Lerp(face, math.clamp(k * 0.75, 0, 1))
			c.part.Size = Vector3.new(c.size.X * (1 + (c.big - 1) * k), c.size.Y * (1 + (c.big - 1) * k), c.size.Z)
		end
	end
	local l = lamps[here]
	if l then
		-- where the bus is: this lamp breathes
		local s = 46 + math.sin(t * 3) * 14
		l.glow.Size = UDim2.fromOffset(s, s)
	end
end
Wall.ROWS = BusPlan.ROW_Z

return Wall
