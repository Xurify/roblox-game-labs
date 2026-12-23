--!strict
-- The lodge: walk the camera to a wall of the hall and hang the page there. One place for everything
-- that is not hunting.
local StarterGui = game:GetService("StarterGui")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Brush = require(script.Parent.Brush)
local Cast = require(Client.Actors.Cast)
local Look = require(Client.World.Look)
local Motion = require(Client.Kit.Motion)
local Pages = require(script.Parent.Pages)
local Screen = require(Client.Kit.Screen)
local Sfx = require(Client.Kit.Sfx)
local State = require(Client.State)
local View = require(Client.View.Camera)

local Menu = { showing = false }
local U, V, O, S = UDim2.new, Vector2.new, UDim2.fromOffset, UDim2.fromScale
local v3 = Vector3.new

Menu.hunt = (nil :: any) :: ({ [string]: any }?) -> ()
Menu.home = (nil :: any) :: () -> ()
Menu.changed = (nil :: any) :: () -> ()

type Tab = { page: string, icon: string, line: string, eye: Vector3, at: Vector3 }
local TABS: { Tab } = {
	{
		page = "Hunt",
		icon = "mask",
		line = "Pick a mask, or wear the beast",
		eye = v3(0, 9, -26),
		at = v3(0, 6.5, -64),
	},
	{
		page = "Trophies",
		icon = "skull",
		line = "What you brought home",
		eye = v3(4, 8, -42),
		at = v3(-22, 7, -42),
	},
	{
		page = "Workshop",
		icon = "hammer",
		line = "Skins cure while you are away",
		eye = v3(4, 8, -30),
		at = v3(24, 5, -36),
	},
	{ page = "Merchant", icon = "sack", line = "New goods every two hours", eye = v3(0, 8, -44), at = v3(19, 5, -58) },
	{ page = "Wardrobe", icon = "flame", line = "Paint, trails and hides", eye = v3(10, 8, -34), at = v3(-4, 6, -64) },
	{ page = "Records", icon = "claw", line = "Your name on the wall", eye = v3(0, 8, -44), at = v3(-17, 6, -62) },
}

local canvas: Frame, under: Frame
local rail: Frame, head: Frame, page: Frame
local title: TextLabel, line: TextLabel, bones: TextLabel
local leave: Brush.Button
local marks: { [string]: { root: ImageButton, back: ImageLabel, icon: ImageLabel, words: TextLabel } } = {}
local current = "Hunt"
local shownBones = -1
local seen = ""
local ticks: { () -> () } = {}
local pageScale: UIScale
local built = false
local tickConn: RBXScriptConnection? = nil
local buildUi: () -> ()

local function signature(p: any): string
	return HttpService:JSONEncode({
		current,
		p.bones,
		p.rank,
		p.preferredSide,
		p.preferredRole,
		p.preferredSpecies,
		p.equipped,
		p.displayed,
		p.benches,
		p.passes,
		p.trophies,
		p.merchantStock,
		p.owned,
		p.weeklyProgress,
		p.events,
		p.accountDay,
		p.progress,
	})
end

local function fit()
	local w, h = canvas.Size.X.Offset, canvas.Size.Y.Offset
	local small = Screen.compact()
	local left = if small then 136 else 168
	local top = if small then 88 else 142
	local k = math.min((w - left - 34) / Pages.Width, (h - top - (if small then 12 else 30)) / Pages.Height)
	k = math.min(k, 1.15)
	pageScale.Scale = k
	local free = h - top - Pages.Height * k
	page.Position = O(left + (w - left - 34 - Pages.Width * k) / 2, top + math.max(0, free * 0.35))
	head.Position = O(left + 8, if small then 6 else 30)
	rail.Position = O(18, if small then 92 else math.max(96, h / 2 - 330))
	for i, t in TABS do
		local m = marks[t.page]
		if m then
			local step = if small then 85 else 112
			m.root.Position = O(0, (i - 1) * step)
			m.root.Size = O(110, step - 6)
		end
	end
end

local function draw(fresh: boolean)
	local p = State.profile
	if not p then
		return
	end
	local sign = signature(p)
	if not fresh and sign == seen then
		return
	end
	seen = sign
	table.clear(ticks)
	page:ClearAllChildren()
	pageScale = Instance.new("UIScale")
	pageScale.Parent = page
	fit()
	if p.bones ~= shownBones then
		if shownBones >= 0 then
			Motion.count(bones, shownBones, p.bones, 0.6)
			Motion.pop(bones, 0.8)
		else
			bones.Text = tostring(p.bones)
		end
		shownBones = p.bones
	end
	for _, t in TABS do
		local m = marks[t.page]
		local on = t.page == current
		Motion.spring(m.back, {
			ImageColor3 = if on then Brush.Blood else Brush.Ink,
			Size = if on then O(98, 98) else O(74, 74),
		}, 5, 0.6)
		m.icon.ImageColor3 = if on then Brush.Bone else Brush.Ash
		m.words.TextColor3 = if on then Brush.Bone else Brush.Ash
		if on and fresh then
			title.Text = t.page
			line.Text = t.line
		end
	end
	Pages.draw(current, page, p, ticks, fresh)
end

local function look()
	for _, t in TABS do
		if t.page == current and State.place == "yard" and Cast.feet.Z < 200 then
			View.hold(CFrame.lookAt(t.eye, t.at))
			return
		end
	end
	View.hold(nil)
end

-- Roblox's closed chat window still swallows clicks in the top left, right where our tabs hang.
local function chat(on: boolean)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, on)
	end)
end

function Menu.open(name: string?)
	if not built then
		buildUi()
	end
	if name then
		current = name
	end
	local was = Menu.showing
	Menu.showing = true
	View.menu = true
	canvas.Visible, under.Visible = true, true
	leave.root.Visible = State.place == "hunt"
	Look.focus(true, 14)
	look()
	draw(true)
	Motion.enter(title, 0.8, 5, 0.6)
	if not tickConn then
		local clock = 0
		tickConn = RunService.Heartbeat:Connect(function(dt: number)
			if not Menu.showing then
				return
			end
			clock += dt
			if clock > 0.2 then
				clock = 0
				for _, fn in ticks do
					fn()
				end
			end
		end)
	end
	if not was then
		State.emit("menu", true)
		chat(false)
		Sfx.play("open")
		local rest, top = rail.Position, head.Position
		rail.Position = rest - O(200, 0)
		head.Position = top - O(0, 160)
		Motion.spring(rail, { Position = rest }, 4, 0.75)
		Motion.spring(head, { Position = top }, 4, 0.8)
		Menu.changed()
	end
end

function Menu.close()
	if not Menu.showing then
		return
	end
	Menu.showing = false
	if tickConn then
		tickConn:Disconnect()
		tickConn = nil
	end
	State.emit("menu", false)
	chat(true)
	Screen.closeChat()
	View.menu = false
	View.hold(nil)
	Look.focus(false)
	canvas.Visible, under.Visible = false, false
	page:ClearAllChildren()
	table.clear(ticks)
	seen = ""
	Menu.changed()
end

buildUi = function()
	if built then
		return
	end
	built = true
	under = Brush.canvas("LodgeWall", 11, true)
	under.Visible = false
	local shade = Brush.box(under, {}, "Shade")
	shade.BackgroundTransparency = 0
	shade.BackgroundColor3 = Color3.fromHex("0C1210")
	local fall = Instance.new("UIGradient")
	fall.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.16),
		NumberSequenceKeypoint.new(0.3, 0.42),
		NumberSequenceKeypoint.new(1, 0.24),
	})
	fall.Rotation = 90
	fall.Parent = shade
	Brush.art(under, "vignette", {}, Color3.fromHex("120A06"), 0.1)
	-- a lantern hangs just out of sight
	Brush.art(under, "glow", { size = O(1300, 900), pos = S(0.62, 0), anchor = V(0.5, 0.5) }, Brush.Amber, 0.8)

	canvas = Brush.canvas("Lodge", 12)
	canvas.Visible = false
	local block = Instance.new("TextButton")
	block.Name = "Wall"
	block.Text = ""
	block.AutoButtonColor = false
	block.BackgroundTransparency = 1
	block.Size = S(1, 1)
	block.ZIndex = 0
	block.Selectable = false
	block.Parent = under

	rail = Brush.box(canvas, { size = O(110, 700), pos = O(18, 90), z = 4 }, "Rail")
	for _, t in TABS do
		local b = Instance.new("ImageButton")
		b.Name = "Tab" .. t.page
		b.BackgroundTransparency = 1
		b.ImageTransparency = 1
		b.Size = O(110, 106)
		b.Parent = rail
		local back = Brush.art(b, "daub", { size = O(74, 74), pos = U(0.5, 0, 0, 38), anchor = V(0.5, 0.5) }, Brush.Ink)
		local icon =
			Brush.art(b, t.icon, { size = O(42, 42), pos = U(0.5, 0, 0, 38), anchor = V(0.5, 0.5), z = 2 }, Brush.Ash)
		local words = Brush.text(
			b,
			t.page,
			{ size = O(130, 32), pos = U(0.5, 0, 0, 72), anchor = V(0.5, 0), z = 3 },
			{ size = 28, face = Brush.Strong, align = "center", color = Brush.Ash, outline = 2 }
		)
		marks[t.page] = { root = b, back = back, icon = icon, words = words }
		Motion.button(b, {
			hover = 1.08,
			down = 0.92,
			onHover = function()
				Sfx.play("hover")
			end,
		})
		b.Activated:Connect(function()
			if current ~= t.page then
				Sfx.play("tap")
				Menu.open(t.page)
			end
		end)
	end

	head = Brush.box(canvas, { size = U(1, -210, 0, 110), pos = O(176, 30), z = 4 }, "Head")
	title = Brush.text(
		head,
		"",
		{ size = O(460, 80), pos = O(0, -8), z = 2 },
		{ size = 76, face = Brush.Heavy, outline = 2 }
	)
	line = Brush.text(
		head,
		"",
		{ size = O(700, 46), pos = O(4, 64), z = 2 },
		{ size = 36, face = Brush.Body, outline = 2 }
	)
	local tag = Brush.art(head, "scrap", { size = O(220, 64), pos = U(1, -178, 0, 4), anchor = V(1, 0) })
	Brush.art(tag, "bone", { size = O(42, 42), pos = O(20, 10), z = 2 }, Brush.Blood)
	bones = Brush.text(
		tag,
		"0",
		{ size = U(1, -92, 1, -6), pos = O(74, 0), z = 2 },
		{ size = 38, face = Brush.Heavy, color = Brush.Ink, align = "center" }
	)
	Brush.button(
		head,
		{ size = O(160, 62), pos = U(1, 0, 0, 5), anchor = V(1, 0) },
		{ text = "Back", kind = "bone", size = 30, key = "Tab" },
		function()
			Menu.close()
		end
	)
	leave = Brush.button(
		head,
		{ size = O(230, 62), pos = U(1, -412, 0, 5), anchor = V(1, 0) },
		{ text = "Leave the hunt", kind = "blood", size = 32 },
		function()
			Menu.close()
			Menu.home()
		end
	)
	leave.root.Visible = false

	page = Brush.box(canvas, { size = O(Pages.Width, Pages.Height), z = 3 }, "Page")
	pageScale = Instance.new("UIScale")
	pageScale.Parent = page
	canvas:GetPropertyChangedSignal("Size"):Connect(fit)
	fit()
end

function Menu.start()
	Pages.hunt = function(body: { [string]: any }?)
		Menu.close()
		Menu.hunt(body)
	end
	Pages.redraw = function()
		if not built then
			return
		end
		seen = ""
		draw(false)
	end
	State.on("profile", function()
		if Menu.showing then
			draw(false)
		end
	end)
end

return Menu
