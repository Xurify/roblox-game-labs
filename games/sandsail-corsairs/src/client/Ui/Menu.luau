--!strict
-- Menu: the log book. One comic page of doors; every other screen is a page behind one of them.
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Screen = require(Client.Kit.Screen)
local Sfx = require(Client.Kit.Sfx)
local Theme = require(Client.Theme)
local Page = require(script.Parent.Page)
local Port = require(Client.Look.Port)
local Walkers = require(Client.Look.Walkers)

local Screens = script.Parent.Screens
local screens: { [string]: Page.Screen } = {
	log = require(Screens.Log),
	sail = require(Screens.Charts),
	upgrades = require(Screens.Shipyard),
	merchant = require(Screens.Merchant),
	trading = require(Screens.Trading),
	refinery = require(Screens.Refinery),
	bounty = require(Screens.Bounty),
	crew = require(Screens.Crew),
	shop = require(Screens.Wardrobe),
}

local Menu = {}
Menu.current = nil :: string?
Menu.onOpen = nil :: ((string?) -> ())?
local C = Theme.C

local canvas: Frame
local dim: Frame
local page: Frame? = nil
local body: Frame? = nil
local live: ((any) -> ())? = nil
local sig = ""
local latest: any = nil
local coins: { [string]: TextLabel } = {}
local came: string? = nil
local send: (string, any?) -> ()

local W, H = 1360, 716

local ctx: Page.Ctx = {
	send = function(a: string, p: any?)
		send(a, p)
	end,
	open = function(name: string)
		Menu.open(name)
	end,
	close = function()
		Menu.close()
	end,
	walker = function(): Instance?
		return Walkers.picture()
	end,
	art = function(name: string): Instance?
		return Port.templates[name]
	end,
	fresh = true,
}

function Menu.create(parent: Frame, fire: (string, any?) -> ())
	canvas = parent
	send = fire
	dim = Theme.frame(canvas, {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.plumDeep,
		BackgroundTransparency = 1,
		Visible = false,
		Active = true,
		ZIndex = 1,
	})
	Theme.tone(dim, C.ink, 0.45, {
		Size = UDim2.fromScale(1, 0.75),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
	})
end

-- A page is drawn once at full size, then shrunk to fit a phone or a small window. When there is no room to
-- spare it slides up under the top edge and its title steps aside for Roblox's own buttons.
local fit = 1
local rest = 34
local titleX = -16
local function measure()
	local s = 1
	local own = canvas:FindFirstChildOfClass("UIScale")
	if own then
		s = own.Scale
	end
	local room = Vector2.new(canvas.AbsoluteSize.X, canvas.AbsoluteSize.Y) / s
	fit, rest, titleX = 1, 34, -16
	if room.X < 10 then
		return
	end
	local k = math.min(1, room.X / (W + 40), room.Y / (H + 46))
	if k < 1 then
		fit = k
		rest = (36 + H / 2) * k - room.Y / 2
		local bar = Screen.topbar()
		local left = canvas.AbsolutePosition.X + (room.X - W * k) / 2 * s
		if rest + room.Y / 2 < bar.h / s + H / 2 * k then
			titleX = math.max(-16, (bar.x - left) / (s * k) + 6)
		end
	end
end

local function fill(name: string)
	local b = body
	if not b then
		return
	end
	b:ClearAllChildren()
	live = screens[name].build(b, latest, ctx)
	sig = screens[name].sig(latest)
end

local function coin(parent: Instance, icon: string, x: number)
	Theme.icon(parent, icon, 38, { Position = UDim2.fromOffset(x, 12), ZIndex = 5 })
	coins[icon] = Theme.text(parent, "0", 27, C.ink, {
		FontFace = Theme.Display,
		Position = UDim2.fromOffset(x + 44, 12),
		Size = UDim2.fromOffset(90, 38),
		ZIndex = 5,
	})
end

local function money()
	coins.scrap.Text = Theme.number(latest.scrap or 0)
	coins.core.Text = Theme.number(latest.cores or 0)
	coins.glass.Text = Theme.number(latest.rawGlass or 0)
end

function Menu.open(name: string)
	local s = screens[name]
	if not s or not latest then
		return
	end
	local was = Menu.current
	if was == name then
		return
	end
	came = if was then "log" else came
	if was == nil then
		came = nil
	end
	if name == "log" then
		came = nil
	end
	Menu.current = name
	if page then
		page:Destroy()
	end
	dim.Visible = true
	Motion.tween(dim, 0.18, { BackgroundTransparency = 0.35 })
	measure()
	local p = Theme.frame(canvas, {
		Name = "Page_" .. name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, rest),
		Size = UDim2.fromOffset(W, H),
		ZIndex = 5,
	})
	page = p
	if fit < 1 then
		local shrink = Instance.new("UIScale")
		shrink.Scale = fit
		shrink.Parent = p
	end
	Theme.panel(p, "block", C.ink, { Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(12, 12), ZIndex = 0 })
	Theme.panel(p, "box1", C.cream, { Name = "Paper", Size = UDim2.fromScale(1, 1), Active = true })
	-- title
	local tw = Theme.width(s.title, 48, Theme.Display) + (if came then 128 else 70)
	local head = Theme.panel(p, "card2", s.color, {
		Name = "Head",
		Size = UDim2.fromOffset(tw, 82),
		Position = UDim2.fromOffset(titleX, -34),
		Rotation = -1.6,
		ZIndex = 12,
	})
	if came then
		local back = Theme.button(head, {
			plate = "disc",
			color = C.cream,
			size = UDim2.fromOffset(62, 62),
			sound = "ui_page",
			props = { Name = "Back", Position = UDim2.fromOffset(12, 6), ZIndex = 13 },
		}, function()
			Menu.open("log")
		end)
		Theme.panel(back, "tail", C.ink, {
			Rotation = 90,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.46, 0.47),
			Size = UDim2.fromOffset(26, 24),
			ZIndex = 14,
		})
	end
	Theme.letter(head, s.title, 48, C.cream, {
		Size = UDim2.new(1, -40, 1, -8),
		Position = UDim2.fromOffset(if came then 88 else 30, 0),
		ZIndex = 13,
	}, 5, 0)
	local bag = Theme.panel(p, "card1", C.cream, {
		Name = "Purse",
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(404, 70),
		Position = UDim2.new(1, -84, 0, -30),
		ZIndex = 4,
	})
	coin(bag, "scrap", 16)
	coin(bag, "core", 160)
	coin(bag, "glass", 280)
	money()
	local x = Theme.button(p, {
		plate = "disc",
		color = C.coral,
		size = UDim2.fromOffset(76, 76),
		sound = "ui_close",
		props = {
			Name = "Close",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 14, 0, -34),
			ZIndex = 12,
		},
	}, Menu.close)
	Theme.icon(x, "cross", 44, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.47, 0.47),
		ZIndex = 13,
	})
	body = Theme.frame(p, {
		Name = "Body",
		Position = UDim2.fromOffset(34, 66),
		Size = UDim2.fromOffset(W - 68, H - 100),
		ZIndex = 3,
	})
	ctx.fresh = true
	fill(name)
	ctx.fresh = false
	-- the page is slapped down on the table
	p.Position = UDim2.new(0.5, if was then 260 else 0, 0.5, if was then rest else 520)
	p.Rotation = if was then 2 else -3
	Motion.spring(p, { Position = UDim2.new(0.5, 0, 0.5, rest), Rotation = 0 }, 3.8, 0.72)
	if not was then
		Sfx.play("ui_page")
	end
	if Menu.onOpen then
		Menu.onOpen(name)
	end
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
end

function Menu.close()
	if not Menu.current then
		return
	end
	Menu.current = nil
	came = nil
	Sfx.play("ui_close")
	Motion.tween(dim, 0.16, { BackgroundTransparency = 1 })
	local p = page
	page, body, live = nil, nil, nil
	if p then
		Motion.stop(p)
		Motion.tween(
			p,
			0.16,
			{ Position = UDim2.new(0.5, 0, 0.5, 900) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
	end
	task.delay(0.17, function()
		if p then
			p:Destroy()
		end
		if not Menu.current then
			dim.Visible = false
		end
	end)
	if Menu.onOpen then
		Menu.onOpen(nil)
	end
end

function Menu.toggle(name: string)
	if Menu.current then
		Menu.close()
	else
		Menu.open(name)
	end
end

function Menu.update(state: any)
	latest = state
	local cur = Menu.current
	if not cur or not body then
		return
	end
	money()
	if screens[cur].sig(state) ~= sig then
		fill(cur)
	elseif live then
		live(state)
	end
end

return Menu
