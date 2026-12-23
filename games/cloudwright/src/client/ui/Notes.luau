--!strict
-- Things the sky tells you: pennants under the compass, the harbour receipt when you bank, the seal when
-- you rank up. They come in quickly, say one thing and go.
local Client = script.Parent.Parent
local Art = require(Client.Art)
local Icons = require(Client.Kit.Icons)
local Motion = require(Client.Kit.Motion)
local Screen = require(Client.Kit.Screen)
local Sfx = require(Client.Kit.Sfx)
local Look = require(script.Parent.Look)

local Notes = { quiet = true } -- held until the title lifts

local gui: ScreenGui
local under: ScreenGui -- beneath the instruments, for things that land inside them
local top: Frame
local middle: Frame

type Pennant = { frame: Frame, text: string, color: Color3?, born: number, gone: boolean }
local pennants: { Pennant } = {}
local card: Frame? = nil
local placeCard: Frame? = nil -- the big name of a newly charted island
local queue: { { text: string, color: Color3?, at: number } } = {}
local STALE = 8 -- old news is not told late
local lifted = false -- what waited behind the title is never stale
function Notes.next()
	if #pennants > 0 or Notes.quiet or card or placeCard then
		return
	end
	local nextUp = table.remove(queue, 1)
	while nextUp and lifted and os.clock() - nextUp.at > STALE do
		nextUp = table.remove(queue, 1)
	end
	if nextUp then
		Notes.say(nextUp.text, nextUp.color)
	end
end

local function drop(p: Pennant)
	if p.gone then
		return
	end
	p.gone = true
	local i = table.find(pennants, p)
	if i then
		table.remove(pennants, i)
	end
	Motion.tween(Motion.scaleOf(p.frame), 0.16, { Scale = 0.2 })
	task.delay(0.17, function()
		p.frame:Destroy()
	end)
	if card or placeCard then
		return
	end
	-- One at a time: the next waits for a clear sky, so two never share the same air.
	task.delay(0.25, Notes.next)
end

function Notes.say(text: string, color: Color3?)
	if text == "" then
		return
	end
	for _, p in pennants do
		if p.text == text then
			p.born = os.clock()
			Motion.pop(p.frame, 0.8)
			return
		end
	end
	local c = color or Art.Cream
	local bad = c.R > 0.95 and c.G < 0.66 and c.B < 0.5
	if bad and not Notes.quiet then
		-- A warning never waits its turn: whatever hangs there makes room at once.
		for _, p in table.clone(pennants) do
			p.gone = true
			p.frame:Destroy()
		end
		table.clear(pennants)
		if placeCard then
			placeCard:Destroy()
			placeCard = nil
		end
	elseif #pennants > 0 or Notes.quiet or card or placeCard then
		if #queue < 3 then
			table.insert(queue, { text = text, color = color, at = os.clock() })
		end
		return
	end
	local kind = if bad then "red" else "sail"
	local w = math.max(260, #text * 12.9 + 84)
	local f = Look.box(top, w, 48, UDim2.fromOffset(0, 24), Vector2.new(0.5, 0.5))
	f.Name = "Pennant"
	Look.panel(f, kind :: any, w, 48)
	local label = Look.text(f, text, 24, if bad then Art.Cream else Art.Ink, true)
	Look.at(label, 0, 0, w, 47)
	Look.centre(label)
	label.ZIndex = 3
	local p: Pennant = { frame = f, text = text, color = color, born = os.clock(), gone = false }
	table.insert(pennants, p)
	Motion.scaleOf(f).Scale = 0.3
	Motion.spring(Motion.scaleOf(f), { Scale = 1 }, 4.6, 0.6)
	if bad then
		Sfx.play("deny")
	else
		Sfx.play("page", { vol = 0.5 })
	end
	task.spawn(function()
		local stay = 2.4 + #text * 0.025
		while os.clock() - p.born < stay do
			task.wait(0.1)
		end
		drop(p)
	end)
end

-- Sends a little picture along a curve; used for crates into the hold and coins into the purse.
function Notes.fly(
	make: (Instance) -> GuiObject,
	from: Vector2,
	to: Vector2,
	time: number,
	done: (() -> ())?,
	beneath: boolean?
)
	local obj = make(if beneath then under else gui)
	obj.AnchorPoint = Vector2.new(0.5, 0.5)
	obj.ZIndex = 20
	local side = Vector2.new(-(to - from).Y, (to - from).X)
		* (math.random() * 0.24 + 0.1)
		* (if math.random() < 0.5 then 1 else -1)
	local mid = (from + to) / 2 + side - Vector2.new(0, 60)
	local began = os.clock()
	local spin = math.random(-50, 50)
	obj.Position = UDim2.fromOffset(from.X, from.Y)
	task.spawn(function()
		while obj.Parent do
			local t = math.min(1, (os.clock() - began) / time)
			local e = t * t * (3 - 2 * t)
			local p = from:Lerp(mid, e):Lerp(mid:Lerp(to, e), e)
			obj.Position = UDim2.fromOffset(p.X, p.Y)
			obj.Rotation = spin * (1 - e)
			if t >= 1 then
				break
			end
			task.wait()
		end
		obj:Destroy()
		if done then
			done()
		end
	end)
end

local function clearCard(quick: boolean?)
	local old = card
	card = nil
	if not quick and not Notes.quiet then
		Notes.resume()
	end
	if old then
		Motion.tween(old, 0.16, { Position = old.Position - UDim2.fromOffset(0, 40) })
		Motion.tween(Motion.scaleOf(old), if quick then 0.08 else 0.16, { Scale = 0.05 })
		task.delay(0.17, function()
			old:Destroy()
		end)
	end
end

-- A card has the sky to itself: pennants step aside, and one that only just arrived comes back after.
local function clearPennants()
	for _, p in table.clone(pennants) do
		if os.clock() - p.born < 1.2 then
			table.insert(queue, 1, { text = p.text, color = p.color, at = os.clock() })
		end
		drop(p)
	end
end

local function raise(f: Frame)
	card = f
	clearPennants()
end

-- The harbour receipt.
function Notes.banked(place: string, gleam: number, crates: number)
	clearCard(true)
	local f = Look.box(middle, 400, 150, UDim2.fromOffset(0, 0), Vector2.new(0.5, 0.5))
	f.Name = "Receipt"
	raise(f)
	Look.panel(f, "parch", 400, 150)
	local title = Look.title(f, place, 34, Art.Ink)
	Look.at(title, 0, 16, 400, 42)
	Look.centre(title)
	title.ZIndex = 3
	Look.coin(f, 48, UDim2.fromOffset(134, 86), Vector2.new(0.5, 0.5)).ZIndex = 3
	local n = Look.text(f, "0", 46, Art.Ink, true)
	Look.at(n, 170, 60, 200, 52)
	n.ZIndex = 3
	local line = Look.text(f, if crates == 1 then "1 crate sold" else crates .. " crates sold", 21, Art.Ink, true)
	Look.at(line, 0, 111, 400, 26)
	Look.centre(line)
	line.ZIndex = 3
	f.Rotation = -4
	Motion.scaleOf(f).Scale = 0.2
	Motion.spring(Motion.scaleOf(f), { Scale = 1 }, 4, 0.5)
	Motion.spring(f, { Rotation = -1.2 }, 3, 0.4)
	task.delay(0.35, function()
		Motion.count(n, 0, gleam, 0.8, Art.commas)
	end)
	task.delay(2.6, function()
		if card == f then
			clearCard()
		end
	end)
end

-- What the lantern did while you were gone: its crates land, then each passing flame lights in turn.
function Notes.lantern(crates: number, flames: number, who: string, bonus: number, lit: () -> ())
	clearCard(true)
	local W = 480
	local f = Look.box(middle, W, 196, UDim2.fromOffset(0, 190), Vector2.new(0.5, 0.5))
	f.Name = "LanternCard"
	raise(f)
	Look.panel(f, "parch", W, 196)
	local title = Look.title(f, "While you were away", 34, Art.Ink)
	Look.at(title, 0, 14, W, 42)
	Look.centre(title)
	title.ZIndex = 3
	local n = math.min(flames, 6)
	local wide = 3 * 58 + (if n > 0 then 26 + n * 36 else 0)
	local x = (W - wide) / 2
	for i = 1, 3 do
		local got = i <= crates
		local c = Look.crate(f, 50, if got then Color3.fromRGB(214, 156, 98) else Color3.fromRGB(150, 128, 108))
		c.AnchorPoint = Vector2.new(0.5, 0.5)
		c.Position = UDim2.fromOffset(x + i * 58 - 29, 96)
		c.ZIndex = 3
		c.ImageTransparency = if got then 0 else 0.72
		if got then
			Motion.scaleOf(c).Scale = 0
			task.delay(0.3 + i * 0.16, function()
				Motion.spring(Motion.scaleOf(c), { Scale = 1 }, 5, 0.45)
				Sfx.play("tally", { step = i - 1 })
			end)
		end
	end
	local first = 0.3 + crates * 0.16 + 0.45
	for i = 1, n do
		local flame = Icons.make(f, "flame", 34, Art.Red)
		flame.AnchorPoint = Vector2.new(0.5, 0.5)
		flame.Position = UDim2.fromOffset(x + 3 * 58 + 26 + i * 36 - 18, 96)
		flame.ZIndex = 3
		Motion.scaleOf(flame).Scale = 0
		task.delay(first + (i - 1) * 0.42, function()
			if card == f then
				Motion.spring(Motion.scaleOf(flame), { Scale = 1 }, 5, 0.35)
				lit()
			end
		end)
	end
	local gathered = if crates == 1
		then "1 crate drifted to your lantern"
		else crates .. " crates drifted to your lantern"
	local said = if n == 0 or who == ""
		then gathered
		elseif string.find(who, " and ") then who .. " each left a flame"
		else who .. " left a flame"
	local line = Look.text(f, said, 21, Art.Ink, true)
	line.TextScaled = #said > 50
	Look.at(line, 16, 126, W - 32, 26)
	Look.centre(line)
	line.ZIndex = 3
	local worth = if n > 0 and crates > 0
		then "Your crates are worth " .. bonus .. "% more"
		else "It keeps burning until you take it in"
	local under_ = Look.text(f, worth, 20, Art.Ink, true)
	Look.at(under_, 16, 152, W - 32, 25)
	Look.centre(under_)
	under_.ZIndex = 3
	f.Rotation = 3
	Motion.scaleOf(f).Scale = 0.2
	Motion.spring(Motion.scaleOf(f), { Scale = 1 }, 4, 0.5)
	Motion.spring(f, { Rotation = -0.8 }, 3, 0.4)
	task.delay(first + n * 0.42 + 3.2, function()
		if card == f then
			clearCard()
		end
	end)
end

-- Wax seal, new rank, and what the shipyard will sell you now.
function Notes.ranked(rank: number, unlocks: { string })
	clearCard(true)
	local f = Look.box(middle, 460, 190, UDim2.fromOffset(0, 10), Vector2.new(0.5, 0.5))
	f.Name = "RankCard"
	raise(f)
	Look.panel(f, "teal", 460, 130, UDim2.fromOffset(0, 60))
	local seal = Look.panel(f, "red", 104, 104, UDim2.fromOffset(230, 50), Vector2.new(0.5, 0.5))
	seal.ZIndex = 4
	local num = Look.title(seal, tostring(rank), 62, Art.Cream)
	num.Size = UDim2.fromScale(1, 0.96)
	Look.centre(num)
	local title = Look.title(f, "Rank " .. rank, 38, Art.Cream)
	Look.at(title, 0, 100, 460, 44)
	Look.centre(title)
	title.ZIndex = 3
	local text = if #unlocks > 0
		then "At the shipyard: " .. table.concat(unlocks, ", ")
		else "The harbour knows your name"
	local line = Look.text(f, text, 21, Color3.fromRGB(255, 236, 200), true)
	Look.at(line, 20, 146, 420, 28)
	Look.centre(line)
	line.TextScaled = #text > 38
	line.ZIndex = 3
	Motion.scaleOf(f).Scale = 0.2
	Motion.spring(Motion.scaleOf(f), { Scale = 1 }, 4, 0.55)
	seal.Rotation = -160
	Motion.spring(seal, { Rotation = -8 }, 3, 0.45)
	Sfx.play("fanfare")
	task.delay(3.4, function()
		if card == f then
			clearCard()
		end
	end)
end

-- A rare crate: its name in its own colour, big, for a breath.
function Notes.rare(name: string, what: string, mult: number, color: Color3)
	clearCard(true)
	local f = Look.box(middle, 420, 96, UDim2.fromOffset(0, -30), Vector2.new(0.5, 0.5))
	f.Name = "RareCard"
	raise(f)
	Look.panel(f, "sail", 420, 88)
	local crate = Look.crate(f, 64, color)
	crate.AnchorPoint = Vector2.new(0.5, 0.5)
	crate.Position = UDim2.fromOffset(60, 44)
	crate.ZIndex = 3
	local h, s, v = color:ToHSV()
	local title = Look.title(f, name, 38, Color3.fromHSV(h, math.max(s, 0.6), math.min(v, 0.66)))
	Look.at(title, 108, 8, 220, 44)
	title.ZIndex = 3
	local line = Look.text(f, what, 21, Art.Ink, true)
	Look.at(line, 110, 49, 220, 27)
	line.ZIndex = 3
	local m = Look.text(f, "x" .. mult, 36, Art.Red, true)
	Look.at(m, 320, 0, 80, 88)
	Look.right(m)
	m.ZIndex = 3
	Motion.scaleOf(f).Scale = 0.2
	Motion.spring(Motion.scaleOf(f), { Scale = 1 }, 5, 0.42)
	Motion.spring(crate, { Rotation = 360 }, 1.6, 0.8)
	task.delay(2.2, function()
		if card == f then
			clearCard()
		end
	end)
end

-- One short line of guidance with an optional key, low on the screen.
local guide: Frame? = nil
local guideText = ""
function Notes.guide(text: string?, key: string?, icon: string?)
	local want = text or ""
	if want == guideText then
		return
	end
	guideText = want
	local old = guide
	guide = nil
	if old then
		Motion.tween(Motion.scaleOf(old), 0.14, { Scale = 0.05 })
		task.delay(0.15, function()
			old:Destroy()
		end)
	end
	if not text then
		return
	end
	local holder = gui:FindFirstChild("GuideRoot") :: Frame
	local lead = if key or icon then 52 else 18
	local w = #want * 11.4 + lead + 30
	local f = Look.box(holder, w, 58, UDim2.fromOffset(0, 0), Vector2.new(0.5, 1))
	f.Name = "Guide"
	Look.panel(f, "sail", w, 54)
	if key then
		Look.key(f, key, 40, UDim2.fromOffset(12, 26), Vector2.new(0, 0.5)).ZIndex = 3
	elseif icon then
		local i = Icons.make(f, icon, 28, Art.Red)
		i.AnchorPoint = Vector2.new(0, 0.5)
		i.Position = UDim2.fromOffset(16, 26)
		i.ZIndex = 3
	end
	local l = Look.text(f, want, 24, Art.Ink, true)
	Look.at(l, lead + (if key and #key > 1 then 26 else 4), 2, w, 49)
	l.ZIndex = 3
	guide = f
	Motion.scaleOf(f).Scale = 0.3
	Motion.spring(Motion.scaleOf(f), { Scale = 1 }, 4.5, 0.55)
end

-- A place inked on the chart for the first time: its name in ink over the sky, then gone.
function Notes.dropPlace()
	if placeCard then
		placeCard:Destroy()
		placeCard = nil
		Notes.next()
	end
end

function Notes.place(name: string, gleam: number)
	if placeCard then
		placeCard:Destroy()
	end
	-- In the open sky right under the compass, never across your own ship.
	local f = Look.box(top, 700, 120, UDim2.fromOffset(0, 0), Vector2.new(0.5, 0))
	f.Name = "Place"
	placeCard = f
	clearPennants()
	local s = Screen.autoScale(f, 0.62)
	local over = Look.text(f, "Inked on your chart", 22, Art.Cream, true)
	Look.at(over, 0, 0, 700, 26)
	Look.centre(over)
	local big = Look.title(f, name, 66, Art.Cream)
	Look.at(big, 0, 22, 700, 72)
	Look.centre(big)
	Look.rim(over, Art.Ink, 2.5)
	Look.rim(big, Art.Ink, 4)
	local pay = Look.box(f, 110, 30, UDim2.fromOffset(350, 94), Vector2.new(0.5, 0))
	Look.coin(pay, 28, UDim2.fromOffset(10, 1))
	local sum = Look.text(pay, "+" .. gleam, 26, Art.Brass, true)
	Look.at(sum, 44, 0, 70, 30)
	Look.rim(sum, Art.Ink, 2.5)
	pay.Visible = gleam > 0
	Sfx.play("charted")
	local full = s.Scale
	s.Scale = full * 0.7
	Motion.spring(s, { Scale = full }, 3, 0.6)
	task.delay(3, function()
		if placeCard ~= f then
			return
		end
		placeCard = nil
		task.delay(0.35, Notes.next)
		Motion.tween(s, 0.25, { Scale = full * 0.05 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.delay(0.27, function()
			f:Destroy()
		end)
	end)
end

-- Where the open sky begins, in pixels from the top: under whatever hangs below the compass right now.
function Notes.floor(): number
	local size = if placeCard then 124 elseif #pennants > 0 then 52 else 0
	return top.Position.Y.Offset + size * Screen.scale()
end

-- Let held notes through again, one after the other.
function Notes.resume()
	Notes.quiet = false
	if not lifted then
		lifted = true
		for _, q in queue do
			q.at = os.clock()
		end
	end
	Notes.next()
end

function Notes.show(on: boolean)
	if gui then
		gui.Enabled = on
	end
end

function Notes.start()
	local onTouch = game:GetService("UserInputService").TouchEnabled
	gui = Screen.layer("CloudwrightNotes", 14)
	under = Screen.layer("CloudwrightNotesUnder", 9)
	top = Look.box(gui, 2, 2, UDim2.fromScale(0.5, 0), Vector2.new(0, 0))
	top.Name = "PennantRoot"
	Screen.autoScale(top, 0.62)
	Screen.onLayout(function()
		top.Position = UDim2.new(0.5, 0, 0, (if onTouch then 84 else 122) * Screen.scale())
	end)
	middle = Look.box(gui, 2, 2, UDim2.fromScale(0.5, 0.33), Vector2.new(0, 0))
	middle.Name = "CardRoot"
	Screen.autoScale(middle, 0.62)
	-- On a phone the bar sits between the dive and walk buttons.
	local shift = if onTouch then 62 else 0
	local g = Look.box(gui, 2, 2, UDim2.new(0.5, shift, 1, -34), Vector2.new(0, 0))
	g.Name = "GuideRoot"
	Screen.autoScale(g, if onTouch then 0.56 else 0.62)
end

return Notes
