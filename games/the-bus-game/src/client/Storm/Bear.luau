--!strict
--!native
--[[ Bear: the storm as it really is, a sleepy bear of cloud (docs/decisions-storm.md). What it does is said by Sim/Bear; here it is
drawn. Each piece is a picture in two layers, shade and light, which take the colours of the land. The pictures come from
scripts/outside/bear and lie in Fur as text, so nothing is computed or loaded when it is needed.

  Bear.new(kit, box) -> bear
  Bear.step(bear, dt, o)    o = { look = Sim/Bear.Look, far = studs to the wall, lit, dark = its colours, flash = 0 to 1 } ]]
local Client = script.Parent.Parent
local AssetService = game:GetService("AssetService")
local Fx = require(Client.Trouble.Fx)
local Clouds = require(script.Parent.Clouds)

local Bear = {}
local v3, cf = Vector3.new, CFrame.new
local c = Color3.fromRGB
local sin, cos, clamp = math.sin, math.cos, math.clamp
local AWAY = cf(0, -900, 0)
local EYE = c(255, 214, 130)

type Piece = { part: BasePart, gui: BillboardGui, shade: ImageLabel, light: ImageLabel }

-- two pictures out of one text: how thick the cloud is, and the same with only its lit side
local function layers(fur: any): (Content?, Content?)
	local w: number, h: number = fur.wide, fur.high
	local text = buffer.fromstring(fur.text)
	local a, b = buffer.create(w * h * 4), buffer.create(w * h * 4)
	for y = 0, h - 1 do
		for x = 0, w - 1 do
			local from, to = y * (w * 2 + 1) + x * 2, (y * w + x) * 4
			local light = (buffer.readu8(text, from) - 48) / 63
			local thick = (buffer.readu8(text, from + 1) - 48) * 255 / 63
			buffer.writeu32(a, to, 0xFFFFFF)
			buffer.writeu8(a, to + 3, thick)
			buffer.writeu32(b, to, 0xFFFFFF)
			buffer.writeu8(b, to + 3, thick * light)
		end
		if y % 32 == 31 then
			task.wait()
		end
	end
	local out: { Content? } = {}
	for i, pixels in { a, b } do
		local ok, made = pcall(function(): Content
			local size = Vector2.new(w, h)
			local image = AssetService:CreateEditableImage({ Size = size })
			image:WritePixelsBuffer(Vector2.zero, size, pixels)
			local _, baked = (AssetService :: any):CreateDataModelContentAsync(Content.fromObject(image))
			image:Destroy()
			assert(typeof(baked) == "Content", "no picture")
			return baked
		end)
		out[i] = if ok then made else nil
	end
	return out[1], out[2]
end

local function label(parent: Instance, picture: Content?, z: number): ImageLabel
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency, i.ImageTransparency, i.Size, i.ZIndex = 1, 1, UDim2.fromScale(1, 1), z
	if picture then
		i.ImageContent = picture
	else
		i.Visible = false
	end
	i.Parent = parent
	return i
end
local function piece(box: Instance, name: string, size: Vector2, shade: Content?, light: Content?): Piece
	local p = Fx.part(box, Vector3.one, AWAY, Color3.new(1, 1, 1))
	p.Name, p.Transparency = name, 1
	local g = Instance.new("BillboardGui")
	g.Size, g.LightInfluence, g.MaxDistance, g.Adornee = UDim2.fromScale(size.X, size.Y), 0, 3000, p
	g.Enabled = false
	g.Parent = p
	return { part = p, gui = g, shade = label(g, shade, 1), light = label(g, light, 2) }
end

-- an eye: a warm lamp behind fog. Its lid comes down from above, round, never straight: straight lids look angry
local function eye(box: Instance, i: number): any
	local p = Fx.part(box, Vector3.one, AWAY, Color3.new(1, 1, 1))
	p.Name, p.Transparency = "BearEye" .. i, 1
	local g = Instance.new("BillboardGui")
	g.LightInfluence, g.MaxDistance, g.Adornee, g.Enabled = 0, 3000, p, false
	g.Size = UDim2.fromScale(30, 30)
	local halo = label(g, Clouds.glow(), 1)
	halo.ImageColor3 = c(255, 178, 84)
	local lamp = Instance.new("Frame")
	lamp.AnchorPoint, lamp.Position, lamp.BorderSizePixel = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 0
	lamp.BackgroundColor3, lamp.ZIndex = EYE, 2
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = lamp
	lamp.Parent = g
	g.Parent = p
	return { part = p, gui = g, halo = halo, lamp = lamp }
end

function Bear.new(_: any, box: Instance): any
	local self: any = { t = 0, side = 1, eyes = { eye(box, 1), eye(box, 2) }, ready = false }
	task.spawn(function()
		local Fur = script.Parent.Fur
		local a, b = layers((require :: any)(Fur.Front))
		self.front = piece(box, "Bear", Vector2.new(108, 96), a, b)
		a, b = layers((require :: any)(Fur.Below))
		self.below = piece(box, "BearBelow", Vector2.new(84, 84), a, b)
		a, b = layers((require :: any)(Fur.Paw))
		self.paw = piece(box, "BearPaw", Vector2.new(64, 88), a, b)
		self.ready = true
	end)
	return self
end

local function show(p: Piece, at: CFrame?, k: number, lit: Color3, dark: Color3)
	local on = at ~= nil and k > 0.01
	p.gui.Enabled = on
	if on then
		p.part.CFrame = at :: CFrame
		p.shade.ImageColor3, p.light.ImageColor3 = dark, lit
		p.shade.ImageTransparency, p.light.ImageTransparency = 1 - k, 1 - k
	end
end

function Bear.step(self: any, dt: number, o: any)
	self.t += dt
	local l = o.look
	local t: number = self.t
	-- where it stands: behind the bus, or, when it looks over the roofs, beside the road ahead
	local turn = l.round * l.round * (3 - 2 * l.round) * 2.72 * self.side
	local r: number = math.max(o.far * 0.82, 120)
	r += (235 - r) * l.round
	local size = clamp(r / 150, 0.9, 2.6) * (if l.pose == "face" then 1.7 else 1.15)
	local breath = 1 + sin(t * 0.55) * 0.012
	local dip = l.pose == "dip"
	-- the picture is 96 high and its middle is the chest: so far it comes up out of the cloud
	local rise = (l.body - 1) * 70 * size
	local low = if l.pose == "face" then -4 elseif dip then 66 else 22
	local at = v3(sin(turn) * r, low * (if dip then 1 else size) + rise + sin(t * 0.4) * 1.6 * size, cos(turn) * r)
	-- under water it leans over us from above, a little ahead
	if dip then
		at = v3(46 * self.side, 70 - rise + sin(t * 0.4) * 2, -150)
		size = 1.35
	end
	local lit: Color3, dark: Color3 = o.lit, o.dark
	if o.flash > 0.02 then
		lit = lit:Lerp(c(236, 238, 255), o.flash * 0.7)
	end
	if self.ready then
		local whole, other =
			(if dip then self.below else self.front) :: Piece, (if dip then self.front else self.below) :: Piece
		whole.gui.Size = if dip
			then UDim2.fromScale(84 * size * breath, 84 * size * breath)
			else UDim2.fromScale(108 * size, 96 * size * breath)
		show(whole, cf(at), l.body, lit, dark)
		show(other, nil, 0, lit, dark)
		local paw: Piece = self.paw
		paw.gui.Size = UDim2.fromScale(46 * size, 63 * size)
		-- it reaches down beside the road, slowly, and never over the bus
		local toward = at.Unit
		local reach = at
			- toward * 26 * l.paw
			+ v3(-34 * size * self.side, (-46 + 26 * (1 - l.paw)) * size + 20 * l.paw, 0)
		show(paw, if l.paw > 0.01 then cf(reach) else nil, math.min(1, l.paw * 3) * l.body, lit, dark)
	end
	-- the eyes: in its face once it is out, before that two lamps in the weather
	local look = CFrame.lookAt(at, v3(0, at.Y, 0))
	local apart = (if dip then 9.2 else 9.8) * size
	local up = if dip then 3 * size else 13.5 * size
	local lamps = v3(at.X, 7 + l.up * 44, at.Z)
	for i, e in self.eyes do
		local s = if i == 1 then -1 else 1
		local face = (look * cf(s * apart, up, -4)).Position
		local plain = (CFrame.lookAt(lamps, v3(0, lamps.Y, 0)) * cf(s * (5 + 4 * l.up), 0, -4)).Position
		local p = plain:Lerp(face, l.body)
		local k: number = l.eyes
		e.gui.Enabled = k > 0.02
		if k > 0.02 then
			e.part.CFrame = cf(p)
			local big = (5 + 13 * math.max(l.body, l.up * 0.4)) * size
			e.gui.Size = UDim2.fromScale(big * 2.6, big * 2.6)
			local open: number = math.max(l.open, 0.05)
			-- shut from above: the lower edge stays where it is
			e.lamp.Size = UDim2.fromScale(0.17, 0.2 * open)
			e.lamp.Position = UDim2.fromScale(0.5, 0.5 + 0.1 * (1 - open))
			e.lamp.BackgroundTransparency = 1 - k * 0.94
			e.halo.ImageTransparency = 1 - k * (0.2 + 0.4 * open)
		end
	end
end

return Bear
