--!strict
--!native
--[[ Bear: the storm as it really is, a sleepy bear of cloud (docs/decisions-storm.md). What it does is said by Sim/Bear; here it is
drawn. Each piece is a picture in two layers, shade and light, which take the colours of the land. The pictures come from
scripts/outside/bear and lie in Fur as text, so nothing is computed or loaded when it is needed.

  Bear.layers(fur) -> shade, light          two pictures out of one text; yields
  Bear.new(kit, box) -> bear
  Bear.step(bear, dt, o)    o = { look = Sim/Bear.Look, far = studs to the wall, lit, dark = its colours, flash = 0 to 1,
                                        enter, within, asleep = 0 to 1, only on trip 20 } ]]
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
function Bear.layers(fur: any): (Content?, Content?)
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

-- its eyes: two warm lamps behind fog, on one sheet, so that neither of them can end up behind the face. The lids come down
-- from above, round, never straight: straight lids look angry
local function eyes(box: Instance): any
	local p = Fx.part(box, Vector3.one, AWAY, Color3.new(1, 1, 1))
	p.Name, p.Transparency = "BearEyes", 1
	local g = Instance.new("BillboardGui")
	g.LightInfluence, g.MaxDistance, g.Adornee, g.Enabled, g.Brightness = 0, 3000, p, false, 1.7
	local all = {}
	for i = 1, 2 do
		local halo = label(g, Clouds.glow(), 1)
		halo.ImageColor3, halo.AnchorPoint = c(255, 170, 76), Vector2.new(0.5, 0.5)
		local lamp = Instance.new("Frame")
		lamp.AnchorPoint, lamp.BorderSizePixel = Vector2.new(0.5, 1), 0
		lamp.BackgroundColor3, lamp.ZIndex = EYE, 2
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = lamp
		local shine = Instance.new("UIGradient")
		shine.Rotation = 90
		shine.Color = ColorSequence.new(c(255, 236, 178), c(255, 196, 104))
		shine.Parent = lamp
		lamp.Parent = g
		-- and a little of its light in front of it: a lamp in fog has no hard edge
		local veil = label(g, Clouds.glow(), 3)
		veil.ImageColor3, veil.AnchorPoint = c(255, 222, 150), Vector2.new(0.5, 0.5)
		all[i] = { halo = halo, lamp = lamp, veil = veil }
	end
	g.Parent = p
	return { part = p, gui = g, all = all }
end

function Bear.new(_: any, box: Instance): any
	local self: any = { t = 0, side = 1, eyes = eyes(box), ready = false }
	task.spawn(function()
		local Fur = script.Parent.Fur
		local a, b = Bear.layers((require :: any)(Fur.Front))
		self.front = piece(box, "Bear", Vector2.new(108, 96), a, b)
		a, b = Bear.layers((require :: any)(Fur.Below))
		self.below = piece(box, "BearBelow", Vector2.new(84, 84), a, b)
		a, b = Bear.layers((require :: any)(Fur.Paw))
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
	local turn = l.round * l.round * (3 - 2 * l.round) * 2.84 * self.side
	local r: number = math.max(o.far * 0.7, 120)
	r += (340 - r) * l.round
	-- trip 20: right over the road ahead, and we fly to it and into it
	local enter: number = o.enter
	turn += (math.pi * self.side - turn) * math.min(1, enter * 2)
	r += (330 - 230 * enter - r) * math.min(1, enter * 2)
	local body: number = l.body * (1 - clamp(o.within * 1.8, 0, 1))
	-- far away it is as tall as the bank of cloud it comes out of, and never smaller than the houses
	local size = clamp(math.max(r, 250 * enter) / 122, 1.15, 3.6) * (if l.pose == "face" then 1.35 else 1)
	local breath = 1 + sin(t * 0.55) * 0.012
	local dip = l.pose == "dip"
	-- the picture is 96 high and its middle is the chest: so far it comes up out of the cloud
	local rise = (l.body - 1) * 70 * size
	local low = if l.pose == "face" then 12 else 38
	-- ahead of us it has to fit under the upper edge of the windscreen
	low += (15 - low) * l.round
	low += (2 - low) * math.min(1, enter * 2)
	local at = v3(sin(turn) * r, low * size + rise + sin(t * 0.4) * 1.6 * size, cos(turn) * r)
	-- under water it dips its head in, a little ahead
	if dip then
		-- the surface is 34 high, and above it nobody sees anything: its ears stay up there
		at = v3(36 * self.side, 19 + (1 - l.body) * 50 + sin(t * 0.4) * 1.5, -92)
		size = 0.8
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
		show(whole, cf(at), body, lit, dark)
		show(other, nil, 0, lit, dark)
		local paw: Piece = self.paw
		paw.gui.Size = UDim2.fromScale(46 * size, 63 * size)
		-- it reaches down beside the road, slowly, and never over the bus
		local toward = at.Unit
		local reach = at
			- toward * 26 * l.paw
			+ v3(-34 * size * self.side, (-46 + 26 * (1 - l.paw)) * size + 20 * l.paw, 0)
		show(
			paw,
			if l.paw > 0.01 then cf(reach) else nil,
			math.min(1, l.paw * 3) * body * (1 - math.min(1, enter * 2)),
			lit,
			dark
		)
	end
	-- the eyes: in its face once it is out, before that two lamps in the weather. The sheet lies nearer to whoever looks, and
	-- is smaller by as much: it covers the same place in the picture
	local e = self.eyes
	local k: number = l.eyes
	e.gui.Enabled = k > 0.02
	if k > 0.02 then
		local lamps = v3(at.X, 12 + l.up * 50 * size, at.Z)
		local p = lamps:Lerp(at + v3(0, (if dip then 3 else 12.5) * size, 0), l.body)
		local apart = (if dip then 9.2 else 9.4) * size * (0.62 + 0.38 * l.body)
		local big = 6.4 * size * (0.55 + 0.45 * math.max(l.body, l.up * 0.6))
		local open: number = math.max(l.open, 0.05)
		if o.within > 0.55 then
			-- inside it: they look down on us out of the light, and fall shut over its own lamp
			p, apart, big = v3(-64, 74, -190), 21, 13
			k *= clamp((o.within - 0.55) / 0.3, 0, 1) * (1 - clamp((o.asleep - 0.75) * 4, 0, 1))
			open = math.max(0.75 * l.open * (1 - o.asleep), 0.05)
		elseif o.within > 0 then
			k *= 1 - clamp(o.within / 0.5, 0, 1)
		end
		local from = workspace.CurrentCamera.CFrame.Position
		e.part.CFrame = cf(from:Lerp(p, 0.86))
		local wide, high = apart * 2 + big * 7, big * 7
		e.gui.Size = UDim2.fromScale(wide * 0.86, high * 0.86)
		for i, one in e.all do
			local x = 0.5 + (if i == 1 then -1 else 1) * apart / wide
			local lamp: Frame = one.lamp
			-- shut from above: the lower edge stays where it is
			lamp.Size = UDim2.fromScale(big / wide, 1.08 * open / 7)
			lamp.Position = UDim2.fromScale(x, 0.5 + 0.54 / 7)
			lamp.BackgroundTransparency = 1 - k
			local halo: ImageLabel, veil: ImageLabel = one.halo, one.veil
			halo.Size, halo.Position = UDim2.fromScale(big * 6.4 / wide, 6.4 / 7), UDim2.fromScale(x, 0.5)
			halo.ImageTransparency = 1 - k * (0.2 + 0.55 * open)
			veil.Size, veil.Position = UDim2.fromScale(big * 2.6 / wide, 2.6 / 7), UDim2.fromScale(x, 0.5)
			veil.ImageTransparency = 1 - k * 0.5 * open
		end
	end
end

return Bear
