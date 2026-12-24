--!strict
--[[ Talk: what is said. A piece of drawing paper beside the head of whoever speaks, and the paper strip of the radio.
  Talk.build(parent)
  Talk.bubble(text, by)       by = figure, model, CFrame or Vector3. One at a time, about 3 s
  Talk.radio(text, by?)       one after the other. by = "lou": his photograph instead of Marge's
  Talk.on(what, boolean)      "bubbles", "radio": the settings
  Talk.step(dt)
Both are drawn on the screen, not in the world: a line has to be readable from the other end of the bus. ]]
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Portrait = require(script.Parent.Portrait)
local Set = require(script.Parent.Set)

local Talk = {}
local root: Instance
local allowed = { bubbles = true, radio = true }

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
type Strip = {
	clip: Frame,
	long: number,
	out: number,
	t: number,
	hold: number,
	torn: number?,
	text: TextLabel,
	n: number,
}
local strip: Strip? = nil
local torn: { Strip } = {}
local quiet = 9

-- who speaks looks out of the round brass frame in the front of the radio
local FACE = { marge = "hound", lou = "tortoise" }
type Radio = {
	frame: Frame,
	size: UIScale,
	lamp: ImageLabel,
	k: Move.Spring,
	body: Frame,
	faces: { [string]: Portrait.Shown },
	who: string,
}
local set: Radio? = nil
local function build(): Radio
	local frame = Set.frame(root, "Radio", 156, 132, 0, 0, 4)
	local body = Set.frame(frame, "Body", 156, 132, 78, 66, 2)
	Set.image(body, "radio", 78, 66, 2)
	local lamp = Set.image(body, "radiolamp", 122, 69, 3)
	Set.image(body, "radioframe", 62, 66, 5)
	local s: Radio = {
		frame = frame,
		size = Move.scale(frame, 1),
		lamp = lamp,
		k = Move.spring(0, 12, 0.6),
		body = body,
		faces = {},
		who = "",
	}
	set = s
	return s
end
local function face(s: Radio, who: string, long: number)
	if not s.faces[who] then
		s.faces[who] = Portrait.put(s.body, { kind = FACE[who], look = 1 }, 62, 66, 82, 82, {
			z = 3,
			near = 0.78,
			back = Color3.fromHex("2C5A5C"),
			up = if who == "lou" then 0.35 else 0.75,
			turn = if who == "lou" then -16 else 16,
		})
	end
	s.who = who
	for name, f in s.faces do
		f.frame.Size = UDim2.fromOffset(if name == who then 82 else 0, 82)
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
local function print_(frame: Frame, line: string): Strip
	local n = letters(line)
	-- the paper is pushed out to the left. The words lie on it, so the first word comes first
	local clip = Set.frame(frame, "Tape", 10, 70, 0, 0, 1)
	clip.AnchorPoint = Vector2.new(1, 0.5)
	clip.Position = UDim2.fromOffset(22, 70)
	clip.Size = UDim2.fromOffset(0, 70)
	clip.ClipsDescendants = true
	local text =
		Set.text(clip, line, 29, Look.INK, 0, 0, 2000, 40, { font = Look.CALM, left = true, scaled = false, z = 3 })
	local wide = text.TextBounds.X
	if wide < 30 then
		wide = n * 13.5
	end
	-- 60 of it stay under the radio: the last word has to come out too
	local long = wide + 112
	local paper = Goods.image(clip, "tape", 0, 0, Vector2.new(long, 70))
	paper.AnchorPoint = Vector2.new(0, 0.5)
	paper.Position = UDim2.fromOffset(0, 35)
	paper.ScaleType = Enum.ScaleType.Tile
	paper.TileSize = UDim2.fromOffset(300, 70)
	paper.ZIndex = 1
	-- one end is torn
	text.AnchorPoint = Vector2.new(0, 0.5)
	text.Position = UDim2.fromOffset(30, 31)
	text.Size = UDim2.fromOffset(wide + 10, 40)
	return { clip = clip, long = long, out = 0, t = 0, hold = 1.7 + n * 0.045, torn = nil, text = text, n = n }
end
local heard = 0
local function stepRadio(dt: number)
	local busy = strip ~= nil or #queue > 0
	quiet = if busy then 0 else quiet + dt
	if not set and not busy then
		return
	end
	local s: Radio = set or build()
	s.k.to = if quiet < 0.5 then 1 else 0
	local k = s.k:step(dt)
	if k < 0.01 and quiet > 0.6 and #torn == 0 then
		s.frame.Visible = false
		return
	end
	s.frame.Visible = true
	if s.who ~= "" then
		s.faces[s.who].step(dt)
	end
	local v = Set.view()
	local small = Set.small()
	local now = strip
	local need = (if now then now.long else 500) + 190
	local f = math.min(Set.fit(200, 132, if small then 0.72 else 0.9), (v.X * 0.94) / need)
	s.size.Scale = f
	s.frame.Position = UDim2.fromOffset(v.X - 90 * f + (1 - k) * 210 * f, 78 * f + 8)
	if not now and #queue > 0 and k > 0.75 then
		local next_ = table.remove(queue, 1) :: { line: string, by: string }
		now = print_(s.frame, next_.line)
		strip = now
		face(s, next_.by, 1.4 + letters(next_.line) * 0.045)
		Move.sound("signs_radio", 0.5)
	end
	local talking = false
	if now then
		now.t += dt
		if now.out < now.long then
			talking = true
			-- letter by letter, but never slower than 1.2 s
			now.out = math.min(now.long, now.out + dt * math.max(720, now.long / 1.2))
			if os.clock() - heard > 0.07 then
				heard = os.clock()
				Move.sound("signs_tape", 0.18)
			end
		else
			now.hold -= dt
			if now.hold < 0 or (#queue > 0 and now.hold < now.n * 0.02) then
				now.torn = 0
				table.insert(torn, now)
				strip = nil
				Move.sound("signs_tear", 0.5)
			end
		end
		now.clip.Size = UDim2.fromOffset(now.out, 70)
	end
	for i = #torn, 1, -1 do
		local t = torn[i]
		local a = (t.torn or 0) + dt
		t.torn = a
		-- torn off with one pull: it slides out and down
		t.clip.Position = UDim2.fromOffset(22 - a * 500, 70 + a * a * 1500)
		if a > 0.6 then
			t.clip:Destroy()
			table.remove(torn, i)
		end
	end
	local on = talking and math.sin(os.clock() * 38) > -0.4
	s.lamp.ImageTransparency = if on then 0 elseif strip then 0.35 else 0.75
	s.body.Rotation = if talking and not Move.calm() then math.sin(os.clock() * 47) * 0.8 else 0
end

-- how much the radio takes away at the top, in pixels of the screen: what hangs there makes room before it comes
function Talk.space(): number
	local s = set
	local here = strip ~= nil or #queue > 0 or quiet < 0.5 or #torn > 0
	return if here then 148 * (if s then s.size.Scale else Move.fitted) else 0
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
	if strip then
		strip.hold = 0
	end
end

return Talk
