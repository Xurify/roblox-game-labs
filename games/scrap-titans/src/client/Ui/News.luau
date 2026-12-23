--!strict
-- News from the server, printed as decal strips that peel in at the left edge, and the card that
-- greets a returning builder.
local Art = require(script.Parent.Parent.Art)
local Box = require(script.Parent.Box)
local Diagram = require(script.Parent.Diagram)
local Icons = require(script.Parent.Parent.Kit.Icons)
local Look = require(script.Parent.Parent.Mech.Look)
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

-- One strip at a time: the next one waits until the last has gone.
local function nextUp()
	if #live == 0 and not News.Quiet then
		local n = table.remove(waiting, 1)
		if n then
			News.push(n.kind, n.text)
		end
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
			nextUp()
		end)
		settle()
	end
end

-- News about the same event replaces itself, so "it began" never hangs beside "it is over".
local function topic(text: string): string?
	local t = string.upper(text)
	return if string.find(t, "RAMPAGE", 1, true)
		then "rampage"
		elseif string.find(t, "STORM", 1, true) then "storm"
		else nil
end

function News.push(kind: string, text: string)
	local about = topic(text)
	if about then
		for _, f in table.clone(live) do
			if f:GetAttribute("Topic") == about then
				drop(f)
			end
		end
		for i = #waiting, 1, -1 do
			if topic(waiting[i].text) == about then
				table.remove(waiting, i)
			end
		end
	end
	for _, n in waiting do
		if n.text == text then
			return
		end
	end
	-- "You can't do that" answers a press, so it never queues behind other news.
	if kind == "warn" and not News.Quiet then
		for _, f in table.clone(live) do
			drop(f)
		end
	end
	if News.Quiet or #live > 0 then
		if #waiting < 4 then
			table.insert(waiting, { kind = kind, text = text })
		end
		return
	end
	local l = LOOK[kind] or LOOK.info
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
	f:SetAttribute("Topic", about)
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
		task.delay(0.8, nextUp)
	end
end

-- With the box open the strips run along the top edge, clear of its logo and heading.
function News.lift(on: boolean)
	local f = host.Parent :: Frame
	f.Position = if on then UDim2.fromOffset(124, 20) else UDim2.fromOffset(0, 96)
end

-- Takes the strips down: the results page says all of it better.
function News.hush()
	waiting = {}
	for _, f in table.clone(live) do
		drop(f)
	end
end

-- The card that greets a returning builder: the sparring match their machine had while they were
-- out, on the left of the yard. It never covers BATTLE and puts itself away.
local shutCard: (() -> ())? = nil
local onRefit: ((payload: { [string]: any }) -> ())? = nil

function News.put()
	if shutCard then
		shutCard()
	end
end

function News.refit(payload: { [string]: any })
	if onRefit then
		onRefit(payload)
	end
end

local function gone(secs: number): string
	local h = math.floor(secs / 3600)
	if h >= 48 then
		return `{h // 24} DAYS`
	elseif h >= 1 then
		return if h == 1 then "AN HOUR" else `{h} HOURS`
	end
	return `{math.max(1, math.floor(secs / 60))} MINUTES`
end

function News.welcome(p: { [string]: any }, send: (string, { [string]: any }?) -> ())
	News.put()
	local fight = p.fight :: { [string]: any }?
	local rows: { { string } } = {}
	if p.refineReady then
		table.insert(rows, { "gift-box", "Your smelt is done", "In the box" })
	end
	if (tonumber(p.rentals) or 0) > 0 then
		table.insert(
			rows,
			{ "circle-star", `{p.rentals} bots rented {p.listingName or "your kit"}`, `+{p.royaltyCoins or 0} coins` }
		)
	end
	if fight == nil and #rows == 0 then
		return
	end
	local g = Screen.layer("Welcome", 40, true)
	local sheet = Box.sheet(g)
	local PW, PH = 600, 440
	local x0 = if fight then PW + 38 else 26
	local W, H = x0 + 474, if fight then PH + 32 else 250 + #rows * 58
	local card = Box.frame(sheet, {
		pos = UDim2.fromOffset(40 + W / 2, 82 + H / 2),
		size = UDim2.fromOffset(W, H),
		anchor = Vector2.new(0.5, 0.5),
	})
	Box.panel(card, "card", { size = UDim2.new(1, 8, 1, 10) })
	local shut = false
	local stamp = 0
	local function close()
		if shut then
			return
		end
		shut = true
		shutCard, onRefit = nil, nil
		if (tonumber(p.royaltyCoins) or 0) > 0 then
			send("claimRoyalties")
		end
		Motion.tween(
			card,
			0.18,
			{ Position = UDim2.fromOffset(40 + W / 2, -H) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		task.delay(0.22, function()
			g:Destroy()
		end)
	end
	shutCard = close
	local function linger(secs: number)
		stamp += 1
		local mine = stamp
		task.delay(secs, function()
			if stamp == mine then
				close()
			end
		end)
	end
	linger(if fight then 30 else 14)

	Box.bands(
		card,
		{ pos = UDim2.fromOffset(x0, 16), size = UDim2.fromOffset(458, 92) },
		100,
		{ { Art.RedDeep, 0.2 }, { Art.Red, 0.72 }, { Art.White, 0.76 }, { Art.Blue, 1 } }
	)
	Box.title(card, {
		text = "WELCOME BACK",
		px = 44,
		color = Art.Yellow,
		rot = -2,
		z = 4,
		pos = UDim2.fromOffset(x0 + 16, 24),
		size = UDim2.fromOffset(380, 70),
	})
	local y = 122
	local function say(text: string, px: number, h: number, font: any?, color: Color3?)
		Box.text(card, {
			text = text,
			px = px,
			font = font,
			color = color,
			fit = true,
			wrap = true,
			pos = UDim2.fromOffset(x0 + 4, y),
			size = UDim2.fromOffset(450, h),
			z = 4,
		})
		y += h + 2
	end
	local main: Box.Button? = nil
	local press: () -> () = close
	local function button(text: string, under: string?, color: string)
		if main then
			main.root:Destroy()
		end
		local b = Box.button(card, {
			text = text,
			px = 30,
			color = color,
			pos = UDim2.new(0, x0, 1, -20),
			size = UDim2.fromOffset(458, 92),
			anchor = Vector2.new(0, 1),
			z = 9,
			name = "Homecoming",
			sound = "stamp",
			click = function()
				press()
			end,
		})
		b.label.TextScaled = true
		local cap = Instance.new("UITextSizeConstraint")
		cap.MaxTextSize = 32
		cap.Parent = b.label
		if under then
			b.label.Size = UDim2.new(1, -24, 0, 52)
			b.label.Position = UDim2.fromOffset(12, 4)
			Box.text(b.face, {
				text = under,
				px = 18,
				color = b.label.TextColor3,
				x = Enum.TextXAlignment.Center,
				fit = true,
				pos = UDim2.fromOffset(12, 54),
				size = UDim2.new(1, -24, 0, 26),
				z = 3,
			})
		end
		Motion.enter(b.root, 0.5, 3.6, 0.5)
		main = b
	end

	if fight then
		local own = fight.own
		local paper = Box.frame(
			card,
			{ pos = UDim2.fromOffset(16, 16), size = UDim2.fromOffset(PW, PH), z = 3 },
			rgb(238, 233, 214)
		)
		paper.ClipsDescendants = true
		local grid = Box.texture(paper, "grid", 0)
		grid.ImageColor3 = rgb(96, 140, 210)
		grid.ImageTransparency = 0.35
		Box.outline(paper, 4)
		local page: Frame? = nil
		local function leaf(big: string): Frame
			if page then
				page:Destroy()
			end
			local f = Box.frame(paper, { z = 4, name = "Page" })
			page = f
			local t = Box.title(f, {
				text = big,
				px = if #big > 20 then 30 else 38,
				color = Art.White,
				pos = UDim2.fromOffset(16, 10),
				size = UDim2.fromOffset(PW - 32, 52),
				z = 9,
			})
			Motion.enter(t, 0.7, 4, 0.55)
			return f
		end
		local worst: any = nil
		for _, q in own.report.parts do
			if q.zone == own.report.lead then
				worst = q
			end
		end
		Diagram.case(
			leaf(
				if worst == nil
					then "NOT A SCRATCH ON IT"
					elseif worst.first then `{worst.label} WENT FIRST`
					else `{worst.label} TOOK {worst.share}%`
			),
			own,
			PW,
			PH
		)
		local pilot = string.upper(tostring(fight.pilot))
		say(`WHILE YOU WERE OUT FOR {gone(tonumber(p.away) or 0)}`, 20, 26, nil, rgb(48, 38, 34))
		say(
			`{string.upper(tostring(own.name))} {if fight.draw
				then "TIED WITH"
				elseif fight.won then "BEAT"
				else "LOST TO"} {pilot}`,
			32,
			70,
			Art.Display
		)
		say(
			`{math.max(1, math.floor((tonumber(fight.secs) or 0) + 0.5))} s of sparring against {fight.mech}, worked out from both blueprints. Nothing at stake.`,
			18,
			48,
			nil,
			rgb(48, 38, 34)
		)
		y += 6
		local function challenge()
			button(
				`FIGHT {pilot}`,
				if p.doubleWin then "First win today pays double" else "The same mech, for real",
				"red"
			)
			press = function()
				send("rematch")
				close()
			end
		end
		local refit = fight.refit
		if refit then
			local why = "Weakest joint."
			for _, q in own.report.parts do
				if q.zone == refit.zone then
					why = if q.first then "It fell first." elseif q.lost then "It came off." else `It took {q.share}%.`
				end
			end
			button(
				`{if refit.kind == "cover" then "SHIELD" else "BRACE"} YOUR {refit.label}`,
				`{why} Tears off at {Box.comma(refit.before)}. After this: {Box.comma(refit.after)}.`,
				"yellow"
			)
			press = function()
				press = function() end
				send("refit")
				linger(30)
				task.delay(2.5, function()
					if not shut and onRefit then
						onRefit = nil
						challenge()
					end
				end)
			end
			onRefit = function(payload: { [string]: any })
				onRefit = nil
				if payload.ok == true and type(payload.blocks) == "table" then
					local f = leaf(`{refit.label} {if refit.kind == "cover" then "SHIELDED" else "BRACED"}`)
					Diagram.fixed(f, payload.blocks :: any, Look.scheme("Scrapper", "own"), refit.op, PW, PH, function()
						Motion.pop(card, -0.03)
					end)
				end
				task.delay(0.55, function()
					if not shut then
						challenge()
					end
				end)
			end
		else
			challenge()
		end
	else
		button("COLLECT", nil, "red")
	end
	for _, r in rows do
		local row = Box.panel(card, "well", { pos = UDim2.fromOffset(x0, y), size = UDim2.fromOffset(458, 50), z = 4 })
		y += 56
		local ic = Icons.make(row, r[1], 28, Art.Red, true)
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.Position = UDim2.new(0, 30, 0.5, 0)
		ic.ZIndex = 5
		Box.text(row, {
			text = `{r[2]}. {r[3]}`,
			px = 20,
			fit = true,
			pos = UDim2.fromOffset(58, 4),
			size = UDim2.new(1, -72, 1, -8),
			z = 5,
		})
	end
	Box.button(card, {
		text = "X",
		px = 28,
		color = "cream",
		pos = UDim2.new(1, -2, 0, 2),
		size = UDim2.fromOffset(64, 64),
		anchor = Vector2.new(0.5, 0.5),
		z = 12,
		name = "CloseWelcome",
		click = close,
	})
	Motion.enter(card, 0.6, 3.6, 0.55)
	Sfx.play("open")
end

function News.init()
	gui = Screen.layer("News", 50)
	host = Box.cluster(gui, Vector2.new(0, 0), UDim2.fromOffset(0, 96), 640, 200, 0.7)
end

return News
