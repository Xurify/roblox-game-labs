--!strict
-- The end of a voyage: a page torn from the log. The way you flew in ink, the haul against your best, the one
-- thing you flew past, and a single button that casts off for a real place.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Config = require(ReplicatedStorage.Shared.Config)
local Rng = require(ReplicatedStorage.Shared.Sim.Rng)
local WorldGen = require(ReplicatedStorage.Shared.Sim.WorldGen)
local Art = require(Client.Art)
local Env = require(Client.Env)
local Input = require(Client.Input)
local Icons = require(Client.Kit.Icons)
local Motion = require(Client.Kit.Motion)
local Paint = require(Client.Kit.Paint)
local Screen = require(Client.Kit.Screen)
local Sfx = require(Client.Kit.Sfx)
local ShipCarry = require(Client.ShipCarry)
local Look = require(script.Parent.Look)

local Page = {
	-- Casting off for a place; the front door sets the compass and the wheel.
	onSail = function(_next: any) end,
	onYard = function() end,
	onClose = function() end,
}

local C = Color3.fromRGB
local W, H = 900, 452
local MX, MY, MW, MH = 36, 34, 398, 330 -- the inked chart on the left
local RX, RW = 466, 396 -- the reckoning on the right

local gui: ScreenGui
local root: Frame
local sheet: Frame? = nil
local born = 0
local wash: Content? = nil

type Info = {
	title: string,
	crates: number,
	gleam: number,
	page: any,
	fee: number?,
	rank: number?, -- only when it just went up
	unlocks: { string }?,
	here: Vector3?, -- where the ship lies now
	fit: string?, -- a part the purse now covers, by name
}

local function washPicture(): Content?
	local w, h = 200, 166
	return Paint.image(w, h, function(x, y)
		local ex, ey = math.min(x, w - x), math.min(y, h - y)
		local wob = (Paint.fbm(x * 0.06, y * 0.06, 4, 3) - 0.5) * 12
		local d = math.min(ex, ey) + wob
		if d < 3 then
			return 0, 0, 0, 0
		end
		-- Watercolour that dried darker at the rim.
		local rim = 1 - Paint.smooth(3, 17, d)
		local pool = Paint.fbm(x * 0.022, y * 0.03, 11, 3)
		local n = Paint.fbm(x * 0.02 + 30, y * 0.032, 21, 4) * 6
		local line = math.abs(n - math.floor(n) - 0.5) < 0.045
		local a = 0.26 + 0.3 * rim + 0.22 * pool
		if line then
			return 0.3, 0.42, 0.44, a + 0.12
		end
		return 0.34 + 0.4 * pool, 0.62 + 0.08 * pool, 0.62 - 0.06 * pool, a
	end)
end

local function round(parent: Instance, size: number, x: number, y: number, color: Color3): Frame
	local f = Look.box(parent, size, size, UDim2.fromOffset(x, y), Vector2.new(0.5, 0.5))
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = color
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = f
	return f
end

local function ring(parent: Instance, size: number, x: number, y: number, color: Color3, thick: number): Frame
	local f = round(parent, size, x, y, color)
	f.BackgroundTransparency = 1
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thick
	s.Parent = f
	return f
end

-- Draws the voyage; ink runs along it in `time` seconds. Returns the page point of a place in the sky.
local function drawChart(f: Frame, page: any, time: number)
	local route: { number } = page.route or {}
	local missed = page.missed
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	local function hold(x: number, z: number)
		x0, x1 = math.min(x0, x), math.max(x1, x)
		z0, z1 = math.min(z0, z), math.max(z1, z)
	end
	for i = 1, #route - 1, 2 do
		hold(route[i], route[i + 1])
	end
	if missed then
		hold(missed.x, missed.z)
	end
	if page.lost and page.lost.x then
		hold(page.lost.x, page.lost.z)
	end
	if x0 == math.huge then
		return
	end
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	local k = math.min((MW - 110) / math.max(x1 - x0, 260), (MH - 110) / math.max(z1 - z0, 220))
	local function at(x: number, z: number): (number, number)
		return MW / 2 + (x - cx) * k, MH / 2 + (z - cz) * k
	end

	local pic = Instance.new("ImageLabel")
	pic.BackgroundTransparency = 1
	pic.Size = UDim2.fromOffset(MW, MH)
	pic.ZIndex = 1
	if wash then
		pic.ImageContent = wash
	else
		task.spawn(function()
			local painted = wash or washPicture()
			wash = painted
			if painted and pic.Parent then
				pic.ImageContent = painted
			end
		end)
	end
	pic.Parent = f

	local used: { Vector2 } = {}
	for _, p in WorldGen.places(Config, Rng, Env.SEED) :: { any } do
		local x, y = at(p.x, p.z)
		if x > 26 and x < MW - 26 and y > 24 and y < MH - 34 then
			if p.dock then
				local seal = round(f, 34, x, y, Art.Teal)
				seal.ZIndex = 5
				local s = Instance.new("UIStroke")
				s.Color = Art.Gold
				s.Thickness = 2.5
				s.Parent = seal
				local b = Icons.make(seal, "bell", 20, Art.Gold)
				b.AnchorPoint = Vector2.new(0.5, 0.5)
				b.Position = UDim2.fromScale(0.5, 0.5)
			else
				local r = round(f, 24, x, y, C(196, 170, 112))
				r.ZIndex = 2
				r.Size = UDim2.fromOffset(34, 22)
				local s = Instance.new("UIStroke")
				s.Color = Art.InkSoft
				s.Thickness = 2
				s.Parent = r
			end
			local clear = true
			for _, u in used do
				if math.abs(u.X - x) < 120 and math.abs(u.Y - y) < 26 then
					clear = false
				end
			end
			if clear and #used < 4 then
				table.insert(used, Vector2.new(x, y))
				local l = Look.title(f, p.name, 20, Art.Ink)
				l.TextTransparency = if p.dock then 0 else 0.25
				if p.dock then
					-- Beside the bell, so the route never runs through the name.
					local right = x + 24 + 150 < MW
					Look.at(l, if right then x + 24 else x - 204, y - 13, 180, 24)
					if not right then
						Look.right(l)
					end
				else
					local shift = 0
					if missed then
						local mx, my = at(missed.x, missed.z)
						if math.abs(mx - x) < 100 and math.abs(my - y - 24) < 34 then
							shift = if mx < x then 24 else -24
						end
					end
					Look.at(l, math.clamp(x - 90 + shift, 0, MW - 180), y + 12, 180, 24)
					Look.centre(l)
				end
				Look.rim(l, C(240, 224, 192), 2)
				l.ZIndex = 4
			end
		end
	end

	-- The route: short strokes with a hand's wobble, inked one after the other.
	local strokes: { Frame } = {}
	local n = #route // 2
	local px, py = at(route[1] or cx, route[2] or cz)
	local start = round(f, 12, px, py, Art.Red)
	start.ZIndex = 6
	for i = 2, n do
		local x, y = at(route[i * 2 - 1], route[i * 2])
		local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
		if d > 3 or i == n then
			local s = Look.box(f, d + 3, 4.5, UDim2.fromOffset((x + px) / 2, (y + py) / 2), Vector2.new(0.5, 0.5))
			s.BackgroundTransparency = 0
			s.BackgroundColor3 = Art.Red
			s.Rotation = math.deg(math.atan2(y - py, x - px))
			s.ZIndex = 5
			s.Visible = false
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = s
			table.insert(strokes, s)
			px, py = x, y
		end
	end
	local pen = round(f, 16, 0, 0, Art.Red)
	pen.ZIndex = 7
	local ps = Instance.new("UIStroke")
	ps.Color = Art.Cream
	ps.Thickness = 2.5
	ps.Parent = pen
	pen.Position = start.Position
	task.spawn(function()
		local began = os.clock()
		local done = 0
		while f.Parent and done < #strokes do
			local want = math.ceil(math.min(1, (os.clock() - began) / time) * #strokes)
			while done < want do
				done += 1
				strokes[done].Visible = true
				pen.Position = strokes[done].Position
			end
			task.wait()
		end
		if not f.Parent then
			return
		end
		pen.Position = UDim2.fromOffset(px, py)
		if page.sunkBy then
			pen:Destroy()
			local x = Icons.make(f, "x-small", 46, Art.Red)
			x.AnchorPoint = Vector2.new(0.5, 0.5)
			local lx, ly = px, py
			if page.lost and page.lost.x then
				lx, ly = at(page.lost.x, page.lost.z)
			end
			x.Position = UDim2.fromOffset(lx, ly)
			x.ZIndex = 8
			Look.rim(x, C(240, 224, 192), 3)
			Motion.scaleOf(x).Scale = 2.4
			Motion.spring(Motion.scaleOf(x), { Scale = 1 }, 5, 0.5)
		end
		if missed then
			local mx, my = at(missed.x, missed.z)
			local r = ring(f, 44, mx, my, Art.Red, 3.5)
			r.ZIndex = 8
			local box = Icons.make(r, "gift-box", 24, Art.Copper)
			box.AnchorPoint = Vector2.new(0.5, 0.5)
			box.Position = UDim2.fromScale(0.5, 0.5)
			Look.rim(box, C(240, 224, 192), 2)
			Motion.scaleOf(r).Scale = 2.2
			Motion.spring(Motion.scaleOf(r), { Scale = 1 }, 4, 0.5)
			Sfx.play("tap", { vol = 0.6 })
		end
	end)
end

function Page.isOpen(): boolean
	return sheet ~= nil
end

function Page.close(quick: boolean?)
	local f = sheet
	sheet = nil
	Input.onConfirm = nil
	if not f then
		return
	end
	local t = if quick then 0.12 else 0.2
	Sfx.play("page", { vol = 0.4 })
	if not quick then
		Page.onClose()
	end
	Motion.tween(f, t, { Position = UDim2.fromOffset(0, 80), Rotation = 3 })
	Motion.tween(Motion.scaleOf(f), t, { Scale = 0.05 })
	task.delay(t + 0.02, function()
		f:Destroy()
	end)
end

function Page.open(info: Info)
	Page.close(true)
	local page = info.page
	local sunk = page.sunkBy ~= nil
	local f = Look.box(root, W, H, UDim2.fromOffset(0, 0), Vector2.new(0.5, 0.5))
	f.Name = "VoyagePage"
	f.Active = true
	sheet = f
	born = os.clock()
	Look.panel(f, "note", W, H).ZIndex = 1

	-- Truth: where you went.
	local map = Look.box(f, MW, MH, UDim2.fromOffset(MX, MY))
	map.ZIndex = 2
	drawChart(map, page, 1.1)
	local words = if page.missed
		then "You flew past a strongbox"
		elseif sunk then "Where she went down"
		else "The way you flew"
	local cap = Look.title(f, words, 27, if page.missed then Art.Red else Art.Ink)
	Look.at(cap, MX, MY + MH + 2, MW, 32)
	Look.centre(cap)
	cap.ZIndex = 3
	if page.missed then
		local where = Look.text(f, page.missed.where, 18, Art.InkSoft, true)
		Look.at(where, MX, MY + MH + 32, MW, 24)
		Look.centre(where)
		where.ZIndex = 3
	end

	-- Number: what it was worth.
	local right = Look.box(f, RW, H, UDim2.fromOffset(RX, 0))
	right.ZIndex = 3
	local heading = if sunk then "Sunk by " .. tostring(page.sunkBy) else info.title
	local title = Look.title(right, heading, if #heading > 20 then 34 else 42, Art.Ink)
	Look.at(title, 0, 28, RW - 50, 48)
	local n = info.crates
	local many = if n == 1 then "1 crate" else n .. " crates"
	local under = if sunk
		then (if (info.fee or 0) > 0
			then string.format("Patched up for %s gleam", Art.commas(info.fee or 0))
			else "Patched up for free")
		else many .. " sold"
	local sub = Look.text(right, under, 20, Art.InkSoft, true)
	Look.at(sub, 2, 76, RW, 26)

	local big: TextLabel
	if sunk then
		local crate = Look.crate(right, 68, Art.Copper)
		crate.AnchorPoint = Vector2.new(0.5, 0.5)
		crate.Position = UDim2.fromOffset(38, 150)
		big = Look.text(right, if n == 0 then "Nothing lost" else many .. " adrift", 44, Art.Ink, true)
		Look.at(big, 86, 116, RW - 86, 68)
	else
		Look.coin(right, 68, UDim2.fromOffset(36, 150), Vector2.new(0.5, 0.5))
		big = Look.text(right, "0", 76, Art.Ink, true)
		Look.at(big, 84, 108, RW - 84, 84)
		task.delay(0.3, function()
			Motion.count(big, 0, info.gleam, 0.8, Art.commas)
		end)
		if not info.rank and not page.isBest then
			task.delay(1.05, Sfx.play, "sum", nil)
		end
	end

	-- A ledger line: what, dots, how much.
	local function ledger(y: number, what: string, value: string, delay: number, color: Color3?): Frame
		local row = Look.box(right, RW, 34, UDim2.fromOffset(0, y))
		local l = Look.text(row, what, 21, color or Art.InkSoft, true)
		Look.at(l, 2, 0, RW - 100, 32)
		local v = Look.text(row, value, 26, color or Art.Ink, true)
		Look.at(v, RW - 150, 0, 148, 32)
		Look.right(v)
		local rule = Look.box(row, RW, 2, UDim2.fromOffset(0, 34))
		rule.BackgroundTransparency = 0.72
		rule.BackgroundColor3 = Art.InkSoft
		if delay > 0 then
			row.Visible = false
			task.delay(delay, function()
				row.Visible = true
				Motion.pop(row, 0.25)
			end)
		end
		return row
	end

	if info.rank then
		-- Wax seal, pressed on once the counting is done.
		local seal = Look.panel(right, "red", 98, 98, UDim2.fromOffset(RW - 46, 134), Vector2.new(0.5, 0.5))
		seal.ZIndex = 6
		seal.Visible = false
		local small = Look.text(seal, "Rank", 18, Art.Cream, true)
		small.Size = UDim2.fromScale(1, 0.42)
		small.Position = UDim2.fromScale(0, 0.08)
		Look.centre(small)
		local num = Look.title(seal, tostring(info.rank), 50, Art.Cream)
		num.Position = UDim2.fromScale(0, 0.28)
		num.Size = UDim2.fromScale(1, 0.62)
		Look.centre(num)
		task.delay(1.15, function()
			if sheet ~= f then
				return
			end
			seal.Visible = true
			local s = Motion.scaleOf(seal)
			s.Scale = 2.6
			seal.Rotation = -70
			Motion.spring(s, { Scale = 1 }, 5, 0.6)
			Motion.spring(seal, { Rotation = 9 }, 4, 0.6)
			Sfx.play("fanfare")
			Motion.shake(0.18)
		end)
	end
	local y = 208
	if info.rank and info.unlocks and #info.unlocks > 0 then
		local what = "New at the shipyard: " .. table.concat(info.unlocks, ", ")
		local l = Look.text(right, what, 19, Art.Ink, true)
		Look.at(l, 2, y, RW - 6, 50)
		l.TextWrapped = true
		l.TextYAlignment = Enum.TextYAlignment.Top
		if page.first then
			y += 52
		else
			l.TextSize = 18
			y += 48
		end
	end
	if not page.first and not sunk then
		if page.isBest then
			local row = ledger(y, "Your best haul yet", "was " .. Art.commas(page.best), 1.15, Art.Red)
			row.Name = "Best"
			task.delay(1.15, function()
				if sheet == f then
					Sfx.play("reward")
					Motion.pop(big, 0.5)
					big.TextColor3 = Art.Red
				end
			end)
		elseif (tonumber(page.best) or 0) > 0 then
			ledger(y, "Your best haul", Art.commas(page.best), 0)
		end
		if page.above and y < 250 then
			ledger(y + 40, "Next: " .. page.above.name, Art.commas(page.above.gleam), if page.isBest then 1.75 else 0)
		end
	elseif sunk and n > 0 then
		local l = Look.text(right, "They float where she went down. Get there first.", 20, Art.InkSoft, true)
		Look.at(l, 2, y, RW - 6, 54)
		l.TextWrapped = true
		l.TextYAlignment = Enum.TextYAlignment.Top
	end

	-- Next: one real voyage.
	local nextUp = page.next
	local label, note, icon = "Cast off", "", "flag"
	local act: () -> ()
	if info.fit and not sunk then
		label, note, icon = "Fit your new " .. info.fit, "Your purse covers it", "hammer-code"
		act = function()
			Page.close()
			Page.onYard()
		end
	elseif nextUp then
		label, note = nextUp.label, nextUp.note
		if nextUp.kind == "missed" and info.here then
			note = string.format(
				"%s m from here",
				Art.commas((Vector3.new(nextUp.x, nextUp.y, nextUp.z) - info.here).Magnitude)
			)
		end
		icon = if nextUp.kind == "lantern" then "flame" elseif nextUp.kind == "carry" then "flame" else "gift-box"
		act = function()
			Page.close()
			Page.onSail(nextUp)
		end
	else
		act = function()
			Page.close()
		end
	end
	local b = Look.button(right, {
		name = "Next",
		text = label,
		w = RW,
		h = 92,
		kind = "red",
		icon = icon,
		size = if #label > 22 then 25 else 29,
		pos = UDim2.fromOffset(0, 322),
		sound = "bell",
		click = function()
			act()
		end,
	})
	if note ~= "" then
		b.label.Position -= UDim2.fromOffset(0, 13)
		local i = b.face:FindFirstChild("Icon")
		if i and i:IsA("GuiObject") then
			i:GetPropertyChangedSignal("Position"):Connect(function()
				if i.Position.Y.Offset > -10 then
					i.Position -= UDim2.fromOffset(0, 12)
				end
			end)
			i.Position -= UDim2.fromOffset(0, 12)
		end
		local l = Look.text(b.face, note, 19, Color3.fromRGB(255, 226, 190), true)
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.new(0.5, 0, 0.5, 21)
		l.Size = UDim2.new(1, -40, 0, 26)
		Look.centre(l)
	end
	local opened = f
	Input.onConfirm = function(): boolean
		if sheet ~= opened or os.clock() - born < 0.4 then
			return false
		end
		Motion.pop(b.face, -0.5)
		Sfx.play("shipBell")
		act()
		return true
	end
	local shut = Look.button(f, {
		name = "Shut",
		text = "",
		w = 50,
		h = 46,
		kind = "sail",
		icon = "x-small",
		size = 22,
		pos = UDim2.fromOffset(W - 40, 40),
		anchor = Vector2.new(0.5, 0.5),
		sound = "shut",
		click = function()
			Page.close()
		end,
	})
	shut.face.ZIndex = 7

	f.Position = UDim2.fromOffset(0, 260)
	f.Rotation = -5
	Motion.scaleOf(f).Scale = 0.4
	Motion.spring(Motion.scaleOf(f), { Scale = 1 }, 3.4, 0.66)
	Motion.spring(f, { Position = UDim2.fromOffset(0, 0), Rotation = -0.6 }, 3.2, 0.7)
	Sfx.play("page")
end

function Page.start()
	gui = Screen.layer("CloudwrightPage", 13)
	root = Look.box(gui, 2, 2, UDim2.fromScale(0.5, 0.5), Vector2.new(0, 0))
	root.Name = "PageRoot"
	Screen.autoScale(root, 0.86)
	-- Taking the wheel is an answer too: the page folds away.
	local steering = 0
	RunService.Heartbeat:Connect(function(dt)
		if not sheet or os.clock() - born < 1.4 then
			steering = 0
			return
		end
		local c = ShipCarry.controls()
		if math.abs(c.throttle) + math.abs(c.steer) + math.abs(c.lift) > 0.2 then
			steering += dt
			if steering > 0.25 then
				Page.close()
			end
		else
			steering = 0
		end
	end)
end

return Page
