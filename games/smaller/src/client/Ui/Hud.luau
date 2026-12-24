--!strict
-- Everything between you and the picture, out of a sewing drawer: tape measure, tags on string, a name tape for the one
-- line of words, a match for the time, the Play and Again tags, settings. The words come from Words, the pieces from Paper.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local Contract = require(ReplicatedStorage:WaitForChild("Shared", 10).Contract)
local Town = require(ReplicatedStorage:WaitForChild("Shared", 10).Sim.Town)
local Controls = require(Client.Controls)
local Things = require(Client.Things)
local Words = require(Client.Words)
local Live = require(script.Parent.Live)
local Paper = require(script.Parent.Paper)
local Settings = require(script.Parent.Settings)
local Spring = require(script.Parent.Spring)
local Thread = require(script.Parent.Thread)

local Hud = {
	play = function() end, -- set by Main
	again = function() end,
	keep = function(_: string) end,
	titled = false,
}
local v2, px, d2 = Vector2.new, UDim2.fromOffset, UDim2.new
local MID = v2(0.5, 0.5)
local INK, RED = Paper.ink, Paper.red

local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 5
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 10)
local scale = Instance.new("UIScale")
scale.Parent = gui
Hud.gui = gui

local function plain(parent: Instance, name: string, size: UDim2, at: UDim2): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size, f.Position = size, at
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end
local function view(): Vector2
	return workspace.CurrentCamera.ViewportSize / scale.Scale
end
local function long(text: string, size: number, font: Font): number
	local p = Instance.new("GetTextBoundsParams")
	p.Text, p.Size, p.Font, p.Width = text, size, font, 2000
	local ok, r = pcall(function()
		return TextService:GetTextBoundsAsync(p)
	end)
	return if ok then r.X else #text * size * 0.5
end
-- a stamp with a key on it
local function key(parent: Instance, text: string, size: number): (ImageLabel, TextLabel)
	local s = Paper.image(parent, "stamp", { Size = px(size, size) })
	local t = Paper.text(s, text, math.floor(size * 0.6), INK, { Position = px(-1, -2) })
	return s, t
end

-- ------------------------------------------------------------ title: one big tag, and the keys on a slip
local title = plain(gui, "Title", d2(1, 0, 1, 0), px(0, 0))
local play = Paper.image(
	title,
	"tagBig",
	{ Name = "Play", Size = px(430, 160), AnchorPoint = MID, Active = true },
	{ 112, 60, 398, 108 },
	true
)
local playText = Paper.text(play, Words.play, 84, RED, { Position = px(30, -8) })
local playLive = Live.new(play, -2)
playLive:button(function()
	Hud.play()
end)
local playThread = Thread.new(title, 5)
play.ZIndex = 4
local keys = plain(title, "Keys", px(0, 60), d2(0.5, 0, 1, -58))
keys.AnchorPoint = MID
keys.AutomaticSize = Enum.AutomaticSize.X
local keysLive = Live.new(keys)
keysLive.show.z = 1
do
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Padding = UDim.new(0, 6)
	l.Parent = keys
	local n = 0
	for _, k in Words.keys do
		for letter in string.gmatch(k[1], "%S+") do
			n += 1
			if #letter > 1 then
				local s = Paper.image(
					keys,
					"stampWide",
					{ Size = px(38 + #letter * 17, 72), LayoutOrder = n },
					{ 40, 20, 104, 48 }
				)
				Paper.text(s, letter, 34, INK, { Position = px(-1, -4) })
			else
				key(keys, letter, 62).LayoutOrder = n
			end
		end
		n += 1
		local t = Paper.text(keys, k[2], 28, Paper.cotton, { LayoutOrder = n, FontFace = Paper.calm })
		t.Size = px(long(k[2], 28, Paper.calm) + 44, 50)
	end
end

-- where the string of the Play tag is tied to, in the world. Set by Moments
Hud.knot = nil :: Vector3?
Hud.body = nil :: Vector3? -- your own middle, so that no tag hangs in front of you. Set by Main
function Hud.title(on: boolean, _town: any?)
	playText.Text = Words.play
	playLive:set(on)
	keysLive:set(on and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse, true)
	if not on then
		playThread:hide()
	end
end

-- ------------------------------------------------------------ while you play
local game_ = plain(gui, "Game", d2(1, 0, 1, 0), px(0, 0))
local playing = Spring.new(0, 1.5, 0.78)

-- your size: a tape measure. Its brass end is the floor, the pin is at your height, and as you shrink the centimetres
-- grow past it
local FLOOR, TALL = 600, 440 -- where the brass end hangs, and how long your body is on the tape
local measure = plain(game_, "Measure", px(260, FLOOR + 60), d2(1, -250, 0, 0))
local measureScale = Instance.new("UIScale")
measureScale.Parent = measure
local tapeBody = Paper.image(
	measure,
	"measure",
	{ Size = px(112, FLOOR + 400), Position = px(130, -400), ScaleType = Enum.ScaleType.Tile, TileSize = px(112, 128) }
)
Paper.image(measure, "measureEnd", { Size = px(112, 62), Position = px(130, FLOOR), ZIndex = 3 })
local ticksIn = plain(measure, "Ticks", px(92, FLOOR), px(136, 0))
ticksIn.ClipsDescendants = true
ticksIn.ZIndex = 2
Paper.image(measure, "pin", { Size = px(176, 60), Position = px(16, FLOOR - TALL - 24), ZIndex = 4 })
local ticks: { Frame } = {}
local numbers: { TextLabel } = {}
local drawn = 0
local nudge = Spring.new(0, 2.4, 0.3)
local function measureTo(cm: number)
	if math.abs(cm / drawn - 1) < 0.0012 then
		return
	end
	drawn = cm
	local one = TALL / cm -- screen per centimetre
	local step = 1000
	for _, s in { 0.1, 0.5, 1, 5, 10, 50, 100 } do
		if s * one >= 9 then
			step = s
			break
		end
	end
	local word = 1000
	for _, s in { 1, 2, 5, 10, 20, 50, 100 } do
		if s * one >= 50 then
			word = s
			break
		end
	end
	local long_ = if step == 0.1
		then 1
		elseif step == 0.5 then 5
		elseif step == 1 then 10
		elseif step == 5 then 50
		else 100
	local n, m = 0, 0
	for i = 1, math.floor((FLOOR + 10) / (step * one)) do
		local at = i * step
		local y = FLOOR - at * one
		n += 1
		local f = ticks[n]
		if not f then
			f = Instance.new("Frame")
			f.BorderSizePixel, f.BackgroundColor3 = 0, INK
			f.AnchorPoint = v2(0, 0.5)
			f.Parent = ticksIn
			ticks[n] = f
		end
		local r = at / long_
		local whole = math.abs(r - math.round(r)) < 1e-3
		local half = math.abs(r * 2 - math.round(r * 2)) < 1e-3
		f.Size = px(if whole then 40 elseif half then 27 else 16, if whole then 3.4 else 2.2)
		f.Position = px(5, y)
		f.Visible = true
		local w = at / word
		if math.abs(w - math.round(w)) < 1e-3 then
			m += 1
			local t = numbers[m]
			if not t then
				t = Paper.text(ticksIn, "", 31, INK, { TextXAlignment = Enum.TextXAlignment.Right })
				t.Size = px(82, 32)
				numbers[m] = t
			end
			local text = tostring(math.round(at))
			if t.Text ~= text then
				t.Text = text
			end
			t.Position = px(0, y - 33)
			t.Visible = true
		end
	end
	for i = n + 1, #ticks do
		ticks[i].Visible = false
	end
	for i = m + 1, #numbers do
		numbers[i].Visible = false
	end
end
-- the picture swells: the tape gets a tug
function Hud.tug()
	nudge.v += 260
end

-- the time that is left: a match that burns down. Only in the last minute
local burn = plain(game_, "Match", px(420, 40), d2(0.5, 0, 0, 58))
burn.AnchorPoint = MID
local burnLive = Live.new(burn, -2)
local fresh = plain(burn, "Fresh", d2(1, 0, 1, 0), px(0, 0))
fresh.ClipsDescendants = true
Paper.image(fresh, "match", { Size = px(420, 40) })
local burnt = plain(burn, "Burnt", d2(1, 0, 1, 0), px(0, 0))
burnt.ClipsDescendants = true
local burntPic = Paper.image(burnt, "matchBurnt", { Size = px(420, 40) })
local flame = Paper.image(burn, "flame", { Size = px(72, 112), AnchorPoint = v2(0.5, 0.82), ZIndex = 3 })
local bodyH = 50

function Hud.size(h: number, seconds: number)
	bodyH = h
	measureTo(h / 32 * 100)
	burnLive:set(seconds < 60 and seconds > 0)
	if burnLive.on then
		local u = math.clamp(seconds / 60, 0, 1)
		local x = 14 + u * 392
		fresh.Size = px(x, 40)
		burnt.Position, burnt.Size = px(x, 0), px(420 - x, 40)
		burntPic.Position = px(-x, 0)
		local t = os.clock()
		flame.Position = px(x, 20)
		flame.Size = px(72 + 5 * math.sin(t * 23), 112 + 9 * math.sin(t * 17) + 6 * math.sin(t * 31))
		flame.Rotation = 2 + 4 * math.sin(t * 7)
	end
end

-- one line of words on a woven name tape. It unrolls
local say = plain(game_, "Line", px(0, 82), d2(0.5, 0, 1, -72))
say.AnchorPoint = MID
say.ClipsDescendants = true
local sayTape = Paper.image(say, "tape", { AnchorPoint = MID, Position = d2(0.5, 0, 0.5, 0) }, { 40, 30, 200, 48 })
local sayText = Paper.text(say, "", 34, INK, { AnchorPoint = MID, Position = d2(0.5, 0, 0.5, -3), Size = px(1600, 60) })
local sayWide = Spring.new(0, 2.2, 0.74)
local sayUntil, sayFull, sayNext = 0, 0, nil :: string?
function Hud.line(text: string?, seconds: number?)
	if not text then
		sayUntil, sayNext = 0, nil
		sayWide.goal = 0
		return
	end
	sayUntil = os.clock() + (seconds or 5)
	sayNext = text
end
function Hud.lined(): string
	return if sayWide.goal > 0 then sayText.Text else ""
end
local function stepLine(dt: number)
	if os.clock() > sayUntil then
		sayWide.goal, sayNext = 0, nil
	end
	local n = sayNext
	if n and n ~= sayText.Text and sayWide.x > 0.06 then
		sayWide.goal = 0 -- the old one rolls up first
	elseif n and (n ~= sayText.Text or sayWide.goal == 0) then
		if n ~= sayText.Text then
			sayText.Text = n
			sayFull = long(n, 34, Paper.big) + 116
			sayTape.Size = px(sayFull, 78)
		end
		sayWide.goal = 1
		Live.sound("cloth")
	end
	sayWide.f = (if sayWide.goal == 0 then 4 else 2.2) * 2 * math.pi
	local x = math.max(0, sayWide:step(dt))
	say.Visible = x > 0.02
	if say.Visible then
		say.Size = px(sayFull * x + 4, 82)
	end
end

-- what the key does at the thing in front of you: a tag with a stamp. Holding sews a seam along it
local prompt = Paper.image(
	game_,
	"tagWide",
	{ Name = "Prompt", AnchorPoint = MID, Active = true, ZIndex = 8 },
	{ 80, 40, 270, 64 },
	true
)
local promptLive = Live.new(prompt, 0)
local promptKey, promptLetter = key(prompt, "E", 62)
promptKey.Position = px(56, 16)
local promptWord = Paper.text(prompt, "", 38, INK, { TextXAlignment = Enum.TextXAlignment.Left })
local seam: { Frame } = {}
for i = 1, 12 do
	local f = Instance.new("Frame")
	f.BackgroundColor3, f.BorderSizePixel = RED, 0
	f.Size, f.AnchorPoint, f.Rotation = px(15, 5), MID, -6
	f.Visible = false
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = f
	f.Parent = prompt
	seam[i] = f
end
local promptThread = Thread.new(game_, 6)
local promptFull = 0

local function onScreen(at: Vector3): (Vector2, boolean, number)
	local p, on = workspace.CurrentCamera:WorldToViewportPoint(at)
	return v2(p.X, p.Y) / scale.Scale, on and p.Z > 0, p.Z
end
local shown, shownV = Vector2.zero, 0
local sewn = 0
-- text = nil hides it; hold = 0..1 how far
function Hud.prompt(text: string?, at: Vector3?, hold: number)
	if not text or not at then
		promptLive:set(false)
		promptThread:hide()
		return
	end
	local all = view()
	local p, on = onScreen(at)
	local tie = p
	if not on then
		p = all * v2(0.5, 0.6)
	end
	-- beside the thing, not on top of it
	p = v2(math.clamp(p.X + 120, 190, all.X - 420), math.clamp(p.Y - 92, 190, all.Y - 210))
	if promptWord.Text ~= text then
		promptWord.Text = text
		promptFull = long(text, 38, Paper.big)
		if promptLive.on then
			promptLive.turn.v += 14
			Live.sound("paper", 1.2)
		end
	end
	local isTouch = not promptKey.Visible
	local left = if isTouch then 64 else 130
	prompt.Size = px(left + promptFull + 44, 104)
	promptWord.Position, promptWord.Size = px(left, 0), px(promptFull + 8, 88)
	if promptLive.on and (p - shown).Magnitude < 500 then
		local was = shown
		shown = shown:Lerp(p, 0.3)
		shownV = shown.X - was.X
	else
		shown = p
		shownV = 0
	end
	promptLive.turn.v -= math.clamp(shownV, -40, 40) * 0.12
	prompt.Position = px(shown.X + prompt.Size.X.Offset / 2 - 32, shown.Y)
	promptLive:set(true)
	if on then
		promptThread:lay(tie, shown + v2(2, -4), 16)
	else
		promptThread:hide()
	end
	local n = math.floor(hold * 12 + 0.01)
	if n > sewn then
		Live.sound("stitch", 1 + n * 0.03)
	end
	sewn = n
	for i, f in seam do
		f.Visible = i <= n and hold > 0
		if f.Visible then
			local u = (i - 0.5) / 12
			f.Position = px(left - 6 + u * (promptFull + 16), 78)
		end
	end
end

-- tags at what can be prepared, the door, the thing in the basket. They hang on a string from the thing itself.
-- Always at the edge if it is not in view, then a needle points there
type Mark = {
	tag: ImageLabel,
	live: Live.Live,
	icon: ImageLabel,
	word: TextLabel,
	bow: ImageLabel,
	bowLive: Live.Live,
	needle: ImageLabel,
	thread: Thread.Thread,
	swing: Spring.Spring,
	near: Spring.Spring,
	small: Spring.Spring,
	aside: Spring.Spring,
	last: Vector2?,
	at: Vector3?,
	tiedUntil: number,
	out: Spring.Spring,
	seen: boolean,
	edge: boolean,
	kind: string,
}
local marks: { [string]: Mark } = {}
local taken: { Vector2 } = {}
local TW, TH, EYE = 150, 186, 25
local delta = 1 / 60
local function makeMark(kind: string): Mark
	local red = kind == "cat"
	local tag =
		Paper.image(game_, if red then "tagRed" else "tag", { Name = "Mark", Size = px(TW, TH), AnchorPoint = MID })
	tag.ZIndex = 3
	local icon = Paper.image(tag, "i_" .. kind, { AnchorPoint = MID, Position = px(72, 88), Size = px(96, 96) })
	local word =
		Paper.text(tag, "", 28, if red then Paper.cotton else INK, { Position = px(8, 134), Size = px(130, 32) })
	word.TextTruncate = Enum.TextTruncate.AtEnd
	local bow = Paper.image(tag, "bow", { AnchorPoint = MID, Position = px(74, 22), Size = px(130, 92), ZIndex = 3 })
	local needle = Paper.image(game_, "needle", { AnchorPoint = MID, Size = px(96, 35), Visible = false, ZIndex = 2 })
	local live = Live.new(tag)
	live.free = true
	return {
		tag = tag,
		live = live,
		icon = icon,
		word = word,
		bow = bow,
		bowLive = Live.new(bow),
		needle = needle,
		thread = Thread.new(game_, 1),
		swing = Spring.new(0, 1.15, 0.16),
		near = Spring.new(0, 2, 0.9),
		small = Spring.new(0.7, 1.6, 1),
		aside = Spring.new(0, 1.8, 0.85),
		last = nil,
		at = nil,
		tiedUntil = 0,
		out = Spring.new(0, 2, 1),
		seen = false,
		edge = false,
		kind = kind,
	}
end
local KIND = { lost = "basket" }
-- inView = only while it is in the picture
function Hud.mark(id: string, at: Vector3?, text: string, strong: boolean?, kind: string?, inView: boolean?)
	local m: Mark? = marks[id]
	if m and m.tiedUntil > os.clock() then
		return -- it is just being tied up
	end
	if not at then
		if m then
			m.at = nil
		end
		return
	end
	if not m then
		local new = makeMark(kind or (KIND :: any)[id] or (if Paper.drawn("i_" .. id) then id else "friend"))
		marks[id] = new
	end
	local it = marks[id]
	it.at, it.seen = at, inView ~= true
	if it.word.Text ~= text then
		it.word.Text = text
	end
	it.live.k = if strong then 1 else 0.9
end
-- done: the string is tied to a bow, then the tag goes
function Hud.tied(id: string)
	local m: Mark? = marks[id]
	if not m or not m.at then
		return
	end
	m.tiedUntil = os.clock() + 1.5
	m.bowLive:set(true)
	m.swing.v += 90
	Live.sound("cloth", 1.3)
end
function Hud.unmark()
	for _, m in marks do
		m.at, m.tiedUntil = nil, 0
	end
end
local function stepMark(m: Mark, dt: number, all: Vector2)
	local tied = m.tiedUntil > os.clock()
	if m.bowLive.on and not tied then
		m.bowLive:set(false)
		m.at = nil
	end
	local at = m.at
	local hide = at == nil
	if at then
		local cam = workspace.CurrentCamera
		local p, on, far = onScreen(at)
		local x0, x1, y0, y1 = 140, all.X - 320, 170, all.Y - 230
		local out = not on or p.X < x0 or p.X > x1 or p.Y < y0 - 60 or p.Y > y1
		if out and not m.seen or not out and m.kind == "door" and far < 90 then
			hide = true -- the door itself is there to be seen
		else
			local goal = p
			local d = v2(0, 1)
			if out then
				local rel = cam.CFrame:PointToObjectSpace(at)
				d = v2(rel.X, -rel.Y)
				if rel.Z > 0 or math.abs(rel.X) > -rel.Z then -- beside or behind you: at that side, not over your feet
					d = v2(if rel.X < 0 then -1 else 1, 0.1)
				end
				d = if d.Magnitude < 1e-3 then v2(0, 1) else d.Unit
				local mid = v2((x0 + x1) / 2, (y0 + y1) / 2)
				local k = math.min(
					(x1 - x0) / 2 / math.max(1e-3, math.abs(d.X)),
					(y1 - y0) / 2 / math.max(1e-3, math.abs(d.Y))
				)
				goal = mid + d * k
				local way = if goal.Y > (y0 + y1) / 2 then -1 else 1
				for _ = 1, 6 do -- never on top of each other
					local free = true
					for _, q in taken do
						if math.abs(q.X - goal.X) < 110 and math.abs(q.Y - goal.Y) < 137 then
							goal = v2(goal.X, q.Y + 138 * way)
							free = false
						end
					end
					if free then
						break
					end
				end
				table.insert(taken, goal)
			end
			local was = m.last
			local eye = if was
					and m.live.on
					and (goal - was).Magnitude < 700
				then was:Lerp(goal, 1 - math.exp(-dt * (if out then 14 else 40)))
				else goal
			m.last = eye
			if was then
				m.swing.v -= math.clamp((eye.X - was.X) / math.max(dt, 1e-3), -1500, 1500) * dt * 0.9
			end
			local a = math.rad(m.swing:step(dt))
			m.near.goal = if not out and far < bodyH * 4.5 and m.word.Text ~= "" then 1 else 0
			if m.kind == "friend" then
				m.near.goal = 1
			end
			local near = m.near:step(dt)
			local s = m.live.scale.Scale
			-- hangs under the thing on a short string
			local hang = if out then 0 else 58
			-- never in front of yourself: the string is pulled to the freer side
			local aside = 0
			if not out and Hud.body then
				local me, there = onScreen(Hud.body :: Vector3)
				local wide = bodyH
						/ 2
						/ math.tan(math.rad(cam.FieldOfView / 2))
						/ math.max(0.1, (Hud.body :: Vector3 - cam.CFrame.Position).Magnitude)
						* all.Y
						* 0.26
					+ TW * 0.5 * s
					+ 12
				if there and math.abs(eye.X - me.X) < wide and eye.Y + hang + TH * s > me.Y - wide * 1.4 then
					aside = if eye.X >= me.X - 6 then me.X + wide - eye.X else me.X - wide - eye.X
				end
			end
			m.aside.goal = aside
			local eyeAt = eye + v2(m.aside:step(dt), 0) + v2(-math.sin(a), math.cos(a)) * hang * m.live.show.x
			local mid = eyeAt + v2(-math.sin(a), math.cos(a)) * (TH / 2 - EYE) * s
			m.tag.Position = px(mid.X, mid.Y)
			m.tag.Rotation = math.deg(a)
			m.small.goal = if out then 0.62 else 0.74 -- 0.62 of 186 is 115: 138 apart leaves a gap
			m.live.k = m.small:step(dt) + (1 - m.small.x) * (if out then 0 else near)
			m.word.TextTransparency = 1 - math.clamp(near * 2 - 1, 0, 1)
			m.icon.Position = px(72, 100 - 16 * near)
			local z = 118 - 26 * near
			m.icon.Size = px(z, z)
			if out or m.live.show.x < 0.2 then
				m.thread:hide()
			else
				m.thread:lay(eye, eyeAt, 6, m.swing.x * 0.4)
			end
			m.needle.Visible = out
			if out then
				m.needle.Rotation = math.deg(math.atan2(d.Y, d.X))
				local bob = 4 * math.sin(os.clock() * 5)
				local side = mid
					+ d * (v2(TW, TH) * 0.5 * s * v2(math.abs(d.X), math.abs(d.Y))).Magnitude
					+ d * (30 + bob)
				m.needle.Position = px(side.X, side.Y)
			end
			m.edge = out
		end
	end
	m.live:set(not hide, true)
	if hide then
		m.thread:hide()
		m.needle.Visible = false
		if m.live.show.x < 0.05 then
			m.last = nil
		end
	end
end

-- ------------------------------------------------------------ the end of an evening. The box itself is in Moments
local over = plain(gui, "Over", d2(1, 0, 1, 0), px(0, 0))
local overScale = Instance.new("UIScale") -- a low screen gets all of it a little smaller
overScale.Parent = over
local slip = Paper.image(over, "slip", { AnchorPoint = MID, ZIndex = 2 }, { 24, 24, 296, 60 })
local slipText = Paper.text(slip, "", 46, INK, { Position = px(0, -5) })
local slipSmall = Paper.text(slip, "", 28, INK, { FontFace = Paper.calm })
local slipLive = Live.new(slip, -2.5)
local mark = Paper.image(over, "postmark", { AnchorPoint = MID, Size = px(150, 150), ZIndex = 4 })
local markText = Paper.text(mark, "", 58, Color3.fromRGB(34, 68, 80), { Position = px(0, -2) })
local markLive = Live.new(mark, -14)
local newSlip = Paper.image(over, "slip", { AnchorPoint = MID, ZIndex = 2 }, { 24, 24, 296, 60 })
local newLive = Live.new(newSlip, 2)
local newText = Paper.text(
	newSlip,
	"",
	32,
	INK,
	{ Position = px(116, 0), Size = d2(1, -130, 1, -10), TextXAlignment = Enum.TextXAlignment.Left }
)
local window = Instance.new("ViewportFrame")
window.Name = "View"
window.Size, window.Position = px(100, 100), px(12, -10)
window.BackgroundTransparency = 1
window.Ambient, window.LightColor = Color3.fromRGB(200, 180, 168), Color3.fromRGB(255, 236, 206)
window.LightDirection = Vector3.new(-1, -1.4, 1)
window.Parent = newSlip
local keepTape = Paper.image(over, "tape", { AnchorPoint = MID, ZIndex = 2 }, { 40, 30, 200, 48 })
local keepText = Paper.text(keepTape, Words.keep, 32, INK, { Position = px(0, -3) })
local keepLive = Live.new(keepTape)
local again = Paper.image(
	over,
	"tagBig",
	{ Name = "Again", Size = px(430, 160), AnchorPoint = MID, Active = true, ZIndex = 5 },
	{ 112, 60, 398, 108 },
	true
)
local againText = Paper.text(again, Words.again, 80, RED, { Position = px(30, -8) })
local againLive = Live.new(again, -2)
againLive:button(function()
	Hud.again()
end)
type Keeper = { id: string, live: Live.Live, bow: Live.Live, thread: Thread.Thread, tag: GuiObject, at: Vector2 }
local keepers: { Keeper } = {}
local spare: { [string]: Keeper } = {}
local waiting, waitAt = false, 0
local result: Contract.Result? = nil
local overAt = math.huge
local chosen: string? = nil

local function choose(id: string, quiet: boolean?)
	chosen = id
	for _, k in keepers do
		k.bow:set(k.id == id, true)
		k.live.k = if k.id == id then 1.06 else 0.92
		if k.id == id then
			k.live.turn.v += 20
		end
	end
	if not quiet then
		Live.sound("cloth", 1.3)
	end
	Hud.keep(id)
end
Controls.chose = function(i: number)
	local k: Keeper? = keepers[i]
	if not result or not k then
		return
	end
	k.live:down()
	k.live.press.goal = 0
	choose(k.id)
end
local function keeper(id: string): Keeper
	local old = spare[id]
	if old then
		return old
	end
	local tag = Paper.image(
		over,
		"tagKeep",
		{ Name = "Keep_" .. id, Size = px(184, 189), AnchorPoint = MID, Active = true, ZIndex = 3 },
		nil,
		true
	)
	Paper.image(tag, "i_" .. id, { AnchorPoint = MID, Position = px(89, 90), Size = px(96, 96) })
	Paper.text(tag, Words.preps[id], 30, INK, { Position = px(6, 138), Size = px(166, 32) })
	local bow = Paper.image(tag, "bow", { AnchorPoint = MID, Position = px(90, 18), Size = px(130, 92), ZIndex = 4 })
	local live = Live.new(tag)
	local k = { id = id, live = live, bow = Live.new(bow), thread = Thread.new(over, 1), tag = tag, at = Vector2.zero }
	spare[id] = k
	live:button(function()
		choose(id)
	end)
	return k
end

-- the box of the end on the screen: its middle, and how wide its label is, as shares of the screen
function Hud.boxAt(): (number, number, number)
	local all = workspace.CurrentCamera.ViewportSize
	local size = math.min(0.28, 0.33 * all.Y * 1.56 / all.X)
	return 0.915 - size * 0.85, 0.35, size
end
-- what to show in the matchbox: what you brought, else what is new, else what is still out there
function Hud.shown(r: Contract.Result): string?
	return r.got or r.next or r.lost or "lamp"
end
function Hud.over(r: Contract.Result?)
	result = r
	if not r then
		overAt = math.huge
		for _, l in { slipLive, markLive, newLive, keepLive, againLive } do
			l:set(false)
		end
		for _, k in keepers do
			k.live:set(false)
			k.thread:hide()
		end
		table.clear(keepers)
		return
	end
	waiting = false
	overAt = os.clock()
	againText.Text = Words.again
	local what = Hud.shown(r)
	local name = if what then Town.Of[what].name else Words.empty
	slipText.Text = name
	chosen = nil
	local small = ""
	if not r.got and (r.next or not r.lost) then
		small = Words.new
	elseif not r.got and r.lost then
		small = string.format(Words.far, if r.far >= 100 then string.format("%.1f m", r.far / 100) else `{r.far} cm`)
	end
	slipSmall.Text = small
	local tall = if small == "" then 96 else 128
	-- room for the postmark, that is printed on this paper
	local room = if r.got and r.count > 0 then 168 else 0
	if room > 0 then
		tall = 160
	end
	slip.Size = px(math.max(long(name, 46, Paper.big), long(small, 28, Paper.calm)) + 96 + room, tall)
	slipText.Position, slipText.Size = px(0, if small == "" then -5 else -20), d2(1, -4 - room, 1, 0)
	slipSmall.Position, slipSmall.Size = px(0, 22), d2(1, -4 - room, 1, 0)
	markText.Text = if r.count > 0 then tostring(r.count) else ""
	window:ClearAllChildren()
	if r.got and r.next then
		newText.Text = Words.new
		newSlip.Size = px(116 + long(Words.new, 32, Paper.big) + 50, 96)
		local m = Things.make(r.next, window)
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		local t = Things.tall[r.next]
		cam.CFrame = CFrame.lookAt(Vector3.new(t * 1.2, t * 1.3, -t * 2.6), Vector3.new(0, t * 0.5, 0))
		cam.Parent = window
		window.CurrentCamera = cam
		m:PivotTo(CFrame.new())
	end
	for i = 1, math.min(#r.did, 4) do
		local k = keeper(r.did[i])
		k.live.angle = ({ -2, 1.5, -1, 2.4 })[i]
		table.insert(keepers, k)
	end
end
local function stepOver(all: Vector2)
	local r = result
	if not r then
		return
	end
	local t = os.clock() - overAt
	local f = math.clamp(all.Y / 900, 0.5, 1)
	if overScale.Scale ~= f then
		overScale.Scale = f
		over.Size = d2(1 / f, 0, 1 / f, 0)
	end
	all /= f
	Thread.scale = scale.Scale * f
	local q = math.min(1, all.Y / 1080)
	-- all of it hangs around the box, that stands right of the middle
	local bx, by, size = Hud.boxAt()
	local mid = v2(bx * all.X, by * all.Y)
	local label = size * all.X
	local low = mid.Y + label * 0.32 + 62 * q -- under the box
	slip.Position = px(mid.X - label * 0.1, low + 34)
	mark.Position = slip.Position + px(slip.Size.X.Offset / 2 - 104, 0)
	newSlip.Position = px(mid.X + label * 0.36, mid.Y - label * 0.32 - 62 * q)
	slipLive:set(t > 1.5)
	if r.got and r.count > 0 and not markLive.on and t > 1.95 then
		markLive:set(true, true)
		markLive.show.x, markLive.show.v = 1.9, -6 -- it comes down on the paper
		Live.sound("stamp")
	end
	newLive:set(t > 2.5 and r.got ~= nil and r.next ~= nil)
	local n = #keepers
	local y = all.Y - 150 * q
	keepText.Text = Words.keep
	keepTape.Size = px(500, 78)
	local wide = n * 200
	local x0 = math.min(mid.X - label * 0.35, all.X - 480) - wide / 2
	local rope = y - 156 * q
	keepTape.Position = px(x0 + wide / 2, rope)
	keepLive:set(t > 2.7 and n > 0, true)
	for i, k in keepers do
		local on = t > 2.8 + i * 0.1
		k.live:set(on)
		k.at = v2(x0 + (i - 0.5) * 200, y + 4 + (i % 2) * 8)
		k.tag.Position = px(k.at.X, k.at.Y)
		if on and k.live.show.x > 0.3 then
			local a = math.rad(k.tag.Rotation)
			local eye = k.at + v2(math.sin(a), -math.cos(a)) * 70 * k.live.scale.Scale
			k.thread:lay(v2(k.at.X + (i % 2 - 0.5) * 12, rope + 26), eye, 5)
		else
			k.thread:hide()
		end
	end
	if n > 0 and not chosen and t > 3.3 then
		choose(r.kept or r.did[#r.did], true)
	end
	againLive:set(t > 2.6)
	Thread.scale = scale.Scale
	again.Position = px(if n > 0 then all.X - 250 else mid.X, y)
end
-- pressed Again or Play, but friends are still looking at what they brought
function Hud.wait()
	waiting, waitAt = true, os.clock()
	againLive:down()
	againLive.press.goal = 0
	playLive:down()
	playLive.press.goal = 0
end
function Hud.waiting(): boolean
	return waiting
end

-- the dark of the loading picture. u = how much of it is gone
function Hud.cover(u: number)
	local c = Players.LocalPlayer.PlayerGui:FindFirstChild("Cover")
	if not c then
		return
	end
	if u >= 1 then
		c:Destroy()
		return
	end
	for _, f in c:GetDescendants() do
		if f:IsA("Frame") and f.Name ~= "Square" then
			f.BackgroundTransparency = math.max(0, u)
		end
	end
end

function Hud.playing(on: boolean)
	playing.goal = if on then 1 else 0
	if not on then
		Hud.unmark()
		Hud.line(nil)
		burnLive:set(false)
		promptLive:set(false)
		promptThread:hide()
	end
end
function Hud.isPlaying(): boolean
	return playing.goal == 1
end

-- ------------------------------------------------------------ settings: a red button, a sheet of pattern paper
local menu = Settings.new(gui, key)

-- ------------------------------------------------------------ touch: sewing buttons
local touch = Instance.new("ScreenGui")
touch.Name = "Touch"
touch.ResetOnSpawn = false
touch.IgnoreGuiInset = true
touch.DisplayOrder = 6
touch.Parent = gui.Parent
local function thumb(id: string, icon: string, r: number, x: number, y: number): Live.Live
	local b = Paper.image(
		touch,
		"button",
		{ Name = id, AnchorPoint = MID, Size = px(r * 2, r * 2), Position = d2(1, x, 1, y), Active = true },
		nil,
		true
	)
	Paper.image(b, icon, { AnchorPoint = MID, Position = d2(0.48, 0, 0.47, 0), Size = d2(0.56, 0, 0.56, 0) })
	Controls.button(id, b)
	local l = Live.new(b)
	l:button(function() end)
	return l
end
local jumpB = thumb("Jump", "i_jump", 46, -72, -72)
local useB = thumb("Use", "i_hand", 42, -170, -60)
local putB = thumb("Put", "i_put", 35, -70, -172)
local stick = Paper.image(touch, "button", { Name = "Stick", Size = px(132, 132), AnchorPoint = MID, Visible = false })
stick.ImageTransparency = 0.45
Paper.image(
	stick,
	"buttonSmall",
	{ Name = "Knob", Size = px(66, 66), Position = d2(0.5, 0, 0.5, 0), AnchorPoint = MID }
)
Controls.stick = stick

function Hud.step(state: string, holds: boolean, dt: number)
	delta = dt
	local cam = workspace.CurrentCamera
	local v = cam.ViewportSize
	-- on a phone everything is bigger than its small screen asks for: thumbs and eyes stay the same
	local input = UserInputService.PreferredInput
	-- the tester can ask for the screen of a small phone; the lab has no fingers
	local thumbs = RunService:IsStudio() and workspace:GetAttribute("Thumbs") == true
	local isTouch = thumbs or input == Enum.PreferredInput.Touch
	local least = if thumbs then v.Y / 700 elseif isTouch then math.min(0.6, v.Y / 700) else 0.42
	local s = math.clamp(math.min(v.X / 1920, v.Y / 1080), least, 2)
	if math.abs(scale.Scale - s) > 0.001 then
		scale.Scale = s
	end
	Thread.scale = s
	local all = view()
	Live.step(dt)
	-- only when somebody else is really still looking
	if waiting and os.clock() - waitAt > 0.7 and againText.Text ~= "..." then
		againText.Text, playText.Text = "...", "..."
	end
	stepLine(dt)
	table.clear(taken)
	for _, m in marks do
		stepMark(m, delta, all)
	end
	stepOver(all)
	-- the tape measure comes down from above
	local p = playing:step(dt)
	measure.Visible = p > 0.01
	if measure.Visible then
		-- on a phone the right side belongs to the thumb
		local small = if isTouch then math.clamp(all.Y / 1080, 0.5, 1) else 1
		measureScale.Scale = small
		local y = (p - 1) * (FLOOR + 80) * small + nudge:step(dt)
		measure.Position = if isTouch then px(190, y) else d2(1, -250, 0, y)
	end
	-- the string of the Play tag
	if playLive.show.x > 0.01 then
		local mid = v2(all.X * 0.5, all.Y * 0.84)
		play.Position = px(mid.X, mid.Y)
		local knot = Hud.knot
		if knot and playLive.show.x > 0.25 then
			local a = math.rad(play.Rotation)
			local e = v2(-165, -2) * playLive.scale.Scale
			local eye = mid + v2(e.X * math.cos(a) - e.Y * math.sin(a), e.X * math.sin(a) + e.Y * math.cos(a))
			playThread:lay((onScreen(knot)), eye, 40)
		else
			playThread:hide()
		end
	end
	touch.Enabled = isTouch and state == "play"
	useB:set(promptLive.on, true)
	putB:set(holds, true)
	jumpB:set(true, true)
	promptKey.Visible = not isTouch
	local k = if input == Enum.PreferredInput.Gamepad then "X" else "E"
	if promptLetter.Text ~= k then
		promptLetter.Text = k
	end
	menu.step(dt, state, isTouch)
	if input == Enum.PreferredInput.Gamepad then
		local want: GuiObject? = if menu.open()
			then menu.first
			elseif playLive.on then play
			elseif againLive.on then again
			else nil
		if GuiService.SelectedObject ~= want and (want == nil or GuiService.SelectedObject == nil) then
			GuiService.SelectedObject = want
		end
	end
end
tapeBody.ZIndex = 1

return Hud
