--!strict
-- The locker room: your athlete on a gold podium, and a torn poster you flip through beside them.
-- Shell, tabs, name plate, prize reveal. The pages themselves live in Menu/Pages.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local MetaRemote = Remotes:WaitForChild("Meta", 10) :: RemoteEvent

local Client = script.Parent
local function part(parent: Instance, name: string): any
	return require(parent:WaitForChild(name, 10) :: ModuleScript) :: any
end
local ClientKit = Client:WaitForChild("Kit", 10)
local Motion = part(ClientKit, "Motion")
local Screen = part(ClientKit, "Screen")
local Paint = part(ClientKit, "Paint")
local Stage = part(ClientKit, "Stage")
local Theme = part(Client, "Theme")
local Sound = part(Client, "Sound")
local Cam = part(Client, "Cam")
local Fx = part(Client, "Fx")
local MenuArt = part(Client, "MenuArt")
local Locker = part(Client:WaitForChild("World", 10), "Locker")
local MenuFolder = Client:WaitForChild("Menu", 10)
local Pages = part(MenuFolder, "Pages")
local K = part(MenuFolder, "Kit")

local V2 = Vector2.new
local UO = UDim2.fromOffset
local WHITE = Color3.new(1, 1, 1)

local Menus = { open = false }

local TABS = {
	{ id = "locker", label = "LOCKER", icon = "shirt", color = Theme.coral },
	{ id = "shop", label = "SHOP", icon = "building-store", color = Theme.gold },
	{ id = "boxes", label = "VAULT", icon = "gift-box", color = Theme.violet },
	{ id = "quests", label = "GOALS", icon = "calendar-star", color = Theme.teal },
	{ id = "crew", label = "CREW", icon = "flag", color = Theme.coral },
	{ id = "trade", label = "TRADE", icon = "two-people", color = Theme.teal },
}

local layer: ScreenGui
local root: Frame
local poster: ImageLabel
local body: ScrollingFrame
local fade: Frame
local headBrush: ImageLabel
local headText: TextLabel
local sparksText: TextLabel
local levelText: TextLabel
local nextText: TextLabel
local setXp: (number) -> ()
local plate: Frame
-- Free width left of the poster, in design pixels. On a phone it is less than the plate wants.
local room = 600
-- A phone gets thumb-sized tabs over the page and one bar under it for the picked item.
local phone = false
local tall = 860
local PHONE_TOP, PHONE_BAR = 110, 122

-- Text that shrinks to its box instead of running under the poster.
local function shrink(label: TextLabel, most: number)
	label.TextTruncate = Enum.TextTruncate.None
	label.TextScaled = true
	Theme.make("UITextSizeConstraint", { MaxTextSize = most, MinTextSize = 18, Parent = label })
end
local tabs: { [string]: { button: ImageButton, x: number, y: number, dot: ImageLabel, icon: GuiObject? } } = {}

local tab = "locker"
local snap: any = nil
local snapAt = 0
local built = ""
local ticks: { () -> () } = {}
local cards: { [string]: any } = {}
local picked: any = nil
local pickedKey = ""
local shownSparks = 0
local wearNext = ""
local builtUi = false
local built3d = false
local tickThread: thread? = nil
local buildUi: () -> ()

local function send(cmd: string, data: any?)
	MetaRemote:FireServer(cmd, data or {})
end

local function now(): number
	return snap.serverNow + (os.clock() - snapAt)
end

local toggle: (string?) -> ()

-- What the athlete on the podium shows: what you wear, with the picked card laid over it.
local function dress()
	if not snap then
		return
	end
	local want = table.clone(snap.equipped)
	if picked and picked.kind ~= "perk" then
		want[picked.kind] = picked.id
	end
	local outfit = MenuArt.find(want.outfit)
	local skin = MenuArt.find(want.skin)
	local trail = if picked and picked.kind == "trail" then MenuArt.find(picked.id) else nil
	Locker.outfit = if outfit then MenuArt.rgb(outfit.color) else nil
	Locker.skin = if skin then MenuArt.rgb(skin.color) else nil
	Locker.trail = if trail then MenuArt.rgb(trail.color) else nil
	Locker.banner(function(gui)
		local crew: any = nil
		for _, c in snap.crews do
			if c.id == snap.crew then
				crew = c
			end
		end
		local flag = MenuArt.find(want.banner)
		if crew and not (picked and picked.kind == "banner") then
			MenuArt.crest(
				gui,
				crew.pattern,
				MenuArt.rgb(crew.c1),
				MenuArt.rgb(crew.c2),
				UDim2.fromScale(1, 1),
				UDim2.fromScale(0.5, 0.5),
				crew.tag
			)
		elseif flag then
			local p, a, b = MenuArt.bannerOf(flag)
			MenuArt.crest(gui, p, a, b, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5))
		else
			MenuArt.crest(gui, "star", Theme.coral, Theme.paper, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5))
		end
	end)
end

local NOTE = {
	skin = "Every ball you throw wears this.",
	outfit = "Your kit on every rooftop.",
	banner = "Flies from your back all match.",
	trail = "Burns behind every throw.",
}

local act: () -> () = function() end

-- The big name and the one button, bottom left on the locker-room floor.
-- Where the page rests. On a phone it leaves the bar free only when there is something to buy or wear.
local function rest(): UDim2
	return UDim2.new(1, if phone then -16 else -30, 0, if phone then PHONE_TOP else 112)
end
local function sheet()
	if phone then
		local bar = if tab == "locker" or tab == "shop" then PHONE_BAR else 12
		poster.Size = UO(930, tall - PHONE_TOP - bar)
	else
		poster.Size = UO(930, tall - 134)
	end
end

local function nameplate()
	plate:ClearAllChildren()
	act = function() end
	local it = picked
	if not it or not snap or (tab ~= "locker" and tab ~= "shop") then
		return
	end
	local owned = it.free or snap.owned[it.id] == true
	local locked = not owned and it.level ~= nil
	if it.kind == "perk" then
		locked = it.level > snap.level
		owned = not locked
	end
	local worn = (snap.equipped[it.kind] or (if it.kind == "perk" then "none" else "")) == it.id
	-- on a phone the words sit left and the buttons right, on one line
	local words = if phone then math.max(260, plate.Size.X.Offset - 530) else room
	local name = K.text(plate, "big", string.upper(Pages.short(it.name)), 56, Theme.paper, 0, 0, words, 66)
	shrink(name, 56)
	Theme.stroke(name, Theme.ink, 6, true)
	local note = K.text(
		plate,
		"bold",
		it.note or NOTE[it.kind] or "",
		if phone then 24 else 20,
		Theme.paper,
		2,
		66,
		if phone then words else math.min(room, 470),
		if phone then 34 else 56
	)
	note.TextWrapped = true
	shrink(note, if phone then 24 else 22)
	note.TextYAlignment = Enum.TextYAlignment.Top
	Theme.stroke(note, Theme.ink, 3, true)
	local text, color, icon, dead = "", Theme.coral, nil :: string?, false
	if locked then
		text, color, icon, dead = `REACH LEVEL {it.level}`, Theme.paperDark, "lock-closed", true
	elseif owned and worn then
		text, color, icon, dead = if it.kind == "perk" then "IN USE" else "WEARING IT", Theme.teal, "check-large", false
	elseif owned then
		text, color, icon = if it.kind == "perk" then "USE THIS" else "PUT IT ON", Theme.coral, nil
		act = function()
			send("equip", { slot = it.kind, id = it.id })
			Sound.play("stamp")
			Locker.spin()
		end
	elseif snap.sparks >= it.price then
		text, color, icon = `GET IT  {K.comma(it.price)}`, Theme.gold, "star"
		act = function()
			wearNext = it.id
			send("buy", { id = it.id, merchant = it.deal == true })
		end
	else
		text, color, icon, dead =
			`{K.comma(it.price - snap.sparks)} {if phone then "" else "MORE "}TO GO`, Theme.paperDark, "star", true
	end
	local right = plate.Size.X.Offset
	local big = K.button(
		plate,
		text,
		color,
		if phone then right - 350 else 0,
		if phone then 0 else 126,
		if phone then 350 else math.min(room, 340),
		if phone then 100 else 76,
		function()
			act()
		end,
		icon,
		28,
		dead
	)
	big.Name = "Primary"
	local label = big:FindFirstChild("Label")
	if label and label:IsA("TextLabel") then
		shrink(label, if phone then 21 else 28)
	end
	if not owned and not locked and it.robux then
		local cash = K.button(
			plate,
			`R$ {it.robux}`,
			Theme.ink,
			if phone then right - 510 else 354,
			if phone then 0 else 134,
			if phone then 146 else 120,
			if phone then 100 else 60,
			function()
				wearNext = it.id
				send("buyRobux", { id = it.id })
			end,
			nil,
			if phone then 28 else 22
		)
		cash.Name = "Robux"
	end
end

local function pick(it: any)
	local key = it.key or (it.kind .. it.id)
	if key == pickedKey and picked then
		act()
		return
	end
	local old = cards[pickedKey]
	if old then
		old.select(false)
	end
	local first = pickedKey == ""
	picked = it
	pickedKey = key
	if cards[key] then
		cards[key].select(true)
	end
	if not first then
		Locker.spin()
		Sound.play("whiff", { vol = 0.5, pitch = 1.2 })
	end
	dress()
	nameplate()
	Motion.enter(plate, 0.9, 6, 0.6)
end

local function rebuild(entrance: boolean)
	if not snap then
		return
	end
	built = Pages.signature(tab, snap)
	table.clear(ticks)
	cards = {}
	local keep = body.CanvasPosition
	body:ClearAllChildren()
	-- room for tilted cards and stickers, which would be cut by the scrolling edge
	Theme.make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingTop = UDim.new(0, 6), Parent = body })
	local again = picked
	local h = Pages[tab]({
		body = body,
		snap = snap,
		cards = cards,
		picked = pickedKey,
		now = now,
		tick = function(fn: () -> ())
			table.insert(ticks, fn)
			fn()
		end,
		send = send,
		pick = pick,
		go = function(id: string)
			toggle(id)
		end,
		refresh = function()
			picked = nil
			pickedKey = ""
			rebuild(true)
		end,
	})
	body.CanvasSize = UO(0, h)
	body.CanvasPosition = if entrance then Vector2.zero else keep
	if again and cards[pickedKey] then
		cards[pickedKey].select(true)
	end
	nameplate()
	dress()
	if entrance then
		local items: { any } = {}
		for _, o in body:GetChildren() do
			if o:IsA("GuiObject") then
				table.insert(items, o)
			end
		end
		table.sort(items, function(a: any, b: any)
			return a.Position.Y.Offset * 4 + a.Position.X.Offset < b.Position.Y.Offset * 4 + b.Position.X.Offset
		end)
		Motion.stagger(items, 0.018, function(o: GuiObject)
			Motion.enter(o, 0.8, 6, 0.62)
		end)
	end
	if UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1 then
		GuiService.SelectedObject = body:FindFirstChildWhichIsA("GuiButton", true)
	end
end

local function header()
	local t: any = TABS[1]
	for _, x in TABS do
		local b = tabs[x.id]
		local on = x.id == tab
		if on then
			t = x
		end
		Paint.apply(b.button, Theme.slant(if on then x.color else Theme.paper))
		local dark = not on or x.color == Theme.gold
		local label = b.button:FindFirstChild("Label") :: TextLabel?
		if label then
			label.TextColor3 = if dark then Theme.ink else Theme.paper
		end
		b.button.ZIndex = if on then 6 else 4
		Motion.spring(
			b.button,
			{ Position = UO(b.x, if on then b.y - 6 else b.y), Rotation = if on then -3 else 0 },
			5,
			0.55
		)
	end
	Paint.apply(headBrush, Theme.brush(t.color, 9))
	headText.Text = t.label
	sheet()
	headBrush.Size = UO(120, 92)
	Motion.spring(headBrush, { Size = UO(110 + #t.label * 42, 92) }, 4, 0.6)
	Motion.enter(headText, 1.5, 5, 0.5)
end

local function badges()
	if not snap then
		return
	end
	local ready = 0
	for _, b in snap.boxes do
		if b.readyAt <= now() then
			ready += 1
		end
	end
	tabs.boxes.dot.Visible = ready > 0
	tabs.quests.dot.Visible = not snap.weekly.claimed and snap.weekly.catches >= snap.weekly.goal
	tabs.trade.dot.Visible = snap.trade ~= nil
end

local function fill(first: boolean)
	levelText.Text = tostring(snap.level)
	setXp(snap.levelInto / math.max(1, snap.levelNeed))
	nextText.Text = if snap.nextUnlock then `Next: {snap.nextUnlock.name}` else "Every unlock earned"
	if first then
		sparksText.Text = K.comma(snap.sparks)
	elseif snap.sparks ~= shownSparks then
		Motion.count(sparksText, shownSparks, snap.sparks, 0.6, K.comma)
		Motion.pop(sparksText, 0.25)
		Sound.play(if snap.sparks > shownSparks then "coin" else "tick")
	end
	shownSparks = snap.sparks
	badges()
end

local note: ImageLabel? = nil
function Menus.toast(d: any)
	if not builtUi then
		return
	end
	if note then
		note:Destroy()
	end
	local text = tostring(d.text)
	local tone = if d.tone == "good" then Theme.teal elseif d.tone == "bad" then Theme.coral else Theme.ink
	local p = Theme.panel(root, Theme.slant(tone), UO(math.min(640, 70 + #text * 13), 60), UDim2.new(1, -495, 1, 80))
	p.AnchorPoint = V2(0.5, 1)
	p.ZIndex = 30
	local t = Theme.text(
		p,
		"big",
		text,
		22,
		Theme.paper,
		{ Size = UDim2.new(1, -30, 1, -4), Position = UO(15, 0), TextTruncate = Enum.TextTruncate.AtEnd }
	)
	Theme.stroke(t, Theme.ink, 2, true)
	note = p
	Motion.spring(p, { Position = UDim2.new(1, -495, 1, if phone then -PHONE_BAR else -34) }, 5, 0.6)
	if d.tone == "bad" then
		Sound.play("uiNo")
	end
	task.delay(2.4, function()
		if note == p then
			note = nil
			Motion.tween(p, 0.2, { Position = UDim2.new(1, -495, 1, 80) })
			task.wait(0.25)
			p:Destroy()
		end
	end)
end

-- Prize reveal: the box rattles, bursts, and the loot lands as stickers.
local function sticker(
	parent: Instance,
	x: number,
	color: Color3,
	title: string,
	sub: string,
	draw: (Frame) -> ()
): ImageLabel
	local s = Theme.panel(parent, Theme.card(Theme.paper), UO(280, 320), UDim2.new(0.5, x, 0.5, 20))
	s.AnchorPoint = V2(0.5, 0.5)
	local art = Theme.make("Frame", {
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Position = UO(14, 14),
		Size = UO(252, 208),
		Parent = s,
	})
	Theme.make("UICorner", { CornerRadius = UDim.new(0, 6), Parent = art })
	draw(art)
	K.text(s, "big", title, 30, Theme.ink, 10, 230, 260, 40, "Center")
	K.text(s, "body", sub, 20, Theme.inkSoft, 10, 270, 260, 28, "Center")
	return s
end

function Menus.loot(d: any)
	local gui = Screen.layer("Prize", 40)
	local veil = Theme.make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Modal = true,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.ink,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = gui,
	})
	Motion.tween(veil, 0.2, { BackgroundTransparency = 0.16 })
	local center = Theme.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = V2(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UO(1200, 760),
		Parent = gui,
	})
	Screen.autoScale(center, 0.55)
	local tone = ({ common = Theme.teal, rare = Theme.violet, epic = Theme.coral })[d.tier] or Theme.teal
	local rays = MenuArt.burst(center, tone, UO(1250, 1250))
	local crateHold = Theme.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = V2(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UO(480, 400),
		Parent = center,
	})
	local crate = MenuArt.crate(d.tier)
	if crate then
		Stage.show(crateHold, crate, { yaw = 26, pitch = 16, zoom = 1.2 })
	end
	Motion.enter(crateHold, 0.4, 4, 0.5)
	local done = false
	local spin = RunService.RenderStepped:Connect(function(dt)
		rays.Rotation += dt * 14
	end)
	gui.Destroying:Connect(function()
		spin:Disconnect()
	end)
	Sound.riser(0.6, 0.5)
	for i = 1, 7 do
		task.wait(0.11 - i * 0.006)
		crateHold.Rotation = (if i % 2 == 0 then 1 else -1) * (3 + i * 1.4)
		Sound.play("tick", { pitch = 0.8 + i * 0.09 })
	end
	crateHold:Destroy()
	Sound.play("confetti")
	Sound.reveal()
	Sound.play("roar", { vol = 0.6 })
	local flash = Theme.make(
		"Frame",
		{ Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = gui }
	)
	Motion.tween(flash, 0.35, { BackgroundTransparency = 1 })
	local head = Theme.text(
		center,
		"big",
		if d.mutation then "RARE BALL!" elseif d.item then "NEW LOOK!" else "SPARKS!",
		92,
		Theme.paper,
		{
			AnchorPoint = V2(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.14),
			Size = UO(1000, 120),
			Rotation = -4,
		}
	)
	Theme.stroke(head, Theme.ink, 8, true)
	Motion.enter(head, 2, 5, 0.5)
	local loot: { (number) -> ImageLabel } = {}
	table.insert(loot, function(x)
		return sticker(center, x, Theme.gold, "+" .. K.comma(d.sparks or 0), "Sparks", function(art)
			MenuArt.sprite(art, "dots", Theme.coral, UO(190, 170), UDim2.fromScale(0.6, 0.58), 0.5)
			local st = MenuArt.sprite(art, "star", Theme.paper, UO(170, 170), UDim2.fromScale(0.5, 0.5))
			st.Rotation = 12
		end)
	end)
	local it = MenuArt.find(d.item)
	if it then
		table.insert(loot, function(x)
			return sticker(center, x, Theme.teal, Pages.short(it.name), "Yours for good", function(art)
				MenuArt.item(art, it, 50)
			end)
		end)
	end
	local m = MenuArt.mutation(d.mutation)
	if m then
		local c = MenuArt.rgb(m.color)
		table.insert(loot, function(x)
			return sticker(center, x, c:Lerp(Theme.ink, 0.5), m.name, "On your shelf now", function(art)
				MenuArt.sprite(art, "dots", c, UO(190, 170), UDim2.fromScale(0.6, 0.58), 0.3)
				MenuArt.ball(art, d.ball or "standard", d.mutation, 60)
			end)
		end)
	end
	for i, make in loot do
		local s = make((i - (#loot + 1) / 2) * 310)
		s.Rotation = ({ -4, 3, -2 })[i] or 0
		Motion.enter(s, 1.8, 5, 0.52)
		Sound.play("stamp")
		task.wait(0.22)
	end
	local ok = K.button(center, "NICE!", Theme.coral, 470, 640, 260, 80, nil, nil, 34)
	Motion.enter(ok, 0.5, 5, 0.55)
	local function close()
		if not done then
			done = true
			gui:Destroy()
		end
	end
	ok.Activated:Connect(close)
	veil.Activated:Connect(close)
	if UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1 then
		GuiService.SelectedObject = ok
	end
end

function Menus.close()
	if not Menus.open then
		return
	end
	Menus.open = false
	if tickThread then
		task.cancel(tickThread)
		tickThread = nil
	end
	Sound.play("page", { pitch = 0.9 })
	GuiService.SelectedObject = nil
	if builtUi then
		layer.Enabled = false
	end
	Locker.show(false)
	picked = nil
	pickedKey = ""
	if Cam.owner == "menu" then
		Cam.owner = "play"
	end
end

function toggle(id: string?)
	local want = id or (if Menus.open then nil else tab)
	if want == nil or (Menus.open and want == tab) then
		Menus.close()
		return
	end
	if not Menus.open and Cam.owner ~= "play" then
		return
	end
	if not builtUi then
		buildUi()
	end
	if not tabs[want] then
		want = "locker"
	end
	local fresh = not Menus.open
	tab = want :: string
	picked = nil
	pickedKey = ""
	Sound.play("page")
	if fresh then
		Menus.open = true
		if not built3d then
			built3d = true
			Locker.build(Fx.me)
		end
		layer.Enabled = true
		Cam.owner = "menu"
		Locker.show(true)
		send("sync")
		poster.Position = UDim2.new(1, 900, 0, rest().Y.Offset)
		poster.Rotation = 8
		Motion.spring(poster, { Position = rest(), Rotation = 0 }, 4.2, 0.72)
		if not tickThread then
			tickThread = task.spawn(function()
				while Menus.open do
					task.wait(0.25)
					if Menus.open and snap then
						for _, fn in table.clone(ticks) do
							fn()
						end
						badges()
					end
				end
				tickThread = nil
			end)
		end
	else
		Motion.impulse(poster, "Rotation", 26)
	end
	header()
	if snap then
		fill(fresh)
		rebuild(true)
	end
end
Menus.toggle = toggle

function Menus.onMeta(s: any)
	snap = s
	snapAt = os.clock()
	if wearNext ~= "" and s.owned[wearNext] then
		local it = MenuArt.find(wearNext)
		wearNext = ""
		if it then
			send("equip", { slot = it.kind, id = it.id })
			Sound.play("confetti")
			Locker.spin()
		end
	end
	if not Menus.open then
		return
	end
	fill(false)
	if Pages.signature(tab, s) ~= built then
		rebuild(false)
	else
		nameplate()
	end
end

buildUi = function()
	if builtUi then
		return
	end
	builtUi = true
	layer = Screen.layer("Locker", 20)
	layer.Enabled = false
	root = Theme.make("Frame", { Name = "Root", BackgroundTransparency = 1, Parent = layer })
	local scale = Theme.make("UIScale", { Parent = root })

	-- your level and Sparks
	local id = Theme.make(
		"Frame",
		{ Name = "Id", BackgroundTransparency = 1, Position = UO(28, 78), Size = UO(420, 170), Parent = root }
	)
	local star = MenuArt.sprite(id, "star", Theme.gold, UO(124, 124), UO(58, 54))
	star.Rotation = -8
	levelText = Theme.text(
		id,
		"big",
		"1",
		44,
		Theme.ink,
		{ AnchorPoint = V2(0.5, 0.5), Position = UO(58, 54), Size = UO(100, 60) }
	)
	local lv = K.text(id, "big", "LEVEL", 26, Theme.paper, 128, 6, 200, 34)
	Theme.stroke(lv, Theme.ink, 4, true)
	local fillXp, xp, track = nil :: ((number) -> ())?, 0, nil :: Instance?
	local function bar(w: number)
		if track then
			track:Destroy()
		end
		fillXp = K.bar(id, 128, 42, w, 26, Theme.gold, xp)
		local kids = id:GetChildren()
		track = kids[#kids]
	end
	setXp = function(v)
		xp = v
		if fillXp then
			fillXp(v)
		end
	end
	nextText = K.text(id, "bold", "", 24, Theme.paper, 130, 72, 420, 34)
	nextText.TextWrapped = true
	shrink(nextText, 24)
	Theme.stroke(nextText, Theme.ink, 3, true)
	local purse = Theme.panel(id, Theme.slant(Theme.ink), UO(190, 56), UO(0, 116))
	local coin = Theme.icon(purse, "star", 28, Theme.gold)
	coin.AnchorPoint = V2(0.5, 0.5)
	coin.Position = UDim2.new(0, 32, 0.5, -2)
	sparksText = K.text(purse, "big", "0", 28, Theme.paper, 56, 0, 130, 52)

	plate = Theme.make("Frame", {
		Name = "Plate",
		BackgroundTransparency = 1,
		AnchorPoint = V2(0, 1),
		Position = UDim2.new(0, 36, 1, -26),
		Size = UO(600, 204),
		Parent = root,
	})

	poster = Theme.panel(root, Theme.poster(Theme.paper, 12), UO(930, 700), UDim2.new(1, -30, 0, 112))
	poster.Name = "Poster"
	poster.AnchorPoint = V2(1, 0)
	poster.ZIndex = 5
	headBrush = Theme.panel(poster, Theme.brush(Theme.coral, 9), UO(330, 92), UO(14, 4))
	headBrush.Rotation = -4
	headText = Theme.text(headBrush, "big", "LOCKER", 58, Theme.paper, { Size = UDim2.fromScale(1, 1) })
	Theme.stroke(headText, Theme.ink, 5, true)
	body = Theme.make("ScrollingFrame", {
		Name = "Body",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UO(20, 100),
		Size = UDim2.new(1, -36, 1, -132),
		ScrollBarThickness = 14,
		ScrollBarImageColor3 = Theme.coral,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		Selectable = false,
		Parent = poster,
	})

	-- more below: the paper fades out and an arrow says so
	fade = Theme.make("Frame", {
		Name = "Fade",
		AnchorPoint = V2(0, 1),
		Position = UDim2.new(0, 14, 1, -14),
		Size = UDim2.new(1, -50, 0, 120),
		BackgroundColor3 = Theme.paperDark,
		BorderSizePixel = 0,
		ZIndex = 20,
		Active = false,
		Parent = poster,
	})
	Theme.make("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.6, 0.12),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Parent = fade,
	})
	local more = Theme.panel(fade, Theme.slant(Theme.ink), UO(150, 46), UDim2.new(0.5, 0, 1, -8))
	more.AnchorPoint = V2(0.5, 1)
	more.ZIndex = 21
	Theme.text(more, "big", "MORE", 24, Theme.gold, { Size = UDim2.new(1, 0, 1, -4), ZIndex = 22 })
	local function below()
		local left = body.AbsoluteCanvasSize.Y - body.AbsoluteWindowSize.Y - body.CanvasPosition.Y
		fade.Visible = left > 24
	end
	for _, prop in { "CanvasPosition", "AbsoluteCanvasSize", "AbsoluteWindowSize" } do
		body:GetPropertyChangedSignal(prop):Connect(below)
	end
	below()

	local strip = Theme.make("Frame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		AnchorPoint = V2(1, 0),
		Position = UDim2.new(1, -30, 0, 0),
		Size = UO(940, 130),
		ZIndex = 4,
		Parent = root,
	})
	for i, t in TABS do
		local x = (i - 1) * 144 + 2
		local b = Theme.button(strip, {
			name = "Tab_" .. t.id,
			text = t.label,
			icon = t.icon,
			color = Theme.paper,
			textColor = Theme.ink,
			size = UO(142, 58),
			position = UO(x, 68),
			textSize = 19,
		}, function()
			if t.id ~= tab then
				toggle(t.id)
			end
		end)
		local glyph: GuiObject? = nil
		for _, c in b:GetChildren() do
			if c:IsA("GuiObject") and c.Name ~= "Label" then
				glyph = c
			end
		end
		local label = b:FindFirstChild("Label") :: TextLabel
		label.TextTruncate = Enum.TextTruncate.None
		label.Size = UDim2.new(1, -58, 1, -4)
		label.Position = UO(44, 0)
		local dot = MenuArt.sprite(b, "star", Theme.coral, UO(40, 40), UDim2.new(1, -8, 0, 4))
		dot.ZIndex = 8
		dot.Visible = false
		Theme.text(dot, "big", "!", 20, Theme.paper, { Size = UDim2.fromScale(1, 1), ZIndex = 9 })
		tabs[t.id] = { button = b, x = x, y = 68, dot = dot, icon = glyph }
	end
	local shut = Theme.button(strip, {
		name = "Close",
		icon = "x-small",
		color = Theme.ink,
		size = UO(62, 58),
		position = UO(872, 66),
		textSize = 26,
	}, function()
		Menus.close()
	end)

	local function tabbing()
		for i, t in TABS do
			local b = tabs[t.id]
			b.x, b.y = if phone then 214 + (i - 1) * 104 else (i - 1) * 144 + 2, if phone then 6 else 68
			b.button.Size = if phone then UO(102, 100) else UO(142, 58)
			b.button.Position = UO(b.x, if t.id == tab then b.y - 6 else b.y)
			local label = b.button:FindFirstChild("Label") :: TextLabel
			label.Size = if phone then UDim2.new(1, -6, 0, 34) else UDim2.new(1, -58, 1, -4)
			label.Position = if phone then UO(3, 56) else UO(44, 0)
			label.TextXAlignment = if phone then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
			if b.icon then
				b.icon.Position = if phone then UDim2.new(0.5, 0, 0, 36) else UDim2.new(0, 34, 0.5, 0)
			end
		end
		shut.Size = if phone then UO(100, 100) else UO(62, 58)
		shut.Position = if phone then UO(840, 6) else UO(872, 66)
		strip.Position = UDim2.new(1, if phone then -16 else -30, 0, 0)
	end

	Screen.onLayout(function()
		local v = Screen.viewport()
		local k = if Screen.compact() then v.Y / 640 else v.Y / 860
		local w, h = v.X / k, v.Y / k
		scale.Scale = k
		root.Size = UO(w, h)
		phone, tall = Screen.compact(), h
		tabbing()
		sheet()
		poster.Position = rest()
		room = math.clamp(w - 930 - 30 - 36 - 14, 180, 600)
		lv.Visible, nextText.Visible = not phone, not phone
		bar(if phone then 0 else math.min(room - 122, 220))
		id.Position = if phone then UO(4, 104) else UO(28, 78)
		purse.Size = UO(if phone then 164 else 190, 56)
		plate.Size = if phone then UO(w - 60, 106) else UO(600, 204)
		plate.Position = if phone then UDim2.new(0, 36, 1, -8) else UDim2.new(0, 36, 1, -26)
		-- beside the star when there is room, under the purse when the poster sits close
		nextText.Position = if room < 420 then UO(4, 178) else UO(130, 72)
		nextText.Size = UO(math.min(room, 420), if room < 420 then 60 else 34)
		nameplate()
	end)
end

function Menus.init(_: any)
	UserInputService.InputBegan:Connect(function(io, eaten)
		if UserInputService:GetFocusedTextBox() then
			return
		end
		local key = io.KeyCode
		if key == Enum.KeyCode.M or key == Enum.KeyCode.DPadUp then
			if not (eaten and key == Enum.KeyCode.DPadUp) then
				toggle(nil)
			end
		elseif Menus.open then
			if key == Enum.KeyCode.ButtonB or key == Enum.KeyCode.Backspace then
				Menus.close()
			elseif
				key == Enum.KeyCode.ButtonL1
				or key == Enum.KeyCode.Q
				or key == Enum.KeyCode.ButtonR1
				or key == Enum.KeyCode.E
			then
				local step = if key == Enum.KeyCode.ButtonL1 or key == Enum.KeyCode.Q then -1 else 1
				for i, t in TABS do
					if t.id == tab then
						toggle(TABS[(i - 1 + step) % #TABS + 1].id)
						break
					end
				end
			end
		end
	end)
end

return Menus
