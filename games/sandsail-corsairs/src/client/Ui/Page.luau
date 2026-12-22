--!strict
-- Page: the pieces every page of the log book is made from. Pictures in inked frames, stamps,
-- price buttons, tier pips and painted landscapes.
local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Paint = require(Client.Kit.Paint)
local Sfx = require(Client.Kit.Sfx)
local Theme = require(Client.Theme)

local Page = {}
local C = Theme.C

export type Ctx = {
	send: (string, any?) -> (),
	open: (string) -> (),
	close: () -> (),
	walker: () -> Instance?,
	art: (string) -> Instance?,
	fresh: boolean, -- true when the page has just opened, false on a refresh
}
export type Screen = {
	title: string,
	color: Color3,
	sig: (any) -> string,
	build: (body: Frame, state: any, ctx: Ctx) -> ((any) -> ())?,
}

-- A picture in an inked frame. Returns the clipped inside; the holder is its parent.
function Page.picture(parent: Instance, color: Color3, props: Theme.Props): (Frame, Frame)
	local holder = Theme.frame(parent, props)
	Theme.panel(holder, "block", C.ink, {
		Name = "Drop",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromOffset(7, 7),
		ZIndex = 0,
	})
	local inside = Theme.frame(holder, {
		Name = "Inside",
		Size = UDim2.new(1, -10, 1, -10),
		Position = UDim2.fromOffset(5, 5),
		BackgroundTransparency = 0,
		BackgroundColor3 = color,
		ClipsDescendants = true,
	})
	Theme.panel(holder, "frame", C.white, { Name = "Ink", Size = UDim2.fromScale(1, 1), ZIndex = 9 })
	return inside, holder
end

-- The same picture as a button: it leans and lifts under the pointer.
function Page.door(
	parent: Instance,
	name: string,
	color: Color3,
	props: Theme.Props,
	onClick: () -> ()
): (Frame, ImageButton)
	local b = Instance.new("ImageButton")
	b.Name = name
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.ImageTransparency = 1
	for k, v in props do
		(b :: any)[k] = v
	end
	local inside, holder = Page.picture(b, color, { Size = UDim2.fromScale(1, 1) })
	local shade = Theme.frame(inside, {
		Name = "Glow",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.cream,
		BackgroundTransparency = 1,
		ZIndex = 8,
	})
	Motion.button(b, {
		hover = 1.03,
		onHover = function()
			Sfx.play("ui_hover")
		end,
		onDown = function()
			Sfx.play("ui_page")
		end,
	})
	b.MouseEnter:Connect(function()
		b.ZIndex += 5
		shade.BackgroundTransparency = 0.8
		Motion.spring(holder, { Rotation = -1.2 }, 5, 0.5)
	end)
	b.MouseLeave:Connect(function()
		b.ZIndex -= 5
		shade.BackgroundTransparency = 1
		Motion.spring(holder, { Rotation = 0 }, 5, 0.7)
	end)
	b.Activated:Connect(function()
		onClick()
	end)
	b.Parent = parent
	return inside, b
end

-- Saffron caption box, the narrator's voice.
function Page.caption(parent: Instance, text: string, size: number, props: Theme.Props?, color: Color3?): ImageLabel
	local w = Theme.width(text, size, Theme.Display) + 30
	local p = Theme.panel(parent, "thin", color or C.saffron, { Size = UDim2.fromOffset(w, size + 16), ZIndex = 6 })
	for k, v in props or {} do
		(p :: any)[k] = v
	end
	Theme.text(p, text, size, C.ink, {
		FontFace = Theme.Display,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 7,
	})
	return p
end

function Page.stamp(parent: Instance, text: string, color: Color3, props: Theme.Props?, slam: boolean?): ImageLabel
	local size = 30
	local w = Theme.width(text, size, Theme.Display) + 44
	local p = Theme.panel(parent, "stamp", color, { Size = UDim2.fromOffset(w, 62), Rotation = -9, ZIndex = 10 })
	for k, v in props or {} do
		(p :: any)[k] = v
	end
	Theme.text(p, text, size, color, {
		FontFace = Theme.Display,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 11,
	})
	if slam then
		local s = Motion.scaleOf(p)
		s.Scale = 2.4
		Motion.spring(s, { Scale = 1 }, 6, 0.6)
		Sfx.play("ui_stamp")
	end
	return p
end

function Page.pips(parent: Instance, n: number, max: number, color: Color3, w: number, props: Theme.Props?): Frame
	local f = Theme.frame(parent, props)
	f.Size = UDim2.fromOffset(w, 20)
	local step = w / max
	for i = 1, max do
		Theme.panel(f, "bar", if i <= n then color else C.paper, {
			Size = UDim2.fromOffset(step + 1.5, 20),
			Position = UDim2.fromOffset((i - 1) * step, 0),
			ZIndex = 3,
		})
	end
	return f
end

function Page.gauge(parent: Instance, frac: number, color: Color3, w: number, h: number, props: Theme.Props?): Frame
	local f = Theme.frame(parent, props)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = C.paper
	Theme.stroke(f, 3)
	local fill = Theme.frame(f, {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundTransparency = 0,
		BackgroundColor3 = color,
	})
	Motion.spring(fill, { Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1) }, 2, 0.8)
	return f
end

export type Cost = { icon: string, n: number, have: number }
-- A price is a button: it shows what it costs and greys out when you cannot pay.
function Page.price(
	parent: Instance,
	costs: { Cost },
	props: Theme.Props,
	onClick: () -> (),
	color: Color3?
): ImageButton
	local ok = true
	for _, c in costs do
		if c.have < c.n then
			ok = false
		end
	end
	local b = Theme.button(parent, {
		plate = "card2",
		color = if ok then color or C.saffron else C.mute,
		sound = if ok then "ui_coin" else "ui_no",
		props = props,
	}, onClick)
	local row = Theme.frame(b, { Size = UDim2.new(1, -6, 1, -7), ZIndex = 4 })
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 5)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = row
	for i, c in costs do
		Theme.icon(row, c.icon, 34, { LayoutOrder = i * 2 })
		Theme.text(row, Theme.number(c.n), 25, if c.have < c.n then C.plumDeep else C.ink, {
			FontFace = Theme.Display,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			LayoutOrder = i * 2 + 1,
		})
	end
	return b
end

function Page.sunburst(parent: Instance, color: Color3, size: number, props: Theme.Props?)
	local p = Theme.panel(parent, "burst", color, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.fromOffset(size * 1.3, size),
		ImageTransparency = 0.1,
	})
	if props then
		for k, v in props do
			(p :: any)[k] = v
		end
	end
end

-- Painted landscapes for the charts, one per sector, cached.
type Look = {
	top: Color3,
	low: Color3,
	sun: Color3,
	lit: Color3,
	dark: Color3,
	far: Color3,
	spikes: boolean,
	night: boolean,
}
local rgb = Color3.fromRGB
local LOOKS: { [string]: Look } = {
	shallows = {
		top = rgb(79, 196, 196),
		low = rgb(255, 240, 214),
		sun = rgb(255, 246, 214),
		lit = rgb(255, 199, 114),
		dark = rgb(232, 128, 92),
		far = rgb(240, 150, 110),
		spikes = false,
		night = false,
	},
	glassreach = {
		top = rgb(240, 138, 93),
		low = rgb(255, 214, 150),
		sun = rgb(255, 240, 200),
		lit = rgb(120, 214, 204),
		dark = rgb(52, 140, 150),
		far = rgb(90, 176, 178),
		spikes = true,
		night = false,
	},
	deep = {
		top = rgb(52, 40, 92),
		low = rgb(196, 92, 110),
		sun = rgb(255, 208, 160),
		lit = rgb(178, 92, 122),
		dark = rgb(92, 48, 88),
		far = rgb(120, 60, 100),
		spikes = false,
		night = true,
	},
}
local painted: { [string]: Content } = {}
function Page.landscape(parent: Instance, id: string, props: Theme.Props?): ImageLabel
	local art = Instance.new("ImageLabel")
	art.Name = "Landscape"
	art.BackgroundTransparency = 1
	art.Size = UDim2.fromScale(1, 1)
	art.ScaleType = Enum.ScaleType.Crop
	for k, v in props or {} do
		(art :: any)[k] = v
	end
	art.Parent = parent
	local have = painted[id]
	if have then
		art.ImageContent = have
		return art
	end
	art.ImageTransparency = 1
	task.spawn(function()
		local L = LOOKS[id] or LOOKS.shallows
		local ink = C.ink
		local W, H = 330, 330
		local rows = {
			{ y = 200, a = 14, f = 0.02, p = 0.6, lit = L.far, dark = L.far },
			{ y = 228, a = 20, f = 0.017, p = 2.6, lit = L.lit, dark = L.dark },
			{ y = 276, a = 24, f = 0.013, p = 4.6, lit = L.lit, dark = L.dark },
		}
		local content = Paint.image(W, H, function(x, y)
			local col = L.top:Lerp(L.low, math.clamp((y - 30) / 170, 0, 1))
			local dx, dy = x - 214, y - 128
			local d = math.sqrt(dx * dx + dy * dy)
			if d < 58 then
				col = L.sun
			elseif d < 61 then
				col = ink
			elseif d < 88 then
				local hx, hy = x % 7 - 3.5, y % 7 - 3.5
				if math.sqrt(hx * hx + hy * hy) < (88 - d) / 8 then
					col = L.sun
				end
			end
			if L.night and y < 150 and math.noise(x * 0.61, y * 0.61, 3.3) > 0.72 then
				col = L.sun
			end
			for i, w in rows do
				local s = x * w.f + w.p
				local top = w.y - w.a * (math.sin(s) + 0.35 * math.sin(s * 2 + 0.8))
				if i == 1 then
					if L.spikes then
						local k = x % 46 - 23
						local n = math.floor(x / 46)
						top -= math.max(0, 60 + 34 * math.sin(n * 2.4) - math.abs(k + 4) * 6.5)
					else
						-- mesas
						local n = math.sin(x * 0.028 + (if L.night then 1 else 4))
						top -= math.clamp((n - 0.35) * 260, 0, 52)
					end
				end
				if y > top then
					local slope = math.cos(s) + 0.7 * math.cos(s * 2 + 0.8)
					col = if slope < 0 and y < top + 16 + 62 * math.clamp(-slope, 0, 1) then w.dark else w.lit
					if y < top + 2.6 then
						col = ink
					end
				end
			end
			return col.R, col.G, col.B, 1
		end)
		if content then
			painted[id] = content
			if art.Parent then
				art.ImageContent = content
				Motion.tween(art, 0.2, { ImageTransparency = 0 })
			end
		end
	end)
	return art
end

-- Fits text by shrinking one step at a time; never below 18.
function Page.fit(l: TextLabel, w: number, from: number)
	local size = from
	while size > 18 and Theme.width(l.Text, size, l.FontFace) > w do
		size -= 1
	end
	l.TextSize = size
end

return Page
