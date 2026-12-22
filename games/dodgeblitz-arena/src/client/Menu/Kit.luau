--!strict
-- Shared pieces of the locker-room pages: item cards, bars, stamps, text placement.
local Client = script.Parent.Parent
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any
local MenuArt = require(Client:WaitForChild("MenuArt", 10) :: ModuleScript) :: any
local ClientKit = Client:WaitForChild("Kit", 10) :: Folder
local Motion = require(ClientKit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Paint = require(ClientKit:WaitForChild("Paint", 10) :: ModuleScript) :: any
local Sfx = require(ClientKit:WaitForChild("Sfx", 10) :: ModuleScript) :: any

local V2 = Vector2.new
local UO = UDim2.fromOffset

local K = {}

K.WIDTH = 858

function K.text(
	parent: Instance,
	style: string,
	text: string,
	size: number,
	color: Color3?,
	x: number,
	y: number,
	w: number,
	h: number?,
	align: string?
): TextLabel
	-- nothing in the room is set smaller than a phone or a sofa can read
	size = math.max(size, if style == "marker" then 26 else 22)
	return Theme.text(parent, style, text, size, color, {
		Position = UO(x, y),
		Size = UO(w, math.max(h or 0, math.ceil(size * 1.3))),
		TextXAlignment = (Enum.TextXAlignment :: any)[align or "Left"],
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
end

function K.time(s: number): string
	s = math.max(0, math.ceil(s))
	local d, h, m = s // 86400, s % 86400 // 3600, s % 3600 // 60
	if d > 0 then
		return `{d}D {h}H`
	elseif h > 0 then
		return string.format("%d:%02d:%02d", h, m, s % 60)
	end
	return string.format("%d:%02d", m, s % 60)
end

function K.comma(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- Slanted ink track with a colour fill. Returns a setter for the fill.
function K.bar(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, k: number): (number) -> ()
	local track = Theme.make("Frame", {
		Position = UO(x, y),
		Size = UO(w, h),
		BackgroundColor3 = Theme.ink,
		BorderSizePixel = 0,
		Parent = parent,
	})
	Theme.make("UICorner", { CornerRadius = UDim.new(0, 5), Parent = track })
	local fill = Theme.make("Frame", {
		Position = UO(4, 4),
		Size = UDim2.new(0, 0, 1, -8),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Parent = track,
	})
	Theme.make("UICorner", { CornerRadius = UDim.new(0, 3), Parent = fill })
	Theme.make("UIGradient", {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(214, 196, 214)),
		Rotation = 90,
		Parent = fill,
	})
	local function set(v: number)
		v = math.clamp(v, 0, 1)
		Motion.spring(fill, { Size = UDim2.new(0, math.max(if v > 0 then 8 else 0, (w - 8) * v), 1, -8) }, 3.5, 0.75)
	end
	set(k)
	return set
end

-- Marker scribble under a section title.
function K.section(parent: Instance, text: string, note: string?, y: number, color: Color3): TextLabel
	local plate = Theme.panel(parent, Theme.brush(color, 6), UO(26 + #text * 17.5, 46), UO(-6, y))
	plate.Rotation = -1.5
	local t = K.text(plate, "big", text, 26, Theme.paper, 18, 0, 500, 44)
	Theme.stroke(t, Theme.ink, 2.5, true)
	local n = K.text(parent, "marker", note or "", 22, Theme.inkSoft, 40 + #text * 17.5, y + 4, 520, 36)
	return n
end

function K.tag(parent: Instance, text: string, color: Color3, icon: string?, textColor: Color3?): ImageLabel
	local w = #text * 13 + (if icon then 46 else 24)
	local plate = Theme.panel(parent, Theme.slant(color), UO(w, 38), UDim2.new(1, 7, 0, -9))
	plate.AnchorPoint = V2(1, 0)
	plate.ZIndex = 6
	local tc = textColor or Theme.paper
	local t = K.text(
		plate,
		"big",
		text,
		20,
		tc,
		if icon then 34 else 0,
		0,
		w - (if icon then 40 else 0),
		34,
		if icon then "Left" else "Center"
	)
	if tc == Theme.paper then
		Theme.stroke(t, Theme.ink, 2, true)
	end
	if icon then
		local i = Theme.icon(plate, icon, 20, tc)
		i.AnchorPoint = V2(0.5, 0.5)
		i.Position = UDim2.new(0, 21, 0.5, -2)
	end
	return plate
end

export type Card = { button: ImageButton, select: (boolean) -> (), art: Frame }

local function cardPlate(): any
	return Theme.card(Theme.paper)
end

-- A trading card: art window, name, price or state tag. `o.draw(art)` paints the window.
function K.card(
	parent: Instance,
	o: {
		x: number,
		y: number,
		w: number,
		h: number,
		name: string,
		tag: string?,
		tagColor: Color3?,
		tagIcon: string?,
		tagText: Color3?,
		dim: boolean?,
		tilt: number?,
		draw: (Frame) -> (),
	},
	onClick: () -> ()
): Card
	local b = Instance.new("ImageButton")
	b.Name = "Card_" .. o.name
	b.BackgroundTransparency = 1
	b.AutoButtonColor = false
	b.AnchorPoint = V2(0.5, 0.5)
	b.Position = UO(o.x + o.w / 2, o.y + o.h / 2)
	b.Size = UO(o.w, o.h)
	Paint.apply(b, cardPlate())
	b.Parent = parent
	local art = Theme.make("Frame", {
		Name = "Art",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UO(10, 10),
		Size = UDim2.new(1, -20, 1, -56),
		Parent = b,
	})
	o.draw(art)
	if o.dim then
		local shade = Theme.make("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Theme.ink,
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			ZIndex = 8,
			Parent = art,
		})
		local lock = Theme.icon(shade, "lock-closed", 44, Theme.paper, Theme.ink)
		lock.AnchorPoint = V2(0.5, 0.5)
		lock.Position = UDim2.fromScale(0.5, 0.5)
	end
	K.text(b, "big", o.name, 20, Theme.ink, 14, o.h - 44, o.w - 26, 32)
	if o.tag then
		K.tag(b, o.tag, o.tagColor or Theme.ink, o.tagIcon, o.tagText)
	end
	local ring = Theme.make("Frame", {
		Name = "Ring",
		BackgroundTransparency = 1,
		Position = UO(-3, -3),
		Size = UDim2.new(1, 4, 1, 1),
		ZIndex = 5,
		Visible = false,
		Parent = b,
	})
	Theme.make("UICorner", { CornerRadius = UDim.new(0, 11), Parent = ring })
	Theme.stroke(ring, Theme.coral, 6)
	Motion.button(b, {
		onHover = function()
			Sfx.play("uiHover")
			Motion.spring(b, { Rotation = o.tilt or -1.5 }, 5, 0.5)
		end,
		onDown = function()
			Sfx.play("uiClick")
		end,
	})
	local picked = false
	b.MouseLeave:Connect(function()
		Motion.spring(b, { Rotation = if picked then -2 else 0 }, 5, 0.6)
	end)
	b.Activated:Connect(function()
		onClick()
	end)
	return {
		button = b,
		art = art,
		select = function(on: boolean)
			picked = on
			ring.Visible = on
			b.ZIndex = if on then 3 else 1
			Motion.spring(b, { Rotation = if on then -2 else 0 }, 5, 0.6)
		end,
	}
end

-- A paper strip across the page.
function K.strip(parent: Instance, y: number, h: number, color: Color3?, x: number?, w: number?): ImageLabel
	return Theme.panel(parent, Theme.card(color or Theme.paper), UO(w or K.WIDTH, h), UO(x or 0, y))
end

function K.button(
	parent: Instance,
	text: string,
	color: Color3,
	x: number,
	y: number,
	w: number,
	h: number,
	cb: (() -> ())?,
	icon: string?,
	size: number?,
	disabled: boolean?
): ImageButton
	local btn = Theme.button(parent, {
		text = text,
		color = color,
		icon = icon,
		position = UO(x, y),
		size = UO(w, h),
		textSize = size or 24,
		disabled = disabled,
		textColor = if disabled
			then Theme.inkSoft
			elseif color == Theme.gold or color == Theme.paper then Theme.ink
			else Theme.paper,
	}, cb)
	return btn
end

-- Asks once more before doing something you cannot take back.
function K.confirm(btn: ImageButton, again: string, cb: () -> ())
	local label = btn:FindFirstChild("Label") :: TextLabel?
	local armed = 0
	btn.Activated:Connect(function()
		if os.clock() - armed < 2.6 then
			armed = 0
			cb()
			return
		end
		armed = os.clock()
		local mine = armed
		if label then
			local before = label.Text
			label.Text = again
			Motion.pop(btn, 0.12)
			task.delay(2.6, function()
				local l = label :: TextLabel
				if armed == mine and l.Parent then
					l.Text = before
				end
			end)
		end
	end)
end

-- Rubber stamp, slapped on at an angle.
function K.stamp(parent: Instance, text: string, color: Color3, x: number, y: number, size: number, tilt: number): Frame
	local w = #text * size * 0.74 + 26
	local f = Theme.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = V2(0.5, 0.5),
		Position = UO(x, y),
		Size = UO(w, size * 1.6),
		Rotation = tilt,
		ZIndex = 6,
		Parent = parent,
	})
	Theme.make("UICorner", { CornerRadius = UDim.new(0, 6), Parent = f })
	Theme.stroke(f, color, 4)
	Theme.text(f, "big", text, size, color, { Size = UDim2.fromScale(1, 1) })
	return f
end

-- An empty state that still looks like somebody designed it.
function K.empty(parent: Instance, y: number, h: number, icon: string, head: string, body: string, color: Color3)
	local strip = K.strip(parent, y, h, color:Lerp(Theme.paper, 0.72))
	MenuArt.sprite(strip, "dots", color, UO(300, h - 30), UDim2.new(1, -170, 0.5, 0), 0.6)
	local star = MenuArt.sprite(strip, "star", color, UO(130, 130), UDim2.new(0, 96, 0.5, 0))
	star.Rotation = -10
	local i = Theme.icon(strip, icon, 52, Theme.paper, Theme.ink)
	i.AnchorPoint = V2(0.5, 0.5)
	i.Position = UDim2.new(0, 96, 0.5, 0)
	K.text(strip, "big", head, 32, Theme.ink, 184, h / 2 - 46, 640, 42)
	local t = K.text(strip, "body", body, 20, Theme.inkSoft, 184, h / 2 - 2, 600, 56)
	t.TextWrapped = true
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.TextTruncate = Enum.TextTruncate.None
end

return K
