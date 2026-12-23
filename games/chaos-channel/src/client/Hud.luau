--!strict
-- On-air graphics: the score bug, your contestant plate, the prop table and the audience paddles.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Cast = require(script.Parent.Cast.Cast)
local Icons = require(script.Parent.Kit.Icons)
local Motion = require(script.Parent.Kit.Motion)
local NextTime = require(script.Parent.NextTime)
local P = require(script.Parent.Palette)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Show = require(script.Parent.Set.Show)
local Stage = require(script.Parent.Kit.Stage)
local Ui = require(script.Parent.Ui)

local Config = require(ReplicatedStorage.Shared.Config)

local Hud = {}
local new, label = Ui.new, Ui.label
local V2, off, scale = Vector2.new, UDim2.fromOffset, UDim2.fromScale
local player = Players.LocalPlayer

type Send = (string, any?) -> ()
local send: Send = function(_: string, _: any?) end
local openMenu: (string?) -> () = function(_: string?) end
local gui: ScreenGui

local role = { inMatch = false, director = false }
local match: any = {}
local combat: any = {}
local profile: any = nil
local hidden: { [string]: boolean } = {}

Hud.viewers = 1200
Hud.onPhase = nil :: ((string) -> ())?
Hud.onBow = nil :: (() -> ())?

local function fighting(): boolean
	return role.inMatch and not role.director and match.phase == "live" and player:GetAttribute("Eliminated") ~= true
end
Hud.fighting = fighting

-- A mesh from the cast or the prop table, as a small picture.
local function prop(parent: Instance, mesh: string, opts: any?): ViewportFrame?
	local t: MeshPart? = Cast.templates[mesh]
	if not t then
		return nil
	end
	return Stage.show(parent, t, opts or { yaw = 35, pitch = 18, zoom = 1.12 })
end
Hud.prop = prop

-- ------------------------------------------------------------ score bug
local bug: any = {}
local function buildBug()
	local root: Frame = new("Frame", gui, {
		Name = "ScoreBug",
		AnchorPoint = V2(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 14),
		Size = off(560, 58),
		BackgroundTransparency = 1,
	})
	local fit = Instance.new("UIScale")
	fit.Parent = root
	bug.root, bug.fit = root, fit
	bug.band = Ui.stripes(root, Ui.Four, {
		Name = "Band",
		AnchorPoint = V2(0.5, 0.5),
		Position = scale(0.5, 0.5),
		Size = UDim2.new(1, 92, 0, 24),
	})
	local pill: Frame = new("Frame", root, {
		Name = "Pill",
		Size = scale(1, 1),
		BackgroundColor3 = P.ChocolateDark,
		Corner = 29,
		Stroke = { P.Cream, 4 },
		ZIndex = 2,
	})
	local cap: Frame =
		new("Frame", pill, { Name = "Cap", Size = UDim2.new(0, 138, 1, 0), BackgroundColor3 = P.Tomato, Corner = 29 })
	new("Frame", cap, {
		Position = UDim2.new(1, -30, 0, 0),
		Size = UDim2.new(0, 30, 1, 0),
		BackgroundColor3 = P.Tomato,
		Name = "Square",
	})
	bug.cap = cap
	local lamp: Frame = new("Frame", cap, {
		Name = "Lamp",
		AnchorPoint = V2(0.5, 0.5),
		Position = UDim2.new(0, 32, 0.5, 0),
		Size = off(18, 18),
		BackgroundColor3 = P.Light,
		Corner = 9,
		ZIndex = 3,
	})
	bug.halo = Ui.stroke(lamp, P.Light, 4, 0.5)
	bug.lamp = lamp
	bug.tag =
		label(cap, "LIVE", 25, P.Cream, { font = Ui.Display, pos = off(48, 3), size = UDim2.new(1, -56, 1, 0), z = 3 })
	bug.time = label(pill, "0:00", 34, P.Cream, { font = Ui.Wide, pos = off(138, 0), size = UDim2.new(0, 142, 1, 0) })
	local right: Frame = new(
		"Frame",
		pill,
		{ Position = off(280, 0), Size = UDim2.new(1, -280, 1, 0), BackgroundTransparency = 1, Name = "Right" }
	)
	bug.right = right
	new("Frame", right, { Position = scale(0, 0.22), Size = UDim2.new(0, 3, 0.56, 0), BackgroundColor3 = P.Walnut })
	local who = Icons.make(right, "person", 28, P.Mustard)
	who.Position = off(16, 15)
	bug.alive = label(
		right,
		"10",
		28,
		P.Cream,
		{ font = Ui.Wide, pos = off(48, 0), size = UDim2.new(0, 48, 1, 0), align = "left" }
	)
	new(
		"Frame",
		right,
		{ Position = UDim2.new(0, 102, 0.22, 0), Size = UDim2.new(0, 3, 0.56, 0), BackgroundColor3 = P.Walnut }
	)
	local eye = Icons.make(right, "eye", 28, P.Mustard)
	eye.Position = off(118, 15)
	bug.eye = eye
	bug.views = label(
		right,
		"1,200",
		26,
		P.Cream,
		{ font = Ui.Wide, pos = off(152, 0), size = UDim2.new(0, 120, 1, 0), align = "left" }
	)
	bug.place = label(pill, "", 21, P.Cream, { font = Ui.Display, pos = off(280, 3), size = UDim2.new(1, -300, 1, 0) })
	new(
		"Frame",
		bug.place,
		{ Position = UDim2.fromScale(0, 0.18), Size = UDim2.new(0, 3, 0.56, 0), BackgroundColor3 = P.Walnut }
	)
end

local shownViews = 1200
function Hud.cheer(n: number)
	Hud.viewers += n
	if bug.views then
		Motion.pop(bug.eye, 0.35)
		if n >= 500 then
			local fly = label(bug.right, `+{Ui.commas(n)}`, 24, P.Mustard, {
				font = Ui.Wide,
				pos = off(326, 12),
				size = off(130, 30),
				align = "left",
				ink = P.ChocolateDark,
				inkWidth = 3,
				z = 9,
			})
			Motion.enter(fly, 0.4, 5, 0.4)
			task.delay(0.9, function()
				Motion.tween(fly, 0.35, { Position = off(326, -14), TextTransparency = 1 })
				task.wait(0.4)
				fly:Destroy()
			end)
		end
	end
end

-- ------------------------------------------------------------ contestant plate
local plate: any = {}
local function chip(parent: Instance, mesh: string, x: number): any
	local f: Frame = new("Frame", parent, {
		Name = mesh,
		Position = off(x, 0),
		Size = off(84, 38),
		BackgroundColor3 = P.Cream,
		Corner = 19,
		Stroke = { P.ChocolateDark, 3 },
	})
	local art: Frame =
		new("Frame", f, { Position = off(2, -7), Size = off(48, 50), BackgroundTransparency = 1, Name = "Art" })
	local n = label(f, "0", 24, P.ChocolateDark, { font = Ui.Wide, pos = off(44, 0), size = UDim2.new(1, -52, 1, 0) })
	return { root = f, art = art, n = n, mesh = mesh, last = 0 }
end
local function buildPlate()
	local root: Frame = new("Frame", gui, {
		Name = "Plate",
		AnchorPoint = V2(0, 1),
		Position = UDim2.new(0, 20, 1, -20),
		Size = off(376, 84),
		BackgroundTransparency = 1,
	})
	local fit = Instance.new("UIScale")
	fit.Parent = root
	plate.root, plate.fit = root, fit
	Ui.stripes(root, Ui.Four, { Name = "Band", Position = off(30, 18), Size = off(378, 48) })
	local slab: Frame = new("Frame", root, {
		Name = "Slab",
		Position = off(40, 8),
		Size = off(330, 70),
		BackgroundColor3 = P.ChocolateDark,
		Corner = 12,
		Stroke = { P.Cream, 4 },
		ZIndex = 2,
	})
	local bib: Frame = new("Frame", root, {
		Name = "Bib",
		Size = off(80, 80),
		Position = off(0, 2),
		Rotation = -5,
		BackgroundColor3 = P.Cream,
		Corner = 10,
		Stroke = { P.ChocolateDark, 4 },
		ZIndex = 4,
	})
	for _, at in { V2(8, 8), V2(66, 8), V2(8, 66), V2(66, 66) } do
		new("Frame", bib, { Position = off(at.X, at.Y), Size = off(6, 6), BackgroundColor3 = P.CreamDark, Corner = 3 })
	end
	plate.bib = bib
	new("Frame", bib, { Position = off(20, 9), Size = off(40, 5), BackgroundColor3 = P.Tomato, Corner = 2 })
	plate.number = label(bib, "31", 44, P.TomatoDark, { font = Ui.Wide, size = off(80, 62), pos = off(0, 14) })
	plate.name =
		label(slab, "YOU", 23, P.Cream, { font = Ui.Display, pos = off(52, 9), size = off(180, 24), align = "left" })
	plate.name.TextTruncate = Enum.TextTruncate.AtEnd
	plate.side = label(
		slab,
		"100",
		24,
		P.Cream,
		{ font = Ui.Wide, pos = UDim2.new(1, -112, 0, 6), size = off(100, 26), align = "right" }
	)
	plate.hp = Ui.meter(slab, { Position = off(52, 36), Size = UDim2.new(1, -64, 0, 22) }, P.Tomato, P.Orange)
	plate.xp = Ui.meter(
		slab,
		{ Position = off(52, 34), Size = UDim2.new(1, -64, 0, 27), Visible = false },
		P.Mustard,
		P.Orange
	)
	plate.note = label(plate.xp.root, "", 19, P.Cream, { font = Ui.Strong, z = 5, ink = P.ChocolateDark, inkWidth = 2 })
	local mats: Frame = new(
		"Frame",
		root,
		{ Name = "Materials", Position = off(92, -40), Size = off(280, 38), BackgroundTransparency = 1 }
	)
	plate.mats = mats
	plate.wood = chip(mats, "Plank", 0)
	plate.scrap = chip(mats, "Tape", 94)
	plate.kos = new("Frame", mats, {
		Name = "Kos",
		Position = off(188, 0),
		Size = off(84, 38),
		BackgroundColor3 = P.Tomato,
		Corner = 19,
		Stroke = { P.ChocolateDark, 3 },
	})
	label(plate.kos, "KO", 18, P.Cream, { font = Ui.Display, pos = off(12, 2), size = UDim2.new(0, 26, 1, 0) })
	plate.koN = label(plate.kos, "0", 24, P.Cream, { font = Ui.Wide, pos = off(44, 0), size = UDim2.new(1, -52, 1, 0) })
	-- purse, shown between shows
	local purse: Frame =
		new("Frame", root, { Name = "Purse", Position = off(92, -40), Size = off(280, 38), BackgroundTransparency = 1 })
	plate.purse = purse
	local coin: Frame = new("Frame", purse, {
		Size = off(130, 38),
		BackgroundColor3 = P.Cream,
		Corner = 19,
		Stroke = { P.ChocolateDark, 3 },
		Name = "Coins",
	})
	local ci = Icons.make(coin, "circle-dollar-sign", 28, P.MustardDark)
	ci.Position = off(7, 5)
	plate.coins =
		label(coin, "0", 23, P.ChocolateDark, { font = Ui.Wide, pos = off(38, 0), size = UDim2.new(1, -46, 1, 0) })
	local tok: Frame = new("Frame", purse, {
		Position = off(140, 0),
		Size = off(88, 38),
		BackgroundColor3 = P.Teal,
		Corner = 19,
		Stroke = { P.ChocolateDark, 3 },
		Name = "Tokens",
	})
	local ti = Icons.make(tok, "circle-star", 26, P.Light)
	ti.Position = off(8, 6)
	plate.tokens = label(tok, "0", 23, P.Cream, { font = Ui.Wide, pos = off(38, 0), size = UDim2.new(1, -46, 1, 0) })
end

-- ------------------------------------------------------------ prop table
type Slot = {
	id: string,
	root: TextButton,
	tile: Frame,
	art: Frame,
	view: ViewportFrame?,
	cost: Frame,
	count: TextLabel,
	useKey: Frame,
	makeKey: Frame,
	make: Frame,
	shade: Frame,
	state: string,
	n: number,
}
local slots: { Slot } = {}
local shelf: Frame
local shelfFit: UIScale
local SLOTS = {
	{ id = "Axe", use = "LMB", pad = "xbox-rt", make = "1", craft = "SharpAxe" },
	{ id = "Bow", use = "RMB", pad = "xbox-lt", make = "2", craft = "Bow" },
	{ id = "Trap", use = "T", pad = "xbox-y", make = "3", craft = "Trap" },
	{ id = "Medkit", use = "F", pad = "xbox-x", make = "4", craft = "Medkit" },
}
-- each card is printed in the colour its prop stands out against
local CARD = { P.Mustard, P.Orange, P.Teal, P.Tomato }
Hud.use = nil :: ((string) -> ())?
local function buildShelf()
	shelf = new("Frame", gui, {
		Name = "Props",
		AnchorPoint = V2(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -20),
		Size = off(4 * 96 - 10, 92),
		BackgroundTransparency = 1,
		Visible = false,
	})
	shelfFit = Instance.new("UIScale")
	shelfFit.Parent = shelf
	for i, s in SLOTS do
		local def = Ui.Prop[s.id]
		local root: TextButton =
			new("TextButton", shelf, { Name = "Slot" .. s.id, Position = off((i - 1) * 96, 0), Size = off(86, 92) })
		new(
			"Frame",
			root,
			{ Position = off(0, 6), Size = off(86, 86), BackgroundColor3 = P.ChocolateDark, Corner = 12, Name = "Base" }
		)
		-- the same card as the bib on the name plate: cream stock, chocolate outline, a printed stripe in its own colour
		local tile: Frame = new("Frame", root, {
			Size = off(86, 86),
			BackgroundColor3 = P.Cream,
			Corner = 12,
			Stroke = { P.ChocolateDark, 4 },
			Name = "Tile",
			ZIndex = 2,
		})
		new("Frame", tile, {
			Name = "Stripe",
			AnchorPoint = V2(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 8),
			Size = off(46, 6),
			BackgroundColor3 = CARD[i],
			Corner = 3,
		})
		-- a spotlight disc behind the prop, bright once it is yours
		new("Frame", tile, {
			Name = "Disc",
			AnchorPoint = V2(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 3),
			Size = off(60, 60),
			BackgroundColor3 = CARD[i],
			BackgroundTransparency = 0.55,
			Corner = 30,
		})
		local art: Frame = new("Frame", tile, {
			AnchorPoint = V2(0.5, 0.5),
			Position = scale(0.5, 0.5),
			Size = scale(0.98, 0.98),
			BackgroundTransparency = 1,
			Name = "Art",
		})
		local shade: Frame = new("Frame", tile, {
			AnchorPoint = V2(0, 1),
			Position = scale(0, 1),
			Size = scale(1, 0),
			BackgroundColor3 = P.ChocolateDark,
			BackgroundTransparency = 0.45,
			Corner = 12,
			ZIndex = 4,
			Name = "Shade",
		})
		local count = label(root, "", 28, P.Cream, {
			font = Ui.Wide,
			anchor = V2(1, 1),
			pos = off(84, 88),
			size = off(60, 32),
			align = "right",
			ink = P.ChocolateDark,
			inkWidth = 3,
			z = 6,
			name = "Count",
		})
		local cost: Frame = new("Frame", root, {
			Name = "Cost",
			AnchorPoint = V2(0.5, 1),
			Position = off(43, 92),
			Size = off(74, 27),
			BackgroundColor3 = P.ChocolateDark,
			Corner = 13,
			ZIndex = 5,
		})
		local recipe = (Config.Recipes :: any)[s.craft]
		local x = 0
		for _, m in { "wood", "scrap" } do
			local need = recipe[m] or 0
			if need > 0 then
				local group: Frame = new(
					"Frame",
					cost,
					{ Name = m, Position = off(x + 8, 0), Size = UDim2.new(0, 34, 1, 0), BackgroundTransparency = 1 }
				)
				label(group, tostring(need), 19, P.Cream, { font = Ui.Wide, size = UDim2.new(0, 14, 1, 0) })
				local pic: Frame = new(
					"Frame",
					group,
					{ Position = off(13, -1), Size = off(27, 28), BackgroundTransparency = 1, Name = "Pic" }
				)
				pic:SetAttribute("Mesh", Ui.Prop[m].mesh)
				x += 32
			end
		end
		cost.Size = off(x + 16, 27)
		local make: Frame = new("Frame", root, {
			Name = "Make",
			AnchorPoint = V2(0.5, 1),
			Position = off(43, 98),
			Size = off(94, 34),
			BackgroundColor3 = P.Teal,
			Corner = 17,
			Stroke = { P.Cream, 3 },
			Visible = false,
			ZIndex = 7,
		})
		local mt = label(make, "MAKE", 18, P.Cream, { font = Ui.Display, pos = off(0, 2), size = scale(1, 1) })
		local makeKey = Ui.key(make, s.make, nil, 20, { Position = off(8, 5), ZIndex = 8 })
		local function lay()
			mt.Position = if makeKey.Visible then off(12, 2) else off(0, 2)
		end
		lay()
		Ui.InputChanged:Connect(function()
			task.defer(lay)
		end)
		local useKey = Ui.key(root, s.use, s.pad, 26, { Position = off(-6, -8), ZIndex = 6 })
		local slot: Slot = {
			id = s.id,
			root = root,
			tile = tile,
			art = art,
			view = nil,
			cost = cost,
			count = count,
			useKey = useKey,
			makeKey = makeKey,
			make = make,
			shade = shade,
			state = "",
			n = 0,
		}
		slots[i] = slot
		Motion.button(root, {
			hover = 1.05,
			onDown = function()
				Sfx.play("tap")
			end,
			onHover = function()
				Sfx.play("hover")
			end,
		})
		root.Activated:Connect(function()
			if make.Visible then
				send("craft", { id = s.craft })
			elseif Hud.use then
				Hud.use(s.id)
			end
		end)
		root:SetAttribute("Tip", def.name)
	end
end

-- Slides a shade up the tile while a prop recharges.
function Hud.cooldown(id: string, seconds: number)
	for _, s in slots do
		if s.id == id then
			s.shade.Size = scale(1, 1)
			Motion.tween(s.shade, seconds, { Size = scale(1, 0) }, Enum.EasingStyle.Linear)
			Motion.impulse(s.art, "Rotation", 90, 7, 0.4)
		end
	end
end

local function paintSlots()
	local owned: { [string]: number } = {
		Axe = 1,
		Bow = if combat.hasBow then 1 else 0,
		Trap = combat.traps or 0,
		Medkit = combat.medkits or 0,
	}
	for i, s in slots do
		local def = SLOTS[i]
		local n = owned[s.id]
		local recipe = (Config.Recipes :: any)[def.craft]
		local can = (combat.wood or 0) >= (recipe.wood or 0) and (combat.scrap or 0) >= (recipe.scrap or 0)
		local done = (s.id == "Axe" and combat.sharpAxe) or (s.id == "Bow" and combat.hasBow)
		local canMake = can and not done
		local mesh = Ui.Prop[if s.id == "Axe" and combat.sharpAxe then "SharpAxe" else s.id].mesh
		local state = `{mesh}{n > 0}`
		if state ~= s.state and Cast.templates[mesh] then
			local old = s.view
			if old then
				old:Destroy()
			end
			local has = n > 0
			s.view = prop(s.art, mesh, {
				yaw = if s.id == "Trap" then 20 elseif s.id == "Medkit" then 25 elseif s.id == "Axe" then 90 else 60,
				pitch = if s.id == "Medkit" or s.id == "Trap" then 42 else 10,
				roll = if s.id == "Axe" then -38 elseif s.id == "Bow" then -20 else 0,
				zoom = if s.id == "Bow" then 1.35 else 1.2,
			})
			if s.view and not has then
				(s.view :: ViewportFrame).ImageTransparency = 0.25
			end
			local disc = s.tile:FindFirstChild("Disc") :: Frame?
			if disc then
				disc.BackgroundTransparency = if has then 0.1 else 0.62
			end
			if has and s.state ~= "" then
				Motion.pop(s.root, 0.5)
				Sfx.play("reward")
			end
			s.state = state
		end
		s.count.Text = if (s.id == "Trap" or s.id == "Medkit") and n > 0 then "x" .. tostring(n) else ""
		s.cost.Visible = not done and n == 0 and not canMake
		s.art.Position = if s.cost.Visible or canMake then scale(0.5, 0.41) else scale(0.5, 0.5)
		s.art.Size = if s.cost.Visible or canMake then scale(0.8, 0.8) else scale(0.98, 0.98)
		s.useKey.Visible = n > 0 and Ui.input() ~= "touch"
		if shelf.Visible and s.cost.Visible then
			for _, g in s.cost:GetChildren() do
				local pic = g:FindFirstChild("Pic")
				if pic and not pic:FindFirstChildOfClass("ViewportFrame") then
					prop(pic, pic:GetAttribute("Mesh") :: string, { yaw = 30, pitch = 25, zoom = 1.1 })
				end
				local t = g:FindFirstChildOfClass("TextLabel")
				if t then
					t.TextColor3 = if (combat[g.Name] or 0) >= (recipe[g.Name] or 0) then P.Mustard else P.Cream
				end
			end
		end
		if canMake ~= s.make.Visible then
			s.make.Visible = canMake
			-- the button covers the bottom of the tile, so the number moves to the top
			s.count.Position = off(84, if canMake then 42 else 88)
			if canMake then
				Motion.enter(s.make, 0.4, 5, 0.4)
				Sfx.play("ready")
			end
		end
	end
end

-- ------------------------------------------------------------ audience paddles
local vote: any = { cards = {} }
local VOTE_KEYS = { "Z", "X", "C" }
local VOTE_COLOR = { P.Tomato, P.Mustard, P.Teal }
local function buildVote()
	local root: Frame = new("Frame", gui, {
		Name = "Vote",
		AnchorPoint = V2(1, 1),
		Position = UDim2.new(1, -24, 1, -12),
		Size = off(436, 262),
		BackgroundTransparency = 1,
		Visible = false,
	})
	local fit = Instance.new("UIScale")
	fit.Parent = root
	vote.root, vote.fit = root, fit
	vote.head = Ui.lettering(
		root,
		"AUDIENCE VOTE",
		28,
		{ size = off(436, 34), pos = off(0, 0) },
		{ P.ChocolateDark, P.Tomato },
		3
	)
	for i = 1, 3 do
		local b: TextButton = new("TextButton", root, {
			Name = "Paddle" .. i,
			Position = off((i - 1) * 148 + 2, 64),
			Size = off(138, 190),
			Rotation = (i - 2) * 5,
		})
		local wood: Frame = new("Frame", b, {
			AnchorPoint = V2(0.5, 0),
			Position = off(69, 100),
			Size = off(26, 120),
			BackgroundColor3 = P.Walnut,
			Stroke = { P.ChocolateDark, 3 },
			Corner = 6,
			Name = "Handle",
		})
		Ui.wash(wood, 1, 0.7)
		local disc: Frame = new("Frame", b, {
			Size = off(138, 138),
			BackgroundColor3 = VOTE_COLOR[i],
			Corner = 69,
			Stroke = { P.Cream, 5 },
			ZIndex = 2,
			Name = "Disc",
		})
		Ui.wash(disc, 1, 0.84)
		new("Frame", disc, {
			Position = off(9, 9),
			Size = off(120, 120),
			BackgroundTransparency = 1,
			Corner = 60,
			Stroke = { P.Cream, 2, 0.5 },
		})
		local dark = i == 2
		local ink = if dark then P.ChocolateDark else P.Cream
		local icon = Icons.make(disc, "flame", 40, ink)
		icon.AnchorPoint = V2(0.5, 0)
		icon.Position = off(69, 13)
		icon.ZIndex = 3
		local name = label(
			disc,
			"",
			19,
			ink,
			{ font = Ui.Display, pos = off(12, 56), size = off(114, 40), wrap = true, line = 0.9, z = 3 }
		)
		local n = label(disc, "0", 25, ink, { font = Ui.Wide, pos = off(16, 100), size = off(106, 26), z = 3 })
		Ui.key(b, VOTE_KEYS[i], nil, 26, { Position = off(54, 148), ZIndex = 5 })
		Motion.button(b, { hover = 1.05 })
		vote.cards[i] = { root = b, disc = disc, icon = icon, name = name, n = n, id = "" }
		b.Activated:Connect(function()
			Hud.cast(i)
		end)
	end
end
function Hud.cast(i: number)
	local c = vote.cards[i]
	if vote.root and vote.root.Visible and c and c.id ~= "" and vote.mine == nil then
		vote.mine = i
		send("vote", { id = c.id })
		Sfx.play("vote")
		for j, o in vote.cards do
			Motion.spring(o.root, { Position = off((j - 1) * 148 + 2, if j == i then 40 else 84) }, 5, 0.5)
		end
	end
end

-- ------------------------------------------------------------ audience: book the next show
local booking: any = {}
local function buildBooking()
	local root: Frame = new("Frame", gui, {
		Name = "Booking",
		AnchorPoint = V2(0.5, 1),
		Size = off(744, 244),
		BackgroundTransparency = 1,
		Visible = false,
	})
	booking.fit = Instance.new("UIScale")
	booking.fit.Parent = root
	booking.root = root
	Ui.lettering(root, "NEXT TIME ON...", 28, { size = off(744, 34), pos = off(0, 0) }, { P.ChocolateDark, P.Teal }, 3)
	local hold: Frame = new("Frame", root, { Position = off(0, 46), Size = off(744, 196), BackgroundTransparency = 1 })
	booking.deck = NextTime.deck(hold, "mini")
end

-- ------------------------------------------------------------ hub: one button into the menus
local guide: Ui.Button
local guideFit: UIScale
local badge: Frame
local function buildGuide()
	local host: Frame = new("Frame", gui, {
		Name = "Guide",
		AnchorPoint = V2(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -20),
		Size = off(236, 66),
		BackgroundTransparency = 1,
	})
	guideFit = Instance.new("UIScale")
	guideFit.Parent = host
	guide = Ui.button(host, {
		name = "GuideButton",
		text = "TV GUIDE",
		icon = "computer-monitor",
		color = P.Teal,
		size = scale(1, 1),
		px = 25,
		radius = 20,
		key = "G",
		pad = "xbox-view",
		sound = "clunk",
		on = function()
			openMenu(nil)
		end,
	})
	badge = new("Frame", host, {
		Name = "New",
		AnchorPoint = V2(0.5, 0.5),
		Position = UDim2.new(1, -8, 0, 4),
		Size = off(30, 30),
		BackgroundColor3 = P.Tomato,
		Corner = 15,
		Stroke = { P.Cream, 3 },
		ZIndex = 6,
		Visible = false,
	})
	Icons.make(badge, "gift-box", 18, P.Cream).Size = scale(1, 1)
end

-- ------------------------------------------------------------ updates
local function place()
	local compact = Screen.compact()
	local k = Screen.scale()
	bug.fit.Scale = if compact then 0.62 else k
	bug.root.Position = UDim2.new(0.5, if compact then 40 else 0, 0, if compact then 8 else 14)
	plate.fit.Scale = if compact then 0.66 else k
	-- phone, right to left: jump button, shelf, plate, thumbstick
	local shelfX, plateX = -258, math.max(4, gui.AbsoluteSize.X - 688)
	plate.root.Position = if compact then UDim2.new(0, plateX, 1, -10) else UDim2.new(0, 20, 1, -20)
	shelfFit.Scale = if compact then 0.78 else k
	shelf.Position = if compact then UDim2.new(1, shelfX, 1, -10) else UDim2.new(0.5, 0, 1, -20)
	guideFit.Scale = if compact then 0.85 else k;
	(guideFit.Parent :: any).Position = if compact then UDim2.new(0.5, 90, 1, -10) else UDim2.new(0.5, 0, 1, -20)
	if vote.fit then
		vote.fit.Scale = if compact then 0.62 else k
		vote.root.Position = UDim2.new(1, if compact then -100 else -24, 1, -12)
	end
	if booking.fit then
		booking.fit.Scale = if compact then 0.56 else k * 0.9
		booking.root.Position = if compact then UDim2.new(0.5, -60, 1, -10) else UDim2.new(0.5, -24 * k, 1, -16)
	end
end

local latestNext: any = nil
local function ensureVote()
	if not vote.root then
		buildVote()
		place()
	end
end
local function ensureBooking()
	if not booking.root then
		buildBooking()
		place()
		if latestNext then
			booking.deck.set(latestNext)
		end
	end
end

local function refresh()
	local live = match.phase == "live"
	local fight = fighting()
	local clear = next(hidden) == nil
	gui.Enabled = clear
	bug.right.Visible = live
	bug.place.Visible = not live
	bug.tag.Text = if live then "LIVE" elseif match.phase == "results" then "WRAP" else "NEXT"
	local c = if live then P.Tomato else P.Teal
	bug.cap.BackgroundColor3 = c
	bug.cap.Square.BackgroundColor3 = c
	bug.place.Text = string.upper(match.arena or "")
	plate.hp.root.Visible = fight
	plate.mats.Visible = fight
	plate.purse.Visible = not fight
	plate.xp.root.Visible = not fight
	local watching = live and player:GetAttribute("Eliminated") == true and not role.inMatch and not role.director
	local voteShown = vote.root ~= nil and vote.root.Visible
	-- a phone has room for the trailer cards or the plate, not both
	plate.root.Visible = not role.director and not ((voteShown or watching) and Screen.compact())
	shelf.Visible = fight
	-- nor for the trailer cards beside an open vote; the vote is the one that runs out
	local cards = watching and not (voteShown and Screen.compact())
	if cards then
		ensureBooking()
	end
	if booking.root and cards ~= booking.root.Visible then
		booking.root.Visible = cards
		if cards then
			if latestNext then
				booking.deck.set(latestNext)
			end
			Motion.enter(booking.root, 0.7, 3, 0.6)
		end
	end
	(guide.root.Parent :: any).Visible = not fight and not role.director and not watching
	if not fight then
		local p = profile
		plate.side.Text = if p then `LV {p.level}` else ""
	end
	if fight then
		paintSlots()
	end
end

function Hud.hide(why: string, on: boolean)
	hidden[why] = if on then true else nil
	if gui then
		refresh()
	end
end

function Hud.clear(): boolean
	return next(hidden) == nil
end

function Hud.setRole(inMatch: boolean, isDirector: boolean)
	role.inMatch, role.director = inMatch, isDirector
	refresh()
end

function Hud.updateMatch(d: any)
	local before = match.phase
	match = d
	local t = if d.phase == "live" then d.matchSeconds or 0 else d.timeLeft or 0
	bug.time.Text = Ui.clock(if d.phase == "live" then t else math.ceil(t))
	if d.phase ~= "live" and t <= 3.2 and t > 0.1 then
		local s = math.ceil(t)
		if bug.lastBeep ~= s then
			bug.lastBeep = s
			Motion.pop(bug.time, 0.5)
			Sfx.play("count")
		end
	else
		bug.lastBeep = nil
	end
	local alive = tostring(d.alive or 0)
	if bug.alive.Text ~= alive then
		bug.alive.Text = alive
		Motion.pop(bug.alive, 0.5)
	end
	if before ~= d.phase then
		if d.phase == "live" then
			Hud.viewers = 1200 + math.random(0, 400)
		end
		if Hud.onPhase then
			Hud.onPhase(d.phase)
		end
		refresh()
	end
	latestNext = d.next
	if booking.root and booking.root.Visible then
		booking.deck.set(d.next)
	end
	-- ballot
	local ballot = d.ballot
	local show = ballot ~= nil and d.phase == "live" and not fighting() and not role.director
	if show then
		ensureVote()
	end
	local wasVote = vote.root ~= nil and vote.root.Visible
	if vote.root and show ~= wasVote then
		vote.root.Visible = show
		refresh()
		if show then
			vote.mine = nil
			Sfx.play("whoosh")
			for i, c in vote.cards do
				c.root.Position = off((i - 1) * 148 + 2, 260)
				task.delay(i * 0.08, function()
					Motion.spring(c.root, { Position = off((i - 1) * 148 + 2, 64) }, 3.4, 0.5)
				end)
			end
		end
	end
	if show then
		vote.head.set(`AUDIENCE VOTE  {math.ceil(ballot.timeLeft or 0)}`)
		for i, c in vote.cards do
			local id = ballot.options[i]
			c.root.Visible = id ~= nil
			if id and c.id ~= id then
				c.id = id
				Icons.set(c.icon, Show.EVENT_ICON[id] or "circle-star")
				local ev = (Config.Director.Events :: any)[id]
				c.name.Text = string.upper(if ev then ev.name else id):gsub(" ZONE", "")
			end
			local count = ballot.counts and (ballot.counts[i] or ballot.counts[id]) or 0
			if c.n.Text ~= tostring(count) then
				c.n.Text = tostring(count)
				Motion.pop(c.n, 0.4)
			end
		end
	end
end

function Hud.updateCombat(d: any)
	local old = combat
	combat = d
	local max = d.maxHp or 100
	plate.hp.set((d.hp or 0) / max)
	if (d.hp or 0) < (old.hp or 0) - 0.5 then
		Motion.impulse(plate.root, "Rotation", 26, 8, 0.35)
		Motion.pop(plate.side, 0.4)
	end
	if fighting() then
		plate.side.Text = tostring(math.ceil(d.hp or 0))
	end
	for _, k in { "wood", "scrap" } do
		local c = plate[k]
		local n = d[k] or 0
		if n ~= c.last then
			c.n.Text = tostring(n)
			if n > c.last then
				Motion.pop(c.root, 0.5)
			end
			c.last = n
		end
		if not c.view then
			c.view = prop(c.art, c.mesh, { yaw = 35, pitch = 28, zoom = 1.1 })
		end
	end
	if (d.kills or 0) ~= plate.lastKos then
		plate.lastKos = d.kills or 0
		plate.koN.Text = tostring(plate.lastKos)
		Motion.pop(plate.kos, 0.6)
	end
	if d.hasBow and not old.hasBow and Hud.onBow then
		Hud.onBow()
	end
	paintSlots()
end

function Hud.updateProfile(p: any)
	local old = profile
	profile = p
	if old and old.coins ~= p.coins then
		Motion.count(plate.coins, old.coins, p.coins, 0.6, Ui.commas)
		Motion.pop(plate.coins.Parent, 0.4)
		if p.coins > old.coins then
			Sfx.play("coin")
		end
	else
		plate.coins.Text = Ui.commas(p.coins)
	end
	plate.tokens.Text = tostring(p.tokens)
	plate.xp.set(p.unlockProgress or 0)
	plate.note.Text = if p.nextUnlockLabel then `NEXT  {string.upper(p.nextUnlockLabel)}` else "TOP OF THE BILL"
	badge.Visible = (p.freeCrates or 0) + (p.encoreCrates or 0) > 0
	refresh()
end

function Hud.combat(): any
	return combat
end
function Hud.match(): any
	return match
end

function Hud.init(sendFn: Send, open: (string?) -> ())
	send, openMenu = sendFn, open
	gui = Screen.layer("Hud", 10)
	buildBug()
	buildPlate()
	buildShelf()
	buildGuide()
	plate.name.Text = string.upper(player.DisplayName)
	Screen.onLayout(place)
	-- the safe area settles a frame or two after the first layout
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	refresh()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.G or input.KeyCode == Enum.KeyCode.ButtonSelect then
			if not fighting() then
				openMenu(nil)
			end
		end
		for i, k in { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C } do
			if input.KeyCode == k then
				Hud.cast(i)
			end
		end
		for i, k in { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three } do
			if input.KeyCode == k and booking.root and booking.root.Visible then
				booking.deck.pick(i)
			end
		end
	end)
	local tick = 0
	local bibChar: Model? = nil
	local bibNumber = -1
	RunService.Heartbeat:Connect(function(dt)
		if not gui.Enabled then
			return
		end
		local now = os.clock()
		local live = match.phase == "live"
		local pulse = 0.5 + 0.5 * math.sin(now * (if live then 5 else 2))
		bug.halo.Transparency = 0.25 + pulse * 0.7
		bug.halo.Thickness = 3 + pulse * 5
		tick += dt
		if tick < 0.12 then
			return
		end
		tick = 0
		if live then
			Hud.viewers += math.random(0, 5) + math.floor((10 - (match.alive or 10)) * 1.2)
			if math.abs(shownViews - Hud.viewers) > 0.5 then
				shownViews += (Hud.viewers - shownViews) * 0.3
				bug.views.Text = Ui.commas(math.ceil(shownViews))
			end
		end
		local ch = player.Character
		if ch and ch ~= bibChar then
			local look = Cast.lookOf(ch)
			if look then
				bibChar = ch
				if look.number ~= bibNumber then
					bibNumber = look.number
					plate.number.Text = tostring(look.number)
				end
			end
		end
	end)
end

return Hud
