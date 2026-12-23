--!strict
--[[ Badge: one enamel sign on a short string: what you can do with the thing you mean, its key on a brass tag.
  Badge.build(parent, use)       use() when a finger presses it
  Badge.step(dt, target?)        target = { key = anything that says which one, icon = name, at = Vector3, rim = Instance? }
  Badge.press()                  it was used: the sign gives way in the same frame
The thing itself gets a warm rim when we know which thing it is, else a little warm light. ]]
local UserInputService = game:GetService("UserInputService")

local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)

local Badge = {}
export type Target = { key: any, icon: string, at: Vector3, rim: Instance? }

local STRING = 30 -- units of string
type One = {
	frame: Frame,
	size: UIScale,
	string: Frame,
	hook: ImageLabel,
	icon: ImageLabel,
	tag: Frame,
	letter: TextLabel,
	glint: ImageLabel,
	tap: TextButton,
	name: string,
	target: Target?,
	k: Move.Spring, -- 0 = away, 1 = here
	hit: Move.Spring, -- pressed
	turn: Move.Spring, -- how the sign swings
	flip: number, -- 0..1 while the picture changes
	next: string?,
	x: number,
	y: number,
	shine: number,
}
local two: { One } = {}
local now = 1
local rim: Highlight
local glow: PointLight
local glowAt: Attachment
local warm = 0
local use: () -> () = function() end

local function one(parent: Instance): One
	local string_ = Instance.new("Frame")
	string_.Name = "String"
	string_.AnchorPoint = Vector2.new(0.5, 0.5)
	string_.BackgroundColor3 = Color3.fromHex("E8D3A6")
	string_.BorderSizePixel = 0
	string_.ZIndex = 1
	string_.Visible = false
	local edge = Instance.new("UIStroke")
	edge.Thickness = 1
	edge.Color = Look.INK
	edge.Transparency = 0.5
	edge.Parent = string_
	string_.Parent = parent
	local hook = Goods.image(parent, "eye", 0, 0)
	hook.Visible = false
	hook.ZIndex = 2
	-- turns around the hole at its top: the frame is twice as high
	local frame = Instance.new("Frame")
	frame.Name = "Badge"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(104, 184)
	frame.BackgroundTransparency = 1
	frame.Visible = false
	frame.ZIndex = 3
	frame.Parent = parent
	local size = Move.scale(frame, 0)
	-- the hole of the sign (20 below its top) lies in the middle
	local plate = Goods.image(frame, "badge", 52, 92 + 56 - 20)
	plate.ZIndex = 1
	local icon = Goods.image(frame, "do_take", 52, 92 + 38, Vector2.new(66, 66))
	icon.ZIndex = 2
	local shine = Instance.new("Frame")
	shine.Name = "Glass"
	shine.BackgroundTransparency = 1
	shine.AnchorPoint = Vector2.new(0.5, 0.5)
	shine.Position = UDim2.fromOffset(52, 92 + 34)
	shine.Size = UDim2.fromOffset(66, 66)
	shine.ZIndex = 3
	shine.Parent = frame
	local glint = Goods.image(shine, "glint", 0, 33, Vector2.new(54, 60))
	local tag = Instance.new("Frame")
	tag.Name = "Key"
	tag.AnchorPoint = Vector2.new(0.5, 0.5)
	tag.BackgroundTransparency = 1
	tag.Position = UDim2.fromOffset(90, 92 + 72)
	tag.Size = UDim2.fromOffset(56, 92)
	Move.scale(tag, 1.22)
	tag.ZIndex = 4
	tag.Parent = frame
	local metal = Goods.image(tag, "key", 28, 46 + 18)
	metal.ZIndex = 1
	local letter = Instance.new("TextLabel")
	letter.Name = "Letter"
	letter.BackgroundTransparency = 1
	letter.AnchorPoint = Vector2.new(0.5, 0.5)
	letter.Position = UDim2.fromOffset(28, 46 + 21)
	letter.Size = UDim2.fromOffset(40, 30)
	letter.FontFace = Look.CALM
	letter.TextSize = 26
	letter.TextColor3 = Color3.fromHex("43240F")
	letter.Text = "E"
	letter.ZIndex = 2
	letter.Parent = tag
	local tap = Instance.new("TextButton")
	tap.Name = "Use"
	tap.AnchorPoint = Vector2.new(0.5, 0.5)
	tap.Position = UDim2.fromOffset(52, 92 + 34)
	tap.Size = UDim2.fromOffset(100, 100)
	tap.BackgroundTransparency = 1
	tap.Text = ""
	tap.ZIndex = 6
	tap.Selectable = false
	tap.Parent = frame
	tap.Activated:Connect(function()
		use()
	end)
	return {
		frame = frame,
		size = size,
		string = string_,
		hook = hook,
		icon = icon,
		tag = tag,
		letter = letter,
		glint = glint,
		tap = tap,
		name = "",
		target = nil,
		k = Move.spring(0, 19, 0.52),
		hit = Move.spring(0, 30, 0.4),
		turn = Move.spring(0, 9, 0.16),
		flip = 1,
		next = nil,
		x = 0,
		y = 0,
		shine = 1,
	}
end

function Badge.build(parent: Instance, act: () -> ())
	use = act
	two = { one(parent), one(parent) }
	rim = Instance.new("Highlight")
	rim.Name = "Rim"
	rim.FillColor = Color3.fromHex("FFC46B")
	rim.OutlineColor = Color3.fromHex("FFD9A0")
	rim.FillTransparency = 1
	rim.OutlineTransparency = 1
	rim.DepthMode = Enum.HighlightDepthMode.Occluded
	rim.Enabled = false
	rim.Parent = parent
	glowAt = Instance.new("Attachment")
	glowAt.Name = "Glow"
	glowAt.Parent = workspace.Terrain
	glow = Instance.new("PointLight")
	glow.Color = Color3.fromHex("FFC46B")
	glow.Range = 5
	glow.Brightness = 0
	glow.Enabled = false
	glow.Shadows = false
	glow.Parent = glowAt
end

function Badge.press()
	local b = two[now]
	if b and b.target then
		b.hit.v += 17
		b.hit.x = math.max(b.hit.x, 0.5)
		b.shine = 0
		Move.sound("ui_press")
	end
end

local function step(b: One, dt: number, on: boolean, cam: Camera, f: number, thumb: boolean)
	b.k.to = if on then 1 else 0
	-- goes faster than it comes
	b.k.speed, b.k.bounce = if on then 19 else 27, if on then 0.52 else 1
	local k = b.k:step(dt)
	if not on and k < 0.02 then
		if b.frame.Visible then
			b.frame.Visible, b.string.Visible, b.hook.Visible = false, false, false
			b.target = nil
			b.k.x, b.k.v = 0, 0
		end
		return
	end
	local t = b.target
	if not t then
		return
	end
	local v = cam.ViewportSize
	local p, seen = cam:WorldToViewportPoint(t.at)
	local x, y = p.X, p.Y
	if not seen then
		x, y = b.x, b.y
	end
	-- never outside the picture and never under what else is there
	x = math.clamp(x, 76 * f, v.X - 76 * f)
	y = math.clamp(y, 40 * f, v.Y - 190 * f)
	-- the string swings behind when you turn your head
	if b.frame.Visible and not Move.calm() then
		b.turn.v += math.clamp((x - b.x) / f, -40, 40) * 1.6
	else
		b.turn.x, b.turn.v = 0, 0
	end
	b.x, b.y = x, y
	local turn = math.clamp(b.turn:step(dt), -34, 34)
	if not Move.calm() then
		turn += math.sin(os.clock() * 1.7) * 1.1
	end
	local hit = b.hit:step(dt)
	local a = math.rad(turn)
	local long = STRING * f * math.clamp(k, 0, 1.3) + hit * 9 * f
	local hx, hy = x - math.sin(a) * long, y + math.cos(a) * long
	-- under the middle of the picture it is a little bigger: this one you mean
	local mean = 1 + 0.07 * math.clamp(1 - ((x - v.X / 2) ^ 2 + (y - v.Y / 2) ^ 2) / (0.16 * v.Y * v.Y), 0, 1)
	local big = f * (if thumb then math.max(1.15, 0.72 / f) else 0.94)
	b.size.Scale = math.max(0.01, big * mean * (0.3 + 0.7 * k) * (1 - hit * 0.13))
	b.frame.Position = UDim2.fromOffset(hx, hy)
	b.frame.Rotation = turn
	b.string.Size = UDim2.fromOffset(math.max(2, 2.4 * f), long + 4)
	b.string.Position = UDim2.fromOffset((x + hx) / 2, (y + hy) / 2)
	b.string.Rotation = turn
	b.hook.Position = UDim2.fromOffset(x, y)
	b.hook.Size = UDim2.fromOffset(20 * f, 20 * f)
	b.frame.Visible, b.string.Visible, b.hook.Visible = true, true, true
	b.tag.Rotation = -turn * 0.55 + 7 + hit * 16
	b.tag.Visible = not thumb
	-- another picture on the same thing: the sign turns over
	if b.next then
		b.flip -= dt * 9
		if b.flip <= 0 then
			Goods.show(b.icon, "do_" .. b.next)
			b.name = b.next
			b.next = nil
			b.flip = 0
			b.shine = 0
		end
	elseif b.flip < 1 then
		b.flip = math.min(1, b.flip + dt * 9)
	end
	b.icon.Size = UDim2.fromOffset(66 * math.max(0.02, b.flip), 66)
	-- the light that moves over the glass
	if b.shine < 1 then
		b.shine = math.min(1, b.shine + dt * 1.7)
		-- it stays inside: what is turned is not cut off by Roblox
		b.glint.Position = UDim2.fromOffset(10 + b.shine * 46, 33)
		b.glint.ImageTransparency = 1 - math.sin(b.shine * math.pi) * 0.9
	end
	b.glint.Visible = b.shine < 1
end

local touched: Instance? = nil
function Badge.step(dt: number, target: Target?)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local f = Move.fitted
	local input = UserInputService.PreferredInput
	local thumb = input == Enum.PreferredInput.Touch
	local b = two[now]
	if target then
		local old = b.target
		if not old or b.k.to == 0 or old.key ~= target.key then
			if old and old.key ~= target.key then
				-- this one goes, the other one comes
				now = 3 - now
				b = two[now]
				b.k.x, b.k.v = 0, 0
				b.frame.Visible = false
			end
			if b.name ~= target.icon then
				Goods.show(b.icon, "do_" .. target.icon)
				b.name = target.icon
			end
			b.next, b.flip, b.shine = nil, 1, 0
			Move.sound("ui_badge")
		elseif b.name ~= target.icon and b.next ~= target.icon then
			b.next = target.icon
		end
		b.target = target
		b.letter.Text = if input == Enum.PreferredInput.Gamepad then "X" else "E"
	end
	step(b, dt, target ~= nil, cam, f, thumb)
	step(two[3 - now], dt, false, cam, f, thumb)

	-- the thing itself
	local thing = if target then target.rim else nil
	if thing ~= touched then
		touched = thing
		if thing then
			rim.Adornee = thing
			warm = 0
		end
	end
	local on = target ~= nil
	warm += ((if on then 1 else 0) - warm) * math.min(1, dt * (if on then 9 else 16))
	if warm > 0.02 then
		local breath = if Move.calm() then 0.8 else 0.8 + math.sin(os.clock() * 3) * 0.12
		if thing then
			rim.Enabled = true
			rim.OutlineTransparency = 1 - warm * 0.75 * breath
			rim.FillTransparency = 1 - warm * 0.07
			glow.Enabled = false
		elseif target then
			rim.Enabled = false
			glow.Enabled = true
			glowAt.WorldPosition = target.at + (cam.CFrame.Position - target.at).Unit * 0.8
			glow.Brightness = warm * breath * 0.9
		end
	elseif rim.Enabled or glow.Enabled then
		rim.Enabled, glow.Enabled = false, false
		rim.Adornee = nil
	end
end

return Badge
