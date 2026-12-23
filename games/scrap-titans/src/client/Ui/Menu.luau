--!strict
-- The Box: everything that is not a fight or the bench, printed as pages of one kit box.
-- SHELF (kits to walk in), TRADER (parts on blister cards), SMELTER (overnight pours),
-- ORDERS (ranks, weekly stamps, the titan) and EXTRAS (paint and slots).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Art = require(script.Parent.Parent.Art)
local Blueprint = require(ReplicatedStorage.Shared.Sim.Blueprint)
local Box = require(script.Parent.Box)
local Calendar = require(ReplicatedStorage.Shared.Sim.Calendar)
local Config = require(ReplicatedStorage.Shared.Config)
local Defs = require(ReplicatedStorage.Shared.Defs)
local Doll = require(script.Parent.Doll)
local Icons = require(script.Parent.Parent.Kit.Icons)
local Look = require(script.Parent.Parent.Mech.Look)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Screen = require(script.Parent.Parent.Kit.Screen)
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local Menu = {}
local rgb = Color3.fromRGB
local C = Enum.TextXAlignment.Center
local R = Enum.TextXAlignment.Right
local BROWN = rgb(110, 90, 70)
local FIELD = rgb(250, 226, 170)
local PW = 1176 -- page width

type Payload = { [string]: any }
type Page = {
	id: string,
	name: string,
	icon: string,
	skin: string,
	sign: (Payload) -> string,
	draw: (Frame, Payload) -> (),
}

local gui: ScreenGui
local sheet: Frame
local page: Frame
local built = false
local open = false
local tab = "shelf"
local profile: Payload = {}
local drawn = ""
local clockAt = 0
local clocks: { { label: TextLabel, left: number, form: string } } = {}
local tabs: { [string]: { root: Frame, face: ImageLabel, dot: Frame } } = {}
local send: (string, Payload?) -> () = function(_: string, _: Payload?) end

local function num(v: any): number
	return tonumber(v) or 0
end

-- A line of text whose %s is a running clock.
local function ticking(label: TextLabel, left: number, form: string)
	table.insert(clocks, { label = label, left = left, form = form })
	label.Text = string.format(form, Calendar.fmt(left))
end

local function icon(parent: Instance, name: string, px: number, color: Color3, pos: UDim2, z: number): GuiObject
	local i = Icons.make(parent, name, px, color, true)
	i.AnchorPoint = Vector2.new(0.5, 0.5)
	i.Position = pos
	i.ZIndex = z
	return i
end

local function sheetTitle(parent: Instance, text: string, note: string): TextLabel
	Box.title(parent, {
		text = text,
		px = 58,
		color = Art.White,
		pos = UDim2.fromOffset(30, 14),
		size = UDim2.fromOffset(640, 70),
		z = 4,
	})
	return Box.text(parent, {
		text = note,
		px = 21,
		color = Art.White,
		x = R,
		pos = UDim2.new(1, -640, 0, 28),
		size = UDim2.fromOffset(606, 44),
		z = 4,
	})
end

local function portrait(parent: Instance, name: string, code: string, o: Doll.Options)
	local ok, bp = pcall(Blueprint.decode, name, code)
	if ok and #bp.blocks > 0 then
		Doll.portrait(parent, bp.blocks :: any, Look.scheme(name, "own"), o)
	end
end

local function scroller(parent: Instance, pos: UDim2, size: UDim2): ScrollingFrame
	local s = Instance.new("ScrollingFrame")
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.Position = pos
	s.Size = size
	s.ScrollBarThickness = 10
	s.ScrollBarImageColor3 = Art.Red
	s.ScrollingDirection = Enum.ScrollingDirection.X
	s.CanvasSize = UDim2.new()
	s.ZIndex = 4
	s.Parent = parent
	return s
end

-- ---------------------------------------------------------------- SHELF
local function lid(parent: Instance, x: number, y: number, name: string, code: string, on: boolean, no: string): Frame
	local card = Box.frame(parent, { pos = UDim2.fromOffset(x, y), size = UDim2.fromOffset(216, 268), z = 4 })
	Box.panel(card, if on then "yellowcard" else "card", { size = UDim2.new(1, 6, 1, 8) })
	local art = Box.frame(card, { pos = UDim2.fromOffset(10, 10), size = UDim2.new(1, -20, 0, 164), z = 2 }, FIELD)
	art.ClipsDescendants = true
	Box.outline(art, 3.5)
	local a, b = if on then Art.RedDeep else Art.BlueDeep, if on then Art.Red else Art.Blue
	Box.bands(art, {}, 118, { { a, 0.22 }, { b, 0.52 }, { Art.Yellow, 0.58 }, { Art.White, 0.62 }, { FIELD, 1 } })
	Box.text(card, {
		text = no,
		px = 19,
		font = Art.Kit,
		color = Art.White,
		stroke = 3.5,
		pos = UDim2.fromOffset(18, 134),
		size = UDim2.fromOffset(120, 26),
		z = 6,
	})
	portrait(card, name, code, {
		yaw = 210,
		pitch = 4,
		zoom = 1.08,
		pose = 0.4,
		pos = UDim2.fromOffset(4, -14),
		size = UDim2.fromOffset(208, 196),
		z = 4,
	})
	Box.title(card, {
		text = string.upper(name),
		px = 25,
		color = Art.White,
		x = C,
		fit = true,
		pos = UDim2.fromOffset(8, 160),
		size = UDim2.new(1, -16, 0, 36),
		z = 6,
		rot = -2,
	})
	return card
end

local function drawShelf(f: Frame, p: Payload)
	sheetTitle(f, "THE SHELF", "Pick the kit you walk in")
	local slots = p.slots or {}
	local rental = p.rental
	local useRental = p.useRental == true and rental ~= nil
	local top = scroller(f, UDim2.fromOffset(22, 92), UDim2.fromOffset(PW - 44, 296))
	local x = 8
	for _, s in slots do
		local on = s.index == p.active and not useRental
		local card = lid(top, x, 6, s.name, s.code, on, `No. 0{s.index}`)
		if num(s.blocks) == 0 then
			icon(card, "plus-large", 74, rgb(150, 128, 96), UDim2.fromOffset(108, 88), 5)
		end
		if on then
			Box.button(card, {
				text = "NEW KIT",
				px = 22,
				color = "cream",
				pos = UDim2.fromOffset(16, 204),
				size = UDim2.new(1, -32, 0, 50),
				z = 6,
				name = "NewKit",
				click = function()
					Menu.OnNewKit()
				end,
			})
		else
			Box.button(card, {
				text = if num(s.blocks) == 0 then "START" else "USE",
				px = 24,
				color = "yellow",
				pos = UDim2.fromOffset(16, 204),
				size = UDim2.new(1, -32, 0, 50),
				z = 6,
				name = "Use" .. s.index,
				sound = "stamp",
				click = function()
					if useRental then
						send("toggleRental")
					end
					if s.index ~= p.active then
						send("switchSlot", { slot = s.index })
					end
				end,
			})
		end
		x += 232
	end
	if rental then
		local card = lid(top, x, 6, tostring(rental.name), tostring(rental.code), useRental, "RENTED")
		if useRental then
			Box.text(card, {
				text = `{rental.left} fights left`,
				px = 18,
				x = C,
				pos = UDim2.fromOffset(8, 210),
				size = UDim2.new(1, -16, 0, 40),
				z = 5,
			})
		else
			Box.button(card, {
				text = "USE",
				px = 24,
				color = "yellow",
				pos = UDim2.fromOffset(16, 204),
				size = UDim2.new(1, -32, 0, 50),
				z = 6,
				name = "UseRental",
				sound = "stamp",
				click = function()
					send("toggleRental")
				end,
			})
		end
		x += 232
	end
	top.CanvasSize = UDim2.fromOffset(x, 0)

	Box.title(f, {
		text = "RENT A KIT",
		px = 36,
		color = Art.White,
		pos = UDim2.fromOffset(30, 394),
		size = UDim2.fromOffset(400, 46),
		z = 4,
	})
	Box.text(f, {
		text = `{Config.Market.RentCost} coins for {Config.Market.RentMatches} fights`,
		px = 20,
		color = Art.White,
		x = R,
		pos = UDim2.new(1, -520, 0, 398),
		size = UDim2.fromOffset(486, 40),
		z = 4,
	})
	local rail = scroller(f, UDim2.fromOffset(22, 442), UDim2.fromOffset(PW - 44, 296))
	x = 8
	-- my own kit in the catalogue comes first
	local listing = p.listing
	local canPublish = num(p.rank) >= Config.Market.PublishRank
	local mine = Box.frame(rail, { pos = UDim2.fromOffset(x, 6), size = UDim2.fromOffset(206, 268), z = 4 })
	Box.panel(mine, "redprint", { size = UDim2.new(1, 6, 1, 8) })
	Box.title(mine, {
		text = "YOUR KIT",
		px = 28,
		color = Art.Yellow,
		pos = UDim2.fromOffset(20, 12),
		size = UDim2.new(1, -40, 0, 40),
		z = 4,
	})
	local say = if listing
		then `{listing.name}\nrented {Box.comma(num(listing.rentals))} times`
		elseif canPublish then "Others can rent it. You get coins each time."
		else `Opens at rank {Config.Market.PublishRank}. Others rent it, you get coins.`
	Box.text(mine, {
		text = say,
		px = 19,
		color = Art.White,
		wrap = true,
		pos = UDim2.fromOffset(20, 54),
		size = UDim2.new(1, -34, 0, 104),
		z = 4,
	})
	local due = if listing then num(listing.pending) else 0
	if due > 0 then
		Box.button(mine, {
			text = `TAKE {Box.comma(due)}`,
			px = 21,
			color = "yellow",
			pos = UDim2.fromOffset(18, 142),
			size = UDim2.new(1, -36, 0, 54),
			z = 6,
			name = "Royalties",
			sound = "stamp",
			click = function()
				send("claimRoyalties")
			end,
		})
	end
	local pub = Box.button(mine, {
		text = if listing then "UPDATE" else "SELL IT",
		px = 22,
		color = "cream",
		pos = UDim2.fromOffset(18, 204),
		size = UDim2.new(1, -36, 0, 50),
		z = 6,
		name = "Publish",
		sound = "stamp",
		click = function()
			send("publish", {})
		end,
	})
	pub.set(canPublish)
	x += 216
	for i, item in p.market or {} do
		if not item.isMine then
			local card = lid(rail, x, 6, tostring(item.name), tostring(item.code), false, `RATED {item.score}`)
			Box.button(card, {
				text = "RENT",
				px = 24,
				color = "red",
				pos = UDim2.fromOffset(16, 204),
				size = UDim2.new(1, -32, 0, 50),
				z = 6,
				name = "Rent" .. i,
				sound = "coin",
				click = function()
					send("rent", { listingId = item.id })
				end,
			}).set(num(p.coins) >= Config.Market.RentCost)
			x += 227
		end
	end
	rail.CanvasSize = UDim2.fromOffset(x, 0)
end

-- ---------------------------------------------------------------- TRADER
local function perks(mut: string): string
	local m = Config.Mutations[mut]
	if m == nil then
		return "Rare part"
	end
	local out: { string } = {}
	local function add(v: number, word: string)
		if math.abs(v - 1) > 0.001 then
			table.insert(out, `{if v > 1 then "+" else ""}{math.floor((v - 1) * 100 + 0.5)}% {word}`)
		end
	end
	add(m.dmg, "damage")
	add(m.fireRate, "fire rate")
	add(m.hp, "armour")
	add(m.mass, "weight")
	add(1 + m.scrapBonus, "scrap")
	return table.concat(out, "\n")
end

local function drawTrader(f: Frame, p: Payload)
	local m = p.merchant or {}
	ticking(sheetTitle(f, "THE TRADER", ""), num(m.left), "New stock in %s")
	local rail =
		Box.frame(f, { pos = UDim2.fromOffset(30, 112), size = UDim2.new(1, -60, 0, 14), z = 3 }, rgb(196, 200, 210))
	Box.outline(rail, 3.5)
	for i, o in m.offers or {} do
		local x = 34 + (i - 1) * 282
		local sold = (p.bought or {})[o.id] == true
		-- the peg, then a card hanging on it
		local peg = Box.frame(
			f,
			{ pos = UDim2.fromOffset(x + 122, 106), size = UDim2.fromOffset(16, 54), z = 6 },
			rgb(226, 228, 236)
		)
		Box.corner(peg, 7)
		Box.outline(peg, 3.5)
		local rare = o.kind == "mutation"
		local card = Box.frame(f, {
			pos = UDim2.fromOffset(x + 130, 132),
			size = UDim2.fromOffset(260, 580),
			anchor = Vector2.new(0.5, 0),
			z = 4,
		})
		Box.panel(card, if rare then "yellowcard" else "card", { size = UDim2.new(1, 6, 1, 8) })
		local hole = Box.frame(
			card,
			{ pos = UDim2.new(0.5, 0, 0, 14), size = UDim2.fromOffset(70, 20), anchor = Vector2.new(0.5, 0), z = 3 },
			rgb(20, 44, 110)
		)
		Box.corner(hole, 10)
		Box.outline(hole, 3)
		local mut = tostring(o.mut or "")
		local def = Config.Blocks[tostring(o.block or "")]
		local head = if rare
			then (Config.Mutations[mut] or { name = "Rare" }).name
			elseif o.kind == "paint" then "Spray can"
			else "Scrap crate"
		local tint = if rare and Config.Mutations[mut] then Defs.color(Config.Mutations[mut].color) else Art.Blue
		local band = Box.frame(
			card,
			{ pos = UDim2.fromOffset(12, 44), size = UDim2.new(1, -24, 0, 54), z = 3 },
			tint:Lerp(rgb(30, 20, 30), 0.18)
		)
		Box.outline(band, 3.5)
		Box.title(band, {
			text = string.upper(head),
			px = 27,
			color = Art.White,
			x = C,
			fit = true,
			pos = UDim2.fromOffset(6, 0),
			size = UDim2.new(1, -12, 1, 0),
			z = 4,
		})
		-- the clear bubble
		local bubble = Box.frame(
			card,
			{ pos = UDim2.fromOffset(22, 114), size = UDim2.new(1, -44, 0, 210), z = 3 },
			rgb(120, 170, 236)
		)
		bubble.BackgroundTransparency = 0.45
		Box.corner(bubble, 26)
		Box.outline(bubble, 4)
		if rare and def then
			Doll.part(
				card,
				tostring(o.block),
				{ pos = UDim2.fromOffset(26, 118), size = UDim2.new(1, -52, 0, 202), z = 4, spin = 20 },
				nil,
				mut
			)
		elseif o.kind == "paint" then
			local def2 = Defs.paint(tostring(o.paint))
			local can = Box.frame(card, {
				pos = UDim2.fromOffset(130, 232),
				size = UDim2.fromOffset(86, 124),
				anchor = Vector2.new(0.5, 0.5),
				z = 4,
			}, if def2 then Defs.color(def2.color) else Art.Red)
			Box.corner(can, 12)
			Box.outline(can, 4)
			local cap = Box.frame(card, {
				pos = UDim2.fromOffset(130, 154),
				size = UDim2.fromOffset(44, 28),
				anchor = Vector2.new(0.5, 0.5),
				z = 4,
			}, Art.White)
			Box.corner(cap, 6)
			Box.outline(cap, 4)
		else
			icon(card, "gear", 130, Art.Orange, UDim2.fromOffset(130, 218), 4)
		end
		local shine = Box.frame(
			card,
			{ pos = UDim2.fromOffset(50, 128), size = UDim2.fromOffset(16, 92), z = 5, rot = 12 },
			Color3.new(1, 1, 1)
		)
		shine.BackgroundTransparency = 0.55
		Box.corner(shine, 8)
		local paintDef = if o.kind == "paint" then Defs.paint(tostring(o.paint)) else nil
		local name = if rare and def
			then def.name
			elseif paintDef then paintDef.label
			else `{Box.comma(num(o.scrap))} scrap`
		Box.text(card, {
			text = name,
			px = 24,
			font = Art.Display,
			x = C,
			fit = true,
			pos = UDim2.fromOffset(12, 334),
			size = UDim2.new(1, -24, 0, 34),
			z = 4,
		})
		Box.text(card, {
			text = if rare then perks(mut) elseif o.kind == "paint" then "For the bench" else "Yours at once",
			px = 19,
			x = C,
			wrap = true,
			color = if rare then rgb(80, 54, 10) else BROWN,
			pos = UDim2.fromOffset(12, 370),
			size = UDim2.new(1, -24, 0, 104),
			z = 4,
		})
		local afford = num(p.coins) >= num(o.price)
		local b = Box.button(card, {
			text = if sold then "SOLD" else tostring(o.price),
			px = 34,
			color = if sold then "grey" else "red",
			pos = UDim2.fromOffset(20, 490),
			size = UDim2.new(1, -40, 0, 70),
			z = 6,
			name = "Offer" .. i,
			sound = "coin",
			click = function()
				send("buyMerchant", { offerId = o.id })
			end,
		})
		b.set(not sold and afford)
		if not sold then
			icon(b.face, "circle-star", 34, Art.Yellow, UDim2.new(0, 40, 0.46, 0), 6)
			if not afford then
				Box.text(card, {
					text = `{Box.comma(num(o.price) - num(p.coins))} coins short`,
					px = 18,
					color = Art.Red,
					x = C,
					pos = UDim2.fromOffset(12, 462),
					size = UDim2.new(1, -24, 0, 26),
					z = 5,
				})
			end
		end
		card.Rotation = (if i % 2 == 0 then 2.4 else -2.4)
		Motion.spring(card, { Rotation = if i % 2 == 0 then -0.6 else 0.6 }, 1.6, 0.18)
	end
end

-- ---------------------------------------------------------------- SMELTER
local function mould(f: Frame, x: number, job: any): Frame
	local card = Box.frame(f, { pos = UDim2.fromOffset(x, 112), size = UDim2.fromOffset(354, 470), z = 4 })
	Box.panel(card, "inkcard", { size = UDim2.new(1, 6, 1, 8) })
	Box.title(card, {
		text = string.upper(job.label),
		px = 32,
		color = Art.White,
		x = C,
		fit = true,
		pos = UDim2.fromOffset(14, 14),
		size = UDim2.new(1, -28, 0, 46),
		z = 4,
	})
	-- a brick of hot metal in its mould, bigger for longer pours
	local grow = if job.id == "short" then 0.62 elseif job.id == "shift" then 0.8 else 1
	local tray = Box.frame(
		card,
		{ pos = UDim2.fromOffset(177, 160), size = UDim2.fromOffset(292, 160), anchor = Vector2.new(0.5, 0.5), z = 3 },
		rgb(30, 30, 38)
	)
	Box.corner(tray, 18)
	Box.outline(tray, 4)
	local hot = Box.bands(
		tray,
		{
			pos = UDim2.fromScale(0.5, 0.5),
			size = UDim2.fromOffset(250 * grow, 118 * grow),
			anchor = Vector2.new(0.5, 0.5),
			z = 4,
		},
		100,
		{
			{ rgb(255, 246, 190), 0.16 },
			{ rgb(255, 206, 64), 0.42 },
			{ rgb(255, 128, 26), 0.74 },
			{ rgb(206, 48, 20), 1 },
		}
	)
	Box.corner(hot, 14)
	Box.outline(hot, 3.5, rgb(90, 20, 10))
	icon(hot, "gear", 60 * grow, rgb(196, 62, 16), UDim2.fromScale(0.5, 0.5), 6)
	Box.text(card, {
		text = `+{Box.comma(job.scrap)}`,
		px = 52,
		font = Art.Display,
		color = Art.Orange,
		x = C,
		pos = UDim2.fromOffset(10, 250),
		size = UDim2.new(1, -20, 0, 60),
		z = 4,
	})
	Box.text(card, {
		text = if job.mutationRoll then "scrap and a rare part" else "scrap",
		px = 21,
		color = if job.mutationRoll then Art.Yellow else Art.White,
		x = C,
		pos = UDim2.fromOffset(10, 308),
		size = UDim2.new(1, -20, 0, 30),
		z = 4,
	})
	return card
end

local function drawSmelter(f: Frame, p: Payload)
	sheetTitle(f, "THE SMELTER", "Keeps pouring while you are away")
	if p.refineStatus == "running" or p.refineStatus == "done" then
		local done = p.refineStatus == "done"
		local job = Config.Refinery.Jobs[1]
		for _, j in Config.Refinery.Jobs do
			if p.refine and j.id == p.refine.job then
				job = j
			end
		end
		local card = Box.frame(f, { pos = UDim2.fromOffset(34, 112), size = UDim2.fromOffset(PW - 68, 470), z = 4 })
		Box.panel(card, "inkcard", { size = UDim2.new(1, 6, 1, 8) })
		Box.title(card, {
			text = if done then "IT HAS SET" else string.upper(job.label),
			px = 60,
			color = if done then Art.Yellow else Art.White,
			x = C,
			pos = UDim2.fromOffset(20, 26),
			size = UDim2.new(1, -40, 0, 76),
			z = 4,
		})
		local bar = Box.bar(
			card,
			{ pos = UDim2.fromOffset(90, 140), size = UDim2.new(1, -180, 0, 96), z = 4 },
			if done then Art.Yellow else Art.Orange,
			12
		)
		bar.set(if done then 1 else math.clamp(1 - num(p.refineLeft) / job.seconds, 0.03, 1))
		local t = Box.text(card, {
			text = `+{Box.comma(job.scrap)} scrap{if job.mutationRoll then " and a rare part" else ""}`,
			px = 34,
			font = Art.Display,
			color = Art.White,
			x = C,
			pos = UDim2.fromOffset(20, 256),
			size = UDim2.new(1, -40, 0, 50),
			z = 4,
		})
		if done then
			Box.button(card, {
				text = "BREAK IT OUT",
				px = 46,
				color = "red",
				pos = UDim2.new(0.5, 0, 0, 336),
				size = UDim2.fromOffset(460, 100),
				anchor = Vector2.new(0.5, 0),
				z = 6,
				name = "ClaimSmelt",
				sound = "stamp",
				click = function()
					send("claimRefine")
					Sfx.play("reward")
				end,
			})
		else
			local left = Box.text(card, {
				text = "",
				px = 46,
				font = Art.Display,
				color = Art.Orange,
				x = C,
				pos = UDim2.fromOffset(20, 336),
				size = UDim2.new(1, -40, 0, 64),
				z = 4,
			})
			ticking(left, num(p.refineLeft), "%s left")
			t.TextColor3 = Art.White
		end
	else
		for i, job in Config.Refinery.Jobs do
			local card = mould(f, 34 + (i - 1) * 376, job)
			Box.button(card, {
				text = Calendar.fmt(job.seconds),
				px = 34,
				color = if job.mutationRoll then "yellow" else "red",
				pos = UDim2.fromOffset(24, 372),
				size = UDim2.new(1, -48, 0, 76),
				z = 6,
				name = "Smelt_" .. job.id,
				sound = "stamp",
				click = function()
					send("startRefine", { job = job.id })
				end,
			})
		end
	end
	-- the pity counter, in plain sight
	local strip = Box.frame(f, { pos = UDim2.fromOffset(34, 608), size = UDim2.fromOffset(PW - 68, 118), z = 4 })
	Box.panel(strip, "card", { size = UDim2.new(1, 6, 1, 8) })
	Box.text(strip, {
		text = "RARE PART DROP",
		px = 28,
		font = Art.Display,
		pos = UDim2.fromOffset(28, 14),
		size = UDim2.fromOffset(420, 40),
		z = 4,
	})
	local pity, pityMax = num(p.pity), math.max(1, num(p.pityMax))
	Box.text(strip, {
		text = if pity >= pityMax - 1 then "Certain in your next fight" else `Certain within {pityMax - pity} fights`,
		px = 20,
		color = BROWN,
		pos = UDim2.fromOffset(28, 56),
		size = UDim2.fromOffset(460, 34),
		z = 4,
	})
	for i = 1, pityMax do
		local cell = Box.frame(
			strip,
			{ pos = UDim2.fromOffset(500 + (i - 1) * 58, 34), size = UDim2.fromOffset(46, 50), z = 4 },
			if i <= pity then Art.Violet else rgb(206, 196, 174)
		)
		Box.outline(cell, 3.5)
	end
end

-- ---------------------------------------------------------------- ORDERS
local function drawOrders(f: Frame, p: Payload)
	local rank = math.max(1, num(p.rank))
	sheetTitle(f, "ORDERS", `Rank {rank}   {Box.comma(num(p.wins))} wins   {Box.comma(num(p.kills))} wrecks`)
	-- the rank track: one part per rank on a runner
	local track = Box.frame(f, { pos = UDim2.fromOffset(34, 104), size = UDim2.fromOffset(PW - 68, 256), z = 4 })
	Box.panel(track, "card", { size = UDim2.new(1, 6, 1, 8) })
	local n = #Config.Unlocks
	local step = (PW - 68 - 40) / n
	local wire =
		Box.frame(track, { pos = UDim2.fromOffset(20, 40), size = UDim2.new(1, -40, 0, 14), z = 3 }, rgb(200, 190, 168))
	Box.outline(wire, 3.5)
	local first = Config.Unlocks[1].rank
	local along = math.clamp((rank - first + 0.5 + num(p.xpInto) / math.max(1, num(p.xpNeed))) / n, 0, 1)
	Box.frame(track, { pos = UDim2.fromOffset(20, 40), size = UDim2.new(along, -40 * along, 0, 14), z = 4 }, Art.Red)
	for i, u in Config.Unlocks do
		local x = 20 + (i - 0.5) * step
		local got = rank >= u.rank
		local nxt = u.rank == rank + 1
		local dot = Box.frame(
			track,
			{ pos = UDim2.fromOffset(x, 47), size = UDim2.fromOffset(50, 50), anchor = Vector2.new(0.5, 0.5), z = 5 },
			if got then Art.Red elseif nxt then Art.Yellow else rgb(226, 218, 198)
		)
		Box.corner(dot, 25)
		Box.outline(dot, 4)
		Box.text(dot, {
			text = tostring(u.rank),
			px = 26,
			font = Art.Display,
			color = if got then Art.White else Art.Black,
			x = C,
			z = 6,
		})
		local cell = Box.panel(track, if nxt then "yellowcard" else "well", {
			pos = UDim2.fromOffset(x, if nxt then 74 else 82),
			size = UDim2.fromOffset(if nxt then step + 4 else step - 14, if nxt then 174 else 158),
			anchor = Vector2.new(0.5, 0),
			z = 4,
		})
		local v = Doll.part(
			cell,
			u.blocks[1],
			{ pos = UDim2.fromScale(0.5, 0), size = UDim2.fromOffset(112, 100), anchor = Vector2.new(0.5, 0), z = 5 }
		)
		if not got and not nxt then
			v.ImageColor3 = rgb(36, 38, 54)
		end
		Box.text(cell, {
			text = Config.Blocks[u.blocks[1]].name,
			px = 18,
			x = C,
			fit = true,
			pos = UDim2.fromOffset(8, 98),
			size = UDim2.new(1, -16, 0, 26),
			z = 5,
		})
		local extra = if u.feature == "paint"
			then "+ sprays"
			elseif u.feature == "publish" then "+ sell kits"
			elseif u.feature == "raids" then "+ the titan"
			else ""
		Box.text(cell, {
			text = extra,
			px = 19,
			x = C,
			color = if nxt then Art.Black else Art.Red,
			pos = UDim2.fromOffset(6, 122),
			size = UDim2.new(1, -12, 0, 24),
			z = 5,
		})
	end
	-- the weekly stamp card
	local w = p.weekly or {}
	local wins, goal = num(w.wins), math.max(1, num(p.weeklyGoal))
	local week = Box.frame(f, { pos = UDim2.fromOffset(34, 382), size = UDim2.fromOffset(560, 350), z = 4 })
	Box.panel(week, "card", { size = UDim2.new(1, 6, 1, 8) })
	Box.title(week, {
		text = "WEEK CARD",
		px = 40,
		color = Art.White,
		pos = UDim2.fromOffset(24, 10),
		size = UDim2.fromOffset(330, 54),
		z = 4,
	})
	ticking(
		Box.text(week, {
			text = "",
			px = 20,
			color = BROWN,
			x = R,
			pos = UDim2.new(1, -250, 0, 14),
			size = UDim2.fromOffset(226, 28),
			z = 4,
		}),
		num(p.world and p.world.nextWeekIn),
		"%s left"
	)
	Box.text(week, {
		text = "Win a fight, stamp a box",
		px = 20,
		color = BROWN,
		x = R,
		pos = UDim2.new(1, -350, 0, 39),
		size = UDim2.fromOffset(326, 28),
		z = 4,
	})
	local per = math.ceil(goal / 3)
	for i = 1, goal do
		local cx, cy = (i - 1) % per, (i - 1) // per
		local cell = Box.panel(week, "well", {
			pos = UDim2.fromOffset(26 + cx * (508 / per), 74 + cy * 62),
			size = UDim2.fromOffset(508 / per - 10, 54),
			z = 4,
		})
		if i <= wins then
			local s = Box.title(
				cell,
				{ text = "WIN", bare = true, px = 26, color = Art.Red, x = C, z = 5, rot = -8 + (i * 37) % 15 }
			)
			s.TextColor3 = Art.Red
		else
			Box.text(cell, { text = tostring(i), px = 20, x = C, color = rgb(168, 154, 128), z = 5 })
		end
	end
	local claimed = w.claimed == true
	Box.button(week, {
		text = if claimed then "PAID OUT" else `TAKE {Box.comma(num(p.weeklyReward))} COINS`,
		px = 26,
		color = "yellow",
		pos = UDim2.fromOffset(26, 270),
		size = UDim2.new(1, -52, 0, 62),
		z = 6,
		name = "ClaimWeekly",
		sound = "stamp",
		click = function()
			send("claimWeekly")
		end,
	}).set(not claimed and wins >= goal)
	-- the titan
	local can = rank >= Config.Raid.UnlockRank
	local raid = Box.frame(f, { pos = UDim2.fromOffset(614, 382), size = UDim2.fromOffset(PW - 648, 224), z = 4 })
	Box.panel(raid, "redprint", { size = UDim2.new(1, 6, 1, 8) })
	Box.title(raid, {
		text = "TITAN HUNT",
		px = 46,
		color = Art.Yellow,
		pos = UDim2.fromOffset(24, 12),
		size = UDim2.new(1, -48, 0, 58),
		z = 4,
	})
	Box.text(raid, {
		text = `Eight mechs against one walking titan. Break its joints, then its core.`,
		px = 20,
		color = Art.White,
		wrap = true,
		pos = UDim2.fromOffset(26, 70),
		size = UDim2.new(1, -52, 0, 60),
		z = 4,
	})
	Box.button(raid, {
		text = if can then "HUNT" else `RANK {Config.Raid.UnlockRank}`,
		px = 36,
		color = "yellow",
		pos = UDim2.fromOffset(24, 138),
		size = UDim2.new(1, -48, 0, 68),
		z = 6,
		name = "Raid",
		sound = "stamp",
		click = function()
			Menu.close()
			send("raid")
		end,
	}).set(can)
	local lab = Box.frame(f, { pos = UDim2.fromOffset(614, 626), size = UDim2.fromOffset(PW - 648, 106), z = 4 })
	Box.panel(lab, "blueprint", { size = UDim2.new(1, 6, 1, 8) })
	Box.title(lab, {
		text = "NIGHT LAB",
		px = 32,
		color = Art.White,
		pos = UDim2.fromOffset(24, 8),
		size = UDim2.fromOffset(260, 46),
		z = 4,
	})
	Box.text(lab, {
		text = if p.labOpen
			then "Hover pads and self-firing guns"
			else `Opens on day {Config.Events.LabDay} at rank {Config.Events.LabRank}. Hover pads.`,
		px = 19,
		color = Art.White,
		fit = true,
		pos = UDim2.fromOffset(26, 56),
		size = UDim2.new(1, -48, 0, 34),
		z = 4,
	})
	Box.text(lab, {
		text = if p.labOpen then "OPEN" else `DAY {num(p.day)}`,
		px = 28,
		font = Art.Display,
		color = Art.Yellow,
		x = R,
		pos = UDim2.new(1, -226, 0, 12),
		size = UDim2.fromOffset(200, 40),
		z = 4,
	})
end

-- ---------------------------------------------------------------- EXTRAS
local SHOP: { [string]: { string } } = {
	slot = { "ONE MORE SHELF", "Room for another kit" },
	bay = { "SPARE BAY", "Change kit when you respawn" },
	paint_magma = { "MAGMA CHROME", "Spray for the bench" },
	paint_arctic = { "ARCTIC CAMO", "Spray for the bench" },
	raidpass = { "HUNTER TROPHIES", "Decals for titan hunters" },
}
local function drawExtras(f: Frame, p: Payload)
	sheetTitle(f, "EXTRAS", "Looks and room. Never power.")
	for i, item in Config.Shop do
		local wide = i > 3
		local col = if wide then i - 4 else i - 1
		local w = if wide then 544 else 354
		local card = Box.frame(f, {
			pos = UDim2.fromOffset(34 + col * (w + 22), if wide then 430 else 112),
			size = UDim2.fromOffset(w, 294),
			z = 4,
		})
		Box.panel(card, "card", { size = UDim2.new(1, 6, 1, 8) })
		local art = Box.frame(card, { pos = UDim2.fromOffset(12, 12), size = UDim2.new(1, -24, 0, 126), z = 2 }, FIELD)
		art.ClipsDescendants = true
		Box.outline(art, 3.5)
		local a, b = Art.BlueDeep, Art.Blue
		if item.id == "paint_magma" then
			a, b = rgb(120, 24, 10), rgb(255, 90, 30)
		elseif item.id == "paint_arctic" then
			a, b = rgb(96, 140, 176), rgb(196, 226, 246)
		elseif item.kind == "pass" then
			a, b = Art.RedDeep, Art.Red
		end
		Box.bands(art, {}, 118, { { a, 0.25 }, { b, 0.6 }, { Art.Yellow, 0.65 }, { Art.White, 0.69 }, { FIELD, 1 } })
		icon(
			art,
			if item.kind == "slot"
				then "gift-box"
				elseif item.kind == "bay" then "hammer-code"
				elseif item.kind == "paint" then "paint-bucket"
				else "trophy",
			84,
			Art.White,
			UDim2.fromScale(0.5, 0.5),
			4
		)
		local words = SHOP[item.id] or { string.upper(item.label), "" }
		Box.text(card, {
			text = words[1],
			px = 26,
			font = Art.Display,
			x = C,
			fit = true,
			pos = UDim2.fromOffset(12, 146),
			size = UDim2.new(1, -24, 0, 36),
			z = 4,
		})
		Box.text(card, {
			text = words[2],
			px = 19,
			color = BROWN,
			x = C,
			pos = UDim2.fromOffset(12, 180),
			size = UDim2.new(1, -24, 0, 28),
			z = 4,
		})
		local owned = (p.owned or {})[if item.kind == "bay"
			then "bay"
			elseif item.kind == "pass" then "raidpass"
			else item.id] == true
		local full = item.kind == "slot" and num(p.maxSlots) >= 8
		Box.button(card, {
			text = if owned then "YOURS" elseif full then "SHELF FULL" else item.price,
			px = 28,
			color = "blue",
			pos = UDim2.fromOffset(22, 216),
			size = UDim2.new(1, -44, 0, 62),
			z = 6,
			name = "Shop_" .. item.id,
			sound = "coin",
			click = function()
				send("buyShop", { itemId = item.id })
			end,
		}).set(not owned and not full)
	end
end

-- ---------------------------------------------------------------- the box itself
local function keys(t: any): string
	local out: { string } = {}
	for k, v in t or {} do
		if v then
			table.insert(out, tostring(k))
		end
	end
	table.sort(out)
	return table.concat(out, ",")
end

local PAGES: { Page } = {
	{
		id = "shelf",
		name = "SHELF",
		icon = "cube-vertexes",
		skin = "blueprint",
		sign = function(p: Payload): string
			local s = `{p.active}{p.useRental}{num(p.coins) >= Config.Market.RentCost}{p.rank}`
			for _, x in p.slots or {} do
				s ..= x.name .. x.code
			end
			if p.rental then
				s ..= p.rental.name .. p.rental.left
			end
			if p.listing then
				s ..= p.listing.name .. p.listing.rentals .. p.listing.pending
			end
			return s .. #(p.market or {})
		end,
		draw = drawShelf,
	},
	{
		id = "trader",
		name = "TRADER",
		icon = "building-store",
		skin = "blueprint",
		sign = function(p: Payload): string
			local o = p.merchant and p.merchant.offers and p.merchant.offers[1]
			return `{p.coins}{if o then o.id else ""}{keys(p.bought)}`
		end,
		draw = drawTrader,
	},
	{
		id = "smelter",
		name = "SMELTER",
		icon = "flame",
		skin = "redprint",
		sign = function(p: Payload): string
			return `{p.refineStatus}{(p.refine or {}).job}{p.pity}`
		end,
		draw = drawSmelter,
	},
	{
		id = "orders",
		name = "ORDERS",
		icon = "clipboard-pencil",
		skin = "blueprint",
		sign = function(p: Payload): string
			return `{p.xp}{(p.weekly or {}).wins}{(p.weekly or {}).claimed}{p.day}{p.labOpen}`
		end,
		draw = drawOrders,
	},
	{
		id = "extras",
		name = "EXTRAS",
		icon = "paint-bucket",
		skin = "blueprint",
		sign = function(p: Payload): string
			return `{keys(p.owned)}{p.maxSlots}`
		end,
		draw = drawExtras,
	},
}

local function draw(force: boolean?)
	if not open or profile.rank == nil then
		return
	end
	for _, pg in PAGES do
		if pg.id == tab then
			local sig = pg.id .. pg.sign(profile)
			if sig == drawn and not force then
				-- same page: only the clocks moved
				return
			end
			local turned = string.sub(drawn, 1, #pg.id) ~= pg.id
			drawn = sig
			clockAt = os.clock()
			table.clear(clocks)
			Box.clear(page)
			Box.panel(page, pg.skin, { size = UDim2.new(1, 8, 1, 10) })
			Box.texture(page, "grid", 14)
			pg.draw(page, profile)
			if turned then
				page.Position = UDim2.fromOffset(276, 90)
				Motion.spring(page, { Position = UDim2.fromOffset(276, 62) }, 5, 0.6)
			end
		end
	end
	for id, t in tabs do
		local on = id == tab
		Box.skin(t.face, if on then "b-yellow" else "b-cream")
		Motion.spring(t.root, { Position = UDim2.fromOffset(if on then 30 else 14, t.root.Position.Y.Offset) }, 6, 0.55)
		t.dot.Visible = Menu.wants(id)
	end
end

function Menu.wants(id: string): boolean
	local p = profile
	if id == "smelter" then
		return p.refineStatus == "done"
	elseif id == "orders" then
		local w = p.weekly
		return w ~= nil and w.claimed ~= true and num(w.wins) >= math.max(1, num(p.weeklyGoal))
	elseif id == "shelf" then
		return p.listing ~= nil and num(p.listing.pending) > 0
	end
	return false
end

function Menu.updateProfile(p: Payload)
	profile = p
	draw()
end

-- Set by Main: clear the desk while the box is open, and swap a bay for a fresh kit.
Menu.OnOpen = function(_: boolean) end
Menu.OnNewKit = function() end

function Menu.isOpen(): boolean
	return open
end

local function ensureBuilt()
	if built then
		return
	end
	built = true
	gui = Screen.layer("Menu", 30, true)
	gui.Enabled = false
	local shade = Instance.new("TextButton")
	shade.Name = "Shade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = rgb(14, 16, 34)
	shade.BorderSizePixel = 0
	shade.Size = UDim2.fromScale(1, 1)
	shade.Parent = gui
	shade.Activated:Connect(function()
		Menu.close()
	end)
	sheet = Box.sheet(gui)
	local spine = Box.frame(sheet, { pos = UDim2.fromOffset(6, 62), size = UDim2.fromOffset(254, 748), z = 2 })
	-- On a phone the name shrinks and drops, clear of Roblox's own two buttons.
	local plate = Box.frame(spine, { size = UDim2.fromOffset(254, 142), z = 4 })
	local plateSize = Instance.new("UIScale")
	plateSize.Parent = plate
	Screen.onLayout(function()
		plateSize.Scale = if Screen.compact() then 0.62 else 1
		plate.Position = if Screen.compact() then UDim2.fromOffset(40, 46) else UDim2.new()
	end)
	Box.title(plate, {
		text = "THE\nBOX",
		px = 74,
		color = Art.Yellow,
		line = 0.8,
		pos = UDim2.fromOffset(18, 0),
		size = UDim2.new(1, -20, 0, 142),
		z = 4,
		rot = -5,
	})
	for i, pg in PAGES do
		local b = Box.button(spine, {
			text = pg.name,
			px = 27,
			color = "cream",
			pos = UDim2.fromOffset(14, 158 + (i - 1) * 94),
			size = UDim2.fromOffset(226, 80),
			z = 3,
			name = "Page_" .. pg.id,
			sound = "tap",
			click = function()
				tab = pg.id
				draw()
			end,
		})
		b.label.Position = UDim2.fromOffset(66, 0)
		b.label.Size = UDim2.new(1, -72, 1, -2)
		b.label.TextXAlignment = Enum.TextXAlignment.Left
		icon(b.face, pg.icon, 38, Art.Black, UDim2.new(0, 38, 0.46, 0), 5)
		local dot = Box.badge(b.root, "!", "", Art.Red, {
			pos = UDim2.new(1, -8, 0, 6),
			size = UDim2.fromOffset(44, 44),
			anchor = Vector2.new(0.5, 0.5),
			rot = 8,
			z = 9,
		})
		dot.Visible = false
		tabs[pg.id] = { root = b.root :: any, face = b.face, dot = dot }
	end
	Box.button(spine, {
		text = "BACK",
		px = 27,
		color = "red",
		key = "TAB",
		pos = UDim2.fromOffset(14, 654),
		size = UDim2.fromOffset(226, 80),
		z = 3,
		name = "CloseMenu",
		sound = "back",
		click = function()
			Menu.close()
		end,
	})
	page = Box.frame(sheet, { pos = UDim2.fromOffset(276, 62), size = UDim2.fromOffset(PW, 748), z = 2, name = "Page" })
	local last = 0
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if not open or now - last < 0.5 then
			return
		end
		last = now
		for _, c in clocks do
			c.label.Text = string.format(c.form, Calendar.fmt(math.max(0, c.left - (now - clockAt))))
		end
	end)
end

function Menu.show(id: string?)
	ensureBuilt()
	if id then
		tab = id
	else
		for _, pg in PAGES do
			if Menu.wants(pg.id) then
				tab = pg.id
				break
			end
		end
	end
	open = true
	Menu.OnOpen(true)
	gui.Enabled = true
	drawn = ""
	Sfx.play("open")
	local shade = gui:FindFirstChild("Shade") :: Frame
	shade.BackgroundTransparency = 1
	Motion.tween(shade, 0.2, { BackgroundTransparency = 0.3 })
	sheet.Position = UDim2.fromScale(0.5, 1.4)
	Motion.spring(sheet, { Position = UDim2.fromScale(0.5, 0.5) }, 4, 0.72)
	draw(true)
end

function Menu.close(instant: boolean?)
	if not open or not built then
		return
	end
	open = false
	Menu.OnOpen(false)
	drawn = ""
	if instant then
		gui.Enabled = false
		Box.clear(page)
		return
	end
	Sfx.play("back")
	Motion.tween(gui:FindFirstChild("Shade") :: Frame, 0.16, { BackgroundTransparency = 1 })
	Motion.spring(sheet, { Position = UDim2.fromScale(0.5, 1.5) }, 3.4, 1)
	task.delay(0.24, function()
		if not open then
			gui.Enabled = false
			Box.clear(page)
		end
	end)
end

function Menu.toggle()
	if open then
		Menu.close()
	else
		Menu.show()
	end
end

function Menu.init(cb: (string, Payload?) -> ())
	send = cb
end

return Menu
