--!strict
--[[ Act: what you can do now. An enamel sign on a short string that hangs from the thing you mean, its key on a brass tag; the
second thing you can do hangs beside it, smaller. The thing itself gets a warm rim.
  Act.build(parent)
  Act.step(dt, target?, one, two)    target = { icon, alt?, at, rim? } from Ride. one, two = the keys, "" for a finger
  Act.work(done)                     0 to 1: a ring around the sign fills while you hold ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Words = require(ReplicatedStorage.Shared.Words)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Set = require(script.Parent.Set)

local Act = {}
export type Target = { icon: string, alt: string?, at: Vector3, rim: Instance? }

-- picture and enamel for every icon of Ride. Red stops somebody, green is a yes, blue is everything else
local PICTURE: { [string]: { string } } = {
	drive = { "wheel" },
	card_stop = { "stop", "badge_red" },
	card_accept = { "wave", "badge_green" },
	grab = { "grab", "badge_red" },
	suspect = { "look" },
	box = { "box" },
	sit_comfort = { "sit" },
	break_fight = { "paw" },
	wake = { "bell" },
	ext_take = { "spray" },
	exting = { "spray", "badge_red" },
	put_back = { "take" },
	drink = { "cocoa" },
	sing = { "music" },
	blanket_take = { "blanket" },
	blanket_give = { "blanket", "badge_green" },
	damp_take = { "blanket" },
	rack_hang = { "blanket" },
	rack_aside = { "push" },
	cocoa_take = { "cocoa" },
	cocoa_pour = { "drop" },
	cocoa_give = { "cocoa", "badge_green" },
	window_shut = { "window" },
	window_open = { "window" },
	lever_wheels = { "lever" },
	lever_boat = { "lever" },
	lever_sub = { "lever" },
	mud_push = { "shove" },
	part_carry = { "carry" },
	part_bolt = { "bolt" },
	buy = { "coin", "badge_green" },
	getup = { "heart", "badge_green" },
	storm_pull = { "rope", "badge_green" },
}
-- somebody with a face: the signs hang to its left, never over the eyes
local FACE = {
	card_stop = true,
	card_accept = true,
	suspect = true,
	grab = true,
	sit_comfort = true,
	break_fight = true,
	wake = true,
	blanket_give = true,
	cocoa_give = true,
	getup = true,
} :: { [string]: boolean }
type Sign = {
	aside: boolean,
	frame: Frame,
	size: UIScale,
	string: Frame,
	hook: ImageLabel,
	plate: ImageLabel,
	icon: ImageLabel,
	tag: Frame,
	letter: TextLabel,
	tin: Frame,
	tinPlate: ImageLabel,
	word: TextLabel,
	said: string,
	ring: { ImageLabel },
	cuts: { UIGradient },
	k: Move.Spring,
	turn: Move.Spring,
	hit: Move.Spring,
	flip: number,
	name: string,
	next: string?,
	key: string,
	x: number,
	y: number,
	at: Vector3?,
	first: boolean,
}
type Pair = { Sign }
local pairs_: { Pair } = {}
local now = 1
local rim: Highlight
local glow: PointLight
local glowAt: Attachment
local warm = 0
local done, doneAt = 0, 0

local function sign(parent: Instance, first: boolean): Sign
	local z = if first then 5 else 3
	local s = Instance.new("Frame")
	s.Name = "String"
	s.AnchorPoint = Vector2.new(0.5, 0.5)
	s.BackgroundColor3 = Color3.fromHex("E8D3A6")
	s.BorderSizePixel = 0
	s.ZIndex = z
	s.Visible = false
	local edge = Instance.new("UIStroke")
	edge.Color, edge.Transparency = Look.INK, 0.5
	edge.Parent = s
	s.Parent = parent
	local hook = Goods.image(parent, "eye", 0, 0)
	hook.Visible = false
	hook.ZIndex = z + 1
	-- turns around the hole at its top: the frame is twice as high
	local f = Set.frame(parent, "Sign", 130, 300, 0, 0, z + 2)
	f.Visible = false
	local size = Move.scale(f, 0)
	-- the hole lies 20 below the top of the picture, in the middle of the frame
	local plate = Set.image(f, "badge", 65, 150 + 36, 2)
	local icon = Goods.image(f, "do_take", 65, 150 + 34, Vector2.new(64, 64))
	icon.ZIndex = 3
	local tin = Set.frame(f, "Word", 120, 46, 65, 150 + 98, 1)
	local tinPlate = Set.nine(tin, "tin", 60, 24, 120, 48, 18, 1)
	local word = Set.text(tin, "", 29, Look.INK, 60, 22, 100, 34, { z = 2, scaled = false })
	local rings: { ImageLabel } = {}
	local cuts: { UIGradient } = {}
	for i, name in { "ring_right", "ring_left" } do
		local r = Set.image(f, name, 65, 150 + 32, 4, 1.04, Color3.fromHex("FFD36A"))
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.497, 0),
			NumberSequenceKeypoint.new(0.503, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = r
		r.Visible = false
		rings[i], cuts[i] = r, g
	end
	local tag = Set.key(f, "", 65, 150 + 98, 6)
	Move.scale(tag, 1.05)
	return {
		frame = f,
		size = size,
		string = s,
		hook = hook,
		plate = plate,
		icon = icon,
		tag = tag,
		letter = tag:FindFirstChild("Text") :: TextLabel,
		tin = tin,
		tinPlate = tinPlate,
		word = word,
		said = "",
		ring = rings,
		cuts = cuts,
		k = Move.spring(0, 19, 0.52),
		turn = Move.spring(0, 9, 0.16),
		hit = Move.spring(0, 30, 0.4),
		flip = 1,
		name = "",
		next = nil,
		key = "",
		x = 0,
		y = 0,
		at = nil,
		first = first,
		aside = false,
	}
end
function Act.build(parent: Instance)
	pairs_ = {}
	for i = 1, 2 do
		pairs_[i] = { sign(parent, true), sign(parent, false) }
	end
	rim = Instance.new("Highlight")
	rim.Name = "Rim"
	rim.FillColor, rim.OutlineColor = Color3.fromHex("FFC46B"), Color3.fromHex("FFD9A0")
	rim.FillTransparency, rim.OutlineTransparency = 1, 1
	rim.DepthMode = Enum.HighlightDepthMode.Occluded
	rim.Enabled = false
	rim.Parent = parent
	glowAt = Instance.new("Attachment")
	glowAt.Name = "Glow"
	glowAt.Parent = workspace.Terrain
	glow = Instance.new("PointLight")
	glow.Color = Color3.fromHex("FFC46B")
	glow.Range, glow.Brightness = 5, 0
	glow.Enabled, glow.Shadows = false, false
	glow.Parent = glowAt
end

-- the strip below the sign: the key in front, then the word. Without a word the key hangs alone below the sign
local function lay(s: Sign)
	local key = s.letter.Text ~= ""
	local w = s.said
	s.tag.Visible = key
	s.tin.Visible = w ~= ""
	if w == "" then
		s.tag.Position = UDim2.fromOffset(65, 150 + 98)
		return
	end
	s.word.Text = w
	local before = if key then 30 else 0
	local wide = math.max(70, (utf8.len(w) or #w) * 13.5, s.word.TextBounds.X) + 32 + before
	s.tin.Size = UDim2.fromOffset(wide, 48)
	s.tinPlate.Size = UDim2.fromOffset(wide, 48)
	s.tinPlate.Position = UDim2.fromOffset(wide / 2, 24)
	s.word.Position = UDim2.fromOffset((wide + before) / 2 - 2, 22)
	s.word.Size = UDim2.fromOffset(wide - before - 12, 32)
	s.tag.Position = UDim2.fromOffset(65 - wide / 2 + 18, 150 + 97)
end
-- picture and enamel of an icon of Ride
function Act.picture(icon: string): (string, string)
	local p = PICTURE[icon] or { icon }
	return if Goods.size["do_" .. p[1]] then "do_" .. p[1] else "do_take", p[2] or "badge"
end
-- the picture, the colour and the word of one sign
local function dress(s: Sign, icon: string)
	s.name = icon
	local picture, plate = Act.picture(icon)
	Goods.show(s.plate, plate)
	Goods.show(s.icon, picture)
	s.said = Words.get("act_" .. icon)
	lay(s)
end

local function move(s: Sign, dt: number, on: boolean, cam: Camera, f: number)
	s.k.to = if on then 1 else 0
	s.k.speed, s.k.bounce = if on then 19 else 28, if on then 0.52 else 1
	local k = s.k:step(dt)
	if not on and k < 0.02 then
		if s.frame.Visible then
			s.frame.Visible, s.string.Visible, s.hook.Visible = false, false, false
			s.k.x, s.k.v, s.at = 0, 0, nil
		end
		return
	end
	local at = s.at
	if not at then
		-- nothing may be left hanging in the air
		s.frame.Visible, s.string.Visible, s.hook.Visible = false, false, false
		return
	end
	local v = cam.ViewportSize
	local p, seen = cam:WorldToViewportPoint(at)
	local x, y = p.X, p.Y
	if not seen then
		x, y = s.x, s.y
	end
	x = math.clamp(x, 90 * f, v.X - 90 * f)
	y = math.clamp(y, 30 * f, v.Y - 210 * f)
	-- the string swings behind when you turn your head
	if s.frame.Visible and not Move.calm() then
		s.turn.v += math.clamp((x - s.x) / f, -40, 40) * 1.6
	else
		s.turn.x, s.turn.v = 0, 0
	end
	s.x, s.y = x, y
	local rest = if s.first then 0 elseif s.aside then 52 else -52
	local turn = math.clamp(s.turn:step(dt), -34, 34)
	if not Move.calm() then
		turn += math.sin(os.clock() * 1.7 + (if s.first then 0 else 1.4)) * 1.1
	end
	local hit = s.hit:step(dt)
	local long = ((if s.first then 26 else 142) * math.clamp(k, 0, 1.3) + hit * 9) * f
	local a = math.rad(turn * (if s.first then 1 else 0.5) + rest)
	local hx, hy = x - math.sin(a) * long, y + math.cos(a) * long
	local big = f * (if s.first then 1 else 0.86) * (if Set.small() then 1.25 else 1)
	s.size.Scale = math.max(0.01, big * (0.3 + 0.7 * k) * (1 - hit * 0.13))
	s.frame.Position = UDim2.fromOffset(hx, hy)
	s.frame.Rotation = turn
	s.string.Size = UDim2.fromOffset(math.max(2, 2.2 * f), long + 4)
	s.string.Position = UDim2.fromOffset((x + hx) / 2, (y + hy) / 2)
	s.string.Rotation = math.deg(a)
	s.hook.Position = UDim2.fromOffset(x, y)
	s.hook.Size = UDim2.fromOffset(18 * f, 18 * f)
	s.frame.Visible, s.string.Visible, s.hook.Visible = true, true, s.first
	s.tag.Rotation = -turn * 0.55 - 5 + hit * 16
	-- another thing to do with the same thing: the sign turns over
	if s.next then
		s.flip -= dt * 9
		if s.flip <= 0 then
			dress(s, s.next :: string)
			s.next = nil
			s.flip = 0
		end
	elseif s.flip < 1 then
		s.flip = math.min(1, s.flip + dt * 9)
	end
	s.icon.Size = UDim2.fromOffset(64 * math.max(0.02, s.flip), 64)
	s.plate.Size = UDim2.fromOffset(104 * (0.12 + 0.88 * s.flip), 112)
	-- how far you are with what you hold
	local ring = s.first and done > 0.005 and os.clock() - doneAt < 0.5
	for i, r in s.ring do
		r.Visible = ring
		if ring then
			local turned = if i == 1 then math.clamp(done * 360, 0, 180) else math.clamp(done * 360 - 180, 0, 180)
			-- the right half fills from the top, then the left one from below
			s.cuts[i].Rotation = (if i == 1 then 0 else 180) + turned
		end
	end
end

function Act.press()
	for _, s in pairs_[now] or {} do
		if s.at and s.first then
			s.hit.v += 17
			s.hit.x = math.max(s.hit.x, 0.5)
		end
	end
	Move.sound("signs_press", 0.7)
end
function Act.work(d: number)
	done, doneAt = d, os.clock()
end

local numbers: { [Instance]: number } = setmetatable({} :: any, { __mode = "k" }) :: any
local count = 0
local function numberOf(o: Instance): string
	if not numbers[o] then
		count += 1
		numbers[o] = count
	end
	return tostring(numbers[o])
end
local touched: Instance? = nil
local lastAt, lastIcon, place = Vector3.zero, "", 0
function Act.step(dt: number, t: Target?, one: string?, two: string?)
	local cam = workspace.CurrentCamera
	if not cam or #pairs_ == 0 then
		return
	end
	local f = math.max(Move.fitted, 0.52)
	if t then
		local beside = FACE[t.icon] == true or (t.alt ~= nil and FACE[t.alt] == true)
		local at = if beside then t.at - cam.CFrame.RightVector * 1.5 + Vector3.new(0, 0.5, 0) else t.at
		local key = if t.rim then numberOf(t.rim) else ""
		if key == "" then
			-- singing and drinking hang before your eyes and move with every step: still the same thing
			local far = (t.at - lastAt).Magnitude
			if far > 2.5 or (far > 0.75 and t.icon ~= lastIcon) then
				place += 1
			end
			key = "place " .. place
		end
		lastAt, lastIcon = t.at, t.icon
		local p = pairs_[now]
		if not p[1].at or p[1].k.to == 0 or p[1].key ~= key then
			-- this one goes, the other one comes
			now = 3 - now
			p = pairs_[now]
			for _, s in p do
				s.k.x, s.k.v, s.key = 0, 0, key
				s.frame.Visible, s.string.Visible, s.hook.Visible = false, false, false
				s.next, s.flip = nil, 1
			end
			dress(p[1], t.icon)
			if t.alt then
				dress(p[2], t.alt)
			end
			Move.sound("signs_badge", 0.35)
		end
		for i, icon in { t.icon, t.alt or "" } do
			local s = p[i]
			s.aside = beside
			s.at = if icon ~= "" then at else nil
			if icon ~= "" and s.name ~= icon and s.next ~= icon then
				s.next = icon
			end
			local letter = (if i == 1 then one else two) or ""
			if s.letter.Text ~= letter then
				s.letter.Text = letter
				lay(s)
			end
		end
	end
	for i, p in pairs_ do
		for j, s in p do
			move(s, dt, t ~= nil and i == now and (j == 1 or (t :: Target).alt ~= nil), cam, f)
		end
	end

	-- the thing itself
	local thing = if t then t.rim else nil
	if thing ~= touched then
		touched = thing
		if thing then
			rim.Adornee = thing
			warm = 0
		end
	end
	warm += ((if t then 1 else 0) - warm) * math.min(1, dt * (if t then 9 else 16))
	if warm > 0.02 then
		local breath = if Move.calm() then 0.8 else 0.8 + math.sin(os.clock() * 3) * 0.12
		rim.Enabled = thing ~= nil
		glow.Enabled = thing == nil and t ~= nil and not FACE[t.icon] -- a lamp before a face burns it out
		if thing then
			rim.OutlineTransparency = 1 - warm * 0.75 * breath
			rim.FillTransparency = 1 - warm * 0.06
		elseif t then
			glowAt.WorldPosition = t.at + (cam.CFrame.Position - t.at).Unit * 0.8
			glow.Brightness = warm * breath * 0.7
		end
	elseif rim.Enabled or glow.Enabled then
		rim.Enabled, glow.Enabled = false, false
		rim.Adornee = nil
	end
end

return Act
