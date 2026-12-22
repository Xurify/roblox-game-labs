--!strict
-- News from the server, printed as decal strips that peel in at the left edge, and the card that
-- greets a returning builder.
local Art = require(script.Parent.Parent.Art)
local Box = require(script.Parent.Box)
local Icons = require(script.Parent.Parent.Kit.Icons)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Screen = require(script.Parent.Parent.Kit.Screen)
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local News = {}
local rgb = Color3.fromRGB

local gui: ScreenGui
local host: Frame
local live: { Frame } = {}
local waiting: { { kind: string, text: string } } = {}
News.Quiet = false

local LOOK: { [string]: { look: string, icon: string, ink: Color3, stay: number, sound: string } } = {
	info = { look = "tag", icon = "bell", ink = Art.White, stay = 3.2, sound = "tick" },
	good = { look = "tag-blue", icon = "check-large", ink = Art.White, stay = 3.2, sound = "snap" },
	warn = { look = "tag-yellow", icon = "bell", ink = rgb(27, 27, 32), stay = 3.2, sound = "error" },
	rare = { look = "tag-red", icon = "circle-star", ink = Art.White, stay = 5, sound = "reward" },
	big = { look = "tag-red", icon = "flag", ink = Art.White, stay = 4.5, sound = "horn" },
}

local function settle()
	for i, f in live do
		Motion.spring(f, { Position = UDim2.fromOffset(0, (i - 1) * 62) }, 5, 0.7)
	end
end

local function drop(f: Frame)
	local at = table.find(live, f)
	if at then
		table.remove(live, at)
		Motion.tween(
			f,
			0.16,
			{ Position = f.Position - UDim2.fromOffset(620, 0) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		task.delay(0.2, function()
			f:Destroy()
		end)
		settle()
	end
end

function News.push(kind: string, text: string)
	if News.Quiet then
		if #waiting < 4 then
			table.insert(waiting, { kind = kind, text = text })
		end
		return
	end
	local l = LOOK[kind] or LOOK.info
	while #live >= 3 do
		drop(live[1])
	end
	local w = math.clamp(#text * 10.9 + 96, 260, 640)
	local f = Box.frame(host, { pos = UDim2.fromOffset(-w - 60, #live * 62), size = UDim2.fromOffset(w, 52) })
	Box.panel(f, l.look, {})
	local i = Icons.make(f, l.icon, 24, l.ink, true)
	i.AnchorPoint = Vector2.new(0.5, 0.5)
	i.Position = UDim2.new(0, 38, 0.5, 0)
	i.ZIndex = 3
	Box.text(f, {
		text = text,
		px = 19,
		color = l.ink,
		fit = true,
		wrap = true,
		pos = UDim2.fromOffset(62, 4),
		size = UDim2.new(1, -88, 1, -8),
		z = 3,
	})
	table.insert(live, f)
	Sfx.play(l.sound, { vol = 0.6 })
	settle()
	task.delay(l.stay, function()
		drop(f)
	end)
end

function News.quiet(on: boolean)
	News.Quiet = on
	if not on then
		local w = waiting
		waiting = {}
		for i, n in w do
			task.delay(0.6 + i * 0.35, News.push, n.kind, n.text)
		end
	end
end

-- Takes the strips down: the results page says all of it better.
function News.hush()
	waiting = {}
	for _, f in table.clone(live) do
		drop(f)
	end
end

function News.welcome(p: { [string]: any }, send: (string, { [string]: any }?) -> ())
	local g = Screen.layer("Welcome", 40, true)
	local shade = Box.frame(g, {}, rgb(30, 14, 26))
	shade.BackgroundTransparency = 1
	Motion.tween(shade, 0.25, { BackgroundTransparency = 0.45 })
	local sheet = Box.sheet(g)
	local W = 760
	local card = Box.frame(
		sheet,
		{ pos = UDim2.fromOffset(740, 420), size = UDim2.fromOffset(W, 470), anchor = Vector2.new(0.5, 0.5) }
	)
	Box.panel(card, "card", { size = UDim2.new(1, 8, 1, 10) })
	Box.bands(
		card,
		{ pos = UDim2.fromOffset(16, 16), size = UDim2.new(1, -32, 0, 118) },
		100,
		{ { Art.RedDeep, 0.2 }, { Art.Red, 0.72 }, { Art.White, 0.76 }, { Art.Blue, 1 } }
	)
	Box.title(card, {
		text = "WELCOME BACK",
		px = 66,
		color = Art.Yellow,
		x = Enum.TextXAlignment.Center,
		rot = -3,
		z = 4,
		pos = UDim2.fromOffset(0, 26),
		size = UDim2.new(1, 0, 0, 90),
	})
	local away = tonumber(p.away) or 0
	Box.text(card, {
		text = `Gone {if away >= 3600
			then `{math.floor(away / 3600)} hours`
			else `{math.max(1, math.floor(away / 60))} minutes`}. The yard kept working.`,
		px = 22,
		x = Enum.TextXAlignment.Center,
		pos = UDim2.fromOffset(20, 148),
		size = UDim2.new(1, -40, 0, 34),
		z = 3,
	})
	local rows: { { string } } = {}
	if p.refineReady then
		table.insert(rows, { "gift-box", "Smelt finished", "Open the box to collect it" })
	end
	if (tonumber(p.rentals) or 0) > 0 then
		table.insert(
			rows,
			{ "circle-star", `{p.rentals} pilots rented {p.listingName or "your kit"}`, `+{p.royaltyCoins or 0} coins` }
		)
	end
	if #rows == 0 then
		table.insert(rows, { "flag", "First win today pays double", "Scrap and XP" })
	end
	for i, r in rows do
		local row = Box.panel(
			card,
			"well",
			{ pos = UDim2.fromOffset(40, 196 + (i - 1) * 84), size = UDim2.new(1, -80, 0, 72), z = 3 }
		)
		local ic = Icons.make(row, r[1], 34, Art.Red, true)
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.Position = UDim2.new(0, 44, 0.5, 0)
		ic.ZIndex = 4
		Box.text(row, {
			text = r[2],
			px = 24,
			font = Art.Display,
			pos = UDim2.fromOffset(86, 8),
			size = UDim2.new(1, -100, 0, 30),
			z = 4,
		})
		Box.text(row, {
			text = r[3],
			px = 18,
			color = rgb(110, 90, 70),
			pos = UDim2.fromOffset(86, 38),
			size = UDim2.new(1, -100, 0, 26),
			z = 4,
		})
	end
	local shut = false
	local function close()
		if shut then
			return
		end
		shut = true
		if (tonumber(p.royaltyCoins) or 0) > 0 then
			send("claimRoyalties")
		end
		Motion.tween(shade, 0.15, { BackgroundTransparency = 1 })
		Motion.tween(
			card,
			0.16,
			{ Position = UDim2.fromOffset(740, 1300) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		task.delay(0.2, function()
			g:Destroy()
		end)
	end
	Box.button(card, {
		text = "COLLECT",
		px = 34,
		color = "red",
		pos = UDim2.new(0.5, 0, 1, -30),
		size = UDim2.fromOffset(320, 80),
		anchor = Vector2.new(0.5, 1),
		z = 5,
		name = "Collect",
		sound = "reward",
		click = close,
	})
	Motion.enter(card, 0.5, 3.6, 0.55)
	Sfx.play("open")
end

function News.init()
	gui = Screen.layer("News", 50)
	host = Box.cluster(gui, Vector2.new(0, 0), UDim2.fromOffset(0, 96), 640, 200, 0.7)
end

return News
