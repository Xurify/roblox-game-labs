--!strict
--[[ Talk: what is said. A piece of drawing paper beside the head of whoever speaks, and the panel of the radio: a face and the
whole sentence at once.
  Talk.build(parent)
  Talk.bubble(text, by)       by = figure, model, CFrame or Vector3. One at a time, about 3 s
  Talk.radio(text, by?)       one after the other. by = "lou": his photograph instead of Marge's
  Talk.on(what, boolean)      "bubbles", "radio": the settings
  Talk.step(dt)
Both are drawn on the screen, not in the world: a line has to be readable from the other end of the bus. ]]
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Portrait = require(script.Parent.Portrait)
local Set = require(script.Parent.Set)

local Talk = {}
local root: Instance
local allowed = { bubbles = false, radio = false }

type Bubble = {
	frame: Frame,
	body: Frame,
	tail: ImageLabel,
	text: TextLabel,
	size: UIScale,
	k: Move.Spring,
	w: number,
	h: number,
	by: any,
	up: number,
	t: number,
	long: number,
	n: number,
	x: number,
	y: number,
	left: boolean,
}
local bubbles: { Bubble } = {}

local function letters(s: string): number
	return utf8.len(s) or #s
end

function Talk.bubble(line: string, by: any)
	if line == "" or not allowed.bubbles then
		return
	end
	for _, b in bubbles do
		b.long = math.min(b.long, b.t) -- the old one makes room
	end
	local n = letters(line)
	local most = if n > 26 then 270 else 320
	local frame = Set.frame(root, "Bubble", 10, 10, -500, -500, 3)
	local body = Set.frame(frame, "Body", 10, 10, 0, 0)
	local text = Set.text(
		body,
		line,
		27,
		Look.INK,
		0,
		0,
		most,
		200,
		{ font = Look.CALM, wrap = true, scaled = false, z = 3, line = 1.02 }
	)
	-- the paper is cut to the size of what is said
	local bounds = text.TextBounds
	if bounds.X < 20 then
		bounds = Vector2.new(math.min(most, n * 13), math.ceil(n * 13 / most) * 28)
	end
	local w, h = math.max(74, bounds.X + 54), bounds.Y + 42
	body.Size = UDim2.fromOffset(w, h)
	body.Position = UDim2.fromOffset(5, 5)
	Set.nine(body, "bubble", w / 2, h / 2 + 3, w + 18, h + 20, 42, 1)
	local tail = Set.image(body, "bubbletail", w * 0.3, h + 8, 2)
	text.Position = UDim2.fromOffset(w / 2, h / 2 + 1)
	text.Size = UDim2.fromOffset(bounds.X + 14, bounds.Y + 6)
	text.MaxVisibleGraphemes = 0
	local v = Set.top(by)
	table.insert(bubbles, {
		frame = frame,
		body = body,
		tail = tail,
		text = text,
		size = Move.scale(body, 0.01),
		k = Move.spring(0, 18, 0.5),
		w = w,
		h = h,
		by = by,
		up = v,
		t = 0,
		long = 1.6 + n * 0.055,
		n = n,
		x = 0,
		y = 0,
		left = false,
	})
	bubbles[#bubbles].k.to = 1
	Move.sound("signs_bubble", 0.4)
end

local function stepBubble(b: Bubble, dt: number, cam: Camera): boolean
	b.t += dt
	local going = b.t > b.long
	b.k.to = if going then 0 else 1
	b.k.speed, b.k.bounce = if going then 26 else 18, if going then 1 else 0.5
	local k = b.k:step(dt)
	if going and k < 0.05 then
		b.frame:Destroy()
		return false
	end
	local at = Set.place(b.by)
	if not at then
		b.long = math.min(b.long, b.t)
		return true
	end
	local v = cam.ViewportSize
	local f = Set.fit(b.w, b.h, 0.62)
	b.size.Scale = math.max(0.01, k) * f
	local p = cam:WorldToViewportPoint(at + Vector3.new(0, b.up + 0.35, 0))
	local x, y = p.X, p.Y
	if p.Z < 0 then
		-- behind me: at the edge of the picture on that side
		x = if x < v.X / 2 then v.X else 0
		y = v.Y * 0.4
	end
	local w, h = b.w * f, b.h * f
	-- the paper lies above and beside the head
	if b.t <= dt * 1.5 then
		b.left = x > v.X * 0.62
	end
	local side = if b.left then -1 else 1
	local cx = math.clamp(x + side * w * 0.24, w / 2 + 14, v.X - w / 2 - 14)
	local cy = math.clamp(y - h / 2 - 26 * f, h / 2 + 52 * f, v.Y - h / 2 - 60 * f)
	if b.t <= dt * 1.5 then
		b.x, b.y = cx, cy
	end
	local soft = math.min(1, dt * 16)
	b.x += (cx - b.x) * soft
	b.y += (cy - b.y) * soft
	b.frame.Position = UDim2.fromOffset(b.x, b.y)
	local tx = math.clamp((x - b.x) / f, -b.w / 2 + 38, b.w / 2 - 38)
	b.tail.Position = UDim2.fromOffset(b.w / 2 + tx, b.h + 9)
	-- the tail always leans to the one who speaks
	b.tail.Size = UDim2.fromOffset(if tx > 0 then -44 else 44, 40)
	b.tail.Visible = p.Z > 0
	b.text.MaxVisibleGraphemes = math.floor(math.max(0, b.t - 0.06) * 46)
	b.body.Rotation = if Move.calm() then 0 else math.sin(b.t * 2.1) * 0.8 + (1 - k) * -14 * side
	return true
end

-- ---------------------------------------------------------------- the radio
local queue: { { line: string, by: string } } = {}
local quiet = 9
local said: { t: number, hold: number, n: number }? = nil

-- who speaks looks out of the small picture beside the words
local FACE = { marge = "hound", lou = "tortoise" }
local PIC, PAD, MOST = 76, 12, 440
type Radio = {
	frame: Frame,
	size: UIScale,
	k: Move.Spring,
	text: TextLabel,
	name: TextLabel,
	faces: { [string]: Portrait.Shown },
	who: string,
	wide: number,
	high: number,
}
local set: Radio? = nil
local function build(): Radio
	local frame = Set.frame(root, "Radio", 400, 100, 0, 0, 4)
	frame.AnchorPoint = Vector2.new(1, 0)
	frame.BackgroundColor3 = Color3.fromHex("2B1D22")
	frame.BackgroundTransparency = 0.12
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 14)
	local name =
		Set.text(frame, "", 19, Color3.fromHex("FFCB52"), 0, 0, 300, 22, { left = true, scaled = false, z = 3 })
	name.AnchorPoint = Vector2.zero
	local text = Set.text(
		frame,
		"",
		26,
		Color3.fromHex("FFF4DC"),
		0,
		0,
		MOST,
		64,
		{ font = Look.CALM, left = true, scaled = false, z = 3 }
	)
	text.AnchorPoint = Vector2.zero
	text.TextWrapped = true
	text.TextYAlignment = Enum.TextYAlignment.Top
	local s: Radio = {
		frame = frame,
		size = Move.scale(frame, 1),
		k = Move.spring(0, 16, 0.85),
		text = text,
		name = name,
		faces = {},
		who = "",
		wide = 400,
		high = 100,
	}
	set = s
	return s
end
local function face(s: Radio, who: string, long: number)
	if not s.faces[who] then
		local f = Portrait.put(s.frame, { kind = FACE[who], look = 1 }, PAD + PIC / 2, PAD + PIC / 2, PIC, PIC, {
			z = 3,
			near = 0.78,
			back = Color3.fromHex("2C5A5C"),
			up = if who == "lou" then 0.35 else 0.75,
			turn = if who == "lou" then -16 else 16,
		})
		Instance.new("UICorner", f.frame).CornerRadius = UDim.new(0, 10)
		s.faces[who] = f
	end
	s.who = who
	for name, f in s.faces do
		f.frame.Size = UDim2.fromOffset(if name == who then PIC else 0, PIC)
	end
	s.faces[who].talk(long)
end
function Talk.radio(line: string, by: string?)
	if line == "" or not allowed.radio then
		return
	end
	table.insert(queue, { line = line, by = if by == "lou" then "lou" else "marge" })
	if #queue > 2 then
		table.remove(queue, 1)
	end
end
-- the panel is as big as its words. TextBounds counts the pixels of the screen, so the scale of the panel is taken out again
local function wrap(s: Radio)
	local n = letters(s.text.Text)
	local b = s.text.TextBounds / math.max(0.1, s.size.Scale)
	local wide = if b.X > 30 then math.min(MOST, b.X + 4) else math.min(MOST, n * 13)
	local high = if b.Y > 10 then b.Y else math.ceil(n * 13 / MOST) * 28
	s.wide = PAD * 2 + PIC + math.max(wide, 90) + PAD + 8
	s.high = math.max(PIC + PAD * 2, PAD * 2 + 21 + high)
	s.frame.Size = UDim2.fromOffset(s.wide, s.high)
end
-- the whole sentence stands there at once: nobody has to wait for a word
local function put(s: Radio, line: string, by: string): number
	local n = letters(line)
	local left = PAD * 2 + PIC
	s.name.Text = if by == "lou" then "Lou" else "Marge"
	s.name.Position = UDim2.fromOffset(left, PAD - 2)
	s.text.Text = line
	s.text.Size = UDim2.fromOffset(MOST, 96)
	s.text.Position = UDim2.fromOffset(left, PAD + 21)
	wrap(s)
	return n
end
local function stepRadio(dt: number)
	local busy = said ~= nil or #queue > 0
	quiet = if busy then 0 else quiet + dt
	if not set and not busy then
		return
	end
	local s: Radio = set or build()
	local now = said
	if not now and #queue > 0 then
		local next_ = table.remove(queue, 1) :: { line: string, by: string }
		local n = put(s, next_.line, next_.by)
		now = { t = 0, hold = 2.4 + n * 0.06, n = n }
		said = now
		face(s, next_.by, 1 + n * 0.045)
		Move.sound("signs_radio", 0.5)
	end
	s.k.to = if said then 1 else 0
	local k = s.k:step(dt)
	if k < 0.01 and not said then
		s.frame.Visible = false
		return
	end
	s.frame.Visible = true
	if s.who ~= "" then
		s.faces[s.who].step(dt)
	end
	wrap(s)
	local v = Set.view()
	local f = math.min(Set.fit(200, 100, if Set.small() then 0.78 else 0.95), (v.X * 0.6) / s.wide)
	s.size.Scale = f
	s.frame.Position = UDim2.fromOffset(v.X - 14 + (1 - k) * (s.wide * f + 30), 14)
	if now then
		now.t += dt
		-- the next one waits: this one gives way as soon as it can have been read
		if now.t > now.hold or (#queue > 0 and now.t > now.hold * 0.72) then
			said = nil
		end
	end
end

-- how much the radio takes away at the top, in pixels of the screen: what hangs there makes room before it comes
function Talk.space(): number
	local s = set
	local here = said ~= nil or #queue > 0 or quiet < 0.3
	return if here then (if s then (s.high + 22) * s.size.Scale else 120 * Move.fitted) else 0
end
function Talk.on(what: "bubbles" | "radio", on: boolean)
	allowed[what] = on
end
function Talk.build(parent: Instance)
	root = parent
end
function Talk.step(dt: number)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	for i = #bubbles, 1, -1 do
		if not stepBubble(bubbles[i], dt, cam) then
			table.remove(bubbles, i)
		end
	end
	stepRadio(dt)
end
function Talk.clear()
	table.clear(queue)
	for _, b in bubbles do
		b.long = 0
	end
	if said then
		said.hold = 0
	end
end

return Talk
