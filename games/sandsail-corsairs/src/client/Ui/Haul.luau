--!strict
-- Haul: the last page of a voyage. A torn comic page slams in, the loot counts up and flies to the purse.
local RunService = game:GetService("RunService")
local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Sfx = require(Client.Kit.Sfx)
local Stage = require(Client.Kit.Stage)
local Theme = require(Client.Theme)
local Corsairs = require(Client.Look.Corsairs)
local Inkship = require(script.Parent.Inkship)
local Page = require(script.Parent.Page)
local PortHud = require(script.Parent.PortHud)
local C = Theme.C

local Haul = {}
Haul.open = false

local canvas: Frame
local sail: () -> ()
local pending: any = nil

function Haul.create(parent: Frame, setSail: () -> ())
	canvas = parent
	sail = setSail
end

-- icons hop out of the page and land in the purse
local function fly(from: Vector2, icon: string, n: number)
	local target = PortHud.coinTarget(icon)
	if not target then
		return
	end
	local k = canvas:FindFirstChildOfClass("UIScale") :: UIScale?
	local s = if k then k.Scale else 1
	local origin = canvas.AbsolutePosition
	for i = 1, n do
		task.delay(i * 0.05, function()
			local im = Theme.icon(canvas, icon, 40, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 60 })
			local a = (from - origin) / s
			local mid = a + Vector2.new(math.random(-130, 130), math.random(-170, -60))
			local t0 = os.clock()
			local c: RBXScriptConnection
			c = RunService.RenderStepped:Connect(function()
				local t = math.min(1, (os.clock() - t0) / 0.7)
				local b = (target.AbsolutePosition + target.AbsoluteSize / 2 - origin) / s
				local e = t * t * (3 - 2 * t)
				local p = a:Lerp(mid, e):Lerp(mid:Lerp(b, e), e)
				im.Position = UDim2.fromOffset(p.X, p.Y)
				im.Rotation = t * 260
				if t >= 1 then
					c:Disconnect()
					im:Destroy()
					Motion.pop(target, 1.2)
					Sfx.play("ui_coin", { pitch = 0.9 + i * 0.05, vol = 0.6 })
				end
			end)
		end)
	end
end

function Haul.level(data: any)
	if Haul.open then
		pending = data
		return
	end
	local box = Theme.frame(canvas, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromOffset(560, 300),
		ZIndex = 40,
	})
	Page.sunburst(box, C.saffron, 460, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 40,
	})
	Theme.letter(box, "RENOWN " .. tostring(data.level or 2), 84, C.cream, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromScale(1, 0.4),
		Rotation = -4,
		ZIndex = 42,
	}, 9, 7)
	if data.unlock then
		local text = tostring(data.unlock)
		Page.caption(box, text, 26, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.66),
			ZIndex = 43,
		})
	end
	Motion.enter(box, 0.2, 3.4, 0.45)
	Motion.shake(0.3)
	Sfx.play("level")
	task.delay(2.8, function()
		Motion.tween(
			box,
			0.3,
			{ Position = UDim2.fromScale(0.5, -0.4) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		task.wait(0.35)
		box:Destroy()
	end)
end

-- The last beat of the hold: the whole page goes saffron before anything is counted.
function Haul.home()
	local f = Theme.frame(canvas, {
		Name = "HomePage",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.3, 1.3),
		BackgroundColor3 = C.saffron,
		BackgroundTransparency = 0,
		ClipsDescendants = true,
		ZIndex = 70,
	})
	-- a drawn sun: shapes stay sharp at any size, a picture blown up this far does not
	local sun = Theme.frame(f, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(780, 780),
		BackgroundColor3 = C.sun,
		BackgroundTransparency = 0,
		ZIndex = 71,
	})
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = sun
	local rim = Instance.new("UIStroke")
	rim.Color = C.ink
	rim.Thickness = 9
	rim.Parent = sun
	Motion.enter(sun, 0.3, 3, 0.6)
	Theme.tone(f, C.coral, 0.75, { Size = UDim2.fromScale(1, 1), ZIndex = 72 })
	-- text size stops at 100, so the page-filling word is scaled up
	local big = Theme.frame(f, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(600, 200),
		ZIndex = 73,
	})
	local blow = Instance.new("UIScale")
	blow.Scale = 2.8
	blow.Parent = big
	local word = Theme.letter(big, "HOME!", 100, C.cream, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Rotation = -6,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 73,
	}, 7, 6)
	Motion.enter(word, 2.4, 5, 0.5)
	Motion.shake(0.7)
	Sfx.play("home")
	task.delay(1.35, function()
		Motion.tween(
			f,
			0.35,
			{ Position = UDim2.fromScale(0.5, -1), Rotation = -4 },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		task.wait(0.4)
		f:Destroy()
	end)
end

function Haul.show(data: any)
	if Haul.open then
		return
	end
	Haul.open = true
	local won = data.outcome == "extracted"
	local turned = data.outcome == "turned"
	local lost = not won and not turned
	local res = data.result or {}
	local value = tonumber(data.value) or tonumber(res.value) or 0
	local lying = tonumber(data.lying) or 0
	local live = true
	local dim = Theme.frame(canvas, {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = if lost then C.plumDeep else C.skyDeep,
		BackgroundTransparency = 1,
		Active = true,
		ZIndex = 20,
	})
	Motion.tween(dim, 0.25, { BackgroundTransparency = 0.35 })
	Theme.tone(dim, C.ink, 0.6, { Size = UDim2.fromScale(1, 1), ZIndex = 20 })
	local page = Theme.panel(dim, "box2", C.cream, {
		Name = "HaulPage",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.53),
		Size = UDim2.fromOffset(1080, 640),
		ZIndex = 21,
	})

	-- 1. the truth, drawn: how it ended
	local pic, holder = Page.picture(page, if lost then C.plum elseif won then C.saffron else C.sky, {
		Position = UDim2.fromOffset(34, 34),
		Size = UDim2.fromOffset(410, 566),
		ZIndex = 22,
	})
	Page.sunburst(pic, if lost then C.plumDeep elseif won then C.sun else C.skyDeep, 560, {
		Position = UDim2.fromScale(0.46, 0.45),
		Size = UDim2.fromOffset(440, 560),
	})
	local truth: string
	if lost then
		local side = if string.find(tostring(data.truth or ""), "left") then -1 else 1
		Theme.panel(pic, "block", C.dune, {
			Position = UDim2.fromOffset(6, 400),
			Size = UDim2.fromOffset(388, 150),
			ZIndex = 24,
		})
		local ship = Inkship.new(pic, 0.7, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromOffset(200, 486),
			ZIndex = 25,
		})
		ship.fold(side)
		task.spawn(function()
			-- smoke off the deck
			local puffs: { Frame } = {}
			for i = 1, 7 do
				local p = Theme.frame(pic, {
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundTransparency = 0,
					BackgroundColor3 = if i % 2 == 0 then C.plumDeep else C.ink,
					ZIndex = 24,
				})
				local r = Instance.new("UICorner")
				r.CornerRadius = UDim.new(1, 0)
				r.Parent = p
				puffs[i] = p
			end
			while live and pic.Parent do
				for i, p in puffs do
					local u = (os.clock() * 0.16 + i / 7) % 1
					local d = 16 + u * 74
					p.Size = UDim2.fromOffset(d, d)
					p.Position = UDim2.fromOffset(250 + u * 90 + math.sin(u * 9 + i) * 8, 330 - u * 380)
					p.BackgroundTransparency = math.clamp((u - 0.6) * 2.5, 0, 1)
				end
				task.wait()
			end
		end)
		truth = tostring(data.truth or "The desert took the legs.")
	else
		local m = Corsairs.portrait("captain")
		if m then
			Stage.show(holder, m, { yaw = 200, pitch = 4, zoom = 1.02, spin = 0 })
			m:Destroy()
		end
		local mins = math.max(1, math.floor((tonumber(data.seconds) or 0) / 60 + 0.5))
		truth = if turned
			then string.format("Turned back after %d min with half the hold", mins)
			elseif data.reclaimed then string.format("Home after %d min, last voyage's cargo and all", mins)
			else string.format("Home after %d min, every crate still aboard", mins)
	end
	local slip = Theme.panel(page, "card1", C.cream, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(239, 612),
		Size = UDim2.fromOffset(430, 104),
		Rotation = 1,
		ZIndex = 40,
	})
	Theme.text(slip, truth, 24, C.ink, {
		Name = "Truth",
		Position = UDim2.fromOffset(16, 6),
		Size = UDim2.new(1, -34, 1, -16),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 41,
	})
	Motion.scaleOf(slip).Scale = 0
	task.delay(0.35, function()
		if live then
			Motion.enter(slip, 0.4, 4, 0.55)
			Sfx.play("ui_stamp", { vol = 0.6 })
		end
	end)

	Theme.letter(
		page,
		if lost then "SHIPWRECKED!" elseif turned then "TURNED BACK" else "HOME WITH THE HAUL!",
		if won then 54 else 70,
		if lost or won then C.coral else C.sky,
		{ Position = UDim2.fromOffset(470, 30), Size = UDim2.fromOffset(580, 78), Rotation = -2, ZIndex = 24 },
		6,
		5
	)

	-- 2. one number
	local big = if lost and lying > 0 then lying else value
	Theme.text(
		page,
		if lost and lying > 0 then "STILL IN YOUR WRECK" elseif lost then "BROUGHT HOME" else "THIS HAUL",
		24,
		C.plum,
		{ Position = UDim2.fromOffset(476, 106), Size = UDim2.fromOffset(400, 28), ZIndex = 23 }
	)
	-- type stops at 100, so the number sits in a frame that is scaled up
	local bigger =
		Theme.frame(page, { Position = UDim2.fromOffset(474, 145), Size = UDim2.fromOffset(350, 96), ZIndex = 23 })
	local blow = Instance.new("UIScale")
	blow.Scale = 1.42 -- as big as fits between the heading and the next mark
	blow.Parent = bigger
	local number = Theme.letter(bigger, "0", 98, if lost then C.coral else C.saffron, {
		Name = "HaulNumber",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 23,
	}, 9, 8)
	task.delay(0.6, function()
		if not live then
			return
		end
		Sfx.play("count")
		Motion.count(number, 0, big, 0.9, Theme.number)
		task.wait(0.95)
		if not live then
			return
		end
		Motion.pop(number, 2)
		Sfx.play("ui_stamp")
		if not lost and big > 0 then
			Sfx.play("reward")
		end
		if won and res.isBest then
			Page.stamp(page, "BEST HAUL!", C.leaf, {
				Position = UDim2.fromOffset(806, 160),
				Rotation = 8,
				ZIndex = 30,
			}, true)
		elseif turned then
			Page.stamp(page, "HALF LEFT BEHIND", C.coral, {
				Position = UDim2.fromOffset(740, 168),
				Rotation = 6,
				ZIndex = 30,
			}, true)
		elseif lost and value <= 0 then
			Page.stamp(page, "LEFT BEHIND", C.plum, {
				Position = UDim2.fromOffset(826, 168),
				Rotation = 7,
				ZIndex = 30,
			}, true)
		end
	end)
	-- the next mark is always above you
	local mark = tonumber(res.mark) or 100
	local bestNow = tonumber(res.best) or 0
	local line = if res.first or lost
		then nil
		elseif res.isBest then string.format(
			"Next mark %s: %s to go",
			Theme.number(mark),
			Theme.number(mark - bestNow)
		)
		else string.format("Your best is %s: %s short", Theme.number(bestNow), Theme.number(bestNow - value))
	if lost and not res.first and bestNow > 0 then
		line = "Your best haul is still " .. Theme.number(bestNow)
	end
	if data.rival and lost then
		local r = data.rival
		line = string.format("%s %d, you %d", tostring(r.name), r.them or 0, r.you or 0)
	end
	Theme.text(page, line or "First voyage in the book.", 26, C.ink, {
		Name = "HaulMark",
		Position = UDim2.fromOffset(476, 280),
		Size = UDim2.fromOffset(560, 32),
		ZIndex = 23,
	})
	if not lost and not res.first then
		local goal = if res.isBest then mark else bestNow
		local track = Theme.panel(page, "bar", C.ink, {
			Position = UDim2.fromOffset(470, 316),
			Size = UDim2.fromOffset(564, 36),
			ZIndex = 22,
		})
		local fill = Theme.frame(track, {
			Position = UDim2.fromOffset(8, 8),
			Size = UDim2.new(0, 0, 1, -16),
			BackgroundColor3 = C.saffron,
			BackgroundTransparency = 0,
			ZIndex = 23,
		})
		task.delay(1.5, function()
			Motion.tween(fill, 0.8, { Size = UDim2.new(math.clamp(value / math.max(1, goal), 0, 1), -16, 1, -16) })
		end)
	end

	-- what the number is made of: the hold you banked, or the one still out there
	local out = lost and lying > 0
	local b = (if out then data.wreckCargo else data.banked) or {}
	local rows = {
		{ "scrap", b.scrap or 0 },
		{ "core", b.cores or 0 },
		{ "glass", b.rawGlass or 0 },
		{ "relic", if typeof(b.relics) == "table" then #b.relics else tonumber(b.relics) or 0 },
	}
	for i, r in rows do
		local v = r[2] :: number
		local row = Theme.panel(page, "thin", C.paper, {
			Position = UDim2.fromOffset(470 + (i - 1) * 143, 366),
			Size = UDim2.fromOffset(136, 62),
			ZIndex = 22,
		})
		local ic = Theme.icon(row, r[1] :: string, 38, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 10, 0.5, -2),
			ImageTransparency = if v > 0 then 0 else 0.6,
			ZIndex = 23,
		})
		Theme.text(row, Theme.number(v), 28, if v > 0 then C.ink else C.mute, {
			FontFace = Theme.Display,
			Position = UDim2.fromOffset(56, 0),
			Size = UDim2.new(1, -62, 1, -6),
			ZIndex = 23,
		})
		if v > 0 and i < 4 and not out then
			task.delay(1.5 + i * 0.15, function()
				if live then
					fly(ic.AbsolutePosition + ic.AbsoluteSize / 2, r[1] :: string, math.clamp(math.ceil(v / 20), 2, 8))
				end
			end)
		end
	end
	local rn = data.renown or {}
	local nxt = rn.nextUnlock
	local label = if typeof(nxt) == "table" then tostring(nxt.unlock or nxt.name or "") else tostring(nxt or "")
	local bonus = tonumber(data.bonusFrac) or 0
	local rt = Theme.text(
		page,
		string.format("Renown %d  +%d XP", tonumber(rn.level) or 1, tonumber(data.xp) or 0)
			.. (if label ~= "" then "   Next: " .. label else "")
			.. (if won and bonus > 0 then string.format("   Crew +%d%%", math.floor(bonus * 100 + 0.5)) else ""),
		26,
		C.ink,
		{ Position = UDim2.fromOffset(474, 428), Size = UDim2.fromOffset(560, 36), ZIndex = 23 }
	)
	Page.fit(rt, 556, 26)

	local function close()
		if not live then
			return
		end
		live = false
		Sfx.play("ui_close")
		Motion.tween(dim, 0.22, { BackgroundTransparency = 1 })
		Motion.tween(
			page,
			0.24,
			{ Position = UDim2.fromScale(0.5, 1.6), Rotation = 7 },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		task.delay(0.26, function()
			dim:Destroy()
			Haul.open = false
			if pending then
				local p = pending
				pending = nil
				Haul.level(p)
			end
		end)
	end
	local function again()
		if live then
			close()
			sail()
		end
	end

	-- 3. the next voyage, by name
	local n = data.next or { kind = "mark", value = mark }
	local back = n.kind == "wreck"
	local go = Theme.button(page, {
		plate = "card2",
		size = UDim2.fromOffset(390, 128),
		color = C.coral,
		props = { Name = "HaulSail", Position = UDim2.fromOffset(646, 474), ZIndex = 24 },
	}, again)
	local head = Theme.letter(
		go,
		if back then "SAIL BACK FOR " .. Theme.number(n.value) else "SAIL FOR " .. Theme.number(n.value),
		42,
		C.cream,
		{
			Position = UDim2.fromOffset(18, 10),
			Size = UDim2.fromOffset(348, 58),
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 25,
		},
		5,
		4
	)
	Page.fit(head, 344, 42)
	Theme.key(go, "F", 34, { Position = UDim2.fromOffset(22, 74), ZIndex = 25 })
	Theme.text(
		go,
		if back
			then string.format(
				"Wreck about %d m %s",
				math.round((tonumber(n.away) or 0) / 50) * 50,
				tostring(n.bearing or "")
			)
			else "The next mark for one haul",
		23,
		C.ink,
		{
			Position = UDim2.fromOffset(66, 74),
			Size = UDim2.fromOffset(306, 34),
			ZIndex = 25,
		}
	)
	Theme.button(page, {
		text = "TO PORT",
		size = UDim2.fromOffset(160, 76),
		color = C.paper,
		textColor = C.ink,
		textSize = 24,
		props = { Name = "HaulBack", Position = UDim2.fromOffset(470, 500), ZIndex = 24 },
	}, close)
	task.delay(2, function()
		while live do
			Motion.impulse(Motion.scaleOf(go), "Scale", 0.7, 3, 0.35)
			task.wait(1.8)
		end
	end)
	Haul.again = again
	page.Rotation = 6
	Motion.enter(page, 0.6, 3.6, 0.55)
	Motion.spring(page, { Rotation = -1 }, 3, 0.45)
	Sfx.play("ui_page")
	if lost then
		Sfx.play("page_lost")
	else
		Sfx.play("page_won")
	end
	Haul.close = close
end

Haul.close = (nil :: any) :: () -> ()
Haul.again = (nil :: any) :: () -> ()

return Haul
