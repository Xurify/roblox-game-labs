--!strict
-- The logbook: an open book. Left page is who you are and this week's charter; right page is what
-- is working for you while you are away.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Art = require(script.Parent.Parent.Art)
local Icons = require(script.Parent.Parent.Kit.Icons)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local Intent = Remotes:WaitForChild("Intent", 10) :: RemoteEvent

local Logbook = {}

local C = Color3.fromRGB
local ECON = Config.Economy
local PAGE_W, H = 712, 640

local function round(f: Instance, r: UDim?)
	local c = Instance.new("UICorner")
	c.CornerRadius = r or UDim.new(1, 0)
	c.Parent = f
end

local function shadeAcross(parent: Instance, x: number, from: number, to: number)
	local f = Look.box(parent, 90, H - 16, UDim2.fromOffset(x, 8))
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = C(92, 52, 40)
	f.ZIndex = 4
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new(from, to)
	g.Parent = f
end

-- A rubber stamp: inked ring when earned, faint outline while it waits.
type Stamp = { face: Frame, set: (on: boolean, now: boolean?) -> () }
local function stamp(parent: Instance, icon: string, size: number, pos: UDim2, tilt: number, color: Color3): Stamp
	local f = Look.box(parent, size, size, pos, Vector2.new(0.5, 0.5))
	f.Rotation = tilt
	f.BackgroundColor3 = color
	round(f)
	local ring = Instance.new("UIStroke")
	ring.Thickness = 3
	ring.Color = color
	ring.Parent = f
	local inner = Look.box(f, size - 12, size - 12, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	round(inner)
	local thin = Instance.new("UIStroke")
	thin.Thickness = 1.5
	thin.Parent = inner
	local art = Icons.make(f, icon, size * 0.5, color)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	local was: boolean? = nil
	return {
		face = f,
		set = function(on: boolean, now: boolean?)
			local live = on or now == true
			f.BackgroundTransparency = if on then 0 else 1
			ring.Transparency = if live then 0 else 0.55
			ring.Color = if live then color else Art.InkSoft
			thin.Color = if on then Art.Cream else ring.Color
			thin.Transparency = if on then 0.25 elseif live then 0.4 else 0.75
			art.TextColor3 = if on then Art.Cream elseif live then color else Art.InkSoft
			-- A tick only ever means done; other pictures show faintly what is to come.
			art.TextTransparency = if on then 0 elseif icon == "check-large" then 1 elseif live then 0.2 else 0.6
			if on and was == false then
				local s = Motion.scaleOf(f)
				s.Scale = 1.8
				Motion.spring(s, { Scale = 1 }, 4.5, 0.5)
			end
			was = on
		end,
	}
end

local function rule(parent: Instance, y: number)
	local f = Look.box(parent, PAGE_W - 92, 2, UDim2.fromOffset(46, y))
	f.BackgroundTransparency = 0.68
	f.BackgroundColor3 = Art.InkSoft
end

function Logbook.make(frame: Frame): any
	local state: any = nil
	Look.panel(frame, "leather", 1440, H).ZIndex = 1
	local function sheet(x: number): Frame
		local p = Look.box(frame, PAGE_W, H - 20, UDim2.fromOffset(x, 8))
		p.ZIndex = 2
		Look.panel(p, "parch", PAGE_W, H - 20)
		local s = Look.box(frame, PAGE_W, H - 20, UDim2.fromOffset(x, 8))
		s.ZIndex = 5
		return s
	end
	local a, b = sheet(10), sheet(718)
	shadeAcross(frame, 632, 1, 0.55)
	shadeAcross(frame, 718, 0.55, 1)

	-- Left page -------------------------------------------------------------------------------
	local seal = Look.box(a, 116, 116, UDim2.fromOffset(104, 92), Vector2.new(0.5, 0.5))
	for i = 0, 5 do
		local lobe = Look.box(seal, 100, 100, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		lobe.BackgroundTransparency = 0
		lobe.BackgroundColor3 = C(186, 48, 38)
		lobe.Rotation = i * 15
		round(lobe, UDim.new(0, 16))
	end
	local wax = Look.box(seal, 90, 90, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	wax.BackgroundTransparency = 0
	wax.BackgroundColor3 = Art.Red
	wax.ZIndex = 3
	round(wax)
	local lip = Instance.new("UIStroke")
	lip.Color = C(158, 36, 30)
	lip.Thickness = 3
	lip.Parent = wax
	local rank = Look.title(wax, "1", 62, Art.Cream)
	rank.Size = UDim2.new(1, 0, 1, -4)
	Look.centre(rank)
	local who = Look.title(a, "", 40, Art.Ink)
	Look.at(who, 184, 34, 480, 48)
	local aim = Look.text(a, "", 21, Art.InkSoft)
	Look.at(aim, 186, 82, 470, 28)
	local _, setBar = Look.bar(a, 400, 26, Art.Brass, UDim2.fromOffset(184, 118))
	local pct = Look.text(a, "", 24, Art.Ink, true)
	Look.at(pct, 592, 115, 80, 32)
	Look.right(pct)

	rule(a, 176)
	local week = Look.title(a, "", 34, Art.Ink)
	Look.at(week, 46, 190, 420, 44)
	local tail = Look.text(a, "This week's charter", 19, Art.Copper, true)
	Look.at(tail, 420, 200, 246, 28)
	Look.right(tail)
	local ask = Look.text(a, "", 21, Art.InkSoft)
	Look.at(ask, 47, 236, 620, 28)
	local _, setWeek = Look.bar(a, 500, 26, Art.Teal, UDim2.fromOffset(46, 274))
	local wn = Look.text(a, "", 24, Art.Ink, true)
	Look.at(wn, 556, 271, 112, 32)
	Look.right(wn)
	Look.coin(a, 30, UDim2.fromOffset(60, 332), Vector2.new(0.5, 0.5))
	local prize = Look.text(a, "", 21, Art.Ink, true)
	Look.at(prize, 84, 318, 520, 28)

	rule(a, 368)
	Look.at(Look.title(a, "Days at sea", 34, Art.Ink), 46, 380, 300, 44)
	local days = Look.text(a, "", 20, Art.InkSoft)
	Look.at(days, 266, 388, 400, 30)
	Look.right(days)
	local stamps: { Stamp } = {}
	for i = 1, 7 do
		local x = 84 + (i - 1) * 90
		local icon = if i == 7 then "crown" else "check-large"
		stamps[i] = stamp(a, icon, 68, UDim2.fromOffset(x, 478), (i * 47) % 17 - 8, Art.Red)
		local pay = Look.text(a, "+" .. 25 * i, 21, Art.Ink, true)
		Look.at(pay, x - 40, 524, 80, 28)
		Look.centre(pay)
	end
	Look.at(Look.text(a, "Every day at sea counts, whenever you come back.", 18, Art.InkSoft), 47, 566, 620, 26)

	-- Right page ------------------------------------------------------------------------------
	Look.at(Look.title(b, "Crew errand", 34, Art.Ink), 50, 26, 300, 44)
	local errand = Look.text(b, "", 21, Art.InkSoft)
	Look.at(errand, 51, 70, 610, 28)
	local errandBox = Look.box(b, 620, 64, UDim2.fromOffset(50, 108))
	local ebar, setErrand = Look.bar(errandBox, 440, 28, Art.Teal, UDim2.fromOffset(0, 18))
	local etime = Look.text(errandBox, "", 28, Art.Ink, true)
	Look.at(etime, 452, 13, 160, 38)
	Look.right(etime)
	local function send(hours: number, x: number): any
		return Look.button(errandBox, {
			name = "Errand" .. hours,
			text = hours .. " hours",
			w = 200,
			h = 58,
			kind = "teal",
			icon = "person-clock",
			size = 23,
			pos = UDim2.fromOffset(x, 2),
			sound = "bell",
			click = function()
				Intent:FireServer("startExpedition", { hours = hours })
			end,
		})
	end
	local four, eight = send(4, 0), send(8, 216)
	local haul = Look.button(errandBox, {
		name = "Unload",
		text = "Unload their haul",
		w = 340,
		h = 60,
		kind = "red",
		icon = "gift-box",
		size = 25,
		pos = UDim2.fromOffset(0, 1),
		sound = "reward",
		click = function()
			Intent:FireServer("collectExpedition")
		end,
	})

	rule(b, 190)
	Look.at(Look.title(b, "The storm keel", 34, Art.Ink), 50, 202, 300, 44)
	local keelTail = Look.text(b, "Opens the Storm Wall", 19, Art.Indigo, true)
	Look.at(keelTail, 380, 212, 286, 28)
	Look.right(keelTail)
	local keel = Look.text(b, "", 21, Art.InkSoft)
	Look.at(keel, 51, 246, 616, 28)
	local charts: { Stamp } = {}
	for i = 1, ECON.DailyChartsNeeded do
		local pos = UDim2.fromOffset(84 + (i - 1) * 76, 318)
		charts[i] = stamp(b, "lightning-bolt", 62, pos, (i * 31) % 13 - 6, Art.Indigo)
	end
	local costs = Look.box(b, 620, 44, UDim2.fromOffset(50, 366))
	local forge = Look.button(b, {
		name = "ForgeKeel",
		text = "Forge it",
		w = 260,
		h = 62,
		kind = "red",
		icon = "hammer-code",
		size = 25,
		pos = UDim2.fromOffset(404, 288),
		sound = "hammer",
		click = function()
			Intent:FireServer("startKeel")
		end,
	})
	local kbar, setKeel = Look.bar(b, 240, 26, Art.Indigo, UDim2.fromOffset(414, 306))

	rule(b, 426)
	Look.at(Look.title(b, "Renown", 34, Art.Ink), 50, 438, 220, 44)
	local fame = Look.text(b, "", 21, Art.InkSoft)
	Look.at(fame, 51, 484, 360, 60)
	fame.TextWrapped = true
	fame.TextYAlignment = Enum.TextYAlignment.Top
	local crown = Icons.make(b, "crown", 30, Art.Brass)
	crown.Position = UDim2.fromOffset(178, 444)
	local level = Look.text(b, "", 30, Art.Ink, true)
	Look.at(level, 216, 442, 120, 38)
	local buy = Look.button(b, {
		name = "BuyRenown",
		text = "Locked",
		w = 236,
		h = 62,
		kind = "brass",
		icon = "crown",
		size = 24,
		pos = UDim2.fromOffset(428, 482),
		sound = "fanfare",
		click = function()
			Intent:FireServer("buyRenown")
		end,
	})

	local costKey = ""
	local function drawKeel(s: any)
		local held = tonumber(s.charts) or 0
		local ks = s.keelState or "none"
		for i, st in charts do
			st.set(ks ~= "none" or i <= held, ks == "none" and i == held + 1)
		end
		forge.face.Visible = ks == "none"
		costs.Visible = ks == "none"
		kbar.Visible = ks == "forging"
		if ks == "forging" then
			local rest = tonumber(s.keelRemaining) or 0
			setKeel(1 - rest / (ECON.KeelForgeHours * 3600))
			keel.Text = "In the forge. Ready in " .. Art.time(rest) .. "."
			return
		elseif ks == "ready" then
			keel.Text = "Fitted. The Storm Wall will let you through."
			return
		end
		local wants: { any } = {}
		local able = held >= ECON.DailyChartsNeeded
		keel.Text = if able
			then "You have every storm chart. Bring the goods and light the forge."
			else "Bank a haul from Gale Reach each day to earn a storm chart."
		local key = ""
		for item, need in ECON.KeelCost :: any do
			local have = tonumber(s.wallet and s.wallet[item]) or 0
			able = able and have >= need
			table.insert(wants, { item = item, need = need, have = have })
		end
		table.sort(wants, function(x: any, y: any): boolean
			return x.need > y.need
		end)
		for _, w in wants do
			key ..= w.item .. math.min(w.have, w.need) .. ";"
		end
		forge.set("Forge it", if able then "red" else "off", able)
		if key ~= costKey then
			costKey = key
			costs:ClearAllChildren()
			local x = 0
			for _, w in wants do
				local width = Goods.price(costs, w.item, w.need, w.have, x, 6, 32)
				x += width + 22
			end
		end
	end

	local function draw()
		local s = state
		rank.Text = tostring(s.rank or 1)
		who.Text = if (s.renown or 0) > 0
			then string.format("Captain of renown %d", s.renown)
			else string.format("Captain, rank %d", s.rank or 1)
		local goal = s.goal or {}
		local k = tonumber(goal.progress) or 0
		-- "Rank 2: Twin Sails, Twin Prop" reads better here as its first prize.
		local label = tostring(goal.label or "the open sky")
		local head, gift = string.match(label, "^(Rank %d+): ([^,]+)")
		aim.Text = if head and gift then string.format("%s unlocks %s", head, gift) else "Next is " .. label
		setBar(k)
		pct.Text = string.format("%d%%", math.floor(k * 100))

		local ch = s.charter or {}
		week.Text = tostring(ch.title or "Weekly charter")
		ask.Text = string.format("Bank %d crates from %s.", ch.goal or 0, tostring(ch.zoneName or "the shallows"))
		local done = s.weeklyClaimed == true
		setWeek(if done then 1 else (s.weeklyCount or 0) / math.max(1, s.weeklyGoal or 1))
		wn.Text = if done then "Done" else string.format("%d/%d", s.weeklyCount or 0, s.weeklyGoal or 0)
		prize.Text = if done
			then "Paid out. A new charter is posted next week."
			else string.format("%s gleam and a rare dye", Art.commas(ch.rewardGleam or 0))

		local streak = tonumber(s.streak) or 1
		local lit = math.min(streak, 7)
		for i, st in stamps do
			st.set(i <= lit, i == lit + 1)
		end
		days.Text = if streak >= 7
			then string.format("%d days at sea, +175 each day", streak)
			else string.format("Your next day pays +%d", 25 * (lit + 1))

		local e = s.expeditionState or "idle"
		four.face.Visible, eight.face.Visible = e == "idle", e == "idle"
		haul.face.Visible = e == "back"
		ebar.Visible, etime.Visible = e == "away", e == "away"
		if e == "away" then
			local rest = tonumber(s.expeditionRemaining) or 0
			setErrand(1 - rest / (if rest > 4 * 3600 then 8 * 3600 else 4 * 3600))
			etime.Text = Art.time(rest)
			errand.Text = "The boat is out, and still hauling after you log off."
		elseif e == "back" then
			errand.Text = "They are home, and the boat is low in the air."
		else
			errand.Text = "Send the hands out in the boat. They work after you log off."
		end

		drawKeel(s)

		level.Text = tostring(s.renown or 0)
		local open = s.renownOpen == true
		local cost = tonumber(s.renownCost) or 0
		local rich = (tonumber(s.wallet and s.wallet.gleam) or 0) >= cost
		fame.Text = if open
			then "A longer wake behind your ship, and a berth every five levels."
			else "Opens once the storm keel is fitted."
		buy.set(
			if open then Art.short(cost) .. " gleam" else "Locked",
			if open and rich then "brass" else "off",
			open and rich
		)
	end

	return {
		frame = frame,
		update = function(s: any)
			state = s
			draw()
		end,
	}
end

-- Something on these pages is waiting to be picked up.
function Logbook.waiting(s: any): boolean
	if s.expeditionState == "back" then
		return true
	end
	if s.keelState ~= "none" or (tonumber(s.charts) or 0) < ECON.DailyChartsNeeded then
		return false
	end
	for item, need in ECON.KeelCost :: any do
		if (tonumber(s.wallet and s.wallet[item]) or 0) < need then
			return false
		end
	end
	return true
end

return Logbook
