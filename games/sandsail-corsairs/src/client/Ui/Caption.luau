--!strict
-- Caption: the narrator. Yellow caption boxes for news, a small stack of cream notes for pickups,
-- and big comic lettering that belongs in the world.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Wreck = require(ReplicatedStorage.Shared.Sim.Wreck)
local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Screen = require(Client.Kit.Screen)
local Sfx = require(Client.Kit.Sfx)
local Theme = require(Client.Theme)
local Corsairs = require(Client.Look.Corsairs)
local Stage = require(Client.Kit.Stage)
local Float = require(script.Parent.Float)
local Page = require(script.Parent.Page)

local Caption = {}
-- true while the signal tower asks its question: nothing may cover the two answers
Caption.quiet = false
local C = Theme.C

local canvas: Frame
local notes: Frame
local guideBox: ImageLabel?
local guideText = ""
local queue: { { text: string, tone: string? } } = {}
local busy = false

function Caption.create(parent: Frame)
	canvas = parent
	notes = Theme.frame(parent, {
		Name = "Notes",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -236),
		Size = UDim2.fromOffset(420, 260),
	})
	local list = Instance.new("UIListLayout")
	list.HorizontalAlignment = Enum.HorizontalAlignment.Right
	list.VerticalAlignment = Enum.VerticalAlignment.Bottom
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 4)
	list.Parent = notes
end

local tones: { [string]: Color3 } = {
	good = C.leaf,
	gold = C.saffron,
	bad = C.coral,
	warn = C.coral,
	info = C.sky,
}

local order = 0
-- A one-line note that slides in at the right and leaves on its own.
function Caption.note(text: string, tone: string?, icon: string?)
	order += 1
	local live: { Frame } = {}
	for _, n in notes:GetChildren() do
		if n:IsA("Frame") then
			if n.Name == text then
				-- the same line again: bump the note that is already up instead of stacking a copy
				Motion.pop(n)
				return
			end
			table.insert(live, n)
		end
	end
	-- two slips at most: a third would cover the fight
	if #live >= 2 then
		table.sort(live, function(a: Frame, b: Frame): boolean
			return a.LayoutOrder < b.LayoutOrder
		end)
		live[1]:Destroy()
	end
	local size = 21
	local w = math.min(420, Theme.width(text, size) + (if icon then 74 else 48))
	local lines = if w >= 420 then 2 else 1
	local hold = Theme.frame(notes, { Size = UDim2.fromOffset(w, 22 + lines * 24), LayoutOrder = order, Name = text })
	local p = Theme.panel(hold, "thin", C.cream, {
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromOffset(460, 0),
	})
	Theme.frame(p, {
		Size = UDim2.new(0, 9, 1, -8),
		Position = UDim2.fromOffset(4, 4),
		BackgroundTransparency = 0,
		BackgroundColor3 = tones[tone or "info"] or C.sky,
	})
	if icon then
		Theme.icon(p, icon, 30, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 18, 0.5, 0) })
	end
	Theme.text(p, text, size, C.ink, {
		Size = UDim2.new(1, if icon then -66 else -38, 1, 0),
		Position = UDim2.fromOffset(if icon then 54 else 24, 0),
		TextWrapped = true,
	})
	Sfx.play("ui_note")
	Motion.spring(p, { Position = UDim2.fromOffset(0, 0) }, 3.4, 0.7)
	task.delay(3.6 + #text * 0.02, function()
		if p.Parent then
			Motion.stop(p)
			Motion.tween(
				p,
				0.2,
				{ Position = UDim2.fromOffset(480, 0) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			task.delay(0.22, function()
				hold:Destroy()
			end)
		end
	end)
end

local function nextNews()
	if busy then
		return
	end
	local item = table.remove(queue, 1)
	if not item then
		return
	end
	busy = true
	local text = item.text
	local size = 26
	local w = math.min(760, Theme.width(text, size) + 76)
	local lines = if w >= 760 then 2 else 1
	local color = if item.tone == "bad" or item.tone == "warn" then C.coral else C.saffron
	local box = Theme.panel(canvas, "card1", color, {
		Name = "News",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(w, 26 + 30 * lines),
		Position = UDim2.new(0.5, 0, 0, -110),
		Rotation = -1,
		ZIndex = 20,
	})
	Theme.text(box, text, size, C.ink, {
		Size = UDim2.new(1, -40, 1, -8),
		Position = UDim2.fromOffset(18, 0),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextWrapped = true,
	})
	Sfx.play("ui_page")
	Motion.spring(box, { Position = UDim2.new(0.5, 0, 0, 132) }, 2.8, 0.62)
	task.delay(math.max(2.4, 1.2 + #text * 0.045), function()
		Motion.stop(box)
		Motion.tween(
			box,
			0.2,
			{ Position = UDim2.new(0.5, 0, 0, -110) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		task.wait(0.24)
		box:Destroy()
		busy = false
		nextNews()
	end)
end

function Caption.news(text: string, tone: string?)
	if #queue > 2 then
		table.remove(queue, 1)
	end
	table.insert(queue, { text = text, tone = tone })
	nextNews()
end

Caption.onGuide = nil :: ((up: boolean) -> ())? -- whoever shares the bottom edge makes room
-- The one line that tells a new player what to do next, with its key drawn. Pass nil to clear it.
function Caption.guide(text: string?, keys: { string }?)
	if Caption.quiet then
		text = nil
		keys = nil
	end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		keys = nil -- no keys to press on a phone
	end
	local want = (text or "") .. (if keys then table.concat(keys) else "")
	if want == guideText then
		return
	end
	guideText = want
	if Caption.onGuide then
		Caption.onGuide(text ~= nil)
	end
	local old = guideBox
	guideBox = nil
	if old then
		Motion.stop(old)
		Motion.tween(old, 0.16, { Position = UDim2.new(0.5, 0, 1, 90) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.18, function()
			old:Destroy()
		end)
	end
	if not text then
		return
	end
	local size = 26
	local kw = 0
	for _, k in keys or {} do
		kw += (if #k > 1 and k ~= "LMB" and k ~= "RMB" then 38 * (0.5 + #k * 0.32) else 38) + 6
	end
	local w = Theme.width(text, size) + kw + 60
	local box = Theme.panel(canvas, "card2", C.cream, {
		Name = "Guide",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(w, 70),
		Position = UDim2.new(0.5, 0, 1, 90),
		ZIndex = 12,
	})
	local x = 22
	for _, k in keys or {} do
		local f = Theme.key(box, k, 38, { Position = UDim2.fromOffset(x, 13) })
		x += f.Size.X.Offset + 6
	end
	Theme.text(box, text, size, C.ink, {
		Position = UDim2.fromOffset(x + 6, 0),
		Size = UDim2.new(1, -x - 12, 1, -7),
	})
	guideBox = box
	Motion.spring(box, { Position = UDim2.new(0.5, 0, 1, -34) }, 3, 0.62)
end

-- The running score with a named captain: his face, his name, two numbers.
function Caption.dueling(): boolean
	return canvas:FindFirstChild("Duel") ~= nil or canvas:FindFirstChild("DuelGone") ~= nil
end

local function putAway(box: Instance?)
	if not box or not box.Parent or not box:IsA("GuiObject") then
		return
	end
	box.Name = "DuelGone"
	Motion.stop(box)
	Motion.tween(box, 0.2, { Position = UDim2.new(0.5, 0, 0, -160) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.24)
	box:Destroy()
end

-- While a shout like MINE AGAIN! is up, the duel card and the small words wait their turn.
local wordUntil = 0

function Caption.duel(name: string, them: number, you: number, won: boolean)
	local wait = wordUntil - os.clock()
	if wait > 0 then
		task.delay(wait, Caption.duel, name, them, you, won)
		return
	end
	local old = canvas:FindFirstChild("Duel")
	if old then
		old:Destroy()
	end
	local box = Theme.panel(canvas, "card1", if won then C.saffron else C.cream, {
		Name = "Duel",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(468, 108),
		Position = UDim2.new(0.5, 0, 0, -130),
		ZIndex = 21,
	})
	local pic, holder = Page.picture(box, if won then C.plum else C.coral, {
		Position = UDim2.fromOffset(10, 8),
		Size = UDim2.fromOffset(92, 88),
		ZIndex = 22,
	})
	local _ = pic
	local m = Corsairs.portrait("raider")
	if m then
		Stage.show(holder, m, { yaw = 196, pitch = 2, zoom = 2.1, lift = 0.3 })
		m:Destroy()
	end
	Theme.text(box, if won then name .. " down!" else name .. " holds your wreck", 21, C.ink, {
		Position = UDim2.fromOffset(116, 10),
		Size = UDim2.fromOffset(336, 28),
		ZIndex = 22,
	})
	local banner = Wreck.duelBanner(name, them, you)
	local score = Theme.letter(box, banner.line, 38, C.cream, {
		Position = UDim2.fromOffset(116, 40),
		Size = UDim2.fromOffset(336, 52),
		ZIndex = 22,
	}, 4, 3)
	Page.fit(score, 332, 38)
	Sfx.play(if won then "duel_won" else "duel")
	Motion.spring(box, { Position = UDim2.new(0.5, 0, 0, 114) }, 3, 0.6)
	task.delay(0.25, function()
		Motion.pop(score, 2)
	end)
	task.delay(banner.duration, putAway, box)
end

local words: { [Frame]: boolean } = {}
-- Sweeps the last words away so the next one lands alone.
function Caption.hush()
	for w in words do
		w.Visible = false
		local tag = w:FindFirstChildWhichIsA("GuiObject")
		if tag then
			w:ClearAllChildren()
		end
	end
end

-- A spiky plate with a word on it that jumps in and folds away again.
local function splash(box: Frame, text: string, color: Color3, s: number, wide: number, life: number, done: () -> ())
	local rot = math.random(-9, 9)
	local burst = Theme.panel(box, "burst", C.cream, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(wide, 210 * s),
		Rotation = rot * 0.6,
	})
	local l = Theme.letter(box, text, 78 * s, color, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.49),
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Rotation = rot - 4,
		ZIndex = 3,
	}, 7 * s, 6 * s)
	Motion.scaleOf(burst).Scale = 0.2
	Motion.scaleOf(l).Scale = 0.3
	Motion.spring(Motion.scaleOf(burst), { Scale = 1 }, 6, 0.42)
	Motion.spring(Motion.scaleOf(l), { Scale = 1 }, 5, 0.4)
	task.delay(life, function()
		Motion.spring(Motion.scaleOf(burst), { Scale = 0 }, 5, 1)
		Motion.spring(Motion.scaleOf(l), { Scale = 0 }, 5, 1)
		task.wait(0.3)
		done()
	end)
end

-- Comic lettering in the world: THOOM, CLANG, SNAP. Small hits only; it waits while a shout is up.
function Caption.word(at: Vector3 | BasePart, text: string, color: Color3, size: number?, life: number?)
	if os.clock() < wordUntil then
		return
	end
	local s = (size or 92) / 92
	local bill = Float.new(at, 460 * s, 260 * s)
	words[bill] = true
	splash(bill, text, color, s, 330 * s, life or 0.9, function()
		words[bill] = nil
		Float.drop(bill)
	end)
end

-- The free upper corner: the one further from every walker on the screen.
local function corner(): number
	local cam = workspace.CurrentCamera
	local ships = workspace:FindFirstChild("Ships")
	if not cam or not ships then
		return 0
	end
	local left: number = 1
	local right: number = 1
	for _, m in ships:GetChildren() do
		local deck = m:FindFirstChild("Deck")
		if deck and deck:IsA("BasePart") and (deck.Position - cam.CFrame.Position).Magnitude < 420 then
			local v = cam:WorldToViewportPoint(deck.Position + Vector3.yAxis * 12)
			if v.Z > 1 then
				local x = v.X / cam.ViewportSize.X
				left = math.min(left, math.abs(x - 0.16))
				right = math.min(right, math.abs(x - 0.84))
			end
		end
	end
	return if right > left then 1 else 0
end

-- The big moments: CRASH, CRUNCH, MINE AGAIN. They get a corner of the sky, never the walkers that earned them.
local shout: Frame? = nil
function Caption.shout(text: string, color: Color3, life: number, alone: boolean?)
	Caption.hush()
	if alone then
		task.spawn(putAway, canvas:FindFirstChild("Duel"))
	end
	wordUntil = os.clock() + life
	if shout then
		shout:Destroy()
	end
	local s = if Screen.compact() then 1 else 1.2
	local wide = math.clamp(#text * 38 * s, 330 * s, 430)
	local side = corner()
	local box = Theme.frame(canvas, {
		Name = "Shout",
		AnchorPoint = Vector2.new(side, 0),
		-- below Roblox's own buttons on the left, below the clock on the right
		Position = UDim2.new(side, if side == 0 then 36 else -36, 0, if side == 0 then 72 else 108),
		Size = UDim2.fromOffset(wide, 210 * s),
		ZIndex = 20,
	})
	shout = box
	splash(box, text, color, s, wide, life, function()
		box:Destroy()
		if shout == box then
			shout = nil
		end
	end)
	local l = box:FindFirstChildWhichIsA("TextLabel")
	if l then
		Page.fit(l, wide * 0.84, math.floor(78 * s))
	end
end

return Caption
