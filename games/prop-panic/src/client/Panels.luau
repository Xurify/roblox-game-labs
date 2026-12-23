--!strict
-- Panels: the pop-up book. One felt cover, two paper pages, six chapters on cloth bookmarks.
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: Instance
local Config = require(Shared:WaitForChild("Config", 10) :: any) :: any
local Net = require(Shared:WaitForChild("Net", 10) :: any) :: any
local Client = script.Parent
local Motion = require(Client.Kit.Motion)
local Screen = require(Client.Kit.Screen)
local Sfx = require(Client.Kit.Sfx)
local Sound = require(Client.Sound)
local Book = Client.UI.Book
local Felt = require(Client.UI.Felt)
local Names = require(Client.UI.Names)
local Page = require(Book.Page)

local CHAPTERS: { Page.Chapter } = {
	require(Book.Toys),
	require(Book.Wardrobe),
	require(Book.House),
	require(Book.Shop),
	require(Book.Goals),
	require(Book.Swap),
}
local W, H = 1096, 560
local TALL = 676 -- cover plus bookmarks above and the purse below
local PW, PH = 516, 516
local off, scl, V2 = UDim2.fromOffset, UDim2.fromScale, Vector2.new

local Panels = {}
local gui: ScreenGui
local dim: any
local book: Frame
local bookScale: UIScale
local pages: { [string]: Frame } = {}
local leaf: Frame
local leafCloth: ImageLabel
local marks: { { button: ImageButton, scale: UIScale } } = {}
local coins: TextLabel
local level: TextLabel
local shownCoins = 0

local state: any = nil
local stateAt = 0
local built = false
local open = false
local frameConn: RBXScriptConnection? = nil
local ensureBuilt: () -> ()
local current = 1
local turning = 0
local signature = ""
local keep: { [string]: any } = {}
type Side = { content: Frame?, frames: { (number) -> () }, ticks: { () -> () } }
local sides: { [string]: Side } = {
	left = { content = nil, frames = {}, ticks = {} },
	right = { content = nil, frames = {}, ticks = {} },
}

local function since(): number
	return os.clock() - stateAt
end

-- ---------------------------------------------------------------- little note that pops up under the book
local note: Frame? = nil
local function say(text: string, good: boolean)
	if note then
		note:Destroy()
	end
	local w = math.clamp(#text * 12 + 60, 220, 620)
	local f = Felt.patch(book, "Note", w, 58, if good then Felt.Mint else Felt.Butter, { radius = 18, shadow = 7 })
	f.AnchorPoint = V2(0.5, 0.5)
	f.Position = off(W / 2, H + 6)
	f.ZIndex = 30
	f.Rotation = -1.5
	Page.words(f, text, 25, 14, 0, w - 28, 56, { center = true, fit = true })
	note = f
	local s = Motion.scaleOf(f)
	s.Scale = 0.3
	Motion.spring(s, { Scale = 1 }, 5, 0.5)
	task.delay(2.4, function()
		if note == f then
			note = nil
			Motion.tween(s, 0.14, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			task.wait(0.16)
			f:Destroy()
		end
	end)
end

-- ---------------------------------------------------------------- drawing a page
local ask: (action: string, payload: any?) -> ()
local function draw(side: string, fresh: boolean)
	local s = sides[side]
	if s.content then
		s.content:Destroy()
	end
	table.clear(s.frames)
	table.clear(s.ticks)
	s.content = nil
	if not state then
		return
	end
	local content = Felt.box(pages[side], "Content", off(Page.W, Page.H), off(24, 20))
	content.ZIndex = 2
	s.content = content
	local ctx: Page.Ctx = {
		state = state,
		keep = keep,
		fresh = fresh,
		ask = ask,
		redraw = function(which: string?)
			for _, name in { "left", "right" } do
				if which == nil or which == name then
					draw(name, false)
				end
			end
		end,
		frame = function(fn)
			if s.content == content then
				table.insert(s.frames, fn)
			end
		end,
		tick = function(fn)
			fn()
			if s.content == content then
				table.insert(s.ticks, fn)
			end
		end,
		since = since,
	}
	-- in its own thread, so a page with a mistake can never jam the book
	local chapter = CHAPTERS[current]
	task.spawn(if side == "left" then chapter.left else chapter.right, ctx, content)
end

local function sign(): string
	if not state then
		return ""
	end
	local ok, text = pcall(function()
		return HttpService:JSONEncode(CHAPTERS[current].sig(state))
	end)
	return if ok then text else tostring(os.clock())
end

local function mark()
	for i, m in marks do
		local on = i == current
		Motion.spring(m.button, { Position = off(40 + (i - 1) * 168 + 80, if on then -8 else 2) }, 5, 0.55)
	end
end

local function purse(jump: boolean)
	if not state then
		return
	end
	local p = state.profile
	level.Text = string.format("Level %d", p.level)
	if jump then
		coins.Text = Felt.commas(p.coins)
	elseif p.coins ~= shownCoins then
		Motion.count(coins, shownCoins, p.coins, 0.6, Felt.commas)
		Motion.pop(coins, 0.5)
		if p.coins > shownCoins then
			Sfx.play("coin")
		end
	end
	shownCoins = p.coins
end

local function shut(side: string)
	draw(side, true)
end

-- A paper leaf swings over the spine; the new pictures stand up behind it.
local function turnTo(index: number)
	if index == current and sides.left.content then
		return
	end
	local forward = index > current
	current = index
	turning += 1
	local ticket = turning
	signature = sign()
	mark()
	Sfx.play("page")
	local first, second = if forward then "right" else "left", if forward then "left" else "right"
	local function lay(side: string, wide: number)
		leaf.AnchorPoint = V2(if side == "right" then 0 else 1, 0)
		leaf.Position = off(if side == "right" then W / 2 + 10 else W / 2 - 10, 22)
		leaf.Size = off(wide, PH)
	end
	lay(first, PW)
	leaf.Visible = true
	leafCloth.ImageColor3 = Color3.new(1, 1, 1)
	shut(first)
	Motion.tween(leaf, 0.13, { Size = off(0, PH) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Motion.tween(
		leafCloth,
		0.13,
		{ ImageColor3 = Color3.fromRGB(176, 150, 172) },
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In
	)
	task.delay(0.13, function()
		if turning ~= ticket then
			return
		end
		lay(second, 0)
		Motion.tween(leaf, 0.15, { Size = off(PW, PH) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		Motion.tween(
			leafCloth,
			0.15,
			{ ImageColor3 = Color3.new(1, 1, 1) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out
		)
		task.wait(0.15)
		if turning ~= ticket then
			return
		end
		shut(second)
		leaf.Visible = false
	end)
end

-- ---------------------------------------------------------------- the surprise when new cloth arrives
local function reveal(id: string, coinsWon: number, boxed: boolean)
	local rare = "Common"
	for _, s in Config.Skins do
		if s.id == id then
			rare = s.rarity
		end
	end
	local color = Page.rarity[rare]
	local veil: any = Instance.new("ImageButton")
	veil.Name = "Reveal"
	veil.AutoButtonColor = false
	veil.Size = scl(1, 1)
	veil.BackgroundColor3 = Felt.Night
	veil.BackgroundTransparency = 1
	veil.ZIndex = 50
	veil.Parent = gui
	Motion.tween(veil, 0.2, { BackgroundTransparency = 0.12 })
	local root = Felt.box(veil, "Root", off(900, 640), scl(0.5, 0.5), V2(0.5, 0.5))
	local fit = Instance.new("UIScale")
	local v = Screen.viewport()
	fit.Scale = math.min(v.X / 920, v.Y / 660)
	fit.Parent = root
	local alive = true
	local function wait(t: number)
		task.wait(t)
		return alive and veil.Parent ~= nil
	end
	task.spawn(function()
		if boxed then
			local gift = Felt.box(root, "Gift", off(260, 230), off(450, 330), V2(0.5, 0.5))
			for _, part in
				{
					{ "Body", 208, 150, Felt.Coral, 26, 80, 16 },
					{ "Down", 40, 152, Felt.Butter, 110, 79, 4 },
					{ "Lid", 244, 52, Felt.Berry, 8, 48, 14 },
					{ "Cross", 44, 56, Felt.Butter, 108, 46, 4 },
				} :: { { any } }
			do
				local patch = Felt.patch(gift, part[1], part[2], part[3], part[4], { radius = part[7], shadow = 8 })
				Page.at(patch, part[5], part[6], 1 + #gift:GetChildren())
			end
			for _, s in { -1, 1 } do
				local loop = Felt.patch(gift, "Loop", 78, 46, Felt.Honey, { radius = 23, shadow = 4 })
				loop.AnchorPoint = V2(0.5, 0.5)
				loop.Position = off(130 + s * 37, 28)
				loop.Rotation = s * 24
				loop.ZIndex = 9
			end
			local gs = Motion.scaleOf(gift)
			gs.Scale = 0
			Motion.spring(gs, { Scale = 1 }, 4, 0.5)
			if not wait(0.45) then
				return
			end
			for i = 1, 3 do
				Sfx.play("ratchet")
				for k = 1, 5 do
					gift.Rotation = (if k % 2 == 0 then 1 else -1) * (3 + i * 2.4)
					if not wait(0.035) then
						return
					end
				end
				gift.Rotation = 0
				gs.Scale = 1 + i * 0.06
				if not wait(0.16) then
					return
				end
			end
			gift:Destroy()
		end
		Sound.unlock()
		Sfx.play("morph")
		-- felt sunburst, slowly turning
		local burst = Felt.box(root, "Burst", off(560, 560), off(450, 280), V2(0.5, 0.5))
		for i = 1, 12 do
			local ray = Instance.new("Frame")
			ray.AnchorPoint = V2(0.5, 1)
			ray.Position = scl(0.5, 0.5)
			ray.Size = off(66, 330)
			ray.BorderSizePixel = 0
			ray.BackgroundColor3 = color
			ray.BackgroundTransparency = 0.2
			ray.ZIndex = 1
			local hold = Felt.box(burst, "Hold", scl(1, 1), scl(0.5, 0.5), V2(0.5, 0.5))
			hold.Rotation = i * 30
			ray.Parent = hold
			local g = Instance.new("UIGradient")
			g.Rotation = -90
			g.Transparency = NumberSequence.new(0.35, 1)
			g.Parent = ray
		end
		local bs = Motion.scaleOf(burst)
		bs.Scale = 0
		Motion.spring(bs, { Scale = 1 }, 3, 0.6)
		local disc = Felt.patch(root, "Disc", 320, 320, color, { radius = 160, shadow = 10 })
		disc.AnchorPoint = V2(0.5, 0.5)
		disc.Position = off(450, 280)
		disc.ZIndex = 3
		local toy = Page.toy(disc, keep.toy, { skin = id, yaw = 20, pitch = 10, spin = 60 }, 330, 0.5, 0.46)
		local ds = Motion.scaleOf(disc)
		ds.Scale = 0
		Motion.spring(ds, { Scale = 1 }, 3.6, 0.42)
		local band = Felt.box(root, "Band", off(470, 80), off(450, 470), V2(0.5, 0.5))
		band.ZIndex = 6
		Felt.ribbon(band, 470, 80, Felt.Berry)
		Page.words(band, Names.skin(id), 38, 60, 4, 350, 60, { center = true, color = Felt.Cream, fit = true })
		local s2 = Motion.scaleOf(band)
		s2.Scale = 0
		task.delay(0.16, function()
			Motion.spring(s2, { Scale = 1 }, 4, 0.5)
		end)
		Page.words(root, rare .. " cloth", 27, 200, 520, 500, 34, { center = true, color = color })
		if coinsWon > 0 then
			local f = Felt.box(root, "Won", off(170, 44), off(450, 582), V2(0.5, 0.5))
			Page.at(Felt.coin(f, 40), 8, 2, 4)
			local l = Page.words(f, "+0", 32, 56, 0, 120, 44, { color = Felt.Butter })
			Motion.count(l, 0, coinsWon, 0.7, function(n)
				return "+" .. Felt.commas(n)
			end)
			Sfx.play("coin")
		end
		Page.words(root, "Tap to keep it", 23, 200, 608, 500, 30, { center = true, hand = true, color = Felt.Lavender })
		while alive and veil.Parent do
			local dt = RunService.RenderStepped:Wait()
			burst.Rotation += dt * 14
			toy.Rotation = math.sin(os.clock() * 2) * 3
		end
	end)
	local born = os.clock()
	veil.Activated:Connect(function()
		if os.clock() - born < (if boxed then 1.9 else 0.6) or not alive then
			return
		end
		alive = false
		Sfx.play("back")
		Motion.tween(fit, 0.14, { Scale = fit.Scale * 0.8 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Motion.tween(veil, 0.14, { BackgroundTransparency = 1 })
		task.wait(0.14)
		veil:Destroy()
	end)
	if UserInputService.GamepadEnabled and GuiService.SelectedObject then
		GuiService.SelectedObject = veil
	end
end

local GIFTS: { [string]: boolean } =
	{ openCrate = true, buyMerchant = true, buyStore = true, tradeBot = true, tradeAccept = true }
local CHEER: { [string]: string } = {
	startCrate = "Sweet dreams, little present",
	claimWeekly = "All three done. Well played!",
	buyTrophy = "Up on the shelf it goes",
	buyClass = "New trick learned!",
	tradePropose = "Offer sent",
	tradeDecline = "Maybe next time",
}

local asking = false
function ask(action: string, payload: any?)
	if asking then
		return
	end
	asking = true
	task.spawn(function()
		local before = state
		local ok, good, message, after = pcall(function()
			return Net.Request:InvokeServer(action, payload)
		end)
		asking = false
		if not ok then
			Sfx.play("dull")
			say("The house did not hear you. Try again.", false)
			return
		end
		-- the server answers either as a table or as loose values
		if type(good) == "table" then
			message, after = good.message, good.state
			good = good.ok
		end
		if type(after) == "table" then
			Panels.setState(after)
		end
		if action == "getState" then
			return
		end
		if not good then
			Sfx.play("dull")
			local text = if type(message) == "string" and message ~= "" then message else "Not yet"
			say(string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2), false)
			return
		end
		if GIFTS[action] and before and type(after) == "table" then
			for _, s in Config.Skins do
				if (after.profile.skins[s.id] or 0) > (before.profile.skins[s.id] or 0) then
					reveal(s.id, math.max(0, after.profile.coins - before.profile.coins), action == "openCrate")
					return
				end
			end
		end
		if CHEER[action] then
			Sound.unlock()
			say(CHEER[action], true)
		else
			Sfx.play("letter")
		end
	end)
end

-- ---------------------------------------------------------------- open, close, build
local function layout()
	local v = Screen.viewport()
	local k = math.min((v.X - 16) / (W + 40), (v.Y - 10) / TALL, 1.75)
	bookScale.Scale = k
	book.Position = UDim2.new(0.5, 0, 0.5, 12 * k)
end

function Panels.isOpen(): boolean
	return open
end

function Panels.close()
	if not open then
		return
	end
	open = false
	turning += 1
	if frameConn then
		frameConn:Disconnect()
		frameConn = nil
	end
	Sfx.play("back")
	GuiService.SelectedObject = nil
	Motion.stop(book)
	Motion.tween(dim, 0.16, { BackgroundTransparency = 1 })
	Motion.tween(bookScale, 0.16, { Scale = bookScale.Scale * 0.7 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Motion.tween(book, 0.16, { Position = scl(0.5, 1.6), Rotation = 5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.17, function()
		if open then
			return
		end
		gui.Enabled = false
		for _, s in sides do
			if s.content then
				s.content:Destroy()
			end
			s.content = nil
			table.clear(s.frames)
			table.clear(s.ticks)
		end
	end)
end

function Panels.toggle(page: string?)
	local index = current
	for i, c in CHAPTERS do
		if c.id == page then
			index = i
		end
	end
	if open then
		if page and index ~= current then
			turnTo(index)
		else
			Panels.close()
		end
		return
	end
	if not state then
		return
	end
	ensureBuilt()
	open = true
	current = index
	turning += 1
	signature = sign()
	gui.Enabled = true
	leaf.Visible = false
	layout()
	local k, spot = bookScale.Scale, book.Position
	bookScale.Scale = k * 0.55
	book.Position = scl(0.5, 1.3)
	book.Rotation = -7
	Motion.spring(bookScale, { Scale = k }, 4.2, 0.72)
	Motion.spring(book, { Position = spot, Rotation = 0 }, 4.2, 0.72)
	dim.BackgroundTransparency = 1
	Motion.tween(dim, 0.2, { BackgroundTransparency = 0.38 })
	Sfx.play("page")
	mark()
	purse(true)
	draw("right", true)
	task.delay(0.05, function()
		if open and not sides.left.content then
			draw("left", true)
		end
	end)
	if not frameConn then
		frameConn = RunService.RenderStepped:Connect(function()
			if not open then
				return
			end
			local t = os.clock()
			for _, s in sides do
				for _, fn in s.frames do
					fn(t)
				end
			end
		end)
	end
	if UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1 then
		GuiService.SelectedObject = marks[current].button
	end
	ask("getState")
end

function Panels.setState(st: any)
	state = st
	stateAt = os.clock()
	local p = st.profile
	-- the album lies open at your last photo
	local last = tostring(p.lastPhoto or "")
	if last ~= "" and last ~= keep.last and not open then
		keep.last = last
		keep.toy = last
	end
	if not keep.toy then
		keep.toy = "Teapot"
		for _, kind in { "Teapot", "Teddy", "Books", "Chair" } do
			if p.forms[kind] then
				keep.toy = kind
				break
			end
		end
	end
	if not open then
		shownCoins = p.coins
		return
	end
	purse(false)
	local now = sign()
	if now ~= signature and not leaf.Visible then
		signature = now
		draw("left", false)
		draw("right", false)
	end
end

-- Draws every chapter once behind the closed cover, so its cloth is painted before anyone turns to it.
function Panels.warm()
	for i = 1, #CHAPTERS do
		for _, side in { "right", "left" } do
			while open or not state or not Felt.idle() do
				task.wait(0.2)
			end
			local was = current
			current = i
			draw(side, false)
			current = was
			local made = sides[side].content
			task.wait(0.15)
			while not open and not Felt.idle() do
				task.wait(0.1)
			end
			if made and sides[side].content == made and not open then
				made:Destroy()
				sides[side].content = nil
				table.clear(sides[side].frames)
				table.clear(sides[side].ticks)
			end
		end
	end
end

ensureBuilt = function()
	if built then
		return
	end
	built = true
	gui = Screen.layer("Book", 40, true)
	gui.Enabled = false
	local night: any = Instance.new("ImageButton")
	dim = night
	night.Name = "Night"
	night.AutoButtonColor = false
	night.Selectable = false
	night.BackgroundColor3 = Felt.Night
	night.Size = scl(1, 1)
	night.ZIndex = 1
	night.Parent = gui
	night.Activated:Connect(function()
		Panels.close()
	end)

	book = Felt.box(gui, "Book", off(W, H), scl(0.5, 0.5), V2(0.5, 0.5))
	book.ZIndex = 2
	bookScale = Instance.new("UIScale")
	bookScale.Parent = book

	for i, c in CHAPTERS do
		local ink = if c.id == "Wardrobe" then Felt.Cream else Felt.Ink
		local tab = Felt.tab(book, c.name, 160, 92, c.color, ink, function()
			turnTo(i)
		end)
		local b = tab.button
		b.Name = "Mark" .. c.id
		b.AnchorPoint = V2(0.5, 0.5)
		b.Position = off(40 + (i - 1) * 168 + 80, 2)
		b.ZIndex = 1
		tab.label.TextSize = 24
		tab.label.TextXAlignment = Enum.TextXAlignment.Left
		tab.label.Size = off(110, 40)
		tab.label.AnchorPoint = V2(0, 0)
		tab.label.Position = off(50, 4)
		Page.icon(b, c.icon, 28, ink, 29, 24)
		table.insert(marks, { button = b, scale = Motion.scaleOf(b) })
	end

	-- a click on the cover is not a click on the night
	local guard: any = Instance.new("ImageButton")
	guard.Name = "Cover"
	guard.AutoButtonColor = false
	guard.BackgroundTransparency = 1
	guard.Selectable = false
	guard.Size = scl(1, 1)
	guard.ZIndex = 2
	guard.Parent = book
	-- two boards and a spine: one plate this wide would be over the engine's 1024 px picture limit
	for i = 0, 1 do
		local board = Felt.patch(guard, "Board", W / 2 + 14, H, Felt.Plum, { radius = 30, shadow = 14 })
		board.Position = off(i * (W / 2 - 14), 0)
	end
	local spine = Felt.patch(guard, "Spine", 44, H + 10, Felt.Violet, { radius = 12, shadow = 6 })
	Page.at(spine, W / 2 - 22, -5, 2)
	for _, side in { "left", "right" } do
		local p =
			Felt.patch(book, side, PW, PH, Felt.Paper, { look = "plain", radius = 14, shadow = 4, stitch = false })
		p.Position = off(if side == "left" then 22 else W / 2 + 10, 22)
		p.ZIndex = 3
		-- the page curls down toward the spine
		local fold = Instance.new("Frame")
		fold.Name = "Fold"
		fold.BorderSizePixel = 0
		fold.BackgroundColor3 = Felt.Ink
		fold.Size = off(46, PH)
		fold.Position = off(if side == "left" then PW - 46 else 0, 0)
		fold.ZIndex = 1
		fold.Parent = p
		local g = Instance.new("UIGradient")
		g.Transparency = if side == "left" then NumberSequence.new(1, 0.72) else NumberSequence.new(0.72, 1)
		g.Parent = fold
		pages[side] = p
	end
	leaf = Felt.box(book, "Leaf", off(PW, PH))
	leaf.ZIndex = 8
	leaf.Visible = false
	leafCloth = Felt.cloth(leaf, PW, PH, Felt.Paper, { look = "plain", radius = 14, shadow = 4, stitch = false })

	local close = Felt.sewn(book, "Close", 62, Felt.Coral, "x-small", function()
		Panels.close()
	end)
	close.button.AnchorPoint = V2(0.5, 0.5)
	close.button.Position = off(W - 10, 12)
	close.button.ZIndex = 12

	local tag = Felt.patch(book, "Purse", 330, 58, Felt.Violet, { radius = 18, shadow = 6 })
	tag.AnchorPoint = V2(0.5, 0.5)
	tag.Position = off(W / 2, H + 12)
	tag.ZIndex = 12
	Page.at(Felt.coin(tag, 38), 20, 9, 4)
	coins = Page.words(tag, "0", 30, 66, 0, 120, 56, { color = Felt.Butter })
	level = Page.words(tag, "Level 1", 25, 180, 0, 130, 56, { right = true, color = Felt.Cream })

	local caps = Felt.box(book, "Caps", scl(1, 1))
	caps.ZIndex = 12
	for i, key in { "Q", "E" } do
		local cap = Felt.cap(caps, key, 34)
		cap.AnchorPoint = V2(0.5, 0.5)
		cap.Position = off(if i == 1 then 22 else W - 60, -26)
	end
	local function hints()
		caps.Visible = UserInputService.KeyboardEnabled and not Screen.compact()
	end
	hints()
	Screen.onLayout(function()
		hints()
		if open then
			layout()
		end
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, typing: boolean)
		if not open or typing or gui:FindFirstChild("Reveal") then
			return
		end
		local key = input.KeyCode
		local step = 0
		if key == Enum.KeyCode.Q or key == Enum.KeyCode.ButtonL1 or key == Enum.KeyCode.Left then
			step = -1
		elseif key == Enum.KeyCode.E or key == Enum.KeyCode.ButtonR1 or key == Enum.KeyCode.Right then
			step = 1
		end
		if step ~= 0 then
			turnTo((current - 1 + step) % #CHAPTERS + 1)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(1)
			if open then
				for _, s in sides do
					for _, fn in table.clone(s.ticks) do
						fn()
					end
				end
			end
		end
	end)
end

function Panels.mount()
	-- Book UI is built lazily on first Panels.toggle().
end

return Panels
