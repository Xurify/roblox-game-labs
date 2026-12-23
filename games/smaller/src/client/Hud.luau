--!strict
-- Everything flat on the screen: title, your size, the key at the thing in front of you, one line, markers, the result.
-- The words come from Words.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Contract = require(ReplicatedStorage:WaitForChild("Shared", 10).Contract)
local Town = require(ReplicatedStorage:WaitForChild("Shared", 10).Sim.Town)
local Controls = require(script.Parent.Controls)
local Things = require(script.Parent.Things)
local Words = require(script.Parent.Words)

local Hud = {
	play = function() end, -- set by Main
	again = function() end,
	keep = function(_: string) end,
}
local rgb, d2, px = Color3.fromRGB, UDim2.new, UDim2.fromOffset
local INK, CREAM, GOLD, SOFT = rgb(46, 30, 34), rgb(255, 244, 224), rgb(255, 200, 104), rgb(226, 204, 184)
local TITLE = Enum.Font.FredokaOne
local TEXT = Enum.Font.GothamMedium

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

local function frame(parent: Instance, name: string, size: UDim2, at: UDim2, colour: Color3?, clear: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size, f.Position = size, at
	f.BackgroundColor3 = colour or INK
	f.BackgroundTransparency = if colour then clear or 0 else 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end
local function round(g: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = g
end
local function line(g: Instance, colour: Color3, thick: number, clear: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.Transparency = colour, thick, clear or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = g
	return s
end
local function dress(t: any, text: string, size: number, colour: Color3, font: Enum.Font?)
	t.Text = text
	t.TextSize = size
	t.TextColor3 = colour
	t.Font = font or TEXT
end
local function label(
	parent: Instance,
	name: string,
	text: string,
	size: number,
	at: UDim2,
	box: UDim2,
	colour: Color3?,
	font: Enum.Font?
): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Size, t.Position = box, at
	dress(t, text, size, colour or CREAM, font)
	t.Parent = parent
	return t
end
local function shadow(t: TextLabel, thick: number)
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.Transparency = INK, thick, 0.25
	s.Parent = t
end
local function button(parent: Instance, name: string, text: string, size: UDim2, at: UDim2, big: boolean?): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size, b.Position = size, at
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.BackgroundColor3 = if big then GOLD else CREAM
	b.AutoButtonColor = true
	dress(b, text, if big then 40 else 24, INK, if big then TITLE else TEXT)
	round(b, if big then 26 else 16)
	b.Parent = parent
	return b
end

-- ------------------------------------------------------------ title
local title = frame(gui, "Title", d2(1, 0, 1, 0), px(0, 0))
local shade = frame(title, "Shade", d2(1, 0, 1, 0), px(0, 0), INK, 0)
local dark = Instance.new("UIGradient")
dark.Rotation = 90
dark.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.35),
	NumberSequenceKeypoint.new(0.4, 1),
	NumberSequenceKeypoint.new(0.6, 1),
	NumberSequenceKeypoint.new(1, 0.15),
})
dark.Parent = shade
local name = label(title, "Name", Words.title, 116, d2(0, 0, 0.07, 0), d2(1, 0, 0, 130), CREAM, TITLE)
shadow(name, 5)
local count = label(title, "Count", "", 30, d2(0, 0, 0.07, 134), d2(1, 0, 0, 40), GOLD)
shadow(count, 2)
local play = button(title, "Play", Words.play, px(300, 96), d2(0.5, 0, 0.77, 0), true)
play.Activated:Connect(function()
	Hud.play()
end)
local keys = frame(title, "Keys", d2(1, 0, 0, 60), d2(0, 0, 0.88, 0))
do
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	l.Padding = UDim.new(0, 36)
	l.Parent = keys
	for i, k in Words.keys do
		local w = 40 + #k[1] * 13
		local f = frame(keys, k[1], px(w + 80, 52), px(0, 0))
		f.LayoutOrder = i
		local cap = frame(f, "Cap", px(w, 48), px(0, 2), CREAM, 0)
		round(cap, 10)
		label(cap, "Key", k[1], 22, px(0, 0), d2(1, 0, 1, 0), INK, Enum.Font.GothamBold)
		local t = label(f, "What", k[2], 24, px(w + 12, 0), px(80, 52))
		t.TextXAlignment = Enum.TextXAlignment.Left
		shadow(t, 2)
	end
end

function Hud.title(on: boolean, town: Contract.Town?)
	title.Visible = on
	play.Text = Words.play
	count.Text = if town and town.count > 0 then `{Words.town}: {town.count}` else ""
end

-- ------------------------------------------------------------ while you play
local game_ = frame(gui, "Play", d2(1, 0, 1, 0), px(0, 0))
game_.Visible = false
-- your size
local size = frame(game_, "Size", px(210, 62), d2(0.5, 0, 0, 24), INK, 0.35)
size.AnchorPoint = Vector2.new(0.5, 0)
round(size, 31)
local cm = label(size, "Cm", "", 38, px(0, 0), d2(1, 0, 1, 0), CREAM, TITLE)
-- when the door is about to close
local left = label(game_, "Left", "", 34, d2(0.5, 0, 0, 92), px(300, 40), GOLD, TITLE)
left.AnchorPoint = Vector2.new(0.5, 0)
shadow(left, 3)

function Hud.size(h: number, seconds: number)
	local c = h / 32 * 100
	local text = if c >= 20 then `{math.floor(c + 0.5)} cm` else string.format("%.1f cm", c)
	if cm.Text ~= text then
		cm.Text = text
	end
	local t = if seconds < 60 then `{math.max(0, math.ceil(seconds))}` else ""
	if left.Text ~= t then
		left.Text = t
	end
end

-- one line
local say = frame(game_, "Line", px(200, 58), d2(0.5, 0, 1, -44), INK, 0.3)
say.AnchorPoint = Vector2.new(0.5, 1)
say.AutomaticSize = Enum.AutomaticSize.X
round(say, 20)
local sayText = label(say, "Text", "", 28, px(0, 0), d2(0, 0, 1, 0))
sayText.AutomaticSize = Enum.AutomaticSize.X
do
	local p = Instance.new("UIPadding")
	p.PaddingLeft, p.PaddingRight = UDim.new(0, 28), UDim.new(0, 28)
	p.Parent = say
end
say.Visible = false
local sayUntil = 0
function Hud.line(text: string?, seconds: number?)
	if not text then
		say.Visible = false
		sayText.Text = ""
		return
	end
	sayUntil = os.clock() + (seconds or 5)
	if sayText.Text ~= text or not say.Visible then
		sayText.Text = text
		say.Visible = true
	end
end
function Hud.lined(): string
	return if say.Visible then sayText.Text else ""
end

-- the key at the thing in front of you
local prompt = Instance.new("TextButton")
prompt.Name = "Prompt"
prompt.Text = ""
prompt.AutoButtonColor = false
prompt.BackgroundColor3, prompt.BackgroundTransparency = INK, 0.2
prompt.Size = px(120, 64)
prompt.AutomaticSize = Enum.AutomaticSize.X
prompt.AnchorPoint = Vector2.new(0.5, 0.5)
prompt.Visible = false
prompt.Parent = game_
round(prompt, 18)
do
	local p = Instance.new("UIPadding")
	p.PaddingLeft, p.PaddingRight = UDim.new(0, 10), UDim.new(0, 20)
	p.Parent = prompt
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	l.Padding = UDim.new(0, 12)
	l.Parent = prompt
end
local cap = frame(prompt, "Cap", px(46, 46), px(0, 0), CREAM, 0)
round(cap, 10)
local capKey = label(cap, "Key", "E", 28, px(0, 0), d2(1, 0, 1, 0), INK, Enum.Font.GothamBold)
local fill = frame(cap, "Fill", d2(1, 0, 0, 0), d2(0, 0, 1, 0), GOLD, 0.15)
fill.AnchorPoint = Vector2.new(0, 1)
round(fill, 10)
fill.ZIndex = 0
local what = label(prompt, "What", "", 28, px(0, 0), d2(0, 0, 1, 0))
what.AutomaticSize = Enum.AutomaticSize.X
what.LayoutOrder = 2

local function onScreen(at: Vector3): (Vector2, boolean)
	local cam = workspace.CurrentCamera
	local p, on = cam:WorldToViewportPoint(at)
	return Vector2.new(p.X, p.Y) / scale.Scale, on and p.Z > 0
end
local shown = Vector2.zero
-- text = nil hides it; hold = 0..1 how far
function Hud.prompt(text: string?, at: Vector3?, hold: number)
	if not text or not at then
		prompt.Visible = false
		return
	end
	local view = workspace.CurrentCamera.ViewportSize / scale.Scale
	local p, on = onScreen(at)
	if not on then
		p = view * Vector2.new(0.5, 0.6)
	end
	p = Vector2.new(math.clamp(p.X, 160, view.X - 160), math.clamp(p.Y, 190, view.Y - 170))
	shown = if prompt.Visible and (p - shown).Magnitude < 220 then shown:Lerp(p, 0.4) else p
	prompt.Position = px(shown.X, shown.Y)
	what.Text = text
	fill.Size = d2(1, 0, math.clamp(hold, 0, 1), 0)
	prompt.Visible = true
end

-- marks for places: what to prepare, the door, the thing in the basket. Always at the edge if they are not in view.
type Mark = { frame: Frame, text: TextLabel, dot: Frame, arrow: Frame }
local marks: { [string]: Mark } = {}
local taken: { Vector2 } = {} -- places at the edge that already have a mark in this frame
function Hud.mark(id: string, at: Vector3?, text: string, strong: boolean?, kind: string?, inView: boolean?)
	local m = marks[id]
	if not at then
		if m then
			m.frame.Visible = false
		end
		return
	end
	if not m then
		local f = frame(game_, "Mark", px(20, 20), px(0, 0))
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.ZIndex = 0
		local dot = frame(f, "Dot", px(18, 18), d2(0.5, 0, 0.5, 0), GOLD, 0)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		round(dot, 9)
		line(dot, INK, 3, 0.3)
		if kind == "door" then -- a little door instead of the dot
			dot.BackgroundTransparency = 1
			dot:ClearAllChildren()
			local top = frame(dot, "Top", px(30, 30), d2(0.5, -15, 0.5, -24), GOLD, 0)
			round(top, 15)
			frame(dot, "Leaf", px(30, 26), d2(0.5, -15, 0.5, -9), GOLD, 0)
			round(frame(dot, "Knob", px(6, 6), d2(0.5, 4, 0.5, 0), INK, 0), 3)
		elseif kind == "cat" then
			dot.BackgroundColor3 = rgb(255, 104, 78)
		end
		local arrow = frame(f, "Arrow", px(if kind == "door" then 48 else 26, 26), d2(0.5, 0, 0.5, 0))
		arrow.AnchorPoint = Vector2.new(0.5, 0.5)
		local tip = frame(arrow, "Tip", px(9, 9), d2(1, 0, 0.5, 0), dot.BackgroundColor3, 0)
		tip.AnchorPoint = Vector2.new(0, 0.5)
		round(tip, 4)
		local t = label(f, "Text", text, 24, d2(0.5, 0, 0.5, -40), px(240, 28), CREAM, Enum.Font.GothamBold)
		t.AnchorPoint = Vector2.new(0.5, 0)
		shadow(t, 2.5)
		m = { frame = f, text = t, dot = dot, arrow = arrow }
		marks[id] = m
	end
	local cam = workspace.CurrentCamera
	local view = cam.ViewportSize / scale.Scale
	local rel = cam.CFrame:PointToObjectSpace(at)
	local p, on = onScreen(at)
	local x0, x1, y0, y1 = 90, view.X - 90, 150, view.Y - 130
	local out = not on or p.X < x0 or p.X > x1 or p.Y < y0 or p.Y > y1
	if out and inView then
		m.frame.Visible = false
		return
	end
	if out then
		local d = Vector2.new(rel.X, -rel.Y)
		if rel.Z > 0 then
			d = Vector2.new(rel.X, math.abs(rel.Z) * 0.4)
		end
		d = if d.Magnitude < 1e-3 then Vector2.new(0, 1) else d.Unit
		local mid = Vector2.new((x0 + x1) / 2, (y0 + y1) / 2)
		local k = math.min((x1 - x0) / 2 / math.max(1e-3, math.abs(d.X)), (y1 - y0) / 2 / math.max(1e-3, math.abs(d.Y)))
		p = mid + d * k
		m.arrow.Rotation = math.deg(math.atan2(d.Y, d.X))
		-- never on top of each other: the next free place up or down the edge
		local way = if p.Y > (y0 + y1) / 2 then -1 else 1
		for _ = 1, 6 do
			local free = true
			for _, q in taken do
				if math.abs(q.X - p.X) < 130 and math.abs(q.Y - p.Y) < 62 then
					p = Vector2.new(p.X, q.Y + 63 * way)
					free = false
				end
			end
			if free then
				break
			end
		end
		table.insert(taken, p)
	end
	m.arrow.Visible = out
	m.frame.Position = px(p.X, p.Y)
	m.text.Text = text
	m.dot.Size = if strong then px(24, 24) else px(18, 18)
	m.frame.Visible = true
end
function Hud.unmark()
	for _, m in marks do
		m.frame.Visible = false
	end
end

-- a short dark blink when somebody puts you somewhere else
local blink = frame(gui, "Blink", d2(1, 0, 1, 0), px(0, 0), INK, 1)
blink.ZIndex = 50
function Hud.blink(from: number, seconds: number)
	blink.BackgroundTransparency = 1 - from
	TweenService:Create(blink, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { BackgroundTransparency = 1 }):Play()
end

-- ------------------------------------------------------------ the end of an evening
local over = frame(gui, "Over", px(620, 640), d2(1, -60, 0.5, 0), INK, 0.12)
over.AnchorPoint = Vector2.new(1, 0.5)
over.Visible = false
round(over, 30)
local truth = label(over, "Truth", "", 34, px(0, 26), d2(1, 0, 0, 42))
local number = label(over, "Number", "", 120, px(0, 68), d2(1, 0, 0, 118), GOLD, TITLE)
local under = label(over, "Under", Words.town, 26, px(0, 190), d2(1, 0, 0, 30), SOFT)
local new = frame(over, "New", px(540, 84), px(40, 232), CREAM, 0.9)
round(new, 18)
local view = Instance.new("ViewportFrame")
view.Name = "View"
view.Size, view.Position = px(76, 76), px(12, 4)
view.BackgroundTransparency = 1
view.Ambient, view.LightColor = rgb(190, 170, 160), rgb(255, 236, 206)
view.LightDirection = Vector3.new(-1, -1.4, 1)
view.Parent = new
local newText = label(new, "Text", "", 26, px(110, 0), d2(1, -120, 1, 0))
newText.TextXAlignment = Enum.TextXAlignment.Left
local keep = frame(over, "Keep", px(540, 122), px(40, 328))
label(keep, "Title", Words.keep, 24, px(0, 0), d2(1, 0, 0, 30), SOFT)
local again = button(over, "Again", Words.again, px(400, 96), d2(0.5, 0, 0, 562), true)
again.Activated:Connect(function()
	Hud.again()
end)
local keepers: { { id: string, b: TextButton } } = {}
local waiting = false

local function choose(id: string)
	for _, k in keepers do
		k.b.BackgroundColor3 = if k.id == id then GOLD else SOFT
		k.b.BackgroundTransparency = if k.id == id then 0 else 0.35
	end
	Hud.keep(id)
end
Controls.chose = function(i: number)
	if over.Visible and keepers[i] then
		choose(keepers[i].id)
	end
end

function Hud.over(r: Contract.Result?)
	if not r then
		over.Visible = false
		return
	end
	waiting = false
	again.Text = Words.again
	local name_ = if r.got then Town.Of[r.got].name elseif r.lost then Town.Of[r.lost].name else ""
	truth.Text = if r.got
		then string.format(Words.brought, name_)
		elseif r.lost then string.format(
			Words.far,
			name_,
			if r.far >= 100 then string.format("%.1f m", r.far / 100) else `{r.far} cm`
		)
		else Words.empty
	number.Text = tostring(if r.got then r.count - 1 else r.count)
	if r.got then
		task.delay(0.6, function()
			number.Text = tostring(r.count)
			number.TextSize = 170
			TweenService:Create(number, TweenInfo.new(0.5, Enum.EasingStyle.Back), { TextSize = 120 }):Play()
		end)
	end
	under.Text = if r.bulbs > 0 then Words.town .. "     " .. string.format(Words.lights, r.bulbs) else Words.town
	view:ClearAllChildren()
	new.Visible = r.next ~= nil
	local y = 232
	if r.next then
		newText.Text = `{Words.new}: {Town.Of[r.next].name}`
		local m = Things.make(r.next, view)
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		local tall = Things.tall[r.next]
		cam.CFrame = CFrame.lookAt(Vector3.new(tall * 1.2, tall * 1.3, -tall * 2.6), Vector3.new(0, tall * 0.5, 0))
		cam.Parent = view
		view.CurrentCamera = cam
		m:PivotTo(CFrame.new())
		y += 96
	end
	for _, k in keepers do
		k.b:Destroy()
	end
	table.clear(keepers)
	keep.Visible = #r.did > 0
	keep.Position = px(40, y)
	if #r.did > 0 then
		local n = math.min(#r.did, 5)
		local w = math.min(170, (540 - (n - 1) * 10) / n)
		for i = 1, n do
			local id = r.did[i]
			local x = 270 + (i - (n + 1) / 2) * (w + 10)
			local b = button(keep, id, Words.preps[id], px(w, 88), px(x, 78))
			b.TextSize = if n > 3 then 19 else 24
			b.Activated:Connect(function()
				choose(id)
			end)
			table.insert(keepers, { id = id, b = b })
		end
		choose(r.kept or r.did[#r.did])
		y += 136
	end
	again.Position = d2(0.5, 0, 0, y + 52)
	over.Size = px(620, y + 124)
	over.Position = d2(1, 660, 0.5, 0)
	over.Visible = true
	TweenService:Create(over, TweenInfo.new(0.45, Enum.EasingStyle.Quint), { Position = d2(1, -60, 0.5, 0) }):Play()
end
-- pressed Again or Play, but friends are still looking at what they brought
function Hud.wait()
	waiting = true
	again.Text, play.Text = "...", "..."
end

function Hud.playing(on: boolean)
	game_.Visible = on
	if not on then
		Hud.unmark()
	end
end

-- ------------------------------------------------------------ touch
local touch = Instance.new("ScreenGui")
touch.Name = "Touch"
touch.ResetOnSpawn = false
touch.IgnoreGuiInset = true
touch.DisplayOrder = 6
touch.Parent = gui.Parent
local function thumb(id: string, text: string, r: number, x: number, y: number): TextButton
	local b = Instance.new("TextButton")
	b.Name = id
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Size, b.Position = px(r * 2, r * 2), d2(1, x, 1, y)
	b.BackgroundColor3, b.BackgroundTransparency = INK, 0.45
	dress(b, text, 18, CREAM, Enum.Font.GothamBold)
	round(b, r)
	line(b, CREAM, 2, 0.4)
	b.Parent = touch
	Controls.button(id, b)
	return b
end
thumb("Jump", "Jump", 42, -74, -74)
local useB = thumb("Use", "Use", 38, -168, -62)
local putB = thumb("Put", "Drop", 30, -72, -170)
local stick = frame(touch, "Stick", px(120, 120), px(0, 0), INK, 0.6)
stick.AnchorPoint = Vector2.new(0.5, 0.5)
stick.Visible = false
round(stick, 60)
line(stick, CREAM, 2, 0.5)
local knob = frame(stick, "Knob", px(56, 56), d2(0.5, 0, 0.5, 0), CREAM, 0.3)
knob.AnchorPoint = Vector2.new(0.5, 0.5)
round(knob, 28)
Controls.stick = stick

function Hud.step(state: string, holds: boolean)
	local v = workspace.CurrentCamera.ViewportSize
	-- on a phone everything is bigger than its small screen asks for: thumbs and eyes stay the same
	local least = if UserInputService.PreferredInput == Enum.PreferredInput.Touch
		then math.min(0.6, v.Y / 620)
		else 0.42
	local s = math.clamp(math.min(v.X / 1920, v.Y / 1080), least, 2)
	if math.abs(scale.Scale - s) > 0.001 then
		scale.Scale = s
	end
	table.clear(taken)
	if say.Visible and os.clock() > sayUntil then
		say.Visible = false
	end
	local input = UserInputService.PreferredInput
	local isTouch = input == Enum.PreferredInput.Touch
	touch.Enabled = isTouch and state == "play"
	useB.Visible = prompt.Visible
	putB.Visible = holds
	cap.Visible = not isTouch
	keys.Visible = input == Enum.PreferredInput.KeyboardAndMouse
	local k = if input == Enum.PreferredInput.Gamepad then "X" else "E"
	if capKey.Text ~= k then
		capKey.Text = k
	end
	if input == Enum.PreferredInput.Gamepad then
		local want: GuiObject? = if title.Visible then play elseif over.Visible then again else nil
		if GuiService.SelectedObject ~= want and (want == nil or GuiService.SelectedObject == nil) then
			GuiService.SelectedObject = want
		end
	end
end
function Hud.waiting(): boolean
	return waiting
end

return Hud
