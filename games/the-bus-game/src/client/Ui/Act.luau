--!strict
--[[ Act: what you can do now, in one fixed place below the middle of the picture: a key and a few words. Nothing hangs in the
world (the owner, docs/playtest-1.md, A7). The thing you mean gets a warm rim, so that you know what the words are about.
  Act.build(parent)
  Act.step(dt, target?, one, two)    target = { icon, alt?, at, rim?, note? } from Ride. one, two = the keys, "" for a finger.
                                     note = what stands behind the words: a price, how much is left
  Act.lift(y?)                       stands higher for a while (over the control panel), nil = back in its place
  Act.work(done)                     0 to 1: a bar under the words fills while you hold
  Act.picture(icon)                  picture and enamel for the thumb buttons ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Words = require(ReplicatedStorage.Shared.Words)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Set = require(script.Parent.Set)

local Act = {}
export type Target = { icon: string, alt: string?, at: Vector3, rim: Instance?, note: string? }

local PICTURE: { [string]: { string } } = {
	drive = { "wheel" },
	yard_sit = { "sit" },
	yard_wheel = { "wheel" },
	yard_drive = { "wheel", "badge_green" },
	yard_stand = { "sit" },
	yard_shut = { "do_lock" },
	yard_open = { "do_lock" },
	yard_invite = { "wave" },
	yard_alone = { "wheel" },
	card_stop = { "stop", "badge_red" },
	card_accept = { "wave", "badge_green" },
	caller_yes = { "wave", "badge_green" },
	caller_no = { "stop", "badge_red" },
	grab = { "paw", "badge_red" },
	grab_kid = { "paw", "badge_red" },
	check_card = { "book", "badge_green" },
	leave = { "wave" },
	carry = { "paw", "badge_green" },
	lead_kid = { "paw" },
	putdown = { "paw" },
	handover = { "paw", "badge_green" },
	move_seat = { "sit" },
	box = { "box" },
	lid_open = { "box" },
	lid_close = { "box" },
	sit_comfort = { "sit" },
	stand = { "sit" },
	candy = { "candy", "badge_green" },
	candy_take = { "candy" },
	medicine_take = { "bottle" },
	medicine_give = { "bottle", "badge_green" },
	break_fight = { "paw" },
	wake = { "bell" },
	cake_fix = { "paw", "badge_green" },
	wipe = { "mop" },
	case_take = { "pencil" },
	draw_give = { "pencil", "badge_green" },
	draw_take = { "take", "badge_green" },
	draw_pencil = { "pencil" },
	draw_sharpen = { "pencil", "badge_green" },
	draw_light = { "relight" },
	draw_hang = { "take", "badge_green" },
	lap_take = { "take" },
	lap_give = { "take", "badge_green" },
	own_take = { "take" },
	own_give = { "take", "badge_green" },
	shelf_put = { "shelfup", "badge_green" },
	ext_take = { "spray" },
	spray = { "spray" },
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
	pump = { "jug" },
	bowl_fill = { "bowl", "badge_green" },
	window_shut = { "window" },
	window_open = { "window" },
	curtain_shut = { "curtain" },
	curtain_open = { "curtain" },
	mop_take = { "mop" },
	broom_take = { "broom" },
	rag_take = { "mop" },
	sweep = { "broom" },
	wipe_seat = { "mop" },
	hatch_open = { "hatch", "badge_green" },
	hatch_shut = { "hatch" },
	rope_throw = { "rope", "badge_green" },
	rope_pull = { "rope", "badge_green" },
	lever_wheels = { "lever" },
	lever_boat = { "lever" },
	lever_up = { "lever" },
	lights_off = { "switch" },
	lever_sub = { "lever" },
	lever_blimp = { "lever" },
	burner = { "relight", "badge_green" },
	sew = { "bolt", "badge_green" },
	strap = { "rope", "badge_green" },
	sack = { "carry", "badge_green" },
	lever_home = { "lever" },
	lever_stay = { "lever" },
	story_give = { "take", "badge_green" },
	gift_take = { "take", "badge_green" },
	story_crumbs = { "candy" },
	story_punch = { "bolt" },
	story_clasp = { "paw" },
	story_tape = { "take" },
	story_hang = { "take", "badge_green" },
	story_lamp = { "paw", "badge_green" },
	story_proof = { "take" },
	story_drawing = { "take" },
	story_back = { "paw", "badge_green" },
	story_keep = { "heart" },
	story_tell = { "bell" },
	aloft = { "paw", "badge_green" },
	mend = { "bolt", "badge_green" },
	mud_push = { "shove" },
	part_carry = { "carry" },
	part_bolt = { "bolt" },
	buy = { "coin", "badge_green" },
	getup = { "heart", "badge_green" },
	getup_self = { "heart", "badge_green" },
	panel = { "switch" },
	heat_on_1 = { "switch", "badge_green" },
	heat_off_1 = { "switch" },
	heat_on_2 = { "switch", "badge_green" },
	heat_off_2 = { "switch" },
	heat_on_3 = { "switch", "badge_green" },
	heat_off_3 = { "switch" },
	heat_on_4 = { "switch", "badge_green" },
	heat_off_4 = { "switch" },
	heat_on_5 = { "switch", "badge_green" },
	heat_off_5 = { "switch" },
	panel_back = { "take" },
	shut_all = { "window" },
	lock = { "wheel", "badge_green" },
	unlock = { "wheel" },
	head_on = { "relight", "badge_green" },
	head_off = { "relight" },
	wipe_glass = { "window", "badge_green" },
	bolt_on = { "hatch", "badge_green" },
	bolt_off = { "hatch" },
	radio_on = { "music", "badge_green" },
	radio_off = { "music" },
	red = { "paw" },
	fuse = { "bolt", "badge_red" },
	pick = { "take" },
	["return"] = { "take", "badge_green" },
	paw = { "paw", "badge_green" },
	storm_pull = { "rope", "badge_green" },
}
function Act.picture(icon: string): (string, string)
	local p = PICTURE[icon] or { icon }
	return if Goods.size["do_" .. p[1]] then "do_" .. p[1] else "do_take", p[2] or "badge"
end

type Row = {
	frame: Frame,
	size: UIScale,
	key: Frame,
	letter: TextLabel,
	word: TextLabel,
	bar: Frame,
	fill: Frame,
	said: string,
	cap: string,
	wide: number,
	k: Move.Spring,
	hit: Move.Spring,
}
local rows: { Row } = {}
local holder: Frame? = nil
local dot: Frame
local rim: Highlight
local warm = 0
local done, doneAt = 0, 0

local HIGH = 52
local function row(parent: Instance, main: boolean): Row
	local f = Instance.new("Frame")
	f.Name = if main then "First" else "Second"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = Color3.fromHex("2B1D22")
	f.BackgroundTransparency = 0.22
	f.BorderSizePixel = 0
	f.Visible = false
	f.Parent = parent
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 14)
	local size = Move.scale(f, 1)
	local key = Instance.new("Frame")
	key.Name = "Key"
	key.AnchorPoint = Vector2.new(0, 0.5)
	key.Position = UDim2.new(0, 8, 0.5, 0)
	key.Size = UDim2.fromOffset(36, 36)
	key.BackgroundColor3 = if main then Color3.fromHex("FFCB52") else Color3.fromHex("F5E9D0")
	key.BorderSizePixel = 0
	key.ZIndex = 2
	key.Parent = f
	Instance.new("UICorner", key).CornerRadius = UDim.new(0, 9)
	local letter = Instance.new("TextLabel")
	letter.Size = UDim2.fromScale(1, 1)
	letter.BackgroundTransparency = 1
	letter.FontFace = Look.BIG
	letter.TextSize = 26
	letter.TextColor3 = Color3.fromHex("3A2119")
	letter.ZIndex = 3
	letter.Text = ""
	letter.Parent = key
	local word = Instance.new("TextLabel")
	word.Name = "Word"
	word.BackgroundTransparency = 1
	word.AnchorPoint = Vector2.new(0, 0.5)
	word.Size = UDim2.new(1, -56, 1, 0)
	word.Position = UDim2.new(0, 54, 0.5, 0)
	word.FontFace = Look.BIG
	word.TextSize = 25
	word.TextXAlignment = Enum.TextXAlignment.Left
	word.TextColor3 = Color3.fromHex("FFF4DC")
	word.RichText = true
	word.ZIndex = 2
	word.Text = ""
	word.Parent = f
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 1, 7)
	bar.Size = UDim2.new(1, -8, 0, 9)
	bar.BackgroundColor3 = Color3.fromHex("2B1D22")
	bar.BackgroundTransparency = 0.25
	bar.BorderSizePixel = 0
	bar.Visible = false
	bar.Parent = f
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.fromHex("FFCB52")
	fill.BorderSizePixel = 0
	fill.Parent = bar
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	return {
		frame = f,
		size = size,
		key = key,
		letter = letter,
		word = word,
		bar = bar,
		fill = fill,
		said = "",
		cap = "",
		wide = 0,
		k = Move.spring(0, 26, 0.9),
		hit = Move.spring(0, 30, 0.45),
	}
end
function Act.build(parent: Instance)
	local h = Instance.new("Frame")
	h.Name = "Prompt"
	h.AnchorPoint = Vector2.new(0.5, 0.5)
	h.Position = UDim2.fromScale(0.5, 0.79)
	h.Size = UDim2.fromOffset(10, HIGH)
	h.BackgroundTransparency = 1
	h.ZIndex = 5
	h.Parent = parent
	holder = h
	rows = { row(h, true), row(h, false) }
	dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(5, 5)
	dot.BackgroundColor3 = Color3.fromHex("FFF4DC")
	dot.BackgroundTransparency = 0.35
	dot.BorderSizePixel = 0
	dot.Visible = false
	dot.Parent = parent
	Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
	local edge = Instance.new("UIStroke")
	edge.Color, edge.Transparency, edge.Thickness = Look.INK, 0.6, 1
	edge.Parent = dot
	rim = Instance.new("Highlight")
	rim.Name = "Rim"
	rim.FillColor, rim.OutlineColor = Color3.fromHex("FFC46B"), Color3.fromHex("FFE2B0")
	rim.FillTransparency, rim.OutlineTransparency = 1, 1
	rim.DepthMode = Enum.HighlightDepthMode.Occluded
	rim.Enabled = false
	rim.Parent = parent
end

-- somewhere else for a while, as a share of the screen: the control panel lies where the words stand. nil = back in their place
local lifted: number? = nil
function Act.lift(y: number?)
	if y ~= lifted and holder then
		lifted = y
		holder.Position = UDim2.fromScale(0.5, y or 0.79)
	end
end

function Act.press()
	local r = rows[1]
	if r and r.k.to > 0 then
		r.hit.x = math.max(r.hit.x, 0.4)
		r.hit.v += 10
	end
	Move.sound("signs_press", 0.7)
end
function Act.work(d: number)
	done, doneAt = d, os.clock()
end

local function say(r: Row, text: string, key: string)
	if r.said == text and r.cap == key then
		return
	end
	r.said, r.cap = text, key
	r.word.Text = text
	r.letter.Text = key
	r.key.Visible = key ~= ""
	r.word.Position = UDim2.new(0, if key ~= "" then 54 else 16, 0.5, 0)
	local plain = string.gsub(text, "<[^>]+>", "")
	r.wide = math.max(90, (utf8.len(plain) or #plain) * 13.2 + (if key ~= "" then 74 else 34))
end
local touched: Instance? = nil
function Act.step(dt: number, t: Target?, one: string?, two: string?)
	local h = holder
	if not h then
		return
	end
	local f = math.max(Move.fitted, 0.6) * (if Set.small() then 1.6 else 1.2)
	local texts = { "", "" }
	if t then
		texts[1] = if t.icon ~= "" then Words.get("act_" .. t.icon) else ""
		texts[2] = if t.alt then Words.get("act_" .. t.alt) else ""
		if t.note and texts[1] ~= "" then
			texts[1] ..= '  <font color="#FFCB52">' .. t.note .. "</font>"
		end
	end
	local all = 0
	for i, r in rows do
		local on = texts[i] ~= ""
		if on then
			say(r, texts[i], (if i == 1 then one else two) or "")
			all += r.wide + (if all > 0 then 14 else 0)
		end
		r.k.to = if on then 1 else 0
		if not on and all > 0 then
			r.k.x, r.k.v = 0, 0 -- the other one takes its place now: two texts never cross
		end
	end
	local x = -all / 2
	for i, r in rows do
		local k = r.k:step(dt)
		local hit = r.hit:step(dt)
		r.frame.Visible = k > 0.03
		if texts[i] ~= "" then
			r.frame.Size = UDim2.fromOffset(r.wide, HIGH)
			r.frame.Position = UDim2.new(0.5, (x + r.wide / 2) * f, 0.5, 0)
			x += r.wide + 14
		end
		r.size.Scale = f * (0.86 + 0.14 * math.clamp(k, 0, 1.1)) * (1 - math.clamp(hit, 0, 1) * 0.1)
		r.frame.BackgroundTransparency = 1 - 0.88 * math.clamp(k, 0, 1)
		r.word.TextTransparency = 1 - math.clamp(k, 0, 1)
		r.key.BackgroundTransparency, r.letter.TextTransparency = 1 - math.clamp(k, 0, 1), 1 - math.clamp(k, 0, 1)
	end
	local bar = done > 0.005 and os.clock() - doneAt < 0.5
	rows[1].bar.Visible = bar
	if bar then
		rows[1].fill.Size = UDim2.fromScale(math.clamp(done, 0, 1), 1)
	end
	dot.Visible = not game:GetService("UserInputService").MouseIconEnabled
	dot.Size = if t then UDim2.fromOffset(8, 8) else UDim2.fromOffset(5, 5)
	dot.BackgroundTransparency = if t then 0.05 else 0.4

	-- the thing itself
	local thing = if t then t.rim else nil
	if thing ~= touched then
		touched = thing
		if thing then
			rim.Adornee = thing
			warm = 0
		end
	end
	warm += ((if t then 1 else 0) - warm) * math.min(1, dt * (if t then 12 else 16))
	rim.Enabled = thing ~= nil and warm > 0.02
	if rim.Enabled then
		rim.OutlineTransparency = 1 - warm * 0.85
		rim.FillTransparency = 1 - warm * 0.05
	elseif rim.Adornee and not thing then
		rim.Adornee = nil
	end
end

return Act
